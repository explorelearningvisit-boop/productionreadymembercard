import 'package:flutter/material.dart';

/// Semantic tokens for BAD GYM's Member Intelligence dashboard.
///
/// OWNER OVERRIDE — 2026-12-13 b101 (Neon Intelligence v2):
/// b100 ke dark neon base par owner ki complaint fix — white store/
/// activity surfaces, light panel borders aur muddy neumorphism ab
/// deep-glass surfaces hain; KPI tiles dark tinted glass + neon accent
/// (amber/violet/blue/green) with white type. Graphics, structure,
/// data, geometry and copy untouched.

abstract final class MemberTheme {
  // Shared dashboard geometry keeps cards and controls visually aligned.
  static const radiusSm = 10.0;
  static const radiusMd = 16.0;
  static const radiusLg = 22.0;
  static const borderHairline = 1.0;
  static const pageGutter = 16.0;
  static const sectionGap = 12.0;

  /// Sage page background — the ZERO reference outer field, lightened
  /// for a phone canvas so white cards pop like the reference card.
  static const canvas = Color(0xFFF3F6F9);
  static const neuMist = Color(0xFFE8EEF4);
  static const neuPearl = Color(0xFFFFFFFF);
  static const neuRecess = Color(0xFFE4EBF1);
  static const neuLavender = Color(0xFF9D4EDD);
  static const neuBlue = Color(0xFF22C55E);
  static const neuPink = Color(0xFFD9342B);
  static const neuLavenderTint = Color(0xFFEFE7FF);
  static const neuBlueTint = Color(0xFFDFF7EA);
  static const neuPinkTint = Color(0xFFFFE3E0);
  static const neuSuccess = Color(0xFF00C853);
  static const neuWarning = Color(0xFFE8A100);
  static const neuCritical = Color(0xFFD9342B);

  /// Neon glass depth: green glow top + deep bottom shadow.
  // Owner b126: LIGHT theme — soft grey depth + white top highlight.
  static const neuRaisedShadows = <BoxShadow>[
    BoxShadow(color: Color(0x1F16233A), offset: Offset(0, 4), blurRadius: 16),
    BoxShadow(color: Color(0x14FFFFFF), offset: Offset(0, -2), blurRadius: 8),
  ];
  static const neuSoftShadows = <BoxShadow>[
    BoxShadow(color: Color(0x14000000), offset: Offset(0, 2), blurRadius: 8),
    BoxShadow(color: Color(0x0AFFFFFF), offset: Offset(0, -1), blurRadius: 4),
  ];
  // Kept as compatibility names for older preview surfaces.
  static const burgundy = emeraldDeep;
  static const burgundyMid = Color(0xFF9BE51F);
  static const burgundyBright = emerald;
  // Deep lime-green action (readable on white); the bright lime below is
  // reserved for fills/price blocks where ink sits on top of it.
  static const emerald = Color(0xFF00C853);
  static const emeraldDeep = Color(0xFF00A152);
  static const forest = Color(0xFF14532D);
  static const forestInk = Color(0xFF050807);
  static const lime = Color(0xFFBFE33A);
  static const limeDeep = Color(0xFF00E676);
  static const sage = Color(0xFFCBD9E6);
  static const sageSoft = Color(0xFFE8EEF4);

  // Kept name for compatibility; value is now the cabbage price-block lime.
  static const gold = Color(0xFFFFC93C);
  static const goldSoft = Color(0xFFFFF3D6);

  static const green = emerald;
  static const rose = Color(0xFFD9342B);
  static const amber = Color(0xFFE8A100);
  static const holiday = Color(0xFFF88AB0);
  static const off = Color(0xFF7E9184);

  /// Primary type colour: cabbage-card near-black with a green soul.
  static const ink = Color(0xFF16233A);
  static const muted = Color(0xFF5E7186);
  static const mutedSoft = Color(0xFF8496AB);

  static const surface = Color(0xFFFFFFFF);
  static const glass = Color(0xFFFFFFFF);
  static const raised = Color(0xFFFFFFFF);
  static const glassEdge = Color(0xFFD7E1EC);
  static const divider = Color(0xFFE6EBEF);
  static const panelShadow = <BoxShadow>[
    BoxShadow(color: Color(0x120F2233), offset: Offset(0, 3), blurRadius: 12),
  ];

  /// Primary interaction accent: deep lime-green (ZERO deep case family).
  static const neon = Color(0xFF00C853);
  static const neonDim = Color(0xFF009624);

  // Whole tint family stays inside the green mono-palette of the refs.
  static const sky = Color(0xFFDCEBFF);
  static const skyInk = Color(0xFF4FC3F7);
  static const mint = Color(0xFFDFF7EA);
  static const lavender = Color(0xFFEFE7FF);
  static const ice = Color(0xFFE3EEF9);
  static const iceInk = Color(0xFF82B1FF);

  static const purple = Color(0xFF9D4EDD);
  static const deepPurple = Color(0xFF4C1D95);
  static const framePurple = Color(0xFF7C5CD6);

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
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          textStyle: const TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
          side: const BorderSide(color: Color(0xFFD7E1EC), width: 1.2),
          textStyle: const TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF16233A),
        contentTextStyle: const TextStyle(
          fontFamily: 'PlusJakartaSans',
          color: Colors.white,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: emerald,
        inactiveTrackColor: const Color(0xFFD7E1EC),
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
              : const Color(0xFFCBD9E6);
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
      frameGradient: const [Color(0xFFFFFFFF), Color(0xFFEFF5F0)],
      canvasGradient: const [
        Color(0xFFF3F6F9),
        Color(0xFFEAF3EE),
        Color(0xFFEDF1F8),
      ],
      railGradient: const [Color(0xFFFFFFFF), Color(0xFFEEF3F8)],
      checkInGradient: const [Color(0xFF00E676), Color(0xFF00C853)],
      progressGradient: const [Color(0xFF00E676), Color(0xFF00C853)],
      frameRim: const Color(0xFFD7E1EC),
      panelEdge: const Color(0xFFC9D6E4),
      accent: const Color(0xFF00C853),
      accentSoft: const Color(0xFFE2F5E9),
      railSelected: const Color(0xFFD9F7E8),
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
