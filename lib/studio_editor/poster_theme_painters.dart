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
    final accent = Color(theme.accentPrimary);
    final secondary = Color(theme.accentSecondary);

    switch (theme.styleKind) {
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
        // HappiLoop Royal Indigo backdrop scalloped cloud mid-band + 4 floating
        // scalloped sticker seals (#FF6D3B, #5CAEFF, #CB9BF7, #BBE92B) fused
        // with Purely Yogurt ambient flavor halos + creamy bottom wave.
        final cloudBand = Path()..moveTo(0, h * 0.29);
        const cloudBumps = 7;
        for (int i = 0; i < cloudBumps; i++) {
          final xMid = w * ((i + 0.5) / cloudBumps);
          final x1 = w * ((i + 1) / cloudBumps);
          cloudBand.quadraticBezierTo(xMid, h * 0.258, x1, h * 0.29);
        }
        cloudBand.lineTo(w, h * 0.62);
        for (int i = cloudBumps - 1; i >= 0; i--) {
          final xMid = w * ((i + 0.5) / cloudBumps);
          final x0 = w * (i / cloudBumps);
          cloudBand.quadraticBezierTo(xMid, h * 0.652, x0, h * 0.62);
        }
        cloudBand.close();
        canvas.drawPath(
          cloudBand,
          Paint()..color = const Color(0xFFF5F4F0).withValues(alpha: 0.14),
        );
        const seals = <({double x, double y, double r, Color c})>[
          (x: 0.12, y: 0.085, r: 16, c: Color(0xFFFF6D3B)),
          (x: 0.88, y: 0.135, r: 15, c: Color(0xFF5CAEFF)),
          (x: 0.84, y: 0.52, r: 14, c: Color(0xFFCB9BF7)),
          (x: 0.14, y: 0.69, r: 16, c: Color(0xFFBBE92B)),
        ];
        for (final s in seals) {
          final center = Offset(w * s.x, h * s.y);
          final dotPath = Path();
          const lobes = 10;
          for (int i = 0; i < lobes * 2; i++) {
            final ang = (i * math.pi) / lobes;
            final rad = i.isEven ? s.r : s.r * 0.78;
            final px = center.dx + math.cos(ang) * rad;
            final py = center.dy + math.sin(ang) * rad;
            if (i == 0) {
              dotPath.moveTo(px, py);
            } else {
              dotPath.lineTo(px, py);
            }
          }
          dotPath.close();
          canvas.drawPath(
            dotPath,
            Paint()..color = s.c.withValues(alpha: 0.24),
          );
        }
        canvas.drawCircle(
          Offset(w * 0.85, h * 0.11),
          w * 0.28,
          Paint()..color = const Color(0xFFE11D38).withValues(alpha: 0.08),
        );
        canvas.drawCircle(
          Offset(w * 0.14, h * 0.34),
          w * 0.28,
          Paint()..color = const Color(0xFF6D28D9).withValues(alpha: 0.08),
        );
        canvas.drawCircle(
          Offset(w * 0.84, h * 0.56),
          w * 0.30,
          Paint()..color = const Color(0xFFF59E0B).withValues(alpha: 0.09),
        );
        canvas.drawCircle(
          Offset(w * 0.18, h * 0.84),
          w * 0.34,
          Paint()..color = const Color(0xFF65A30D).withValues(alpha: 0.09),
        );
        final milkWave = Path()
          ..moveTo(0, h * 0.88)
          ..cubicTo(w * 0.30, h * 0.82, w * 0.68, h * 0.94, w, h * 0.85)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          milkWave,
          Paint()..color = Colors.white.withValues(alpha: 0.78),
        );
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
    final flavor = accentColor ?? Color(theme.accentPrimary);

    if (theme.usePosterArch) {
      // Crisp arch backdrop behind text + art, echoing Strawberry & Açaí posters.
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
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.72),
      );
    }

    // Purely Yogurt glossy flavor-cap rim across top + specular streak +
    // hourglass side flavor curves + milky splash cradling 3D art.
    if (theme.styleKind == PosterStyleKind.purelyClean) {
      final capRim = Path()
        ..moveTo(0, 0)
        ..lineTo(w, 0)
        ..lineTo(w, h * 0.055)
        ..quadraticBezierTo(w * 0.5, h * 0.085, 0, h * 0.055)
        ..close();
      canvas.drawPath(capRim, Paint()..color = flavor.withValues(alpha: 0.88));
      final capGloss = Path()
        ..moveTo(w * 0.12, h * 0.015)
        ..quadraticBezierTo(w * 0.5, h * 0.042, w * 0.88, h * 0.015);
      canvas.drawPath(
        capGloss,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.52)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
      final leftHourglass = Path()
        ..moveTo(0, h * 0.26)
        ..quadraticBezierTo(w * 0.22, h * 0.44, 0, h * 0.68)
        ..close();
      canvas.drawPath(
        leftHourglass,
        Paint()..color = flavor.withValues(alpha: 0.18),
      );
      final rightHourglass = Path()
        ..moveTo(w, h * 0.24)
        ..quadraticBezierTo(w * 0.78, h * 0.46, w, h * 0.70)
        ..close();
      canvas.drawPath(
        rightHourglass,
        Paint()..color = flavor.withValues(alpha: 0.15),
      );
    }
    final flavorSplash = Path()
      ..moveTo(0, h * 0.62)
      ..quadraticBezierTo(w * 0.34, h * 0.52, w * 0.68, h * 0.66)
      ..quadraticBezierTo(w * 0.86, h * 0.72, w, h * 0.58)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      flavorSplash,
      Paint()..color = flavor.withValues(alpha: 0.13),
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
