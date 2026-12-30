import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Four realistic human/employee cursor tools rendered in pure Flutter vector art.
enum CursorToolKind { pointer, tapFinger, grabHand, textIBeam }

extension CursorToolKindMeta on CursorToolKind {
  String get label => switch (this) {
    CursorToolKind.pointer => 'Arrow',
    CursorToolKind.tapFinger => 'Tap',
    CursorToolKind.grabHand => 'Drag',
    CursorToolKind.textIBeam => 'Type',
  };
}

/// Crisp vector painter rendering:
/// - [CursorToolKind.pointer]: angled pointer arrow
/// - [CursorToolKind.tapFinger]: pointing hand/finger with animated ripple ring
/// - [CursorToolKind.grabHand]: grabbing fist hand dragging a ghost badge
/// - [CursorToolKind.textIBeam]: classic I-beam with blinking text caret
class MultiToolCursorPainter extends CustomPainter {
  const MultiToolCursorPainter({
    required this.kind,
    required this.color,
    required this.animPhase,
    this.pressing = false,
  });

  final CursorToolKind kind;
  final Color color;
  final double animPhase;
  final bool pressing;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = color;
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    switch (kind) {
      case CursorToolKind.pointer:
        final path = Path()
          ..moveTo(0, 0)
          ..lineTo(0, 15.5)
          ..lineTo(4.2, 12.0)
          ..lineTo(7.4, 17.5)
          ..lineTo(9.8, 16.2)
          ..lineTo(6.6, 10.9)
          ..lineTo(12.2, 10.4)
          ..close();
        canvas.drawPath(path, fill);
        canvas.drawPath(path, stroke);

      case CursorToolKind.tapFinger:
        // Expanding click ripple ring around fingertip
        if (pressing || animPhase > 0.35) {
          final rProg = (animPhase * 2.0) % 1.0;
          canvas.drawCircle(
            const Offset(5.5, 2.2),
            4.0 + rProg * 11.0,
            Paint()
              ..color = color.withValues(alpha: (1.0 - rProg) * 0.65)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6,
          );
        }
        // Stylized pointing finger + palm
        final finger = Path()
          ..moveTo(4.0, 2.0)
          ..lineTo(7.0, 2.0)
          ..lineTo(7.2, 8.8)
          ..lineTo(11.6, 9.6)
          ..quadraticBezierTo(13.2, 10.2, 12.8, 13.0)
          ..lineTo(11.8, 17.0)
          ..quadraticBezierTo(11.4, 18.6, 9.0, 18.6)
          ..lineTo(4.8, 18.6)
          ..quadraticBezierTo(2.4, 18.6, 1.8, 16.0)
          ..lineTo(0.8, 12.2)
          ..quadraticBezierTo(0.8, 10.6, 2.6, 10.8)
          ..lineTo(4.0, 11.4)
          ..close();
        canvas.drawPath(finger, fill);
        canvas.drawPath(finger, stroke);

      case CursorToolKind.grabHand:
        final squeeze = math.sin(animPhase * math.pi * 2) * 0.6;
        final hand = RRect.fromRectAndRadius(
          Rect.fromLTWH(1.5, 5.0 + squeeze, 12.5, 11.5),
          const Radius.circular(4.5),
        );
        canvas.drawRRect(hand, fill);
        canvas.drawRRect(hand, stroke);
        // Curled knuckles
        for (final x in const [4.2, 7.6, 11.0]) {
          canvas.drawLine(
            Offset(x, 6.2 + squeeze),
            Offset(x, 10.5 + squeeze),
            Paint()
              ..color = Colors.white.withValues(alpha: 0.8)
              ..strokeWidth = 1.1
              ..strokeCap = StrokeCap.round,
          );
        }

      case CursorToolKind.textIBeam:
        final beam = Paint()
          ..color = color
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round;
        final halo = Paint()
          ..color = Colors.white
          ..strokeWidth = 3.4
          ..strokeCap = StrokeCap.round;
        for (final p in [halo, beam]) {
          canvas.drawLine(const Offset(2.5, 2.0), const Offset(11.5, 2.0), p);
          canvas.drawLine(const Offset(7.0, 2.0), const Offset(7.0, 17.0), p);
          canvas.drawLine(const Offset(2.5, 17.0), const Offset(11.5, 17.0), p);
        }
        // Blinking typing caret beside I-beam
        if ((animPhase * 3.0) % 1.0 < 0.6) {
          canvas.drawLine(
            const Offset(13.0, 3.0),
            const Offset(13.0, 16.0),
            Paint()
              ..color = color
              ..strokeWidth = 1.3,
          );
        }
    }
  }

  @override
  bool shouldRepaint(covariant MultiToolCursorPainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.color != color ||
      oldDelegate.pressing != pressing ||
      (oldDelegate.animPhase - animPhase).abs() > 0.03;
}
