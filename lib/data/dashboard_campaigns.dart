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
    this.thumbAsset,
    this.shellAsset,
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
  final String? thumbAsset;
  final String? shellAsset;
  final IconData? fallbackIcon;
}

/// Centralized dynamic header, activity, freeze, and ad configuration.
/// Updating any value here dynamically updates the member dashboard UI.
@immutable
class DashboardHeaderConfig {
  const DashboardHeaderConfig({
    this.brandPrimary = 'BAD ',
    this.brandAccent = 'GYM',
    this.brandSubtitle = 'Member Intelligence',
    this.activityLabel = 'Check-out',
    this.activityTime = 'Today, 7:45 PM',
    this.freezeTitle = 'Plan Paused',
    this.freezeSubtitle = 'Resume Anytime • 7d',
    this.freezeDateRange = '20 Dec – 26 Dec',
    this.freezeDaysLeft = '7 Days Left',
  });

  final String brandPrimary;
  final String brandAccent;
  final String brandSubtitle;
  final String activityLabel;
  final String activityTime;
  final String freezeTitle;
  final String freezeSubtitle;
  final String freezeDateRange;
  final String freezeDaysLeft;

  static const defaultConfig = DashboardHeaderConfig();
}

@immutable
class BottomPromoSlide {
  const BottomPromoSlide({
    required this.id,
    required this.brand,
    required this.title,
    required this.features,
    required this.badgeTop,
    required this.badgeValue,
    required this.badgeBottom,
    required this.ctaLabel,
    required this.campaign,
    this.backgroundAsset = 'assets/material_pack/inbox/PulseVault/whey_gold_emerald_banner_shell.png',
  });

  final String id;
  final String brand;
  final String title;
  final List<String> features;
  final String badgeTop;
  final String badgeValue;
  final String badgeBottom;
  final String ctaLabel;
  final DashboardCampaign campaign;
  final String backgroundAsset;
}

/// Owner-supplied campaign creatives remain paired with their preview copy.
/// No local entry implies a verified advertiser, price, discount or checkout.
abstract final class DashboardCampaigns {
  static const wheyTop = DashboardCampaign(
    id: 'muscleblaze-creatine-25',
    advertiserId: 'muscleblaze-partner',
    placementId: 'member-header-muscleblaze',
    brand: 'MUSCLEBLAZE®',
    headline: 'WHEY PROTEIN',
    offer: 'FLAT 20% OFF',
    cta: 'Shop Now',
    asset: 'assets/material_pack/inbox/PulseVault/mb_whey_leaves_cutout.png',
    surface: Color(0xFF143C66),
    accent: Color(0xFFFFDE17),
    accentText: Color(0xFF101318),
  );

  static const protinexAttendance = DashboardCampaign(
    id: 'protinex-attendance-10',
    advertiserId: 'protein-partner',
    placementId: 'kpi-attendance-protein',
    brand: 'GNC Hydration',
    headline: 'GNC Hydration',
    offer: 'Up to 20% OFF',
    cta: 'GNC Hydration · 20% OFF',
    asset: 'assets/material_pack/inbox/PulseVault/mb_whey_leaves_cutout.png',
    shellAsset: 'assets/material_pack/inbox/PulseVault/kpi_whey_glass_card.png',
    thumbAsset:
        'assets/material_pack/inbox/PulseVault/whey_chocolate_tub_cutout.png',
    surface: Color(0xFF0E9F43),
    accent: Color(0xFF045620),
    accentText: Colors.white,
  );

  static const creatineWorkout = DashboardCampaign(
    id: 'creatine-workout-15',
    advertiserId: 'creatine-partner',
    placementId: 'kpi-workout-creatine',
    brand: 'Creatine Boost',
    headline: 'Creatine Boost',
    offer: 'Up to 30% OFF',
    cta: 'Creatine Boost · 30% OFF',
    asset:
        'assets/material_pack/inbox/PulseVault/mb_creatine_dumbbell_cutout.png',
    shellAsset:
        'assets/material_pack/inbox/PulseVault/kpi_creatine_glass_card.png',
    thumbAsset:
        'assets/material_pack/inbox/PulseVault/mb_creatine_tub_cutout.png',
    surface: Color(0xFF7B1BF0),
    accent: Color(0xFF3E0494),
    accentText: Colors.white,
  );

  static const sbiPayment = DashboardCampaign(
    id: 'sbi-payment-5',
    advertiserId: 'sbi-bank',
    placementId: 'kpi-payment-sbi',
    brand: 'Any UPI Payment',
    headline: 'Any UPI Payment',
    offer: 'Get 10% Cashback',
    cta: 'Any UPI Payment · 10% Cashback',
    asset: 'assets/material_pack/inbox/PulseVault/upi_phone_coins_cutout.png',
    shellAsset:
        'assets/material_pack/inbox/PulseVault/kpi_payment_glass_card.png',
    surface: Color(0xFF1D85FA),
    accent: Color(0xFF0646BA),
    accentText: Colors.white,
  );

  static const fatLossBody = DashboardCampaign(
    id: 'fat-loss-body-20',
    advertiserId: 'fat-loss-partner',
    placementId: 'kpi-body-fat-loss',
    brand: 'Manage Weight',
    headline: 'Manage Weight',
    offer: 'with Oziva',
    cta: 'Manage Weight with Oziva',
    asset: 'assets/material_pack/inbox/PulseVault/oziva_fat_loss_cutout_v2.png',
    shellAsset: 'assets/material_pack/inbox/PulseVault/kpi_body_glass_card.png',
    thumbAsset:
        'assets/material_pack/inbox/PulseVault/oziva_fat_loss_tub_cutout.png',
    surface: Color(0xFF0E9F43),
    accent: Color(0xFF045620),
    accentText: Colors.white,
  );

  static const bottomPromoSlides = <BottomPromoSlide>[
    BottomPromoSlide(
      id: 'mb-whey-20',
      brand: 'MUSCLEBLAZE®',
      title: 'WHEY PROTEIN',
      features: ['24g Protein', '5.5g BCAA', 'Low Sugar'],
      badgeTop: 'FLAT',
      badgeValue: '20%',
      badgeBottom: 'OFF',
      ctaLabel: 'Shop Now',
      campaign: wheyTop,
    ),
    BottomPromoSlide(
      id: 'mb-creatine-25',
      brand: 'MUSCLEBLAZE®',
      title: 'CREATINE PRO',
      features: ['3g Creatine', 'Lab Tested', 'Pure Strength'],
      badgeTop: 'UP TO',
      badgeValue: '25%',
      badgeBottom: 'OFF',
      ctaLabel: 'Grab Deal',
      campaign: creatineWorkout,
    ),
    BottomPromoSlide(
      id: 'oziva-lean-20',
      brand: 'OZIVA®',
      title: 'FAT LOSS SUPPORT',
      features: ['Plant Active', 'Metabolism', 'Zero Sugar'],
      badgeTop: 'SAVE',
      badgeValue: '20%',
      badgeBottom: 'OFF',
      ctaLabel: 'Explore',
      campaign: fatLossBody,
    ),
  ];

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
    brand: 'Berry Treat',
    headline: 'Blackberry Frozen Bar',
    offer: 'Up to 25% OFF',
    cta: 'PREVIEW',
    asset:
        'assets/material_pack/inbox/PulseVault/berry_frozen_treat_cutout.png',
    surface: Color(0xFF6B1E6E),
    accent: Color(0xFF48104B),
    accentText: Colors.white,
  );

  static const hydration7up = DashboardCampaign(
    id: '7up-hydration-zone',
    advertiserId: '7up-hydration-partner',
    placementId: 'attendance-hydration-7up',
    brand: '7UP Chill',
    headline: 'Cooling Lemon Refresh',
    offer: 'Up to 35% OFF',
    cta: 'PREVIEW',
    asset:
        'assets/material_pack/inbox/PulseVault/hydration_7up_camel_cutout.png',
    surface: Color(0xFF0B8642),
    accent: Color(0xFF06592B),
    accentText: Colors.white,
  );

  static const litchiDrink = DashboardCampaign(
    id: 'morton-litchi-drink',
    advertiserId: 'morton-beverage-partner',
    placementId: 'recovery-litchi-drink',
    brand: 'MORTON',
    headline: 'Litchi Vitamin Refresh',
    offer: 'Flat 25% OFF',
    cta: 'PREVIEW',
    asset:
        'assets/material_pack/inbox/PulseVault/litchi_drink_camel_cutout.png',
    surface: Color(0xFFC83462),
    accent: Color(0xFF8C1D42),
    accentText: Colors.white,
  );

  static const proteinYogurt = DashboardCampaign(
    id: 'protein-yogurt-shake',
    advertiserId: 'protein-yogurt-partner',
    placementId: 'body-protein-yogurt',
    brand: 'Protein Shake',
    headline: 'Blueberry Yogurt 24g',
    offer: 'Buy 2 Get 1',
    cta: 'PREVIEW',
    asset: 'assets/material_pack/inbox/PulseVault/protein_yogurt_bottle_cutout.png',
    surface: Color(0xFF17448A),
    accent: Color(0xFF0C2A5C),
    accentText: Colors.white,
  );

  static const beautyGrooming = DashboardCampaign(
    id: 'glamour-salon-perks',
    advertiserId: 'glamour-salon-partner',
    placementId: 'member-beauty-grooming',
    brand: 'GLAMO',
    headline: 'Grooming & Spa Perks',
    offer: 'Up to 30% OFF',
    cta: 'PREVIEW',
    asset: 'assets/material_pack/inbox/PulseVault/beauty_grooming_partner_cutout.png',
    surface: Color(0xFFD95884),
    accent: Color(0xFFA03057),
    accentText: Colors.white,
  );

  static const gymSquad = DashboardCampaign(
    id: 'bad-gym-squad-pt',
    advertiserId: 'bad-gym-squad',
    placementId: 'workout-squad-training',
    brand: 'BAD GYM PRO',
    headline: 'All-Access Squad PT',
    offer: 'Flat 20% OFF',
    cta: 'PREVIEW',
    asset:
        'assets/material_pack/inbox/PulseVault/gym_athletes_squad_cutout.png',
    surface: Color(0xFF3E189C),
    accent: Color(0xFF210862),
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
    surface: Color(0xFF14793B),
    accent: Color(0xFF0A5526),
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

  static const gymIntelligenceShowcase = DashboardCampaign(
    id: 'bad-gym-intelligence-banner',
    advertiserId: 'bad-gym-intelligence-hub',
    placementId: 'showcase-intelligence-banner',
    brand: 'BAD GYM',
    headline: 'Track • Train • Pay • Transform',
    offer: 'Member Intelligence',
    cta: 'EXPLORE',
    asset: 'assets/material_pack/inbox/PulseVault/bad_gym_intelligence_banner_bg.png',
    surface: Color(0xFF0B8A3E),
    accent: Color(0xFF065626),
    accentText: Colors.white,
  );

  static const exclusiveMuscleblazeOffer = DashboardCampaign(
    id: 'exclusive-creatine-pro-30',
    advertiserId: 'exclusive-muscleblaze-partner',
    placementId: 'showcase-exclusive-offer',
    brand: 'MUSCLEBLAZE®',
    headline: 'CREATINE PRO',
    offer: 'UP TO 30% OFF',
    cta: 'CLAIM >',
    asset: 'assets/material_pack/inbox/PulseVault/exclusive_offers_purple_banner_bg.png',
    thumbAsset:
        'assets/material_pack/inbox/PulseVault/mb_creatine_tub_cutout.png',
    surface: Color(0xFF6A11CB),
    accent: Color(0xFF420696),
    accentText: Colors.white,
  );

  static const shakerRenewalPromo = DashboardCampaign(
    id: 'mb-shaker-renewal-15',
    advertiserId: 'muscleblaze-shaker-partner',
    placementId: 'payment-banner-shaker',
    brand: 'MUSCLEBLAZE®',
    headline: '15% OFF on Renewal',
    offer: '15% OFF',
    cta: 'Pay Now & Get 15% OFF',
    asset: 'assets/material_pack/inbox/PulseVault/payment_due_shaker_banner_shell.png',
    surface: Color(0xFFDF183E),
    accent: Color(0xFF9F0A22),
    accentText: Colors.white,
  );

  static const placements = <DashboardCampaign>[
    wheyTop,
    protinexAttendance,
    creatineWorkout,
    sbiPayment,
    fatLossBody,
    shakerRenewalPromo,
    berryCampaign,
    iceCreamTreat,
    legendMembership,
    shakerAccessories,
    trainingGear,
    wheyRecovery,
    bottomGroceryPreview,
    hydration7up,
    litchiDrink,
    proteinYogurt,
    beautyGrooming,
    gymSquad,
    gymIntelligenceShowcase,
    exclusiveMuscleblazeOffer,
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
