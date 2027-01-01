import 'package:flutter/material.dart';

import 'cursor_tool_painters.dart';
import 'robot_avatar_painter.dart';

/// Lifecycle of an autonomous AI agent cursor on the Studio canvas.
enum AgentCursorPhase {
  born,
  moving,
  inspecting,
  mutating,
  verifying,
  handoff,
  returning,
  paused,
  parked,
  dead,
}

enum AgentBotRole {
  layout,
  graphic,
  crop,
  stroke,
  palette,
  type,
  qa,
  motion,
  pin,
  tools,
  checkIn,
  freeze,
  horizontalBar,
  verticalRail,
  workspace,
  toolOptimizer,
  manager,
}

enum CursorPillQuadrant { br, bl, tr, tl }

extension AgentBotRoleStyle on AgentBotRole {
  String get displayName => switch (this) {
    AgentBotRole.layout => 'LayoutBot',
    AgentBotRole.graphic => 'GraphicBot',
    AgentBotRole.crop => 'CropBot',
    AgentBotRole.stroke => 'StrokeBot',
    AgentBotRole.palette => 'PaletteBot',
    AgentBotRole.type => 'TypeBot',
    AgentBotRole.qa => 'QA-Bot',
    AgentBotRole.motion => 'MotionBot',
    AgentBotRole.pin => 'PinBot',
    AgentBotRole.tools => 'ToolsBot',
    AgentBotRole.checkIn => 'CheckInBot',
    AgentBotRole.freeze => 'FreezeBot',
    AgentBotRole.horizontalBar => 'TopBarBot',
    AgentBotRole.verticalRail => 'RailBot',
    AgentBotRole.workspace => 'WorkspaceBot',
    AgentBotRole.toolOptimizer => 'ToolQA-Bot',
    AgentBotRole.manager => 'ManagerBot',
  };

  Color get accentColor => switch (this) {
    AgentBotRole.layout => const Color(0xFFF59E0B),
    AgentBotRole.graphic => const Color(0xFF0EA5E9),
    AgentBotRole.crop => const Color(0xFF06B6D4),
    AgentBotRole.stroke => const Color(0xFF8B5CF6),
    AgentBotRole.palette => const Color(0xFF10B981),
    AgentBotRole.type => const Color(0xFFEC4899),
    AgentBotRole.qa => const Color(0xFF22C55E),
    AgentBotRole.motion => const Color(0xFF6366F1),
    AgentBotRole.pin => const Color(0xFFF97316),
    AgentBotRole.tools => const Color(0xFF38BDF8),
    AgentBotRole.checkIn => const Color(0xFF14B8A6),
    AgentBotRole.freeze => const Color(0xFF3B82F6),
    AgentBotRole.horizontalBar => const Color(0xFFA855F7),
    AgentBotRole.verticalRail => const Color(0xFFEAB308),
    AgentBotRole.workspace => const Color(0xFFFB7185),
    AgentBotRole.toolOptimizer => const Color(0xFF2DD4BF),
    AgentBotRole.manager => const Color(0xFF6366F1),
  };
}

extension AgentCursorPhaseLabel on AgentCursorPhase {
  String get shortTag => switch (this) {
    AgentCursorPhase.born => 'WOKE',
    AgentCursorPhase.moving => 'MOVE',
    AgentCursorPhase.inspecting => 'SCAN',
    AgentCursorPhase.mutating => 'EDIT',
    AgentCursorPhase.verifying => 'TEST',
    AgentCursorPhase.handoff => 'TALK',
    AgentCursorPhase.returning => 'DONE',
    AgentCursorPhase.paused => 'PAUSE',
    AgentCursorPhase.parked => 'CHILL',
    AgentCursorPhase.dead => 'SLEEP',
  };

  RobotMood get defaultMood => switch (this) {
    AgentCursorPhase.born => RobotMood.happy,
    AgentCursorPhase.moving => RobotMood.thinking,
    AgentCursorPhase.inspecting => RobotMood.scanning,
    AgentCursorPhase.mutating => RobotMood.editing,
    AgentCursorPhase.verifying => RobotMood.happy,
    AgentCursorPhase.handoff => RobotMood.talking,
    AgentCursorPhase.returning => RobotMood.happy,
    AgentCursorPhase.paused => RobotMood.idle,
    AgentCursorPhase.parked => RobotMood.sleeping,
    AgentCursorPhase.dead => RobotMood.sleeping,
  };
}

/// Event pushed by `:8766`, `StudioCrawlerSwarm`, `:8765/swarm/wake`, or
/// Autonomous Team Choreography.
@immutable
class AgentCursorEvent {
  const AgentCursorEvent({
    required this.botId,
    required this.role,
    required this.modelSlot,
    required this.intentTitle,
    this.accountAlias = '',
    this.effort = EffortLevel.med,
    this.mood,
    this.toolKind = CursorToolKind.pointer,
    this.quotaPct = 0.85,
    this.windowLabel = '4h 12m',
    this.thought = '',
    this.actionDetail = '',
    this.assignmentLabel = '',
    this.assignmentDurationSec = 1.8,
    this.phase = AgentCursorPhase.moving,
    this.targetElementId,
    this.handoffToBotId,
    this.handoffMessage,
    this.confidence = 0.92,
    this.ttlSec = 10.0,
    this.isPreview = false,
    this.diffSummary = '',
    this.difficultyTier = '',
    this.spawnedFromManager = true,
    this.source = 'live',
    this.explicitAnchor,
    this.pinned = false,
  });

  final String botId;
  final AgentBotRole role;
  final String
  modelSlot; // e.g. 'AGY#1 · Hydrogen', 'Claude', 'Codex', 'OpenCode', '0-Tok'
  final String
  accountAlias; // optional owner-configured display alias e.g. '#1'
  final EffortLevel effort;
  final RobotMood? mood;
  final CursorToolKind toolKind;
  final double quotaPct;
  final String windowLabel;
  final String thought; // shown inside floating thought bubble above robot
  final String intentTitle;
  final String actionDetail;
  final String assignmentLabel;
  final double assignmentDurationSec;
  final AgentCursorPhase phase;
  final String? targetElementId;
  final String? handoffToBotId;
  final String? handoffMessage;
  final double confidence;
  final double ttlSec;
  final bool isPreview;
  final String diffSummary;
  final String difficultyTier;
  final bool spawnedFromManager;
  final String source;
  final Offset? explicitAnchor;
  final bool pinned;
}

@immutable
class CursorFramePose {
  const CursorFramePose({
    required this.tip,
    required this.pillOffset,
    required this.quadrant,
    required this.pillSize,
    required this.phase,
    required this.opacity,
    required this.animPhase,
    this.haloProgress = 1.0,
    this.assignmentLabel = '',
    this.targetAnchor,
    this.handoffTargetTip,
    this.diffSummary = '',
    this.difficultyTier = '',
  });

  final Offset tip;
  final Offset pillOffset;
  final CursorPillQuadrant quadrant;
  final Size pillSize;
  final AgentCursorPhase phase;
  final double opacity;
  final double animPhase;
  final double haloProgress;
  final String assignmentLabel;
  final Offset? targetAnchor;
  final Offset? handoffTargetTip;
  final String diffSummary;
  final String difficultyTier;
}

/// Live director state for the Main AI Manager Robot Companion HUD.
@immutable
class ManagerRobotState {
  const ManagerRobotState({
    this.active = false,
    this.status = 'idle',
    this.screenSummary = '',
    this.thoughtText = '',
    this.spokenCommand = '',
    this.targetElementId,
    this.calledBotName,
    this.mood = RobotMood.idle,
    this.updatedAtMs = 0,
  });

  final bool active;
  final String status;
  final String screenSummary;
  final String thoughtText;
  final String spokenCommand;
  final String? targetElementId;
  final String? calledBotName;
  final RobotMood mood;
  final int updatedAtMs;

  ManagerRobotState copyWith({
    bool? active,
    String? status,
    String? screenSummary,
    String? thoughtText,
    String? spokenCommand,
    String? targetElementId,
    bool clearTargetElementId = false,
    String? calledBotName,
    bool clearCalledBotName = false,
    RobotMood? mood,
    int? updatedAtMs,
  }) {
    return ManagerRobotState(
      active: active ?? this.active,
      status: status ?? this.status,
      screenSummary: screenSummary ?? this.screenSummary,
      thoughtText: thoughtText ?? this.thoughtText,
      spokenCommand: spokenCommand ?? this.spokenCommand,
      targetElementId: clearTargetElementId
          ? null
          : (targetElementId ?? this.targetElementId),
      calledBotName: clearCalledBotName
          ? null
          : (calledBotName ?? this.calledBotName),
      mood: mood ?? this.mood,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'active': active,
    'status': status,
    'screenSummary': screenSummary,
    'thoughtText': thoughtText,
    'spokenCommand': spokenCommand,
    'targetElementId': targetElementId,
    'calledBotName': calledBotName,
    'mood': mood.name,
    'updatedAtMs': updatedAtMs,
  };
}

/// Full metadata state for a living mini-robot AI cursor on the canvas.
class AgentCursorState {
  AgentCursorState({
    required this.id,
    required this.botName,
    required this.role,
    required this.modelSlot,
    required this.intentTitle,
    required this.actionDetail,
    required this.phase,
    required this.position,
    required this.accentColor,
    required this.priority,
    required this.confidence,
    required this.ttl,
    required this.source,
    this.accountAlias = '',
    this.effort = EffortLevel.med,
    this.mood = RobotMood.thinking,
    this.toolKind = CursorToolKind.pointer,
    this.quotaPct = 0.85,
    this.windowLabel = '4h 12m',
    this.thought = '',
    this.assignmentLabel = '',
    this.assignedAtMs = 0,
    this.assignmentDurationSec = 1.8,
    this.targetElementId,
    this.targetAnchor,
    this.handoffToBotId,
    this.handoffMessage,
    this.isPreview = false,
    this.diffSummary = '',
    this.difficultyTier = '',
    this.maxTtl = 10.0,
    this.expiresAtMs = 0,
    this.paused = false,
    this.velocity = Offset.zero,
    this.pillQuadrant = CursorPillQuadrant.br,
    this.pillSize = const Size(156, 38),
    this.pillOffset = const Offset(14, 14),
    this.lastIntentUpdateMs = 0,
    this.trail = const <Offset>[],
    this.explicitAnchor,
    this.pinned = false,
  });

  final String id;
  String botName;
  AgentBotRole role;
  String modelSlot;
  String accountAlias;
  EffortLevel effort;
  RobotMood mood;
  CursorToolKind toolKind;
  double quotaPct;
  String windowLabel;
  String thought;
  String assignmentLabel;
  int assignedAtMs;
  double assignmentDurationSec;
  String intentTitle;
  String actionDetail;
  AgentCursorPhase phase;
  String? targetElementId;
  Offset? explicitAnchor;
  bool pinned;
  Offset position;
  Offset velocity;
  Color accentColor;
  int priority;
  double confidence;
  double ttl;
  double maxTtl;
  int expiresAtMs;
  String source;
  Offset? targetAnchor;
  String? handoffToBotId;
  String? handoffMessage;
  bool isPreview;
  String diffSummary;
  String difficultyTier;
  bool paused;
  CursorPillQuadrant pillQuadrant;
  Size pillSize;
  Offset pillOffset;
  int lastIntentUpdateMs;
  List<Offset> trail;

  bool get isReturning => phase == AgentCursorPhase.returning;

  /// Top identity line: account + model + bot name (never silently hides model!).
  String get identityLine => accountAlias.isNotEmpty
      ? '$modelSlot ($accountAlias) · $botName'
      : '$modelSlot · $botName';

  /// Bottom action line: current live task / intention.
  String get badgeLabel => '$identityLine · $intentTitle';

  static int priorityForPhase(AgentCursorPhase p) => switch (p) {
    AgentCursorPhase.mutating => 92,
    AgentCursorPhase.verifying => 76,
    AgentCursorPhase.handoff => 68,
    AgentCursorPhase.returning => 62,
    AgentCursorPhase.inspecting => 56,
    AgentCursorPhase.moving => 42,
    AgentCursorPhase.born => 38,
    AgentCursorPhase.paused => 30,
    AgentCursorPhase.parked => 14,
    AgentCursorPhase.dead => 0,
  };

  /// Reserves space for the mini-robot avatar, 2-line badge & liquid quota bar.
  static Size estimatePillSize(
    String text, {
    bool compact = false,
    bool hasAssignment = false,
  }) {
    final maxW = compact ? 132.0 : 186.0;
    final estimated =
        (text.length * (compact ? 3.5 : 4.1) + (compact ? 48.0 : 62.0)).clamp(
          compact ? 104.0 : 118.0,
          maxW,
        );
    return Size(
      estimated,
      compact ? (hasAssignment ? 36.0 : 30.0) : (hasAssignment ? 52.0 : 40.0),
    );
  }
}

@immutable
class CursorObstacleRect {
  const CursorObstacleRect({
    required this.rect,
    this.weight = 3.0,
    this.priority = 999,
  });

  final Rect rect;
  final double weight;
  final int priority;
}

@immutable
class AgentTimelineEntry {
  const AgentTimelineEntry({
    required this.timestampLabel,
    required this.botName,
    required this.modelSlot,
    required this.phase,
    required this.message,
    required this.accentColor,
    this.effort = EffortLevel.med,
    this.targetElementId,
  });

  final String timestampLabel;
  final String botName;
  final String modelSlot;
  final AgentCursorPhase phase;
  final String message;
  final Color accentColor;
  final EffortLevel effort;
  final String? targetElementId;
}
