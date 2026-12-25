import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../studio_editor/studio_controller.dart';
import '../studio_editor/studio_models.dart';
import 'member_theme.dart';

/// Shared adaptive surface & contrast tokens so ALL dashboard sub-surfaces
/// (Attendance analytics, Workout/Payment/Body modules, charts, KPI cells,
/// and Gym Storefront cards) harmonize cleanly with Frosted Glass, Cosmic/Neon
/// Dark themes, and Pearl Light themes without opaque white mismatches.
class DashboardSurfacePalette {
  const DashboardSurfacePalette({
    required this.theme,
    required this.isFrosted,
    required this.isDarkSurface,
    required this.panelOpacity,
  });

  final StudioDesignTheme theme;
  final bool isFrosted;
  final bool isDarkSurface;
  final double panelOpacity;

  factory DashboardSurfacePalette.resolve() {
    final dbg = LayoutDebugController.instance;
    final theme = dbg.effectiveDesignTheme;
    final isFrosted =
        theme.surfaceStyle == StudioSurfaceStyle.glass &&
        theme.name.toLowerCase().contains('frost');
    final isDarkSurface =
        theme.isDarkPassCard ||
        theme.isDarkKpiCard ||
        Color(theme.cardSurfaceTop).computeLuminance() < 0.35;
    return DashboardSurfacePalette(
      theme: theme,
      isFrosted: isFrosted,
      isDarkSurface: isDarkSurface,
      panelOpacity: dbg.panelOpacity,
    );
  }

  double get frostSigma =>
      isFrosted ? (6.0 + panelOpacity * 14.0).clamp(6.0, 20.0) : 0.0;

  Color get ink => isDarkSurface ? const Color(0xFFF8FAFC) : MemberTheme.ink;

  Color get muted =>
      isDarkSurface ? const Color(0xFFCBD5E1) : MemberTheme.muted;

  Color get hairline => isDarkSurface
      ? Colors.white.withValues(alpha: isFrosted ? 0.16 : 0.14)
      : const Color(0xFFE1E5ED);

  Color get borderColor => (isFrosted || isDarkSurface)
      ? Color(theme.cardBorder).withValues(alpha: isFrosted ? 0.56 : 0.44)
      : const Color(0xFFE1E5ED);

  Color get subtleFill => isDarkSurface
      ? Colors.white.withValues(alpha: isFrosted ? 0.12 : 0.10)
      : const Color(0xFFF1F5F9);

  Color get accentInk => isDarkSurface
      ? Color.lerp(Color(theme.accentSecondary), Colors.white, 0.35)!
      : Color(theme.accentPrimary);

  LinearGradient panelGradient({
    List<Color>? lightFallback,
    double opacityScale = 1.0,
  }) {
    if (isFrosted) {
      final aTop = ((0.16 + panelOpacity * 0.62) * opacityScale).clamp(
        0.12,
        0.84,
      );
      final aBot = (aTop * 0.84).clamp(0.10, 0.80);
      return LinearGradient(
        colors: [
          Color(theme.cardSurfaceTop).withValues(alpha: aTop),
          Color(theme.cardSurfaceBottom).withValues(alpha: aBot),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    }
    if (isDarkSurface) {
      return LinearGradient(
        colors: [
          Color(theme.cardSurfaceTop).withValues(alpha: 0.86),
          Color(theme.cardSurfaceBottom).withValues(alpha: 0.80),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    }
    return LinearGradient(
      colors: lightFallback ?? const [Color(0xFFFFFFFF), Color(0xFFF7F8FC)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );
  }

  LinearGradient subCardGradient({Color? tint, double tintStrength = 0.14}) {
    if (isFrosted) {
      final topBase = Color(theme.cardSurfaceTop);
      final botBase = Color(theme.cardSurfaceBottom);
      final alpha = (0.14 + panelOpacity * 0.42).clamp(0.12, 0.62);
      final c1 = tint == null
          ? topBase
          : Color.lerp(topBase, tint, tintStrength * 0.7)!;
      final c2 = tint == null
          ? botBase
          : Color.lerp(botBase, tint, tintStrength)!;
      return LinearGradient(
        colors: [
          c1.withValues(alpha: alpha),
          c2.withValues(alpha: (alpha * 0.88).clamp(0.10, 0.58)),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    }
    if (isDarkSurface) {
      final topBase = Color.lerp(
        Color(theme.cardSurfaceTop),
        const Color(0xFF0F172A),
        0.25,
      )!;
      final botBase = Color.lerp(
        Color(theme.cardSurfaceBottom),
        const Color(0xFF111827),
        0.25,
      )!;
      final c1 = tint == null
          ? topBase
          : Color.lerp(topBase, tint, tintStrength * 0.65)!;
      final c2 = tint == null
          ? botBase
          : Color.lerp(botBase, tint, tintStrength * 1.1)!;
      return LinearGradient(
        colors: [c1.withValues(alpha: 0.76), c2.withValues(alpha: 0.86)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );
    }
    return LinearGradient(
      colors: [
        const Color(0xFFFFFFFF),
        tint == null
            ? const Color(0xFFF7F8FC)
            : Color.lerp(const Color(0xFFFFFFFF), tint, tintStrength)!,
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  Widget wrapPanelFrost(Widget child, {required BorderRadius borderRadius}) {
    if (!isFrosted) return child;
    return ClipRRect(
      borderRadius: borderRadius,
      clipBehavior: Clip.antiAlias,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: frostSigma, sigmaY: frostSigma),
        child: child,
      ),
    );
  }
}
