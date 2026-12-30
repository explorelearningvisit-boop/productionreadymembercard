import 'dart:ui';

/// Strict lifecycle states for autonomous BAD GYM agents (Master Spec Part 2).
enum AgentLifecycleState {
  idle,
  queued,
  planning,
  observing,
  navigating,
  executing,
  verifying,
  completed,
  paused,
  blocked,
  failed,
  cancelled,
}

extension AgentLifecycleStateMeta on AgentLifecycleState {
  bool get isTerminal =>
      this == AgentLifecycleState.completed ||
      this == AgentLifecycleState.failed ||
      this == AgentLifecycleState.cancelled;

  bool get isActive =>
      this == AgentLifecycleState.planning ||
      this == AgentLifecycleState.observing ||
      this == AgentLifecycleState.navigating ||
      this == AgentLifecycleState.executing ||
      this == AgentLifecycleState.verifying;

  String get label => name.toUpperCase();
}

/// Capabilities matched against [ModelCapabilityRegistry] when routing tasks.
enum AgentCapability {
  vision,
  coding,
  design,
  research,
  qa,
  coordination,
  tooling,
}

/// Single-writer target lock preventing concurrent agents from corrupting the
/// same canvas component (`PassFrame`, `PayKPI`, etc.).
class TargetEditLock {
  const TargetEditLock({
    required this.targetId,
    required this.ownerAgentId,
    required this.acquiredAtMs,
    this.leaseMs = 8000,
  });

  final String targetId;
  final String ownerAgentId;
  final int acquiredAtMs;
  final int leaseMs;

  bool isExpired(int nowMs) => (nowMs - acquiredAtMs) > leaseMs;
}

/// Structured runtime record maintained per active or dormant agent.
class AgentRuntimeRecord {
  AgentRuntimeRecord({
    required this.agentId,
    required this.displayName,
    required this.modelProvider,
    required this.modelId,
    required this.assignedCapability,
    this.currentTask = '',
    this.currentTaskId = '',
    this.previousTask = '',
    this.status = AgentLifecycleState.idle,
    this.activeTargetId,
    this.cursorCoords = Offset.zero,
    this.memoryRef = '',
    this.toolPermissions = const <String>['read', 'inspect'],
    this.wakeConditions = const <String>[
      'canvasMutation',
      'runtimeException',
      'agentRequest',
    ],
    this.observationPermissions = const <String>['canvas_inspect'],
    Map<String, dynamic>? checkpointData,
    List<String>? executionHistory,
    this.computeBudgetTokens = 8000,
    this.tokensUsed = 0,
    int? heartbeatMs,
    int? lastActivityMs,
  }) : checkpointData = checkpointData ?? <String, dynamic>{},
       executionHistory = executionHistory ?? <String>[],
       heartbeatMs = heartbeatMs ?? DateTime.now().millisecondsSinceEpoch,
       lastActivityMs =
           lastActivityMs ??
           heartbeatMs ??
           DateTime.now().millisecondsSinceEpoch;

  final String agentId;
  final String displayName;
  String modelProvider;
  String modelId;
  final AgentCapability assignedCapability;
  String currentTask;
  String currentTaskId;
  String previousTask;
  AgentLifecycleState status;
  String? activeTargetId;
  Offset cursorCoords;
  String memoryRef;
  List<String> toolPermissions;
  List<String> wakeConditions;
  List<String> observationPermissions;
  Map<String, dynamic> checkpointData;
  final List<String> executionHistory;
  int computeBudgetTokens;
  int tokensUsed;
  int heartbeatMs;
  int lastActivityMs;

  void startTask(
    String taskId,
    String title, {
    String? targetId,
    Map<String, dynamic>? checkpoint,
  }) {
    if (currentTask.isNotEmpty && currentTask != title) {
      previousTask = currentTask;
    }
    currentTaskId = taskId;
    currentTask = title;
    if (targetId != null) activeTargetId = targetId;
    lastActivityMs = DateTime.now().millisecondsSinceEpoch;
    heartbeatMs = lastActivityMs;
    if (checkpoint != null) {
      checkpointData = Map<String, dynamic>.from(checkpoint);
    }
  }

  void recordEvent(String entry) {
    final now = DateTime.now().millisecondsSinceEpoch;
    heartbeatMs = now;
    lastActivityMs = now;
    executionHistory.insert(0, entry);
    if (executionHistory.length > 24) {
      executionHistory.removeLast();
    }
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'agentId': agentId,
    'displayName': displayName,
    'modelProvider': modelProvider,
    'modelId': modelId,
    'capability': assignedCapability.name,
    'currentTask': currentTask,
    'currentTaskId': currentTaskId,
    'previousTask': previousTask,
    'status': status.name,
    'activeTargetId': activeTargetId,
    'cursorX': double.parse(cursorCoords.dx.toStringAsFixed(1)),
    'cursorY': double.parse(cursorCoords.dy.toStringAsFixed(1)),
    'memoryRef': memoryRef,
    'toolPermissions': toolPermissions,
    'wakeConditions': wakeConditions,
    'observationPermissions': observationPermissions,
    'checkpointData': checkpointData,
    'computeBudgetTokens': computeBudgetTokens,
    'tokensUsed': tokensUsed,
    'heartbeatMs': heartbeatMs,
    'lastActivityMs': lastActivityMs,
    'executionHistory': executionHistory,
    'historyCount': executionHistory.length,
  };

  factory AgentRuntimeRecord.fromJson(Map<String, dynamic> json) {
    final capName = (json['capability'] ?? 'coordination').toString();
    final cap = AgentCapability.values.firstWhere(
      (c) => c.name == capName,
      orElse: () => AgentCapability.coordination,
    );
    final stName = (json['status'] ?? 'idle').toString();
    final st = AgentLifecycleState.values.firstWhere(
      (s) => s.name == stName,
      orElse: () => AgentLifecycleState.idle,
    );
    return AgentRuntimeRecord(
      agentId: (json['agentId'] ?? '').toString(),
      displayName: (json['displayName'] ?? '').toString(),
      modelProvider: (json['modelProvider'] ?? 'local').toString(),
      modelId: (json['modelId'] ?? 'local-dart-coordinator').toString(),
      assignedCapability: cap,
      currentTask: (json['currentTask'] ?? '').toString(),
      currentTaskId: (json['currentTaskId'] ?? '').toString(),
      previousTask: (json['previousTask'] ?? '').toString(),
      status: st,
      activeTargetId: json['activeTargetId']?.toString(),
      cursorCoords: Offset(
        (json['cursorX'] as num?)?.toDouble() ?? 0.0,
        (json['cursorY'] as num?)?.toDouble() ?? 0.0,
      ),
      memoryRef: (json['memoryRef'] ?? '').toString(),
      toolPermissions: (json['toolPermissions'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      wakeConditions: (json['wakeConditions'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      observationPermissions:
          (json['observationPermissions'] as List? ?? const [])
              .map((e) => e.toString())
              .toList(),
      checkpointData: json['checkpointData'] is Map
          ? (json['checkpointData'] as Map).cast<String, dynamic>()
          : <String, dynamic>{},
      executionHistory: (json['executionHistory'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      computeBudgetTokens:
          (json['computeBudgetTokens'] as num?)?.toInt() ?? 8000,
      tokensUsed: (json['tokensUsed'] as num?)?.toInt() ?? 0,
      heartbeatMs: (json['heartbeatMs'] as num?)?.toInt(),
      lastActivityMs: (json['lastActivityMs'] as num?)?.toInt(),
    );
  }
}

/// Directed-acyclic task unit scheduled by [MasterOrchestrator].
class OrchestratorTaskNode {
  OrchestratorTaskNode({
    required this.taskId,
    required this.title,
    required this.goal,
    required this.capability,
    this.targetElementId,
    this.dependsOn = const <String>[],
    this.requiresVision = false,
    this.requiresCloud = false,
    this.preferredModelId,
    this.patchOp,
    this.status = AgentLifecycleState.queued,
    this.assignedAgentId,
    this.errorMessage,
    this.retryCount = 0,
  });

  final String taskId;
  final String title;
  final String goal;
  final AgentCapability capability;
  final String? targetElementId;
  final List<String> dependsOn;
  final bool requiresVision;
  final bool requiresCloud;
  final String? preferredModelId;
  final Map<String, dynamic>? patchOp;

  AgentLifecycleState status;
  String? assignedAgentId;
  String? errorMessage;
  int retryCount;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'taskId': taskId,
    'title': title,
    'goal': goal,
    'capability': capability.name,
    'targetElementId': targetElementId,
    'dependsOn': dependsOn,
    'requiresVision': requiresVision,
    'requiresCloud': requiresCloud,
    'preferredModelId': preferredModelId,
    'patchOp': patchOp,
    'status': status.name,
    'assignedAgentId': assignedAgentId,
    'errorMessage': errorMessage,
    'retryCount': retryCount,
  };

  factory OrchestratorTaskNode.fromJson(Map<String, dynamic> json) {
    final capName = (json['capability'] ?? 'coding').toString();
    final cap = AgentCapability.values.firstWhere(
      (c) => c.name == capName,
      orElse: () => AgentCapability.coding,
    );
    final stName = (json['status'] ?? 'queued').toString();
    final st = AgentLifecycleState.values.firstWhere(
      (s) => s.name == stName,
      orElse: () => AgentLifecycleState.queued,
    );
    final rawDeps = (json['dependsOn'] as List? ?? const [])
        .map((e) => e.toString())
        .toList();
    return OrchestratorTaskNode(
      taskId: (json['taskId'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      goal: (json['goal'] ?? '').toString(),
      capability: cap,
      targetElementId: json['targetElementId']?.toString(),
      dependsOn: rawDeps,
      requiresVision: json['requiresVision'] == true,
      requiresCloud: json['requiresCloud'] == true,
      preferredModelId: json['preferredModelId']?.toString(),
      patchOp: json['patchOp'] is Map
          ? (json['patchOp'] as Map).cast<String, dynamic>()
          : null,
      status: st,
      assignedAgentId: json['assignedAgentId']?.toString(),
      errorMessage: json['errorMessage']?.toString(),
      retryCount: (json['retryCount'] as num?)?.toInt() ?? 0,
    );
  }
}
