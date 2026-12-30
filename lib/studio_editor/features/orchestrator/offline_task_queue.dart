import 'package:flutter/foundation.dart';

import 'agent_lifecycle_models.dart';

/// Offline-first queue separating deterministic local tasks from cloud-bound
/// jobs so loss of connectivity never discards work or causes retry storms.
class OfflineTaskQueue extends ChangeNotifier {
  OfflineTaskQueue._();
  static final OfflineTaskQueue instance = OfflineTaskQueue._();

  bool _online = true;
  final List<OrchestratorTaskNode> _queuedCloudTasks = <OrchestratorTaskNode>[];
  final List<String> _events = <String>[];

  bool get isOnline => _online;
  List<OrchestratorTaskNode> get queuedCloudTasks =>
      List.unmodifiable(_queuedCloudTasks);
  List<String> get events => List.unmodifiable(_events);

  void setOnline(bool online) {
    if (_online == online) return;
    _online = online;
    _record(
      online
          ? 'Network restored (${_queuedCloudTasks.length} queued tasks ready)'
          : 'Offline mode: continuing local work & queueing cloud tasks',
    );
    notifyListeners();
  }

  /// Enqueues [task] when offline and cloud is required; returns true if queued.
  bool deferIfOffline(OrchestratorTaskNode task) {
    if (_online || !task.requiresCloud) return false;
    task.status = AgentLifecycleState.paused;
    if (!_queuedCloudTasks.any((t) => t.taskId == task.taskId)) {
      _queuedCloudTasks.add(task);
    }
    _record('Queued offline: ${task.title}');
    notifyListeners();
    return true;
  }

  /// Returns and clears eligible queued tasks once connectivity returns.
  List<OrchestratorTaskNode> drainResumable() {
    if (!_online || _queuedCloudTasks.isEmpty) return const [];
    final ready = _queuedCloudTasks.toList(growable: false);
    _queuedCloudTasks.clear();
    for (final t in ready) {
      t.status = AgentLifecycleState.queued;
    }
    _record('Resumed ${ready.length} queued cloud task(s)');
    notifyListeners();
    return ready;
  }

  void clear() {
    _queuedCloudTasks.clear();
    _events.clear();
    _online = true;
    notifyListeners();
  }

  void _record(String msg) {
    _events.insert(0, msg);
    if (_events.length > 20) _events.removeLast();
  }
}
