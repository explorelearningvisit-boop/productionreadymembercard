import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import 'canva_theme.dart';

/// Canva-authentic clean light Right-Side Vertical Category Rail (`Design`,
/// `Elements`, `Type`, `Uploads`, `Canvas`, `Stack`, `Animate`, `Apps`) with collapsible handle.
class CanvaRightVerticalRail extends StatelessWidget {
  const CanvaRightVerticalRail({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  bool get _shouldShow {
    if (!ctrl.enabled || ctrl.toolBarHidden) return false;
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
    if (!_shouldShow) return const SizedBox.shrink();
    final topY = ctrl.selectedId != null ? 78.0 : 42.0;

    if (ctrl.canvaRailCollapsed) {
      return Positioned(
        right: 4,
        top: topY + 24,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: const ValueKey('canva-rail-expand-btn'),
            onTap: ctrl.toggleCanvaRailCollapsed,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: 28,
              height: 44,
              decoration: BoxDecoration(
                color: CanvaStudioTokens.surfaceWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: CanvaStudioTokens.headerViolet.withValues(alpha: 0.65),
                ),
                boxShadow: CanvaStudioTokens.floatingShadow,
              ),
              child: const Icon(
                Icons.chevron_left_rounded,
                color: CanvaStudioTokens.headerViolet,
                size: 18,
              ),
            ),
          ),
        ),
      );
    }

    return Positioned(
      right: 4,
      top: topY,
      bottom: ctrl.toolBarMinimized ? 54 : 84,
      child: Material(
        key: const ValueKey('canva-right-vertical-rail'),
        color: Colors.transparent,
        child: Container(
          width: 56,
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 3),
          decoration: BoxDecoration(
            color: CanvaStudioTokens.surfaceWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: CanvaStudioTokens.borderLight,
              width: 1.0,
            ),
            boxShadow: CanvaStudioTokens.floatingShadow,
          ),
          child: Column(
            children: [
              InkWell(
                key: const ValueKey('canva-rail-collapse-btn'),
                onTap: ctrl.toggleCanvaRailCollapsed,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 48,
                  height: 20,
                  decoration: BoxDecoration(
                    color: CanvaStudioTokens.surfaceSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    size: 14,
                    color: CanvaStudioTokens.inkSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final item in _railItems)
                        _RailCategoryButton(
                          key: ValueKey('canva-rail-tab-${item.idx}'),
                          icon: item.icon,
                          label: item.label,
                          active: ctrl.canvaRailIndex == item.idx,
                          badgeProgress: item.idx == 3
                              ? ctrl.uploadProgress
                              : null,
                          onTap: () => ctrl.selectCanvaRailTab(item.idx),
                        ),
                    ],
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
          width: 50,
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
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  color: active ? Colors.white : CanvaStudioTokens.inkSecondary,
                  fontSize: 7.8,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
