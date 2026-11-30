import 'package:flutter/material.dart';

/// Semantic tokens for BAD GYM's Pink + Pearl member dashboard.
abstract final class MemberTheme {
  static const canvas = Color(0xFFFBE8EE);
  static const burgundy = Color(0xFF8E174B);
  static const burgundyMid = Color(0xFFB62968);
  static const burgundyBright = Color(0xFFD23F7E);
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
  static const muted = Color(0xFF765565);
  static const mutedSoft = Color(0xFF9B8290);

  static const surface = Color(0xFFFFF8FA);
  static const glass = Color(0xFFFBE8EE);
  static const raised = Color(0xFFF8DDE7);
  static const glassEdge = Color(0xFFEAC6D5);

  static const sky = Color(0xFFEEF0F4);
  static const skyInk = Color(0xFF236C98);
  static const mint = Color(0xFFD9EFE3);
  static const lavender = Color(0xFFF3E3F0);
  static const ice = Color(0xFFF8EDF2);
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

    // All plans share the owner-approved Pink + Pearl shell; tier identity stays in the badge.
    return MemberPlanPalette(
      planName: isSpark ? 'Spark' : isSilver ? 'Silver' : isDiamond ? 'Diamond' : 'Gold',
      frameGradient: const [
        Color(0xFFF2D5E0),
        Color(0xFFE9B5C9),
        Color(0xFFF9E8EE),
      ],
      canvasGradient: const [
        Color(0xFFFBE8EE),
        Color(0xFFF7DDE7),
        Color(0xFFFFF8FA),
      ],
      railGradient: const [Color(0xFFD74784), Color(0xFF9C1D56)],
      checkInGradient: const [
        Color(0xFFE64B8D),
        Color(0xFFCB2D73),
        Color(0xFFA91B5A),
      ],
      progressGradient: const [
        Color(0xFFE74E91),
        Color(0xFFCB2C73),
        Color(0xFFA91B5A),
      ],
      frameRim: const Color(0xFFFFF5F8),
      panelEdge: const Color(0xFFEAC6D5),
      accent: MemberTheme.burgundyBright,
      accentSoft: const Color(0xFFF8DDE7),
      railSelected: const Color(0xFFFFF4F7),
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
