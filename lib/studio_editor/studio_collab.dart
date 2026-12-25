import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import 'studio_bridge_lint.dart';
import 'studio_controller.dart';

/// Live collaborator presence on the canvas (local teammate, remote phone, or AI).
class StudioCollabPeer {
  const StudioCollabPeer({
    required this.peerId,
    required this.name,
    required this.colorValue,
    this.cursorX = 160.0,
    this.cursorY = 260.0,
    this.status = 'idle',
    this.selectedId,
    this.lastSeenMs = 0,
  });

  final String peerId;
  final String name;
  final int colorValue;
  final double cursorX;
  final double cursorY;

  /// `'idle'`, `'speaking'`, `'editing'`, or `'ai_running'`.
  final String status;
  final String? selectedId;
  final int lastSeenMs;

  bool get isSpeaking => status == 'speaking';

  factory StudioCollabPeer.fromMap(Map<String, dynamic> map) {
    return StudioCollabPeer(
      peerId: (map['peerId'] as String?) ?? '',
      name: (map['name'] as String?) ?? 'Teammate',
      colorValue: (map['colorValue'] as num?)?.toInt() ?? 0xFF38BDF8,
      cursorX: (map['cursorX'] as num?)?.toDouble() ?? 160.0,
      cursorY: (map['cursorY'] as num?)?.toDouble() ?? 260.0,
      status: (map['status'] as String?) ?? 'idle',
      selectedId: map['selectedId'] as String?,
      lastSeenMs: (map['lastSeenMs'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
    'peerId': peerId,
    'name': name,
    'colorValue': colorValue,
    'cursorX': cursorX,
    'cursorY': cursorY,
    'status': status,
    if (selectedId != null) 'selectedId': selectedId,
    'lastSeenMs': lastSeenMs,
  };
}

/// Canva-style Team Change Proposal & Decision Audit entry.
class StudioCollabChange {
  const StudioCollabChange({
    required this.id,
    required this.authorName,
    required this.authorColorValue,
    required this.source,
    required this.targetId,
    required this.summary,
    required this.beforeSpecJson,
    required this.afterSpecJson,
    required this.timestampMs,
    this.voiceTranscript,
    this.decision = 'pending',
    this.decidedBy,
  });

  final String id;
  final String authorName;
  final int authorColorValue;

  /// `'ai'`, `'voice'`, `'manual'`, or `'remote'`.
  final String source;
  final String targetId;
  final String summary;
  final String beforeSpecJson;
  final String afterSpecJson;
  final int timestampMs;
  final String? voiceTranscript;

  /// `'pending'`, `'approved'`, or `'rejected'`.
  final String decision;
  final String? decidedBy;

  StudioCollabChange copyWith({String? decision, String? decidedBy}) {
    return StudioCollabChange(
      id: id,
      authorName: authorName,
      authorColorValue: authorColorValue,
      source: source,
      targetId: targetId,
      summary: summary,
      beforeSpecJson: beforeSpecJson,
      afterSpecJson: afterSpecJson,
      timestampMs: timestampMs,
      voiceTranscript: voiceTranscript,
      decision: decision ?? this.decision,
      decidedBy: decidedBy ?? this.decidedBy,
    );
  }

  factory StudioCollabChange.fromMap(Map<String, dynamic> map) {
    return StudioCollabChange(
      id: (map['id'] as String?) ?? '',
      authorName: (map['authorName'] as String?) ?? 'Teammate',
      authorColorValue:
          (map['authorColorValue'] as num?)?.toInt() ?? 0xFF38BDF8,
      source: (map['source'] as String?) ?? 'remote',
      targetId: (map['targetId'] as String?) ?? 'Canvas',
      summary: (map['summary'] as String?) ?? '',
      beforeSpecJson: (map['beforeSpecJson'] as String?) ?? '{}',
      afterSpecJson: (map['afterSpecJson'] as String?) ?? '{}',
      timestampMs: (map['timestampMs'] as num?)?.toInt() ?? 0,
      voiceTranscript: map['voiceTranscript'] as String?,
      decision: (map['decision'] as String?) ?? 'pending',
      decidedBy: map['decidedBy'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'authorName': authorName,
    'authorColorValue': authorColorValue,
    'source': source,
    'targetId': targetId,
    'summary': summary,
    'beforeSpecJson': beforeSpecJson,
    'afterSpecJson': afterSpecJson,
    'timestampMs': timestampMs,
    if (voiceTranscript != null) 'voiceTranscript': voiceTranscript,
    'decision': decision,
    if (decidedBy != null) 'decidedBy': decidedBy,
  };
}

/// Manages Live AI Hand/Mouse Cursor automation + Canvas Lock/Unlock,
/// Canva-style Team Collaboration Audit & Final Decide workflow, and
/// Multi-Phone Real-Time WebSocket Room Sync (`tool/studio_bridge_server.py`).
class StudioCollabEngine extends ChangeNotifier {
  StudioCollabEngine._();

  static final StudioCollabEngine instance = StudioCollabEngine._();

  final String _localPeerId =
      'peer_${DateTime.now().millisecondsSinceEpoch % 99999}';
  String _localAuthorName = 'Owner';
  int _localAuthorColor = 0xFF22C55E;
  String _roomId = 'badgym-team-1';
  String _syncServerUrl = 'http://127.0.0.1:8765';

  bool _aiLocked = false;
  String _aiLockOwner = '';
  bool _aiCursorVisible = false;
  bool _pinAiCursorVisible = false;
  Offset _aiCursorPos = const Offset(180, 240);
  String _aiCursorLabel = 'AI Ready';
  bool _abortRequested = false;
  bool animateCursorSteps = true;

  WebSocket? _socket;
  bool _syncConnected = false;
  String _syncStatus = 'Offline (Local Team Ready)';
  final Map<String, StudioCollabPeer> _peers = {};
  final List<StudioCollabChange> _auditLog = [];
  String? _previewingChangeId;

  String get localPeerId => _localPeerId;
  String get localAuthorName => _localAuthorName;
  int get localAuthorColor => _localAuthorColor;
  String get roomId => _roomId;
  String get syncServerUrl => _syncServerUrl;

  bool get aiLocked => _aiLocked;
  String get aiLockOwner => _aiLockOwner;
  bool get aiCursorVisible => _aiCursorVisible || _pinAiCursorVisible;
  bool get pinAiCursorVisible => _pinAiCursorVisible;
  Offset get aiCursorPos => _aiCursorPos;
  String get aiCursorLabel => _aiCursorLabel;

  void togglePinAiCursor(LayoutDebugController ctrl) {
    _pinAiCursorVisible = !_pinAiCursorVisible;
    if (_pinAiCursorVisible) {
      moveCursorToTarget(ctrl, ctrl.selectedId);
    } else {
      notifyListeners();
    }
  }

  void moveCursorToTarget(
    LayoutDebugController ctrl,
    String? targetId, {
    String? label,
  }) {
    final rect = targetId != null ? ctrl.rectFor(targetId) : null;
    if (rect != null) {
      _aiCursorPos = rect.center;
    }
    _aiCursorLabel = label ?? '🤖 AI Mouse · ${targetId ?? "Canvas"}';
    notifyListeners();
  }

  bool get syncConnected => _syncConnected;
  String get syncStatus => _syncStatus;
  List<StudioCollabPeer> get peers => _peers.values.toList(growable: false);
  List<StudioCollabChange> get auditLog => List.unmodifiable(_auditLog);
  int get pendingCount =>
      _auditLog.where((c) => c.decision == 'pending').length;
  String? get previewingChangeId => _previewingChangeId;

  void setIdentity({String? authorName, int? colorValue}) {
    if (authorName != null && authorName.trim().isNotEmpty) {
      _localAuthorName = authorName.trim();
    }
    if (colorValue != null) {
      _localAuthorColor = colorValue;
    }
    notifyListeners();
    _sendSocket({
      'type': 'presence',
      'roomId': _roomId,
      'peer': StudioCollabPeer(
        peerId: _localPeerId,
        name: _localAuthorName,
        colorValue: _localAuthorColor,
        status: 'idle',
        lastSeenMs: DateTime.now().millisecondsSinceEpoch,
      ).toMap(),
    });
  }

  void updateSyncConfig({String? serverUrl, String? roomId}) {
    if (serverUrl != null && serverUrl.trim().isNotEmpty) {
      _syncServerUrl = serverUrl.trim();
    }
    if (roomId != null && roomId.trim().isNotEmpty) {
      _roomId = roomId.trim();
    }
    notifyListeners();
  }

  void broadcastVoiceStatus(
    bool speaking, {
    String? transcript,
    String? selectedId,
  }) {
    _sendSocket({
      'type': 'presence',
      'roomId': _roomId,
      'peer': StudioCollabPeer(
        peerId: _localPeerId,
        name: _localAuthorName,
        colorValue: _localAuthorColor,
        status: speaking ? 'speaking' : 'idle',
        selectedId: selectedId,
        lastSeenMs: DateTime.now().millisecondsSinceEpoch,
      ).toMap(),
      if (transcript != null) 'transcript': transcript,
    });
  }

  /// Locks the canvas, visibly moves the AI Mouse/Hand cursor across each
  /// edited target, applies `ops` step-by-step live, logs an auditable
  /// Team Change entry, broadcasts to connected devices, and unlocks cleanly.
  Future<int> executeAnimatedCursorOps(
    LayoutDebugController ctrl,
    List<Map<String, dynamic>> ops, {
    String? authorName,
    String source = 'ai',
    String prompt = '',
    String? voiceTranscript,
    String? summaryOverride,
  }) async {
    if (ops.isEmpty) return 0;

    final actor = authorName ?? '$_localAuthorName · AI';
    final beforeJson = ctrl.exportFullCodeSpecJson();

    _abortRequested = false;
    _aiLocked = true;
    _aiLockOwner = actor;
    _aiCursorVisible = true;
    _aiCursorLabel = 'AI Locking Canvas...';
    notifyListeners();

    _sendSocket({
      'type': 'ai_lock',
      'roomId': _roomId,
      'locked': true,
      'owner': actor,
    });

    var appliedTotal = 0;
    try {
      for (final op in ops) {
        if (_abortRequested) break;
        final targetId = (op['targetId'] as String?) ?? ctrl.selectedId;
        final targetRect = targetId != null ? ctrl.rectFor(targetId) : null;
        final dest =
            targetRect?.center ??
            Offset(
              (ctrl.viewportSize.width * 0.5).clamp(80.0, 320.0),
              (ctrl.viewportSize.height * 0.35).clamp(100.0, 520.0),
            );
        final actionName = (op['op'] as String?) ?? 'edit';
        _aiCursorLabel = 'AI · $actionName -> ${targetId ?? "Canvas"}';

        if (animateCursorSteps) {
          final start = _aiCursorPos;
          for (var step = 1; step <= 4; step++) {
            if (_abortRequested) break;
            final t = step / 4.0;
            _aiCursorPos = Offset.lerp(start, dest, t) ?? dest;
            notifyListeners();
            await Future<void>.delayed(const Duration(milliseconds: 35));
          }
        } else {
          _aiCursorPos = dest;
        }

        if (_abortRequested) break;
        final res = StudioBridgeEngine.applyPatch(ctrl, [op]);
        appliedTotal += (res['appliedCount'] as num?)?.toInt() ?? 0;

        // If the op was a drag/move, also animate cursor sliding along delta!
        if (actionName == 'move' && animateCursorSteps && !_abortRequested) {
          final dx = (op['dx'] as num?)?.toDouble() ?? 0.0;
          final dy = (op['dy'] as num?)?.toDouble() ?? 0.0;
          _aiCursorPos = dest + Offset(dx.clamp(-60, 60), dy.clamp(-60, 60));
          notifyListeners();
          await Future<void>.delayed(const Duration(milliseconds: 35));
        }

        _sendSocket({
          'type': 'presence',
          'roomId': _roomId,
          'peer': StudioCollabPeer(
            peerId: _localPeerId,
            name: actor,
            colorValue: _localAuthorColor,
            cursorX: _aiCursorPos.dx,
            cursorY: _aiCursorPos.dy,
            status: 'ai_running',
            selectedId: targetId,
            lastSeenMs: DateTime.now().millisecondsSinceEpoch,
          ).toMap(),
        });
      }
    } finally {
      _aiLocked = false;
      _aiLockOwner = '';
      _aiCursorVisible = false;
      _aiCursorLabel = _pinAiCursorVisible ? '🤖 AI Mouse Ready' : 'Unlocked';
      _sendSocket({
        'type': 'ai_lock',
        'roomId': _roomId,
        'locked': false,
        'owner': actor,
      });
    }

    if (appliedTotal > 0) {
      final afterJson = ctrl.exportFullCodeSpecJson();
      final primaryTarget =
          (ops.first['targetId'] as String?) ?? ctrl.selectedId ?? 'Canvas';
      final change = StudioCollabChange(
        id: 'chg_${DateTime.now().millisecondsSinceEpoch}_${_auditLog.length}',
        authorName: actor,
        authorColorValue: _localAuthorColor,
        source: voiceTranscript != null ? 'voice' : source,
        targetId: primaryTarget,
        summary:
            summaryOverride ??
            (prompt.isNotEmpty
                ? '$prompt ($appliedTotal ops)'
                : '$appliedTotal AI edits on $primaryTarget'),
        voiceTranscript: voiceTranscript,
        beforeSpecJson: beforeJson,
        afterSpecJson: afterJson,
        timestampMs: DateTime.now().millisecondsSinceEpoch,
      );
      _auditLog.insert(0, change);
      if (_auditLog.length > 40) _auditLog.removeLast();
      _sendSocket({
        'type': 'patch',
        'roomId': _roomId,
        'change': change.toMap(),
      });
    }
    notifyListeners();
    return appliedTotal;
  }

  /// Emergency release if user taps Unlock while AI cursor is moving.
  void unlockCanvas() {
    _abortRequested = true;
    _aiLocked = false;
    _aiLockOwner = '';
    _aiCursorVisible = false;
    _pinAiCursorVisible = false;
    _aiCursorLabel = 'Unlocked by User';
    notifyListeners();
    _sendSocket({
      'type': 'ai_lock',
      'roomId': _roomId,
      'locked': false,
      'owner': _localAuthorName,
    });
  }

  /// Records a manual edit proposal into Team Audit & broadcasts to peers.
  void recordManualProposal(
    LayoutDebugController ctrl, {
    required String targetId,
    required String summary,
    required String beforeSpecJson,
  }) {
    final afterJson = ctrl.exportFullCodeSpecJson();
    final change = StudioCollabChange(
      id: 'man_${DateTime.now().millisecondsSinceEpoch}_${_auditLog.length}',
      authorName: _localAuthorName,
      authorColorValue: _localAuthorColor,
      source: 'manual',
      targetId: targetId,
      summary: summary,
      beforeSpecJson: beforeSpecJson,
      afterSpecJson: afterJson,
      timestampMs: DateTime.now().millisecondsSinceEpoch,
    );
    _auditLog.insert(0, change);
    if (_auditLog.length > 40) _auditLog.removeLast();
    notifyListeners();
    _sendSocket({'type': 'patch', 'roomId': _roomId, 'change': change.toMap()});
  }

  /// Approves a teammate/AI change as final design decision (`approved`).
  void approveChange(String changeId) {
    final idx = _auditLog.indexWhere((c) => c.id == changeId);
    if (idx < 0) return;
    _auditLog[idx] = _auditLog[idx].copyWith(
      decision: 'approved',
      decidedBy: _localAuthorName,
    );
    if (_previewingChangeId == changeId) _previewingChangeId = null;
    notifyListeners();
    _sendSocket({
      'type': 'decision',
      'roomId': _roomId,
      'changeId': changeId,
      'decision': 'approved',
      'decidedBy': _localAuthorName,
    });
  }

  /// Rejects a change and rolls the live workspace back to `beforeSpecJson`.
  void rejectAndRevertChange(LayoutDebugController ctrl, String changeId) {
    final idx = _auditLog.indexWhere((c) => c.id == changeId);
    if (idx < 0) return;
    final target = _auditLog[idx];
    ctrl.importSpecJson(target.beforeSpecJson, restorePages: false);
    _auditLog[idx] = target.copyWith(
      decision: 'rejected',
      decidedBy: _localAuthorName,
    );
    if (_previewingChangeId == changeId) _previewingChangeId = null;
    notifyListeners();
    _sendSocket({
      'type': 'decision',
      'roomId': _roomId,
      'changeId': changeId,
      'decision': 'rejected',
      'decidedBy': _localAuthorName,
      'specJson': target.beforeSpecJson,
    });
  }

  /// Temporarily applies either Before or After snapshot for visual comparison.
  void previewChangeState(
    LayoutDebugController ctrl,
    String changeId, {
    required bool showBefore,
  }) {
    final idx = _auditLog.indexWhere((c) => c.id == changeId);
    if (idx < 0) return;
    final item = _auditLog[idx];
    ctrl.importSpecJson(
      showBefore ? item.beforeSpecJson : item.afterSpecJson,
      restorePages: false,
    );
    _previewingChangeId = showBefore ? changeId : null;
    notifyListeners();
  }

  /// Connects to the Termux / LAN WebSocket Collaboration Room (`/collab`).
  Future<void> connectSyncRoom(
    LayoutDebugController ctrl, {
    String? serverUrl,
    String? roomId,
  }) async {
    if (serverUrl != null) _syncServerUrl = serverUrl.trim();
    if (roomId != null) _roomId = roomId.trim();
    await disconnectSyncRoom(silent: true);

    _syncStatus = 'Connecting $_roomId...';
    notifyListeners();

    try {
      final base = _syncServerUrl
          .replaceFirst('http://', 'ws://')
          .replaceFirst('https://', 'wss://');
      final uri = Uri.parse(
        '$base/collab?room=${Uri.encodeComponent(_roomId)}&peer=${Uri.encodeComponent(_localPeerId)}&name=${Uri.encodeComponent(_localAuthorName)}',
      );
      final ws = await WebSocket.connect(
        uri.toString(),
      ).timeout(const Duration(seconds: 6));
      _socket = ws;
      _syncConnected = true;
      _syncStatus = 'Live Room: $_roomId';
      notifyListeners();

      _sendSocket({
        'type': 'join',
        'roomId': _roomId,
        'peer': StudioCollabPeer(
          peerId: _localPeerId,
          name: _localAuthorName,
          colorValue: _localAuthorColor,
          status: 'idle',
          lastSeenMs: DateTime.now().millisecondsSinceEpoch,
        ).toMap(),
      });

      ws.listen(
        (raw) => _handleIncomingSocketMessage(ctrl, raw),
        onDone: () {
          _syncConnected = false;
          _syncStatus = 'Disconnected';
          notifyListeners();
        },
        onError: (err) {
          _syncConnected = false;
          _syncStatus = 'Sync Error: $err';
          notifyListeners();
        },
      );
    } catch (e) {
      _syncConnected = false;
      _syncStatus = 'Bridge Offline ($e)';
      notifyListeners();
    }
  }

  void _handleIncomingSocketMessage(LayoutDebugController ctrl, dynamic raw) {
    try {
      if (raw is! String) return;
      final msg = jsonDecode(raw) as Map<String, dynamic>;
      final type = msg['type'] as String? ?? '';
      switch (type) {
        case 'presence':
        case 'join':
          final peerMap = msg['peer'] as Map<String, dynamic>?;
          if (peerMap != null) {
            final peer = StudioCollabPeer.fromMap(peerMap);
            if (peer.peerId.isNotEmpty && peer.peerId != _localPeerId) {
              _peers[peer.peerId] = peer;
              notifyListeners();
            }
          }
          break;
        case 'ai_lock':
          final owner = (msg['owner'] as String?) ?? 'Remote AI';
          if (owner != _localAuthorName) {
            _aiLocked = msg['locked'] == true;
            _aiLockOwner = _aiLocked ? owner : '';
            _aiCursorVisible = _aiLocked;
            _aiCursorLabel = _aiLocked ? '$owner · Live Edit' : 'Unlocked';
            notifyListeners();
          }
          break;
        case 'patch':
          final changeMap = msg['change'] as Map<String, dynamic>?;
          if (changeMap != null) {
            final incoming = StudioCollabChange.fromMap(changeMap);
            if (!_auditLog.any((c) => c.id == incoming.id)) {
              _auditLog.insert(0, incoming);
              ctrl.importSpecJson(incoming.afterSpecJson, restorePages: false);
              notifyListeners();
            }
          }
          break;
        case 'decision':
          final changeId = msg['changeId'] as String?;
          final decision = msg['decision'] as String?;
          final decidedBy = msg['decidedBy'] as String?;
          if (changeId != null && decision != null) {
            final idx = _auditLog.indexWhere((c) => c.id == changeId);
            if (idx >= 0) {
              _auditLog[idx] = _auditLog[idx].copyWith(
                decision: decision,
                decidedBy: decidedBy,
              );
            }
            if (decision == 'rejected' && msg['specJson'] is String) {
              ctrl.importSpecJson(
                msg['specJson'] as String,
                restorePages: false,
              );
            }
            notifyListeners();
          }
          break;
      }
    } catch (_) {}
  }

  void _sendSocket(Map<String, dynamic> payload) {
    final ws = _socket;
    if (ws == null || !_syncConnected) return;
    try {
      ws.add(jsonEncode(payload));
    } catch (_) {}
  }

  Future<void> disconnectSyncRoom({bool silent = false}) async {
    try {
      await _socket?.close();
    } catch (_) {}
    _socket = null;
    _syncConnected = false;
    if (!silent) {
      _syncStatus = 'Offline';
      notifyListeners();
    }
  }

  /// Injects a remote peer presence or change cleanly for multi-phone tests.
  @visibleForTesting
  void simulateRemoteEventForTest(
    LayoutDebugController ctrl,
    Map<String, dynamic> event,
  ) {
    _handleIncomingSocketMessage(ctrl, jsonEncode(event));
  }

  @visibleForTesting
  void resetForTest() {
    _aiLocked = false;
    _aiLockOwner = '';
    _aiCursorVisible = false;
    _pinAiCursorVisible = false;
    _aiCursorPos = const Offset(180, 240);
    _aiCursorLabel = 'AI Ready';
    _abortRequested = false;
    animateCursorSteps = false;
    _peers.clear();
    _auditLog.clear();
    _previewingChangeId = null;
    _syncConnected = false;
    _syncStatus = 'Offline (Local Team Ready)';
    notifyListeners();
  }
}
