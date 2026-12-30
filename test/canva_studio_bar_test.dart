import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/studio_editor/canva_studio_bar.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_controller.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_models.dart';

void main() {
  testWidgets(
    'CanvaContextualActionBar shows Canva image tools, Auto-Adj, Flip, Radius, Opacity & Position without overflow at 360dp',
    (tester) async {
      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      ctrl.updateElement(
        'Hero:Art',
        const ElementOverride(
          imageSource:
              'assets/material_pack/inbox/PulseVault/01_whey_protein_tub_cutout.png',
        ),
      );
      ctrl.selectElement('Hero:Art', openPanel: false);

      await tester.binding.setSurfaceSize(const Size(360, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListenableBuilder(
              listenable: ctrl,
              builder: (_, _) => Stack(
                children: [
                  CanvaContextualActionBar(
                    ctrl: ctrl,
                    onOpenCutout: (_) async {},
                  ),
                  if (ctrl.positionPanelOpen)
                    Positioned(
                      top: 60,
                      left: 8,
                      right: 8,
                      child: Material(
                        color: const Color(0xFF0B1220),
                        child: CanvaPositionPanel(
                          ctrl: ctrl,
                          onOpenFullLayers: ctrl.toggleLayersPanel,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(
        find.byKey(const ValueKey('canva-contextual-action-bar')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('canva-ctx-autoadj-btn')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('canva-ctx-bgremove-btn')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('canva-ctx-fliph-btn')), findsOneWidget);

      // Tap Auto-Adj -> sets balanced tonal adjustment
      await tester.tap(find.byKey(const ValueKey('canva-ctx-autoadj-btn')));
      await tester.pump();
      expect(ctrl.overrideFor('Hero:Art').imgContrast, closeTo(0.14, 0.01));

      // Tap Flip H -> toggles horizontal flip
      await tester.tap(find.byKey(const ValueKey('canva-ctx-fliph-btn')));
      await tester.pump();
      expect(ctrl.overrideFor('Hero:Art').imgFlipH, isTrue);

      // Tap Radius -> cycles borderRadius to 8dp
      await tester.tap(find.byKey(const ValueKey('canva-ctx-corner-btn')));
      await tester.pump();
      expect(ctrl.overrideFor('Hero:Art').borderRadius, closeTo(8.0, 0.1));

      // Tap Opacity -> cycles opacity from 1.0 to 0.80
      await tester.tap(find.byKey(const ValueKey('canva-ctx-opacity-btn')));
      await tester.pump();
      expect(ctrl.overrideFor('Hero:Art').opacity, closeTo(0.80, 0.02));

      // Scroll bar and tap Position -> opens CanvaPositionPanel (Arrange | Layers)
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(-220, 0),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('canva-ctx-position-btn')));
      await tester.pump();
      expect(ctrl.positionPanelOpen, isTrue);
      expect(
        find.byKey(const ValueKey('canva-position-panel')),
        findsOneWidget,
      );

      // Tap Forward inside Position -> increments zLayer
      await tester.tap(find.byKey(const ValueKey('canva-pos-forward-btn')));
      await tester.pump();
      expect(ctrl.overrideFor('Hero:Art').zLayer, 1);

      // Switch to Layers tab inside CanvaPositionPanel
      await tester.tap(find.byKey(const ValueKey('canva-pos-tab-layers')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('canva-layers-overlap-btn')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'Controller alignElementToPage and cycleTextEffectPreset mutate DESIGN_IR cleanly',
    () {
      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      ctrl.reportViewport(const Size(360, 760));
      final shape = ctrl.addShape(StudioShapeKind.rect);

      ctrl.alignElementToPage(shape.id, 'center');
      final centered = ctrl.shapeById(shape.id)!;
      expect(centered.x, closeTo((360.0 - centered.width) * 0.5, 0.5));

      ctrl.alignElementToPage(shape.id, 'bottom');
      final bottom = ctrl.shapeById(shape.id)!;
      expect(bottom.y, closeTo(760.0 - bottom.height - 12.0, 0.5));

      ctrl.cycleTextEffectPreset('Title');
      expect(ctrl.overrideFor('Title').textFxStyle, 1);
    },
  );
}
