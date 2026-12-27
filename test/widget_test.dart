import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/app_edition.dart';
import 'package:bad_gym_member_intelligence/data/activity_demo_data.dart';
import 'package:bad_gym_member_intelligence/data/dashboard_campaigns.dart';
import 'package:bad_gym_member_intelligence/data/dashboard_navigation.dart';
import 'package:bad_gym_member_intelligence/data/gym_activity_store.dart';
import 'package:bad_gym_member_intelligence/data/sample_member.dart';
import 'package:bad_gym_member_intelligence/main.dart';
import 'package:bad_gym_member_intelligence/screens/member_dashboard_screen.dart';
import 'package:bad_gym_member_intelligence/services/ai_alert_service.dart';
import 'package:bad_gym_member_intelligence/services/fleet_sync_service.dart';
import 'package:bad_gym_member_intelligence/studio_editor/pro_ecosystem_engines.dart';
import 'package:bad_gym_member_intelligence/studio_editor/reference_ui_decoder.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_menu_presets.dart';
import 'package:bad_gym_member_intelligence/theme/member_theme.dart';
import 'package:bad_gym_member_intelligence/widgets/ad_motion.dart';
import 'package:bad_gym_member_intelligence/widgets/layout_debug_inspector.dart';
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
    'Two-menu dashboard renders KPI shells and Nutrition workspace without bottom bar',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      // Unverified sponsor chrome, the temporary Member Pass example header,
      // rail stickers, and bottom navigation bar must never appear.
      expect(find.text('MEMBER PASS'), findsNothing);
      expect(
        find.byKey(const ValueKey('member-pass-header-pill')),
        findsNothing,
      );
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
      expect(find.text('5'), findsOneWidget);

      expect(find.text('CHECK-IN'), findsOneWidget);
      expect(find.text('Today, 6:20 AM'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('checkin-blinkit-badge')),
        findsOneWidget,
      );
      expect(find.text('FREEZE'), findsOneWidget);
      expect(find.text('Stay Cool • Pause Plan'), findsOneWidget);
      expect(find.text('UP TO 20% OFF'), findsOneWidget);
      final checkInCardRect = tester.getRect(
        find.byKey(const ValueKey('intelligence-event-card')),
      );
      final usesCompositeShell = find
          .byKey(const ValueKey('gym-intelligence-top-shell'))
          .evaluate()
          .isNotEmpty;
      final freezeCardRect = tester.getRect(
        find.byKey(const ValueKey('intelligence-context-card')),
      );
      expect(checkInCardRect.width, closeTo(freezeCardRect.width, 0.5));
      expect(checkInCardRect.height, closeTo(freezeCardRect.height, 0.5));
      expect(
        checkInCardRect.height,
        greaterThan(50),
        reason: 'The action artwork should use the balanced top strip height',
      );
      final checkInTimeRect = tester.getRect(
        find.byKey(const ValueKey('checkin-activity-time')),
      );
      expect(usesCompositeShell, isFalse);
      expect(find.byKey(const ValueKey('checkin-art-shell')), findsOneWidget);
      expect(find.byKey(const ValueKey('freeze-art-shell')), findsOneWidget);
      expect(
        checkInTimeRect.bottom,
        lessThan(checkInCardRect.top + checkInCardRect.height * 0.80),
        reason: 'The check-in timestamp must stay above the ECG signature band',
      );

      // Spark Pass hanging tag removed; Active pill sits beside Male metadata,
      // BellBadge sits cleanly inside Name row below Freeze, and Gold Plan stays crisp.
      expect(find.text('Ashwani Kumar Singh'), findsOneWidget);
      expect(find.text('BG215'), findsOneWidget);
      expect(find.text('28 yrs'), findsOneWidget);
      expect(find.text('Male'), findsOneWidget);
      expect(find.text('Gold Plan'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('SPARK\nPASS'), findsNothing);
      expect(find.byKey(const ValueKey('hanging-pass-tag')), findsNothing);
      final nameRect = tester.getRect(find.text('Ashwani Kumar Singh'));
      final activeRect = tester.getRect(
        find.byKey(const ValueKey('member-status-pill')),
      );
      expect(
        (activeRect.center.dy - nameRect.center.dy).abs(),
        lessThan(8.0),
        reason:
            'Active pill must sit cleanly alongside Member Name in Aura 9:50 layout',
      );
      final bellRect = tester.getRect(
        find.byKey(const ValueKey('dashboard-notifications-button')),
      );
      expect(bellRect.width, lessThan(56));
      expect(
        bellRect.top,
        greaterThanOrEqualTo(freezeCardRect.bottom - 2.0),
        reason:
            'BellBadge must sit cleanly in Name row without overlapping Freeze',
      );

      // Payment Due + amazon BIG BILLION DAYS split banner (b162 Demo sponsor)
      expect(find.text('Payment Due'), findsOneWidget);
      expect(find.text('₹500 Due'), findsWidgets);
      final paymentBannerAmount = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const ValueKey('payment-due-action')),
          matching: find.text('₹500 Due'),
        ),
      );
      expect(paymentBannerAmount.style?.fontSize, 24.0);
      expect(paymentBannerAmount.style?.fontWeight, FontWeight.w900);
      expect(find.text('1st December'), findsOneWidget);
      expect(find.text('8 Days Left'), findsWidgets);
      expect(find.text('amazon'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('payment-shaker-offer')),
          matching: find.text('BIG BILLION DAYS'),
        ),
        findsOneWidget,
      );
      expect(find.text('Shop Now'), findsOneWidget);

      // Dynamic membership progress
      expect(find.text('Membership 22 / 30 Days'), findsOneWidget);
      expect(find.text('73%'), findsOneWidget);

      // 4 equal KPI cards with b162 values, trend pills & category-colored CTAs
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('metric-attendance')),
          matching: find.text('Attendance'),
        ),
        findsOneWidget,
      );
      expect(find.text('81%'), findsOneWidget);
      expect(find.text('▲ +6%'), findsOneWidget);
      expect(find.text('Get Fit More'), findsOneWidget);

      expect(
        find.descendant(
          of: find.byKey(const ValueKey('metric-workout')),
          matching: find.text('Workout'),
        ),
        findsOneWidget,
      );
      expect(find.text('58 min'), findsOneWidget);
      expect(find.text('▲ +12%'), findsOneWidget);
      expect(find.text('Boost Workout'), findsOneWidget);

      expect(
        find.descendant(
          of: find.byKey(const ValueKey('metric-payment')),
          matching: find.text('Payment'),
        ),
        findsOneWidget,
      );
      final paymentKpiAmount = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const ValueKey('metric-payment')),
          matching: find.text('₹500'),
        ),
      );
      expect(paymentKpiAmount.style?.fontSize, 21.5);
      expect(paymentKpiAmount.style?.fontWeight, FontWeight.w800);
      expect(find.text('SBI • 5% OFF'), findsOneWidget);
      expect(find.text('Pay Now'), findsOneWidget);

      expect(
        find.descendant(
          of: find.byKey(const ValueKey('metric-body')),
          matching: find.text('Body'),
        ),
        findsOneWidget,
      );
      expect(find.text('69.5 kg'), findsOneWidget);
      expect(find.text('▼ -0.8 kg'), findsOneWidget);
      expect(find.text('Track Progress'), findsOneWidget);

      // All 4 KPI cards share equal widths and heights
      final kpiRects = [
        tester.getRect(find.byKey(const ValueKey('metric-attendance'))),
        tester.getRect(find.byKey(const ValueKey('metric-workout'))),
        tester.getRect(find.byKey(const ValueKey('metric-payment'))),
        tester.getRect(find.byKey(const ValueKey('metric-body'))),
      ];
      for (final rect in kpiRects) {
        expect(rect.width, closeTo(kpiRects.first.width, 0.5));
        expect(rect.height, closeTo(kpiRects.first.height, 0.5));
      }

      // KPI horizontal dividers cleanly separate member data from ad artwork.
      expect(find.byKey(const ValueKey('kpi-divider-Attend')), findsOneWidget);
      expect(find.byKey(const ValueKey('kpi-divider-Workout')), findsOneWidget);
      expect(find.byKey(const ValueKey('kpi-divider-PayKPI')), findsOneWidget);
      expect(find.byKey(const ValueKey('kpi-divider-Body')), findsOneWidget);

      // Bottom Ad Banner is OFF by default; Rail + Workspace sit right under KPIs.
      // Toggling Ad Banner ON reveals WheyCarouselPromoBanner cleanly.
      final kpiRect = kpiRects.first;
      final railRect = tester.getRect(
        find.byKey(const ValueKey('navigation-rail')),
      );
      expect(find.byKey(const ValueKey('promo-carousel-dots')), findsNothing);
      expect(find.byKey(const ValueKey('whey-offer-preview')), findsNothing);
      expect(railRect.top, greaterThanOrEqualTo(kpiRect.bottom - 1));

      if (!kIsUserEdition) {
        await tester.tap(find.byKey(const ValueKey('quick-theme-button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('ad-banner-toggle')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('promo-carousel-dots')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('whey-offer-preview')),
          findsOneWidget,
        );
        expect(find.text('MUSCLEBLAZE®'), findsWidgets);
        expect(find.text('PERFORMANCE'), findsOneWidget);
        expect(find.text('SERIES'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('whey-offer-preview')),
            matching: find.text('Shop Now'),
          ),
          findsOneWidget,
        );
        // Restore default OFF before continuing.
        await tester.tap(find.byKey(const ValueKey('ad-banner-toggle')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('whey-offer-preview')), findsNothing);
      }

      // Clean 6-item Vertical Rail & default open Nutrition & Wellness workspace
      expect(find.byKey(const ValueKey('navigation-rail')), findsOneWidget);
      expect(find.text('Nutrition & Wellness'), findsOneWidget);
      expect(find.byKey(const ValueKey('gym-store-search')), findsOneWidget);
      expect(find.text('Shop by category'), findsOneWidget);
      expect(find.text('Current picks'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('gym-store-preview-offers')),
          matching: find.byIcon(Icons.chevron_right_rounded),
        ),
        findsOneWidget,
      );
      final featuredImages = tester
          .widgetList<Image>(
            find.descendant(
              of: find.byKey(const ValueKey('gym-store-featured-campaign')),
              matching: find.byType(Image),
            ),
          )
          .map((img) => (img.image as AssetImage).assetName)
          .toList();
      expect(
        featuredImages,
        contains(
          'assets/material_pack/inbox/PulseVault/01_whey_protein_tub_cutout.png',
        ),
      );
      expect(
        featuredImages,
        isNot(
          contains(
            'assets/material_pack/inbox/PulseVault/whey_promo_banner_shell.png',
          ),
        ),
      );

      // Owner b90: collapse ab summary ko stretch nahi karta. Har card ki
      // width/height/ratio dono states mein bilkul same rehti hai — sirf
      // workspace panel hide hota hai.
      final topRectExpanded = tester.getRect(
        find.byKey(const ValueKey('dashboard-top')),
      );
      await tester.tap(find.byKey(const ValueKey('details-workspace-toggle')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('navigation-rail')), findsNothing);
      final topRectCollapsed = tester.getRect(
        find.byKey(const ValueKey('dashboard-top')),
      );
      expect(topRectCollapsed.height, closeTo(topRectExpanded.height, 0.5));
      expect(
        tester.getRect(find.byKey(const ValueKey('metric-attendance'))).height,
        closeTo(kpiRect.height, 0.5),
      );
      await tester.tap(find.byKey(const ValueKey('details-workspace-toggle')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('navigation-rail')), findsOneWidget);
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
    expect(find.text('CHECK-IN'), findsOneWidget);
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
    expect(find.text('CHECK-OUT'), findsOneWidget);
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

      // Switch through all 4 KPI modules and verify detail trends appear inside
      for (final module in DashboardNavigation.modules) {
        await tester.tap(find.byKey(ValueKey('metric-${module.name}')));
        await tester.pumpAndSettle();
        if (module == DashboardModule.attendance) {
          expect(find.text('vs Last Month'), findsOneWidget);
        } else if (module == DashboardModule.workout) {
          expect(find.textContaining('vs last week'), findsOneWidget);
        }
        final items = DashboardNavigation.itemsFor(module);
        for (var i = 0; i < items.length; i++) {
          await tester.tap(
            find.byKey(ValueKey(DashboardNavigation.keyFor(module, i))),
          );
          await tester.pumpAndSettle();
          expect(find.text(items[i].title), findsOneWidget);
          if (module == DashboardModule.body && i == 0) {
            expect(find.textContaining('vs last month'), findsOneWidget);
          }
        }
      }

      // Gold Plan pill opens the Member Pass QR sheet cleanly without Spark Pass tag.
      expect(find.byKey(const ValueKey('hanging-pass-tag')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('member-plan-pill')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('member-pass-sheet')), findsOneWidget);
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Body panel shows vitals gauges (b97)', (tester) async {
    setPhoneViewport(tester, const Size(360, 780));
    addViewportReset(tester);
    GymActivityStore.instance.resetDemoState();
    await tester.pumpWidget(const BadGymApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('metric-body')));
    await tester.pumpAndSettle();
    // Body tap section 4 (store) kholta hai — Insights (section 1)
    // par jao jahan gauges hain.
    await tester.tap(
      find.byKey(ValueKey(DashboardNavigation.keyFor(DashboardModule.body, 1))),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('vitals-gauge-heart')), findsOneWidget);
    expect(find.byKey(const ValueKey('vitals-gauge-calories')), findsOneWidget);
    expect(find.byKey(const ValueKey('vitals-gauge-water')), findsOneWidget);
    expect(find.text('Heart Rate'), findsOneWidget);
    expect(find.text('72 BPM'), findsOneWidget);
    expect(find.textContaining('2400 cal'), findsOneWidget);
    expect(find.textContaining('Rest Day'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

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

  testWidgets('Interactive sheets respond', (tester) async {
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
    expect(
      find.byKey(const ValueKey('freeze-preview-artwork')),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Close preview'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close preview'));
    await tester.pumpAndSettle();

    // Spark Pass tag stays removed and Bottom Ad Banner stays OFF by default.
    expect(find.byKey(const ValueKey('hanging-pass-tag')), findsNothing);
    expect(find.byKey(const ValueKey('whey-offer-preview')), findsNothing);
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
    expect(
      DashboardCampaigns.placements.map((c) => c.id),
      containsAll([
        'latina-apple-3d-15',
        'blueberry-hydration-3d-25',
        'enjoy-peach-3d-20',
        'lanchero-ketchup-3d-30',
        'female-fitness-3d-25',
        'alienx-emerald-3d-35',
      ]),
    );
    expect(ActivityDemoData.memberId, MemberSample.demo.memberId);
  });

  testWidgets(
    'b160 Royal Purple x Cream Master Directive: category KPI graphics, strikethrough prices, Verified Plan & Live sync footer across 320/360/390',
    (tester) async {
      for (final size in const [
        Size(320, 640),
        Size(360, 780),
        Size(390, 844),
      ]) {
        setPhoneViewport(tester, size);
        await tester.pumpWidget(const BadGymApp());
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is AssetImage &&
                (w.image as AssetImage).assetName.contains(
                  'attendance_sneakers_3d_cutout.png',
                ),
          ),
          findsWidgets,
        );
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is AssetImage &&
                (w.image as AssetImage).assetName.contains(
                  'dumbbell_3d_cutout.png',
                ),
          ),
          findsWidgets,
        );
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is AssetImage &&
                (w.image as AssetImage).assetName.contains(
                  'body_torso_front_3d_cutout.png',
                ),
          ),
          findsWidgets,
        );
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is AssetImage &&
                (w.image as AssetImage).assetName.contains(
                  'freeze_ice_cubes_3d_cutout.png',
                ),
          ),
          findsWidgets,
        );
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is AssetImage &&
                (w.image as AssetImage).assetName.contains(
                  'shopping_cart_parcels_3d_cutout.png',
                ),
          ),
          findsWidgets,
        );
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is AssetImage &&
                (w.image as AssetImage).assetName.contains(
                  '08_purple_shaker_bottle_cutout.png',
                ),
          ),
          findsWidgets,
        );

        // Owner 2026-12-21 directive: mint corner leaves are hidden by default.
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is AssetImage &&
                (w.image as AssetImage).assetName.contains(
                  'corner_leaves_3d_cutout.png',
                ),
          ),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('unified-footer-dock')),
          findsOneWidget,
        );
        expect(find.text('Verified Plan'), findsNothing);
        expect(
          find.text(
            kIsUserEdition
                ? 'Live member data • Verified pass'
                : 'Live member data • Live sync not connected',
          ),
          findsOneWidget,
        );
        expect(find.text('₹1,999'), findsOneWidget);
        expect(find.text('₹1,177'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      addViewportReset(tester);
    },
  );

  testWidgets('b175 AI Alert Notification Drawer & Ringer/Vibrate controls', (
    tester,
  ) async {
    setPhoneViewport(tester, const Size(360, 780));
    addViewportReset(tester);

    const channel = MethodChannel('bad_gym/asset_picker');
    final mockAlerts = <Map<String, Object?>>[];
    final mockSettings = <String, Object?>{
      'alertsEnabled': true,
      'repeatMode': 'smart',
      'overrideDndAlarm': false,
      'ringerMode': 'normal',
      'notificationPermission': true,
    };
    var startupPermCalls = 0;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          switch (call.method) {
            case 'getAiAlertSettings':
              return Map<String, Object?>.from(mockSettings);
            case 'setAiAlertSettings':
              final args = call.arguments as Map<Object?, Object?>? ?? const {};
              if (args['alertsEnabled'] != null) {
                mockSettings['alertsEnabled'] = args['alertsEnabled'];
              }
              if (args['repeatMode'] != null) {
                mockSettings['repeatMode'] = args['repeatMode'];
              }
              if (args['overrideDndAlarm'] != null) {
                mockSettings['overrideDndAlarm'] = args['overrideDndAlarm'];
              }
              return Map<String, Object?>.from(mockSettings);
            case 'requestRequiredPermissions':
              startupPermCalls++;
              return <String, Object?>{'notification': true, 'gallery': true};
            case 'triggerAiAlert':
              final args = call.arguments as Map<Object?, Object?>? ?? const {};
              mockAlerts.insert(0, <String, Object?>{
                'id': 'mock_${mockAlerts.length + 1}',
                'type': args['type'] ?? 'apk_ready',
                'title': args['title'] ?? '',
                'body': args['body'] ?? '',
                'timestampMs': 1797800000000,
                'ringerMode': mockSettings['ringerMode'],
                'read': false,
                'overrideUsed': mockSettings['overrideDndAlarm'],
              });
              return true;
            case 'getAiAlerts':
              return List<Map<String, Object?>>.from(mockAlerts);
            case 'markAiAlertsRead':
              for (final a in mockAlerts) {
                a['read'] = true;
              }
              return true;
            case 'clearAiAlerts':
              mockAlerts.clear();
              return true;
            case 'dismissAiAlerts':
            case 'consumeOpenAlertsIntent':
              return false;
            default:
              return null;
          }
        });

    AiAlertService.instance.resetForTest();
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      AiAlertService.instance.resetForTest();
    });

    await tester.pumpWidget(const BadGymApp());
    await tester.pumpAndSettle();
    expect(startupPermCalls, 1);

    await tester.tap(
      find.byKey(const ValueKey('dashboard-notifications-button')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('notifications-preview-sheet')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('ai-alerts-panel')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('ai-mode-ongoing')));
    await tester.pumpAndSettle();
    expect(AiAlertService.instance.settings.repeatMode, 'ongoing');

    await tester.tap(find.byKey(const ValueKey('ai-alerts-dnd-switch')));
    await tester.pumpAndSettle();
    expect(AiAlertService.instance.settings.overrideDndAlarm, isTrue);

    await tester.ensureVisible(find.byKey(const ValueKey('ai-test-apk-btn')));
    await tester.tap(find.byKey(const ValueKey('ai-test-apk-btn')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('ai-test-question-btn')),
    );
    await tester.tap(find.byKey(const ValueKey('ai-test-question-btn')));
    await tester.pumpAndSettle();

    expect(AiAlertService.instance.alerts.length, 2);
    expect(AiAlertService.instance.unreadCount, 2);
    expect(find.text('APK Build Ready (Test)'), findsOneWidget);
    expect(find.text('AI Question Waiting (Test)'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('ai-mark-read-btn')));
    await tester.tap(find.byKey(const ValueKey('ai-mark-read-btn')));
    await tester.pumpAndSettle();
    expect(AiAlertService.instance.unreadCount, 0);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'b252 User Member Edition hides Studio developer controls and shows clean Pass dock',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);

      await tester.pumpWidget(const BadGymApp(userEdition: true));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('quick-theme-button')), findsNothing);
      expect(find.byKey(const ValueKey('quick-ai-button')), findsNothing);
      expect(find.byKey(const ValueKey('quick-voice-button')), findsNothing);
      expect(find.byKey(const ValueKey('studio-toggle-button')), findsNothing);
      expect(
        find.byKey(const ValueKey('user-gate-pass-button')),
        findsOneWidget,
      );
      expect(find.text('Live member data • Verified pass'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('user-gate-pass-button')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b254 Font binding on CheckIn:Title, per-edge PromoGfx clipping, Frosted Rail blur, and removed Verified Plan strip',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      final glassTheme = kAllBuiltinDesignThemes.firstWhere(
        (t) => t.name == 'Futuristic Ice Glass',
      );
      expect(glassTheme.isGlassSurface, isTrue);
      ctrl.applyDesignTheme(glassTheme);
      ctrl.updateElement(
        'CheckIn:Title',
        ctrl.overrideFor('CheckIn:Title').copyWith(fontFamily: 'Poppins'),
      );
      ctrl.setPerEdgeClip(
        ['PromoGfx'],
        top: false,
        right: false,
        bottom: true,
        left: false,
      );

      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      expect(find.text('Verified Plan'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('navigation-rail')),
          matching: find.byType(BackdropFilter),
        ),
        findsOneWidget,
      );

      final checkInText = tester.widget<Text>(find.text('CHECK-IN'));
      expect(checkInText.style?.fontFamily, 'Poppins');

      final clipWidgets = tester
          .widgetList<ClipRect>(
            find.byWidgetPredicate(
              (w) => w is ClipRect && w.clipper is StudioPerEdgeClipper,
            ),
          )
          .toList();
      expect(clipWidgets, isNotEmpty);
      for (final cw in clipWidgets) {
        final clipper = cw.clipper as StudioPerEdgeClipper;
        expect(clipper.clipTop, isFalse);
        expect(clipper.clipRight, isFalse);
        expect(clipper.clipLeft, isFalse);
        expect(clipper.clipBottom, isTrue);
      }

      if (!kIsUserEdition) {
        if (!ctrl.enabled) {
          await tester.ensureVisible(
            find.byKey(const ValueKey('studio-toggle-button')),
          );
          await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
          await tester.pumpAndSettle();
        }
        ctrl.selectElement('PromoGfx', openPanel: true);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('quick-edge-clip-bottom')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('hud-edge-bottom')), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b255 Universal storefront selection (Store:SearchBar/HeroBanner/HeroImg/ViewPlan) & task-specific Transition/Icon tabs',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();

      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      if (!kIsUserEdition) {
        if (!ctrl.enabled) {
          await tester.ensureVisible(
            find.byKey(const ValueKey('studio-toggle-button')),
          );
          await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
          await tester.pumpAndSettle();
        }

        expect(ctrl.rectFor('Store:SearchBar'), isNotNull);
        expect(ctrl.rectFor('Store:HeroBanner'), isNotNull);
        expect(ctrl.rectFor('Store:HeroImg'), isNotNull);
        expect(ctrl.rectFor('Store:ViewPlan'), isNotNull);

        ctrl.selectElement('Store:HeroImg', openPanel: true);
        await tester.pumpAndSettle();
        final curveFinder = find.byKey(
          const ValueKey('anim-curve-2'),
          skipOffstage: false,
        );
        expect(curveFinder, findsOneWidget);
        await tester.ensureVisible(curveFinder);
        await tester.tap(curveFinder);
        await tester.pumpAndSettle();
        expect(ctrl.overrideFor('Store:HeroImg').motionCurveIndex, 2);

        ctrl.selectElement('CheckIn:Icon', openPanel: true);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('icon-cat-Fitness')), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b256 34 Animations, Disney/Google Fonts, Frequent Zoom/Rot/Blur Dock, Motion Studio & Photoshop Layer FX',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();

      expect(DebugAnimType.values.length, greaterThanOrEqualTo(34));
      expect(kStudioFontChoices.any((f) => f.$1 == 'MouseMemoirs'), isTrue);
      expect(kStudioFontChoices.any((f) => f.$1 == 'BerkshireSwash'), isTrue);

      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      if (!kIsUserEdition) {
        if (!ctrl.enabled) {
          await tester.ensureVisible(
            find.byKey(const ValueKey('studio-toggle-button')),
          );
          await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
          await tester.pumpAndSettle();
        }

        // Toolbar Zoom / Rot/Blur / Motion buttons present & functional
        expect(
          find.byKey(const ValueKey('toolbar-zoom-in-btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('toolbar-rot-toggle-btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('toolbar-motion-btn')),
          findsOneWidget,
        );

        await tester.ensureVisible(
          find.byKey(const ValueKey('toolbar-motion-btn')),
        );
        await tester.tap(find.byKey(const ValueKey('toolbar-motion-btn')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('motion-studio-panel')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('motion-tab-1')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('add-motion-gfx-aurora_wave')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(
          ctrl.shapes.any((s) => s.motionGraphicPreset == 'aurora_wave'),
          isTrue,
        );

        ctrl.toggleMotionPanel();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));

        // Select Attend KPI & verify Quick Rot/Blur dock & Photoshop Layer FX
        ctrl.selectElement('Attend', openPanel: true);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));

        await tester.tap(find.byKey(const ValueKey('quick-rot-blur-toggle')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(
          find.byKey(const ValueKey('quick-transform-strip')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('quick-rot-onoff')));
        await tester.tap(find.byKey(const ValueKey('quick-blur-onoff')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(ctrl.overrideFor('Attend').rotationDeg, 12.0);
        expect(ctrl.overrideFor('Attend').blur, 8.0);

        await tester.tap(find.byKey(const ValueKey('quick-layer-tree-toggle')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(
          find.byKey(const ValueKey('component-layer-tree')),
          findsOneWidget,
        );
      }
      ctrl.resetAll();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b257 Uniform KPI headings/buttons, live spec readout, Multi tap-to-Text & 1-tap Sync Style',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();

      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      // Uniform KPI heading font size & CTA pill heights across all 4 cards
      final hdrAttend = tester.widget<Text>(find.text('Attendance').first);
      final hdrBody = tester.widget<Text>(find.text('Body').first);
      expect(hdrAttend.style?.fontSize, equals(hdrBody.style?.fontSize));

      final ctaFit = tester.widget<Text>(find.text('Get Fit More').first);
      final ctaPay = tester.widget<Text>(find.text('Pay Now').first);
      final ctaTrack = tester.widget<Text>(find.text('Track Progress').first);
      expect(ctaFit.style?.fontSize, equals(ctaPay.style?.fontSize));
      expect(ctaPay.style?.fontSize, equals(ctaTrack.style?.fontSize));

      if (!kIsUserEdition) {
        if (!ctrl.enabled) {
          await tester.ensureVisible(
            find.byKey(const ValueKey('studio-toggle-button')),
          );
          await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
          await tester.pumpAndSettle();
        }

        // Selecting PayKPI:Label opens Inspector with Live Spec Chip & Sync button
        ctrl.selectElement('PayKPI:Label', openPanel: true);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('inspector-live-spec-chip')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('sync-style-siblings-btn')),
          findsOneWidget,
        );

        // Mutate PayKPI:Label style and 1-tap Sync Style across all 4 KPI headings
        ctrl.updateElement(
          'PayKPI:Label',
          ctrl
              .overrideFor('PayKPI:Label')
              .copyWith(
                fontFamily: 'MouseMemoirs',
                fontSizeDelta: 2.0,
                textColorValue: 0xFFEF4444,
              ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey('sync-style-siblings-btn')),
        );
        await tester.tap(find.byKey(const ValueKey('sync-style-siblings-btn')));
        await tester.pumpAndSettle();

        expect(ctrl.multiMode, isTrue);
        expect(
          ctrl.multiSelectedIds,
          containsAll([
            'Attend:Label',
            'Workout:Label',
            'PayKPI:Label',
            'Body:Label',
          ]),
        );
        for (final lbl in const [
          'Attend:Label',
          'Workout:Label',
          'PayKPI:Label',
          'Body:Label',
        ]) {
          expect(ctrl.overrideFor(lbl).fontFamily, 'MouseMemoirs');
          expect(ctrl.overrideFor(lbl).fontSizeDelta, 2.0);
          expect(ctrl.overrideFor(lbl).textColorValue, 0xFFEF4444);
        }

        // Multi-mode tap automatically opens Text tab when selecting Freeze:Title
        ctrl.toggleMultiSelection('Freeze:Title');
        await tester.pumpAndSettle();
        expect(ctrl.selectedId, 'Freeze:Title');
        expect(ctrl.panelExpanded, isTrue);
      }
      ctrl.resetAll();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b258 resolveElementTextStyle underline/glow/textBg, Frost Glass themes & Stripes->Shapes',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();

      final crystal = kAllBuiltinDesignThemes.firstWhere(
        (t) => t.name == 'Crystal Liquid Glass',
      );
      final smoked = kAllBuiltinDesignThemes.firstWhere(
        (t) => t.name == 'Smoked Prism Glass',
      );
      expect(crystal.isGlassSurface, isTrue);
      expect(smoked.isGlassSurface, isTrue);

      ctrl.applyDesignTheme(
        kAllBuiltinDesignThemes.firstWhere(
          (t) => t.name == 'ICE POP Tri-Stripe',
        ),
      );
      final spawned = ctrl.convertThemeStripesToEditableShapes();
      expect(spawned.length, 3);
      expect(spawned.every((s) => s.zLayer == -1), isTrue);

      ctrl.applyDesignTheme(crystal);
      ctrl.updateElement(
        'Freeze:Title',
        ctrl
            .overrideFor('Freeze:Title')
            .copyWith(
              fontFamily: 'Poppins',
              textUnderline: true,
              textGlow: true,
              textBgColorValue: 0xFF0EA5E9,
            ),
      );

      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      final freezeText = tester.widget<Text>(find.text('FREEZE'));
      expect(freezeText.style?.fontFamily, 'Poppins');
      expect(freezeText.style?.decoration, TextDecoration.underline);
      expect(freezeText.style?.shadows, isNotEmpty);

      ctrl.resetAll();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b259 Menus & Vertical Rail Studio presets, drag-target JSON sync & CheckIn/Freeze contrast guard',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();

      final filteredBlinkit = filterMenuPresets('blinkit');
      expect(filteredBlinkit, isNotEmpty);
      expect(filteredBlinkit.first.id, 'blinkit_yellow');

      final zepto = filterMenuPresets('zepto').first;
      ctrl.applyMenuPreset(zepto);
      expect(ctrl.activeMenuPresetId, 'zepto_violet');
      expect(ctrl.menuIndicatorStyle, 'leftBar');
      expect(ctrl.overrideFor('Rail').bgColorValue, zepto.railTop);
      expect(ctrl.overrideFor('Rail').borderRadius, zepto.railRadius);

      final customNeon = synthesizeCustomMenuPreset('zepto neon glass');
      expect(customNeon.frostSigma, greaterThan(0));

      final exported = ctrl.exportJson();
      expect(exported, contains('zepto_violet'));
      ctrl.resetMenuPreset();
      expect(ctrl.activeMenuPresetId, isNull);
      expect(ctrl.importSpecJson(exported), isTrue);
      expect(ctrl.activeMenuPresetId, 'zepto_violet');
      expect(ctrl.menuIndicatorStyle, 'leftBar');

      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      if (!kIsUserEdition) {
        if (!ctrl.enabled) {
          await tester.ensureVisible(
            find.byKey(const ValueKey('studio-toggle-button')),
          );
          await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(
          find.byKey(const ValueKey('toolbar-menus-btn')),
        );
        await tester.tap(find.byKey(const ValueKey('toolbar-menus-btn')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('menu-rail-studio-panel')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('menu-preset-card-blinkit_yellow')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('menu-preset-card-zepto_violet')),
          findsOneWidget,
        );
      }

      ctrl.resetAll();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b260 Canva & Live Sync suite tab, Shared Vault fallback & multi-device viewports',
    (tester) async {
      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();

      // Verify zero-rebuild JSON spec sync round-trip cleanly across phone/tablet/desktop sizes.
      ctrl.updateElement(
        'CheckIn:Title',
        ctrl
            .overrideFor('CheckIn:Title')
            .copyWith(fontFamily: 'Bangers', textGlow: true),
      );
      final livePayload = ctrl.exportJson();
      ctrl.resetAll();
      expect(ctrl.importSpecJson(livePayload), isTrue);
      expect(ctrl.overrideFor('CheckIn:Title').fontFamily, 'Bangers');
      expect(ctrl.overrideFor('CheckIn:Title').textGlow, isTrue);

      for (final vp in const [
        Size(360, 780),
        Size(768, 1024),
        Size(1280, 800),
      ]) {
        tester.view.physicalSize = vp;
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(const BadGymApp());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      if (!kIsUserEdition) {
        if (!ctrl.enabled) {
          await tester.ensureVisible(
            find.byKey(const ValueKey('studio-toggle-button')),
          );
          await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
          await tester.pumpAndSettle();
        }
        ctrl.toggleProToolsPanel();
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('pro-suite-tab-5')), findsOneWidget);
        await tester.ensureVisible(
          find.byKey(const ValueKey('pro-suite-tab-5')),
        );
        await tester.tap(find.byKey(const ValueKey('pro-suite-tab-5')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('canva-bg-remover-btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('sync-studio-to-user-btn')),
          findsOneWidget,
        );
      }

      ctrl.resetAll();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b261 Edition badges, Fleet multi-phone gzip chunk sync & Canva 8 Text FX',
    (tester) async {
      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (ctrl.enabled) ctrl.toggleEnabled();

      // 1) Canva Text FX (Hollow, Glitch, Neon) serialization & TextStyle rules
      for (final fx in [3, 6, 7]) {
        ctrl.updateElement(
          'CheckIn:Title',
          ctrl
              .overrideFor('CheckIn:Title')
              .copyWith(
                fontFamily: 'Outfit',
                textFxStyle: fx,
                textColorValue: 0xFF38BDF8,
              ),
        );
        final resolved = ctrl.resolveElementTextStyle(
          'CheckIn:Title',
          const TextStyle(fontSize: 20, color: Colors.white),
        );
        if (fx == 3) {
          // Canva Hollow uses stroke foreground Paint and must clear solid color.
          expect(resolved.foreground, isNotNull);
          expect(resolved.color, isNull);
        } else if (fx == 6) {
          expect(resolved.shadows?.length, greaterThanOrEqualTo(2));
        } else if (fx == 7) {
          expect(resolved.shadows?.length, greaterThanOrEqualTo(3));
        }
      }

      // 2) FleetSyncService compressed multi-chunk live spec & roster tracking
      String? appliedRemoteJson;
      final fleet = FleetSyncService.instance;
      fleet.onRemoteSpecReceived = (json) {
        appliedRemoteJson = json;
      };
      final bigSpecPayload = ctrl.exportJson();
      final envelopes = FleetSyncService.encodeSpecToEnvelopes(
        bigSpecPayload,
        senderId: 'BADGYM-STU-TEST',
        timestampMs: DateTime.now().millisecondsSinceEpoch + 50000,
      );
      expect(envelopes, isNotEmpty);
      var anyApplied = false;
      for (final env in envelopes) {
        if (fleet.ingestEnvelope(env)) {
          anyApplied = true;
        }
      }
      expect(anyApplied, isTrue);
      expect(appliedRemoteJson, bigSpecPayload);

      // Roster heartbeat ingestion
      fleet.ingestEnvelope(
        '{"kind":"roster","deviceId":"BADGYM-USR-42FA","edition":"USER","ip":"192.168.1.42","appVersion":"1.0.5+261","lastSeenMs":${DateTime.now().millisecondsSinceEpoch}}',
        ignoreSelfSender: false,
      );
      expect(
        fleet.connectedDevices.any((d) => d.deviceId == 'BADGYM-USR-42FA'),
        isTrue,
      );

      // 3) Visible USER vs STUDIO edition badge on compact 320dp & 360dp viewports
      for (final vp in const [Size(320, 720), Size(360, 780)]) {
        setPhoneViewport(tester, vp);
        await tester.pumpWidget(
          const MaterialApp(home: MemberDashboardScreen(userEdition: true)),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('app-edition-badge')), findsOneWidget);
        expect(find.textContaining('USER •'), findsOneWidget);
        expect(find.text('Live member data • Verified pass'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      if (!kIsUserEdition) {
        setPhoneViewport(tester, const Size(390, 844));
        await tester.pumpWidget(const BadGymApp());
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('app-edition-badge')), findsOneWidget);
        expect(find.textContaining('STUDIO •'), findsOneWidget);

        if (!ctrl.enabled) {
          await tester.ensureVisible(
            find.byKey(const ValueKey('studio-toggle-button')),
          );
          await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
          await tester.pumpAndSettle();
        }
        ctrl.toggleProToolsPanel();
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey('pro-suite-tab-5')),
        );
        await tester.tap(find.byKey(const ValueKey('pro-suite-tab-5')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('fleet-sync-console-card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('fleet-push-all-btn')),
          findsOneWidget,
        );
        expect(find.textContaining('BADGYM-USR-42FA'), findsOneWidget);
      }

      fleet.onRemoteSpecReceived = null;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      if (ctrl.enabled) ctrl.toggleEnabled();
      ctrl.resetAll();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b262 Toolbar text FX wiring, 4-edge directional clip & ReferenceUiDecoder 420->360dp',
    (tester) async {
      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (ctrl.enabled) ctrl.toggleEnabled();

      // 1) ReferenceUiDecoder 420dp -> 360dp adaptation + RGBA theme decode
      final adapt = ReferenceUiDecoder.computeViewportAdaptation(
        sourceWidthPx: 1260,
        sourceHeightPx: 2736,
        targetWidthDp: 360,
      );
      expect(adapt.sourceWidthDp, 430.0);
      expect(adapt.fontScale, lessThan(0.95));

      final sampleRgba = Uint8List(4 * 4 * 4);
      for (var i = 0; i < sampleRgba.length; i += 4) {
        sampleRgba[i] = 12;
        sampleRgba[i + 1] = 220;
        sampleRgba[i + 2] = 255;
        sampleRgba[i + 3] = 255;
      }
      final dna = ReferenceUiDecoder.decodeRgbaToTheme(
        name: 'Decoded Ref UI',
        widthPx: 4,
        heightPx: 4,
        rgbaBytes: sampleRgba,
        targetWidthDp: 360,
        assumedSourceWidthDp: 420,
      );
      expect(dna.metrics.fontScale, closeTo(0.86, 0.03));
      ctrl.applyDecodedReferenceTheme(
        dna.theme,
        fontScale: dna.metrics.fontScale,
      );
      final encoded = ctrl.exportJson();
      ctrl.resetAll();
      expect(ctrl.importSpecJson(encoded), isTrue);
      expect(ctrl.effectiveDesignTheme.name, 'Decoded Ref UI');

      // 2) Universal resolveElementTextStyle + directional clip across card & KPI targets
      for (final id in const [
        'CheckIn:Time',
        'Info:Badge',
        'Pay+Promo:Val',
        'Pay+Promo:CTA',
        'Progress:Days',
        'PerfAd:Title',
        'Attend:Due',
        'Attend:Offer',
        'Rail:Body',
      ]) {
        ctrl.updateElement(
          id,
          ctrl
              .overrideFor(id)
              .copyWith(
                fontFamily: 'Bangers',
                textFxStyle: 6, // Canva Glitch
                textBgColorValue: 0xFF0F172A,
              ),
        );
      }
      ctrl.setPerEdgeClip(
        ['Pay+Promo', 'Progress', 'Attend', 'Rail'],
        top: false,
        right: false,
        bottom: true,
        left: false,
      );

      setPhoneViewport(tester, const Size(390, 844));
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      if (!kIsUserEdition) {
        if (!ctrl.enabled) {
          await tester.ensureVisible(
            find.byKey(const ValueKey('studio-toggle-button')),
          );
          await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
          await tester.pumpAndSettle();
        }
        ctrl.toggleProToolsPanel();
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey('pro-suite-tab-5')),
        );
        await tester.tap(find.byKey(const ValueKey('pro-suite-tab-5')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('pinterest-theme-btn-0')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('magic-resize-btn-phone_420')),
          findsOneWidget,
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('magic-resize-btn-phone_420')),
        );
        await tester.tap(
          find.byKey(const ValueKey('magic-resize-btn-phone_420')),
        );
        await tester.pumpAndSettle();
        expect(ctrl.fontScale, closeTo(0.88, 0.01));
      }

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      if (ctrl.enabled) ctrl.toggleEnabled();
      ctrl.resetAll();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b263 Pro Ecosystem: Figma Variables/Boolean Path/Comments, Framer CMS, Spline Events & XD Auto-Animate',
    (tester) async {
      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (ctrl.enabled) ctrl.toggleEnabled();

      // 1) Pure Path.combine Boolean Operations + Shape Spawner
      for (final opIdx in const [1, 2, 3, 4]) {
        final path = ProBoolPathOps.combineShapes(
          operation: ProBoolPathOps.operationFromIndex(opIdx),
        );
        expect(path.getBounds().isEmpty, isFalse);
      }
      final spawned = ctrl.spawnBooleanVectorShape(2, targetId: 'CheckIn');
      expect(spawned.boolOpIndex, 2);

      // 2) Figma Variable Mode + Comments + Framer CMS + Spline Event + XD ms
      ctrl.applyProVariableMode(ProEcosystemCatalog.variableModes[1]);
      expect(ctrl.activeVariableModeId, 'pearl');

      ctrl.addCommentPin('CheckIn', 'Verify contrast over Frost');
      expect(ctrl.commentPins.length, 1);
      ctrl.toggleCommentResolved(ctrl.commentPins.first.id);
      expect(ctrl.commentPins.first.resolved, isTrue);

      ctrl.selectElement('CheckIn:Title');
      ctrl.bindCmsItemToSelection(ProEcosystemCatalog.gymCmsItems.first);
      expect(ctrl.overrideFor('CheckIn:Title').textOverride, 'PRO CHECK-IN');

      ctrl.setProEventRule('Freeze', 'OnTap', 'Flip3D');
      expect(ctrl.overrideFor('Freeze').tiltYDeg, 18.0);
      ctrl.setXdAutoAnimateMs(380);

      // JSON round-trip check for entire proEcosystem block
      final exported = ctrl.exportJson();
      ctrl.resetAll();
      expect(ctrl.importSpecJson(exported), isTrue);
      expect(ctrl.activeVariableModeId, 'pearl');
      expect(ctrl.xdAutoAnimateMs, 380);
      expect(ctrl.commentPins.length, 1);
      expect(ctrl.eventRules.length, 1);

      if (!kIsUserEdition) {
        setPhoneViewport(tester, const Size(390, 844));
        await tester.pumpWidget(const BadGymApp());
        await tester.pumpAndSettle();

        if (!ctrl.enabled) {
          await tester.ensureVisible(
            find.byKey(const ValueKey('studio-toggle-button')),
          );
          await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
          await tester.pumpAndSettle();
        }
        ctrl.toggleProToolsPanel();
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('pro-var-mode-pearl')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('pro-bool-op-1')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('pro-add-comment-btn')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('pro-suite-tab-1')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('pro-cms-bind-0')), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('pro-suite-tab-2')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('pro-spline-event-Flip3D')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('pro-suite-tab-3')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('pro-xd-anim-380')), findsOneWidget);
      }

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      if (ctrl.enabled) ctrl.toggleEnabled();
      ctrl.resetAll();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b264 StudioProIdeWorkspace 6 workbenches, GoogleFonts gf:* & Spline 3D GLSL fallback',
    (tester) async {
      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (ctrl.enabled) ctrl.toggleEnabled();

      // 1) Dynamic GoogleFonts gf:* prefix + Canva FX resolution in test env
      ctrl.updateElement(
        'CheckIn:Title',
        ctrl
            .overrideFor('CheckIn:Title')
            .copyWith(fontFamily: 'gf:Orbitron', textFxStyle: 6),
      );
      final resolved = ctrl.resolveElementTextStyle(
        'CheckIn:Title',
        const TextStyle(fontSize: 16),
      );
      expect(resolved.fontFamily, 'Orbitron');
      expect(resolved.shadows, isNotNull);

      // 2) Custom CMS record creation & binding
      ctrl.addCustomCmsItem(
        const ProCmsItem(
          id: 'custom_vip',
          title: 'PRO VIP',
          subtitle: 'Elite Access',
          metricValue: '999',
          ctaLabel: 'VIP',
          accentArgb: 0xFF10B981,
        ),
      );
      expect(ctrl.allCmsItems.any((e) => e.title == 'PRO VIP'), isTrue);
      ctrl.selectElement('CheckIn:Title');
      ctrl.bindCmsItemToSelection(ctrl.allCmsItems.last);
      expect(ctrl.overrideFor('CheckIn:Title').textOverride, 'PRO VIP');

      // 3) Studio Edition full 6-workbench Pro IDE verification at 360dp & 390dp
      if (!kIsUserEdition) {
        setPhoneViewport(tester, const Size(360, 780));
        await tester.pumpWidget(const BadGymApp());
        await tester.pumpAndSettle();

        if (!ctrl.enabled) {
          await tester.ensureVisible(
            find.byKey(const ValueKey('studio-toggle-button')),
          );
          await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
          await tester.pumpAndSettle();
        }

        final ideBtn = find.byKey(const ValueKey('toolbar-full-ide-btn'));
        await tester.ensureVisible(ideBtn);
        await tester.tap(ideBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('studio-pro-ide-dialog')),
          findsOneWidget,
        );

        // Workbench 0: Figma IDE Boolean Path Op & Spawn
        final boolOp = find.byKey(const ValueKey('ide-bool-op-2'));
        await tester.ensureVisible(boolOp);
        await tester.tap(boolOp);
        await tester.pumpAndSettle();
        final spawnBtn = find.byKey(const ValueKey('ide-bool-spawn-btn'));
        await tester.ensureVisible(spawnBtn);
        await tester.tap(spawnBtn);
        await tester.pumpAndSettle();
        expect(ctrl.shapes.any((s) => s.boolOpIndex == 2), isTrue);

        // Workbench 1: Framer Motion Spring Simulation
        final tab1 = find.byKey(const ValueKey('ide-workbench-tab-1'));
        await tester.ensureVisible(tab1);
        await tester.tap(tab1);
        await tester.pumpAndSettle();
        final springBtn = find.byKey(const ValueKey('ide-spring-test-btn'));
        await tester.ensureVisible(springBtn);
        await tester.tap(springBtn);
        await tester.pumpAndSettle();

        // Workbench 2: Spline 3D GPU Viewport & Shader MatCap selector
        final tab2 = find.byKey(const ValueKey('ide-workbench-tab-2'));
        await tester.ensureVisible(tab2);
        await tester.tap(tab2);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('ide-spline-3d-viewport')),
          findsOneWidget,
        );
        final shapeChip = find.byKey(const ValueKey('ide-spline-shape-0'));
        await tester.ensureVisible(shapeChip);
        await tester.tap(shapeChip);
        final matcapChip = find.byKey(const ValueKey('ide-spline-matcap-4'));
        await tester.ensureVisible(matcapChip);
        await tester.tap(matcapChip);
        await tester.pumpAndSettle();

        // Workbench 3: Adobe XD Flow & Repeat Grid
        final tab3 = find.byKey(const ValueKey('ide-workbench-tab-3'));
        await tester.ensureVisible(tab3);
        await tester.tap(tab3);
        await tester.pumpAndSettle();
        final repeatBtn = find.byKey(const ValueKey('ide-xd-repeat-grid-btn'));
        await tester.ensureVisible(repeatBtn);
        await tester.tap(repeatBtn);
        await tester.pumpAndSettle();

        // Workbench 4: Canva Fonts + Pinterest + fl_chart
        final tab4 = find.byKey(const ValueKey('ide-workbench-tab-4'));
        await tester.ensureVisible(tab4);
        await tester.tap(tab4);
        await tester.pumpAndSettle();
        final orbitronChip = find.byKey(
          const ValueKey('ide-font-chip-gf:Orbitron'),
        );
        await tester.ensureVisible(orbitronChip);
        await tester.tap(orbitronChip);
        await tester.pumpAndSettle();
        expect(
          ctrl
              .overrideFor(ctrl.textTargetFor(ctrl.selectedId ?? 'CheckIn'))
              .fontFamily,
          'gf:Orbitron',
        );

        // Workbench 5: AI Architect & OSS GitHub Directory
        final tab5 = find.byKey(const ValueKey('ide-workbench-tab-5'));
        await tester.ensureVisible(tab5);
        await tester.tap(tab5);
        await tester.pumpAndSettle();
        final aiGenBtn = find.byKey(const ValueKey('ide-ai-generate-btn'));
        await tester.ensureVisible(aiGenBtn);
        await tester.tap(aiGenBtn);
        await tester.pumpAndSettle();

        // Close IDE cleanly
        await tester.tap(find.byKey(const ValueKey('ide-close-btn')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('studio-pro-ide-dialog')),
          findsNothing,
        );

        // Launch via Pro Drawer expand button at 390dp
        setPhoneViewport(tester, const Size(390, 844));
        await tester.pumpAndSettle();
        if (!ctrl.proToolsPanelOpen) {
          ctrl.toggleProToolsPanel();
          await tester.pumpAndSettle();
        }
        final expandBtn = find.byKey(
          const ValueKey('pro-tools-expand-ide-btn'),
        );
        await tester.ensureVisible(expandBtn);
        await tester.tap(expandBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('studio-pro-ide-dialog')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey('ide-close-btn')));
        await tester.pumpAndSettle();
      }

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      if (ctrl.enabled) ctrl.toggleEnabled();
      ctrl.resetAll();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b265 Editable backdrop curves/veil, KPIStageBg, sharp corner clip, GoogleFonts propagation, mini resize & live asset sync',
    (tester) async {
      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (ctrl.enabled) ctrl.toggleEnabled();

      // 1) Editable backdrop curves + veil opacity + convert to movable wave layers
      ctrl.setBackdropVeilOpacity(0.0);
      ctrl.setBackdropWaveOpacity(0.55);
      final waves = ctrl.convertBackdropWavesToEditableLayers();
      expect(waves.length, 2);
      expect(waves.every((s) => s.zLayer < 0 && s.kind.name == 'wave'), isTrue);
      expect(ctrl.backdropWavesVisible, isFalse);

      final roundTripJson = ctrl.exportJson();
      ctrl.resetAll();
      expect(ctrl.importSpecJson(roundTripJson), isTrue);
      expect(ctrl.backdropWavesVisible, isFalse);
      expect(ctrl.backdropWaveOpacity, closeTo(0.55, 0.02));
      expect(ctrl.backdropVeilOpacity, closeTo(0.0, 0.02));

      // 2) Glass/frost transparency modulation + expanded KPI text/font propagation
      ctrl.updateElement(
        'CheckIn',
        ctrl.overrideFor('CheckIn').copyWith(frostBlur: 18.0),
      );
      expect(ctrl.surfaceAlphaFor('CheckIn'), lessThan(0.85));
      ctrl.updateElement(
        'CheckIn',
        ctrl.overrideFor('CheckIn').copyWith(glassOpacity: 0.25),
      );
      expect(ctrl.surfaceAlphaFor('CheckIn'), closeTo(0.25, 0.01));

      ctrl.applyFontToTarget('KPIStats', 'gf:Orbitron');
      expect(ctrl.overrideFor('Attend:Offer').fontFamily, 'gf:Orbitron');
      expect(ctrl.overrideFor('Workout:Offer').fontFamily, 'gf:Orbitron');
      expect(ctrl.overrideFor('PayKPI:Offer').fontFamily, 'gf:Orbitron');
      expect(ctrl.overrideFor('Body:Offer').fontFamily, 'gf:Orbitron');
      ctrl.setDashboardFontFamily('gf:Orbitron');
      expect(
        ctrl
            .resolveDashboardTextStyle(const TextStyle(fontSize: 12))
            .fontFamily,
        'Orbitron',
      );

      // 3) Compact toolbar & floating panel resize limits (104x46 & 136x84)
      ctrl.resizeToolBarBy(const Offset(-900, -900));
      expect(ctrl.toolBarSize!.width, 104.0);
      expect(ctrl.toolBarSize!.height, 46.0);
      ctrl.resizePanelBy(const Offset(-900, -900));
      expect(ctrl.panelSize!.width, 136.0);
      expect(ctrl.panelSize!.height, 84.0);

      // 4) Live Sync embedded custom image round-trip (zero GitHub rebuild asset transfer)
      await tester.runAsync(() async {
        final tmpDir = Directory.systemTemp.createTempSync('b265_sync_');
        final fakeImg = File('${tmpDir.path}/custom_wall.png')
          ..writeAsBytesSync(const [137, 80, 78, 71, 13, 10, 26, 10, 0, 1, 2]);
        ctrl.setDashboardBgImagePath(fakeImg.path);
        final pkgJson = await ctrl.exportLiveSyncPackageJson();
        expect(pkgJson.contains('"embeddedAssets"'), isTrue);

        ctrl.resetAll();
        try {
          fakeImg.deleteSync();
        } catch (_) {}
        expect(ctrl.importSpecJson(pkgJson), isTrue);
        expect(ctrl.dashboardBgImage, isNotNull);
        expect(File(ctrl.dashboardBgImage!).existsSync(), isTrue);
        try {
          tmpDir.deleteSync(recursive: true);
        } catch (_) {}
      });

      // 5) Studio UI checks: Drag Bar Push All pill, Layers backdrop/KPIStageBg controls,
      // hiding KPIStats:StageBg removes outer tray box, ProTools DashboardBg smart fallback
      if (!kIsUserEdition) {
        ctrl.resetAll();
        setPhoneViewport(tester, const Size(360, 780));
        await tester.pumpWidget(const BadGymApp());
        await tester.pumpAndSettle();

        if (!ctrl.enabled) {
          await tester.ensureVisible(
            find.byKey(const ValueKey('studio-toggle-button')),
          );
          await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
          await tester.pumpAndSettle();
        }

        expect(
          find.byKey(const ValueKey('toolbar-push-all-btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('kpi-advertiser-stage')),
          findsOneWidget,
        );

        ctrl.toggleLayersPanel();
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('layers-toggle-waves-btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('layers-split-waves-btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('layers-kpi-stage-bg-btn')),
          findsOneWidget,
        );

        // Hiding KPIStats:StageBg removes outer tray container while keeping 4 tiles intact
        ctrl.updateElement(
          'KPIStats:StageBg',
          ctrl.overrideFor('KPIStats:StageBg').copyWith(hidden: true),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('kpi-advertiser-stage')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('metric-attendance-menu')),
          findsOneWidget,
        );

        // Select DashboardBg then open ProTools -> smartly targets PassFrame
        ctrl.toggleLayersPanel();
        await tester.pumpAndSettle();
        ctrl.selectElement(LayoutDebugController.canvasBgId);
        ctrl.toggleProToolsPanel();
        await tester.pumpAndSettle();
        expect(find.textContaining('PassFrame'), findsWidgets);
      }

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      if (ctrl.enabled) ctrl.toggleEnabled();
      ctrl.resetAll();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b266 Canva Adjust/Filters matrix, Video Overlay, Layers Overlapping & Multi-Format Export Sheet',
    (WidgetTester tester) async {
      // 1. Pure GPU 4x5 color matrix checks (shared across Studio + User)
      expect(buildCanvaColorMatrix(), isNull);
      final noirMat = buildCanvaColorMatrix(filterPreset: 'Noir');
      expect(noirMat, isNotNull);
      expect(noirMat!.length, 20);
      final cherryMat = buildCanvaColorMatrix(
        filterPreset: 'Cherry',
        brightness: 0.15,
        contrast: 0.25,
        invert: true,
      );
      expect(cherryMat, isNotNull);
      expect(cherryMat!.length, 20);

      // 2. ElementOverride & StudioImageLayer JSON round-trip with Adjust/Filter/Video fields
      const ov = ElementOverride(
        imgBrightness: 0.22,
        imgContrast: -0.15,
        imgSaturation: 0.35,
        imgTemperature: -0.18,
        imgVignette: 0.42,
        imgInvert: true,
        imgFilterPreset: 'Outrun',
        videoOverlayPreset: 'neon_pulse',
        videoOpacity: 0.72,
        videoClipInside: false,
      );
      final decodedOv = ElementOverride.fromJson(ov.toJson());
      expect(decodedOv.imgBrightness, closeTo(0.22, 0.001));
      expect(decodedOv.imgContrast, closeTo(-0.15, 0.001));
      expect(decodedOv.imgSaturation, closeTo(0.35, 0.001));
      expect(decodedOv.imgTemperature, closeTo(-0.18, 0.001));
      expect(decodedOv.imgVignette, closeTo(0.42, 0.001));
      expect(decodedOv.imgInvert, isTrue);
      expect(decodedOv.imgFilterPreset, 'Outrun');
      expect(decodedOv.videoOverlayPreset, 'neon_pulse');
      expect(decodedOv.videoOpacity, closeTo(0.72, 0.001));
      expect(decodedOv.videoClipInside, isFalse);

      const layer = StudioImageLayer(
        id: 'layer-canva-1',
        source: 'assets/material_pack/inbox/PulseVault/01_gold_crown.png',
        brightness: 0.12,
        contrast: 0.18,
        saturation: -0.25,
        temperature: 0.30,
        vignette: 0.50,
        invert: true,
        filterPreset: 'Bali',
      );
      final decodedLayer = StudioImageLayer.fromJson(layer.toJson());
      expect(decodedLayer.brightness, closeTo(0.12, 0.001));
      expect(decodedLayer.contrast, closeTo(0.18, 0.001));
      expect(decodedLayer.saturation, closeTo(-0.25, 0.001));
      expect(decodedLayer.temperature, closeTo(0.30, 0.001));
      expect(decodedLayer.vignette, closeTo(0.50, 0.001));
      expect(decodedLayer.invert, isTrue);
      expect(decodedLayer.filterPreset, 'Bali');

      // 3. Render live MemberDashboardScreen at 360x780 & test Studio Canva panels
      setPhoneViewport(tester, const Size(360, 780));
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      if (!kIsUserEdition) {
        if (!ctrl.enabled) {
          await tester.ensureVisible(
            find.byKey(const ValueKey('studio-toggle-button')),
          );
          await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
          await tester.pumpAndSettle();
        }
        ctrl.selectElement('CheckIn');
        await tester.pumpAndSettle();

        // Layers drawer: verify Overlapping filter (layers-filter-5) & quick style actions
        ctrl.toggleLayersPanel();
        await tester.pumpAndSettle();
        final overlapChip = find.byKey(const ValueKey('layers-filter-5'));
        expect(overlapChip, findsOneWidget);
        await tester.ensureVisible(overlapChip);
        await tester.tap(overlapChip);
        await tester.pumpAndSettle();
        ctrl.toggleLayersPanel();
        await tester.pumpAndSettle();

        // Open Inspector & switch to Img/Anim tab -> verify Canva Adjust/Filters + Video Overlay
        if (!ctrl.panelExpanded) ctrl.togglePanel();
        await tester.pumpAndSettle();
        final imgTab = find.text('Img/Anim');
        await tester.ensureVisible(imgTab);
        await tester.tap(imgTab);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('inspector-canva-adjust-section')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('inspector-canva-video-section')),
          findsOneWidget,
        );

        final noirChip = find.byKey(const ValueKey('canva-filter-Noir'));
        await tester.ensureVisible(noirChip);
        await tester.tap(noirChip);
        await tester.pump();
        expect(ctrl.overrideFor('CheckIn').imgFilterPreset, 'Noir');

        final pulseChip = find.byKey(
          const ValueKey('video-overlay-neon_pulse'),
        );
        await tester.ensureVisible(pulseChip);
        await tester.tap(pulseChip);
        await tester.pump();
        expect(ctrl.overrideFor('CheckIn').videoOverlayPreset, 'neon_pulse');

        // Clear video overlay cleanly before Export dialog test
        final vidOffChip = find.byKey(const ValueKey('video-overlay-off'));
        await tester.ensureVisible(vidOffChip);
        await tester.tap(vidOffChip);
        await tester.pump();
        if (ctrl.panelExpanded) ctrl.togglePanel();
        await tester.pumpAndSettle();

        // Drag Bar -> Export -> Canva Export & Multi-Format Render sheet
        final exportPill = find.byKey(const ValueKey('toolbar-export-btn'));
        await tester.ensureVisible(exportPill);
        await tester.tap(exportPill);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('studio-canva-export-dialog')),
          findsOneWidget,
        );
        for (final fmt in const ['png', 'jpg', 'webp', 'gif', 'mp4']) {
          expect(find.byKey(ValueKey('export-fmt-$fmt')), findsOneWidget);
        }
        await tester.tap(find.byKey(const ValueKey('export-fmt-mp4')));
        await tester.pumpAndSettle();
        expect(find.text('Download MP4'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await tester.pumpAndSettle();

        if (ctrl.enabled) ctrl.toggleEnabled();
      }

      ctrl.resetAll();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b267 Parent-card clip zoom on Attend:Art, KPIStats:StageBg discovery, unobstructed bottom-right resize, layer del & FleetSync status',
    (WidgetTester tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      // Live footer renders reactive FleetSync InkWell cleanly without overflow
      expect(
        find.byKey(const ValueKey('footer-live-sync-status')),
        findsOneWidget,
      );

      if (!kIsUserEdition) {
        if (!ctrl.enabled) {
          await tester.ensureVisible(
            find.byKey(const ValueKey('studio-toggle-button')),
          );
          await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
          await tester.pumpAndSettle();
        }

        // KPIStats:StageBg is registered and selectable
        expect(ctrl.registeredIds.contains('KPIStats:StageBg'), isTrue);

        // Select Attend:Art with Clip:IN + imgScale=1.8 -> no sub-box clip error & outer Attend owns clip
        ctrl.selectElement('Attend:Art', openPanel: true);
        ctrl.setSyncedClipContent(['Attend:Art'], true);
        ctrl.updateElement(
          'Attend:Art',
          ctrl.overrideFor('Attend:Art').copyWith(imgScale: 1.8),
        );
        await tester.pumpAndSettle();

        // Properties stays cleanly above bottom AI/Show Tools dock when toolbar hidden
        if (!ctrl.toolBarHidden) ctrl.toggleToolBarHidden();
        await tester.pumpAndSettle();
        final panelFinder = find.byKey(
          const ValueKey('studio-inspector-panel'),
        );
        final dockFinder = find.byKey(const ValueKey('hiddenbar-ai-button'));
        expect(panelFinder, findsOneWidget);
        expect(dockFinder, findsOneWidget);
        final panelRectBefore = tester.getRect(panelFinder);
        final dockRect = tester.getRect(dockFinder);
        expect(panelRectBefore.bottom, lessThanOrEqualTo(dockRect.top + 2.0));

        // Bottom-right resize handle expands/shrinks cleanly (non-inverted)
        await tester.drag(
          find.byKey(const ValueKey('panel-resize-handle')),
          const Offset(0, -40),
        );
        await tester.pumpAndSettle();
        final panelRectResized = tester.getRect(panelFinder);
        expect(panelRectResized.height, lessThan(panelRectBefore.height));
        ctrl.resetPanelGeometry();
        await tester.pumpAndSettle();

        // Parent breadcrumb jumps Attend:Art -> Attend -> KPIStats:StageBg
        await tester.tap(find.byKey(const ValueKey('quick-select-parent-btn')));
        await tester.pumpAndSettle();
        expect(ctrl.selectedId, 'Attend');
        await tester.tap(find.byKey(const ValueKey('quick-select-parent-btn')));
        await tester.pumpAndSettle();
        expect(ctrl.selectedId, 'KPIStats:StageBg');

        // Re-select Attend, open inline Layer Tree, verify per-layer delete works
        ctrl.selectElement('Attend', openPanel: true);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('quick-layer-tree-toggle')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('layer-del-Attend:Art')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey('layer-del-Attend:Art')));
        await tester.pumpAndSettle();
        expect(ctrl.overrideFor('Attend:Art').hidden, isTrue);

        if (ctrl.toolBarHidden) ctrl.toggleToolBarHidden();
        if (ctrl.enabled) ctrl.toggleEnabled();
      }

      ctrl.resetAll();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b268 9-Image Visual Systems: Liquid Glass Recipes, 5x5 Mosaic, Leaf Banner Flares, Water-Drop Login, Red/Blue Mirror Tones & Shapes',
    (WidgetTester tester) async {
      // 1. Shade catalog preserves exact 10 families / 260 shades contract
      expect(kStudioShadeFamilies.length, 10);
      final totalShades = kStudioShadeFamilies.fold<int>(
        0,
        (acc, fam) => acc + fam.shades.length,
      );
      expect(totalShades, 260);
      expect(kLiquidGlassSurfaceRecipes.length, 12);
      expect(kReferenceToneSwatches.length, 21);

      // 2. ElementOverride round-trip preserves secondaryShadowColorValue, cornerFlares & mosaicTiles
      const ovOrig = ElementOverride(
        secondaryShadowColorValue: 0x880EA5E9,
        cornerFlares: true,
        mosaicTiles: true,
        rTL: 26.0,
        rTR: 2.0,
        rBR: 26.0,
        rBL: 2.0,
      );
      final ovDecoded = ElementOverride.fromJson(ovOrig.toJson());
      expect(ovDecoded.secondaryShadowColorValue, 0x880EA5E9);
      expect(ovDecoded.cornerFlares, isTrue);
      expect(ovDecoded.mosaicTiles, isTrue);
      expect(ovDecoded.rTL, 26.0);
      expect(ovDecoded.rTR, 2.0);

      // 3. Pump app at 360x780 and cycle all 10 new 9-image themes cleanly
      setPhoneViewport(tester, const Size(360, 780));
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      const newThemeNames = <String>[
        'Liquid Glass UI Kit',
        'Emerald Frosted Mosaic 5x5',
        'Frosted Cyan Mosaic Pattern',
        'Leaf Banner Azure Glass',
        'Leaf Banner Crimson Tangerine',
        'Recenter Mint Soft Deck',
        'Water-Drop Crystal Login',
        'Red Tone Velvet Mirror',
        '30 Shades of Blue Luxury',
        'Blue Tone Crystal Mirror',
      ];
      for (final name in newThemeNames) {
        final theme = kAllBuiltinDesignThemes.firstWhere((t) => t.name == name);
        ctrl.applyDesignTheme(theme);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Theme $name threw');
      }

      // 4. Add & verify the 3 new drawable vector shape kinds
      final leaf = ctrl.addShape(StudioShapeKind.leafBanner);
      final splash = ctrl.addShape(StudioShapeKind.waterSplash);
      final mosaic = ctrl.addShape(StudioShapeKind.mosaicTile);
      await tester.pump();
      expect(leaf.kind, StudioShapeKind.leafBanner);
      expect(splash.kind, StudioShapeKind.waterSplash);
      expect(mosaic.kind, StudioShapeKind.mosaicTile);
      expect(tester.takeException(), isNull);

      // 5. In Studio edition, test Liquid Recipes + Leaf 26/2 + Corner Flares + 5x5 Mosaic in Box/BG
      if (!kIsUserEdition) {
        if (!ctrl.enabled) {
          await tester.ensureVisible(
            find.byKey(const ValueKey('studio-toggle-button')),
          );
          await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
          await tester.pumpAndSettle();
        }
        ctrl.selectElement('Attend', openPanel: true);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Box/BG'));
        await tester.pumpAndSettle();

        final recipeBtn = find.byKey(
          const ValueKey('liquid-recipe-Surface 01 Peach'),
        );
        await tester.ensureVisible(recipeBtn);
        await tester.tap(recipeBtn);
        await tester.pumpAndSettle();
        expect(ctrl.overrideFor('Attend').bgColorValue, 0xFFFFC46B);
        expect(ctrl.overrideFor('Attend').frostBlur, 14.0);

        final leafBtn = find.byKey(const ValueKey('boxbg-corner-leaf'));
        await tester.ensureVisible(leafBtn);
        await tester.tap(leafBtn);
        await tester.pumpAndSettle();
        expect(ctrl.overrideFor('Attend').rTL, 26.0);
        expect(ctrl.overrideFor('Attend').rTR, 2.0);

        final flaresBtn = find.byKey(const ValueKey('boxbg-corner-flares-btn'));
        await tester.ensureVisible(flaresBtn);
        await tester.tap(flaresBtn);
        await tester.pumpAndSettle();
        expect(ctrl.overrideFor('Attend').cornerFlares, isTrue);

        final mosaicBtn = find.byKey(const ValueKey('boxbg-mosaic-tiles-btn'));
        await tester.ensureVisible(mosaicBtn);
        await tester.tap(mosaicBtn);
        await tester.pumpAndSettle();
        expect(ctrl.overrideFor('Attend').mosaicTiles, isTrue);
      }

      ctrl.resetAll();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b269 Visual Ref Kits Toolbar & Sub-Studio: 9 real image cards, 30 Blue Luxury shades, 5x5 Mosaic mode, Leaf Banners & Box/BG wiring',
    (WidgetTester tester) async {
      // 1. Complete 9-kit visual catalog invariants (Studio + User)
      expect(kOwnerRefKits9.length, 9);
      expect(kThirtyShadesOfBlue.length, 30);
      expect(kThirtyShadesOfBlue.first.code, '01');
      expect(kThirtyShadesOfBlue.first.name, 'NAVY BLUE');
      expect(kThirtyShadesOfBlue.last.code, '30');
      expect(kThirtyShadesOfBlue.last.name, 'SLATE BLUE');
      expect(kGreenMosaicTiles25.length, 25);
      expect(kLeafBannerVariants6.length, 6);
      expect(kRedTonePalette.length, 6);
      expect(kBlueTonePalette.length, 6);
      expect(kRecenterDeckCards.length, 3);

      setPhoneViewport(tester, const Size(360, 780));
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      if (!kIsUserEdition) {
        if (!ctrl.enabled) {
          await tester.ensureVisible(
            find.byKey(const ValueKey('studio-toggle-button')),
          );
          await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
          await tester.pumpAndSettle();
        }

        // Main bottom Studio Toolbar exposes prominent Ref Kits image button
        final tbBtn = find.byKey(const ValueKey('toolbar-ref-kits-btn'));
        await tester.ensureVisible(tbBtn);
        await tester.tap(tbBtn);
        await tester.pumpAndSettle();
        expect(ctrl.refKitsPanelOpen, isTrue);

        // Card 0 (Liquid Glass) -> tap Surface 01 -> Copy Style
        await tester.tap(find.byKey(const ValueKey('ref-kit-card-0')));
        await tester.pumpAndSettle();
        final surf0 = find.byKey(const ValueKey('ref-liquid-surface-0'));
        await tester.ensureVisible(surf0);
        await tester.tap(surf0);
        await tester.pumpAndSettle();
        expect(ctrl.overrideFor('Attend').bgColorValue, 0xFFFFC46B);
        final copyBtn = find.byKey(const ValueKey('ref-kit-copy-style-btn'));
        await tester.ensureVisible(copyBtn);
        await tester.tap(copyBtn);
        await tester.pumpAndSettle();
        expect(ctrl.canPasteStyle, isTrue);

        // Card 1 (Green 5x5 Mosaic) -> toggle Attached/Individual -> tap R2C2 (#68C900)
        final card1 = find.byKey(const ValueKey('ref-kit-card-1'));
        await tester.ensureVisible(card1);
        await tester.tap(card1);
        await tester.pumpAndSettle();
        final mosaicModeBtn = find.byKey(const ValueKey('mosaic-mode-toggle'));
        await tester.ensureVisible(mosaicModeBtn);
        await tester.tap(mosaicModeBtn);
        await tester.pumpAndSettle();
        final tile12 = find.byKey(const ValueKey('mosaic-tile-12'));
        await tester.ensureVisible(tile12);
        await tester.tap(tile12);
        await tester.pumpAndSettle();
        expect(ctrl.overrideFor('Attend').bgGradientMidValue, 0xFF68C900);

        // Card 2 (Leaf Banners) -> tap Tangerine Orange (index 3) -> +Add Leaf Card
        final card2 = find.byKey(const ValueKey('ref-kit-card-2'));
        await tester.ensureVisible(card2);
        await tester.tap(card2);
        await tester.pumpAndSettle();
        final leaf3 = find.byKey(const ValueKey('leaf-variant-3'));
        await tester.ensureVisible(leaf3);
        await tester.tap(leaf3);
        await tester.pumpAndSettle();
        expect(ctrl.overrideFor('Attend').rTL, 26.0);
        expect(ctrl.overrideFor('Attend').rTR, 2.0);
        expect(ctrl.overrideFor('Attend').cornerFlares, isTrue);
        final addCardBtn = find.byKey(const ValueKey('ref-kit-add-card-btn'));
        await tester.ensureVisible(addCardBtn);
        await tester.tap(addCardBtn);
        await tester.pumpAndSettle();
        expect(
          ctrl.shapes.any((s) => s.kind == StudioShapeKind.leafBanner),
          isTrue,
        );

        // Card 7 (30 Shades of Blue Luxury) -> tap 30 SLATE BLUE (#334F79) on Attend
        ctrl.selectElement('Attend', openPanel: false);
        ctrl.selectRefKit(7, openDrawer: true);
        await tester.pumpAndSettle();
        final slate30 = find.byKey(const ValueKey('blue-30-30'));
        await tester.ensureVisible(slate30);
        await tester.tap(slate30);
        await tester.pumpAndSettle();
        expect(ctrl.overrideFor('Attend').bgColorValue, 0xFF334F79);

        // Component Box/BG inspector also embeds the Ref Visuals 9 strip & button
        ctrl.selectElement('Attend', openPanel: true);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Box/BG'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('boxbg-open-refkits-btn')),
          findsOneWidget,
        );
      }

      ctrl.resetAll();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b270 Studio->User Parity Renderer: StudioRuntimeElementShell & Shapes preserve borders, text gradients, asym corners, flares, mosaic & mirror glow in User Edition',
    (WidgetTester tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();

      // Apply Studio overrides mimicking Screenshot 2 (CHECK-IN gradient, Freeze blue border, asymmetric corners, flares & shapes)
      ctrl.updateElement(
        'CheckIn:Title',
        const ElementOverride(
          textColorValue: 0xFF00C853,
          textGradientValue: 0xFF00B4FF,
          textUnderline: true,
        ),
      );
      ctrl.updateElement(
        'Freeze',
        const ElementOverride(
          borderColorValue: 0xFF2563EB,
          borderWidth: 1.8,
          rTL: 26.0,
          rTR: 2.0,
          rBR: 26.0,
          rBL: 2.0,
          cornerFlares: true,
          mosaicTiles: true,
          secondaryShadowColorValue: 0x882563EB,
          shadowBlur: 18.0,
        ),
      );
      final leafShape = ctrl.addShape(StudioShapeKind.leafBanner);
      expect(leafShape.kind, StudioShapeKind.leafBanner);

      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Directly mount StudioRuntimeElementShell + StudioRuntimeFrontShapesOverlay
      // (backing User Edition's DebugBoundsTag & DebugInspectorOverlay) and verify
      // gradient ShaderMask, border Decoration, Mosaic/Flares CustomPaint, and shapes render cleanly.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                StudioRuntimeElementShell(
                  label: 'CheckIn:Title',
                  child: const Text('CHECK-IN'),
                ),
                StudioRuntimeElementShell(
                  label: 'Freeze',
                  radius: 14,
                  child: const SizedBox(width: 140, height: 64),
                ),
                const StudioRuntimeFrontShapesOverlay(),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ShaderMask), findsOneWidget);
      expect(
        find.byKey(ValueKey('canvas-shape-${leafShape.id}')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      ctrl.resetAll();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
