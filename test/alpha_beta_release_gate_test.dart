import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/app_edition.dart';
import 'package:bad_gym_member_intelligence/main.dart' show BadGymApp;
import 'package:bad_gym_member_intelligence/studio_editor/canva_studio_bar.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/awwwards_layers/layer_explorer_overlay.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_controller.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_models.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_widgets.dart';

void main() {
  testWidgets(
    'Stage 5 Alpha/Beta multi-viewport (320dp, 360dp, 430dp, 680dp tablet), textScale 1.25 & reduced motion render with zero Flutter errors',
    (tester) async {
      final ctrl = LayoutDebugController.instance..resetAll();
      if (ctrl.enabled) ctrl.toggleEnabled();
      LayerExplorerState.close();

      for (final size in const <Size>[
        Size(320, 620),
        Size(360, 760),
        Size(430, 932),
        Size(680, 900),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: const TextScaler.linear(1.25),
              disableAnimations: size.width == 320,
            ),
            child: const BadGymApp(userEdition: true),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        // Consumer edition must NEVER mount Studio DebugInspectorOverlay
        expect(find.byType(DebugInspectorOverlay), findsNothing);
        expect(tester.takeException(), isNull);
      }

      await tester.binding.setSurfaceSize(null);
      ctrl.resetAll();
    },
  );

  testWidgets(
    'Stage 1+5 StudioZoomCanvas auto-fits artboard inside SafeMargins & slim 5-Layer Strip avoids center dashboard block',
    (tester) async {
      for (final vp in const <Size>[Size(320, 640), Size(393, 825)]) {
        await tester.binding.setSurfaceSize(vp);
        final ctrl = LayoutDebugController.instance..resetAll();
        ctrl.reportViewport(vp);
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.setAutoRetractChrome(true);
        ctrl.setCanvasSafeFit(true);
        ctrl.reportRect('CheckIn', const Rect.fromLTWH(15, 42, 177, 68));
        ctrl.reportRect('PassFrame', const Rect.fromLTWH(7, 34, 300, 220));

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox.expand(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const StudioZoomCanvas(
                      child: SizedBox.expand(key: ValueKey('stage-fit-child')),
                    ),
                    LayerExplorerOverlay(ctrl: ctrl, visible: true),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        // Slim 5-Layer strip renders top chip bar and bottom detail card, leaving center open
        final chipFinder = find.byKey(
          const ValueKey('layer-explorer-chip-PassFrame'),
        );
        final chipRect = tester.getRect(chipFinder);
        final cardRect = tester.getRect(
          find.byKey(const ValueKey('layer-explorer-detail-card')),
        );
        expect(chipRect.height, greaterThanOrEqualTo(48.0));
        expect(chipRect.bottom, lessThan(220.0));
        expect(cardRect.top, greaterThan(340.0));

        // Interactive tap updates active layer & ctrl.selectedId
        final secondChip = find.byKey(
          const ValueKey('layer-explorer-chip-Pay+Promo'),
        );
        await tester.ensureVisible(secondChip);
        await tester.pump();
        await tester.tap(secondChip);
        await tester.pump();
        expect(ctrl.selectedId, 'Pay+Promo');

        final editBtnRect = tester.getRect(
          find.byKey(const ValueKey('layer-explorer-edit-btn')),
        );
        expect(editBtnRect.height, greaterThanOrEqualTo(48.0));

        expect(kAppVersionBadge, contains('BADGYM'));
        expect(AgentLiveRuntime.instance, isNotNull);
        expect(tester.takeException(), isNull);
        ctrl.resetAll();
      }
      await tester.binding.setSurfaceSize(null);
    },
  );

  testWidgets(
    'b314: Prism Chrome Aura theme & base64 dp-edit apply cleanly across CanvasBg, PassFrame, KPIs and Pay+Promo:Sub',
    (tester) async {
      final ctrl = LayoutDebugController.instance..resetAll();
      final prismTheme = kAllBuiltinDesignThemes.firstWhere(
        (t) => t.name == 'Prism Chrome Aura',
      );
      ctrl.applyDesignTheme(prismTheme);
      expect(ctrl.dashboardBgImage, contains('prism_aura_wave_bg.png'));
      expect(
        ctrl.overrideFor('PassFrame').bgImageSource,
        contains('glossy_prism_plate.png'),
      );
      expect(
        ctrl.overrideFor('Workout').bgImageSource,
        contains('bevel_lavender_sky_tile.png'),
      );
      expect(ctrl.overrideFor('Pay+Promo:Sub').textColorValue, 0xFFFFFFFF);
      expect(ctrl.overrideFor('Pay+Promo:Sub').bgColorValue, 0xFF0F172A);

      // Verify dp-edit decodes base64 PNG cleanly without Scoped Storage errno=13
      const tinyPngB64 =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';
      final res = AgentLiveRuntime.instance.applyDpEditJson(<String, dynamic>{
        'id': 'PassFrame',
        'bgImageBase64': tinyPngB64,
        'save': false,
      });
      expect(res['ok'], isTrue);
      expect(
        ctrl.overrideFor('PassFrame').bgImageSource,
        contains('badgym_dp_PassFrame_bg_'),
      );
      ctrl.resetAll();
    },
  );

  testWidgets(
    'b315: All 6 new Reference & Fusion Vibes apply cleanly with crystal double-rim vertical rail, USB-C cable wrap & Balance jar props',
    (tester) async {
      final ctrl = LayoutDebugController.instance..resetAll();
      const targetThemes = <String>[
        'Crystal Suitcase Glass',
        'Smitton Electric Wire',
        'Balance Boost Lime-Indigo',
        'Ocean Capsule Liquid',
        'Prism Wire Fusion',
        'Indigo Crystal Bento',
      ];
      for (final name in targetThemes) {
        final t = kAllBuiltinDesignThemes.firstWhere((e) => e.name == name);
        ctrl.applyDesignTheme(t);
        expect(ctrl.effectiveDesignTheme.name, name);
      }

      // Check Smitton Electric Wire wires USB-C cable cutout onto PromoGfx
      ctrl.applyDesignTheme(
        kAllBuiltinDesignThemes.firstWhere(
          (e) => e.name == 'Smitton Electric Wire',
        ),
      );
      expect(
        ctrl.overrideFor('PromoGfx').imageSource,
        contains('smitton_cable_wrap_cutout.png'),
      );
      expect(ctrl.overrideFor('Pay+Promo').bgColorValue, 0xFF0284C7);

      // Check Crystal Suitcase Glass renders crystal CanvaRightVerticalRail at 360dp
      ctrl.applyDesignTheme(
        kAllBuiltinDesignThemes.firstWhere(
          (e) => e.name == 'Crystal Suitcase Glass',
        ),
      );
      if (!ctrl.enabled) ctrl.toggleEnabled();
      await tester.binding.setSurfaceSize(const Size(360, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: [CanvaRightVerticalRail(ctrl: ctrl)],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('canva-right-vertical-rail')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      ctrl.resetAll();
    },
  );

  test(
    'dp-edit fontFamily, paddingDelta & clearBorder eliminate 0.0 hairline border',
    () {
      final ctrl = LayoutDebugController.instance..resetAll();
      final rt = AgentLiveRuntime.instance;
      final res = rt.applyDpEditJson({
        'id': 'Progress:Days',
        'fontFamily': 'SpaceGrotesk',
        'fontWeightLevel': 2,
        'paddingDelta': 4.0,
        'borderColor': '#EF4444',
        'borderWidth': 1.5,
      });
      expect(res['ok'], isTrue);
      var ov = ctrl.overrideFor('Progress:Days');
      expect(ov.fontFamily, 'SpaceGrotesk');
      expect(ov.fontWeightLevel, 2);
      expect(ov.paddingDelta, 4.0);
      expect(ov.borderColorValue, isNotNull);
      expect(ov.borderWidth, 1.5);

      final cleared = rt.applyDpEditJson({
        'id': 'Progress:Days',
        'clearBorder': true,
      });
      expect(cleared['ok'], isTrue);
      ov = ctrl.overrideFor('Progress:Days');
      expect(ov.borderColorValue, isNull);
      expect(ov.borderWidth, isNull);
      ctrl.resetAll();
    },
  );
}
