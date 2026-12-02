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
    id: 'flipkart-big-billion-60',
    advertiserId: 'flipkart-partner',
    placementId: 'member-header-flipkart',
    brand: 'Flipkart',
    headline: 'Big Billion Days',
    offer: 'Up to 60% OFF',
    cta: 'Up to 60% OFF',
    asset:
        'assets/material_pack/inbox/PulseVault/flipkart_tech_bundle_cutout.png',
    surface: Color(0xFF0B65E0),
    accent: Color(0xFFFFD926),
    accentText: Color(0xFF131318),
  );

  static const protinexAttendance = DashboardCampaign(
    id: 'protinex-attendance-10',
    advertiserId: 'protein-partner',
    placementId: 'kpi-attendance-protein',
    brand: 'Protein',
    headline: 'Protein 10% OFF',
    offer: '10% OFF',
    cta: '10% OFF',
    asset: 'assets/material_pack/inbox/PulseVault/01_member_bodybuilder.webp',
    surface: Color(0xFF0A6B29),
    accent: Color(0xFF074F1E),
    accentText: Colors.white,
  );

  static const creatineWorkout = DashboardCampaign(
    id: 'creatine-workout-15',
    advertiserId: 'creatine-partner',
    placementId: 'kpi-workout-creatine',
    brand: 'Creatine',
    headline: 'Creatine 15% OFF',
    offer: '15% OFF',
    cta: '15% OFF',
    asset: 'assets/material_pack/inbox/PulseVault/06_creatine_tub.webp',
    surface: Color(0xFF4B06A8),
    accent: Color(0xFF35037A),
    accentText: Colors.white,
  );

  static const sbiPayment = DashboardCampaign(
    id: 'sbi-payment-5',
    advertiserId: 'sbi-bank',
    placementId: 'kpi-payment-sbi',
    brand: 'Get',
    headline: 'Get 5% OFF >',
    offer: '5% OFF',
    cta: '5% OFF >',
    asset: 'assets/material_pack/inbox/PulseVault/29_sbi_payment_card_graphic.webp',
    surface: Color(0xFF0B4DB2),
    accent: Color(0xFF073682),
    accentText: Colors.white,
  );

  static const fatLossBody = DashboardCampaign(
    id: 'fat-loss-body-20',
    advertiserId: 'fat-loss-partner',
    placementId: 'kpi-body-fat-loss',
    brand: 'Fat Loss',
    headline: 'Fat Loss 20% OFF',
    offer: '20% OFF',
    cta: '20% OFF',
    asset: 'assets/material_pack/inbox/PulseVault/04_fat_loss_support_tub_cutout.png',
    surface: Color(0xFF0B6C2E),
    accent: Color(0xFF074D20),
    accentText: Colors.white,
  );

  static const berryCampaign = DashboardCampaign(
    id: 'amazon-fitness-50',
    advertiserId: 'amazon-partner',
    placementId: 'attendance-header-amazon',
    brand: 'amazon',
    headline: 'Fitness Essentials',
    offer: 'Up to 50% OFF',
    cta: 'PREVIEW',
    asset: 'assets/material_pack/inbox/PulseVault/amazon_parcel_box_cutout.png',
    surface: Color(0xFF0B2848),
    accent: Color(0xFFD9162C),
    accentText: Colors.white,
  );

  static const iceCreamTreat = DashboardCampaign(
    id: 'ice-cream-preview',
    advertiserId: 'owner-ice-cream-creative',
    placementId: 'attendance-recovery-creative',
    brand: 'Ice Cream',
    headline: 'Ice Cream Treat',
    offer: 'CAMPAIGN PREVIEW',
    cta: 'PREVIEW',
    asset: 'assets/material_pack/inbox/PulseVault/ice_cream_treat_campaign.png',
    surface: Color(0xFFF6ECFF),
    accent: Color(0xFF15497A),
    accentText: Colors.white,
  );

  static const legendMembership = DashboardCampaign(
    id: 'legend-membership-preview',
    advertiserId: 'owner-legend-membership-creative',
    placementId: 'attendance-calendar-legend',
    brand: 'Legend',
    headline: 'Membership',
    offer: 'DESIGN PREVIEW',
    cta: 'PREVIEW',
    asset:
        'assets/material_pack/inbox/PulseVault/legend_membership_campaign.png',
    surface: Color(0xFF151D10),
    accent: Color(0xFFA8E92B),
    accentText: Colors.white,
  );

  static const shakerAccessories = DashboardCampaign(
    id: 'shaker-accessories',
    advertiserId: 'owner-shaker-source',
    placementId: 'shop-accessories',
    brand: 'Accessories',
    headline: 'Shaker bottle',
    offer: 'UP TO 20% OFF',
    cta: 'PREVIEW',
    asset: 'assets/material_pack/inbox/PulseVault/04_purple_shaker.webp',
    surface: MemberTheme.lavender,
    accent: Color(0xFF3E189C),
    accentText: Colors.white,
    fallbackIcon: Icons.local_drink_outlined,
  );

  static const trainingGear = DashboardCampaign(
    id: 'training-gear',
    advertiserId: 'owner-training-gear',
    placementId: 'shop-training-gear',
    brand: 'Train More',
    headline: 'Get 15% OFF',
    offer: 'Get 15% OFF',
    cta: 'Get 15% OFF',
    asset:
        'assets/material_pack/inbox/PulseVault/27_dumbbell_promo_graphic.webp',
    surface: Color(0xFF214C9E),
    accent: Color(0xFF0D2C6B),
    accentText: Colors.white,
    fallbackIcon: Icons.fitness_center_rounded,
  );

  static const wheyRecovery = DashboardCampaign(
    id: 'zomato-healthy-meals-40',
    advertiserId: 'zomato-partner',
    placementId: 'attendance-zomato-meals',
    brand: 'zomato',
    headline: 'Healthy Meals',
    offer: 'Up to 40% OFF',
    cta: 'PREVIEW',
    asset: 'assets/material_pack/inbox/PulseVault/zomato_healthy_meal_bowl_cutout.png',
    surface: Color(0xFFDF2030),
    accent: Color(0xFFD9162C),
    accentText: Colors.white,
  );

  static const bottomGroceryPreview = DashboardCampaign(
    id: 'blinkit-bottom-preview',
    advertiserId: 'healthy-protein-partner',
    placementId: 'dashboard-bottom-protein',
    brand: 'Healthy Protein',
    headline: 'Active Life',
    offer: 'PRODUCT PREVIEW',
    cta: 'PREVIEW',
    asset: 'assets/material_pack/inbox/PulseVault/brown_eggs_carton_cutout.png',
    surface: Color(0xFFEFF4FF),
    accent: MemberTheme.skyInk,
    accentText: Colors.white,
    fallbackIcon: Icons.egg_outlined,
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
    shakerAccessories,
    trainingGear,
    wheyRecovery,
    bottomGroceryPreview,
  ];

  static bool get hasUniqueCampaignIds =>
      placements.map((campaign) => campaign.id).toSet().length ==
      placements.length;

  static bool get hasUniqueAdvertisers =>
      placements.map((campaign) => campaign.advertiserId).toSet().length ==
      placements.length;

  static bool get hasUniquePlacementIds =>
      placements.map((campaign) => campaign.placementId).toSet().length ==
      placements.length;
}
