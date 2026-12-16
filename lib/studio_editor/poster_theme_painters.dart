import 'package:flutter/material.dart';

import 'studio_models.dart';

/// Paints the full-screen dual-tone Poster / S-Curve / Wave backdrop behind the
/// dashboard chrome, cloning the geometry of the reference poster collection.
class PosterBackdropPainter extends CustomPainter {
  const PosterBackdropPainter({required this.theme});

  final StudioDesignTheme theme;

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
      case PosterStyleKind.blinkitEmerald:
        final emeraldGlow = Path()
          ..moveTo(0, h * 0.65)
          ..quadraticBezierTo(w * 0.50, h * 0.42, w, h * 0.72)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          emeraldGlow,
          Paint()..color = secondary.withValues(alpha: 0.14),
        );
      case PosterStyleKind.pastelClay:
      case PosterStyleKind.neumorph:
      case PosterStyleKind.royalPurple:
      case PosterStyleKind.emeraldPearl:
        // Soft ambient dual radial glow tailored to the selected theme.
        canvas.drawCircle(
          Offset(w * 0.82, h * 0.12),
          w * 0.36,
          Paint()..color = accent.withValues(alpha: 0.08),
        );
        canvas.drawCircle(
          Offset(w * 0.16, h * 0.84),
          w * 0.32,
          Paint()..color = secondary.withValues(alpha: 0.07),
        );
    }
  }

  @override
  bool shouldRepaint(covariant PosterBackdropPainter oldDelegate) =>
      oldDelegate.theme.name != theme.name;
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
      case PosterStyleKind.blinkitEmerald:
        final emeraldGlow = Path()
          ..moveTo(0, h * 0.65)
          ..quadraticBezierTo(w * 0.50, h * 0.42, w, h * 0.72)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          emeraldGlow,
          Paint()..color = secondary.withValues(alpha: 0.14),
        );
      case PosterStyleKind.pastelClay:
      case PosterStyleKind.neumorph:
      case PosterStyleKind.royalPurple:
      case PosterStyleKind.emeraldPearl:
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
  const PosterKpiArchPainter({required this.theme, required this.tileTint});

  final StudioDesignTheme theme;
  final Color tileTint;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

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

    // 3D Elliptical Pedestal stage under the bottom product cutout.
    final pedColor = Color(theme.pedestalColor);
    final pedRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.77),
      width: w * 0.68,
      height: h * 0.12,
    );
    canvas.drawOval(
      pedRect.shift(const Offset(0, 2)),
      Paint()..color = pedColor.withValues(alpha: 0.24),
    );
    canvas.drawOval(
      pedRect,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(pedColor, Colors.white, 0.35)!.withValues(alpha: 0.45),
            pedColor.withValues(alpha: 0.32),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(pedRect),
    );
  }

  @override
  bool shouldRepaint(covariant PosterKpiArchPainter oldDelegate) =>
      oldDelegate.theme.name != theme.name || oldDelegate.tileTint != tileTint;
}
