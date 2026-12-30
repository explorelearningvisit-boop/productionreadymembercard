import 'dart:async';

import 'multi_cursor_models.dart';
import 'multi_cursor_orchestrator.dart';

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
    // Wave 1: 3 bots wake simultaneously around CheckIn, PassFrame, Attend
    [
      AgentCursorEvent(
        botId: 'demo_pin_01',
        role: AgentBotRole.pin,
        modelSlot: 'AGY#1',
        intentTitle: 'Scoring H2R poster DNA',
        actionDetail: 'sharp angle · emerald accent',
        phase: AgentCursorPhase.born,
        targetElementId: 'Attend',
        ttlSec: 12,
        isPreview: true,
        source: 'preview',
      ),
      AgentCursorEvent(
        botId: 'demo_layout_02',
        role: AgentBotRole.layout,
        modelSlot: 'OpenCode',
        intentTitle: 'Scanning 360dp bounds',
        actionDetail: 'checking zero overflow',
        phase: AgentCursorPhase.inspecting,
        targetElementId: 'PassFrame',
        ttlSec: 12,
        isPreview: true,
        source: 'preview',
      ),
      AgentCursorEvent(
        botId: 'demo_palette_03',
        role: AgentBotRole.palette,
        modelSlot: 'Claude',
        intentTitle: 'Sampling glass frost',
        actionDetail: 'Pearl 91% · AA contrast',
        phase: AgentCursorPhase.inspecting,
        targetElementId: 'CheckIn',
        ttlSec: 12,
        isPreview: true,
        source: 'preview',
      ),
    ],
    // Wave 2: GraphicBot + CropBot fan out around Attend with PinBot handoff
    [
      AgentCursorEvent(
        botId: 'demo_pin_01',
        role: AgentBotRole.pin,
        modelSlot: 'AGY#1',
        intentTitle: 'Handing ref -> GraphicBot',
        phase: AgentCursorPhase.handoff,
        targetElementId: 'Attend',
        handoffToBotId: 'demo_graphic_04',
        handoffMessage: 'H2R subject ready -> extract transparent PNG',
        ttlSec: 6,
        isPreview: true,
        source: 'preview',
      ),
      AgentCursorEvent(
        botId: 'demo_graphic_04',
        role: AgentBotRole.graphic,
        modelSlot: 'AGY#2',
        intentTitle: 'Extracting cutout mask',
        actionDetail: 'α>8 edge clean',
        phase: AgentCursorPhase.mutating,
        targetElementId: 'Attend',
        ttlSec: 12,
        isPreview: true,
        source: 'preview',
      ),
      AgentCursorEvent(
        botId: 'demo_stroke_05',
        role: AgentBotRole.stroke,
        modelSlot: 'Codex',
        intentTitle: 'Border 1.0 → 2.0dp',
        actionDetail: 'thin rim highlight',
        phase: AgentCursorPhase.mutating,
        targetElementId: 'PassFrame',
        ttlSec: 12,
        isPreview: true,
        source: 'preview',
      ),
    ],
    // Wave 3: CropBot tightens alpha, TypeBot tunes KPI tracking, PinBot parks
    [
      AgentCursorEvent(
        botId: 'demo_pin_01',
        role: AgentBotRole.pin,
        modelSlot: 'AGY#1',
        intentTitle: 'Ref passed · idling',
        phase: AgentCursorPhase.parked,
        ttlSec: 3,
        isPreview: true,
        source: 'preview',
      ),
      AgentCursorEvent(
        botId: 'demo_crop_06',
        role: AgentBotRole.crop,
        modelSlot: '0-Tok',
        intentTitle: 'Cropping pad 14 → 2dp',
        actionDetail: 'tight bbox locked',
        phase: AgentCursorPhase.mutating,
        targetElementId: 'Attend',
        ttlSec: 10,
        isPreview: true,
        source: 'preview',
      ),
      AgentCursorEvent(
        botId: 'demo_type_07',
        role: AgentBotRole.type,
        modelSlot: 'AGY#3',
        intentTitle: 'Tuning headline scale',
        actionDetail: 'tabular numerals on',
        phase: AgentCursorPhase.inspecting,
        targetElementId: 'Workout',
        ttlSec: 10,
        isPreview: true,
        source: 'preview',
      ),
    ],
    // Wave 4: QA-Bot verifies, GraphicBot hands off, LayoutBot celebrates
    [
      AgentCursorEvent(
        botId: 'demo_qa_08',
        role: AgentBotRole.qa,
        modelSlot: '0-Tok',
        intentTitle: 'Contrast 12.5:1 AAA',
        actionDetail: '0 collisions · 0 errors',
        phase: AgentCursorPhase.verifying,
        targetElementId: 'PassFrame',
        ttlSec: 8,
        isPreview: true,
        source: 'preview',
      ),
      AgentCursorEvent(
        botId: 'demo_stroke_05',
        role: AgentBotRole.stroke,
        modelSlot: 'Codex',
        intentTitle: 'Rim verified -> done',
        phase: AgentCursorPhase.handoff,
        targetElementId: 'PassFrame',
        handoffToBotId: 'demo_qa_08',
        handoffMessage: 'Stroke tuned -> QA contrast check',
        ttlSec: 4,
        isPreview: true,
        source: 'preview',
      ),
      AgentCursorEvent(
        botId: 'demo_palette_03',
        role: AgentBotRole.palette,
        modelSlot: 'Claude',
        intentTitle: 'Emerald tint balanced',
        phase: AgentCursorPhase.verifying,
        targetElementId: 'CheckIn',
        ttlSec: 5,
        isPreview: true,
        source: 'preview',
      ),
    ],
    // Wave 5: Clean retirement wave -> bots sleep back to DORMANT
    [
      AgentCursorEvent(
        botId: 'demo_graphic_04',
        role: AgentBotRole.graphic,
        modelSlot: 'AGY#2',
        intentTitle: 'Cutout saved -> sleeping',
        phase: AgentCursorPhase.dead,
        ttlSec: 0,
        isPreview: true,
        source: 'preview',
      ),
      AgentCursorEvent(
        botId: 'demo_crop_06',
        role: AgentBotRole.crop,
        modelSlot: '0-Tok',
        intentTitle: 'Crop done -> sleeping',
        phase: AgentCursorPhase.dead,
        ttlSec: 0,
        isPreview: true,
        source: 'preview',
      ),
      AgentCursorEvent(
        botId: 'demo_layout_02',
        role: AgentBotRole.layout,
        modelSlot: 'OpenCode',
        intentTitle: '360dp PASS -> parked',
        phase: AgentCursorPhase.parked,
        ttlSec: 3,
        isPreview: true,
        source: 'preview',
      ),
      AgentCursorEvent(
        botId: 'demo_qa_08',
        role: AgentBotRole.qa,
        modelSlot: '0-Tok',
        intentTitle: 'All checks green ✓',
        phase: AgentCursorPhase.verifying,
        targetElementId: 'Attend',
        ttlSec: 4,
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
    for (final ev in wave) {
      MultiCursorOrchestrator.instance.emitEvent(ev);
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
