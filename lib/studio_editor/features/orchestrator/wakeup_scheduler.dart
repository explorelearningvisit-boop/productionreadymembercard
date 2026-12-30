import 'dart:async';

import 'package:flutter/foundation.dart';

import 'agent_lifecycle_models.dart';
import 'ecosystem_event_bus.dart';
import 'resource_budget_guard.dart';

/// Declarative wake trigger matching an [EcosystemEventType] to a lightweight
/// specialist agent with cooldown deduplication and budget enforcement.
class WakeRule {
  WakeRule({
    required this.ruleId,
    required this.eventType,
    required this.agentId,
    required this.capability,
    required this.description,
    this.cooldownMs = 4000,
    this.requiresCloud = false,
    this.requiresPermission,
    this.triggerCount = 0,
    this.lastTriggeredMs = 0,
    this.lastBlockedReason = '',
  });

  final String ruleId;
  final EcosystemEventType eventType;
  final String agentId;
  final AgentCapability capability;
  final String description;
  final int cooldownMs;
  final bool requiresCloud;
  final String? requiresPermission;
  int triggerCount;
  int lastTriggeredMs;
  String lastBlockedReason;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'ruleId': ruleId,
    'eventType': eventType.name,
    'agentId': agentId,
    'capability': capability.name,
    'description': description,
    'cooldownMs': cooldownMs,
    'requiresCloud': requiresCloud,
    'requiresPermission': requiresPermission,
    'triggerCount': triggerCount,
    'lastTriggeredMs': lastTriggeredMs,
    'lastBlockedReason': lastBlockedReason,
  };
}

typedef WakeActionHandler =
    Future<void> Function(WakeRule rule, EcosystemEvent event);

/// Event-driven wake-up scheduler & crash-recovery supervisor (Section 1).
/// Keeps agents in zero-compute sleep until a real matching event fires.
class WakeUpScheduler extends ChangeNotifier {
  WakeUpScheduler._();
  static final WakeUpScheduler instance = WakeUpScheduler._();

  final List<WakeRule> _rules = <WakeRule>[
    WakeRule(
      ruleId: 'wake_canvas_design',
      eventType: EcosystemEventType.canvasMutation,
      agentId: 'agent_design_watcher',
      capability: AgentCapability.design,
      description: 'Audit contrast & border alignment after canvas mutations',
      cooldownMs: 3000,
    ),
    WakeRule(
      ruleId: 'wake_runtime_error',
      eventType: EcosystemEventType.runtimeException,
      agentId: 'agent_qa_doctor',
      capability: AgentCapability.qa,
      description: 'Diagnose captured Flutter runtime exceptions locally',
      cooldownMs: 5000,
    ),
    WakeRule(
      ruleId: 'wake_perf_guard',
      eventType: EcosystemEventType.performanceDegradation,
      agentId: 'agent_perf_guard',
      capability: AgentCapability.coordination,
      description: 'Throttle frame/cursor cadence when device headroom drops',
      cooldownMs: 6000,
    ),
    WakeRule(
      ruleId: 'wake_browser_ref',
      eventType: EcosystemEventType.browserNavigation,
      agentId: 'agent_ref_observer',
      capability: AgentCapability.vision,
      description: 'Classify supported design-site navigation & dwell signals',
      cooldownMs: 6000,
      requiresCloud: false,
      requiresPermission: 'browser_observe',
    ),
    WakeRule(
      ruleId: 'wake_image_select',
      eventType: EcosystemEventType.imageSelected,
      agentId: 'agent_subject_helper',
      capability: AgentCapability.vision,
      description: 'Prepare cutout/palette suggestions for selected image',
      cooldownMs: 4000,
    ),
    WakeRule(
      ruleId: 'wake_voice_cmd',
      eventType: EcosystemEventType.voiceCommand,
      agentId: 'agent_voice_router',
      capability: AgentCapability.coordination,
      description: 'Route owner voice reply to Copilot, Curiosity, or Memory',
      cooldownMs: 1000,
    ),
    WakeRule(
      ruleId: 'wake_maintenance',
      eventType: EcosystemEventType.scheduledMaintenance,
      agentId: 'agent_maintenance',
      capability: AgentCapability.coordination,
      description: 'Prune stale locks and sleep idle bots cleanly',
      cooldownMs: 30000,
    ),
  ];

  final List<String> _wakeLog = <String>[];
  final Set<String> _grantedPermissions = <String>{
    'canvas_inspect',
    'browser_observe',
  };
  StreamSubscription<EcosystemEvent>? _sub;
  WakeActionHandler? _onWake;
  bool _listening = false;

  bool get isListening => _listening;
  List<WakeRule> get rules => List.unmodifiable(_rules);
  List<String> get wakeLog => List.unmodifiable(_wakeLog);
  Set<String> get grantedPermissions => Set.unmodifiable(_grantedPermissions);

  void startListening({WakeActionHandler? onWake}) {
    if (onWake != null) _onWake = onWake;
    if (_listening) return;
    _sub = EcosystemEventBus.instance.stream.listen(_handleEvent);
    _listening = true;
    notifyListeners();
  }

  Future<void> stopListening() async {
    await _sub?.cancel();
    _sub = null;
    _listening = false;
    notifyListeners();
  }

  void setPermission(String permission, bool granted) {
    if (granted) {
      _grantedPermissions.add(permission);
    } else {
      _grantedPermissions.remove(permission);
    }
    notifyListeners();
  }

  Future<List<String>> processEvent(EcosystemEvent ev) async {
    final now = ev.timestampMs > 0
        ? ev.timestampMs
        : DateTime.now().millisecondsSinceEpoch;
    final woken = <String>[];

    for (final rule in _rules) {
      if (rule.eventType != ev.type) continue;
      if (rule.lastTriggeredMs > 0 &&
          (now - rule.lastTriggeredMs) < rule.cooldownMs) {
        rule.lastBlockedReason = 'cooldown_active';
        continue;
      }
      if (rule.requiresPermission != null &&
          !_grantedPermissions.contains(rule.requiresPermission)) {
        rule.lastBlockedReason = 'permission_denied:${rule.requiresPermission}';
        _recordLog('BLOCKED ${rule.ruleId}: ${rule.lastBlockedReason}');
        continue;
      }
      final budget = ResourceBudgetGuard.instance.checkTaskBudget(
        requiresCloud: rule.requiresCloud,
        estimatedTokens: rule.requiresCloud ? 800 : 0,
      );
      if (!budget.allowed) {
        rule.lastBlockedReason = budget.reason;
        _recordLog('BUDGET_BLOCK ${rule.ruleId}: ${budget.reason}');
        continue;
      }

      rule.lastBlockedReason = '';
      rule.lastTriggeredMs = now;
      rule.triggerCount++;
      woken.add(rule.agentId);
      _recordLog(
        'WOKE ${rule.agentId} on ${ev.type.name} (${ev.targetId ?? ev.source})',
      );
      if (_onWake != null) {
        await _onWake!(rule, ev);
      }
    }
    if (woken.isNotEmpty || _rules.any((r) => r.lastBlockedReason.isNotEmpty)) {
      notifyListeners();
    }
    return woken;
  }

  void _handleEvent(EcosystemEvent ev) {
    unawaited(processEvent(ev));
  }

  /// Recovers unfinished active tasks after a crash or abrupt process exit,
  /// shifting them into [AgentLifecycleState.paused] with checkpoints intact.
  List<String> recoverUnfinishedTasks(Iterable<AgentRuntimeRecord> records) {
    final recovered = <String>[];
    for (final a in records) {
      if (a.status.isActive || a.status == AgentLifecycleState.queued) {
        a.status = AgentLifecycleState.paused;
        a.checkpointData['recoveredAtMs'] =
            DateTime.now().millisecondsSinceEpoch;
        a.recordEvent('Recovered unfinished checkpoint (${a.currentTask})');
        recovered.add(a.agentId);
        _recordLog('RECOVERED ${a.agentId}: ${a.currentTask}');
      }
    }
    if (recovered.isNotEmpty) notifyListeners();
    return recovered;
  }

  /// Puts non-active agents quietly back into lightweight [AgentLifecycleState.idle].
  int sleepIdleAgents(Iterable<AgentRuntimeRecord> records) {
    var count = 0;
    for (final a in records) {
      if (!a.status.isActive && a.status != AgentLifecycleState.idle) {
        a.status = AgentLifecycleState.idle;
        count++;
      }
    }
    if (count > 0) {
      _recordLog('SLEEP $count non-active agent(s) -> IDLE');
      notifyListeners();
    }
    return count;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'listening': _listening,
    'grantedPermissions': _grantedPermissions.toList(),
    'rules': _rules.map((r) => r.toJson()).toList(growable: false),
    'wakeLog': _wakeLog.take(15).toList(growable: false),
  };

  void resetForTest() {
    unawaited(_sub?.cancel());
    _sub = null;
    _listening = false;
    _onWake = null;
    _wakeLog.clear();
    _grantedPermissions
      ..clear()
      ..addAll(const ['canvas_inspect', 'browser_observe']);
    for (final r in _rules) {
      r.triggerCount = 0;
      r.lastTriggeredMs = 0;
      r.lastBlockedReason = '';
    }
    notifyListeners();
  }

  void _recordLog(String msg) {
    _wakeLog.insert(0, msg);
    if (_wakeLog.length > 32) _wakeLog.removeLast();
  }
}
