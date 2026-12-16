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
class RadialBenefitHaloBar extends StatelessWidget {
  const RadialBenefitHaloBar({
    required this.accentColor,
    required this.secondaryColor,
    this.compact = false,
    super.key,
  });

  final Color accentColor;
  final Color secondaryColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    const items = <(IconData, String)>[
      (Icons.verified_rounded, 'Verified Pass'),
      (Icons.bolt_rounded, 'Instant Scan'),
      (Icons.local_fire_department_rounded, 'Daily Streak'),
      (Icons.eco_rounded, 'Clean Goals'),
    ];
    return Container(
      key: const ValueKey('uiux-radial-callouts'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 5 : 7,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accentColor.withValues(alpha: 0.14),
            secondaryColor.withValues(alpha: 0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.35),
          width: 0.8,
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: compact ? 9 : 10,
                    color: secondaryColor,
                  ),
                ),
              Icon(items[i].$1, size: compact ? 9.5 : 10.5, color: accentColor),
              const SizedBox(width: 2.5),
              Text(
                items[i].$2,
                style: TextStyle(
                  color: const Color(0xFF1E293B),
                  fontFamily: 'PlusJakartaSans',
                  fontSize: compact ? 8.2 : 9.0,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
