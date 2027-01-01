import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Connected device entry tracked across the Studio <-> User mobile fleet.
class FleetDeviceInfo {
  const FleetDeviceInfo({
    required this.deviceId,
    required this.edition,
    required this.ip,
    required this.appVersion,
    required this.lastSeenMs,
  });

  final String deviceId;
  final String edition; // 'STUDIO' or 'USER'
  final String ip;
  final String appVersion;
  final int lastSeenMs;

  bool get isOnline =>
      DateTime.now().millisecondsSinceEpoch - lastSeenMs < 180000;

  Map<String, dynamic> toJson() => {
    'deviceId': deviceId,
    'edition': edition,
    'ip': ip,
    'appVersion': appVersion,
    'lastSeenMs': lastSeenMs,
  };

  static FleetDeviceInfo? fromJson(Map<String, dynamic> json) {
    final id = json['deviceId']?.toString().trim() ?? '';
    if (id.isEmpty) return null;
    return FleetDeviceInfo(
      deviceId: id,
      edition: json['edition']?.toString().trim().isNotEmpty == true
          ? json['edition'].toString().trim()
          : 'USER',
      ip: json['ip']?.toString().trim().isNotEmpty == true
          ? json['ip'].toString().trim()
          : 'unknown',
      appVersion: json['appVersion']?.toString().trim().isNotEmpty == true
          ? json['appVersion'].toString().trim()
          : '1.0.5',
      lastSeenMs:
          (json['lastSeenMs'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
    );
  }
}

/// Real-time multi-phone design push, global SSE listener, LAN HTTP relay, and
/// connected User-device fleet tracker for BAD GYM Studio & User editions.
class FleetSyncService extends ChangeNotifier {
  FleetSyncService._();

  static final FleetSyncService instance = FleetSyncService._();

  static const String defaultChannelId = 'badgym-fleet-v1';
  static const int defaultLanPort = 8766;
  static const int maxChunkChars = 3200;

  /// Optional live asset resolver used by LAN HTTP server `/asset?path=...`
  /// and auto-push serializer so custom uploaded images move with live edits.
  Future<String> Function(String rawSpecJson)? resolvePushPayload;

  static bool get isFlutterTestEnv =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  String _deviceId = '';
  bool _isUserEdition = false;
  String _appVersion = '1.0.5+261';
  String _channelId = defaultChannelId;
  String _localIp = 'discovering';
  bool _autoPushOnEdit = true;
  bool _initialized = false;
  bool _pushing = false;
  bool _sseConnected = false;
  int _lastPushMs = 0;
  int _lastAppliedTs = 0;
  int _pushCount = 0;
  int _receiveCount = 0;
  String _lastStatus = 'Ready';
  String _lastPushedSpecJson = '';
  String? _queuedSpecToPush;
  String _queuedReason = 'manual';
  String _manualStudioUrl = '';
  String _githubRepo = 'explorelearningvisit-boop/productionreadymembercard';
  String _githubBranch = 'grok/purple-neon-member-dashboard';
  String _githubPat = '';

  HttpServer? _lanServer;
  int _lanPort = 0;
  http.Client? _sseClient;
  StreamSubscription<String>? _sseSub;
  Timer? _heartbeatTimer;
  Timer? _autoPushDebounce;
  Timer? _sseReconnectTimer;

  final Map<String, FleetDeviceInfo> _devices = {};
  final Map<String, _PendingChunkGroup> _pendingChunks = {};

  void Function(String specJson)? onRemoteSpecReceived;
  Future<bool> Function(HttpRequest req)? onAgentHttpRequest;

  String get deviceId {
    if (_deviceId.isEmpty) {
      _deviceId = _generateDeviceId(isUser: _isUserEdition);
    }
    return _deviceId;
  }

  String get shortDeviceId {
    final full = deviceId;
    if (full.startsWith('BADGYM-')) {
      return full.substring(7);
    }
    return full.length > 8 ? full.substring(full.length - 8) : full;
  }

  bool get isUserEdition => _isUserEdition;
  String get editionLabel => _isUserEdition ? 'USER' : 'STUDIO';
  String get channelId => _channelId;
  String get localIp => _localIp;
  int get lanPort => _lanPort;
  bool get autoPushOnEdit => _autoPushOnEdit;
  bool get isPushing => _pushing;
  bool get sseConnected => _sseConnected;
  int get lastPushMs => _lastPushMs;
  int get lastAppliedTs => _lastAppliedTs;
  int get pushCount => _pushCount;
  int get receiveCount => _receiveCount;
  String get lastStatus => _lastStatus;

  List<FleetDeviceInfo> get connectedDevices {
    final list = _devices.values.toList()
      ..sort((a, b) => b.lastSeenMs.compareTo(a.lastSeenMs));
    return List.unmodifiable(list);
  }

  int get onlineUserCount =>
      _devices.values.where((d) => d.edition == 'USER' && d.isOnline).length;

  static String sanitizeChannelId(String raw) {
    final cleaned = raw
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_-]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (cleaned.length < 4) return defaultChannelId;
    return cleaned.length > 48 ? cleaned.substring(0, 48) : cleaned;
  }

  static String _generateDeviceId({required bool isUser}) {
    final rng = Random();
    const hex = '0123456789ABCDEF';
    final suffix = List.generate(4, (_) => hex[rng.nextInt(16)]).join();
    return isUser ? 'BADGYM-USR-$suffix' : 'BADGYM-STU-$suffix';
  }

  Future<void> init({
    required bool isUserEdition,
    String appVersion = '1.0.5+261',
    void Function(String specJson)? onRemoteSpec,
    bool allowNetworkInTests = false,
  }) async {
    _isUserEdition = isUserEdition;
    _appVersion = appVersion;
    if (onRemoteSpec != null) {
      onRemoteSpecReceived = onRemoteSpec;
    }

    if (!_initialized) {
      await _loadIdentity();
      _initialized = true;
    } else if (_deviceId.isEmpty ||
        (_isUserEdition && !_deviceId.startsWith('BADGYM-USR-')) ||
        (!_isUserEdition && !_deviceId.startsWith('BADGYM-STU-'))) {
      _deviceId = _generateDeviceId(isUser: _isUserEdition);
      await _saveIdentity();
    }

    await _refreshLocalIp();

    if (isFlutterTestEnv && !allowNetworkInTests) {
      _lastStatus = '$editionLabel • $shortDeviceId ready';
      notifyListeners();
      return;
    }

    if (!_isUserEdition) {
      await _startLanServer();
      _startSseStream(rosterTopic: true);
    } else {
      _startSseStream(rosterTopic: false);
    }

    unawaited(sendHeartbeat());
    unawaited(pollNow());

    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 45), (_) {
      unawaited(sendHeartbeat());
      if (!_isUserEdition) {
        unawaited(refreshRoster());
      }
    });
    notifyListeners();
  }

  Future<void> setChannelId(String rawChannel) async {
    final sanitized = sanitizeChannelId(rawChannel);
    if (sanitized == _channelId) return;
    _channelId = sanitized;
    _devices.clear();
    _pendingChunks.clear();
    await _saveIdentity();
    _lastStatus = 'Channel -> $_channelId';
    notifyListeners();

    if (isFlutterTestEnv) return;
    _stopSseStream();
    _startSseStream(rosterTopic: !_isUserEdition);
    unawaited(sendHeartbeat());
    unawaited(pollNow());
  }

  void setAutoPushOnEdit(bool enabled) {
    if (_autoPushOnEdit == enabled) return;
    _autoPushOnEdit = enabled;
    unawaited(_saveIdentity());
    notifyListeners();
  }

  /// Schedules a debounced remote push whenever Studio saves an edit and
  /// `autoPushOnEdit` is turned on.
  void scheduleAutoPush(String specJson) {
    if (_isUserEdition || !_autoPushOnEdit) return;
    if (isFlutterTestEnv) return;
    _autoPushDebounce?.cancel();
    _autoPushDebounce = Timer(const Duration(milliseconds: 550), () async {
      final enriched = resolvePushPayload != null
          ? await resolvePushPayload!(specJson)
          : specJson;
      unawaited(pushSpecToFleet(enriched, reason: 'auto-edit'));
    });
  }

  /// Compresses and chunks [specJson] into self-contained UTF-8 JSON envelopes
  /// so even large multi-layer Studio designs (with embedded uploaded images)
  /// fit cleanly within `ntfy.sh` body limits.
  static List<String> encodeSpecToEnvelopes(
    String specJson, {
    required String senderId,
    int? timestampMs,
  }) {
    final ts = timestampMs ?? DateTime.now().millisecondsSinceEpoch;
    final compressed = gzip.encode(utf8.encode(specJson));
    final b64 = base64UrlEncode(compressed);
    final totalChunks = (b64.length / maxChunkChars).ceil().clamp(1, 320);
    final msgId = '${ts}_$senderId';

    final out = <String>[];
    for (var i = 0; i < totalChunks; i++) {
      final start = i * maxChunkChars;
      final end = min(b64.length, start + maxChunkChars);
      out.add(
        jsonEncode({
          'v': 2,
          'kind': 'spec',
          'msgId': msgId,
          'idx': i,
          'total': totalChunks,
          'ts': ts,
          'senderId': senderId,
          'mode': 'gz',
          'data': b64.substring(start, end),
        }),
      );
    }
    return out;
  }

  /// Parses an incoming envelope (single or multi-part chunk) and triggers
  /// [onRemoteSpecReceived] once complete and newer than [_lastAppliedTs].
  bool ingestEnvelope(String rawMessage, {bool ignoreSelfSender = true}) {
    if (rawMessage.trim().isEmpty) return false;
    try {
      final decoded = jsonDecode(rawMessage);
      if (decoded is! Map<String, dynamic>) return false;

      if (decoded['kind'] == 'roster') {
        final info = FleetDeviceInfo.fromJson(decoded);
        if (info != null) {
          _devices[info.deviceId] = info;
          notifyListeners();
        }
        return false;
      }

      if (decoded['kind'] != 'spec' || decoded['v'] != 2) return false;
      final senderId = decoded['senderId']?.toString() ?? '';
      if (ignoreSelfSender && senderId == deviceId) return false;

      final ts = (decoded['ts'] as num?)?.toInt() ?? 0;
      if (ts <= _lastAppliedTs) return false;

      final msgId = decoded['msgId']?.toString() ?? '$ts';
      final idx = (decoded['idx'] as num?)?.toInt() ?? 0;
      final total = ((decoded['total'] as num?)?.toInt() ?? 1).clamp(1, 320);
      final chunk = decoded['data']?.toString() ?? '';

      String? fullB64;
      if (total == 1) {
        fullB64 = chunk;
      } else {
        final group = _pendingChunks.putIfAbsent(
          msgId,
          () => _PendingChunkGroup(total: total, ts: ts),
        );
        group.parts[idx] = chunk;
        if (group.parts.length >= group.total) {
          final buf = StringBuffer();
          var complete = true;
          for (var i = 0; i < group.total; i++) {
            final part = group.parts[i];
            if (part == null) {
              complete = false;
              break;
            }
            buf.write(part);
          }
          if (complete) {
            fullB64 = buf.toString();
            _pendingChunks.remove(msgId);
          }
        }
        // Keep map small
        if (_pendingChunks.length > 8) {
          final oldest = _pendingChunks.keys.first;
          _pendingChunks.remove(oldest);
        }
      }

      if (fullB64 == null || fullB64.isEmpty) return false;

      final gzBytes = base64Url.decode(fullB64);
      final rawJson = utf8.decode(gzip.decode(gzBytes));
      final parsed = jsonDecode(rawJson);
      if (parsed is! Map<String, dynamic>) return false;

      _lastAppliedTs = ts;
      _receiveCount++;
      _lastStatus = 'Live spec from $senderId';
      onRemoteSpecReceived?.call(rawJson);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Pushes the active Studio design globally to all listening User mobiles
  /// via cloud `ntfy.sh/<channelId>` AND updates LAN `/sync` server state.
  Future<bool> pushSpecToFleet(
    String specJson, {
    String reason = 'manual',
  }) async {
    var payload = specJson;
    if (resolvePushPayload != null &&
        !payload.contains('"embeddedAssets"') &&
        !isFlutterTestEnv) {
      try {
        payload = await resolvePushPayload!(payload);
      } catch (_) {}
    }
    _lastPushedSpecJson = payload;
    if (_pushing) {
      _queuedSpecToPush = payload;
      _queuedReason = reason;
      _lastStatus = 'Queued latest edit ($reason)...';
      notifyListeners();
      return true;
    }
    _pushing = true;
    notifyListeners();

    var anySent = false;
    try {
      final ts = DateTime.now().millisecondsSinceEpoch;
      final envelopes = encodeSpecToEnvelopes(
        payload,
        senderId: deviceId,
        timestampMs: ts,
      );

      if (!isFlutterTestEnv) {
        final uri = Uri.parse('https://ntfy.sh/$_channelId');
        for (final env in envelopes) {
          final resp = await http
              .post(
                uri,
                headers: const {
                  'Content-Type': 'text/plain; charset=utf-8',
                  'Title': 'BAD GYM Live Sync',
                },
                body: env,
              )
              .timeout(const Duration(seconds: 8));
          if (resp.statusCode >= 200 && resp.statusCode < 300) {
            anySent = true;
          }
        }
      }

      if (anySent || _lanServer != null) {
        _lastPushMs = ts;
        _pushCount++;
        _lastStatus = anySent
            ? 'Pushed to cloud fleet (${envelopes.length}p · $reason)'
            : 'LAN ready on $_localIp:$_lanPort';
      } else {
        _lastStatus = 'Cloud push queued offline';
      }
      return anySent;
    } catch (e) {
      _lastStatus = 'Push error (${e.runtimeType})';
      return false;
    } finally {
      _pushing = false;
      notifyListeners();
      final nextSpec = _queuedSpecToPush;
      if (nextSpec != null && nextSpec.isNotEmpty) {
        final nextReason = _queuedReason;
        _queuedSpecToPush = null;
        unawaited(pushSpecToFleet(nextSpec, reason: '$nextReason-flush'));
      }
    }
  }

  Future<void> sendHeartbeat() async {
    if (isFlutterTestEnv) return;
    await _refreshLocalIp();
    final now = DateTime.now().millisecondsSinceEpoch;
    final info = FleetDeviceInfo(
      deviceId: deviceId,
      edition: editionLabel,
      ip: _localIp,
      appVersion: _appVersion,
      lastSeenMs: now,
    );
    _devices[deviceId] = info;

    final body = jsonEncode({'kind': 'roster', ...info.toJson()});
    try {
      await http
          .post(
            Uri.parse('https://ntfy.sh/$_channelId-roster'),
            headers: const {'Content-Type': 'text/plain; charset=utf-8'},
            body: body,
          )
          .timeout(const Duration(seconds: 6));
    } catch (_) {}
    notifyListeners();
  }

  Future<void> refreshRoster() async {
    if (isFlutterTestEnv) return;
    try {
      final resp = await http
          .get(
            Uri.parse(
              'https://ntfy.sh/$_channelId-roster/json?poll=1&since=30m',
            ),
          )
          .timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        for (final line in LineSplitter.split(resp.body)) {
          _handleNtfyLine(line, ignoreSelf: false);
        }
      }
    } catch (_) {}
  }

  String get manualStudioUrl => _manualStudioUrl;
  String get githubRepo => _githubRepo;
  String get githubBranch => _githubBranch;
  bool get hasGithubPat => _githubPat.isNotEmpty;

  Future<void> setManualStudioUrl(String rawUrl) async {
    _manualStudioUrl = rawUrl.trim();
    await _saveIdentity();
    notifyListeners();
  }

  Future<void> configureGithubSync({
    String? repo,
    String? branch,
    String? pat,
  }) async {
    if (repo != null && repo.trim().isNotEmpty) _githubRepo = repo.trim();
    if (branch != null && branch.trim().isNotEmpty) {
      _githubBranch = branch.trim();
    }
    if (pat != null) _githubPat = pat.trim();
    await _saveIdentity();
    notifyListeners();
  }

  Future<bool> _pullFromLanPeer(String baseUrl) async {
    if (isFlutterTestEnv || baseUrl.isEmpty) return false;
    try {
      final clean = baseUrl.endsWith('/')
          ? baseUrl.substring(0, baseUrl.length - 1)
          : baseUrl;
      final url = clean.startsWith('http') ? clean : 'http://$clean';
      final uri = Uri.parse('$url/sync');
      final resp = await http
          .get(uri)
          .timeout(const Duration(milliseconds: 1400));
      if (resp.statusCode == 200) {
        final obj = jsonDecode(resp.body);
        if (obj is Map<String, dynamic>) {
          final ts = (obj['ts'] as num?)?.toInt() ?? 0;
          final spec = obj['spec']?.toString() ?? '';
          final sender = obj['deviceId']?.toString() ?? 'studio-lan';
          if (spec.isNotEmpty && ts > _lastAppliedTs) {
            _lastAppliedTs = ts;
            _receiveCount++;
            _lastStatus = 'LAN Live from $sender';
            onRemoteSpecReceived?.call(spec);
            notifyListeners();
            return true;
          }
        }
      }
    } catch (_) {}
    return false;
  }

  Future<({bool ok, String message})> pushDesignToGitHub(
    String designJson, {
    String filePath = 'assets/studio_default_design.json',
    String commitMessage = 'studio: live design update from mobile',
  }) async {
    if (_githubPat.trim().isEmpty) {
      return (
        ok: false,
        message: 'GitHub PAT missing — enter token in Sync settings first',
      );
    }
    if (isFlutterTestEnv) {
      return (ok: false, message: 'Skipped in test env');
    }
    try {
      final apiUrl = Uri.parse(
        'https://api.github.com/repos/$_githubRepo/contents/$filePath',
      );
      final headers = {
        'Authorization': 'Bearer $_githubPat',
        'Accept': 'application/vnd.github+json',
        'Content-Type': 'application/json',
      };
      String? existingSha;
      final getResp = await http
          .get(
            apiUrl.replace(queryParameters: {'ref': _githubBranch}),
            headers: headers,
          )
          .timeout(const Duration(seconds: 10));
      if (getResp.statusCode == 200) {
        final body = jsonDecode(getResp.body);
        if (body is Map<String, dynamic>) {
          existingSha = body['sha']?.toString();
        }
      }
      final putBody = jsonEncode({
        'message': commitMessage,
        'branch': _githubBranch,
        'content': base64Encode(utf8.encode(designJson)),
        if (existingSha != null) 'sha': existingSha,
      });
      final putResp = await http
          .put(apiUrl, headers: headers, body: putBody)
          .timeout(const Duration(seconds: 14));
      if (putResp.statusCode == 200 || putResp.statusCode == 201) {
        _lastStatus = 'GitHub pushed ($_githubBranch)';
        notifyListeners();
        return (ok: true, message: 'Design pushed to $_githubRepo ($filePath)');
      }
      return (
        ok: false,
        message: 'GitHub API ${putResp.statusCode}: ${putResp.body}',
      );
    } catch (e) {
      return (ok: false, message: 'GitHub push error: $e');
    }
  }

  Future<bool> pollNow() async {
    if (isFlutterTestEnv) return false;
    var applied = false;
    try {
      await refreshRoster();
      if (_isUserEdition) {
        if (_manualStudioUrl.isNotEmpty) {
          if (await _pullFromLanPeer(_manualStudioUrl)) {
            applied = true;
          }
        }
        for (final d in _devices.values) {
          if (d.edition == 'STUDIO' &&
              d.isOnline &&
              d.ip != 'unknown' &&
              d.ip != 'discovering') {
            if (await _pullFromLanPeer('${d.ip}:$defaultLanPort')) {
              applied = true;
              break;
            }
          }
        }
        final resp = await http
            .get(Uri.parse('https://ntfy.sh/$_channelId/json?poll=1&since=24h'))
            .timeout(const Duration(seconds: 8));
        if (resp.statusCode == 200) {
          for (final line in LineSplitter.split(resp.body)) {
            if (_handleNtfyLine(line, ignoreSelf: true)) {
              applied = true;
            }
          }
        }
      }
    } catch (_) {}
    return applied;
  }

  void _startSseStream({required bool rosterTopic}) {
    if (isFlutterTestEnv) return;
    _stopSseStream();
    final topic = rosterTopic ? '$_channelId-roster' : _channelId;
    final uri = Uri.parse('https://ntfy.sh/$topic/sse?since=10m');
    final client = http.Client();
    _sseClient = client;
    _sseConnected = false;

    unawaited(() async {
      try {
        final req = http.Request('GET', uri);
        final streamed = await client
            .send(req)
            .timeout(const Duration(seconds: 12));
        if (streamed.statusCode != 200) {
          _scheduleSseReconnect(rosterTopic: rosterTopic);
          return;
        }
        _sseConnected = true;
        notifyListeners();
        _sseSub = streamed.stream
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen(
              (line) {
                if (line.startsWith('data:')) {
                  final jsonPart = line.substring(5).trim();
                  _handleNtfyLine(jsonPart, ignoreSelf: !rosterTopic);
                }
              },
              onError: (_) {
                _sseConnected = false;
                notifyListeners();
                _scheduleSseReconnect(rosterTopic: rosterTopic);
              },
              onDone: () {
                _sseConnected = false;
                notifyListeners();
                _scheduleSseReconnect(rosterTopic: rosterTopic);
              },
              cancelOnError: true,
            );
      } catch (_) {
        _sseConnected = false;
        notifyListeners();
        _scheduleSseReconnect(rosterTopic: rosterTopic);
      }
    }());
  }

  void _scheduleSseReconnect({required bool rosterTopic}) {
    if (isFlutterTestEnv) return;
    _sseReconnectTimer?.cancel();
    _sseReconnectTimer = Timer(const Duration(seconds: 10), () {
      _startSseStream(rosterTopic: rosterTopic);
    });
  }

  void _stopSseStream() {
    _sseReconnectTimer?.cancel();
    _sseSub?.cancel();
    _sseSub = null;
    _sseClient?.close();
    _sseClient = null;
    _sseConnected = false;
  }

  bool _handleNtfyLine(String line, {required bool ignoreSelf}) {
    if (line.trim().isEmpty) return false;
    try {
      final obj = jsonDecode(line);
      if (obj is! Map<String, dynamic>) return false;
      if (obj['event'] != 'message') return false;
      final msg = obj['message']?.toString();
      if (msg == null || msg.isEmpty) return false;
      return ingestEnvelope(msg, ignoreSelfSender: ignoreSelf);
    } catch (_) {
      return false;
    }
  }

  Future<void> _startLanServer() async {
    if (_lanServer != null || isFlutterTestEnv) return;
    try {
      HttpServer server;
      try {
        server = await HttpServer.bind(
          InternetAddress.anyIPv4,
          defaultLanPort,
          shared: true,
        );
      } catch (_) {
        server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
      }
      _lanServer = server;
      _lanPort = server.port;
      server.listen((req) async {
        req.response.headers.set('Access-Control-Allow-Origin', '*');
        if (req.uri.path.startsWith('/agent/')) {
          final isLoopback =
              req.connectionInfo?.remoteAddress.isLoopback ?? false;
          if (!isLoopback || _isUserEdition) {
            req.response.statusCode = HttpStatus.forbidden;
            req.response.headers.contentType = ContentType.json;
            req.response.write(
              jsonEncode({'ok': false, 'error': 'Loopback Studio required'}),
            );
            await req.response.close();
            return;
          }
          final handler = onAgentHttpRequest;
          if (handler != null && await handler(req)) {
            return;
          }
        }
        if (req.uri.path == '/sync') {
          req.response.headers.contentType = ContentType.json;
          req.response.write(
            jsonEncode({
              'deviceId': deviceId,
              'ts': _lastPushMs,
              'spec': _lastPushedSpecJson,
            }),
          );
          await req.response.close();
          return;
        }
        if (req.uri.path == '/asset') {
          final rawPath = req.uri.queryParameters['path']?.trim() ?? '';
          if (rawPath.isNotEmpty) {
            final file = File(rawPath);
            if (await file.exists()) {
              req.response.headers.contentType = ContentType.binary;
              await req.response.addStream(file.openRead());
              await req.response.close();
              return;
            }
          }
          req.response.statusCode = HttpStatus.notFound;
          await req.response.close();
          return;
        }
        if (req.uri.path == '/heartbeat' && req.method == 'POST') {
          final body = await utf8.decoder.bind(req).join();
          ingestEnvelope(body, ignoreSelfSender: false);
          req.response.write('ok');
          await req.response.close();
          return;
        }
        req.response.headers.contentType = ContentType.json;
        req.response.write(
          jsonEncode({
            'edition': editionLabel,
            'deviceId': deviceId,
            'ip': _localIp,
            'port': _lanPort,
            'channel': _channelId,
            'devices': _devices.values.map((d) => d.toJson()).toList(),
          }),
        );
        await req.response.close();
      });
    } catch (_) {}
  }

  Future<void> _refreshLocalIp() async {
    try {
      final ifaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      String? fallback;
      for (final iface in ifaces) {
        for (final addr in iface.addresses) {
          final ip = addr.address;
          if (ip.startsWith('192.168.') ||
              ip.startsWith('10.') ||
              ip.startsWith('172.')) {
            _localIp = ip;
            return;
          }
          fallback ??= ip;
        }
      }
      if (fallback != null) {
        _localIp = fallback;
      }
    } catch (_) {}
  }

  Future<void> _loadIdentity() async {
    try {
      final dir = await getApplicationSupportDirectory();
      final f = File('${dir.path}/badgym_fleet_identity.json');
      if (await f.exists()) {
        final obj = jsonDecode(await f.readAsString());
        if (obj is Map<String, dynamic>) {
          final savedId = obj['deviceId']?.toString() ?? '';
          final prefix = _isUserEdition ? 'BADGYM-USR-' : 'BADGYM-STU-';
          if (savedId.startsWith(prefix)) {
            _deviceId = savedId;
          }
          final ch = obj['channelId']?.toString() ?? '';
          if (ch.isNotEmpty) {
            _channelId = sanitizeChannelId(ch);
          }
          if (obj['autoPush'] is bool) {
            _autoPushOnEdit = obj['autoPush'] as bool;
          }
          if (obj['manualStudioUrl'] is String) {
            _manualStudioUrl = obj['manualStudioUrl'] as String;
          }
          if (obj['githubRepo'] is String &&
              (obj['githubRepo'] as String).isNotEmpty) {
            _githubRepo = obj['githubRepo'] as String;
          }
          if (obj['githubBranch'] is String &&
              (obj['githubBranch'] as String).isNotEmpty) {
            _githubBranch = obj['githubBranch'] as String;
          }
          if (obj['githubPat'] is String) {
            _githubPat = obj['githubPat'] as String;
          }
        }
      }
    } catch (_) {}
    if (_deviceId.isEmpty) {
      _deviceId = _generateDeviceId(isUser: _isUserEdition);
      await _saveIdentity();
    }
  }

  Future<void> _saveIdentity() async {
    try {
      final dir = await getApplicationSupportDirectory();
      final f = File('${dir.path}/badgym_fleet_identity.json');
      await f.writeAsString(
        jsonEncode({
          'deviceId': deviceId,
          'channelId': _channelId,
          'autoPush': _autoPushOnEdit,
          'manualStudioUrl': _manualStudioUrl,
          'githubRepo': _githubRepo,
          'githubBranch': _githubBranch,
          'githubPat': _githubPat,
        }),
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    _autoPushDebounce?.cancel();
    _stopSseStream();
    _lanServer?.close(force: true);
    _lanServer = null;
    super.dispose();
  }
}

class _PendingChunkGroup {
  _PendingChunkGroup({required this.total, required this.ts});

  final int total;
  final int ts;
  final Map<int, String> parts = {};
}
