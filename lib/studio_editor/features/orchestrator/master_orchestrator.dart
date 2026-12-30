import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../studio_bridge_lint.dart';
import '../../studio_controller.dart';
import '../multi_cursor_stage/multi_cursor_models.dart';
import '../multi_cursor_stage/multi_cursor_orchestrator.dart';
import 'agent_lifecycle_models.dart';
import 'model_capability_registry.dart';
import 'offline_task_queue.dart';

typedef OrchestratorTaskExecutor =
    Future<({bool ok, String summary, int tokensUsed})> Function(
      OrchestratorTaskNode task,
      AgentRuntimeRecord agent,
    );

/// Unified Master Orchestrator coordinating:
/// - Persistent [AgentRuntimeRecord] identities & 12-state FSM transitions
/// - DAG dependency ordering (`dependsOn`) and concurrency limits
/// - Single-writer [TargetEditLock] preventing conflicting concurrent writes
/// - Provider capability routing + automatic quota fallback
/// - Truthful failure propagation (never reports `completed` on failed worker)
/// - Session checkpoint export/restore (`exportSessionJson` / `restoreSessionJson`)
class MasterOrchestrator extends ChangeNotifier {
  MasterOrchestrator._();
  static final MasterOrchestrator instance = MasterOrchestrator._();

  final Map<String, AgentRuntimeRecord> _agents =
      <String, AgentRuntimeRecord>{};
  final Map<String, TargetEditLock> _locks = <String, TargetEditLock>{};
  final List<OrchestratorTaskNode> _tasks = <OrchestratorTaskNode>[];
  final List<String> _auditLog = <String>[];

  String _sessionId = '';
  String _workflowGoal = '';
  AgentLifecycleState _workflowState = AgentLifecycleState.idle;
  bool _cancelled = false;
  int _maxConcurrent = 3;

  String get sessionId => _sessionId;
  String get workflowGoal => _workflowGoal;
  AgentLifecycleState get workflowState => _workflowState;
  List<AgentRuntimeRecord> get agents => _agents.values.toList(growable: false);
  List<OrchestratorTaskNode> get tasks => List.unmodifiable(_tasks);
  List<String> get auditLog => List.unmodifiable(_auditLog);
  Map<String, TargetEditLock> get activeLocks => Map.unmodifiable(_locks);

  void resetForTest() {
    _agents.clear();
    _locks.clear();
    _tasks.clear();
    _auditLog.clear();
    _sessionId = '';
    _workflowGoal = '';
    _workflowState = AgentLifecycleState.idle;
    _cancelled = false;
    OfflineTaskQueue.instance.clear();
    notifyListeners();
  }

  /// Acquires single-writer edit ownership of [targetId] for [agentId].
  /// Returns false when another active agent holds a non-expired lock.
  bool acquireTargetLock(
    String targetId,
    String agentId, {
    int leaseMs = 8000,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final existing = _locks[targetId];
    if (existing != null &&
        existing.ownerAgentId != agentId &&
        !existing.isExpired(now)) {
      _log(
        'LOCK_CONFLICT target=$targetId held_by=${existing.ownerAgentId} denied=$agentId',
      );
      notifyListeners();
      return false;
    }
    _locks[targetId] = TargetEditLock(
      targetId: targetId,
      ownerAgentId: agentId,
      acquiredAtMs: now,
      leaseMs: leaseMs,
    );
    return true;
  }

  void releaseTargetLock(String targetId, String agentId) {
    final existing = _locks[targetId];
    if (existing != null && existing.ownerAgentId == agentId) {
      _locks.remove(targetId);
      notifyListeners();
    }
  }

  void registerAgent(AgentRuntimeRecord record) {
    _agents[record.agentId] = record;
    notifyListeners();
  }

  void _transitionAgent(
    AgentRuntimeRecord agent,
    AgentLifecycleState next, {
    String? targetId,
    Offset? cursorCoords,
    String? note,
  }) {
    agent.status = next;
    if (targetId != null) agent.activeTargetId = targetId;
    if (cursorCoords != null) agent.cursorCoords = cursorCoords;
    agent.recordEvent('${next.label}: ${note ?? agent.currentTask}');
    MultiCursorOrchestrator.instance.emitEvent(
      AgentCursorEvent(
        botId: agent.agentId,
        role: _roleForCapability(agent.assignedCapability),
        modelSlot: agent.modelId,
        accountAlias: agent.modelProvider,
        intentTitle: agent.currentTask.isEmpty
            ? agent.displayName
            : agent.currentTask,
        thought: note ?? next.label,
        targetElementId: agent.activeTargetId,
        phase: _phaseForState(next),
        ttlSec: next.isTerminal ? 2.5 : 14.0,
        source: 'master_orchestrator',
      ),
    );
    notifyListeners();
  }

  /// Decomposes and schedules [taskNodes] with dependency DAG, single-writer
  /// target locking, offline queueing, quota fallback, and post-edit inspect.
  Future<({bool ok, AgentLifecycleState state, String summary})> runWorkflow({
    required String goal,
    required List<OrchestratorTaskNode> taskNodes,
    LayoutDebugController? ctrl,
    OrchestratorTaskExecutor? executor,
    int maxConcurrent = 3,
    bool showControlLock = true,
  }) async {
    _sessionId = 'wf_${DateTime.now().millisecondsSinceEpoch}';
    _workflowGoal = goal;
    _workflowState = AgentLifecycleState.planning;
    _cancelled = false;
    _maxConcurrent = maxConcurrent.clamp(1, 6);
    _tasks
      ..clear()
      ..addAll(taskNodes);
    _log('START session=$_sessionId goal="$goal" tasks=${taskNodes.length}');
    if (showControlLock) {
      MultiCursorOrchestrator.instance.beginAiControl(
        model: 'MasterOrchestrator',
        task: goal,
        autoReleaseSec: 30.0,
      );
    }

    try {
      final byId = <String, OrchestratorTaskNode>{
        for (final t in _tasks) t.taskId: t,
      };
      var progress = true;
      while (progress && !_cancelled) {
        progress = false;
        final ready = _tasks
            .where((t) {
              if (t.status != AgentLifecycleState.queued) return false;
              return t.dependsOn.every(
                (depId) => byId[depId]?.status == AgentLifecycleState.completed,
              );
            })
            .take(_maxConcurrent)
            .toList(growable: false);

        if (ready.isEmpty) break;
        progress = true;
        await Future.wait(
          ready.map(
            (task) => _executeSingleTask(task, ctrl: ctrl, executor: executor),
          ),
        );
      }

      if (_cancelled) {
        for (final t in _tasks.where((t) => !t.status.isTerminal)) {
          t.status = AgentLifecycleState.cancelled;
        }
        _workflowState = AgentLifecycleState.cancelled;
        return (
          ok: false,
          state: _workflowState,
          summary: 'Cancelled by owner',
        );
      }

      final anyFailed = _tasks.any(
        (t) => t.status == AgentLifecycleState.failed,
      );
      final anyPaused = _tasks.any(
        (t) =>
            t.status == AgentLifecycleState.paused ||
            t.status == AgentLifecycleState.blocked ||
            t.status == AgentLifecycleState.queued,
      );
      if (anyFailed) {
        _workflowState = AgentLifecycleState.failed;
      } else if (anyPaused) {
        _workflowState = AgentLifecycleState.paused;
      } else {
        _workflowState = AgentLifecycleState.completed;
      }

      final doneCount = _tasks
          .where((t) => t.status == AgentLifecycleState.completed)
          .length;
      final summary =
          '${_workflowState.label}: $doneCount/${_tasks.length} tasks completed';
      _log('END session=$_sessionId $summary');
      notifyListeners();
      return (
        ok: _workflowState == AgentLifecycleState.completed,
        state: _workflowState,
        summary: summary,
      );
    } finally {
      if (showControlLock) {
        MultiCursorOrchestrator.instance.releaseAiControl(clearStage: false);
      }
    }
  }

  Future<void> _executeSingleTask(
    OrchestratorTaskNode task, {
    LayoutDebugController? ctrl,
    OrchestratorTaskExecutor? executor,
  }) async {
    if (_cancelled) {
      task.status = AgentLifecycleState.cancelled;
      return;
    }
    if (OfflineTaskQueue.instance.deferIfOffline(task)) {
      _log('OFFLINE_DEFER task=${task.taskId}');
      return;
    }

    final registry = ModelCapabilityRegistry.instance;
    final model = registry.selectBestModel(
      task.capability,
      requiresVision: task.requiresVision,
      offlineOnly: !OfflineTaskQueue.instance.isOnline,
      preferredModelId: task.preferredModelId,
    );

    final agentId = 'agent_${task.taskId}';
    final agent = _agents.putIfAbsent(
      agentId,
      () => AgentRuntimeRecord(
        agentId: agentId,
        displayName: '${task.capability.name.toUpperCase()}·Bot',
        modelProvider: model.provider,
        modelId: model.modelId,
        assignedCapability: task.capability,
        toolPermissions: const ['inspect', 'dp_edit', 'ui_action'],
      ),
    );
    agent.modelProvider = model.provider;
    agent.modelId = model.modelId;
    agent.currentTask = task.title;
    agent.currentTaskId = task.taskId;
    task.assignedAgentId = agentId;

    final targetId = task.targetElementId;
    final rect = (ctrl != null && targetId != null)
        ? ctrl.rectFor(targetId)
        : null;
    _transitionAgent(
      agent,
      AgentLifecycleState.observing,
      targetId: targetId,
      cursorCoords: rect?.center,
      note: 'Observing ${targetId ?? "canvas"}',
    );

    if (targetId != null && !acquireTargetLock(targetId, agentId)) {
      task.status = AgentLifecycleState.blocked;
      task.errorMessage = 'Target $targetId locked by another active agent';
      _transitionAgent(
        agent,
        AgentLifecycleState.blocked,
        targetId: targetId,
        note: task.errorMessage,
      );
      return;
    }

    try {
      _transitionAgent(
        agent,
        AgentLifecycleState.navigating,
        targetId: targetId,
        cursorCoords: rect?.center,
        note: 'Navigating to ${targetId ?? "target"}',
      );
      task.status = AgentLifecycleState.executing;
      _transitionAgent(
        agent,
        AgentLifecycleState.executing,
        targetId: targetId,
        note: task.title,
      );

      bool ok = false;
      String summary = '';
      int tokens = 0;

      if (executor != null) {
        final res = await executor(task, agent);
        ok = res.ok;
        summary = res.summary;
        tokens = res.tokensUsed;
        // Single bounded fallback retry on quota / transient failure if alternate model exists
        if (!ok &&
            summary.toLowerCase().contains('quota') &&
            task.retryCount == 0) {
          task.retryCount++;
          final fb = registry.selectBestModel(
            task.capability,
            requiresVision: task.requiresVision,
            excludeModelIds: {model.modelId},
          );
          agent.modelProvider = fb.provider;
          agent.modelId = fb.modelId;
          agent.recordEvent('Quota fallback -> ${fb.modelId}');
          final fbRes = await executor(task, agent);
          ok = fbRes.ok;
          summary = fbRes.summary;
          tokens += fbRes.tokensUsed;
        }
      } else if (ctrl != null && task.patchOp != null) {
        final patchRes = StudioBridgeEngine.applyPatch(ctrl, [task.patchOp!]);
        final applied = (patchRes['appliedCount'] as num?)?.toInt() ?? 0;
        ok = applied > 0;
        summary = ok
            ? 'Applied $applied op(s) cleanly'
            : 'No patch ops applied';
      } else {
        ok = true;
        summary = 'Coordinated locally';
      }

      agent.tokensUsed += tokens;
      if (!ok) {
        task.status = AgentLifecycleState.failed;
        task.errorMessage = summary;
        _transitionAgent(
          agent,
          AgentLifecycleState.failed,
          targetId: targetId,
          note: summary,
        );
        return;
      }

      task.status = AgentLifecycleState.verifying;
      _transitionAgent(
        agent,
        AgentLifecycleState.verifying,
        targetId: targetId,
        note: 'Verifying state',
      );
      if (ctrl != null && targetId != null) {
        final lint = StudioLintEngine.audit(ctrl);
        agent.recordEvent('Verified lint score=${lint.score}');
      }

      task.status = AgentLifecycleState.completed;
      _transitionAgent(
        agent,
        AgentLifecycleState.completed,
        targetId: targetId,
        note: summary,
      );
    } finally {
      if (targetId != null) {
        releaseTargetLock(targetId, agentId);
      }
    }
  }

  void cancelWorkflow() {
    _cancelled = true;
    for (final t in _tasks.where((t) => !t.status.isTerminal)) {
      t.status = AgentLifecycleState.cancelled;
    }
    for (final a in _agents.values.where((a) => !a.status.isTerminal)) {
      a.status = AgentLifecycleState.cancelled;
    }
    _locks.clear();
    _workflowState = AgentLifecycleState.cancelled;
    _log('CANCELLED session=$_sessionId');
    MultiCursorOrchestrator.instance.releaseAiControl(clearStage: true);
    notifyListeners();
  }

  /// Exports complete resumable workflow session JSON (Acceptance Test #12).
  String exportSessionJson() => jsonEncode(<String, dynamic>{
    'sessionId': _sessionId,
    'goal': _workflowGoal,
    'workflowState': _workflowState.name,
    'tasks': _tasks.map((t) => t.toJson()).toList(),
    'agents': _agents.values.map((a) => a.toJson()).toList(),
    'auditLog': _auditLog,
  });

  void restoreSessionJson(String raw) {
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    _sessionId = (decoded['sessionId'] ?? '').toString();
    _workflowGoal = (decoded['goal'] ?? '').toString();
    final stName = (decoded['workflowState'] ?? 'idle').toString();
    _workflowState = AgentLifecycleState.values.firstWhere(
      (s) => s.name == stName,
      orElse: () => AgentLifecycleState.idle,
    );
    _tasks
      ..clear()
      ..addAll(
        (decoded['tasks'] as List? ?? const []).whereType<Map>().map(
          (m) => OrchestratorTaskNode.fromJson(m.cast<String, dynamic>()),
        ),
      );
    _auditLog
      ..clear()
      ..addAll(
        (decoded['auditLog'] as List? ?? const []).map((e) => e.toString()),
      );
    notifyListeners();
  }

  static AgentBotRole _roleForCapability(AgentCapability c) => switch (c) {
    AgentCapability.vision => AgentBotRole.pin,
    AgentCapability.design => AgentBotRole.palette,
    AgentCapability.coding => AgentBotRole.layout,
    AgentCapability.qa => AgentBotRole.qa,
    AgentCapability.research => AgentBotRole.manager,
    AgentCapability.coordination => AgentBotRole.manager,
    AgentCapability.tooling => AgentBotRole.type,
  };

  static AgentCursorPhase _phaseForState(AgentLifecycleState s) => switch (s) {
    AgentLifecycleState.observing => AgentCursorPhase.inspecting,
    AgentLifecycleState.navigating => AgentCursorPhase.moving,
    AgentLifecycleState.executing => AgentCursorPhase.mutating,
    AgentLifecycleState.verifying => AgentCursorPhase.verifying,
    AgentLifecycleState.completed => AgentCursorPhase.verifying,
    AgentLifecycleState.paused => AgentCursorPhase.paused,
    AgentLifecycleState.blocked => AgentCursorPhase.paused,
    AgentLifecycleState.failed => AgentCursorPhase.dead,
    AgentLifecycleState.cancelled => AgentCursorPhase.dead,
    _ => AgentCursorPhase.born,
  };

  void _log(String msg) {
    _auditLog.insert(0, msg);
    if (_auditLog.length > 48) _auditLog.removeLast();
  }
}
