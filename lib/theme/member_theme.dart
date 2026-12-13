import 'package:flutter/material.dart';

/// Semantic tokens for BAD GYM's Member Intelligence dashboard.
///
/// OWNER OVERRIDE — 2026-12-13 b91 (Organic x ZERO visual language): the
/// owner supplied two references — a lime-on-near-black organic hero
/// (oversized product breaking the frame, serif display type, outlined
/// pill CTA, lime price block) and a white/sage product page (huge black
/// geometric type, layered sage tonal circles behind the product, sage
/// pill nav + gradient CTA). Applied smartly: sage canvas, white cards,
/// layered sage art wells, forest-ink display type, lime price/action
/// moments, deep-green offer pills. Supersedes the b88 quick-commerce
/// pass; structure, data, geometry and copy remain untouched.

abstract final class MemberTheme {
  /// Sage page background — the ZERO reference outer field, lightened
  /// for a phone canvas so white cards pop like the reference card.
  static const canvas = Color(0xFFE4EBDD);
  static const neuMist = Color(0xFFDCE7D4);
  static const neuPearl = Color(0xFFF7FAF2);
  static const neuRecess = Color(0xFFD3E0CB);
  static const neuLavender = Color(0xFF3F6D12);
  static const neuBlue = Color(0xFF3E7C5B);
  static const neuPink = Color(0xFFD9342B);
  static const neuLavenderTint = Color(0xFFDCEBD2);
  static const neuBlueTint = Color(0xFFE3EDE0);
  static const neuPinkTint = Color(0xFFFDECEA);
  static const neuSuccess = Color(0xFF3F6D12);
  static const neuWarning = Color(0xFFE8A100);
  static const neuCritical = Color(0xFFD9342B);

  /// ZERO-card lift: one large soft forest-tinted shadow under white
  /// cards (never a bevel pair, never neon glow).
  static const neuRaisedShadows = <BoxShadow>[
    BoxShadow(color: Color(0x1F1E3325), offset: Offset(0, 6), blurRadius: 16),
  ];
  static const neuSoftShadows = <BoxShadow>[
    BoxShadow(color: Color(0x140E1510), offset: Offset(0, 3), blurRadius: 9),
  ];
  // Kept as compatibility names for older preview surfaces.
  static const burgundy = emeraldDeep;
  static const burgundyMid = Color(0xFF9BE51F);
  static const burgundyBright = emerald;
  // Deep lime-green action (readable on white); the bright lime below is
  // reserved for fills/price blocks where ink sits on top of it.
  static const emerald = Color(0xFF3F6D12);
  static const emeraldDeep = Color(0xFF558A16);
  static const forest = Color(0xFF1E3325);
  static const forestInk = Color(0xFF0E1510);
  static const lime = Color(0xFFBFE33A);
  static const limeDeep = Color(0xFF8FD400);
  static const sage = Color(0xFFB7CCAA);
  static const sageSoft = Color(0xFFDCE7D4);

  // Kept name for compatibility; value is now the cabbage price-block lime.
  static const gold = Color(0xFFBFE33A);
  static const goldSoft = Color(0xFF6B5000);

  static const green = emerald;
  static const rose = Color(0xFFD9342B);
  static const amber = Color(0xFFE8A100);
  static const holiday = Color(0xFF7A3FF2);
  static const off = Color(0xFF7E9184);

  /// Primary type colour: cabbage-card near-black with a green soul.
  static const ink = Color(0xFF0E1510);
  static const muted = Color(0xFF5F7163);
  static const mutedSoft = Color(0xFF9DB09A);

  static const surface = Color(0xFFFFFFFF);
  static const glass = Color(0xFFF7FAF2);
  static const raised = Color(0xFFFFFFFF);
  static const glassEdge = Color(0xFFC9D8BE);

  /// Primary interaction accent: deep lime-green (ZERO deep case family).
  static const neon = Color(0xFF3F6D12);
  static const neonDim = Color(0xFF2F550C);

  // Whole tint family stays inside the green mono-palette of the refs.
  static const sky = Color(0xFFE1EDD8);
  static const skyInk = Color(0xFF2F6B1E);
  static const mint = Color(0xFFDCEBD2);
  static const lavender = Color(0xFFE6EFDD);
  static const ice = Color(0xFFE1EDD8);
  static const iceInk = Color(0xFF2F6B1E);

  static const purple = Color(0xFF1E3325);
  static const deepPurple = Color(0xFF0E1510);
  static const framePurple = Color(0xFF1E3325);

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
        backgroundColor: const Color(0xFF0E1510),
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
        inactiveTrackColor: const Color(0xFFC9D8BE),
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
              : const Color(0xFFC9D8BE);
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
      frameGradient: const [Color(0xFF22392A), Color(0xFF0E1510)],
      canvasGradient: const [
        Color(0xFFE4EBDD),
        Color(0xFFEEF3E6),
        Color(0xFFDCE7D4),
      ],
      railGradient: const [Color(0xFFFFFFFF), Color(0xFFF7FAF2)],
      checkInGradient: const [Color(0xFF1E3325), Color(0xFF3F6D12)],
      progressGradient: const [Color(0xFF8FD400), Color(0xFFBFE33A)],
      frameRim: const Color(0xFFC9D8BE),
      panelEdge: const Color(0xFFD5E2CC),
      accent: const Color(0xFF3F6D12),
      accentSoft: const Color(0xFFDCEBD2),
      railSelected: const Color(0xFFE3F2C2),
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
