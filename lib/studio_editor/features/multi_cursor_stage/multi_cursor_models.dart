import 'package:flutter/material.dart';

/// Lifecycle of an autonomous AI agent cursor on the Studio canvas.
/// Every visible cursor transitions visibly through these states — never stuck
/// as a static icon — and unmounts cleanly once it reaches [dead].
enum AgentCursorPhase {
  born,
  moving,
  inspecting,
  mutating,
  verifying,
  handoff,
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
    AgentBotRole.manager => 'ManagerBot',
  };

  Color get accentColor => switch (this) {
    AgentBotRole.layout => const Color(0xFFF59E0B),
    AgentBotRole.graphic => const Color(0xFF0EA5E9),
    AgentBotRole.crop => const Color(0xFF06B6D4),
    AgentBotRole.stroke => const Color(0xFF7C3AED),
    AgentBotRole.palette => const Color(0xFF10B981),
    AgentBotRole.type => const Color(0xFFEC4899),
    AgentBotRole.qa => const Color(0xFF22C55E),
    AgentBotRole.motion => const Color(0xFF6366F1),
    AgentBotRole.pin => const Color(0xFFF97316),
    AgentBotRole.tools => const Color(0xFF64748B),
    AgentBotRole.manager => const Color(0xFF4F46E5),
  };
}

extension AgentCursorPhaseLabel on AgentCursorPhase {
  String get shortTag => switch (this) {
    AgentCursorPhase.born => 'WOKE',
    AgentCursorPhase.moving => 'MOVE',
    AgentCursorPhase.inspecting => 'SCAN',
    AgentCursorPhase.mutating => 'EDIT',
    AgentCursorPhase.verifying => 'TEST',
    AgentCursorPhase.handoff => 'SYNC',
    AgentCursorPhase.paused => 'PAUSE',
    AgentCursorPhase.parked => 'IDLE',
    AgentCursorPhase.dead => 'SLEEP',
  };
}

/// Event pushed by `:8766`, `StudioCrawlerSwarm`, `:8765/swarm/wake`, or Demo
/// Choreography to wake, steer, talk, hand off, pause, or sleep a bot cursor.
@immutable
class AgentCursorEvent {
  const AgentCursorEvent({
    required this.botId,
    required this.role,
    required this.modelSlot,
    required this.intentTitle,
    this.actionDetail = '',
    this.phase = AgentCursorPhase.moving,
    this.targetElementId,
    this.handoffToBotId,
    this.handoffMessage,
    this.confidence = 0.92,
    this.ttlSec = 8.0,
    this.isPreview = false,
    this.source = 'live',
  });

  final String botId;
  final AgentBotRole role;
  final String
  modelSlot; // e.g. 'AGY#1', 'Claude', 'Codex', 'OpenCode', '0-Tok'
  final String intentTitle;
  final String actionDetail;
  final AgentCursorPhase phase;
  final String? targetElementId;
  final String? handoffToBotId;
  final String? handoffMessage;
  final double confidence;
  final double ttlSec;
  final bool isPreview;
  final String source;
}

/// Mutable-free pose pushed every tick to a single cursor's `ValueNotifier`
/// so only the tiny GPU `Transform.translate` layer moves (0 dashboard rebuild!).
@immutable
class CursorFramePose {
  const CursorFramePose({
    required this.tip,
    required this.pillOffset,
    required this.quadrant,
    required this.pillSize,
    required this.phase,
    required this.opacity,
    this.targetAnchor,
    this.handoffTargetTip,
  });

  final Offset tip;
  final Offset pillOffset;
  final CursorPillQuadrant quadrant;
  final Size pillSize;
  final AgentCursorPhase phase;
  final double opacity;
  final Offset? targetAnchor;
  final Offset? handoffTargetTip;
}

/// Full metadata state for an active AI cursor on the canvas.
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
    this.targetElementId,
    this.targetAnchor,
    this.handoffToBotId,
    this.handoffMessage,
    this.isPreview = false,
    this.paused = false,
    this.velocity = Offset.zero,
    this.pillQuadrant = CursorPillQuadrant.br,
    this.pillSize = const Size(134, 26),
    this.pillOffset = const Offset(10, 12),
    this.lastIntentUpdateMs = 0,
    this.trail = const <Offset>[],
  });

  final String id;
  String botName;
  AgentBotRole role;
  String modelSlot;
  String intentTitle;
  String actionDetail;
  AgentCursorPhase phase;
  String? targetElementId;
  Offset position;
  Offset velocity;
  Color accentColor;
  int priority;
  double confidence;
  double ttl;
  String source;
  Offset? targetAnchor;
  String? handoffToBotId;
  String? handoffMessage;
  bool isPreview;
  bool paused;
  CursorPillQuadrant pillQuadrant;
  Size pillSize;
  Offset pillOffset;
  int lastIntentUpdateMs;
  List<Offset> trail;

  /// Dynamic label shown right beside the gliding pointer.
  String get badgeLabel => '$modelSlot·$botName · $intentTitle';

  static int priorityForPhase(AgentCursorPhase p) => switch (p) {
    AgentCursorPhase.mutating => 92,
    AgentCursorPhase.verifying => 76,
    AgentCursorPhase.handoff => 68,
    AgentCursorPhase.inspecting => 56,
    AgentCursorPhase.moving => 42,
    AgentCursorPhase.born => 38,
    AgentCursorPhase.paused => 30,
    AgentCursorPhase.parked => 14,
    AgentCursorPhase.dead => 0,
  };

  static Size estimatePillSize(String text, {bool compact = false}) {
    final maxW = compact ? 118.0 : 172.0;
    final estimated = (text.length * 4.9 + 34.0).clamp(92.0, maxW);
    return Size(estimated, 25.0);
  }
}

/// Obstacle rectangle for tip/pill avoidance (chrome bars, text areas, thumb).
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

/// Entry in the causal multi-bot handoff & lifecycle timeline rail.
@immutable
class AgentTimelineEntry {
  const AgentTimelineEntry({
    required this.timestampLabel,
    required this.botName,
    required this.modelSlot,
    required this.phase,
    required this.message,
    required this.accentColor,
    this.targetElementId,
  });

  final String timestampLabel;
  final String botName;
  final String modelSlot;
  final AgentCursorPhase phase;
  final String message;
  final Color accentColor;
  final String? targetElementId;
}
