import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import '../runtime_ui_schema/live_ui_schema_engine.dart';
import 'canva_theme.dart';

/// Canva-authentic translucent Liquid Glass **Draggable Vertical Category Rail**
/// (`Design`, `Elements`, `Type`, `Uploads`, `Canvas`, `Stack`, `Animate`, `Apps`).
/// Drag the top grip to float the rail vertically anywhere on screen (or tap
/// collapse `>` to tuck it neatly out of the way).
class CanvaRightVerticalRail extends StatefulWidget {
  const CanvaRightVerticalRail({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<CanvaRightVerticalRail> createState() => _CanvaRightVerticalRailState();
}

class _CanvaRightVerticalRailState extends State<CanvaRightVerticalRail> {
  double _dragDx = 0.0;
  double _dragDy = 0.0;

  bool get _shouldShow {
    final ctrl = widget.ctrl;
    if (!ctrl.enabled || ctrl.toolBarHidden) return false;
    if (!LiveUiSchemaEngine.instance.showRightRail) return false;
    if (!ctrl.editMode && ctrl.canvaRailIndex < 0) return false;
    if (ctrl.panelExpanded ||
        ctrl.panelMaximized ||
        ctrl.layersPanelOpen ||
        ctrl.positionPanelOpen ||
        ctrl.assetsTrayOpen ||
        ctrl.shapesPanelOpen ||
        ctrl.pagesPanelOpen ||
        ctrl.featuresPanelOpen ||
        ctrl.proToolsPanelOpen ||
        ctrl.codePanelOpen ||
        ctrl.aiPanelOpen ||
        ctrl.pinterestPanelOpen ||
        ctrl.teamPanelOpen ||
        ctrl.motionPanelOpen ||
        ctrl.menuPanelOpen ||
        ctrl.refKitsPanelOpen ||
        ctrl.quickThemeTrayOpen) {
      return false;
    }
    return true;
  }

  static const _railItems = <({int idx, IconData icon, String label})>[
    (idx: 0, icon: Icons.palette_outlined, label: 'Design'),
    (idx: 1, icon: Icons.category_outlined, label: 'Elements'),
    (idx: 2, icon: Icons.title_rounded, label: 'Type'),
    (idx: 3, icon: Icons.cloud_upload_outlined, label: 'Uploads'),
    (idx: 4, icon: Icons.tune_rounded, label: 'Canvas'),
    (idx: 5, icon: Icons.layers_outlined, label: 'Stack'),
    (idx: 6, icon: Icons.animation_rounded, label: 'Animate'),
    (idx: 7, icon: Icons.apps_rounded, label: 'Apps'),
  ];

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    if (!_shouldShow) return const SizedBox.shrink();
    final baseTop = ctrl.selectedId != null
        ? 78.0
        : (ctrl.topBarMinimized ? 38.0 : 42.0);

    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          if (size.width < 16 || size.height < 16) {
            return const SizedBox.shrink();
          }
          final maxRight = (size.width - 58.0).clamp(4.0, size.width);
          final maxTop = (size.height - 200.0).clamp(44.0, size.height);
          final rightPos = (4.0 - _dragDx).clamp(4.0, maxRight);
          final topPos = (baseTop + _dragDy).clamp(40.0, maxTop);

          if (ctrl.canvaRailCollapsed) {
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  right: 4,
                  top: topPos + 16,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: const ValueKey('canva-rail-expand-btn'),
                      onTap: ctrl.toggleCanvaRailCollapsed,
                      borderRadius: BorderRadius.circular(18),
                      child: const CanvaLiquidGlassSurface(
                        borderRadius: 14,
                        blurSigma: 10,
                        child: SizedBox(
                          width: 28,
                          height: 44,
                          child: Icon(
                            Icons.chevron_left_rounded,
                            color: CanvaStudioTokens.headerViolet,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                right: rightPos,
                top: topPos,
                bottom: ctrl.toolBarMinimized ? 54 : 84,
                child: Builder(
                  builder: (_) {
                    ctrl.reportShellRect(
                      'CanvaRightRail',
                      Rect.fromLTWH(
                        (size.width - rightPos - 56.0).clamp(0.0, size.width),
                        topPos,
                        56.0,
                        (size.height -
                                topPos -
                                (ctrl.toolBarMinimized ? 54.0 : 84.0))
                            .clamp(120.0, size.height),
                      ),
                    );
                    return Align(
                      alignment: Alignment.topRight,
                      child: AnimatedOpacity(
                        opacity: ctrl.toolBarPeek ? 0.28 : 1.0,
                        duration: const Duration(milliseconds: 140),
                        child: Material(
                          key: const ValueKey('canva-right-vertical-rail'),
                          color: Colors.transparent,
                          child: CanvaLiquidGlassSurface(
                            borderRadius: 14,
                            blurSigma: 10,
                            padding: const EdgeInsets.symmetric(
                              vertical: 5,
                              horizontal: 3,
                            ),
                            child: SizedBox(
                              width: 50,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onPanUpdate: (d) => setState(() {
                                      _dragDx = (_dragDx + d.delta.dx).clamp(
                                        4.0 - maxRight,
                                        0.0,
                                      );
                                      _dragDy = (_dragDy + d.delta.dy).clamp(
                                        40.0 - baseTop,
                                        maxTop - baseTop,
                                      );
                                    }),
                                    onDoubleTap: () => setState(() {
                                      _dragDx = 0;
                                      _dragDy = 0;
                                    }),
                                    child: InkWell(
                                      key: const ValueKey(
                                        'canva-rail-collapse-btn',
                                      ),
                                      onTap: ctrl.toggleCanvaRailCollapsed,
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        width: 46,
                                        height: 22,
                                        decoration: BoxDecoration(
                                          color: CanvaStudioTokens.surfaceSoft,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.drag_indicator_rounded,
                                              size: 11,
                                              color: CanvaStudioTokens.inkMuted,
                                            ),
                                            Icon(
                                              Icons.chevron_right_rounded,
                                              size: 13,
                                              color: CanvaStudioTokens
                                                  .inkSecondary,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Flexible(
                                    child: SingleChildScrollView(
                                      physics: const BouncingScrollPhysics(),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          for (final item in _railItems)
                                            _RailCategoryButton(
                                              key: ValueKey(
                                                'canva-rail-tab-${item.idx}',
                                              ),
                                              icon: item.icon,
                                              label: item.label,
                                              active:
                                                  ctrl.canvaRailIndex ==
                                                  item.idx,
                                              badgeProgress: item.idx == 3
                                                  ? ctrl.uploadProgress
                                                  : null,
                                              onTap: () => ctrl
                                                  .selectCanvaRailTab(item.idx),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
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
}

class _RailCategoryButton extends StatelessWidget {
  const _RailCategoryButton({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.badgeProgress,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final double? badgeProgress;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 48,
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
          decoration: BoxDecoration(
            gradient: active ? CanvaStudioTokens.brandGradient : null,
            color: active ? null : CanvaStudioTokens.surfaceSoft,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? Colors.white54 : Colors.transparent,
              width: 0.8,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: active ? Colors.white : CanvaStudioTokens.inkPrimary,
                  ),
                  if (badgeProgress != null)
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        value: badgeProgress,
                        strokeWidth: 2,
                        color: CanvaStudioTokens.headerTeal,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    color: active
                        ? Colors.white
                        : CanvaStudioTokens.inkSecondary,
                    fontSize: 8.2,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
