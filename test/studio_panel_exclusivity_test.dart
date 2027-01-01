import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/studio_editor/features/agent_runtime/agent_live_runtime.dart';
import 'package:bad_gym_member_intelligence/studio_editor/features/awwwards_layers/layer_explorer_overlay.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_controller.dart';

void main() {
  setUp(() {
    final ctrl = LayoutDebugController.instance;
    ctrl.resetAll();
    if (!ctrl.enabled) ctrl.toggleEnabled();
    LayerExplorerState.close();
  });

  tearDown(() {
    final ctrl = LayoutDebugController.instance;
    if (ctrl.enabled) ctrl.toggleEnabled();
    ctrl.resetAll();
    LayerExplorerState.close();
  });

  test('opening a second Studio panel closes the first', () {
    final ctrl = LayoutDebugController.instance;
    final toggles =
        <({String name, void Function() toggle, bool Function() isOpen})>[
          (
            name: 'inspector',
            toggle: ctrl.togglePanel,
            isOpen: () => ctrl.panelExpanded,
          ),
          (
            name: 'shapes',
            toggle: ctrl.toggleShapesPanel,
            isOpen: () => ctrl.shapesPanelOpen,
          ),
          (
            name: 'ref_kits',
            toggle: ctrl.toggleRefKitsPanel,
            isOpen: () => ctrl.refKitsPanelOpen,
          ),
          (
            name: 'layers',
            toggle: ctrl.toggleLayersPanel,
            isOpen: () => ctrl.layersPanelOpen,
          ),
          (
            name: 'position',
            toggle: ctrl.togglePositionPanel,
            isOpen: () => ctrl.positionPanelOpen,
          ),
          (
            name: 'pages',
            toggle: ctrl.togglePagesPanel,
            isOpen: () => ctrl.pagesPanelOpen,
          ),
          (
            name: 'features',
            toggle: ctrl.toggleFeaturesPanel,
            isOpen: () => ctrl.featuresPanelOpen,
          ),
          (
            name: 'pro_tools',
            toggle: ctrl.toggleProToolsPanel,
            isOpen: () => ctrl.proToolsPanelOpen,
          ),
          (
            name: 'code',
            toggle: ctrl.toggleCodePanel,
            isOpen: () => ctrl.codePanelOpen,
          ),
          (
            name: 'ai',
            toggle: ctrl.toggleAiPanel,
            isOpen: () => ctrl.aiPanelOpen,
          ),
          (
            name: 'pinterest',
            toggle: ctrl.togglePinterestPanel,
            isOpen: () => ctrl.pinterestPanelOpen,
          ),
          (
            name: 'team',
            toggle: ctrl.toggleTeamPanel,
            isOpen: () => ctrl.teamPanelOpen,
          ),
          (
            name: 'motion',
            toggle: ctrl.toggleMotionPanel,
            isOpen: () => ctrl.motionPanelOpen,
          ),
          (
            name: 'menu',
            toggle: ctrl.toggleMenuPanel,
            isOpen: () => ctrl.menuPanelOpen,
          ),
          (
            name: 'assets',
            toggle: ctrl.toggleAssetsTray,
            isOpen: () => ctrl.assetsTrayOpen,
          ),
          (
            name: 'quick_theme',
            toggle: ctrl.toggleQuickThemeTray,
            isOpen: () => ctrl.quickThemeTrayOpen,
          ),
        ];

    for (final item in toggles) {
      item.toggle();
      expect(item.isOpen(), isTrue, reason: '${item.name} should open');
      for (final other in toggles) {
        if (other.name == item.name) continue;
        expect(
          other.isOpen(),
          isFalse,
          reason: '${item.name} should close ${other.name}',
        );
      }
      item.toggle();
      expect(
        item.isOpen(),
        isFalse,
        reason: '${item.name} should close on second toggle',
      );
    }
  });

  test(
    'selectCanvaRailTab closes other drawers, keeps rail, and panels clear stale rail',
    () {
      final ctrl = LayoutDebugController.instance;
      ctrl.toggleLayersPanel();
      ctrl.togglePositionPanel();
      expect(ctrl.positionPanelOpen, isTrue);
      expect(ctrl.layersPanelOpen, isFalse);

      ctrl.selectCanvaRailTab(2);
      expect(ctrl.canvaRailIndex, 2);
      expect(ctrl.positionPanelOpen, isFalse);
      expect(ctrl.layersPanelOpen, isFalse);

      // Opening another panel clears the rail so the drawer cannot linger.
      ctrl.toggleFeaturesPanel();
      expect(ctrl.featuresPanelOpen, isTrue);
      expect(ctrl.canvaRailIndex, -1);

      // Selecting a rail tab closes the open panel but keeps the rail.
      ctrl.selectCanvaRailTab(5);
      expect(ctrl.canvaRailIndex, 5);
      expect(ctrl.featuresPanelOpen, isFalse);

      // Re-selecting the active tab toggles the rail closed.
      ctrl.selectCanvaRailTab(5);
      expect(ctrl.canvaRailIndex, -1);

      // Negative index is an explicit close (backward-compatible with tools).
      ctrl.selectCanvaRailTab(1);
      expect(ctrl.canvaRailIndex, 1);
      ctrl.selectCanvaRailTab(-1);
      expect(ctrl.canvaRailIndex, -1);
    },
  );

  test('toggleCanvaResizeMenu closes rail and other drawers', () {
    final ctrl = LayoutDebugController.instance;
    ctrl.selectCanvaRailTab(1);
    expect(ctrl.canvaRailIndex, 1);

    ctrl.toggleCanvaResizeMenu();
    expect(ctrl.canvaResizeOpen, isTrue);
    expect(ctrl.canvaRailIndex, -1);

    ctrl.toggleCanvaResizeMenu();
    expect(ctrl.canvaResizeOpen, isFalse);

    ctrl.toggleFeaturesPanel();
    expect(ctrl.featuresPanelOpen, isTrue);
    ctrl.toggleCanvaResizeMenu();
    expect(ctrl.canvaResizeOpen, isTrue);
    expect(ctrl.featuresPanelOpen, isFalse);
    expect(ctrl.canvaRailIndex, -1);
  });

  test('focused tool tray closes other panels but coexists with rail', () {
    final ctrl = LayoutDebugController.instance;
    ctrl.toggleFeaturesPanel();
    ctrl.selectCanvaRailTab(4);
    expect(ctrl.canvaRailIndex, 4);
    expect(ctrl.featuresPanelOpen, isFalse);

    ctrl.toggleFocusedToolTray();
    expect(ctrl.focusedToolTrayOpen, isTrue);
    expect(ctrl.canvaRailIndex, 4);

    ctrl.toggleLayersPanel();
    expect(ctrl.layersPanelOpen, isTrue);
    expect(ctrl.focusedToolTrayOpen, isFalse);
    expect(ctrl.canvaRailIndex, -1);

    ctrl.closeActivePanel();
    ctrl.toggleFeaturesPanel();
    ctrl.toggleFocusedToolTray();
    expect(ctrl.focusedToolTrayOpen, isTrue);
    expect(ctrl.featuresPanelOpen, isFalse);
  });

  test('agent runtime ui actions map to Studio panel toggles', () {
    final ctrl = LayoutDebugController.instance;
    final rt = AgentLiveRuntime.instance;
    final actions = <({String op, bool Function() isOpen})>[
      (op: 'toggle_properties', isOpen: () => ctrl.panelExpanded),
      (op: 'toggle_layers', isOpen: () => ctrl.layersPanelOpen),
      (op: 'toggle_features', isOpen: () => ctrl.featuresPanelOpen),
      (op: 'toggle_ref_kits', isOpen: () => ctrl.refKitsPanelOpen),
      (op: 'toggle_motion', isOpen: () => ctrl.motionPanelOpen),
      (op: 'toggle_pro_tools', isOpen: () => ctrl.proToolsPanelOpen),
      (op: 'toggle_pages', isOpen: () => ctrl.pagesPanelOpen),
      (op: 'toggle_code', isOpen: () => ctrl.codePanelOpen),
      (op: 'toggle_menus', isOpen: () => ctrl.menuPanelOpen),
      (op: 'toggle_quick_themes', isOpen: () => ctrl.quickThemeTrayOpen),
      (op: 'toggle_resize', isOpen: () => ctrl.canvaResizeOpen),
    ];

    for (final action in actions) {
      ctrl.closeActivePanel();
      LayerExplorerState.close();
      expect(action.isOpen(), isFalse, reason: '${action.op} precondition');

      final opened = rt.applyUiActionJson(<String, dynamic>{'op': action.op});
      expect(opened['ok'], isTrue, reason: action.op);
      expect(action.isOpen(), isTrue, reason: '${action.op} should open');

      final closed = rt.applyUiActionJson(<String, dynamic>{'op': action.op});
      expect(closed['ok'], isTrue, reason: action.op);
      expect(action.isOpen(), isFalse, reason: '${action.op} should close');
    }

    ctrl.closeActivePanel();
    LayerExplorerState.close();
    final openLayers = rt.applyUiActionJson(<String, dynamic>{
      'op': 'toggle_layers5',
    });
    expect(openLayers['ok'], isTrue);
    expect(LayerExplorerState.visible.value, isTrue);

    final closeLayers = rt.applyUiActionJson(<String, dynamic>{
      'op': 'toggle_layers5',
    });
    expect(closeLayers['ok'], isTrue);
    expect(LayerExplorerState.visible.value, isFalse);
  });

  testWidgets(
    'LayerExplorer overlay hides while features or quick-theme trays are open',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = LayoutDebugController.instance;
      ctrl.reportViewport(const Size(360, 720));
      ctrl.reportRect('PassFrame', const Rect.fromLTWH(12, 42, 336, 240));
      ctrl.reportRect('CheckIn', const Rect.fromLTWH(16, 46, 160, 52));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox.expand(
              child: Stack(
                fit: StackFit.expand,
                children: [LayerExplorerOverlay(ctrl: ctrl, visible: true)],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('layer-explorer-overlay')),
        findsOneWidget,
      );

      ctrl.toggleFeaturesPanel();
      await tester.pump();
      expect(ctrl.featuresPanelOpen, isTrue);
      expect(
        find.byKey(const ValueKey('layer-explorer-overlay')),
        findsNothing,
      );

      ctrl.toggleFeaturesPanel();
      await tester.pump();
      expect(
        find.byKey(const ValueKey('layer-explorer-overlay')),
        findsOneWidget,
      );

      ctrl.toggleQuickThemeTray();
      await tester.pump();
      expect(ctrl.quickThemeTrayOpen, isTrue);
      expect(
        find.byKey(const ValueKey('layer-explorer-overlay')),
        findsNothing,
      );

      ctrl.toggleQuickThemeTray();
      await tester.pump();
      expect(
        find.byKey(const ValueKey('layer-explorer-overlay')),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
