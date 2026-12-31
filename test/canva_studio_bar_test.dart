import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/studio_editor/canva_studio_bar.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_controller.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_models.dart';

void main() {
  testWidgets(
    'CanvaTopWorkspaceBar, CanvaContextualActionBar & CanvaRightVerticalRail work smoothly without overflow at 360dp',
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
                  const SizedBox.expand(),
                  CanvaTopWorkspaceBar(ctrl: ctrl),
                  CanvaResizePopover(ctrl: ctrl),
                  CanvaContextualActionBar(
                    ctrl: ctrl,
                    onOpenCutout: (_) async {},
                  ),
                  CanvaRightVerticalRail(ctrl: ctrl),
                  CanvaCategoryDrawer(
                    ctrl: ctrl,
                    onOpenCutout: (_) async {},
                    onOpenPhotoLab: () {},
                    onOpenHub: () {},
                  ),
                  CanvaFocusedToolTray(ctrl: ctrl),
                  if (ctrl.positionPanelOpen)
                    Positioned(
                      top: 80,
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
        find.byKey(const ValueKey('canva-top-workspace-bar')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('canva-contextual-action-bar')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('canva-right-vertical-rail')),
        findsOneWidget,
      );

      // Tap Auto-Adj -> sets balanced tonal adjustment
      await tester.ensureVisible(
        find.byKey(const ValueKey('canva-ctx-autoadj-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('canva-ctx-autoadj-btn')));
      await tester.pump();
      expect(ctrl.overrideFor('Hero:Art').imgContrast, closeTo(0.14, 0.01));

      // Scroll contextual bar & tap Flip H -> toggles horizontal flip
      await tester.ensureVisible(
        find.byKey(const ValueKey('canva-ctx-fliph-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('canva-ctx-fliph-btn')));
      await tester.pump();
      expect(ctrl.overrideFor('Hero:Art').imgFlipH, isTrue);

      // Tap Radius & Opacity
      await tester.ensureVisible(
        find.byKey(const ValueKey('canva-ctx-corner-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('canva-ctx-corner-btn')));
      await tester.pump();
      expect(ctrl.overrideFor('Hero:Art').borderRadius, closeTo(8.0, 0.1));

      await tester.ensureVisible(
        find.byKey(const ValueKey('canva-ctx-opacity-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('canva-ctx-opacity-btn')));
      await tester.pump();
      expect(ctrl.overrideFor('Hero:Art').opacity, closeTo(0.80, 0.02));

      // Tap Uploads rail item -> opens Uploads Category Drawer with Progress Bar
      await tester.tap(find.byKey(const ValueKey('canva-rail-tab-3')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('canva-category-drawer')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('canva-drawer-upload-btn')),
        findsOneWidget,
      );

      ctrl.beginUploadProgress('Uploading whey.png...', initial: 0.65);
      await tester.pump();
      expect(
        find.byKey(const ValueKey('canva-upload-progress-card')),
        findsOneWidget,
      );
      expect(find.text('65%'), findsOneWidget);

      // Open Resize popover & switch to Phone 360dp
      await tester.tap(find.byKey(const ValueKey('canva-top-resize-btn')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('canva-resize-popover')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('canva-resize-w-360')));
      await tester.pump();
      expect(ctrl.previewWidth, closeTo(360.0, 0.5));
      await tester.tap(find.byKey(const ValueKey('canva-top-resize-btn')));
      await tester.pump();

      // Open Position panel from Contextual Bar -> Arrange | Layers
      await tester.ensureVisible(
        find.byKey(const ValueKey('canva-ctx-position-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('canva-ctx-position-btn')));
      await tester.pump();
      expect(ctrl.positionPanelOpen, isTrue);
      expect(
        find.byKey(const ValueKey('canva-position-panel')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('canva-pos-forward-btn')));
      await tester.pump();
      expect(ctrl.overrideFor('Hero:Art').zLayer, 1);

      await tester.tap(find.byKey(const ValueKey('canva-pos-tab-layers')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('canva-layers-overlap-btn')),
        findsOneWidget,
      );

      // Close Position sheet so Right Vertical Rail is visible again, then open Apps
      ctrl.togglePositionPanel();
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('canva-rail-tab-7')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('canva-stitch-bridge-card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('canva-pinterest-rebuilder-btn')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('canva-top-pinai-btn')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('canva-top-simple-btn')),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('canva-ctx-style-tray-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('canva-ctx-style-tray-btn')));
      await tester.pump();
      expect(find.byKey(const ValueKey('canva-focused-tray')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('canva-focused-tray-close')));
      await tester.pump();
      final selfTestBtn = find.byKey(
        const ValueKey('canva-agent-selftest-btn'),
      );
      expect(selfTestBtn, findsOneWidget);
      await tester.ensureVisible(selfTestBtn);
      await tester.tap(selfTestBtn);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('canva-agent-selftest-result')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('studio-swarm-console-card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('swarm-wake-pinterest-btn')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('swarm-scan-pins-btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('swarm-blueprint-btn')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('swarm-dispatch-input')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('swarm-dispatch-btn')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'AgentLiveRuntime applies 1-dp mutations, inspects snapshot, and runs self-test probes',
    () async {
      final agent = AgentLiveRuntime.instance;
      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();

      final editRes = agent.applyDpEditJson(<String, dynamic>{
        'id': 'PassFrame',
        'dx': 3.0,
        'dy': -2.0,
        'borderWidth': 2.5,
        'borderRadius': 19.0,
        'bgColor': '#2200C4CC',
        'textFxStyle': 7,
        'save': false,
      });
      expect(editRes['ok'], isTrue);
      final pf = ctrl.overrideFor('PassFrame');
      expect(pf.dx, 3.0);
      expect(pf.dy, -2.0);
      expect(pf.borderWidth, 2.5);
      expect(pf.borderRadius, 19.0);
      expect(pf.textFxStyle, 7);

      final snap = agent.buildInspectSnapshot();
      expect(snap['studioEnabled'], isTrue);
      expect((snap['elements'] as Map).containsKey('PassFrame'), isTrue);

      final report = await agent.runSelfTestAll();
      expect(report['ok'], isTrue, reason: report.toString());
      expect(report['passed'], report['total']);

      final swarm = await StudioCrawlerSwarm.instance.runAllCrawlers(
        toolProbeRunner: agent.runSelfTestAll,
      );
      expect(swarm['ok'], isTrue, reason: swarm.toString());
      expect(swarm['totalBots'], 5);

      final cmdRes = await StudioCrawlerSwarm.instance.dispatchCommand(
        'PassFrame red glass',
        toolProbeRunner: agent.runSelfTestAll,
      );
      expect(cmdRes['ok'], isTrue);
      expect(ctrl.overrideFor('PassFrame').bgColorValue, 0x44EF4444);
      expect(ctrl.overrideFor('PassFrame').frostBlur, 16.0);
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

  testWidgets(
    '298 BADGYM toolbars drag, minimize, peek, hide & expose zero-token spatial map at 320dp',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = LayoutDebugController.instance..resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      ctrl.reportViewport(const Size(320, 720));
      ctrl.selectElement('PassFrame', openPanel: false);
      ctrl.selectCanvaRailTab(0); // Open Design drawer

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListenableBuilder(
              listenable: ctrl,
              builder: (_, _) => Stack(
                children: [
                  const SizedBox.expand(),
                  CanvaTopWorkspaceBar(ctrl: ctrl),
                  CanvaContextualActionBar(
                    ctrl: ctrl,
                    onOpenCutout: (_) async {},
                  ),
                  CanvaRightVerticalRail(ctrl: ctrl),
                  CanvaCategoryDrawer(
                    ctrl: ctrl,
                    onOpenCutout: (_) async {},
                    onOpenPhotoLab: () {},
                    onOpenHub: () {},
                  ),
                  CanvaFocusedToolTray(ctrl: ctrl),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Peek toggle turns overlays translucent cleanly
      expect(find.byKey(const ValueKey('canva-top-peek-btn')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('canva-top-peek-btn')));
      await tester.pump();
      expect(ctrl.toolBarPeek, isTrue);

      // Drawer Peek + Minimize toggle works cleanly
      expect(
        find.byKey(const ValueKey('canva-drawer-peek-btn')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('canva-drawer-min-btn')));
      await tester.pumpAndSettle();

      // Top bar minimize & restore pill works cleanly
      await tester.tap(find.byKey(const ValueKey('canva-top-min-btn')));
      await tester.pumpAndSettle();
      expect(ctrl.topBarMinimized, isTrue);
      expect(
        find.byKey(const ValueKey('canva-top-minimized-pill')),
        findsOneWidget,
      );

      // Contextual bar minimize & close works cleanly
      await tester.tap(find.byKey(const ValueKey('canva-ctx-min-btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('canva-ctx-close-btn')));
      await tester.pumpAndSettle();
      expect(ctrl.selectedId, isNull);

      // Zero-token spatial map + 25+ routes catalog
      final mapSnap = AgentLiveRuntime.instance.buildSpatialMapSnapshot();
      expect(mapSnap['ok'], isTrue);
      expect((mapSnap['mutationSeq'] as int), greaterThan(0));
      final routes = mapSnap['navigationCatalog'] as List;
      expect(routes.length, greaterThanOrEqualTo(24));
      expect(tester.takeException(), isNull);
    },
  );
}
