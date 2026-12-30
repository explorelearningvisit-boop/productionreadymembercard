import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/studio_editor/canva_studio_bar.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_controller.dart';

void main() {
  test(
    'Phase L1: EventBus + WakeUpScheduler cooldowns, permission guard & crash recovery',
    () async {
      final bus = EcosystemEventBus.instance..resetForTest();
      final budget = ResourceBudgetGuard.instance..resetForTest();
      final scheduler = WakeUpScheduler.instance..resetForTest();

      final wokenLog = <String>[];
      scheduler.startListening(
        onWake: (rule, ev) async {
          wokenLog.add('${rule.agentId}:${ev.type.name}');
        },
      );

      final received = <EcosystemEvent>[];
      final sub = bus.stream.listen(received.add);

      // First canvasMutation wakes design_watcher
      final ev1 = bus.publish(
        EcosystemEventType.canvasMutation,
        source: 'test',
        targetId: 'PassFrame',
        summary: 'Radius edited',
      );
      await scheduler.processEvent(ev1);
      expect(wokenLog.length, 1);

      // Immediate duplicate within cooldown is deduplicated (no spam wakeups)
      final ev2 = EcosystemEvent(
        id: 'dup',
        type: EcosystemEventType.canvasMutation,
        source: 'test',
        targetId: 'PassFrame',
        timestampMs: ev1.timestampMs + 200,
      );
      final wokenDup = await scheduler.processEvent(ev2);
      expect(wokenDup, isEmpty);

      // Permission denied blocks browser observation
      scheduler.setPermission('browser_observe', false);
      final wokenNav = await scheduler.processEvent(
        EcosystemEvent(
          id: 'nav1',
          type: EcosystemEventType.browserNavigation,
          source: 'pinterest',
          timestampMs: ev1.timestampMs + 9000,
        ),
      );
      expect(wokenNav, isEmpty);
      scheduler.setPermission('browser_observe', true);

      // Crash recovery moves unfinished active records safely to PAUSED + retains previousTask
      final a1 = AgentRuntimeRecord(
        agentId: 'a_rec',
        displayName: 'DesignBot',
        modelProvider: 'local',
        modelId: 'local-dart-coordinator',
        assignedCapability: AgentCapability.design,
      );
      a1.startTask('t1', 'Polish PassFrame');
      a1.startTask(
        't2',
        'Adjust PayKPI',
        targetId: 'PayKPI',
        checkpoint: const {'step': 'border'},
      );
      a1.status = AgentLifecycleState.executing;
      expect(a1.previousTask, 'Polish PassFrame');

      final recovered = scheduler.recoverUnfinishedTasks([a1]);
      expect(recovered, ['a_rec']);
      expect(a1.status, AgentLifecycleState.paused);
      expect(a1.checkpointData['step'], 'border');

      expect(scheduler.sleepIdleAgents([a1]), 1);
      expect(a1.status, AgentLifecycleState.idle);

      await sub.cancel();
      expect(received, isNotEmpty);
      budget.resetForTest();
      await scheduler.stopListening();
    },
  );

  test(
    'Phase L1: ResourceBudgetGuard enforces Low Power limits & MasterOrchestrator persists/recovers disk checkpoints',
    () async {
      final budget = ResourceBudgetGuard.instance..resetForTest();
      final orch = MasterOrchestrator.instance..resetForTest();
      final ctrl = LayoutDebugController.instance..resetAll();

      // Low Power blocks cloud tasks honestly without silent bypass
      budget.setMode(AutonomyPowerMode.lowPower);
      final cloudCheck = budget.checkTaskBudget(
        requiresCloud: true,
        estimatedTokens: 1200,
      );
      expect(cloudCheck.allowed, isFalse);

      final blockedRun = await orch.runWorkflow(
        goal: 'Mixed low-power check',
        ctrl: ctrl,
        showControlLock: false,
        taskNodes: [
          OrchestratorTaskNode(
            taskId: 'loc_ok',
            title: 'Local QA',
            goal: 'Check locally',
            capability: AgentCapability.coordination,
            requiresCloud: false,
          ),
          OrchestratorTaskNode(
            taskId: 'cld_block',
            title: 'Cloud Vision',
            goal: 'Requires cloud',
            capability: AgentCapability.vision,
            requiresCloud: true,
          ),
        ],
      );
      expect(blockedRun.ok, isFalse);
      expect(orch.tasks.first.status, AgentLifecycleState.completed);
      expect(orch.tasks.last.status, AgentLifecycleState.blocked);

      // Persistent disk checkpoint roundtrip + interrupted task crash recovery
      final tmpDir = await Directory.systemTemp.createTemp('badgym_l1_test_');
      addTearDown(() => tmpDir.deleteSync(recursive: true));
      final cpFile = File('${tmpDir.path}/orch_cp.json');

      budget.setMode(AutonomyPowerMode.balanced);
      final budgetFile = File('${tmpDir.path}/budget.json');
      expect(await budget.saveToFile(budgetFile), isTrue);
      budget.setMode(AutonomyPowerMode.advanced);
      expect(await budget.loadFromFile(budgetFile), isTrue);
      expect(budget.mode, AutonomyPowerMode.balanced);

      orch.resetForTest();
      orch.registerAgent(
        AgentRuntimeRecord(
          agentId: 'inflight_bot',
          displayName: 'InFlight',
          modelProvider: 'local',
          modelId: 'local-dart-coordinator',
          assignedCapability: AgentCapability.design,
          currentTask: 'Interupted border edit',
          currentTaskId: 't_mid',
          status: AgentLifecycleState.executing,
        ),
      );
      expect(await orch.persistCheckpoint(file: cpFile), isTrue);
      orch.resetForTest();
      expect(orch.agents, isEmpty);

      expect(await orch.restoreCheckpointFromDisk(file: cpFile), isTrue);
      expect(orch.agents.single.status, AgentLifecycleState.paused);
      expect(orch.workflowState, AgentLifecycleState.paused);
    },
  );

  testWidgets(
    'Phase L1: MasterEcosystemPanel renders Low/Bal/Adv power switches cleanly at 320dp',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = LayoutDebugController.instance..resetAll();
      ResourceBudgetGuard.instance.resetForTest();
      MasterOrchestrator.instance.resetForTest();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MasterEcosystemPanel(ctrl: ctrl),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('eco-mode-low')));
      await tester.pump();
      expect(ResourceBudgetGuard.instance.mode, AutonomyPowerMode.lowPower);

      await tester.tap(find.byKey(const ValueKey('eco-mode-adv')));
      await tester.pump();
      expect(ResourceBudgetGuard.instance.mode, AutonomyPowerMode.advanced);
      ResourceBudgetGuard.instance.resetForTest();
    },
  );
}
