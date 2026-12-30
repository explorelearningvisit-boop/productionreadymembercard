import 'dart:io';

import 'package:flutter/material.dart';

import 'studio_ai_copilot.dart';
import 'studio_canva_export_sheet.dart';
import 'studio_controller.dart';
import 'studio_models.dart';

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

/// Canva-style top global header bar (`#00C4CC -> #7D2AE8`) giving 1-tap access
/// to Resize / Device Frame, Edit/Tap Mode, Undo/Redo, Live Push, AI, Export & Done.
class CanvaTopWorkspaceBar extends StatelessWidget {
  const CanvaTopWorkspaceBar({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  Widget build(BuildContext context) {
    if (!ctrl.enabled || ctrl.toolBarHidden || ctrl.showHudBanner) {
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
            gradient: const LinearGradient(
              colors: [Color(0xFF00C4CC), Color(0xFF7D2AE8)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(11),
            boxShadow: const [
              BoxShadow(
                color: Color(0x55000000),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.auto_awesome_mosaic_rounded,
                  size: 14,
                  color: Colors.white,
                ),
                const SizedBox(width: 4),
                const Text(
                  'Studio',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 6),
                _TopHeaderBtn(
                  key: const ValueKey('canva-top-resize-btn'),
                  icon: Icons.aspect_ratio_rounded,
                  label: '$frameLabel · $zoomPct',
                  active: ctrl.canvaResizeOpen,
                  onTap: ctrl.toggleCanvaResizeMenu,
                ),
                _TopHeaderBtn(
                  key: const ValueKey('canva-top-mode-btn'),
                  icon: ctrl.editMode
                      ? Icons.touch_app_rounded
                      : Icons.ads_click_rounded,
                  label: ctrl.editMode ? 'Editing' : 'Tap',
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
      padding: const EdgeInsets.only(right: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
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
              Icon(icon, size: 12, color: Colors.white),
              const SizedBox(width: 3),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.8,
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
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: enabled ? 0.20 : 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 13.5,
              color: enabled ? Colors.white : Colors.white38,
            ),
          ),
        ),
      ),
    );
  }
}

/// Canva-style Page Resize & Artboard Zoom popover supporting Mobile/Tablet/Desktop
/// frames, live zoom scale slider, and Out-of-Frame Ghost Preview toggle.
class CanvaResizePopover extends StatelessWidget {
  const CanvaResizePopover({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  Widget build(BuildContext context) {
    if (!ctrl.enabled || !ctrl.canvaResizeOpen || ctrl.toolBarHidden) {
      return const SizedBox.shrink();
    }
    return Positioned(
      left: 8,
      top: 40,
      width: 248,
      child: Material(
        key: const ValueKey('canva-resize-popover'),
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xF50B1220),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF8B5CF6).withValues(alpha: 0.78),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x88000000),
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Resize & Canvas Artboard',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: ctrl.toggleCanvaResizeMenu,
                    child: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final preset in const [
                    (0.0, 'Auto'),
                    (320.0, 'Mini 320'),
                    (360.0, 'Phone 360'),
                    (390.0, 'Wide 390'),
                    (680.0, 'Tablet 680'),
                    (960.0, 'Desktop'),
                  ])
                    _PosMiniChip(
                      key: ValueKey('canva-resize-w-${preset.$1.toInt()}'),
                      label: preset.$2,
                      active: (ctrl.previewWidth - preset.$1).abs() < 1.0,
                      onTap: () => ctrl.setPreviewWidth(preset.$1),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text(
                    'Page Size',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${(ctrl.canvasZoomScale * 100).round()}%',
                    style: const TextStyle(
                      color: Color(0xFF38BDF8),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 6,
                  ),
                ),
                child: Slider(
                  key: const ValueKey('canva-resize-zoom-slider'),
                  value: ctrl.canvasZoomScale.clamp(0.55, 2.2),
                  min: 0.55,
                  max: 2.2,
                  activeColor: const Color(0xFF8B5CF6),
                  onChanged: (v) => ctrl.setCanvasZoomScale(v),
                ),
              ),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  _PosMiniChip(
                    label: '55%',
                    onTap: () => ctrl.setCanvasZoomScale(0.55),
                  ),
                  _PosMiniChip(
                    label: '80%',
                    onTap: () => ctrl.setCanvasZoomScale(0.80),
                  ),
                  _PosMiniChip(
                    label: '100%',
                    active: (ctrl.canvasZoomScale - 1.0).abs() < 0.03,
                    onTap: () => ctrl.setCanvasZoomScale(1.0),
                  ),
                  _PosMiniChip(
                    key: const ValueKey('canva-ghost-overflow-toggle'),
                    label: ctrl.outOfFrameGhostPreview
                        ? 'Out-Frame:ON'
                        : 'Clip:Hard',
                    active: ctrl.outOfFrameGhostPreview,
                    onTap: ctrl.toggleOutOfFrameGhostPreview,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
                color: const Color(0xF5FFFFFF),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: const Color(0xFF7D2AE8).withValues(alpha: 0.45),
                  width: 1.0,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x3D000000),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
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
                        gradient: const LinearGradient(
                          colors: [Color(0xFF00C4CC), Color(0xFF7D2AE8)],
                        ),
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
                    if (hasImg) ...[
                      _CtxPill(
                        key: const ValueKey('canva-ctx-autoadj-btn'),
                        icon: Icons.auto_fix_high_rounded,
                        label: ov.imgContrast > 0.05
                            ? 'Auto-Adj ✓'
                            : 'Auto-Adj',
                        accent: const Color(0xFF7D2AE8),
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
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
          decoration: BoxDecoration(
            color: active
                ? accent.withValues(alpha: 0.16)
                : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: active ? accent : const Color(0xFFCBD5E1),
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
                      ? const Color(0xFF0F172A)
                      : const Color(0xFF1E293B),
                  fontSize: 9.8,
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

/// Canva-inspired RIGHT Vertical Icon Rail (`Design`, `Elements`, `Type`,
/// `Uploads`, `Canvas`, `Stack`, `Animate`, `Apps`) with collapsible toggle.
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
        child: InkWell(
          key: const ValueKey('canva-rail-expand-btn'),
          onTap: ctrl.toggleCanvaRailCollapsed,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            width: 28,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xF00B1220),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFF7D2AE8).withValues(alpha: 0.78),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.chevron_left_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
        ),
      );
    }

    return Positioned(
      right: 4,
      top: topY,
      bottom: ctrl.toolBarMinimized ? 44 : 58,
      child: Material(
        key: const ValueKey('canva-right-vertical-rail'),
        color: Colors.transparent,
        child: Container(
          width: 52,
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 3),
          decoration: BoxDecoration(
            color: const Color(0xEE0B1220),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF7D2AE8).withValues(alpha: 0.65),
              width: 1.0,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 10,
                offset: Offset(-2, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              InkWell(
                key: const ValueKey('canva-rail-collapse-btn'),
                onTap: ctrl.toggleCanvaRailCollapsed,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 44,
                  height: 20,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    size: 14,
                    color: Colors.white70,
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
          width: 46,
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
          decoration: BoxDecoration(
            gradient: active
                ? const LinearGradient(
                    colors: [Color(0xFF00C4CC), Color(0xFF7D2AE8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: active ? null : Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active
                  ? Colors.white.withValues(alpha: 0.65)
                  : Colors.transparent,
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
                    size: 17,
                    color: active ? Colors.white : const Color(0xFFCBD5E1),
                  ),
                  if (badgeProgress != null)
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        value: badgeProgress,
                        strokeWidth: 2,
                        color: const Color(0xFF22D3EE),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: active ? Colors.white : const Color(0xFF94A3B8),
                  fontSize: 8.2,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Canva-style expandable side drawer docked neatly beside [CanvaRightVerticalRail],
/// hosting categorized tools, Upload progress animations, asset thumbnails, and quick actions.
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
    final topY = ctrl.selectedId != null ? 78.0 : 42.0;
    const titles = <String>[
      'Design & Themes',
      'Elements & Shapes',
      'Type & Effects',
      'Uploads & Vault',
      'Canvas & Resize',
      'Stack & Position',
      'Motion & 3D',
      'Apps & AI Copilot',
    ];
    final maxW = (MediaQuery.sizeOf(context).width - 68).clamp(180.0, 250.0);

    return Positioned(
      right: 60,
      top: topY,
      bottom: ctrl.toolBarMinimized ? 44 : 58,
      width: maxW,
      child: Material(
        key: const ValueKey('canva-category-drawer'),
        color: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xF60B1220),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF7D2AE8).withValues(alpha: 0.72),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x88000000),
                blurRadius: 14,
                offset: Offset(-4, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(10, 8, 8, 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(13),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        titles[idx.clamp(0, titles.length - 1)],
                        style: const TextStyle(
                          color: Colors.white,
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
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(9),
                  physics: const BouncingScrollPhysics(),
                  child: switch (idx) {
                    0 => _buildDesignTab(ctrl),
                    1 => _buildElementsTab(ctrl),
                    2 => _buildTypeTab(ctrl),
                    3 => _buildUploadsTab(ctrl),
                    4 => _buildCanvasTab(ctrl),
                    5 => CanvaPositionPanel(
                      ctrl: ctrl,
                      onOpenFullLayers: ctrl.toggleLayersPanel,
                    ),
                    6 => _buildMotionTab(ctrl),
                    _ => _buildAppsTab(ctrl),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDesignTab(LayoutDebugController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DrawerCta(
          label: 'Theme & Styles Studio',
          icon: Icons.palette_rounded,
          onTap: ctrl.toggleQuickThemeTray,
        ),
        const SizedBox(height: 6),
        _DrawerCta(
          label: '51 Visual Ref Kits',
          icon: Icons.auto_awesome_mosaic_rounded,
          gradient: false,
          onTap: ctrl.toggleRefKitsPanel,
        ),
        const SizedBox(height: 8),
        const Text(
          'Pages & Backups',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            _PosMiniChip(
              label: 'Pages (${ctrl.pageNames.length})',
              onTap: ctrl.togglePagesPanel,
            ),
            _PosMiniChip(label: 'Menus Rail', onTap: ctrl.toggleMenuPanel),
            _PosMiniChip(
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
        _DrawerCta(
          label: 'All Shapes & Vector Drawer',
          icon: Icons.category_rounded,
          onTap: ctrl.toggleShapesPanel,
        ),
        const SizedBox(height: 7),
        const Text(
          'Quick Drop Shapes',
          style: TextStyle(
            color: Colors.white70,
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
              _PosMiniChip(
                label: '+ ${item.$2}',
                onTap: () => ctrl.addShape(item.$1),
              ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Draw & Components',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            _PosMiniChip(
              label: ctrl.penDrawMode ? 'Figma Pen: ON' : 'Figma Pen Draw',
              active: ctrl.penDrawMode,
              onTap: ctrl.togglePenDrawMode,
            ),
            _PosMiniChip(
              label: '+Button',
              onTap: () => ctrl.addPresetComponent('button'),
            ),
            _PosMiniChip(
              label: '+Card',
              onTap: () => ctrl.addPresetComponent('card'),
            ),
            _PosMiniChip(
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
        _DrawerCta(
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
        const SizedBox(height: 8),
        _DrawerCta(
          label: '+ Add Text Block Layer',
          icon: Icons.add_box_outlined,
          gradient: false,
          onTap: () => ctrl.addShape(StudioShapeKind.text),
        ),
        const SizedBox(height: 8),
        Text(
          id == null ? 'Select any text on canvas' : 'Canva Text FX · $id',
          style: const TextStyle(
            color: Colors.white70,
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
              _PosMiniChip(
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

  Widget _buildUploadsTab(LayoutDebugController ctrl) {
    final up = ctrl.uploadProgress;
    final status = ctrl.uploadStatusText;
    final thumbs = <String>[
      ...ctrl.uploadedImages,
      ...kBundledStudioAssets,
    ].take(14).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DrawerCta(
          key: const ValueKey('canva-drawer-upload-btn'),
          label: 'Upload files',
          icon: Icons.cloud_upload_rounded,
          onTap: () => ctrl.pickAndUploadImage(),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _PosMiniChip(
                label: 'Gallery Vault',
                onTap: ctrl.openGalleryInAssetsTray,
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: _PosMiniChip(label: 'PhotoLab', onTap: onOpenPhotoLab),
            ),
          ],
        ),
        if (up != null) ...[
          const SizedBox(height: 8),
          Container(
            key: const ValueKey('canva-upload-progress-card'),
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: const Color(0xFF00C4CC).withValues(alpha: 0.75),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.upload_rounded,
                      size: 13,
                      color: Color(0xFF22D3EE),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        status ?? 'Uploading...',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${(up * 100).round()}%',
                      style: const TextStyle(
                        color: Color(0xFFA3E635),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: up,
                    minHeight: 5,
                    backgroundColor: Colors.white12,
                    color: const Color(0xFF8B5CF6),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                'Assets (${thumbs.length})',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            _PosMiniChip(
              label: 'Full Pack',
              onTap: () {
                ctrl.setAssetsSourceTab(0);
                ctrl.toggleAssetsTray();
              },
            ),
          ],
        ),
        const SizedBox(height: 6),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: thumbs.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 1.0,
          ),
          itemBuilder: (context, i) {
            final src = thumbs[i];
            final name = src.split('/').last;
            return InkWell(
              onTap: () {
                final sel = ctrl.selectedId;
                if (sel != null) {
                  ctrl.applyImageToElement(sel, src);
                } else {
                  ctrl.queueAssetApply(src, false);
                }
              },
              borderRadius: BorderRadius.circular(9),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: src.startsWith('/')
                            ? Image.file(
                                File(src),
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.image_outlined,
                                  color: Colors.white38,
                                ),
                              )
                            : Image.asset(
                                src,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.image_outlined,
                                  color: Colors.white38,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 8.5,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCanvasTab(LayoutDebugController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DrawerCta(
          label: 'Resize & Device Viewports',
          icon: Icons.aspect_ratio_rounded,
          onTap: ctrl.toggleCanvaResizeMenu,
        ),
        const SizedBox(height: 6),
        if (ctrl.selectedId != null)
          _DrawerCta(
            label: 'Cutout & BG Eraser Sheet',
            icon: Icons.content_cut_rounded,
            gradient: false,
            onTap: () => onOpenCutout(ctrl.selectedId!),
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            _PosMiniChip(
              label: ctrl.showGrid ? 'Grid: ON' : 'Grid: OFF',
              active: ctrl.showGrid,
              onTap: ctrl.toggleGrid,
            ),
            _PosMiniChip(
              label: ctrl.showBounds ? 'Bounds: ON' : 'Bounds: OFF',
              active: ctrl.showBounds,
              onTap: ctrl.toggleBounds,
            ),
            _PosMiniChip(
              label: ctrl.outOfFrameGhostPreview
                  ? 'Out-Frame Ghost ✓'
                  : 'Out-Frame: Clip',
              active: ctrl.outOfFrameGhostPreview,
              onTap: ctrl.toggleOutOfFrameGhostPreview,
            ),
            _PosMiniChip(
              label: ctrl.wireframeMode ? 'Wireframe: ON' : 'Wireframe',
              active: ctrl.wireframeMode,
              onTap: ctrl.toggleWireframeMode,
            ),
            _PosMiniChip(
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
        _DrawerCta(
          label: 'Open Motion & 3D Studio',
          icon: Icons.animation_rounded,
          onTap: ctrl.toggleMotionPanel,
        ),
        const SizedBox(height: 8),
        const Text(
          'Framer Springs & Presets',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            _PosMiniChip(
              label: 'Rot / Blur Dock',
              active: ctrl.quickTransformDockOpen,
              onTap: ctrl.toggleQuickTransformDock,
            ),
            _PosMiniChip(
              label: 'Pro Tools (Framer/Spline)',
              onTap: ctrl.toggleProToolsPanel,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAppsTab(LayoutDebugController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DrawerCta(
          label: 'AntiGem AI Copilot ✨',
          icon: Icons.auto_awesome_rounded,
          onTap: ctrl.toggleAiPanel,
        ),
        const SizedBox(height: 6),
        _DrawerCta(
          label: 'Voice AI Command 🎙️',
          icon: Icons.mic_rounded,
          gradient: false,
          onTap: () {
            ctrl.openAiPanel();
            StudioAiCopilotEngine.instance.startVoiceCommand(ctrl);
          },
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            _PosMiniChip(label: 'Pro Studio', onTap: ctrl.toggleProToolsPanel),
            _PosMiniChip(label: '</> Codegen', onTap: ctrl.toggleCodePanel),
            _PosMiniChip(
              label: 'Features Lab',
              onTap: ctrl.toggleFeaturesPanel,
            ),
            _PosMiniChip(label: 'Team Collab', onTap: ctrl.toggleTeamPanel),
            _PosMiniChip(label: 'External Hub', onTap: onOpenHub),
          ],
        ),
      ],
    );
  }
}

class _DrawerCta extends StatelessWidget {
  const _DrawerCta({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.gradient = true,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool gradient;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          gradient: gradient
              ? const LinearGradient(
                  colors: [Color(0xFF00C4CC), Color(0xFF7D2AE8)],
                )
              : null,
          color: gradient ? null : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: gradient ? Colors.white24 : Colors.white24,
            width: 0.9,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Canva-style Position Panel (`Arrange` | `Layers`) matching Canva's live
/// Forward/Backward/To Front/To Back, 6-way Align to Page, X/Y/Rotate/Ratio
/// numeric box, and Overlapping layer filter.
class CanvaPositionPanel extends StatefulWidget {
  const CanvaPositionPanel({
    super.key,
    required this.ctrl,
    required this.onOpenFullLayers,
  });

  final LayoutDebugController ctrl;
  final VoidCallback onOpenFullLayers;

  @override
  State<CanvaPositionPanel> createState() => _CanvaPositionPanelState();
}

class _CanvaPositionPanelState extends State<CanvaPositionPanel> {
  int _tabIndex = 0; // 0 = Arrange, 1 = Layers
  bool _overlappingOnly = false;

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final id = ctrl.selectedId;
    final shape = id != null && id.startsWith('Shape:')
        ? ctrl.shapeById(id)
        : null;
    final ov = id == null ? const ElementOverride() : ctrl.overrideFor(id);

    return ConstrainedBox(
      key: const ValueKey('canva-position-panel'),
      constraints: BoxConstraints(maxHeight: ctrl.panelSize?.height ?? 310),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _PosTabBtn(
                      key: const ValueKey('canva-pos-tab-arrange'),
                      label: 'Arrange',
                      active: _tabIndex == 0,
                      onTap: () => setState(() => _tabIndex = 0),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _PosTabBtn(
                      key: const ValueKey('canva-pos-tab-layers'),
                      label: 'Layers',
                      active: _tabIndex == 1,
                      onTap: () => setState(() => _tabIndex = 1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_tabIndex == 0)
                _buildArrangeTab(ctrl, id, shape, ov)
              else
                _buildLayersTab(ctrl, id),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildArrangeTab(
    LayoutDebugController ctrl,
    String? id,
    StudioShape? shape,
    ElementOverride ov,
  ) {
    if (id == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 14),
        child: Text(
          'Canvas par kisi element ya shape ko tap karein to Arrange tools active honge.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70, fontSize: 11),
        ),
      );
    }

    final rot = shape?.rotationDeg ?? ov.rotationDeg;
    final xVal = shape?.x ?? ov.dx;
    final yVal = shape?.y ?? ov.dy;
    final rVal = shape?.cornerRadius ?? ov.borderRadius ?? 0.0;
    final opVal = shape?.opacity ?? ov.opacity;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Target: $id (z=${shape?.zLayer ?? ov.zLayer})',
          style: const TextStyle(
            color: Color(0xFFBAE6FD),
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _PosActionTile(
                key: const ValueKey('canva-pos-forward-btn'),
                icon: Icons.arrow_upward_rounded,
                label: 'Forward',
                onTap: () => ctrl.stepLayerOrder(id, 1),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _PosActionTile(
                key: const ValueKey('canva-pos-backward-btn'),
                icon: Icons.arrow_downward_rounded,
                label: 'Backward',
                onTap: () => ctrl.stepLayerOrder(id, -1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Expanded(
              child: _PosActionTile(
                key: const ValueKey('canva-pos-front-btn'),
                icon: Icons.vertical_align_top_rounded,
                label: 'To Front',
                onTap: () => ctrl.bringToFront(id),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _PosActionTile(
                key: const ValueKey('canva-pos-back-btn'),
                icon: Icons.vertical_align_bottom_rounded,
                label: 'To Back',
                onTap: () => ctrl.sendToBack(id),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Align to Page',
          style: TextStyle(
            color: Colors.white,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Expanded(
              child: _PosActionTile(
                key: const ValueKey('canva-align-top-btn'),
                icon: Icons.align_vertical_top_rounded,
                label: 'Top',
                onTap: () => ctrl.alignElementToPage(id, 'top'),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _PosActionTile(
                key: const ValueKey('canva-align-middle-btn'),
                icon: Icons.align_vertical_center_rounded,
                label: 'Middle',
                onTap: () => ctrl.alignElementToPage(id, 'middle'),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _PosActionTile(
                key: const ValueKey('canva-align-bottom-btn'),
                icon: Icons.align_vertical_bottom_rounded,
                label: 'Bottom',
                onTap: () => ctrl.alignElementToPage(id, 'bottom'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: _PosActionTile(
                key: const ValueKey('canva-align-left-btn'),
                icon: Icons.align_horizontal_left_rounded,
                label: 'Left',
                onTap: () => ctrl.alignElementToPage(id, 'left'),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _PosActionTile(
                key: const ValueKey('canva-align-center-btn'),
                icon: Icons.align_horizontal_center_rounded,
                label: 'Centre',
                onTap: () => ctrl.alignElementToPage(id, 'center'),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _PosActionTile(
                key: const ValueKey('canva-align-right-btn'),
                icon: Icons.align_horizontal_right_rounded,
                label: 'Right',
                onTap: () => ctrl.alignElementToPage(id, 'right'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            _MetricBadge(label: 'X ${xVal.round()}dp'),
            _MetricBadge(label: 'Y ${yVal.round()}dp'),
            _MetricBadge(label: 'Rot ${rot.round()}°'),
            _MetricBadge(label: 'R ${rVal.round()}dp'),
            _MetricBadge(label: 'Alpha ${(opVal * 100).round()}%'),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            _PosMiniChip(
              label: ctrl.aspectLock ? 'Ratio: Locked' : 'Ratio: Free',
              active: ctrl.aspectLock,
              onTap: () => ctrl.setAspectLock(!ctrl.aspectLock),
            ),
            _PosMiniChip(
              label: 'Rot -15°',
              onTap: () => ctrl.setQuickRotation(rot - 15),
            ),
            _PosMiniChip(
              label: 'Rot 0°',
              active: rot.abs() < 0.5,
              onTap: () => ctrl.setQuickRotation(0),
            ),
            _PosMiniChip(
              label: 'Rot +15°',
              onTap: () => ctrl.setQuickRotation(rot + 15),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLayersTab(LayoutDebugController ctrl, String? selectedId) {
    final allIds = ctrl.registeredIds;
    final selRect = selectedId == null ? null : ctrl.rectFor(selectedId);
    final ids = _overlappingOnly && selRect != null
        ? allIds.where((id) {
            if (id == selectedId) return true;
            final r = ctrl.rectFor(id);
            return r != null && selRect.overlaps(r);
          }).toList()
        : allIds;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 5,
          runSpacing: 4,
          children: [
            _PosMiniChip(
              key: const ValueKey('canva-layers-all-btn'),
              label: 'All (${allIds.length})',
              active: !_overlappingOnly,
              onTap: () => setState(() => _overlappingOnly = false),
            ),
            _PosMiniChip(
              key: const ValueKey('canva-layers-overlap-btn'),
              label: 'Overlapping',
              active: _overlappingOnly,
              onTap: () => setState(() => _overlappingOnly = true),
            ),
            _PosMiniChip(
              key: const ValueKey('canva-layers-full-tree-btn'),
              label: 'Full Tree ↗',
              active: true,
              onTap: widget.onOpenFullLayers,
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (final layerId in ids.take(20))
          _LayerQuickCard(
            ctrl: ctrl,
            layerId: layerId,
            selected: layerId == selectedId,
          ),
      ],
    );
  }
}

class _LayerQuickCard extends StatelessWidget {
  const _LayerQuickCard({
    required this.ctrl,
    required this.layerId,
    required this.selected,
  });

  final LayoutDebugController ctrl;
  final String layerId;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final ov = ctrl.overrideFor(layerId);
    final kind = ctrl.targetKindFor(layerId);
    final icon = switch (kind) {
      'image' => Icons.image_rounded,
      'text' => Icons.text_fields_rounded,
      'icon' => Icons.star_rounded,
      _ => Icons.layers_rounded,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: selected
            ? const Color(0xFF7D2AE8).withValues(alpha: 0.25)
            : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: selected
              ? const Color(0xFFA855F7)
              : Colors.white.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.drag_indicator_rounded,
            size: 13,
            color: Colors.white54,
          ),
          const SizedBox(width: 4),
          Icon(icon, size: 13, color: const Color(0xFF38BDF8)),
          const SizedBox(width: 6),
          Expanded(
            child: GestureDetector(
              onTap: () => ctrl.selectElement(layerId, openPanel: false),
              child: Text(
                layerId,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: ov.hidden ? Colors.white38 : Colors.white,
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
          ),
          InkWell(
            onTap: () => ctrl.stepLayerOrder(layerId, 1),
            child: const Padding(
              padding: EdgeInsets.all(3),
              child: Icon(
                Icons.arrow_upward_rounded,
                size: 12,
                color: Color(0xFFA3E635),
              ),
            ),
          ),
          InkWell(
            onTap: () => ctrl.toggleElementLock(layerId),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Icon(
                ov.locked ? Icons.lock_rounded : Icons.lock_open_rounded,
                size: 12,
                color: ov.locked ? const Color(0xFFF59E0B) : Colors.white54,
              ),
            ),
          ),
          InkWell(
            onTap: () =>
                ctrl.updateElement(layerId, ov.copyWith(hidden: !ov.hidden)),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Icon(
                ov.hidden
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                size: 12,
                color: ov.hidden ? const Color(0xFFF87171) : Colors.white70,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PosTabBtn extends StatelessWidget {
  const _PosTabBtn({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? const Color(0xFF7D2AE8).withValues(alpha: 0.34)
              : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active
                ? const Color(0xFFA855F7)
                : Colors.white.withValues(alpha: 0.14),
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _PosActionTile extends StatelessWidget {
  const _PosActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 12, color: const Color(0xFF38BDF8)),
            const SizedBox(width: 3),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricBadge extends StatelessWidget {
  const _MetricBadge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFFE2E8F0),
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _PosMiniChip extends StatelessWidget {
  const _PosMiniChip({
    super.key,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? const Color(0xFF0EA5E9).withValues(alpha: 0.28)
              : Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active
                ? const Color(0xFF38BDF8)
                : Colors.white.withValues(alpha: 0.14),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: active ? Colors.white : const Color(0xFFCBD5E1),
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
