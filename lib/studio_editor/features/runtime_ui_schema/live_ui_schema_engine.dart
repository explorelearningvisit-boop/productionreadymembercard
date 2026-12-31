import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

/// Programmable interactive chip/action rendered inside [LiveSchemaDock] without
/// recompiling Dart code. Edits saved to `/sdcard/Download/BADGYM_ASSETS_INBOX/
/// live_ui_schema.json` apply instantaneously at runtime and can be baked back
/// into native Dart constants later via `tool/export_schema_to_dart.py`.
@immutable
class SchemaCustomWidgetSpec {
  const SchemaCustomWidgetSpec({
    required this.id,
    required this.label,
    required this.actionOp,
    this.payload = const <String, dynamic>{},
    this.accentHex = 0xFF38BDF8,
    this.kind = 'chip',
  });

  final String id;
  final String label;
  final String actionOp; // dp_edit | ui_action | ui_schema | self_test
  final Map<String, dynamic> payload;
  final int accentHex;
  final String kind;

  factory SchemaCustomWidgetSpec.fromJson(Map<String, dynamic> json) {
    final rawHex = json['accentHex'];
    int parsedHex = 0xFF38BDF8;
    if (rawHex is int) {
      parsedHex = rawHex;
    } else if (rawHex is String && rawHex.trim().isNotEmpty) {
      final clean = rawHex.trim().replaceFirst('#', '').replaceFirst('0x', '');
      parsedHex =
          int.tryParse(clean.length == 6 ? 'FF$clean' : clean, radix: 16) ??
          0xFF38BDF8;
    }
    return SchemaCustomWidgetSpec(
      id: (json['id'] ?? 'schema_btn').toString(),
      label: (json['label'] ?? 'Action').toString(),
      actionOp: (json['actionOp'] ?? 'ui_action').toString(),
      payload: json['payload'] is Map
          ? Map<String, dynamic>.from(json['payload'] as Map)
          : const <String, dynamic>{},
      accentHex: parsedHex,
      kind: (json['kind'] ?? 'chip').toString(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'label': label,
    'actionOp': actionOp,
    'payload': payload,
    'accentHex': accentHex,
    'kind': kind,
  };
}

/// Mobile-saved Runtime UI Schema Engine (`live_ui_schema.json`).
///
/// Allows AI programs & Termux/bridge scripts to reshape Studio toolbars,
/// theme gradients, cursor card geometry, active plugged vision model, and
/// live floating programmable buttons **directly on phone with ZERO APK rebuild**,
/// then export finalized schema values into Dart code when ready.
class LiveUiSchemaEngine extends ChangeNotifier {
  LiveUiSchemaEngine._();
  static final LiveUiSchemaEngine instance = LiveUiSchemaEngine._();

  static const String kSharedSchemaPath =
      '/sdcard/Download/BADGYM_ASSETS_INBOX/live_ui_schema.json';

  String _topBarTitle = 'Studio';
  int? _topBarStartHex;
  int? _topBarEndHex;
  double _topBarHeight = 36.0;
  bool _showDragBar = true;
  bool _showRightRail = true;
  bool _showOmnibar = true;
  String _managerTitle = 'AI MANAGER';
  String _defaultVisionModel = 'opencode/nemotron-3.5-super-vl-free';
  double _cursorCardRadius = 5.0;
  double _cursorCardMaxHeight = 74.0;
  bool _customDockVisible = false;
  String _customDockTitle = 'Live Schema';
  double _customDockDx = 12.0;
  double _customDockDy = 122.0;
  List<SchemaCustomWidgetSpec> _customWidgets = <SchemaCustomWidgetSpec>[];
  String _lastUpdatedBy = 'default';
  int _schemaRevision = 1;
  String? _persistedPath;

  String get topBarTitle => _topBarTitle;
  int? get topBarStartHex => _topBarStartHex;
  int? get topBarEndHex => _topBarEndHex;
  double get topBarHeight => _topBarHeight;
  bool get showDragBar => _showDragBar;
  bool get showRightRail => _showRightRail;
  bool get showOmnibar => _showOmnibar;
  String get managerTitle => _managerTitle;
  String get defaultVisionModel => _defaultVisionModel;
  double get cursorCardRadius => _cursorCardRadius;
  double get cursorCardMaxHeight => _cursorCardMaxHeight;
  bool get customDockVisible => _customDockVisible;
  String get customDockTitle => _customDockTitle;
  double get customDockDx => _customDockDx;
  double get customDockDy => _customDockDy;
  List<SchemaCustomWidgetSpec> get customWidgets =>
      List<SchemaCustomWidgetSpec>.unmodifiable(_customWidgets);
  String get lastUpdatedBy => _lastUpdatedBy;
  int get schemaRevision => _schemaRevision;
  String? get persistedPath => _persistedPath;

  static bool get _isTestBinding {
    try {
      return WidgetsBinding.instance.runtimeType.toString().contains(
        'TestWidgetsFlutterBinding',
      );
    } catch (_) {
      return true;
    }
  }

  static int? _parseOptionalColor(dynamic raw) {
    if (raw == null) return null;
    if (raw is int) return raw;
    if (raw is String && raw.trim().isNotEmpty) {
      final clean = raw.trim().replaceFirst('#', '').replaceFirst('0x', '');
      return int.tryParse(clean.length == 6 ? 'FF$clean' : clean, radix: 16);
    }
    return null;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'schemaVersion': 1,
    'revision': _schemaRevision,
    'updatedBy': _lastUpdatedBy,
    'persistedPath': _persistedPath ?? kSharedSchemaPath,
    'topBarTitle': _topBarTitle,
    'topBarStartHex': _topBarStartHex,
    'topBarEndHex': _topBarEndHex,
    'topBarHeight': _topBarHeight,
    'showDragBar': _showDragBar,
    'showRightRail': _showRightRail,
    'showOmnibar': _showOmnibar,
    'managerTitle': _managerTitle,
    'defaultVisionModel': _defaultVisionModel,
    'cursorCardRadius': _cursorCardRadius,
    'cursorCardMaxHeight': _cursorCardMaxHeight,
    'customDockVisible': _customDockVisible,
    'customDockTitle': _customDockTitle,
    'customDockDx': _customDockDx,
    'customDockDy': _customDockDy,
    'customWidgets': _customWidgets.map((w) => w.toJson()).toList(),
  };

  /// Merges [patch] into active runtime schema, persists to phone storage,
  /// and triggers immediate UI re-render.
  Future<Map<String, dynamic>> applyPatch(
    Map<String, dynamic> patch, {
    bool persist = true,
  }) async {
    if (patch.containsKey('topBarTitle')) {
      final t = patch['topBarTitle']?.toString().trim() ?? '';
      if (t.isNotEmpty) _topBarTitle = t;
    }
    if (patch.containsKey('topBarStartHex')) {
      _topBarStartHex = _parseOptionalColor(patch['topBarStartHex']);
    }
    if (patch.containsKey('topBarEndHex')) {
      _topBarEndHex = _parseOptionalColor(patch['topBarEndHex']);
    }
    if (patch['topBarHeight'] is num) {
      _topBarHeight = (patch['topBarHeight'] as num).toDouble().clamp(
        28.0,
        56.0,
      );
    }
    if (patch['showDragBar'] is bool) {
      _showDragBar = patch['showDragBar'] as bool;
    }
    if (patch['showRightRail'] is bool) {
      _showRightRail = patch['showRightRail'] as bool;
    }
    if (patch['showOmnibar'] is bool) {
      _showOmnibar = patch['showOmnibar'] as bool;
    }
    if (patch.containsKey('managerTitle')) {
      final m = patch['managerTitle']?.toString().trim() ?? '';
      if (m.isNotEmpty) _managerTitle = m;
    }
    if (patch.containsKey('defaultVisionModel')) {
      final v = patch['defaultVisionModel']?.toString().trim() ?? '';
      if (v.isNotEmpty) _defaultVisionModel = v;
    }
    if (patch['cursorCardRadius'] is num) {
      _cursorCardRadius = (patch['cursorCardRadius'] as num).toDouble().clamp(
        0.0,
        20.0,
      );
    }
    if (patch['cursorCardMaxHeight'] is num) {
      _cursorCardMaxHeight = (patch['cursorCardMaxHeight'] as num)
          .toDouble()
          .clamp(42.0, 120.0);
    }
    if (patch['customDockVisible'] is bool) {
      _customDockVisible = patch['customDockVisible'] as bool;
    }
    if (patch.containsKey('customDockTitle')) {
      final dt = patch['customDockTitle']?.toString().trim() ?? '';
      if (dt.isNotEmpty) _customDockTitle = dt;
    }
    if (patch['customDockDx'] is num) {
      _customDockDx = (patch['customDockDx'] as num).toDouble().clamp(
        4.0,
        320.0,
      );
    }
    if (patch['customDockDy'] is num) {
      _customDockDy = (patch['customDockDy'] as num).toDouble().clamp(
        40.0,
        700.0,
      );
    }
    if (patch['customWidgets'] is List) {
      _customWidgets = (patch['customWidgets'] as List)
          .whereType<Map>()
          .map(
            (m) =>
                SchemaCustomWidgetSpec.fromJson(Map<String, dynamic>.from(m)),
          )
          .toList(growable: false);
      if (_customWidgets.isNotEmpty &&
          !patch.containsKey('customDockVisible')) {
        _customDockVisible = true;
      }
    }
    _lastUpdatedBy = (patch['updatedBy'] ?? 'runtime_program').toString();
    _schemaRevision++;
    if (persist) {
      await saveToDisk();
    }
    notifyListeners();
    return <String, dynamic>{'ok': true, 'schema': toJson()};
  }

  void moveCustomDock(double dx, double dy) {
    _customDockDx = dx.clamp(4.0, 320.0);
    _customDockDy = dy.clamp(40.0, 700.0);
    notifyListeners();
  }

  Future<void> reset({bool persist = true}) async {
    _topBarTitle = 'Studio';
    _topBarStartHex = null;
    _topBarEndHex = null;
    _topBarHeight = 36.0;
    _showDragBar = true;
    _showRightRail = true;
    _showOmnibar = true;
    _managerTitle = 'AI MANAGER';
    _defaultVisionModel = 'opencode/nemotron-3.5-super-vl-free';
    _cursorCardRadius = 5.0;
    _cursorCardMaxHeight = 74.0;
    _customDockVisible = false;
    _customDockTitle = 'Live Schema';
    _customDockDx = 12.0;
    _customDockDy = 122.0;
    _customWidgets = <SchemaCustomWidgetSpec>[];
    _lastUpdatedBy = 'reset';
    _schemaRevision++;
    if (persist) {
      await saveToDisk();
    }
    notifyListeners();
  }

  Future<File?> _resolveWritableFile([File? override]) async {
    if (override != null) return override;
    if (_isTestBinding) return null;
    try {
      final shared = File(kSharedSchemaPath);
      await shared.parent.create(recursive: true);
      return shared;
    } catch (_) {
      try {
        final dir = await getApplicationDocumentsDirectory();
        return File('${dir.path}/live_ui_schema.json');
      } catch (_) {
        return null;
      }
    }
  }

  Future<bool> saveToDisk([File? override]) async {
    final target = await _resolveWritableFile(override);
    if (target == null) return false;
    try {
      await target.writeAsString(
        const JsonEncoder.withIndent('  ').convert(toJson()),
      );
      _persistedPath = target.path;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> loadFromDisk([File? override]) async {
    if (override == null && _isTestBinding) return false;
    final candidates = <File>[
      if (override != null) override,
      File(kSharedSchemaPath),
    ];
    if (!_isTestBinding) {
      try {
        final dir = await getApplicationDocumentsDirectory();
        candidates.add(File('${dir.path}/live_ui_schema.json'));
      } catch (_) {}
    }
    for (final f in candidates) {
      try {
        if (!await f.exists()) continue;
        final decoded = jsonDecode(await f.readAsString());
        if (decoded is Map) {
          await applyPatch(Map<String, dynamic>.from(decoded), persist: false);
          _persistedPath = f.path;
          return true;
        }
      } catch (_) {}
    }
    return false;
  }
}
