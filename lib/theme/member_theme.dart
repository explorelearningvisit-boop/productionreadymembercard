import 'package:flutter/material.dart';

/// Semantic tokens for BAD GYM's Member Intelligence dashboard.
///
/// OWNER OVERRIDE — 2026-12-12 (Premium Light Neumorphism): the owner
/// supplied a master prompt + light lavender/white reference and asked for
/// the existing dashboard to keep its structure/data while the dark
/// Neon Iron treatment is replaced by soft light neumorphism with
/// restrained glass layering. This supersedes the 2026-12-07 override.

abstract final class MemberTheme {
  /// Soft cloud white page background (master prompt §4).
  static const canvas = Color(0xFFECF0F3);
  static const neuMist = Color(0xFFF4F6FA);
  static const neuPearl = Color(0xFFF7F8FC);
  static const neuRecess = Color(0xFFE8ECF3);
  static const neuLavender = Color(0xFF7B81BE);
  static const neuBlue = Color(0xFF6B92E5);
  static const neuPink = Color(0xFFF88AB0);
  static const neuLavenderTint = Color(0xFFE9E7FA);
  static const neuBlueTint = Color(0xFFE5EDFF);
  static const neuPinkTint = Color(0xFFFCE5EF);
  static const neuSuccess = Color(0xFF20B878);
  static const neuWarning = Color(0xFFF0B43C);
  static const neuCritical = Color(0xFFE85D78);

  /// Physical dual-light shadow engine (master prompt §5, adapted to
  /// mobile sizes): cool grey falls bottom-right, white light rises
  /// top-left. Never black, never hard.
  static const neuRaisedShadows = <BoxShadow>[
    BoxShadow(color: Color(0x66A6B4C8), offset: Offset(6, 6), blurRadius: 14),
    BoxShadow(color: Color(0xCCFFFFFF), offset: Offset(-6, -6), blurRadius: 14),
  ];
  static const neuSoftShadows = <BoxShadow>[
    BoxShadow(color: Color(0x4DA6B4C8), offset: Offset(4, 6), blurRadius: 12),
    BoxShadow(color: Color(0x99FFFFFF), offset: Offset(-4, -4), blurRadius: 10),
  ];
  // Kept as compatibility names for older preview surfaces.
  static const burgundy = emeraldDeep;
  static const burgundyMid = Color(0xFF9BE51F);
  static const burgundyBright = emerald;
  // Semantic success green in the light system (was neon lime).
  static const emerald = Color(0xFF20B878);
  static const emeraldDeep = Color(0xFF34C759);
  static const forest = Color(0xFF12301C);
  static const forestInk = Color(0xFF0B120D);

  static const gold = Color(0xFFFFD84D);
  static const goldSoft = Color(0xFF3A2F0A);

  static const green = emerald;
  static const rose = Color(0xFFE85D78);
  static const amber = Color(0xFFF0B43C);
  static const holiday = Color(0xFFB48CFF);
  static const off = Color(0xFF7E9184);

  /// Primary type colour on the light canvas: deep navy, never pure black.
  static const ink = Color(0xFF20283A);
  static const muted = Color(0xFF788195);
  static const mutedSoft = Color(0xFF929BAA);

  static const surface = Color(0xFFFFFFFF);
  static const glass = Color(0xFFF7F8FC);
  static const raised = Color(0xFFFFFFFF);
  static const glassEdge = Color(0xFFE1E5ED);

  /// Primary interaction accent: muted lavender (was neon lime).
  static const neon = Color(0xFF7B81BE);
  static const neonDim = Color(0xFF6B92E5);

  static const sky = Color(0xFFE5EDFF);
  static const skyInk = Color(0xFF6B92E5);
  static const mint = Color(0xFFE3F5EC);
  static const lavender = Color(0xFFE9E7FA);
  static const ice = Color(0xFFE5EDFF);
  static const iceInk = Color(0xFF6B92E5);

  static const purple = Color(0xFFB79CFF);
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
          side: const BorderSide(color: Color(0xFFDCE2EC), width: 1.2),
          textStyle: const TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF20283A),
        contentTextStyle: const TextStyle(
          fontFamily: 'PlusJakartaSans',
          color: Colors.white,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: neuLavender,
        inactiveTrackColor: const Color(0xFFDCE2EC),
        thumbColor: emeraldDeep,
        overlayColor: emerald.withOpacity(0.14),
        trackHeight: 5,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? Colors.white
              : const Color(0xFF929BAA);
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? neuLavender
              : const Color(0xFFDCE2EC);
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
      progressGradient: const [Color(0xFF7B81BE), Color(0xFF6B92E5)],
      frameRim: const Color(0xFFE3E7F0),
      panelEdge: const Color(0xFF2A3A2D),
      accent: const Color(0xFF7B81BE),
      accentSoft: const Color(0xFF1B2A16),
      railSelected: const Color(0xFFE9E7FA),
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
