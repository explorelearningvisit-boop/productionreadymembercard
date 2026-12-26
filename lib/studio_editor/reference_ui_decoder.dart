import 'dart:typed_data';
import 'dart:ui' show Color;

import 'studio_models.dart';

/// Viewport adaptation calculation when converting a high-density or larger
/// reference design (e.g., 420dp Pixel/iPhone Max screenshot) onto 320/360/390dp
/// target dashboards without oversized fonts or clipping.
class AdaptiveViewportMetrics {
  const AdaptiveViewportMetrics({
    required this.sourceWidthDp,
    required this.targetWidthDp,
    required this.scaleFactor,
    required this.fontScale,
    required this.radiusDelta,
    required this.summary,
  });

  final double sourceWidthDp;
  final double targetWidthDp;
  final double scaleFactor;
  final double fontScale;
  final double radiusDelta;
  final String summary;
}

/// Extracted reference DNA ready to apply as a `StudioDesignTheme` plus
/// recommended studio scale adjustments.
class DecodedReferenceDna {
  const DecodedReferenceDna({
    required this.theme,
    required this.metrics,
    required this.surfaceHint,
  });

  final StudioDesignTheme theme;
  final AdaptiveViewportMetrics metrics;
  final String surfaceHint;
}

/// Canva-style Magic Resize target frame preset.
class MagicResizePreset {
  const MagicResizePreset({
    required this.id,
    required this.label,
    required this.widthDp,
    required this.deviceProfileIndex,
    required this.fontScale,
  });

  final String id;
  final String label;
  final double widthDp;
  final int deviceProfileIndex;
  final double fontScale;
}

/// Decodes uploaded Pinterest / Dribbble / Figma reference screenshots into
/// adaptive 320–1200dp BAD GYM `StudioDesignTheme` presets and proportional
/// typography/radius normalization rules.
class ReferenceUiDecoder {
  ReferenceUiDecoder._();

  static const List<MagicResizePreset> kMagicResizePresets = [
    MagicResizePreset(
      id: 'phone_320',
      label: 'Compact 320dp',
      widthDp: 320,
      deviceProfileIndex: 0,
      fontScale: 0.92,
    ),
    MagicResizePreset(
      id: 'phone_360',
      label: 'Mobile 360dp (9:16)',
      widthDp: 360,
      deviceProfileIndex: 0,
      fontScale: 1.0,
    ),
    MagicResizePreset(
      id: 'phone_420',
      label: 'Ref 420dp -> 360dp',
      widthDp: 360,
      deviceProfileIndex: 0,
      fontScale: 0.88,
    ),
    MagicResizePreset(
      id: 'tablet_680',
      label: 'Tablet 680dp',
      widthDp: 680,
      deviceProfileIndex: 1,
      fontScale: 1.06,
    ),
    MagicResizePreset(
      id: 'desktop_960',
      label: 'Desktop 960dp',
      widthDp: 960,
      deviceProfileIndex: 2,
      fontScale: 1.10,
    ),
  ];

  /// Curated themes distilled from Pinterest futuristic glassmorphism &
  /// Bento fitness UI boards, pre-normalized for crisp 360dp mobile legibility.
  static const List<StudioDesignTheme> kPinterestExtractedThemes = [
    StudioDesignTheme(
      name: 'Pinterest Cyber Glass 420->360',
      subtitle: 'Frosted dark obsidian bento + electric lime & cyan depth',
      styleKind: PosterStyleKind.cosmicNeonGlass,
      tokenSetName: 'Midnight Mint',
      canvasTop: 0xFF0A0F1E,
      canvasBottom: 0xFF141E38,
      accentPrimary: 0xFFC4F033,
      accentSecondary: 0xFF38BDF8,
      accentBadge: 0xFF10B981,
      cardSurfaceTop: 0xFF18223D,
      cardSurfaceBottom: 0xFF11192E,
      cardBorder: 0x6638BDF8,
      topLeftPillColors: [0xFF10B981, 0xFF059669],
      topRightPillColors: [0xFF38BDF8, 0xFF0284C7],
      topRightPillDarkText: false,
      kpiColors: [0xFF14213D, 0xFF1B193D, 0xFF0F293A, 0xFF0C2E26],
      pedestalColor: 0xFF0F172A,
      railTop: 0xFF111827,
      railBottom: 0xFF090D16,
      railPillTop: 0xFFC4F033,
      railPillBottom: 0xFF84CC16,
      railText: 0xFF94A3B8,
      railActiveText: 0xFF0F172A,
      workspaceSurface: 0xFF121B30,
      workspaceBorder: 0x5538BDF8,
      stripeColors: [0xFF0F172A, 0xFF1E293B, 0xFF0B253A],
      surfaceStyle: StudioSurfaceStyle.glass,
      borderStyle: StudioBorderStyle.glassRim,
      textEffectMode: StudioTextEffectMode.neonGlow,
      radiusDelta: 2.0,
      borderWidthDelta: 0.0,
      isCustom: true,
      isDarkKpiCard: true,
      isDarkPassCard: true,
    ),
    StudioDesignTheme(
      name: 'Pinterest Pearl Frost Bento',
      subtitle: 'Translucent glacier frost + crisp indigo/emerald contrast',
      styleKind: PosterStyleKind.pearlAuroraWave,
      tokenSetName: 'Emerald Pearl',
      canvasTop: 0xFFEAF2FF,
      canvasBottom: 0xFFF5F3FF,
      accentPrimary: 0xFF00C853,
      accentSecondary: 0xFF6366F1,
      accentBadge: 0xFF0EA5E9,
      cardSurfaceTop: 0xE6FFFFFF,
      cardSurfaceBottom: 0xCCF8FAFC,
      cardBorder: 0x99CBD5E1,
      topLeftPillColors: [0xFF10B981, 0xFF059669],
      topRightPillColors: [0xFFE0F2FE, 0xFFBAE6FD],
      topRightPillDarkText: true,
      kpiColors: [0xFFF0FDF4, 0xFFEEF2FF, 0xFFEFF6FF, 0xFFECFDF5],
      pedestalColor: 0xFFE2E8F0,
      railTop: 0xE6FFFFFF,
      railBottom: 0xCCF1F5F9,
      railPillTop: 0xFF6366F1,
      railPillBottom: 0xFF4F46E5,
      railText: 0xFF475569,
      railActiveText: 0xFFFFFFFF,
      workspaceSurface: 0xE6FFFFFF,
      workspaceBorder: 0x99CBD5E1,
      stripeColors: [0xFFE0ECFF, 0xFFEDE9FE, 0xFFD1FAE5],
      surfaceStyle: StudioSurfaceStyle.glass,
      borderStyle: StudioBorderStyle.glassRim,
      textEffectMode: StudioTextEffectMode.flat,
      radiusDelta: 0.0,
      borderWidthDelta: 0.0,
      isCustom: true,
      isDarkKpiCard: false,
      isDarkPassCard: false,
    ),
  ];

  /// Computes how a reference image's logical DP width maps onto [targetWidthDp]
  /// (e.g., normalizing a 420dp screenshot down by ~0.86x font scale on a
  /// 360dp phone so nothing overflows or clips).
  static AdaptiveViewportMetrics computeViewportAdaptation({
    required int sourceWidthPx,
    required int sourceHeightPx,
    double targetWidthDp = 360.0,
    double? assumedSourceWidthDp,
  }) {
    final safeW = sourceWidthPx.clamp(240, 4320);
    final double inferredSourceDp =
        assumedSourceWidthDp ??
        (safeW >= 1240
            ? 430.0
            : safeW >= 1140
            ? 420.0
            : safeW >= 960
            ? 390.0
            : 360.0);
    final rawRatio = (targetWidthDp / inferredSourceDp).clamp(0.75, 1.35);
    final fontScale = rawRatio.clamp(0.84, 1.15);
    final radiusDelta = ((rawRatio - 1.0) * 8.0).clamp(-3.0, 4.0);
    return AdaptiveViewportMetrics(
      sourceWidthDp: inferredSourceDp,
      targetWidthDp: targetWidthDp,
      scaleFactor: double.parse(rawRatio.toStringAsFixed(2)),
      fontScale: double.parse(fontScale.toStringAsFixed(2)),
      radiusDelta: double.parse(radiusDelta.toStringAsFixed(1)),
      summary:
          'Ref ${inferredSourceDp.round()}dp -> ${targetWidthDp.round()}dp · Font x${fontScale.toStringAsFixed(2)}',
    );
  }

  /// Extracts visual color roles & glass contrast cues from raw top-down RGBA
  /// pixel bytes of any Pinterest / Figma / Canva reference screenshot.
  static DecodedReferenceDna decodeRgbaToTheme({
    required String name,
    required int widthPx,
    required int heightPx,
    required Uint8List rgbaBytes,
    double targetWidthDp = 360.0,
    double? assumedSourceWidthDp,
    bool preferGlass = true,
  }) {
    final metrics = computeViewportAdaptation(
      sourceWidthPx: widthPx,
      sourceHeightPx: heightPx,
      targetWidthDp: targetWidthDp,
      assumedSourceWidthDp: assumedSourceWidthDp,
    );

    if (rgbaBytes.length < 16 || widthPx <= 0 || heightPx <= 0) {
      return DecodedReferenceDna(
        theme: kPinterestExtractedThemes.first,
        metrics: metrics,
        surfaceHint: 'Preset fallback (empty buffer)',
      );
    }

    int topR = 0, topG = 0, topB = 0, topN = 0;
    int botR = 0, botG = 0, botB = 0, botN = 0;
    int lumSum = 0, pxCount = 0;
    Color bestAccent1 = const Color(0xFF38BDF8);
    Color bestAccent2 = const Color(0xFFC4F033);
    double bestSat1 = -1;
    double bestSat2 = -1;

    final pixelTotal = rgbaBytes.length ~/ 4;
    final stride = (pixelTotal / 900).ceil().clamp(1, 512);

    for (var p = 0; p < pixelTotal; p += stride) {
      final off = p * 4;
      final a = rgbaBytes[off + 3];
      if (a < 32) continue;
      final r = rgbaBytes[off];
      final g = rgbaBytes[off + 1];
      final b = rgbaBytes[off + 2];
      final maxC = r > g ? (r > b ? r : b) : (g > b ? g : b);
      final minC = r < g ? (r < b ? r : b) : (g < b ? g : b);
      final sat = maxC == 0 ? 0.0 : (maxC - minC) / maxC.toDouble();
      final lum = ((0.299 * r) + (0.587 * g) + (0.114 * b)).round();
      lumSum += lum;
      pxCount++;

      final yFrac = (p ~/ widthPx) / heightPx.toDouble();
      if (yFrac < 0.25) {
        topR += r;
        topG += g;
        topB += b;
        topN++;
      } else if (yFrac > 0.72) {
        botR += r;
        botG += g;
        botB += b;
        botN++;
      }

      if (sat > 0.35 && lum > 55 && lum < 235) {
        final cand = Color.fromARGB(255, r, g, b);
        if (sat > bestSat1) {
          bestSat2 = bestSat1;
          bestAccent2 = bestAccent1;
          bestSat1 = sat;
          bestAccent1 = cand;
        } else if (sat > bestSat2 &&
            (cand.toARGB32() - bestAccent1.toARGB32()).abs() > 0x00181818) {
          bestSat2 = sat;
          bestAccent2 = cand;
        }
      }
    }

    final avgLum = pxCount > 0 ? lumSum / pxCount : 40.0;
    final isDarkCanvas = avgLum < 128.0;
    final canvasTop = topN > 0
        ? Color.fromARGB(255, topR ~/ topN, topG ~/ topN, topB ~/ topN)
        : Color(isDarkCanvas ? 0xFF0A0F1E : 0xFFEAF2FF);
    final canvasBot = botN > 0
        ? Color.fromARGB(255, botR ~/ botN, botG ~/ botN, botB ~/ botN)
        : Color(isDarkCanvas ? 0xFF141E38 : 0xFFF5F3FF);
    final cardTop = isDarkCanvas ? 0xD918223D : 0xE6FFFFFF;
    final cardBot = isDarkCanvas ? 0xCC11192E : 0xCCF8FAFC;
    final borderClr = bestAccent1.withValues(alpha: 0.42).toARGB32();
    final primaryInk = isDarkCanvas ? 0xFFF8FAFC : 0xFF0F172A;

    final theme = StudioDesignTheme(
      name: name,
      subtitle: '${metrics.summary} · ${preferGlass ? "Glass" : "Matte"} DNA',
      styleKind: isDarkCanvas
          ? PosterStyleKind.cosmicNeonGlass
          : PosterStyleKind.pearlAuroraWave,
      tokenSetName: isDarkCanvas ? 'Midnight Mint' : 'Emerald Pearl',
      canvasTop: canvasTop.toARGB32(),
      canvasBottom: canvasBot.toARGB32(),
      accentPrimary: bestAccent1.toARGB32(),
      accentSecondary: bestAccent2.toARGB32(),
      accentBadge: bestAccent1.toARGB32(),
      cardSurfaceTop: cardTop,
      cardSurfaceBottom: cardBot,
      cardBorder: borderClr,
      topLeftPillColors: [bestAccent1.toARGB32(), bestAccent2.toARGB32()],
      topRightPillColors: [bestAccent2.toARGB32(), bestAccent1.toARGB32()],
      topRightPillDarkText: !isDarkCanvas,
      kpiColors: [cardTop, cardTop, cardTop, cardTop],
      pedestalColor: isDarkCanvas ? 0xFF0F172A : 0xFFE2E8F0,
      railTop: cardTop,
      railBottom: cardBot,
      railPillTop: bestAccent1.toARGB32(),
      railPillBottom: bestAccent2.toARGB32(),
      railText: isDarkCanvas ? 0xFF94A3B8 : 0xFF475569,
      railActiveText: primaryInk,
      workspaceSurface: cardTop,
      workspaceBorder: borderClr,
      stripeColors: [
        canvasTop.toARGB32(),
        bestAccent1.toARGB32(),
        canvasBot.toARGB32(),
      ],
      surfaceStyle: preferGlass
          ? StudioSurfaceStyle.glass
          : StudioSurfaceStyle.skeuoMatte,
      borderStyle: preferGlass
          ? StudioBorderStyle.glassRim
          : StudioBorderStyle.solid,
      textEffectMode: isDarkCanvas
          ? StudioTextEffectMode.neonGlow
          : StudioTextEffectMode.flat,
      radiusDelta: metrics.radiusDelta,
      borderWidthDelta: 0.0,
      isCustom: true,
      isDarkKpiCard: isDarkCanvas,
      isDarkPassCard: isDarkCanvas,
    );

    return DecodedReferenceDna(
      theme: theme,
      metrics: metrics,
      surfaceHint: isDarkCanvas
          ? 'Dark Glass UI · Lum ${avgLum.round()}'
          : 'Light Pearl Glass UI · Lum ${avgLum.round()}',
    );
  }
}
