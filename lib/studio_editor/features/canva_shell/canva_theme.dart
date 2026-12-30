import 'package:flutter/material.dart';

/// Authentic Canva-inspired light clean visual tokens paired with `#00C4CC -> #7D2AE8`
/// signature gradients and `#8B3DFF` violet active selection highlights.
abstract final class CanvaStudioTokens {
  static const Color headerTeal = Color(0xFF00C4CC);
  static const Color headerViolet = Color(0xFF7D2AE8);
  static const Color selectionViolet = Color(0xFF8B3DFF);

  static const Color surfaceWhite = Color(0xFAFFFFFF);
  static const Color surfaceSoft = Color(0xFFF1F5F9);
  static const Color surfaceMuted = Color(0xFFE2E8F0);
  static const Color borderLight = Color(0xFFCBD5E1);

  static const Color inkPrimary = Color(0xFF0F172A);
  static const Color inkSecondary = Color(0xFF475569);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [headerTeal, headerViolet],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient cardAccentGradient = LinearGradient(
    colors: [Color(0xFF0EA5E9), headerViolet],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const List<BoxShadow> floatingShadow = <BoxShadow>[
    BoxShadow(color: Color(0x2E0F172A), blurRadius: 14, offset: Offset(0, 4)),
  ];
}

class CanvaMiniChip extends StatelessWidget {
  const CanvaMiniChip({
    super.key,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
          decoration: BoxDecoration(
            color: active
                ? CanvaStudioTokens.headerViolet.withValues(alpha: 0.14)
                : CanvaStudioTokens.surfaceSoft,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active
                  ? CanvaStudioTokens.headerViolet
                  : CanvaStudioTokens.borderLight,
              width: 0.9,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: active
                  ? CanvaStudioTokens.headerViolet
                  : CanvaStudioTokens.inkPrimary,
              fontSize: 9.5,
              fontWeight: active ? FontWeight.w800 : FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class CanvaDrawerPrimaryCta extends StatelessWidget {
  const CanvaDrawerPrimaryCta({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.gradient = true,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool gradient;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            gradient: gradient ? CanvaStudioTokens.brandGradient : null,
            color: gradient ? null : CanvaStudioTokens.surfaceSoft,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: gradient ? Colors.white24 : CanvaStudioTokens.borderLight,
              width: 0.9,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: gradient ? Colors.white : CanvaStudioTokens.headerViolet,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: gradient
                        ? Colors.white
                        : CanvaStudioTokens.inkPrimary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
