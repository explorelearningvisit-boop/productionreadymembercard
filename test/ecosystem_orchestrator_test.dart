import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/studio_editor/canva_studio_bar.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_controller.dart';

void main() {
  test(
    'Acceptance #1-#12: MasterOrchestrator DAG, target conflict lock, quota fallback, cancellation, session reload & post-edit verify',
    () async {
      final ctrl = LayoutDebugController.instance..resetAll();
      final orch = MasterOrchestrator.instance..resetForTest();
      final reg = ModelCapabilityRegistry.instance;

      // 1. Model capability selection respects specialization
      final coord = reg.selectBestModel(AgentCapability.coordination);
      expect(coord.isLocal, isTrue);
      final coder = reg.selectBestModel(AgentCapability.coding);
      expect(coder.codingAbility, greaterThan(85));

      // 2. Single-writer TargetEditLock blocks second concurrent writer cleanly
      expect(orch.acquireTargetLock('PassFrame', 'agent_1'), isTrue);
      expect(orch.acquireTargetLock('PassFrame', 'agent_2'), isFalse);
      orch.releaseTargetLock('PassFrame', 'agent_1');
      expect(orch.acquireTargetLock('PassFrame', 'agent_2'), isTrue);
      orch.releaseTargetLock('PassFrame', 'agent_2');

      // 3. Coordinated 3-agent DAG workflow runs dependent tasks & mutates DESIGN_IR
      final before = ElementGeometrySnapshot.capture(ctrl, 'PassFrame');
      final res = await orch.runWorkflow(
        goal: '3-agent layout + border refinement',
        ctrl: ctrl,
        showControlLock: false,
        taskNodes: [
          OrchestratorTaskNode(
            taskId: 't_audit',
            title: 'Local QA Check',
            goal: 'Audit layout geometry',
            capability: AgentCapability.coordination,
          ),
          OrchestratorTaskNode(
            taskId: 't_pass',
            title: 'PassFrame Radius',
            goal: 'Round PassFrame to 22dp',
            capability: AgentCapability.design,
            targetElementId: 'PassFrame',
            dependsOn: const ['t_audit'],
            patchOp: const {
              'op': 'setStyle',
              'targetId': 'PassFrame',
              'borderRadius': 22.0,
            },
          ),
          OrchestratorTaskNode(
            taskId: 't_pay',
            title: 'PayKPI Border',
            goal: 'Set PayKPI border 2.0dp',
            capability: AgentCapability.coding,
            targetElementId: 'PayKPI',
            dependsOn: const ['t_audit'],
            patchOp: const {
              'op': 'setStyle',
              'targetId': 'PayKPI',
              'borderWidth': 2.0,
            },
          ),
        ],
      );
      expect(res.ok, isTrue);
      expect(res.state, AgentLifecycleState.completed);
      expect(ctrl.overrideFor('PassFrame').borderRadius, 22.0);
      expect(ctrl.overrideFor('PayKPI').borderWidth, 2.0);

      // 4. Structured post-edit visual diff verifies exact applied delta
      final after = ElementGeometrySnapshot.capture(ctrl, 'PassFrame');
      final diff = ElementVisualDiffEngine.compare(
        before: before,
        after: after,
        ctrl: ctrl,
      );
      expect(diff['changed'], isTrue);
      expect((diff['deltas'] as Map).containsKey('borderRadius'), isTrue);

      // 5. Session checkpoint export & restore
      final saved = orch.exportSessionJson();
      orch.resetForTest();
      expect(orch.tasks, isEmpty);
      orch.restoreSessionJson(saved);
      expect(orch.tasks.length, 3);
      expect(orch.workflowState, AgentLifecycleState.completed);
    },
  );

  test(
    'MasterOrchestrator reports FAILED truthfully and handles quota fallback + offline queue',
    () async {
      final orch = MasterOrchestrator.instance..resetForTest();

      // Failure propagation
      final failRes = await orch.runWorkflow(
        goal: 'Fail check',
        showControlLock: false,
        taskNodes: [
          OrchestratorTaskNode(
            taskId: 'f1',
            title: 'Failing task',
            goal: 'Simulate failure',
            capability: AgentCapability.coding,
          ),
        ],
        executor: (_, _) async =>
            (ok: false, summary: 'Explicit error', tokensUsed: 12),
      );
      expect(failRes.ok, isFalse);
      expect(failRes.state, AgentLifecycleState.failed);

      // Quota fallback retries once on another authorized model
      orch.resetForTest();
      final seenModels = <String>[];
      final fbRes = await orch.runWorkflow(
        goal: 'Quota fallback check',
        showControlLock: false,
        taskNodes: [
          OrchestratorTaskNode(
            taskId: 'q1',
            title: 'Design check',
            goal: 'Edit glow',
            capability: AgentCapability.design,
          ),
        ],
        executor: (task, agent) async {
          seenModels.add(agent.modelId);
          if (seenModels.length == 1) {
            return (ok: false, summary: '429 quota exceeded', tokensUsed: 0);
          }
          return (ok: true, summary: 'Fallback succeeded', tokensUsed: 40);
        },
      );
      expect(fbRes.ok, isTrue);
      expect(seenModels.length, 2);
      expect(seenModels[0], isNot(seenModels[1]));

      // Offline-first queuing: local task completes, cloud task pauses cleanly until online
      orch.resetForTest();
      final off = OfflineTaskQueue.instance..setOnline(false);
      final offRes = await orch.runWorkflow(
        goal: 'Offline test',
        showControlLock: false,
        taskNodes: [
          OrchestratorTaskNode(
            taskId: 'loc1',
            title: 'Local audit',
            goal: 'Local',
            capability: AgentCapability.coordination,
            requiresCloud: false,
          ),
          OrchestratorTaskNode(
            taskId: 'cld1',
            title: 'Cloud vision',
            goal: 'Cloud',
            capability: AgentCapability.vision,
            requiresCloud: true,
          ),
        ],
      );
      expect(offRes.state, AgentLifecycleState.paused);
      expect(off.queuedCloudTasks.length, 1);
      off.setOnline(true);
      final drained = off.drainResumable();
      expect(drained.length, 1);
      expect(drained.first.taskId, 'cld1');
    },
  );

  test(
    'CanvasCoordinateMapper & SpatialSceneController keep coordinates exact across zoom/FIT & reduced motion',
    () {
      const mapper = CanvasCoordinateMapper(
        viewportSize: Size(360, 760),
        zoomScale: 1.5,
        panOffset: Offset(20, -10),
        workspaceFitMode: true,
      );
      const canvasPt = Offset(140, 220);
      final screenPt = mapper.canvasToScreen(canvasPt);
      final roundTrip = mapper.screenToCanvas(screenPt);
      expect(roundTrip.dx, closeTo(canvasPt.dx, 0.01));
      expect(roundTrip.dy, closeTo(canvasPt.dy, 0.01));

      final sp = SpatialSceneController.instance..reset();
      sp.setSpatialMode(true);
      sp.setLayerDepth('PassFrame', 24.0);
      sp.setCamera(yaw: 0.1, pitch: -0.05);
      final activeMat = sp.buildMatrixFor('PassFrame', reducedMotion: false);
      final reducedMat = sp.buildMatrixFor('PassFrame', reducedMotion: true);
      expect(activeMat, isNot(equals(Matrix4.identity())));
      expect(reducedMat, equals(Matrix4.identity()));
      sp.setSpatialMode(false);
      expect(sp.buildMatrixFor('PassFrame'), equals(Matrix4.identity()));
    },
  );

  testWidgets(
    'MasterEcosystemPanel renders cleanly at 320dp and executes live 3-agent E2E workflow',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = LayoutDebugController.instance..resetAll();
      MasterOrchestrator.instance.resetForTest();
      if (!ctrl.enabled) ctrl.toggleEnabled();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MasterEcosystemPanel(ctrl: ctrl),
            ),
          ),
        ),
      );
      expect(
        find.byKey(const ValueKey('master-ecosystem-panel')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('eco-run-workflow-btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('COMPLETED: 3/3'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('eco-spatial-25d-btn')));
      await tester.pump();
      expect(SpatialSceneController.instance.spatialMode, isTrue);
      expect(SpatialSceneController.instance.nodes, isNotEmpty);

      // Save & Resume checkpoint inside MasterEcosystemPanel
      await tester.tap(find.byKey(const ValueKey('eco-save-session-btn')));
      await tester.pump();
      MasterOrchestrator.instance.resetForTest();
      expect(MasterOrchestrator.instance.tasks, isEmpty);
      await tester.tap(find.byKey(const ValueKey('eco-resume-session-btn')));
      await tester.pump();
      expect(MasterOrchestrator.instance.tasks.length, 3);

      // Natural-language goal planning via GoalTaskDecomposer
      await tester.enterText(
        find.byKey(const ValueKey('eco-goal-input')),
        'Refine PayKPI glass and PassFrame border',
      );
      await tester.tap(find.byKey(const ValueKey('eco-dispatch-goal-btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('COMPLETED: 4/4'), findsOneWidget);

      SpatialSceneController.instance.reset();
    },
  );

  test(
    'ElementVisualDiffEngine, dp-edit shorthand aliases & ModelCapabilityRegistry sync',
    () {
      final ctrl = LayoutDebugController.instance..resetAll();
      final before = ElementGeometrySnapshot.capture(ctrl, 'PassFrame');
      final editRes = AgentLiveRuntime.instance
          .applyDpEditJson(<String, dynamic>{
            'id': 'PassFrame',
            'r': 24.0,
            'bw': 2.2,
            'blur': 10.0,
            'bg': '#4410B981',
            'dx': 4.0,
          });
      expect(editRes['ok'], isTrue);
      final after = ElementGeometrySnapshot.capture(ctrl, 'PassFrame');
      final diff = ElementVisualDiffEngine.compare(
        before: before,
        after: after,
        ctrl: ctrl,
      );
      expect(diff['changed'], isTrue);
      final deltas = diff['deltas'] as Map<String, dynamic>;
      expect(deltas.containsKey('borderRadius'), isTrue);
      expect(deltas.containsKey('borderWidth'), isTrue);
      expect(deltas.containsKey('frostBlur'), isTrue);
      expect(deltas.containsKey('bgColorValue'), isTrue);
      expect(deltas.containsKey('dx'), isTrue);

      final reg = ModelCapabilityRegistry.instance;
      reg.syncFromBridgeState(bridgeOnline: false);
      expect(
        reg.profiles.where((p) => !p.isLocal).every((p) => !p.available),
        isTrue,
      );
      expect(
        reg.selectBestModel(AgentCapability.coding).modelId,
        'local-dart-coordinator',
      );
      reg.syncFromBridgeState(
        bridgeOnline: true,
        cliTools: const {'codex': true, 'opencode': true},
        authReady: const {'codex': true},
      );
      expect(reg.selectBestModel(AgentCapability.coding).modelId, 'gpt-6-luna');
    },
  );
}
