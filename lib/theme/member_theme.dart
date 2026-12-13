import 'package:flutter/material.dart';

/// Semantic tokens for BAD GYM's Member Intelligence dashboard.
///
/// OWNER OVERRIDE — 2026-12-13 (Quick-commerce visual language): the owner
/// supplied ten BAD GYM reference screenshots and asked for their visual
/// language to be applied strictly — warm ivory canvas, white hairline
/// cards, near-black display type, green primary action, yellow offer
/// chips, blue links, red price-drop accents and pastel tag tints. It
/// supersedes the 2026-12-12 light-neumorphism token pass; structure,
/// data, geometry and copy remain untouched.

abstract final class MemberTheme {
  /// Warm ivory page background — the quick-commerce reference canvas.
  static const canvas = Color(0xFFFBF6EC);
  static const neuMist = Color(0xFFF7F1E5);
  static const neuPearl = Color(0xFFFFFCF5);
  static const neuRecess = Color(0xFFF3ECDE);
  static const neuLavender = Color(0xFF0C831F);
  static const neuBlue = Color(0xFF0A6BD6);
  static const neuPink = Color(0xFFD9342B);
  static const neuLavenderTint = Color(0xFFE8F6EA);
  static const neuBlueTint = Color(0xFFEAF2FF);
  static const neuPinkTint = Color(0xFFFDECEA);
  static const neuSuccess = Color(0xFF0C831F);
  static const neuWarning = Color(0xFFE8A100);
  static const neuCritical = Color(0xFFD9342B);

  /// Flat quick-commerce lift: the references rely on hairline borders and
  /// one soft ambient shadow, never a bevel pair. These names stay for
  /// compatibility with the studio surfaces that reference them.
  static const neuRaisedShadows = <BoxShadow>[
    BoxShadow(color: Color(0x14000000), offset: Offset(0, 4), blurRadius: 10),
  ];
  static const neuSoftShadows = <BoxShadow>[
    BoxShadow(color: Color(0x0D000000), offset: Offset(0, 2), blurRadius: 7),
  ];
  // Kept as compatibility names for older preview surfaces.
  static const burgundy = emeraldDeep;
  static const burgundyMid = Color(0xFF9BE51F);
  static const burgundyBright = emerald;
  // Semantic success green in the light system (was neon lime).
  static const emerald = Color(0xFF0C831F);
  static const emeraldDeep = Color(0xFF0F9D26);
  static const forest = Color(0xFF12301C);
  static const forestInk = Color(0xFF0B120D);

  static const gold = Color(0xFFFFC93C);
  static const goldSoft = Color(0xFF6B5000);

  static const green = emerald;
  static const rose = Color(0xFFD9342B);
  static const amber = Color(0xFFE8A100);
  static const holiday = Color(0xFF7A3FF2);
  static const off = Color(0xFF7E9184);

  /// Primary type colour on the warm canvas: near-black, never navy.
  static const ink = Color(0xFF1C1C1C);
  static const muted = Color(0xFF6E6E6E);
  static const mutedSoft = Color(0xFF9A9A9A);

  static const surface = Color(0xFFFFFFFF);
  static const glass = Color(0xFFFFFCF6);
  static const raised = Color(0xFFFFFFFF);
  static const glassEdge = Color(0xFFEAE3D6);

  /// Primary interaction accent: the reference green action colour.
  static const neon = Color(0xFF0C831F);
  static const neonDim = Color(0xFF0A6E1A);

  static const sky = Color(0xFFEAF2FF);
  static const skyInk = Color(0xFF0A6BD6);
  static const mint = Color(0xFFE8F6EA);
  static const lavender = Color(0xFFEFEAFB);
  static const ice = Color(0xFFEAF2FF);
  static const iceInk = Color(0xFF0A6BD6);

  static const purple = Color(0xFF7A3FF2);
  static const deepPurple = Color(0xFF16092E);
  static const framePurple = Color(0xFF3B2A6E);

  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: neuLavender,
          brightness: Brightness.light,
        ).copyWith(
          primary: neon,
          secondary: gold,
          surface: surface,
          onSurface: ink,
          error: rose,
        );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'PlusJakartaSans',
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      visualDensity: VisualDensity.standard,
      splashFactory: InkRipple.splashFactory,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          side: const BorderSide(color: Color(0xFFEAE3D6), width: 1.2),
          textStyle: const TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1C1C1C),
        contentTextStyle: const TextStyle(
          fontFamily: 'PlusJakartaSans',
          color: Colors.white,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: emerald,
        inactiveTrackColor: const Color(0xFFEAE3D6),
        thumbColor: emeraldDeep,
        overlayColor: emerald.withOpacity(0.14),
        trackHeight: 5,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? Colors.white
              : const Color(0xFF9A9A9A);
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? emerald
              : const Color(0xFFEAE3D6);
        }),
      ),
      textTheme: Typography.material2021().black.apply(
        fontFamily: 'PlusJakartaSans',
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
        ? const [Color(0xFF1CC660), Color(0xFF0A8A3C), Color(0xFF045622)]
        : isSilver
        ? const [
            Color(0xFFFFFFFF),
            Color(0xFFE7EEF5),
            Color(0xFFBAC8D8),
            Color(0xFF94A6BC),
          ]
        : isDiamond
        ? const [Color(0xFFE5F5FC), Color(0xFF9CCFE0)]
        : const [Color(0xFFFFE65A), Color(0xFFF5B318)];
    final badgeText = isSpark
        ? Colors.white
        : isSilver
        ? const Color(0xFF14202E)
        : isDiamond
        ? const Color(0xFF174B62)
        : const Color(0xFF2B1800);

    return MemberPlanPalette(
      planName: isSpark
          ? 'Spark'
          : isSilver
          ? 'Silver'
          : isDiamond
          ? 'Diamond'
          : 'Gold',
      frameGradient: const [Color(0xFFFFFFFF), Color(0xFFFFFCF5)],
      canvasGradient: const [
        Color(0xFFFBF6EC),
        Color(0xFFFFF9EF),
        Color(0xFFF7F1E5),
      ],
      railGradient: const [Color(0xFFFFFFFF), Color(0xFFFFFCF5)],
      checkInGradient: const [Color(0xFF0C831F), Color(0xFF12A02A)],
      progressGradient: const [Color(0xFF0C831F), Color(0xFF37B24D)],
      frameRim: const Color(0xFFEAE3D6),
      panelEdge: const Color(0xFFEDE7DC),
      accent: const Color(0xFF0C831F),
      accentSoft: const Color(0xFFE8F6EA),
      railSelected: const Color(0xFFFFF3CF),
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
