import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import '../canva_shell/studio_chrome_geometry.dart';

/// Shared lightweight visibility state for [LayerExplorerOverlay] so Studio
/// chrome pills and runtime hooks can toggle it cleanly without mutating
/// [LayoutDebugController].
abstract final class LayerExplorerState {
  static final ValueNotifier<bool> visible = ValueNotifier<bool>(false);

  static void open() => visible.value = true;

  static void close() => visible.value = false;

  static void toggle() => visible.value = !visible.value;
}

/// Metadata descriptor for one of the 5 primary BAD GYM dashboard layers.
@immutable
class AwwwardsLayerSpec {
  const AwwwardsLayerSpec({
    required this.indexLabel,
    required this.id,
    required this.title,
    required this.purpose,
    required this.accent,
  });

  final String indexLabel;
  final String id;
  final String title;
  final String purpose;
  final Color accent;
}

/// MotionSites Image 8-inspired clickable 5-layer explorer overlay.
///
/// Highlights ONLY the selected layer on canvas with a crisp outer glowing rim
/// (zero interior scrim fade) and displays an adjacent compact inspector card
/// with layer purpose, measured pixel size, contrast/aspect summary, and quick
/// `Select & Edit` / `Close` actions.
class LayerExplorerOverlay extends StatefulWidget {
  const LayerExplorerOverlay({
    super.key,
    required this.ctrl,
    this.visible,
    this.onClose,
  });

  final LayoutDebugController ctrl;

  /// Optional explicit visibility override (useful in isolated widget tests).
  /// When null, listens to [LayerExplorerState.visible].
  final bool? visible;

  /// Optional callback invoked when the user closes the explorer.
  final VoidCallback? onClose;

  static const List<AwwwardsLayerSpec> layers = <AwwwardsLayerSpec>[
    AwwwardsLayerSpec(
      indexLabel: '01',
      id: 'CheckIn',
      title: 'Header Action',
      purpose: 'Biometric & freeze quick pills',
      accent: Color(0xFF10B981),
    ),
    AwwwardsLayerSpec(
      indexLabel: '02',
      id: 'PassFrame',
      title: 'Member Pass Card',
      purpose: 'Identity, Gold plan & main shell',
      accent: Color(0xFFE8B48A),
    ),
    AwwwardsLayerSpec(
      indexLabel: '03',
      id: 'Pay+Promo',
      title: 'Billing & Sponsor Strip',
      purpose: 'Payment alert paired with sponsor promo',
      accent: Color(0xFF38BDF8),
    ),
    AwwwardsLayerSpec(
      indexLabel: '04',
      id: 'Progress',
      title: 'Membership Track',
      purpose: 'Active cycle counter & countdown bar',
      accent: Color(0xFFB6FF2B),
    ),
    AwwwardsLayerSpec(
      indexLabel: '05',
      id: 'Attend',
      title: '4-Tile KPI Metrics',
      purpose: 'Attendance, Workout, Payment & Body',
      accent: Color(0xFFA78BFA),
    ),
  ];

  @override
  State<LayerExplorerOverlay> createState() => _LayerExplorerOverlayState();
}

class _LayerExplorerOverlayState extends State<LayerExplorerOverlay> {
  String _activeId = 'PassFrame';

  @override
  void initState() {
    super.initState();
    final current = widget.ctrl.selectedId;
    if (current != null &&
        LayerExplorerOverlay.layers.any((l) => l.id == current)) {
      _activeId = current;
    }
  }

  @override
  void didUpdateWidget(covariant LayerExplorerOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    final current = widget.ctrl.selectedId;
    if (current != null &&
        LayerExplorerOverlay.layers.any((l) => l.id == current) &&
        current != _activeId) {
      _activeId = current;
    }
  }

  AwwwardsLayerSpec get _activeLayer => LayerExplorerOverlay.layers.firstWhere(
    (l) => l.id == _activeId,
    orElse: () => LayerExplorerOverlay.layers[1],
  );

  void _selectLayer(AwwwardsLayerSpec layer) {
    setState(() => _activeId = layer.id);
    widget.ctrl.selectElement(layer.id, openPanel: false);
  }

  void _selectAndEdit(AwwwardsLayerSpec layer) {
    setState(() => _activeId = layer.id);
    widget.ctrl.selectElement(layer.id, openPanel: true);
    _close();
  }

  void _close() {
    if (widget.onClose != null) {
      widget.onClose!();
    } else {
      LayerExplorerState.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.ctrl, LayerExplorerState.visible]),
      builder: (context, _) {
        final isOpen = widget.visible ?? LayerExplorerState.visible.value;
        if (!widget.ctrl.enabled || !isOpen) {
          return const SizedBox.shrink();
        }
        final reduced = MediaQuery.disableAnimationsOf(context);
        final ctrl = widget.ctrl;
        final active = _activeLayer;
        final peekOpacity = ctrl.toolBarPeek ? 0.24 : 1.0;

        return SizedBox.expand(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final stageSize = Size(
                constraints.maxWidth,
                constraints.maxHeight,
              );
              if (stageSize.width < 120 || stageSize.height < 120) {
                return const SizedBox.shrink();
              }

              final box = context.findRenderObject() as RenderBox?;
              final rawRect =
                  ctrl.rectFor(active.id) ?? ctrl.shellRects[active.id];
              Rect? localHighlightRect;
              if (rawRect != null && !rawRect.isEmpty) {
                final lt = box != null && box.hasSize
                    ? box.globalToLocal(rawRect.topLeft)
                    : rawRect.topLeft;
                localHighlightRect = (lt & rawRect.size).inflate(2.0);
              }

              final rightPad = StudioChromeGeometry.rightChrome(ctrl) + 8.0;
              final topExtra = _isTopElement(ctrl.selectedId) ? 38.0 : 0.0;
              final topPad =
                  StudioChromeGeometry.topChrome(ctrl) + 6.0 + topExtra;
              final bottomPad =
                  StudioChromeGeometry.dragBarTopFromBottom(ctrl) + 8.0;
              final availW = (stageSize.width - rightPad - 8.0).clamp(
                180.0,
                stageSize.width,
              );
              final availH = (stageSize.height - topPad - bottomPad).clamp(
                140.0,
                stageSize.height,
              );
              final sideBySide = availW >= 320.0;

              return SizedBox.expand(
                child: Stack(
                  key: const ValueKey('layer-explorer-overlay'),
                  clipBehavior: Clip.none,
                  children: [
                    if (localHighlightRect != null)
                      Positioned(
                        key: ValueKey('layer-explorer-spotlight-${active.id}'),
                        left: localHighlightRect.left.clamp(
                          0.0,
                          stageSize.width,
                        ),
                        top: localHighlightRect.top.clamp(
                          0.0,
                          stageSize.height,
                        ),
                        width: localHighlightRect.width.clamp(
                          0.0,
                          stageSize.width,
                        ),
                        height: localHighlightRect.height.clamp(
                          0.0,
                          stageSize.height,
                        ),
                        child: IgnorePointer(
                          child: AnimatedContainer(
                            duration: reduced
                                ? Duration.zero
                                : const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: active.accent,
                                width: 2.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: active.accent.withValues(alpha: 0.45),
                                  blurRadius: 14,
                                  spreadRadius: 1,
                                  blurStyle: BlurStyle.outer,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      left: 8.0,
                      right: rightPad,
                      top: topPad,
                      bottom: bottomPad,
                      child: Align(
                        alignment: Alignment.topRight,
                        child: AnimatedOpacity(
                          opacity: peekOpacity,
                          duration: reduced
                              ? Duration.zero
                              : const Duration(milliseconds: 140),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: math.min(availW, 344.0),
                              maxHeight: availH,
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xEB0B1018),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.14),
                                    width: 1.1,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x52000000),
                                      blurRadius: 18,
                                      offset: Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _buildHeader(),
                                      const SizedBox(height: 8),
                                      if (sideBySide)
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            SizedBox(
                                              width: 118,
                                              child: _buildVerticalChipList(),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: _buildDetailCard(
                                                active,
                                                rawRect,
                                              ),
                                            ),
                                          ],
                                        )
                                      else ...[
                                        _buildHorizontalChipStrip(),
                                        const SizedBox(height: 8),
                                        _buildDetailCard(active, rawRect),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  static bool _isTopElement(String? id) {
    if (id == null) return false;
    return id == 'CheckIn' ||
        id == 'Freeze' ||
        id.startsWith('CheckIn:') ||
        id.startsWith('Freeze:');
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: _activeLayer.accent,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Semantics(
            header: true,
            child: const Text(
              '5-LAYER EXPLORER',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Color(0xFFE2E8F0),
                fontSize: 10.2,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
              ),
            ),
          ),
        ),
        Semantics(
          button: true,
          excludeSemantics: true,
          label: 'Close 5-Layer Explorer',
          child: InkWell(
            key: const ValueKey('layer-explorer-close-btn'),
            onTap: _close,
            borderRadius: BorderRadius.circular(10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: const Center(
                child: Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVerticalChipList() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < LayerExplorerOverlay.layers.length; i++) ...[
          if (i > 0) const SizedBox(height: 4),
          _buildLayerChip(LayerExplorerOverlay.layers[i], compactWidth: false),
        ],
      ],
    );
  }

  Widget _buildHorizontalChipStrip() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < LayerExplorerOverlay.layers.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            _buildLayerChip(LayerExplorerOverlay.layers[i], compactWidth: true),
          ],
        ],
      ),
    );
  }

  Widget _buildLayerChip(
    AwwwardsLayerSpec layer, {
    required bool compactWidth,
  }) {
    final selected = layer.id == _activeLayer.id;
    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label:
          'Layer ${layer.indexLabel} ${layer.id}: ${layer.title}. ${layer.purpose}',
      child: InkWell(
        key: ValueKey('layer-explorer-chip-${layer.id}'),
        onTap: () => _selectLayer(layer),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          constraints: BoxConstraints(
            minHeight: 48.0,
            minWidth: compactWidth ? 88.0 : 48.0,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? layer.accent.withValues(alpha: 0.16)
                : const Color(0xFF121926),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? layer.accent
                  : Colors.white.withValues(alpha: 0.10),
              width: selected ? 1.2 : 0.8,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: layer.accent.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  layer.indexLabel,
                  style: TextStyle(
                    color: layer.accent,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      layer.id,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected
                            ? Colors.white
                            : const Color(0xFFCBD5E1),
                        fontSize: 9.8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      layer.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 8.0,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailCard(AwwwardsLayerSpec layer, Rect? rawRect) {
    final hasRect = rawRect != null && !rawRect.isEmpty;
    final sizeSummary = hasRect
        ? '${rawRect.width.round()} × ${rawRect.height.round()} px'
        : 'Unmeasured';
    final aspectSummary = hasRect && rawRect.height > 0
        ? '${(rawRect.width / rawRect.height).toStringAsFixed(2)}:1'
        : '—';
    final contrast = widget.ctrl.contrastRatioForElement(layer.id);
    final wcagBadge = contrast >= 7.0
        ? 'AAA'
        : (contrast >= 4.5 ? 'AA' : 'Low');

    return Container(
      key: const ValueKey('layer-explorer-detail-card'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF101722),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: layer.accent.withValues(alpha: 0.48),
          width: 1.0,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: layer.accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  layer.id,
                  style: TextStyle(
                    color: layer.accent,
                    fontSize: 9.2,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  layer.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.0,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            layer.purpose,
            style: const TextStyle(
              color: Color(0xFFCBD5E1),
              fontSize: 10.0,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 5,
            children: [
              _MetricBadge(label: 'Size', value: sizeSummary),
              _MetricBadge(label: 'Aspect', value: aspectSummary),
              _MetricBadge(
                label: 'Contrast',
                value: '${contrast.toStringAsFixed(1)}:1 ($wcagBadge)',
                highlight: contrast >= 4.5
                    ? const Color(0xFF34D399)
                    : const Color(0xFFFBBF24),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: FilledButton(
                  key: const ValueKey('layer-explorer-edit-btn'),
                  onPressed: () => _selectAndEdit(layer),
                  style: FilledButton.styleFrom(
                    backgroundColor: layer.accent,
                    foregroundColor: const Color(0xFF0A0E14),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Select & Edit',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.2,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: OutlinedButton(
                  key: const ValueKey('layer-explorer-card-close-btn'),
                  onPressed: _close,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFCBD5E1),
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Close',
                    style: TextStyle(
                      fontSize: 10.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricBadge extends StatelessWidget {
  const _MetricBadge({
    required this.label,
    required this.value,
    this.highlight,
  });

  final String label;
  final String value;
  final Color? highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3.5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: (highlight ?? Colors.white).withValues(alpha: 0.16),
          width: 0.7,
        ),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label ',
              style: const TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 8.6,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextSpan(
              text: value,
              style: TextStyle(
                color: highlight ?? Colors.white,
                fontSize: 8.8,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
