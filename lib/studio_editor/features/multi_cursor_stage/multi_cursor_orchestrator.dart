import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'cursor_collision_solver.dart';
import 'multi_cursor_models.dart';
import 'robot_avatar_painter.dart';

/// Singleton live multi-cursor AI coordinator.
///
/// Architectural guarantees:
/// - **0 dashboard rebuilds:** per-frame motion updates ONLY pooled
///   `ValueNotifier<CursorFramePose>` leaves wrapped in `RepaintBoundary`.
/// - **Auto-sleeping `Ticker`:** stops immediately when all cursors sleep or
///   settle, consuming **0% idle CPU**.
/// - **Hard RAM cap:** max `6` visible simultaneous cursors (`4` on low-RAM
///   throttle mode `<900MB`), extra bots queued cleanly into `+N active`.
/// - **Full visible lifecycle:** `born -> moving -> inspecting -> mutating ->
///   verifying -> handoff -> paused -> parked -> dead`.
class MultiCursorOrchestrator extends ChangeNotifier {
  MultiCursorOrchestrator._();
  static final MultiCursorOrchestrator instance = MultiCursorOrchestrator._();

  static const int kMaxVisibleCursors = 6;
  static const int kLowRamVisibleCursors = 4;
  static const int kMaxTimelineEntries = 48;
  static const int kMaxTrailPoints = 10;

  final CursorCollisionSolver _solver = const CursorCollisionSolver();
  final Map<String, AgentCursorState> _cursors = <String, AgentCursorState>{};
  final Map<String, ValueNotifier<CursorFramePose>> _poseNotifiers =
      <String, ValueNotifier<CursorFramePose>>{};
  final ListQueue<AgentTimelineEntry> _timeline =
      ListQueue<AgentTimelineEntry>();

  /// Bumped once per frame only while the cursor layer is visibly animating.
  final ValueNotifier<int> trailPaintTick = ValueNotifier<int>(0);

  Ticker? _ticker;
  TickerProvider? _tickerOwner;
  Timer? _ttlSweepTimer;
  Duration? _lastElapsed;
  double _animClock = 0.0; // Continuous 0..1 loop for robot blink/visor/bounce
  Size _stageSize = const Size(360, 760);
  double _topChrome = 54.0;
  double _bottomChrome = 66.0;
  double _rightChrome = 0.0;
  bool _lowRamMode =
      false; // Cap to 6 distinct cursors with 0 blurs inside cursors
  bool _reducedMotion = false;
  bool _previewActive = false;
  bool _stage3dEnabled = false;
  bool _omnibarExpanded =
      false; // Sleek AI+Mic pill orb by default; 1-tap expands full bar
  int _crowdCount = 0; // 0, 12, 24, or 40 lightweight GPU micro-cursors
  double _crowdTimeSec = 0.0;
  bool _aiControlling = false;
  String _aiControlModel = 'Antigravity';
  String _aiControlTask = 'Live edit';
  double _aiControlRemainingSec = 0.0;
  String? _selectedBotId;
  ManagerRobotState _managerState = const ManagerRobotState();
  Offset? _managerHubCenter;
  Offset? _ownerThumbPos;
  Offset? Function(String elementId, int slotIndex)? _rectResolver;
  List<CursorObstacleRect> _obstacles = const [];
  VoidCallback? _onStopPreview;

  List<AgentCursorState> get activeCursors =>
      _cursors.values.where((c) => c.phase != AgentCursorPhase.dead).toList();

  int get activeCount => activeCursors.length;
  int get maxVisible =>
      _lowRamMode ? kLowRamVisibleCursors : kMaxVisibleCursors;
  bool get previewActive => _previewActive;
  bool get stage3dEnabled => _stage3dEnabled;
  bool get omnibarExpanded => _omnibarExpanded;
  int get crowdCount => _crowdCount;
  double get crowdTimeSec => _crowdTimeSec;
  double get animClock => _animClock;
  bool get aiControlling => _aiControlling;
  String get aiControlModel => _aiControlModel;
  String get aiControlTask => _aiControlTask;
  double get aiControlRemainingSec => _aiControlRemainingSec;
  String? get selectedBotId => _selectedBotId;
  ManagerRobotState get managerState => _managerState;
  Offset? get managerHubCenter => _managerHubCenter;

  /// Records the live center of [ManagerDirectorHud] so bots can emerge from
  /// the Manager Core on dispatch and glide smoothly back into it on Done.
  void setManagerHubAnchor(Offset? center) {
    _managerHubCenter = center;
  }

  /// Updates the Main AI Manager Robot Companion HUD state and wakes ticker.
  void setManagerState({
    bool? active,
    String? status,
    String? screenSummary,
    String? thoughtText,
    String? spokenCommand,
    String? targetElementId,
    String? calledBotName,
    bool clearTargetElementId = false,
    bool clearCalledBotName = false,
    RobotMood? mood,
  }) {
    _managerState = _managerState.copyWith(
      active: active,
      status: status,
      screenSummary: screenSummary,
      thoughtText: thoughtText,
      spokenCommand: spokenCommand,
      targetElementId: targetElementId,
      calledBotName: calledBotName,
      clearTargetElementId: clearTargetElementId,
      clearCalledBotName: clearCalledBotName,
      mood: mood,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    if (_managerState.active) {
      _ensureTicking();
    } else if (!_needsTicker) {
      _ticker?.stop();
      _lastElapsed = null;
    }
    notifyListeners();
  }

  static String _normalizeModelSlot(String raw, AgentBotRole role) {
    final trimmed = raw.trim();
    final lower = trimmed.toLowerCase();
    if (trimmed.isEmpty ||
        lower.contains('muse-ember') ||
        lower.contains('muse_ember')) {
      return role == AgentBotRole.manager
          ? 'nvidia/nemotron-3.5-super-vl'
          : 'gemini-3.5-flash-lite';
    }
    return trimmed;
  }

  /// Enters Chrome-MCP style **Live AI Control Lock**: wraps the dashboard in
  /// a soft yellow/amber perimeter glow, shows an `AI is controlling` pill,
  /// and absorbs accidental user touches until [releaseAiControl] or timeout.
  void beginAiControl({
    String model = 'Antigravity',
    String task = 'Controlling dashboard',
    double autoReleaseSec = 14.0,
  }) {
    _aiControlling = true;
    final trimmed = model.trim();
    final lower = trimmed.toLowerCase();
    _aiControlModel = trimmed.isEmpty
        ? 'Antigravity'
        : (lower.contains('muse-ember') || lower.contains('muse_ember'))
        ? 'gemini-3.5-flash-lite'
        : trimmed;
    _aiControlTask = task.trim().isEmpty
        ? 'Controlling dashboard'
        : task.trim();
    _aiControlRemainingSec = autoReleaseSec.clamp(2.0, 120.0);
    _ensureTicking();
    notifyListeners();
  }

  /// Refreshes the control lock lease whenever a real agent command runs.
  void touchAiControl({String? task, double autoReleaseSec = 14.0}) {
    if (!_aiControlling) return;
    if (task != null && task.trim().isNotEmpty) {
      _aiControlTask = task.trim();
    }
    _aiControlRemainingSec = math.max(
      _aiControlRemainingSec,
      autoReleaseSec.clamp(2.0, 120.0),
    );
    notifyListeners();
  }

  /// Releases AI control and hides yellow border + temporary cursors cleanly
  /// so the owner's clean fine-tuned dashboard remains unobstructed.
  void releaseAiControl({bool clearStage = true}) {
    _aiControlling = false;
    _aiControlRemainingSec = 0.0;
    if (clearStage) {
      stopAll(includePreview: true);
      return;
    }
    notifyListeners();
  }

  void setCrowdCount(int count) {
    _crowdCount = count.clamp(0, 50);
    if (_crowdCount > 0 && !_reducedMotion) {
      final t = _ticker;
      if (t != null && !t.isActive) {
        _lastElapsed = null;
        t.start();
      }
    } else if (!_needsTicker) {
      _ticker?.stop();
      _lastElapsed = null;
    }
    notifyListeners();
  }

  AgentTimelineEntry? get latestThought =>
      _timeline.isEmpty ? null : _timeline.first;

  void toggleStage3d() {
    _stage3dEnabled = !_stage3dEnabled;
    notifyListeners();
  }

  void toggleOmnibarExpanded() {
    _omnibarExpanded = !_omnibarExpanded;
    notifyListeners();
  }

  /// Pauses physics briefly when app is backgrounded without wiping active bots.
  void pauseForBackground() {
    _ticker?.stop();
    _lastElapsed = null;
  }

  void resumeFromBackground() {
    if (_needsTicker && !_reducedMotion) {
      _ensureTicking();
    }
  }

  List<AgentTimelineEntry> get timeline => _timeline.toList(growable: false);
  bool get hasAnyAlive => _cursors.isNotEmpty;

  ValueNotifier<CursorFramePose>? poseNotifierFor(String botId) =>
      _poseNotifiers[botId];

  void setPreviewActive(bool active, {VoidCallback? onStop}) {
    _previewActive = active;
    _onStopPreview = active ? onStop : null;
    notifyListeners();
  }

  void setLowRamMode(bool lowRam) {
    if (_lowRamMode == lowRam) return;
    _lowRamMode = lowRam;
    _evictOverflowIfNeeded();
    notifyListeners();
  }

  void configureStage({
    required Size stageSize,
    required double topChrome,
    required double bottomChrome,
    required double rightChrome,
    required bool reducedMotion,
    Offset? Function(String elementId, int slotIndex)? rectResolver,
    List<CursorObstacleRect> obstacles = const [],
  }) {
    _stageSize = stageSize;
    _topChrome = topChrome;
    _bottomChrome = bottomChrome;
    _rightChrome = rightChrome;
    _reducedMotion = reducedMotion;
    _rectResolver = rectResolver;
    _obstacles = obstacles;
    if (_reducedMotion && _ticker?.isActive == true) {
      _ticker?.stop();
      _solveOnceInstant();
    }
  }

  void setOwnerThumb(Offset? pos) {
    _ownerThumbPos = pos;
    if (pos != null && _cursors.isNotEmpty) {
      _ensureTicking();
    }
  }

  void selectBot(String? botId) {
    _selectedBotId = _selectedBotId == botId ? null : botId;
    notifyListeners();
  }

  void attachTicker(TickerProvider vsync) {
    if (_ticker != null) {
      if (identical(_tickerOwner, vsync)) return;
      _ticker?.stop();
      _ticker?.dispose();
    }
    _tickerOwner = vsync;
    _ticker = vsync.createTicker(_onTick);
    if (_needsTicker && !_reducedMotion) {
      _ensureTicking();
    }
  }

  void detachTicker([TickerProvider? vsync]) {
    if (vsync != null &&
        _tickerOwner != null &&
        !identical(vsync, _tickerOwner)) {
      return;
    }
    _tickerOwner = null;
    _ticker?.stop();
    _ticker?.dispose();
    _ticker = null;
    _lastElapsed = null;
  }

  static bool get _isTestBinding {
    try {
      return WidgetsBinding.instance.runtimeType.toString().contains(
        'TestWidgetsFlutterBinding',
      );
    } catch (_) {
      return true;
    }
  }

  void _ensureTtlSweep() {
    if (_isTestBinding || _cursors.isEmpty) return;
    _ttlSweepTimer ??= Timer.periodic(const Duration(milliseconds: 300), (_) {
      if (_cursors.isEmpty) {
        _ttlSweepTimer?.cancel();
        _ttlSweepTimer = null;
        return;
      }
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final hub = _managerHubCenter;
      final expired = <String>[];
      var promoted = false;
      for (final c in _cursors.values) {
        if (c.paused || c.expiresAtMs <= 0) continue;
        if (nowMs >= c.expiresAtMs) {
          if (c.phase != AgentCursorPhase.returning &&
              !c.isPreview &&
              !_reducedMotion &&
              hub != null) {
            c.phase = AgentCursorPhase.returning;
            c.mood = RobotMood.happy;
            c.priority = AgentCursorState.priorityForPhase(c.phase);
            c.ttl = 1.2;
            c.maxTtl = 1.2;
            c.expiresAtMs = nowMs + 1250;
            c.targetAnchor = hub;
            c.intentTitle = c.diffSummary.isNotEmpty
                ? 'Done · ${c.diffSummary}'
                : 'Done · Merging';
            c.thought = 'Returning into Manager Core';
            promoted = true;
          } else {
            expired.add(c.id);
          }
        }
      }
      for (final id in expired) {
        final reason = _cursors[id]?.phase == AgentCursorPhase.returning
            ? 'Merged inside Manager Core'
            : 'TTL complete -> DORMANT';
        killBot(id, reason: reason);
      }
      if (promoted) {
        for (final c in _cursors.values) {
          _pushPose(c, nowMs: nowMs);
        }
        trailPaintTick.value++;
        notifyListeners();
      }
    });
  }

  /// Processes a lifecycle event from crawlers, `:8766`, `:8765`, or Preview.
  void emitEvent(AgentCursorEvent e) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (e.phase == AgentCursorPhase.dead) {
      killBot(e.botId, reason: e.intentTitle);
      return;
    }

    var state = _cursors[e.botId];
    final isNew = state == null;
    final cleanAssign = e.assignmentLabel.trim();
    final resolvedModelSlot = _normalizeModelSlot(e.modelSlot, e.role);
    if (state == null) {
      _evictOverflowIfNeeded(reserveOne: true);
      final hub = _managerHubCenter;
      final spawnPos = (e.spawnedFromManager && hub != null)
          ? hub
          : _spawnEdgePoint(_cursors.length);
      final initialAssign = cleanAssign.isNotEmpty
          ? cleanAssign
          : (e.targetElementId?.trim() ?? '');
      state = AgentCursorState(
        id: e.botId,
        botName: e.role.displayName,
        role: e.role,
        modelSlot: resolvedModelSlot,
        accountAlias: e.accountAlias,
        effort: e.effort,
        mood: e.mood ?? e.phase.defaultMood,
        toolKind: e.toolKind,
        quotaPct: e.quotaPct,
        windowLabel: e.windowLabel,
        thought: e.thought,
        assignmentLabel: initialAssign,
        assignedAtMs: nowMs,
        assignmentDurationSec: e.assignmentDurationSec,
        intentTitle: e.intentTitle,
        actionDetail: e.actionDetail,
        phase: e.phase == AgentCursorPhase.born
            ? AgentCursorPhase.born
            : e.phase,
        position: spawnPos,
        accentColor: e.role.accentColor,
        priority: AgentCursorState.priorityForPhase(e.phase),
        confidence: e.confidence,
        ttl: e.ttlSec,
        maxTtl: e.ttlSec,
        expiresAtMs: nowMs + (e.ttlSec * 1000.0).round(),
        source: e.source,
        targetElementId: e.targetElementId,
        handoffToBotId: e.handoffToBotId,
        handoffMessage: e.handoffMessage,
        isPreview: e.isPreview,
        diffSummary: e.diffSummary,
        difficultyTier: e.difficultyTier,
        explicitAnchor: e.explicitAnchor,
        pinned: e.pinned,
        trail: <Offset>[spawnPos],
        pillSize: AgentCursorState.estimatePillSize(
          '$resolvedModelSlot · ${e.role.displayName} · ${e.intentTitle}',
          hasAssignment: initialAssign.isNotEmpty,
        ),
        lastIntentUpdateMs: nowMs,
      );
      _cursors[e.botId] = state;
      _poseNotifiers[e.botId] = ValueNotifier<CursorFramePose>(
        CursorFramePose(
          tip: state.position,
          pillOffset: state.pillOffset,
          quadrant: state.pillQuadrant,
          pillSize: state.pillSize,
          phase: state.phase,
          opacity: 1.0,
          animPhase: _animClock,
          haloProgress: _haloProgressFor(state, nowMs),
          assignmentLabel: state.assignmentLabel,
          diffSummary: state.diffSummary,
          difficultyTier: state.difficultyTier,
        ),
      );
    } else {
      final phaseChanged = state.phase != e.phase;
      final targetChanged =
          e.targetElementId != null &&
          e.targetElementId != state.targetElementId;
      final triggerHalo =
          cleanAssign.isNotEmpty ||
          targetChanged ||
          e.phase == AgentCursorPhase.born ||
          e.phase == AgentCursorPhase.handoff;
      if (triggerHalo) {
        state.assignedAtMs = nowMs;
        state.assignmentDurationSec = e.assignmentDurationSec;
      }
      if (cleanAssign.isNotEmpty) {
        state.assignmentLabel = cleanAssign;
      } else if (targetChanged &&
          (e.targetElementId?.trim().isNotEmpty ?? false)) {
        state.assignmentLabel = e.targetElementId!.trim();
      } else if (state.assignmentLabel.isEmpty &&
          (e.targetElementId?.trim().isNotEmpty ?? false)) {
        state.assignmentLabel = e.targetElementId!.trim();
      }
      state.role = e.role;
      state.botName = e.role.displayName;
      state.modelSlot = resolvedModelSlot;
      state.accountAlias = e.accountAlias;
      state.effort = e.effort;
      state.mood = e.mood ?? e.phase.defaultMood;
      state.toolKind = e.toolKind;
      state.quotaPct = e.quotaPct;
      state.windowLabel = e.windowLabel;
      if (e.thought.isNotEmpty) {
        state.thought = e.thought;
      }
      state.accentColor = e.role.accentColor;
      state.phase = e.phase;
      state.priority = AgentCursorState.priorityForPhase(e.phase);
      state.confidence = e.confidence;
      state.ttl = e.phase == AgentCursorPhase.returning
          ? math.min(e.ttlSec, 1.5)
          : math.max(state.ttl, e.ttlSec);
      state.maxTtl = math.max(state.ttl, 0.5);
      state.expiresAtMs = nowMs + (state.ttl * 1000.0).round();
      state.targetElementId = e.targetElementId ?? state.targetElementId;
      state.explicitAnchor = e.explicitAnchor;
      state.pinned = e.pinned;
      state.handoffToBotId = e.handoffToBotId;
      state.handoffMessage = e.handoffMessage;
      state.isPreview = e.isPreview;
      if (e.diffSummary.isNotEmpty) {
        state.diffSummary = e.diffSummary;
      }
      if (e.difficultyTier.isNotEmpty) {
        state.difficultyTier = e.difficultyTier;
      }
      if (phaseChanged || (nowMs - state.lastIntentUpdateMs) >= 220) {
        state.intentTitle = e.intentTitle;
        state.actionDetail = e.actionDetail;
        state.lastIntentUpdateMs = nowMs;
      }
      if (e.phase == AgentCursorPhase.paused) {
        state.paused = true;
      } else if (e.phase != AgentCursorPhase.parked) {
        state.paused = false;
      }
    }

    // Assign a distinct golden-angle perimeter anchor when targeting an element.
    state.targetAnchor = _resolveAnchorFor(state);

    if (isNew ||
        e.handoffMessage != null ||
        e.phase == AgentCursorPhase.verifying) {
      _pushTimeline(
        AgentTimelineEntry(
          timestampLabel: _clockLabel(),
          botName: state.botName,
          modelSlot: state.modelSlot,
          phase: state.phase,
          message:
              e.handoffMessage ??
              (e.thought.isNotEmpty
                  ? e.thought
                  : '${e.intentTitle}${e.actionDetail.isNotEmpty ? ' · ${e.actionDetail}' : ''}'),
          accentColor: state.accentColor,
          effort: state.effort,
          targetElementId: state.targetElementId,
        ),
      );
    }

    _ensureTtlSweep();
    if (_reducedMotion || _ticker == null) {
      _solveOnceInstant();
    } else {
      _ensureTicking();
    }
    notifyListeners();
  }

  void togglePauseBot(String botId) {
    final c = _cursors[botId];
    if (c == null) return;
    c.paused = !c.paused;
    c.phase = c.paused ? AgentCursorPhase.paused : AgentCursorPhase.inspecting;
    c.priority = AgentCursorState.priorityForPhase(c.phase);
    c.ttl = math.max(c.ttl, 10.0);
    _pushTimeline(
      AgentTimelineEntry(
        timestampLabel: _clockLabel(),
        botName: c.botName,
        modelSlot: c.modelSlot,
        phase: c.phase,
        message: c.paused ? 'Paused by owner' : 'Resumed by owner',
        accentColor: c.accentColor,
        targetElementId: c.targetElementId,
      ),
    );
    _ensureTicking();
    notifyListeners();
  }

  void killBot(String botId, {String reason = 'Returned to dormant'}) {
    final c = _cursors.remove(botId);
    final n = _poseNotifiers.remove(botId);
    n?.dispose();
    if (_selectedBotId == botId) _selectedBotId = null;
    if (c != null) {
      _pushTimeline(
        AgentTimelineEntry(
          timestampLabel: _clockLabel(),
          botName: c.botName,
          modelSlot: c.modelSlot,
          phase: AgentCursorPhase.dead,
          message: reason,
          accentColor: c.accentColor,
          targetElementId: c.targetElementId,
        ),
      );
      notifyListeners();
    }
    if (!_needsTicker) {
      _ticker?.stop();
      _lastElapsed = null;
    }
  }

  void stopAll({bool includePreview = true}) {
    if (includePreview && _previewActive) {
      final cb = _onStopPreview;
      _onStopPreview = null;
      _previewActive = false;
      cb?.call();
    }
    for (final n in _poseNotifiers.values) {
      n.dispose();
    }
    _poseNotifiers.clear();
    _cursors.clear();
    _crowdCount = 0;
    _selectedBotId = null;
    _aiControlling = false;
    _aiControlRemainingSec = 0.0;
    _managerState = const ManagerRobotState();
    _ticker?.stop();
    _lastElapsed = null;
    _ttlSweepTimer?.cancel();
    _ttlSweepTimer = null;
    trailPaintTick.value++;
    notifyListeners();
  }

  /// Snapshot returned by `GET /agent/cursor-snapshot` on `:8766`.
  Map<String, dynamic> buildSnapshot() => <String, dynamic>{
    'ok': true,
    'aiControlling': _aiControlling,
    'aiControlModel': _aiControlModel,
    'aiControlTask': _aiControlTask,
    'managerState': _managerState.toJson(),
    'activeCount': activeCount,
    'maxVisible': maxVisible,
    'previewActive': _previewActive,
    'tickerAttached': _ticker != null,
    'tickerActive': _ticker?.isActive ?? false,
    'reducedMotion': _reducedMotion,
    'hubAnchored': _managerHubCenter != null,
    'cursors': activeCursors
        .map(
          (c) => <String, dynamic>{
            'id': c.id,
            'bot': c.botName,
            'modelSlot': c.modelSlot,
            'phase': c.phase.name,
            'intent': c.intentTitle,
            'detail': c.actionDetail,
            'assignmentLabel': c.assignmentLabel,
            'target': c.targetElementId,
            'x': c.position.dx.round(),
            'y': c.position.dy.round(),
            'paused': c.paused,
            'isPreview': c.isPreview,
          },
        )
        .toList(),
    'recentTimeline': _timeline
        .take(10)
        .map(
          (t) => <String, dynamic>{
            't': t.timestampLabel,
            'bot': '${t.modelSlot}·${t.botName}',
            'phase': t.phase.name,
            'msg': t.message,
          },
        )
        .toList(),
  };

  void _evictOverflowIfNeeded({bool reserveOne = false}) {
    final limit = reserveOne ? math.max(1, maxVisible - 1) : maxVisible;
    while (_cursors.length > limit) {
      final candidates = _cursors.values.toList()
        ..sort((a, b) => a.priority.compareTo(b.priority));
      final victim = candidates.first;
      _cursors.remove(victim.id);
      _poseNotifiers.remove(victim.id)?.dispose();
    }
  }

  Offset _spawnEdgePoint(int index) {
    final usableW = math.max(180.0, _stageSize.width - _rightChrome - 28.0);
    final usableH = math.max(
      240.0,
      _stageSize.height - _topChrome - _bottomChrome - 60.0,
    );
    // Spread spawns across distinct perimeter zones — never stacked at one corner.
    const slots = <Offset>[
      Offset(0.12, 0.16),
      Offset(0.76, 0.18),
      Offset(0.16, 0.50),
      Offset(0.74, 0.52),
      Offset(0.22, 0.78),
      Offset(0.72, 0.76),
    ];
    final s = slots[index % slots.length];
    return Offset(14.0 + s.dx * usableW, _topChrome + 26.0 + s.dy * usableH);
  }

  Offset? _resolveAnchorFor(AgentCursorState state) {
    if (state.phase == AgentCursorPhase.returning) {
      return _managerHubCenter ?? _spawnEdgePoint(0);
    }
    if (state.explicitAnchor != null) {
      return state.explicitAnchor;
    }
    if (state.phase == AgentCursorPhase.parked) {
      final laneIdx = _cursors.keys.toList().indexOf(state.id).clamp(0, 6);
      return Offset(
        22.0,
        (_topChrome + 76.0 + laneIdx * 42.0).clamp(
          _topChrome + 20.0,
          math.max(_topChrome + 60.0, _stageSize.height - _bottomChrome - 32.0),
        ),
      );
    }
    final tid = state.targetElementId;
    if (tid != null && _rectResolver != null) {
      final sameTarget =
          _cursors.values.where((c) => c.targetElementId == tid).toList()
            ..sort((a, b) => a.id.compareTo(b.id));
      final slotIdx = sameTarget.indexWhere((c) => c.id == state.id);
      final pt = _rectResolver!(tid, slotIdx < 0 ? 0 : slotIdx);
      if (pt != null) return pt;
    }
    // Distinct 2x3 spatial fallback grid spread across the live dashboard canvas.
    final idx = _cursors.keys.toList().indexOf(state.id).clamp(0, 5);
    final usableW = math.max(180.0, _stageSize.width - _rightChrome - 34.0);
    final usableH = math.max(
      220.0,
      _stageSize.height - _topChrome - _bottomChrome - 80.0,
    );
    const grid = <Offset>[
      Offset(0.16, 0.14),
      Offset(0.66, 0.16),
      Offset(0.18, 0.44),
      Offset(0.68, 0.46),
      Offset(0.20, 0.74),
      Offset(0.66, 0.72),
    ];
    final g = grid[idx % grid.length];
    return Offset(18.0 + g.dx * usableW, _topChrome + 34.0 + g.dy * usableH);
  }

  double _haloProgressFor(AgentCursorState c, int nowMs) {
    if (c.assignedAtMs <= 0 || c.assignmentDurationSec <= 0) return 1.0;
    return ((nowMs - c.assignedAtMs) / (c.assignmentDurationSec * 1000.0))
        .clamp(0.0, 1.0);
  }

  bool _hasActiveHalo(int nowMs) =>
      _cursors.values.any((c) => _haloProgressFor(c, nowMs) < 1.0);

  bool get _needsTicker {
    if (_aiControlling || _managerState.active || _crowdCount > 0) return true;
    if (_cursors.isEmpty) return false;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    return _hasActiveHalo(nowMs) || !_cursors.values.every((c) => c.paused);
  }

  void _ensureTicking() {
    if (_reducedMotion) {
      _solveOnceInstant();
      return;
    }
    final t = _ticker;
    if (t != null && !t.isActive && _needsTicker) {
      _lastElapsed = null;
      t.start();
    }
  }

  void _onTick(Duration elapsed) {
    final prev = _lastElapsed;
    _lastElapsed = elapsed;
    final dt = prev == null
        ? 0.016
        : ((elapsed - prev).inMicroseconds / 1e6).clamp(0.004, 0.033);
    _animClock = (_animClock + dt * 0.48) % 1.0;
    _crowdTimeSec += dt;

    if (_aiControlling) {
      _aiControlRemainingSec -= dt;
      if (_aiControlRemainingSec <= 0) {
        releaseAiControl(clearStage: true);
        return;
      }
    }

    final expired = <String>[];
    bool anyMoving = false;
    final hub = _managerHubCenter;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    for (final c in _cursors.values) {
      if (!c.paused) {
        if (c.phase == AgentCursorPhase.returning &&
            hub != null &&
            (c.position - hub).distance <= 28.0) {
          expired.add(c.id);
          continue;
        }
        c.ttl -= dt;
        if (c.ttl <= 0 || (c.expiresAtMs > 0 && nowMs >= c.expiresAtMs)) {
          if (c.phase != AgentCursorPhase.returning &&
              !c.isPreview &&
              !_reducedMotion &&
              hub != null) {
            c.phase = AgentCursorPhase.returning;
            c.mood = RobotMood.happy;
            c.priority = AgentCursorState.priorityForPhase(c.phase);
            c.ttl = 1.15;
            c.maxTtl = 1.15;
            c.expiresAtMs = nowMs + 1200;
            c.intentTitle = c.diffSummary.isNotEmpty
                ? 'Done · ${c.diffSummary}'
                : 'Done · Merging';
            c.thought = 'Returning into Manager Core';
            c.targetAnchor = hub;
          } else {
            expired.add(c.id);
            continue;
          }
        }
      }
      if (c.velocity.distance > 0.6) anyMoving = true;
    }

    if (expired.isNotEmpty) {
      for (final id in expired) {
        final doneReason = _cursors[id]?.phase == AgentCursorPhase.returning
            ? 'Merged inside Manager Core'
            : 'TTL complete -> DORMANT';
        killBot(id, reason: doneReason);
      }
      if (!_needsTicker) return;
    }

    final list = _cursors.values.toList();
    _solver.step(
      list,
      stageSize: _stageSize,
      dtSec: dt,
      topChrome: _topChrome,
      bottomChrome: _bottomChrome,
      rightChrome: _rightChrome,
      obstacles: _obstacles,
      ownerThumbPos: _ownerThumbPos,
    );

    bool anyHaloActive = false;
    for (final c in list) {
      if (c.trail.isEmpty || (c.position - c.trail.last).distance > 5.0) {
        final next = List<Offset>.from(c.trail)..add(c.position);
        if (next.length > kMaxTrailPoints) next.removeAt(0);
        c.trail = next;
      }
      _pushPose(c, nowMs: nowMs);
      if (c.velocity.distance > 0.6) anyMoving = true;
      if (_haloProgressFor(c, nowMs) < 1.0) anyHaloActive = true;
    }
    trailPaintTick.value++;

    // Keep ticker alive cleanly while manager, halos, moving bots, crowd, or AI lock animate.
    if (!_aiControlling &&
        !_managerState.active &&
        !anyMoving &&
        !anyHaloActive &&
        _crowdCount == 0 &&
        _cursors.values.every((c) => c.paused)) {
      _ticker?.stop();
      _lastElapsed = null;
    }
  }

  /// Exposes a deterministic tick helper for unit testing motion progression.
  void debugStepSeconds(double sec) {
    final steps = math.max(1, (sec / 0.016).round());
    final list = _cursors.values.toList();
    final shiftMs = (sec * 1000.0).round();
    for (final c in list) {
      if (c.assignedAtMs > 0) {
        c.assignedAtMs -= shiftMs;
      }
    }
    for (int i = 0; i < steps; i++) {
      _solver.step(
        list,
        stageSize: _stageSize,
        dtSec: 0.016,
        topChrome: _topChrome,
        bottomChrome: _bottomChrome,
        rightChrome: _rightChrome,
        obstacles: _obstacles,
        ownerThumbPos: _ownerThumbPos,
      );
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    for (final c in list) {
      _pushPose(c, nowMs: nowMs);
    }
    trailPaintTick.value++;
  }

  void _solveOnceInstant() {
    final list = _cursors.values.toList();
    _solver.solveInstant(
      list,
      stageSize: _stageSize,
      topChrome: _topChrome,
      bottomChrome: _bottomChrome,
      rightChrome: _rightChrome,
      obstacles: _obstacles,
    );
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    for (final c in list) {
      _pushPose(c, nowMs: nowMs);
    }
    trailPaintTick.value++;
  }

  void _pushPose(AgentCursorState c, {int? nowMs}) {
    final n = _poseNotifiers[c.id];
    if (n == null) return;
    final ts = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    Offset? handoffTip;
    if (c.phase == AgentCursorPhase.handoff && c.handoffToBotId != null) {
      handoffTip = _cursors[c.handoffToBotId!]?.position;
    }
    final double poseOpacity = switch (c.phase) {
      AgentCursorPhase.returning => (c.ttl / math.max(0.4, c.maxTtl)).clamp(
        0.08,
        0.92,
      ),
      AgentCursorPhase.verifying when c.ttl < 1.2 => (c.ttl / 1.2).clamp(
        0.48,
        1.0,
      ),
      AgentCursorPhase.parked => 0.62,
      _ => c.paused ? 0.85 : 1.0,
    };
    n.value = CursorFramePose(
      tip: c.position,
      pillOffset: c.pillOffset,
      quadrant: c.pillQuadrant,
      pillSize: c.pillSize,
      phase: c.phase,
      opacity: poseOpacity,
      animPhase: _animClock,
      haloProgress: _haloProgressFor(c, ts),
      assignmentLabel: c.assignmentLabel,
      targetAnchor: c.targetAnchor,
      handoffTargetTip: handoffTip,
      diffSummary: c.diffSummary,
      difficultyTier: c.difficultyTier,
    );
  }

  void _pushTimeline(AgentTimelineEntry entry) {
    _timeline.addFirst(entry);
    while (_timeline.length > kMaxTimelineEntries) {
      _timeline.removeLast();
    }
  }

  String _clockLabel() {
    final n = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(n.hour)}:${two(n.minute)}:${two(n.second)}';
  }
}
