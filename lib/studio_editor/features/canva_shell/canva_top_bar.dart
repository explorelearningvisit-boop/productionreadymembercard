import 'package:flutter/material.dart';

import '../../studio_canva_export_sheet.dart';
import '../../studio_controller.dart';
import '../runtime_ui_schema/live_ui_schema_engine.dart';
import 'canva_theme.dart';
import 'studio_chrome_geometry.dart';

/// Canva-style top global header bar (`#00C4CC -> #7D2AE8`) fitted cleanly to
/// 320/360/390dp phone viewports with Resize, Edit/Tap mode, Undo/Redo, AI,
/// Peek, Minimize-to-Pill, Hide, Export & Done — freely draggable via left grip.
class CanvaTopWorkspaceBar extends StatefulWidget {
  const CanvaTopWorkspaceBar({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<CanvaTopWorkspaceBar> createState() => _CanvaTopWorkspaceBarState();
}

class _CanvaTopWorkspaceBarState extends State<CanvaTopWorkspaceBar> {
  final GlobalKey _barKey = GlobalKey();
  double _top = 2.0;
  double _left = 6.0;

  void _reportBarRect() {
    StudioChromeGeometry.scheduleReportRect(
      widget.ctrl,
      'CanvaTopBar',
      _barKey,
    );
  }

  void _onDragUpdate(DragUpdateDetails d, Size size) {
    setState(() {
      final maxLeft = widget.ctrl.topBarMinimized
          ? (size.width - 140.0).clamp(2.0, size.width)
          : (size.width - 160.0).clamp(2.0, size.width);
      final maxTop = (size.height - 42.0).clamp(2.0, size.height);
      _left = (_left + d.delta.dx).clamp(2.0, maxLeft);
      _top = (_top + d.delta.dy).clamp(2.0, maxTop);
    });
  }

  void _resetPosition() {
    setState(() {
      _top = 2.0;
      _left = 6.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    if (!ctrl.enabled || ctrl.toolBarHidden) {
      return const SizedBox.shrink();
    }
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          if (size.width < 16 || size.height < 16) {
            return const SizedBox.shrink();
          }
          final maxTop = (size.height - 42.0).clamp(2.0, size.height);
          final clampedTop = _top.clamp(2.0, maxTop);
          final maxLeft = ctrl.topBarMinimized
              ? (size.width - 140.0).clamp(2.0, size.width)
              : (size.width - 160.0).clamp(2.0, size.width);
          final clampedLeft = _left.clamp(2.0, maxLeft);
          final availableWidth = (size.width - clampedLeft - 6.0).clamp(
            120.0,
            size.width - 12.0,
          );

          if (ctrl.topBarMinimized) {
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: clampedLeft,
                  top: clampedTop,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: availableWidth),
                    child: AnimatedOpacity(
                      opacity: ctrl.toolBarPeek ? 0.28 : 1.0,
                      duration: const Duration(milliseconds: 140),
                      child: Material(
                        key: const ValueKey('canva-top-workspace-bar'),
                        color: Colors.transparent,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanUpdate: (d) => _onDragUpdate(d, size),
                          child: Container(
                            key: const ValueKey('canva-top-minimized-pill'),
                            height: 30,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(
                              gradient: CanvaStudioTokens.brandGradient,
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.35),
                                width: 0.8,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x44000000),
                                  blurRadius: 8,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GestureDetector(
                                  key: const ValueKey('canva-top-drag-grip'),
                                  behavior: HitTestBehavior.opaque,
                                  onDoubleTap: _resetPosition,
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 2,
                                      vertical: 5,
                                    ),
                                    child: Icon(
                                      Icons.drag_indicator_rounded,
                                      size: 13,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: InkWell(
                                      key: const ValueKey('canva-top-min-btn'),
                                      onTap: ctrl.toggleTopBarMinimized,
                                      borderRadius: BorderRadius.circular(10),
                                      child: const Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 3,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.auto_awesome_mosaic_rounded,
                                              size: 12,
                                              color: Colors.white,
                                            ),
                                            SizedBox(width: 4),
                                            Text(
                                              'Studio · Expand',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            SizedBox(width: 4),
                                            Icon(
                                              Icons.open_in_full_rounded,
                                              size: 12,
                                              color: Colors.white,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          final schema = LiveUiSchemaEngine.instance;
          final frameLabel = ctrl.previewWidth <= 0
              ? 'Auto'
              : '${ctrl.previewWidth.toInt()}dp';
          final zoomPct = '${(ctrl.canvasZoomScale * 100).round()}%';

          _reportBarRect();
          return ListenableBuilder(
            listenable: schema,
            builder: (context, _) {
              final barGradient =
                  (schema.topBarStartHex != null && schema.topBarEndHex != null)
                  ? LinearGradient(
                      colors: [
                        Color(schema.topBarStartHex!),
                        Color(schema.topBarEndHex!),
                      ],
                    )
                  : CanvaStudioTokens.brandGradient;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: clampedLeft,
                    top: clampedTop,
                    width: availableWidth,
                    child: AnimatedOpacity(
                      opacity: ctrl.toolBarPeek ? 0.28 : 1.0,
                      duration: const Duration(milliseconds: 140),
                      child: Material(
                        key: const ValueKey('canva-top-workspace-bar'),
                        color: Colors.transparent,
                        child: Container(
                          key: _barKey,
                          height: schema.topBarHeight,
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          decoration: BoxDecoration(
                            gradient: barGradient,
                            borderRadius: BorderRadius.circular(11),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x44000000),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              GestureDetector(
                                key: const ValueKey('canva-top-drag-grip'),
                                behavior: HitTestBehavior.opaque,
                                onPanUpdate: (d) => _onDragUpdate(d, size),
                                onDoubleTap: _resetPosition,
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 2,
                                    vertical: 6,
                                  ),
                                  child: Icon(
                                    Icons.drag_indicator_rounded,
                                    size: 14,
                                    color: Colors.white70,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.auto_awesome_mosaic_rounded,
                                size: 13.5,
                                color: Colors.white,
                              ),
                              if (size.width >= 355) ...[
                                const SizedBox(width: 3),
                                Text(
                                  schema.topBarTitle,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                              const SizedBox(width: 4),
                              Expanded(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _TopHeaderBtn(
                                        key: const ValueKey(
                                          'canva-top-resize-btn',
                                        ),
                                        icon: Icons.aspect_ratio_rounded,
                                        label: '$frameLabel·$zoomPct',
                                        active: ctrl.canvaResizeOpen,
                                        onTap: ctrl.toggleCanvaResizeMenu,
                                      ),
                                      _TopHeaderBtn(
                                        key: const ValueKey(
                                          'canva-top-mode-btn',
                                        ),
                                        icon: ctrl.editMode
                                            ? Icons.touch_app_rounded
                                            : Icons.ads_click_rounded,
                                        label: ctrl.editMode ? 'Edit' : 'Tap',
                                        active: ctrl.editMode,
                                        onTap: ctrl.toggleEditMode,
                                      ),
                                      _TopIconBtn(
                                        key: const ValueKey(
                                          'canva-top-undo-btn',
                                        ),
                                        icon: Icons.undo_rounded,
                                        tooltip: 'Undo',
                                        enabled: ctrl.canUndo,
                                        onTap: ctrl.undo,
                                      ),
                                      _TopIconBtn(
                                        key: const ValueKey(
                                          'canva-top-redo-btn',
                                        ),
                                        icon: Icons.redo_rounded,
                                        tooltip: 'Redo',
                                        enabled: ctrl.canRedo,
                                        onTap: ctrl.redo,
                                      ),
                                      _TopHeaderBtn(
                                        key: const ValueKey(
                                          'canva-top-simple-btn',
                                        ),
                                        icon: ctrl.canvaDockOnly
                                            ? Icons.auto_awesome_outlined
                                            : Icons.tune_rounded,
                                        label: ctrl.canvaDockOnly
                                            ? 'Clean'
                                            : 'Pro',
                                        active: ctrl.canvaDockOnly,
                                        onTap: ctrl.toggleCanvaDockOnly,
                                      ),
                                      _TopHeaderBtn(
                                        key: const ValueKey(
                                          'canva-top-pinai-btn',
                                        ),
                                        icon: Icons.auto_fix_high_rounded,
                                        label: 'Pin',
                                        active: ctrl.pinterestPanelOpen,
                                        onTap: ctrl.togglePinterestPanel,
                                      ),
                                      _TopHeaderBtn(
                                        key: const ValueKey('canva-top-ai-btn'),
                                        icon: Icons.auto_awesome_rounded,
                                        label: 'AI',
                                        active: ctrl.aiPanelOpen,
                                        onTap: ctrl.toggleAiPanel,
                                      ),
                                      _TopIconBtn(
                                        key: const ValueKey(
                                          'canva-top-export-btn',
                                        ),
                                        icon: Icons.ios_share_rounded,
                                        tooltip: 'Export / Share',
                                        enabled: true,
                                        onTap: () =>
                                            StudioCanvaExportSheet.show(
                                              context,
                                              ctrl,
                                            ),
                                      ),
                                      _TopIconBtn(
                                        key: const ValueKey(
                                          'canva-top-hide-btn',
                                        ),
                                        icon: Icons.close_rounded,
                                        tooltip: 'Hide Studio bars',
                                        enabled: true,
                                        onTap: ctrl.toggleToolBarHidden,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 2),
                              _TopIconBtn(
                                key: const ValueKey('canva-top-peek-btn'),
                                icon: ctrl.toolBarPeek
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                                tooltip: ctrl.toolBarPeek
                                    ? 'Solid bars'
                                    : 'Peek behind bars',
                                enabled: true,
                                active: ctrl.toolBarPeek,
                                onTap: ctrl.toggleToolBarPeek,
                              ),
                              _TopIconBtn(
                                key: const ValueKey('canva-top-min-btn'),
                                icon: Icons.minimize_rounded,
                                tooltip: 'Minimize bar',
                                enabled: true,
                                onTap: ctrl.toggleTopBarMinimized,
                              ),
                              _TopHeaderBtn(
                                key: const ValueKey('canva-top-done-btn'),
                                icon: Icons.check_circle_outline_rounded,
                                label: 'Done',
                                active: false,
                                onTap: ctrl.toggleEnabled,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _TopHeaderBtn extends StatelessWidget {
  const _TopHeaderBtn({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 3),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3.5),
          decoration: BoxDecoration(
            color: active
                ? const Color(0xD90F172A)
                : Colors.black.withValues(alpha: 0.24),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Colors.white.withValues(alpha: active ? 0.90 : 0.26),
              width: 0.8,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 11.5, color: Colors.white),
              const SizedBox(width: 2.5),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopIconBtn extends StatelessWidget {
  const _TopIconBtn({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 3),
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(4.5),
            decoration: BoxDecoration(
              color: active
                  ? const Color(0xD90F172A)
                  : Colors.black.withValues(alpha: enabled ? 0.24 : 0.12),
              borderRadius: BorderRadius.circular(8),
              border: active
                  ? Border.all(
                      color: Colors.white.withValues(alpha: 0.88),
                      width: 0.8,
                    )
                  : null,
            ),
            child: Icon(
              icon,
              size: 13,
              color: enabled
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.58),
            ),
          ),
        ),
      ),
    );
  }
}
