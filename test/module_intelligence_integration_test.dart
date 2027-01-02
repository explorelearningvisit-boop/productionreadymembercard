import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/data/dashboard_navigation.dart';
import 'package:bad_gym_member_intelligence/data/gym_activity_store.dart';
import 'package:bad_gym_member_intelligence/main.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_controller.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_menu_presets.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_models.dart';

void main() {
  testWidgets(
    'All horizontal modules, vertical rail sub-options, and interactive reference widgets work without errors',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() async {
        await tester.binding.setSurfaceSize(null);
        LayoutDebugController.instance.resetAll();
      });

      GymActivityStore.instance.resetDemoState();
      await tester.pumpWidget(const BadGymApp(userEdition: true));
      await tester.pumpAndSettle();

      // 1. Payment module + new vertical rail options & action buttons
      await tester.tap(find.byKey(const ValueKey('metric-payment')));
      await tester.pumpAndSettle();
      expect(find.text('Due Amount'), findsOneWidget);
      expect(find.text('Bad Nutrition Labs — 100% Whey'), findsOneWidget);

      // Tap Receipt modal button
      await tester.tap(find.byKey(const ValueKey('payment-action-receipt')));
      await tester.pumpAndSettle();
      expect(find.text('Payment Receipt Preview'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // Tap View Due -> jumps to Due & Invoices
      await tester.tap(find.byKey(const ValueKey('payment-action-view-due')));
      await tester.pumpAndSettle();
      expect(find.text('Due & Invoices'), findsOneWidget);

      // Tap Payment Trend in vertical rail
      await tester.tap(
        find.byKey(
          ValueKey(DashboardNavigation.keyFor(DashboardModule.payment, 1)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Payment Trend'), findsOneWidget);
      expect(find.text('Jan – Oct 2026 Wave'), findsOneWidget);
      expect(find.text('Jul • ₹2,000'), findsOneWidget);

      // 2. Workout module + view switcher + interactive Daily Minutes log + Monthly Pattern
      await tester.tap(find.byKey(const ValueKey('metric-workout')));
      await tester.pumpAndSettle();
      expect(find.text('Daily Workout Trend'), findsOneWidget);
      expect(
        find.text('Keep Pushing! Your Effort is Paying Off'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('workout-view-trend')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('workout-view-pattern')));
      await tester.pumpAndSettle();

      // Open Daily Log (index 2) and tap Day 16 low chip
      await tester.tap(
        find.byKey(
          ValueKey(DashboardNavigation.keyFor(DashboardModule.workout, 2)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('workout-day-chip-16')),
        120,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('workout-day-chip-16')));
      await tester.pumpAndSettle();
      expect(find.text('16 Oct Session • 12 min'), findsOneWidget);

      // Open Monthly Pattern (index 3)
      await tester.tap(
        find.byKey(
          ValueKey(DashboardNavigation.keyFor(DashboardModule.workout, 3)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Monthly Pattern (This Year)'), findsOneWidget);
      expect(find.text('256.0 hr'), findsOneWidget);

      // 3. Body module + Body Composition + Strength + Fitness Assessment tests
      await tester.tap(find.byKey(const ValueKey('metric-body')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(
          ValueKey(DashboardNavigation.keyFor(DashboardModule.body, 0)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Transformation Journey'), findsOneWidget);
      expect(find.text('61%'), findsOneWidget);

      // Body Composition metric switch
      await tester.tap(
        find.byKey(
          ValueKey(DashboardNavigation.keyFor(DashboardModule.body, 2)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('body-comp-metric-Muscle')));
      await tester.pumpAndSettle();
      expect(find.text('Body Composition • 57.2 kg'), findsOneWidget);

      // Strength Progress (index 6)
      await tester.tap(
        find.byKey(
          ValueKey(DashboardNavigation.keyFor(DashboardModule.body, 6)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Bench Press'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('strength-filter-Legs')));
      await tester.pumpAndSettle();
      expect(find.text('Barbell Back Squat'), findsOneWidget);

      // Fitness Assessment (index 7)
      await tester.tap(
        find.byKey(
          ValueKey(DashboardNavigation.keyFor(DashboardModule.body, 7)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Push-up'), findsOneWidget);
      expect(find.text('1 km Run'), findsOneWidget);
      expect(find.text('Conditioning Score: 82 / 100'), findsOneWidget);

      // Body Insights (index 1)
      await tester.tap(
        find.byKey(
          ValueKey(DashboardNavigation.keyFor(DashboardModule.body, 1)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('AI Insight'), findsOneWidget);

      // 4. Attendance Trend (index 4)
      await tester.tap(find.byKey(const ValueKey('metric-attendance')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(
          ValueKey(DashboardNavigation.keyFor(DashboardModule.attendance, 4)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Best'), findsOneWidget);
      expect(find.text('97%'), findsOneWidget);
      expect(find.text('Great Attendance! Stay Consistent'), findsOneWidget);

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'All 6 new reference themes & menu presets apply cleanly without overflow on 320x560',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 560));
      final ctrl = LayoutDebugController.instance..resetAll();
      addTearDown(() async {
        await tester.binding.setSurfaceSize(null);
        ctrl.resetAll();
      });

      const themeNames = <String>[
        'Golden Attendance Glow',
        'Sky Cobalt Analytics',
        'Mint Emerald Payment',
        'Violet Transformation Pro',
        'Ice Mint Analytics',
        'Pearl Teal Intelligence',
      ];
      const presetIds = <String>[
        'amber_attendance_glow',
        'cobalt_workout_frost',
        'mint_payment_glass',
        'lavender_pro_rail',
        'ice_mint_analytics',
        'pearl_teal_pro',
      ];

      await tester.pumpWidget(const BadGymApp(userEdition: true));
      await tester.pumpAndSettle();

      for (var i = 0; i < themeNames.length; i++) {
        final theme = kAllBuiltinDesignThemes.firstWhere(
          (t) => t.name == themeNames[i],
        );
        final preset = kStudioMenuPresets.firstWhere(
          (p) => p.id == presetIds[i],
        );
        ctrl.applyDesignTheme(theme);
        ctrl.applyMenuPreset(preset);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
        expect(ctrl.effectiveDesignTheme.name, themeNames[i]);
        expect(ctrl.activeMenuPresetId, presetIds[i]);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'v320 rail auto-hide toggle collapses/expands rail and Attend:Wave can be hidden via Position Layers',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      final ctrl = LayoutDebugController.instance..resetAll();
      addTearDown(() async {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        ctrl.resetAll();
      });

      await tester.pumpWidget(const BadGymApp(userEdition: false));
      await tester.pumpAndSettle();

      // 1. Auto-hide toggle collapses vertical rail into slim symbol strip & expands back.
      expect(
        find.byKey(const ValueKey('rail-collapsed-expand-strip')),
        findsNothing,
      );
      await tester.tap(find.byKey(const ValueKey('rail-autohide-toggle')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('rail-collapsed-expand-strip')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('rail-collapsed-expand-strip')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('rail-collapsed-expand-strip')),
        findsNothing,
      );

      // 2. KPI :Wave backdrop layer is discoverable and hideable/deletable in Studio Position Layers.
      if (!ctrl.enabled) ctrl.toggleEnabled();
      ctrl.selectElement('Attend', openPanel: true);
      if (!ctrl.positionPanelOpen) ctrl.togglePositionPanel();
      await tester.pumpAndSettle();

      final stackIds = ctrl
          .componentLayerStackFor('Attend')
          .map((e) => e.id)
          .toList();
      expect(stackIds, contains('Attend:Wave'));

      await tester.tap(find.byKey(const ValueKey('canva-pos-tab-layers')));
      await tester.pumpAndSettle();

      final delWave = find.byKey(const ValueKey('canva-layer-del-Attend:Wave'));
      expect(delWave, findsOneWidget);
      await tester.ensureVisible(delWave);
      await tester.tap(delWave);
      await tester.pumpAndSettle();
      expect(ctrl.overrideFor('Attend:Wave').hidden, isTrue);

      ctrl.toggleEnabled();
      expect(tester.takeException(), isNull);
    },
  );
}
