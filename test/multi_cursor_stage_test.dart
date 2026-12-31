import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/studio_editor/canva_studio_bar.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_controller.dart';

void main() {
  double overlapArea(Rect a, Rect b) {
    final ix =
        (a.right < b.right ? a.right : b.right) -
        (a.left > b.left ? a.left : b.left);
    final iy =
        (a.bottom < b.bottom ? a.bottom : b.bottom) -
        (a.top > b.top ? a.top : b.top);
    return (ix > 0 && iy > 0) ? ix * iy : 0.0;
  }

  test(
    'CursorCollisionSolver guarantees 0 pill-to-pill overlap for 6 bots on same card at 320/360/390dp',
    () {
      const solver = CursorCollisionSolver();
      const targetRect = Rect.fromLTWH(80, 180, 180, 120);

      for (final width in [320.0, 360.0, 390.0]) {
        final stage = Size(width, 720);
        final bots = List.generate(6, (i) {
          final role = AgentBotRole.values[i];
          final phase = i == 0
              ? AgentCursorPhase.mutating
              : AgentCursorPhase.inspecting;
          return AgentCursorState(
            id: 'b_$i',
            botName: role.displayName,
            role: role,
            modelSlot: 'AGY#${i + 1}',
            intentTitle: 'Editing edge $i',
            actionDetail: '',
            phase: phase,
            position: targetRect.center,
            targetAnchor: CursorCollisionSolver.perimeterAnchor(
              targetRect,
              slotIndex: i,
              stageSize: stage,
            ),
            accentColor: role.accentColor,
            priority: AgentCursorState.priorityForPhase(phase),
            confidence: 0.9,
            ttl: 10,
            source: 'test',
          );
        });

        solver.solveInstant(
          bots,
          stageSize: stage,
          topChrome: 50,
          bottomChrome: 76,
          rightChrome: 56,
        );

        final rects = [
          for (final b in bots) (b.position + b.pillOffset) & b.pillSize,
        ];
        for (int i = 0; i < rects.length; i++) {
          for (int j = i + 1; j < rects.length; j++) {
            expect(
              overlapArea(rects[i], rects[j]),
              lessThanOrEqualTo(0.01),
              reason:
                  'Width $width: pills $i and $j overlapped (${rects[i]} vs ${rects[j]})',
            );
          }
        }
      }
    },
  );

  test('CursorCollisionSolver pushes bots away from owner thumb', () {
    const solver = CursorCollisionSolver();
    final bot = AgentCursorState(
      id: 'b_thumb',
      botName: 'LayoutBot',
      role: AgentBotRole.layout,
      modelSlot: 'OpenCode',
      intentTitle: 'Checking fit',
      actionDetail: '',
      phase: AgentCursorPhase.inspecting,
      position: const Offset(150, 250),
      targetAnchor: const Offset(150, 250),
      accentColor: Colors.amber,
      priority: 40,
      confidence: 0.9,
      ttl: 10,
      source: 'test',
    );
    solver.step(
      [bot],
      stageSize: const Size(360, 720),
      dtSec: 0.032,
      ownerThumbPos: const Offset(145, 250),
    );
    expect(bot.position.dx, greaterThan(150));
  });

  test(
    'deduplicateUploadPaths collapses vault duplicate Ninja H2R entries',
    () {
      final deduped = deduplicateUploadPaths(const [
        '/data/user/0/app/vault_1798625829630_h2r.jpg',
        '/data/user/0/app/1798625829630_3c6c_h2r.jpg',
        'assets/material_pack/inbox/PulseVault/01_whey_protein_tub_cutout.png',
      ]);
      expect(deduped.length, 2);
    },
  );

  testWidgets(
    'MultiCursorControlCard wakes, pauses, and sleeps preview team cleanly',
    (tester) async {
      final orch = MultiCursorOrchestrator.instance;
      orch.stopAll(includePreview: true);

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: MultiCursorControlCard())),
      );
      expect(
        find.byKey(const ValueKey('multi-cursor-preview-btn')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('multi-cursor-preview-btn')));
      await tester.pump();
      expect(orch.previewActive, isTrue);
      expect(orch.activeCount, greaterThanOrEqualTo(2));

      await tester.tap(
        find.byKey(const ValueKey('multi-cursor-sleep-all-btn')),
      );
      await tester.pump();
      expect(orch.previewActive, isFalse);
      expect(orch.activeCount, 0);
    },
  );

  test(
    'Orchestrator spreads 5 cursors across distinct zones (never stacked at 373,290)',
    () {
      final orch = MultiCursorOrchestrator.instance;
      orch.stopAll(includePreview: true);
      orch.configureStage(
        stageSize: const Size(393, 840),
        topChrome: 50,
        bottomChrome: 80,
        rightChrome: 56,
        reducedMotion: false,
        rectResolver: (_, _) => null,
      );
      for (int i = 0; i < 5; i++) {
        orch.emitEvent(
          AgentCursorEvent(
            botId: 'spread_$i',
            role: AgentBotRole.values[i],
            modelSlot: 'AGY#${i + 1}',
            intentTitle: 'Zone task $i',
            phase: AgentCursorPhase.inspecting,
          ),
        );
      }
      orch.debugStepSeconds(1.2);
      final xs = orch.activeCursors.map((c) => c.position.dx.round()).toSet();
      final ys = orch.activeCursors.map((c) => c.position.dy.round()).toSet();
      expect(orch.activeCount, 5);
      expect(xs.length, greaterThanOrEqualTo(2));
      expect(ys.length, greaterThanOrEqualTo(3));

      orch.pauseForBackground();
      expect(orch.activeCount, 5);
      orch.stopAll(includePreview: true);
    },
  );

  testWidgets('Side Workspace shows task rail and compact labeled cursors', (
    tester,
  ) async {
    final ctrl = LayoutDebugController.instance;
    ctrl.resetAll();
    if (!ctrl.enabled) ctrl.toggleEnabled();
    final orch = MultiCursorOrchestrator.instance;
    orch.stopAll(includePreview: true);
    orch.configureStage(
      stageSize: const Size(393, 820),
      topChrome: 50,
      bottomChrome: 78,
      rightChrome: 56,
      reducedMotion: true,
      rectResolver: (_, _) => null,
    );
    orch.emitEvent(
      const AgentCursorEvent(
        botId: 'sbi_art_worker',
        role: AgentBotRole.graphic,
        modelSlot: 'OpenCode · Muse',
        intentTitle: 'Enlarge SBI card art',
        actionDetail: 'Preserve offer copy',
        phase: AgentCursorPhase.inspecting,
      ),
    );
    orch.toggleStage3d();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox.expand(
            child: Stack(
              fit: StackFit.expand,
              children: [MultiCursorStageOverlay(ctrl: ctrl)],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('agent-work-rail')), findsOneWidget);
    expect(find.text('Enlarge SBI card art'), findsOneWidget);
    expect(find.text('Preserve offer copy'), findsNothing);
    expect(
      find.byKey(const ValueKey('bot-cursor-sbi_art_worker')),
      findsOneWidget,
    );

    orch.stopAll(includePreview: true);
    orch.toggleStage3d();
    ctrl.resetAll();
  });

  testWidgets(
    'StudioCommandOmnibar renders voice mic, 3D, Team, Brain, Stop and executes local cmds',
    (tester) async {
      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      final orch = MultiCursorOrchestrator.instance;
      orch.stopAll(includePreview: true);

      await tester.binding.setSurfaceSize(const Size(360, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(children: [StudioCommandOmnibar(ctrl: ctrl)]),
          ),
        ),
      );
      // Starts cleanly collapsed as a non-blocking AI+Mic orb pill; 1-tap expands.
      expect(find.byKey(const ValueKey('omnibar-expand-btn')), findsOneWidget);
      final collapsedRect = ctrl.shellRects['StudioCommandOmnibar'];
      expect(collapsedRect, isNotNull);
      expect(collapsedRect!.height, closeTo(34.0, 0.01));
      await tester.tap(find.byKey(const ValueKey('omnibar-expand-btn')));
      await tester.pump();
      final expandedRect = ctrl.shellRects['StudioCommandOmnibar'];
      expect(expandedRect, isNotNull);
      expect(expandedRect!.height, greaterThan(34.0));
      expect(expandedRect.width, greaterThan(164.0));
      expect(find.byKey(const ValueKey('omnibar-voice-btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('omnibar-input')), findsOneWidget);
      expect(find.byKey(const ValueKey('omnibar-3d-btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('omnibar-team-btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('omnibar-brain-btn')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('omnibar-3d-btn')));
      await tester.pump();
      expect(orch.stage3dEnabled, isTrue);

      await tester.tap(find.byKey(const ValueKey('omnibar-team-btn')));
      await tester.pump();
      expect(orch.activeCount, greaterThanOrEqualTo(2));

      await tester.tap(find.byKey(const ValueKey('omnibar-stop-btn')));
      await tester.pump();
      expect(orch.activeCount, 0);
      orch.toggleStage3d();
    },
  );

  test(
    'Expressive robot moods, accountAlias & effort badges format cleanly',
    () {
      const ev = AgentCursorEvent(
        botId: 'robot_test',
        role: AgentBotRole.graphic,
        modelSlot: 'AGY·Hydrogen',
        accountAlias: '#1',
        effort: EffortLevel.high,
        mood: RobotMood.happy,
        thought: 'Cutout looks awesome!',
        intentTitle: 'Cropping H2R',
      );
      final st = AgentCursorState(
        id: ev.botId,
        botName: ev.role.displayName,
        role: ev.role,
        modelSlot: ev.modelSlot,
        accountAlias: ev.accountAlias,
        effort: ev.effort,
        mood: ev.mood!,
        thought: ev.thought,
        intentTitle: ev.intentTitle,
        actionDetail: '',
        phase: AgentCursorPhase.mutating,
        position: Offset.zero,
        accentColor: ev.role.accentColor,
        priority: 80,
        confidence: 0.95,
        ttl: 10,
        source: 'test',
      );
      expect(st.identityLine, 'AGY·Hydrogen (#1) · GraphicBot');
      expect(st.effort.label, 'HIGH');
      expect(st.effort.bars, 3);
      expect(st.mood, RobotMood.happy);
      expect(RobotMood.values.length, 8);
    },
  );

  test(
    'AgentPoolLedger filters, 4 cursor tools, and CrowdSwarmPainter 40 micro-cursors',
    () {
      final ledger = AgentPoolLedger.instance;
      addTearDown(() => ledger.setFilter(AgentPoolFilter.allMixed));

      ledger.setFilter(AgentPoolFilter.agyHydrogenOnly);
      expect(ledger.eligibleAccounts, isNotEmpty);
      expect(
        ledger.eligibleAccounts.every(
          (a) => a.provider == 'AGY' && a.modelName == 'Hydrogen',
        ),
        isTrue,
      );

      ledger.setFilter(AgentPoolFilter.openCodeOnly);
      expect(ledger.eligibleAccounts, isNotEmpty);
      expect(
        ledger.eligibleAccounts.every((a) => a.provider == 'OpenCode'),
        isTrue,
      );

      ledger.setFilter(AgentPoolFilter.allMixed);
      expect(ledger.eligibleAccounts.length, greaterThanOrEqualTo(5));
      expect(ledger.accounts.first.formattedWindow, contains('h '));

      expect(CursorToolKind.values.length, 4);
      final crowd = CrowdSwarmPainter.buildCrowd(40);
      expect(crowd.length, 40);
      expect(CrowdSwarmPainter.buildCrowd(999).length, 50);

      final orch = MultiCursorOrchestrator.instance;
      orch.setCrowdCount(24);
      expect(orch.crowdCount, 24);
      orch.stopAll(includePreview: true);
      expect(orch.crowdCount, 0);
    },
  );

  testWidgets(
    'AiCouncilDrawerCard & omnibar quick 3D+Team trigger render cleanly without overflow at 320dp',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      final orch = MultiCursorOrchestrator.instance;
      orch.stopAll(includePreview: true);
      if (orch.omnibarExpanded) orch.toggleOmnibarExpanded();
      if (orch.stage3dEnabled) orch.toggleStage3d();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                const SingleChildScrollView(child: AiCouncilDrawerCard()),
                StudioCommandOmnibar(ctrl: ctrl),
              ],
            ),
          ),
        ),
      );
      expect(
        find.byKey(const ValueKey('ai-council-drawer-card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('council-forward-luna-btn')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('council-wake-audit-btn')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('omnibar-quick-3d-team-btn')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('omnibar-quick-3d-team-btn')));
      await tester.pump();
      expect(orch.stage3dEnabled, isTrue);
      expect(orch.activeCount, greaterThanOrEqualTo(2));
      expect(orch.crowdCount, 12);

      orch.stopAll(includePreview: true);
      if (orch.stage3dEnabled) orch.toggleStage3d();
    },
  );

  testWidgets(
    '288 BADGYM: CurvedQuotaEdgeDock, CurvedNotchBottomNav, SpatialNavigationGraph, MenuFrictionTracker & emitFromJson',
    (tester) async {
      final orch = MultiCursorOrchestrator.instance;
      orch.stopAll(includePreview: true);

      // 1. MultiCursorEventBridge reads intentTitle, targetElementId, toolKind & live quota
      MultiCursorEventBridge.emitFromJson({
        'botId': 'b288_probe',
        'role': 'graphic',
        'modelSlot': 'AGY·Helium',
        'accountAlias': '#3',
        'toolKind': 'tapFinger',
        'intentTitle': 'Tuning PayKPI glow',
        'targetElementId': 'PayKPI',
        'ttl': 25,
      });
      final b = orch.activeCursors.firstWhere((c) => c.id == 'b288_probe');
      expect(b.intentTitle, 'Tuning PayKPI glow');
      expect(b.targetElementId, 'PayKPI');
      expect(b.toolKind, CursorToolKind.tapFinger);
      expect(b.quotaPct, closeTo(0.92, 0.01));
      expect(b.windowLabel, '4h 50m');
      orch.stopAll(includePreview: true);

      // 2. SpatialNavigationGraph + MenuFrictionTracker flag 3+ hop routes & pin cleanly
      final ctrl = LayoutDebugController.instance;
      final friction = MenuFrictionTracker.instance..clearForTest();
      final route = SpatialNavigationGraph.instance.resolveRoute(
        ctrl,
        'ai_council',
      );
      expect(route['drawer'], 'Apps');
      expect(route['hops'], 4);
      expect(friction.recommendations.length, 1);
      friction.pinByOwner('ai_council');
      expect(friction.recommendations, isEmpty);
      friction.clearForTest();

      // 3. CurvedQuotaEdgeDock + CurvedNotchBottomNav render cleanly at 320dp
      await tester.binding.setSurfaceSize(const Size(320, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var selectedNav = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                const CurvedQuotaEdgeDock(),
                CurvedNotchBottomNav(
                  selectedIndex: selectedNav,
                  onSelect: (i) => selectedNav = i,
                  items: const [
                    CurvedNavItem(
                      keyId: 'nav-a',
                      icon: Icons.home,
                      label: 'Home',
                    ),
                    CurvedNavItem(
                      keyId: 'nav-b',
                      icon: Icons.bolt,
                      label: 'Team',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      expect(
        find.byKey(const ValueKey('curved-quota-edge-dock')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('edge-quota-ring-agy_1_h')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('edge-quota-ring-agy_1_h')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('curved-quota-label-pill')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('nav-b')));
      await tester.pumpAndSettle();
      expect(selectedNav, 1);
    },
  );

  testWidgets(
    '290 BADGYM: Chrome-MCP AI Control Lock shows yellow border, blocks user taps & auto-vanishes on release',
    (tester) async {
      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      final orch = MultiCursorOrchestrator.instance;
      orch.stopAll(includePreview: true);
      if (orch.stage3dEnabled) orch.toggleStage3d();

      var canvasTaps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                GestureDetector(
                  key: const ValueKey('underlying-canvas-tap'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => canvasTaps++,
                  child: const SizedBox.expand(),
                ),
                MultiCursorStageOverlay(ctrl: ctrl),
              ],
            ),
          ),
        ),
      );

      // 1. Idle: zero borders, zero banners, zero cursors & canvas is clickable
      expect(find.byKey(const ValueKey('ai-controlling-banner')), findsNothing);
      expect(find.byKey(const ValueKey('ai-controlling-border')), findsNothing);
      expect(find.byKey(const ValueKey('ai-touch-lock')), findsNothing);
      await tester.tapAt(const Offset(180, 400));
      await tester.pump();
      expect(canvasTaps, 1);

      // 2. AI takes live control -> yellow border, banner & user touch lock appear
      orch.beginAiControl(
        model: 'Hydrogen',
        task: 'Tuning PassFrame',
        autoReleaseSec: 12,
      );
      orch.emitEvent(
        const AgentCursorEvent(
          botId: 'live_ai',
          role: AgentBotRole.graphic,
          modelSlot: 'Hydrogen',
          intentTitle: 'Tuning PassFrame',
          phase: AgentCursorPhase.mutating,
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('ai-controlling-banner')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('ai-controlling-border')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('ai-touch-lock')), findsOneWidget);
      expect(find.textContaining('AI is controlling'), findsOneWidget);

      // User taps on canvas underneath are blocked while AI controls
      await tester.tapAt(const Offset(180, 400));
      await tester.pump();
      expect(canvasTaps, 1);

      // 3. Releasing control removes yellow border, touch lock & all cursors cleanly
      await tester.tap(find.byKey(const ValueKey('ai-release-control-btn')));
      await tester.pump();
      expect(orch.aiControlling, isFalse);
      expect(orch.activeCount, 0);
      expect(find.byKey(const ValueKey('ai-controlling-banner')), findsNothing);
      expect(find.byKey(const ValueKey('ai-controlling-border')), findsNothing);
      expect(find.byKey(const ValueKey('ai-touch-lock')), findsNothing);

      // Now user can tap the clean canvas normally again
      await tester.tapAt(const Offset(180, 400));
      await tester.pump();
      expect(canvasTaps, 2);
    },
  );

  testWidgets(
    'ManagerDirectorHud displays Sees/Thinks/Calls & assigned cursor halo expands then fades cleanly',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = LayoutDebugController.instance..resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      final orch = MultiCursorOrchestrator.instance;
      orch.stopAll(includePreview: true);

      orch.setManagerState(
        active: true,
        status: 'delegating',
        screenSummary: '360dp · 113 nodes · 0 overlap',
        thoughtText: 'Checking PassFrame contrast & border alignment',
        spokenCommand: 'Calling LayoutBot -> Fix toolbar & contrast',
        calledBotName: 'LayoutBot',
        mood: RobotMood.talking,
      );
      orch.emitEvent(
        const AgentCursorEvent(
          botId: 'subagent_layout_1',
          role: AgentBotRole.layout,
          modelSlot: 'SubAgent#1',
          intentTitle: 'Fix toolbar & contrast',
          assignmentLabel: 'Owner: SubAgent#1 · Toolbar',
          assignmentDurationSec: 1.5,
          phase: AgentCursorPhase.born,
          targetElementId: 'PassFrame',
        ),
      );

      final initialPose = orch.poseNotifierFor('subagent_layout_1')!.value;
      expect(initialPose.haloProgress, lessThan(1.0));
      expect(initialPose.assignmentLabel, 'Owner: SubAgent#1 · Toolbar');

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

      expect(
        find.byKey(const ValueKey('manager-director-hud')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Checking PassFrame contrast'),
        findsOneWidget,
      );
      expect(find.textContaining('Calling LayoutBot'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('bot-cursor-subagent_layout_1')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('manager-hud-min-btn')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('manager-director-hud')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('manager-hud-close-btn')));
      await tester.pump();
      expect(orch.managerState.active, isFalse);
      expect(find.byKey(const ValueKey('manager-director-hud')), findsNothing);
    },
  );
}
