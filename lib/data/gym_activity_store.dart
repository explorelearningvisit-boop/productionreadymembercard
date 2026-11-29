import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'activity_demo_data.dart';
import 'gym_activity.dart';

class GymActivityStore extends ChangeNotifier {
  GymActivityStore._()
      : _events = List<GymActivityEvent>.of(ActivityDemoData.gymEvents),
        _visits = List<MemberVisitRecord>.of(ActivityDemoData.memberVisits),
        _incidents = List<IncidentRecord>.of(ActivityDemoData.incidents);

  static final GymActivityStore instance = GymActivityStore._();

  final List<GymActivityEvent> _events;
  final List<MemberVisitRecord> _visits;
  final List<IncidentRecord> _incidents;
  final Map<ActivityCategory, bool> _categoryEnabled = {
    ActivityCategory.member: true,
    ActivityCategory.workout: true,
    ActivityCategory.finance: true,
    ActivityCategory.staff: true,
    ActivityCategory.facility: true,
    ActivityCategory.safety: true,
    ActivityCategory.complaint: true,
    ActivityCategory.information: true,
    ActivityCategory.system: true,
  };

  bool _stripEnabled = true;
  bool _memberTimelineEnabled = true;
  bool _gymTimelineEnabled = true;
  bool _normalRotationEnabled = true;
  bool _sponsoredInfoEnabled = true;
  int _rotationSeconds = 10;
  int _nextEventNumber = 1;
  int _nextIncidentNumber = 106;
  int _nextVisitNumber = 3;
  int _nextSessionNumber = 2;

  List<GymActivityEvent> get events => List.unmodifiable(_events);
  List<MemberVisitRecord> get visits => List.unmodifiable(_visits);
  List<IncidentRecord> get incidents => List.unmodifiable(_incidents);
  Map<ActivityCategory, bool> get categorySettings =>
      Map.unmodifiable(_categoryEnabled);

  bool get stripEnabled => _stripEnabled;
  bool get memberTimelineEnabled => _memberTimelineEnabled;
  bool get gymTimelineEnabled => _gymTimelineEnabled;
  bool get normalRotationEnabled => _normalRotationEnabled;
  bool get sponsoredInfoEnabled => _sponsoredInfoEnabled;
  int get rotationSeconds => _rotationSeconds;

  void resetDemoState() {
    _events
      ..clear()
      ..addAll(ActivityDemoData.gymEvents);
    _visits
      ..clear()
      ..addAll(ActivityDemoData.memberVisits);
    _incidents
      ..clear()
      ..addAll(ActivityDemoData.incidents);
    _categoryEnabled
      ..updateAll((_, __) => true);
    _stripEnabled = true;
    _memberTimelineEnabled = true;
    _gymTimelineEnabled = true;
    _normalRotationEnabled = true;
    _sponsoredInfoEnabled = true;
    _rotationSeconds = 10;
    _nextEventNumber = 1;
    _nextIncidentNumber = 106;
    _nextVisitNumber = 3;
    _nextSessionNumber = 2;
    notifyListeners();
  }

  bool isCategoryEnabled(ActivityCategory category) =>
      _categoryEnabled[category] ?? true;

  IncidentRecord? get activePriorityIncident {
    final active = _incidents.where((incident) {
      final terminal = incident.status == IncidentStatus.resolved ||
          incident.status == IncidentStatus.closed ||
          incident.status == IncidentStatus.cancelled;
      if (terminal || incident.isTrainingScenario) return false;
      if (incident.priority == ActivityPriority.critical) return true;
      return incident.priority == ActivityPriority.high &&
          (incident.status == IncidentStatus.reported ||
              incident.status == IncidentStatus.reopened);
    }).toList()
      ..sort((a, b) {
        final priorityOrder = a.priority.index.compareTo(b.priority.index);
        return priorityOrder != 0
            ? priorityOrder
            : a.reportedAt.compareTo(b.reportedAt);
      });
    return active.isEmpty ? null : active.first;
  }

  List<GymActivityEvent> memberEventsFor(String memberId) {
    final memberEvents = _events.where((event) {
      return event.memberId == memberId &&
          event.category != ActivityCategory.information &&
          _isVisible(event);
    }).toList()
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return List.unmodifiable(memberEvents);
  }

  GymActivityEvent? featuredEventForMember(
    String memberId, {
    int rotationIndex = 0,
  }) {
    final incident = activePriorityIncident;
    if (incident != null) return _eventForIncident(incident);
    if (!_stripEnabled) return null;

    final memberEvents = memberEventsFor(memberId);
    if (memberEvents.isNotEmpty) {
      final selectedIndex =
          _normalRotationEnabled ? rotationIndex % memberEvents.length : 0;
      return memberEvents[selectedIndex];
    }
    final information = _events.where((event) {
      return event.category == ActivityCategory.information && _isVisible(event);
    }).toList()
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    if (information.isEmpty) return null;
    final selectedIndex =
        _normalRotationEnabled ? rotationIndex % information.length : 0;
    return information[selectedIndex];
  }

  GymActivityEvent? get featuredGymEvent {
    final incident = activePriorityIncident;
    if (incident != null) return _eventForIncident(incident);
    if (!_stripEnabled) return null;

    final visible = _events.where(_isVisible).toList()
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    return visible.isEmpty ? null : visible.first;
  }

  GymActivityEvent _eventForIncident(IncidentRecord incident) {
    return GymActivityEvent(
      id: incident.id,
      occurredAt: incident.reportedAt,
      title: incident.priority == ActivityPriority.critical
          ? 'Critical safety alert'
          : incident.title,
      detail: incident.description,
      category: incident.category,
      priority: incident.priority,
      icon: incident.priority == ActivityPriority.critical
          ? Icons.health_and_safety_rounded
          : Icons.build_circle_outlined,
      contextTitle: incident.title,
      contextDetail: incident.location + ' · ' +
          incidentStatusLabel(incident.status),
      actor: incident.reporter,
      location: incident.location,
      source: 'Incident workflow',
    );
  }

  bool _isVisible(GymActivityEvent event) {
    if (event.priority == ActivityPriority.critical ||
        event.priority == ActivityPriority.high) {
      return true;
    }
    if (!_categoryEnabled[event.category]!) return false;
    if (event.category == ActivityCategory.information &&
        !_sponsoredInfoEnabled) {
      return false;
    }
    return true;
  }

  void setStripEnabled(bool value) {
    if (_stripEnabled == value) return;
    _stripEnabled = value;
    notifyListeners();
  }

  void setMemberTimelineEnabled(bool value) {
    if (_memberTimelineEnabled == value) return;
    _memberTimelineEnabled = value;
    notifyListeners();
  }

  void setGymTimelineEnabled(bool value) {
    if (_gymTimelineEnabled == value) return;
    _gymTimelineEnabled = value;
    notifyListeners();
  }

  void setCategoryEnabled(ActivityCategory category, bool value) {
    // Safety and system-event capture remain protected. Display preferences
    // cannot silence emergency or device-health monitoring.
    if (category == ActivityCategory.safety ||
        category == ActivityCategory.system) {
      return;
    }
    if (_categoryEnabled[category] == value) return;
    _categoryEnabled[category] = value;
    notifyListeners();
  }

  void setNormalRotationEnabled(bool value) {
    if (_normalRotationEnabled == value) return;
    _normalRotationEnabled = value;
    notifyListeners();
  }

  void setSponsoredInfoEnabled(bool value) {
    if (_sponsoredInfoEnabled == value) return;
    _sponsoredInfoEnabled = value;
    notifyListeners();
  }

  void setRotationSeconds(int value) {
    final next = value.clamp(5, 30).toInt();
    if (_rotationSeconds == next) return;
    _rotationSeconds = next;
    notifyListeners();
  }

  List<MemberVisitRecord> memberVisitsFor(String memberId) {
    final records = _visits.where((visit) => visit.memberId == memberId).toList()
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    return List.unmodifiable(records);
  }

  MemberVisitRecord? currentVisitFor(String memberId) {
    final records = _visits.where((visit) {
      return visit.memberId == memberId &&
          !visit.exitConfirmed &&
          visit.endedAt == null;
    }).toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return records.isEmpty ? null : records.first;
  }

  WorkoutSessionRecord? activeWorkoutFor(String memberId) {
    final visit = currentVisitFor(memberId);
    if (visit == null) return null;
    for (final session in visit.sessions.reversed) {
      if (session.status == WorkoutSessionStatus.active ||
          session.status == WorkoutSessionStatus.paused) {
        return session;
      }
    }
    return null;
  }

  bool startVisit({
    required String memberId,
    required String memberName,
    String source = 'Member app demo',
    DateTime? at,
  }) {
    if (currentVisitFor(memberId) != null) return false;
    final timestamp = at ?? DateTime.now();
    final visitId = 'visit-' + (_nextVisitNumber++).toString();
    final event = GymActivityEvent(
      id: 'evt-' + visitId + '-in',
      occurredAt: timestamp,
      title: 'Check-in',
      detail: 'Entry recorded · ' + visitId,
      category: ActivityCategory.member,
      priority: ActivityPriority.normal,
      icon: Icons.login_rounded,
      contextTitle: 'GATE ENTRY',
      contextDetail: 'Member app · Check-in recorded',
      memberId: memberId,
      visitId: visitId,
      actor: memberName,
      source: source,
    );
    _visits.add(
      MemberVisitRecord(
        id: visitId,
        memberId: memberId,
        startedAt: timestamp,
        exitConfirmed: false,
        entrySource: source,
        events: [event],
        sessions: const [],
      ),
    );
    _events.insert(0, event);
    notifyListeners();
    return true;
  }

  bool checkOutMember({
    required String memberId,
    required String memberName,
    String source = 'Member app demo',
    DateTime? at,
  }) {
    final visit = currentVisitFor(memberId);
    if (visit == null) return false;
    final timestamp = at ?? DateTime.now();
    var sessions = List<WorkoutSessionRecord>.of(visit.sessions);
    final generated = <GymActivityEvent>[];

    for (var index = 0; index < sessions.length; index++) {
      final session = sessions[index];
      if (session.status == WorkoutSessionStatus.active ||
          session.status == WorkoutSessionStatus.paused) {
        var pausedDuration = session.pausedDuration;
        if (session.status == WorkoutSessionStatus.paused &&
            session.pausedAt != null) {
          pausedDuration += timestamp.difference(session.pausedAt!);
        }
        sessions[index] = session.copyWith(
          endedAt: timestamp,
          status: WorkoutSessionStatus.interrupted,
          pausedDuration: pausedDuration,
          clearPausedAt: true,
        );
        generated.add(
          GymActivityEvent(
            id: 'evt-' + session.id + '-interrupted',
            occurredAt: timestamp,
            title: 'Workout interrupted by checkout',
            detail: 'Session closed as interrupted, not completed',
            category: ActivityCategory.workout,
            priority: ActivityPriority.normal,
            icon: Icons.pause_circle_outline_rounded,
            contextTitle: 'SESSION INTERRUPTED',
            contextDetail: 'Visit ended before workout completion',
            memberId: memberId,
            visitId: visit.id,
            actor: memberName,
            source: source,
          ),
        );
      }
    }

    final checkout = GymActivityEvent(
      id: 'evt-' + visit.id + '-out-' + timestamp.microsecondsSinceEpoch.toString(),
      occurredAt: timestamp,
      title: 'Check-out',
      detail: 'Member confirmed visit exit',
      category: ActivityCategory.member,
      priority: ActivityPriority.normal,
      icon: Icons.logout_rounded,
      contextTitle: 'VISIT ENDED',
      contextDetail: 'Exit confirmed · ' + source,
      memberId: memberId,
      visitId: visit.id,
      actor: memberName,
      source: source,
    );
    final updatedEvents = [...visit.events, ...generated, checkout];
    final index = _visits.indexWhere((item) => item.id == visit.id);
    _visits[index] = visit.copyWith(
      endedAt: timestamp,
      exitConfirmed: true,
      exitSource: source,
      events: updatedEvents,
      sessions: sessions,
    );
    _events.insertAll(0, [...generated, checkout]);
    notifyListeners();
    return true;
  }

  bool startWorkout({
    required String memberId,
    required String memberName,
    String title = 'Self workout',
    String source = 'Member app demo',
    DateTime? at,
  }) {
    final visit = currentVisitFor(memberId);
    if (visit == null || activeWorkoutFor(memberId) != null) return false;
    final timestamp = at ?? DateTime.now();
    final sessionId = 'session-' + (_nextSessionNumber++).toString();
    final session = WorkoutSessionRecord(
      id: sessionId,
      title: title,
      startedAt: timestamp,
      source: source,
      status: WorkoutSessionStatus.active,
    );
    final event = GymActivityEvent(
      id: 'evt-' + sessionId + '-start',
      occurredAt: timestamp,
      title: 'Workout started',
      detail: title + ' · Session started',
      category: ActivityCategory.workout,
      priority: ActivityPriority.normal,
      icon: Icons.play_circle_fill_rounded,
      contextTitle: 'SELF WORKOUT',
      contextDetail: title + ' · Active',
      memberId: memberId,
      visitId: visit.id,
      actor: memberName,
      source: source,
    );
    _updateVisit(visit, events: [...visit.events, event],
        sessions: [...visit.sessions, session]);
    _events.insert(0, event);
    notifyListeners();
    return true;
  }

  bool pauseWorkout({
    required String memberId,
    required String memberName,
    DateTime? at,
  }) {
    final visit = currentVisitFor(memberId);
    final active = activeWorkoutFor(memberId);
    if (visit == null ||
        active == null ||
        active.status != WorkoutSessionStatus.active) {
      return false;
    }
    final timestamp = at ?? DateTime.now();
    final updated = active.copyWith(
      status: WorkoutSessionStatus.paused,
      pausedAt: timestamp,
    );
    final event = _sessionEvent(
      visit: visit,
      session: active,
      title: 'Workout paused',
      detail: 'Rest break started',
      contextTitle: 'WORKOUT PAUSED',
      contextDetail: 'Session paused',
      icon: Icons.pause_circle_filled_rounded,
      memberName: memberName,
      at: timestamp,
    );
    _replaceSession(visit, updated, event);
    return true;
  }

  bool resumeWorkout({
    required String memberId,
    required String memberName,
    DateTime? at,
  }) {
    final visit = currentVisitFor(memberId);
    final active = activeWorkoutFor(memberId);
    if (visit == null ||
        active == null ||
        active.status != WorkoutSessionStatus.paused) {
      return false;
    }
    final timestamp = at ?? DateTime.now();
    final pausedDuration = active.pausedDuration +
        (active.pausedAt == null
            ? Duration.zero
            : timestamp.difference(active.pausedAt!));
    final updated = active.copyWith(
      status: WorkoutSessionStatus.active,
      pausedDuration: pausedDuration,
      clearPausedAt: true,
    );
    final event = _sessionEvent(
      visit: visit,
      session: active,
      title: 'Workout resumed',
      detail: 'Workout session resumed',
      contextTitle: 'WORKOUT ACTIVE',
      contextDetail: 'Session resumed',
      icon: Icons.play_circle_fill_rounded,
      memberName: memberName,
      at: timestamp,
    );
    _replaceSession(visit, updated, event);
    return true;
  }

  bool endWorkout({
    required String memberId,
    required String memberName,
    DateTime? at,
  }) {
    final visit = currentVisitFor(memberId);
    final active = activeWorkoutFor(memberId);
    if (visit == null || active == null) return false;
    final timestamp = at ?? DateTime.now();
    var pausedDuration = active.pausedDuration;
    if (active.status == WorkoutSessionStatus.paused &&
        active.pausedAt != null) {
      pausedDuration += timestamp.difference(active.pausedAt!);
    }
    final updated = active.copyWith(
      endedAt: timestamp,
      status: WorkoutSessionStatus.completed,
      pausedDuration: pausedDuration,
      clearPausedAt: true,
    );
    final duration = timestamp.difference(active.startedAt) - pausedDuration;
    final event = _sessionEvent(
      visit: visit,
      session: active,
      title: 'Workout completed',
      detail: 'Workout completed · ' + duration.inMinutes.toString() + ' min',
      contextTitle: 'WORKOUT COMPLETE',
      contextDetail: duration.inMinutes.toString() + ' min · Completed',
      icon: Icons.task_alt_rounded,
      memberName: memberName,
      at: timestamp,
    );
    _replaceSession(visit, updated, event);
    return true;
  }

  void _updateVisit(
    MemberVisitRecord visit, {
    List<GymActivityEvent>? events,
    List<WorkoutSessionRecord>? sessions,
  }) {
    final index = _visits.indexWhere((item) => item.id == visit.id);
    if (index < 0) return;
    _visits[index] = visit.copyWith(events: events, sessions: sessions);
  }

  void _replaceSession(
    MemberVisitRecord visit,
    WorkoutSessionRecord updated,
    GymActivityEvent event,
  ) {
    final sessions = visit.sessions
        .map((session) => session.id == updated.id ? updated : session)
        .toList();
    _updateVisit(visit, events: [...visit.events, event], sessions: sessions);
    _events.insert(0, event);
    notifyListeners();
  }

  GymActivityEvent _sessionEvent({
    required MemberVisitRecord visit,
    required WorkoutSessionRecord session,
    required String title,
    required String detail,
    required String contextTitle,
    required String contextDetail,
    required IconData icon,
    required String memberName,
    required DateTime at,
  }) {
    return GymActivityEvent(
      id: 'evt-' + session.id + '-' + at.microsecondsSinceEpoch.toString(),
      occurredAt: at,
      title: title,
      detail: detail,
      category: ActivityCategory.workout,
      priority: ActivityPriority.normal,
      icon: icon,
      contextTitle: contextTitle,
      contextDetail: contextDetail,
      memberId: session.id.isEmpty ? null : visit.memberId,
      visitId: visit.id,
      actor: memberName,
      source: session.source,
    );
  }

  String reportIncident({
    required String title,
    required String description,
    required String location,
    required String reporter,
    required ActivityCategory category,
    required ActivityPriority priority,
    DateTime? at,
  }) {
    final timestamp = at ?? DateTime.now();
    final id = 'INC-DEMO-' + (_nextIncidentNumber++).toString();
    final incident = IncidentRecord(
      id: id,
      title: title,
      description: description,
      location: location,
      reporter: reporter,
      category: category,
      priority: priority,
      status: IncidentStatus.reported,
      reportedAt: timestamp,
      history: [
        IncidentHistoryEntry(
          status: IncidentStatus.reported,
          actor: reporter,
          at: timestamp,
          note: 'Local demo report · not persisted to a server',
        ),
      ],
    );
    _incidents.insert(0, incident);
    _events.insert(
      0,
      GymActivityEvent(
        id: 'evt-' + id,
        occurredAt: timestamp,
        title: title,
        detail: description,
        category: category,
        priority: priority,
        icon: category == ActivityCategory.safety
            ? Icons.health_and_safety_rounded
            : Icons.report_problem_outlined,
        contextTitle: location.toUpperCase(),
        contextDetail: 'Reported · Open',
        actor: reporter,
        location: location,
        source: 'Manual report · Demo',
      ),
    );
    notifyListeners();
    return id;
  }

  void transitionIncident({
    required String incidentId,
    required IncidentStatus status,
    required String actor,
    String? assignedTo,
    String? resolutionNote,
    DateTime? at,
  }) {
    final index = _incidents.indexWhere((item) => item.id == incidentId);
    if (index < 0) return;

    final current = _incidents[index];
    if (!_isAllowedTransition(current.status, status)) return;
    if (status == IncidentStatus.resolved &&
        (resolutionNote == null || resolutionNote.trim().isEmpty)) {
      return;
    }

    final timestamp = at ?? DateTime.now();
    final entry = IncidentHistoryEntry(
      status: status,
      actor: actor,
      at: timestamp,
      note: resolutionNote,
    );
    final updated = current.copyWith(
      status: status,
      assignedTo: assignedTo,
      resolutionNote: resolutionNote,
      history: [...current.history, entry],
    );
    _incidents[index] = updated;

    _events.insert(
      0,
      GymActivityEvent(
        id: 'evt-workflow-' + (_nextEventNumber++).toString(),
        occurredAt: timestamp,
        title: 'Incident ' + incidentStatusLabel(status).toLowerCase(),
        detail: current.title,
        category: current.category,
        priority: current.priority,
        icon: status == IncidentStatus.resolved ||
                status == IncidentStatus.closed
            ? Icons.task_alt_rounded
            : Icons.manage_history_rounded,
        contextTitle: current.title,
        contextDetail:
            current.location + ' · ' + incidentStatusLabel(status),
        actor: actor,
        location: current.location,
        source: 'Incident workflow',
      ),
    );
    notifyListeners();
  }

  bool _isAllowedTransition(IncidentStatus from, IncidentStatus to) {
    switch (from) {
      case IncidentStatus.reported:
      case IncidentStatus.reopened:
        return to == IncidentStatus.acknowledged ||
            to == IncidentStatus.cancelled;
      case IncidentStatus.acknowledged:
        return to == IncidentStatus.assigned ||
            to == IncidentStatus.cancelled;
      case IncidentStatus.assigned:
        return to == IncidentStatus.inProgress ||
            to == IncidentStatus.cancelled;
      case IncidentStatus.inProgress:
        return to == IncidentStatus.resolved;
      case IncidentStatus.resolved:
        return to == IncidentStatus.closed ||
            to == IncidentStatus.reopened;
      case IncidentStatus.closed:
      case IncidentStatus.cancelled:
        return to == IncidentStatus.reopened;
    }
  }
}
