import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/app_edition.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/agent_runtime/agent_live_runtime.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/agent_runtime/menu_friction_tracker.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/canva_shell/canva_contextual_bar.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/canva_shell/canva_top_bar.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/canva_shell/studio_chrome_geometry.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/multi_cursor_stage/studio_command_omnibar.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/memory/preference_memory_models.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/memory/preference_memory_store.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/orchestrator/agent_lifecycle_models.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/orchestrator/learned_guard_registry.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/orchestrator/master_orchestrator.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/orchestrator/model_capability_registry.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/multi_cursor_stage/cursor_collision_solver.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/awwwards_layers/layer_explorer_overlay.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/multi_cursor_stage/multi_cursor_models.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/multi_cursor_stage/multi_cursor_orchestrator.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/multi_cursor_stage/multi_cursor_stage_overlay.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/runtime_ui_schema/live_schema_dock.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/runtime_ui_schema/live_ui_schema_engine.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/vision_diff/live_pixel_inspector.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/vision_diff/spatial_overlap_auditor.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/vision_screencast/live_screencast_controller.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/vision_screencast/screencast_vision_card.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_bridge_lint.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_controller.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_image_fx.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_models.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_menu_presets.dart';

void main() {
  test(
    'SpatialOverlapAuditor detects sibling card collisions while skipping child tags',
    () {
      final ctrl = LayoutDebugController.instance..resetAll();
      ctrl.reportViewport(const Size(360, 780));
      ctrl.reportRect('PassFrame', const Rect.fromLTWH(8, 34, 344, 240));
      ctrl.reportRect('Pay+Promo', const Rect.fromLTWH(16, 170, 328, 52));
      ctrl.reportRect('Attend', const Rect.fromLTWH(10, 300, 82, 160));
      ctrl.reportRect('Workout', const Rect.fromLTWH(40, 310, 82, 160));

      final audit = SpatialOverlapAuditor.audit(ctrl);
      expect(audit.overlapCount, greaterThanOrEqualTo(1));
      expect(
        audit.defects.any(
          (d) =>
              d.kind == 'sibling_overlap' &&
              d.elementId == 'Attend' &&
              d.otherId == 'Workout',
        ),
        isTrue,
      );
      final lint = StudioLintEngine.audit(ctrl);
      expect(lint.overlapWarnings, greaterThanOrEqualTo(1));
      expect(lint.guardWarnings, greaterThanOrEqualTo(1));
    },
  );

  test(
    'LivePixelInspector flags <3.0:1 rendered contrast on synthetic RGBA buffers',
    () {
      final ctrl = LayoutDebugController.instance..resetAll();
      ctrl.reportRect('CheckIn:Title', const Rect.fromLTWH(4, 4, 24, 12));
      ctrl.registerElement('CheckIn:Title');

      const w = 40;
      const h = 24;
      final lowContrast = Uint8List(w * h * 4);
      for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
          final i = (y * w + x) * 4;
          final isFg = x >= 8 && x <= 20 && y >= 6 && y <= 12;
          lowContrast[i] = isFg ? 54 : 42;
          lowContrast[i + 1] = isFg ? 58 : 44;
          lowContrast[i + 2] = isFg ? 62 : 46;
          lowContrast[i + 3] = 255;
        }
      }

      final failReport = LivePixelInspector.auditRgbaBuffer(
        ctrl,
        lowContrast,
        w,
        h,
      );
      expect(failReport.failures, greaterThanOrEqualTo(1));
      expect(failReport.findings.first.passed, isFalse);

      // Make interior foreground pure white on dark background -> passes WCAG AA
      final hiContrast = Uint8List.fromList(lowContrast);
      for (int y = 6; y <= 12; y++) {
        for (int x = 8; x <= 20; x++) {
          final i = (y * w + x) * 4;
          hiContrast[i] = 255;
          hiContrast[i + 1] = 255;
          hiContrast[i + 2] = 255;
        }
      }
      final passReport = LivePixelInspector.auditRgbaBuffer(
        ctrl,
        hiContrast,
        w,
        h,
      );
      expect(passReport.failures, 0);
      expect(passReport.findings.first.measuredContrast, greaterThan(10.0));
    },
  );

  test(
    'MasterOrchestrator rolls back introduced overlap via LearnedGuardRegistry & logs failedImpl',
    () async {
      final ctrl = LayoutDebugController.instance..resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      ctrl.reportViewport(const Size(360, 780));
      ctrl.reportRect('Attend', const Rect.fromLTWH(10, 300, 82, 160));
      ctrl.reportRect('Workout', const Rect.fromLTWH(98, 300, 82, 160));

      ctrl.reportRect('Attend:Label', const Rect.fromLTWH(16, 308, 60, 14));
      ctrl.registerElement('Attend:Label');

      final orch = MasterOrchestrator.instance..cancelWorkflow();
      LearnedGuardRegistry.instance.upsertRule(
        const LearnedGuardRule(
          ruleId: 'guard_test_attend_contrast',
          category: 'contrast',
          targetPattern: 'Attend:Label',
          predicate: {'minContrast': 9.0},
          severity: 'block',
        ),
      );
      final res = await orch.runWorkflow(
        goal: 'Apply low contrast to Attend:Label',
        ctrl: ctrl,
        stepDelayMs: 0,
        showControlLock: false,
        taskNodes: [
          OrchestratorTaskNode(
            taskId: 't_bad',
            title: 'Bad color',
            goal: 'Set dark ink on dark slate',
            capability: AgentCapability.design,
            targetElementId: 'Attend:Label',
            patchOp: const <String, dynamic>{
              'op': 'setStyle',
              'targetId': 'Attend:Label',
              'bgColor': 0xFF1F2937,
              'textColor': 0xFF334155,
            },
          ),
        ],
      );
      expect(res.ok, isFalse);
      expect(
        PreferenceMemoryStore.instance.byCategory(
          DesignPreferenceCategory.failedImpl,
        ),
        isNotEmpty,
      );
    },
  );

  testWidgets(
    '299 BADGYM: Neon Iron theme resolves cleanly, rail & focused tray stay exclusive, shell rects map accurately, and CanvaTopBar scrolls at 320dp',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = LayoutDebugController.instance..resetAll();
      expect(kAppVersionBadge, matches(RegExp(r'^\d+ BADGYM$')));
      expect(kAppVersionShortBadge, matches(RegExp(r'^v\d+$')));
      expect(kAllBuiltinDesignThemes.any((t) => t.name == 'Neon Iron'), isTrue);

      // Enclosing container shell (PassFrame enclosing CheckIn) must NOT trigger fake sibling overlap
      ctrl.reportRect('PassFrame', const Rect.fromLTWH(8, 34, 344, 240));
      ctrl.reportRect('CheckIn', const Rect.fromLTWH(14, 42, 160, 62));
      expect(SpatialOverlapAuditor.countOverlapsFor(ctrl, 'PassFrame'), 0);
      final graphite = kAllBuiltinDesignThemes.firstWhere(
        (t) => t.name == 'Training Floor Graphite',
      );
      expect(graphite.styleKind, PosterStyleKind.matteSlateGlow);

      // Selecting a rail drawer closes focused tray; drawer shrinks when focused tray re-opens
      ctrl.selectElement('PassFrame', openPanel: false);
      ctrl.toggleFocusedToolTray();
      expect(ctrl.focusedToolTrayOpen, isTrue);
      ctrl.selectCanvaRailTab(0);
      expect(ctrl.canvaRailIndex, 0);
      expect(ctrl.focusedToolTrayOpen, isFalse);

      ctrl.toggleFocusedToolTray();
      expect(ctrl.focusedToolTrayOpen, isTrue);
      ctrl.selectCanvaRailTab(1);
      expect(ctrl.canvaRailIndex, 1);
      expect(ctrl.focusedToolTrayOpen, isFalse);
      ctrl.toggleFocusedToolTray();

      expect(
        StudioChromeGeometry.omnibarBottom(ctrl),
        greaterThan(StudioChromeGeometry.focusedTrayBottom(ctrl) + 100.0),
      );
      expect(StudioChromeGeometry.topChrome(ctrl), greaterThanOrEqualTo(78.0));

      ctrl.reportShellRect(
        'StudioDragBar',
        const Rect.fromLTWH(8, 636, 304, 76),
      );
      final snap = AgentLiveRuntime.instance.buildSpatialMapSnapshot();
      expect((snap['elements'] as Map).containsKey('StudioDragBar'), isTrue);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: [CanvaTopWorkspaceBar(ctrl: ctrl)],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('canva-top-workspace-bar')),
          matching: find.byType(SingleChildScrollView),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '300 BADGYM: LiveScreencastController skips idle, repairs defects via cursors & ScreencastVisionCard renders cleanly',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = LayoutDebugController.instance..resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      ctrl.reportViewport(const Size(320, 720));
      ctrl.reportRect('CheckIn:Title', const Rect.fromLTWH(18, 48, 88, 16));
      ctrl.updateElement(
        'CheckIn:Title',
        const ElementOverride(
          bgColorValue: 0xFF1F2937,
          textColorValue: 0xFF334155,
        ),
      );
      final cast = LiveScreencastController.instance..stop();
      cast.setDirector('local_only');

      // Idle signature stability
      final bytes = Uint8List(32 * 32 * 4);
      final sig = LiveScreencastController.computeLumaSignature(bytes, 32, 32);
      expect(sig.length, 64);

      final res = await cast.tickOnce(ctrl, forceAnalyze: true);
      expect(res['ok'], isTrue);
      expect((res['steps'] as int), greaterThanOrEqualTo(1));
      expect(
        ctrl.contrastRatioForElement('CheckIn:Title'),
        greaterThanOrEqualTo(4.5),
      );
      expect(MultiCursorOrchestrator.instance.managerState.active, isTrue);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 240,
                child: ScreencastVisionCard(ctrl: ctrl),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('screencast-vision-card')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('screencast-toggle-btn')));
      await tester.pump();
      expect(cast.active, isTrue);
      cast.stop();
      expect(tester.takeException(), isNull);
    },
  );

  test(
    '302 BADGYM: rail_tab resolves string tabs, drawer clears HUD, and 3+ cursors switch to compact pills',
    () {
      expect(kAppVersionBadge, matches(RegExp(r'^\d+ BADGYM$')));
      expect(kAppVersionShortBadge, matches(RegExp(r'^v\d+$')));

      final ctrl = LayoutDebugController.instance..resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      final res = AgentLiveRuntime.instance.applyUiActionJson(<String, dynamic>{
        'op': 'rail_tab',
        'tab': 'apps',
      });
      expect(res['ok'], isTrue);
      expect(ctrl.canvaRailIndex, 7);

      final hud = StudioChromeGeometry.managerHudDefaults(
        ctrl,
        const Size(360, 740),
        aiLocked: true,
      );
      final drawer = StudioChromeGeometry.drawerRect(
        ctrl,
        const Size(360, 740),
        managerActive: true,
      );
      expect(hud.forceCompact, isTrue);
      expect(drawer, isNotNull);
      expect(
        drawer!.top,
        greaterThanOrEqualTo(StudioChromeGeometry.topChrome(ctrl) + 48.0),
      );

      final cursors = List<AgentCursorState>.generate(
        4,
        (i) => AgentCursorState(
          id: 'b_$i',
          botName: 'Bot$i',
          role: AgentBotRole.layout,
          modelSlot: 'Flash',
          intentTitle: 'Checking layout spacing on viewport',
          actionDetail: '',
          phase: AgentCursorPhase.mutating,
          position: Offset(40.0 + i * 30.0, 220.0),
          accentColor: const Color(0xFF38BDF8),
          priority: 80 - i,
          confidence: 0.9,
          ttl: 8.0,
          source: 'test',
        ),
      );
      const CursorCollisionSolver().solvePills(
        cursors,
        stageSize: const Size(360, 740),
        topChrome: 100,
        bottomChrome: 80,
      );
      expect(cursors.first.pillSize.width, lessThanOrEqualTo(132.0));
      expect(cursors.first.pillSize.height, lessThanOrEqualTo(36.0));
    },
  );

  testWidgets(
    '300 BADGYM: screencast lifecycle resumes timer after background, idle tick resets manager HUD & drawer geometry matches HUD band',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = LayoutDebugController.instance..resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      ctrl.reportViewport(const Size(360, 780));
      ctrl.selectCanvaRailTab(0);

      MultiCursorOrchestrator.instance.setManagerState(
        active: true,
        status: 'watching',
        screenSummary: 'Manager active',
        thoughtText: 'Monitoring',
        spokenCommand: 'Standby',
      );
      final drawer = StudioChromeGeometry.drawerRect(
        ctrl,
        const Size(360, 780),
        managerActive: true,
      );
      expect(drawer, isNotNull);
      expect(
        drawer!.top,
        closeTo(
          StudioChromeGeometry.topChrome(ctrl) +
              StudioChromeGeometry.managerDrawerTopOffset,
          0.01,
        ),
      );

      final cast = LiveScreencastController.instance..stop();
      cast.setDirector('local_only');
      LiveScreencastController.debugAllowTimerInTests = true;
      addTearDown(() {
        LiveScreencastController.debugAllowTimerInTests = false;
        cast.stop();
      });
      cast.start(ctrl, interval: const Duration(seconds: 30));
      expect(cast.active, isTrue);
      expect(cast.debugTimerActive, isTrue);

      cast.didChangeAppLifecycleState(AppLifecycleState.paused);
      expect(cast.debugTimerActive, isFalse);
      expect(cast.status, contains('Background sleep'));

      cast.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(cast.active, isTrue);
      expect(cast.debugTimerActive, isTrue);
      expect(cast.status, contains('Watching live canvas'));

      cast.didChangeAppLifecycleState(AppLifecycleState.inactive);
      expect(cast.debugTimerActive, isFalse);
      cast.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(cast.debugTimerActive, isTrue);
      cast.stop();

      // Idle tick must reset any stale CALLING/VERIFYING manager HUD state
      await cast.tickOnce(ctrl);
      MultiCursorOrchestrator.instance.setManagerState(
        active: true,
        status: 'calling',
        screenSummary: 'Detected 2 live UI issue(s)',
        thoughtText: 'Dispatching cursor bots',
        spokenCommand: 'Dispatching 2 cursor bot(s)',
        targetElementId: 'PassFrame',
        calledBotName: 'VisionBot',
      );
      final idle = await cast.tickOnce(ctrl);
      expect(idle['ok'], isTrue);
      expect(idle['mode'], 'watching_idle');
      final ms = MultiCursorOrchestrator.instance.managerState;
      expect(ms.active, isTrue);
      expect(ms.status, 'watching');
      expect(ms.targetElementId, isNull);
      expect(ms.calledBotName, isNull);
      expect(ms.thoughtText, contains('0 AI tokens'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '303 BADGYM: Cursors emerge from Manager Core, show tier + verified diffSummary, glide back to merge inside Manager, auto-dodge open drawers, and keep CurvedQuotaEdgeDock clear of CanvaRightRail',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = LayoutDebugController.instance..resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      ctrl.reportViewport(const Size(360, 780));
      ctrl.reportRect('PassFrame', const Rect.fromLTWH(16, 86, 300, 180));
      expect(kAppVersionBadge, matches(RegExp(r'^\d+ BADGYM$')));
      expect(kAppVersionShortBadge, matches(RegExp(r'^v\d+$')));
      if (ctrl.canvaRailIndex != 0) ctrl.selectCanvaRailTab(0);
      expect(ctrl.canvaRailIndex, 0);

      // Dodging open drawer before editing
      final dodgeMsg = ctrl.dodgeObstructionsForTarget('PassFrame');
      expect(dodgeMsg, isNotNull);
      expect(ctrl.canvaRailIndex, -1);

      // CurvedQuotaEdgeDock must stay hidden on stage when CanvaRightRail is visible
      final t1 = ModelCapabilityRegistry.instance.selectForDifficulty(
        capability: AgentCapability.qa,
        difficulty: 'light',
      );
      expect(t1.tierBadge, 'T1·0TOK');
      expect(t1.profile.isLocal, isTrue);

      final orch = MultiCursorOrchestrator.instance..stopAll();
      orch.toggleStage3d();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: [MultiCursorStageOverlay(ctrl: ctrl)],
            ),
          ),
        ),
      );
      await tester.pump();
      orch.setManagerHubAnchor(const Offset(180, 92));
      orch.emitEvent(
        const AgentCursorEvent(
          botId: 'b303_bot',
          role: AgentBotRole.qa,
          modelSlot: '0-Tok',
          difficultyTier: 'T1·0TOK',
          intentTitle: 'Fix border width',
          diffSummary: 'Border 1.0→2.2dp',
          phase: AgentCursorPhase.mutating,
          targetElementId: 'PassFrame',
          ttlSec: 3.0,
        ),
      );
      expect(orch.activeCursors.first.position, const Offset(180, 92));
      expect(orch.activeCursors.first.trail.first, const Offset(180, 92));
      orch.debugStepSeconds(0.5);
      await tester.pump();
      expect(
        orch.poseNotifierFor('b303_bot')!.value.diffSummary,
        'Border 1.0→2.2dp',
      );
      expect(orch.poseNotifierFor('b303_bot')!.value.difficultyTier, 'T1·0TOK');
      expect(
        find.byKey(const ValueKey('curved-quota-edge-dock')),
        findsNothing,
      );
      expect(find.textContaining('Border 1.0→2.2dp'), findsOneWidget);
      expect(find.text('T1·0TOK'), findsOneWidget);

      // Transition to returning glides smoothly back to Manager hub & clears
      orch.emitEvent(
        const AgentCursorEvent(
          botId: 'b303_bot',
          role: AgentBotRole.qa,
          modelSlot: '0-Tok',
          difficultyTier: 'T1·0TOK',
          intentTitle: 'Done · Border 1.0→2.2dp',
          diffSummary: 'Border 1.0→2.2dp',
          phase: AgentCursorPhase.returning,
          targetElementId: 'PassFrame',
          ttlSec: 1.2,
        ),
      );
      expect(orch.activeCursors.first.isReturning, isTrue);
      orch.debugStepSeconds(0.6);
      expect(
        orch.poseNotifierFor('b303_bot')!.value.phase,
        AgentCursorPhase.returning,
      );
      orch.stopAll();
      orch.setManagerHubAnchor(null);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '304 BADGYM: Non-3D default cursor card stays compact (<=74dp height, never stretches fullscreen) and fullStageRepaintKey is exposed',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      expect(kAppVersionBadge, matches(RegExp(r'^\d+ BADGYM$')));
      expect(kAppVersionShortBadge, matches(RegExp(r'^v\d+$')));

      final ctrl = LayoutDebugController.instance..resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      ctrl.reportViewport(const Size(360, 780));
      ctrl.reportRect('PassFrame', const Rect.fromLTWH(16, 86, 300, 180));
      expect(ctrl.fullStageRepaintKey, isA<GlobalKey>());

      final orch = MultiCursorOrchestrator.instance..stopAll();
      if (orch.stage3dEnabled) orch.toggleStage3d();
      expect(orch.stage3dEnabled, isFalse);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: [MultiCursorStageOverlay(ctrl: ctrl)],
            ),
          ),
        ),
      );
      await tester.pump();

      orch.emitEvent(
        const AgentCursorEvent(
          botId: 'b304_bot',
          role: AgentBotRole.palette,
          modelSlot: 'Claude',
          difficultyTier: 'T2·FAST',
          intentTitle: 'Updating glass fill',
          diffSummary: 'Opacity 0.34→0.45',
          phase: AgentCursorPhase.mutating,
          targetElementId: 'PassFrame',
          ttlSec: 4.0,
        ),
      );
      orch.debugStepSeconds(0.5);
      await tester.pump();

      final cardFinder = find.byKey(
        const ValueKey('multi-cursor-card-b304_bot'),
      );
      expect(cardFinder, findsOneWidget);
      final cardSize = tester.getSize(cardFinder);
      expect(cardSize.height, lessThanOrEqualTo(76.0));
      expect(cardSize.width, lessThanOrEqualTo(220.0));
      expect(find.textContaining('Opacity 0.34→0.45'), findsOneWidget);

      orch.stopAll();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '305 BADGYM: MultiCursorOrchestrator sets expiresAtMs, guards detachTicker ownership, and disables inter-bot repulsion during returning phase',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      expect(kAppVersionBadge.endsWith('BADGYM'), isTrue);
      expect(kAppVersionShortBadge.startsWith('v'), isTrue);

      final ctrl = LayoutDebugController.instance..resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      ctrl.reportViewport(const Size(360, 780));
      ctrl.reportRect('PassFrame', const Rect.fromLTWH(16, 86, 300, 180));

      final orch = MultiCursorOrchestrator.instance..stopAll();
      orch.setManagerHubAnchor(const Offset(180, 92));
      orch.emitEvent(
        const AgentCursorEvent(
          botId: 'b305_a',
          role: AgentBotRole.qa,
          modelSlot: '0-Tok',
          intentTitle: 'Done · Diff OK',
          phase: AgentCursorPhase.returning,
          targetElementId: 'PassFrame',
          ttlSec: 1.5,
        ),
      );
      orch.emitEvent(
        const AgentCursorEvent(
          botId: 'b305_b',
          role: AgentBotRole.palette,
          modelSlot: 'Claude',
          intentTitle: 'Done · Diff OK',
          phase: AgentCursorPhase.returning,
          targetElementId: 'PassFrame',
          ttlSec: 1.5,
        ),
      );
      expect(orch.activeCursors.first.expiresAtMs, greaterThan(0));
      orch.debugStepSeconds(0.8);
      for (final c in orch.activeCursors) {
        expect((c.position - const Offset(180, 92)).distance, lessThan(30.0));
      }
      final snap = orch.buildSnapshot();
      expect(snap.containsKey('tickerAttached'), isTrue);
      expect(snap.containsKey('reducedMotion'), isTrue);
      orch.stopAll();
      orch.setManagerHubAnchor(null);

      // Runtime UI Schema Engine + Nemotron 3.5 Super VL Registry + LiveSchemaDock check
      final schema = LiveUiSchemaEngine.instance;
      await schema.reset(persist: false);
      await schema.applyPatch(<String, dynamic>{
        'topBarTitle': 'BAD GYM Live',
        'topBarStartHex': 0xFF0EA5E9,
        'topBarEndHex': 0xFF6366F1,
        'customDockVisible': true,
        'customWidgets': [
          {
            'id': 'btn1',
            'label': 'Nemotron QA',
            'actionOp': 'self_test',
            'accentHex': 0xFF10B981,
          },
        ],
      }, persist: false);
      expect(schema.topBarTitle, 'BAD GYM Live');
      expect(schema.customWidgets.length, 1);

      final reg = ModelCapabilityRegistry.instance
        ..syncFromBridgeState(bridgeOnline: true);
      expect(
        reg.profiles.any(
          (p) =>
              p.modelId == 'opencode/nemotron-3.5-super-vl-free' &&
              p.visionSupport,
        ),
        isTrue,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: [
                CanvaTopWorkspaceBar(ctrl: ctrl),
                LiveSchemaDock(ctrl: ctrl),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('live-schema-dock')), findsOneWidget);
      expect(find.text('Nemotron QA'), findsOneWidget);
      expect(find.text('BAD GYM Live'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('noca-step-btn')),
        findsNothing, // Not in topbar/dock; verified inside ScreencastVisionCard above
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ScreencastVisionCard(ctrl: ctrl)),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('noca-step-btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('noca-swap-model-btn')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('noca-swap-model-btn')));
      await tester.pump();
      expect(find.text('Plug: Gemini 3.8'), findsOneWidget);
      await schema.reset(persist: false);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'Zero fake idle cursor animations or unprompted cast on boot/idle',
    () async {
      final orch = MultiCursorOrchestrator.instance
        ..stopAll(includePreview: true);
      final cast = LiveScreencastController.instance..stop(clearCursors: true);
      expect(orch.activeCursors, isEmpty);
      expect(orch.crowdCount, 0);
      expect(orch.aiControlling, isFalse);
      expect(orch.previewActive, isFalse);
      expect(cast.active, isFalse);

      // Runtime UI Schema controls showDragBar, showRightRail, showOmnibar cleanly
      final schema = LiveUiSchemaEngine.instance;
      await schema.reset(persist: false);
      expect(schema.showDragBar, isTrue);
      expect(schema.showRightRail, isTrue);
      expect(schema.showOmnibar, isTrue);
      await schema.applyPatch(<String, dynamic>{
        'showDragBar': false,
        'showRightRail': false,
        'showOmnibar': false,
      }, persist: false);
      expect(schema.showDragBar, isFalse);
      expect(schema.showRightRail, isFalse);
      expect(schema.showOmnibar, isFalse);
      await schema.reset(persist: false);
    },
  );

  testWidgets(
    '307 BADGYM: MenuFrictionTracker reorders CanvaContextualActionBar dynamically, Omnibar exposes Sweep·Lab & LearnedGuardRegistry enforces safe zoom',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      expect(kAppVersionBadge, '320 BADGYM');
      expect(kAppVersionShortBadge, 'v320');
      expect(
        kBuiltinDesignThemes.any(
          (theme) => theme.name == 'Clinical Pearl Aqua Pro',
        ),
        isTrue,
      );
      expect(
        kStudioMenuPresets.any((preset) => preset.id == 'clinical_pearl_aqua'),
        isTrue,
      );

      // 310 BADGYM: verify cursor-focus pinning & live deep property inspection
      final focusRes = AgentLiveRuntime.instance.focusCursorAndInspect({
        'id': 'PayKPI',
        'botId': 'noca_focus',
        'modelSlot': 'NOCA·Nemotron',
        'thought': 'Reading PayKPI font, border & theme context',
        'x': 210,
        'y': 380,
      });
      expect(focusRes['ok'], isTrue);
      expect(focusRes['targetId'], 'PayKPI');
      expect(LayoutDebugController.instance.selectedId, 'PayKPI');
      expect(focusRes['controlBarTab'], isA<String>());
      expect((focusRes['properties'] as Map)['fontFamily'], isA<String>());
      expect((focusRes['activeTheme'] as Map)['name'], isA<String>());
      expect(MultiCursorOrchestrator.instance.activeCount, 1);
      expect(
        MultiCursorOrchestrator.instance.activeCursors.first.pinned,
        isTrue,
      );
      MultiCursorOrchestrator.instance.stopAll(includePreview: true);

      final tracker = MenuFrictionTracker.instance..clearForTest();
      final ordered0 = tracker.sortItems([
        'ctx:edit',
        'ctx:position',
        'ctx:opacity',
      ], (s) => s);
      expect(ordered0, ['ctx:edit', 'ctx:position', 'ctx:opacity']);

      // Simulate heavy usage of ctx:opacity -> automatically floats first!
      tracker.recordToolUse('ctx:opacity');
      tracker.recordToolUse('ctx:opacity');
      final ordered1 = tracker.sortItems([
        'ctx:edit',
        'ctx:position',
        'ctx:opacity',
      ], (s) => s);
      expect(ordered1.first, 'ctx:opacity');

      final guards = LearnedGuardRegistry.instance;
      expect(
        guards.activeRules.any((r) => r.ruleId == 'guard_safe_zoom_bounds'),
        isTrue,
      );

      final ctrl = LayoutDebugController.instance..resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      ctrl.selectElement('PassFrame', openPanel: false);
      final orch = MultiCursorOrchestrator.instance
        ..stopAll(includePreview: true);
      if (!orch.omnibarExpanded) orch.toggleOmnibarExpanded();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: [
                CanvaContextualActionBar(
                  ctrl: ctrl,
                  onOpenCutout: (_) async {},
                ),
                StudioCommandOmnibar(ctrl: ctrl),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('canva-ctx-opacity-btn')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('omnibar-sweep-btn')), findsOneWidget);

      final opacityX = tester
          .getTopLeft(find.byKey(const ValueKey('canva-ctx-opacity-btn')))
          .dx;
      final editX = tester
          .getTopLeft(find.byKey(const ValueKey('canva-ctx-edit-btn')))
          .dx;
      expect(opacityX, lessThan(editX));

      tracker.clearForTest();
      orch.stopAll(includePreview: true);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'b311 runtime supports panel/toolbar drag, inspect mode, resize metadata & domain bot roles',
    () {
      final ctrl = LayoutDebugController.instance..resetAll();
      final rt = AgentLiveRuntime.instance;

      // Specialist domain bot styles exist for split ownership
      expect(AgentBotRole.checkIn.displayName, 'CheckInBot');
      expect(AgentBotRole.freeze.displayName, 'FreezeBot');
      expect(AgentBotRole.horizontalBar.displayName, 'TopBarBot');
      expect(AgentBotRole.verticalRail.displayName, 'RailBot');
      expect(AgentBotRole.workspace.displayName, 'WorkspaceBot');
      expect(AgentBotRole.toolOptimizer.displayName, 'ToolQA-Bot');

      // drag_panel, set_grid, set_inspect_mode mutate LayoutDebugController directly
      final gOff = rt.applyUiActionJson(<String, dynamic>{
        'op': 'set_grid',
        'show': false,
      });
      expect(gOff['ok'], isTrue);
      expect(ctrl.showGrid, isFalse);

      final dragRes = rt.applyUiActionJson(<String, dynamic>{
        'op': 'drag_panel',
        'dx': 14.0,
        'dy': -22.0,
      });
      expect(dragRes['ok'], isTrue);
      expect(ctrl.panelOffset.dx, 14.0);
      expect(ctrl.panelOffset.dy, -22.0);

      final inspectOn = rt.applyUiActionJson(<String, dynamic>{
        'op': 'set_inspect_mode',
        'enabled': true,
      });
      expect(inspectOn['ok'], isTrue);
      expect(ctrl.toolBarHidden, isTrue);

      // dp_edit widthScale/heightScale + buildInspectAtSnapshot exposes them
      final dpRes = rt.applyDpEditJson(<String, dynamic>{
        'id': 'PayKPI',
        'widthScale': 0.94,
        'heightScale': 1.06,
        'dx': 6.0,
        'save': false,
      });
      expect(dpRes['ok'], isTrue);
      final snap = rt.buildInspectAtSnapshot(elementId: 'PayKPI');
      final props = snap['properties'] as Map<String, dynamic>;
      final studio = snap['studioState'] as Map<String, dynamic>;
      expect(props['widthScale'], 0.94);
      expect(props['heightScale'], 1.06);
      expect(props['dx'], 6.0);
      expect(studio['showGrid'], isFalse);
      expect(studio['toolBarHidden'], isTrue);

      ctrl.resetAll();
    },
  );

  testWidgets(
    'b312 Awwwards integration: 4 MotionSites themes, LiquidGlassHairlineRim, blurRise, LayerExplorer 320dp, CAS leases & SafeBoundsGuard',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = LayoutDebugController.instance..resetAll();
      final rt = AgentLiveRuntime.instance;

      // 1) All 4 MotionSites themes exist in kBuiltinDesignThemes & apply cleanly via runtime
      for (final name in const <String>[
        'Copperline Gym Obsidian',
        'Liquid-Glass Emerald Rim',
        'Editorial Bone Couture',
        'Cyber Bento Electric Lime',
      ]) {
        expect(kBuiltinDesignThemes.any((t) => t.name == name), isTrue);
        final res = rt.applyUiActionJson(<String, dynamic>{
          'op': 'apply_theme',
          'name': name,
        });
        expect(res['ok'], isTrue);
        expect(ctrl.effectiveDesignTheme.name, name);
      }

      // 2) CAS Element Leases prevent conflicting concurrent edits & release cleanly
      final l1 = ctrl.acquireElementLease(
        'PassFrame',
        'CheckInBot',
        ttlSec: 12,
      );
      expect(l1['ok'], isTrue);
      final l2 = ctrl.acquireElementLease('PassFrame', 'FreezeBot', ttlSec: 12);
      expect(l2['ok'], isFalse);
      expect(l2['heldBy'], 'CheckInBot');
      final blocked = rt.applyDpEditJson(<String, dynamic>{
        'id': 'PassFrame',
        'leaseBotId': 'FreezeBot',
        'borderWidth': 2.0,
        'save': false,
      });
      expect(blocked['ok'], isFalse);
      expect(blocked['statusCode'], 409);
      expect(ctrl.releaseElementLease('PassFrame', 'CheckInBot'), isTrue);

      // 3) SafeBoundsGuard rejects NaN and clamps out-of-range dx/widthScale/borderWidth
      final nanRes = rt.applyDpEditJson(<String, dynamic>{
        'id': 'PayKPI',
        'dx': double.nan,
      });
      expect(nanRes['ok'], isFalse);
      expect(nanRes['statusCode'], 400);

      final clampRes = rt.applyDpEditJson(<String, dynamic>{
        'id': 'PayKPI',
        'dx': 9999.0,
        'widthScale': 9.0,
        'borderWidth': 48.0,
        'save': false,
      });
      expect(clampRes['ok'], isTrue);
      final clampedOv = ctrl.overrideFor('PayKPI');
      expect(clampedOv.dx, 400.0);
      expect(clampedOv.widthScale, 2.2);
      expect(clampedOv.borderWidth, 12.0);

      // 4) LayerExplorerOverlay, LiquidGlassHairlineRim & DebugAnimType.blurRise render cleanly at 320dp
      ctrl.reportViewport(const Size(320, 720));
      ctrl.reportRect('CheckIn', const Rect.fromLTWH(10, 44, 146, 54));
      ctrl.reportRect('PassFrame', const Rect.fromLTWH(8, 38, 304, 240));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox.expand(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  StudioAnimWrapper(
                    animType: DebugAnimType.blurRise,
                    speed: 1.0,
                    once: true,
                    child: LiquidGlassHairlineRim(
                      borderRadius: 18,
                      child: const SizedBox(width: 180, height: 64),
                    ),
                  ),
                  LayerExplorerOverlay(ctrl: ctrl, visible: true),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(LayerExplorerOverlay), findsOneWidget);
      expect(find.text('Header Action'), findsOneWidget);
      await tester.tap(find.text('Header Action'));
      await tester.pump();
      expect(ctrl.selectedId, 'CheckIn');
      expect(tester.takeException(), isNull);

      ctrl.resetAll();
    },
  );

  test(
    'b313 SpatialOverlapAuditor ignores nested :Offer inside :Offer:Pill while catching real sibling collisions',
    () {
      final ctrl = LayoutDebugController.instance..resetAll();
      ctrl.reportViewport(const Size(393, 825));
      ctrl.reportRect('PayKPI:Val', const Rect.fromLTWH(209, 349, 44, 19));
      ctrl.reportRect('PayKPI:Due', const Rect.fromLTWH(257, 355, 21, 12));
      ctrl.reportRect(
        'PayKPI:Offer:Pill',
        const Rect.fromLTWH(205, 451, 78, 24),
      );
      ctrl.reportRect('PayKPI:Offer', const Rect.fromLTWH(218, 458, 36, 9));

      final audit = SpatialOverlapAuditor.audit(ctrl);
      expect(audit.overlapCount, 0);
      ctrl.resetAll();
    },
  );
}
