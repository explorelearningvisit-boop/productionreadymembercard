import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'studio_models.dart';

/// Paints the full-screen dual-tone Poster / S-Curve / Wave backdrop behind the
/// dashboard chrome, cloning the geometry of the reference poster collection.
class PosterBackdropPainter extends CustomPainter {
  const PosterBackdropPainter({
    required this.theme,
    this.showCloudScallop = false,
  });

  final StudioDesignTheme theme;
  final bool showCloudScallop;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;
    final accent = Color(theme.accentPrimary);
    final secondary = Color(theme.accentSecondary);

    switch (theme.styleKind) {
      case PosterStyleKind.neonLeatherRibbon:
        // Dark matte pebbled leather charcoal base with bold sweeping diagonal
        // cyan/lime/magenta/orange neon glass ribbons matching the 2026-12-25 spec.
        final baseRect = Rect.fromLTWH(0, 0, w, h);
        canvas.drawRect(
          baseRect,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF0A0D12), Color(0xFF141A23), Color(0xFF0D1117)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(baseRect),
        );
        // Subtle lightweight diagonal leather-grain weave lines (zero raster jank).
        final grainPaint = Paint()
          ..color = Colors.white.withValues(alpha: 0.022)
          ..strokeWidth = 1.0;
        for (double offset = -h; offset < w + h; offset += 12) {
          canvas.drawLine(
            Offset(offset, 0),
            Offset(offset + h * 0.45, h),
            grainPaint,
          );
        }
        // Top-left cyan-to-royal-blue diagonal neon ribbon behind PassFrame.
        final topLeftRibbon = Path()
          ..moveTo(0, h * 0.07)
          ..lineTo(w * 0.16, 0)
          ..lineTo(w * 0.34, 0)
          ..cubicTo(w * 0.22, h * 0.09, w * 0.10, h * 0.16, 0, h * 0.20)
          ..close();
        canvas.drawPath(
          topLeftRibbon,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF00D2FF), Color(0xFF1D4ED8)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ).createShader(Rect.fromLTWH(0, 0, w * 0.36, h * 0.22)),
        );
        // Top-right electric lime-green diagonal ribbon behind Freeze & Bell.
        final topRightRibbon = Path()
          ..moveTo(w * 0.68, 0)
          ..lineTo(w, 0)
          ..lineTo(w, h * 0.28)
          ..cubicTo(w * 0.90, h * 0.16, w * 0.80, h * 0.07, w * 0.68, 0)
          ..close();
        canvas.drawPath(
          topRightRibbon,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF7BFF2E), Color(0xFF16A34A), Color(0xFF052E16)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(Rect.fromLTWH(w * 0.66, 0, w * 0.34, h * 0.30)),
        );
        // Warm deep-amber glow at lower-right corner behind the sweeping wave.
        final warmCenter = Offset(w * 0.94, h * 0.93);
        canvas.drawCircle(
          warmCenter,
          w * 0.44,
          Paint()
            ..shader =
                const RadialGradient(
                  colors: [
                    Color(0xB8D96418),
                    Color(0x559A3412),
                    Color(0x00000000),
                  ],
                ).createShader(
                  Rect.fromCircle(center: warmCenter, radius: w * 0.44),
                ),
        );
        // Dramatic sweeping multi-hue diagonal ribbon across bottom canvas.
        final sweepRibbon = Path()
          ..moveTo(0, h * 0.92)
          ..cubicTo(w * 0.38, h * 0.82, w * 0.72, h * 0.68, w, h * 0.56)
          ..lineTo(w, h * 0.73)
          ..cubicTo(w * 0.72, h * 0.82, w * 0.44, h * 0.92, w * 0.26, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          sweepRibbon,
          Paint()
            ..shader = const LinearGradient(
              colors: [
                Color(0xFF00D4FF),
                Color(0xFF39E75F),
                Color(0xFFFF1E8E),
                Color(0xFFFF8C1A),
              ],
              stops: [0.0, 0.30, 0.68, 1.0],
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
            ).createShader(Rect.fromLTWH(0, h * 0.56, w, h * 0.44)),
        );
        final sweepRim = Path()
          ..moveTo(0, h * 0.92)
          ..cubicTo(w * 0.38, h * 0.82, w * 0.72, h * 0.68, w, h * 0.56);
        canvas.drawPath(
          sweepRim,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.42)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      case PosterStyleKind.neumorphIce:
        if (theme.surfaceStyle == StudioSurfaceStyle.glass &&
            theme.name.toLowerCase().contains('frosted')) {
          for (final orb in [
            (
              Offset(w * 0.16, h * 0.10),
              w * 0.36,
              const Color(0xFF60A5FA),
              0.44,
            ),
            (
              Offset(w * 0.86, h * 0.28),
              w * 0.38,
              const Color(0xFFA78BFA),
              0.42,
            ),
            (
              Offset(w * 0.24, h * 0.62),
              w * 0.34,
              const Color(0xFF34D399),
              0.32,
            ),
            (
              Offset(w * 0.80, h * 0.84),
              w * 0.40,
              const Color(0xFFF472B6),
              0.30,
            ),
          ]) {
            canvas.drawCircle(
              orb.$1,
              orb.$2,
              Paint()
                ..shader = RadialGradient(
                  colors: [
                    orb.$3.withValues(alpha: orb.$4),
                    orb.$3.withValues(alpha: orb.$4 * 0.32),
                    const Color(0x00000000),
                  ],
                ).createShader(Rect.fromCircle(center: orb.$1, radius: orb.$2)),
            );
          }
        }
        // Futuristic curved glassmorphism backdrop (electric blue, royal blue,
        // violet & subtle neon-purple translucent silk ribbons over icy blue).
        final topRibbon = Path()
          ..moveTo(0, 0)
          ..lineTo(w, 0)
          ..lineTo(w, h * 0.24)
          ..cubicTo(w * 0.72, h * 0.14, w * 0.34, h * 0.31, 0, h * 0.17)
          ..close();
        canvas.drawPath(
          topRibbon,
          Paint()
            ..shader = const LinearGradient(
              colors: [
                Color(0x8838BDF8),
                Color(0x771E88FF),
                Color(0x777C3AED),
                Color(0x55C084FC),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(Rect.fromLTWH(0, 0, w, h * 0.32)),
        );
        final midRibbon = Path()
          ..moveTo(0, h * 0.14)
          ..cubicTo(w * 0.28, h * 0.04, w * 0.68, h * 0.25, w, h * 0.11)
          ..lineTo(w, h * 0.29)
          ..cubicTo(w * 0.66, h * 0.36, w * 0.32, h * 0.20, 0, h * 0.30)
          ..close();
        canvas.drawPath(
          midRibbon,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0x44A855F7), Color(0x382563EB), Color(0x4438BDF8)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ).createShader(Rect.fromLTWH(0, h * 0.04, w, h * 0.34)),
        );
        final rimStroke = Path()
          ..moveTo(0, h * 0.17)
          ..cubicTo(w * 0.34, h * 0.31, w * 0.72, h * 0.14, w, h * 0.24);
        canvas.drawPath(
          rimStroke,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.78)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
        final topGlowCenter = Offset(w * 0.10, h * 0.08);
        canvas.drawCircle(
          topGlowCenter,
          w * 0.42,
          Paint()
            ..shader =
                const RadialGradient(
                  colors: [Color(0x44FFFFFF), Color(0x00FFFFFF)],
                ).createShader(
                  Rect.fromCircle(center: topGlowCenter, radius: w * 0.42),
                ),
        );
        final botGlowCenter = Offset(w * 0.92, h * 0.78);
        canvas.drawCircle(
          botGlowCenter,
          w * 0.48,
          Paint()
            ..shader =
                const RadialGradient(
                  colors: [Color(0x387C3AED), Color(0x007C3AED)],
                ).createShader(
                  Rect.fromCircle(center: botGlowCenter, radius: w * 0.48),
                ),
        );
        final botRibbon = Path()
          ..moveTo(0, h * 0.87)
          ..cubicTo(w * 0.30, h * 0.80, w * 0.68, h * 0.95, w, h * 0.84)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          botRibbon,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0x442563EB), Color(0x4A7C3AED), Color(0x3338BDF8)],
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
            ).createShader(Rect.fromLTWH(0, h * 0.78, w, h * 0.22)),
        );
        final botRim = Path()
          ..moveTo(0, h * 0.87)
          ..cubicTo(w * 0.30, h * 0.80, w * 0.68, h * 0.95, w, h * 0.84);
        canvas.drawPath(
          botRim,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.68)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      case PosterStyleKind.cyberRimCurve:
        // Image 2: Midnight -> Royal Blue -> Vivid Magenta parametric S-curve
        // with glowing metallic cyan-white rim edge + minimalist reticle dial.
        final waveAmt = theme.waveHeightRatio.clamp(0.06, 0.72);
        final swing = theme.curveSwing.clamp(-0.45, 0.45);
        final rimAlpha = (0.85 * theme.rimGlowIntensity).clamp(0.0, 1.0);
        final curveFill = Path()
          ..moveTo(w * (0.48 + swing), 0)
          ..cubicTo(
            w * (0.04 + swing + waveAmt * 0.2),
            h * (0.16 + waveAmt * 0.2),
            w * (0.64 + swing),
            h * (0.46 + waveAmt * 0.2),
            w * (0.06 + swing * 0.5),
            h * 0.94,
          )
          ..lineTo(0, h)
          ..lineTo(w, h)
          ..lineTo(w, 0)
          ..close();
        canvas.drawPath(
          curveFill,
          Paint()
            ..shader = LinearGradient(
              colors: [
                Color(theme.canvasTop),
                Color(theme.accentBadge),
                accent,
                secondary,
              ],
              begin: Alignment.topRight,
              end: Alignment.bottomRight,
            ).createShader(Rect.fromLTWH(0, 0, w, h)),
        );
        final sCurveRim = Path()
          ..moveTo(w * (0.48 + swing), 0)
          ..cubicTo(
            w * (0.04 + swing + waveAmt * 0.2),
            h * (0.16 + waveAmt * 0.2),
            w * (0.64 + swing),
            h * (0.46 + waveAmt * 0.2),
            w * (0.06 + swing * 0.5),
            h * 0.94,
          );
        if (rimAlpha > 0.02) {
          canvas.drawPath(
            sCurveRim,
            Paint()
              ..color = accent.withValues(alpha: 0.45 * rimAlpha)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 6.5
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
          );
          canvas.drawPath(
            sCurveRim,
            Paint()
              ..color = Colors.white.withValues(alpha: rimAlpha)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.0,
          );
        }
        // Minimalist suspended circular reticle dial accent
        final dialC = Offset(w * 0.62, h * 0.26);
        canvas.drawLine(
          Offset(dialC.dx, h * 0.08),
          Offset(dialC.dx, dialC.dy - 14),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.42)
            ..strokeWidth = 1.2,
        );
        canvas.drawCircle(
          dialC,
          14,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.62)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      case PosterStyleKind.twinGlossPlates:
        // Image 3: Dual skewed overlapping gloss plates (lime/cyan & amber/red)
        // with diagonal specular glass sheen + inner metallic bevel glints.
        final lift = theme.waveHeightRatio.clamp(0.06, 0.72);
        final swing = theme.curveSwing.clamp(-0.45, 0.45);
        final topBack = Path()
          ..moveTo(0, 0)
          ..lineTo(w, 0)
          ..lineTo(w, h * (0.14 + lift * 0.35))
          ..quadraticBezierTo(
            w * (0.52 + swing),
            h * (0.04 + lift * 0.15),
            0,
            h * (0.22 + lift * 0.2),
          )
          ..close();
        canvas.drawPath(
          topBack,
          Paint()
            ..shader = LinearGradient(
              colors: [secondary, accent],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ).createShader(Rect.fromLTWH(0, 0, w, h * 0.32)),
        );
        final botBack = Path()
          ..moveTo(0, h * (0.80 - lift * 0.12))
          ..quadraticBezierTo(
            w * (0.48 + swing),
            h * (0.90 + lift * 0.08),
            w,
            h * (0.76 - lift * 0.10),
          )
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          botBack,
          Paint()
            ..shader = LinearGradient(
              colors: [Color(theme.accentBadge), secondary],
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
            ).createShader(Rect.fromLTWH(0, h * 0.70, w, h * 0.30)),
        );
        if (theme.glossSheenIntensity > 0.02) {
          canvas.drawPath(
            Path()
              ..moveTo(0, h * 0.14)
              ..lineTo(w * 0.68, 0)
              ..lineTo(w * 0.48, h * 0.32)
              ..lineTo(0, h * 0.32)
              ..close(),
            Paint()
              ..color = Colors.white.withValues(
                alpha: (0.26 * theme.glossSheenIntensity).clamp(0.0, 0.5),
              ),
          );
        }
      case PosterStyleKind.ecoHelixGrid:
        // Image 4: Crisp mint-white backdrop with 3D folded lime-emerald
        // sweeping corner ribbons + razor-sharp white specular fold rims.
        final sweep = theme.waveHeightRatio.clamp(0.08, 0.68);
        final swing = theme.curveSwing.clamp(-0.45, 0.45);
        final topRibbon = Path()
          ..moveTo(0, 0)
          ..lineTo(w * (0.58 + swing * 0.4), 0)
          ..quadraticBezierTo(
            w * (0.34 + swing * 0.3),
            h * (0.12 + sweep * 0.22),
            w * (0.64 + swing * 0.3),
            h * (0.20 + sweep * 0.18),
          )
          ..quadraticBezierTo(
            w * 0.22,
            h * (0.10 + sweep * 0.15),
            0,
            h * (0.30 + sweep * 0.25),
          )
          ..close();
        canvas.drawPath(
          topRibbon,
          Paint()
            ..shader = LinearGradient(
              colors: [accent, secondary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(Rect.fromLTWH(0, 0, w * 0.72, h * 0.36)),
        );
        final botRibbon = Path()
          ..moveTo(w, h)
          ..lineTo(w * (0.38 - swing * 0.3), h)
          ..quadraticBezierTo(
            w * 0.72,
            h * (0.86 - sweep * 0.15),
            w * (0.64 - swing * 0.25),
            h * (0.72 - sweep * 0.15),
          )
          ..quadraticBezierTo(
            w * 0.86,
            h * (0.82 - sweep * 0.10),
            w,
            h * (0.88 - sweep * 0.12),
          )
          ..close();
        canvas.drawPath(
          botRibbon,
          Paint()
            ..shader = LinearGradient(
              colors: [secondary, accent],
              begin: Alignment.bottomRight,
              end: Alignment.topLeft,
            ).createShader(Rect.fromLTWH(w * 0.3, h * 0.65, w * 0.7, h * 0.35)),
        );
        canvas.drawPath(
          topRibbon,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.82)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      case PosterStyleKind.matteSlateGlow:
        // Image 6: Layered dark anodized matte slate panels with multi-hue
        // directional back-edge neon underglow (Amber / Magenta / Cyan).
        final glow = theme.rimGlowIntensity.clamp(0.0, 1.5);
        final swing = theme.curveSwing.clamp(-0.45, 0.45);
        final p1 = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * (0.08 + swing * 0.2), h * 0.05, w * 0.44, h * 0.34),
          const Radius.circular(28),
        );
        final p2 = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * (0.50 + swing * 0.2), h * 0.56, w * 0.44, h * 0.36),
          const Radius.circular(28),
        );
        if (glow > 0.02) {
          canvas.drawRRect(
            p1.inflate(5),
            Paint()
              ..shader = LinearGradient(
                colors: [
                  Color(
                    theme.accentPrimary,
                  ).withValues(alpha: (0.7 * glow).clamp(0, 1)),
                  Color(
                    theme.accentBadge,
                  ).withValues(alpha: (0.65 * glow).clamp(0, 1)),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ).createShader(p1.outerRect)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
          );
          canvas.drawRRect(
            p2.inflate(5),
            Paint()
              ..shader = LinearGradient(
                colors: [
                  Color(
                    theme.accentPrimary,
                  ).withValues(alpha: (0.65 * glow).clamp(0, 1)),
                  Color(
                    theme.accentSecondary,
                  ).withValues(alpha: (0.72 * glow).clamp(0, 1)),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ).createShader(p2.outerRect)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
          );
        }
        canvas.drawRRect(p1, Paint()..color = Color(theme.cardSurfaceTop));
        canvas.drawRRect(p2, Paint()..color = Color(theme.cardSurfaceBottom));
        canvas.drawPath(
          Path()
            ..moveTo(0, h * 0.52)
            ..lineTo(w * 0.52, h * 0.68)
            ..lineTo(0, h * 0.80)
            ..close(),
          Paint()
            ..color = Color(
              theme.accentBadge,
            ).withValues(alpha: 0.26 * glow.clamp(0, 1)),
        );
      case PosterStyleKind.cosmicNeonGlass:
        // Image 3: deep midnight cosmic navy with glowing neon blue/cyan/magenta ribbons.
        if (theme.surfaceStyle == StudioSurfaceStyle.glass &&
            theme.name.toLowerCase().contains('frosted')) {
          // Layered translucent bokeh orbs so optical BackdropFilter cards
          // visibly refract glowing cyan, violet, and emerald light behind glass.
          for (final orb in [
            (Offset(w * 0.14, h * 0.12), w * 0.34, accent, 0.42),
            (Offset(w * 0.86, h * 0.22), w * 0.38, secondary, 0.44),
            (
              Offset(w * 0.22, h * 0.56),
              w * 0.32,
              Color(theme.accentBadge),
              0.30,
            ),
            (Offset(w * 0.84, h * 0.72), w * 0.42, accent, 0.34),
          ]) {
            canvas.drawCircle(
              orb.$1,
              orb.$2,
              Paint()
                ..shader = RadialGradient(
                  colors: [
                    orb.$3.withValues(alpha: orb.$4),
                    orb.$3.withValues(alpha: orb.$4 * 0.35),
                    const Color(0x00000000),
                  ],
                ).createShader(Rect.fromCircle(center: orb.$1, radius: orb.$2)),
            );
          }
        }
        final cTop = Path()
          ..moveTo(0, 0)
          ..lineTo(w, 0)
          ..lineTo(w, h * 0.25)
          ..cubicTo(w * 0.66, h * 0.10, w * 0.34, h * 0.30, 0, h * 0.14)
          ..close();
        canvas.drawPath(
          cTop,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0x990EA5E9), Color(0x886366F1), Color(0xAAEC4899)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(Rect.fromLTWH(0, 0, w, h * 0.30)),
        );
        final cGlowEdge = Path()
          ..moveTo(0, h * 0.14)
          ..cubicTo(w * 0.34, h * 0.30, w * 0.66, h * 0.10, w, h * 0.25);
        canvas.drawPath(
          cGlowEdge,
          Paint()
            ..color = const Color(0xFF38BDF8).withValues(alpha: 0.72)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
        // Bottom glowing magenta/blue wave + glass sphere orb.
        final cBot = Path()
          ..moveTo(0, h * 0.78)
          ..cubicTo(w * 0.36, h * 0.70, w * 0.68, h * 0.90, w, h * 0.72)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          cBot,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0x661E88FF), Color(0x887C3AED), Color(0x99EC4899)],
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
            ).createShader(Rect.fromLTWH(0, h * 0.70, w, h * 0.30)),
        );
        final orbCenter = Offset(w * 0.18, h * 0.90);
        canvas.drawCircle(
          orbCenter,
          w * 0.22,
          Paint()
            ..color = const Color(0xFF38BDF8).withValues(alpha: 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      case PosterStyleKind.pearlAuroraWave:
        // Image 4: soft pearl-white lavender with pastel silk ribbons + vivid footer wave.
        final pTop = Path()
          ..moveTo(0, 0)
          ..lineTo(w, 0)
          ..lineTo(w, h * 0.18)
          ..cubicTo(w * 0.68, h * 0.08, w * 0.32, h * 0.26, 0, h * 0.12)
          ..close();
        canvas.drawPath(
          pTop,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0x55C084FC), Color(0x4493C5FD), Color(0x44A5F3FC)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(Rect.fromLTWH(0, 0, w, h * 0.26)),
        );
        final pBot = Path()
          ..moveTo(0, h * 0.84)
          ..cubicTo(w * 0.32, h * 0.76, w * 0.64, h * 0.94, w, h * 0.80)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          pBot,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0x8838BDF8), Color(0x772563EB), Color(0x77C084FC)],
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
            ).createShader(Rect.fromLTWH(0, h * 0.76, w, h * 0.24)),
        );
        final pRim = Path()
          ..moveTo(0, h * 0.84)
          ..cubicTo(w * 0.32, h * 0.76, w * 0.64, h * 0.94, w, h * 0.80);
        canvas.drawPath(
          pRim,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      case PosterStyleKind.smoothieArchTrio:
        // Three crisp vertical color-block columns edge-to-edge (live-editable!).
        final sc = theme.stripeColors;
        final c1 = Color(sc != null && sc.isNotEmpty ? sc[0] : 0xFFF9A800);
        final c2 = Color(sc != null && sc.length > 1 ? sc[1] : 0xFF7E9A38);
        final c3 = Color(sc != null && sc.length > 2 ? sc[2] : 0xFFF05270);
        final colW = w / 3.0;
        canvas.drawRect(
          Rect.fromLTWH(0, 0, colW + 0.5, h),
          Paint()..color = c1,
        );
        canvas.drawRect(
          Rect.fromLTWH(colW, 0, colW + 0.5, h),
          Paint()..color = c2,
        );
        canvas.drawRect(
          Rect.fromLTWH(colW * 2, 0, colW + 0.5, h),
          Paint()..color = c3,
        );
        final divPaint = Paint()
          ..color = Colors.white.withValues(alpha: 0.16)
          ..strokeWidth = 1.0;
        canvas.drawLine(Offset(colW, 0), Offset(colW, h), divPaint);
        canvas.drawLine(Offset(colW * 2, 0), Offset(colW * 2, h), divPaint);
      case PosterStyleKind.icePopTriStripe:
        // Three bold vertical stripes edge-to-edge + sunny yellow bottom wave (live-editable!).
        final ic = theme.stripeColors;
        final i1 = Color(ic != null && ic.isNotEmpty ? ic[0] : 0xFF9D62A6);
        final i2 = Color(ic != null && ic.length > 1 ? ic[1] : 0xFF07A6AF);
        final i3 = Color(ic != null && ic.length > 2 ? ic[2] : 0xFFE6769E);
        final wColor = Color(theme.bottomWaveColor ?? 0xFFFACC15);
        final wHi = Color.lerp(wColor, Colors.white, 0.25)!;
        final wh = theme.waveHeightRatio.clamp(0.06, 0.45);
        final yBase = h * (1.0 - wh);
        final stripeW = w / 3.0;
        canvas.drawRect(
          Rect.fromLTWH(0, 0, stripeW + 0.5, h),
          Paint()..color = i1,
        );
        canvas.drawRect(
          Rect.fromLTWH(stripeW, 0, stripeW + 0.5, h),
          Paint()..color = i2,
        );
        canvas.drawRect(
          Rect.fromLTWH(stripeW * 2, 0, stripeW + 0.5, h),
          Paint()..color = i3,
        );
        final yellowWave = Path()
          ..moveTo(0, yBase)
          ..cubicTo(
            w * 0.28,
            yBase - h * 0.06,
            w * 0.66,
            yBase + h * 0.06,
            w,
            yBase - h * 0.03,
          )
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          yellowWave,
          Paint()
            ..shader = LinearGradient(
              colors: [wHi, wColor],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ).createShader(Rect.fromLTWH(0, yBase - h * 0.06, w, h)),
        );
      case PosterStyleKind.acaiSplit:
        // Deep plum S-curve right sweep + subtle champagne gold ring glow.
        final curve = Path()
          ..moveTo(w * 0.60, 0)
          ..cubicTo(w * 0.34, h * 0.24, w * 0.86, h * 0.56, w * 0.42, h)
          ..lineTo(w, h)
          ..lineTo(w, 0)
          ..close();
        canvas.drawPath(
          curve,
          Paint()
            ..shader = LinearGradient(
              colors: [
                Color(theme.cardSurfaceBottom).withValues(alpha: 0.22),
                accent.withValues(alpha: 0.14),
              ],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ).createShader(Rect.fromLTWH(0, 0, w, h)),
        );
        canvas.drawCircle(
          Offset(w * 0.12, h * 0.18),
          w * 0.34,
          Paint()..color = secondary.withValues(alpha: 0.10),
        );
      case PosterStyleKind.berryWave:
        // Diagonal lavender-plum liquid wave + fresh mint aura orbs.
        final wave = Path()
          ..moveTo(0, h * 0.14)
          ..quadraticBezierTo(w * 0.54, h * 0.04, w, h * 0.26)
          ..lineTo(w, h * 0.72)
          ..quadraticBezierTo(w * 0.42, h * 0.86, 0, h * 0.64)
          ..close();
        canvas.drawPath(
          wave,
          Paint()
            ..shader = LinearGradient(
              colors: [
                accent.withValues(alpha: 0.24),
                secondary.withValues(alpha: 0.10),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(Rect.fromLTWH(0, 0, w, h)),
        );
        canvas.drawCircle(
          Offset(w * 0.86, h * 0.14),
          w * 0.24,
          Paint()..color = const Color(0xFF4ADE80).withValues(alpha: 0.14),
        );
      case PosterStyleKind.rubyArch:
        // Deep ruby velvet backdrop with luminous cream arch spotlight.
        final archRect = RRect.fromRectAndCorners(
          Rect.fromLTWH(w * 0.08, h * 0.06, w * 0.84, h * 0.88),
          topLeft: Radius.circular(w * 0.42),
          topRight: Radius.circular(w * 0.42),
          bottomLeft: const Radius.circular(28),
          bottomRight: const Radius.circular(28),
        );
        canvas.drawRRect(
          archRect,
          Paint()..color = Colors.white.withValues(alpha: 0.10),
        );
      case PosterStyleKind.creamTeal:
        // Sunlit parlor cream top + aqua-teal sweeping bottom wave + coral halo.
        final bottomWave = Path()
          ..moveTo(0, h * 0.56)
          ..cubicTo(w * 0.35, h * 0.48, w * 0.68, h * 0.66, w, h * 0.52)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          bottomWave,
          Paint()..color = accent.withValues(alpha: 0.16),
        );
        canvas.drawCircle(
          Offset(w * 0.85, h * 0.16),
          w * 0.28,
          Paint()..color = secondary.withValues(alpha: 0.12),
        );
      case PosterStyleKind.blinkitEmerald:
        // Deep obsidian-emerald top spotlight + subtle silver-frost bento aura.
        final heroRect = Rect.fromLTWH(0, 0, w, h * 0.28);
        canvas.drawRect(
          heroRect,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF071B10), Color(0xFF0D381F), Color(0x00124728)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ).createShader(heroRect),
        );
        canvas.drawCircle(
          Offset(w * 0.50, h * 0.14),
          w * 0.42,
          Paint()..color = secondary.withValues(alpha: 0.14),
        );
      case PosterStyleKind.pastelClay:
      case PosterStyleKind.neumorph:
      case PosterStyleKind.royalPurple:
      case PosterStyleKind.emeraldPearl:
        // Ambient frosted mint, aqua & emerald depth orbs + subtle scalloped
        // cloud band rhythm so BackdropFilter glass layers visibly refract depth.
        canvas.drawCircle(
          Offset(w * 0.82, h * 0.12),
          w * 0.42,
          Paint()..color = accent.withValues(alpha: 0.16),
        );
        canvas.drawCircle(
          Offset(w * 0.18, h * 0.44),
          w * 0.34,
          Paint()..color = secondary.withValues(alpha: 0.15),
        );
        final pearlScallop = Path()..moveTo(0, h * 0.355);
        const pearlBumps = 10;
        final pearlSeg = w / pearlBumps;
        for (var i = 0; i < pearlBumps; i++) {
          final x0 = i * pearlSeg;
          pearlScallop.quadraticBezierTo(
            x0 + pearlSeg * 0.5,
            h * 0.325,
            x0 + pearlSeg,
            h * 0.355,
          );
        }
        pearlScallop
          ..lineTo(w, h * 0.54)
          ..quadraticBezierTo(w * 0.5, h * 0.57, 0, h * 0.54)
          ..close();
        canvas.drawPath(
          pearlScallop,
          Paint()..color = Colors.white.withValues(alpha: 0.34),
        );
        canvas.drawCircle(
          Offset(w * 0.84, h * 0.68),
          w * 0.36,
          Paint()..color = accent.withValues(alpha: 0.13),
        );
        canvas.drawCircle(
          Offset(w * 0.16, h * 0.86),
          w * 0.34,
          Paint()..color = secondary.withValues(alpha: 0.14),
        );
      case PosterStyleKind.happiLoop:
        // Royal indigo top field with playful scalloped cloud band in the
        // middle & clean contrast footer rhythm.
        final midBand = Path()..moveTo(0, h * 0.34);
        const bumps = 9;
        final seg = w / bumps;
        for (var i = 0; i < bumps; i++) {
          final x0 = i * seg;
          midBand.quadraticBezierTo(
            x0 + seg * 0.5,
            h * 0.295,
            x0 + seg,
            h * 0.34,
          );
        }
        midBand
          ..lineTo(w, h * 0.72)
          ..quadraticBezierTo(w * 0.5, h * 0.76, 0, h * 0.72)
          ..close();
        canvas.drawPath(
          midBand,
          Paint()..color = const Color(0xFFF5F4F0).withValues(alpha: 0.22),
        );
        canvas.drawCircle(
          Offset(w * 0.86, h * 0.14),
          w * 0.26,
          Paint()..color = secondary.withValues(alpha: 0.14),
        );
      case PosterStyleKind.purelyClean:
        if (theme.name == 'Aura Pearl Glass') {
          // Executive frosted pearl spotlight — ultra clean with zero busy blobs.
          canvas.drawCircle(
            Offset(w * 0.50, h * 0.12),
            w * 0.62,
            Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.32),
          );
          canvas.drawCircle(
            Offset(w * 0.85, h * 0.24),
            w * 0.36,
            Paint()..color = const Color(0xFFA78BFA).withValues(alpha: 0.10),
          );
          canvas.drawCircle(
            Offset(w * 0.16, h * 0.62),
            w * 0.38,
            Paint()..color = const Color(0xFF93C5FD).withValues(alpha: 0.10),
          );
        } else {
          // Controlled royal-violet atmospheric depth (Purely Yogurt legacy theme).
          canvas.drawCircle(
            Offset(w * 0.85, h * 0.12),
            w * 0.34,
            Paint()..color = const Color(0xFF853BEF).withValues(alpha: 0.08),
          );
          canvas.drawCircle(
            Offset(w * 0.15, h * 0.42),
            w * 0.30,
            Paint()..color = const Color(0xFF7028D9).withValues(alpha: 0.07),
          );
        }
      case PosterStyleKind.liquidGlassKit:
        // Ref Image 1: Diagonal architectural metallic grid + cyan caustic refraction beam.
        final gridPaint = Paint()
          ..color = Colors.white.withValues(alpha: 0.24)
          ..strokeWidth = 1.0;
        for (var i = -h; i < w + h; i += 44) {
          canvas.drawLine(Offset(i, 0), Offset(i + h * 0.55, h), gridPaint);
          canvas.drawLine(Offset(i, h), Offset(i + h * 0.55, 0), gridPaint);
        }
        canvas.drawCircle(
          Offset(w * 0.65, h * 0.38),
          w * 0.42,
          Paint()
            ..shader =
                RadialGradient(
                  colors: [
                    const Color(0xFF67E8F9).withValues(alpha: 0.32),
                    const Color(0xFFA78BFA).withValues(alpha: 0.14),
                    Colors.transparent,
                  ],
                ).createShader(
                  Rect.fromCircle(
                    center: Offset(w * 0.65, h * 0.38),
                    radius: w * 0.42,
                  ),
                ),
        );
      case PosterStyleKind.frostedMosaicLime:
      case PosterStyleKind.frostedMosaicCyan:
        // Refs Images 2 & 4: Radiant emerald-lime or cyan-mint glow behind 5x5 beveled glass tiles.
        final isLime = theme.styleKind == PosterStyleKind.frostedMosaicLime;
        final meshCenter = Offset(w * 0.50, h * 0.52);
        final meshRadius = w * 0.62;
        canvas.drawCircle(
          meshCenter,
          meshRadius,
          Paint()
            ..shader =
                RadialGradient(
                  colors: isLime
                      ? [
                          const Color(0xFFD4F128).withValues(alpha: 0.42),
                          const Color(0xFF22C55E).withValues(alpha: 0.28),
                          Colors.transparent,
                        ]
                      : [
                          const Color(0xFF2DD99A).withValues(alpha: 0.36),
                          const Color(0xFF18C6E8).withValues(alpha: 0.28),
                          Colors.transparent,
                        ],
                ).createShader(
                  Rect.fromCircle(center: meshCenter, radius: meshRadius),
                ),
        );
        const cols = 5;
        final cellW = w / cols;
        final tileStroke = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = Colors.white.withValues(alpha: 0.48);
        final tileFill = Paint()..color = Colors.white.withValues(alpha: 0.12);
        for (var r = 0; r * cellW < h; r++) {
          for (var c = 0; c < cols; c++) {
            final rr = RRect.fromRectAndRadius(
              Rect.fromLTWH(c * cellW + 2, r * cellW + 2, cellW - 4, cellW - 4),
              const Radius.circular(12),
            );
            canvas.drawRRect(rr, tileFill);
            canvas.drawRRect(rr, tileStroke);
          }
        }
      case PosterStyleKind.leafVectorBanner:
        // Ref Image 3: Translucent diagonal sheen band + twin corner starburst blooms.
        final diag = Path()
          ..moveTo(0, h * 0.34)
          ..quadraticBezierTo(w * 0.48, h * 0.22, w, h * 0.40)
          ..lineTo(w, 0)
          ..lineTo(0, 0)
          ..close();
        canvas.drawPath(
          diag,
          Paint()..color = Colors.white.withValues(alpha: 0.14),
        );
        canvas.drawCircle(
          Offset(w * 0.18, h * 0.20),
          w * 0.30,
          Paint()..color = secondary.withValues(alpha: 0.18),
        );
      case PosterStyleKind.recenterSoftDeck:
        // Ref Image 5: Mint wellness square graph grid + soft pastel aura orbs.
        final gPaint = Paint()
          ..color = accent.withValues(alpha: 0.08)
          ..strokeWidth = 0.8;
        for (var x = 0.0; x < w; x += 28) {
          canvas.drawLine(Offset(x, 0), Offset(x, h), gPaint);
        }
        for (var y = 0.0; y < h; y += 28) {
          canvas.drawLine(Offset(0, y), Offset(w, y), gPaint);
        }
        canvas.drawCircle(
          Offset(w * 0.78, h * 0.24),
          w * 0.34,
          Paint()..color = secondary.withValues(alpha: 0.14),
        );
      case PosterStyleKind.waterDropGlass:
        // Ref Image 6: Organic liquid water splash arcs & refracting crystal dewdrops.
        final leftSplash = Path()
          ..moveTo(0, h * 0.28)
          ..cubicTo(w * 0.22, h * 0.20, w * 0.18, h * 0.48, 0, h * 0.56)
          ..close();
        final rightSplash = Path()
          ..moveTo(w, h * 0.34)
          ..cubicTo(w * 0.78, h * 0.40, w * 0.82, h * 0.66, w, h * 0.72)
          ..close();
        final splashPaint = Paint()
          ..shader = LinearGradient(
            colors: [
              const Color(0xFF00D2FF).withValues(alpha: 0.34),
              const Color(0xFF0061FF).withValues(alpha: 0.22),
            ],
          ).createShader(Offset.zero & size);
        canvas.drawPath(leftSplash, splashPaint);
        canvas.drawPath(rightSplash, splashPaint);
        for (final drop in [
          (w * 0.14, h * 0.18, 12.0),
          (w * 0.86, h * 0.22, 10.0),
          (w * 0.12, h * 0.68, 15.0),
          (w * 0.88, h * 0.78, 13.0),
        ]) {
          final c = Offset(drop.$1, drop.$2);
          canvas.drawCircle(
            c,
            drop.$3,
            Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.28),
          );
          canvas.drawCircle(
            c,
            drop.$3,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.1
              ..color = Colors.white.withValues(alpha: 0.75),
          );
        }
      case PosterStyleKind.velvetToneMirror:
        // Refs Images 7 & 9: Clean radiant satin waves + bottom mirror horizon reflection.
        final wavePath = Path()
          ..moveTo(0, h * 0.16)
          ..quadraticBezierTo(w * 0.45, h * 0.04, w, h * 0.22)
          ..lineTo(w, 0)
          ..lineTo(0, 0)
          ..close();
        canvas.drawPath(
          wavePath,
          Paint()..color = accent.withValues(alpha: 0.14),
        );
        final mirrorRect = Rect.fromLTWH(0, h * 0.76, w, h * 0.24);
        canvas.drawRect(
          mirrorRect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withValues(alpha: 0.36),
                accent.withValues(alpha: 0.18),
              ],
            ).createShader(mirrorRect),
        );
      case PosterStyleKind.flutedPrismCurtain:
        final sheen = theme.glossSheenIntensity.clamp(0.15, 1.0);
        _drawFlutedPrismCurtain(
          canvas,
          size,
          accent: accent,
          secondary: secondary,
          stepWidth: 22.0,
          peakAlpha: 0.42 * sheen + 0.10,
          bodyAlpha: 0.16,
          isBackdrop: true,
        );
      case PosterStyleKind.hexNeonMatrix:
        _drawHexNeonMatrix(
          canvas,
          size,
          accent: accent,
          secondary: secondary,
          tileFillColor: Color(theme.cardSurfaceTop),
          radius: (w / 10.5).clamp(24.0, 42.0),
          glow: theme.rimGlowIntensity.clamp(0.20, 1.5),
          isDark: theme.isDarkPassCard,
          isBackdrop: true,
        );
      case PosterStyleKind.waterDropletLayers:
        _drawWaterDropletLayers(
          canvas,
          size,
          accent: accent,
          secondary: secondary,
          isBackdrop: true,
        );
      case PosterStyleKind.crystalLiquidMercury:
        _drawCrystalLiquidMercuryFrame(
          canvas,
          size,
          accent: accent,
          secondary: secondary,
          thickness: (w * 0.068).clamp(16.0, 34.0),
          isBackdrop: true,
        );
      case PosterStyleKind.pastelFrostBento:
        _drawPastelFrostBento(
          canvas,
          size,
          accent: accent,
          secondary: secondary,
          isBackdrop: true,
        );
      case PosterStyleKind.diagonalCampaignSplit:
        _drawDiagonalCampaignSplit(
          canvas,
          size,
          topColor: Color(theme.canvasTop),
          bottomColor: accent,
          secondary: secondary,
          swing: theme.curveSwing,
          edgeStrokeWidth: 2.2,
        );
      case PosterStyleKind.obsidianSparkStrips:
        _drawObsidianSparkStrips(
          canvas,
          size,
          accent: accent,
          secondary: secondary,
          glow: theme.rimGlowIntensity.clamp(0.20, 1.5),
          isBackdrop: true,
        );
      case PosterStyleKind.radialSpotlightCard:
        _drawRadialSpotlight(
          canvas,
          size,
          focal: Offset(w * 0.50, h * 0.28),
          accent: accent,
          secondary: secondary,
          glow: theme.rimGlowIntensity.clamp(0.25, 1.5),
          ringCount: 6,
          isBackdrop: true,
        );
    }

    final effectiveGridAlpha = theme.styleKind == PosterStyleKind.ecoHelixGrid
        ? theme.gridOpacity.clamp(0.16, 0.65)
        : theme.gridOpacity.clamp(0.0, 0.65);
    if (effectiveGridAlpha > 0.01) {
      // Image 4 coordinate hairline dot-grid overlay (live toggleable on any theme!).
      const step = 36.0;
      final gridClr = (theme.isDarkPassCard ? Colors.white : accent).withValues(
        alpha: effectiveGridAlpha * 0.45,
      );
      final dotClr = (theme.isDarkPassCard ? Colors.white : secondary)
          .withValues(alpha: effectiveGridAlpha * 0.9);
      final linePaint = Paint()
        ..color = gridClr
        ..strokeWidth = 0.7;
      final dotPaint = Paint()..color = dotClr;
      for (double x = step; x < w; x += step) {
        canvas.drawLine(Offset(x, h * 0.14), Offset(x, h * 0.88), linePaint);
      }
      for (double y = h * 0.18; y < h * 0.88; y += step) {
        canvas.drawLine(Offset(w * 0.06, y), Offset(w * 0.94, y), linePaint);
      }
      for (double x = step; x < w; x += step) {
        for (double y = h * 0.18; y < h * 0.88; y += step) {
          canvas.drawCircle(Offset(x, y), 1.4, dotPaint);
        }
      }
    }

    if (showCloudScallop && theme.styleKind != PosterStyleKind.happiLoop) {
      final cloud = Path()..moveTo(0, h * 0.36);
      const bumps = 9;
      final seg = w / bumps;
      for (var i = 0; i < bumps; i++) {
        final x0 = i * seg;
        cloud.quadraticBezierTo(x0 + seg * 0.5, h * 0.315, x0 + seg, h * 0.36);
      }
      cloud
        ..lineTo(w, h * 0.54)
        ..quadraticBezierTo(w * 0.5, h * 0.58, 0, h * 0.54)
        ..close();
      canvas.drawPath(
        cloud,
        Paint()..color = Colors.white.withValues(alpha: 0.36),
      );
    }
  }

  @override
  bool shouldRepaint(covariant PosterBackdropPainter oldDelegate) =>
      oldDelegate.theme.name != theme.name ||
      oldDelegate.theme.styleKind != theme.styleKind ||
      oldDelegate.theme.canvasTop != theme.canvasTop ||
      oldDelegate.theme.canvasBottom != theme.canvasBottom ||
      oldDelegate.theme.accentPrimary != theme.accentPrimary ||
      oldDelegate.theme.accentSecondary != theme.accentSecondary ||
      oldDelegate.theme.accentBadge != theme.accentBadge ||
      oldDelegate.theme.bottomWaveColor != theme.bottomWaveColor ||
      oldDelegate.theme.waveHeightRatio != theme.waveHeightRatio ||
      oldDelegate.theme.curveSwing != theme.curveSwing ||
      oldDelegate.theme.rimGlowIntensity != theme.rimGlowIntensity ||
      oldDelegate.theme.gridOpacity != theme.gridOpacity ||
      oldDelegate.theme.glossSheenIntensity != theme.glossSheenIntensity ||
      oldDelegate.theme.stripeColors != theme.stripeColors ||
      oldDelegate.showCloudScallop != showCloudScallop;
}

/// Paints the interior S-curve, arch, or dual-tone split inside the Member
/// Pass Frame (`GoldMemberPassFrame`).
class PosterPassCardPainter extends CustomPainter {
  const PosterPassCardPainter({required this.theme});

  final StudioDesignTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;
    final primary = Color(theme.accentPrimary);
    final secondary = Color(theme.accentSecondary);

    switch (theme.styleKind) {
      case PosterStyleKind.neonLeatherRibbon:
        // Dark translucent slate glass with luminous right-side emerald-lime
        // neon energy wave + subtle top specular glass edge.
        final glowWave = Path()
          ..moveTo(w * 0.52, 0)
          ..lineTo(w, 0)
          ..lineTo(w, h)
          ..lineTo(w * 0.34, h)
          ..cubicTo(w * 0.68, h * 0.78, w * 0.78, h * 0.26, w * 0.52, 0)
          ..close();
        canvas.drawPath(
          glowWave,
          Paint()
            ..shader = const LinearGradient(
              colors: [
                Color(0x0016E14A),
                Color(0x5522E54C),
                Color(0x8839FF4A),
                Color(0x2810B981),
              ],
              stops: [0.0, 0.45, 0.78, 1.0],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(Rect.fromLTWH(w * 0.30, 0, w * 0.70, h)),
        );
        final topSheen = Rect.fromLTWH(0, 0, w, h * 0.34);
        canvas.drawRect(
          topSheen,
          Paint()
            ..shader = LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0.14),
                Colors.white.withValues(alpha: 0.0),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ).createShader(topSheen),
        );
      case PosterStyleKind.neumorphIce:
        // Subtle porcelain specular top sheen + luminous blue→violet bottom rim.
        final topGloss = Rect.fromLTWH(0, 0, w, h * 0.42);
        canvas.drawRect(
          topGloss,
          Paint()
            ..shader = LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0.72),
                Colors.white.withValues(alpha: 0.0),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ).createShader(topGloss),
        );
        canvas.drawRect(
          Rect.fromLTWH(0, h - 2.6, w, 2.6),
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF1E88FF), Color(0xFF5E46E8)],
            ).createShader(Rect.fromLTWH(0, h - 2.6, w, 2.6)),
        );
      case PosterStyleKind.cosmicNeonGlass:
      case PosterStyleKind.cyberRimCurve:
        canvas.drawRect(
          Rect.fromLTWH(0, h - 2.6, w, 2.6),
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF22D3EE), Color(0xFF6366F1), Color(0xFFEC4899)],
            ).createShader(Rect.fromLTWH(0, h - 2.6, w, 2.6)),
        );
      case PosterStyleKind.twinGlossPlates:
      case PosterStyleKind.ecoHelixGrid:
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w * 0.55, h),
          Paint()
            ..shader = LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0.55),
                Colors.white.withValues(alpha: 0.0),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(Rect.fromLTWH(0, 0, w * 0.55, h)),
        );
      case PosterStyleKind.matteSlateGlow:
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w, 2.0),
          Paint()
            ..shader = LinearGradient(
              colors: [primary, secondary],
            ).createShader(Rect.fromLTWH(0, 0, w, 2.0)),
        );
      case PosterStyleKind.pearlAuroraWave:
        final pCardWave = Path()
          ..moveTo(0, h * 0.80)
          ..quadraticBezierTo(w * 0.45, h * 0.68, w, h * 0.84)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          pCardWave,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0x28C026D3), Color(0x2438BDF8)],
            ).createShader(Rect.fromLTWH(0, h * 0.68, w, h * 0.32)),
        );
      case PosterStyleKind.smoothieArchTrio:
        // Crisp white arch-top window outline inside pass card.
        final insetArch = RRect.fromRectAndCorners(
          Rect.fromLTWH(w * 0.025, 3, w * 0.95, h - 6),
          topLeft: const Radius.circular(26),
          topRight: const Radius.circular(26),
          bottomLeft: const Radius.circular(14),
          bottomRight: const Radius.circular(14),
        );
        canvas.drawRRect(
          insetArch,
          Paint()
            ..color = const Color(0xFF0D9488).withValues(alpha: 0.42)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      case PosterStyleKind.icePopTriStripe:
        // Clean curved sunny-yellow bottom accent wave inside pass card.
        final wave = Path()
          ..moveTo(0, h * 0.84)
          ..quadraticBezierTo(w * 0.50, h * 0.72, w, h * 0.86)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          wave,
          Paint()..color = const Color(0xFFFACC15).withValues(alpha: 0.24),
        );
      case PosterStyleKind.acaiSplit:
        // Açaí poster S-curve: creamy almond field on the left, deep berry
        // plum sweep hugging the right edge behind Spark Pass.
        final rightCurve = Path()
          ..moveTo(w * 0.72, 0)
          ..cubicTo(w * 0.58, h * 0.36, w * 0.88, h * 0.68, w * 0.66, h)
          ..lineTo(w, h)
          ..lineTo(w, 0)
          ..close();
        canvas.drawPath(
          rightCurve,
          Paint()..color = primary.withValues(alpha: 0.10),
        );
        final rimCurve = Path()
          ..moveTo(w * 0.72, 0)
          ..cubicTo(w * 0.58, h * 0.36, w * 0.88, h * 0.68, w * 0.66, h);
        canvas.drawPath(
          rimCurve,
          Paint()
            ..color = secondary.withValues(alpha: 0.22)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      case PosterStyleKind.berryWave:
        final cornerBlob = Path()
          ..moveTo(0, h * 0.72)
          ..quadraticBezierTo(w * 0.34, h * 0.54, w * 0.62, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          cornerBlob,
          Paint()..color = primary.withValues(alpha: 0.11),
        );
      case PosterStyleKind.rubyArch:
        final insetArch = RRect.fromRectAndCorners(
          Rect.fromLTWH(w * 0.04, 4, w * 0.92, h - 8),
          topLeft: const Radius.circular(28),
          topRight: const Radius.circular(28),
          bottomLeft: const Radius.circular(14),
          bottomRight: const Radius.circular(14),
        );
        canvas.drawRRect(
          insetArch,
          Paint()
            ..color = primary.withValues(alpha: 0.06)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      case PosterStyleKind.creamTeal:
        final tealCorner = Path()
          ..moveTo(w * 0.64, 0)
          ..quadraticBezierTo(w * 0.78, h * 0.38, w, h * 0.42)
          ..lineTo(w, 0)
          ..close();
        canvas.drawPath(
          tealCorner,
          Paint()..color = primary.withValues(alpha: 0.12),
        );
      case PosterStyleKind.blinkitEmerald:
        // Deep obsidian-emerald top spotlight + subtle silver-frost bento aura.
        final heroRect = Rect.fromLTWH(0, 0, w, h * 0.28);
        canvas.drawRect(
          heroRect,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF071B10), Color(0xFF0D381F), Color(0x00124728)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ).createShader(heroRect),
        );
        canvas.drawCircle(
          Offset(w * 0.50, h * 0.14),
          w * 0.42,
          Paint()..color = secondary.withValues(alpha: 0.14),
        );
      case PosterStyleKind.happiLoop:
        // Scalloped corner cloud stickers + lime highlight arc.
        canvas.drawCircle(
          Offset(w * 0.90, h * 0.18),
          h * 0.24,
          Paint()..color = secondary.withValues(alpha: 0.16),
        );
        canvas.drawCircle(
          Offset(w * 0.10, h * 0.85),
          h * 0.20,
          Paint()..color = primary.withValues(alpha: 0.12),
        );
      case PosterStyleKind.purelyClean:
        // Purely Yogurt hourglass flavor-rim swooshes + creamy splash wave.
        final leftRibbon = Path()
          ..moveTo(0, 0)
          ..lineTo(w * 0.11, 0)
          ..quadraticBezierTo(w * 0.03, h * 0.45, w * 0.14, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          leftRibbon,
          Paint()..color = const Color(0xFF65A30D).withValues(alpha: 0.13),
        );
        final rightRibbon = Path()
          ..moveTo(w, 0)
          ..lineTo(w * 0.88, 0)
          ..quadraticBezierTo(w * 0.96, h * 0.48, w * 0.84, h)
          ..lineTo(w, h)
          ..close();
        canvas.drawPath(
          rightRibbon,
          Paint()..color = const Color(0xFFE11D38).withValues(alpha: 0.10),
        );
        final splashWave = Path()
          ..moveTo(0, h * 0.78)
          ..quadraticBezierTo(w * 0.32, h * 0.62, w * 0.68, h * 0.82)
          ..quadraticBezierTo(w * 0.86, h * 0.90, w, h * 0.72)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          splashWave,
          Paint()..color = Colors.white.withValues(alpha: 0.65),
        );
      case PosterStyleKind.emeraldPearl:
        // Purely Yogurt liquid-pearl splash sweep + HappiLoop corner aura.
        final splashWave = Path()
          ..moveTo(0, h * 0.78)
          ..quadraticBezierTo(w * 0.32, h * 0.64, w * 0.66, h * 0.82)
          ..quadraticBezierTo(w * 0.86, h * 0.90, w, h * 0.72)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          splashWave,
          Paint()..color = primary.withValues(alpha: 0.08),
        );
        canvas.drawCircle(
          Offset(w * 0.92, h * 0.24),
          h * 0.22,
          Paint()..color = secondary.withValues(alpha: 0.11),
        );
      case PosterStyleKind.pastelClay:
      case PosterStyleKind.neumorph:
      case PosterStyleKind.royalPurple:
      case PosterStyleKind.recenterSoftDeck:
        break;
      case PosterStyleKind.liquidGlassKit:
      case PosterStyleKind.frostedMosaicLime:
      case PosterStyleKind.frostedMosaicCyan:
        // Crisp diagonal glass reflection band across pass card.
        final band = Path()
          ..moveTo(0, 0)
          ..lineTo(w * 0.58, 0)
          ..lineTo(w * 0.32, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          band,
          Paint()..color = Colors.white.withValues(alpha: 0.16),
        );
      case PosterStyleKind.leafVectorBanner:
      case PosterStyleKind.waterDropGlass:
      case PosterStyleKind.velvetToneMirror:
        // Half-card curved gloss sheen (Ref Image 3 & Refs 7/9).
        final gloss = Path()
          ..moveTo(0, 0)
          ..lineTo(w, 0)
          ..lineTo(w, h * 0.50)
          ..quadraticBezierTo(w * 0.5, h * 0.40, 0, h * 0.54)
          ..close();
        canvas.drawPath(
          gloss,
          Paint()..color = Colors.white.withValues(alpha: 0.16),
        );
      case PosterStyleKind.flutedPrismCurtain:
        final sheen = theme.glossSheenIntensity.clamp(0.15, 1.0);
        _drawFlutedPrismCurtain(
          canvas,
          size,
          accent: primary,
          secondary: secondary,
          stepWidth: 16.0,
          peakAlpha: 0.24 * sheen + 0.08,
          bodyAlpha: 0.10,
          isBackdrop: false,
        );
      case PosterStyleKind.hexNeonMatrix:
        _drawHexNeonMatrix(
          canvas,
          size,
          accent: primary,
          secondary: secondary,
          tileFillColor: Color(theme.cardSurfaceTop),
          radius: 16.0,
          glow: theme.rimGlowIntensity.clamp(0.20, 1.5),
          isDark: theme.isDarkPassCard,
          isBackdrop: false,
        );
      case PosterStyleKind.waterDropletLayers:
        _drawWaterDropletLayers(
          canvas,
          size,
          accent: primary,
          secondary: secondary,
          isBackdrop: false,
        );
      case PosterStyleKind.crystalLiquidMercury:
        _drawCrystalLiquidMercuryFrame(
          canvas,
          size,
          accent: primary,
          secondary: secondary,
          thickness: (h * 0.085).clamp(7.0, 16.0),
          isBackdrop: false,
        );
      case PosterStyleKind.pastelFrostBento:
        _drawPastelFrostBento(
          canvas,
          size,
          accent: primary,
          secondary: secondary,
          isBackdrop: false,
        );
      case PosterStyleKind.diagonalCampaignSplit:
        _drawDiagonalCampaignSplit(
          canvas,
          size,
          topColor: Color(theme.canvasTop),
          bottomColor: primary.withValues(alpha: 0.90),
          secondary: secondary,
          swing: theme.curveSwing,
          edgeStrokeWidth: 1.6,
        );
      case PosterStyleKind.obsidianSparkStrips:
        _drawObsidianSparkStrips(
          canvas,
          size,
          accent: primary,
          secondary: secondary,
          glow: theme.rimGlowIntensity.clamp(0.20, 1.5),
          isBackdrop: false,
        );
      case PosterStyleKind.radialSpotlightCard:
        _drawRadialSpotlight(
          canvas,
          size,
          focal: Offset(w * 0.78, h * 0.28),
          accent: primary,
          secondary: secondary,
          glow: theme.rimGlowIntensity.clamp(0.25, 1.5),
          ringCount: 4,
          isBackdrop: false,
        );
    }
  }

  @override
  bool shouldRepaint(covariant PosterPassCardPainter oldDelegate) =>
      oldDelegate.theme.name != theme.name ||
      oldDelegate.theme.styleKind != theme.styleKind ||
      oldDelegate.theme.canvasTop != theme.canvasTop ||
      oldDelegate.theme.accentPrimary != theme.accentPrimary ||
      oldDelegate.theme.accentSecondary != theme.accentSecondary ||
      oldDelegate.theme.rimGlowIntensity != theme.rimGlowIntensity ||
      oldDelegate.theme.glossSheenIntensity != theme.glossSheenIntensity ||
      oldDelegate.theme.curveSwing != theme.curveSwing;
}

/// Paints each KPI card's Poster Arch cutout + 3D elliptical pedestal stage
/// beneath the 3D product cutouts (Whey, Creatine, SBI Card, Fat Loss).
class PosterKpiArchPainter extends CustomPainter {
  const PosterKpiArchPainter({
    required this.theme,
    required this.tileTint,
    this.accentColor,
  });

  final StudioDesignTheme theme;
  final Color tileTint;
  final Color? accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Clean minimal KPI backing: subtle top specular glaze + 3D floor pedestal
    // shadow under product cutouts (all busy hourglass/splash vectors removed).
    if (theme.styleKind == PosterStyleKind.neonLeatherRibbon) {
      // Glossy tinted dark-glass tile backdrop: Attendance paints a vivid
      // rose-magenta silk ribbon wave; Workout/Payment/Body paint deep
      // emerald / royal-blue translucent depth matching the 2026-12-25 spec.
      final rawClr = accentColor ?? Color(theme.pedestalColor);
      final isRoseTile = rawClr.r > 0.7 && rawClr.b > 0.35;
      final isPaymentAmber =
          rawClr.r > 0.75 && rawClr.g > 0.5 && rawClr.b < 0.25;
      final glowClr = isPaymentAmber ? const Color(0xFF2196F3) : rawClr;
      final backWave = Path()
        ..moveTo(0, h * 0.66)
        ..cubicTo(w * 0.30, h * 0.52, w * 0.72, h * 0.74, w, h * 0.54)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(
        backWave,
        Paint()
          ..shader = LinearGradient(
            colors: isRoseTile
                ? const [Color(0x66BE185D), Color(0x99EC4899)]
                : [
                    glowClr.withValues(alpha: 0.12),
                    glowClr.withValues(alpha: 0.28),
                  ],
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
          ).createShader(Rect.fromLTWH(0, h * 0.50, w, h * 0.50)),
      );
      if (isRoseTile) {
        final silkWave = Path()
          ..moveTo(0, h * 0.78)
          ..cubicTo(w * 0.34, h * 0.64, w * 0.68, h * 0.86, w, h * 0.68)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          silkWave,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF9D174D), Color(0xFFF43F7E)],
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
            ).createShader(Rect.fromLTWH(0, h * 0.64, w, h * 0.36)),
        );
      }
      final topSheen = Rect.fromLTWH(0, 0, w, h * 0.38);
      canvas.drawRect(
        topSheen,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: 0.10),
              Colors.white.withValues(alpha: 0.0),
            ],
          ).createShader(topSheen),
      );
      return;
    }

    if (theme.styleKind == PosterStyleKind.smoothieArchTrio) {
      final archRect = RRect.fromRectAndCorners(
        Rect.fromLTWH(2, 2, w - 4, h - 4),
        topLeft: Radius.circular(w * 0.46),
        topRight: Radius.circular(w * 0.46),
        bottomLeft: const Radius.circular(12),
        bottomRight: const Radius.circular(12),
      );
      canvas.drawRRect(archRect, Paint()..color = Colors.white);
      canvas.save();
      canvas.clipRRect(archRect);
      final hillColor = accentColor ?? Color(theme.pedestalColor);
      final backWave = Path()
        ..moveTo(0, h * 0.68)
        ..quadraticBezierTo(w * 0.28, h * 0.56, w * 0.56, h * 0.68)
        ..quadraticBezierTo(w * 0.80, h * 0.76, w, h * 0.64)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(
        backWave,
        Paint()..color = hillColor.withValues(alpha: 0.24),
      );
      final frontWave = Path()
        ..moveTo(0, h * 0.77)
        ..quadraticBezierTo(w * 0.34, h * 0.67, w * 0.68, h * 0.79)
        ..quadraticBezierTo(w * 0.86, h * 0.84, w, h * 0.75)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(
        frontWave,
        Paint()..color = hillColor.withValues(alpha: 0.42),
      );
      canvas.restore();
      canvas.drawRRect(
        archRect,
        Paint()
          ..color = const Color(0xFF0D9488).withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      return;
    }

    if (theme.styleKind == PosterStyleKind.twinGlossPlates) {
      // Image 3 overlapping skewed gloss plate inside KPI card + diagonal sheen
      final plate = Path()
        ..moveTo(4, 6)
        ..lineTo(w - 6, 4)
        ..lineTo(w - 4, h - 10)
        ..quadraticBezierTo(w * 0.5, h, 4, h - 14)
        ..close();
      canvas.drawPath(
        plate,
        Paint()
          ..shader = LinearGradient(
            colors: [
              (accentColor ?? Color(theme.accentPrimary)).withValues(
                alpha: 0.16,
              ),
              Color(theme.accentSecondary).withValues(alpha: 0.28),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(Rect.fromLTWH(0, 0, w, h)),
      );
      canvas.drawPath(
        plate,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    } else if (theme.styleKind == PosterStyleKind.cyberRimCurve ||
        theme.styleKind == PosterStyleKind.ecoHelixGrid ||
        theme.styleKind == PosterStyleKind.matteSlateGlow ||
        theme.styleKind == PosterStyleKind.neumorphIce ||
        theme.styleKind == PosterStyleKind.cosmicNeonGlass ||
        theme.styleKind == PosterStyleKind.pearlAuroraWave) {
      // Signature flowing silk wave / neon rim under 3D KPI cutouts.
      final waveClr = accentColor ?? Color(theme.pedestalColor);
      final isDark = theme.isDarkKpiCard;
      final lift = theme.waveHeightRatio.clamp(0.06, 0.72);
      final backWave = Path()
        ..moveTo(0, h * (0.76 - lift * 0.25))
        ..cubicTo(
          w * 0.30,
          h * (0.62 - lift * 0.22),
          w * 0.68,
          h * (0.84 - lift * 0.15),
          w,
          h * (0.68 - lift * 0.20),
        )
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(
        backWave,
        Paint()..color = waveClr.withValues(alpha: isDark ? 0.24 : 0.26),
      );
      final frontWave = Path()
        ..moveTo(0, h * 0.82)
        ..cubicTo(w * 0.34, h * 0.70, w * 0.66, h * 0.90, w, h * 0.74)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(
        frontWave,
        Paint()
          ..shader = LinearGradient(
            colors: [
              waveClr.withValues(alpha: isDark ? 0.42 : 0.52),
              Color.lerp(
                waveClr,
                Colors.white,
                isDark ? 0.12 : 0.22,
              )!.withValues(alpha: isDark ? 0.26 : 0.38),
            ],
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
          ).createShader(Rect.fromLTWH(0, h * 0.68, w, h * 0.32)),
      );
    }

    if (theme.styleKind == PosterStyleKind.icePopTriStripe) {
      final yWave = Path()
        ..moveTo(0, h * 0.80)
        ..quadraticBezierTo(w * 0.42, h * 0.70, w, h * 0.82)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(
        yWave,
        Paint()..color = const Color(0xFFFACC15).withValues(alpha: 0.30),
      );
    }

    if (theme.usePosterArch) {
      final archRect = RRect.fromRectAndCorners(
        Rect.fromLTWH(w * 0.08, h * 0.07, w * 0.84, h * 0.86),
        topLeft: Radius.circular(w * 0.42),
        topRight: Radius.circular(w * 0.42),
        bottomLeft: const Radius.circular(12),
        bottomRight: const Radius.circular(12),
      );
      canvas.drawRRect(
        archRect,
        Paint()
          ..color = theme.isDarkKpiCard
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.white.withValues(alpha: 0.56),
      );
    }

    final topSheenRect = Rect.fromLTWH(0, 0, w, h * 0.36);
    canvas.drawRect(
      topSheenRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: theme.isDarkKpiCard ? 0.08 : 0.38),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(topSheenRect),
    );

    // 3D Elliptical studio floor contact shadow under the product cutout.
    final pedColor = accentColor ?? Color(theme.pedestalColor);
    final pedRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.79),
      width: w * 0.66,
      height: h * 0.10,
    );
    canvas.drawOval(
      pedRect.shift(const Offset(0, 2)),
      Paint()..color = const Color(0x280F172A),
    );
    canvas.drawOval(
      pedRect,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(pedColor, Colors.white, 0.32)!.withValues(alpha: 0.38),
            pedColor.withValues(alpha: 0.24),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(pedRect),
    );
  }

  @override
  bool shouldRepaint(covariant PosterKpiArchPainter oldDelegate) =>
      oldDelegate.theme.name != theme.name ||
      oldDelegate.tileTint != tileTint ||
      oldDelegate.accentColor != accentColor;
}

void _drawFlutedPrismCurtain(
  Canvas canvas,
  Size size, {
  required Color accent,
  required Color secondary,
  required double stepWidth,
  required double peakAlpha,
  required double bodyAlpha,
  required bool isBackdrop,
}) {
  final w = size.width;
  final h = size.height;
  final count = (w / stepWidth.clamp(8.0, 48.0)).clamp(4.0, 64.0).ceil();
  final pitch = w / count;

  // Soft prismatic caustic wash behind the reeded glass curtain.
  final auraCenter = Offset(w * 0.72, h * (isBackdrop ? 0.28 : 0.36));
  final auraRadius = math.max(w, h) * (isBackdrop ? 0.56 : 0.68);
  canvas.drawCircle(
    auraCenter,
    auraRadius,
    Paint()
      ..shader = RadialGradient(
        colors: [
          accent.withValues(alpha: isBackdrop ? 0.24 : 0.16),
          secondary.withValues(alpha: isBackdrop ? 0.14 : 0.08),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: auraCenter, radius: auraRadius)),
  );

  // Single repeated-tile shader draws all fluted glass refraction bands.
  final fluteRect = Rect.fromLTWH(0, 0, pitch, h);
  canvas.drawRect(
    Offset.zero & size,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        tileMode: TileMode.repeated,
        colors: [
          Colors.white.withValues(alpha: peakAlpha.clamp(0.0, 0.75)),
          Colors.white.withValues(alpha: (peakAlpha * 0.58).clamp(0.0, 0.55)),
          accent.withValues(alpha: bodyAlpha.clamp(0.0, 0.4)),
          Colors.transparent,
          secondary.withValues(alpha: (bodyAlpha * 0.85).clamp(0.0, 0.35)),
          const Color(
            0xFF0F172A,
          ).withValues(alpha: (bodyAlpha * 0.72).clamp(0.0, 0.28)),
          Colors.white.withValues(alpha: (peakAlpha * 0.82).clamp(0.0, 0.65)),
        ],
        stops: const [0.0, 0.09, 0.30, 0.58, 0.84, 0.96, 1.0],
      ).createShader(fluteRect),
  );

  // Crisp left specular ridge hairline per flute.
  final ridgePaint = Paint()
    ..color = Colors.white.withValues(
      alpha: (peakAlpha * 1.15).clamp(0.0, 0.72),
    )
    ..strokeWidth = isBackdrop ? 1.0 : 0.8;
  for (var i = 0; i < count; i++) {
    final x = i * pitch + 0.5;
    canvas.drawLine(Offset(x, 0), Offset(x, h), ridgePaint);
  }
}

void _drawHexNeonMatrix(
  Canvas canvas,
  Size size, {
  required Color accent,
  required Color secondary,
  required Color tileFillColor,
  required double radius,
  required double glow,
  required bool isDark,
  required bool isBackdrop,
}) {
  final w = size.width;
  final h = size.height;
  final r = radius.clamp(12.0, 48.0);
  final rInner = r * 0.89;
  final dx = math.sqrt(3) * r;
  final dy = 1.5 * r;

  // Soft neon backlit pools behind the hex seams (zero blur jank).
  for (final pool in [
    (Offset(w * 0.24, h * 0.22), accent, 0.32 * glow),
    (Offset(w * 0.78, h * 0.66), secondary, 0.28 * glow),
  ]) {
    final rad = math.max(w, h) * (isBackdrop ? 0.44 : 0.55);
    canvas.drawCircle(
      pool.$1,
      rad,
      Paint()
        ..shader = RadialGradient(
          colors: [
            pool.$2.withValues(alpha: pool.$3.clamp(0.0, 0.50)),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: pool.$1, radius: rad)),
    );
  }

  final rows = (h / dy).ceil() + 2;
  final cols = (w / dx).ceil() + 2;
  final fillPath = Path();
  final accentPath = Path();
  final seamPath = Path();
  final bevelPath = Path();

  const startAngle = math.pi / 6; // 30 deg -> pointy-top hexagon.
  const stepAngle = math.pi / 3;

  for (var row = -1; row < rows; row++) {
    final cy = row * dy;
    final rowOffset = (row & 1) == 1 ? dx * 0.5 : 0.0;
    for (var col = -1; col < cols; col++) {
      final cx = col * dx + rowOffset;
      final isHighlighted = ((row * 7 + col * 13) % 11) == 0;

      for (var k = 0; k < 6; k++) {
        final a = startAngle + k * stepAngle;
        final cosA = math.cos(a);
        final sinA = math.sin(a);
        final vx = cx + r * cosA;
        final vy = cy + r * sinA;
        final ix = cx + rInner * cosA;
        final iy = cy + rInner * sinA;
        if (k == 0) {
          seamPath.moveTo(vx, vy);
          fillPath.moveTo(ix, iy);
          if (isHighlighted) accentPath.moveTo(ix, iy);
        } else {
          seamPath.lineTo(vx, vy);
          fillPath.lineTo(ix, iy);
          if (isHighlighted) accentPath.lineTo(ix, iy);
        }
        // Top-left 3D edge bevel (150 -> 210 -> 270 -> 330 deg).
        if (k == 2) {
          bevelPath.moveTo(ix, iy);
        } else if (k >= 3 && k <= 5) {
          bevelPath.lineTo(ix, iy);
        }
      }
      seamPath.close();
      fillPath.close();
      if (isHighlighted) accentPath.close();
    }
  }

  canvas.drawPath(
    fillPath,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          tileFillColor.withValues(alpha: isDark ? 0.42 : 0.52),
          Color.lerp(
            tileFillColor,
            Colors.black,
            isDark ? 0.35 : 0.08,
          )!.withValues(alpha: isDark ? 0.56 : 0.36),
        ],
      ).createShader(Offset.zero & size),
  );

  canvas.drawPath(
    accentPath,
    Paint()
      ..color = secondary.withValues(alpha: (0.14 * glow).clamp(0.0, 0.28)),
  );

  // Backlit soft neon seam aura + crisp core seam line.
  canvas.drawPath(
    seamPath,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isBackdrop ? 3.8 : 2.4
      ..strokeJoin = StrokeJoin.round
      ..color = accent.withValues(alpha: (0.20 * glow).clamp(0.0, 0.42)),
  );
  canvas.drawPath(
    seamPath,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isBackdrop ? 1.0 : 0.75
      ..strokeJoin = StrokeJoin.round
      ..color = Color.lerp(
        accent,
        Colors.white,
        0.35,
      )!.withValues(alpha: (0.48 * glow).clamp(0.0, 0.75)),
  );
  canvas.drawPath(
    bevelPath,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isBackdrop ? 0.9 : 0.7
      ..color = Colors.white.withValues(alpha: isDark ? 0.14 : 0.38),
  );
}

void _drawWaterDropletLayers(
  Canvas canvas,
  Size size, {
  required Color accent,
  required Color secondary,
  required bool isBackdrop,
}) {
  final w = size.width;
  final h = size.height;

  // Sweeping diagonal layered wave curves.
  final backWave = Path()
    ..moveTo(0, h * (isBackdrop ? 0.36 : 0.42))
    ..cubicTo(
      w * 0.28,
      h * (isBackdrop ? 0.18 : 0.16),
      w * 0.68,
      h * (isBackdrop ? 0.44 : 0.56),
      w,
      h * (isBackdrop ? 0.14 : 0.18),
    )
    ..lineTo(w, h)
    ..lineTo(0, h)
    ..close();
  canvas.drawPath(
    backWave,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          accent.withValues(alpha: isBackdrop ? 0.18 : 0.12),
          secondary.withValues(alpha: isBackdrop ? 0.26 : 0.18),
        ],
      ).createShader(Offset.zero & size),
  );

  final midWave = Path()
    ..moveTo(0, h * (isBackdrop ? 0.60 : 0.64))
    ..cubicTo(
      w * 0.32,
      h * (isBackdrop ? 0.42 : 0.38),
      w * 0.66,
      h * (isBackdrop ? 0.68 : 0.78),
      w,
      h * (isBackdrop ? 0.40 : 0.44),
    )
    ..lineTo(w, h)
    ..lineTo(0, h)
    ..close();
  canvas.drawPath(
    midWave,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [
          secondary.withValues(alpha: isBackdrop ? 0.22 : 0.15),
          accent.withValues(alpha: isBackdrop ? 0.14 : 0.10),
        ],
      ).createShader(Offset.zero & size),
  );

  final crestStroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = isBackdrop ? 1.4 : 1.0
    ..color = Colors.white.withValues(alpha: isBackdrop ? 0.62 : 0.44);
  canvas.drawPath(
    Path()
      ..moveTo(0, h * (isBackdrop ? 0.36 : 0.42))
      ..cubicTo(
        w * 0.28,
        h * (isBackdrop ? 0.18 : 0.16),
        w * 0.68,
        h * (isBackdrop ? 0.44 : 0.56),
        w,
        h * (isBackdrop ? 0.14 : 0.18),
      ),
    crestStroke,
  );
  canvas.drawPath(
    Path()
      ..moveTo(0, h * (isBackdrop ? 0.60 : 0.64))
      ..cubicTo(
        w * 0.32,
        h * (isBackdrop ? 0.42 : 0.38),
        w * 0.66,
        h * (isBackdrop ? 0.68 : 0.78),
        w,
        h * (isBackdrop ? 0.40 : 0.44),
      ),
    crestStroke,
  );

  final drops = isBackdrop
      ? [
          (Offset(w * 0.14, h * 0.24), (w * 0.036).clamp(10.0, 18.0)),
          (Offset(w * 0.84, h * 0.18), (w * 0.028).clamp(8.0, 14.0)),
          (Offset(w * 0.74, h * 0.42), (w * 0.042).clamp(12.0, 20.0)),
          (Offset(w * 0.20, h * 0.54), (w * 0.032).clamp(9.0, 16.0)),
          (Offset(w * 0.86, h * 0.70), (w * 0.038).clamp(11.0, 18.0)),
          (Offset(w * 0.34, h * 0.82), (w * 0.026).clamp(7.0, 13.0)),
          (Offset(w * 0.10, h * 0.76), (w * 0.022).clamp(6.0, 11.0)),
        ]
      : [
          (Offset(w * 0.88, h * 0.24), (h * 0.075).clamp(7.0, 13.0)),
          (Offset(w * 0.79, h * 0.72), (h * 0.060).clamp(6.0, 11.0)),
          (Offset(w * 0.14, h * 0.78), (h * 0.055).clamp(5.0, 10.0)),
        ];
  for (final d in drops) {
    _drawDroplet(canvas, d.$1, d.$2, accent);
  }
}

/// Paints a crisp 3D refracting water droplet with drop shadow, interior
/// crescent shadow, caustic rim highlight, and tilted white specular glint.
void _drawDroplet(Canvas canvas, Offset center, double radius, Color tint) {
  if (radius <= 0.5) return;

  // 1. Soft directional drop shadow underneath lower-right.
  final shadowCenter = center + Offset(radius * 0.18, radius * 0.26);
  final shadowRadius = radius * 1.18;
  canvas.drawCircle(
    shadowCenter,
    shadowRadius,
    Paint()
      ..shader =
          RadialGradient(
            colors: [const Color(0x400F172A), Colors.transparent],
          ).createShader(
            Rect.fromCircle(center: shadowCenter, radius: shadowRadius),
          ),
  );

  // 2. Refracting lens fill.
  final bodyRect = Rect.fromCircle(center: center, radius: radius);
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.32, 0.32),
        focal: const Alignment(-0.24, -0.24),
        focalRadius: 0.15,
        colors: [
          Colors.white.withValues(alpha: 0.16),
          tint.withValues(alpha: 0.18),
          tint.withValues(alpha: 0.34),
          Colors.white.withValues(alpha: 0.64),
        ],
        stops: const [0.0, 0.46, 0.82, 1.0],
      ).createShader(bodyRect),
  );

  // 3. Upper-left crescent shadow + lower-right refracted caustic rim.
  canvas.drawArc(
    Rect.fromCircle(center: center, radius: radius * 0.85),
    math.pi * 0.94,
    math.pi * 0.72,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (radius * 0.14).clamp(1.0, 2.8)
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF0F172A).withValues(alpha: 0.22),
  );
  canvas.drawArc(
    Rect.fromCircle(center: center, radius: radius * 0.82),
    math.pi * 0.06,
    math.pi * 0.66,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (radius * 0.15).clamp(1.1, 3.0)
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.78),
  );

  // 4. Crisp meniscus outline.
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..color = Colors.white.withValues(alpha: 0.54),
  );

  // 5. Tilted specular white glint + secondary micro highlight dot.
  canvas.save();
  canvas.translate(center.dx - radius * 0.34, center.dy - radius * 0.34);
  canvas.rotate(-math.pi / 4);
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset.zero,
      width: radius * 0.44,
      height: radius * 0.22,
    ),
    Paint()..color = Colors.white.withValues(alpha: 0.92),
  );
  canvas.restore();
  canvas.drawCircle(
    center + Offset(-radius * 0.14, -radius * 0.54),
    (radius * 0.09).clamp(0.8, 2.1),
    Paint()..color = Colors.white.withValues(alpha: 0.84),
  );
}

void _drawCrystalLiquidMercuryFrame(
  Canvas canvas,
  Size size, {
  required Color accent,
  required Color secondary,
  required double thickness,
  required bool isBackdrop,
}) {
  final w = size.width;
  final h = size.height;
  final t = thickness.clamp(7.0, 38.0);

  // Organic curved inner loop cut from the outer canvas bounds via evenOdd.
  final inner = Path()
    ..moveTo(w * 0.50, t * 0.72)
    ..cubicTo(
      w * 0.78,
      t * 0.58,
      w - t * 0.72,
      t * 1.15,
      w - t * 0.82,
      h * 0.28,
    )
    ..cubicTo(
      w - t * 1.38,
      h * 0.50,
      w - t * 0.65,
      h * 0.72,
      w - t * 0.86,
      h - t * 1.05,
    )
    ..cubicTo(
      w * 0.76,
      h - t * 0.62,
      w * 0.26,
      h - t * 1.25,
      t * 0.88,
      h - t * 0.95,
    )
    ..cubicTo(t * 0.62, h * 0.70, t * 1.36, h * 0.46, t * 0.80, h * 0.22)
    ..cubicTo(t * 0.96, t * 0.92, w * 0.24, t * 0.86, w * 0.50, t * 0.72)
    ..close();

  final framePath = Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addPath(inner, Offset.zero);

  final azureDeep = Color.lerp(const Color(0xFF0A2463), accent, 0.22)!;
  final azureMid = Color.lerp(const Color(0xFF2563EB), secondary, 0.28)!;
  canvas.drawPath(
    framePath,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          azureDeep,
          azureMid,
          const Color(0xFF7DD3FC),
          const Color(0xFFF8FAFC),
          const Color(0xFFCBD5E1),
          azureDeep,
        ],
        stops: const [0.0, 0.22, 0.45, 0.62, 0.80, 1.0],
      ).createShader(Offset.zero & size),
  );

  // Soft liquid metallic sheen along inner contour + crisp specular edge.
  canvas.drawPath(
    inner,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isBackdrop ? 4.2 : 2.2
      ..color = const Color(0xFF0F172A).withValues(alpha: 0.22),
  );
  canvas.drawPath(
    inner,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isBackdrop ? 1.6 : 1.1
      ..color = Colors.white.withValues(alpha: 0.86),
  );
}

void _drawPastelFrostBento(
  Canvas canvas,
  Size size, {
  required Color accent,
  required Color secondary,
  required bool isBackdrop,
}) {
  final w = size.width;
  final h = size.height;

  final orbs = isBackdrop
      ? [
          (Offset(w * 0.16, h * 0.16), w * 0.44, const Color(0xFFFDBA74), 0.36),
          (Offset(w * 0.86, h * 0.26), w * 0.46, const Color(0xFFC4B5FD), 0.38),
          (Offset(w * 0.22, h * 0.62), w * 0.48, const Color(0xFF7DD3FC), 0.34),
          (Offset(w * 0.80, h * 0.74), w * 0.38, accent, 0.20),
        ]
      : [
          (Offset(w * 0.14, h * 0.22), w * 0.42, const Color(0xFFFDBA74), 0.28),
          (Offset(w * 0.84, h * 0.30), w * 0.44, const Color(0xFFC4B5FD), 0.30),
          (Offset(w * 0.50, h * 0.78), w * 0.46, const Color(0xFF7DD3FC), 0.24),
        ];

  for (final orb in orbs) {
    canvas.drawCircle(
      orb.$1,
      orb.$2,
      Paint()
        ..shader = RadialGradient(
          colors: [
            orb.$3.withValues(alpha: orb.$4),
            orb.$3.withValues(alpha: orb.$4 * 0.35),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: orb.$1, radius: orb.$2)),
    );
  }

  // Translucent frost veil.
  canvas.drawRect(
    Offset.zero & size,
    Paint()..color = Colors.white.withValues(alpha: isBackdrop ? 0.12 : 0.08),
  );

  // Bottom translucent podium halo.
  final podiumRect = Rect.fromCenter(
    center: Offset(w * 0.50, h * (isBackdrop ? 0.90 : 0.88)),
    width: w * 0.92,
    height: h * (isBackdrop ? 0.22 : 0.36),
  );
  canvas.drawOval(
    podiumRect,
    Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: isBackdrop ? 0.58 : 0.44),
          secondary.withValues(alpha: isBackdrop ? 0.18 : 0.12),
          Colors.transparent,
        ],
      ).createShader(podiumRect),
  );
  canvas.drawArc(
    podiumRect,
    math.pi * 1.06,
    math.pi * 0.88,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isBackdrop ? 1.4 : 1.0
      ..color = Colors.white.withValues(alpha: isBackdrop ? 0.74 : 0.56),
  );
}

void _drawDiagonalCampaignSplit(
  Canvas canvas,
  Size size, {
  required Color topColor,
  required Color bottomColor,
  required Color secondary,
  required double swing,
  required double edgeStrokeWidth,
}) {
  final w = size.width;
  final h = size.height;
  const angleRad = 28.0 * math.pi / 180.0;
  final slope = math.tan(angleRad);
  final clampedSwing = swing.clamp(-0.22, 0.22);
  final midY = h * (0.50 + clampedSwing * 0.42);
  final halfRise = (w * 0.5) * slope;
  final yLeft = midY + halfRise;
  final yRight = midY - halfRise;

  canvas.save();
  canvas.clipRect(Offset.zero & size);

  final topPoly = Path()
    ..moveTo(0, -h)
    ..lineTo(w, -h)
    ..lineTo(w, yRight)
    ..lineTo(0, yLeft)
    ..close();
  canvas.drawPath(topPoly, Paint()..color = topColor);

  final bottomPoly = Path()
    ..moveTo(0, yLeft)
    ..lineTo(w, yRight)
    ..lineTo(w, h * 2)
    ..lineTo(0, h * 2)
    ..close();
  canvas.drawPath(
    bottomPoly,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [bottomColor, Color.lerp(bottomColor, secondary, 0.22)!],
      ).createShader(Offset.zero & size),
  );

  // Subtle shadow depth under the split + crisp white highlight edge.
  canvas.drawLine(
    Offset(0, yLeft + 2.2),
    Offset(w, yRight + 2.2),
    Paint()
      ..color = const Color(0x300F172A)
      ..strokeWidth = edgeStrokeWidth * 1.8,
  );
  canvas.drawLine(
    Offset(0, yLeft),
    Offset(w, yRight),
    Paint()
      ..color = Colors.white.withValues(alpha: 0.94)
      ..strokeWidth = edgeStrokeWidth
      ..strokeCap = StrokeCap.square,
  );
  canvas.restore();
}

void _drawObsidianSparkStrips(
  Canvas canvas,
  Size size, {
  required Color accent,
  required Color secondary,
  required double glow,
  required bool isBackdrop,
}) {
  final w = size.width;
  final h = size.height;

  canvas.drawRect(
    Offset.zero & size,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF07090E), Color(0xFF0F131C), Color(0xFF090B11)],
      ).createShader(Offset.zero & size),
  );

  const heights = [0.66, 0.84, 0.54, 0.92, 0.62, 0.78, 0.48, 0.88, 0.72];
  final stripCount = isBackdrop ? 9 : 7;
  final stripW = w / stripCount;

  for (var i = 0; i < stripCount; i++) {
    final ratio = heights[i % heights.length];
    final x = i * stripW;
    final topY = h * (1.0 - ratio);
    final rect = Rect.fromLTWH(x + 1.5, topY, stripW - 3.0, h - topY);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF1A202E).withValues(alpha: isBackdrop ? 0.92 : 0.70),
            const Color(0xFF0B0E15).withValues(alpha: isBackdrop ? 0.96 : 0.82),
          ],
        ).createShader(rect),
    );

    if (i == 1 || i == 4 || i == 7) {
      final neonClr = i == 4 ? secondary : accent;
      final neonW = isBackdrop ? 3.2 : 2.2;
      final neonRect = Rect.fromLTWH(x + 1.5, topY, neonW, h - topY);
      canvas.drawRect(
        neonRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              neonClr.withValues(alpha: (0.88 * glow).clamp(0.0, 1.0)),
              neonClr.withValues(alpha: (0.18 * glow).clamp(0.0, 0.45)),
            ],
          ).createShader(neonRect),
      );
      canvas.drawRect(
        Rect.fromLTWH(x + 1.5, topY, stripW - 3.0, 1.8),
        Paint()
          ..color = Color.lerp(
            neonClr,
            Colors.white,
            0.35,
          )!.withValues(alpha: (0.80 * glow).clamp(0.0, 0.95)),
      );
    }
  }

  // Crisp deterministic spark scatter dots.
  final dotCount = isBackdrop ? 28 : 14;
  for (var i = 0; i < dotCount; i++) {
    final nx = ((i * 37 + 13) % 97) / 97.0;
    final ny = ((i * 53 + 29) % 89) / 89.0;
    final dotColor = switch (i % 3) {
      0 => accent,
      1 => secondary,
      _ => Colors.white,
    };
    final dotRadius = (i % 4 == 0 ? 2.1 : 1.2) * (isBackdrop ? 1.0 : 0.8);
    canvas.drawCircle(
      Offset(w * nx, h * ny),
      dotRadius,
      Paint()
        ..color = dotColor.withValues(
          alpha: ((i % 2 == 0 ? 0.72 : 0.44) * glow).clamp(0.0, 0.90),
        ),
    );
  }
}

void _drawRadialSpotlight(
  Canvas canvas,
  Size size, {
  required Offset focal,
  required Color accent,
  required Color secondary,
  required double glow,
  required int ringCount,
  required bool isBackdrop,
}) {
  final w = size.width;
  final h = size.height;
  final maxDim = math.max(w, h);
  final bloomRadius = maxDim * (isBackdrop ? 0.62 : 0.78);

  if (isBackdrop) {
    // Subtle top-down volumetric spotlight cone.
    final cone = Path()
      ..moveTo(w * 0.42, 0)
      ..lineTo(w * 0.58, 0)
      ..lineTo(w * 0.94, h * 0.72)
      ..lineTo(w * 0.06, h * 0.72)
      ..close();
    canvas.drawPath(
      cone,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: (0.14 * glow).clamp(0.0, 0.25)),
            accent.withValues(alpha: (0.08 * glow).clamp(0.0, 0.16)),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.72)),
    );
  }

  // Atmospheric radial spotlight bloom.
  canvas.drawCircle(
    focal,
    bloomRadius,
    Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: (0.26 * glow).clamp(0.0, 0.44)),
          accent.withValues(alpha: (0.34 * glow).clamp(0.0, 0.56)),
          secondary.withValues(alpha: (0.16 * glow).clamp(0.0, 0.30)),
          Colors.transparent,
        ],
        stops: const [0.0, 0.28, 0.62, 1.0],
      ).createShader(Rect.fromCircle(center: focal, radius: bloomRadius)),
  );

  // Subtle concentric ripple halo rings.
  final baseStep = maxDim * (isBackdrop ? 0.085 : 0.11);
  for (var i = 1; i <= ringCount; i++) {
    final ringRadius = baseStep * i;
    final fade = 1.0 - (i - 1) / ringCount;
    final ringColor = i.isOdd
        ? Colors.white
        : Color.lerp(accent, Colors.white, 0.42)!;
    canvas.drawCircle(
      focal,
      ringRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isBackdrop ? 1.05 : 0.85
        ..color = ringColor.withValues(
          alpha: (0.24 * fade * glow).clamp(0.0, 0.34),
        ),
    );
  }
}
