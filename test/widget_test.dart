import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/data/dashboard_navigation.dart';
import 'package:bad_gym_member_intelligence/data/dashboard_campaigns.dart';
import 'package:bad_gym_member_intelligence/data/activity_demo_data.dart';
import 'package:bad_gym_member_intelligence/data/sample_member.dart';
import 'package:bad_gym_member_intelligence/data/gym_activity_store.dart';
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
    'Frosted Ice-Pearl reference structure and partner banners render',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      final membershipProgress = find.byKey(
        const ValueKey('membership-progress'),
      );
      expect(membershipProgress, findsOneWidget);
      expect(tester.getSize(membershipProgress).width, greaterThan(330));
      expect(find.text('Membership 22 / 30 Days'), findsOneWidget);
      expect(find.byKey(const ValueKey('brand-header')), findsNothing);
      expect(
        find.byKey(const ValueKey('intelligence-event-card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('intelligence-context-card')),
        findsOneWidget,
      );
      expect(find.text('Member Intelligence'), findsOneWidget);
      expect(find.text('Check-out'), findsOneWidget);
      expect(find.text('Freeze Plan Active'), findsOneWidget);
      expect(find.text('5 Days Left'), findsOneWidget);
      expect(find.text('Ashwani Kumar Singh'), findsOneWidget);
      expect(find.text('IN-UP-VNS-22110-BG-000348'), findsOneWidget);
      expect(find.text('Gold Plan'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Payment Due'), findsOneWidget);
      expect(find.text('MUSCLEBLAZE®'), findsOneWidget);
      expect(find.text('Creatine Pro'), findsOneWidget);
      expect(find.text('Attendance Analytics'), findsOneWidget);
      expect(find.text('October attendance'), findsOneWidget);
      expect(find.text('Present'), findsOneWidget);
      expect(find.text('Absent'), findsOneWidget);
      expect(find.text('Holiday'), findsOneWidget);
      expect(find.text('Late'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'owner reference viewport 360x640 keeps the member dashboard visible',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 640));
      addViewportReset(tester);
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('intelligence-event-card')),
        findsOneWidget,
      );
      expect(find.text('Ashwani Kumar Singh'), findsOneWidget);
      expect(find.byKey(const ValueKey('metric-attendance')), findsOneWidget);
      expect(find.byKey(const ValueKey('attendance-panel')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'all plans share the Frosted Ice-Pearl shell and retain tier badges',
    () {
      final gold = MemberPlanPalette.forPlan('Gold Plan');
      final spark = MemberPlanPalette.forPlan('Spark Plan');
      final silver = MemberPlanPalette.forPlan('Silver Plan');
      final diamond = MemberPlanPalette.forPlan('Diamond Plan');
      expect(gold.frameGradient, spark.frameGradient);
      expect(gold.frameGradient, silver.frameGradient);
      expect(gold.frameGradient, diamond.frameGradient);
      expect(gold.canvasGradient, spark.canvasGradient);
      expect(gold.railGradient, diamond.railGradient);
      expect(gold.frameGradient.first, const Color(0xFFC5F4E6));
      expect(gold.canvasGradient.last, const Color(0xFFDCF6EC));
      expect(gold.railSelected, const Color(0xFFFFFFFF));
      expect(gold.accent, const Color(0xFF0A6632));
      expect(gold.planBadgeGradient, isNot(spark.planBadgeGradient));
      expect(gold.planBadgeGradient, isNot(silver.planBadgeGradient));
      expect(gold.planBadgeGradient, isNot(diamond.planBadgeGradient));
      expect(gold.planName, 'Gold');
      expect(spark.planName, 'Spark');
      expect(silver.planName, 'Silver');
      expect(diamond.planName, 'Diamond');
    },
  );

  test('each module has six destinations in the screenshot rail contract', () {
    for (final module in DashboardNavigation.modules) {
      final items = DashboardNavigation.itemsFor(module);
      expect(items, hasLength(6));
      expect(items.first.label, switch (module) {
        DashboardModule.attendance => 'Attend',
        DashboardModule.workout => 'Workout',
        DashboardModule.payment => 'Payment',
        DashboardModule.body => 'Body',
      });
      expect(
        items.last.label,
        module == DashboardModule.payment ? 'Rewards' : 'Goals',
      );
    }
    expect(
      DashboardNavigation.itemsFor(DashboardModule.attendance)
          .map((item) => item.id),
      ['attend', 'insights', 'calendar', 'history', 'trend', 'goals'],
    );
    expect(
      DashboardNavigation.itemsFor(DashboardModule.payment)
          .map((item) => item.id),
      ['overview', 'insights', 'invoices', 'history', 'methods', 'rewards'],
    );
  });

  testWidgets('reference-height layout uses full KPI and 54dp rail budgets', (
    tester,
  ) async {
    setPhoneViewport(tester, const Size(360, 780));
    addViewportReset(tester);
    await tester.pumpWidget(const BadGymApp());
    await tester.pumpAndSettle();

    final attendanceTile = find.byKey(const ValueKey('metric-attendance'));
    final rail = find.byKey(const ValueKey('navigation-rail'));
    expect(tester.getSize(attendanceTile).height, greaterThanOrEqualTo(125));
    expect(tester.getSize(rail).width, 54);
    expect(
      find.byKey(const ValueKey('intelligence-event-card')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('intelligence-context-card')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('freeze-snowflake-artwork')),
      findsNothing,
    );
    final muscleBlazeArt = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName.endsWith(
            'muscleblaze_creatine_tub_cutout.png',
          ),
    );
    expect(muscleBlazeArt, findsOneWidget);
    expect(find.text('DEMO OFFER'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('top stack grows progressively across short phone heights', (
    tester,
  ) async {
    addViewportReset(tester);

    setPhoneViewport(tester, const Size(360, 680));
    await tester.pumpWidget(const BadGymApp());
    await tester.pumpAndSettle();
    final at680 = tester
        .getSize(find.byKey(const ValueKey('metric-attendance')))
        .height;

    setPhoneViewport(tester, const Size(360, 700));
    await tester.pumpWidget(const BadGymApp());
    await tester.pumpAndSettle();
    final at700 = tester
        .getSize(find.byKey(const ValueKey('metric-attendance')))
        .height;

    setPhoneViewport(tester, const Size(360, 720));
    await tester.pumpWidget(const BadGymApp());
    await tester.pumpAndSettle();
    final at720 = tester
        .getSize(find.byKey(const ValueKey('metric-attendance')))
        .height;

    expect(at700, greaterThan(at680));
    expect(at720, greaterThan(at700));
    expect(at720, lessThan(180));
    expect(tester.takeException(), isNull);
  });

  test(
    'campaign preview surfaces use the Frosted Ice-Pearl campaign palette',
    () {
      expect(DashboardCampaigns.wheyTop.cta, 'UP TO 30% OFF');
      expect(DashboardCampaigns.wheyTop.surface, const Color(0xFF143C66));
      expect(ActivityDemoData.checkInFirst.contextTitle, 'ENTRY SOURCE');
      expect(ActivityDemoData.checkInSecond.contextTitle, 'ENTRY SOURCE');
      expect(
        DashboardCampaigns.creatineWorkout.surface,
        const Color(0xFF560AC4),
      );
      expect(
        DashboardCampaigns.creatineWorkout.accent,
        const Color(0xFF390488),
      );
      expect(DashboardCampaigns.creatineWorkout.accentText, Colors.white);
      expect(
        DashboardCampaigns.berryCampaign.asset,
        contains('amazon_parcel_box_cutout.png'),
      );
      expect(
        DashboardCampaigns.iceCreamTreat.asset,
        contains('berry_frozen_treat_cutout.png'),
      );
      expect(
        DashboardCampaigns.legendMembership.asset,
        contains('legend_membership_campaign.png'),
      );
      expect(
        DashboardCampaigns.wheyTop.asset,
        contains('muscleblaze_creatine_tub_cutout.png'),
      );
    },
  );

  testWidgets(
    'Spark member receives the shared Pink Pearl shell and Spark badge',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);
      const sparkMember = MemberSample(
        name: 'Spark Member',
        memberId: 'BG216',
        age: '24 yrs',
        gender: 'Male',
        plan: 'Spark Plan',
        attendance: '88%',
        workout: '42 min',
        bodyWeight: '67 kg',
        paymentDue: '₹0',
        membershipDays: 12,
        membershipTotalDays: 90,
        daysRemaining: 78,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: MemberTheme.light,
          home: const MemberDashboardScreen(member: sparkMember),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        MemberPlanPalette.forPlan('Spark Plan').frameGradient.first,
      );
      expect(find.text('Spark Member'), findsOneWidget);
      expect(find.text('PAYMENT STATUS'), findsOneWidget);
      expect(find.text('Paid'), findsWidgets);
      expect(find.text('PAYMENT DUE'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('all KPI cards switch modules and contextual rail', (
    tester,
  ) async {
    setPhoneViewport(tester, const Size(360, 780));
    addViewportReset(tester);
    await tester.pumpWidget(const BadGymApp());
    await tester.pumpAndSettle();

    for (final module in DashboardNavigation.modules) {
      await tester.tap(find.byKey(ValueKey('metric-${module.name}')));
      await tester.pumpAndSettle();
      final destinations = DashboardNavigation.itemsFor(module);
      for (var i = 0; i < destinations.length; i++) {
        expect(
          find.byKey(ValueKey(DashboardNavigation.keyFor(module, i))),
          findsOneWidget,
        );
      }
      final layoutException = tester.takeException();
      if (layoutException != null) {
        debugPrint('BAD_GYM_LAYOUT_EXCEPTION: ${layoutException.toString()}');
        void inspectFlex(RenderObject node) {
          if (node is RenderFlex) {
            final vertical = node.direction == Axis.vertical;
            node.visitChildren((child) {
              final data = child.parentData;
              if (child is RenderBox && data is FlexParentData) {
                final end = vertical
                    ? data.offset.dy + child.size.height
                    : data.offset.dx + child.size.width;
                final extent = vertical ? node.size.height : node.size.width;
                if (end > extent + 0.1) {
                  debugPrint(
                    'FLEX_CHILD_OUTSIDE parent=${node.toStringShort()} '
                    'direction=${node.direction} size=${node.size} '
                    'child=${child.toStringShort()} offset=${data.offset} '
                    'childSize=${child.size} end=$end',
                  );
                }
              }
            });
          }
          node.visitChildren(inspectFlex);
        }
        inspectFlex(tester.renderObject(find.byKey(
          const ValueKey('dashboard-shell'),
        )));
      }
      expect(
        layoutException,
        isNull,
        reason: 'KPI selection overflow for ${module.name}',
      );
    }
  });

  testWidgets('every contextual destination opens its own detail panel', (
    tester,
  ) async {
    setPhoneViewport(tester, const Size(360, 780));
    addViewportReset(tester);
    await tester.pumpWidget(const BadGymApp());
    await tester.pumpAndSettle();

    for (final module in DashboardNavigation.modules) {
      await tester.tap(find.byKey(ValueKey('metric-${module.name}')));
      await tester.pumpAndSettle();
      final items = DashboardNavigation.itemsFor(module);
      for (var i = 0; i < items.length; i++) {
        await tester.tap(
          find.byKey(ValueKey(DashboardNavigation.keyFor(module, i))),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(items[i].title),
          findsOneWidget,
          reason: '${module.name} / ${items[i].id}',
        );
        final expectedContent = switch (module) {
          DashboardModule.attendance => const [
            'Attendance Analytics',
            'WEEKLY ACTIVITY',
            'October 2026',
            'Gym check-in',
            'Attendance trend is not connected',
            'Monthly attendance',
          ],
          DashboardModule.workout => const [
            'Workout average',
            'Workout insights not connected',
            'Latest workout summary',
            'WORKOUT MINUTES • LAST 7 DAYS',
            'Recovery products',
            'Workout consistency',
          ],
          DashboardModule.payment => const [
            'Payment due',
            'Payment insights not connected',
            'Membership balance',
            'Outstanding membership amount',
            'Payment method preview',
            'Member rewards',
          ],
          DashboardModule.body => const [
            'Current weight',
            'Body insights not connected',
            'Latest recorded weight',
            'Body weight',
            'Current picks',
            'Set a body goal',
          ],
        };
        expect(
          find.text(expectedContent[i]),
          findsOneWidget,
          reason: 'Expected panel body for ${module.name} / ${items[i].id}',
        );
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('attendance home partner banners open honest preview sheets', (
    tester,
  ) async {
    setPhoneViewport(tester, const Size(360, 780));
    addViewportReset(tester);
    await tester.pumpWidget(const BadGymApp());
    await tester.pumpAndSettle();

    final amazonBanner = find.byKey(
      const ValueKey('campaign-banner-amazon-fitness-50'),
    );
    expect(amazonBanner, findsOneWidget);
    await tester.tap(amazonBanner);
    await tester.pumpAndSettle();
    expect(find.text('Sponsored offer preview'), findsOneWidget);
    await tester.tap(find.text('Close preview'));
    await tester.pumpAndSettle();

    final zomatoBanner = find.byKey(
      const ValueKey('campaign-banner-zomato-healthy-meals-40'),
    );
    expect(zomatoBanner, findsOneWidget);
    await tester.tap(zomatoBanner);
    await tester.pumpAndSettle();
    expect(find.text('Sponsored offer preview'), findsOneWidget);
    await tester.tap(find.text('Close preview'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'gym store discovery and member rewards previews are interactive',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('metric-body')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('navigation-body-nutrition')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('gym-store-featured-campaign')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('gym-store-product-carousel')),
        findsOneWidget,
      );
      expect(find.text('Shop by category'), findsOneWidget);
      expect(find.text('Current picks'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('gym-store-search')),
        'no-such-product',
      );
      await tester.pumpAndSettle();
      expect(find.text('No matching partner offers'), findsOneWidget);
      expect(find.text('No matching Demo products'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('gym-store-clear-search')));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('gym-store-category-creatine')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('gym-store-product-creatine-workout-15')),
        findsOneWidget,
      );
      expect(
        find.byKey(
          ValueKey('gym-store-product-${DashboardCampaigns.wheyTop.id}'),
        ),
        findsNothing,
      );

      await tester.tap(
        find.byKey(const ValueKey('gym-store-product-creatine-workout-15')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sponsored offer preview'), findsOneWidget);
      await tester.tap(find.text('Close preview'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('metric-payment')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('navigation-payment-rewards')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Member rewards'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('member-rewards-preview')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('member-rewards-banner')));
      await tester.pumpAndSettle();
      expect(find.text('Member rewards preview'), findsOneWidget);
      await tester.tap(find.text('Close preview'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('member-rewards-preview')));
      await tester.pumpAndSettle();
      expect(find.text('Member rewards preview'), findsOneWidget);
      expect(find.textContaining('Rewards are not connected'), findsOneWidget);
      await tester.tap(find.text('Close preview'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Freeze and whey campaign actions open honest preview sheets', (
    tester,
  ) async {
    setPhoneViewport(tester, const Size(360, 780));
    addViewportReset(tester);
    await tester.pumpWidget(const BadGymApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('intelligence-context-card')));
    await tester.pumpAndSettle();
    expect(find.text('Freeze request preview'), findsOneWidget);
    expect(
      find.text(
        'Demo preview only. No freeze request has been submitted and no membership dates have changed.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Close preview'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('member-profile-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('member-freeze-preview')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('member-freeze-preview')));
    await tester.pumpAndSettle();
    expect(find.text('Freeze request preview'), findsOneWidget);
    expect(
      find.text(
        'Demo preview only. No freeze request has been submitted and no membership dates have changed.',
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('freeze-snowflake-artwork')),
      findsOneWidget,
    );
    await tester.tap(find.text('Close preview'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('whey-offer-preview')));
    await tester.pumpAndSettle();
    expect(find.text('Sponsored offer preview'), findsOneWidget);
    expect(find.text('UP TO 30% OFF'), findsWidgets);
    expect(
      find.textContaining(
        'QR code, member ID, price or offer embedded in supplied artwork',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Close preview'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('product artwork responds to hover and reduced motion', (
    tester,
  ) async {
    setPhoneViewport(tester, const Size(360, 780));
    addViewportReset(tester);
    await tester.pumpWidget(const BadGymApp());
    await tester.pumpAndSettle();

    final artwork = find.byKey(const ValueKey('artwork-Attendance'));
    expect(artwork, findsOneWidget);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: tester.getCenter(artwork));
    await mouse.moveTo(tester.getCenter(artwork));
    await tester.pump(const Duration(milliseconds: 180));
    await mouse.removePointer();
    expect(tester.takeException(), isNull);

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
  });

  testWidgets('rail and KPI surfaces respect reduced-motion preference', (
    tester,
  ) async {
    setPhoneViewport(tester, const Size(360, 700));
    addViewportReset(tester);
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: BadGymApp(),
      ),
    );
    await tester.pumpAndSettle();

    final attendanceTile = find.byKey(const ValueKey('metric-attendance'));
    final attendanceMotion = find
        .descendant(
          of: attendanceTile,
          matching: find.byType(AnimatedContainer),
        )
        .first;
    expect(
      tester.widget<AnimatedContainer>(attendanceMotion).duration,
      Duration.zero,
    );
    expect(
      find.descendant(of: attendanceTile, matching: find.text('Open')),
      findsNothing,
    );

    final navigationRail = find.byKey(const ValueKey('navigation-rail'));
    final railMotion = find
        .descendant(
          of: navigationRail,
          matching: find.byType(AnimatedContainer),
        )
        .first;
    expect(
      tester.widget<AnimatedContainer>(railMotion).duration,
      Duration.zero,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('rail layout remains inside compact and primary viewports', (
    tester,
  ) async {
    for (final size in <Size>[
      const Size(320, 560),
      const Size(320, 640),
      const Size(360, 600),
      const Size(360, 700),
      const Size(390, 720),
      const Size(800, 600),
    ]) {
      setPhoneViewport(tester, size);
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('navigation-rail')), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const ValueKey('navigation-rail'))).height,
        greaterThan(0),
      );
      final layoutException = tester.takeException();
      if (layoutException != null) {
        debugPrint('Layout exception at $size: $layoutException');
        debugDumpRenderTree();
      }
      expect(layoutException, isNull, reason: 'Viewport $size');
    }
    addViewportReset(tester);
  });

  testWidgets('intelligence event opens member and gym activity timelines', (
    tester,
  ) async {
    setPhoneViewport(tester, const Size(360, 700));
    addViewportReset(tester);
    GymActivityStore.instance.resetDemoState();
    await tester.pumpWidget(const BadGymApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('intelligence-event-card')));
    await tester.pumpAndSettle();
    expect(find.text('Activity Center'), findsOneWidget);
    await tester.tap(find.text('Member Journey'));
    await tester.pumpAndSettle();
    await scrollActivityTabTo(tester, find.text('Visit history'));
    expect(find.text('Visit history'), findsOneWidget);
    await scrollActivityTabTo(tester, find.text('Exit time is unknown'));
    expect(find.text('Exit time is unknown'), findsOneWidget);

    await tester.tap(find.text('Gym Timeline'));
    await tester.pumpAndSettle();
    expect(find.text('Gym-wide activity · 29 Nov 2026'), findsOneWidget);
    await scrollActivityTabTo(tester, find.text('By Ankit Sharma'));
    expect(find.text('By Ankit Sharma'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('intelligence-event-card')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'payment charts and legends stay within compact phone viewports',
    (tester) async {
      for (final size in <Size>[
        const Size(320, 560),
        const Size(360, 600),
        const Size(360, 700),
      ]) {
        setPhoneViewport(tester, size);
        await tester.pumpWidget(const BadGymApp());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('metric-payment-menu')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('navigation-payment-overview')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Payment Overview'), findsOneWidget);
        final sbiCreative = find.byKey(
          const ValueKey('campaign-feature-sbi_card_glow_cutout.png'),
        );
        expect(sbiCreative, findsOneWidget);
        expect(
          tester.getSize(sbiCreative).height,
          lessThan(72),
          reason: 'SBI campaign creative must stay compact at $size',
        );
        expect(find.byKey(const ValueKey('payment-status-card')), findsNothing);
        final paymentException = tester.takeException();
        if (paymentException != null) {
          debugPrint(
            'Payment overview render exception at $size: $paymentException',
          );
          debugDumpRenderTree();
        }
        expect(paymentException, isNull, reason: 'Payment overview at $size');

        await tester.tap(
          find.byKey(const ValueKey('navigation-payment-insights')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Payment Insights'), findsOneWidget);
        expect(find.text('On time'), findsOneWidget);
        expect(find.text('Early'), findsOneWidget);
        expect(find.text('Late'), findsOneWidget);
        expect(
          tester.takeException(),
          isNull,
          reason: 'Payment insights at $size',
        );
      }
      addViewportReset(tester);
    },
  );

  testWidgets('calendar month controls and analytics range filters respond', (
    tester,
  ) async {
    setPhoneViewport(tester, const Size(360, 780));
    addViewportReset(tester);
    await tester.pumpWidget(const BadGymApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('metric-attendance-menu')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('navigation-attendance-calendar')),
    );
    await tester.pumpAndSettle();
    expect(find.text('October 2026'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('calendar-next')));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('calendar-prev')));
    await tester.pumpAndSettle();
    expect(find.text('October 2026'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('metric-workout-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('navigation-workout-trend')));
    await tester.pumpAndSettle();
    final sevenDayFilter = find.byKey(const ValueKey('7D'));
    expect(sevenDayFilter, findsOneWidget);
    await tester.tap(sevenDayFilter);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(sevenDayFilter).selected, isTrue);
    final annualFilter = find.byKey(const ValueKey('12M'));
    await tester.tap(annualFilter);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(annualFilter).selected, isTrue);
    expect(tester.takeException(), isNull);
  });

  test('PulseVault campaign filenames describe their artwork', () {
    expect(
      DashboardCampaigns.wheyTop.asset,
      endsWith('muscleblaze_creatine_tub_cutout.png'),
    );
    expect(
      DashboardCampaigns.bottomGroceryPreview.asset,
      endsWith('brown_eggs_carton_cutout.png'),
    );
    expect(
      DashboardCampaigns.berryCampaign.asset,
      endsWith('amazon_parcel_box_cutout.png'),
    );
    expect(
      DashboardCampaigns.wheyRecovery.asset,
      endsWith('zomato_healthy_meal_bowl_cutout.png'),
    );
    expect(
      DashboardCampaigns.iceCreamTreat.asset,
      endsWith('berry_frozen_treat_cutout.png'),
    );
    expect(
      DashboardCampaigns.legendMembership.asset,
      endsWith('legend_membership_campaign.png'),
    );
    expect(
      DashboardCampaigns.fatLossBody.asset,
      endsWith('body_back_pose_cutout.png'),
    );
    expect(
      DashboardCampaigns.fatLossBody.thumbAsset,
      endsWith('oziva_fat_loss_tub_cutout.png'),
    );
  });

  test('campaign preview inventory uses distinct ids and advertisers', () {
    expect(DashboardCampaigns.placements, hasLength(19));
    expect(DashboardCampaigns.hasUniqueCampaignIds, isTrue);
    expect(DashboardCampaigns.hasUniqueAdvertisers, isTrue);
    expect(DashboardCampaigns.hasUniquePlacementIds, isTrue);
  });

  testWidgets(
    'KPI sponsor label selects its module and opens the matching main-page creative',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      final workoutFooter = find.byKey(
        const ValueKey('campaign-footer-creatine-workout-15'),
      );
      expect(workoutFooter, findsOneWidget);
      expect(find.text('AD'), findsNothing);
      await tester.tap(workoutFooter);
      await tester.pumpAndSettle();
      expect(find.text('Workout Overview'), findsOneWidget);
      expect(
        find.byKey(
          const ValueKey('campaign-feature-creatine_black_tub_cutout.png'),
        ),
        findsOneWidget,
      );
      expect(find.text('PRODUCT PREVIEW · DEMO'), findsOneWidget);
      expect(find.text('Sponsored offer preview'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('metric-payment-menu')));
      await tester.pumpAndSettle();
      expect(find.text('Payment Overview'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('campaign-feature-sbi_card_glow_cutout.png')),
        findsOneWidget,
      );
      expect(find.text('PAYMENT PREVIEW · DEMO'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'compact sponsor strip has no separate ad action and routes to its KPI',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 700));
      addViewportReset(tester);
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      final footer = find.byKey(
        const ValueKey('campaign-footer-protinex-attendance-10'),
      );
      expect(footer, findsOneWidget);
      expect(tester.getSize(footer).height, 20);
      expect(find.text('Whey 15% OFF'), findsOneWidget);
      expect(find.text('AD'), findsNothing);
      expect(
        tester
            .widgetList<InkWell>(find.byType(InkWell))
            .any(
              (ink) =>
                  ink.key ==
                  const ValueKey('campaign-footer-protinex-attendance-10'),
            ),
        isFalse,
      );

      await tester.tap(footer);
      await tester.pumpAndSettle();
      expect(find.text('Attendance Analytics'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('campaign-banner-amazon-fitness-50')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('campaign-banner-zomato-healthy-meals-40')),
        findsOneWidget,
      );
      expect(find.text('Sponsored offer preview'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'module detail pages do not repeat the attendance ad placements',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('metric-body-menu')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('member-detail-body-0')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('campaign-banner-blinkit-attendance-30')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('campaign-banner-legend-membership-preview')),
        findsNothing,
      );
      final bodyCreative = find.byKey(
        const ValueKey('campaign-feature-oziva_fat_loss_tub_cutout.png'),
      );
      expect(bodyCreative, findsOneWidget);
      expect(tester.getSize(bodyCreative).height, greaterThan(70));
      expect(find.text('Not recorded'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('KPI menu advances after a three-second progress sweep', (
    tester,
  ) async {
    setPhoneViewport(tester, const Size(360, 780));
    addViewportReset(tester);
    await tester.pumpWidget(const BadGymApp(autoRotateModules: true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2700));
    final progress = tester.widget<LinearProgressIndicator>(
      find.byKey(const ValueKey('module-cycle-progress')),
    );
    expect(progress.value, greaterThan(0.8));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Workout Overview'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'details toggle hides the workspace but preserves summary card geometry',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      final shell = find.byKey(const ValueKey('dashboard-shell'));
      final top = find.byKey(const ValueKey('dashboard-top'));
      final header = find.byKey(const ValueKey('top-chrome'));
      final profile = find.byKey(const ValueKey('member-profile-button'));
      final offers = find.byKey(const ValueKey('payment-creatine-row'));
      final attendanceTile = find.byKey(const ValueKey('metric-attendance'));
      final membership = find.byKey(const ValueKey('membership-progress'));
      expect(shell, findsOneWidget);
      expect(top, findsOneWidget);
      expect(header, findsOneWidget);
      expect(profile, findsOneWidget);
      expect(offers, findsOneWidget);
      expect(find.byKey(const ValueKey('navigation-rail')), findsOneWidget);
      expect(find.text('Attendance Analytics'), findsOneWidget);
      expect(find.text('ATTENDANCE'), findsOneWidget);
      expect(find.text('IN-UP-VNS-22110-BG-000348'), findsOneWidget);
      expect(find.text('28 Yrs'), findsOneWidget);
      expect(find.text('Male'), findsOneWidget);

      final expandedHeight = tester.getSize(shell).height;
      final summarySize = tester.getSize(top);
      final headerSize = tester.getSize(header);
      final profileSize = tester.getSize(profile);
      final offersSize = tester.getSize(offers);
      final attendanceSize = tester.getSize(attendanceTile);
      final membershipSize = tester.getSize(membership);

      // At the owner-reference viewport, use the larger collapsed-summary
      // proportions rather than the previous compressed 64/58/42/28/76dp set.
      expect(summarySize.height, greaterThan(460));
      expect(headerSize.height, greaterThanOrEqualTo(90));
      expect(profileSize.height, greaterThanOrEqualTo(88));
      expect(offersSize.height, greaterThanOrEqualTo(70));
      expect(attendanceSize.height, greaterThanOrEqualTo(160));

      await tester.tap(find.byKey(const ValueKey('details-toggle')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('navigation-rail')), findsNothing);
      expect(find.byKey(const ValueKey('quick-summary-view')), findsNothing);
      expect(find.text('Quick view'), findsNothing);
      expect(find.text('Attendance Analytics'), findsNothing);
      expect(find.byKey(const ValueKey('details-toggle')), findsOneWidget);
      expect(find.text('ATTENDANCE'), findsOneWidget);

      final collapsedHeight = tester.getSize(shell).height;
      expect(collapsedHeight, lessThan(expandedHeight - 160));
      expect(collapsedHeight, lessThan(550));
      expect(tester.getSize(top), summarySize);
      expect(tester.getSize(header), headerSize);
      expect(tester.getSize(profile), profileSize);
      expect(tester.getSize(offers), offersSize);
      expect(tester.getSize(attendanceTile), attendanceSize);
      expect(tester.getSize(membership), membershipSize);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('details-toggle')));
      await tester.pumpAndSettle();
      expect(tester.getSize(shell).height, greaterThan(collapsedHeight + 160));
      expect(tester.getSize(top), summarySize);
      expect(tester.getSize(header), headerSize);
      expect(tester.getSize(profile), profileSize);
      expect(tester.getSize(offers), offersSize);
      expect(find.byKey(const ValueKey('navigation-rail')), findsOneWidget);
      expect(find.text('Attendance Analytics'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('reduced motion keeps the selected module stable', (
    tester,
  ) async {
    setPhoneViewport(tester, const Size(360, 780));
    addViewportReset(tester);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          theme: MemberTheme.light,
          home: const MemberDashboardScreen(autoRotateModules: true),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 6));
    expect(find.text('Attendance Analytics'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    '3D perspective surface responds to mouse and touch and honors reduced motion',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);

      Widget testApp({bool reducedMotion = false}) {
        return MediaQuery(
          data: MediaQueryData(disableAnimations: reducedMotion),
          child: MaterialApp(
            theme: MemberTheme.light,
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 220,
                  height: 120,
                  child: PerspectiveTilt(
                    child: Container(
                      decoration: BoxDecoration(
                        color: MemberTheme.mint,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      alignment: Alignment.center,
                      child: const Text('3D surface'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }

      final transform = find.byKey(
        const ValueKey('perspective-tilt-transform'),
      );

      await tester.pumpWidget(testApp());
      expect(transform, findsOneWidget);
      expect(tester.widget<Transform>(transform).transform.entry(3, 2), 0);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: tester.getCenter(transform));
      await mouse.moveTo(tester.getTopLeft(transform) + const Offset(205, 60));
      await tester.pump();
      final hovered = tester.widget<Transform>(transform).transform;
      expect(hovered.entry(3, 2), closeTo(0.0014, 0.000005));
      expect(hovered.entry(0, 2).abs(), greaterThan(0.001));
      await mouse.removePointer();
      await tester.pump();
      expect(
        tester.widget<Transform>(transform).transform.entry(0, 2),
        closeTo(0, 0.000001),
      );

      final touch = await tester.startGesture(tester.getCenter(transform));
      await touch.moveTo(tester.getTopLeft(transform) + const Offset(205, 60));
      await tester.pump();
      final touched = tester.widget<Transform>(transform).transform;
      expect(touched.entry(3, 2), closeTo(0.0014, 0.000005));
      expect(touched.entry(0, 2).abs(), greaterThan(0.001));
      await touch.up();
      await tester.pump();

      await tester.pumpWidget(testApp(reducedMotion: true));
      await tester.pump();
      expect(tester.widget<Transform>(transform).transform.entry(3, 2), 0);
      final reducedMouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
      );
      await reducedMouse.addPointer(location: tester.getCenter(transform));
      await reducedMouse.moveTo(
        tester.getTopLeft(transform) + const Offset(205, 60),
      );
      await tester.pump();
      final reduced = tester.widget<Transform>(transform).transform;
      expect(reduced.entry(3, 2), 0);
      expect(reduced.entry(0, 2), 0);
      await reducedMouse.removePointer();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'member identity stays unique and Freeze remains a profile action',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      final images = tester.widgetList<Image>(find.byType(Image)).toList();
      expect(
        images.any(
          (image) =>
              image.image is AssetImage &&
              (image.image as AssetImage).assetName.endsWith(
                '10_gold_photo_backplate.webp',
              ),
        ),
        isTrue,
      );
      expect(
        find.byKey(const ValueKey('intelligence-event-card')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('intelligence-event-card')),
          matching: find.text('Ashwani Kumar Singh'),
        ),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('freeze-snowflake-artwork')),
        findsNothing,
      );

      await tester.tap(find.byKey(const ValueKey('member-profile-button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('member-freeze-preview')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('member-freeze-preview')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('freeze-snowflake-artwork')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('KPI labels and trends stay single-line on compact phones', (
    tester,
  ) async {
    for (final size in <Size>[
      const Size(320, 560),
      const Size(360, 600),
      const Size(360, 700),
      const Size(390, 780),
    ]) {
      setPhoneViewport(tester, size);
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      for (final key in <String>[
        'metric-attendance',
        'metric-workout',
        'metric-payment',
        'metric-body',
      ]) {
        final tile = find.byKey(ValueKey(key));
        expect(tile, findsOneWidget, reason: 'Missing $key at $size');
        expect(tester.getSize(tile).width, greaterThan(60));
      }
      expect(find.text('AD'), findsNothing);
      expect(tester.takeException(), isNull, reason: 'KPI layout at $size');
    }
    addViewportReset(tester);
  });

  testWidgets(
    'Frosted Ice-Pearl header pills and Body Overview align without overflow',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      expect(find.text('Check-out'), findsOneWidget);
      expect(find.text('Freeze Plan Active'), findsOneWidget);
      expect(find.text('Payment Due'), findsOneWidget);
      expect(find.text('Train More'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('metric-body-menu')));
      await tester.pumpAndSettle();
      expect(find.text('↓ -0.8 kg'), findsWidgets);
      expect(find.text('DEMO'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Emerald-Pearl Showcase banners switch cleanly between Offers and Analytics',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('showcase-mode-toggle')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('showcase-banners-workspace')),
        findsOneWidget,
      );
      expect(find.text('EXCLUSIVE GYM OFFERS'), findsOneWidget);
      expect(find.text('Track • Train • Pay • Transform'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('back-to-analytics-button')));
      await tester.pumpAndSettle();
      expect(find.text('Attendance Analytics'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
