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

      // Verify PaymentShakerPromoBanner renders only one promo cutout (no duplicate).
      expect(
        find.byKey(
          const ValueKey(
            'pop-assets/material_pack/inbox/PulseVault/upi_phone_coins_cutout.png',
          ),
        ),
        findsOneWidget,
      );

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

      // Select an element in studio mode and edit text, image, animation, and position.
      LayoutDebugController.instance.selectElement('Info');
      await tester.pump();
      expect(find.text('Move/Size'), findsOneWidget);
      expect(find.text('Text'), findsOneWidget);
      expect(find.text('Border'), findsOneWidget);
      expect(find.text('Img/Anim'), findsOneWidget);

      LayoutDebugController.instance.updateElement(
        'Info',
        const ElementOverride(
          dx: 8.0,
          dy: -4.0,
          scale: 1.08,
          textOverride: 'Ashwani Pro',
          animType: DebugAnimType.pulse,
          animSpeed: 1.5,
        ),
      );
      await tester.pump();
      expect(find.text('Ashwani Pro'), findsOneWidget);

      // Test asset swap & removal on PromoGfx.
      LayoutDebugController.instance.applyImageToElement(
        'PromoGfx',
        'assets/material_pack/inbox/PulseVault/04_purple_shaker.webp',
      );
      await tester.pump();
      expect(
        find.byKey(
          const ValueKey(
            'pop-assets/material_pack/inbox/PulseVault/upi_phone_coins_cutout.png',
          ),
        ),
        findsOneWidget,
      );
      LayoutDebugController.instance.removeImageFromElement('PromoGfx');
      await tester.pump();

      // Open Assets tray.
      await tester.tap(find.text('Assets'));
      await tester.pump();
      expect(find.text('Upload PNG'), findsOneWidget);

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

      // Toggle off restores normal clean UI (with no debug chrome).
      await tester.tap(find.text('DBG:ON'));
      await tester.pump();
      expect(find.text('DBG'), findsOneWidget);
      expect(find.text('Live Layout Tuner'), findsNothing);
      expect(find.text('Upload PNG'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
