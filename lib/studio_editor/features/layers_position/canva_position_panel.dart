import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import '../../studio_models.dart';
import '../canva_shell/canva_theme.dart';

/// Canva-style Position Panel (`Arrange` | `Layers`) matching Canva's live
/// Forward/Backward/To Front/To Back, 6-way Align to Page, X/Y/Rotate/Ratio
/// numeric box, and Overlapping layer filter in Canva's clean white surface.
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
          style: TextStyle(color: CanvaStudioTokens.inkSecondary, fontSize: 11),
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
            color: CanvaStudioTokens.headerViolet,
            fontSize: 10,
            fontWeight: FontWeight.w800,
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
            color: CanvaStudioTokens.inkPrimary,
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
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
            CanvaMiniChip(
              label: ctrl.aspectLock ? 'Ratio: Locked' : 'Ratio: Free',
              active: ctrl.aspectLock,
              onTap: () => ctrl.setAspectLock(!ctrl.aspectLock),
            ),
            CanvaMiniChip(
              label: 'Rot -15°',
              onTap: () => ctrl.setQuickRotation(rot - 15),
            ),
            CanvaMiniChip(
              label: 'Rot 0°',
              active: rot.abs() < 0.5,
              onTap: () => ctrl.setQuickRotation(0),
            ),
            CanvaMiniChip(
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
            CanvaMiniChip(
              key: const ValueKey('canva-layers-all-btn'),
              label: 'All (${allIds.length})',
              active: !_overlappingOnly,
              onTap: () => setState(() => _overlappingOnly = false),
            ),
            CanvaMiniChip(
              key: const ValueKey('canva-layers-overlap-btn'),
              label: 'Overlapping',
              active: _overlappingOnly,
              onTap: () => setState(() => _overlappingOnly = true),
            ),
            CanvaMiniChip(
              key: const ValueKey('canva-layers-full-tree-btn'),
              label: 'Full Tree ↗',
              active: true,
              onTap: widget.onOpenFullLayers,
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (final layerId in ids)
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
            ? CanvaStudioTokens.headerViolet.withValues(alpha: 0.12)
            : CanvaStudioTokens.surfaceSoft,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: selected
              ? CanvaStudioTokens.headerViolet
              : CanvaStudioTokens.borderLight,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.drag_indicator_rounded,
            size: 13,
            color: CanvaStudioTokens.inkSecondary,
          ),
          const SizedBox(width: 4),
          Icon(icon, size: 13, color: const Color(0xFF0284C7)),
          const SizedBox(width: 6),
          Expanded(
            child: GestureDetector(
              onTap: () => ctrl.selectElement(layerId, openPanel: false),
              child: Text(
                layerId,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: ov.hidden
                      ? CanvaStudioTokens.inkSecondary.withValues(alpha: 0.45)
                      : CanvaStudioTokens.inkPrimary,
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
                color: Color(0xFF16A34A),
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
                color: ov.locked
                    ? const Color(0xFFD97706)
                    : CanvaStudioTokens.inkSecondary,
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
                color: ov.hidden
                    ? const Color(0xFFDC2626)
                    : CanvaStudioTokens.inkSecondary,
              ),
            ),
          ),
          Tooltip(
            message: 'Remove/Hide layer',
            child: InkWell(
              key: ValueKey('canva-layer-del-$layerId'),
              onTap: () =>
                  ctrl.updateElement(layerId, ov.copyWith(hidden: true)),
              child: const Padding(
                padding: EdgeInsets.all(3),
                child: Icon(
                  Icons.delete_outline_rounded,
                  size: 12,
                  color: Color(0xFFEF4444),
                ),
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
              ? CanvaStudioTokens.headerViolet.withValues(alpha: 0.14)
              : CanvaStudioTokens.surfaceSoft,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active
                ? CanvaStudioTokens.headerViolet
                : CanvaStudioTokens.borderLight,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: active
                ? CanvaStudioTokens.headerViolet
                : CanvaStudioTokens.inkSecondary,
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
          color: CanvaStudioTokens.surfaceSoft,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: CanvaStudioTokens.borderLight),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 12, color: const Color(0xFF0284C7)),
            const SizedBox(width: 3),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: const TextStyle(
                    color: CanvaStudioTokens.inkPrimary,
                    fontSize: 9.2,
                    fontWeight: FontWeight.w700,
                  ),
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
        color: CanvaStudioTokens.surfaceSoft,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: CanvaStudioTokens.borderLight),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: CanvaStudioTokens.inkPrimary,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
