import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/dashboard_glass_surface.dart';
import '../theme/member_theme.dart';
import '../data/dashboard_campaigns.dart';
import 'ad_motion.dart';
import 'layout_debug_inspector.dart';
import 'sponsored_campaign.dart';
import 'perspective_tilt.dart';
import 'spring_motion.dart';

class DashboardPanel extends StatelessWidget {
  const DashboardPanel({
    required this.child,
    this.color = MemberTheme.glass,
    this.gradient,
    this.borderColor = MemberTheme.glassEdge,
    this.borderWidth = MemberTheme.borderHairline,
    this.glowColor,
    this.radius = MemberTheme.radiusMd,
    this.padding = EdgeInsets.zero,
    this.onTap,
    this.perspective = false,
    super.key,
  });

  final Widget child;
  final Color color;
  final Gradient? gradient;
  final Color borderColor;
  final double borderWidth;
  final Color? glowColor;
  final double radius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool perspective;

  @override
  Widget build(BuildContext context) {
    final shadowTint = glowColor;
    final panel = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? color : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor.withOpacity(0.95),
          width: borderWidth,
        ),
        boxShadow: [
          if (glowColor == null)
            ...MemberTheme.panelShadow
          else
            BoxShadow(
              color: shadowTint!.withOpacity(0.18),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
        ],
      ),
      child: child,
    );
    final content = onTap == null
        ? panel
        : SpringTapCard(
            onTap: onTap,
            borderRadius: BorderRadius.circular(radius),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(radius),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(radius),
                mouseCursor: SystemMouseCursors.click,
                hoverColor: Colors.white.withOpacity(0.10),
                focusColor: Colors.white.withOpacity(0.14),
                child: panel,
              ),
            ),
          );
    if (!perspective) return content;
    return PerspectiveTilt(maxTiltRadians: 0.042, child: content);
  }
}

class DashboardMetricTile extends StatelessWidget {
  const DashboardMetricTile({
    required this.label,
    required this.value,
    required this.note,
    required this.color,
    required this.campaign,
    required this.asset,
    this.displayLabel,
    this.gradientColors,
    this.headerIcon,
    this.headerIconColor,
    this.trend,
    this.trendContext,
    this.trendColor,
    this.inlineTrend = false,
    this.valueSuffix,
    this.trendPillColor,
    this.valueColor = MemberTheme.ink,
    this.labelColor,
    this.shellTint,
    this.compact = false,
    this.selected = false,
    this.selectionColor = MemberTheme.purple,
    this.onTap,
    super.key,
  });

  final String label;
  final String? displayLabel;
  final String value;
  final String note;
  final Color color;
  final List<Color>? gradientColors;
  final IconData? headerIcon;
  final Color? headerIconColor;
  final String asset;
  final DashboardCampaign campaign;
  final String? trend;

  /// Optional comparison window shown after the delta (owner b58:
  /// `▲ +6% · this month`) so the trend has an explicit context.
  final String? trendContext;
  final Color? trendColor;
  final bool inlineTrend;

  /// Optional small suffix rendered beside the value (e.g. `Due` for
  /// `₹500`) so wide values keep the same type ramp as `58 min`.
  final String? valueSuffix;
  final Color? trendPillColor;
  final Color valueColor;

  /// Optional label colour override (dark-glass tiles use pearl so the
  /// header stays readable over tinted shells).
  final Color? labelColor;

  /// Optional translucent tint laid over the shell artwork (between art
  /// and text) to seat light shells on the Neon Iron dark theme.
  final Color? shellTint;
  final bool compact;
  final bool selected;
  final Color selectionColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dbg = LayoutDebugController.instance;
    final tagId = label == 'Attendance'
        ? 'Attend'
        : label == 'Payment'
        ? 'PayKPI'
        : label;
    final activeTheme = dbg.effectiveDesignTheme;
    final isClassicPearl =
        activeTheme.styleKind == PosterStyleKind.emeraldPearl;
    final kpiIdx = tagId == 'Attend'
        ? 0
        : tagId == 'Workout'
        ? 1
        : tagId == 'PayKPI'
        ? 2
        : 3;
    final tileTint = Color(
      activeTheme.kpiColors[kpiIdx % activeTheme.kpiColors.length],
    );
    // Squad 4-color solid mode activates only when Squad Bento toggle or
    // HappiLoop theme is explicitly active; Purely Yogurt / default keeps
    // Workout's clean frosted icy-porcelain glass aesthetic across all 4 KPIs.
    final squadMode =
        dbg.uiSquadBentoKpi ||
        activeTheme.styleKind == PosterStyleKind.happiLoop;
    final boundaryBreak = dbg.uiBoundaryOverflow;
    const squadColors = <Color>[
      Color(0xFFCB9BF7),
      Color(0xFF60A5FA),
      Color(0xFFFB7142),
      Color(0xFFBDE92F),
    ];
    final squadTint = activeTheme.styleKind == PosterStyleKind.happiLoop
        ? tileTint
        : squadColors[kpiIdx % squadColors.length];
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final radiusVal = (14.0 + dbg.radiusDelta).clamp(4.0, 28.0);
    final radius = BorderRadius.circular(radiusVal);
    final tileOv = dbg.overrideFor(tagId);
    final artOv = dbg.overrideFor('$tagId:Art');
    final hasCustomTileOrArtImg =
        (artOv.imageSource != null && artOv.imageSource!.isNotEmpty) ||
        (tileOv.imageSource != null && tileOv.imageSource!.isNotEmpty) ||
        tileOv.bgImageSource != null ||
        artOv.bgImageSource != null ||
        artOv.extraImages.isNotEmpty ||
        tileOv.extraImages.isNotEmpty;
    final explicitClip =
        (artOv.clipContent == false || tileOv.clipContent == false)
        ? false
        : (artOv.clipContent ?? tileOv.clipContent);
    final effectiveClip =
        explicitClip ?? (hasCustomTileOrArtImg ? true : !boundaryBreak);
    final breakTileBounds = !effectiveClip;
    final waveId = '$tagId:Wave';
    final shellBgId = '$tagId:ShellBg';
    final waveHidden = dbg.overrideFor(waveId).hidden;
    final shellBgHidden = dbg.overrideFor(shellBgId).hidden;
    final isPurelyClean = activeTheme.styleKind == PosterStyleKind.purelyClean;
    final isThemeKpi =
        !isClassicPearl &&
        activeTheme.name != 'Aura Pearl Glass' &&
        activeTheme.name != 'Purely Yogurt' &&
        !squadMode;
    final themeKpiBg = Color(
      activeTheme.kpiColors[kpiIdx % activeTheme.kpiColors.length],
    );
    const categoryBorders = <Color>[
      Color(0xFFEF76A7),
      Color(0xFF3989ED),
      Color(0xFFF1AF19),
      Color(0xFF65B82E),
    ];
    final purelyCategoryColors = <Color>[
      tileTint,
      Color.lerp(tileTint, Colors.white, 0.45)!,
      tileTint,
    ];
    final colors = tileOv.bgColorValue != null
        ? [
            Color(tileOv.bgColorValue!),
            if (tileOv.bgGradientMidValue != null)
              Color(tileOv.bgGradientMidValue!),
            Color(tileOv.bgGradientValue ?? tileOv.bgColorValue!),
          ]
        : squadMode
        ? [squadTint, Color.lerp(squadTint, Colors.white, 0.16)!]
        : isThemeKpi
        ? [
            themeKpiBg,
            Color.lerp(themeKpiBg, Color(activeTheme.cardSurfaceBottom), 0.55)!,
          ]
        : isPurelyClean
        ? purelyCategoryColors
        : isClassicPearl
        ? (gradientColors ??
              [
                Color.lerp(Colors.white, color, 0.14)!,
                const Color(0xFFFFFFFF),
                Color.lerp(Colors.white, color, 0.22)!,
              ])
        : purelyCategoryColors;
    const futuristicKpiBorders = <Color>[
      Color(0xFFFB7185), // Attendance: Rose/Coral
      Color(0xFF3B82F6), // Workout: Electric Blue
      Color(0xFF06B6D4), // Payment: Cyan / Royal Blue
      Color(0xFF10B981), // Body: Emerald / Mint
    ];
    const pearlWaveKpiColors = <Color>[
      Color(0xFFD946EF), // Attendance: Magenta / Violet wave
      Color(0xFF2563EB), // Workout: Electric Blue wave
      Color(0xFF16A34A), // Payment: Emerald / Mint wave
      Color(0xFFF59E0B), // Body: Warm Amber / Gold wave
    ];
    const neonRibbonKpiBorders = <Color>[
      Color(0xFFF41F6C), // Attendance: Hot Rose / Magenta
      Color(0xFF22E34A), // Workout: Electric Neon Green
      Color(0xFF2196F3), // Payment: Electric Royal Blue
      Color(0xFF20E24A), // Body: Emerald Neon Green
    ];
    final isNeonRibbon =
        activeTheme.styleKind == PosterStyleKind.neonLeatherRibbon;
    final isPearlWave =
        activeTheme.styleKind == PosterStyleKind.pearlAuroraWave;
    final isFuturisticIce =
        isNeonRibbon ||
        activeTheme.styleKind == PosterStyleKind.neumorphIce ||
        activeTheme.styleKind == PosterStyleKind.cosmicNeonGlass ||
        isPearlWave;
    final glassAccentList = isNeonRibbon
        ? neonRibbonKpiBorders
        : isPearlWave
        ? pearlWaveKpiColors
        : futuristicKpiBorders;
    final activeGlowColor = tileOv.borderColorValue != null
        ? Color(tileOv.borderColorValue!)
        : isFuturisticIce
        ? glassAccentList[kpiIdx % glassAccentList.length]
        : isThemeKpi
        ? Color(activeTheme.accentPrimary)
        : isPurelyClean
        ? categoryBorders[kpiIdx % categoryBorders.length]
        : isClassicPearl
        ? color
        : Color(activeTheme.accentPrimary);
    final resolvedBorderColor = tileOv.borderColorValue != null
        ? Color(tileOv.borderColorValue!)
        : selected
        ? activeGlowColor.withValues(alpha: isFuturisticIce ? 0.78 : 1.0)
        : isFuturisticIce
        ? glassAccentList[kpiIdx % glassAccentList.length].withValues(
            alpha: isNeonRibbon
                ? 0.92
                : (activeTheme.isDarkKpiCard ? 0.62 : 0.42),
          )
        : isThemeKpi
        ? Color(activeTheme.cardBorder).withValues(alpha: 0.85)
        : isPurelyClean
        ? categoryBorders[kpiIdx % categoryBorders.length].withValues(
            alpha: 0.72,
          )
        : isClassicPearl
        ? Color.lerp(const Color(0xFFD0DCEB), color, 0.68)!
        : Color.lerp(
            Color(activeTheme.cardBorder),
            color,
            0.55,
          )!.withValues(alpha: 0.85);
    final shellAsset = campaign.shellAsset;
    final metricMotion = label == 'Attendance'
        ? 0
        : label == 'Workout'
        ? 1
        : label == 'Payment'
        ? 2
        : 3;

    Widget buildHeaderRow() {
      final lblId = '$tagId:Label';
      final lblOv = dbg.overrideFor(lblId);
      final isAuraClean = dbg.uiAuraPearlMode && !isClassicPearl;
      final resolvedIconClr = lblOv.textColorValue != null
          ? Color(lblOv.textColorValue!)
          : isNeonRibbon
          ? neonRibbonKpiBorders[kpiIdx % neonRibbonKpiBorders.length]
          : activeTheme.isDarkKpiCard
          ? Color(activeTheme.accentPrimary)
          : isFuturisticIce
          ? glassAccentList[kpiIdx % glassAccentList.length]
          : (isClassicPearl || isAuraClean)
          ? (headerIconColor ?? valueColor)
          : Color(activeTheme.accentPrimary);
      final resolvedLblClr = lblOv.textColorValue != null
          ? Color(lblOv.textColorValue!)
          : (isThemeKpi || activeTheme.isDarkKpiCard)
          ? Color(activeTheme.kpiInk)
          : (isClassicPearl || isAuraClean)
          ? (labelColor ?? MemberTheme.ink)
          : Color(activeTheme.kpiInk);
      return DebugBoundsTag(
        label: lblId,
        fontSize: compact ? 9.6 : 11.0,
        color: const Color(0xFF0284C7),
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 2.0),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 4.5 : 5.5,
            vertical: compact ? 2.2 : 3.0,
          ),
          decoration: isAuraClean
              ? null
              : BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      color.withValues(alpha: isClassicPearl ? 0.16 : 0.24),
                      color.withValues(alpha: 0.02),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(7),
                    bottom: Radius.circular(4),
                  ),
                ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (headerIcon != null) ...[
                  Icon(
                    dbg.effectiveIcon(lblId, headerIcon!),
                    color: resolvedIconClr,
                    size: isAuraClean
                        ? (compact ? 11.0 : 12.5)
                        : (compact ? 9.5 : 11.0),
                  ),
                  const SizedBox(width: 2.5),
                ],
                dbg.wrapElementTextBg(
                  lblId,
                  Text(
                    dbg.effectiveText(lblId, displayLabel ?? label),
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: dbg.resolveElementTextStyle(
                      lblId,
                      TextStyle(
                        color: resolvedLblClr,
                        fontFamily:
                            lblOv.fontFamily ??
                            activeTheme.fontFamily ??
                            'PlusJakartaSans',
                        fontSize: compact ? 10.2 : 10.8,
                        height: 1,
                        letterSpacing: 0.05,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget buildTrendBadge({required bool isInline}) {
      final trendId = '$tagId:Trend';
      final trendOv = dbg.overrideFor(trendId);
      final isPaymentTrend = tagId == 'PayKPI';
      final neonPillBg = isPaymentTrend
          ? const Color(0xCC0284C7)
          : const Color(0xD816A34A);
      final neonPillEdge = isPaymentTrend
          ? const Color(0xFF7DD3FC)
          : const Color(0xFF86EFAC);
      final darkGlassPillBg = isPaymentTrend
          ? const Color(0x990284C7)
          : const Color(0x9916A34A);
      return DebugBoundsTag(
        label: trendId,
        fontSize: compact ? 7.6 : 8.6,
        color: const Color(0xFF0891B2),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 5.6 : 7.0,
            vertical: compact ? 1.9 : 2.4,
          ),
          decoration: BoxDecoration(
            color: isNeonRibbon
                ? neonPillBg
                : activeTheme.isDarkKpiCard
                ? darkGlassPillBg
                : (trendPillColor ??
                      (trendColor ?? MemberTheme.green).withOpacity(0.14)),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: (isNeonRibbon || activeTheme.isDarkKpiCard)
                  ? neonPillEdge.withValues(alpha: 0.72)
                  : (trendColor ?? MemberTheme.green).withOpacity(0.28),
              width: 0.7,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: dbg.wrapElementTextBg(
              trendId,
              Text(
                trendContext == null
                    ? dbg.effectiveText(trendId, trend!)
                    : '${dbg.effectiveText(trendId, trend!)} · $trendContext',
                maxLines: 1,
                style: dbg.resolveElementTextStyle(
                  trendId,
                  TextStyle(
                    color: (isNeonRibbon || activeTheme.isDarkKpiCard)
                        ? Colors.white
                        : trendColor ?? MemberTheme.green,
                    fontFamily: trendOv.fontFamily ?? activeTheme.fontFamily,
                    fontSize: compact ? 9.2 : (isInline ? 10.4 : 9.8),
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget buildValueSection() {
      final valId = '$tagId:Val';
      final valOv = dbg.overrideFor(valId);
      // Unified KPI type ramp across all 4 cards (81%, 58 min, ₹500 Due, 69.5 kg):
      // consistent PlusJakartaSans family & balanced sizing so FittedBox does
      // not shrink wider labels into mismatched optical weights.
      final unifiedFont =
          valOv.fontFamily ?? activeTheme.fontFamily ?? 'PlusJakartaSans';
      final baseValFont = compact ? 17.0 : 21.5;
      final resolvedColor = valOv.textColorValue != null
          ? Color(valOv.textColorValue!)
          : (activeTheme.isDarkKpiCard || isThemeKpi)
          ? Color(activeTheme.kpiInk)
          : (isClassicPearl ||
                label == 'Payment' ||
                Color.lerp(Colors.white, color, 0.22)!.computeLuminance() >
                    0.55)
          ? valueColor
          : Color(activeTheme.kpiInk);
      final resolvedTxtShadows = switch (activeTheme.textEffectMode) {
        StudioTextEffectMode.neumorphEmboss => [
          Shadow(
            color: Colors.white.withValues(
              alpha: activeTheme.isDarkKpiCard ? 0.22 : 0.85,
            ),
            offset: const Offset(0, 1.2),
            blurRadius: 1.5,
          ),
          const Shadow(
            color: Color(0x550F172A),
            offset: Offset(0, -0.8),
            blurRadius: 2.0,
          ),
        ],
        StudioTextEffectMode.metallic => [
          const Shadow(
            color: Colors.white70,
            offset: Offset(0, -0.8),
            blurRadius: 1.0,
          ),
          const Shadow(
            color: Color(0x660F172A),
            offset: Offset(0, 2.0),
            blurRadius: 4.0,
          ),
        ],
        StudioTextEffectMode.neonGlow => [
          Shadow(
            color: Color(activeTheme.accentPrimary).withValues(
              alpha: (0.75 * activeTheme.rimGlowIntensity).clamp(0.15, 1.0),
            ),
            blurRadius: 10,
          ),
        ],
        _ => null,
      };
      final valueRow = Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          DebugBoundsTag(
            label: valId,
            fontSize: baseValFont,
            color: const Color(0xFF7C3AED),
            child: dbg.wrapElementTextBg(
              valId,
              Text(
                dbg.effectiveText(valId, value),
                maxLines: 1,
                style: dbg.resolveElementTextStyle(
                  valId,
                  TextStyle(
                    color: resolvedColor,
                    fontFamily: unifiedFont,
                    fontSize: baseValFont,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.35,
                    shadows: resolvedTxtShadows,
                  ),
                ),
              ),
            ),
          ),
          if (valueSuffix != null && valueSuffix!.isNotEmpty) ...[
            const SizedBox(width: 4.0),
            // Owner b65: the "Due" suffix is its own selectable text
            // layer (`$tagId:Due` never steals the value's Text-tab
            // routing — :Due is not a probe suffix).
            DebugBoundsTag(
              label: '$tagId:Due',
              child: dbg.wrapElementTextBg(
                '$tagId:Due',
                Text(
                  dbg.effectiveText('$tagId:Due', valueSuffix!),
                  maxLines: 1,
                  style: dbg.resolveElementTextStyle(
                    '$tagId:Due',
                    TextStyle(
                      color: resolvedColor,
                      fontFamily: unifiedFont,
                      fontSize: (baseValFont * 0.64).clamp(9.0, 22.0),
                      height: 1,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                radius: 5,
              ),
            ),
          ],
        ],
      );

      if (inlineTrend) {
        // Owner b56: the delta/% chip sits in the corner beside the value
        // instead of taking a full row underneath it.
        return SizedBox(
          width: double.infinity,
          child: Row(
            mainAxisSize: MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: valueRow,
                ),
              ),
              if (trend != null) ...[
                const SizedBox(width: 3),
                buildTrendBadge(isInline: true),
              ],
            ],
          ),
        );
      }
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: Padding(
              // Owner b103: Payment ka `₹500 Due` narrow tile ke right
              // edge par cut ho raha tha — 2dp inset se FittedBox ke
              // paas shrink karne ki jagah rehti hai.
              padding: EdgeInsets.symmetric(horizontal: compact ? 4 : 3),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: valueRow,
              ),
            ),
          ),
        ],
      );
    }

    return DebugBoundsTag(
      label: label == 'Attendance'
          ? 'Attend'
          : label == 'Payment'
          ? 'PayKPI'
          : label,
      radius: 14,
      borderWidth: selected ? 2.0 : 1.2,
      fontSize: compact ? 17.0 : 21.5,
      isGraphic: true,
      color: const Color(0xFF0D9488),
      child: SpringTapCard(
        onTap: onTap,
        borderRadius: radius,
        child: PerspectiveTilt(
          key: ValueKey('perspective-metric-${label.toLowerCase()}'),
          maxTiltRadians: 0.055,
          child: Material(
            color: Colors.transparent,
            borderRadius: radius,
            child: InkWell(
              key: ValueKey('metric-${label.toLowerCase()}-menu'),
              onTap: onTap,
              borderRadius: radius,
              mouseCursor: SystemMouseCursors.click,
              hoverColor: Colors.white.withOpacity(0.12),
              focusColor: Colors.white.withOpacity(0.16),
              child: shellAsset != null
                  ? AnimatedContainer(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      clipBehavior: effectiveClip ? Clip.antiAlias : Clip.none,
                      // Owner b128 REDESIGN: 3D tile — accent rim +
                      // layered float shadow + selected glow.
                      decoration: BoxDecoration(
                        borderRadius: radius,
                        border: Border.all(
                          color: color.withOpacity(selected ? 0.75 : 0.38),
                          width: selected ? 1.6 : 1.1,
                        ),
                        boxShadow: [
                          const BoxShadow(
                            color: Color(0x1A16233A),
                            blurRadius: 14,
                            offset: Offset(0, 6),
                          ),
                          BoxShadow(
                            color: color.withOpacity(selected ? 0.32 : 0.10),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: LayoutBuilder(
                        builder: (context, tileBox) {
                          final w = tileBox.maxWidth;
                          final h = tileBox.maxHeight;
                          // Art image honours per-element overrides:
                          // Art-level source wins, then tile-level, then
                          // the bundled asset (owner b61 replace-in-place).
                          final shellArtSrc = dbg.effectiveImage(
                            '$tagId:Art',
                            dbg.effectiveImage(tagId, shellAsset),
                          );
                          final shellArtClip = effectiveClip;
                          final shellArtImg = shellArtSrc == null
                              ? const SizedBox.shrink()
                              : dbg.buildResolvedImage(
                                  '$tagId:Art',
                                  shellArtSrc,
                                  fit: dbg.artFitFor(tagId),
                                  alignment: Alignment.topCenter,
                                );
                          final shellArtInner = AnimatedScale(
                            scale: 1.0,
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 200),
                            curve: Curves.easeOutCubic,
                            child: Transform.translate(
                              offset: Offset(
                                dbg.graphicOffsetX,
                                dbg.graphicOffsetY,
                              ),
                              child: Transform.scale(
                                scale: dbg.graphicScale,
                                child: ArtworkEntrance(
                                  key: ValueKey('artwork-$label'),
                                  motion: metricMotion,
                                  child: DebugBoundsTag(
                                    label: '$tagId:Art',
                                    isGraphic: true,
                                    color: const Color(0xFFF97316),
                                    child: shellArtImg,
                                  ),
                                ),
                              ),
                            ),
                          );
                          return Stack(
                            clipBehavior: shellArtClip
                                ? Clip.antiAlias
                                : Clip.none,
                            children: [
                              // Owner b101: studio BG/asset image tile ke
                              // andar (content ke peeche) — opaque gradient
                              // ke upar, isliye hamesha visible.
                              if (!shellBgHidden)
                                dbg.buildBgLayer(tagId, radius: radiusVal),
                              if (!waveHidden)
                                Positioned.fill(
                                  child: DebugBoundsTag(
                                    label: waveId,
                                    isGraphic: true,
                                    color: const Color(0xFF0EA5E9),
                                    child: const SizedBox.expand(),
                                  ),
                                ),
                              Positioned.fill(child: shellArtInner),
                              if (shellTint != null)
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: ClipRRect(
                                      borderRadius: radius,
                                      child: Container(color: shellTint),
                                    ),
                                  ),
                                ),
                              if (selected)
                                Positioned(
                                  top: 2,
                                  left: w * 0.22,
                                  right: w * 0.22,
                                  child: Container(
                                    height: 2.5,
                                    decoration: BoxDecoration(
                                      color: activeGlowColor.withOpacity(0.9),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                  ),
                                ),
                              Positioned(
                                top: h * 0.21,
                                left: w * 0.065,
                                right: w * 0.065,
                                height: h * 0.34,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    buildHeaderRow(),
                                    SizedBox(height: compact ? 2.0 : 3.5),
                                    Flexible(
                                      child: SizedBox(
                                        width: w * 0.9,
                                        child: buildValueSection(),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Positioned(
                                left: w * 0.065,
                                right: w * 0.065,
                                top: h * 0.03,
                                height: h * 0.16,
                                child: Center(
                                  child: CampaignFooterLabel(
                                    campaign: campaign,
                                    compact: compact,
                                    transparentShell: true,
                                    studioId: '$tagId:Offer',
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    )
                  : Builder(
                      builder: (context) {
                        final fallbackTile = AnimatedContainer(
                          duration: reduceMotion
                              ? Duration.zero
                              : const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          clipBehavior:
                              (tileOv.hasPerEdgeClip ||
                                  artOv.hasPerEdgeClip ||
                                  !effectiveClip)
                              ? Clip.none
                              : Clip.antiAlias,
                          padding: EdgeInsets.fromLTRB(
                            3.0,
                            compact ? 2.5 : 3.5,
                            3.0,
                            2.5,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                for (final c in colors)
                                  c.withValues(
                                    alpha: dbg.surfaceAlphaFor(
                                      tagId,
                                      baseAlpha:
                                          activeTheme.surfaceStyle ==
                                                  StudioSurfaceStyle.glass &&
                                              activeTheme.name
                                                  .toLowerCase()
                                                  .contains('frosted')
                                          ? (0.16 + dbg.panelOpacity * 0.72)
                                                .clamp(0.14, 0.88)
                                          : isNeonRibbon
                                          ? 0.90
                                          : dbg.uiPurelyGlass
                                          ? dbg.panelOpacity
                                          : (squadMode ? 0.94 : 0.84),
                                    ),
                                  ),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                            borderRadius: radius,
                            boxShadow:
                                (activeTheme.borderStyle ==
                                        StudioBorderStyle.dualUnderGlow ||
                                    activeTheme.styleKind ==
                                        PosterStyleKind.matteSlateGlow)
                                ? [
                                    BoxShadow(
                                      color: Color(activeTheme.accentPrimary)
                                          .withValues(
                                            alpha:
                                                (0.48 *
                                                        activeTheme
                                                            .rimGlowIntensity)
                                                    .clamp(0.1, 0.9),
                                          ),
                                      blurRadius: 16,
                                      offset: const Offset(-2, -3),
                                    ),
                                    BoxShadow(
                                      color: activeGlowColor.withValues(
                                        alpha:
                                            (0.52 *
                                                    activeTheme
                                                        .rimGlowIntensity)
                                                .clamp(0.1, 0.95),
                                      ),
                                      blurRadius: 18,
                                      offset: const Offset(2, 4),
                                    ),
                                  ]
                                : (activeTheme.borderStyle ==
                                      StudioBorderStyle.glassRim)
                                ? [
                                    BoxShadow(
                                      color: Colors.white.withValues(
                                        alpha: activeTheme.isDarkKpiCard
                                            ? 0.28
                                            : 0.85,
                                      ),
                                      blurRadius: 10,
                                      offset: const Offset(0, -1),
                                    ),
                                    BoxShadow(
                                      color: activeGlowColor.withValues(
                                        alpha: 0.28,
                                      ),
                                      blurRadius: 14,
                                      offset: const Offset(0, 6),
                                    ),
                                  ]
                                : (activeTheme.borderStyle ==
                                          StudioBorderStyle.neumorphBevel ||
                                      activeTheme.useNeumorph)
                                ? (activeTheme.isDarkKpiCard
                                      ? const [
                                          BoxShadow(
                                            color: Color(0xCC06090F),
                                            offset: Offset(5, 5),
                                            blurRadius: 14,
                                          ),
                                          BoxShadow(
                                            color: Color(0x443B475C),
                                            offset: Offset(-4, -4),
                                            blurRadius: 12,
                                          ),
                                        ]
                                      : const [
                                          BoxShadow(
                                            color: Color(0x9EA6B4C8),
                                            offset: Offset(6, 6),
                                            blurRadius: 16,
                                          ),
                                          BoxShadow(
                                            color: Color(0xCCFFFFFF),
                                            offset: Offset(-6, -6),
                                            blurRadius: 14,
                                          ),
                                        ])
                                : [
                                    ...MemberTheme.neuSoftShadows,
                                    BoxShadow(
                                      color: color.withValues(
                                        alpha: selected ? 0.36 : 0.18,
                                      ),
                                      blurRadius: selected ? 14 : 9,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                            border: Border.all(
                              color:
                                  activeTheme.borderStyle ==
                                      StudioBorderStyle.glassRim
                                  ? (selected || tileOv.borderColorValue != null
                                        ? resolvedBorderColor
                                        : Color.lerp(
                                            resolvedBorderColor,
                                            Colors.white,
                                            activeTheme.isDarkKpiCard
                                                ? 0.28
                                                : 0.42,
                                          )!.withValues(alpha: 0.88))
                                  : resolvedBorderColor,
                              width:
                                  ((selected ? 2.1 : 1.5) +
                                          dbg.borderWidthDelta)
                                      .clamp(0.4, 5.0),
                            ),
                          ),
                          child: LayoutBuilder(
                            builder: (context, tileBox) {
                              final tileH = tileBox.maxHeight;
                              // Same art override chain as the shell path:
                              // Art-level source wins over tile-level (b61).
                              final rawDefaultArt =
                                  ((isNeonRibbon ||
                                          activeTheme.isDarkKpiCard) &&
                                      tagId == 'PayKPI')
                                  ? 'assets/material_pack/inbox/PulseVault/sbi_card_glow_cutout.png'
                                  : asset;
                              final artSrc = dbg.effectiveImage(
                                '$tagId:Art',
                                dbg.effectiveImage(tagId, rawDefaultArt),
                              );
                              final artImg = artSrc == null
                                  ? const SizedBox.shrink()
                                  : dbg.buildResolvedImage(
                                      '$tagId:Art',
                                      artSrc,
                                      fit: dbg.artFitFor(tagId),
                                      alignment: Alignment.center,
                                    );
                              // Keep product artwork strictly in the lower ad zone
                              // below the horizontal divider & above the CTA pill
                              // so zero artwork overlaps numbers or offer buttons.
                              final artTopBase = (trend != null && !inlineTrend)
                                  ? tileH * 0.49
                                  : tileH * 0.43;
                              final artBottomBase = compact ? 24.5 : 27.5;
                              final artSlotWidget = Positioned(
                                left: breakTileBounds ? -3 : 2,
                                right: breakTileBounds ? -3 : 2,
                                top: artOv.zLayer < 0
                                    ? 0
                                    : (breakTileBounds
                                          ? (artTopBase - 6).clamp(12.0, tileH)
                                          : artTopBase),
                                bottom: artOv.zLayer < 0 ? 0 : artBottomBase,
                                child: AnimatedScale(
                                  scale: selected
                                      ? 1.04
                                      : (breakTileBounds && artOv.zLayer >= 0)
                                      ? 1.07
                                      : 1.0,
                                  alignment: Alignment.center,
                                  duration: reduceMotion
                                      ? Duration.zero
                                      : const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                  child: ArtworkEntrance(
                                    key: ValueKey('artwork-$label'),
                                    motion: metricMotion,
                                    child: DebugBoundsTag(
                                      label: '$tagId:Art',
                                      isGraphic: true,
                                      color: const Color(0xFFF97316),
                                      child: artImg,
                                    ),
                                  ),
                                ),
                              );
                              final surfaceRadius = BorderRadius.circular(
                                ((tileOv.borderRadius ?? radiusVal) - 1.0)
                                    .clamp(2.0, 28.0),
                              );
                              final tileFrostSigma = tileOv.frostBlur > 0.1
                                  ? tileOv.frostBlur
                                  : (activeTheme.surfaceStyle ==
                                            StudioSurfaceStyle.glass
                                        ? (6.0 + dbg.panelOpacity * 15.0).clamp(
                                            6.0,
                                            21.0,
                                          )
                                        : 12.0);
                              return Stack(
                                clipBehavior: effectiveClip
                                    ? Clip.antiAlias
                                    : Clip.none,
                                children: [
                                  // Clip the tile's own inner surface waves,
                                  // frost blur, and shadows inside the rounded
                                  // card boundary so sharp corners never poke
                                  // out behind Boost Workout / Pay Now pills.
                                  Positioned.fill(
                                    child: ClipRRect(
                                      borderRadius: surfaceRadius,
                                      clipBehavior: Clip.antiAlias,
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          if (!waveHidden &&
                                              ((dbg.uiPurelyGlass &&
                                                      !isNeonRibbon) ||
                                                  tileOv.frostBlur > 0.1))
                                            Positioned.fill(
                                              child: IgnorePointer(
                                                child: BackdropFilter(
                                                  filter: ui.ImageFilter.blur(
                                                    sigmaX: tileFrostSigma,
                                                    sigmaY: tileFrostSigma,
                                                  ),
                                                  child: ColoredBox(
                                                    color:
                                                        activeTheme
                                                            .isDarkKpiCard
                                                        ? Colors.black
                                                              .withValues(
                                                                alpha: 0.14,
                                                              )
                                                        : Colors.white.withValues(
                                                            alpha:
                                                                (tileOv.glassOpacity <
                                                                        0.99
                                                                    ? tileOv
                                                                          .glassOpacity
                                                                    : dbg.panelOpacity) *
                                                                0.30,
                                                          ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          if (!waveHidden &&
                                              artOv.zLayer >= 0 &&
                                              !hasCustomTileOrArtImg)
                                            Positioned.fill(
                                              child: IgnorePointer(
                                                child: BackdropFilter(
                                                  filter: ui.ImageFilter.blur(
                                                    sigmaX: 10,
                                                    sigmaY: 10,
                                                  ),
                                                  child:
                                                      const SizedBox.expand(),
                                                ),
                                              ),
                                            ),
                                          if (!waveHidden)
                                            Positioned.fill(
                                              child: IgnorePointer(
                                                child: CustomPaint(
                                                  painter: PosterKpiArchPainter(
                                                    theme: activeTheme,
                                                    tileTint: tileTint,
                                                    accentColor: color,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          if (!shellBgHidden)
                                            dbg.buildBgLayer(
                                              tagId,
                                              radius: radiusVal,
                                            ),
                                          if (!shellBgHidden)
                                            ...dbg.buildExtraImageLayers(
                                              tagId,
                                              aboveContent: false,
                                              radius: radiusVal,
                                            ),
                                          if (!waveHidden && !isNeonRibbon)
                                            Positioned(
                                              left: 0,
                                              right: 0,
                                              top: 0,
                                              height: tileH * 0.32,
                                              child: IgnorePointer(
                                                child: DecoratedBox(
                                                  decoration: BoxDecoration(
                                                    gradient: LinearGradient(
                                                      begin:
                                                          Alignment.topCenter,
                                                      end: Alignment
                                                          .bottomCenter,
                                                      colors: [
                                                        (tileOv.bgColorValue !=
                                                                    null
                                                                ? Color(
                                                                    tileOv
                                                                        .bgColorValue!,
                                                                  )
                                                                : isClassicPearl
                                                                ? Colors.white
                                                                : tileTint)
                                                            .withValues(
                                                              alpha: dbg
                                                                  .surfaceAlphaFor(
                                                                    tagId,
                                                                    baseAlpha:
                                                                        0.65,
                                                                  ),
                                                            ),
                                                        tileTint.withValues(
                                                          alpha: 0.0,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          if (!waveHidden && isClassicPearl)
                                            Positioned(
                                              left: 5,
                                              right: 5,
                                              top: artTopBase - 2,
                                              bottom: 4,
                                              child: IgnorePointer(
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          10,
                                                        ),
                                                    gradient: LinearGradient(
                                                      begin:
                                                          Alignment.topCenter,
                                                      end: Alignment
                                                          .bottomCenter,
                                                      colors: [
                                                        color.withValues(
                                                          alpha: 0.06,
                                                        ),
                                                        color.withValues(
                                                          alpha: 0.12,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          if (!waveHidden)
                                            Positioned(
                                              left: 12,
                                              right: 12,
                                              bottom: 2,
                                              height: 15,
                                              child: IgnorePointer(
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          999,
                                                        ),
                                                    gradient:
                                                        const RadialGradient(
                                                          colors: [
                                                            Color(0x24000000),
                                                            Color(0x00000000),
                                                          ],
                                                        ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (artOv.zLayer < 0) artSlotWidget,
                                  if (!waveHidden)
                                    Positioned.fill(
                                      child: DebugBoundsTag(
                                        label: waveId,
                                        radius: 14,
                                        isGraphic: true,
                                        color: const Color(0xFF0EA5E9),
                                        child: const SizedBox.shrink(),
                                      ),
                                    ),
                                  if (selected)
                                    Positioned(
                                      top: 0,
                                      left: 16,
                                      right: 16,
                                      child: Container(
                                        height: 2.2,
                                        decoration: BoxDecoration(
                                          color: activeGlowColor.withOpacity(
                                            0.85,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            99,
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (artOv.zLayer == 0) artSlotWidget,
                                  ...dbg.buildExtraImageLayers(
                                    tagId,
                                    aboveContent: true,
                                    radius: radiusVal,
                                  ),
                                  Column(
                                    children: [
                                      SizedBox(height: selected ? 1.0 : 0.5),
                                      // Single blended Header + Trend + Metric block
                                      // with crisp 4-sided frosted border so data
                                      // stands apart cleanly above the advertiser zone.
                                      Container(
                                        key: ValueKey('kpi-data-box-$tagId'),
                                        width: double.infinity,
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 0.5,
                                        ),
                                        padding: EdgeInsets.fromLTRB(
                                          2.5,
                                          compact ? 2.0 : 2.5,
                                          2.5,
                                          compact ? 2.5 : 3.5,
                                        ),
                                        decoration:
                                            (isNeonRibbon ||
                                                (dbg.uiAuraPearlMode &&
                                                    !isClassicPearl &&
                                                    !selected))
                                            ? null
                                            : BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors:
                                                      activeTheme.isDarkKpiCard
                                                      ? [
                                                          Color(
                                                            activeTheme
                                                                .cardSurfaceTop,
                                                          ).withValues(
                                                            alpha: 0.88,
                                                          ),
                                                          Color(
                                                            activeTheme
                                                                .cardSurfaceBottom,
                                                          ).withValues(
                                                            alpha: 0.82,
                                                          ),
                                                        ]
                                                      : [
                                                          (isThemeKpi
                                                                  ? themeKpiBg
                                                                  : const Color(
                                                                      0xF2FFFFFF,
                                                                    ))
                                                              .withValues(
                                                                alpha: 0.92,
                                                              ),
                                                          Color.lerp(
                                                            isThemeKpi
                                                                ? themeKpiBg
                                                                : Colors.white,
                                                            color,
                                                            0.08,
                                                          )!.withValues(
                                                            alpha: 0.86,
                                                          ),
                                                        ],
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(11),
                                                border: Border.all(
                                                  color: selected
                                                      ? color.withValues(
                                                          alpha: 0.84,
                                                        )
                                                      : Color.lerp(
                                                          Colors.white,
                                                          color,
                                                          0.34,
                                                        )!,
                                                  width: selected ? 1.5 : 1.05,
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: color.withValues(
                                                      alpha: 0.14,
                                                    ),
                                                    blurRadius: 7,
                                                    offset: const Offset(
                                                      0,
                                                      2.5,
                                                    ),
                                                  ),
                                                  const BoxShadow(
                                                    color: Color(0xD8FFFFFF),
                                                    blurRadius: 4,
                                                    offset: Offset(-1.5, -1.5),
                                                  ),
                                                ],
                                              ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            buildHeaderRow(),
                                            SizedBox(
                                              height: compact ? 2.0 : 2.5,
                                            ),
                                            if (trend != null &&
                                                !inlineTrend) ...[
                                              buildTrendBadge(isInline: false),
                                              SizedBox(
                                                height: compact ? 1.5 : 2.2,
                                              ),
                                            ],
                                            buildValueSection(),
                                          ],
                                        ),
                                      ),
                                      // Full-width crisp horizontal divider marking
                                      // the separate Advertiser zone below.
                                      Container(
                                        key: ValueKey('kpi-divider-$tagId'),
                                        height: dbg.uiAuraPearlMode ? 0.8 : 1.7,
                                        margin: EdgeInsets.symmetric(
                                          horizontal: 0.0,
                                          vertical: dbg.uiAuraPearlMode
                                              ? 1.0
                                              : (compact ? 2.0 : 2.5),
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            2,
                                          ),
                                          gradient: LinearGradient(
                                            colors: dbg.uiAuraPearlMode
                                                ? const [
                                                    Color(0x00FFFFFF),
                                                    Color(0x33FFFFFF),
                                                    Color(0x00FFFFFF),
                                                  ]
                                                : [
                                                    color.withValues(
                                                      alpha: 0.45,
                                                    ),
                                                    color.withValues(
                                                      alpha: 0.90,
                                                    ),
                                                    color.withValues(
                                                      alpha: 0.45,
                                                    ),
                                                  ],
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          2.5,
                                          0,
                                          2.5,
                                          1.5,
                                        ),
                                        child: CampaignFooterLabel(
                                          campaign: campaign,
                                          compact: compact,
                                          studioId: '$tagId:Offer',
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (artOv.zLayer > 0) artSlotWidget,
                                ],
                              );
                            },
                          ),
                        );
                        if (tileOv.hasPerEdgeClip || artOv.hasPerEdgeClip) {
                          return ClipRect(
                            clipper: StudioPerEdgeClipper(
                              clipTop:
                                  artOv.clipTop ??
                                  tileOv.clipTop ??
                                  effectiveClip,
                              clipRight:
                                  artOv.clipRight ??
                                  tileOv.clipRight ??
                                  effectiveClip,
                              clipBottom:
                                  artOv.clipBottom ??
                                  tileOv.clipBottom ??
                                  effectiveClip,
                              clipLeft:
                                  artOv.clipLeft ??
                                  tileOv.clipLeft ??
                                  effectiveClip,
                            ),
                            child: fallbackTile,
                          );
                        }
                        return ClipRRect(
                          borderRadius: radius,
                          clipBehavior: effectiveClip
                              ? Clip.antiAlias
                              : Clip.none,
                          child: fallbackTile,
                        );
                      },
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class AttendanceLegend extends StatelessWidget {
  const AttendanceLegend({
    required this.color,
    required this.label,
    required this.count,
    required this.percent,
    this.compact = false,
    super.key,
  });

  final Color color;
  final String label;
  final String count;
  final String percent;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    final value = (double.tryParse(percent.replaceAll('%', '')) ?? 0) / 100;
    return SizedBox(
      height: compact ? 15 : 18,
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: color.withOpacity(0.45), blurRadius: 2),
              ],
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 44,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: surface.ink,
                fontSize: compact ? 10 : 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(
            width: 17,
            child: Text(
              count,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: surface.ink,
                fontSize: compact ? 10 : 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: value.clamp(0.0, 1.0).toDouble(),
                minHeight: compact ? 6 : 7.5,
                backgroundColor: color.withOpacity(0.18),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 26,
            child: Text(
              percent,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: surface.ink,
                fontSize: compact ? 9.5 : 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class WeekdayLabel extends StatelessWidget {
  const WeekdayLabel(
    this.label, {
    this.compact = false,
    this.textColor,
    super.key,
  });
  final String label;
  final bool compact;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    return Expanded(
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            color: textColor ?? surface.muted,
            fontSize: compact ? 9.5 : 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class AttendanceDayCell extends StatelessWidget {
  const AttendanceDayCell(
    this.day, {
    this.color = MemberTheme.mint,
    this.textColor,
    this.selected = false,
    this.off = false,
    this.selectedColor = MemberTheme.purple,
    this.height = 25,
    this.compact = false,
    super.key,
  });

  final String day;
  final Color color;
  final Color? textColor;
  final bool selected;
  final bool off;
  final Color selectedColor;
  final double height;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (day.isEmpty) {
      return Expanded(child: SizedBox(height: height));
    }
    final surface = DashboardSurfacePalette.resolve();
    return Expanded(
      child: Container(
        height: height,
        margin: const EdgeInsets.symmetric(horizontal: 1.5, vertical: 1),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
          border: selected
              ? Border.all(color: selectedColor, width: 1.8)
              : Border.all(color: surface.borderColor, width: 0.7),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                day,
                style: TextStyle(
                  color: textColor ?? surface.ink,
                  fontSize: compact ? 11.5 : 12.5,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (off)
                Text(
                  'OFF',
                  style: TextStyle(
                    color: surface.muted,
                    fontSize: compact ? 7 : 8,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
