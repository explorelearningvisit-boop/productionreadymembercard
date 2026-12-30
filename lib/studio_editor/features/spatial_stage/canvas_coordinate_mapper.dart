import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// Canonical bidirectional coordinate transform between logical Studio canvas
/// coordinates and visible screen/overlay coordinates (Part 4).
///
/// Ensures AI virtual cursors accurately target objects regardless of viewport
/// size (`320/360/390dp`/tablet), `InteractiveViewer` pan/zoom, or `FIT`
/// (`0.68..0.76x`) centered workspace scaling.
class CanvasCoordinateMapper {
  const CanvasCoordinateMapper({
    required this.viewportSize,
    this.zoomScale = 1.0,
    this.panOffset = Offset.zero,
    this.workspaceFitMode = false,
    this.leftRailReserved = 110.0,
  });

  final Size viewportSize;
  final double zoomScale;
  final Offset panOffset;
  final bool workspaceFitMode;
  final double leftRailReserved;

  double get fitScale {
    if (!workspaceFitMode || viewportSize.width <= 0) return 1.0;
    return ((viewportSize.width - leftRailReserved) / viewportSize.width).clamp(
      0.68,
      0.76,
    );
  }

  double get effectiveScale => (zoomScale * fitScale).clamp(0.30, 4.0);

  Offset canvasToScreen(Offset canvasPoint) {
    final center = Offset(viewportSize.width / 2, viewportSize.height / 2);
    final zoomed = center + (canvasPoint - center) * zoomScale + panOffset;
    if (!workspaceFitMode) return zoomed;
    return center + (zoomed - center) * fitScale;
  }

  Offset screenToCanvas(Offset screenPoint) {
    final center = Offset(viewportSize.width / 2, viewportSize.height / 2);
    final unScaledFit = workspaceFitMode
        ? center + (screenPoint - center) / fitScale
        : screenPoint;
    return center +
        (unScaledFit - center - panOffset) / math.max(0.01, zoomScale);
  }

  Rect rectCanvasToScreen(Rect canvasRect) {
    final tl = canvasToScreen(canvasRect.topLeft);
    final br = canvasToScreen(canvasRect.bottomRight);
    return Rect.fromLTRB(
      math.min(tl.dx, br.dx),
      math.min(tl.dy, br.dy),
      math.max(tl.dx, br.dx),
      math.max(tl.dy, br.dy),
    );
  }

  /// Resolves a safe target point along [canvasRect] clamped inside viewport chrome.
  Offset targetPoint(
    Rect canvasRect, {
    double topChrome = 50.0,
    double bottomChrome = 78.0,
    double rightChrome = 56.0,
    Alignment alignment = Alignment.center,
  }) {
    final mapped = rectCanvasToScreen(canvasRect);
    final raw = alignment.withinRect(mapped);
    return Offset(
      raw.dx.clamp(
        10.0,
        math.max(24.0, viewportSize.width - rightChrome - 10.0),
      ),
      raw.dy.clamp(
        topChrome + 8.0,
        math.max(topChrome + 24.0, viewportSize.height - bottomChrome - 10.0),
      ),
    );
  }
}
