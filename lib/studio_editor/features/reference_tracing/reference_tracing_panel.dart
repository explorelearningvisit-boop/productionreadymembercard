import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import '../canva_shell/canva_theme.dart';
import '../vision_diff/live_pixel_inspector.dart';
import 'reconstruction_pipeline.dart';
import 'reference_layer_stack.dart';

/// Dedicated 7-Layer Reference Tracing, Ghost Mode, Per-Layer Opacity/Lock,
/// Aspect-Lock Dimension & 6-Metric Verification Panel (ChatGPT Spec §3 & Part 5).
class ReferenceTracingPanel extends StatefulWidget {
  const ReferenceTracingPanel({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<ReferenceTracingPanel> createState() => _ReferenceTracingPanelState();
}

class _ReferenceTracingPanelState extends State<ReferenceTracingPanel> {
  String _statusNote = 'Attach or trace reference at 35% ghost opacity';
  bool _reconstructing = false;

  Future<void> _runReconstruct() async {
    if (_reconstructing) return;
    setState(() {
      _reconstructing = true;
      _statusNote = 'Running 9 specialist reconstruction agents...';
    });
    final stack = ReferenceLayerStack.instance;
    if (stack.refImagePath == null || stack.refImagePath!.isEmpty) {
      stack.attachReference(
        'assets/material_pack/inbox/PulseVault/top_pass_glass_asset.png',
        ctrl: widget.ctrl,
      );
    }
    final liveShotPath = await LivePixelInspector.capturePngToTempFile(
      widget.ctrl,
    );
    final res = await ReconstructionPipeline.reconstructFromReference(
      widget.ctrl,
      screenshotPath: liveShotPath,
      showControlLock: false,
    );
    if (!mounted) return;
    setState(() {
      _reconstructing = false;
      _statusNote = res['ok'] == true
          ? 'Verification PASSED — ready for owner approval'
          : 'Verification incomplete: ${res['error'] ?? 'check metrics'}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final stack = ReferenceLayerStack.instance;
    return ListenableBuilder(
      listenable: stack,
      builder: (_, _) {
        final orig = stack.layer(ReferenceLayerKind.originalReference);
        final report = stack.lastVerificationReport;
        final metrics = report?['metrics'] as Map<String, dynamic>?;

        return Container(
          key: const ValueKey('reference-tracing-panel'),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: CanvaStudioTokens.surfaceSoft,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: CanvaStudioTokens.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.layers_rounded,
                    size: 13,
                    color: CanvaStudioTokens.headerTeal,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '7-Layer Trace · ${stack.refWidth.round()}×${stack.refHeight.round()}dp',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CanvaStudioTokens.inkPrimary,
                        fontSize: 9.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  CanvaMiniChip(
                    key: const ValueKey('ref-ghost-mode-btn'),
                    label: orig.visible ? 'Ghost: ON' : 'Ghost: OFF',
                    active: orig.visible,
                    onTap: () => stack.setLayerVisible(
                      ReferenceLayerKind.originalReference,
                      !orig.visible,
                      ctrl: widget.ctrl,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _statusNote,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: CanvaStudioTokens.inkSecondary,
                  fontSize: 8.2,
                ),
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  CanvaMiniChip(
                    key: const ValueKey('ref-aspect-lock-btn'),
                    label: stack.aspectRatioLocked
                        ? 'Aspect Lock'
                        : 'Free Ratio',
                    active: stack.aspectRatioLocked,
                    onTap: () =>
                        stack.setAspectRatioLocked(!stack.aspectRatioLocked),
                  ),
                  CanvaMiniChip(
                    key: const ValueKey('ref-guides-btn'),
                    label: 'Guides',
                    active: stack.alignmentGuidesVisible,
                    onTap: () => stack.setOverlayToggles(
                      alignmentGuides: !stack.alignmentGuidesVisible,
                    ),
                  ),
                  CanvaMiniChip(
                    key: const ValueKey('ref-grid-btn'),
                    label: 'Grid',
                    active: stack.gridOverlayVisible,
                    onTap: () => stack.setOverlayToggles(
                      gridOverlay: !stack.gridOverlayVisible,
                    ),
                  ),
                  CanvaMiniChip(
                    key: const ValueKey('ref-diff-btn'),
                    label: 'Diff',
                    active: stack.differenceCompareActive,
                    onTap: () {
                      stack.setOverlayToggles(
                        differenceCompare: !stack.differenceCompareActive,
                      );
                      widget.ctrl.togglePinterestSplitCompare();
                    },
                  ),
                  CanvaMiniChip(
                    key: const ValueKey('ref-undo-layer-btn'),
                    label: 'Undo',
                    onTap: stack.undoLayerState,
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Text(
                    'Ref ${(orig.opacity * 100).round()}%',
                    style: const TextStyle(
                      color: CanvaStudioTokens.inkPrimary,
                      fontSize: 8.3,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 2.2,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 5,
                        ),
                      ),
                      child: Slider(
                        key: const ValueKey('ref-opacity-slider'),
                        value: orig.opacity.clamp(0.05, 1.0),
                        min: 0.05,
                        max: 1.0,
                        activeColor: CanvaStudioTokens.headerTeal,
                        onChanged: (v) => stack.setLayerOpacity(
                          ReferenceLayerKind.originalReference,
                          v,
                          ctrl: widget.ctrl,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              for (final layer in stack.layers)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${layer.kind.title} (${layer.elementIds.length})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: CanvaStudioTokens.inkPrimary,
                            fontSize: 8.1,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      GestureDetector(
                        key: ValueKey('ref-vis-${layer.kind.name}'),
                        onTap: () => stack.setLayerVisible(
                          layer.kind,
                          !layer.visible,
                          ctrl: widget.ctrl,
                        ),
                        child: Icon(
                          layer.visible
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 13,
                          color: CanvaStudioTokens.inkSecondary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        key: ValueKey('ref-lock-${layer.kind.name}'),
                        onTap: () =>
                            stack.setLayerLocked(layer.kind, !layer.locked),
                        child: Icon(
                          layer.locked
                              ? Icons.lock_outline_rounded
                              : Icons.lock_open_rounded,
                          size: 13,
                          color: layer.locked
                              ? const Color(0xFFD97706)
                              : CanvaStudioTokens.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  CanvaMiniChip(
                    key: const ValueKey('ref-panel-reconstruct-btn'),
                    label: _reconstructing
                        ? 'Reconstructing...'
                        : 'Run 9 Specialists',
                    active: true,
                    onTap: _runReconstruct,
                  ),
                  if (stack.verificationPassed && !stack.approvedByOwner)
                    CanvaMiniChip(
                      key: const ValueKey('ref-panel-approve-btn'),
                      label: 'Approve',
                      active: true,
                      onTap: () {
                        final res = stack.approveReconstruction();
                        setState(() => _statusNote = res.reason);
                      },
                    ),
                  CanvaMiniChip(
                    key: const ValueKey('ref-panel-remove-btn'),
                    label: 'Remove Ref',
                    onTap: () {
                      final rem = stack.removeOriginalReference(
                        ctrl: widget.ctrl,
                      );
                      setState(() => _statusNote = rem.reason);
                    },
                  ),
                ],
              ),
              if (metrics != null) ...[
                const SizedBox(height: 4),
                Text(
                  'SSIM:${metrics['structuralSimilarity']} · Edge:${metrics['edgeAlignment']} · BBox:${metrics['bboxComparisonPass']} · Spatial:${metrics['spatialAlignment']}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: CanvaStudioTokens.headerTeal,
                    fontSize: 7.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
