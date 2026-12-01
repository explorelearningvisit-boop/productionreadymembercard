import 'package:flutter/material.dart';

/// Semantic tokens for BAD GYM's Purple Neon + Gold + Pearl member dashboard.
abstract final class MemberTheme {
  static const canvas = Color(0xFFF3ECFF);
  static const burgundy = Color(0xFF4A078E);
  static const burgundyMid = Color(0xFF6B0AC9);
  static const burgundyBright = Color(0xFF8C1EE8);
  static const emerald = Color(0xFF10BA4A);
  static const emeraldDeep = Color(0xFF0A6E2A);
  static const forest = Color(0xFF5B09AE);
  static const forestInk = Color(0xFF3B0473);

  static const gold = Color(0xFFFFE04D);
  static const goldSoft = Color(0xFFFFF4B7);

  static const green = emerald;
  static const rose = Color(0xFFE0182E);
  static const amber = Color(0xFFD69A2D);
  static const holiday = Color(0xFF7B2AD6);
  static const off = Color(0xFF757982);

  static const ink = Color(0xFF170B2B);
  static const muted = Color(0xFF5E4E78);
  static const mutedSoft = Color(0xFF8A7BA3);

  static const surface = Color(0xFFFAF6FF);
  static const glass = Color(0xFFFAF6FF);
  static const raised = Color(0xFFECE2FA);
  static const glassEdge = Color(0xFFD8BFF5);

  static const sky = Color(0xFFDDF3FC);
  static const skyInk = Color(0xFF1058B8);
  static const mint = Color(0xFFD2F9DD);
  static const lavender = Color(0xFFF4E6FF);
  static const ice = Color(0xFFEEF4FF);
  static const iceInk = Color(0xFF234BE6);

  static const purple = Color(0xFF6B0AC9);
  static const deepPurple = Color(0xFF34036A);
  static const framePurple = Color(0xFF4E0897);

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: purple,
      brightness: Brightness.light,
    ).copyWith(primary: purple, secondary: gold, surface: surface, error: rose);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      visualDensity: VisualDensity.standard,
      splashFactory: InkRipple.splashFactory,
      textTheme: Typography.material2021().black.apply(
        bodyColor: ink,
        displayColor: ink,
      ),
    );
  }
}

@immutable
class MemberPlanPalette {
  const MemberPlanPalette({
    required this.planName,
    required this.frameGradient,
    required this.canvasGradient,
    required this.railGradient,
    required this.checkInGradient,
    required this.progressGradient,
    required this.frameRim,
    required this.panelEdge,
    required this.accent,
    required this.accentSoft,
    required this.railSelected,
    required this.planBadgeGradient,
    required this.planBadgeText,
    required this.surface,
  });

  final String planName;
  final List<Color> frameGradient;
  final List<Color> canvasGradient;
  final List<Color> railGradient;
  final List<Color> checkInGradient;
  final List<Color> progressGradient;
  final Color frameRim;
  final Color panelEdge;
  final Color accent;
  final Color accentSoft;
  final Color railSelected;
  final List<Color> planBadgeGradient;
  final Color planBadgeText;
  final Color surface;

  static MemberPlanPalette forPlan(String plan) {
    final normalized = plan.toLowerCase();
    final isSpark = normalized.contains('spark');
    final isSilver = normalized.contains('silver');
    final isDiamond = normalized.contains('diamond');

    final badge = isSpark
        ? const [Color(0xFFDDF5C7), Color(0xFF8ACD79)]
        : isSilver
        ? const [Color(0xFFF0F4F6), Color(0xFFB9C9D0)]
        : isDiamond
        ? const [Color(0xFFE5F5FC), Color(0xFF9CCFE0)]
        : const [Color(0xFFFFE758), Color(0xFFF5A70A)];
    final badgeText = isSpark
        ? const Color(0xFF174D35)
        : isSilver
        ? const Color(0xFF334C59)
        : isDiamond
        ? const Color(0xFF174B62)
        : const Color(0xFF2B1600);

    return MemberPlanPalette(
      planName: isSpark
          ? 'Spark'
          : isSilver
          ? 'Silver'
          : isDiamond
          ? 'Diamond'
          : 'Gold',
      frameGradient: const [
        Color(0xFF420780),
        Color(0xFF37056D),
        Color(0xFF540AA3),
      ],
      canvasGradient: const [
        Color(0xFF560AA7),
        Color(0xFF3A0576),
        Color(0xFF4E0B95),
      ],
      railGradient: const [Color(0xFF5D08AF), Color(0xFF34036C)],
      checkInGradient: const [
        Color(0xFF7B0CE0),
        Color(0xFF5B04AA),
        Color(0xFF3E0279),
      ],
      progressGradient: const [Color(0xFF28F064), Color(0xFF04AF3A)],
      frameRim: const Color(0xFFFFDF73),
      panelEdge: const Color(0xFFDCC4F7),
      accent: MemberTheme.purple,
      accentSoft: const Color(0xFFF2E8FF),
      railSelected: const Color(0xFFFFFFFF),
      planBadgeGradient: badge,
      planBadgeText: badgeText,
      surface: MemberTheme.surface,
    );
  }
}

class MemberPlanTheme extends InheritedWidget {
  const MemberPlanTheme({
    required this.palette,
    required super.child,
    super.key,
  });

  final MemberPlanPalette palette;

  static MemberPlanPalette of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<MemberPlanTheme>();
    assert(scope != null, 'MemberPlanTheme is missing above this context');
    return scope!.palette;
  }

  @override
  bool updateShouldNotify(MemberPlanTheme oldWidget) =>
      palette.planName != oldWidget.palette.planName ||
      palette.planBadgeGradient != oldWidget.palette.planBadgeGradient;
}
