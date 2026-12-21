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
    final accent = Color(theme.accentPrimary);
    final secondary = Color(theme.accentSecondary);

    switch (theme.styleKind) {
      case PosterStyleKind.neumorphIce:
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
      case PosterStyleKind.cosmicNeonGlass:
        // Image 3: deep midnight cosmic navy with glowing neon blue/cyan/magenta ribbons.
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
      oldDelegate.theme.accentPrimary != theme.accentPrimary ||
      oldDelegate.theme.accentSecondary != theme.accentSecondary ||
      oldDelegate.theme.bottomWaveColor != theme.bottomWaveColor ||
      oldDelegate.theme.waveHeightRatio != theme.waveHeightRatio ||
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
    final primary = Color(theme.accentPrimary);
    final secondary = Color(theme.accentSecondary);

    switch (theme.styleKind) {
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
        canvas.drawRect(
          Rect.fromLTWH(0, h - 2.6, w, 2.6),
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF22D3EE), Color(0xFF6366F1), Color(0xFFEC4899)],
            ).createShader(Rect.fromLTWH(0, h - 2.6, w, 2.6)),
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
        break;
    }
  }

  @override
  bool shouldRepaint(covariant PosterPassCardPainter oldDelegate) =>
      oldDelegate.theme.name != theme.name;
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

    if (theme.styleKind == PosterStyleKind.neumorphIce ||
        theme.styleKind == PosterStyleKind.cosmicNeonGlass ||
        theme.styleKind == PosterStyleKind.pearlAuroraWave) {
      // Signature flowing silk wave under 3D KPI cutouts (Images 2, 3, 4!).
      final waveClr = accentColor ?? Color(theme.pedestalColor);
      final isDark = theme.styleKind == PosterStyleKind.cosmicNeonGlass;
      final backWave = Path()
        ..moveTo(0, h * 0.72)
        ..cubicTo(w * 0.30, h * 0.58, w * 0.68, h * 0.80, w, h * 0.64)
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
