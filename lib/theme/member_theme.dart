import 'package:flutter/material.dart';

/// Semantic tokens for BAD GYM's Wine + Pearl member dashboard.
abstract final class MemberTheme {
  static const canvas = Color(0xFFFCF3EC);
  static const burgundy = Color(0xFF5C021F);
  static const burgundyMid = Color(0xFF84032F);
  static const burgundyBright = Color(0xFF9C0337);
  static const emerald = Color(0xFF0F8457);
  static const emeraldDeep = Color(0xFF07533E);
  static const forest = burgundyMid;
  static const forestInk = burgundy;

  static const gold = Color(0xFFFDE34F);
  static const goldSoft = Color(0xFFFFF4B7);

  static const green = emerald;
  static const rose = Color(0xFFC43E45);
  static const amber = Color(0xFFD69A2D);
  static const holiday = Color(0xFF766899);
  static const off = Color(0xFF7A8983);

  static const ink = Color(0xFF211116);
  static const muted = Color(0xFF725C62);
  static const mutedSoft = Color(0xFF96838A);

  static const surface = Color(0xFFFFFAF4);
  static const glass = Color(0xFFFCF3EC);
  static const raised = Color(0xFFFCEADA);
  static const glassEdge = Color(0xFFE8D6D5);

  static const sky = Color(0xFFEEF0F4);
  static const skyInk = Color(0xFF236C98);
  static const mint = Color(0xFFD9EFE3);
  static const lavender = Color(0xFFEFE6F4);
  static const ice = Color(0xFFEEF0F4);
  static const iceInk = Color(0xFF267CA3);

  // Compatibility aliases for older module code.
  static const purple = holiday;
  static const deepPurple = burgundy;
  static const framePurple = burgundyMid;

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: burgundy,
      brightness: Brightness.light,
    ).copyWith(
      primary: burgundy,
      secondary: gold,
      surface: surface,
      error: rose,
    );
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
                : const [Color(0xFFFFF4B7), Color(0xFFFDE34F)];
    final badgeText = isSpark
        ? const Color(0xFF174D35)
        : isSilver
            ? const Color(0xFF334C59)
            : isDiamond
                ? const Color(0xFF174B62)
                : const Color(0xFF543B0A);
    final tierAccent = isSilver
        ? const Color(0xFF557684)
        : isDiamond
            ? const Color(0xFF277D98)
            : MemberTheme.emerald;
    final tierAccentSoft = isSilver
        ? const Color(0xFFEAF0F2)
        : isDiamond
            ? const Color(0xFFE2F3F8)
            : const Color(0xFFD9EFE3);

    // All plans share the owner-approved Wine + Pearl shell; tier identity stays in the badge.
    return MemberPlanPalette(
      planName: isSpark ? 'Spark' : isSilver ? 'Silver' : isDiamond ? 'Diamond' : 'Gold',
      frameGradient: const [
        Color(0xFF5C021F),
        Color(0xFF84032F),
        Color(0xFF9C0337),
      ],
      canvasGradient: const [
        Color(0xFFFCF3EC),
        Color(0xFFFCEADA),
        Color(0xFFFFFAF4),
      ],
      railGradient: const [Color(0xFF5C021F), Color(0xFF3A0618)],
      checkInGradient: const [
        Color(0xFF0B6B49),
        Color(0xFF16885A),
        Color(0xFF07533E),
      ],
      progressGradient: const [
        Color(0xFF37B978),
        Color(0xFF0F8457),
        Color(0xFF08734B),
      ],
      frameRim: const Color(0xFFF1C9D3),
      panelEdge: const Color(0xFFE8D6D5),
      accent: tierAccent,
      accentSoft: tierAccentSoft,
      railSelected: MemberTheme.gold,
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
