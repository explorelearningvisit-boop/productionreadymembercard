import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/data/gym_activity.dart';
import 'package:bad_gym_member_intelligence/data/gym_activity_store.dart';
import 'package:bad_gym_member_intelligence/data/sample_member.dart';
import 'package:bad_gym_member_intelligence/screens/activity_center_screen.dart';
import 'package:bad_gym_member_intelligence/theme/member_theme.dart';
import 'package:bad_gym_member_intelligence/widgets/workout_session_controls.dart';

void setPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> pumpActivityCenter(WidgetTester tester, {int tab = 0}) async {
  GymActivityStore.instance.resetDemoState();
  await tester.pumpWidget(
    MaterialApp(
      theme: MemberTheme.light,
      home: ActivityCenterScreen(
        member: MemberSample.demo,
        initialTabIndex: tab,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> scrollTabTo(WidgetTester tester, Finder target) async {
  await tester.pumpAndSettle();

  // Drag only the selected page's keyed ListView. This avoids finding an
  // offstage TabBarView page or accidentally scrolling the horizontal chips.
  const listKeys = [
    'activity-member-journey-list',
    'activity-gym-timeline-list',
    'activity-incidents-list',
    'activity-admin-list',
  ];
  Finder? activeList;
  for (final key in listKeys) {
    final candidate = find.byKey(ValueKey(key)).hitTestable();
    if (candidate.evaluate().isNotEmpty) {
      activeList = candidate;
      break;
    }
  }
  expect(
    activeList,
    isNotNull,
    reason: 'Selected Activity Center tab must expose its keyed ListView.',
  );

  for (var attempt = 0; attempt < 40; attempt++) {
    if (target.hitTestable().evaluate().isNotEmpty) return;
    await tester.drag(activeList!, const Offset(0, -220));
    await tester.pumpAndSettle();
  }
  expect(target.hitTestable(), findsOneWidget);
}

void main() {
  testWidgets(
    'member journey separates visits from optional workout sessions',
    (tester) async {
      setPhoneViewport(tester);
      await pumpActivityCenter(tester);

      await scrollTabTo(tester, find.text('Visit history'));
      expect(find.text('Visit history'), findsOneWidget);
      await scrollTabTo(tester, find.textContaining('Visit #1'));
      expect(find.textContaining('Visit #1'), findsOneWidget);
      await scrollTabTo(tester, find.textContaining('Visit #2'));
      expect(find.textContaining('Visit #2'), findsOneWidget);
      await scrollTabTo(tester, find.text('Exit time is unknown'));
      expect(find.text('Exit time is unknown'), findsOneWidget);
      await scrollTabTo(tester, find.text('Self workout · Upper body'));
      expect(find.text('Self workout · Upper body'), findsOneWidget);
      await scrollTabTo(tester, find.text('Payment received · ₹2,000'));
      expect(find.text('Payment received · ₹2,000'), findsOneWidget);
      await scrollTabTo(tester, find.text('No workout session recorded'));
      expect(find.text('No workout session recorded'), findsOneWidget);

      // Ankit's separate payment must not leak into Ashwani's member journey.
      expect(
        find.byKey(const ValueKey('event-evt-ankit-payment')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('gym timeline contains cross-member, staff and facility events', (
    tester,
  ) async {
    setPhoneViewport(tester);
    await pumpActivityCenter(tester, tab: 1);

    expect(find.text('Gym-wide activity · 29 Nov 2026'), findsOneWidget);
    // Gym Timeline is newest-first. Keep these assertions in the same
    // visual order because scrollTabTo advances down the list only.
    for (final label in [
      'Workout started',
      'Cleaning started',
      'Trainer check-in',
      'UPI payment · ₹1,500',
      'By Ankit Sharma',
    ]) {
      await scrollTabTo(tester, find.text(label));
      expect(find.text(label), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('incident can be acknowledged, assigned, resolved and reopened', (
    tester,
  ) async {
    setPhoneViewport(tester);
    await pumpActivityCenter(tester, tab: 2);

    final incident = find.byKey(const ValueKey('incident-INC-DEMO-104'));
    await scrollTabTo(tester, incident);
    expect(incident, findsOneWidget);
    expect(
      find.descendant(
        of: incident,
        matching: find.text('TRAINING SCENARIO · NOT LIVE'),
      ),
      findsOneWidget,
    );

    await scrollTabTo(
      tester,
      find.descendant(of: incident, matching: find.text('Acknowledge')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: incident, matching: find.text('Acknowledge')),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: incident, matching: find.text('Assign responder')),
      findsOneWidget,
    );

    await scrollTabTo(
      tester,
      find.descendant(of: incident, matching: find.text('Assign responder')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: incident, matching: find.text('Assign responder')),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: incident, matching: find.text('Start work')),
      findsOneWidget,
    );

    await scrollTabTo(
      tester,
      find.descendant(of: incident, matching: find.text('Start work')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: incident, matching: find.text('Start work')),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: incident, matching: find.text('Resolve with note')),
      findsOneWidget,
    );

    await scrollTabTo(
      tester,
      find.descendant(of: incident, matching: find.text('Resolve with note')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: incident, matching: find.text('Resolve with note')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('resolution-note-input')),
      'Cable replaced and load-tested by technician.',
    );
    await tester.tap(find.byKey(const ValueKey('confirm-resolution')));
    await tester.pumpAndSettle();
    await scrollTabTo(
      tester,
      find.text('Cable replaced and load-tested by technician.'),
    );
    expect(
      find.text('Cable replaced and load-tested by technician.'),
      findsOneWidget,
    );
    expect(
      find.descendant(of: incident, matching: find.text('Close case')),
      findsOneWidget,
    );

    await scrollTabTo(
      tester,
      find.descendant(of: incident, matching: find.text('Close case')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: incident, matching: find.text('Close case')),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: incident, matching: find.text('Reopen')),
      findsOneWidget,
    );

    await scrollTabTo(
      tester,
      find.descendant(of: incident, matching: find.text('Reopen')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: incident, matching: find.text('Reopen')),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: incident, matching: find.text('Reopened')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('manual incident report creates an auditable local case', (
    tester,
  ) async {
    setPhoneViewport(tester);
    await pumpActivityCenter(tester, tab: 2);

    await scrollTabTo(
      tester,
      find.byKey(const ValueKey('report-incident-open')),
    );
    await tester.tap(find.byKey(const ValueKey('report-incident-open')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('report-incident-description')),
      'Chest press cable is frayed and must not be used.',
    );
    await tester.enterText(
      find.byKey(const ValueKey('report-incident-location')),
      'Ground Floor · Strength Zone',
    );
    await tester.tap(find.byKey(const ValueKey('report-incident-save')));
    await tester.pumpAndSettle();

    await scrollTabTo(
      tester,
      find.text('Chest press cable is frayed and must not be used.'),
    );
    expect(find.text('Machine fault'), findsOneWidget);
    expect(
      find.text('Chest press cable is frayed and must not be used.'),
      findsOneWidget,
    );
    expect(find.textContaining('INC-DEMO-106'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'critical incident stays active after acknowledgement and clears on resolve',
    (tester) async {
      final store = GymActivityStore.instance;
      store.resetDemoState();

      final id = store.reportIncident(
        title: 'Medical / safety',
        description: 'Training-only test incident.',
        location: 'Cardio Zone',
        reporter: 'Demo Manager',
        category: ActivityCategory.safety,
        priority: ActivityPriority.critical,
        at: DateTime(2026, 11, 29, 12, 0),
      );

      expect(store.activePriorityIncident?.id, id);

      store.transitionIncident(
        incidentId: id,
        status: IncidentStatus.acknowledged,
        actor: 'Demo Manager',
        at: DateTime(2026, 11, 29, 12, 1),
      );
      expect(store.activePriorityIncident?.id, id);

      store.transitionIncident(
        incidentId: id,
        status: IncidentStatus.assigned,
        actor: 'Demo Manager',
        assignedTo: 'First responder',
        at: DateTime(2026, 11, 29, 12, 2),
      );
      store.transitionIncident(
        incidentId: id,
        status: IncidentStatus.inProgress,
        actor: 'First responder',
        at: DateTime(2026, 11, 29, 12, 3),
      );
      store.transitionIncident(
        incidentId: id,
        status: IncidentStatus.resolved,
        actor: 'First responder',
        resolutionNote: 'Training incident closed for test.',
        at: DateTime(2026, 11, 29, 12, 4),
      );

      expect(store.activePriorityIncident?.id, isNot(id));
      expect(
        store.incidents.firstWhere((item) => item.id == id).history,
        hasLength(5),
      );
    },
  );

  testWidgets(
    'admin controls keep Safety and System event categories locked on',
    (tester) async {
      setPhoneViewport(tester);
      await pumpActivityCenter(tester, tab: 3);

      final safety = find.byKey(const ValueKey('setting-category-safety'));
      final system = find.byKey(const ValueKey('setting-category-system'));
      await scrollTabTo(tester, safety);
      expect(safety, findsOneWidget);
      expect(tester.widget<SwitchListTile>(safety).onChanged, isNull);
      await scrollTabTo(tester, system);
      expect(tester.widget<SwitchListTile>(system).onChanged, isNull);

      final sponsored = find.byKey(const ValueKey('setting-sponsored-info'));
      await scrollTabTo(tester, sponsored);
      await tester.tap(sponsored);
      await tester.pumpAndSettle();
      expect(GymActivityStore.instance.sponsoredInfoEnabled, isFalse);
      expect(
        GymActivityStore.instance.isCategoryEnabled(ActivityCategory.safety),
        isTrue,
      );
      expect(
        GymActivityStore.instance.isCategoryEnabled(ActivityCategory.system),
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'member can start pause resume and end a workout without ending the visit',
    (tester) async {
      setPhoneViewport(tester);
      final store = GymActivityStore.instance;
      store.resetDemoState();
      const workoutMember = MemberSample(
        name: 'Test Member',
        memberId: 'TEST-900',
        age: '25 yrs',
        gender: 'Other',
        plan: 'Gold Plan',
        attendance: '80%',
        workout: '0 min',
        bodyWeight: '70 kg',
        paymentDue: '₹0',
        membershipDays: 10,
        membershipTotalDays: 30,
        daysRemaining: 20,
      );
      expect(
        store.startVisit(
          memberId: workoutMember.memberId,
          memberName: workoutMember.name,
          at: DateTime(2026, 11, 29, 6, 0),
        ),
        isTrue,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: MemberTheme.light,
          home: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(12),
              children: [WorkoutSessionControls(member: workoutMember)],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('start-workout-action')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('start-workout-action')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('pause-workout-action')),
        findsOneWidget,
      );
      expect(
        GymActivityStore.instance
            .activeWorkoutFor(workoutMember.memberId)
            ?.status,
        WorkoutSessionStatus.active,
      );

      await tester.tap(find.byKey(const ValueKey('pause-workout-action')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('resume-workout-action')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('resume-workout-action')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('pause-workout-action')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('end-workout-action')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('start-workout-action')),
        findsOneWidget,
      );
      expect(
        GymActivityStore.instance.currentVisitFor(workoutMember.memberId),
        isNotNull,
        reason: 'Ending a workout must not check the member out of the gym.',
      );
      expect(
        GymActivityStore.instance
            .memberVisitsFor(workoutMember.memberId)
            .last
            .sessions
            .last
            .status,
        WorkoutSessionStatus.completed,
      );
    },
  );

  test(
    'explicit checkout interrupts an active workout instead of completing it',
    () {
      final store = GymActivityStore.instance;
      store.resetDemoState();
      const member = MemberSample.demo;

      expect(
        store.startWorkout(
          memberId: member.memberId,
          memberName: member.name,
          at: DateTime(2026, 11, 29, 6, 25),
        ),
        isTrue,
      );
      expect(
        store.checkOutMember(
          memberId: member.memberId,
          memberName: member.name,
          source: 'Explicit checkout test',
          at: DateTime(2026, 11, 29, 6, 40),
        ),
        isTrue,
      );

      final visit = store.memberVisitsFor(member.memberId).last;
      expect(visit.exitConfirmed, isTrue);
      expect(visit.endedAt, DateTime(2026, 11, 29, 6, 40));
      expect(visit.sessions.last.status, WorkoutSessionStatus.interrupted);
      expect(visit.sessions.last.endedAt, DateTime(2026, 11, 29, 6, 40));
    },
  );

  testWidgets(
    'member journey checkout is an explicit action, not an inferred timeout',
    (tester) async {
      setPhoneViewport(tester);
      await pumpActivityCenter(tester);

      expect(
        GymActivityStore.instance.currentVisitFor(MemberSample.demo.memberId),
        isNotNull,
      );
      await scrollTabTo(
        tester,
        find.byKey(const ValueKey('member-checkout-action')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('member-checkout-action')));
      await tester.pumpAndSettle();

      expect(
        GymActivityStore.instance.currentVisitFor(MemberSample.demo.memberId),
        isNull,
      );
      expect(
        find.byKey(const ValueKey('member-checkin-action')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
