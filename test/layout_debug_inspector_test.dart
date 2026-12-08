import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/main.dart';
import 'package:bad_gym_member_intelligence/widgets/layout_debug_inspector.dart';

void main() {
  tearDown(() {
    final ctrl = LayoutDebugController.instance;
    if (ctrl.enabled) ctrl.toggleEnabled();
    ctrl.resetAll();
  });

  testWidgets(
    'Figma debug mode toggles bounds, grid, and live tuner without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();

      expect(find.text('DBG'), findsOneWidget);
      expect(find.text('Grid:ON'), findsNothing);

      await tester.tap(find.text('DBG'));
      await tester.pump();
      await tester.pump();

      expect(find.text('DBG:ON'), findsOneWidget);
      expect(find.text('Grid:ON'), findsOneWidget);
      expect(find.text('Box:ON'), findsOneWidget);
      expect(find.text('Tune'), findsOneWidget);

      // Component size tags should be visible.
      expect(find.textContaining('CheckIn '), findsOneWidget);
      expect(find.textContaining('Freeze '), findsOneWidget);
      expect(find.textContaining('Pay+Promo '), findsOneWidget);
      expect(find.textContaining('Progress '), findsOneWidget);
      expect(find.textContaining('Attend '), findsOneWidget);
      expect(find.textContaining('PerfAd '), findsOneWidget);
      expect(find.textContaining('Rail '), findsOneWidget);
      expect(find.textContaining('RailAd '), findsOneWidget);
      expect(find.textContaining('Workspace '), findsOneWidget);

      // Open live tuner panel and adjust values via controller.
      await tester.tap(find.text('Tune'));
      await tester.pump();
      expect(find.text('Live Layout Tuner'), findsOneWidget);

      final captured = <FlutterErrorDetails>[];
      final prevOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        captured.add(details);
      };
      try {
        LayoutDebugController.instance.update(
          fontScale: 1.15,
          borderWidthDelta: 1.0,
          radiusDelta: 4.0,
          graphicScale: 1.25,
          graphicOffsetX: 6.0,
          graphicOffsetY: -6.0,
          animSpeed: 2.0,
          topStripHeightDelta: 12.0,
          railWidthDelta: 8.0,
        );
        await tester.pump();
        await tester.pump();

        // Toggle off restores normal clean UI.
        await tester.tap(find.text('DBG:ON'));
        await tester.pump();
      } finally {
        FlutterError.onError = prevOnError;
      }
      expect(find.text('DBG'), findsOneWidget);
      expect(find.text('Live Layout Tuner'), findsNothing);
      expect(
        captured,
        isEmpty,
        reason: captured.map((e) => e.toString()).join('\n---\n'),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
