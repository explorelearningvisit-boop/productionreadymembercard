import 'package:flutter/material.dart';

import 'studio_models.dart';
import 'studio_runtime_renderer.dart';

/// Zero-editor-overhead User Edition wrappers that preserve 100% of Studio
/// runtime visual fidelity ([ElementOverride] styles, borders, gradients,
/// glass/mosaic/flares, transforms, and added back/front [StudioShape] layers).
class StudioZoomCanvas extends StatelessWidget {
  const StudioZoomCanvas({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

class DebugBoundsTag extends StatelessWidget {
  const DebugBoundsTag({
    super.key,
    required this.label,
    required this.child,
    this.radius,
    this.borderWidth,
    this.fontSize,
    this.isGraphic = false,
    this.bottomTag = false,
    this.defaultText,
    this.color = const Color(0xFFEF4444),
  });

  final String label;
  final Widget child;
  final double? radius;
  final double? borderWidth;
  final double? fontSize;
  final bool isGraphic;
  final bool bottomTag;
  final String? defaultText;
  final Color color;

  @override
  Widget build(BuildContext context) => StudioRuntimeElementShell(
    label: label,
    radius: radius,
    borderWidth: borderWidth,
    fontSize: fontSize,
    isGraphic: isGraphic,
    color: color,
    child: child,
  );
}

class DebugInspectorOverlay extends StatelessWidget {
  const DebugInspectorOverlay({super.key});

  @override
  Widget build(BuildContext context) => const StudioRuntimeFrontShapesOverlay();
}

Widget buildStudioBackShapeLayer(
  StudioShape shape, {
  bool interactive = false,
}) => buildStudioRuntimeShape(shape);
