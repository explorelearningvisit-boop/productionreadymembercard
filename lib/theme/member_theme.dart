import 'package:flutter/material.dart';

/// Semantic tokens for BAD GYM's Member Intelligence dashboard.
///
/// OWNER OVERRIDE — 2026-12-13 b99 (Dessert Pop unified theme): the
/// owner supplied four dessert-poster references (Ice Cream Parlor:
/// cream peach field, teal+pink bubbly type, ribbon banners; Milk
/// Shake: hot-magenta splash, playful white display type; Strawberry
/// Smoothie: deep-red field, white arch panel, script + bold type,
/// white ORDER pill; Blueberry Mint: purple gradient, script +
/// distressed bold, ribbon + price badge). Common language: warm
/// cream canvas, saturated pink/purple/teal accents, pill CTAs,
/// ribbon/badge chips, playful display type. Supersedes b96 Pastel
/// Glass; graphics, structure, data, geometry and copy untouched.

abstract final class MemberTheme {
  /// Sage page background — the ZERO reference outer field, lightened
  /// for a phone canvas so white cards pop like the reference card.
  static const canvas = Color(0xFFFFF3E4);
  static const neuMist = Color(0xFFFDEBD3);
  static const neuPearl = Color(0xFFFFF9F0);
  static const neuRecess = Color(0xFFF8DCC8);
  static const neuLavender = Color(0xFF7B2CBF);
  static const neuBlue = Color(0xFF0FA3A3);
  static const neuPink = Color(0xFFD9342B);
  static const neuLavenderTint = Color(0xFFF0E4FB);
  static const neuBlueTint = Color(0xFFD9F2F0);
  static const neuPinkTint = Color(0xFFFDECEA);
  static const neuSuccess = Color(0xFF0FA3A3);
  static const neuWarning = Color(0xFFE8A100);
  static const neuCritical = Color(0xFFD9342B);

  /// Soft-UI neumorphism (Style Guide spec): bottom layer #A6B4C8
  /// shadow + top layer white highlight, mobile-scaled.
  static const neuRaisedShadows = <BoxShadow>[
    BoxShadow(color: Color(0xCCFFFFFF), offset: Offset(-6, -6), blurRadius: 12),
    BoxShadow(color: Color(0x73E3CDB2), offset: Offset(6, 6), blurRadius: 14),
  ];
  static const neuSoftShadows = <BoxShadow>[
    BoxShadow(color: Color(0xB3FFFFFF), offset: Offset(-3, -3), blurRadius: 6),
    BoxShadow(color: Color(0x59E3CDB2), offset: Offset(3, 3), blurRadius: 7),
  ];
  // Kept as compatibility names for older preview surfaces.
  static const burgundy = emeraldDeep;
  static const burgundyMid = Color(0xFF9BE51F);
  static const burgundyBright = emerald;
  // Deep lime-green action (readable on white); the bright lime below is
  // reserved for fills/price blocks where ink sits on top of it.
  static const emerald = Color(0xFF0FA3A3);
  static const emeraldDeep = Color(0xFF0B7C7C);
  static const forest = Color(0xFF4A1942);
  static const forestInk = Color(0xFF3A2230);
  static const lime = Color(0xFFBFE33A);
  static const limeDeep = Color(0xFF7B2CBF);
  static const sage = Color(0xFFFBD3E4);
  static const sageSoft = Color(0xFFFDEBD3);

  // Kept name for compatibility; value is now the cabbage price-block lime.
  static const gold = Color(0xFFFFC93C);
  static const goldSoft = Color(0xFF6B5000);

  static const green = emerald;
  static const rose = Color(0xFFD9342B);
  static const amber = Color(0xFFE8A100);
  static const holiday = Color(0xFFF88AB0);
  static const off = Color(0xFF7E9184);

  /// Primary type colour: cabbage-card near-black with a green soul.
  static const ink = Color(0xFF3A2230);
  static const muted = Color(0xFF9A7B84);
  static const mutedSoft = Color(0xFFC4A3AD);

  static const surface = Color(0xFFFFFFFF);
  static const glass = Color(0xFFFFF9F0);
  static const raised = Color(0xFFFFFFFF);
  static const glassEdge = Color(0xFFF3D3C8);

  /// Primary interaction accent: deep lime-green (ZERO deep case family).
  static const neon = Color(0xFF0FA3A3);
  static const neonDim = Color(0xFF0B7C7C);

  // Whole tint family stays inside the green mono-palette of the refs.
  static const sky = Color(0xFFD9F2F0);
  static const skyInk = Color(0xFF0B7C7C);
  static const mint = Color(0xFFDFF5E9);
  static const lavender = Color(0xFFF0E4FB);
  static const ice = Color(0xFFFDE7F3);
  static const iceInk = Color(0xFFC2185B);

  static const purple = Color(0xFF7B2CBF);
  static const deepPurple = Color(0xFF3B1470);
  static const framePurple = Color(0xFF9D4EDD);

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
        backgroundColor: const Color(0xFF3A2230),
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
        inactiveTrackColor: const Color(0xFFF3D3C8),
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
              : const Color(0xFFF3D3C8);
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
      frameGradient: const [Color(0xFFFFFFFF), Color(0xFFFFF6EC)],
      canvasGradient: const [
        Color(0xFFFFF3E4),
        Color(0xFFFDE7F3),
        Color(0xFFF0E4FB),
      ],
      railGradient: const [Color(0xFFFFFFFF), Color(0xFFFFF9F0)],
      checkInGradient: const [Color(0xFF9D4EDD), Color(0xFF7B2CBF)],
      progressGradient: const [Color(0xFFFF2E88), Color(0xFF9D4EDD)],
      frameRim: const Color(0xFFF3D3C8),
      panelEdge: const Color(0xFFF8DCC8),
      accent: const Color(0xFF0FA3A3),
      accentSoft: const Color(0xFFDFF5E9),
      railSelected: const Color(0xFFF0E4FB),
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
