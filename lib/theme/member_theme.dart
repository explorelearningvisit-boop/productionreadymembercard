import 'package:flutter/material.dart';

/// Semantic tokens for BAD GYM's Neon Iron Member Intelligence dashboard:
/// charcoal glass, lime light and true product colour. The owner direction of
/// 2026-12-07 replaced the Emerald + Pearl canvas with this look because the
/// pearl version made every 3D cut-out read as a sticker on a pastel page
/// (AGENTS.md owner override). Values restored from the b17/b41a/b42
/// implementation so the direction stays documented rather than re-invented.
abstract final class MemberTheme {
  static const canvas = Color(0xFF02120B);
  // Kept as compatibility names for older preview surfaces.
  static const burgundy = emeraldDeep;
  static const burgundyMid = Color(0xFF9BE51F);
  static const burgundyBright = emerald;
  static const emerald = Color(0xFFC6FF32);
  static const emeraldDeep = Color(0xFF9BE51F);
  static const forest = Color(0xFF12301C);
  static const forestInk = Color(0xFF0B120D);

  static const gold = Color(0xFFFFD84D);
  static const goldSoft = Color(0xFF3A2F0A);

  static const green = emerald;
  static const rose = Color(0xFFFF3B55);
  static const amber = Color(0xFFFFB627);
  static const holiday = Color(0xFFB48CFF);
  static const off = Color(0xFF7E9184);

  /// Primary type colour on the charcoal canvas.
  static const ink = Color(0xFFF3FAF3);
  static const muted = Color(0xFFA9BBAE);
  static const mutedSoft = Color(0xFF7E9184);

  static const surface = Color(0xFF101811);
  static const glass = Color(0xFF121B14);
  static const raised = Color(0xFF1A241C);
  static const glassEdge = Color(0xFF2A3A2D);

  /// Neon lime used for selected states, offers and positive trends.
  static const neon = Color(0xFFC6FF32);
  static const neonDim = Color(0xFF6E9E14);

  static const sky = Color(0xFF0E1F2B);
  static const skyInk = Color(0xFF7CC8FF);
  static const mint = Color(0xFF152418);
  static const lavender = Color(0xFF1E1630);
  static const ice = Color(0xFF13232B);
  static const iceInk = Color(0xFF7CC8FF);

  static const purple = Color(0xFFB79CFF);
  static const deepPurple = Color(0xFF16092E);
  static const framePurple = Color(0xFF3B2A6E);

  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: emerald,
          brightness: Brightness.dark,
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
          side: const BorderSide(color: Color(0xFF2A3A2D), width: 1.2),
          textStyle: const TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1B2419),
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
        inactiveTrackColor: const Color(0xFF2A3A2D),
        thumbColor: emeraldDeep,
        overlayColor: emerald.withOpacity(0.14),
        trackHeight: 5,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? const Color(0xFF0B120D)
              : const Color(0xFF64748B);
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? emerald
              : const Color(0xFF2A3A2D);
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
      frameGradient: const [
        Color(0xFF151E16),
        Color(0xFF0F1611),
        Color(0xFF0B110C),
      ],
      canvasGradient: const [
        Color(0xFF02120B),
        Color(0xFF06231A),
        Color(0xFF0A3524),
      ],
      railGradient: const [
        Color(0xFF18251A),
        Color(0xFF101A12),
        Color(0xFF0A0F0B),
      ],
      checkInGradient: const [Color(0xFFD6FF3D), Color(0xFF63B908)],
      progressGradient: const [Color(0xFFC6FF32), Color(0xFF7BD40A)],
      frameRim: const Color(0xFFC6FF32),
      panelEdge: const Color(0xFF2A3A2D),
      accent: const Color(0xFFC6FF32),
      accentSoft: const Color(0xFF1B2A16),
      railSelected: const Color(0xFFC6FF32),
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
