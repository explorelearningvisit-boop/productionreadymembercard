import 'package:flutter/material.dart';

import '../data/dashboard_campaigns.dart';
import '../theme/member_theme.dart';
import 'ad_motion.dart';
import 'perspective_tilt.dart';

/// An ad footer is a sibling of the module hit-area, never nested inside it.
class CampaignFooterButton extends StatelessWidget {
  const CampaignFooterButton({
    required this.campaign,
    required this.onTap,
    this.compact = false,
    super.key,
  });

  final DashboardCampaign campaign;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return PerspectiveTilt(
      maxTiltRadians: 0.026,
      hoverDepth: 2,
      pressedDepth: 4,
      child: Semantics(
        button: true,
        label: 'Advertisement. ${campaign.brand}. ${campaign.offer}. Open preview.',
        child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          key: ValueKey('campaign-footer-${campaign.id}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // KPI ad footers can be narrower than the overall screen.
              // Compactness must be driven by the actual card width as well
              // as the dashboard height to avoid a fractional RenderFlex
              // overflow at the 360dp reference viewport.
              final tight = constraints.maxWidth < 80;
              final horizontalPadding = tight ? 2.0 : 4.0;
              final itemGap = tight ? 2.0 : 3.0;
              final artworkWidth = tight ? 20.0 : (compact ? 17.0 : 20.0);
              final artworkHeight = tight ? 15.0 : (compact ? 15.0 : 17.0);
              final chevronSize = tight ? 11.0 : (compact ? 13.0 : 15.0);
              final badgePadding = tight ? 2.0 : 3.0;
              return Container(
                height: compact ? 22 : 24,
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                decoration: BoxDecoration(
                  color: campaign.accent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white.withOpacity(0.82)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: badgePadding, vertical: 1),
                      decoration: BoxDecoration(
                        color: campaign.accentText.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'AD',
                        style: TextStyle(
                          color: campaign.accentText,
                          fontSize: compact ? 8 : 8.5,
                          height: 1,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    SizedBox(width: itemGap),
                    if (campaign.asset.isNotEmpty)
                      ArtworkEntrance(
                        motion: 2,
                        child: Image.asset(
                          campaign.asset,
                          width: artworkWidth,
                          height: artworkHeight,
                          fit: BoxFit.contain,
                        ),
                      )
                    else
                      Icon(
                        campaign.fallbackIcon ?? Icons.local_offer_outlined,
                        color: campaign.accentText,
                        size: tight ? 14 : (compact ? 13 : 16),
                      ),
                    SizedBox(width: itemGap),
                    Expanded(
                      child: Text(
                        '${campaign.brand} ${campaign.offer}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: campaign.accentText,
                          fontSize: compact ? 9.25 : 9.5,
                          height: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: campaign.accentText,
                      size: chevronSize,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
      ),
    );
  }
}

/// A paid placement with its own action surface, image, offer and sponsor tag.
class SponsoredCampaignBanner extends StatelessWidget {
  const SponsoredCampaignBanner({
    required this.campaign,
    required this.onTap,
    required this.height,
    required this.imageWidth,
    this.width,
    this.compact = true,
    super.key,
  });

  final DashboardCampaign campaign;
  final VoidCallback onTap;
  final double height;
  final double imageWidth;
  final double? width;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return PerspectiveTilt(
      maxTiltRadians: 0.026,
      hoverDepth: 2,
      pressedDepth: 4,
      child: SizedBox(
        width: width,
        height: height,
        child: Semantics(
        button: true,
        label: 'Sponsored advertisement. ${campaign.brand}. ${campaign.offer}. ${campaign.cta}.',
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            key: ValueKey('campaign-banner-${campaign.id}'),
            onTap: onTap,
            borderRadius: BorderRadius.circular(9),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: compact ? 3 : 5, vertical: compact ? 1 : 2),
              decoration: BoxDecoration(
                color: campaign.surface,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: campaign.accent.withOpacity(0.35)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
                    decoration: BoxDecoration(
                      color: campaign.accent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'AD',
                      style: TextStyle(
                        color: campaign.accentText,
                        fontSize: compact ? 7.5 : 8,
                        height: 1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  if (campaign.asset.isNotEmpty)
                    ArtworkEntrance(
                      motion: 3,
                      child: Image.asset(campaign.asset, width: imageWidth,
                          height: height - 6, fit: BoxFit.contain,
                          filterQuality: FilterQuality.high),
                    )
                  else
                    Icon(campaign.fallbackIcon ?? Icons.local_offer_outlined,
                        color: campaign.accent, size: imageWidth * 0.78),
                  const SizedBox(width: 2),
                  Expanded(
                    child: compact
                        ? Text(
                            '${campaign.brand} · ${campaign.offer}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: campaign.accentText == Colors.white
                                  ? campaign.accent
                                  : MemberTheme.ink,
                              fontSize: 8.5,
                              height: 1,
                              fontWeight: FontWeight.w900,
                            ),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                campaign.brand,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: MemberTheme.ink,
                                  fontSize: 9.5,
                                  height: 1,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                campaign.offer,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: campaign.accentText == Colors.white
                                      ? campaign.accent
                                      : MemberTheme.ink,
                                  fontSize: 8.5,
                                  height: 1,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(width: 2),
                  Icon(Icons.open_in_new_rounded, color: MemberTheme.muted, size: compact ? 10 : 12),
                ],
              ),
            ),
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
    Color accent = MemberTheme.purple,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SizedBox(
        width: MediaQuery.sizeOf(sheetContext).width,
        child: Container(
          key: ValueKey('campaign-preview-${campaign.id}'),
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
        decoration: BoxDecoration(
          color: MemberTheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          border: Border.all(color: MemberTheme.glassEdge),
        ),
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
            Row(
              children: [
                if (campaign.asset.isNotEmpty)
                  ArtworkEntrance(
                    motion: 2,
                    child: Image.asset(campaign.asset, width: 78, height: 72, fit: BoxFit.contain),
                  )
                else
                  Icon(campaign.fallbackIcon ?? Icons.local_offer_outlined,
                      size: 54, color: campaign.accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(campaign.brand, style: TextStyle(color: accent, fontSize: 12, fontWeight: FontWeight.w700)),
                      Text(campaign.headline, style: const TextStyle(color: MemberTheme.ink, fontSize: 18, fontWeight: FontWeight.w900)),
                      Text(campaign.offer, style: TextStyle(color: campaign.accent, fontSize: 16, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'This is a local creative preview. A verified advertiser landing URL has not been configured, so no purchase or external redirect will be started.',
              style: TextStyle(color: MemberTheme.muted, fontSize: 12, height: 1.3),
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
    );
  }
}
