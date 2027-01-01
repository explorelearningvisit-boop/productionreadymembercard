import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import '../canva_shell/studio_chrome_geometry.dart';
import '../runtime_ui_schema/live_ui_schema_engine.dart';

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
      listenable: Listenable.merge([
        widget.ctrl,
        LayerExplorerState.visible,
        LiveUiSchemaEngine.instance,
      ]),
      builder: (context, _) {
        final isOpen = widget.visible ?? LayerExplorerState.visible.value;
        if (!widget.ctrl.enabled || !isOpen || _chromeOccluded(widget.ctrl)) {
          return const SizedBox.shrink();
        }
        final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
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
              final baseBottom =
                  StudioChromeGeometry.dragBarTopFromBottom(ctrl) + 8.0;
              final omnibarVisible = _isOmnibarVisible(ctrl);
              var bottomPad = omnibarVisible
                  ? math.max(
                      baseBottom,
                      StudioChromeGeometry.omnibarBottom(ctrl) + 52.0,
                    )
                  : baseBottom;
              final omniRect = ctrl.shellRects['StudioCommandOmnibar'];
              if (omnibarVisible &&
                  omniRect != null &&
                  !omniRect.isEmpty &&
                  omniRect.top >= stageSize.height * 0.45) {
                bottomPad = math.max(
                  bottomPad,
                  stageSize.height - omniRect.top + 8.0,
                );
              }
              bottomPad = bottomPad.clamp(
                baseBottom,
                math.max(baseBottom, stageSize.height - topPad - 132.0),
              );
              final availH = (stageSize.height - topPad - bottomPad).clamp(
                110.0,
                stageSize.height,
              );
              final cardMaxH = math.min(118.0, math.max(64.0, availH - 60.0));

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
                      child: AnimatedOpacity(
                        opacity: peekOpacity,
                        duration: reduced
                            ? Duration.zero
                            : const Duration(milliseconds: 140),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 52.0),
                          child: Material(
                            color: Colors.transparent,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xEB0B1018),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  width: 1.0,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x52000000),
                                    blurRadius: 14,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Expanded(child: _buildHorizontalChipStrip()),
                                  const SizedBox(width: 4),
                                  _buildCloseIconButton(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 8.0,
                      right: rightPad,
                      bottom: bottomPad,
                      child: AnimatedOpacity(
                        opacity: peekOpacity,
                        duration: reduced
                            ? Duration.zero
                            : const Duration(milliseconds: 140),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: cardMaxH),
                          child: Material(
                            color: Colors.transparent,
                            child: _buildDetailCard(active, rawRect),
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

  /// True when a mutually-exclusive Studio drawer, tray or floating sheet is
  /// open, so overlays (5-layer explorer, command omnibar) tuck away instead
  /// of stacking on top of chrome.
  static bool _chromeOccluded(LayoutDebugController ctrl) =>
      ctrl.canvaRailIndex >= 0 ||
      ctrl.panelExpanded ||
      ctrl.panelMaximized ||
      ctrl.teamPanelOpen ||
      ctrl.aiPanelOpen ||
      ctrl.layersPanelOpen ||
      ctrl.pagesPanelOpen ||
      ctrl.assetsTrayOpen ||
      ctrl.pinterestPanelOpen ||
      ctrl.positionPanelOpen ||
      ctrl.shapesPanelOpen ||
      ctrl.featuresPanelOpen ||
      ctrl.refKitsPanelOpen ||
      ctrl.motionPanelOpen ||
      ctrl.proToolsPanelOpen ||
      ctrl.codePanelOpen ||
      ctrl.menuPanelOpen ||
      ctrl.focusedToolTrayOpen ||
      ctrl.canvaResizeOpen ||
      ctrl.quickThemeTrayOpen;

  static bool _isOmnibarVisible(LayoutDebugController ctrl) =>
      LiveUiSchemaEngine.instance.showOmnibar &&
      ctrl.enabled &&
      !_chromeOccluded(ctrl);

  Widget _buildCloseIconButton() {
    return Semantics(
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
            _buildLayerChip(LayerExplorerOverlay.layers[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildLayerChip(AwwwardsLayerSpec layer) {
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
          constraints: const BoxConstraints(minHeight: 48.0, minWidth: 88.0),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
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
      decoration: BoxDecoration(
        color: const Color(0xEB0B1018),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: layer.accent.withValues(alpha: 0.48),
          width: 1.0,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x52000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: layer.accent.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    layer.id,
                    style: TextStyle(
                      color: layer.accent,
                      fontSize: 9.0,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${layer.title} · ${layer.purpose}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.4,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _MetricBadge(label: 'Size', value: sizeSummary),
                  const SizedBox(width: 5),
                  _MetricBadge(label: 'Aspect', value: aspectSummary),
                  const SizedBox(width: 5),
                  _MetricBadge(
                    label: 'Contrast',
                    value: '${contrast.toStringAsFixed(1)}:1 ($wcagBadge)',
                    highlight: contrast >= 4.5
                        ? const Color(0xFF34D399)
                        : const Color(0xFFFBBF24),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: FilledButton(
                      key: const ValueKey('layer-explorer-edit-btn'),
                      onPressed: () => _selectAndEdit(layer),
                      style: FilledButton.styleFrom(
                        backgroundColor: layer.accent,
                        foregroundColor: const Color(0xFF0A0E14),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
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
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: OutlinedButton(
                      key: const ValueKey('layer-explorer-card-close-btn'),
                      onPressed: _close,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFCBD5E1),
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Close',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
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
