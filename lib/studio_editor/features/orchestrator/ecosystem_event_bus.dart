import 'dart:async';

import 'package:flutter/foundation.dart';

/// Trigger and observation event categories across the Living AI Ecosystem.
enum EcosystemEventType {
  userInteraction,
  canvasMutation,
  browserNavigation,
  imageSelected,
  repeatedPattern,
  runtimeException,
  performanceDegradation,
  agentRequest,
  scheduledMaintenance,
  voiceCommand,
}

/// Immutable event dispatched on [EcosystemEventBus].
class EcosystemEvent {
  const EcosystemEvent({
    required this.id,
    required this.type,
    required this.source,
    required this.timestampMs,
    this.targetId,
    this.summary = '',
    this.metadata = const <String, dynamic>{},
  });

  final String id;
  final EcosystemEventType type;
  final String source;
  final int timestampMs;
  final String? targetId;
  final String summary;
  final Map<String, dynamic> metadata;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'type': type.name,
    'source': source,
    'timestampMs': timestampMs,
    'targetId': targetId,
    'summary': summary,
    'metadata': metadata,
  };

  factory EcosystemEvent.fromJson(Map<String, dynamic> json) {
    final tName = (json['type'] ?? 'userInteraction').toString();
    final t = EcosystemEventType.values.firstWhere(
      (e) => e.name == tName,
      orElse: () => EcosystemEventType.userInteraction,
    );
    return EcosystemEvent(
      id: (json['id'] ?? '').toString(),
      type: t,
      source: (json['source'] ?? 'unknown').toString(),
      timestampMs: (json['timestampMs'] as num?)?.toInt() ?? 0,
      targetId: json['targetId']?.toString(),
      summary: (json['summary'] ?? '').toString(),
      metadata: json['metadata'] is Map
          ? (json['metadata'] as Map).cast<String, dynamic>()
          : const <String, dynamic>{},
    );
  }
}

/// Unified typed Event Bus coordinating wake-ups, runtime monitoring, and
/// cross-agent notifications without polling loops.
class EcosystemEventBus extends ChangeNotifier {
  EcosystemEventBus._();
  static final EcosystemEventBus instance = EcosystemEventBus._();

  static const int _maxHistory = 64;
  final StreamController<EcosystemEvent> _controller =
      StreamController<EcosystemEvent>.broadcast();
  final List<EcosystemEvent> _recentEvents = <EcosystemEvent>[];
  int _seq = 0;

  Stream<EcosystemEvent> get stream => _controller.stream;
  List<EcosystemEvent> get recentEvents => List.unmodifiable(_recentEvents);

  EcosystemEvent publish(
    EcosystemEventType type, {
    required String source,
    String? targetId,
    String summary = '',
    Map<String, dynamic> metadata = const <String, dynamic>{},
  }) {
    _seq++;
    final now = DateTime.now().millisecondsSinceEpoch;
    final ev = EcosystemEvent(
      id: 'ev_${now}_$_seq',
      type: type,
      source: source,
      timestampMs: now,
      targetId: targetId,
      summary: summary,
      metadata: metadata,
    );
    _recentEvents.insert(0, ev);
    if (_recentEvents.length > _maxHistory) {
      _recentEvents.removeLast();
    }
    if (!_controller.isClosed) {
      _controller.add(ev);
    }
    notifyListeners();
    return ev;
  }

  void resetForTest() {
    _recentEvents.clear();
    _seq = 0;
    notifyListeners();
  }
}
