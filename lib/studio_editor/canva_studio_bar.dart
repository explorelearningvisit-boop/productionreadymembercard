import 'package:flutter/material.dart';

import 'features/ai_stitch/canva_stitch_apps_drawer.dart';
import 'features/canva_shell/canva_contextual_bar.dart';
import 'features/canva_shell/canva_theme.dart';
import 'features/layers_position/canva_position_panel.dart';
import 'features/uploads_assets/canva_uploads_drawer.dart';
import 'studio_controller.dart';
import 'studio_models.dart';

export 'features/agent_runtime/agent_live_runtime.dart';
export 'features/agent_runtime/studio_crawler_swarm.dart';
export 'features/agent_runtime/studio_swarm_console.dart';
export 'features/ai_stitch/canva_stitch_apps_drawer.dart';
export 'features/canva_shell/canva_contextual_bar.dart';
export 'features/canva_shell/canva_focused_tray.dart';
export 'features/canva_shell/canva_resize_popover.dart';
export 'features/canva_shell/canva_right_rail.dart';
export 'features/canva_shell/canva_theme.dart';
export 'features/canva_shell/canva_top_bar.dart';
export 'features/layers_position/canva_position_panel.dart';
export 'features/pinterest_ai/pinterest_ai_extractor_sheet.dart';
export 'features/uploads_assets/canva_uploads_drawer.dart';

/// Canva-style expandable side drawer docked neatly beside [CanvaRightVerticalRail],
/// routing each vertical rail category to its modular feature widget.
class CanvaCategoryDrawer extends StatelessWidget {
  const CanvaCategoryDrawer({
    super.key,
    required this.ctrl,
    required this.onOpenCutout,
    required this.onOpenPhotoLab,
    required this.onOpenHub,
  });

  final LayoutDebugController ctrl;
  final Future<void> Function(String id) onOpenCutout;
  final VoidCallback onOpenPhotoLab;
  final VoidCallback onOpenHub;

  @override
  Widget build(BuildContext context) {
    final idx = ctrl.canvaRailIndex;
    if (!ctrl.enabled ||
        idx < 0 ||
        ctrl.toolBarHidden ||
        ctrl.canvaRailCollapsed ||
        ctrl.panelExpanded ||
        ctrl.panelMaximized) {
      return const SizedBox.shrink();
    }
    final topY = ctrl.selectedId != null ? 82.0 : 44.0;
    final bottomY = ctrl.toolBarMinimized ? 54.0 : 84.0;
    const titles = <String>[
      'Design & Themes',
      'Elements & Shapes',
      'Type & Effects',
      'Uploads & Vault',
      'Canvas & Resize',
      'Stack & Position',
      'Motion & 3D',
      'Apps & Stitch AI',
    ];
    final maxW = (MediaQuery.sizeOf(context).width - 68).clamp(186.0, 256.0);

    return Positioned(
      right: 60,
      top: topY,
      bottom: bottomY,
      width: maxW,
      child: Align(
        alignment: Alignment.topRight,
        child: Material(
          key: const ValueKey('canva-category-drawer'),
          color: Colors.transparent,
          child: CanvaLiquidGlassSurface(
            borderRadius: 14,
            blurSigma: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(11, 8, 8, 7),
                  decoration: const BoxDecoration(
                    color: CanvaStudioTokens.surfaceSoft,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(13),
                    ),
                    border: Border(
                      bottom: BorderSide(
                        color: CanvaStudioTokens.borderLight,
                        width: 0.7,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          titles[idx.clamp(0, titles.length - 1)],
                          style: const TextStyle(
                            color: CanvaStudioTokens.inkPrimary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      InkWell(
                        key: const ValueKey('canva-drawer-close-btn'),
                        onTap: () => ctrl.selectCanvaRailTab(idx),
                        borderRadius: BorderRadius.circular(10),
                        child: const Padding(
                          padding: EdgeInsets.all(2),
                          child: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: CanvaStudioTokens.inkSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(10),
                    physics: const BouncingScrollPhysics(),
                    child: switch (idx) {
                      0 => _buildDesignTab(ctrl),
                      1 => _buildElementsTab(ctrl),
                      2 => _buildTypeTab(ctrl),
                      3 => CanvaUploadsDrawer(
                        ctrl: ctrl,
                        onOpenPhotoLab: onOpenPhotoLab,
                      ),
                      4 => _buildCanvasTab(ctrl),
                      5 => CanvaPositionPanel(
                        ctrl: ctrl,
                        onOpenFullLayers: ctrl.toggleLayersPanel,
                      ),
                      6 => _buildMotionTab(ctrl),
                      _ => CanvaStitchAppsDrawer(
                        ctrl: ctrl,
                        onOpenHub: onOpenHub,
                      ),
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDesignTab(LayoutDebugController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CanvaDrawerPrimaryCta(
          label: 'Theme & Styles Studio',
          icon: Icons.palette_rounded,
          onTap: ctrl.toggleQuickThemeTray,
        ),
        const SizedBox(height: 6),
        CanvaDrawerPrimaryCta(
          label: '51 Visual Ref Kits',
          icon: Icons.auto_awesome_mosaic_rounded,
          gradient: false,
          onTap: ctrl.toggleRefKitsPanel,
        ),
        const SizedBox(height: 8),
        const Text(
          'Pages & Backups',
          style: TextStyle(
            color: CanvaStudioTokens.inkSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            CanvaMiniChip(
              label: 'Pages (${ctrl.pageNames.length})',
              onTap: ctrl.togglePagesPanel,
            ),
            CanvaMiniChip(label: 'Menus Rail', onTap: ctrl.toggleMenuPanel),
            CanvaMiniChip(
              label: 'SyncSiblings',
              onTap: () {
                final id = ctrl.selectedId;
                if (id != null) ctrl.syncStyleToSiblings(id);
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildElementsTab(LayoutDebugController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CanvaDrawerPrimaryCta(
          label: 'All Shapes & Vector Drawer',
          icon: Icons.category_rounded,
          onTap: ctrl.toggleShapesPanel,
        ),
        const SizedBox(height: 7),
        const Text(
          'Quick Drop Shapes',
          style: TextStyle(
            color: CanvaStudioTokens.inkSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            for (final item in const [
              (StudioShapeKind.rect, 'Rectangle'),
              (StudioShapeKind.pill, 'Pill Card'),
              (StudioShapeKind.ellipse, 'Circle'),
              (StudioShapeKind.star, 'Star'),
              (StudioShapeKind.arrow, 'Arrow'),
              (StudioShapeKind.triangle, 'Triangle'),
              (StudioShapeKind.line, 'Line'),
            ])
              CanvaMiniChip(
                label: '+ ${item.$2}',
                onTap: () => ctrl.addShape(item.$1),
              ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Draw & Components',
          style: TextStyle(
            color: CanvaStudioTokens.inkSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            CanvaMiniChip(
              label: ctrl.penDrawMode ? 'Figma Pen: ON' : 'Figma Pen Draw',
              active: ctrl.penDrawMode,
              onTap: ctrl.togglePenDrawMode,
            ),
            CanvaMiniChip(
              label: '+Button',
              onTap: () => ctrl.addPresetComponent('button'),
            ),
            CanvaMiniChip(
              label: '+Card',
              onTap: () => ctrl.addPresetComponent('card'),
            ),
            CanvaMiniChip(
              label: '+Badge',
              onTap: () => ctrl.addPresetComponent('badge'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTypeTab(LayoutDebugController ctrl) {
    final id = ctrl.selectedId;
    final ov = id == null ? const ElementOverride() : ctrl.overrideFor(id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CanvaDrawerPrimaryCta(
          label: 'Open Text Studio',
          icon: Icons.text_fields_rounded,
          onTap: () {
            if (id != null) {
              ctrl.openInspectorForSelected(tab: 1);
            } else {
              ctrl.addShape(StudioShapeKind.text);
            }
          },
        ),
        const SizedBox(height: 6),
        CanvaDrawerPrimaryCta(
          label: '+ Add Text Block Layer',
          icon: Icons.add_box_outlined,
          gradient: false,
          onTap: () => ctrl.addShape(StudioShapeKind.text),
        ),
        const SizedBox(height: 8),
        Text(
          id == null ? 'Select any text on canvas' : 'Canva Text FX · $id',
          style: const TextStyle(
            color: CanvaStudioTokens.inkSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            for (var i = 0; i < kCanvaTextFxNames.length; i++)
              CanvaMiniChip(
                label: kCanvaTextFxNames[i],
                active: id != null && ov.textFxStyle == i,
                onTap: () {
                  if (id != null) {
                    ctrl.updateElement(
                      id,
                      ov.copyWith(textFxStyle: i, textGlow: i == 7),
                    );
                  }
                },
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildCanvasTab(LayoutDebugController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CanvaDrawerPrimaryCta(
          label: 'Resize & Device Viewports',
          icon: Icons.aspect_ratio_rounded,
          onTap: ctrl.toggleCanvaResizeMenu,
        ),
        if (ctrl.selectedId != null) ...[
          const SizedBox(height: 6),
          CanvaDrawerPrimaryCta(
            label: 'Cutout & BG Eraser Sheet',
            icon: Icons.content_cut_rounded,
            gradient: false,
            onTap: () => onOpenCutout(ctrl.selectedId!),
          ),
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            CanvaMiniChip(
              label: ctrl.showGrid ? 'Grid: ON' : 'Grid: OFF',
              active: ctrl.showGrid,
              onTap: ctrl.toggleGrid,
            ),
            CanvaMiniChip(
              label: ctrl.showBounds ? 'Bounds: ON' : 'Bounds: OFF',
              active: ctrl.showBounds,
              onTap: ctrl.toggleBounds,
            ),
            CanvaMiniChip(
              label: ctrl.outOfFrameGhostPreview
                  ? 'Out-Frame Ghost ✓'
                  : 'Out-Frame: Clip',
              active: ctrl.outOfFrameGhostPreview,
              onTap: ctrl.toggleOutOfFrameGhostPreview,
            ),
            CanvaMiniChip(
              label: ctrl.wireframeMode ? 'Wireframe: ON' : 'Wireframe',
              active: ctrl.wireframeMode,
              onTap: ctrl.toggleWireframeMode,
            ),
            CanvaMiniChip(
              label: 'WCAG Auto-Fix',
              onTap: ctrl.autoFixAllWcagContrast,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMotionTab(LayoutDebugController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CanvaDrawerPrimaryCta(
          label: 'Open Motion & 3D Studio',
          icon: Icons.animation_rounded,
          onTap: ctrl.toggleMotionPanel,
        ),
        const SizedBox(height: 8),
        const Text(
          'Framer Springs & Presets',
          style: TextStyle(
            color: CanvaStudioTokens.inkSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            CanvaMiniChip(
              label: 'Rot / Blur Dock',
              active: ctrl.quickTransformDockOpen,
              onTap: ctrl.toggleQuickTransformDock,
            ),
            CanvaMiniChip(
              label: 'Pro Tools (Framer/Spline)',
              onTap: ctrl.toggleProToolsPanel,
            ),
          ],
        ),
      ],
    );
  }
}
