import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Crossed diagonal marquee ticker strip cloned from the HappiLoop UI/UX
/// reference (warm cream strip + angled coral backing strip + scalloped badges).
class DiagonalMarqueeStrip extends StatelessWidget {
  const DiagonalMarqueeStrip({
    required this.accentColor,
    this.compact = false,
    super.key,
  });

  final Color accentColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final h = compact ? 22.0 : 25.0;
    return SizedBox(
      key: const ValueKey('uiux-diagonal-marquee'),
      height: h,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.rotate(
              angle: -0.025,
              child: Container(
                height: h * 0.86,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF6D3B),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Transform.rotate(
              angle: 0.012,
              child: Container(
                height: h * 0.84,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F4F0),
                  border: Border.symmetric(
                    horizontal: BorderSide(
                      color: const Color(0xFF141126).withValues(alpha: 0.14),
                      width: 0.8,
                    ),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const _TickerSticker(color: Color(0xFF38BDF8)),
                      const SizedBox(width: 5),
                      Text(
                        'FOR MEMBERS',
                        style: TextStyle(
                          color: const Color(0xFF141126),
                          fontFamily: 'PlusJakartaSans',
                          fontSize: compact ? 8.5 : 9.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(width: 7),
                      const _TickerSticker(color: Color(0xFFB6E62E)),
                      const SizedBox(width: 5),
                      Text(
                        '100% ACTIVE',
                        style: TextStyle(
                          color: const Color(0xFF141126),
                          fontFamily: 'PlusJakartaSans',
                          fontSize: compact ? 8.5 : 9.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(width: 7),
                      _TickerSticker(color: accentColor),
                      const SizedBox(width: 5),
                      Text(
                        'GOLD SQUAD',
                        style: TextStyle(
                          color: const Color(0xFF141126),
                          fontFamily: 'PlusJakartaSans',
                          fontSize: compact ? 8.5 : 9.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TickerSticker extends StatelessWidget {
  const _TickerSticker({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF141126), width: 0.8),
      ),
      child: const Icon(Icons.bolt_rounded, size: 8, color: Color(0xFF141126)),
    );
  }
}

/// Signature HappiLoop two-tone split text (first part base ink, final word accent).
TextSpan buildTwoToneTextSpan({
  required String text,
  required TextStyle baseStyle,
  required Color highlightColor,
}) {
  final parts = text.trim().split(' ');
  if (parts.length <= 1) {
    return TextSpan(text: text, style: baseStyle);
  }
  final last = parts.removeLast();
  return TextSpan(
    style: baseStyle,
    children: [
      TextSpan(text: '${parts.join(' ')} '),
      TextSpan(
        text: last,
        style: baseStyle.copyWith(color: highlightColor),
      ),
    ],
  );
}

/// Radial 4-point benefit halo chip strip inspired by HappiLoop's central
/// Vitamin-A 4-callout ring ("Playful Science • Taste Magic • Clean • Daily").
/// Twin fresh green leaf sprout emblem inspired by Purely Yogurt's brand mark.
class PurelyLeafSprout extends StatelessWidget {
  const PurelyLeafSprout({
    this.size = 15.0,
    this.lightColor = const Color(0xFF84CC16),
    this.darkColor = const Color(0xFF4D7C0F),
    super.key,
  });

  final double size;
  final Color lightColor;
  final Color darkColor;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size * 0.72),
      painter: _PurelyLeafSproutPainter(
        lightColor: lightColor,
        darkColor: darkColor,
      ),
    );
  }
}

class _PurelyLeafSproutPainter extends CustomPainter {
  const _PurelyLeafSproutPainter({
    required this.lightColor,
    required this.darkColor,
  });

  final Color lightColor;
  final Color darkColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final leftLeaf = Path()
      ..moveTo(w * 0.48, h * 0.92)
      ..quadraticBezierTo(w * 0.05, h * 0.85, w * 0.08, h * 0.20)
      ..quadraticBezierTo(w * 0.48, h * 0.10, w * 0.48, h * 0.92)
      ..close();
    canvas.drawPath(leftLeaf, Paint()..color = darkColor);

    final rightLeaf = Path()
      ..moveTo(w * 0.48, h * 0.92)
      ..quadraticBezierTo(w * 0.56, h * 0.04, w * 0.96, h * 0.16)
      ..quadraticBezierTo(w * 0.92, h * 0.86, w * 0.48, h * 0.92)
      ..close();
    canvas.drawPath(rightLeaf, Paint()..color = lightColor);
  }

  @override
  bool shouldRepaint(covariant _PurelyLeafSproutPainter oldDelegate) =>
      oldDelegate.lightColor != lightColor ||
      oldDelegate.darkColor != darkColor;
}

class RadialBenefitHaloBar extends StatelessWidget {
  const RadialBenefitHaloBar({
    required this.accentColor,
    required this.secondaryColor,
    this.compact = false,
    this.showArrows = true,
    super.key,
  });

  final Color accentColor;
  final Color secondaryColor;
  final bool compact;
  final bool showArrows;

  @override
  Widget build(BuildContext context) {
    const items = <(IconData, String, Color, Color)>[
      (
        Icons.verified_rounded,
        'Verified Plan',
        Color(0xFFE9D7FF),
        Color(0xFF7028D9),
      ),
      (
        Icons.bolt_rounded,
        'Instant Scan',
        Color(0xFFDBEAFE),
        Color(0xFF1D4ED8),
      ),
      (
        Icons.local_fire_department_rounded,
        'Daily Streak',
        Color(0xFFFFEDD5),
        Color(0xFFEA580C),
      ),
      (Icons.eco_rounded, 'Clean Goals', Color(0xFFECFCCB), Color(0xFF4D7C0F)),
    ];
    return Container(
      key: const ValueKey('uiux-radial-callouts'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 4 : 6,
        vertical: compact ? 2.5 : 3.5,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFC4F033).withValues(alpha: 0.85),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.14),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                showArrows
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2.5),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: compact ? 8.5 : 9.5,
                          color: secondaryColor.withValues(alpha: 0.7),
                        ),
                      )
                    : const SizedBox(width: 4.5),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 5.5 : 7.0,
                  vertical: compact ? 2.0 : 2.5,
                ),
                decoration: BoxDecoration(
                  color: items[i].$3,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: items[i].$4.withValues(alpha: 0.25),
                    width: 0.7,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      items[i].$1,
                      size: compact ? 9.5 : 10.5,
                      color: items[i].$4,
                    ),
                    const SizedBox(width: 2.5),
                    Text(
                      items[i].$2,
                      style: TextStyle(
                        color: const Color(0xFF140E33),
                        fontFamily: 'PlusJakartaSans',
                        fontSize: compact ? 8.0 : 8.8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// HappiLoop-inspired scalloped seal / floral badge painter used for portrait
/// halos, active badges, and corner micro-stickers.
class ScallopedBadgePainter extends CustomPainter {
  const ScallopedBadgePainter({
    required this.color,
    this.strokeColor,
    this.lobes = 14,
    this.cornerStickerColor,
  });

  final Color color;
  final Color? strokeColor;
  final int lobes;
  final Color? cornerStickerColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final outerR = math.min(cx, cy);
    final innerR = outerR * 0.89;
    final path = _buildScallop(Offset(cx, cy), outerR, innerR, lobes);
    canvas.drawPath(path, Paint()..color = color);
    if (strokeColor != null) {
      canvas.drawPath(
        path,
        Paint()
          ..color = strokeColor!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
    }
    if (cornerStickerColor != null) {
      final sealCenter = Offset(size.width - 4, 4);
      final sealPath = _buildScallop(sealCenter, 6.8, 5.4, 10);
      canvas.drawPath(sealPath, Paint()..color = cornerStickerColor!);
      canvas.drawPath(
        sealPath,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }
  }

  Path _buildScallop(Offset c, double outerR, double innerR, int count) {
    final path = Path();
    for (var i = 0; i < count; i++) {
      final a0 = (i * 2 * math.pi) / count;
      final aMid = ((i + 0.5) * 2 * math.pi) / count;
      final a1 = ((i + 1) * 2 * math.pi) / count;
      final p0 = Offset(
        c.dx + innerR * math.cos(a0),
        c.dy + innerR * math.sin(a0),
      );
      final pCtrl = Offset(
        c.dx + outerR * 1.04 * math.cos(aMid),
        c.dy + outerR * 1.04 * math.sin(aMid),
      );
      final p1 = Offset(
        c.dx + innerR * math.cos(a1),
        c.dy + innerR * math.sin(a1),
      );
      if (i == 0) path.moveTo(p0.dx, p0.dy);
      path.quadraticBezierTo(pCtrl.dx, pCtrl.dy, p1.dx, p1.dy);
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant ScallopedBadgePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.lobes != lobes ||
      oldDelegate.cornerStickerColor != cornerStickerColor;
}

/// Purely Yogurt flowing curved gloss splash cradle + soft floor shadow behind
/// 3D product cutouts inside banners and product mini-cards.
class PurelySplashCurvePainter extends CustomPainter {
  const PurelySplashCurvePainter({
    required this.splashColor,
    this.shadowColor = const Color(0x260F172A),
    this.rightAnchored = true,
  });

  final Color splashColor;
  final Color shadowColor;
  final bool rightAnchored;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path();
    if (rightAnchored) {
      path
        ..moveTo(w * 0.42, h)
        ..quadraticBezierTo(w * 0.56, h * 0.28, w, h * 0.14)
        ..lineTo(w, h)
        ..close();
    } else {
      path
        ..moveTo(0, h * 0.16)
        ..quadraticBezierTo(w * 0.44, h * 0.30, w * 0.58, h)
        ..lineTo(0, h)
        ..close();
    }
    canvas.drawPath(path, Paint()..color = splashColor);

    final floorCenter = Offset(rightAnchored ? w * 0.78 : w * 0.22, h * 0.88);
    canvas.drawOval(
      Rect.fromCenter(center: floorCenter, width: w * 0.30, height: h * 0.14),
      Paint()..color = shadowColor,
    );
  }

  @override
  bool shouldRepaint(covariant PurelySplashCurvePainter oldDelegate) =>
      oldDelegate.splashColor != splashColor ||
      oldDelegate.rightAnchored != rightAnchored;
}

/// Delicate HappiLoop hand-drawn curved vector arrow directing eye flow from
/// offer headline straight toward the 3D hero product.
class CurvedPointerArrowPainter extends CustomPainter {
  const CurvedPointerArrowPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final curve = Path()
      ..moveTo(w * 0.10, h * 0.72)
      ..quadraticBezierTo(w * 0.48, h * 0.18, w * 0.88, h * 0.42);
    canvas.drawPath(curve, paint);

    final head = Path()
      ..moveTo(w * 0.72, h * 0.26)
      ..lineTo(w * 0.90, h * 0.42)
      ..lineTo(w * 0.74, h * 0.58);
    canvas.drawPath(head, paint);
  }

  @override
  bool shouldRepaint(covariant CurvedPointerArrowPainter oldDelegate) =>
      oldDelegate.color != color;
}
