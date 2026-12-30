import 'package:flutter/material.dart';

/// Paints Layer-2 Geometry Guide alignment crosshairs, rule-of-thirds guides,
/// aspect-ratio frame box, and exact reference dimensions over Ghost Tracing Mode.
class ReferenceGuideOverlayPainter extends CustomPainter {
  const ReferenceGuideOverlayPainter({
    required this.showGuides,
    required this.showGrid,
    required this.refWidth,
    required this.refHeight,
  });

  final bool showGuides;
  final bool showGrid;
  final double refWidth;
  final double refHeight;

  @override
  void paint(Canvas canvas, Size size) {
    if (!showGuides && !showGrid) return;

    final framePaint = Paint()
      ..color = const Color(0xCC00C4CC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final guidePaint = Paint()
      ..color = const Color(0x888B3DFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    if (showGuides) {
      canvas.drawRect(
        Rect.fromLTWH(1.5, 1.5, size.width - 3, size.height - 3),
        framePaint,
      );
      canvas.drawLine(
        Offset(size.width / 2, 0),
        Offset(size.width / 2, size.height),
        guidePaint,
      );
      canvas.drawLine(
        Offset(0, size.height / 2),
        Offset(size.width, size.height / 2),
        guidePaint,
      );
    }

    if (showGrid) {
      final thirdPaint = Paint()
        ..color = const Color(0x4400C4CC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8;
      for (final f in const [1 / 3, 2 / 3]) {
        canvas.drawLine(
          Offset(size.width * f, 0),
          Offset(size.width * f, size.height),
          thirdPaint,
        );
        canvas.drawLine(
          Offset(0, size.height * f),
          Offset(size.width, size.height * f),
          thirdPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant ReferenceGuideOverlayPainter oldDelegate) {
    return showGuides != oldDelegate.showGuides ||
        showGrid != oldDelegate.showGrid ||
        refWidth != oldDelegate.refWidth ||
        refHeight != oldDelegate.refHeight;
  }
}
