import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import '../agent_runtime/menu_friction_tracker.dart';
import 'canva_theme.dart';
import 'studio_chrome_geometry.dart';

const List<String> kCanvaTextFxNames = <String>[
  'None',
  'Shadow',
  'Lift',
  'Hollow',
  'Splice',
  'Echo',
  'Glitch',
  'Neon',
];

/// Canva-style TOP Horizontal Contextual Action Bar appearing directly below
/// the Top Gradient Header whenever any element or shape is selected.
/// Freely draggable via left grip (double-tap resets), collapsible to a
/// compact `[targetId · Expand]` pill, and closable (`×` deselects target).
class CanvaContextualActionBar extends StatefulWidget {
  const CanvaContextualActionBar({
    super.key,
    required this.ctrl,
    required this.onOpenCutout,
  });

  final LayoutDebugController ctrl;
  final Future<void> Function(String id) onOpenCutout;

  @override
  State<CanvaContextualActionBar> createState() =>
      _CanvaContextualActionBarState();
}

class _CanvaContextualActionBarState extends State<CanvaContextualActionBar> {
  final GlobalKey _ctxKey = GlobalKey();
  double _dragDx = 0.0;
  double _dragDy = 0.0;
  bool _minimized = false;

  bool get _shouldShow {
    final ctrl = widget.ctrl;
    if (!ctrl.enabled || ctrl.selectedId == null || ctrl.toolBarHidden) {
      return false;
    }
    if (ctrl.panelMaximized || ctrl.canvaResizeOpen) {
      return false;
    }
    return true;
  }

  void _onDragUpdate(DragUpdateDetails d, Size size, double defaultTop) {
    setState(() {
      final maxLeft = (size.width - 130.0).clamp(4.0, size.width);
      final maxTop = (size.height - 42.0).clamp(4.0, size.height);
      _dragDx = (_dragDx + d.delta.dx).clamp(4.0 - 6.0, maxLeft - 6.0);
      _dragDy = (_dragDy + d.delta.dy).clamp(
        4.0 - defaultTop,
        maxTop - defaultTop,
      );
    });
  }

  void _resetPosition() {
    setState(() {
      _dragDx = 0.0;
      _dragDy = 0.0;
    });
  }

  Widget _buildDragGrip(Size size, double defaultTop) {
    return GestureDetector(
      key: const ValueKey('canva-ctx-drag-grip'),
      behavior: HitTestBehavior.opaque,
      onPanUpdate: (d) => _onDragUpdate(d, size, defaultTop),
      onDoubleTap: _resetPosition,
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 3, vertical: 6),
        child: Icon(
          Icons.drag_indicator_rounded,
          size: 13,
          color: CanvaStudioTokens.inkMuted,
        ),
      ),
    );
  }

  Widget _buildCloseButton(LayoutDebugController ctrl) {
    return InkWell(
      key: const ValueKey('canva-ctx-close-btn'),
      onTap: () {
        setState(() => _minimized = false);
        ctrl.selectElement(null);
      },
      borderRadius: BorderRadius.circular(10),
      child: const Padding(
        padding: EdgeInsets.all(3),
        child: Icon(
          Icons.close_rounded,
          size: 14.5,
          color: CanvaStudioTokens.inkSecondary,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_shouldShow) {
      widget.ctrl.reportShellRect('CanvaContextualBar', null);
      return const SizedBox.shrink();
    }
    final ctrl = widget.ctrl;
    final id = ctrl.selectedId!;
    final targetLabel = id.replaceFirst('Shape:', '⬡ ');
    final defaultTop = StudioChromeGeometry.contextualBarTop(ctrl);
    StudioChromeGeometry.scheduleReportRect(
      ctrl,
      'CanvaContextualBar',
      _ctxKey,
    );

    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          if (size.width < 16 || size.height < 16) {
            return const SizedBox.shrink();
          }
          final maxLeft = (size.width - 130.0).clamp(4.0, size.width);
          final maxTop = (size.height - 42.0).clamp(4.0, size.height);
          final leftPos = (6.0 + _dragDx).clamp(4.0, maxLeft);
          final topPos = (defaultTop + _dragDy).clamp(4.0, maxTop);
          final maxBarWidth = (size.width - leftPos - 6.0).clamp(
            124.0,
            size.width - 12.0,
          );

          if (_minimized) {
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: leftPos,
                  top: topPos,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxBarWidth),
                    child: AnimatedOpacity(
                      opacity: ctrl.toolBarPeek ? 0.28 : 1.0,
                      duration: const Duration(milliseconds: 140),
                      child: Material(
                        key: const ValueKey('canva-contextual-action-bar'),
                        color: Colors.transparent,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanUpdate: (d) =>
                              _onDragUpdate(d, size, defaultTop),
                          child: Container(
                            height: 30,
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            decoration: BoxDecoration(
                              color: CanvaStudioTokens.surfaceWhite,
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: CanvaStudioTokens.headerViolet
                                    .withValues(alpha: 0.45),
                                width: 1.0,
                              ),
                              boxShadow: CanvaStudioTokens.floatingShadow,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildDragGrip(size, defaultTop),
                                Flexible(
                                  child: InkWell(
                                    key: const ValueKey('canva-ctx-min-btn'),
                                    onTap: () =>
                                        setState(() => _minimized = false),
                                    borderRadius: BorderRadius.circular(11),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2.5,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient:
                                            CanvaStudioTokens.brandGradient,
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              '$targetLabel · Expand',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 9.4,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          const Icon(
                                            Icons.open_in_full_rounded,
                                            size: 11,
                                            color: Colors.white,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                const SizedBox(width: 4),
                                _buildCloseButton(ctrl),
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

          final ov = ctrl.overrideFor(id);
          final shape = id.startsWith('Shape:') ? ctrl.shapeById(id) : null;
          final kind = ctrl.targetKindFor(id);
          final effectiveImg = ctrl.effectiveImage(id, null);
          final hasImg =
              kind == 'image' ||
              (effectiveImg != null && effectiveImg.isNotEmpty) ||
              (ov.bgImageSource != null && ov.bgImageSource!.isNotEmpty);
          final isText = kind == 'text';
          final isLocked = shape?.locked ?? ov.locked;
          final isHidden = ov.hidden;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: leftPos,
                top: topPos,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxBarWidth),
                  child: AnimatedOpacity(
                    opacity: ctrl.toolBarPeek ? 0.28 : 1.0,
                    duration: const Duration(milliseconds: 140),
                    child: Material(
                      key: const ValueKey('canva-contextual-action-bar'),
                      color: Colors.transparent,
                      child: Container(
                        key: _ctxKey,
                        height: 34,
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(
                          color: CanvaStudioTokens.surfaceWhite,
                          borderRadius: BorderRadius.circular(17),
                          border: Border.all(
                            color: CanvaStudioTokens.headerViolet.withValues(
                              alpha: 0.40,
                            ),
                            width: 1.0,
                          ),
                          boxShadow: CanvaStudioTokens.floatingShadow,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildDragGrip(size, defaultTop),
                            Flexible(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                padding: const EdgeInsets.only(right: 6),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2.5,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient:
                                            CanvaStudioTokens.brandGradient,
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                      child: Text(
                                        targetLabel,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9.2,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    ...() {
                                      final tracker =
                                          MenuFrictionTracker.instance;
                                      final entries = <({String id, Widget pill})>[
                                        (
                                          id: 'ctx:edit',
                                          pill: _CtxPill(
                                            key: const ValueKey(
                                              'canva-ctx-edit-btn',
                                            ),
                                            icon: Icons.tune_rounded,
                                            label: 'Edit',
                                            accent: const Color(0xFF0284C7),
                                            onTap: () {
                                              tracker.recordToolUse('ctx:edit');
                                              ctrl.openInspectorForSelected();
                                            },
                                          ),
                                        ),
                                        (
                                          id: 'ctx:style_tray',
                                          pill: _CtxPill(
                                            key: const ValueKey(
                                              'canva-ctx-style-tray-btn',
                                            ),
                                            icon: Icons.blur_on_rounded,
                                            label: 'Glass·FX',
                                            accent:
                                                CanvaStudioTokens.headerViolet,
                                            active: ctrl.focusedToolTrayOpen,
                                            onTap: () {
                                              tracker.recordToolUse(
                                                'ctx:style_tray',
                                              );
                                              ctrl.toggleFocusedToolTray();
                                            },
                                          ),
                                        ),
                                        if (hasImg) ...[
                                          (
                                            id: 'ctx:autoadj',
                                            pill: _CtxPill(
                                              key: const ValueKey(
                                                'canva-ctx-autoadj-btn',
                                              ),
                                              icon: Icons.auto_fix_high_rounded,
                                              label: ov.imgContrast > 0.05
                                                  ? 'Auto-Adj ✓'
                                                  : 'Auto-Adj',
                                              accent: CanvaStudioTokens
                                                  .headerViolet,
                                              active: ov.imgContrast > 0.05,
                                              onTap: () {
                                                tracker.recordToolUse(
                                                  'ctx:autoadj',
                                                );
                                                ctrl.autoAdjustImage(id);
                                              },
                                            ),
                                          ),
                                          (
                                            id: 'ctx:bgremove',
                                            pill: _CtxPill(
                                              key: const ValueKey(
                                                'canva-ctx-bgremove-btn',
                                              ),
                                              icon: Icons.layers_clear_rounded,
                                              label: 'BG Remover',
                                              accent: const Color(0xFF0891B2),
                                              onTap: () {
                                                tracker.recordToolUse(
                                                  'ctx:bgremove',
                                                );
                                                ctrl.removeBackgroundFromElement(
                                                  id,
                                                );
                                              },
                                            ),
                                          ),
                                          (
                                            id: 'ctx:eraser',
                                            pill: _CtxPill(
                                              key: const ValueKey(
                                                'canva-ctx-eraser-btn',
                                              ),
                                              icon: Icons.content_cut_rounded,
                                              label: 'Eraser',
                                              accent: const Color(0xFF059669),
                                              onTap: () {
                                                tracker.recordToolUse(
                                                  'ctx:eraser',
                                                );
                                                widget.onOpenCutout(id);
                                              },
                                            ),
                                          ),
                                          (
                                            id: 'ctx:fliph',
                                            pill: _CtxPill(
                                              key: const ValueKey(
                                                'canva-ctx-fliph-btn',
                                              ),
                                              icon: Icons.flip_rounded,
                                              label: 'Flip H',
                                              accent: const Color(0xFF2563EB),
                                              active: ov.imgFlipH,
                                              onTap: () {
                                                tracker.recordToolUse(
                                                  'ctx:fliph',
                                                );
                                                ctrl.updateElement(
                                                  id,
                                                  ov.copyWith(
                                                    imgFlipH: !ov.imgFlipH,
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                          (
                                            id: 'ctx:flipv',
                                            pill: _CtxPill(
                                              key: const ValueKey(
                                                'canva-ctx-flipv-btn',
                                              ),
                                              icon: Icons.swap_vert_rounded,
                                              label: 'Flip V',
                                              accent: const Color(0xFF2563EB),
                                              active: ov.imgFlipV,
                                              onTap: () {
                                                tracker.recordToolUse(
                                                  'ctx:flipv',
                                                );
                                                ctrl.updateElement(
                                                  id,
                                                  ov.copyWith(
                                                    imgFlipV: !ov.imgFlipV,
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ],
                                        if (isText) ...[
                                          (
                                            id: 'ctx:font',
                                            pill: _CtxPill(
                                              key: const ValueKey(
                                                'canva-ctx-font-btn',
                                              ),
                                              icon: Icons.text_fields_rounded,
                                              label: 'Font',
                                              accent: const Color(0xFF0284C7),
                                              onTap: () {
                                                tracker.recordToolUse(
                                                  'ctx:font',
                                                );
                                                ctrl.openInspectorForSelected(
                                                  tab: 1,
                                                );
                                              },
                                            ),
                                          ),
                                          (
                                            id: 'ctx:textfx',
                                            pill: _CtxPill(
                                              key: const ValueKey(
                                                'canva-ctx-textfx-btn',
                                              ),
                                              icon: Icons.blur_on_rounded,
                                              label:
                                                  'FX: ${kCanvaTextFxNames[ov.textFxStyle.clamp(0, kCanvaTextFxNames.length - 1)]}',
                                              accent: const Color(0xFFDB2777),
                                              active: ov.textFxStyle > 0,
                                              onTap: () {
                                                tracker.recordToolUse(
                                                  'ctx:textfx',
                                                );
                                                ctrl.cycleTextEffectPreset(id);
                                              },
                                            ),
                                          ),
                                        ],
                                        (
                                          id: 'ctx:corner',
                                          pill: _CtxPill(
                                            key: const ValueKey(
                                              'canva-ctx-corner-btn',
                                            ),
                                            icon: Icons.rounded_corner_rounded,
                                            label:
                                                'R:${((shape?.cornerRadius ?? ov.borderRadius ?? 0)).round()}',
                                            accent: const Color(0xFFD97706),
                                            active:
                                                (shape?.cornerRadius ??
                                                    ov.borderRadius ??
                                                    0) >
                                                0.5,
                                            onTap: () {
                                              tracker.recordToolUse(
                                                'ctx:corner',
                                              );
                                              ctrl.cycleCornerRadius(id);
                                            },
                                          ),
                                        ),
                                        (
                                          id: 'ctx:opacity',
                                          pill: _CtxPill(
                                            key: const ValueKey(
                                              'canva-ctx-opacity-btn',
                                            ),
                                            icon: Icons.opacity_rounded,
                                            label:
                                                '${(((shape?.opacity ?? ov.opacity) * 100)).round()}%',
                                            accent: const Color(0xFF475569),
                                            active:
                                                (shape?.opacity ?? ov.opacity) <
                                                0.99,
                                            onTap: () {
                                              tracker.recordToolUse(
                                                'ctx:opacity',
                                              );
                                              ctrl.cycleOpacity(id);
                                            },
                                          ),
                                        ),
                                        (
                                          id: 'ctx:position',
                                          pill: _CtxPill(
                                            key: const ValueKey(
                                              'canva-ctx-position-btn',
                                            ),
                                            icon: Icons.layers_rounded,
                                            label: 'Position',
                                            accent: const Color(0xFF65A30D),
                                            onTap: () {
                                              tracker.recordToolUse(
                                                'ctx:position',
                                              );
                                              ctrl.togglePositionPanel();
                                            },
                                          ),
                                        ),
                                        (
                                          id: 'ctx:copystyle',
                                          pill: _CtxPill(
                                            key: const ValueKey(
                                              'canva-ctx-copystyle-btn',
                                            ),
                                            icon: ctrl.canPasteStyle
                                                ? Icons.format_paint_rounded
                                                : Icons.copy_rounded,
                                            label: ctrl.canPasteStyle
                                                ? 'Paste Style'
                                                : 'Copy Style',
                                            accent: const Color(0xFF0284C7),
                                            onTap: () {
                                              tracker.recordToolUse(
                                                'ctx:copystyle',
                                              );
                                              ctrl.canPasteStyle
                                                  ? ctrl.pasteStyle(id)
                                                  : ctrl.copyStyle(id);
                                            },
                                          ),
                                        ),
                                        if (shape != null)
                                          (
                                            id: 'ctx:duplicate',
                                            pill: _CtxPill(
                                              key: const ValueKey(
                                                'canva-ctx-duplicate-btn',
                                              ),
                                              icon: Icons
                                                  .control_point_duplicate_rounded,
                                              label: 'Duplicate',
                                              accent: const Color(0xFF059669),
                                              onTap: () {
                                                tracker.recordToolUse(
                                                  'ctx:duplicate',
                                                );
                                                ctrl.duplicateShape(shape.id);
                                              },
                                            ),
                                          ),
                                        (
                                          id: 'ctx:lock',
                                          pill: _CtxPill(
                                            key: const ValueKey(
                                              'canva-ctx-lock-btn',
                                            ),
                                            icon: isLocked
                                                ? Icons.lock_rounded
                                                : Icons.lock_open_rounded,
                                            label: isLocked ? 'Locked' : 'Lock',
                                            accent: const Color(0xFFD97706),
                                            active: isLocked,
                                            onTap: () {
                                              tracker.recordToolUse('ctx:lock');
                                              shape != null
                                                  ? ctrl.toggleShapeLocked(
                                                      shape.id,
                                                    )
                                                  : ctrl.toggleElementLock(id);
                                            },
                                          ),
                                        ),
                                        (
                                          id: 'ctx:hide',
                                          pill: _CtxPill(
                                            key: const ValueKey(
                                              'canva-ctx-hide-btn',
                                            ),
                                            icon: isHidden
                                                ? Icons.visibility_rounded
                                                : Icons.visibility_off_rounded,
                                            label: isHidden ? 'Show' : 'Hide',
                                            accent: const Color(0xFFDC2626),
                                            active: isHidden,
                                            onTap: () {
                                              tracker.recordToolUse('ctx:hide');
                                              ctrl.updateElement(
                                                id,
                                                ov.copyWith(hidden: !ov.hidden),
                                              );
                                            },
                                          ),
                                        ),
                                      ];
                                      return tracker
                                          .sortItems(entries, (e) => e.id)
                                          .map((e) => e.pill)
                                          .toList();
                                    }(),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            InkWell(
                              key: const ValueKey('canva-ctx-min-btn'),
                              onTap: () => setState(() => _minimized = true),
                              borderRadius: BorderRadius.circular(10),
                              child: const Padding(
                                padding: EdgeInsets.all(3),
                                child: Icon(
                                  Icons.minimize_rounded,
                                  size: 14,
                                  color: CanvaStudioTokens.inkSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            _buildCloseButton(ctrl),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CtxPill extends StatelessWidget {
  const _CtxPill({
    super.key,
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
            decoration: BoxDecoration(
              color: active
                  ? accent.withValues(alpha: 0.16)
                  : CanvaStudioTokens.surfaceSoft,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: active ? accent : CanvaStudioTokens.borderLight,
                width: 0.9,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 12, color: accent),
                const SizedBox(width: 3.5),
                Text(
                  label,
                  style: TextStyle(
                    color: active
                        ? CanvaStudioTokens.inkPrimary
                        : const Color(0xFF1E293B),
                    fontSize: 9.8,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
