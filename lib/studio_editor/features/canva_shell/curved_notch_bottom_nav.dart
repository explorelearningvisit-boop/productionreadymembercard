import 'package:flutter/material.dart';

/// Item descriptor for [CurvedNotchBottomNav].
class CurvedNavItem {
  const CurvedNavItem({
    required this.keyId,
    required this.icon,
    required this.label,
  });

  final String keyId;
  final IconData icon;
  final String label;
}

/// Animated Figma-inspired **Curved-Notch Capsule Navigation Bar** (from owner
/// Image 2): a dark translucent capsule whose smooth concave Bezier dip tracks
/// the active neon-lime popped-out circular icon. Respects `disableAnimationsOf`.
class CurvedNotchBottomNav extends StatelessWidget {
  const CurvedNotchBottomNav({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    this.accentColor = const Color(0xFF39FF14),
    this.height = 54.0,
  });

  final List<CurvedNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final Color accentColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final safeIdx = selectedIndex.clamp(0, items.length - 1);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final duration = reduced
        ? Duration.zero
        : const Duration(milliseconds: 280);

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth.clamp(180.0, 420.0);
        final slotW = w / items.length;
        final targetCenterX = slotW * (safeIdx + 0.5);

        return SizedBox(
          key: const ValueKey('curved-notch-bottom-nav'),
          width: w,
          height: height + 16.0,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: targetCenterX),
            duration: duration,
            curve: Curves.easeOutCubic,
            builder: (context, notchX, _) {
              return Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.bottomCenter,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: height,
                    child: CustomPaint(
                      painter: _CurvedCapsulePainter(
                        notchX: notchX,
                        barColor: const Color(0xEB18181B),
                      ),
                    ),
                  ),
                  Positioned(
                    left: (notchX - 21.0).clamp(4.0, w - 46.0),
                    top: 0,
                    child: IgnorePointer(
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: accentColor,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: accentColor.withValues(alpha: 0.45),
                              blurRadius: 12,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Icon(
                          items[safeIdx].icon,
                          size: 20,
                          color: const Color(0xFF0A0A0A),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: height,
                    child: Row(
                      children: [
                        for (int i = 0; i < items.length; i++)
                          Expanded(
                            child: Semantics(
                              button: true,
                              selected: i == safeIdx,
                              label: items[i].label,
                              child: InkWell(
                                key: ValueKey(items[i].keyId),
                                onTap: () => onSelect(i),
                                borderRadius: BorderRadius.circular(18),
                                child: SizedBox(
                                  height: height,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      if (i != safeIdx)
                                        Icon(
                                          items[i].icon,
                                          size: 17,
                                          color: Colors.white70,
                                        ),
                                      const SizedBox(height: 2),
                                      Text(
                                        items[i].label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: i == safeIdx
                                              ? accentColor
                                              : Colors.white70,
                                          fontSize: 8.4,
                                          fontWeight: i == safeIdx
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _CurvedCapsulePainter extends CustomPainter {
  const _CurvedCapsulePainter({required this.notchX, required this.barColor});

  final double notchX;
  final Color barColor;

  @override
  void paint(Canvas canvas, Size size) {
    const r = 18.0;
    const notchHalfW = 30.0;
    const notchDepth = 20.0;
    final cx = notchX.clamp(r + notchHalfW, size.width - r - notchHalfW);

    final path = Path()
      ..moveTo(r, 0)
      ..lineTo(cx - notchHalfW, 0)
      ..cubicTo(
        cx - notchHalfW * 0.55,
        0,
        cx - notchHalfW * 0.65,
        notchDepth,
        cx,
        notchDepth,
      )
      ..cubicTo(
        cx + notchHalfW * 0.65,
        notchDepth,
        cx + notchHalfW * 0.55,
        0,
        cx + notchHalfW,
        0,
      )
      ..lineTo(size.width - r, 0)
      ..quadraticBezierTo(size.width, 0, size.width, r)
      ..lineTo(size.width, size.height - r)
      ..quadraticBezierTo(size.width, size.height, size.width - r, size.height)
      ..lineTo(r, size.height)
      ..quadraticBezierTo(0, size.height, 0, size.height - r)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..close();

    canvas.drawShadow(path, const Color(0x55000000), 8, false);
    canvas.drawPath(path, Paint()..color = barColor);
  }

  @override
  bool shouldRepaint(covariant _CurvedCapsulePainter oldDelegate) =>
      oldDelegate.notchX != notchX || oldDelegate.barColor != barColor;
}
