import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Immutable record of one AI task completion / question alert stored in the
/// BAD GYM notification drawer.
class AiAlertItem {
  const AiAlertItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.timestampMs,
    this.ringerMode = 'normal',
    this.read = false,
    this.overrideUsed = false,
  });

  final String id;

  /// Either `'apk_ready'` (task / APK download complete) or `'question'`
  /// (AI paused waiting for user reply).
  final String type;
  final String title;
  final String body;
  final int timestampMs;
  final String ringerMode;
  final bool read;
  final bool overrideUsed;

  bool get isQuestion => type == 'question';

  AiAlertItem copyWith({bool? read}) => AiAlertItem(
    id: id,
    type: type,
    title: title,
    body: body,
    timestampMs: timestampMs,
    ringerMode: ringerMode,
    read: read ?? this.read,
    overrideUsed: overrideUsed,
  );

  factory AiAlertItem.fromMap(Map<Object?, Object?> map) {
    return AiAlertItem(
      id: (map['id'] as String?) ?? '',
      type: (map['type'] as String?) ?? 'apk_ready',
      title: (map['title'] as String?) ?? '',
      body: (map['body'] as String?) ?? '',
      timestampMs: (map['timestampMs'] as num?)?.toInt() ?? 0,
      ringerMode: (map['ringerMode'] as String?) ?? 'normal',
      read: (map['read'] as bool?) ?? false,
      overrideUsed: (map['overrideUsed'] as bool?) ?? false,
    );
  }
}

/// Snapshot of device ringer mode + user alert delivery preferences.
class AiAlertSettings {
  const AiAlertSettings({
    this.alertsEnabled = true,
    this.repeatMode = 'smart',
    this.overrideDndAlarm = false,
    this.ringerMode = 'normal',
    this.notificationPermission = true,
  });

  final bool alertsEnabled;

  /// `'smart'` (8s repeat up to 60s), `'single'`, or `'ongoing'`.
  final String repeatMode;
  final bool overrideDndAlarm;

  /// `'normal'`, `'vibrate'`, or `'silent'`.
  final String ringerMode;
  final bool notificationPermission;

  bool get isSilentOrVibrate =>
      ringerMode == 'silent' || ringerMode == 'vibrate';

  AiAlertSettings copyWith({
    bool? alertsEnabled,
    String? repeatMode,
    bool? overrideDndAlarm,
    String? ringerMode,
    bool? notificationPermission,
  }) {
    return AiAlertSettings(
      alertsEnabled: alertsEnabled ?? this.alertsEnabled,
      repeatMode: repeatMode ?? this.repeatMode,
      overrideDndAlarm: overrideDndAlarm ?? this.overrideDndAlarm,
      ringerMode: ringerMode ?? this.ringerMode,
      notificationPermission:
          notificationPermission ?? this.notificationPermission,
    );
  }

  factory AiAlertSettings.fromMap(Map<Object?, Object?> map) {
    return AiAlertSettings(
      alertsEnabled: (map['alertsEnabled'] as bool?) ?? true,
      repeatMode: (map['repeatMode'] as String?) ?? 'smart',
      overrideDndAlarm: (map['overrideDndAlarm'] as bool?) ?? false,
      ringerMode: (map['ringerMode'] as String?) ?? 'normal',
      notificationPermission: (map['notificationPermission'] as bool?) ?? true,
    );
  }
}

/// Coordinates Android native AI Task / Question alerts (`AiAlertEngine.kt`)
/// with the in-app BAD GYM Notification Drawer (`_showNotificationsSheet`).
/// Falls back cleanly to in-memory state in widget tests / non-Android hosts.
class AiAlertService extends ChangeNotifier {
  AiAlertService._();

  static final AiAlertService instance = AiAlertService._();
  static const MethodChannel _channel = MethodChannel('bad_gym/asset_picker');

  bool _initialized = false;
  bool _startupPermsRequested = false;
  AiAlertSettings _settings = const AiAlertSettings();
  List<AiAlertItem> _alerts = const <AiAlertItem>[];
  VoidCallback? onOpenDrawerRequested;
  ValueChanged<String>? onVoicePartial;
  ValueChanged<int?>? onVoiceError;
  ValueChanged<double>? onVoiceRms;
  ValueChanged<bool>? onVoiceState;
  void Function(Map<Object?, Object?>)? onCompanionBrowserEvent;

  AiAlertSettings get settings => _settings;
  List<AiAlertItem> get alerts => _alerts;
  int get unreadCount => _alerts.where((a) => !a.read).length;

  Future<void> init() async {
    if (!_initialized) {
      _initialized = true;
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'onAiAlertsUpdated') {
          await refresh();
        } else if (call.method == 'openAiNotificationsDrawer') {
          await refresh();
          onOpenDrawerRequested?.call();
        } else if (call.method == 'onVoicePartial') {
          final txt = call.arguments as String?;
          if (txt != null) onVoicePartial?.call(txt);
        } else if (call.method == 'onVoiceError') {
          onVoiceError?.call(call.arguments as int?);
        } else if (call.method == 'onVoiceRms') {
          final v = (call.arguments as num?)?.toDouble();
          if (v != null) onVoiceRms?.call(v);
        } else if (call.method == 'onVoiceState') {
          final active = call.arguments as bool?;
          if (active != null) onVoiceState?.call(active);
        } else if (call.method == 'onCompanionBrowserEvent') {
          final raw = call.arguments as Map?;
          if (raw != null) onCompanionBrowserEvent?.call(raw);
        }
      });
    }
    await refresh();
    await requestStartupPermissions();
    try {
      final shouldOpen =
          await _channel.invokeMethod<bool>('consumeOpenAlertsIntent') ?? false;
      if (shouldOpen) {
        onOpenDrawerRequested?.call();
      }
    } on MissingPluginException {
      // Headless / test environment.
    } catch (_) {}
  }

  /// Requests all required runtime permissions (`POST_NOTIFICATIONS` + Gallery
  /// media permissions) automatically right after app install/startup.
  Future<void> requestStartupPermissions() async {
    if (_startupPermsRequested) return;
    _startupPermsRequested = true;
    try {
      final res = await _channel.invokeMethod<Map<Object?, Object?>>(
        'requestRequiredPermissions',
      );
      if (res != null) {
        final notifOk = res['notification'] as bool?;
        if (notifOk != null) {
          _settings = _settings.copyWith(notificationPermission: notifOk);
          notifyListeners();
        }
      }
    } on MissingPluginException {
      // Headless / test environment.
    } catch (_) {}
  }

  Future<void> refresh() async {
    try {
      final rawSettings = await _channel.invokeMethod<Map<Object?, Object?>>(
        'getAiAlertSettings',
      );
      if (rawSettings != null) {
        _settings = AiAlertSettings.fromMap(rawSettings);
      }
      final rawList = await _channel.invokeMethod<List<Object?>>('getAiAlerts');
      if (rawList != null) {
        _alerts = rawList
            .whereType<Map<Object?, Object?>>()
            .map(AiAlertItem.fromMap)
            .toList(growable: false);
      }
      notifyListeners();
    } on MissingPluginException {
      // Keep in-memory state in tests.
    } catch (_) {}
  }

  Future<bool> requestPermission() async {
    try {
      final granted =
          await _channel.invokeMethod<bool>('requestNotificationPermission') ??
          true;
      _settings = _settings.copyWith(notificationPermission: granted);
      notifyListeners();
      return granted;
    } on MissingPluginException {
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> updateSettings({
    bool? alertsEnabled,
    String? repeatMode,
    bool? overrideDndAlarm,
  }) async {
    _settings = _settings.copyWith(
      alertsEnabled: alertsEnabled,
      repeatMode: repeatMode,
      overrideDndAlarm: overrideDndAlarm,
    );
    notifyListeners();
    try {
      final updated = await _channel.invokeMethod<Map<Object?, Object?>>(
        'setAiAlertSettings',
        <String, Object?>{
          if (alertsEnabled != null) 'alertsEnabled': alertsEnabled,
          if (repeatMode != null) 'repeatMode': repeatMode,
          if (overrideDndAlarm != null) 'overrideDndAlarm': overrideDndAlarm,
        },
      );
      if (updated != null) {
        _settings = AiAlertSettings.fromMap(updated);
        notifyListeners();
      }
    } on MissingPluginException {
      // In-memory state already updated.
    } catch (_) {}
  }

  Future<void> triggerAlert({
    required String type,
    String title = '',
    String body = '',
  }) async {
    final normType = type == 'question' ? 'question' : 'apk_ready';
    final resolvedTitle = title.isNotEmpty
        ? title
        : (normType == 'question'
              ? 'AI Question · आपका जवाब चाहिए'
              : 'APK & AI Task Ready · इंस्टॉल तैयार है');
    final resolvedBody = body.isNotEmpty
        ? body
        : (normType == 'question'
              ? 'AI आपके इनपुट/सवाल पर रुका हुआ है — कृपया ऐप या चैट देखें।'
              : 'नया BAD GYM APK डाउनलोड/इंस्टॉल होकर तैयार है।');

    _alerts = <AiAlertItem>[
      AiAlertItem(
        id: 'local_${DateTime.now().millisecondsSinceEpoch}_${_alerts.length}',
        type: normType,
        title: resolvedTitle,
        body: resolvedBody,
        timestampMs: DateTime.now().millisecondsSinceEpoch,
        ringerMode: _settings.ringerMode,
        read: false,
        overrideUsed: _settings.overrideDndAlarm,
      ),
      ..._alerts,
    ];
    notifyListeners();

    try {
      await _channel.invokeMethod<void>('triggerAiAlert', <String, Object?>{
        'type': normType,
        'title': resolvedTitle,
        'body': resolvedBody,
      });
      await refresh();
    } on MissingPluginException {
      // Keep optimistic in-memory entry in headless/test hosts.
    } catch (_) {}
  }

  Future<void> dismissActive() async {
    try {
      await _channel.invokeMethod<void>('dismissAiAlerts');
    } on MissingPluginException {
      // No-op in tests.
    } catch (_) {}
  }

  Future<void> markAllRead() async {
    _alerts = [for (final a in _alerts) a.copyWith(read: true)];
    notifyListeners();
    try {
      await _channel.invokeMethod<void>('markAiAlertsRead');
    } on MissingPluginException {
      // In-memory already updated.
    } catch (_) {}
  }

  Future<void> clearAlerts() async {
    _alerts = const <AiAlertItem>[];
    notifyListeners();
    try {
      await _channel.invokeMethod<void>('clearAiAlerts');
    } on MissingPluginException {
      // In-memory already cleared.
    } catch (_) {}
  }

  /// Synchronous in-memory reset for widget test teardown without pending platform calls.
  @visibleForTesting
  void resetForTest() {
    _alerts = const <AiAlertItem>[];
    _settings = const AiAlertSettings();
    _startupPermsRequested = false;
    notifyListeners();
  }
}
