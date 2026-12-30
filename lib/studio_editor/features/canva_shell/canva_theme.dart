import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Authentic Canva flow fused with Apple-inspired **Translucent Liquid Glass**
/// surfaces (`BackdropFilter` + luminous rim) and `#00C4CC -> #7D2AE8` active signals.
abstract final class CanvaStudioTokens {
  static const Color headerTeal = Color(0xFF00C4CC);
  static const Color headerViolet = Color(0xFF7D2AE8);
  static const Color selectionViolet = Color(0xFF8B3DFF);

  /// Translucent liquid frosted glass surfaces so the canvas behind glows through.
  static const Color surfaceWhite = Color(0xD8FFFFFF);
  static const Color surfaceSoft = Color(0xCCF1F5F9);
  static const Color surfaceMuted = Color(0xBBE2E8F0);
  static const Color borderLight = Color(0x99FFFFFF);
  static const Color borderSubtle = Color(0xFFCBD5E1);

  static const Color inkPrimary = Color(0xFF0F172A);
  static const Color inkSecondary = Color(0xFF475569);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [headerTeal, headerViolet],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient liquidGlassGradient = LinearGradient(
    colors: [Color(0xE6FFFFFF), Color(0xCCF1F5F9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardAccentGradient = LinearGradient(
    colors: [Color(0xFF0EA5E9), headerViolet],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const List<BoxShadow> floatingShadow = <BoxShadow>[
    BoxShadow(color: Color(0x280F172A), blurRadius: 16, offset: Offset(0, 6)),
  ];
}

/// Reusable frosted Liquid Glass wrapper for Canva drawers, docks, and rails.
class CanvaLiquidGlassSurface extends StatelessWidget {
  const CanvaLiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 14.0,
    this.blurSigma = 16.0,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final double borderRadius;
  final double blurSigma;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            gradient: CanvaStudioTokens.liquidGlassGradient,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.78),
              width: 1.1,
            ),
            boxShadow: CanvaStudioTokens.floatingShadow,
          ),
          child: child,
        ),
      ),
    );
  }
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
                ? CanvaStudioTokens.headerViolet.withValues(alpha: 0.16)
                : CanvaStudioTokens.surfaceSoft,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active
                  ? CanvaStudioTokens.headerViolet
                  : CanvaStudioTokens.borderSubtle,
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7.5),
          decoration: BoxDecoration(
            gradient: gradient ? CanvaStudioTokens.brandGradient : null,
            color: gradient ? null : CanvaStudioTokens.surfaceSoft,
            borderRadius: BorderRadius.circular(10),
            border: gradient
                ? null
                : Border.all(color: CanvaStudioTokens.borderSubtle, width: 0.9),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: gradient ? Colors.white : CanvaStudioTokens.inkPrimary,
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
