import 'package:flutter/material.dart';

import '../data/dashboard_campaigns.dart';
import '../theme/member_theme.dart';
import 'ad_motion.dart';
import 'perspective_tilt.dart';

/// An ad footer is a sibling of the module hit-area, never nested inside it.
class CampaignFooterLabel extends StatelessWidget {
  const CampaignFooterLabel({
    required this.campaign,
    this.compact = false,
    this.transparentShell = false,
    super.key,
  });

  final DashboardCampaign campaign;
  final bool compact;
  final bool transparentShell;

  @override
  Widget build(BuildContext context) {
    final pillHeight = compact ? 22.0 : 26.0;
    final circleSize = compact ? 13.5 : 15.5;
    return Semantics(
      label: 'Sponsored content: ${campaign.brand}, ${campaign.offer}.',
      child: Container(
        key: ValueKey('campaign-footer-${campaign.id}'),
        width: double.infinity,
        height: transparentShell ? null : pillHeight,
        padding: transparentShell
            ? EdgeInsets.symmetric(
                horizontal: compact ? 3.5 : 4.5,
                vertical: 1.5,
              )
            : EdgeInsets.fromLTRB(
                compact ? 4.5 : 6.0,
                2,
                compact ? 3.0 : 4.0,
                2,
              ),
        decoration: transparentShell
            ? null
            : BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color.lerp(campaign.surface, Colors.white, 0.14)!,
                    campaign.surface,
                    campaign.accent,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: Colors.white.withOpacity(0.75),
                  width: 0.9,
                ),
                boxShadow: [
                  BoxShadow(
                    color: campaign.accent.withOpacity(0.36),
                    blurRadius: 4.5,
                    offset: const Offset(0, 1.5),
                  ),
                  const BoxShadow(
                    color: Color(0x66FFFFFF),
                    blurRadius: 1.0,
                    offset: Offset(0, -0.5),
                  ),
                ],
              ),
        child: Row(
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      campaign.headline,
                      maxLines: 1,
                      style: TextStyle(
                        color: campaign.accentText,
                        fontSize: compact ? 8.2 : 9.4,
                        height: 1.02,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        shadows: transparentShell
                            ? const [
                                Shadow(color: Color(0x70000000), blurRadius: 2),
                              ]
                            : null,
                      ),
                    ),
                    const SizedBox(height: 1.2),
                    Text(
                      campaign.offer,
                      maxLines: 1,
                      style: TextStyle(
                        color: const Color(0xFFFFEE58),
                        fontSize: compact ? 8.4 : 9.6,
                        height: 1.02,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.2,
                        shadows: transparentShell
                            ? const [
                                Shadow(color: Color(0x70000000), blurRadius: 2),
                              ]
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 2.5),
            Container(
              width: circleSize,
              height: circleSize,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x28000000),
                    blurRadius: 2,
                    offset: Offset(0, 0.8),
                  ),
                ],
              ),
              child: Icon(
                Icons.chevron_right_rounded,
                color: campaign.accent,
                size: circleSize * 0.82,
              ),
            ),
          ],
        ),
      ),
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
              colors: [Color(0xFFFCFDFF), Color(0xFFE6EEFD)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(
              color: Colors.white.withOpacity(0.95),
              width: 1.6,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x322E58B8),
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
                Row(
                  children: [
                    if (campaign.asset.isNotEmpty)
                      ArtworkEntrance(
                        motion: 2,
                        child: Image.asset(
                          campaign.asset,
                          width: 78,
                          height: 72,
                          fit: BoxFit.contain,
                        ),
                      )
                    else
                      Icon(
                        campaign.fallbackIcon ?? Icons.local_offer_outlined,
                        size: 54,
                        color: campaign.accent,
                      ),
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
