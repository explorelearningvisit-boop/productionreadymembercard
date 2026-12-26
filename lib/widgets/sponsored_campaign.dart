import 'package:flutter/material.dart';

import '../data/dashboard_campaigns.dart';
import '../studio_editor/studio_controller.dart';
import '../studio_editor/studio_models.dart';
import '../studio_editor/studio_widgets.dart';
import '../theme/member_theme.dart';
import 'ad_motion.dart';
import 'perspective_tilt.dart';

/// An ad footer is a sibling of the module hit-area, never nested inside it.
class CampaignFooterLabel extends StatelessWidget {
  const CampaignFooterLabel({
    required this.campaign,
    this.compact = false,
    this.transparentShell = false,
    this.studioId,
    super.key,
  });

  final DashboardCampaign campaign;
  final bool compact;
  final bool transparentShell;

  /// Owner b65: when set (e.g. `PayKPI:Offer` from the KPI tiles), the
  /// footer offer text becomes its own selectable/editable studio layer
  /// instead of riding on the whole tile. Null keeps the old behaviour.
  final String? studioId;

  (List<Color>, Color, Color, Color) _advertiserPalette(
    DashboardCampaign campaign,
  ) {
    final id = campaign.id.toLowerCase();
    if (id.contains('whey') && !id.contains('recovery')) {
      return (
        const [Color(0xFFEAF9EF), Color(0xFFCFF2DC)],
        const Color(0xFFFFE27A),
        const Color(0xFF5A3D00),
        const Color(0xFF134E2A),
      );
    }
    if (id.contains('creatine')) {
      return (
        const [Color(0xFFF3ECFF), Color(0xFFE2D4FF)],
        Color(0xFFEC4899),
        Colors.white,
        const Color(0xFF3B1670),
      );
    }
    if (id.contains('sbi') || id.contains('payment')) {
      return (
        const [Color(0xFFEAF2FF), Color(0xFFD3E7FF)],
        const Color(0xFF38BDF8),
        Colors.white,
        const Color(0xFF1E3A8A),
      );
    }
    if (id.contains('fat') || id.contains('oziva')) {
      return (
        const [Color(0xFFE8FBF2), Color(0xFFCFF5E2)],
        const Color(0xFFA3E635),
        const Color(0xFF1F3D0B),
        const Color(0xFF0B4F38),
      );
    }
    final accent = campaign.accent;
    // Owner b154: default ad pill light tint + dark ink (koi dark ad nahi).
    return (
      [
        Color.lerp(Colors.white, accent, 0.16)!,
        Color.lerp(Colors.white, accent, 0.30)!,
      ],
      accent,
      Colors.white,
      const Color(0xFF16233A),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dbg = LayoutDebugController.instance;
    final ov = studioId != null
        ? dbg.overrideFor(studioId!)
        : const ElementOverride();
    final isKpiOffer = studioId != null && studioId!.endsWith(':Offer');
    final rawLabel = (isKpiOffer && campaign.cta.isNotEmpty)
        ? campaign.cta
        : campaign.offer;
    final offerText = studioId != null
        ? dbg.effectiveText(studioId!, rawLabel)
        : rawLabel;
    final isCleanPearl =
        dbg.effectiveDesignTheme.styleKind == PosterStyleKind.purelyClean;
    final isLimeCta = dbg.uiLimePillCta;
    final isYellowPromo =
        dbg.uiAdvertiserStage && !isLimeCta && !(isCleanPearl && isKpiOffer);
    (List<Color>, Color, Color, Color) categoryKpiPalette(
      DashboardCampaign item,
    ) {
      final id = item.id.toLowerCase();
      if (id.contains('attendance')) {
        return (
          const [Color(0xFFFFB8D6), Color(0xFFFF6BA8)],
          const Color(0xFF9D174D),
          Colors.white,
          const Color(0xFF3B0724),
        );
      }
      if (id.contains('workout') || id.contains('creatine')) {
        return (
          const [Color(0xFFA5D8FF), Color(0xFF5FA8FF)],
          const Color(0xFF1E3A8A),
          Colors.white,
          const Color(0xFF0F1E3D),
        );
      }
      if (id.contains('sbi') || id.contains('payment')) {
        return (
          const [Color(0xFFFFEA47), Color(0xFFFACC15)],
          const Color(0xFF0F1E3D),
          const Color(0xFFFFEA47),
          const Color(0xFF0F1E3D),
        );
      }
      return (
        const [Color(0xFFB6F66A), Color(0xFF57DF6E)],
        const Color(0xFF14532D),
        Colors.white,
        const Color(0xFF062E18),
      );
    }

    final (btnGrad, circleColor, circleIconColor, defaultTextColor) = isLimeCta
        ? (
            const [Color(0xFFC4F033), Color(0xFFA5D91A)],
            const Color(0xFF141126),
            const Color(0xFFC4F033),
            const Color(0xFF141126),
          )
        : (isCleanPearl && isKpiOffer)
        ? categoryKpiPalette(campaign)
        : isYellowPromo
        ? (
            const [Color(0xFFFFEA47), Color(0xFFFACC15)],
            const Color(0xFF0F1E3D),
            const Color(0xFFFFEA47),
            const Color(0xFF0F1E3D),
          )
        : _advertiserPalette(campaign);
    final useCleanContrast =
        isLimeCta || isYellowPromo || (isCleanPearl && isKpiOffer);
    final baseOfferStyle = TextStyle(
      color: defaultTextColor,
      fontFamily: 'PlusJakartaSans',
      fontSize: compact ? 8.2 : 9.0,
      height: 1.0,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.1,
      shadows: useCleanContrast
          ? null
          : const [Shadow(color: Color(0x55000000), blurRadius: 2)],
    );
    final rawOfferText = Text(
      offerText,
      maxLines: 1,
      style: studioId != null
          ? dbg.resolveElementTextStyle(studioId!, baseOfferStyle)
          : baseOfferStyle,
    );
    final offerLabel = studioId != null
        ? dbg.wrapElementTextBg(
            studioId!,
            rawOfferText,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            radius: 5,
          )
        : rawOfferText;
    final pillHeight = compact ? 22.0 : 24.0;
    final circleSize = compact ? 15.0 : 16.5;
    final pillBody = Container(
      key: ValueKey('campaign-footer-${campaign.id}'),
      width: double.infinity,
      height: transparentShell ? null : pillHeight,
      padding: transparentShell
          ? EdgeInsets.symmetric(horizontal: compact ? 3.5 : 4.5, vertical: 2.0)
          : EdgeInsets.fromLTRB(
              compact ? 5.0 : 6.0,
              2.0,
              compact ? 2.5 : 3.5,
              2.0,
            ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: btnGrad,
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.45),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: btnGrad.last.withValues(alpha: 0.30),
            blurRadius: 5,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.center,
              child: studioId != null
                  ? DebugBoundsTag(label: studioId!, child: offerLabel)
                  : offerLabel,
            ),
          ),
          const SizedBox(width: 2.5),
          Container(
            width: circleSize,
            height: circleSize,
            decoration: BoxDecoration(
              color: circleColor,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 2,
                  offset: Offset(0, 0.8),
                ),
              ],
            ),
            child: Icon(
              (isCleanPearl && isKpiOffer)
                  ? Icons.chevron_right_rounded
                  : Icons.arrow_outward_rounded,
              color: circleIconColor,
              size: circleSize * ((isCleanPearl && isKpiOffer) ? 0.84 : 0.70),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      label: 'Sponsored content: ${campaign.brand}, ${campaign.offer}.',
      // Owner b72: the whole pill is selectable (padding taps land on
      // ':Offer:Pill', text taps on the inner ':Offer' label).
      child: studioId != null
          ? DebugBoundsTag(
              label: '$studioId:Pill',
              radius: 12,
              fontSize: compact ? 8 : 9,
              child: pillBody,
            )
          : pillBody,
    );
  }
}

/// A paid placement with its own action surface, image, offer and sponsor tag.
class SponsoredCampaignBanner extends StatelessWidget {
  const SponsoredCampaignBanner({
    required this.campaign,
    required this.height,
    required this.imageWidth,
    this.width,
    this.compact = true,
    super.key,
  });

  final DashboardCampaign campaign;
  final double height;
  final double imageWidth;
  final double? width;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return PerspectiveTilt(
      maxTiltRadians: 0.02,
      hoverDepth: 1,
      pressedDepth: 1,
      child: SizedBox(
        width: width,
        height: height,
        child: Semantics(
          label: 'Sponsored content: ${campaign.brand}. ${campaign.offer}.',
          child: Container(
            key: ValueKey('campaign-banner-${campaign.id}'),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 3 : 5,
              vertical: compact ? 1 : 2,
            ),
            decoration: BoxDecoration(
              color: campaign.surface,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: campaign.accent.withOpacity(0.35)),
            ),
            child: Row(
              children: [
                if (campaign.asset.isNotEmpty)
                  ArtworkEntrance(
                    motion: 3,
                    child: Image.asset(
                      campaign.asset,
                      width: imageWidth,
                      height: height - 6,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  )
                else
                  Icon(
                    campaign.fallbackIcon ?? Icons.local_offer_outlined,
                    color: campaign.accent,
                    size: imageWidth * 0.78,
                  ),
                const SizedBox(width: 4),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${campaign.brand} · ${campaign.offer}',
                      maxLines: 1,
                      style: TextStyle(
                        color: MemberTheme.ink,
                        fontSize: compact ? 8.5 : 9.5,
                        height: 1,
                        fontWeight: FontWeight.w800,
                      ),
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

abstract final class CampaignPreviewSheet {
  static Future<void> show(
    BuildContext context,
    DashboardCampaign campaign, {
    Color accent = MemberTheme.burgundy,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SizedBox(
        width: MediaQuery.sizeOf(sheetContext).width,
        child: Container(
          key: ValueKey('campaign-preview-${campaign.id}'),
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFFFFF), Color(0xFFFFFCF5)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(
              color: Colors.white.withOpacity(0.18),
              width: 1.6,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0xB3000000),
                blurRadius: 16,
                offset: Offset(0, -4),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.campaign_outlined, color: accent, size: 20),
                    const SizedBox(width: 7),
                    const Expanded(
                      child: Text(
                        'Sponsored offer preview',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: MemberTheme.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (campaign.heroAsset != null &&
                    campaign.heroAsset!.isNotEmpty) ...[
                  Semantics(
                    image: true,
                    label:
                        '${campaign.brand} ${campaign.headline} ${campaign.offer}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: AspectRatio(
                        aspectRatio: campaign.heroAspectRatio ?? 3.05,
                        child: Image.asset(
                          campaign.heroAsset!,
                          key: ValueKey('campaign-hero-${campaign.id}'),
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    if ((campaign.heroAsset == null ||
                            campaign.heroAsset!.isEmpty) &&
                        campaign.asset.isNotEmpty)
                      ArtworkEntrance(
                        motion: 2,
                        child: Image.asset(
                          campaign.asset,
                          width: 78,
                          height: 72,
                          fit: BoxFit.contain,
                        ),
                      )
                    else if (campaign.heroAsset == null ||
                        campaign.heroAsset!.isEmpty)
                      Icon(
                        campaign.fallbackIcon ?? Icons.local_offer_outlined,
                        size: 54,
                        color: campaign.accent,
                      ),
                    if (campaign.heroAsset == null ||
                        campaign.heroAsset!.isEmpty)
                      const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            campaign.brand,
                            style: TextStyle(
                              color: accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            campaign.headline,
                            style: const TextStyle(
                              color: MemberTheme.ink,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            campaign.offer,
                            style: TextStyle(
                              color: campaign.accent,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Local creative preview only. Any QR code, member ID, price or offer embedded in supplied artwork is illustrative and is not a valid access credential or verified offer. No purchase or external redirect is active.',
                  style: TextStyle(
                    color: MemberTheme.muted,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: ValueKey('close-campaign-preview-${campaign.id}'),
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(42),
                    ),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('Close preview'),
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

/// Motion-free pass-through (owner b51: animations removed; kept as a
/// stable API so call sites do not churn).
class GentleMotion extends StatelessWidget {
  const GentleMotion({
    required this.child,
    this.floatDy = 0,
    this.pulse = false,
    super.key,
  });

  final Widget child;
  final double floatDy;
  final bool pulse;

  @override
  Widget build(BuildContext context) => child;
}
