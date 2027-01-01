import 'dart:async';

import 'package:flutter/material.dart';

import 'features/ai_stitch/canva_stitch_apps_drawer.dart';
import 'features/canva_shell/canva_contextual_bar.dart';
import 'features/canva_shell/canva_theme.dart';
import 'features/canva_shell/studio_chrome_geometry.dart';
import 'features/layers_position/canva_position_panel.dart';
import 'features/multi_cursor_stage/multi_cursor_orchestrator.dart';
import 'features/orchestrator/master_orchestrator.dart';
import 'features/uploads_assets/canva_uploads_drawer.dart';
import 'studio_controller.dart';
import 'studio_models.dart';

export 'features/agent_runtime/agent_live_runtime.dart';
export 'features/agent_runtime/menu_friction_tracker.dart';
export 'features/agent_runtime/spatial_navigation_graph.dart';
export 'features/agent_runtime/studio_crawler_swarm.dart';
export 'features/agent_runtime/studio_swarm_console.dart';
export 'features/ai_stitch/canva_stitch_apps_drawer.dart';
export 'features/canva_shell/agent_pill_layout_guard.dart';
export 'features/canva_shell/canva_contextual_bar.dart';
export 'features/canva_shell/canva_focused_tray.dart';
export 'features/canva_shell/canva_resize_popover.dart';
export 'features/canva_shell/canva_right_rail.dart';
export 'features/canva_shell/canva_theme.dart';
export 'features/canva_shell/canva_top_bar.dart';
export 'features/canva_shell/curved_notch_bottom_nav.dart';
export 'features/canva_shell/curved_quota_edge_dock.dart';
export 'features/curiosity/agent_proposal_council.dart';
export 'features/curiosity/companion_browser_sheet.dart';
export 'features/curiosity/companion_observer_client.dart';
export 'features/curiosity/curiosity_engine.dart';
export 'features/curiosity/curiosity_inbox_card.dart';
export 'features/curiosity/design_research_panel.dart';
export 'features/layers_position/canva_position_panel.dart';
export 'features/memory/preference_memory_drawer.dart';
export 'features/memory/preference_memory_models.dart';
export 'features/memory/preference_memory_store.dart';
export 'features/multi_cursor_stage/agent_pool_ledger.dart';
export 'features/multi_cursor_stage/agent_pool_picker_sheet.dart';
export 'features/multi_cursor_stage/ai_council_drawer.dart';
export 'features/multi_cursor_stage/crowd_swarm_painter.dart';
export 'features/multi_cursor_stage/cursor_collision_solver.dart';
export 'features/multi_cursor_stage/cursor_tool_painters.dart';
export 'features/multi_cursor_stage/manager_director_hud.dart';
export 'features/multi_cursor_stage/multi_cursor_controls.dart';
export 'features/multi_cursor_stage/multi_cursor_demo_choreographer.dart';
export 'features/multi_cursor_stage/multi_cursor_event_bridge.dart';
export 'features/multi_cursor_stage/multi_cursor_models.dart';
export 'features/multi_cursor_stage/multi_cursor_orchestrator.dart';
export 'features/multi_cursor_stage/multi_cursor_stage_overlay.dart';
export 'features/multi_cursor_stage/robot_avatar_painter.dart';
export 'features/multi_cursor_stage/studio_command_omnibar.dart';
export 'features/orchestrator/agent_lifecycle_models.dart';
export 'features/orchestrator/ecosystem_event_bus.dart';
export 'features/orchestrator/goal_task_decomposer.dart';
export 'features/orchestrator/master_ecosystem_panel.dart';
export 'features/orchestrator/master_orchestrator.dart';
export 'features/orchestrator/model_capability_registry.dart';
export 'features/orchestrator/offline_task_queue.dart';
export 'features/orchestrator/resource_budget_guard.dart';
export 'features/orchestrator/wakeup_scheduler.dart';
export 'features/pinterest_ai/pinterest_ai_extractor_sheet.dart';
export 'features/reference_tracing/ecosystem_diagnostics_card.dart';
export 'features/reference_tracing/reconstruction_pipeline.dart';
export 'features/reference_tracing/reference_guide_painter.dart';
export 'features/reference_tracing/reference_layer_stack.dart';
export 'features/reference_tracing/reference_tracing_panel.dart';
export 'features/spatial_stage/canvas_coordinate_mapper.dart';
export 'features/spatial_stage/spatial_orbit_hud.dart';
export 'features/spatial_stage/spatial_scene_layer.dart';
export 'features/uploads_assets/canva_uploads_drawer.dart';
export 'features/vision_diff/element_diff_engine.dart';

/// Canva-style compact, **draggable** floating sub-menu docked neatly beside
/// [CanvaRightVerticalRail], routing each vertical rail category (including all
/// integrated Drag Bar controls inside `Canvas`) to its modular feature widget.
class CanvaCategoryDrawer extends StatefulWidget {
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
  State<CanvaCategoryDrawer> createState() => _CanvaCategoryDrawerState();
}

class _CanvaCategoryDrawerState extends State<CanvaCategoryDrawer> {
  double _dragDx = 0.0;
  double _dragDy = 0.0;
  bool _minimized = false;

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final onOpenPhotoLab = widget.onOpenPhotoLab;
    final onOpenHub = widget.onOpenHub;
    final idx = ctrl.canvaRailIndex;
    if (!ctrl.enabled ||
        idx < 0 ||
        ctrl.toolBarHidden ||
        ctrl.canvaRailCollapsed ||
        ctrl.panelExpanded ||
        ctrl.panelMaximized) {
      ctrl.reportShellRect('CanvaCategoryDrawer', null);
      return const SizedBox.shrink();
    }
    final orch = MultiCursorOrchestrator.instance;
    final managerActive = orch.managerState.active;
    final aiBannerShift = orch.aiControlling ? 34.0 : 0.0;
    final baseTop =
        StudioChromeGeometry.topChrome(ctrl) +
        (managerActive ? StudioChromeGeometry.managerDrawerTopOffset : 4.0) +
        aiBannerShift;
    final bottomY = ctrl.focusedToolTrayOpen && ctrl.selectedId != null
        ? StudioChromeGeometry.focusedTrayBottom(ctrl) + 124.0
        : (ctrl.toolBarMinimized ? 54.0 : 84.0);
    const titles = <String>[
      'Design & Themes',
      'Elements & Shapes',
      'Type & Effects',
      'Uploads & Vault',
      'Canvas & Tools',
      'Stack & Position',
      'Motion & 3D',
      'Apps & AI Swarm',
    ];

    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          if (size.width < 16 || size.height < 16) {
            return const SizedBox.shrink();
          }
          // Compact width leaves live dashboard clearly visible on 360dp phones.
          final maxW = (size.width - 68).clamp(176.0, 214.0);
          final rightPos = (60.0 - _dragDx).clamp(
            8.0,
            (size.width - maxW - 8).clamp(8.0, size.width),
          );
          final topPos = (baseTop + _dragDy).clamp(
            40.0,
            (size.height - 180.0).clamp(44.0, size.height),
          );

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                right: rightPos,
                top: topPos,
                bottom: _minimized ? null : bottomY,
                width: _minimized ? null : maxW,
                child: Builder(
                  builder: (_) {
                    ctrl.reportShellRect(
                      'CanvaCategoryDrawer',
                      Rect.fromLTWH(
                        (size.width - rightPos - maxW).clamp(0.0, size.width),
                        topPos,
                        _minimized ? 150.0 : maxW,
                        _minimized
                            ? 34.0
                            : (size.height - topPos - bottomY).clamp(
                                80.0,
                                size.height,
                              ),
                      ),
                    );
                    return Align(
                      alignment: Alignment.topRight,
                      child: AnimatedOpacity(
                        opacity: ctrl.toolBarPeek ? 0.26 : 1.0,
                        duration: const Duration(milliseconds: 140),
                        child: Material(
                          key: const ValueKey('canva-category-drawer'),
                          color: Colors.transparent,
                          child: _minimized
                              ? GestureDetector(
                                  onPanUpdate: (d) => setState(() {
                                    _dragDx += d.delta.dx;
                                    _dragDy += d.delta.dy;
                                  }),
                                  child: InkWell(
                                    key: const ValueKey('canva-drawer-min-btn'),
                                    onTap: () =>
                                        setState(() => _minimized = false),
                                    borderRadius: BorderRadius.circular(14),
                                    child: CanvaLiquidGlassSurface(
                                      borderRadius: 14,
                                      blurSigma: 10,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 6,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.drag_indicator_rounded,
                                            size: 12,
                                            color: CanvaStudioTokens.inkMuted,
                                          ),
                                          const SizedBox(width: 3),
                                          Text(
                                            titles[idx.clamp(
                                              0,
                                              titles.length - 1,
                                            )],
                                            style: const TextStyle(
                                              color:
                                                  CanvaStudioTokens.inkPrimary,
                                              fontSize: 9.8,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          const Icon(
                                            Icons.open_in_full_rounded,
                                            size: 12,
                                            color:
                                                CanvaStudioTokens.headerViolet,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                )
                              : CanvaLiquidGlassSurface(
                                  borderRadius: 14,
                                  blurSigma: 10,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onPanUpdate: (d) => setState(() {
                                          _dragDx += d.delta.dx;
                                          _dragDy += d.delta.dy;
                                        }),
                                        onDoubleTap: () => setState(() {
                                          _dragDx = 0;
                                          _dragDy = 0;
                                        }),
                                        child: Container(
                                          padding: const EdgeInsets.fromLTRB(
                                            8,
                                            8,
                                            8,
                                            7,
                                          ),
                                          decoration: const BoxDecoration(
                                            color:
                                                CanvaStudioTokens.surfaceSoft,
                                            borderRadius: BorderRadius.vertical(
                                              top: Radius.circular(13),
                                            ),
                                            border: Border(
                                              bottom: BorderSide(
                                                color: CanvaStudioTokens
                                                    .borderSubtle,
                                                width: 0.7,
                                              ),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.drag_indicator_rounded,
                                                size: 13,
                                                color:
                                                    CanvaStudioTokens.inkMuted,
                                              ),
                                              const SizedBox(width: 2),
                                              Expanded(
                                                child: Text(
                                                  titles[idx.clamp(
                                                    0,
                                                    titles.length - 1,
                                                  )],
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: CanvaStudioTokens
                                                        .inkPrimary,
                                                    fontSize: 11.0,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                              InkWell(
                                                key: const ValueKey(
                                                  'canva-drawer-peek-btn',
                                                ),
                                                onTap: ctrl.toggleToolBarPeek,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                child: Padding(
                                                  padding: const EdgeInsets.all(
                                                    2,
                                                  ),
                                                  child: Icon(
                                                    ctrl.toolBarPeek
                                                        ? Icons
                                                              .visibility_off_rounded
                                                        : Icons
                                                              .visibility_rounded,
                                                    size: 14.5,
                                                    color: ctrl.toolBarPeek
                                                        ? CanvaStudioTokens
                                                              .headerViolet
                                                        : CanvaStudioTokens
                                                              .inkSecondary,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 2),
                                              InkWell(
                                                key: const ValueKey(
                                                  'canva-drawer-min-btn',
                                                ),
                                                onTap: () => setState(
                                                  () => _minimized = true,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                child: const Padding(
                                                  padding: EdgeInsets.all(2),
                                                  child: Icon(
                                                    Icons.minimize_rounded,
                                                    size: 15,
                                                    color: CanvaStudioTokens
                                                        .inkSecondary,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 2),
                                              InkWell(
                                                key: const ValueKey(
                                                  'canva-drawer-close-btn',
                                                ),
                                                onTap: () => ctrl
                                                    .selectCanvaRailTab(idx),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                child: const Padding(
                                                  padding: EdgeInsets.all(2),
                                                  child: Icon(
                                                    Icons.close_rounded,
                                                    size: 16,
                                                    color: CanvaStudioTokens
                                                        .inkSecondary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      Flexible(
                                        child: SingleChildScrollView(
                                          padding: const EdgeInsets.all(10),
                                          physics:
                                              const BouncingScrollPhysics(),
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
                                              onOpenFullLayers:
                                                  ctrl.toggleLayersPanel,
                                            ),
                                            6 => _buildMotionTab(
                                              ctrl,
                                              onOpenHub,
                                            ),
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
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDesignTab(LayoutDebugController ctrl) {
    final activeTheme = ctrl.effectiveDesignTheme.name;
    const quickThemes = <String>[
      'Cyber Lime Dark',
      'Neon Iron',
      'Futuristic Ice Glass',
      'Emerald Pearl',
      'Cobalt Velvet',
      'Sunset Peach Clay',
      'Rose Gold Luxe',
      'Gold Luxe',
    ];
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
          '1-Tap Built-in Themes',
          style: TextStyle(
            color: CanvaStudioTokens.inkSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final themeName in quickThemes)
              CanvaMiniChip(
                label: themeName,
                active: activeTheme == themeName,
                onTap: () {
                  final found = kAllBuiltinDesignThemes
                      .cast<StudioDesignTheme?>()
                      .firstWhere(
                        (t) => t?.name == themeName,
                        orElse: () => null,
                      );
                  if (found != null) ctrl.applyDesignTheme(found);
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Borders, Spacing & Backups',
          style: TextStyle(
            color: CanvaStudioTokens.inkSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            CanvaMiniChip(
              label: 'Rim 1.2dp',
              onTap: () {
                for (final tid in const [
                  'PassFrame',
                  'CheckIn',
                  'Freeze',
                  'Attend',
                  'Workout',
                  'PayKPI',
                  'Body',
                ]) {
                  final ov = ctrl.overrideFor(tid);
                  ctrl.updateElement(tid, ov.copyWith(borderWidth: 1.2));
                }
              },
            ),
            CanvaMiniChip(
              label: 'Soft R:18',
              onTap: () {
                for (final tid in const [
                  'CheckIn',
                  'Freeze',
                  'Attend',
                  'Workout',
                  'PayKPI',
                  'Body',
                ]) {
                  final ov = ctrl.overrideFor(tid);
                  ctrl.updateElement(tid, ov.copyWith(borderRadius: 18.0));
                }
              },
            ),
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
    final activeFont = id != null
        ? (ov.fontFamily ?? ctrl.dashboardFontFamily ?? 'PlusJakartaSans')
        : (ctrl.dashboardFontFamily ?? 'PlusJakartaSans');
    const quickFonts = <(String, String)>[
      ('PlusJakartaSans', 'Jakarta'),
      ('SpaceGrotesk', 'Grotesk'),
      ('Outfit', 'Outfit'),
      ('Poppins', 'Poppins'),
      ('Sora', 'Sora'),
      ('Montserrat', 'Montserrat'),
      ('PlayfairDisplay', 'Playfair'),
      ('gf:Orbitron', 'Orbitron'),
      ('monospace', 'Mono'),
    ];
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
          id == null ? 'Global Dashboard Font' : 'Font Family · $id',
          style: const TextStyle(
            color: CanvaStudioTokens.inkSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final item in quickFonts)
              CanvaMiniChip(
                label: item.$2,
                active: activeFont == item.$1,
                onTap: () {
                  if (id != null) {
                    ctrl.updateElement(id, ov.copyWith(fontFamily: item.$1));
                  } else {
                    ctrl.setDashboardFontFamily(item.$1);
                  }
                },
              ),
          ],
        ),
        if (id != null) ...[
          const SizedBox(height: 8),
          const Text(
            'Size, Spacing & Weight',
            style: TextStyle(
              color: CanvaStudioTokens.inkSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              CanvaMiniChip(
                label: 'A-',
                onTap: () => ctrl.updateElement(
                  id,
                  ov.copyWith(
                    fontSizeDelta: (ov.fontSizeDelta - 1.0).clamp(-8.0, 14.0),
                  ),
                ),
              ),
              CanvaMiniChip(
                label: 'A+',
                onTap: () => ctrl.updateElement(
                  id,
                  ov.copyWith(
                    fontSizeDelta: (ov.fontSizeDelta + 1.0).clamp(-8.0, 14.0),
                  ),
                ),
              ),
              CanvaMiniChip(
                label: 'Track-',
                onTap: () => ctrl.updateElement(
                  id,
                  ov.copyWith(
                    letterSpacingDelta: (ov.letterSpacingDelta - 0.3).clamp(
                      -2.0,
                      6.0,
                    ),
                  ),
                ),
              ),
              CanvaMiniChip(
                label: 'Track+',
                onTap: () => ctrl.updateElement(
                  id,
                  ov.copyWith(
                    letterSpacingDelta: (ov.letterSpacingDelta + 0.3).clamp(
                      -2.0,
                      6.0,
                    ),
                  ),
                ),
              ),
              CanvaMiniChip(
                label: 'Med',
                active: ov.fontWeightLevel == 1,
                onTap: () =>
                    ctrl.updateElement(id, ov.copyWith(fontWeightLevel: 1)),
              ),
              CanvaMiniChip(
                label: 'Bold',
                active: ov.fontWeightLevel == 2,
                onTap: () =>
                    ctrl.updateElement(id, ov.copyWith(fontWeightLevel: 2)),
              ),
              CanvaMiniChip(
                label: '900',
                active: ov.fontWeightLevel == 3,
                onTap: () =>
                    ctrl.updateElement(id, ov.copyWith(fontWeightLevel: 3)),
              ),
            ],
          ),
        ],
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
            onTap: () => widget.onOpenCutout(ctrl.selectedId!),
          ),
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            CanvaMiniChip(
              label: ctrl.editMode ? 'Editing ✓' : 'Pan/Tap',
              active: ctrl.editMode,
              onTap: ctrl.toggleEditMode,
            ),
            CanvaMiniChip(
              label: 'Zoom −',
              onTap: () => ctrl.setCanvasZoomScale(
                (ctrl.canvasZoomScale - 0.15).clamp(0.45, 3.0),
              ),
            ),
            CanvaMiniChip(
              label: 'Zoom +',
              onTap: () => ctrl.setCanvasZoomScale(
                (ctrl.canvasZoomScale + 0.15).clamp(0.45, 3.0),
              ),
            ),
            CanvaMiniChip(
              label: '100%',
              active: (ctrl.canvasZoomScale - 1.0).abs() < 0.02,
              onTap: () => ctrl.setCanvasZoomScale(1.0),
            ),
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
            CanvaMiniChip(label: 'Layers', onTap: ctrl.toggleLayersPanel),
            CanvaMiniChip(
              label: 'Tune/Style',
              onTap: ctrl.toggleFocusedToolTray,
            ),
            CanvaMiniChip(
              label: 'Rot / Blur',
              active: ctrl.quickTransformDockOpen,
              onTap: ctrl.toggleQuickTransformDock,
            ),
            CanvaMiniChip(
              label: 'Skin: ${['Frost', 'Clear', 'Smoke'][ctrl.glassSkin % 3]}',
              onTap: ctrl.cycleGlassSkin,
            ),
            CanvaMiniChip(
              label: ctrl.simpleCreativeMode ? 'Simple' : 'Pro',
              active: !ctrl.simpleCreativeMode,
              onTap: ctrl.toggleSimpleCreativeMode,
            ),
            CanvaMiniChip(
              label: ctrl.outOfFrameGhostPreview
                  ? 'Out-Frame Ghost ✓'
                  : 'Out-Frame: Clip',
              active: ctrl.outOfFrameGhostPreview,
              onTap: ctrl.toggleOutOfFrameGhostPreview,
            ),
            CanvaMiniChip(
              label: MultiCursorOrchestrator.instance.stage3dEnabled
                  ? 'Side Workspace: ON'
                  : 'Side Workspace',
              active: MultiCursorOrchestrator.instance.stage3dEnabled,
              onTap: MultiCursorOrchestrator.instance.toggleStage3d,
            ),
            CanvaMiniChip(
              label:
                  MultiCursorOrchestrator.instance.previewActive ||
                      MultiCursorOrchestrator.instance.activeCount > 0
                  ? 'AI Team: ON'
                  : 'Run AI Team',
              active:
                  MultiCursorOrchestrator.instance.previewActive ||
                  MultiCursorOrchestrator.instance.activeCount > 0,
              onTap: () {
                if (MultiCursorOrchestrator.instance.previewActive ||
                    MultiCursorOrchestrator.instance.activeCount > 0) {
                  MultiCursorOrchestrator.instance.stopAll(
                    includePreview: true,
                  );
                } else {
                  unawaited(
                    MasterOrchestrator.instance.runNaturalGoal(
                      'Audit contrast, spacing & borders cleanly',
                      ctrl: ctrl,
                    ),
                  );
                }
              },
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
        const SizedBox(height: 6),
        Text(
          'Integrated Drag Bar tools live here — drag header to move anywhere.',
          style: const TextStyle(
            color: CanvaStudioTokens.inkMuted,
            fontSize: 8.5,
          ),
        ),
      ],
    );
  }

  Widget _buildMotionTab(LayoutDebugController ctrl, VoidCallback onOpenHub) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CanvaDrawerPrimaryCta(
          label: 'Open Motion & 3D Studio',
          icon: Icons.animation_rounded,
          onTap: ctrl.toggleMotionPanel,
        ),
        const SizedBox(height: 6),
        CanvaDrawerPrimaryCta(
          key: const ValueKey('canva-motion-lottie-hub-btn'),
          label: 'Lottie & SVG Motion Hub',
          icon: Icons.auto_awesome_motion_rounded,
          gradient: false,
          onTap: onOpenHub,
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
              label: 'Pro Tools (Stitch/Framer)',
              onTap: ctrl.toggleProToolsPanel,
            ),
          ],
        ),
      ],
    );
  }
}
