import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/data/activity_demo_data.dart';
import 'package:bad_gym_member_intelligence/data/dashboard_campaigns.dart';
import 'package:bad_gym_member_intelligence/data/dashboard_navigation.dart';
import 'package:bad_gym_member_intelligence/data/gym_activity_store.dart';
import 'package:bad_gym_member_intelligence/data/sample_member.dart';
import 'package:bad_gym_member_intelligence/main.dart';
import 'package:bad_gym_member_intelligence/screens/member_dashboard_screen.dart';
import 'package:bad_gym_member_intelligence/theme/member_theme.dart';
import 'package:bad_gym_member_intelligence/widgets/ad_motion.dart';
import 'package:bad_gym_member_intelligence/widgets/perspective_tilt.dart';

void setPhoneViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
}

void addViewportReset(WidgetTester tester) {
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> scrollActivityTabTo(WidgetTester tester, Finder target) async {
  await tester.pumpAndSettle();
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
  expect(activeList, isNotNull);
  for (var attempt = 0; attempt < 40; attempt++) {
    if (target.hitTestable().evaluate().isNotEmpty) return;
    await tester.drag(activeList!, const Offset(0, -220));
    await tester.pumpAndSettle();
  }
  expect(target.hitTestable(), findsOneWidget);
}

void main() {
  testWidgets(
    'Two-menu dashboard renders Spark Pass, KPI shells, Whey banner below KPIs, and Nutrition workspace without bottom bar',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      // Removed top chrome labels, rail stickers, and bottom navigation bar must never appear
      expect(find.text('MEMBER PASS'), findsNothing);
      expect(find.text('Healthy Nutrition in 10 Mins'), findsNothing);
      expect(find.text('Updates'), findsNothing);
      expect(find.byKey(const ValueKey('bottom-nav-bar')), findsNothing);
      expect(find.byKey(const ValueKey('rail-blinkit-slot')), findsNothing);
      expect(
        find.byKey(const ValueKey('rail-zomato-swiggy-slot')),
        findsNothing,
      );

      // Gold frame, compact bell badge, and top split strip
      expect(
        find.byKey(const ValueKey('gold-member-pass-frame')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('dashboard-notifications-button')),
        findsOneWidget,
      );
      expect(find.text('3'), findsOneWidget);

      expect(find.text('Check-in'), findsOneWidget);
      expect(find.text('Today, 6:50 AM'), findsOneWidget);
      expect(find.text('2 Days Streak'), findsOneWidget);
      expect(find.text('Freeze Plan Active'), findsOneWidget);
      expect(find.text('Stay Flexible & More'), findsOneWidget);
      expect(find.text('12 Dec – 18 Dec'), findsOneWidget);
      expect(find.text('5 Days Left'), findsOneWidget);

      // Owner-approved Gold/Active reference state
      expect(find.text('Ashwani Kumar Singh'), findsOneWidget);
      expect(find.text('IN-UP-VNS-22110-BG-000348'), findsOneWidget);
      expect(find.text('28 Yrs'), findsOneWidget);
      expect(find.text('Male'), findsOneWidget);
      expect(find.text('Gold Plan'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('MEMBER\nPASS'), findsOneWidget);

      // Payment shaker banner
      expect(find.text('Payment Due'), findsOneWidget);
      expect(find.text('₹500 Due'), findsWidgets);
      expect(find.text('8 Days Left'), findsWidgets);
      expect(find.text('Pay Now & Get'), findsOneWidget);
      expect(find.text('10% OFF'), findsOneWidget);
      expect(find.text('on Next Month'), findsOneWidget);

      // Dynamic membership progress
      expect(find.text('Membership 22 / 30 Days'), findsOneWidget);
      expect(find.text('73%'), findsOneWidget);

      // 4 KPI cards
      expect(find.text('ATTENDANCE'), findsOneWidget);
      expect(find.text('81%'), findsOneWidget);
      expect(find.text('▲ +6%'), findsOneWidget);
      expect(find.text('GNC Hydration'), findsWidgets);
      expect(find.text('Up to 20% OFF'), findsWidgets);

      expect(find.text('WORKOUT'), findsOneWidget);
      expect(find.text('58 min'), findsOneWidget);
      expect(find.text('▲ +12%'), findsOneWidget);
      expect(find.text('Creatine Boost'), findsWidgets);
      expect(find.text('Up to 30% OFF'), findsWidgets);

      expect(find.text('PAYMENT'), findsOneWidget);
      expect(find.text('Any UPI Payment'), findsWidgets);
      expect(find.text('Get 10% Cashback'), findsWidgets);

      expect(find.text('BODY'), findsOneWidget);
      expect(find.text('69.5 kg'), findsOneWidget);
      expect(find.text('▼ -0.8 kg'), findsOneWidget);
      expect(find.text('Manage Weight'), findsWidgets);
      expect(find.text('with Oziva'), findsWidgets);

      // Whey banner sits strictly between the horizontal KPI menu and the vertical rail workspace
      final kpiRect = tester.getRect(
        find.byKey(const ValueKey('metric-attendance')),
      );
      final wheyRect = tester.getRect(
        find.byKey(const ValueKey('whey-offer-preview')),
      );
      final railRect = tester.getRect(
        find.byKey(const ValueKey('navigation-rail')),
      );
      expect(wheyRect.top, greaterThanOrEqualTo(kpiRect.bottom - 1));
      expect(wheyRect.bottom, lessThanOrEqualTo(railRect.top + 1));

      expect(find.text('MUSCLEBLAZE®'), findsWidgets);
      expect(find.text('WHEY PROTEIN'), findsOneWidget);
      expect(find.text('20%'), findsOneWidget);
      expect(find.text('Shop Now'), findsOneWidget);

      // Clean 6-item Vertical Rail & default open Nutrition & Wellness workspace
      expect(find.byKey(const ValueKey('navigation-rail')), findsOneWidget);
      expect(find.text('Nutrition & Wellness'), findsOneWidget);
      expect(find.byKey(const ValueKey('gym-store-search')), findsOneWidget);
      expect(find.text('Shop by category'), findsOneWidget);
      expect(find.text('Current picks'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Programmatic MemberSample changes update text, pills and bar', (
    tester,
  ) async {
    setPhoneViewport(tester, const Size(360, 780));
    addViewportReset(tester);
    const customMember = MemberSample(
      name: 'Rohan Pratap Verma',
      memberId: 'BG-999-GOLD',
      age: '31 Yrs',
      gender: 'Male',
      plan: 'Gold Plan',
      status: 'Active',
      passTagTitle: 'GOLD\nPASS',
      attendance: '92%',
      attendanceTrend: '▲ +11%',
      workout: '64 min',
      workoutTrend: '▲ +15%',
      bodyWeight: '74.0 kg',
      bodyTrend: '▼ -2.1 kg',
      paymentDue: '₹0',
      membershipDays: 24,
      membershipTotalDays: 30,
      daysRemaining: 6,
      updatesCount: 9,
      activityLabel: 'Check-in',
      activityTime: 'Today, 6:15 AM',
      streakText: '10 Days Streak',
      freezeTitle: 'Active Streak',
      freezeSubtitle: 'Zero Breaks',
      freezeDateRange: '01 Dec – 31 Dec',
      freezeDaysLeft: 'On Track',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: MemberTheme.light,
        home: const MemberDashboardScreen(member: customMember),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rohan Pratap Verma'), findsOneWidget);
    expect(find.text('Gold Plan'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Check-in'), findsOneWidget);
    expect(find.text('Membership 24 / 30 Days'), findsOneWidget);
    expect(find.text('80%'), findsOneWidget);
    expect(find.text('Paid'), findsWidgets);
    expect(find.text('9'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profile modal live editor dynamically mutates the dashboard', (
    tester,
  ) async {
    setPhoneViewport(tester, const Size(360, 780));
    addViewportReset(tester);
    await tester.pumpWidget(const BadGymApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('member-profile-button')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('member-profile-preview')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('profile-plan-Gold Plan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('profile-active-switch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('profile-checkin-switch')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Close profile'));
    await tester.pumpAndSettle();

    expect(find.text('Gold Plan'), findsOneWidget);
    expect(find.text('Inactive'), findsOneWidget);
    expect(find.text('Check-out'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'All 4 KPI menus, 6 rail sections, and Gate QR pass toggle work cleanly',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);
      GymActivityStore.instance.resetDemoState();
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('navigation-rail')), findsOneWidget);
      expect(find.text('Nutrition & Wellness'), findsOneWidget);

      // Switch through all 4 KPI modules and their 6 contextual vertical rail tabs
      for (final module in DashboardNavigation.modules) {
        await tester.tap(find.byKey(ValueKey('metric-${module.name}')));
        await tester.pumpAndSettle();
        final items = DashboardNavigation.itemsFor(module);
        for (var i = 0; i < items.length; i++) {
          await tester.tap(
            find.byKey(ValueKey(DashboardNavigation.keyFor(module, i))),
          );
          await tester.pumpAndSettle();
          expect(find.text(items[i].title), findsOneWidget);
        }
      }

      // Tap hanging pass tag -> Gate QR & Check-in/Check-out toggle
      await tester.tap(find.byKey(const ValueKey('hanging-pass-tag')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('member-pass-sheet')), findsOneWidget);
      final gateBtn = find.byKey(const ValueKey('scan-toggle-visit-btn'));
      expect(gateBtn, findsOneWidget);
      expect(find.text('IN GYM'), findsOneWidget);
      await tester.ensureVisible(gateBtn);
      await tester.pumpAndSettle();
      await tester.tap(gateBtn);
      await tester.pumpAndSettle();
      expect(find.text('READY'), findsOneWidget);
      await tester.tap(gateBtn);
      await tester.pumpAndSettle();
      expect(find.text('IN GYM'), findsOneWidget);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Dashboard fits all mobile viewports without overflow', (
    tester,
  ) async {
    for (final size in <Size>[
      const Size(320, 560),
      const Size(320, 640),
      const Size(360, 640),
      const Size(360, 780),
      const Size(390, 844),
      const Size(393, 873),
      const Size(800, 600),
    ]) {
      setPhoneViewport(tester, size);
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('dashboard-top')), findsOneWidget);
      expect(find.byKey(const ValueKey('bottom-nav-bar')), findsNothing);
      final kpiSize = tester.getSize(
        find.byKey(const ValueKey('metric-attendance')),
      );
      expect(
        kpiSize.height / kpiSize.width,
        lessThanOrEqualTo(2.2),
        reason:
            'KPI card should stay balanced without vertical stretch at $size',
      );
      final err = tester.takeException();
      expect(err, isNull, reason: 'Overflow or layout error at $size: $err');
    }
    addViewportReset(tester);
  });

  testWidgets('Interactive sheets and bottom promo carousel respond', (
    tester,
  ) async {
    setPhoneViewport(tester, const Size(360, 780));
    addViewportReset(tester);
    await tester.pumpWidget(const BadGymApp());
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('dashboard-notifications-button')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('notifications-preview-sheet')),
      findsOneWidget,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('intelligence-context-card')));
    await tester.pumpAndSettle();
    expect(find.text('Freeze request preview'), findsOneWidget);
    await tester.tap(find.text('Close preview'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('hanging-pass-tag')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('member-pass-sheet')), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('whey-offer-preview')));
    await tester.pumpAndSettle();
    expect(find.text('Sponsored offer preview'), findsOneWidget);
    await tester.tap(find.text('Close preview'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Intelligence event opens Activity Center timelines', (
    tester,
  ) async {
    setPhoneViewport(tester, const Size(360, 780));
    addViewportReset(tester);
    GymActivityStore.instance.resetDemoState();
    await tester.pumpWidget(const BadGymApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('intelligence-event-card')));
    await tester.pumpAndSettle();
    expect(find.text('Activity Center'), findsOneWidget);
    await tester.tap(find.text('Member Journey'));
    await tester.pumpAndSettle();
    await scrollActivityTabTo(tester, find.text('Exit time is unknown'));
    expect(find.text('Exit time is unknown'), findsOneWidget);

    await tester.tap(find.text('Gym Timeline'));
    await tester.pumpAndSettle();
    await scrollActivityTabTo(tester, find.text('By Ankit Sharma'));
    expect(find.text('By Ankit Sharma'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Perspective surface and reduced motion honor accessibility settings',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);

      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: BadGymApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('dashboard-top')), findsOneWidget);
      expect(tester.takeException(), isNull);

      final transform = find.byKey(
        const ValueKey('perspective-tilt-transform'),
      );
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: false),
          child: MaterialApp(
            theme: MemberTheme.light,
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 220,
                  height: 120,
                  child: PerspectiveTilt(
                    child: Container(
                      color: MemberTheme.mint,
                      alignment: Alignment.center,
                      child: const Text('3D'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: tester.getCenter(transform));
      await mouse.moveTo(tester.getTopLeft(transform) + const Offset(200, 60));
      await tester.pump();
      expect(
        tester.widget<Transform>(transform).transform.entry(3, 2),
        closeTo(0.0014, 0.000005),
      );
      await mouse.removePointer();

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: MemberTheme.light,
            home: const Scaffold(
              body: Center(
                child: ArtworkEntrance(child: Icon(Icons.fitness_center)),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.fitness_center), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test('Plan palettes adapt across Silver, Gold, Spark and Diamond tiers', () {
    final silver = MemberPlanPalette.forPlan('Silver Plan');
    final gold = MemberPlanPalette.forPlan('Gold Plan');
    final spark = MemberPlanPalette.forPlan('Spark Plan');
    final diamond = MemberPlanPalette.forPlan('Diamond Plan');
    expect(silver.planName, 'Silver');
    expect(gold.planName, 'Gold');
    expect(spark.planName, 'Spark');
    expect(diamond.planName, 'Diamond');
    expect(silver.planBadgeGradient, isNot(gold.planBadgeGradient));
    expect(DashboardCampaigns.hasUniqueCampaignIds, isTrue);
    expect(DashboardCampaigns.hasUniqueAdvertisers, isTrue);
    expect(DashboardCampaigns.hasUniquePlacementIds, isTrue);
    expect(ActivityDemoData.memberId, MemberSample.demo.memberId);
  });
}
