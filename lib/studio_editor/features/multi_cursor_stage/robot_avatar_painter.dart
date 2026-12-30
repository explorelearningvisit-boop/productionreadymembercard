import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Expressive moods giving every AI bot cursor unmistakable living body language.
enum RobotMood {
  thinking,
  editing,
  scanning,
  talking,
  happy,
  warning,
  idle,
  sleeping,
}

/// Intensity / reasoning effort displayed clearly on each bot badge.
enum EffortLevel { low, med, high, max, local }

extension EffortLevelMeta on EffortLevel {
  String get label => switch (this) {
    EffortLevel.low => 'LOW',
    EffortLevel.med => 'MED',
    EffortLevel.high => 'HIGH',
    EffortLevel.max => 'MAX',
    EffortLevel.local => '0-TOK',
  };

  int get bars => switch (this) {
    EffortLevel.local => 1,
    EffortLevel.low => 1,
    EffortLevel.med => 2,
    EffortLevel.high => 3,
    EffortLevel.max => 4,
  };

  Color get color => switch (this) {
    EffortLevel.local => const Color(0xFF10B981),
    EffortLevel.low => const Color(0xFF64748B),
    EffortLevel.med => const Color(0xFF38BDF8),
    EffortLevel.high => const Color(0xFFF59E0B),
    EffortLevel.max => const Color(0xFFEF4444),
  };
}

/// Crisp, zero-asset, pure-Flutter vector **Expressive Mini-Robot Companion**
/// rendered right beside every gliding AI cursor (`< 1ms` raster cost, 0 RAM bloat):
/// - Periodic blinking eyes + sweeping scanner visor
/// - Mood-specific eyes, talking mouth, happy bounce, warning antenna, sleeping `zZ`
/// - Subtle 3D specular dome shading + glowing role-colored rim
class ExpressiveRobotPainter extends CustomPainter {
  const ExpressiveRobotPainter({
    required this.accentColor,
    required this.mood,
    required this.animPhase, // 0..1 continuous loop clock
    this.paused = false,
  });

  final Color accentColor;
  final RobotMood mood;
  final double animPhase;
  final bool paused;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    // Gentle living bounce / breathing bob
    final bob = mood == RobotMood.happy
        ? math.sin(animPhase * math.pi * 4).abs() * -2.2
        : (mood == RobotMood.sleeping
              ? math.sin(animPhase * math.pi * 2) * 0.6
              : math.sin(animPhase * math.pi * 2) * 1.1);
    canvas.save();
    canvas.translate(0, bob);

    // 1. Antenna stem + pulsing status orb
    final antSway = math.sin(animPhase * math.pi * 2) * 1.4;
    final antTop = Offset(cx + antSway, 2.5);
    canvas.drawLine(
      Offset(cx, 8.2),
      antTop,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round,
    );
    final orbColor = paused
        ? const Color(0xFFF59E0B)
        : (mood == RobotMood.warning ? const Color(0xFFEF4444) : accentColor);
    final orbPulse = 2.0 + (math.sin(animPhase * math.pi * 4) * 0.6);
    canvas.drawCircle(
      antTop,
      orbPulse + 1.3,
      Paint()..color = orbColor.withValues(alpha: 0.35),
    );
    canvas.drawCircle(antTop, orbPulse, Paint()..color = orbColor);

    // 2. Side ear pods
    final earPaint = Paint()..color = accentColor.withValues(alpha: 0.95);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 11.2, 11.5, 2.8, 6.2),
        const Radius.circular(1.5),
      ),
      earPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx + 8.4, 11.5, 2.8, 6.2),
        const Radius.circular(1.5),
      ),
      earPaint,
    );

    // 3. Glossy 3D rounded robot head shell
    final headRect = Rect.fromCenter(
      center: Offset(cx, 15.0),
      width: 18.0,
      height: 14.0,
    );
    final headRRect = RRect.fromRectAndRadius(
      headRect,
      const Radius.circular(6.2),
    );
    canvas.drawRRect(
      headRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFCBD5E1)],
        ).createShader(headRect),
    );
    canvas.drawRRect(
      headRRect,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // 4. Dark visor faceplate
    final visorRect = Rect.fromCenter(
      center: Offset(cx, 15.2),
      width: 13.6,
      height: 8.6,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(visorRect, const Radius.circular(3.8)),
      Paint()..color = const Color(0xFF0B1220),
    );

    // 5. Eyes & mouth expression
    final isBlink = !paused && mood != RobotMood.sleeping && (animPhase > 0.93);
    final eyePaint = Paint()
      ..color = mood == RobotMood.warning
          ? const Color(0xFFFBBF24)
          : accentColor
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final eyeFill = Paint()
      ..color = mood == RobotMood.warning
          ? const Color(0xFFFBBF24)
          : accentColor;

    const ly = 14.2;
    final lx = cx - 3.3;
    final rx = cx + 3.3;

    if (mood == RobotMood.sleeping || paused || isBlink) {
      // Closed sleepy / blinking lines
      canvas.drawLine(Offset(lx - 1.6, ly), Offset(lx + 1.6, ly), eyePaint);
      canvas.drawLine(Offset(rx - 1.6, ly), Offset(rx + 1.6, ly), eyePaint);
    } else if (mood == RobotMood.happy) {
      // Curved ^ ^ joyful eyes!
      final lp = Path()
        ..moveTo(lx - 1.7, ly + 0.8)
        ..quadraticBezierTo(lx, ly - 1.6, lx + 1.7, ly + 0.8);
      final rp = Path()
        ..moveTo(rx - 1.7, ly + 0.8)
        ..quadraticBezierTo(rx, ly - 1.6, rx + 1.7, ly + 0.8);
      canvas.drawPath(lp, eyePaint);
      canvas.drawPath(rp, eyePaint);
    } else if (mood == RobotMood.scanning) {
      // Sweeping horizontal visor bar
      final scanX =
          visorRect.left +
          2.0 +
          (0.5 + 0.5 * math.sin(animPhase * math.pi * 4)) *
              (visorRect.width - 4.0);
      canvas.drawLine(
        Offset(scanX, visorRect.top + 1.6),
        Offset(scanX, visorRect.bottom - 1.6),
        Paint()
          ..color = const Color(0xFF22D3EE)
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
    } else if (mood == RobotMood.thinking) {
      // Looking slightly upward-right thinking dots
      canvas.drawCircle(Offset(lx + 0.8, ly - 0.8), 1.6, eyeFill);
      canvas.drawCircle(Offset(rx + 0.8, ly - 0.8), 1.6, eyeFill);
    } else {
      // Crisp glowing eyes (focused narrow when editing)
      final eh = mood == RobotMood.editing ? 2.2 : 3.2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(lx, ly), width: 2.8, height: eh),
          const Radius.circular(1.4),
        ),
        eyeFill,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(rx, ly), width: 2.8, height: eh),
          const Radius.circular(1.4),
        ),
        eyeFill,
      );
    }

    // Talking mouth waveform / smile
    if (mood == RobotMood.talking && !paused) {
      final open = 0.8 + (math.sin(animPhase * math.pi * 8).abs() * 1.4);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, 17.8), width: 4.2, height: open),
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
    } else if (mood == RobotMood.happy) {
      final mp = Path()
        ..moveTo(cx - 2.4, 17.3)
        ..quadraticBezierTo(cx, 19.2, cx + 2.4, 17.3);
      canvas.drawPath(
        mp,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    }

    // Floating Zzz when sleeping
    if (mood == RobotMood.sleeping) {
      final tp = TextPainter(
        text: TextSpan(
          text: animPhase > 0.5 ? 'Z' : 'z',
          style: TextStyle(
            color: accentColor,
            fontSize: 7.5,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(w - 7, 1.0 - animPhase * 3.0));
    }

    // Tiny torso / shoulders below head
    final bodyRect = Rect.fromCenter(
      center: Offset(cx, h - 3.6),
      width: 11.4,
      height: 5.0,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect, const Radius.circular(2.5)),
      Paint()..color = accentColor.withValues(alpha: 0.92),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant ExpressiveRobotPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor ||
      oldDelegate.mood != mood ||
      oldDelegate.paused != paused ||
      (oldDelegate.animPhase - animPhase).abs() > 0.02;
}
