import 'package:flutter/material.dart';

import 'gym_activity.dart';

abstract final class ActivityDemoData {
  static const memberId = 'IN-UP-VNS-22110-BG-000348';
  static final demoDate = DateTime(2026, 11, 29);

  static final checkInFirst = GymActivityEvent(
    id: 'evt-ashwani-visit-1-in',
    occurredAt: DateTime(2026, 11, 29, 5, 0),
    title: 'Check-in',
    detail: 'Entry recorded · Visit #1',
    category: ActivityCategory.member,
    priority: ActivityPriority.normal,
    icon: Icons.login_rounded,
    contextTitle: 'ENTRY SOURCE',
    contextDetail: 'Gate A · Demo record',
    memberId: memberId,
    visitId: 'visit-1',
    actor: 'Ashwani Kumar Singh',
    location: 'Gate A',
    source: 'Access gate',
  );

  static final checkOutFirst = GymActivityEvent(
    id: 'evt-ashwani-visit-1-out',
    occurredAt: DateTime(2026, 11, 29, 5, 17),
    title: 'Check-out',
    detail: 'Visit ended after 17 minutes',
    category: ActivityCategory.member,
    priority: ActivityPriority.normal,
    icon: Icons.logout_rounded,
    contextTitle: 'VISIT ENDED',
    contextDetail: '17 min · No workout recorded',
    memberId: memberId,
    visitId: 'visit-1',
    actor: 'Ashwani Kumar Singh',
    location: 'Gate A',
    source: 'Access gate',
  );

  static final ankitPayment = GymActivityEvent(
    id: 'evt-ankit-payment',
    occurredAt: DateTime(2026, 11, 29, 5, 25),
    title: 'Payment received · ₹1,500',
    detail: 'UPI payment · ₹1,500',
    category: ActivityCategory.finance,
    priority: ActivityPriority.normal,
    icon: Icons.account_balance_wallet_rounded,
    contextTitle: 'UPI PAYMENT',
    contextDetail: 'Ankit Sharma · Transaction demo-4821',
    memberId: 'BG318',
    actor: 'Ankit Sharma',
    source: 'UPI',
  );

  static final trainerCheckIn = GymActivityEvent(
    id: 'evt-himanshu-shift',
    occurredAt: DateTime(2026, 11, 29, 5, 40),
    title: 'Trainer check-in',
    detail: 'Morning shift started',
    category: ActivityCategory.staff,
    priority: ActivityPriority.normal,
    icon: Icons.sports_gymnastics_rounded,
    contextTitle: 'TRAINER SHIFT',
    contextDetail: 'Himanshu Singh · Shift started',
    actor: 'Himanshu Singh',
    location: 'Staff entrance',
    source: 'Staff app demo',
  );

  static final cleanerCheckIn = GymActivityEvent(
    id: 'evt-suman-shift',
    occurredAt: DateTime(2026, 11, 29, 6, 0),
    title: 'Staff check-in',
    detail: 'Housekeeping shift started',
    category: ActivityCategory.staff,
    priority: ActivityPriority.normal,
    icon: Icons.badge_outlined,
    contextTitle: 'HOUSEKEEPING',
    contextDetail: 'Suman · Shift started',
    actor: 'Suman',
    location: 'Staff entrance',
    source: 'Staff app demo',
  );

  static final cleaningStarted = GymActivityEvent(
    id: 'evt-cleaning-start',
    occurredAt: DateTime(2026, 11, 29, 6, 5),
    title: 'Cleaning started',
    detail: 'Cardio Zone cleaning task',
    category: ActivityCategory.facility,
    priority: ActivityPriority.normal,
    icon: Icons.cleaning_services_rounded,
    contextTitle: 'CARDIO ZONE',
    contextDetail: 'Cleaning task · In progress',
    actor: 'Suman',
    location: 'Cardio Zone',
    source: 'Staff app demo',
  );

  static final checkInSecond = GymActivityEvent(
    id: 'evt-ashwani-visit-2-in',
    occurredAt: DateTime(2026, 11, 29, 6, 20),
    title: 'Check-in',
    detail: 'Entry recorded · Visit #2',
    category: ActivityCategory.member,
    priority: ActivityPriority.normal,
    icon: Icons.login_rounded,
    contextTitle: 'ENTRY SOURCE',
    contextDetail: 'Gate A · Visit #2',
    memberId: memberId,
    visitId: 'visit-2',
    actor: 'Ashwani Kumar Singh',
    location: 'Gate A',
    source: 'Access gate',
  );

  static final cleaningCompleted = GymActivityEvent(
    id: 'evt-cleaning-complete',
    occurredAt: DateTime(2026, 11, 29, 6, 20),
    title: 'Cleaning completed',
    detail: 'Cardio Zone cleaning task completed',
    category: ActivityCategory.facility,
    priority: ActivityPriority.normal,
    icon: Icons.task_alt_rounded,
    contextTitle: 'CARDIO ZONE',
    contextDetail: 'Cleaning task · Completed',
    actor: 'Suman',
    location: 'Cardio Zone',
    source: 'Staff app demo',
  );

  static final workoutStarted = GymActivityEvent(
    id: 'evt-ashwani-workout-start',
    occurredAt: DateTime(2026, 11, 29, 6, 25),
    title: 'Workout started',
    detail: 'Self workout started · Upper body',
    category: ActivityCategory.workout,
    priority: ActivityPriority.normal,
    icon: Icons.play_circle_fill_rounded,
    contextTitle: 'SELF WORKOUT',
    contextDetail: 'Upper body · Session #1',
    memberId: memberId,
    visitId: 'visit-2',
    actor: 'Ashwani Kumar Singh',
    source: 'Member app demo',
  );

  static final workoutCompleted = GymActivityEvent(
    id: 'evt-ashwani-workout-end',
    occurredAt: DateTime(2026, 11, 29, 6, 40),
    title: 'Workout completed',
    detail: 'Self workout completed · 15 min',
    category: ActivityCategory.workout,
    priority: ActivityPriority.normal,
    icon: Icons.fitness_center_rounded,
    contextTitle: 'SELF WORKOUT',
    contextDetail: '15 min · Completed',
    memberId: memberId,
    visitId: 'visit-2',
    actor: 'Ashwani Kumar Singh',
    source: 'Member app demo',
  );

  static final ashwaniPayment = GymActivityEvent(
    id: 'evt-ashwani-payment',
    occurredAt: DateTime(2026, 11, 29, 7, 0),
    title: 'Payment received · ₹2,000',
    detail: 'UPI payment · ₹2,000',
    category: ActivityCategory.finance,
    priority: ActivityPriority.normal,
    icon: Icons.account_balance_wallet_rounded,
    contextTitle: 'UPI PAYMENT',
    contextDetail: 'Transaction demo-7845 · Successful',
    memberId: memberId,
    visitId: 'visit-2',
    actor: 'Ashwani Kumar Singh',
    source: 'UPI demo',
  );

  static final cleaningStartedAt0700 = GymActivityEvent(
    id: 'evt-cleaning-followup',
    occurredAt: DateTime(2026, 11, 29, 7, 10),
    title: 'Cleaning task verified',
    detail: 'Suman · Cardio Zone',
    category: ActivityCategory.facility,
    priority: ActivityPriority.normal,
    icon: Icons.task_alt_rounded,
    contextTitle: 'TASK VERIFIED',
    contextDetail: 'Cardio Zone · Demo close-out',
    actor: 'Suman',
    location: 'Cardio Zone',
    source: 'Staff app demo',
  );

  static final sponsoredOffer = GymActivityEvent(
    id: 'evt-demo-offer',
    occurredAt: DateTime(2026, 11, 29, 4, 30),
    title: 'Sponsored offer · Whey Protein',
    detail: '25% OFF · Demo campaign',
    category: ActivityCategory.information,
    priority: ActivityPriority.info,
    icon: Icons.card_giftcard_rounded,
    contextTitle: 'SPONSORED · DEMO',
    contextDetail: 'Information slot only',
    source: 'Campaign preview',
  );

  static final List<MemberVisitRecord> memberVisits = [
    MemberVisitRecord(
      id: 'visit-1',
      memberId: memberId,
      startedAt: DateTime(2026, 11, 29, 5, 0),
      endedAt: DateTime(2026, 11, 29, 5, 17),
      exitConfirmed: true,
      entrySource: 'Gate A · Demo',
      exitSource: 'Gate A · Demo',
      events: [checkInFirst, checkOutFirst],
      sessions: const [],
    ),
    MemberVisitRecord(
      id: 'visit-2',
      memberId: memberId,
      startedAt: DateTime(2026, 11, 29, 6, 20),
      endedAt: null,
      exitConfirmed: false,
      entrySource: 'Gate A · Demo',
      events: [checkInSecond, workoutStarted, workoutCompleted, ashwaniPayment],
      sessions: [
        WorkoutSessionRecord(
          id: 'session-1',
          title: 'Self workout · Upper body',
          startedAt: DateTime(2026, 11, 29, 6, 25),
          endedAt: DateTime(2026, 11, 29, 6, 40),
          source: 'Member app demo',
        ),
      ],
    ),
  ];

  static final List<GymActivityEvent> gymEvents = [
    ashwaniPayment,
    cleaningFollowup(),
    workoutCompleted,
    workoutStarted,
    cleaningCompleted,
    checkInSecond,
    cleaningStarted,
    cleanerCheckIn,
    trainerCheckIn,
    ankitPayment,
    checkOutFirst,
    checkInFirst,
    sponsoredOffer,
  ];

  static GymActivityEvent cleaningFollowup() => cleaningStartedAt0700;

  static final List<IncidentRecord> incidents = [
    IncidentRecord(
      id: 'INC-DEMO-104',
      title: 'Chest Press machine fault',
      description: 'Machine reported as unavailable for use.',
      location: 'Ground Floor · Strength Zone',
      reporter: 'Himanshu Singh · Trainer',
      category: ActivityCategory.facility,
      priority: ActivityPriority.high,
      status: IncidentStatus.reported,
      reportedAt: DateTime(2026, 11, 29, 8, 50),
      history: [
        IncidentHistoryEntry(
          status: IncidentStatus.reported,
          actor: 'Himanshu Singh',
          at: DateTime(2026, 11, 29, 8, 50),
          note: 'Training scenario only',
        ),
      ],
      isTrainingScenario: true,
    ),
    IncidentRecord(
      id: 'INC-DRILL-105',
      title: 'Medical response drill',
      description: 'Training scenario for a suspected medical emergency.',
      location: 'Cardio Zone · Ground Floor',
      reporter: 'Reception · Training exercise',
      category: ActivityCategory.safety,
      priority: ActivityPriority.critical,
      status: IncidentStatus.acknowledged,
      reportedAt: DateTime(2026, 11, 29, 10, 42),
      history: [
        IncidentHistoryEntry(
          status: IncidentStatus.reported,
          actor: 'Reception',
          at: DateTime(2026, 11, 29, 10, 42),
          note: 'Training scenario only',
        ),
        IncidentHistoryEntry(
          status: IncidentStatus.acknowledged,
          actor: 'Demo Manager',
          at: DateTime(2026, 11, 29, 10, 43),
        ),
      ],
      isTrainingScenario: true,
    ),
  ];
}
