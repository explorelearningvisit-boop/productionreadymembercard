import 'package:flutter/material.dart';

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

/// Canva-style floating contextual action bar docked cleanly above the
/// main Studio toolbar whenever an element or shape is selected.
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
    if (ctrl.panelMaximized ||
        ctrl.panelExpanded ||
        ctrl.positionPanelOpen ||
        ctrl.layersPanelOpen ||
        ctrl.assetsTrayOpen ||
        ctrl.shapesPanelOpen ||
        ctrl.aiPanelOpen ||
        ctrl.proToolsPanelOpen ||
        ctrl.menuPanelOpen ||
        ctrl.motionPanelOpen ||
        ctrl.codePanelOpen ||
        ctrl.pagesPanelOpen ||
        ctrl.featuresPanelOpen ||
        ctrl.teamPanelOpen ||
        ctrl.refKitsPanelOpen ||
        ctrl.quickThemeTrayOpen) {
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
    final bottomOffset =
        (ctrl.toolBarMinimized ? 38.0 : 54.0) + ctrl.toolBarOffset.dy;
    final mediaW = MediaQuery.sizeOf(context).width;

    return Positioned(
      left: 6,
      right: 6,
      bottom: bottomOffset.clamp(40.0, 260.0),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: mediaW - 12),
          child: Material(
            key: const ValueKey('canva-contextual-action-bar'),
            color: Colors.transparent,
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: const Color(0xF00B1220),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFF8B5CF6).withValues(alpha: 0.72),
                  width: 1.0,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x66000000),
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
                        vertical: 3,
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
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    _CtxPill(
                      key: const ValueKey('canva-ctx-edit-btn'),
                      icon: Icons.tune_rounded,
                      label: 'Edit',
                      accent: const Color(0xFF38BDF8),
                      onTap: () => ctrl.openInspectorForSelected(),
                    ),
                    if (hasImg) ...[
                      _CtxPill(
                        key: const ValueKey('canva-ctx-autoadj-btn'),
                        icon: Icons.auto_fix_high_rounded,
                        label: ov.imgContrast > 0.05
                            ? 'Auto-Adj ✓'
                            : 'Auto-Adj',
                        accent: const Color(0xFFA855F7),
                        active: ov.imgContrast > 0.05,
                        onTap: () => ctrl.autoAdjustImage(id),
                      ),
                      _CtxPill(
                        key: const ValueKey('canva-ctx-bgremove-btn'),
                        icon: Icons.layers_clear_rounded,
                        label: 'BG Remover',
                        accent: const Color(0xFF22D3EE),
                        onTap: () => ctrl.removeBackgroundFromElement(id),
                      ),
                      _CtxPill(
                        key: const ValueKey('canva-ctx-eraser-btn'),
                        icon: Icons.content_cut_rounded,
                        label: 'Eraser',
                        accent: const Color(0xFF34D399),
                        onTap: () => onOpenCutout(id),
                      ),
                      _CtxPill(
                        key: const ValueKey('canva-ctx-fliph-btn'),
                        icon: Icons.flip_rounded,
                        label: 'Flip H',
                        accent: const Color(0xFF60A5FA),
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
                        accent: const Color(0xFF60A5FA),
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
                        accent: const Color(0xFF38BDF8),
                        onTap: () => ctrl.openInspectorForSelected(tab: 1),
                      ),
                      _CtxPill(
                        key: const ValueKey('canva-ctx-textfx-btn'),
                        icon: Icons.blur_on_rounded,
                        label:
                            'FX: ${kCanvaTextFxNames[ov.textFxStyle.clamp(0, kCanvaTextFxNames.length - 1)]}',
                        accent: const Color(0xFFF472B6),
                        active: ov.textFxStyle > 0,
                        onTap: () => ctrl.cycleTextEffectPreset(id),
                      ),
                    ],
                    _CtxPill(
                      key: const ValueKey('canva-ctx-corner-btn'),
                      icon: Icons.rounded_corner_rounded,
                      label:
                          'R:${((shape?.cornerRadius ?? ov.borderRadius ?? 0)).round()}',
                      accent: const Color(0xFFFBBF24),
                      active:
                          (shape?.cornerRadius ?? ov.borderRadius ?? 0) > 0.5,
                      onTap: () => ctrl.cycleCornerRadius(id),
                    ),
                    _CtxPill(
                      key: const ValueKey('canva-ctx-opacity-btn'),
                      icon: Icons.opacity_rounded,
                      label:
                          '${(((shape?.opacity ?? ov.opacity) * 100)).round()}%',
                      accent: const Color(0xFF94A3B8),
                      active: (shape?.opacity ?? ov.opacity) < 0.99,
                      onTap: () => ctrl.cycleOpacity(id),
                    ),
                    _CtxPill(
                      key: const ValueKey('canva-ctx-position-btn'),
                      icon: Icons.layers_rounded,
                      label: 'Position',
                      accent: const Color(0xFFA3E635),
                      onTap: ctrl.togglePositionPanel,
                    ),
                    _CtxPill(
                      key: const ValueKey('canva-ctx-copystyle-btn'),
                      icon: ctrl.canPasteStyle
                          ? Icons.format_paint_rounded
                          : Icons.copy_rounded,
                      label: ctrl.canPasteStyle ? 'Paste Style' : 'Copy Style',
                      accent: const Color(0xFF38BDF8),
                      onTap: () => ctrl.canPasteStyle
                          ? ctrl.pasteStyle(id)
                          : ctrl.copyStyle(id),
                    ),
                    if (shape != null)
                      _CtxPill(
                        key: const ValueKey('canva-ctx-duplicate-btn'),
                        icon: Icons.control_point_duplicate_rounded,
                        label: 'Duplicate',
                        accent: const Color(0xFF34D399),
                        onTap: () => ctrl.duplicateShape(shape.id),
                      ),
                    _CtxPill(
                      key: const ValueKey('canva-ctx-lock-btn'),
                      icon: isLocked
                          ? Icons.lock_rounded
                          : Icons.lock_open_rounded,
                      label: isLocked ? 'Locked' : 'Lock',
                      accent: const Color(0xFFF59E0B),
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
                      accent: const Color(0xFFF87171),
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
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: active
                ? accent.withValues(alpha: 0.24)
                : Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? accent : Colors.white.withValues(alpha: 0.14),
              width: 0.9,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 12, color: accent),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  color: active ? Colors.white : const Color(0xFFE2E8F0),
                  fontSize: 10,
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
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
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
            const SizedBox(width: 5),
            Expanded(
              child: _PosActionTile(
                key: const ValueKey('canva-align-middle-btn'),
                icon: Icons.align_vertical_center_rounded,
                label: 'Middle',
                onTap: () => ctrl.alignElementToPage(id, 'middle'),
              ),
            ),
            const SizedBox(width: 5),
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
        const SizedBox(height: 5),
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
            const SizedBox(width: 5),
            Expanded(
              child: _PosActionTile(
                key: const ValueKey('canva-align-center-btn'),
                icon: Icons.align_horizontal_center_rounded,
                label: 'Centre',
                onTap: () => ctrl.alignElementToPage(id, 'center'),
              ),
            ),
            const SizedBox(width: 5),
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
        const Text(
          'Advanced Metrics & Quick Transforms',
          style: TextStyle(
            color: Colors.white,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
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
        Row(
          children: [
            _PosMiniChip(
              key: const ValueKey('canva-layers-all-btn'),
              label: 'All (${allIds.length})',
              active: !_overlappingOnly,
              onTap: () => setState(() => _overlappingOnly = false),
            ),
            const SizedBox(width: 5),
            _PosMiniChip(
              key: const ValueKey('canva-layers-overlap-btn'),
              label: 'Overlapping',
              active: _overlappingOnly,
              onTap: () => setState(() => _overlappingOnly = true),
            ),
            const Spacer(),
            _PosMiniChip(
              key: const ValueKey('canva-layers-full-tree-btn'),
              label: 'Full Tree ↗',
              active: true,
              onTap: widget.onOpenFullLayers,
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (final layerId in ids.take(24))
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 13, color: const Color(0xFF38BDF8)),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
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
