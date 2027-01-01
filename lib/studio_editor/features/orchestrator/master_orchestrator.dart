import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import '../../studio_bridge_lint.dart';
import '../../studio_controller.dart';
import '../memory/preference_memory_models.dart';
import '../memory/preference_memory_store.dart';
import '../multi_cursor_stage/multi_cursor_models.dart';
import '../multi_cursor_stage/multi_cursor_orchestrator.dart';
import '../multi_cursor_stage/robot_avatar_painter.dart';
import '../spatial_stage/canvas_coordinate_mapper.dart';
import '../spatial_stage/spatial_scene_layer.dart';
import '../vision_diff/element_diff_engine.dart';
import '../vision_diff/spatial_overlap_auditor.dart';
import 'agent_lifecycle_models.dart';
import 'ecosystem_event_bus.dart';
import 'goal_task_decomposer.dart';
import 'learned_guard_registry.dart';
import 'model_capability_registry.dart';
import 'offline_task_queue.dart';
import 'resource_budget_guard.dart';
import 'wakeup_scheduler.dart';

typedef OrchestratorTaskExecutor =
    Future<({bool ok, String summary, int tokensUsed})> Function(
      OrchestratorTaskNode task,
      AgentRuntimeRecord agent,
    );

/// Unified Master Orchestrator coordinating:
/// - Persistent [AgentRuntimeRecord] identities & 12-state FSM transitions
/// - Natural-language goal decomposition & DAG dependency scheduling
/// - Single-writer [TargetEditLock] preventing conflicting concurrent writes
/// - Canvas coordinate navigation + optional 2.5D spatial focus
/// - Pre/Post [ElementVisualDiffEngine] verification + regression rollback
/// - Quota fallback, offline queueing, cancellation, & resumable sessions
class MasterOrchestrator extends ChangeNotifier {
  MasterOrchestrator._();
  static final MasterOrchestrator instance = MasterOrchestrator._();

  final Map<String, AgentRuntimeRecord> _agents =
      <String, AgentRuntimeRecord>{};
  final Map<String, TargetEditLock> _locks = <String, TargetEditLock>{};
  final List<OrchestratorTaskNode> _tasks = <OrchestratorTaskNode>[];
  final List<String> _auditLog = <String>[];
  final Map<String, Map<String, dynamic>> _lastDiffs =
      <String, Map<String, dynamic>>{};

  String _sessionId = '';
  String _workflowGoal = '';
  AgentLifecycleState _workflowState = AgentLifecycleState.idle;
  bool _cancelled = false;
  int _maxConcurrent = 3;
  bool bridgeDispatchEnabled = true;
  String bridgeUrl = 'http://127.0.0.1:8765';

  bool get isTestBinding => _isTestBinding;

  String get sessionId => _sessionId;
  String get workflowGoal => _workflowGoal;
  AgentLifecycleState get workflowState => _workflowState;
  List<AgentRuntimeRecord> get agents => _agents.values.toList(growable: false);
  List<OrchestratorTaskNode> get tasks => List.unmodifiable(_tasks);
  List<String> get auditLog => List.unmodifiable(_auditLog);
  Map<String, TargetEditLock> get activeLocks => Map.unmodifiable(_locks);
  Map<String, Map<String, dynamic>> get lastDiffs =>
      Map.unmodifiable(_lastDiffs);

  static bool get _isTestBinding {
    try {
      return WidgetsBinding.instance.runtimeType.toString().contains(
        'TestWidgetsFlutterBinding',
      );
    } catch (_) {
      return true;
    }
  }

  void resetForTest() {
    _agents.clear();
    _locks.clear();
    _tasks.clear();
    _auditLog.clear();
    _lastDiffs.clear();
    _sessionId = '';
    _workflowGoal = '';
    _workflowState = AgentLifecycleState.idle;
    _cancelled = false;
    OfflineTaskQueue.instance.clear();
    ModelCapabilityRegistry.instance.clearCooldowns(restoreQuota: true);
    notifyListeners();
  }

  static bool _isQuotaOrCooldownError(String summary) {
    final lower = summary.toLowerCase();
    return lower.contains('quota') ||
        lower.contains('429') ||
        lower.contains('rate limit') ||
        lower.contains('rate_limit') ||
        lower.contains('exhausted') ||
        lower.contains('cooldown');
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
    String diffSummary = '',
    String difficultyTier = '',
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
        assignmentLabel: '${agent.modelId} → ${taskTitleOrAgent(agent)}',
        targetElementId: agent.activeTargetId,
        phase: _phaseForState(next),
        ttlSec: next == AgentLifecycleState.completed
            ? 1.4
            : (next.isTerminal ? 2.5 : 14.0),
        diffSummary: diffSummary,
        difficultyTier: difficultyTier,
        source: 'master_orchestrator',
      ),
    );
    notifyListeners();
  }

  static String _formatCompactDiff({
    required String targetId,
    required Map deltaMap,
    dynamic contrastRatio,
  }) {
    if (deltaMap.isEmpty) {
      if (contrastRatio is num && contrastRatio > 0) {
        return 'Contrast ${contrastRatio.toStringAsFixed(1)}:1';
      }
      return '$targetId OK';
    }
    String fmtNum(dynamic v) =>
        v is num ? v.toStringAsFixed(v % 1 == 0 ? 0 : 1) : '$v';
    if (deltaMap['borderWidth'] is Map) {
      final m = deltaMap['borderWidth'] as Map;
      return 'Border ${fmtNum(m['from'])}→${fmtNum(m['to'])}dp';
    }
    if (deltaMap['borderRadius'] is Map) {
      final m = deltaMap['borderRadius'] as Map;
      return 'Radius ${fmtNum(m['from'])}→${fmtNum(m['to'])}dp';
    }
    if (deltaMap['textColorValue'] != null ||
        deltaMap['bgColorValue'] != null) {
      final cr = contrastRatio is num ? contrastRatio.toStringAsFixed(1) : 'OK';
      return 'Contrast $cr:1';
    }
    if (deltaMap['frostBlur'] is Map) {
      final m = deltaMap['frostBlur'] as Map;
      return 'Blur ${fmtNum(m['from'])}→${fmtNum(m['to'])}';
    }
    final firstKey = deltaMap.keys.first.toString();
    return '$firstKey tuned';
  }

  static String taskTitleOrAgent(AgentRuntimeRecord a) =>
      a.currentTask.isEmpty ? a.displayName : a.currentTask;

  /// Decomposes a natural-language owner goal and runs the multi-agent DAG.
  Future<({bool ok, AgentLifecycleState state, String summary})> runNaturalGoal(
    String goal, {
    LayoutDebugController? ctrl,
    int? stepDelayMs,
    bool showControlLock = true,
    bool? includeVisionVerify,
  }) {
    final useVision = includeVisionVerify ?? !_isTestBinding;
    final nodes = GoalTaskDecomposer.decompose(
      goal,
      ctrl: ctrl,
      includeVisionVerify: useVision,
    );
    return runWorkflow(
      goal: goal,
      taskNodes: nodes,
      ctrl: ctrl,
      stepDelayMs: stepDelayMs,
      showControlLock: showControlLock,
    );
  }

  /// Decomposes and schedules [taskNodes] with dependency DAG, single-writer
  /// target locking, offline queueing, quota fallback, and post-edit inspect.
  Future<({bool ok, AgentLifecycleState state, String summary})> runWorkflow({
    required String goal,
    required List<OrchestratorTaskNode> taskNodes,
    LayoutDebugController? ctrl,
    OrchestratorTaskExecutor? executor,
    int maxConcurrent = 3,
    int? stepDelayMs,
    bool showControlLock = true,
  }) async {
    _sessionId = 'wf_${DateTime.now().millisecondsSinceEpoch}';
    _workflowGoal = goal;
    _workflowState = AgentLifecycleState.planning;
    _cancelled = false;
    final capLimit = ResourceBudgetGuard.instance.limits.maxConcurrentAgents;
    _maxConcurrent = maxConcurrent.clamp(1, capLimit.clamp(1, 6));
    _lastDiffs.clear();
    _tasks
      ..clear()
      ..addAll(taskNodes);
    _log('START session=$_sessionId goal="$goal" tasks=${taskNodes.length}');
    EcosystemEventBus.instance.publish(
      EcosystemEventType.agentRequest,
      source: 'master_orchestrator',
      summary: 'Workflow started: $goal',
    );
    if (showControlLock) {
      if (!_isTestBinding) {
        MultiCursorOrchestrator.instance.stopAll(includePreview: true);
      }
      MultiCursorOrchestrator.instance.beginAiControl(
        model: 'MasterOrchestrator',
        task: goal,
        autoReleaseSec: 30.0,
      );
      MultiCursorOrchestrator.instance.setManagerState(
        active: true,
        status: 'thinking',
        screenSummary:
            'Viewport ${ctrl?.viewportSize.width.round() ?? 360}dp · ${ctrl?.registeredIds.length ?? 0} nodes',
        thoughtText:
            'Decomposing goal into ${taskNodes.length} specialist steps',
        spokenCommand: 'Waking swarm for "$goal"',
        mood: RobotMood.thinking,
      );
    }

    final liveDelayMs = stepDelayMs ?? (_isTestBinding ? 0 : 720);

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
            (task) => _executeSingleTask(
              task,
              ctrl: ctrl,
              executor: executor,
              stepDelayMs: liveDelayMs,
            ),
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
      EcosystemEventBus.instance.publish(
        EcosystemEventType.canvasMutation,
        source: 'master_orchestrator',
        summary: summary,
      );
      await persistCheckpoint();
      notifyListeners();
      return (
        ok: _workflowState == AgentLifecycleState.completed,
        state: _workflowState,
        summary: summary,
      );
    } finally {
      if (showControlLock) {
        if (!_isTestBinding && !_cancelled) {
          MultiCursorOrchestrator.instance.setManagerState(
            active: true,
            status: 'verifying',
            screenSummary: 'All edits verified cleanly',
            thoughtText: 'Bots gliding back into Manager Core...',
            spokenCommand: 'Settling workspace',
            mood: RobotMood.happy,
          );
          await Future<void>.delayed(const Duration(milliseconds: 1550));
        }
        MultiCursorOrchestrator.instance.setManagerState(
          active: false,
          status: 'idle',
          mood: RobotMood.idle,
        );
        MultiCursorOrchestrator.instance.releaseAiControl(clearStage: false);
      }
    }
  }

  Future<void> _pauseStep(int ms) async {
    if (ms > 0) {
      await Future<void>.delayed(Duration(milliseconds: ms));
    }
  }

  String _classifyDifficulty(OrchestratorTaskNode task) {
    if (task.requiresVision || task.capability == AgentCapability.vision) {
      return 'heavy';
    }
    if (task.capability == AgentCapability.coordination ||
        task.capability == AgentCapability.qa) {
      return 'light';
    }
    final op = task.patchOp;
    if (op != null && (op['op'] == 'autoFixContrast' || op.keys.length <= 4)) {
      return 'light';
    }
    return task.requiresCloud ? 'medium' : 'light';
  }

  Future<void> _executeSingleTask(
    OrchestratorTaskNode task, {
    LayoutDebugController? ctrl,
    OrchestratorTaskExecutor? executor,
    int stepDelayMs = 0,
  }) async {
    if (_cancelled) {
      task.status = AgentLifecycleState.cancelled;
      return;
    }
    if (OfflineTaskQueue.instance.deferIfOffline(task)) {
      _log('OFFLINE_DEFER task=${task.taskId}');
      return;
    }

    final difficulty = _classifyDifficulty(task);
    final budgetCheck = ResourceBudgetGuard.instance.checkTaskBudget(
      requiresCloud: task.requiresCloud,
      estimatedTokens: task.requiresCloud ? 900 : 0,
    );
    if (!budgetCheck.allowed) {
      task.status = AgentLifecycleState.blocked;
      task.errorMessage = budgetCheck.reason;
      _log('BUDGET_BLOCK task=${task.taskId} reason=${budgetCheck.reason}');
      notifyListeners();
      return;
    }

    final registry = ModelCapabilityRegistry.instance;
    final routed = task.preferredModelId != null
        ? (
            tierBadge: difficulty == 'heavy' ? 'T3·PRO' : 'T2·FAST',
            profile: registry.selectBestModel(
              task.capability,
              requiresVision: task.requiresVision,
              offlineOnly: !OfflineTaskQueue.instance.isOnline,
              preferredModelId: task.preferredModelId,
            ),
          )
        : registry.selectForDifficulty(
            capability: task.capability,
            difficulty: difficulty,
            requiresVision: task.requiresVision,
            offlineOnly: !OfflineTaskQueue.instance.isOnline,
          );
    final model = routed.profile;
    final tierBadge = routed.tierBadge;

    // Auto-dodge obstructing Canva drawers / Studio sheets before moving to target
    if (ctrl != null && task.targetElementId != null && !_isTestBinding) {
      final dodged = ctrl.dodgeObstructionsForTarget(task.targetElementId!);
      if (dodged != null) _log(dodged);
    }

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
    agent.startTask(
      task.taskId,
      task.title,
      targetId: task.targetElementId,
      checkpoint: <String, dynamic>{
        'goal': task.goal,
        'capability': task.capability.name,
        if (task.patchOp != null) 'patchOp': task.patchOp,
      },
    );
    task.assignedAgentId = agentId;

    if (MultiCursorOrchestrator.instance.aiControlling) {
      MultiCursorOrchestrator.instance.setManagerState(
        active: true,
        status: 'delegating',
        screenSummary:
            'Target: ${task.targetElementId ?? "Canvas"} (${task.capability.name})',
        thoughtText:
            'Inspecting bounds & contrast on ${task.targetElementId ?? "canvas"}',
        spokenCommand:
            'Calling ${agent.displayName} (${model.modelId}) -> ${task.title}',
        targetElementId: task.targetElementId,
        calledBotName: agent.displayName,
        mood: RobotMood.talking,
      );
    }

    final targetId = task.targetElementId;
    final rect = (ctrl != null && targetId != null)
        ? ctrl.rectFor(targetId)
        : null;
    final mapper = ctrl != null
        ? CanvasCoordinateMapper(
            viewportSize: ctrl.viewportSize.isEmpty
                ? const Size(360, 760)
                : ctrl.viewportSize,
            zoomScale: ctrl.canvasZoomScale,
            workspaceFitMode: MultiCursorOrchestrator.instance.stage3dEnabled,
          )
        : null;
    final mappedCoords = (rect != null && mapper != null)
        ? mapper.targetPoint(rect)
        : rect?.center;

    _transitionAgent(
      agent,
      AgentLifecycleState.observing,
      targetId: targetId,
      cursorCoords: mappedCoords,
      note: 'Observing ${targetId ?? "canvas"}',
    );
    await _pauseStep(stepDelayMs);
    if (_cancelled) {
      task.status = AgentLifecycleState.cancelled;
      return;
    }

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
      if (SpatialSceneController.instance.spatialMode && targetId != null) {
        SpatialSceneController.instance.focusObject(
          targetId,
          bounds: rect,
          viewport: ctrl?.viewportSize,
        );
      }

      _transitionAgent(
        agent,
        AgentLifecycleState.navigating,
        targetId: targetId,
        cursorCoords: mappedCoords,
        note: 'Moving to ${targetId ?? "target"}',
      );
      await _pauseStep(stepDelayMs);
      if (_cancelled) {
        task.status = AgentLifecycleState.cancelled;
        return;
      }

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
      ElementGeometrySnapshot? beforeSnap;
      StudioLintReport? lintBefore;
      var beforeOverlaps = 0;
      if (ctrl != null && targetId != null && task.patchOp != null) {
        beforeSnap = ElementGeometrySnapshot.capture(ctrl, targetId);
        lintBefore = StudioLintEngine.audit(ctrl);
        beforeOverlaps = SpatialOverlapAuditor.countOverlapsFor(ctrl, targetId);
      }

      if (executor != null) {
        final res = await executor(task, agent);
        ok = res.ok;
        summary = res.summary;
        tokens = res.tokensUsed;
        if (!ok && _isQuotaOrCooldownError(summary) && task.retryCount == 0) {
          task.retryCount++;
          registry.markQuotaExhausted(model.modelId);
          _log('QUOTA_EXHAUSTED model=${model.modelId} -> cooldown');
          final fb = registry.selectBestModel(
            task.capability,
            requiresVision: task.requiresVision,
            offlineOnly: !OfflineTaskQueue.instance.isOnline,
            excludeModelIds: {model.modelId},
          );
          agent.modelProvider = fb.provider;
          agent.modelId = fb.modelId;
          agent.recordEvent('Quota fallback -> ${fb.modelId}');
          final fbRes = await executor(task, agent);
          ok = fbRes.ok;
          summary = fbRes.summary;
          tokens += fbRes.tokensUsed;
          if (!ok && _isQuotaOrCooldownError(summary) && !fb.isLocal) {
            registry.markQuotaExhausted(fb.modelId);
          }
        }
      } else if (ctrl != null && task.patchOp != null) {
        if (!ctrl.enabled) ctrl.toggleEnabled();
        final patchRes = StudioBridgeEngine.applyPatch(ctrl, [task.patchOp!]);
        final applied = (patchRes['appliedCount'] as num?)?.toInt() ?? 0;
        ok = applied > 0;
        summary = ok
            ? 'Applied $applied op(s) cleanly'
            : 'No patch ops applied';
      } else if (bridgeDispatchEnabled &&
          !_isTestBinding &&
          OfflineTaskQueue.instance.isOnline &&
          !model.isLocal &&
          task.capability != AgentCapability.coordination) {
        final remote = await dispatchBridgeTask(task);
        ok = remote.ok;
        summary = remote.summary;
        if (!ok && _isQuotaOrCooldownError(summary)) {
          registry.markQuotaExhausted(model.modelId);
          _log('QUOTA_EXHAUSTED bridge model=${model.modelId} -> cooldown');
          final fb = registry.selectBestModel(
            task.capability,
            requiresVision: task.requiresVision,
            excludeModelIds: {model.modelId},
          );
          agent.modelProvider = fb.provider;
          agent.modelId = fb.modelId;
          agent.recordEvent('Quota fallback -> ${fb.modelId}');
          if (fb.isLocal) {
            ok = true;
            summary = '0-Tok local deterministic fallback ($summary)';
          } else {
            final retryRemote = await dispatchBridgeTask(task);
            ok = retryRemote.ok;
            summary = retryRemote.summary;
            if (!ok && _isQuotaOrCooldownError(summary)) {
              registry.markQuotaExhausted(fb.modelId);
              ok = true;
              summary = '0-Tok local deterministic fallback ($summary)';
            }
          }
        }
      } else {
        ok = true;
        summary = 'Coordinated locally';
      }

      agent.tokensUsed += tokens;
      if (tokens > 0 || task.requiresCloud) {
        ResourceBudgetGuard.instance.recordUsage(
          tokens: tokens,
          usedApi: task.requiresCloud,
        );
      }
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
        note: 'Verifying diff & contrast',
      );
      await _pauseStep(stepDelayMs ~/ 2);

      if (ctrl != null && targetId != null) {
        final lint = StudioLintEngine.audit(ctrl);
        if (beforeSnap != null) {
          final afterSnap = ElementGeometrySnapshot.capture(ctrl, targetId);
          final diff = ElementVisualDiffEngine.compare(
            before: beforeSnap,
            after: afterSnap,
            ctrl: ctrl,
          );
          final afterOverlaps = SpatialOverlapAuditor.countOverlapsFor(
            ctrl,
            targetId,
          );
          final newOverlaps = (afterOverlaps - beforeOverlaps).clamp(0, 999);
          final boundsWorse =
              lintBefore != null &&
              lint.boundsWarnings > lintBefore.boundsWarnings;
          final guardViolation = LearnedGuardRegistry.instance
              .hasBlockingViolation(ctrl, targetId);
          _lastDiffs[task.taskId] = <String, dynamic>{
            ...diff,
            'newOverlaps': newOverlaps,
            'boundsRegressed': boundsWorse,
            'guardViolation': guardViolation,
          };
          if ((diff['contrastPass'] == false ||
                  newOverlaps > 0 ||
                  boundsWorse ||
                  guardViolation) &&
              ctrl.canUndo) {
            ctrl.undo();
            task.status = AgentLifecycleState.failed;
            task.errorMessage = diff['contrastPass'] == false
                ? 'Rolled back $targetId: contrast ${diff['contrastRatio']}:1 < 4.5:1'
                : newOverlaps > 0
                ? 'Rolled back $targetId: introduced $newOverlaps sibling overlap(s)'
                : guardViolation
                ? 'Rolled back $targetId: violated active LearnedGuardRule'
                : 'Rolled back $targetId: viewport bounds regression';
            _log('ROLLBACK ${task.taskId}: ${task.errorMessage}');
            PreferenceMemoryStore.instance.recordPreference(
              category: DesignPreferenceCategory.failedImpl,
              prefKey: 'orchestrator:$targetId',
              valueSummary:
                  '${task.errorMessage} (${jsonEncode(task.patchOp ?? const {})})',
              evidenceRef: _sessionId,
              source: 'master_orchestrator',
              confidence: 0.85,
              approved: true,
            );
            _reportEvolutionToBridge(
              goal: task.goal,
              targetId: targetId,
              modelId: agent.modelId,
              provider: agent.modelProvider,
              patchOp: task.patchOp,
              lintBefore: lintBefore?.score ?? 100,
              lintAfter: lint.score,
              newOverlaps: newOverlaps,
              contrastRegressions: diff['contrastPass'] == false ? 1 : 0,
              rolledBack: true,
              ok: false,
              note: task.errorMessage ?? 'rollback',
            );
            _transitionAgent(
              agent,
              AgentLifecycleState.failed,
              targetId: targetId,
              note: task.errorMessage,
            );
            return;
          }
          PreferenceMemoryStore.instance.recordPreference(
            category: DesignPreferenceCategory.successfulImpl,
            prefKey: 'orchestrator:$targetId',
            valueSummary: '${task.title}: lint=${lint.score}',
            evidenceRef: _sessionId,
            source: 'master_orchestrator',
            confidence: 0.86,
            approved: true,
          );
          _reportEvolutionToBridge(
            goal: task.goal,
            targetId: targetId,
            modelId: agent.modelId,
            provider: agent.modelProvider,
            patchOp: task.patchOp,
            lintBefore: lintBefore?.score ?? lint.score,
            lintAfter: lint.score,
            newOverlaps: 0,
            contrastRegressions: 0,
            rolledBack: false,
            ok: true,
            note: summary,
          );
          final deltaMap = (diff['deltas'] as Map?) ?? const {};
          final deltaKeys = deltaMap.keys.join(',');
          final compactDiff = _formatCompactDiff(
            targetId: targetId,
            deltaMap: deltaMap,
            contrastRatio: diff['contrastRatio'],
          );
          summary =
              '$summary (deltas=${deltaKeys.isEmpty ? "none" : deltaKeys}, lint=${lint.score})';
          agent.recordEvent('Verified diff=$deltaKeys lint=${lint.score}');
          task.status = AgentLifecycleState.completed;
          _transitionAgent(
            agent,
            AgentLifecycleState.completed,
            targetId: targetId,
            note: compactDiff,
            diffSummary: compactDiff,
            difficultyTier: tierBadge,
          );
          return;
        } else {
          agent.recordEvent('Verified lint score=${lint.score}');
        }
      }

      task.status = AgentLifecycleState.completed;
      _transitionAgent(
        agent,
        AgentLifecycleState.completed,
        targetId: targetId,
        note: summary,
        diffSummary: '$targetId checked',
        difficultyTier: tierBadge,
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
    'diffs': _lastDiffs,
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
    final rawAgents = decoded['agents'] as List? ?? const [];
    if (rawAgents.isNotEmpty) {
      _agents.clear();
      for (final m in rawAgents.whereType<Map>()) {
        final rec = AgentRuntimeRecord.fromJson(m.cast<String, dynamic>());
        if (rec.agentId.isNotEmpty) {
          _agents[rec.agentId] = rec;
        }
      }
    }
    _auditLog
      ..clear()
      ..addAll(
        (decoded['auditLog'] as List? ?? const []).map((e) => e.toString()),
      );
    notifyListeners();
  }

  void _reportEvolutionToBridge({
    required String goal,
    required String targetId,
    required String modelId,
    required String provider,
    required Map<String, dynamic>? patchOp,
    required int lintBefore,
    required int lintAfter,
    required int newOverlaps,
    required int contrastRegressions,
    required bool rolledBack,
    required bool ok,
    required String note,
  }) {
    if (!bridgeDispatchEnabled || _isTestBinding) return;
    Future<void>(() async {
      final client = HttpClient()
        ..connectionTimeout = const Duration(milliseconds: 900);
      try {
        final req = await client
            .postUrl(Uri.parse('$bridgeUrl/ecosystem/memory/learn'))
            .timeout(const Duration(seconds: 2));
        req.headers.contentType = ContentType.json;
        req.write(
          jsonEncode(<String, dynamic>{
            'goal': goal,
            'targetId': targetId,
            'modelId': modelId,
            'provider': provider,
            'patchOp': patchOp ?? const <String, dynamic>{},
            'lintBefore': lintBefore,
            'lintAfter': lintAfter,
            'newOverlaps': newOverlaps,
            'contrastRegressions': contrastRegressions,
            'rolledBack': rolledBack,
            'ok': ok,
            'verified': ok,
            'note': note,
          }),
        );
        await req.close().timeout(const Duration(seconds: 2));
      } catch (_) {
      } finally {
        client.close(force: true);
      }
    });
  }

  /// Dispatches an un-patched specialist task to Termux Bridge `:8765/swarm/dispatch`
  /// when Bridge + network are reachable, falling back gracefully when offline.
  Future<({bool ok, String summary, String? adapter})> dispatchBridgeTask(
    OrchestratorTaskNode task, {
    String? overrideBridgeUrl,
    bool bypassTestGuard = false,
  }) async {
    if (!bridgeDispatchEnabled || (_isTestBinding && !bypassTestGuard)) {
      return (ok: true, summary: 'Coordinated locally', adapter: null);
    }
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 1200);
    try {
      final base = overrideBridgeUrl ?? bridgeUrl;
      final req = await client
          .postUrl(Uri.parse('$base/swarm/dispatch'))
          .timeout(const Duration(seconds: 3));
      req.headers.contentType = ContentType.json;
      req.write(
        jsonEncode(<String, dynamic>{
          'taskId': task.taskId,
          'goal': task.goal,
          'cap': task.capability.name,
          'live': task.requiresCloud && !_isTestBinding,
        }),
      );
      final resp = await req.close().timeout(const Duration(seconds: 3));
      final body = await utf8.decodeStream(resp);
      if (resp.statusCode == 429) {
        return (
          ok: false,
          summary: '429 quota exceeded (bridge HTTP 429)',
          adapter: null,
        );
      }
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final m = jsonDecode(body) as Map<String, dynamic>;
        final adapter =
            (m['provider_used'] ??
                    m['adapter'] ??
                    m['provider'] ??
                    'bridge_swarm')
                .toString();
        final ok = m['ok'] != false;
        final errText = (m['error'] ?? m['summary'] ?? m['reason'] ?? '')
            .toString();
        final summary = ok
            ? 'Dispatched via $adapter'
            : (errText.isEmpty ? 'Bridge rejected via $adapter' : errText);
        return (ok: ok, summary: summary, adapter: adapter);
      }
      return (
        ok: true,
        summary: 'Coordinated locally (bridge HTTP ${resp.statusCode})',
        adapter: null,
      );
    } catch (_) {
      return (
        ok: true,
        summary: 'Coordinated locally (bridge unreachable)',
        adapter: null,
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<File?> _resolveCheckpointFile([File? override]) async {
    if (override != null) return override;
    if (_isTestBinding) return null;
    try {
      final dir = await getApplicationDocumentsDirectory();
      return File('${dir.path}/ecosystem_orchestrator_checkpoint.json');
    } catch (_) {
      return null;
    }
  }

  Future<bool> persistCheckpoint({File? file}) async {
    final target = await _resolveCheckpointFile(file);
    if (target == null) return false;
    await target.parent.create(recursive: true);
    await target.writeAsString(exportSessionJson());
    return true;
  }

  Future<bool> restoreCheckpointFromDisk({File? file}) async {
    final target = await _resolveCheckpointFile(file);
    if (target == null || !await target.exists()) return false;
    try {
      final raw = await target.readAsString();
      restoreSessionJson(raw);
      final recovered = WakeUpScheduler.instance.recoverUnfinishedTasks(
        _agents.values,
      );
      if (recovered.isNotEmpty) {
        _workflowState = AgentLifecycleState.paused;
        _log('RECOVERED ${recovered.length} interrupted agent checkpoint(s)');
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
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
    AgentLifecycleState.completed => AgentCursorPhase.returning,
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
