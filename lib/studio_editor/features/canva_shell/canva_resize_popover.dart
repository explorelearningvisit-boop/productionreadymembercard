import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import 'canva_theme.dart';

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
      child: AnimatedOpacity(
        opacity: ctrl.toolBarPeek ? 0.24 : 1.0,
        duration: const Duration(milliseconds: 140),
        child: Material(
          key: const ValueKey('canva-resize-popover'),
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: CanvaStudioTokens.surfaceWhite,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: CanvaStudioTokens.headerViolet.withValues(alpha: 0.50),
              ),
              boxShadow: CanvaStudioTokens.floatingShadow,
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
                          color: CanvaStudioTokens.inkPrimary,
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
                        color: CanvaStudioTokens.inkSecondary,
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
                      CanvaMiniChip(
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
                        color: CanvaStudioTokens.inkSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${(ctrl.canvasZoomScale * 100).round()}%',
                      style: const TextStyle(
                        color: CanvaStudioTokens.headerViolet,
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
                    activeColor: CanvaStudioTokens.headerViolet,
                    onChanged: (v) => ctrl.setCanvasZoomScale(v),
                  ),
                ),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    CanvaMiniChip(
                      label: '55%',
                      onTap: () => ctrl.setCanvasZoomScale(0.55),
                    ),
                    CanvaMiniChip(
                      label: '80%',
                      onTap: () => ctrl.setCanvasZoomScale(0.80),
                    ),
                    CanvaMiniChip(
                      label: '100%',
                      active: (ctrl.canvasZoomScale - 1.0).abs() < 0.03,
                      onTap: () => ctrl.setCanvasZoomScale(1.0),
                    ),
                    CanvaMiniChip(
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
      ),
    );
  }
}
