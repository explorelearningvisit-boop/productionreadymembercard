import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import 'canva_theme.dart';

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
class CanvaContextualActionBar extends StatelessWidget {
  const CanvaContextualActionBar({
    super.key,
    required this.ctrl,
    required this.onOpenCutout,
  });

  final LayoutDebugController ctrl;
  final Future<void> Function(String id) onOpenCutout;

  bool get _shouldShow {
    if (!ctrl.enabled || ctrl.selectedId == null || ctrl.toolBarHidden) {
      return false;
    }
    if (ctrl.panelMaximized || ctrl.canvaResizeOpen) {
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    if (!_shouldShow) return const SizedBox.shrink();
    final id = ctrl.selectedId!;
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
    final mediaW = MediaQuery.sizeOf(context).width;

    return Positioned(
      left: 6,
      right: 6,
      top: 39,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: mediaW - 12),
          child: Material(
            key: const ValueKey('canva-contextual-action-bar'),
            color: Colors.transparent,
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: CanvaStudioTokens.surfaceWhite,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: CanvaStudioTokens.headerViolet.withValues(alpha: 0.40),
                  width: 1.0,
                ),
                boxShadow: CanvaStudioTokens.floatingShadow,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        gradient: CanvaStudioTokens.brandGradient,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Text(
                        id.replaceFirst('Shape:', '⬡ '),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    _CtxPill(
                      key: const ValueKey('canva-ctx-edit-btn'),
                      icon: Icons.tune_rounded,
                      label: 'Edit',
                      accent: const Color(0xFF0284C7),
                      onTap: () => ctrl.openInspectorForSelected(),
                    ),
                    _CtxPill(
                      key: const ValueKey('canva-ctx-style-tray-btn'),
                      icon: Icons.blur_on_rounded,
                      label: 'Glass·FX',
                      accent: CanvaStudioTokens.headerViolet,
                      active: ctrl.focusedToolTrayOpen,
                      onTap: ctrl.toggleFocusedToolTray,
                    ),
                    if (hasImg) ...[
                      _CtxPill(
                        key: const ValueKey('canva-ctx-autoadj-btn'),
                        icon: Icons.auto_fix_high_rounded,
                        label: ov.imgContrast > 0.05
                            ? 'Auto-Adj ✓'
                            : 'Auto-Adj',
                        accent: CanvaStudioTokens.headerViolet,
                        active: ov.imgContrast > 0.05,
                        onTap: () => ctrl.autoAdjustImage(id),
                      ),
                      _CtxPill(
                        key: const ValueKey('canva-ctx-bgremove-btn'),
                        icon: Icons.layers_clear_rounded,
                        label: 'BG Remover',
                        accent: const Color(0xFF0891B2),
                        onTap: () => ctrl.removeBackgroundFromElement(id),
                      ),
                      _CtxPill(
                        key: const ValueKey('canva-ctx-eraser-btn'),
                        icon: Icons.content_cut_rounded,
                        label: 'Eraser',
                        accent: const Color(0xFF059669),
                        onTap: () => onOpenCutout(id),
                      ),
                      _CtxPill(
                        key: const ValueKey('canva-ctx-fliph-btn'),
                        icon: Icons.flip_rounded,
                        label: 'Flip H',
                        accent: const Color(0xFF2563EB),
                        active: ov.imgFlipH,
                        onTap: () => ctrl.updateElement(
                          id,
                          ov.copyWith(imgFlipH: !ov.imgFlipH),
                        ),
                      ),
                      _CtxPill(
                        key: const ValueKey('canva-ctx-flipv-btn'),
                        icon: Icons.swap_vert_rounded,
                        label: 'Flip V',
                        accent: const Color(0xFF2563EB),
                        active: ov.imgFlipV,
                        onTap: () => ctrl.updateElement(
                          id,
                          ov.copyWith(imgFlipV: !ov.imgFlipV),
                        ),
                      ),
                    ],
                    if (isText) ...[
                      _CtxPill(
                        key: const ValueKey('canva-ctx-font-btn'),
                        icon: Icons.text_fields_rounded,
                        label: 'Font',
                        accent: const Color(0xFF0284C7),
                        onTap: () => ctrl.openInspectorForSelected(tab: 1),
                      ),
                      _CtxPill(
                        key: const ValueKey('canva-ctx-textfx-btn'),
                        icon: Icons.blur_on_rounded,
                        label:
                            'FX: ${kCanvaTextFxNames[ov.textFxStyle.clamp(0, kCanvaTextFxNames.length - 1)]}',
                        accent: const Color(0xFFDB2777),
                        active: ov.textFxStyle > 0,
                        onTap: () => ctrl.cycleTextEffectPreset(id),
                      ),
                    ],
                    _CtxPill(
                      key: const ValueKey('canva-ctx-corner-btn'),
                      icon: Icons.rounded_corner_rounded,
                      label:
                          'R:${((shape?.cornerRadius ?? ov.borderRadius ?? 0)).round()}',
                      accent: const Color(0xFFD97706),
                      active:
                          (shape?.cornerRadius ?? ov.borderRadius ?? 0) > 0.5,
                      onTap: () => ctrl.cycleCornerRadius(id),
                    ),
                    _CtxPill(
                      key: const ValueKey('canva-ctx-opacity-btn'),
                      icon: Icons.opacity_rounded,
                      label:
                          '${(((shape?.opacity ?? ov.opacity) * 100)).round()}%',
                      accent: const Color(0xFF475569),
                      active: (shape?.opacity ?? ov.opacity) < 0.99,
                      onTap: () => ctrl.cycleOpacity(id),
                    ),
                    _CtxPill(
                      key: const ValueKey('canva-ctx-position-btn'),
                      icon: Icons.layers_rounded,
                      label: 'Position',
                      accent: const Color(0xFF65A30D),
                      onTap: ctrl.togglePositionPanel,
                    ),
                    _CtxPill(
                      key: const ValueKey('canva-ctx-copystyle-btn'),
                      icon: ctrl.canPasteStyle
                          ? Icons.format_paint_rounded
                          : Icons.copy_rounded,
                      label: ctrl.canPasteStyle ? 'Paste Style' : 'Copy Style',
                      accent: const Color(0xFF0284C7),
                      onTap: () => ctrl.canPasteStyle
                          ? ctrl.pasteStyle(id)
                          : ctrl.copyStyle(id),
                    ),
                    if (shape != null)
                      _CtxPill(
                        key: const ValueKey('canva-ctx-duplicate-btn'),
                        icon: Icons.control_point_duplicate_rounded,
                        label: 'Duplicate',
                        accent: const Color(0xFF059669),
                        onTap: () => ctrl.duplicateShape(shape.id),
                      ),
                    _CtxPill(
                      key: const ValueKey('canva-ctx-lock-btn'),
                      icon: isLocked
                          ? Icons.lock_rounded
                          : Icons.lock_open_rounded,
                      label: isLocked ? 'Locked' : 'Lock',
                      accent: const Color(0xFFD97706),
                      active: isLocked,
                      onTap: () => shape != null
                          ? ctrl.toggleShapeLocked(shape.id)
                          : ctrl.toggleElementLock(id),
                    ),
                    _CtxPill(
                      key: const ValueKey('canva-ctx-hide-btn'),
                      icon: isHidden
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_rounded,
                      label: isHidden ? 'Show' : 'Hide',
                      accent: const Color(0xFFDC2626),
                      active: isHidden,
                      onTap: () => ctrl.updateElement(
                        id,
                        ov.copyWith(hidden: !ov.hidden),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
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
