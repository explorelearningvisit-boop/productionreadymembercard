import 'package:flutter/material.dart';

/// Semantic tokens for BAD GYM's Emerald + Pearl Member Intelligence dashboard.
abstract final class MemberTheme {
  static const canvas = Color(0xFFE8FFF8);
  // Kept as compatibility names for older preview surfaces. The active
  // dashboard uses Emerald + Pearl rather than the retired purple shell.
  static const burgundy = emeraldDeep;
  static const burgundyMid = Color(0xFF0A8541);
  static const burgundyBright = emerald;
  static const emerald = Color(0xFF0FA958);
  static const emeraldDeep = Color(0xFF066E2E);
  static const forest = Color(0xFF0A6632);
  static const forestInk = Color(0xFF0D1426);

  static const gold = Color(0xFFFFE152);
  static const goldSoft = Color(0xFFFFF4B7);

  static const green = emerald;
  static const rose = Color(0xFFDF183E);
  static const amber = Color(0xFFD69A2D);
  static const holiday = Color(0xFF7B2AD6);
  static const off = Color(0xFF6B7280);

  static const ink = Color(0xFF0D1426);
  static const muted = Color(0xFF4B5572);
  static const mutedSoft = Color(0xFF7A85A3);

  static const surface = Color(0xFFFAFFFC);
  static const glass = Color(0xFFF3FFFB);
  static const raised = Color(0xFFE9F7EF);
  static const glassEdge = Color(0xFFC6EBDC);

  static const sky = Color(0xFFE8F5FF);
  static const skyInk = Color(0xFF0A57C2);
  static const mint = Color(0xFFD5F9E2);
  static const lavender = Color(0xFFF1E8FF);
  static const ice = Color(0xFFF0F6FF);
  static const iceInk = Color(0xFF0957C3);

  static const purple = Color(0xFF3E189C);
  static const deepPurple = Color(0xFF18084A);
  static const framePurple = Color(0xFF4F5BAF);

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: emerald,
      brightness: Brightness.light,
    ).copyWith(primary: skyInk, secondary: gold, surface: surface, error: rose);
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
          side: const BorderSide(color: Color(0xFFBFDFCE), width: 1.2),
          textStyle: const TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF0A3622),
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
        inactiveTrackColor: const Color(0xFFD5EADF),
        thumbColor: emeraldDeep,
        overlayColor: emerald.withOpacity(0.14),
        trackHeight: 5,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? Colors.white
              : const Color(0xFF64748B);
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? emerald
              : const Color(0xFFE2E8F0);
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
        Color(0xFFC5F4E6),
        Color(0xFFE7FFF7),
        Color(0xFFB5EAD7),
      ],
      canvasGradient: const [
        Color(0xFFE8FFF8),
        Color(0xFFF3FFFB),
        Color(0xFFDCF6EC),
      ],
      railGradient: const [
        Color(0xFF0A8541),
        Color(0xFF065E2D),
        Color(0xFF034520),
      ],
      checkInGradient: const [Color(0xFF15C85C), Color(0xFF077E35)],
      progressGradient: const [Color(0xFF28E05A), Color(0xFF049E38)],
      frameRim: Colors.white,
      panelEdge: const Color(0xFFC6EBDC),
      accent: const Color(0xFF0A6632),
      accentSoft: const Color(0xFFE9F8F1),
      railSelected: const Color(0xFFFAFCEB),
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
