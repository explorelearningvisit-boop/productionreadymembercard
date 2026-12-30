import 'dart:async';

import 'agent_pool_ledger.dart';
import 'cursor_tool_painters.dart';
import 'multi_cursor_models.dart';
import 'multi_cursor_orchestrator.dart';
import 'robot_avatar_painter.dart';

/// Opt-in **Multi-Agent Showroom / Preview Choreography** (`PREVIEW` badge).
/// Lets the owner watch multiple AI cursors across Google AntiGem / Claude /
/// Codex / OpenCode / 0-Tok slots wake up, inspect real dashboard elements,
/// avoid colliding with each other, talk/handoff tasks, pause, park, and sleep
/// — without mutating real dashboard overrides.
class MultiCursorDemoChoreographer {
  MultiCursorDemoChoreographer._();
  static final MultiCursorDemoChoreographer instance =
      MultiCursorDemoChoreographer._();

  Timer? _timer;
  int _step = 0;

  bool get isRunning => _timer != null;

  static const _script = <List<AgentCursorEvent>>[
    // Wave 1: Expressive mini-robots wake with real moods, thoughts & effort badges
    [
      AgentCursorEvent(
        botId: 'demo_pin_01',
        role: AgentBotRole.pin,
        modelSlot: 'AGY·Hydrogen',
        accountAlias: '#1',
        effort: EffortLevel.high,
        mood: RobotMood.thinking,
        thought: 'Scoring H2R poster vibe!',
        intentTitle: 'Reading poster DNA',
        phase: AgentCursorPhase.born,
        targetElementId: 'Attend',
        ttlSec: 14,
        isPreview: true,
        source: 'preview',
      ),
      AgentCursorEvent(
        botId: 'demo_layout_02',
        role: AgentBotRole.layout,
        modelSlot: 'OpenCode',
        accountAlias: 'CLI',
        effort: EffortLevel.low,
        mood: RobotMood.scanning,
        thought: 'Checking 360dp fit...',
        intentTitle: 'Scanning card bounds',
        phase: AgentCursorPhase.inspecting,
        targetElementId: 'PassFrame',
        ttlSec: 14,
        isPreview: true,
        source: 'preview',
      ),
      AgentCursorEvent(
        botId: 'demo_palette_03',
        role: AgentBotRole.palette,
        modelSlot: 'Claude',
        accountAlias: '#2',
        effort: EffortLevel.high,
        mood: RobotMood.editing,
        thought: 'Blending emerald frost!',
        intentTitle: 'Sampling glass tint',
        phase: AgentCursorPhase.inspecting,
        targetElementId: 'CheckIn',
        ttlSec: 14,
        isPreview: true,
        source: 'preview',
      ),
    ],
    // Wave 2: Talking handoff + laser editing + joy!
    [
      AgentCursorEvent(
        botId: 'demo_pin_01',
        role: AgentBotRole.pin,
        modelSlot: 'AGY·Hydrogen',
        accountAlias: '#1',
        effort: EffortLevel.max,
        mood: RobotMood.talking,
        thought: 'Hey GraphicBot, crop H2R!',
        intentTitle: 'Syncing -> GraphicBot',
        phase: AgentCursorPhase.handoff,
        targetElementId: 'Attend',
        handoffToBotId: 'demo_graphic_04',
        handoffMessage: 'H2R subject ready -> extract transparent PNG',
        ttlSec: 8,
        isPreview: true,
        source: 'preview',
      ),
      AgentCursorEvent(
        botId: 'demo_graphic_04',
        role: AgentBotRole.graphic,
        modelSlot: 'AGY·Helium',
        accountAlias: '#2',
        effort: EffortLevel.high,
        mood: RobotMood.editing,
        thought: 'Cleaning wheel alpha!',
        intentTitle: 'Extracting cutout mask',
        phase: AgentCursorPhase.mutating,
        targetElementId: 'Workout',
        ttlSec: 14,
        isPreview: true,
        source: 'preview',
      ),
      AgentCursorEvent(
        botId: 'demo_stroke_05',
        role: AgentBotRole.stroke,
        modelSlot: 'Codex',
        accountAlias: '#3',
        effort: EffortLevel.med,
        mood: RobotMood.editing,
        thought: 'Border 1.0 -> 2.2dp crisp',
        intentTitle: 'Thickening PassFrame rim',
        phase: AgentCursorPhase.mutating,
        targetElementId: 'PassFrame',
        ttlSec: 14,
        isPreview: true,
        source: 'preview',
      ),
    ],
    // Wave 3: Happy celebration, sleeping Zzz, and fresh TypeBot!
    [
      AgentCursorEvent(
        botId: 'demo_pin_01',
        role: AgentBotRole.pin,
        modelSlot: 'AGY·Hydrogen',
        accountAlias: '#1',
        effort: EffortLevel.low,
        mood: RobotMood.sleeping,
        thought: 'Chilling · Zzz...',
        intentTitle: 'Idle · resting',
        phase: AgentCursorPhase.parked,
        ttlSec: 5,
        isPreview: true,
        source: 'preview',
      ),
      AgentCursorEvent(
        botId: 'demo_qa_08',
        role: AgentBotRole.qa,
        modelSlot: '0-Tok',
        accountAlias: 'Local',
        effort: EffortLevel.local,
        mood: RobotMood.happy,
        thought: 'Woohoo! 7/7 tests GREEN!',
        intentTitle: 'Contrast 12.5:1 AAA',
        phase: AgentCursorPhase.verifying,
        targetElementId: 'Body',
        ttlSec: 10,
        isPreview: true,
        source: 'preview',
      ),
      AgentCursorEvent(
        botId: 'demo_type_07',
        role: AgentBotRole.type,
        modelSlot: 'AGY·Helium',
        accountAlias: '#3',
        effort: EffortLevel.high,
        mood: RobotMood.happy,
        thought: 'Tabular nums look sharp!',
        intentTitle: 'Tuning headline scale',
        phase: AgentCursorPhase.inspecting,
        targetElementId: 'PayKPI',
        ttlSec: 12,
        isPreview: true,
        source: 'preview',
      ),
    ],
    // Wave 4: Retiring finished bots & spawning fresh cycle
    [
      AgentCursorEvent(
        botId: 'demo_graphic_04',
        role: AgentBotRole.graphic,
        modelSlot: 'AGY·Helium',
        accountAlias: '#2',
        effort: EffortLevel.med,
        mood: RobotMood.sleeping,
        thought: 'Cutout done -> sleeping',
        intentTitle: 'Cutout saved',
        phase: AgentCursorPhase.dead,
        ttlSec: 0,
        isPreview: true,
        source: 'preview',
      ),
      AgentCursorEvent(
        botId: 'demo_stroke_05',
        role: AgentBotRole.stroke,
        modelSlot: 'Codex',
        accountAlias: '#3',
        effort: EffortLevel.med,
        mood: RobotMood.talking,
        thought: 'Checking rim with QA!',
        intentTitle: 'Rim verified',
        phase: AgentCursorPhase.handoff,
        targetElementId: 'PassFrame',
        handoffToBotId: 'demo_qa_08',
        handoffMessage: 'Stroke tuned -> QA check',
        ttlSec: 6,
        isPreview: true,
        source: 'preview',
      ),
    ],
  ];

  void start() {
    stop();
    _step = 0;
    MultiCursorOrchestrator.instance.setPreviewActive(true, onStop: stop);
    _fireStep();
    _timer = Timer.periodic(const Duration(milliseconds: 2400), (_) {
      _fireStep();
    });
  }

  void _fireStep() {
    final wave = _script[_step % _script.length];
    final ledger = AgentPoolLedger.instance;
    for (int i = 0; i < wave.length; i++) {
      final base = wave[i];
      final acc = ledger.accountForSlot(_step + i);
      final tool = switch (base.role) {
        AgentBotRole.stroke => CursorToolKind.grabHand,
        AgentBotRole.palette => CursorToolKind.grabHand,
        AgentBotRole.type => CursorToolKind.textIBeam,
        AgentBotRole.pin => CursorToolKind.tapFinger,
        AgentBotRole.tools => CursorToolKind.tapFinger,
        _ => CursorToolKind.pointer,
      };
      MultiCursorOrchestrator.instance.emitEvent(
        AgentCursorEvent(
          botId: base.botId,
          role: base.role,
          modelSlot: '${acc.provider}·${acc.modelName}',
          accountAlias: acc.accountLabel,
          effort: base.effort,
          mood: base.mood,
          toolKind: tool,
          quotaPct: acc.remainingPct,
          windowLabel: acc.formattedWindow,
          thought: base.thought,
          intentTitle: base.intentTitle,
          actionDetail: base.actionDetail,
          phase: base.phase,
          targetElementId: base.targetElementId,
          handoffToBotId: base.handoffToBotId,
          handoffMessage: base.handoffMessage,
          confidence: base.confidence,
          ttlSec: base.ttlSec,
          isPreview: base.isPreview,
          source: base.source,
        ),
      );
    }
    _step++;
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    if (MultiCursorOrchestrator.instance.previewActive) {
      MultiCursorOrchestrator.instance.setPreviewActive(false);
    }
  }
}
