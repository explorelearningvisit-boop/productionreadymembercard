import 'package:flutter/material.dart';

import '../../studio_canva_export_sheet.dart';
import '../../studio_controller.dart';
import 'canva_theme.dart';

/// Canva-style top global header bar (`#00C4CC -> #7D2AE8`) fitted cleanly to
/// 320/360/390dp phone viewports with Resize, Edit/Tap mode, Undo/Redo, AI, Export & Done.
class CanvaTopWorkspaceBar extends StatelessWidget {
  const CanvaTopWorkspaceBar({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  Widget build(BuildContext context) {
    if (!ctrl.enabled || ctrl.toolBarHidden) {
      return const SizedBox.shrink();
    }
    final frameLabel = ctrl.previewWidth <= 0
        ? 'Auto'
        : '${ctrl.previewWidth.toInt()}dp';
    final zoomPct = '${(ctrl.canvasZoomScale * 100).round()}%';

    return Positioned(
      left: 6,
      right: 6,
      top: 2,
      child: Material(
        key: const ValueKey('canva-top-workspace-bar'),
        color: Colors.transparent,
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            gradient: CanvaStudioTokens.brandGradient,
            borderRadius: BorderRadius.circular(11),
            boxShadow: const [
              BoxShadow(
                color: Color(0x44000000),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.auto_awesome_mosaic_rounded,
                  size: 13,
                  color: Colors.white,
                ),
                const SizedBox(width: 3),
                const Text(
                  'Studio',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 5),
                _TopHeaderBtn(
                  key: const ValueKey('canva-top-resize-btn'),
                  icon: Icons.aspect_ratio_rounded,
                  label: '$frameLabel·$zoomPct',
                  active: ctrl.canvaResizeOpen,
                  onTap: ctrl.toggleCanvaResizeMenu,
                ),
                _TopHeaderBtn(
                  key: const ValueKey('canva-top-mode-btn'),
                  icon: ctrl.editMode
                      ? Icons.touch_app_rounded
                      : Icons.ads_click_rounded,
                  label: ctrl.editMode ? 'Edit' : 'Tap',
                  active: ctrl.editMode,
                  onTap: ctrl.toggleEditMode,
                ),
                _TopIconBtn(
                  key: const ValueKey('canva-top-undo-btn'),
                  icon: Icons.undo_rounded,
                  tooltip: 'Undo',
                  enabled: ctrl.canUndo,
                  onTap: ctrl.undo,
                ),
                _TopIconBtn(
                  key: const ValueKey('canva-top-redo-btn'),
                  icon: Icons.redo_rounded,
                  tooltip: 'Redo',
                  enabled: ctrl.canRedo,
                  onTap: ctrl.redo,
                ),
                _TopHeaderBtn(
                  key: const ValueKey('canva-top-simple-btn'),
                  icon: ctrl.simpleCreativeMode
                      ? Icons.auto_awesome_outlined
                      : Icons.tune_rounded,
                  label: ctrl.simpleCreativeMode ? 'Clean' : 'Pro',
                  active: ctrl.simpleCreativeMode,
                  onTap: ctrl.toggleSimpleCreativeMode,
                ),
                _TopHeaderBtn(
                  key: const ValueKey('canva-top-pinai-btn'),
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
                  key: const ValueKey('canva-top-export-btn'),
                  icon: Icons.ios_share_rounded,
                  tooltip: 'Export / Share',
                  enabled: true,
                  onTap: () => StudioCanvaExportSheet.show(context, ctrl),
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
                ? Colors.white.withValues(alpha: 0.28)
                : Colors.black.withValues(alpha: 0.20),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Colors.white.withValues(alpha: active ? 0.85 : 0.26),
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
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;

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
              color: Colors.black.withValues(alpha: enabled ? 0.20 : 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 13,
              color: enabled ? Colors.white : Colors.white38,
            ),
          ),
        ),
      ),
    );
  }
}
