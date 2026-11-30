import 'package:flutter/material.dart';

import '../theme/member_theme.dart';

@immutable
class DashboardCampaign {
  const DashboardCampaign({
    required this.id,
    required this.advertiserId,
    required this.placementId,
    required this.brand,
    required this.headline,
    required this.offer,
    required this.cta,
    required this.asset,
    required this.surface,
    required this.accent,
    required this.accentText,
    this.fallbackIcon,
  });

  final String id;
  final String advertiserId;
  final String placementId;
  final String brand;
  final String headline;
  final String offer;
  final String cta;
  final String asset;
  final Color surface;
  final Color accent;
  final Color accentText;
  final IconData? fallbackIcon;
}

/// Owner-supplied campaign creatives remain paired with their preview copy.
/// No local entry implies a verified advertiser, price, discount or checkout.
abstract final class DashboardCampaigns {
  static const wheyTop = DashboardCampaign(
    id: 'whey-top-25',
    advertiserId: 'milk-yogurt-creative',
    placementId: 'member-header-protein',
    brand: 'Milk & Yogurt',
    headline: 'Protein',
    offer: 'CREATIVE PREVIEW',
    cta: 'PREVIEW',
    asset: 'assets/material_pack/inbox/PulseVault/52cb1dac8969e636c0f01aae7fbc8aae.png',
    surface: MemberTheme.surface,
    accent: MemberTheme.emerald,
    accentText: MemberTheme.ink,
  );

  static const protinexAttendance = DashboardCampaign(
    id: 'protinex-attendance-10',
    advertiserId: 'protinex',
    placementId: 'kpi-attendance-protinex',
    brand: 'Protinex',
    headline: 'Protein',
    offer: 'PRODUCT PREVIEW',
    cta: 'PREVIEW',
    asset: 'assets/material_pack/inbox/PulseVault/28_protinex_tub.webp',
    surface: MemberTheme.mint,
    accent: MemberTheme.emerald,
    accentText: MemberTheme.forestInk,
  );

  static const creatineWorkout = DashboardCampaign(
    id: 'creatine-workout-15',
    advertiserId: 'creatine-partner',
    placementId: 'kpi-workout-creatine',
    brand: 'Creatine',
    headline: 'Creatine',
    offer: 'PRODUCT PREVIEW',
    cta: 'PREVIEW',
    asset: 'assets/material_pack/inbox/PulseVault/06_creatine_tub.webp',
    surface: MemberTheme.lavender,
    accent: MemberTheme.holiday,
    accentText: Colors.white,
  );

  static const sbiPayment = DashboardCampaign(
    id: 'sbi-payment-5',
    advertiserId: 'sbi-bank',
    placementId: 'kpi-payment-sbi',
    brand: 'SBI',
    headline: 'SBI',
    offer: 'PAYMENT PREVIEW',
    cta: 'PREVIEW',
    asset: 'assets/material_pack/inbox/PulseVault/29_sbi_payment_card_graphic.webp',
    surface: Color(0xFFEEF0F4),
    accent: Color(0xFF1769C2),
    accentText: Colors.white,
  );

  static const fatLossBody = DashboardCampaign(
    id: 'fat-loss-body-20',
    advertiserId: 'fat-loss-partner',
    placementId: 'kpi-body-fat-loss',
    brand: 'Fat Loss',
    headline: 'Fat Loss',
    offer: 'PRODUCT PREVIEW',
    cta: 'PREVIEW',
    asset: 'assets/material_pack/inbox/PulseVault/fat_loss_support_tub.png',
    surface: Color(0xFFD9EFE3),
    accent: Color(0xFF159B52),
    accentText: Colors.white,
  );

  static const berryCampaign = DashboardCampaign(
    id: 'berry-ice-pop-preview',
    advertiserId: 'owner-berry-creative',
    placementId: 'attendance-header-berry',
    brand: 'Berry',
    headline: 'Berry Ice Pop',
    offer: 'CAMPAIGN PREVIEW',
    cta: 'PREVIEW',
    asset: 'assets/material_pack/inbox/PulseVault/911f33165553cef3f9023193cebed6f8.png',
    surface: Color(0xFFFCE8F1),
    accent: Color(0xFF9C245F),
    accentText: Color(0xFF381B2B),
  );

  static const iceCreamTreat = DashboardCampaign(
    id: 'ice-cream-preview',
    advertiserId: 'owner-ice-cream-creative',
    placementId: 'attendance-recovery-creative',
    brand: 'Ice Cream',
    headline: 'Ice Cream Treat',
    offer: 'CAMPAIGN PREVIEW',
    cta: 'PREVIEW',
    asset: 'assets/material_pack/inbox/PulseVault/4b2a51b2e5e9e1743556f01f96041a2e (1).png',
    surface: Color(0xFFFFEAF1),
    accent: Color(0xFFD33C7D),
    accentText: Color(0xFF3A1727),
  );

  static const legendMembership = DashboardCampaign(
    id: 'legend-membership-preview',
    advertiserId: 'owner-legend-membership-creative',
    placementId: 'attendance-calendar-legend',
    brand: 'Legend',
    headline: 'Membership',
    offer: 'DESIGN PREVIEW',
    cta: 'PREVIEW',
    asset: 'assets/material_pack/inbox/PulseVault/IMG-20260606-WA0006(1).png',
    surface: Color(0xFF151D10),
    accent: Color(0xFFA8E92B),
    accentText: Colors.white,
  );

  static const placements = <DashboardCampaign>[
    wheyTop,
    protinexAttendance,
    creatineWorkout,
    sbiPayment,
    fatLossBody,
    berryCampaign,
    iceCreamTreat,
    legendMembership,
  ];

  static bool get hasUniqueCampaignIds =>
      placements.map((campaign) => campaign.id).toSet().length == placements.length;

  static bool get hasUniqueAdvertisers =>
      placements.map((campaign) => campaign.advertiserId).toSet().length == placements.length;

  static bool get hasUniquePlacementIds =>
      placements.map((campaign) => campaign.placementId).toSet().length == placements.length;
}
