import 'package:flutter/material.dart';

enum ActivityCategory {
  member,
  workout,
  finance,
  staff,
  facility,
  safety,
  complaint,
  information,
  system,
}

enum ActivityPriority { critical, high, normal, info }

enum WorkoutSessionStatus { active, paused, completed, interrupted }

enum IncidentStatus {
  reported,
  acknowledged,
  assigned,
  inProgress,
  resolved,
  closed,
  reopened,
  cancelled,
}

class GymActivityEvent {
  const GymActivityEvent({
    required this.id,
    required this.occurredAt,
    required this.title,
    required this.detail,
    required this.category,
    required this.priority,
    required this.icon,
    required this.contextTitle,
    required this.contextDetail,
    this.memberId,
    this.visitId,
    this.actor,
    this.location,
    this.source,
  });

  final String id;
  final DateTime occurredAt;
  final String title;
  final String detail;
  final ActivityCategory category;
  final ActivityPriority priority;
  final IconData icon;
  final String contextTitle;
  final String contextDetail;
  final String? memberId;
  final String? visitId;
  final String? actor;
  final String? location;
  final String? source;
}

class WorkoutSessionRecord {
  const WorkoutSessionRecord({
    required this.id,
    required this.title,
    required this.startedAt,
    required this.source,
    this.endedAt,
    this.status = WorkoutSessionStatus.completed,
    this.pausedDuration = Duration.zero,
    this.pausedAt,
    this.trainerName,
  });

  final String id;
  final String title;
  final DateTime startedAt;
  final DateTime? endedAt;
  final String source;
  final WorkoutSessionStatus status;
  final Duration pausedDuration;
  final DateTime? pausedAt;
  final String? trainerName;

  Duration? get duration => switch (endedAt) {
        final end? => end.difference(startedAt) - pausedDuration,
        null => null,
      };

  WorkoutSessionRecord copyWith({
    DateTime? endedAt,
    WorkoutSessionStatus? status,
    Duration? pausedDuration,
    DateTime? pausedAt,
    bool clearPausedAt = false,
  }) {
    return WorkoutSessionRecord(
      id: id,
      title: title,
      startedAt: startedAt,
      endedAt: endedAt ?? this.endedAt,
      source: source,
      status: status ?? this.status,
      pausedDuration: pausedDuration ?? this.pausedDuration,
      pausedAt: clearPausedAt ? null : pausedAt ?? this.pausedAt,
      trainerName: trainerName,
    );
  }
}

class MemberVisitRecord {
  const MemberVisitRecord({
    required this.id,
    required this.memberId,
    required this.startedAt,
    required this.exitConfirmed,
    required this.events,
    required this.sessions,
    this.endedAt,
    this.entrySource = 'Gate A',
    this.exitSource,
  });

  final String id;
  final String memberId;
  final DateTime startedAt;
  final DateTime? endedAt;
  final bool exitConfirmed;
  final String entrySource;
  final String? exitSource;
  final List<GymActivityEvent> events;
  final List<WorkoutSessionRecord> sessions;

  Duration? get visitDuration =>
      endedAt?.difference(startedAt);

  MemberVisitRecord copyWith({
    DateTime? endedAt,
    bool? exitConfirmed,
    String? exitSource,
    List<GymActivityEvent>? events,
    List<WorkoutSessionRecord>? sessions,
  }) {
    return MemberVisitRecord(
      id: id,
      memberId: memberId,
      startedAt: startedAt,
      endedAt: endedAt ?? this.endedAt,
      exitConfirmed: exitConfirmed ?? this.exitConfirmed,
      entrySource: entrySource,
      exitSource: exitSource ?? this.exitSource,
      events: events ?? this.events,
      sessions: sessions ?? this.sessions,
    );
  }
}

class IncidentHistoryEntry {
  const IncidentHistoryEntry({
    required this.status,
    required this.actor,
    required this.at,
    this.note,
  });

  final IncidentStatus status;
  final String actor;
  final DateTime at;
  final String? note;
}

class IncidentRecord {
  const IncidentRecord({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.reporter,
    required this.category,
    required this.priority,
    required this.status,
    required this.reportedAt,
    required this.history,
    this.assignedTo,
    this.resolutionNote,
    this.isTrainingScenario = false,
  });

  final String id;
  final String title;
  final String description;
  final String location;
  final String reporter;
  final ActivityCategory category;
  final ActivityPriority priority;
  final IncidentStatus status;
  final DateTime reportedAt;
  final List<IncidentHistoryEntry> history;
  final String? assignedTo;
  final String? resolutionNote;
  final bool isTrainingScenario;

  IncidentRecord copyWith({
    IncidentStatus? status,
    String? assignedTo,
    String? resolutionNote,
    List<IncidentHistoryEntry>? history,
  }) {
    return IncidentRecord(
      id: id,
      title: title,
      description: description,
      location: location,
      reporter: reporter,
      category: category,
      priority: priority,
      status: status ?? this.status,
      reportedAt: reportedAt,
      history: history ?? this.history,
      assignedTo: assignedTo ?? this.assignedTo,
      resolutionNote: resolutionNote ?? this.resolutionNote,
      isTrainingScenario: isTrainingScenario,
    );
  }
}

String formatActivityTime(DateTime value) {
  final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${value.hour >= 12 ? 'PM' : 'AM'}';
}

String activityCategoryLabel(ActivityCategory category) {
  switch (category) {
    case ActivityCategory.member:
      return 'Member';
    case ActivityCategory.workout:
      return 'Workout';
    case ActivityCategory.finance:
      return 'Finance';
    case ActivityCategory.staff:
      return 'Staff';
    case ActivityCategory.facility:
      return 'Facility';
    case ActivityCategory.safety:
      return 'Safety';
    case ActivityCategory.complaint:
      return 'Complaint';
    case ActivityCategory.information:
      return 'Information';
    case ActivityCategory.system:
      return 'System';
  }
}

String incidentStatusLabel(IncidentStatus status) {
  switch (status) {
    case IncidentStatus.reported:
      return 'Reported';
    case IncidentStatus.acknowledged:
      return 'Acknowledged';
    case IncidentStatus.assigned:
      return 'Assigned';
    case IncidentStatus.inProgress:
      return 'In progress';
    case IncidentStatus.resolved:
      return 'Resolved';
    case IncidentStatus.closed:
      return 'Closed';
    case IncidentStatus.reopened:
      return 'Reopened';
    case IncidentStatus.cancelled:
      return 'Cancelled';
  }
}

Color priorityColor(ActivityPriority priority) {
  switch (priority) {
    case ActivityPriority.critical:
      return const Color(0xFFB42336);
    case ActivityPriority.high:
      return const Color(0xFFB66A16);
    case ActivityPriority.normal:
      return const Color(0xFF236C98);
    case ActivityPriority.info:
      return const Color(0xFF087A57);
  }
}

String priorityLabel(ActivityPriority priority) {
  switch (priority) {
    case ActivityPriority.critical:
      return 'P0 · Critical';
    case ActivityPriority.high:
      return 'P1 · High';
    case ActivityPriority.normal:
      return 'P2 · Normal';
    case ActivityPriority.info:
      return 'P3 · Info';
  }
}
