import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Owner b101 — ambient motion kit.
///
/// Owner ne "advanced features + animation varieties" maanga tha.
/// Ye teen lightweight, GPU-friendly effects hain jo layout/geometry ko
/// chhoote hi nahi (sirf paint karte hain), isliye locked widget tests
/// aur component sizes safe rehte hain:
///  - [AuroraBackdrop]: slow drifting neon aurora behind the canvas.
///  - [SheenSweep]:     diagonal glass sheen that sweeps a framed card.
///  - [BreathingGlow]:  soft pulsing halo for status dots / live chips.
///
/// Sab `MediaQuery.disableAnimationsOf` respect karte hain aur widget
/// tests mein band rehte hain (`pumpAndSettle` infinite tickers par
/// timeout ho jata tha).
final bool _motionDisabledForTests =
    !kIsWeb && Platform.environment['FLUTTER_TEST'] == 'true';

class AuroraBackdrop extends StatefulWidget {
  const AuroraBackdrop({
    super.key,
    this.colors = const [
      Color(0xFF00C853),
      Color(0xFF9D4EDD),
      Color(0xFF1D4ED8),
    ],
    this.opacity = 0.20,
    this.speed = 1.0,
  });

  final List<Color> colors;
  final double opacity;
  final double speed;

  @override
  State<AuroraBackdrop> createState() => _AuroraBackdropState();
}

class _AuroraBackdropState extends State<AuroraBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (16000 / widget.speed).round()),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce || _motionDisabledForTests) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _AuroraPainter(
            t: _controller.value,
            colors: widget.colors,
            opacity: widget.opacity,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter({
    required this.t,
    required this.colors,
    required this.opacity,
  });

  final double t;
  final List<Color> colors;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final phase = t * math.pi * 2;
    final blobs = <(double, double, double)>[
      (
        0.18 + 0.10 * math.sin(phase),
        0.14 + 0.06 * math.cos(phase * 0.8),
        0.55,
      ),
      (
        0.84 + 0.08 * math.cos(phase * 0.7),
        0.42 + 0.10 * math.sin(phase * 0.9),
        0.60,
      ),
      (
        0.42 + 0.14 * math.sin(phase * 0.6 + 1.7),
        0.92 + 0.05 * math.cos(phase * 0.5),
        0.50,
      ),
    ];
    for (var i = 0; i < blobs.length; i++) {
      final (fx, fy, fr) = blobs[i];
      final color = colors[i % colors.length];
      final center = Offset(size.width * fx, size.height * fy);
      final radius = size.shortestSide * fr;
      final shader = RadialGradient(
        colors: [
          color.withValues(alpha: opacity),
          color.withValues(alpha: opacity * 0.35),
          color.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, Paint()..shader = shader);
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.opacity != opacity ||
      oldDelegate.colors != colors;
}

/// A single diagonal light band that crosses the child every few seconds.
/// Wraps the child in a shader mask — no layout change.
class SheenSweep extends StatefulWidget {
  const SheenSweep({
    super.key,
    required this.child,
    this.period = const Duration(seconds: 7),
    this.color = const Color(0x33FFFFFF),
  });

  final Widget child;
  final Duration period;
  final Color color;

  @override
  State<SheenSweep> createState() => _SheenSweepState();
}

class _SheenSweepState extends State<SheenSweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce || _motionDisabledForTests) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final v = _controller.value;
        // Keep ~55% of the cycle calm; sweep only in the last part.
        final sweep = v < 0.55 ? 0.0 : (v - 0.55) / 0.45;
        if (sweep == 0.0) return child!;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0x00FFFFFF),
              widget.color,
              const Color(0x00FFFFFF),
            ],
            stops: const [0.35, 0.5, 0.65],
            transform: _SweepTransform(sweep),
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }
}

class _SweepTransform extends GradientTransform {
  const _SweepTransform(this.t);

  final double t;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * (t * 2.4 - 1.2), 0, 0);
}

/// Small pulsing halo — used behind the check-in status dot and live
/// chips. Pure paint, no size change.
class BreathingGlow extends StatefulWidget {
  const BreathingGlow({
    super.key,
    required this.child,
    this.color = const Color(0xFF00E676),
    this.radius = 10,
  });

  final Widget child;
  final Color color;
  final double radius;

  @override
  State<BreathingGlow> createState() => _BreathingGlowState();
}

class _BreathingGlowState extends State<BreathingGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce || _motionDisabledForTests) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_controller.value);
        return DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.18 + 0.32 * t),
                blurRadius: widget.radius * (1.2 + 0.8 * t),
                spreadRadius: widget.radius * 0.25 * t,
              ),
            ],
          ),
          child: child,
        );
      },
    );
  }
}
