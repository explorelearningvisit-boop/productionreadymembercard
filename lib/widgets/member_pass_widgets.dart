import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/dashboard_campaigns.dart';
import '../data/sample_member.dart';
import '../theme/member_theme.dart';
import 'layout_debug_inspector.dart';
import 'spring_motion.dart';
import 'ui_ux_feature_widgets.dart';

/// Double-bevel champagne-gold metallic outer container matching the Member Pass
/// card architecture. Optionally renders a top-right pill when [showTopUpdatesPill]
/// is true. The centered Member Pass header borrows the approved pass hierarchy
/// without repeating the identity, notification count, or sponsor artwork.
class GoldMemberPassFrame extends StatelessWidget {
  const GoldMemberPassFrame({
    required this.child,
    this.updatesCount = 0,
    this.updatesLabel = 'Updates',
    this.onTapUpdates,
    this.showTopUpdatesPill = false,
    this.showTopMemberPassPill = false,
    this.onTapMemberPass,
    this.compact = false,
    super.key,
  });

  final int updatesCount;
  final String updatesLabel;
  final VoidCallback? onTapUpdates;
  final bool showTopUpdatesPill;
  final bool showTopMemberPassPill;
  final VoidCallback? onTapMemberPass;
  final Widget child;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final dbg = LayoutDebugController.instance;
    final topOverlapClearance = showTopUpdatesPill
        ? (compact ? 7.0 : 8.5)
        : 0.0;
    final frameRadius = (21.0 + dbg.radiusDelta).clamp(6.0, 34.0);
    final frameBorderW = (1.3 + dbg.borderWidthDelta).clamp(0.4, 5.0);

    // Owner b84: the big member-pass board now owns a REAL background.
    // Earlier the studio tint was painted as an overlay above the whole
    // board ("board ke upar change ho raha tha") and an uploaded image
    // sat behind the opaque card, so neither was visible. The override
    // now feeds the frame's own decoration, and the image is the first
    // child of the frame — behind every card.
    final frameOv = dbg.overrideFor('PassFrame');
    final activeTheme = dbg.effectiveDesignTheme;
    final isClassicPearl =
        activeTheme.styleKind == PosterStyleKind.emeraldPearl;
    final glassSurfaceAlpha = (0.14 + dbg.panelOpacity * 0.74).clamp(
      0.14,
      0.88,
    );
    final isFrostedGlass = activeTheme.isGlassSurface;
    final frostBlurSigma = isFrostedGlass
        ? (6.0 + dbg.panelOpacity * 16.0).clamp(6.0, 22.0)
        : 12.0;
    final cardSurfaceTopColor = Color(activeTheme.cardSurfaceTop);
    final cardSurfaceBotColor = Color(activeTheme.cardSurfaceBottom);
    final bgSrc = dbg.effectiveBgImage('PassFrame');
    final hasBgImg = bgSrc != null && bgSrc.isNotEmpty;
    final bgColor = frameOv.bgColorValue;
    final bgGradient = frameOv.bgGradientValue;
    final customBg = bgColor != null || bgGradient != null;
    final cardRim = frameOv.borderColorValue != null
        ? Color(frameOv.borderColorValue!)
        : isClassicPearl
        ? const Color(0xFF00E676)
        : Color(activeTheme.cardBorder);
    return Padding(
      padding: EdgeInsets.only(top: topOverlapClearance),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            key: const ValueKey('gold-member-pass-frame'),
            clipBehavior: (frameOv.clipContent ?? false)
                ? Clip.antiAlias
                : Clip.none,
            padding: EdgeInsets.fromLTRB(
              compact ? 4.5 : 5.5,
              compact ? 4.0 : 5.0,
              compact ? 4.5 : 5.5,
              compact ? 4.0 : 5.0,
            ),
            decoration: BoxDecoration(
              gradient: customBg
                  ? LinearGradient(
                      colors: [
                        Color(bgColor ?? activeTheme.cardSurfaceTop),
                        Color(
                          bgGradient ??
                              bgColor ??
                              activeTheme.cardSurfaceBottom,
                        ),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : isClassicPearl
                  ? const LinearGradient(
                      colors: [
                        Color(0xD8FFFFFF),
                        Color(0xBFEAF5EE),
                        Color(0xB8E0EFE7),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : activeTheme.styleKind == PosterStyleKind.neonLeatherRibbon
                  ? const LinearGradient(
                      colors: [Color(0xD80D1420), Color(0xCC0A101A)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : isFrostedGlass
                  ? null
                  : dbg.uiAuraPearlMode
                  ? LinearGradient(
                      colors: [
                        Colors.white.withValues(
                          alpha:
                              activeTheme.styleKind ==
                                  PosterStyleKind.neumorphIce
                              ? 0.58
                              : 0.34,
                        ),
                        const Color(0xFFE0ECFF).withValues(
                          alpha:
                              activeTheme.styleKind ==
                                  PosterStyleKind.neumorphIce
                              ? 0.42
                              : 0.22,
                        ),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : LinearGradient(
                      colors: [
                        Color(
                          activeTheme.cardSurfaceTop,
                        ).withValues(alpha: 0.86),
                        Color(
                          activeTheme.cardSurfaceBottom,
                        ).withValues(alpha: 0.78),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
              borderRadius: BorderRadius.circular(frameRadius),
              border: Border.all(
                color: frameOv.borderColorValue != null
                    ? Color(frameOv.borderColorValue!)
                    : activeTheme.styleKind == PosterStyleKind.neonLeatherRibbon
                    ? Colors.white.withValues(alpha: 0.48)
                    : (isFrostedGlass ||
                          (dbg.uiAuraPearlMode &&
                              frameOv.borderColorValue == null))
                    ? Color(activeTheme.cardBorder).withValues(alpha: 0.78)
                    : cardRim,
                width: frameBorderW,
              ),
              boxShadow:
                  activeTheme.styleKind == PosterStyleKind.neonLeatherRibbon
                  ? const [
                      BoxShadow(
                        color: Color(0x88000000),
                        blurRadius: 18,
                        offset: Offset(0, 6),
                      ),
                    ]
                  : dbg.uiAuraPearlMode
                  ? const [
                      BoxShadow(
                        color: Color(0x264338CA),
                        blurRadius: 16,
                        offset: Offset(0, 5),
                      ),
                    ]
                  : activeTheme.useNeumorph
                  ? const [
                      BoxShadow(
                        color: Color(0xB3A6B4C8),
                        offset: Offset(10, 10),
                        blurRadius: 24,
                      ),
                      BoxShadow(
                        color: Color(0xCCFFFFFF),
                        offset: Offset(-12, -12),
                        blurRadius: 20,
                      ),
                    ]
                  : MemberTheme.neuRaisedShadows,
            ),
            child: Stack(
              fit: StackFit.passthrough,
              clipBehavior: (frameOv.clipContent ?? false)
                  ? Clip.antiAlias
                  : Clip.none,
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(frameRadius),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(
                        sigmaX: frostBlurSigma,
                        sigmaY: frostBlurSigma,
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (isFrostedGlass && !customBg)
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      cardSurfaceTopColor.withValues(
                                        alpha: glassSurfaceAlpha,
                                      ),
                                      cardSurfaceBotColor.withValues(
                                        alpha: (glassSurfaceAlpha * 0.82).clamp(
                                          0.10,
                                          0.84,
                                        ),
                                      ),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                ),
                              ),
                            ),
                          if (!customBg && !hasBgImg)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: PosterPassCardPainter(
                                    theme: activeTheme,
                                  ),
                                ),
                              ),
                            ),
                          if (hasBgImg)
                            dbg.buildBgLayer('PassFrame', radius: frameRadius),
                          // Owner b133: gloss sirf classic pearl theme (ya explicit override)
                          // par child ke PEECHE aur selectable `PassFrame:Gloss` tag mein
                          // paint hoga — poster themes par blurry white rectangle band.
                          Builder(
                            builder: (context) {
                              final glossOv = dbg.overrideFor(
                                'PassFrame:Gloss',
                              );
                              final showGloss =
                                  isClassicPearl ||
                                  glossOv.bgColorValue != null;
                              if (!showGloss) return const SizedBox.shrink();
                              final glossColor = glossOv.bgColorValue != null
                                  ? Color(glossOv.bgColorValue!)
                                  : Colors.white.withValues(alpha: 0.14);
                              return Positioned(
                                top: 0,
                                left: 0,
                                right: 0,
                                height: 120,
                                child: IgnorePointer(
                                  child: DebugBoundsTag(
                                    label: 'PassFrame:Gloss',
                                    radius: frameRadius,
                                    color: const Color(0xFF38BDF8),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          stops: const [0.0, 1.0],
                                          colors: [
                                            glossColor,
                                            glossColor.withValues(alpha: 0.0),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                child,
              ],
            ),
          ),
          if (showTopUpdatesPill && onTapUpdates != null)
            Positioned(
              top: -(compact ? 7.0 : 8.5),
              right: compact ? 8 : 11,
              child: DebugBoundsTag(
                label: 'UpdatesBell',
                radius: 18,
                color: const Color(0xFFF59E0B),
                child: UpdatesBellBadge(
                  count: updatesCount,
                  label: updatesLabel,
                  compact: compact,
                  showLabel: true,
                  onTap: onTapUpdates!,
                ),
              ),
            ),
          if (showTopMemberPassPill)
            Positioned(
              top: -(compact ? 7.0 : 10.0),
              left: 0,
              right: 0,
              child: Center(
                child: _MemberPassHeaderPill(
                  compact: compact,
                  onTap: onTapMemberPass,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MemberPassHeaderPill extends StatelessWidget {
  const _MemberPassHeaderPill({required this.compact, this.onTap});

  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dbg = LayoutDebugController.instance;
    final pill = Container(
      key: const ValueKey('member-pass-header-pill'),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF3A4), Color(0xFFFFD52E), Color(0xFFFFB900)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE0A600), width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x332B2100),
            blurRadius: 4,
            offset: Offset(0, 1.5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.workspace_premium_rounded,
            color: const Color(0xFF3A2900),
            size: compact ? 14 : 17,
          ),
          SizedBox(width: compact ? 4 : 5),
          Text(
            // Owner b65: the header "PASS" pill must follow the Text tab
            // when PassFrame is selected (no new child id, so routing
            // for PassFrame itself keeps pointing at the container).
            dbg.effectiveText('PassFrame', 'MEMBER PASS'),
            style: TextStyle(
              color: dbg.overrideFor('PassFrame').textColorValue != null
                  ? Color(dbg.overrideFor('PassFrame').textColorValue!)
                  : const Color(0xFF241A00),
              fontSize:
                  ((compact ? 9.5 : 11.5) +
                          dbg.overrideFor('PassFrame').fontSizeDelta)
                      .clamp(6.0, 26.0),
              height: 1,
              fontWeight:
                  dbg.overrideFor('PassFrame').resolvedFontWeight ??
                  FontWeight.w900,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return pill;
    return Semantics(
      button: true,
      label: 'Member pass',
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: pill,
      ),
    );
  }
}

class UpdatesBellBadge extends StatelessWidget {
  const UpdatesBellBadge({
    required this.count,
    required this.label,
    required this.compact,
    required this.onTap,
    this.showLabel = false,
    this.passEyelet = false,
    super.key,
  });

  final int count;
  final String label;
  final bool compact;
  final bool showLabel;
  final bool passEyelet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dbg = LayoutDebugController.instance;
    final activeTheme = dbg.effectiveDesignTheme;
    final isDarkBell =
        activeTheme.styleKind == PosterStyleKind.neonLeatherRibbon ||
        activeTheme.isDarkPassCard;
    return Semantics(
      button: true,
      label: '$label: $count unread notifications',
      child: SpringTapCard(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            key: const ValueKey('dashboard-notifications-button'),
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: showLabel
                  ? EdgeInsets.symmetric(
                      horizontal: compact ? 8 : 10,
                      vertical: compact ? 3 : 4.5,
                    )
                  : EdgeInsets.all(
                      passEyelet
                          ? 5.0
                          : compact
                          ? 6.0
                          : 7.0,
                    ),
              decoration: BoxDecoration(
                color: isDarkBell ? const Color(0xD81A222E) : Colors.white,
                shape: showLabel ? BoxShape.rectangle : BoxShape.circle,
                borderRadius: showLabel ? BorderRadius.circular(20) : null,
                border: Border.all(
                  color: isDarkBell
                      ? Colors.white.withValues(alpha: 0.42)
                      : MemberTheme.glassEdge,
                  width: 1.2,
                ),
                boxShadow: MemberTheme.neuSoftShadows,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(
                        isDarkBell
                            ? Icons.notifications_rounded
                            : Icons.notifications_none_rounded,
                        color: isDarkBell ? Colors.white : MemberTheme.ink,
                        size: passEyelet
                            ? 15.5
                            : compact
                            ? 15.5
                            : 17.5,
                      ),
                      if (count > 0)
                        Positioned(
                          right: -4,
                          top: -4,
                          child: Container(
                            constraints: BoxConstraints(
                              minWidth: compact ? 13 : 15,
                              minHeight: compact ? 13 : 15,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2.5,
                            ),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEB1C34),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 1.0,
                              ),
                            ),
                            child: DebugBoundsTag(
                              label: 'BellBadge:Count',
                              child: Text(
                                dbg.effectiveText('BellBadge:Count', '$count'),
                                style: TextStyle(
                                  color:
                                      dbg
                                              .overrideFor('BellBadge:Count')
                                              .textColorValue !=
                                          null
                                      ? Color(
                                          dbg
                                              .overrideFor('BellBadge:Count')
                                              .textColorValue!,
                                        )
                                      : Colors.white,
                                  fontSize:
                                      ((compact ? 7.4 : 8.4) +
                                              dbg
                                                  .overrideFor(
                                                    'BellBadge:Count',
                                                  )
                                                  .fontSizeDelta)
                                          .clamp(6.0, 26.0),
                                  height: 1,
                                  fontWeight:
                                      dbg
                                          .overrideFor('BellBadge:Count')
                                          .resolvedFontWeight ??
                                      FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (showLabel) ...[
                    SizedBox(width: compact ? 5 : 6),
                    Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(
                        color: MemberTheme.ink,
                        fontSize: compact ? 9.8 : 11.2,
                        height: 1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Top split Check-out / Freeze strip rendered over the clean glossy shell
/// with dynamic native ECG line, icons, pills, and editable labels.
class SplitTopActionRowStrip extends StatelessWidget {
  const SplitTopActionRowStrip({
    required this.activityTitle,
    required this.activityTime,
    required this.streakText,
    required this.freezeTitle,
    required this.freezeSubtitle,
    required this.freezeDateRange,
    required this.freezeDaysLeft,
    required this.onTapActivity,
    required this.onTapFreeze,
    this.isCheckOut = true,
    this.isUrgentAlert = false,
    this.compact = false,
    this.useCompositeActivityShell = false,
    this.updatesCount = 0,
    this.updatesLabel = 'Updates',
    this.onTapUpdates,
    super.key,
  });

  final String activityTitle;
  final String activityTime;
  final String streakText;
  final String freezeTitle;
  final String freezeSubtitle;
  final String freezeDateRange;
  final String freezeDaysLeft;
  final VoidCallback onTapActivity;
  final VoidCallback onTapFreeze;
  final bool isCheckOut;
  final bool isUrgentAlert;
  final bool compact;
  final bool useCompositeActivityShell;
  final int updatesCount;
  final String updatesLabel;
  final VoidCallback? onTapUpdates;

  @override
  Widget build(BuildContext context) {
    if (useCompositeActivityShell && !isUrgentAlert) {
      return _CompositeTopActionRowShell(
        activityTitle: activityTitle,
        activityTime: activityTime,
        freezeTitle: freezeTitle,
        freezeSubtitle: freezeSubtitle,
        freezeDateRange: freezeDateRange,
        freezeDaysLeft: freezeDaysLeft,
        updatesCount: updatesCount,
        updatesLabel: updatesLabel,
        onTapActivity: onTapActivity,
        onTapFreeze: onTapFreeze,
        onTapUpdates: onTapUpdates,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final dbg = LayoutDebugController.instance;
        final h = constraints.maxHeight;
        final circleSize = (h * 0.58).clamp(24.0, 36.0);
        final baseRadius = compact ? 14.0 : 17.0;
        final radius = BorderRadius.circular(
          (baseRadius + dbg.radiusDelta).clamp(4.0, 30.0),
        );
        // The owner-supplied biometric and ice shells replace the native
        // gradient only in the routine state. Alerts keep the semantic red
        // surfaces and their native icons/ECG so urgency stays unambiguous.
        final useArtShell = !isUrgentAlert;
        // Owner b135: TopActionRow background image stays scoped to TopActionRow;
        // CheckIn and Freeze images render cleanly inside their own cards.
        final topBg = dbg.effectiveBgImage('TopActionRow');
        final topFg = dbg.effectiveImage('TopActionRow', null);
        final stripHasStudioBg = topBg != null || topFg != null;
        final activeTheme = dbg.effectiveDesignTheme;
        final isNeonRibbon =
            activeTheme.styleKind == PosterStyleKind.neonLeatherRibbon;
        final isFrostedGlass = activeTheme.isGlassSurface;
        final isTrainingGraphite =
            activeTheme.name == 'Training Floor Graphite';
        final useLegacyPillTexture =
            activeTheme.styleKind == PosterStyleKind.emeraldPearl ||
            activeTheme.styleKind == PosterStyleKind.pastelClay ||
            activeTheme.styleKind == PosterStyleKind.royalPurple ||
            activeTheme.styleKind == PosterStyleKind.purelyClean ||
            activeTheme.styleKind == PosterStyleKind.blinkitEmerald;
        final frostSigma = isFrostedGlass
            ? (5.0 + dbg.panelOpacity * 14.0).clamp(5.0, 19.0)
            : 0.0;
        final frostPillAlpha = (0.28 + dbg.panelOpacity * 0.64).clamp(
          0.24,
          0.92,
        );
        final isGlassFamily =
            isNeonRibbon ||
            isFrostedGlass ||
            activeTheme.surfaceStyle == StudioSurfaceStyle.glass ||
            activeTheme.styleKind == PosterStyleKind.neumorphIce ||
            activeTheme.styleKind == PosterStyleKind.cosmicNeonGlass ||
            activeTheme.styleKind == PosterStyleKind.pearlAuroraWave;
        final isClassicPearl =
            activeTheme.styleKind == PosterStyleKind.emeraldPearl;
        // Never allow a stale TopActionRow shell to strip the rich violet/indigo
        // Check-In glass backing on our 3 futuristic glassmorphism themes.
        final showSharedShell =
            !isUrgentAlert && stripHasStudioBg && !isGlassFamily;
        final checkInOv = dbg.overrideFor('CheckIn');
        final checkInBg = dbg.effectiveBgImage('CheckIn');
        final checkInFg = dbg.effectiveImage('CheckIn', null);
        final checkInCustomImg = checkInBg ?? checkInFg;

        final freezeOv = dbg.overrideFor('Freeze');
        final freezeBg = dbg.effectiveBgImage('Freeze');
        final freezeFg = dbg.effectiveImage('Freeze', null);
        final freezeCustomImg = freezeBg ?? freezeFg;

        LinearGradient? buildPillGradient(
          ElementOverride ov,
          String? customImg,
          List<int> defaultColors, {
          required AlignmentGeometry begin,
          required AlignmentGeometry end,
        }) {
          if (showSharedShell && ov.bgColorValue == null) return null;
          if (isNeonRibbon && ov.bgColorValue == null && customImg == null) {
            return null;
          }
          final strength = (ov.bgStrength ?? 1.0).clamp(0.0, 1.0);
          if (strength <= 0.01) return null;
          if (ov.bgColorValue != null) {
            if (ov.bgColorValue == 0 && customImg == null) {
              // Fall through to theme pill colors when a stale transparent
              // override has no image backing, avoiding unreadable contrast.
            } else {
              final c1 = Color(ov.bgColorValue!);
              final c2 = Color(ov.bgGradientValue ?? ov.bgColorValue!);
              if (c1.a <= 0.01 && c2.a <= 0.01) return null;
              return LinearGradient(
                colors: [
                  c1.withValues(alpha: c1.a * strength),
                  c2.withValues(alpha: c2.a * strength),
                ],
                begin: begin,
                end: end,
              );
            }
          }
          // When a custom background graphic is chosen without an explicit tint
          // color, drop the default theme green/blue solid gradient so the
          // replacement art renders cleanly without theme fill bleeding behind.
          if (customImg != null) return null;
          return LinearGradient(
            colors: [
              for (final c in defaultColors)
                Color(c).withValues(
                  alpha: isFrostedGlass
                      ? (frostPillAlpha * strength).clamp(0.14, 0.90)
                      : Color(c).a * strength,
                ),
            ],
            begin: begin,
            end: end,
          );
        }

        final checkInGradient = isUrgentAlert
            ? const LinearGradient(
                colors: [
                  Color(0xFFEF4444),
                  Color(0xFFB91C1C),
                  Color(0xFF7F1D1D),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : buildPillGradient(
                checkInOv,
                checkInCustomImg,
                activeTheme.topLeftPillColors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              );
        final freezeDefaultColors = isClassicPearl
            ? const [0xFF1694F2, 0xFF83D7FC, 0xFFEAF7FF]
            : activeTheme.topRightPillColors;
        final freezeGradient = isUrgentAlert
            ? const LinearGradient(
                colors: [Color(0xFFFFF5F3), Color(0xFFFDECEA)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : buildPillGradient(
                freezeOv,
                freezeCustomImg,
                freezeDefaultColors,
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              );

        final checkInArtOv = dbg.overrideFor('CheckIn:Art');
        final freezeArtOv = dbg.overrideFor('Freeze:Art');
        final hideDefaultPillCutouts =
            isUrgentAlert ||
            isNeonRibbon ||
            activeTheme.name == 'Crystal Liquid Glass' ||
            activeTheme.name == 'Smoked Prism Glass' ||
            (isFrostedGlass && activeTheme.isDarkPassCard) ||
            isTrainingGraphite;
        final checkInDefaultArt = !hideDefaultPillCutouts
            ? 'assets/material_pack/inbox/PulseVault/08_purple_shaker_bottle_cutout.png'
            : '';
        final freezeDefaultArt = !hideDefaultPillCutouts
            ? 'assets/material_pack/inbox/PulseVault/freeze_ice_cubes_3d_cutout.png'
            : '';
        final hasCheckInCustomArt =
            !checkInArtOv.hidden && (checkInArtOv.imageSource ?? '').isNotEmpty;
        final hasCheckInArt =
            !checkInArtOv.hidden &&
            ((checkInArtOv.imageSource ?? '').isNotEmpty ||
                checkInDefaultArt.isNotEmpty);
        final hasFreezeCustomArt =
            !freezeArtOv.hidden && (freezeArtOv.imageSource ?? '').isNotEmpty;
        final cardBaseBg = Color(activeTheme.cardSurfaceTop);
        double effectiveGradientLum(LinearGradient g) {
          final opaqueFirst = g.colors.first.a > 0.85
              ? g.colors.first
              : Color.alphaBlend(g.colors.first, cardBaseBg);
          final opaqueLast = g.colors.last.a > 0.85
              ? g.colors.last
              : Color.alphaBlend(g.colors.last, cardBaseBg);
          return (opaqueFirst.computeLuminance() +
                  opaqueLast.computeLuminance()) *
              0.5;
        }

        // Owner b156: custom art shell lagne par text hamesha dark ink —
        // pehle white text light artwork par invisible ho jata tha.
        final leftDarkGlass =
            isGlassFamily &&
            ((checkInGradient == null && activeTheme.isDarkPassCard) ||
                (checkInGradient == null && activeTheme.isDarkKpiCard) ||
                (checkInGradient != null &&
                    effectiveGradientLum(checkInGradient) < 0.48));
        final leftLight = leftDarkGlass
            ? false
            : checkInGradient != null
            ? effectiveGradientLum(checkInGradient) > 0.52
            : checkInCustomImg != null ||
                  (isClassicPearl || cardBaseBg.computeLuminance() > 0.52);
        final leftFg = isUrgentAlert
            ? Colors.white
            : showSharedShell && checkInGradient == null
            ? Colors.white
            : leftLight
            ? Color(activeTheme.primaryInk)
            : Colors.white;
        final freezeDarkBg =
            freezeGradient != null &&
            effectiveGradientLum(freezeGradient) < 0.48;
        final rightDarkText =
            !isUrgentAlert &&
            !showSharedShell &&
            !freezeDarkBg &&
            (freezeGradient == null && freezeCustomImg != null
                ? true
                : (!freezeDarkBg &&
                      (freezeGradient != null
                          ? effectiveGradientLum(freezeGradient) > 0.52
                          : isClassicPearl ||
                                activeTheme.topRightPillDarkText ||
                                cardBaseBg.computeLuminance() > 0.52)));
        final rightFg = isUrgentAlert
            ? const Color(0xFFFF6B6B)
            : rightDarkText
            ? const Color(0xFF0E2444)
            : Colors.white;

        return Stack(
          children: [
            if (showSharedShell)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: const Color(0xFF00E676),
                        width: 1.4,
                      ),
                    ),
                    child: Stack(
                      clipBehavior: Clip.hardEdge,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: dbg.buildResolvedImage(
                            'TopActionRow',
                            topBg ??
                                topFg ??
                                'assets/material_pack/inbox/PulseVault/ownerpack/purple_pill_dumbbell.png',
                            fit: topBg != null
                                ? dbg.resolvedBgFit('TopActionRow')
                                : BoxFit.cover,
                            alignment: Alignment.center,
                            backgroundSlot: topBg != null,
                          ),
                        ),
                        // Owner b105: pill art bahut halka lavender hai,
                        // isiliye text ke peeche dark box lagana pada tha
                        // ("graphics dikh nahi raha"). Ab poori pill par
                        // halka deep-purple tint — waves+dumbbell dikhte
                        // hain, white text seedha graphics par padhta
                        // hai, koi box nahi.
                        Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                  stops: const [0.0, 0.5, 1.0],
                                  colors: [
                                    const Color(0xFF4C1D95).withOpacity(
                                      stripHasStudioBg ? 0.12 : 0.38,
                                    ),
                                    const Color(0xFF6D28D9).withOpacity(
                                      stripHasStudioBg ? 0.07 : 0.22,
                                    ),
                                    const Color(0xFF6D28D9).withOpacity(
                                      stripHasStudioBg ? 0.02 : 0.06,
                                    ),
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
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Keep both supplied shell compositions on the same visual grid.
                // Their artwork has different native ratios, so equal columns give
                // the fingerprint and ice treatments the same breathing room.
                Expanded(
                  flex: 1,
                  child: DebugBoundsTag(
                    label: 'CheckIn',
                    radius: baseRadius,
                    fontSize: compact ? 11.5 : 13.5,
                    isGraphic: true,
                    color: const Color(0xFF059669),
                    child: SpringTapCard(
                      onTap: onTapActivity,
                      borderRadius: radius,
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: radius,
                        child: InkWell(
                          key: const ValueKey('intelligence-event-card'),
                          borderRadius: radius,
                          onTap: onTapActivity,
                          child: Builder(
                            builder: (context) {
                              final clipCheckIn =
                                  checkInOv.clipContent ??
                                  checkInArtOv.clipContent ??
                                  checkInOv.bgInside;
                              return Container(
                                key: const ValueKey('checkin-art-shell'),
                                clipBehavior: clipCheckIn
                                    ? Clip.antiAlias
                                    : Clip.none,
                                padding: EdgeInsets.zero,
                                decoration: BoxDecoration(
                                  color: Colors.transparent,
                                  gradient: isFrostedGlass
                                      ? null
                                      : checkInGradient,
                                  borderRadius: radius,
                                  border: Border.all(
                                    color: checkInOv.borderColorValue != null
                                        ? Color(checkInOv.borderColorValue!)
                                        : isUrgentAlert
                                        ? const Color(0xFFFFB4B4)
                                        : (!showSharedShell &&
                                              (checkInGradient != null ||
                                                  checkInCustomImg != null))
                                        ? Color(
                                            activeTheme.cardBorder,
                                          ).withValues(alpha: 0.7)
                                        : Colors.transparent,
                                    width: checkInOv.borderWidth ?? 1.2,
                                  ),
                                  boxShadow:
                                      (checkInGradient != null ||
                                          checkInCustomImg != null)
                                      ? MemberTheme.neuSoftShadows
                                      : null,
                                ),
                                child: Stack(
                                  clipBehavior: clipCheckIn
                                      ? Clip.antiAlias
                                      : Clip.none,
                                  children: [
                                    if (isFrostedGlass)
                                      Positioned.fill(
                                        child: ClipRRect(
                                          borderRadius: radius,
                                          child: BackdropFilter(
                                            filter: ui.ImageFilter.blur(
                                              sigmaX: frostSigma,
                                              sigmaY: frostSigma,
                                            ),
                                            child: checkInGradient != null
                                                ? DecoratedBox(
                                                    decoration: BoxDecoration(
                                                      gradient: checkInGradient,
                                                      borderRadius: radius,
                                                    ),
                                                  )
                                                : const SizedBox.expand(),
                                          ),
                                        ),
                                      ),
                                    if (checkInCustomImg == null &&
                                        checkInGradient != null &&
                                        useLegacyPillTexture) ...[
                                      Positioned.fill(
                                        child: IgnorePointer(
                                          child: ClipRRect(
                                            borderRadius: radius,
                                            child: Opacity(
                                              opacity: 0.24,
                                              child: Image.asset(
                                                'assets/material_pack/inbox/PulseVault/14_lavender_glass_cta_background.png',
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) =>
                                                    const SizedBox.shrink(),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Positioned.fill(
                                        child: IgnorePointer(
                                          child: ClipRRect(
                                            borderRadius: radius,
                                            child: CustomPaint(
                                              painter: _TopPillGraphicPainter(
                                                isFreeze: false,
                                                isUrgentAlert: isUrgentAlert,
                                                accent: Color(
                                                  activeTheme.accentPrimary,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                    if (checkInBg != null)
                                      dbg.buildBgLayer(
                                        'CheckIn',
                                        radius: baseRadius,
                                      )
                                    else if (checkInCustomImg != null) ...[
                                      dbg.buildImageLayer(
                                        'CheckIn',
                                        radius: baseRadius,
                                      ),
                                      Positioned.fill(
                                        child: IgnorePointer(
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              gradient:
                                                  activeTheme.styleKind ==
                                                      PosterStyleKind
                                                          .neumorphIce
                                                  ? LinearGradient(
                                                      colors: [
                                                        const Color(
                                                          0xFF4F46E5,
                                                        ).withValues(
                                                          alpha: 0.56,
                                                        ),
                                                        const Color(
                                                          0xFF7C3AED,
                                                        ).withValues(
                                                          alpha: 0.48,
                                                        ),
                                                      ],
                                                      begin: Alignment.topLeft,
                                                      end:
                                                          Alignment.bottomRight,
                                                    )
                                                  : null,
                                              color:
                                                  activeTheme.styleKind ==
                                                      PosterStyleKind
                                                          .neumorphIce
                                                  ? null
                                                  : Colors.white.withValues(
                                                      alpha: 0.28,
                                                    ),
                                              borderRadius: radius,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                    if (isUrgentAlert ||
                                        (!showSharedShell && hasCheckInArt))
                                      Positioned(
                                        right: dbg.uiAuraPearlMode
                                            ? 2
                                            : (dbg.uiBoundaryOverflow ? -6 : 0),
                                        bottom: dbg.uiAuraPearlMode
                                            ? 0
                                            : (dbg.uiBoundaryOverflow
                                                  ? -2
                                                  : -1),
                                        top: dbg.uiAuraPearlMode
                                            ? (compact ? 18 : 21)
                                            : (dbg.uiBoundaryOverflow
                                                  ? 10
                                                  : (compact ? 14 : 16)),
                                        width:
                                            h *
                                            (dbg.uiAuraPearlMode
                                                ? 0.48
                                                : (dbg.uiBoundaryOverflow
                                                      ? 0.72
                                                      : 0.56)),
                                        child: IgnorePointer(
                                          child: DebugBoundsTag(
                                            label: 'CheckIn:Art',
                                            isGraphic: true,
                                            color: const Color(0xFF8B5CF6),
                                            child: SizedBox.expand(
                                              child: dbg.buildResolvedImage(
                                                'CheckIn:Art',
                                                checkInDefaultArt,
                                                fit: BoxFit.contain,
                                                alignment:
                                                    Alignment.bottomRight,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    if (!isUrgentAlert &&
                                        !showSharedShell &&
                                        !isNeonRibbon &&
                                        !dbg
                                            .overrideFor('CheckIn:Chevron')
                                            .hidden)
                                      Positioned(
                                        right: compact ? 4 : 6,
                                        top: compact ? 3 : 4.5,
                                        child: IgnorePointer(
                                          ignoring: !dbg.enabled,
                                          child: DebugBoundsTag(
                                            label: 'CheckIn:Chevron',
                                            radius: compact ? 7 : 8,
                                            isGraphic: true,
                                            color: const Color(0xFF0EA5E9),
                                            child: Container(
                                              width: compact ? 14 : 16,
                                              height: compact ? 14 : 16,
                                              decoration: const BoxDecoration(
                                                color: Colors.white,
                                                shape: BoxShape.circle,
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Color(0x260F172A),
                                                    blurRadius: 3,
                                                    offset: Offset(0, 1),
                                                  ),
                                                ],
                                              ),
                                              child: Icon(
                                                Icons.chevron_right_rounded,
                                                color: const Color(0xFF1E1B4B),
                                                size: compact ? 11 : 13,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    Padding(
                                      padding: EdgeInsets.fromLTRB(
                                        compact ? 6 : 8,
                                        compact ? 2.5 : 3.0,
                                        hasCheckInArt
                                            ? (h *
                                                      (hasCheckInCustomArt
                                                          ? 0.64
                                                          : 0.46))
                                                  .clamp(24.0, 34.0)
                                            : (!isUrgentAlert &&
                                                  !showSharedShell &&
                                                  !isNeonRibbon)
                                            ? (compact ? 25.0 : 28.0)
                                            : (compact ? 6 : 8),
                                        compact ? 2.5 : 3.0,
                                      ),
                                      child: Row(
                                        children: [
                                          if (!dbg
                                              .overrideFor('CheckIn:Icon')
                                              .hidden) ...[
                                            DebugBoundsTag(
                                              label: 'CheckIn:Icon',
                                              radius: circleSize / 2,
                                              color: const Color(0xFF22D3EE),
                                              child: Container(
                                                width: circleSize,
                                                height: circleSize,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color:
                                                      dbg
                                                              .overrideFor(
                                                                'CheckIn:Icon',
                                                              )
                                                              .bgColorValue !=
                                                          null
                                                      ? Color(
                                                          dbg
                                                              .overrideFor(
                                                                'CheckIn:Icon',
                                                              )
                                                              .bgColorValue!,
                                                        )
                                                      : isUrgentAlert
                                                      ? const Color(
                                                          0xFFEF4444,
                                                        ).withValues(
                                                          alpha: 0.22,
                                                        )
                                                      : null,
                                                  gradient:
                                                      (isUrgentAlert ||
                                                          dbg
                                                                  .overrideFor(
                                                                    'CheckIn:Icon',
                                                                  )
                                                                  .bgColorValue !=
                                                              null)
                                                      ? null
                                                      : LinearGradient(
                                                          colors: isGlassFamily
                                                              ? const [
                                                                  Color(
                                                                    0xFF853BEF,
                                                                  ),
                                                                  Color(
                                                                    0xFF7028D9,
                                                                  ),
                                                                ]
                                                              : [
                                                                  Color(
                                                                    activeTheme
                                                                        .accentPrimary,
                                                                  ),
                                                                  Color.lerp(
                                                                    Color(
                                                                      activeTheme
                                                                          .accentPrimary,
                                                                    ),
                                                                    Color(
                                                                      activeTheme
                                                                          .accentSecondary,
                                                                    ),
                                                                    0.45,
                                                                  )!,
                                                                ],
                                                          begin:
                                                              Alignment.topLeft,
                                                          end: Alignment
                                                              .bottomRight,
                                                        ),
                                                  border: Border.all(
                                                    color: isUrgentAlert
                                                        ? const Color(
                                                            0xFFFF8888,
                                                          )
                                                        : Colors.white
                                                              .withValues(
                                                                alpha: 0.90,
                                                              ),
                                                    width: 1.5,
                                                  ),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color:
                                                          (isUrgentAlert
                                                                  ? const Color(
                                                                      0xFFFF4D4D,
                                                                    )
                                                                  : Color(
                                                                      activeTheme
                                                                          .accentPrimary,
                                                                    ))
                                                              .withValues(
                                                                alpha: 0.36,
                                                              ),
                                                      blurRadius: 7,
                                                    ),
                                                  ],
                                                ),
                                                child: Icon(
                                                  dbg
                                                          .overrideFor(
                                                            'CheckIn:Icon',
                                                          )
                                                          .resolvedIcon ??
                                                      (isUrgentAlert
                                                          ? Icons
                                                                .health_and_safety_rounded
                                                          : isNeonRibbon
                                                          ? Icons
                                                                .fingerprint_rounded
                                                          : isCheckOut
                                                          ? Icons.logout_rounded
                                                          : Icons
                                                                .fingerprint_rounded),
                                                  color:
                                                      dbg
                                                              .overrideFor(
                                                                'CheckIn:Icon',
                                                              )
                                                              .textColorValue !=
                                                          null
                                                      ? Color(
                                                          dbg
                                                              .overrideFor(
                                                                'CheckIn:Icon',
                                                              )
                                                              .textColorValue!,
                                                        )
                                                      : Colors.white,
                                                  size: circleSize * 0.60,
                                                ),
                                              ),
                                            ),
                                            SizedBox(width: compact ? 4.5 : 6),
                                          ],
                                          Expanded(
                                            child: LayoutBuilder(
                                              builder: (context, box) {
                                                final ov = dbg.overrideFor(
                                                  'CheckIn:Title',
                                                );
                                                final baseSize =
                                                    ((compact ? 15.0 : 18.5) +
                                                            ov.fontSizeDelta)
                                                        .clamp(8.0, 40.0);
                                                // Owner b76: counteract the FittedBox(scaleDown) below —
                                                // measure the title at baseSize and pre-divide by the
                                                // shrink factor so glyphs render at the true size.
                                                final painter = TextPainter(
                                                  text: TextSpan(
                                                    text: dbg
                                                        .effectiveText(
                                                          'CheckIn:Title',
                                                          activityTitle,
                                                        )
                                                        .toUpperCase(),
                                                    style: TextStyle(
                                                      fontSize: baseSize,
                                                      fontWeight:
                                                          ov.resolvedFontWeight ??
                                                          FontWeight.w900,
                                                      fontFamily: ov.fontFamily,
                                                    ),
                                                  ),
                                                  textDirection:
                                                      TextDirection.ltr,
                                                  maxLines: 1,
                                                )..layout();
                                                final natW = painter.width;
                                                final avail =
                                                    box.maxWidth.isFinite
                                                    ? box.maxWidth
                                                    : natW;
                                                final scaleF =
                                                    (avail > 0 && natW > avail)
                                                    ? avail / natW
                                                    : 1.0;
                                                final titleFontSize =
                                                    (baseSize / scaleF).clamp(
                                                      8.0,
                                                      64.0,
                                                    );
                                                return FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  alignment:
                                                      Alignment.centerLeft,
                                                  child: Container(
                                                    decoration: BoxDecoration(
                                                      // Owner b105: text-box hata diya — tint + shadow hi
                                                      // readability dete hain.
                                                      color: Colors.transparent,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            8,
                                                          ),
                                                    ),
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 4,
                                                          vertical: 2,
                                                        ),
                                                    child: Column(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        DebugBoundsTag(
                                                          label:
                                                              'CheckIn:Title',
                                                          child: dbg.wrapElementTextBg(
                                                            'CheckIn:Title',
                                                            Text(
                                                              dbg
                                                                  .effectiveText(
                                                                    'CheckIn:Title',
                                                                    activityTitle,
                                                                  )
                                                                  .toUpperCase(),
                                                              maxLines: 1,
                                                              style: dbg.resolveElementTextStyle(
                                                                'CheckIn:Title',
                                                                TextStyle(
                                                                  color: leftFg,
                                                                  fontSize:
                                                                      (compact
                                                                          ? 15.0
                                                                          : 18.5) +
                                                                      (titleFontSize -
                                                                          baseSize),
                                                                  height: 1.0,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w900,
                                                                  shadows:
                                                                      useArtShell &&
                                                                          !leftLight
                                                                      ? const [
                                                                          Shadow(
                                                                            color: Color(
                                                                              0x9900220C,
                                                                            ),
                                                                            blurRadius:
                                                                                2,
                                                                            offset: Offset(
                                                                              0,
                                                                              1,
                                                                            ),
                                                                          ),
                                                                        ]
                                                                      : null,
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          height: 2,
                                                        ),
                                                        Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            Container(
                                                              width: compact
                                                                  ? 10
                                                                  : 13,
                                                              height: compact
                                                                  ? 10
                                                                  : 13,
                                                              decoration: BoxDecoration(
                                                                color:
                                                                    isUrgentAlert
                                                                    ? const Color(
                                                                        0xFFEF4444,
                                                                      )
                                                                    : const Color(
                                                                        0xFF22E054,
                                                                      ),
                                                                shape: BoxShape
                                                                    .circle,
                                                                border: Border.all(
                                                                  color: Colors
                                                                      .white,
                                                                  width: 0.9,
                                                                ),
                                                              ),
                                                              child: Icon(
                                                                isUrgentAlert
                                                                    ? Icons
                                                                          .priority_high_rounded
                                                                    : isCheckOut
                                                                    ? Icons
                                                                          .north_east_rounded
                                                                    : Icons
                                                                          .check_rounded,
                                                                color: Colors
                                                                    .white,
                                                                size: compact
                                                                    ? 7
                                                                    : 8.5,
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                              width: 3,
                                                            ),
                                                            DebugBoundsTag(
                                                              label:
                                                                  'CheckIn:Time',
                                                              child: Builder(
                                                                builder: (context) {
                                                                  final timeOv =
                                                                      dbg.overrideFor(
                                                                        'CheckIn:Time',
                                                                      );
                                                                  return Text(
                                                                    dbg.effectiveText(
                                                                      'CheckIn:Time',
                                                                      activityTime,
                                                                    ),
                                                                    key: const ValueKey(
                                                                      'checkin-activity-time',
                                                                    ),
                                                                    maxLines: 1,
                                                                    style: TextStyle(
                                                                      color:
                                                                          timeOv.textColorValue !=
                                                                              null
                                                                          ? Color(
                                                                              timeOv.textColorValue!,
                                                                            )
                                                                          : leftFg.withValues(
                                                                              alpha: 0.92,
                                                                            ),
                                                                      fontSize:
                                                                          ((compact
                                                                                      ? 10.8
                                                                                      : 13.0) +
                                                                                  timeOv.fontSizeDelta)
                                                                              .clamp(
                                                                                6.0,
                                                                                72.0,
                                                                              ),
                                                                      height:
                                                                          1.05,
                                                                      fontFamily:
                                                                          timeOv
                                                                              .fontFamily ??
                                                                          dbg.dashboardFontFamily,
                                                                      letterSpacing:
                                                                          timeOv
                                                                              .letterSpacingDelta,
                                                                      decoration:
                                                                          timeOv
                                                                              .textUnderline
                                                                          ? TextDecoration.underline
                                                                          : null,
                                                                      fontWeight:
                                                                          timeOv
                                                                              .resolvedFontWeight ??
                                                                          FontWeight
                                                                              .w900,
                                                                      shadows:
                                                                          useArtShell &&
                                                                              !leftLight
                                                                          ? const [
                                                                              Shadow(
                                                                                color: Color(
                                                                                  0x9900220C,
                                                                                ),
                                                                                blurRadius: 2,
                                                                                offset: Offset(
                                                                                  0,
                                                                                  1,
                                                                                ),
                                                                              ),
                                                                            ]
                                                                          : null,
                                                                    ),
                                                                  );
                                                                },
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                        if (!isUrgentAlert &&
                                                            !showSharedShell) ...[
                                                          const SizedBox(
                                                            height: 2,
                                                          ),
                                                          Builder(
                                                            builder: (context) {
                                                              final sponsorOv =
                                                                  dbg.overrideFor(
                                                                    'CheckIn:Sponsor',
                                                                  );
                                                              final hasCustomTxt =
                                                                  sponsorOv
                                                                      .textOverride !=
                                                                  null;
                                                              final spColor =
                                                                  sponsorOv
                                                                          .textColorValue !=
                                                                      null
                                                                  ? Color(
                                                                      sponsorOv
                                                                          .textColorValue!,
                                                                    )
                                                                  : const Color(
                                                                      0xFF0F172A,
                                                                    );
                                                              final spFontSize =
                                                                  ((compact
                                                                              ? 7.4
                                                                              : 8.2) +
                                                                          sponsorOv
                                                                              .fontSizeDelta)
                                                                      .clamp(
                                                                        5.5,
                                                                        24.0,
                                                                      );
                                                              return DebugBoundsTag(
                                                                label:
                                                                    'CheckIn:Sponsor',
                                                                radius: 999,
                                                                color:
                                                                    const Color(
                                                                      0xFFFACC15,
                                                                    ),
                                                                child: Semantics(
                                                                  label:
                                                                      'Powered by blinkit Demo',
                                                                  child: Container(
                                                                    key: const ValueKey(
                                                                      'checkin-blinkit-badge',
                                                                    ),
                                                                    padding: EdgeInsets.symmetric(
                                                                      horizontal:
                                                                          compact
                                                                          ? 5.0
                                                                          : 6.0,
                                                                      vertical:
                                                                          compact
                                                                          ? 1.0
                                                                          : 1.5,
                                                                    ),
                                                                    decoration: BoxDecoration(
                                                                      gradient: LinearGradient(
                                                                        colors:
                                                                            sponsorOv.bgColorValue !=
                                                                                null
                                                                            ? [
                                                                                Color(
                                                                                  sponsorOv.bgColorValue!,
                                                                                ),
                                                                                Color(
                                                                                  sponsorOv.bgGradientValue ??
                                                                                      sponsorOv.bgColorValue!,
                                                                                ),
                                                                              ]
                                                                            : const [
                                                                                Color(
                                                                                  0xFFFFEA47,
                                                                                ),
                                                                                Color(
                                                                                  0xFFFACC15,
                                                                                ),
                                                                              ],
                                                                      ),
                                                                      borderRadius: BorderRadius.circular(
                                                                        sponsorOv.borderRadius ??
                                                                            999,
                                                                      ),
                                                                      boxShadow: const [
                                                                        BoxShadow(
                                                                          color: Color(
                                                                            0x26000000,
                                                                          ),
                                                                          blurRadius:
                                                                              2,
                                                                          offset: Offset(
                                                                            0,
                                                                            1,
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                    child:
                                                                        hasCustomTxt
                                                                        ? Text(
                                                                            dbg.effectiveText(
                                                                              'CheckIn:Sponsor',
                                                                              'Powered by blinkit',
                                                                            ),
                                                                            maxLines:
                                                                                1,
                                                                            style: TextStyle(
                                                                              fontFamily:
                                                                                  sponsorOv.fontFamily ??
                                                                                  'PlusJakartaSans',
                                                                              fontSize: spFontSize,
                                                                              height: 1.0,
                                                                              color: spColor,
                                                                              fontWeight:
                                                                                  sponsorOv.resolvedFontWeight ??
                                                                                  FontWeight.w800,
                                                                            ),
                                                                          )
                                                                        : Text.rich(
                                                                            maxLines:
                                                                                1,
                                                                            TextSpan(
                                                                              style: TextStyle(
                                                                                fontFamily:
                                                                                    sponsorOv.fontFamily ??
                                                                                    'PlusJakartaSans',
                                                                                fontSize: spFontSize,
                                                                                height: 1.0,
                                                                              ),
                                                                              children: [
                                                                                TextSpan(
                                                                                  text: 'Powered by ',
                                                                                  style: TextStyle(
                                                                                    color:
                                                                                        sponsorOv.textColorValue !=
                                                                                            null
                                                                                        ? spColor
                                                                                        : const Color(
                                                                                            0xFF1E293B,
                                                                                          ),
                                                                                    fontWeight: FontWeight.w700,
                                                                                  ),
                                                                                ),
                                                                                TextSpan(
                                                                                  text: 'blink',
                                                                                  style: TextStyle(
                                                                                    color: spColor,
                                                                                    fontWeight: FontWeight.w900,
                                                                                  ),
                                                                                ),
                                                                                TextSpan(
                                                                                  text: 'it',
                                                                                  style: TextStyle(
                                                                                    color:
                                                                                        sponsorOv.textColorValue !=
                                                                                            null
                                                                                        ? spColor
                                                                                        : const Color(
                                                                                            0xFF15803D,
                                                                                          ),
                                                                                    fontWeight: FontWeight.w900,
                                                                                  ),
                                                                                ),
                                                                              ],
                                                                            ),
                                                                          ),
                                                                  ),
                                                                ),
                                                              );
                                                            },
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (isNeonRibbon)
                  Container(
                    width: 1.0,
                    margin: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 8,
                    ),
                    color: Colors.white.withValues(alpha: 0.22),
                  )
                else
                  SizedBox(width: compact ? 4 : 6),
                // Right Freeze Ice-Pearl Card
                Expanded(
                  flex: 1,
                  child: DebugBoundsTag(
                    label: 'Freeze',
                    radius: compact ? 14 : 17,
                    fontSize: compact ? 11.5 : 13.5,
                    isGraphic: true,
                    color: const Color(0xFF2563EB),
                    child: SpringTapCard(
                      onTap: onTapFreeze,
                      borderRadius: radius,
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: radius,
                        child: InkWell(
                          key: const ValueKey('intelligence-context-card'),
                          borderRadius: radius,
                          onTap: onTapFreeze,
                          child: Builder(
                            builder: (context) {
                              final clipFreeze =
                                  freezeOv.clipContent ??
                                  freezeArtOv.clipContent ??
                                  freezeOv.bgInside;
                              return Container(
                                key: const ValueKey('freeze-art-shell'),
                                clipBehavior: clipFreeze
                                    ? Clip.antiAlias
                                    : Clip.none,
                                padding: EdgeInsets.zero,
                                decoration: BoxDecoration(
                                  color: Colors.transparent,
                                  gradient: isFrostedGlass
                                      ? null
                                      : freezeGradient,
                                  borderRadius: radius,
                                  border: Border.all(
                                    color: freezeOv.borderColorValue != null
                                        ? Color(freezeOv.borderColorValue!)
                                        : isUrgentAlert
                                        ? const Color(0xFFFCA5A5)
                                        : (!showSharedShell &&
                                              (freezeGradient != null ||
                                                  freezeCustomImg != null))
                                        ? (isClassicPearl
                                              ? const Color(0xFF7DD3FC)
                                              : Color(
                                                  activeTheme.cardBorder,
                                                ).withValues(alpha: 0.72))
                                        : Colors.transparent,
                                    width: freezeOv.borderWidth ?? 1.2,
                                  ),
                                  boxShadow:
                                      (freezeGradient != null ||
                                          freezeCustomImg != null)
                                      ? MemberTheme.neuSoftShadows
                                      : null,
                                ),
                                child: Stack(
                                  clipBehavior: clipFreeze
                                      ? Clip.antiAlias
                                      : Clip.none,
                                  children: [
                                    if (isFrostedGlass)
                                      Positioned.fill(
                                        child: ClipRRect(
                                          borderRadius: radius,
                                          child: BackdropFilter(
                                            filter: ui.ImageFilter.blur(
                                              sigmaX: frostSigma,
                                              sigmaY: frostSigma,
                                            ),
                                            child: freezeGradient != null
                                                ? DecoratedBox(
                                                    decoration: BoxDecoration(
                                                      gradient: freezeGradient,
                                                      borderRadius: radius,
                                                    ),
                                                  )
                                                : const SizedBox.expand(),
                                          ),
                                        ),
                                      ),
                                    if (freezeCustomImg == null &&
                                        freezeGradient != null &&
                                        useLegacyPillTexture) ...[
                                      Positioned.fill(
                                        child: IgnorePointer(
                                          child: ClipRRect(
                                            borderRadius: radius,
                                            child: Opacity(
                                              opacity: 0.22,
                                              child: Image.asset(
                                                'assets/material_pack/inbox/PulseVault/emerald_split_activity_shell.png',
                                                fit: BoxFit.cover,
                                                alignment:
                                                    Alignment.centerRight,
                                                errorBuilder: (_, __, ___) =>
                                                    const SizedBox.shrink(),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Positioned.fill(
                                        child: IgnorePointer(
                                          child: ClipRRect(
                                            borderRadius: radius,
                                            child: CustomPaint(
                                              painter: _TopPillGraphicPainter(
                                                isFreeze: true,
                                                isUrgentAlert: isUrgentAlert,
                                                accent: const Color(0xFF0284C7),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                    if (freezeBg != null)
                                      dbg.buildBgLayer(
                                        'Freeze',
                                        radius: compact ? 14.0 : 17.0,
                                      )
                                    else if (freezeCustomImg != null) ...[
                                      dbg.buildImageLayer(
                                        'Freeze',
                                        radius: compact ? 14.0 : 17.0,
                                      ),
                                      Positioned.fill(
                                        child: IgnorePointer(
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(
                                                alpha: 0.34,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    compact ? 14.0 : 17.0,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                    if (isUrgentAlert || !showSharedShell)
                                      Positioned(
                                        right: 0,
                                        top: hasFreezeCustomArt
                                            ? 2
                                            : (compact ? 22 : 26),
                                        bottom: 0,
                                        width: hasFreezeCustomArt
                                            ? h * 0.72
                                            : h * 0.60,
                                        child: IgnorePointer(
                                          child: DebugBoundsTag(
                                            label: 'Freeze:Art',
                                            isGraphic: true,
                                            color: const Color(0xFF7C3AED),
                                            child: SizedBox.expand(
                                              child:
                                                  freezeDefaultArt.isEmpty &&
                                                      !hasFreezeCustomArt
                                                  ? const SizedBox.shrink()
                                                  : dbg.buildResolvedImage(
                                                      'Freeze:Art',
                                                      freezeDefaultArt,
                                                      fit: BoxFit.contain,
                                                      alignment:
                                                          Alignment.bottomRight,
                                                    ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    if (!isUrgentAlert &&
                                        !showSharedShell &&
                                        !isNeonRibbon &&
                                        !dbg
                                            .overrideFor('Freeze:Chevron')
                                            .hidden)
                                      Positioned(
                                        right: compact ? 4 : 6,
                                        top: compact ? 3 : 4.5,
                                        child: IgnorePointer(
                                          ignoring: !dbg.enabled,
                                          child: DebugBoundsTag(
                                            label: 'Freeze:Chevron',
                                            radius: compact ? 7 : 8,
                                            isGraphic: true,
                                            color: const Color(0xFF0EA5E9),
                                            child: Container(
                                              width: compact ? 14 : 16,
                                              height: compact ? 14 : 16,
                                              decoration: const BoxDecoration(
                                                color: Colors.white,
                                                shape: BoxShape.circle,
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Color(0x260F172A),
                                                    blurRadius: 3,
                                                    offset: Offset(0, 1),
                                                  ),
                                                ],
                                              ),
                                              child: Icon(
                                                Icons.chevron_right_rounded,
                                                color: const Color(0xFF1E3A8A),
                                                size: compact ? 11 : 13,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    Padding(
                                      padding: EdgeInsets.fromLTRB(
                                        compact ? 6 : 8,
                                        compact ? 2.5 : 3.5,
                                        hasFreezeCustomArt
                                            ? (h * 0.64).clamp(32.0, 46.0)
                                            : (!isUrgentAlert &&
                                                      !showSharedShell
                                                  ? (compact ? 20.0 : 24.0)
                                                  : (compact ? 6 : 8)),
                                        compact ? 2.5 : 3.5,
                                      ),
                                      child: Row(
                                        children: [
                                          if (!dbg
                                              .overrideFor('Freeze:Icon')
                                              .hidden) ...[
                                            DebugBoundsTag(
                                              label: 'Freeze:Icon',
                                              radius: circleSize / 2,
                                              color: const Color(0xFF38BDF8),
                                              child: Container(
                                                width: circleSize,
                                                height: circleSize,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color:
                                                      dbg
                                                              .overrideFor(
                                                                'Freeze:Icon',
                                                              )
                                                              .bgColorValue !=
                                                          null
                                                      ? Color(
                                                          dbg
                                                              .overrideFor(
                                                                'Freeze:Icon',
                                                              )
                                                              .bgColorValue!,
                                                        )
                                                      : isUrgentAlert
                                                      ? const Color(0xFFFEE2E2)
                                                      : null,
                                                  gradient:
                                                      (isUrgentAlert ||
                                                          dbg
                                                                  .overrideFor(
                                                                    'Freeze:Icon',
                                                                  )
                                                                  .bgColorValue !=
                                                              null)
                                                      ? null
                                                      : LinearGradient(
                                                          colors: isGlassFamily
                                                              ? const [
                                                                  Color(
                                                                    0xFF38BDF8,
                                                                  ),
                                                                  Color(
                                                                    0xFF2695ED,
                                                                  ),
                                                                ]
                                                              : [
                                                                  Color(
                                                                    activeTheme
                                                                        .accentSecondary,
                                                                  ),
                                                                  Color.lerp(
                                                                    Color(
                                                                      activeTheme
                                                                          .accentSecondary,
                                                                    ),
                                                                    Color(
                                                                      activeTheme
                                                                          .accentPrimary,
                                                                    ),
                                                                    0.35,
                                                                  )!,
                                                                ],
                                                          begin:
                                                              Alignment.topLeft,
                                                          end: Alignment
                                                              .bottomRight,
                                                        ),
                                                  border: Border.all(
                                                    color: isUrgentAlert
                                                        ? const Color(
                                                            0xFFDC2626,
                                                          )
                                                        : Colors.white
                                                              .withValues(
                                                                alpha: 0.90,
                                                              ),
                                                    width: 1.5,
                                                  ),
                                                  boxShadow: isUrgentAlert
                                                      ? null
                                                      : [
                                                          BoxShadow(
                                                            color:
                                                                Color(
                                                                  activeTheme
                                                                      .accentSecondary,
                                                                ).withValues(
                                                                  alpha: 0.30,
                                                                ),
                                                            blurRadius: 6,
                                                            offset:
                                                                const Offset(
                                                                  0,
                                                                  1.5,
                                                                ),
                                                          ),
                                                        ],
                                                ),
                                                child: Icon(
                                                  dbg
                                                          .overrideFor(
                                                            'Freeze:Icon',
                                                          )
                                                          .resolvedIcon ??
                                                      (isUrgentAlert
                                                          ? Icons
                                                                .warning_amber_rounded
                                                          : Icons
                                                                .ac_unit_rounded),
                                                  color:
                                                      dbg
                                                              .overrideFor(
                                                                'Freeze:Icon',
                                                              )
                                                              .textColorValue !=
                                                          null
                                                      ? Color(
                                                          dbg
                                                              .overrideFor(
                                                                'Freeze:Icon',
                                                              )
                                                              .textColorValue!,
                                                        )
                                                      : isUrgentAlert
                                                      ? const Color(0xFFDC2626)
                                                      : Colors.white,
                                                  size: circleSize * 0.60,
                                                ),
                                              ),
                                            ),
                                            SizedBox(width: compact ? 4 : 5.5),
                                          ],
                                          Expanded(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  DebugBoundsTag(
                                                    label: 'Freeze:Title',
                                                    child: dbg.wrapElementTextBg(
                                                      'Freeze:Title',
                                                      Text(
                                                        dbg.effectiveText(
                                                          'Freeze:Title',
                                                          freezeTitle,
                                                        ),
                                                        maxLines: 1,
                                                        style: dbg.resolveElementTextStyle(
                                                          'Freeze:Title',
                                                          TextStyle(
                                                            color: useArtShell
                                                                ? rightFg
                                                                : isUrgentAlert
                                                                ? const Color(
                                                                    0xFFFF6B6B,
                                                                  )
                                                                : MemberTheme
                                                                      .ink,
                                                            fontSize: compact
                                                                ? 13.5
                                                                : 15.5,
                                                            height: 1.0,
                                                            fontWeight:
                                                                FontWeight.w900,
                                                            shadows:
                                                                useArtShell &&
                                                                    !rightDarkText
                                                                ? const [
                                                                    Shadow(
                                                                      color: Color(
                                                                        0x99021A44,
                                                                      ),
                                                                      blurRadius:
                                                                          2.5,
                                                                      offset:
                                                                          Offset(
                                                                            0,
                                                                            1,
                                                                          ),
                                                                    ),
                                                                  ]
                                                                : null,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 1),
                                                  DebugBoundsTag(
                                                    label: 'Freeze:Sub',
                                                    child: dbg.wrapElementTextBg(
                                                      'Freeze:Sub',
                                                      Text(
                                                        dbg.effectiveText(
                                                          'Freeze:Sub',
                                                          freezeSubtitle,
                                                        ),
                                                        maxLines: 1,
                                                        style: dbg.resolveElementTextStyle(
                                                          'Freeze:Sub',
                                                          TextStyle(
                                                            color: useArtShell
                                                                ? rightFg
                                                                      .withValues(
                                                                        alpha:
                                                                            0.88,
                                                                      )
                                                                : MemberTheme
                                                                      .muted,
                                                            fontSize: compact
                                                                ? 8.4
                                                                : 9.6,
                                                            height: 1.1,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            shadows:
                                                                useArtShell &&
                                                                    !rightDarkText
                                                                ? const [
                                                                    Shadow(
                                                                      color: Color(
                                                                        0x99021A44,
                                                                      ),
                                                                      blurRadius:
                                                                          2.5,
                                                                      offset:
                                                                          Offset(
                                                                            0,
                                                                            1,
                                                                          ),
                                                                    ),
                                                                  ]
                                                                : null,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  ...[
                                                    const SizedBox(height: 1.5),
                                                    DebugBoundsTag(
                                                      label: 'Freeze:Date',
                                                      child: dbg.wrapElementTextBg(
                                                        'Freeze:Date',
                                                        Text(
                                                          dbg.effectiveText(
                                                            'Freeze:Date',
                                                            freezeDateRange,
                                                          ),
                                                          maxLines: 1,
                                                          style: dbg.resolveElementTextStyle(
                                                            'Freeze:Date',
                                                            TextStyle(
                                                              color: rightFg
                                                                  .withValues(
                                                                    alpha: 0.88,
                                                                  ),
                                                              fontSize: compact
                                                                  ? 8.0
                                                                  : 9.2,
                                                              height: 1,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              shadows:
                                                                  rightDarkText
                                                                  ? null
                                                                  : const [
                                                                      Shadow(
                                                                        color: Color(
                                                                          0x99021A44,
                                                                        ),
                                                                        blurRadius:
                                                                            2,
                                                                        offset:
                                                                            Offset(
                                                                              0,
                                                                              1,
                                                                            ),
                                                                      ),
                                                                    ],
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                  const SizedBox(height: 2.5),
                                                  DebugBoundsTag(
                                                    label: 'Freeze:Days',
                                                    child: Container(
                                                      padding:
                                                          EdgeInsets.symmetric(
                                                            horizontal: compact
                                                                ? 5.5
                                                                : 7.5,
                                                            vertical: compact
                                                                ? 1.5
                                                                : 2.2,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        gradient:
                                                            const LinearGradient(
                                                              colors: [
                                                                Color(
                                                                  0xFFFFEA47,
                                                                ),
                                                                Color(
                                                                  0xFFFACC15,
                                                                ),
                                                              ],
                                                            ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              10,
                                                            ),
                                                        boxShadow: const [
                                                          BoxShadow(
                                                            color: Color(
                                                              0x33000000,
                                                            ),
                                                            blurRadius: 3,
                                                            offset: Offset(
                                                              0,
                                                              1,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                      child: Text(
                                                        dbg.effectiveText(
                                                          'Freeze:Days',
                                                          freezeDaysLeft,
                                                        ),
                                                        maxLines: 1,
                                                        style: TextStyle(
                                                          color:
                                                              dbg
                                                                      .overrideFor(
                                                                        'Freeze:Days',
                                                                      )
                                                                      .textColorValue !=
                                                                  null
                                                              ? Color(
                                                                  dbg
                                                                      .overrideFor(
                                                                        'Freeze:Days',
                                                                      )
                                                                      .textColorValue!,
                                                                )
                                                              : const Color(
                                                                  0xFF0F1E3D,
                                                                ),
                                                          fontFamily: dbg
                                                              .overrideFor(
                                                                'Freeze:Days',
                                                              )
                                                              .fontFamily,
                                                          letterSpacing: dbg
                                                              .overrideFor(
                                                                'Freeze:Days',
                                                              )
                                                              .letterSpacingDelta,
                                                          fontSize:
                                                              ((compact
                                                                          ? 8.2
                                                                          : 9.4) +
                                                                      dbg
                                                                          .overrideFor(
                                                                            'Freeze:Days',
                                                                          )
                                                                          .fontSizeDelta)
                                                                  .clamp(
                                                                    6.0,
                                                                    72.0,
                                                                  ),
                                                          height: 1,
                                                          fontWeight:
                                                              dbg
                                                                  .overrideFor(
                                                                    'Freeze:Days',
                                                                  )
                                                                  .resolvedFontWeight ??
                                                              FontWeight.w900,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _CompositeTopActionRowShell extends StatelessWidget {
  const _CompositeTopActionRowShell({
    required this.activityTitle,
    required this.activityTime,
    required this.freezeTitle,
    required this.freezeSubtitle,
    required this.freezeDateRange,
    required this.freezeDaysLeft,
    required this.updatesCount,
    required this.updatesLabel,
    required this.onTapActivity,
    required this.onTapFreeze,
    required this.onTapUpdates,
  });

  final String activityTitle;
  final String activityTime;
  final String freezeTitle;
  final String freezeSubtitle;
  final String freezeDateRange;
  final String freezeDaysLeft;
  final int updatesCount;
  final String updatesLabel;
  final VoidCallback onTapActivity;
  final VoidCallback onTapFreeze;
  final VoidCallback? onTapUpdates;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final textScale = (h / 100).clamp(0.72, 1.0);
        return Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: Image.asset(
                'assets/material_pack/inbox/PulseVault/gym_intelligence_top_activity_shell_blank.png',
                key: ValueKey('gym-intelligence-top-shell'),
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
              ),
            ),
            Positioned(
              left: w * 0.115,
              top: h * 0.07,
              width: w * 0.52,
              height: h * 0.29,
              child: FittedBox(
                alignment: Alignment.centerLeft,
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.fitness_center_rounded,
                      color: const Color(0xFF4D168A),
                      size: 17 * textScale,
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      'BAD GYM',
                      style: TextStyle(
                        color: Color(0xFF1C1C1C),
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      'Gym Intelligence',
                      style: TextStyle(
                        color: Color(0xFF17213B),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              right: w * 0.045,
              top: h * 0.04,
              width: w * 0.12,
              height: h * 0.32,
              child: onTapUpdates == null
                  ? const Icon(
                      Icons.notifications_none_rounded,
                      color: Color(0xFF42167E),
                    )
                  : UpdatesBellBadge(
                      count: updatesCount,
                      label: updatesLabel,
                      compact: true,
                      showLabel: false,
                      onTap: onTapUpdates!,
                    ),
            ),
            Positioned(
              left: 0,
              top: h * 0.37,
              width: w * 0.5,
              height: h * 0.63,
              child: Semantics(
                button: true,
                label: 'Check-in: $activityTime',
                child: InkWell(
                  key: const ValueKey('intelligence-event-card'),
                  onTap: onTapActivity,
                  borderRadius: BorderRadius.circular(22),
                  child: Padding(
                    padding: EdgeInsets.only(left: w * 0.17, right: w * 0.035),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            activityTitle.toUpperCase(),
                            maxLines: 1,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17 * textScale,
                              fontWeight: FontWeight.w800,
                              shadows: const [
                                Shadow(color: Color(0x66000000), blurRadius: 2),
                              ],
                            ),
                          ),
                          Text(
                            activityTime,
                            key: const ValueKey('checkin-activity-time'),
                            maxLines: 1,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5 * textScale,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: w * 0.5,
              top: h * 0.37,
              right: 0,
              height: h * 0.63,
              child: Semantics(
                button: true,
                label: 'Freeze plan: $freezeTitle, $freezeDaysLeft',
                child: InkWell(
                  key: const ValueKey('intelligence-context-card'),
                  onTap: onTapFreeze,
                  borderRadius: BorderRadius.circular(22),
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: w * 0.13,
                      top: h * 0.18,
                      right: w * 0.035,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            freezeTitle,
                            maxLines: 1,
                            style: TextStyle(
                              color: const Color(0xFF15C084),
                              fontSize: 16 * textScale,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            freezeSubtitle,
                            maxLines: 1,
                            style: TextStyle(
                              color: const Color(0xFF17213B),
                              fontSize: 9.5 * textScale,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            freezeDateRange,
                            maxLines: 1,
                            style: TextStyle(
                              color: const Color(0xFF174C9B),
                              fontSize: 8.5 * textScale,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            freezeDaysLeft,
                            maxLines: 1,
                            style: TextStyle(
                              color: const Color(0xFF174C9B),
                              fontSize: 8.5 * textScale,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Member portrait (with subtle 3D top pop-out), metadata, dynamic plan/status
/// pills, and tilted hanging metallic pass tag with vector barcode.
class MemberIdentityCard extends StatelessWidget {
  const MemberIdentityCard({
    required this.member,
    required this.palette,
    required this.onTapProfile,
    required this.onTapPassTag,
    this.onTapUpdates,
    this.compact = false,
    this.activityTitle,
    this.activityTime,
    this.streakText,
    this.freezeTitle,
    this.freezeSubtitle,
    this.freezeDateRange,
    this.freezeDaysLeft,
    this.isCheckOut = true,
    this.isUrgentAlert = false,
    this.useCompositeActivityShell = false,
    this.onTapActivity,
    this.onTapFreeze,
    super.key,
  });

  final MemberSample member;
  final MemberPlanPalette palette;
  final VoidCallback onTapProfile;
  final VoidCallback onTapPassTag;
  final VoidCallback? onTapUpdates;
  final bool compact;
  final String? activityTitle;
  final String? activityTime;
  final String? streakText;
  final String? freezeTitle;
  final String? freezeSubtitle;
  final String? freezeDateRange;
  final String? freezeDaysLeft;
  final bool isCheckOut;
  final bool isUrgentAlert;
  final bool useCompositeActivityShell;
  final VoidCallback? onTapActivity;
  final VoidCallback? onTapFreeze;

  @override
  Widget build(BuildContext context) {
    final isActive = member.isActive;
    final statusGradient = isActive
        ? const [Color(0xFF1CC660), Color(0xFF067B33)]
        : const [Color(0xFFF04452), Color(0xFFB81424)];
    final statusIcon = isActive ? Icons.check_rounded : Icons.close_rounded;
    final crownColor = palette.planName == 'Spark'
        ? const Color(0xFFFFE152)
        : palette.planBadgeText;
    final hasTopActionRow = activityTitle != null && freezeTitle != null;

    return LayoutBuilder(
      builder: (context, cardBox) {
        final dbg = LayoutDebugController.instance;
        final h = cardBox.maxHeight.isFinite
            ? cardBox.maxHeight
            : (compact
                  ? (hasTopActionRow ? 120.0 : 72.0)
                  : (hasTopActionRow ? 150.0 : 92.0));
        // Reserve explicit minimums for the identity controls and both action
        // cards. The slightly shorter identity share gives the supplied
        // Check-in/Freeze shells more of the integrated card height.
        final stripGap = compact ? 4.0 : 5.0;
        const identityMin = 52.0;
        // Owner b85: the supplied Check-in/Freeze artwork needs real
        // height. The old 30/34dp minimum let the expanded layout
        // squeeze the strip until it overlapped the identity row.
        final stripMin = compact ? 52.0 : 64.0;
        var identityHeight = h;
        var stripHeight = 0.0;
        if (hasTopActionRow) {
          final maxIdentity = h - stripGap - stripMin;
          // Give Check-in & Freeze more vertical breathing room in the top white space.
          identityHeight = (h * 0.46) - (dbg.topStripHeightDelta * 0.45);
          if (identityHeight < identityMin) identityHeight = identityMin;
          if (identityHeight > maxIdentity) identityHeight = maxIdentity;
          if (identityHeight < 0) identityHeight = 0;
          stripHeight = (h - identityHeight - stripGap).clamp(0.0, h);
        }
        final portraitSize = (identityHeight * 0.96).clamp(44.0, 72.0);

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Check-in/Freeze sits first inside the same bordered member card,
                // matching the owner reference hierarchy while keeping one card.
                if (hasTopActionRow) ...[
                  SizedBox(
                    height: stripHeight,
                    // Owner b92: CheckIn + Freeze ek horizontal main
                    // component ('TopActionRow') ke do sub-components
                    // hain — parent select karo to dono saath move hote
                    // hain, tile tap karo to individual edit.
                    child: DebugBoundsTag(
                      label: 'TopActionRow',
                      radius: 16,
                      color: const Color(0xFF7B81BE),
                      child: SplitTopActionRowStrip(
                        compact: compact,
                        activityTitle: activityTitle!,
                        activityTime: activityTime!,
                        streakText: streakText!,
                        freezeTitle: freezeTitle!,
                        freezeSubtitle: freezeSubtitle!,
                        freezeDateRange: freezeDateRange!,
                        freezeDaysLeft: freezeDaysLeft!,
                        isCheckOut: isCheckOut,
                        isUrgentAlert: isUrgentAlert,
                        useCompositeActivityShell: useCompositeActivityShell,
                        updatesCount: member.updatesCount,
                        updatesLabel: member.updatesLabel,
                        onTapUpdates: onTapUpdates,
                        onTapActivity: onTapActivity ?? () {},
                        onTapFreeze: onTapFreeze ?? () {},
                      ),
                    ),
                  ),
                  SizedBox(height: stripGap),
                ],
                // Identity section with portrait, name, metadata + Active, PlanPill, and BellBadge
                Builder(
                  builder: (context) {
                    final portraitOv = dbg.overrideFor('Portrait');
                    final ringPad =
                        (portraitOv.borderWidth ?? (2.8 + dbg.borderWidthDelta))
                            .clamp(0.5, 12.0);
                    final portraitRadius = portraitOv.borderRadius;
                    final portraitShape = portraitRadius != null
                        ? BoxShape.rectangle
                        : BoxShape.circle;
                    return SizedBox(
                      height: identityHeight,
                      child: Builder(
                        builder: (context) {
                          final infoTheme = dbg.effectiveDesignTheme;
                          final infoOv = dbg.overrideFor('Info');
                          final isNeonRibbonInfo =
                              infoTheme.styleKind ==
                              PosterStyleKind.neonLeatherRibbon;
                          final useInfoCardDeco =
                              infoOv.bgColorValue != null ||
                              (!isNeonRibbonInfo &&
                                  (dbg.uiAuraPearlMode ||
                                      infoTheme.isDarkPassCard));
                          final clipInfo = infoOv.clipContent ?? false;
                          final darkInfo = infoTheme.isDarkPassCard;
                          final stackBody = Stack(
                            clipBehavior: clipInfo ? Clip.antiAlias : Clip.none,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: SpringTapCard(
                                      onTap: onTapProfile,
                                      borderRadius: BorderRadius.circular(14),
                                      child: InkWell(
                                        key: const ValueKey(
                                          'member-profile-button',
                                        ),
                                        onTap: onTapProfile,
                                        borderRadius: BorderRadius.circular(14),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.center,
                                          children: [
                                            DebugBoundsTag(
                                              label: 'Portrait',
                                              radius: portraitRadius ?? 16,
                                              isGraphic: true,
                                              color: const Color(0xFFD97706),
                                              child: SizedBox(
                                                width: portraitSize,
                                                height: portraitSize,
                                                child:
                                                    infoTheme.styleKind ==
                                                            PosterStyleKind
                                                                .neonLeatherRibbon ||
                                                        infoTheme.styleKind ==
                                                            PosterStyleKind
                                                                .neumorphIce ||
                                                        infoTheme.styleKind ==
                                                            PosterStyleKind
                                                                .cosmicNeonGlass ||
                                                        infoTheme.styleKind ==
                                                            PosterStyleKind
                                                                .pearlAuroraWave
                                                    ? Stack(
                                                        clipBehavior: Clip.none,
                                                        children: [
                                                          const Positioned(
                                                            left: -3,
                                                            right: -3,
                                                            top: -3,
                                                            bottom: -3,
                                                            child: IgnorePointer(
                                                              child: CustomPaint(
                                                                painter: ScallopedBadgePainter(
                                                                  color: Color(
                                                                    0x126366F1,
                                                                  ),
                                                                  strokeColor:
                                                                      Color(
                                                                        0x2238BDF8,
                                                                      ),
                                                                  lobes: 16,
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                          Positioned.fill(
                                                            child: Container(
                                                              key: const ValueKey(
                                                                'member-portrait-glow-ring',
                                                              ),
                                                              padding:
                                                                  EdgeInsets.all(
                                                                    ringPad,
                                                                  ),
                                                              decoration: BoxDecoration(
                                                                shape:
                                                                    portraitShape,
                                                                borderRadius:
                                                                    portraitRadius !=
                                                                        null
                                                                    ? BorderRadius.circular(
                                                                        portraitRadius,
                                                                      )
                                                                    : null,
                                                                gradient:
                                                                    portraitOv
                                                                            .borderColorValue !=
                                                                        null
                                                                    ? LinearGradient(
                                                                        colors: [
                                                                          Color(
                                                                            portraitOv.borderColorValue!,
                                                                          ),
                                                                          Color(
                                                                            portraitOv.borderColorValue!,
                                                                          ),
                                                                        ],
                                                                      )
                                                                    : LinearGradient(
                                                                        colors:
                                                                            infoTheme.styleKind ==
                                                                                PosterStyleKind.neonLeatherRibbon
                                                                            ? const [
                                                                                Color(
                                                                                  0xFFF1F5F9,
                                                                                ),
                                                                                Color(
                                                                                  0xFF94A3B8,
                                                                                ),
                                                                                Color(
                                                                                  0xFFE2E8F0,
                                                                                ),
                                                                              ]
                                                                            : infoTheme.styleKind ==
                                                                                  PosterStyleKind.pearlAuroraWave
                                                                            ? const [
                                                                                Color(
                                                                                  0xFFFDE047,
                                                                                ),
                                                                                Color(
                                                                                  0xFFF59E0B,
                                                                                ),
                                                                                Color(
                                                                                  0xFFFBBF24,
                                                                                ),
                                                                              ]
                                                                            : infoTheme.styleKind ==
                                                                                  PosterStyleKind.cosmicNeonGlass
                                                                            ? const [
                                                                                Color(
                                                                                  0xFF22D3EE,
                                                                                ),
                                                                                Color(
                                                                                  0xFF6366F1,
                                                                                ),
                                                                                Color(
                                                                                  0xFFEC4899,
                                                                                ),
                                                                              ]
                                                                            : const [
                                                                                Color(
                                                                                  0xFF38BDF8,
                                                                                ),
                                                                                Color(
                                                                                  0xFF6366F1,
                                                                                ),
                                                                                Color(
                                                                                  0xFFC084FC,
                                                                                ),
                                                                                Color(
                                                                                  0xFFEC4899,
                                                                                ),
                                                                              ],
                                                                        begin: Alignment
                                                                            .topLeft,
                                                                        end: Alignment
                                                                            .bottomRight,
                                                                      ),
                                                                boxShadow: [
                                                                  BoxShadow(
                                                                    color:
                                                                        portraitOv.borderColorValue !=
                                                                            null
                                                                        ? Color(
                                                                            portraitOv.borderColorValue!,
                                                                          ).withValues(
                                                                            alpha:
                                                                                0.45,
                                                                          )
                                                                        : infoTheme.styleKind ==
                                                                              PosterStyleKind.neonLeatherRibbon
                                                                        ? const Color(
                                                                            0x9922E54C,
                                                                          )
                                                                        : infoTheme.styleKind ==
                                                                              PosterStyleKind.pearlAuroraWave
                                                                        ? const Color(
                                                                            0x66F59E0B,
                                                                          )
                                                                        : const Color(
                                                                            0x666366F1,
                                                                          ),
                                                                    blurRadius:
                                                                        10,
                                                                    spreadRadius:
                                                                        0.5,
                                                                  ),
                                                                ],
                                                              ),
                                                              child: Container(
                                                                decoration: BoxDecoration(
                                                                  shape:
                                                                      portraitShape,
                                                                  borderRadius:
                                                                      portraitRadius !=
                                                                          null
                                                                      ? BorderRadius.circular(
                                                                          (portraitRadius -
                                                                                  1.5)
                                                                              .clamp(
                                                                                2.0,
                                                                                64.0,
                                                                              ),
                                                                        )
                                                                      : null,
                                                                  color: Colors
                                                                      .white,
                                                                ),
                                                                padding:
                                                                    const EdgeInsets.all(
                                                                      1.8,
                                                                    ),
                                                                child: ClipRRect(
                                                                  borderRadius:
                                                                      BorderRadius.circular(
                                                                        portraitRadius ??
                                                                            999,
                                                                      ),
                                                                  child: Stack(
                                                                    fit: StackFit
                                                                        .expand,
                                                                    children: [
                                                                      DebugBoundsTag(
                                                                        label:
                                                                            'Portrait:Plate',
                                                                        radius:
                                                                            30,
                                                                        isGraphic:
                                                                            true,
                                                                        color: const Color(
                                                                          0xFFEAB308,
                                                                        ),
                                                                        child:
                                                                            infoTheme.styleKind ==
                                                                                PosterStyleKind.neonLeatherRibbon
                                                                            ? DecoratedBox(
                                                                                key: const ValueKey(
                                                                                  'member-gold-photo-backplate',
                                                                                ),
                                                                                decoration: const BoxDecoration(
                                                                                  gradient: RadialGradient(
                                                                                    colors: [
                                                                                      Color(
                                                                                        0xFF65FF2E,
                                                                                      ),
                                                                                      Color(
                                                                                        0xFF16A34A,
                                                                                      ),
                                                                                      Color(
                                                                                        0xFF052E16,
                                                                                      ),
                                                                                    ],
                                                                                    stops: [
                                                                                      0.0,
                                                                                      0.58,
                                                                                      1.0,
                                                                                    ],
                                                                                  ),
                                                                                ),
                                                                              )
                                                                            : dbg.buildResolvedImage(
                                                                                'Portrait:Plate',
                                                                                'assets/material_pack/inbox/PulseVault/portrait_gold_plate_v2.png',
                                                                                key: const ValueKey(
                                                                                  'member-gold-photo-backplate',
                                                                                ),
                                                                                fit: BoxFit.cover,
                                                                              ),
                                                                      ),
                                                                      DebugBoundsTag(
                                                                        label:
                                                                            'Portrait:Art',
                                                                        radius:
                                                                            30,
                                                                        isGraphic:
                                                                            true,
                                                                        color: const Color(
                                                                          0xFF22C55E,
                                                                        ),
                                                                        child: dbg.buildResolvedImage(
                                                                          'Portrait:Art',
                                                                          dbg
                                                                                  .overrideFor(
                                                                                    'Portrait',
                                                                                  )
                                                                                  .imageSource ??
                                                                              'assets/material_pack/inbox/PulseVault/ashwani_hero_cutout.png',
                                                                          fit: BoxFit
                                                                              .cover,
                                                                          alignment:
                                                                              Alignment.topCenter,
                                                                        ),
                                                                      ),
                                                                    ],
                                                                  ),
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      )
                                                    : Stack(
                                                        clipBehavior: Clip.none,
                                                        children: [
                                                          Positioned(
                                                            left: -3,
                                                            right: -3,
                                                            top: -3,
                                                            bottom: -3,
                                                            child: IgnorePointer(
                                                              child: CustomPaint(
                                                                painter: ScallopedBadgePainter(
                                                                  color: const Color(
                                                                    0x36B6E62E,
                                                                  ),
                                                                  strokeColor:
                                                                      const Color(
                                                                        0x8816A34A,
                                                                      ),
                                                                  lobes: 14,
                                                                  cornerStickerColor:
                                                                      dbg.uiCloudScallop
                                                                      ? const Color(
                                                                          0xFFFF6D3B,
                                                                        )
                                                                      : null,
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                          Positioned.fill(
                                                            child: DebugBoundsTag(
                                                              label:
                                                                  'Portrait:Plate',
                                                              radius: 16,
                                                              isGraphic: true,
                                                              color:
                                                                  const Color(
                                                                    0xFFEAB308,
                                                                  ),
                                                              child: Container(
                                                                decoration: BoxDecoration(
                                                                  borderRadius:
                                                                      BorderRadius.circular(
                                                                        16,
                                                                      ),
                                                                  boxShadow: const [
                                                                    BoxShadow(
                                                                      color: Color(
                                                                        0x1A12251B,
                                                                      ),
                                                                      blurRadius:
                                                                          4,
                                                                      offset:
                                                                          Offset(
                                                                            0,
                                                                            1.5,
                                                                          ),
                                                                    ),
                                                                  ],
                                                                ),
                                                                child: dbg.buildResolvedImage(
                                                                  'Portrait:Plate',
                                                                  'assets/material_pack/inbox/PulseVault/portrait_gold_plate_v2.png',
                                                                  key: const ValueKey(
                                                                    'member-gold-photo-backplate',
                                                                  ),
                                                                  fit: BoxFit
                                                                      .contain,
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                          Positioned(
                                                            left: 3.0,
                                                            right: 3.0,
                                                            bottom: 3.0,
                                                            top: -4,
                                                            child: DebugBoundsTag(
                                                              label:
                                                                  'Portrait:Art',
                                                              radius: 14,
                                                              isGraphic: true,
                                                              color:
                                                                  const Color(
                                                                    0xFF22C55E,
                                                                  ),
                                                              child: ClipRRect(
                                                                borderRadius:
                                                                    const BorderRadius.vertical(
                                                                      bottom:
                                                                          Radius.circular(
                                                                            13.5,
                                                                          ),
                                                                    ),
                                                                child: Transform.translate(
                                                                  offset:
                                                                      const Offset(
                                                                        0,
                                                                        2.0,
                                                                      ),
                                                                  child: dbg.buildResolvedImage(
                                                                    'Portrait:Art',
                                                                    dbg
                                                                            .overrideFor(
                                                                              'Portrait',
                                                                            )
                                                                            .imageSource ??
                                                                        'assets/material_pack/inbox/PulseVault/ashwani_hero_cutout.png',
                                                                    fit: BoxFit
                                                                        .contain,
                                                                    alignment:
                                                                        Alignment
                                                                            .bottomCenter,
                                                                  ),
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                          Positioned(
                                                            top: -3,
                                                            right: -3,
                                                            child: IgnorePointer(
                                                              child: Container(
                                                                width: compact
                                                                    ? 15
                                                                    : 17,
                                                                height: compact
                                                                    ? 15
                                                                    : 17,
                                                                decoration: BoxDecoration(
                                                                  gradient: const LinearGradient(
                                                                    colors: [
                                                                      Color(
                                                                        0xFFFFE066,
                                                                      ),
                                                                      Color(
                                                                        0xFFFFB703,
                                                                      ),
                                                                    ],
                                                                  ),
                                                                  shape: BoxShape
                                                                      .circle,
                                                                  border: Border.all(
                                                                    color: Colors
                                                                        .white,
                                                                    width: 1.0,
                                                                  ),
                                                                  boxShadow: const [
                                                                    BoxShadow(
                                                                      color: Color(
                                                                        0x33D97706,
                                                                      ),
                                                                      blurRadius:
                                                                          4,
                                                                    ),
                                                                  ],
                                                                ),
                                                                child: Icon(
                                                                  Icons
                                                                      .workspace_premium_rounded,
                                                                  color: const Color(
                                                                    0xFF451A03,
                                                                  ),
                                                                  size: compact
                                                                      ? 9.5
                                                                      : 11,
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                              ),
                                            ),
                                            SizedBox(width: compact ? 6 : 8),
                                            Expanded(
                                              child: DebugBoundsTag(
                                                label: 'Info',
                                                fontSize: compact ? 15.5 : 18.0,
                                                color: const Color(0xFF4F46E5),
                                                child: Column(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Flexible(
                                                      child: Row(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .center,
                                                        children: [
                                                          Expanded(
                                                            child: LayoutBuilder(
                                                              builder: (context, infoBox) {
                                                                final cardTheme =
                                                                    dbg.effectiveDesignTheme;
                                                                final cardIsClassic =
                                                                    cardTheme
                                                                        .styleKind ==
                                                                    PosterStyleKind
                                                                        .emeraldPearl;
                                                                final cardInk =
                                                                    cardIsClassic
                                                                    ? MemberTheme
                                                                          .ink
                                                                    : Color(
                                                                        cardTheme
                                                                            .primaryInk,
                                                                      );
                                                                final cardMuted =
                                                                    cardIsClassic
                                                                    ? MemberTheme
                                                                          .muted
                                                                    : Color(
                                                                        cardTheme
                                                                            .mutedInk,
                                                                      );
                                                                final nameOv = dbg
                                                                    .overrideFor(
                                                                      'Info',
                                                                    );
                                                                final nameBase =
                                                                    ((compact
                                                                                ? 15.5
                                                                                : 18.0) +
                                                                            nameOv.fontSizeDelta)
                                                                        .clamp(
                                                                          10.0,
                                                                          30.0,
                                                                        );
                                                                final namePainter = TextPainter(
                                                                  text: TextSpan(
                                                                    text: dbg.effectiveText(
                                                                      'Info',
                                                                      member
                                                                          .name,
                                                                    ),
                                                                    style: TextStyle(
                                                                      fontSize:
                                                                          nameBase,
                                                                      fontWeight:
                                                                          nameOv
                                                                              .resolvedFontWeight ??
                                                                          FontWeight
                                                                              .w800,
                                                                      fontFamily:
                                                                          nameOv
                                                                              .fontFamily,
                                                                    ),
                                                                  ),
                                                                  textDirection:
                                                                      TextDirection
                                                                          .ltr,
                                                                  maxLines: 1,
                                                                )..layout();
                                                                final nameScale =
                                                                    (infoBox
                                                                            .maxWidth
                                                                            .isFinite &&
                                                                        infoBox.maxWidth >
                                                                            0 &&
                                                                        namePainter.width >
                                                                            infoBox.maxWidth)
                                                                    ? infoBox.maxWidth /
                                                                          namePainter
                                                                              .width
                                                                    : 1.0;
                                                                final nameFontSize =
                                                                    (nameBase /
                                                                            nameScale)
                                                                        .clamp(
                                                                          10.0,
                                                                          48.0,
                                                                        );
                                                                return FittedBox(
                                                                  fit: BoxFit
                                                                      .scaleDown,
                                                                  alignment:
                                                                      Alignment
                                                                          .centerLeft,
                                                                  child: SizedBox(
                                                                    width: infoBox
                                                                        .maxWidth,
                                                                    child: Column(
                                                                      crossAxisAlignment:
                                                                          CrossAxisAlignment
                                                                              .start,
                                                                      mainAxisSize:
                                                                          MainAxisSize
                                                                              .min,
                                                                      children: [
                                                                        Row(
                                                                          crossAxisAlignment:
                                                                              CrossAxisAlignment.center,
                                                                          children: [
                                                                            if (LayoutDebugController.instance.uiPurelyFlavorCaps) ...[
                                                                              PurelyLeafSprout(
                                                                                size: compact
                                                                                    ? 13
                                                                                    : 15,
                                                                              ),
                                                                              const SizedBox(
                                                                                width: 4,
                                                                              ),
                                                                            ],
                                                                            Expanded(
                                                                              child: DebugBoundsTag(
                                                                                label: 'Info:Name',
                                                                                fontSize: nameFontSize,
                                                                                color: const Color(
                                                                                  0xFF4F46E5,
                                                                                ),
                                                                                child: Builder(
                                                                                  builder:
                                                                                      (
                                                                                        context,
                                                                                      ) {
                                                                                        final nameLayerOv = dbg.overrideFor(
                                                                                          'Info:Name',
                                                                                        );
                                                                                        final nameText = dbg.effectiveText(
                                                                                          'Info:Name',
                                                                                          dbg.effectiveText(
                                                                                            'Info',
                                                                                            member.name,
                                                                                          ),
                                                                                        );
                                                                                        final nameColor =
                                                                                            nameLayerOv.textColorValue !=
                                                                                                null
                                                                                            ? Color(
                                                                                                nameLayerOv.textColorValue!,
                                                                                              )
                                                                                            : nameOv.textColorValue !=
                                                                                                  null
                                                                                            ? Color(
                                                                                                nameOv.textColorValue!,
                                                                                              )
                                                                                            : cardInk;
                                                                                        final effSize =
                                                                                            (nameFontSize +
                                                                                                    nameLayerOv.fontSizeDelta)
                                                                                                .clamp(
                                                                                                  10.0,
                                                                                                  48.0,
                                                                                                );
                                                                                        final effFont =
                                                                                            nameLayerOv.fontFamily ??
                                                                                            nameOv.fontFamily ??
                                                                                            'PlusJakartaSans';
                                                                                        final effWeight =
                                                                                            nameLayerOv.resolvedFontWeight ??
                                                                                            nameOv.resolvedFontWeight ??
                                                                                            FontWeight.w900;
                                                                                        final baseNameStyle = dbg.resolveElementTextStyle(
                                                                                          'Info:Name',
                                                                                          TextStyle(
                                                                                            color: nameColor,
                                                                                            fontSize: effSize,
                                                                                            height: 1.04,
                                                                                            letterSpacing: -0.5,
                                                                                            fontFamily: effFont,
                                                                                            fontWeight: effWeight,
                                                                                          ),
                                                                                          applyFontFallback: false,
                                                                                        );
                                                                                        return FittedBox(
                                                                                          fit: BoxFit.scaleDown,
                                                                                          alignment: Alignment.centerLeft,
                                                                                          child: dbg.wrapElementTextBg(
                                                                                            'Info:Name',
                                                                                            dbg.uiTwoToneHeaders
                                                                                                ? Text.rich(
                                                                                                    buildTwoToneTextSpan(
                                                                                                      text: nameText,
                                                                                                      baseStyle: baseNameStyle,
                                                                                                      highlightColor: Color(
                                                                                                        cardTheme.accentPrimary,
                                                                                                      ),
                                                                                                    ),
                                                                                                    maxLines: 1,
                                                                                                  )
                                                                                                : Text(
                                                                                                    nameText,
                                                                                                    maxLines: 1,
                                                                                                    style: baseNameStyle,
                                                                                                  ),
                                                                                          ),
                                                                                        );
                                                                                      },
                                                                                ),
                                                                              ),
                                                                            ),
                                                                            if (dbg.uiAuraPearlMode) ...[
                                                                              const SizedBox(
                                                                                width: 6,
                                                                              ),
                                                                              DebugBoundsTag(
                                                                                label: 'StatusPill',
                                                                                radius: 10,
                                                                                fontSize: compact
                                                                                    ? 8.5
                                                                                    : 9.2,
                                                                                color: const Color(
                                                                                  0xFF16A34A,
                                                                                ),
                                                                                child: _DynamicPill(
                                                                                  key: const ValueKey(
                                                                                    'member-status-pill',
                                                                                  ),
                                                                                  studioId: 'StatusPill',
                                                                                  label: member.status,
                                                                                  gradient: statusGradient,
                                                                                  textColor: Colors.white,
                                                                                  leadingIcon: statusIcon,
                                                                                  compact: true,
                                                                                ),
                                                                              ),
                                                                            ],
                                                                            if (onTapUpdates !=
                                                                                    null &&
                                                                                !useCompositeActivityShell)
                                                                              SizedBox(
                                                                                width: compact
                                                                                    ? 28
                                                                                    : 34,
                                                                              ),
                                                                          ],
                                                                        ),
                                                                        SizedBox(
                                                                          height:
                                                                              compact
                                                                              ? 1.0
                                                                              : 2.0,
                                                                        ),
                                                                        FittedBox(
                                                                          fit: BoxFit
                                                                              .scaleDown,
                                                                          alignment:
                                                                              Alignment.centerLeft,
                                                                          child: Row(
                                                                            mainAxisSize:
                                                                                MainAxisSize.min,
                                                                            children: [
                                                                              Icon(
                                                                                Icons.badge_outlined,
                                                                                size: compact
                                                                                    ? 9.5
                                                                                    : 11,
                                                                                color: cardMuted,
                                                                              ),
                                                                              const SizedBox(
                                                                                width: 3,
                                                                              ),
                                                                              DebugBoundsTag(
                                                                                label: 'Info:Badge',
                                                                                child: Text(
                                                                                  dbg.effectiveText(
                                                                                    'Info:Badge',
                                                                                    member.memberBadge,
                                                                                  ),
                                                                                  maxLines: 1,
                                                                                  style: TextStyle(
                                                                                    color:
                                                                                        dbg
                                                                                                .overrideFor(
                                                                                                  'Info:Badge',
                                                                                                )
                                                                                                .textColorValue !=
                                                                                            null
                                                                                        ? Color(
                                                                                            dbg
                                                                                                .overrideFor(
                                                                                                  'Info:Badge',
                                                                                                )
                                                                                                .textColorValue!,
                                                                                          )
                                                                                        : cardInk,
                                                                                    fontSize:
                                                                                        ((compact
                                                                                                    ? 9.8
                                                                                                    : 11.0) +
                                                                                                dbg
                                                                                                    .overrideFor(
                                                                                                      'Info:Badge',
                                                                                                    )
                                                                                                    .fontSizeDelta)
                                                                                            .clamp(
                                                                                              6.0,
                                                                                              26.0,
                                                                                            ),
                                                                                    height: 1,
                                                                                    fontFamily:
                                                                                        dbg
                                                                                            .overrideFor(
                                                                                              'Info:Badge',
                                                                                            )
                                                                                            .fontFamily ??
                                                                                        dbg
                                                                                            .overrideFor(
                                                                                              'Info',
                                                                                            )
                                                                                            .fontFamily,
                                                                                    fontWeight:
                                                                                        dbg
                                                                                            .overrideFor(
                                                                                              'Info:Badge',
                                                                                            )
                                                                                            .resolvedFontWeight ??
                                                                                        FontWeight.w700,
                                                                                  ),
                                                                                ),
                                                                              ),
                                                                              const SizedBox(
                                                                                width: 5,
                                                                              ),
                                                                              Container(
                                                                                width: 1,
                                                                                height: 9,
                                                                                color: cardMuted.withValues(
                                                                                  alpha: 0.5,
                                                                                ),
                                                                              ),
                                                                              const SizedBox(
                                                                                width: 5,
                                                                              ),
                                                                              Icon(
                                                                                Icons.person_rounded,
                                                                                size: compact
                                                                                    ? 9.5
                                                                                    : 11,
                                                                                color: cardMuted,
                                                                              ),
                                                                              const SizedBox(
                                                                                width: 2,
                                                                              ),
                                                                              DebugBoundsTag(
                                                                                label: 'Info:Age',
                                                                                child: Text(
                                                                                  dbg.effectiveText(
                                                                                    'Info:Age',
                                                                                    member.age,
                                                                                  ),
                                                                                  maxLines: 1,
                                                                                  style: TextStyle(
                                                                                    color:
                                                                                        dbg
                                                                                                .overrideFor(
                                                                                                  'Info:Age',
                                                                                                )
                                                                                                .textColorValue !=
                                                                                            null
                                                                                        ? Color(
                                                                                            dbg
                                                                                                .overrideFor(
                                                                                                  'Info:Age',
                                                                                                )
                                                                                                .textColorValue!,
                                                                                          )
                                                                                        : cardInk,
                                                                                    fontSize:
                                                                                        ((compact
                                                                                                    ? 9.8
                                                                                                    : 11.0) +
                                                                                                dbg
                                                                                                    .overrideFor(
                                                                                                      'Info:Age',
                                                                                                    )
                                                                                                    .fontSizeDelta)
                                                                                            .clamp(
                                                                                              6.0,
                                                                                              26.0,
                                                                                            ),
                                                                                    height: 1,
                                                                                    fontFamily:
                                                                                        dbg
                                                                                            .overrideFor(
                                                                                              'Info:Age',
                                                                                            )
                                                                                            .fontFamily ??
                                                                                        dbg
                                                                                            .overrideFor(
                                                                                              'Info',
                                                                                            )
                                                                                            .fontFamily,
                                                                                    fontWeight:
                                                                                        dbg
                                                                                            .overrideFor(
                                                                                              'Info:Age',
                                                                                            )
                                                                                            .resolvedFontWeight ??
                                                                                        FontWeight.w700,
                                                                                  ),
                                                                                ),
                                                                              ),
                                                                              const SizedBox(
                                                                                width: 5,
                                                                              ),
                                                                              Icon(
                                                                                Icons.male_rounded,
                                                                                size: compact
                                                                                    ? 9.5
                                                                                    : 11,
                                                                                color: cardMuted,
                                                                              ),
                                                                              const SizedBox(
                                                                                width: 2,
                                                                              ),
                                                                              DebugBoundsTag(
                                                                                label: 'Info:Gender',
                                                                                child: Text(
                                                                                  dbg.effectiveText(
                                                                                    'Info:Gender',
                                                                                    member.gender,
                                                                                  ),
                                                                                  maxLines: 1,
                                                                                  style: TextStyle(
                                                                                    color:
                                                                                        dbg
                                                                                                .overrideFor(
                                                                                                  'Info:Gender',
                                                                                                )
                                                                                                .textColorValue !=
                                                                                            null
                                                                                        ? Color(
                                                                                            dbg
                                                                                                .overrideFor(
                                                                                                  'Info:Gender',
                                                                                                )
                                                                                                .textColorValue!,
                                                                                          )
                                                                                        : cardInk,
                                                                                    fontSize:
                                                                                        ((compact
                                                                                                    ? 9.8
                                                                                                    : 11.0) +
                                                                                                dbg
                                                                                                    .overrideFor(
                                                                                                      'Info:Gender',
                                                                                                    )
                                                                                                    .fontSizeDelta)
                                                                                            .clamp(
                                                                                              6.0,
                                                                                              26.0,
                                                                                            ),
                                                                                    height: 1,
                                                                                    fontFamily:
                                                                                        dbg
                                                                                            .overrideFor(
                                                                                              'Info:Gender',
                                                                                            )
                                                                                            .fontFamily ??
                                                                                        dbg
                                                                                            .overrideFor(
                                                                                              'Info',
                                                                                            )
                                                                                            .fontFamily,
                                                                                    fontWeight:
                                                                                        dbg
                                                                                            .overrideFor(
                                                                                              'Info:Gender',
                                                                                            )
                                                                                            .resolvedFontWeight ??
                                                                                        FontWeight.w800,
                                                                                  ),
                                                                                ),
                                                                              ),
                                                                              if (!dbg.uiAuraPearlMode) ...[
                                                                                const SizedBox(
                                                                                  width: 6,
                                                                                ),
                                                                                DebugBoundsTag(
                                                                                  label: 'StatusPill',
                                                                                  radius: 10,
                                                                                  fontSize: compact
                                                                                      ? 8.5
                                                                                      : 9.2,
                                                                                  color: const Color(
                                                                                    0xFF16A34A,
                                                                                  ),
                                                                                  child: SizedBox(
                                                                                    width: compact
                                                                                        ? 64
                                                                                        : 72,
                                                                                    child: _DynamicPill(
                                                                                      key: const ValueKey(
                                                                                        'member-status-pill',
                                                                                      ),
                                                                                      studioId: 'StatusPill',
                                                                                      label: member.status,
                                                                                      gradient: statusGradient,
                                                                                      textColor: Colors.white,
                                                                                      leadingIcon: statusIcon,
                                                                                      compact: true,
                                                                                    ),
                                                                                  ),
                                                                                ),
                                                                              ],
                                                                            ],
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                );
                                                              },
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    SizedBox(
                                                      height: compact ? 2 : 3.5,
                                                    ),
                                                    Row(
                                                      children: [
                                                        Flexible(
                                                          child: DebugBoundsTag(
                                                            label: 'PlanPill',
                                                            radius: 14,
                                                            fontSize: compact
                                                                ? 10.2
                                                                : 11.6,
                                                            color: const Color(
                                                              0xFFEAB308,
                                                            ),
                                                            child: ConstrainedBox(
                                                              constraints:
                                                                  BoxConstraints(
                                                                    maxWidth:
                                                                        compact
                                                                        ? 148
                                                                        : 168,
                                                                  ),
                                                              child: InkWell(
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                      14,
                                                                    ),
                                                                onTap:
                                                                    onTapPassTag,
                                                                child: _DynamicPill(
                                                                  key: const ValueKey(
                                                                    'member-plan-pill',
                                                                  ),
                                                                  studioId:
                                                                      'PlanPill',
                                                                  label: member
                                                                      .plan,
                                                                  gradient: palette
                                                                      .planBadgeGradient,
                                                                  textColor: palette
                                                                      .planBadgeText,
                                                                  crownColor:
                                                                      crownColor,
                                                                  isCrown: true,
                                                                  trailingIcon:
                                                                      dbg.uiAuraPearlMode
                                                                      ? Icons
                                                                            .chevron_right_rounded
                                                                      : Icons
                                                                            .keyboard_arrow_down_rounded,
                                                                  compact:
                                                                      compact,
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (dbg.uiMintLeaves &&
                                  !dbg.overrideFor('Info:Leaves').hidden)
                                Positioned(
                                  right: -4,
                                  bottom: -5,
                                  width: compact ? 46 : 54,
                                  height: compact ? 36 : 42,
                                  child: IgnorePointer(
                                    ignoring: !dbg.enabled,
                                    child: DebugBoundsTag(
                                      label: 'Info:Leaves',
                                      radius: 14,
                                      isGraphic: true,
                                      color: const Color(0xFF10B981),
                                      child: ClipRRect(
                                        borderRadius: const BorderRadius.only(
                                          bottomRight: Radius.circular(14),
                                        ),
                                        child: dbg.buildResolvedImage(
                                          'Info:Leaves',
                                          'assets/material_pack/inbox/PulseVault/corner_leaves_3d_cutout.png',
                                          fit: BoxFit.contain,
                                          alignment: Alignment.bottomRight,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              if (onTapUpdates != null &&
                                  !useCompositeActivityShell)
                                Positioned(
                                  top: -1,
                                  right: 0,
                                  child: DebugBoundsTag(
                                    label: 'BellBadge',
                                    radius: 20,
                                    color: const Color(0xFFDC2626),
                                    child: UpdatesBellBadge(
                                      count: member.updatesCount,
                                      label: member.updatesLabel,
                                      compact: compact,
                                      passEyelet: true,
                                      showLabel: false,
                                      onTap: onTapUpdates!,
                                    ),
                                  ),
                                ),
                            ],
                          );
                          return Container(
                            clipBehavior: (useInfoCardDeco && clipInfo)
                                ? Clip.antiAlias
                                : Clip.none,
                            decoration: useInfoCardDeco
                                ? BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: darkInfo
                                          ? [
                                              Color(
                                                infoTheme.cardSurfaceTop,
                                              ).withValues(alpha: 0.94),
                                              Color(
                                                infoTheme.cardSurfaceBottom,
                                              ).withValues(alpha: 0.88),
                                            ]
                                          : [
                                              Colors.white.withValues(
                                                alpha: 0.94,
                                              ),
                                              const Color(
                                                0xFFF3F4FF,
                                              ).withValues(alpha: 0.88),
                                            ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: darkInfo
                                          ? Color(
                                              infoTheme.cardBorder,
                                            ).withValues(alpha: 0.75)
                                          : Colors.white.withValues(
                                              alpha: 0.95,
                                            ),
                                      width: 1.2,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x1E4338CA),
                                        blurRadius: 10,
                                        offset: Offset(0, 3),
                                      ),
                                    ],
                                  )
                                : null,
                            padding: useInfoCardDeco
                                ? EdgeInsets.symmetric(
                                    horizontal: compact ? 4 : 6,
                                    vertical: 2,
                                  )
                                : EdgeInsets.zero,
                            child: (clipInfo && !useInfoCardDeco)
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: stackBody,
                                  )
                                : stackBody,
                          );
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _TopPillGraphicPainter extends CustomPainter {
  const _TopPillGraphicPainter({
    required this.isFreeze,
    required this.isUrgentAlert,
    required this.accent,
  });

  final bool isFreeze;
  final bool isUrgentAlert;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Top specular glass highlight + Purely Yogurt gloss lid rim curve
    final glossPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.42)
      ..quadraticBezierTo(w * 0.52, h * 0.28, 0, h * 0.48)
      ..close();
    canvas.drawPath(
      glossPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: isFreeze ? 0.38 : 0.24),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.5)),
    );
    final flavorLidRim = Path()
      ..moveTo(w * 0.06, h * 0.08)
      ..quadraticBezierTo(w * 0.5, h * 0.16, w * 0.94, h * 0.08);
    canvas.drawPath(
      flavorLidRim,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );

    if (isFreeze) {
      // Subtle cool frost linear wash instead of jagged cartoon ridges
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.22),
              (isUrgentAlert ? const Color(0xFFEF4444) : accent).withValues(
                alpha: 0.10,
              ),
            ],
          ).createShader(Rect.fromLTWH(0, 0, w, h)),
      );
    } else {
      // Clean executive pearl tint (removed distracting wave vectors)
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.18),
              (isUrgentAlert
                      ? const Color(0xFFFCA5A5)
                      : const Color(0xFF34D399))
                  .withValues(alpha: 0.12),
            ],
          ).createShader(Rect.fromLTWH(0, 0, w, h)),
      );
      canvas.drawCircle(
        Offset(w * 0.86, h * 0.45),
        h * 0.44,
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  (isUrgentAlert
                          ? const Color(0xFFFFB4B4)
                          : const Color(0xFF6EE7B7))
                      .withValues(alpha: 0.22),
                  Colors.transparent,
                ],
              ).createShader(
                Rect.fromCircle(
                  center: Offset(w * 0.86, h * 0.45),
                  radius: h * 0.44,
                ),
              ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TopPillGraphicPainter oldDelegate) =>
      oldDelegate.isFreeze != isFreeze ||
      oldDelegate.isUrgentAlert != isUrgentAlert ||
      oldDelegate.accent != accent;
}

class _DynamicPill extends StatelessWidget {
  const _DynamicPill({
    required this.label,
    required this.gradient,
    required this.textColor,
    this.studioId,
    this.crownColor,
    this.isCrown = false,
    this.leadingIcon,
    this.trailingIcon,
    this.compact = false,
    super.key,
  });

  final String? studioId;
  final String label;
  final List<Color> gradient;
  final Color textColor;
  final Color? crownColor;
  final bool isCrown;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final dbg = LayoutDebugController.instance;
    final ov = studioId == null
        ? const ElementOverride()
        : dbg.overrideFor(studioId!);
    final resolvedText = studioId == null
        ? label
        : dbg.effectiveText(studioId!, label);
    final customIcon = ov.resolvedIcon;
    final resolvedTxtColor = ov.textColorValue != null
        ? Color(ov.textColorValue!)
        : textColor;
    final resolvedColors = ov.bgColorValue != null
        ? [
            Color.lerp(Color(ov.bgColorValue!), const Color(0xFF1C1C1C), 0.22)!,
            Color(ov.bgColorValue!),
          ]
        : gradient;

    return Container(
      height: compact ? 18 : 21,
      padding: EdgeInsets.symmetric(horizontal: compact ? 5 : 7),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: resolvedColors,
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(ov.borderRadius ?? 14),
        border: Border.all(
          color: ov.borderColorValue != null
              ? Color(ov.borderColorValue!)
              : MemberTheme.glassEdge,
          width: ov.borderWidth ?? 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: resolvedColors.last.withOpacity(0.32),
            blurRadius: 4,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (customIcon != null) ...[
                Icon(
                  customIcon,
                  color: resolvedTxtColor,
                  size: compact ? 12 : 13.5,
                ),
                const SizedBox(width: 3),
              ] else if (leadingIcon != null) ...[
                Icon(
                  leadingIcon,
                  color: resolvedTxtColor,
                  size: compact ? 11.5 : 13.0,
                ),
                const SizedBox(width: 3),
              ] else if (isCrown) ...[
                CustomPaint(
                  size: Size(compact ? 11.5 : 13.5, compact ? 9 : 11),
                  painter: _VectorCrownPainter(
                    color: crownColor ?? resolvedTxtColor,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Text(
                resolvedText,
                maxLines: 1,
                style: TextStyle(
                  color: resolvedTxtColor,
                  fontSize: ((compact ? 10.2 : 11.6) + ov.fontSizeDelta).clamp(
                    6.0,
                    22.0,
                  ),
                  height: 1,
                  fontWeight: ov.resolvedFontWeight ?? FontWeight.w800,
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 2),
                Icon(
                  trailingIcon,
                  color: resolvedTxtColor,
                  size: compact ? 13 : 15,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Hanging metallic pass keychain tag on the right side of MemberIdentityCard.
/// Dynamically matches the active plan palette (Silver/Gold/Spark/Diamond)
/// and displays editable label + crisp vector barcode.
class HangingPassTag extends StatelessWidget {
  const HangingPassTag({
    required this.title,
    required this.palette,
    required this.onTap,
    this.compact = false,
    this.maxHeight,
    super.key,
  });

  final String title;
  final MemberPlanPalette palette;
  final VoidCallback onTap;
  final bool compact;
  final double? maxHeight;

  @override
  Widget build(BuildContext context) {
    final tagH = (maxHeight ?? (compact ? 58.0 : 76.0)).clamp(52.0, 80.0);
    final useEmeraldShell =
        palette.planName == 'Spark' || title.toUpperCase().contains('SPARK');
    final tagW = (tagH * (useEmeraldShell ? 0.78 : 0.80)).clamp(40.0, 62.0);
    final ringGrad = palette.planBadgeGradient;
    final inkColor = palette.planBadgeText;

    return Semantics(
      button: true,
      label: 'Open ${title.replaceAll('\n', ' ')} barcode preview',
      child: SpringTapCard(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: GestureDetector(
          key: const ValueKey('hanging-pass-tag'),
          onTap: onTap,
          child: useEmeraldShell
              ? SizedBox(
                  width: tagW,
                  height: tagH,
                  child: LayoutBuilder(
                    builder: (context, tagBox) {
                      final tw = tagBox.maxWidth;
                      final th = tagBox.maxHeight;
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          LayoutDebugController.instance.buildResolvedImage(
                            'Spark',
                            'assets/material_pack/inbox/PulseVault/spark_emerald_pass_tag_shell.png',
                            fit: BoxFit.contain,
                          ),
                          Positioned(
                            top: th * 0.43,
                            bottom: th * 0.25,
                            left: tw * 0.14,
                            right: tw * 0.14,
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  LayoutDebugController.instance.effectiveText(
                                    'Spark',
                                    title,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: const TextStyle(
                                    color: Color(0xFFFFFDF0),
                                    fontSize: 9.8,
                                    height: 0.96,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.15,
                                    shadows: [
                                      Shadow(
                                        color: Color(0x88022E14),
                                        blurRadius: 2,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                )
              : Transform.rotate(
                  angle: -0.075,
                  child: SizedBox(
                    width: tagW,
                    height: tagH + 6,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.bottomCenter,
                      children: [
                        Container(
                          width: tagW,
                          height: tagH,
                          padding: const EdgeInsets.fromLTRB(3.5, 9, 3.5, 4),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: ringGrad,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.white,
                              width: 1.15,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x480E1E2E),
                                blurRadius: 6,
                                offset: Offset(1, 2.5),
                              ),
                            ],
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                              width: (tagW - 9).clamp(24.0, 44.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  // Eyelet hole
                                  Container(
                                    width: 6.5,
                                    height: 6.5,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF101811),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: inkColor.withOpacity(0.45),
                                        width: 0.9,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  CustomPaint(
                                    size: Size(
                                      compact ? 11 : 13,
                                      compact ? 8 : 9.5,
                                    ),
                                    painter: _VectorCrownPainter(
                                      color: inkColor,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      title,
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      style: TextStyle(
                                        color: inkColor,
                                        fontSize: compact ? 7.8 : 8.8,
                                        height: 0.96,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  SizedBox(
                                    width: double.infinity,
                                    height: compact ? 10 : 12,
                                    child: CustomPaint(
                                      painter: _VectorBarcodePainter(
                                        color: inkColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Top metallic split-ring passing through eyelet
                        Positioned(
                          top: 0,
                          child: CustomPaint(
                            size: const Size(14, 18),
                            painter: _SplitRingPainter(
                              highlight: Colors.white,
                              shadow: ringGrad.last,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _SplitRingPainter extends CustomPainter {
  const _SplitRingPainter({required this.highlight, required this.shadow});
  final Color highlight;
  final Color shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(2, 1, size.width - 4, size.height - 2);
    final pShadow = Paint()
      ..color = shadow
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;
    final pLight = Paint()
      ..color = highlight
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawOval(rect, pShadow);
    canvas.drawOval(rect.deflate(0.4), pLight);
  }

  @override
  bool shouldRepaint(covariant _SplitRingPainter old) =>
      old.highlight != highlight || old.shadow != shadow;
}

class _VectorBarcodePainter extends CustomPainter {
  const _VectorBarcodePainter({required this.color});
  final Color color;

  static const _widths = [
    1.5,
    0.8,
    2.0,
    0.8,
    1.2,
    1.8,
    0.8,
    1.5,
    0.8,
    2.1,
    0.9,
    1.4,
    0.8,
    1.8,
    1.0,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final totalUnits =
        _widths.fold<double>(0, (a, b) => a + b) + (_widths.length - 1) * 0.95;
    final unit = size.width / totalUnits;
    var x = 0.0;
    for (final w in _widths) {
      final bw = w * unit;
      canvas.drawRect(Rect.fromLTWH(x, 0, bw, size.height), paint);
      x += bw + 0.95 * unit;
    }
  }

  @override
  bool shouldRepaint(covariant _VectorBarcodePainter old) => old.color != color;
}

class _VectorCrownPainter extends CustomPainter {
  const _VectorCrownPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..color = color;
    final path = Path()
      ..moveTo(w * 0.10, h * 0.86)
      ..lineTo(0, h * 0.24)
      ..lineTo(w * 0.28, h * 0.52)
      ..lineTo(w * 0.50, h * 0.08)
      ..lineTo(w * 0.72, h * 0.52)
      ..lineTo(w, h * 0.24)
      ..lineTo(w * 0.90, h * 0.86)
      ..close();
    canvas.drawPath(path, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.87, w * 0.84, h * 0.13),
        const Radius.circular(1.5),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _VectorCrownPainter old) => old.color != color;
}

/// Static crimson-ruby Payment Due + emerald Whey Protein banner with bold
/// high-contrast typography and enlarged overflowing 3D product art.
class PaymentShakerPromoBanner extends StatelessWidget {
  const PaymentShakerPromoBanner({
    required this.member,
    required this.onTapPayment,
    required this.onTapPromo,
    this.compact = false,
    super.key,
  });

  final MemberSample member;
  final VoidCallback onTapPayment;
  final VoidCallback onTapPromo;
  final bool compact;

  static const _staticOffer = (
    lead: 'amazon',
    highlight: 'BIG BILLION DAYS',
    sub: 'Demo',
    cta: 'Shop Now',
    asset:
        'assets/material_pack/inbox/PulseVault/shopping_cart_parcels_3d_cutout.png',
  );

  @override
  Widget build(BuildContext context) {
    final dbg = LayoutDebugController.instance;
    const activeOffer = _staticOffer;
    final dueValue = double.tryParse(
      member.paymentDue.replaceAll(RegExp(r'[^0-9.]'), ''),
    );
    final paymentIsDue = dueValue == null || dueValue > 0;
    final amountText = paymentIsDue ? '${member.paymentDue} Due' : 'Paid';
    final statusLabel = paymentIsDue
        ? member.paymentDueLabel
        : 'Payment Status';
    for (final slot in const [
      'Pay+Promo:Label',
      'Pay+Promo:Val',
      'Pay+Promo:Sub',
      'Pay+Promo:OfferLead',
      'Pay+Promo:OfferVal',
      'Pay+Promo:OfferSub',
    ]) {
      dbg.registerElement(slot);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final h = constraints.maxHeight;
        final baseRadius = compact ? 14.0 : 17.0;
        final radius = BorderRadius.circular(
          (baseRadius + dbg.radiusDelta).clamp(4.0, 30.0),
        );
        final borderW = (1.4 + dbg.borderWidthDelta).clamp(0.4, 5.0);
        // Owner b98: red gloss banner (device asset A09) default
        // background; studio BG override is jeet-ta hai jab set ho.
        // Owner b101: banner ka apna ratio 4.8:1 hai aur card bhi wide
        // hai — `BoxFit.fill` use karne se horizontally/vertically
        // stretch ho raha tha. Ab cover (crop, kabhi distort nahi),
        // aur studio ka BG/Front image pehle jeetta hai.
        final activeTheme = dbg.effectiveDesignTheme;
        final isFrostedGlass = activeTheme.isGlassSurface;
        final frostBannerAlpha = (0.22 + dbg.panelOpacity * 0.68).clamp(
          0.18,
          0.90,
        );
        final payOv = dbg.overrideFor('Pay+Promo');
        final hasPayThemeColor =
            payOv.bgColorValue != null || payOv.bgGradientValue != null;
        final studioBannerBg = dbg.effectiveBgImage('Pay+Promo');
        final studioBannerFront = dbg.effectiveImage('Pay+Promo', null);
        final hasStudioPayImg =
            studioBannerBg != null || studioBannerFront != null;
        final useBannerBg = hasStudioPayImg;
        final bannerBgSrc =
            studioBannerBg ??
            studioBannerFront ??
            'assets/material_pack/inbox/PulseVault/ownerpack/red_gloss_tub_banner.png';
        final tintOv = dbg.overrideFor('Pay+Promo:Tint');
        final showTint =
            tintOv.bgColorValue != null || tintOv.bgGradientValue != null;
        final useThemePayGradient =
            !dbg.uiAuraPearlMode &&
            activeTheme.name != 'Purely Yogurt' &&
            activeTheme.name != 'Aura Pearl Glass' &&
            activeTheme.name != 'HappiLoop Squad' &&
            activeTheme.styleKind != PosterStyleKind.emeraldPearl;
        final useWhitePayText =
            (!hasPayThemeColor && !useThemePayGradient) ||
            hasStudioPayImg ||
            Color(
                  payOv.bgColorValue ?? activeTheme.accentPrimary,
                ).computeLuminance() <=
                0.55;
        final promoOv = dbg.overrideFor('PromoGfx');
        final promoWantsOverflow =
            (promoOv.clipContent == false) ||
            promoOv.zLayer > 0 ||
            promoOv.extraImages.any((l) => l.aboveContent || !l.clipInside);
        final payClip = promoOv.clipContent == true
            ? true
            : (payOv.clipContent ?? !promoWantsOverflow);
        final hasDirectionalClip =
            promoOv.hasPerEdgeClip || payOv.hasPerEdgeClip;
        // Default PromoGfx overflow keeps bottom flush while allowing top/side pop.
        final edgeClipTop = promoOv.clipTop ?? payOv.clipTop ?? payClip;
        final edgeClipRight = promoOv.clipRight ?? payOv.clipRight ?? payClip;
        final edgeClipBottom =
            promoOv.clipBottom ??
            payOv.clipBottom ??
            (promoWantsOverflow ? true : payClip);
        final edgeClipLeft = promoOv.clipLeft ?? payOv.clipLeft ?? payClip;
        final usePerEdgeWrapper =
            hasDirectionalClip || (!payClip && edgeClipBottom);
        final payStack = Stack(
          clipBehavior: (usePerEdgeWrapper || !payClip)
              ? Clip.none
              : Clip.antiAlias,
          children: [
            DebugBoundsTag(
              label: 'Pay+Promo',
              radius: baseRadius,
              borderWidth: 1.4,
              fontSize: compact ? 14.0 : 16.0,
              color: const Color(0xFFE11D48),
              child: Container(
                key: const ValueKey('payment-creatine-row'),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: hasPayThemeColor
                      ? LinearGradient(
                          colors: [
                            Color(
                              payOv.bgColorValue ?? activeTheme.accentPrimary,
                            ),
                            Color(
                              payOv.bgGradientValue ??
                                  payOv.bgColorValue ??
                                  activeTheme.accentBadge,
                            ),
                          ],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        )
                      : isFrostedGlass
                      ? null
                      : useThemePayGradient
                      ? LinearGradient(
                          colors: [
                            Color(activeTheme.accentPrimary),
                            Color(activeTheme.accentSecondary),
                          ],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        )
                      : (activeTheme.styleKind == PosterStyleKind.neumorphIce)
                      ? const LinearGradient(
                          colors: [
                            Color(0xFF0F62FE),
                            Color(0xFF1D4ED8),
                            Color(0xFF3B28CC),
                          ],
                          stops: [0.0, 0.55, 1.0],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        )
                      : (activeTheme.styleKind ==
                            PosterStyleKind.cosmicNeonGlass)
                      ? const LinearGradient(
                          colors: [
                            Color(0xFF0F172A),
                            Color(0xFF1D4ED8),
                            Color(0xFF4C1D95),
                          ],
                          stops: [0.0, 0.55, 1.0],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        )
                      : (activeTheme.styleKind ==
                            PosterStyleKind.pearlAuroraWave)
                      ? const LinearGradient(
                          colors: [
                            Color(0xFFC026D3),
                            Color(0xFF6D28D9),
                            Color(0xFF2563EB),
                          ],
                          stops: [0.0, 0.52, 1.0],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        )
                      : (activeTheme.styleKind ==
                            PosterStyleKind.neonLeatherRibbon)
                      ? const LinearGradient(
                          colors: [
                            Color(0xFF1442A6),
                            Color(0xFF0A78EC),
                            Color(0xFF10378A),
                          ],
                          stops: [0.0, 0.52, 1.0],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        )
                      : dbg.uiAuraPearlMode
                      ? const LinearGradient(
                          colors: [
                            Color(0xFFE61938),
                            Color(0xFFDE292B),
                            Color(0xFFEA580C),
                          ],
                          stops: [0.0, 0.55, 1.0],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        )
                      : const LinearGradient(
                          colors: [
                            Color(0xFFF0445B),
                            Color(0xFFD91E3C),
                            Color(0xFFA8102B),
                          ],
                          stops: [0.0, 0.52, 1.0],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                  borderRadius: radius,
                  border: Border.all(
                    color: payOv.borderColorValue != null
                        ? Color(payOv.borderColorValue!)
                        : activeTheme.styleKind ==
                              PosterStyleKind.neonLeatherRibbon
                        ? const Color(0xFF7DD3FC).withValues(alpha: 0.65)
                        : const Color(0xFFFFB4C0).withValues(alpha: 0.72),
                    width: borderW,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color:
                          activeTheme.styleKind ==
                              PosterStyleKind.neonLeatherRibbon
                          ? const Color(0x440EA5E9)
                          : const Color(0x389B112B),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    if (isFrostedGlass)
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: radius,
                          child: BackdropFilter(
                            filter: ui.ImageFilter.blur(
                              sigmaX: (5.0 + dbg.panelOpacity * 15.0).clamp(
                                5.0,
                                20.0,
                              ),
                              sigmaY: (5.0 + dbg.panelOpacity * 15.0).clamp(
                                5.0,
                                20.0,
                              ),
                            ),
                            child: hasPayThemeColor
                                ? const SizedBox.expand()
                                : DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Color(
                                            activeTheme.accentPrimary,
                                          ).withValues(alpha: frostBannerAlpha),
                                          Color(
                                            activeTheme.accentSecondary,
                                          ).withValues(
                                            alpha: (frostBannerAlpha * 0.85)
                                                .clamp(0.16, 0.88),
                                          ),
                                        ],
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                      ),
                                      borderRadius: radius,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    if (hasStudioPayImg)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: dbg.buildResolvedImage(
                            'Pay+Promo',
                            bannerBgSrc,
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                          ),
                        ),
                      ),
                    if (showTint)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DebugBoundsTag(
                            label: 'Pay+Promo:Tint',
                            radius: baseRadius,
                            color: const Color(0xFF8B5CF6),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(
                                      tintOv.bgColorValue ??
                                          activeTheme.accentPrimary,
                                    ).withValues(alpha: 0.42),
                                    Color(
                                      tintOv.bgGradientValue ??
                                          tintOv.bgColorValue ??
                                          activeTheme.accentBadge,
                                    ).withValues(alpha: 0.28),
                                  ],
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    Row(
                      children: [
                        // Left Payment Due crimson action zone
                        Expanded(
                          flex: 44,
                          child: SpringTapCard(
                            onTap: onTapPayment,
                            borderRadius: BorderRadius.horizontal(
                              left: Radius.circular(compact ? 14 : 17),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                key: const ValueKey('payment-due-action'),
                                onTap: onTapPayment,
                                child: Container(
                                  height: h,
                                  // Owner b91+b90: due = sage-green
                                  // neumorphic money surface, paid = pearl.
                                  // Owner b98: banner image background ke
                                  // upar texts — side gradient transparent.
                                  decoration: const BoxDecoration(
                                    color: Colors.transparent,
                                  ),
                                  padding: EdgeInsets.fromLTRB(
                                    compact ? 6 : 8,
                                    compact ? 3 : 4,
                                    compact ? 4 : 6,
                                    compact ? 3 : 4,
                                  ),
                                  child: Row(
                                    children: [
                                      DebugBoundsTag(
                                        label: 'Pay+Promo:Wallet',
                                        radius: 10,
                                        color: const Color(0xFFF43F5E),
                                        child: Container(
                                          width: compact ? 30 : 36,
                                          height: compact ? 30 : 36,
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            boxShadow: const [
                                              BoxShadow(
                                                color: Color(0x28000000),
                                                blurRadius: 4,
                                                offset: Offset(0, 1.5),
                                              ),
                                            ],
                                          ),
                                          child: Icon(
                                            dbg
                                                    .overrideFor(
                                                      'Pay+Promo:Wallet',
                                                    )
                                                    .resolvedIcon ??
                                                Icons
                                                    .account_balance_wallet_rounded,
                                            color: paymentIsDue
                                                ? const Color(0xFFD6336C)
                                                : MemberTheme.emerald,
                                            size: compact ? 18 : 22,
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: compact ? 5 : 7),
                                      Expanded(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  DebugBoundsTag(
                                                    label: 'Pay+Promo:Label',
                                                    child: Text(
                                                      dbg.effectiveText(
                                                        'Pay+Promo:Label',
                                                        statusLabel,
                                                      ),
                                                      maxLines: 1,
                                                      style: TextStyle(
                                                        color:
                                                            dbg
                                                                    .overrideFor(
                                                                      'Pay+Promo:Label',
                                                                    )
                                                                    .textColorValue !=
                                                                null
                                                            ? Color(
                                                                dbg
                                                                    .overrideFor(
                                                                      'Pay+Promo:Label',
                                                                    )
                                                                    .textColorValue!,
                                                              )
                                                            : useWhitePayText
                                                            ? const Color(
                                                                0xFFFEF08A,
                                                              )
                                                            : paymentIsDue
                                                            ? const Color(
                                                                0xFFD6336C,
                                                              )
                                                            : const Color(
                                                                0xFF12A150,
                                                              ),
                                                        fontFamily:
                                                            dbg
                                                                .overrideFor(
                                                                  'Pay+Promo:Label',
                                                                )
                                                                .fontFamily ??
                                                            dbg
                                                                .overrideFor(
                                                                  'Pay+Promo',
                                                                )
                                                                .fontFamily ??
                                                            'PlusJakartaSans',
                                                        letterSpacing:
                                                            0.2 +
                                                            dbg
                                                                .overrideFor(
                                                                  'Pay+Promo:Label',
                                                                )
                                                                .letterSpacingDelta,
                                                        fontSize:
                                                            ((compact
                                                                        ? 9.6
                                                                        : 10.8) +
                                                                    dbg
                                                                        .overrideFor(
                                                                          'Pay+Promo:Label',
                                                                        )
                                                                        .fontSizeDelta)
                                                                .clamp(
                                                                  6.0,
                                                                  72.0,
                                                                ),
                                                        height: 1,
                                                        fontWeight:
                                                            dbg
                                                                .overrideFor(
                                                                  'Pay+Promo:Label',
                                                                )
                                                                .resolvedFontWeight ??
                                                            FontWeight.w900,
                                                      ),
                                                    ),
                                                  ),
                                                  if (paymentIsDue) ...[
                                                    const SizedBox(width: 3),
                                                    Icon(
                                                      Icons.warning_rounded,
                                                      color: const Color(
                                                        0xFFFFD83B,
                                                      ),
                                                      size: compact ? 9.5 : 11,
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              const SizedBox(height: 1.5),
                                              DebugBoundsTag(
                                                label: 'Pay+Promo:Val',
                                                child: Text(
                                                  dbg.effectiveText(
                                                    'Pay+Promo:Val',
                                                    amountText,
                                                  ),
                                                  maxLines: 1,
                                                  style: TextStyle(
                                                    color:
                                                        dbg
                                                                .overrideFor(
                                                                  'Pay+Promo:Val',
                                                                )
                                                                .textColorValue !=
                                                            null
                                                        ? Color(
                                                            dbg
                                                                .overrideFor(
                                                                  'Pay+Promo:Val',
                                                                )
                                                                .textColorValue!,
                                                          )
                                                        : useWhitePayText
                                                        ? Colors.white
                                                        : MemberTheme.ink,
                                                    fontSize:
                                                        ((compact
                                                                    ? 20.0
                                                                    : 24.0) +
                                                                dbg
                                                                    .overrideFor(
                                                                      'Pay+Promo:Val',
                                                                    )
                                                                    .fontSizeDelta)
                                                            .clamp(8.0, 72.0),
                                                    height: 0.98,
                                                    fontWeight:
                                                        dbg
                                                            .overrideFor(
                                                              'Pay+Promo:Val',
                                                            )
                                                            .resolvedFontWeight ??
                                                        FontWeight.w900,
                                                    fontFamily:
                                                        dbg
                                                            .overrideFor(
                                                              'Pay+Promo:Val',
                                                            )
                                                            .fontFamily ??
                                                        dbg
                                                            .overrideFor(
                                                              'Pay+Promo',
                                                            )
                                                            .fontFamily ??
                                                        'PlusJakartaSans',
                                                    letterSpacing:
                                                        -0.3 +
                                                        dbg
                                                            .overrideFor(
                                                              'Pay+Promo:Val',
                                                            )
                                                            .letterSpacingDelta,
                                                    shadows: useWhitePayText
                                                        ? const [
                                                            Shadow(
                                                              color: Color(
                                                                0x66000000,
                                                              ),
                                                              blurRadius: 4,
                                                              offset: Offset(
                                                                0,
                                                                1.5,
                                                              ),
                                                            ),
                                                          ]
                                                        : null,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 2.0),
                                              Container(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal:
                                                      dbg.uiAuraPearlMode
                                                      ? 0
                                                      : (compact ? 5 : 6),
                                                  vertical: dbg.uiAuraPearlMode
                                                      ? 0.5
                                                      : 1.5,
                                                ),
                                                decoration: dbg.uiAuraPearlMode
                                                    ? null
                                                    : BoxDecoration(
                                                        color: useWhitePayText
                                                            ? const Color(
                                                                0x4D000000,
                                                              )
                                                            : const Color(
                                                                0x14000000,
                                                              ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              6,
                                                            ),
                                                        border: Border.all(
                                                          color: useWhitePayText
                                                              ? const Color(
                                                                  0x88FFE45E,
                                                                )
                                                              : Colors.black12,
                                                          width: 0.7,
                                                        ),
                                                      ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons
                                                          .calendar_today_rounded,
                                                      color: useWhitePayText
                                                          ? (dbg.uiAuraPearlMode
                                                                ? Colors.white
                                                                      .withValues(
                                                                        alpha:
                                                                            0.92,
                                                                      )
                                                                : const Color(
                                                                    0xFFFFE45E,
                                                                  ))
                                                          : MemberTheme.muted,
                                                      size: compact ? 8.5 : 9.5,
                                                    ),
                                                    const SizedBox(width: 3),
                                                    DebugBoundsTag(
                                                      label: 'Pay+Promo:Sub',
                                                      child: Text(
                                                        dbg.effectiveText(
                                                          'Pay+Promo:Sub',
                                                          dbg.uiAuraPearlMode
                                                              ? member
                                                                    .paymentDueDate
                                                              : '${member.daysRemaining} Days Left',
                                                        ),
                                                        style: TextStyle(
                                                          color:
                                                              dbg
                                                                      .overrideFor(
                                                                        'Pay+Promo:Sub',
                                                                      )
                                                                      .textColorValue !=
                                                                  null
                                                              ? Color(
                                                                  dbg
                                                                      .overrideFor(
                                                                        'Pay+Promo:Sub',
                                                                      )
                                                                      .textColorValue!,
                                                                )
                                                              : (useWhitePayText
                                                                    ? Colors
                                                                          .white
                                                                    : MemberTheme
                                                                          .ink),
                                                          fontSize:
                                                              ((compact
                                                                          ? 8.4
                                                                          : 9.4) +
                                                                      dbg
                                                                          .overrideFor(
                                                                            'Pay+Promo:Sub',
                                                                          )
                                                                          .fontSizeDelta)
                                                                  .clamp(
                                                                    6.0,
                                                                    26.0,
                                                                  ),
                                                          height: 1.0,
                                                          fontFamily:
                                                              dbg
                                                                  .overrideFor(
                                                                    'Pay+Promo:Sub',
                                                                  )
                                                                  .fontFamily ??
                                                              'PlusJakartaSans',
                                                          fontWeight:
                                                              dbg
                                                                  .overrideFor(
                                                                    'Pay+Promo:Sub',
                                                                  )
                                                                  .resolvedFontWeight ??
                                                              FontWeight.w900,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (!dbg.uiAuraPearlMode) ...[
                                        const SizedBox(width: 3),
                                        Container(
                                          width: compact ? 17 : 20,
                                          height: compact ? 17 : 20,
                                          decoration: const BoxDecoration(
                                            color: Colors.white,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            Icons.chevron_right_rounded,
                                            color: const Color(0xFFD6336C),
                                            size: compact ? 13 : 16,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Container(
                          width: 1,
                          height: h,
                          color: const Color(0xFFC6FF32).withOpacity(0.28),
                        ),
                        // Right Digital Payment UPI Cashback emerald offer zone
                        Expanded(
                          flex: 56,
                          child: Semantics(
                            label:
                                'Sponsored Demo Offer: ${activeOffer.lead} ${activeOffer.highlight} ${activeOffer.cta}',
                            child: SpringTapCard(
                              onTap: onTapPromo,
                              borderRadius: BorderRadius.horizontal(
                                right: Radius.circular(compact ? 14 : 17),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  key: const ValueKey('payment-shaker-offer'),
                                  onTap: onTapPromo,
                                  child: Container(
                                    height: h,
                                    decoration: const BoxDecoration(
                                      color: Colors.transparent,
                                    ),
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        const Positioned.fill(
                                          child: IgnorePointer(
                                            child: CustomPaint(
                                              painter: PurelySplashCurvePainter(
                                                splashColor: Color(0x28FFF3A4),
                                                shadowColor: Color(0x36022B12),
                                              ),
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          right: compact ? 50 : 60,
                                          top: compact ? 4 : 6,
                                          width: compact ? 18 : 22,
                                          height: compact ? 12 : 14,
                                          child: const IgnorePointer(
                                            child: CustomPaint(
                                              painter:
                                                  CurvedPointerArrowPainter(
                                                    color: Color(0x66FDE047),
                                                  ),
                                            ),
                                          ),
                                        ),
                                        Padding(
                                          padding: EdgeInsets.fromLTRB(
                                            compact ? 5 : 7,
                                            compact ? 2.5 : 3.5,
                                            compact ? 3 : 4,
                                            compact ? 2 : 3,
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                flex: 60,
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  alignment: Alignment.center,
                                                  child: Column(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .center,
                                                    children: [
                                                      DebugBoundsTag(
                                                        label:
                                                            'Pay+Promo:OfferLead',
                                                        child: Column(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            Text(
                                                              dbg.effectiveText(
                                                                'Pay+Promo:OfferLead',
                                                                activeOffer
                                                                    .lead,
                                                              ),
                                                              textAlign:
                                                                  TextAlign
                                                                      .center,
                                                              style: TextStyle(
                                                                color:
                                                                    dbg
                                                                            .overrideFor(
                                                                              'Pay+Promo:OfferLead',
                                                                            )
                                                                            .textColorValue !=
                                                                        null
                                                                    ? Color(
                                                                        dbg
                                                                            .overrideFor(
                                                                              'Pay+Promo:OfferLead',
                                                                            )
                                                                            .textColorValue!,
                                                                      )
                                                                    : Colors
                                                                          .white,
                                                                shadows: const [
                                                                  Shadow(
                                                                    color: Color(
                                                                      0x77000000,
                                                                    ),
                                                                    blurRadius:
                                                                        2,
                                                                  ),
                                                                ],
                                                                fontSize:
                                                                    ((compact
                                                                                ? 14.0
                                                                                : 16.5) +
                                                                            dbg
                                                                                .overrideFor(
                                                                                  'Pay+Promo:OfferLead',
                                                                                )
                                                                                .fontSizeDelta)
                                                                        .clamp(
                                                                          6.0,
                                                                          28.0,
                                                                        ),
                                                                height: 0.92,
                                                                letterSpacing:
                                                                    -0.4,
                                                                fontWeight:
                                                                    dbg
                                                                        .overrideFor(
                                                                          'Pay+Promo:OfferLead',
                                                                        )
                                                                        .resolvedFontWeight ??
                                                                    FontWeight
                                                                        .w900,
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                              height: 0.5,
                                                            ),
                                                            SizedBox(
                                                              width: compact
                                                                  ? 36
                                                                  : 44,
                                                              height: compact
                                                                  ? 5
                                                                  : 6,
                                                              child: const CustomPaint(
                                                                painter:
                                                                    _AmazonSmilePainter(),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      const SizedBox(
                                                        height: 1.5,
                                                      ),
                                                      Transform.rotate(
                                                        angle: -0.025,
                                                        child: Container(
                                                          padding:
                                                              EdgeInsets.symmetric(
                                                                horizontal:
                                                                    compact
                                                                    ? 5.5
                                                                    : 7.0,
                                                                vertical:
                                                                    compact
                                                                    ? 1.5
                                                                    : 2.0,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            gradient: const LinearGradient(
                                                              colors: [
                                                                Color(
                                                                  0xFFFFEA47,
                                                                ),
                                                                Color(
                                                                  0xFFFFC814,
                                                                ),
                                                              ],
                                                              begin: Alignment
                                                                  .topCenter,
                                                              end: Alignment
                                                                  .bottomCenter,
                                                            ),
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  5,
                                                                ),
                                                            boxShadow: const [
                                                              BoxShadow(
                                                                color: Color(
                                                                  0x33000000,
                                                                ),
                                                                blurRadius: 2.5,
                                                                offset: Offset(
                                                                  0,
                                                                  1,
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                          child: DebugBoundsTag(
                                                            label:
                                                                'Pay+Promo:OfferVal',
                                                            child: Text(
                                                              dbg.effectiveText(
                                                                'Pay+Promo:OfferVal',
                                                                activeOffer
                                                                    .highlight,
                                                              ),
                                                              maxLines: 1,
                                                              textAlign:
                                                                  TextAlign
                                                                      .center,
                                                              style: TextStyle(
                                                                color:
                                                                    dbg
                                                                            .overrideFor(
                                                                              'Pay+Promo:OfferVal',
                                                                            )
                                                                            .textColorValue !=
                                                                        null
                                                                    ? Color(
                                                                        dbg
                                                                            .overrideFor(
                                                                              'Pay+Promo:OfferVal',
                                                                            )
                                                                            .textColorValue!,
                                                                      )
                                                                    : const Color(
                                                                        0xFF10151C,
                                                                      ),
                                                                fontSize:
                                                                    ((compact
                                                                                ? 9.2
                                                                                : 10.6) +
                                                                            dbg
                                                                                .overrideFor(
                                                                                  'Pay+Promo:OfferVal',
                                                                                )
                                                                                .fontSizeDelta)
                                                                        .clamp(
                                                                          6.0,
                                                                          72.0,
                                                                        ),
                                                                height: 1.0,
                                                                letterSpacing:
                                                                    -0.2,
                                                                fontWeight:
                                                                    dbg
                                                                        .overrideFor(
                                                                          'Pay+Promo:OfferVal',
                                                                        )
                                                                        .resolvedFontWeight ??
                                                                    FontWeight
                                                                        .w900,
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                      if ((dbg
                                                                  .overrideFor(
                                                                    'Pay+Promo:OfferSub',
                                                                  )
                                                                  .textOverride ??
                                                              '')
                                                          .isNotEmpty) ...[
                                                        const SizedBox(
                                                          height: 1.0,
                                                        ),
                                                        DebugBoundsTag(
                                                          label:
                                                              'Pay+Promo:OfferSub',
                                                          child: Text(
                                                            dbg.effectiveText(
                                                              'Pay+Promo:OfferSub',
                                                              activeOffer.sub,
                                                            ),
                                                            style: TextStyle(
                                                              color: Colors
                                                                  .white
                                                                  .withValues(
                                                                    alpha: 0.92,
                                                                  ),
                                                              fontSize: compact
                                                                  ? 7.8
                                                                  : 8.8,
                                                              height: 1.0,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                      const SizedBox(
                                                        height: 2.5,
                                                      ),
                                                      Container(
                                                        padding:
                                                            EdgeInsets.symmetric(
                                                              horizontal:
                                                                  compact
                                                                  ? 6.5
                                                                  : 8.0,
                                                              vertical: compact
                                                                  ? 1.5
                                                                  : 2.0,
                                                            ),
                                                        decoration: BoxDecoration(
                                                          gradient:
                                                              const LinearGradient(
                                                                colors: [
                                                                  Color(
                                                                    0xFF1E1B4B,
                                                                  ),
                                                                  Color(
                                                                    0xFF0F172A,
                                                                  ),
                                                                ],
                                                                begin: Alignment
                                                                    .topCenter,
                                                                end: Alignment
                                                                    .bottomCenter,
                                                              ),
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                999,
                                                              ),
                                                          border: Border.all(
                                                            color: Colors.white
                                                                .withValues(
                                                                  alpha: 0.45,
                                                                ),
                                                            width: 0.8,
                                                          ),
                                                          boxShadow: const [
                                                            BoxShadow(
                                                              color: Color(
                                                                0x480F172A,
                                                              ),
                                                              blurRadius: 4,
                                                              offset: Offset(
                                                                0,
                                                                1.5,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                        child: Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            DebugBoundsTag(
                                                              label:
                                                                  'Pay+Promo:CTA',
                                                              child: Text(
                                                                dbg.effectiveText(
                                                                  'Pay+Promo:CTA',
                                                                  activeOffer
                                                                      .cta,
                                                                ),
                                                                maxLines: 1,
                                                                style: TextStyle(
                                                                  color:
                                                                      dbg
                                                                              .overrideFor(
                                                                                'Pay+Promo:CTA',
                                                                              )
                                                                              .textColorValue !=
                                                                          null
                                                                      ? Color(
                                                                          dbg
                                                                              .overrideFor(
                                                                                'Pay+Promo:CTA',
                                                                              )
                                                                              .textColorValue!,
                                                                        )
                                                                      : Colors
                                                                            .white,
                                                                  fontSize:
                                                                      ((compact
                                                                                  ? 8.4
                                                                                  : 9.6) +
                                                                              dbg
                                                                                  .overrideFor(
                                                                                    'Pay+Promo:CTA',
                                                                                  )
                                                                                  .fontSizeDelta)
                                                                          .clamp(
                                                                            6.0,
                                                                            26.0,
                                                                          ),
                                                                  height: 1,
                                                                  fontWeight:
                                                                      dbg
                                                                          .overrideFor(
                                                                            'Pay+Promo:CTA',
                                                                          )
                                                                          .resolvedFontWeight ??
                                                                      FontWeight
                                                                          .w900,
                                                                ),
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                              width: 2,
                                                            ),
                                                            Icon(
                                                              Icons
                                                                  .chevron_right_rounded,
                                                              color:
                                                                  Colors.white,
                                                              size: compact
                                                                  ? 11
                                                                  : 13,
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              Expanded(
                                                flex: 40,
                                                child: const SizedBox.shrink(),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (!useBannerBg)
              Positioned(
                right: 0 - dbg.graphicOffsetX,
                top: -5 + dbg.graphicOffsetY,
                bottom: -1 - dbg.graphicOffsetY,
                width: (compact ? 78 : 90) * dbg.graphicScale,
                child: IgnorePointer(
                  ignoring: !dbg.enabled,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment.centerRight,
                        radius: 0.9,
                        colors: [
                          const Color(0x66FFF7ED),
                          const Color(0x28FDBA74),
                          Colors.transparent,
                        ],
                      ),
                    ),
                    child: DebugBoundsTag(
                      label: 'PromoGfx',
                      isGraphic: true,
                      bottomTag: true,
                      color: const Color(0xFFF97316),
                      child: dbg.buildResolvedImage(
                        'PromoGfx',
                        activeOffer.asset,
                        key: ValueKey('pop-${activeOffer.asset}'),
                        fit: BoxFit.contain,
                        alignment: Alignment.centerRight,
                      ),
                    ),
                  ),
                ),
              ),
            if (useBannerBg)
              Positioned(
                right: 0,
                top: 0,
                width: 1,
                height: 1,
                child: Opacity(
                  opacity: 0,
                  child: dbg.buildResolvedImage(
                    'PromoGfx',
                    activeOffer.asset,
                    key: ValueKey('pop-${activeOffer.asset}'),
                    fit: BoxFit.contain,
                    alignment: Alignment.centerRight,
                  ),
                ),
              ),
          ],
        );
        if (!usePerEdgeWrapper) return payStack;
        return ClipRect(
          clipper: StudioPerEdgeClipper(
            clipTop: edgeClipTop,
            clipRight: edgeClipRight,
            clipBottom: edgeClipBottom,
            clipLeft: edgeClipLeft,
          ),
          clipBehavior: Clip.antiAlias,
          child: payStack,
        );
      },
    );
  }
}

/// Membership progress card with dynamic fraction, Days Left pill, computed %,
/// and smooth animated 3D glossy emerald progress bar.
class MembershipProgressCard extends StatelessWidget {
  const MembershipProgressCard({
    required this.member,
    required this.palette,
    this.compact = false,
    super.key,
  });

  final MemberSample member;
  final MemberPlanPalette palette;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final dbg = LayoutDebugController.instance;
    final activeTheme = dbg.effectiveDesignTheme;
    final isClassicPearl =
        activeTheme.styleKind == PosterStyleKind.emeraldPearl;
    final isFrostedGlass = activeTheme.isGlassSurface;
    final frostProgAlpha = (0.18 + dbg.panelOpacity * 0.72).clamp(0.16, 0.88);
    final frostProgSigma = isFrostedGlass
        ? (5.0 + dbg.panelOpacity * 15.0).clamp(5.0, 20.0)
        : 7.0;
    final progOv = dbg.overrideFor('Progress');
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final pct = (member.membershipProgress * 100).round();
    final radiusVal = (14.0 + dbg.radiusDelta).clamp(4.0, 28.0);
    final borderW = (1.1 + dbg.borderWidthDelta).clamp(0.4, 5.0);
    final progTopColor = progOv.bgColorValue != null
        ? Color(progOv.bgColorValue!)
        : isClassicPearl
        ? const Color(0xFFFFFFFF)
        : Color(activeTheme.cardSurfaceTop);
    final progBotColor = progOv.bgGradientValue != null
        ? Color(progOv.bgGradientValue!)
        : isClassicPearl
        ? const Color(0xFFEFF7F1)
        : Color(activeTheme.cardSurfaceBottom);
    final progInk = progOv.textColorValue != null
        ? Color(progOv.textColorValue!)
        : isClassicPearl
        ? MemberTheme.ink
        : Color(activeTheme.primaryInk);

    return DebugBoundsTag(
      label: 'Progress',
      radius: 14,
      borderWidth: 1.1,
      fontSize: compact ? 10.5 : 11.5,
      color: const Color(0xFF10B981),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radiusVal),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(
            sigmaX: frostProgSigma,
            sigmaY: frostProgSigma,
          ),
          child: Container(
            key: const ValueKey('membership-progress'),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 7 : 9,
              vertical: compact ? 3 : 4,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  progTopColor.withValues(
                    alpha: isFrostedGlass ? frostProgAlpha : 0.80,
                  ),
                  progBotColor.withValues(
                    alpha: isFrostedGlass
                        ? (frostProgAlpha * 0.84).clamp(0.14, 0.85)
                        : 0.72,
                  ),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(radiusVal),
              border: Border.all(
                color: progOv.borderColorValue != null
                    ? Color(progOv.borderColorValue!)
                    : isClassicPearl
                    ? const Color(0xCCFFFFFF)
                    : Color(activeTheme.cardBorder).withValues(alpha: 0.78),
                width: borderW,
              ),
              boxShadow: MemberTheme.neuSoftShadows,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    DebugBoundsTag(
                      label: 'Progress:Crown',
                      radius: 12,
                      color: const Color(0xFFF59E0B),
                      child: Container(
                        width: compact ? 22 : 25,
                        height: compact ? 22 : 25,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFFFFF6BF),
                              Color(0xFFFBBF24),
                              Color(0xFFD97706),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFFFFBEB),
                            width: 1.2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x4DF59E0B),
                              blurRadius: 6,
                              offset: Offset(0, 1.5),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          dbg.overrideFor('Progress:Crown').resolvedIcon ??
                              Icons.workspace_premium_rounded,
                          size: compact ? 13 : 15,
                          color: const Color(0xFF451A03),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: DebugBoundsTag(
                          label: 'Progress:Days',
                          child: Text(
                            dbg.effectiveText(
                              'Progress:Days',
                              'Membership ${member.membershipDays} / ${member.membershipTotalDays} Days',
                            ),
                            maxLines: 1,
                            style: TextStyle(
                              color:
                                  dbg
                                          .overrideFor('Progress:Days')
                                          .textColorValue !=
                                      null
                                  ? Color(
                                      dbg
                                          .overrideFor('Progress:Days')
                                          .textColorValue!,
                                    )
                                  : progInk,
                              fontSize:
                                  ((compact ? 11.0 : 12.6) +
                                          dbg
                                              .overrideFor('Progress:Days')
                                              .fontSizeDelta)
                                      .clamp(6.0, 26.0),
                              height: 1,
                              fontFamily:
                                  dbg.overrideFor('Progress:Days').fontFamily ??
                                  dbg.overrideFor('Progress').fontFamily,
                              fontWeight:
                                  dbg
                                      .overrideFor('Progress:Days')
                                      .resolvedFontWeight ??
                                  FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 6 : 8,
                        vertical: compact ? 1.8 : 2.5,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE61D35), Color(0xFFC20A22)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            dbg.uiEmeraldProgressBar
                                ? Icons.access_time_filled_rounded
                                : Icons.warning_rounded,
                            color: Colors.white,
                            size: compact ? 9 : 10,
                          ),
                          const SizedBox(width: 3),
                          DebugBoundsTag(
                            label: 'Progress:Left',
                            child: Text(
                              dbg.effectiveText(
                                'Progress:Left',
                                '${member.daysRemaining} Days Left',
                              ),
                              maxLines: 1,
                              style: TextStyle(
                                color:
                                    dbg
                                            .overrideFor('Progress:Left')
                                            .textColorValue !=
                                        null
                                    ? Color(
                                        dbg
                                            .overrideFor('Progress:Left')
                                            .textColorValue!,
                                      )
                                    : Colors.white,
                                fontSize:
                                    ((compact ? 8.0 : 9.0) +
                                            dbg
                                                .overrideFor('Progress:Left')
                                                .fontSizeDelta)
                                        .clamp(6.0, 26.0),
                                height: 1,
                                fontFamily:
                                    dbg
                                        .overrideFor('Progress:Left')
                                        .fontFamily ??
                                    dbg.overrideFor('Progress').fontFamily,
                                fontWeight:
                                    dbg
                                        .overrideFor('Progress:Left')
                                        .resolvedFontWeight ??
                                    FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: compact ? 5 : 7),
                    Container(
                      width: 1,
                      height: compact ? 11 : 13,
                      color: progInk.withValues(alpha: 0.22),
                    ),
                    SizedBox(width: compact ? 5 : 7),
                    DebugBoundsTag(
                      label: 'Progress:Pct',
                      child: Text(
                        dbg.effectiveText('Progress:Pct', '$pct%'),
                        style: TextStyle(
                          color:
                              dbg.overrideFor('Progress:Pct').textColorValue !=
                                  null
                              ? Color(
                                  dbg
                                      .overrideFor('Progress:Pct')
                                      .textColorValue!,
                                )
                              : progInk,
                          fontSize:
                              ((compact ? 12.5 : 14.2) +
                                      dbg
                                          .overrideFor('Progress:Pct')
                                          .fontSizeDelta)
                                  .clamp(6.0, 26.0),
                          height: 1,
                          fontFamily:
                              dbg.overrideFor('Progress:Pct').fontFamily ??
                              dbg.overrideFor('Progress').fontFamily,
                          fontWeight:
                              dbg
                                  .overrideFor('Progress:Pct')
                                  .resolvedFontWeight ??
                              FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: compact ? 3.5 : 4.5),
                // Owner b134: sculpted theme-adaptive pill progress bar with
                // soft inset track, glowing gradient fill, & crisp medallion knob.
                DebugBoundsTag(
                  label: 'Progress:Bar',
                  radius: 99,
                  color: const Color(0xFF0EA5E9),
                  child: SizedBox(
                    height: compact ? 14 : 16,
                    width: double.infinity,
                    child: LayoutBuilder(
                      builder: (context, barBox) {
                        final barW = barBox.maxWidth;
                        final knob = compact ? 13.0 : 15.0;
                        final trackH = compact ? 8.5 : 10.0;
                        final trackTop = (compact ? 14.0 : 16.0) - trackH;
                        final fillLeft =
                            (barW * member.membershipProgress - knob / 2).clamp(
                              0.0,
                              (barW - knob).clamp(0.0, barW),
                            );
                        final barOv = dbg.overrideFor('Progress:Bar');
                        final hasCustomBarColor = barOv.bgColorValue != null;
                        final isNeonRibbonBar =
                            activeTheme.styleKind ==
                            PosterStyleKind.neonLeatherRibbon;
                        final primaryAccent = hasCustomBarColor
                            ? Color(barOv.bgColorValue!)
                            : isNeonRibbonBar
                            ? const Color(0xFF18E24B)
                            : (isClassicPearl || dbg.uiEmeraldProgressBar)
                            ? const Color(0xFF00B956)
                            : Color(activeTheme.accentPrimary);
                        final accentStart = hasCustomBarColor
                            ? Color(barOv.bgColorValue!)
                            : isNeonRibbonBar
                            ? const Color(0xFF0CC636)
                            : (isClassicPearl || dbg.uiEmeraldProgressBar)
                            ? const Color(0xFF4ADE80)
                            : Color.lerp(primaryAccent, Colors.white, 0.26)!;
                        final accentEnd = barOv.bgGradientValue != null
                            ? Color(barOv.bgGradientValue!)
                            : isNeonRibbonBar
                            ? const Color(0xFF0EA5E9)
                            : primaryAccent;
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              left: 0,
                              right: 0,
                              top: trackTop / 2,
                              height: trackH,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Color.lerp(
                                    progBotColor,
                                    accentEnd,
                                    0.14,
                                  ),
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(
                                    color: Color(
                                      activeTheme.cardBorder,
                                    ).withValues(alpha: 0.45),
                                    width: 0.9,
                                  ),
                                ),
                              ),
                            ),
                            for (final f in const [0.25, 0.5, 0.75])
                              Positioned(
                                left: barW * f,
                                top: trackTop / 2 + 2.2,
                                height: trackH - 4.4,
                                child: Container(
                                  width: 1,
                                  color: progInk.withValues(alpha: 0.14),
                                ),
                              ),
                            Positioned(
                              left: 0,
                              right: 0,
                              top: trackTop / 2,
                              height: trackH,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween<double>(
                                    begin: 0,
                                    end: member.membershipProgress,
                                  ),
                                  duration: reduceMotion
                                      ? Duration.zero
                                      : const Duration(milliseconds: 360),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, progress, child) =>
                                      FractionallySizedBox(
                                        alignment: Alignment.centerLeft,
                                        widthFactor: progress
                                            .clamp(0.0, 1.0)
                                            .toDouble(),
                                        child: child,
                                      ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: hasCustomBarColor
                                            ? [
                                                accentStart,
                                                Color.lerp(
                                                  accentStart,
                                                  accentEnd,
                                                  0.5,
                                                )!,
                                                accentEnd,
                                              ]
                                            : isClassicPearl
                                            ? const [
                                                Color(0xFF00E676),
                                                Color(0xFF00C853),
                                                Color(0xFF009624),
                                              ]
                                            : isNeonRibbonBar
                                            ? const [
                                                Color(0xFF0CC636),
                                                Color(0xFF28EC4C),
                                                Color(0xFF8CFF4A),
                                              ]
                                            : activeTheme.styleKind ==
                                                  PosterStyleKind.neumorphIce
                                            ? const [
                                                Color(0xFF38BDF8),
                                                Color(0xFF1E88FF),
                                                Color(0xFF6366F1),
                                              ]
                                            : [
                                                accentStart,
                                                primaryAccent,
                                                Color.lerp(
                                                  primaryAccent,
                                                  Colors.black,
                                                  0.16,
                                                )!,
                                              ],
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: accentEnd.withValues(
                                            alpha: 0.35,
                                          ),
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                    child: Align(
                                      alignment: Alignment.topCenter,
                                      child: FractionallySizedBox(
                                        heightFactor: 0.42,
                                        child: Container(
                                          color: Colors.white.withValues(
                                            alpha: 0.28,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: fillLeft,
                              top: 0.5,
                              child: Container(
                                width: knob,
                                height: knob,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: accentEnd,
                                    width: 2.6,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: accentEnd.withValues(alpha: 0.42),
                                      blurRadius: 6,
                                      offset: const Offset(0, 1.5),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Icon(
                                    dbg.uiEmeraldProgressBar
                                        ? Icons.add_rounded
                                        : Icons.bolt_rounded,
                                    size: knob * 0.64,
                                    color: accentEnd,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Wide bottom MuscleBlaze Whey Protein banner carousel with native editable
/// copy, yellow discount circle, CTA pill, and interactive pagination dots.
class WheyCarouselPromoBanner extends StatefulWidget {
  const WheyCarouselPromoBanner({
    required this.slides,
    required this.onTapSlide,
    this.compact = false,
    super.key,
  });

  final List<BottomPromoSlide> slides;
  final ValueChanged<BottomPromoSlide> onTapSlide;
  final bool compact;

  @override
  State<WheyCarouselPromoBanner> createState() =>
      _WheyCarouselPromoBannerState();
}

class _WheyCarouselPromoBannerState extends State<WheyCarouselPromoBanner> {
  int _index = 0;

  void _selectSlide(int next) {
    final bounded = next % widget.slides.length;
    if (bounded != _index) {
      setState(() => _index = bounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dbg = LayoutDebugController.instance;
    final slide = widget.slides[_index];
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final isPerformanceSeries = slide.id == 'mb-performance-30';
    final baseRadius = widget.compact ? 14.0 : 17.0;
    final radius = BorderRadius.circular(
      (baseRadius + dbg.radiusDelta).clamp(4.0, 30.0),
    );
    final borderW = (1.2 + dbg.borderWidthDelta).clamp(0.4, 5.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          key: const ValueKey('promo-carousel-dots'),
          height: widget.compact ? 8.5 : 10.5,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.slides.length; i++)
                GestureDetector(
                  onTap: () => _selectSlide(i),
                  child: AnimatedContainer(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    margin: const EdgeInsets.symmetric(horizontal: 2.5),
                    width: _index == i ? 14 : 5.0,
                    height: 5.0,
                    decoration: BoxDecoration(
                      color: _index == i
                          ? MemberTheme.emerald
                          : const Color(0xFF94A3B8).withValues(alpha: 0.50),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 2.5),
        Expanded(
          child: GestureDetector(
            onHorizontalDragEnd: (details) {
              final v = details.primaryVelocity ?? 0;
              if (v < -120) {
                _selectSlide(_index + 1);
              } else if (v > 120) {
                _selectSlide(
                  (_index - 1 + widget.slides.length) % widget.slides.length,
                );
              }
            },
            child: SpringTapCard(
              onTap: () => widget.onTapSlide(slide),
              borderRadius: radius,
              child: Material(
                color: Colors.transparent,
                borderRadius: radius,
                child: InkWell(
                  key: const ValueKey('whey-offer-preview'),
                  borderRadius: radius,
                  onTap: () => widget.onTapSlide(slide),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final h = box.maxHeight;
                      final w = box.maxWidth;
                      return DebugBoundsTag(
                        label: 'PerfAd',
                        radius: baseRadius,
                        borderWidth: 1.2,
                        fontSize: widget.compact ? 12.8 : 14.0,
                        isGraphic: true,
                        color: const Color(0xFFCA8A04),
                        child: AnimatedSwitcher(
                          duration: reduceMotion
                              ? Duration.zero
                              : Duration(
                                  milliseconds: (200 / dbg.animSpeed)
                                      .round()
                                      .clamp(80, 1000),
                                ),
                          child: Container(
                            key: ValueKey('promo-slide-${slide.id}'),
                            clipBehavior: Clip.none,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF0B5C28),
                                  Color(0xFF053D19),
                                  Color(0xFF1A4B16),
                                  Color(0xFF063817),
                                ],
                                stops: [0.0, 0.35, 0.72, 1.0],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              borderRadius: radius,
                              border: Border.all(
                                color: const Color(0xFFE7D67C),
                                width: borderW,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x8C000000),
                                  blurRadius: 8,
                                  offset: Offset(0, 2.5),
                                ),
                              ],
                            ),
                            child: Stack(
                              clipBehavior: Clip.none,
                              fit: StackFit.expand,
                              children: [
                                Positioned(
                                  left: -4 + dbg.graphicOffsetX,
                                  right: -2 - dbg.graphicOffsetX,
                                  top: -8 + dbg.graphicOffsetY,
                                  bottom: -1 - dbg.graphicOffsetY,
                                  child: ClipRRect(
                                    borderRadius: radius,
                                    child: Transform.scale(
                                      scale: dbg.graphicScale,
                                      child: dbg.buildResolvedImage(
                                        'PerfAd',
                                        slide.backgroundAsset,
                                        // The performance creative already carries
                                        // the athlete and the three product tubs.
                                        // Keep its true aspect and anchor it left so
                                        // the native 30% badge sits in the clear
                                        // green margin on the right, exactly like the
                                        // approved reference.
                                        fit: isPerformanceSeries
                                            ? BoxFit.fitHeight
                                            : BoxFit.contain,
                                        alignment: isPerformanceSeries
                                            ? Alignment.centerLeft
                                            : Alignment.center,
                                      ),
                                    ),
                                  ),
                                ),
                                if (isPerformanceSeries)
                                  Positioned.fill(
                                    child: IgnorePointer(
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: const [
                                              Color(0x00063817),
                                              Color(0xEC06421B),
                                              Color(0xFF063817),
                                            ],
                                            stops: const [0.68, 0.78, 1.0],
                                            begin: Alignment.centerLeft,
                                            end: Alignment.centerRight,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                Row(
                                  children: [
                                    // The performance creative carries the
                                    // athlete on its left edge; keep the type
                                    // clear of him. Other slides use the plain
                                    // shell and start their copy at the margin.
                                    SizedBox(
                                      width: isPerformanceSeries
                                          ? w * 0.255
                                          : 10,
                                    ),
                                    Expanded(
                                      flex: isPerformanceSeries ? 34 : 42,
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: widget.compact ? 4 : 6,
                                          vertical: widget.compact ? 3 : 4,
                                        ),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              DebugBoundsTag(
                                                label: 'PerfAd:Brand',
                                                child: Text(
                                                  dbg.effectiveText(
                                                    'PerfAd:Brand',
                                                    slide.brand,
                                                  ),
                                                  maxLines: 1,
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: widget.compact
                                                        ? 7.8
                                                        : 8.8,
                                                    height: 1.0,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 1.5),
                                              if (isPerformanceSeries) ...[
                                                Text(
                                                  'PERFORMANCE',
                                                  maxLines: 1,
                                                  style: TextStyle(
                                                    color: const Color(
                                                      0xFFFFDE3B,
                                                    ),
                                                    fontSize: widget.compact
                                                        ? 12.8
                                                        : 14.0,
                                                    height: 0.96,
                                                    fontWeight: FontWeight.w900,
                                                    fontStyle: FontStyle.italic,
                                                    letterSpacing: -0.3,
                                                  ),
                                                ),
                                                Text(
                                                  'SERIES',
                                                  maxLines: 1,
                                                  style: TextStyle(
                                                    color: const Color(
                                                      0xFFFFDE3B,
                                                    ),
                                                    fontSize: widget.compact
                                                        ? 12.8
                                                        : 14.0,
                                                    height: 0.96,
                                                    fontWeight: FontWeight.w900,
                                                    fontStyle: FontStyle.italic,
                                                    letterSpacing: -0.2,
                                                  ),
                                                ),
                                              ] else ...[
                                                DebugBoundsTag(
                                                  label: 'PerfAd:Title',
                                                  child: Text(
                                                    dbg.effectiveText(
                                                      'PerfAd:Title',
                                                      slide.title,
                                                    ),
                                                    maxLines: 1,
                                                    style: TextStyle(
                                                      color: const Color(
                                                        0xFFFFDE3B,
                                                      ),
                                                      fontSize: widget.compact
                                                          ? 14.0
                                                          : 16.5,
                                                      height: 1.0,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      fontStyle:
                                                          FontStyle.italic,
                                                      letterSpacing: -0.3,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                DebugBoundsTag(
                                                  label: 'PerfAd:Features',
                                                  child: Text(
                                                    dbg.effectiveText(
                                                      'PerfAd:Features',
                                                      slide.features.join(
                                                        '  |  ',
                                                      ),
                                                    ),
                                                    maxLines: 1,
                                                    style: TextStyle(
                                                      color: Colors.white
                                                          .withOpacity(0.95),
                                                      fontSize: widget.compact
                                                          ? 7.2
                                                          : 8.2,
                                                      height: 1,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (isPerformanceSeries)
                                      const Spacer(flex: 12)
                                    else
                                      Expanded(
                                        flex: 32,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 2,
                                          ),
                                          child: DebugBoundsTag(
                                            label: 'PerfAd:Art',
                                            isGraphic: true,
                                            color: const Color(0xFF10B981),
                                            child: dbg.buildResolvedImage(
                                              'PerfAd:Art',
                                              slide.campaign.asset,
                                              fit: BoxFit.contain,
                                              alignment: Alignment.bottomCenter,
                                            ),
                                          ),
                                        ),
                                      ),
                                    Padding(
                                      padding: EdgeInsets.fromLTRB(
                                        3,
                                        widget.compact ? 3 : 4,
                                        widget.compact ? 6 : 8,
                                        widget.compact ? 3 : 4,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Flexible(
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                gradient: const LinearGradient(
                                                  colors: [
                                                    Color(0xFFFFF468),
                                                    Color(0xFFFFD816),
                                                    Color(0xFFFFB200),
                                                  ],
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(9),
                                                border: Border.all(
                                                  color: const Color(
                                                    0xFFFFFBC8,
                                                  ),
                                                  width: 0.9,
                                                ),
                                                boxShadow: const [
                                                  BoxShadow(
                                                    color: Color(0x40000000),
                                                    blurRadius: 4,
                                                    offset: Offset(0, 1.5),
                                                  ),
                                                ],
                                              ),
                                              child: FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                      slide.badgeTop,
                                                      style: const TextStyle(
                                                        color: Color(
                                                          0xFF141108,
                                                        ),
                                                        fontSize: 7.4,
                                                        height: 0.95,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                      ),
                                                    ),
                                                    Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .end,
                                                      children: [
                                                        Text(
                                                          slide.badgeValue,
                                                          style:
                                                              const TextStyle(
                                                                color: Color(
                                                                  0xFF141108,
                                                                ),
                                                                fontSize: 16.0,
                                                                height: 0.92,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w900,
                                                              ),
                                                        ),
                                                        const SizedBox(
                                                          width: 1,
                                                        ),
                                                        Text(
                                                          slide.badgeBottom,
                                                          style:
                                                              const TextStyle(
                                                                color: Color(
                                                                  0xFF141108,
                                                                ),
                                                                fontSize: 7.2,
                                                                height: 1.0,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w900,
                                                              ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 2.5),
                                          Container(
                                            height: (h * 0.28).clamp(
                                              15.0,
                                              20.0,
                                            ),
                                            padding: EdgeInsets.symmetric(
                                              horizontal: widget.compact
                                                  ? 6
                                                  : 8,
                                            ),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                colors: [
                                                  Color(0xFFFFFFFF),
                                                  Color(0xFFF3F6F9),
                                                ],
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: const Color(0xFFD7E1EC),
                                                width: 0.7,
                                              ),
                                              boxShadow: const [
                                                BoxShadow(
                                                  color: Color(0x40000000),
                                                  blurRadius: 3.5,
                                                  offset: Offset(0, 1.2),
                                                ),
                                              ],
                                            ),
                                            child: Center(
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    slide.ctaLabel,
                                                    maxLines: 1,
                                                    style: TextStyle(
                                                      color: MemberTheme.ink,
                                                      fontSize: widget.compact
                                                          ? 8.2
                                                          : 9.2,
                                                      height: 1,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 1.5),
                                                  Icon(
                                                    Icons.chevron_right_rounded,
                                                    color: MemberTheme.ink,
                                                    size: widget.compact
                                                        ? 10.5
                                                        : 12.5,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AmazonSmilePainter extends CustomPainter {
  const _AmazonSmilePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFF9900)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(size.width * 0.12, size.height * 0.25)
      ..quadraticBezierTo(
        size.width * 0.50,
        size.height * 1.05,
        size.width * 0.88,
        size.height * 0.22,
      );
    canvas.drawPath(path, paint);
    final tip = Path()
      ..moveTo(size.width * 0.80, size.height * 0.14)
      ..lineTo(size.width * 0.90, size.height * 0.22)
      ..lineTo(size.width * 0.82, size.height * 0.58);
    canvas.drawPath(tip, paint..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(covariant _AmazonSmilePainter oldDelegate) => false;
}
