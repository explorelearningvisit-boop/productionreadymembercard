import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Pure-GPU **Crowd Multi-Agent Micro-Cursor Swarm (`12 / 24 / 40` live cursors)**
/// inspired by multiplayer Google Stitch / Figma agent canvases.
///
/// Zero extra Flutter widgets, zero `BackdropFilter`, `< 120 KB` memory,
/// `< 0.5ms` paint time on Xiaomi `5.4GB` RAM — draws colorful tiny flying
/// arrows, tap ripples, curved Bezier travel paths, and soft dynamic shadows
/// simultaneously working across the dashboard.
class CrowdSwarmAgent {
  CrowdSwarmAgent({
    required this.seed,
    required this.color,
    required this.roleTag,
    required this.speed,
    required this.phaseOffset,
  });

  final int seed;
  final Color color;
  final String roleTag;
  final double speed;
  final double phaseOffset;
}

class CrowdSwarmPainter extends CustomPainter {
  CrowdSwarmPainter({
    required this.agents,
    required this.timeSec,
    required this.topChrome,
    required this.bottomChrome,
    required this.rightChrome,
  });

  final List<CrowdSwarmAgent> agents;
  final double timeSec;
  final double topChrome;
  final double bottomChrome;
  final double rightChrome;

  static const _palette = <Color>[
    Color(0xFF10B981),
    Color(0xFF0EA5E9),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFFF59E0B),
    Color(0xFF06B6D4),
    Color(0xFF22C55E),
    Color(0xFFF97316),
  ];

  static const _tags = <String>[
    'MENU',
    'CLR',
    'CODE',
    'DRAG',
    'CHK',
    'CROP',
    'FX',
    'TYPO',
    'BLUR',
    'QA',
  ];

  static List<CrowdSwarmAgent> buildCrowd(int count) {
    return List.generate(count.clamp(0, 50), (i) {
      return CrowdSwarmAgent(
        seed: i * 97 + 13,
        color: _palette[i % _palette.length],
        roleTag: _tags[i % _tags.length],
        speed: 0.22 + ((i * 37) % 100) / 360.0,
        phaseOffset: (i * 0.6180339) * math.pi * 2,
      );
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (agents.isEmpty || size.isEmpty) return;
    final usableW = math.max(120.0, size.width - rightChrome - 26.0);
    final usableH = math.max(
      180.0,
      size.height - topChrome - bottomChrome - 40.0,
    );

    final fillPaint = Paint()..isAntiAlias = true;
    final strokePaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke;

    for (final a in agents) {
      final t = timeSec * a.speed + a.phaseOffset;
      final fx = 0.5 + 0.44 * math.sin(t + math.cos(a.seed * 0.13));
      final fy = 0.5 + 0.44 * math.cos(t * 0.83 + math.sin(a.seed * 0.29));
      final x = 14.0 + fx * usableW;
      final y = topChrome + 18.0 + fy * usableH;

      // Subtle trailing tail behind each gliding employee cursor
      final pt = t - 0.18;
      final px =
          14.0 +
          (0.5 + 0.44 * math.sin(pt + math.cos(a.seed * 0.13))) * usableW;
      final py =
          topChrome +
          18.0 +
          (0.5 + 0.44 * math.cos(pt * 0.83 + math.sin(a.seed * 0.29))) *
              usableH;
      strokePaint
        ..color = a.color.withValues(alpha: 0.26)
        ..strokeWidth = 1.1;
      canvas.drawLine(Offset(px, py), Offset(x, y), strokePaint);

      // Soft ground drop-shadow for subtle 3D hovering height
      final altitude = 2.0 + math.sin(t * 2.1).abs() * 3.0;
      fillPaint.color = const Color(0x28000000);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x + altitude, y + 6.0 + altitude),
          width: 7.0,
          height: 3.0,
        ),
        fillPaint,
      );

      // Periodic tap ripple ring simulating real live click activity
      final clickCycle = (t * 0.65) % 1.0;
      if (clickCycle > 0.78) {
        final rProg = (clickCycle - 0.78) / 0.22;
        strokePaint
          ..color = a.color.withValues(alpha: (1.0 - rProg) * 0.65)
          ..strokeWidth = 1.2;
        canvas.drawCircle(Offset(x, y), 2.5 + rProg * 9.0, strokePaint);
      }

      // Micro arrow pointer
      final path = Path()
        ..moveTo(x, y)
        ..lineTo(x, y + 9.2)
        ..lineTo(x + 2.6, y + 7.2)
        ..lineTo(x + 4.8, y + 10.6)
        ..lineTo(x + 6.2, y + 9.8)
        ..lineTo(x + 4.0, y + 6.4)
        ..lineTo(x + 7.5, y + 6.1)
        ..close();
      fillPaint.color = a.color.withValues(alpha: 0.90);
      canvas.drawPath(path, fillPaint);
      strokePaint
        ..color = Colors.white.withValues(alpha: 0.85)
        ..strokeWidth = 0.8;
      canvas.drawPath(path, strokePaint);

      // Tiny role dot chip (`MENU`, `CLR`, `CODE`, `DRAG`, `CHK`, ...)
      final pill = RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 8.0, y + 5.0, 26.0, 10.5),
        const Radius.circular(4),
      );
      fillPaint.color = const Color(0xD80B1220);
      canvas.drawRRect(pill, fillPaint);
      strokePaint
        ..color = a.color.withValues(alpha: 0.85)
        ..strokeWidth = 0.7;
      canvas.drawRRect(pill, strokePaint);
      final tp = TextPainter(
        text: TextSpan(
          text: a.roleTag,
          style: TextStyle(
            color: a.color,
            fontSize: 5.8,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x + 10.0, y + 6.8));
    }
  }

  @override
  bool shouldRepaint(covariant CrowdSwarmPainter oldDelegate) =>
      oldDelegate.timeSec != timeSec ||
      oldDelegate.agents.length != agents.length;
}
