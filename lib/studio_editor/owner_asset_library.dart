/// Owner asset pack — b101
///
/// Owner ne bola: "asset pack ke sabhi graphics analyse karo — kaun sa
/// image kis liye hai — aur Studio/database/memory mein daalo." Ye file
/// wahi catalogue hai: har asset ka purpose, category, best-fit
/// component aur native ratio. Studio tray isi se thumbnails ke neeche
/// label + "Best: component" hint dikhata hai, aur device asset pack
/// (`/sdcard/Download/BADGYM_ASSET_PACK_B101/`) ke `manifest.json` mein
/// yahi data export hota hai.
class OwnerAssetSpec {
  const OwnerAssetSpec({
    required this.asset,
    required this.name,
    required this.purpose,
    required this.category,
    required this.aspect,
    this.bestFor = const <String>[],
    this.tags = const <String>[],
  });

  /// Repo path (pubspec asset).
  final String asset;
  final String name;

  /// What the picture is for, in owner language.
  final String purpose;

  /// Banner / Frame / Character / Product / Texture.
  final String category;

  /// Native ratio "W:H" for stretch warnings.
  final String aspect;

  /// Component labels this picture is designed for.
  final List<String> bestFor;

  final List<String> tags;

  String get fileName => asset.split('/').last;

  bool matches(String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    return name.toLowerCase().contains(q) ||
        purpose.toLowerCase().contains(q) ||
        category.toLowerCase().contains(q) ||
        bestFor.any((t) => t.toLowerCase().contains(q)) ||
        tags.any((t) => t.toLowerCase().contains(q));
  }
}

const kOwnerAssetLibrary = <OwnerAssetSpec>[
  OwnerAssetSpec(
    asset:
        'assets/material_pack/inbox/PulseVault/ownerpack/red_gloss_tub_banner.png',
    name: 'Red Gloss Tub',
    purpose: 'Payment due banner — crimson gloss, tub right side',
    category: 'Banner',
    aspect: '4.8:1',
    bestFor: ['Pay+Promo'],
    tags: ['payment', 'due', 'banner', 'red', 'tub'],
  ),
  OwnerAssetSpec(
    asset:
        'assets/material_pack/inbox/PulseVault/ownerpack/red_green_payment_banner.png',
    name: 'Red Green Pay',
    purpose: 'Payment + promo split banner (pay left, offer right)',
    category: 'Banner',
    aspect: '3:1',
    bestFor: ['Pay+Promo'],
    tags: ['payment', 'promo', 'banner', 'split'],
  ),
  OwnerAssetSpec(
    asset:
        'assets/material_pack/inbox/PulseVault/ownerpack/purple_pill_dumbbell.png',
    name: 'Purple Pill',
    purpose: 'Check-in / Freeze pill shell with 3D dumbbell cutout',
    category: 'Frame',
    aspect: '3:1',
    bestFor: ['CheckIn', 'Freeze', 'TopActionRow'],
    tags: ['checkin', 'freeze', 'pill', 'purple', 'dumbbell'],
  ),
  OwnerAssetSpec(
    asset:
        'assets/material_pack/inbox/PulseVault/ownerpack/blue_purple_glass_banner.png',
    name: 'Glass Banner',
    purpose: 'Blue-purple glass ribbon for info / membership rows',
    category: 'Banner',
    aspect: '3.3:1',
    bestFor: ['Progress', 'Info', 'Pay+Promo'],
    tags: ['glass', 'blue', 'purple', 'ribbon'],
  ),
  OwnerAssetSpec(
    asset:
        'assets/material_pack/inbox/PulseVault/ownerpack/checkin_pill_popout.png',
    name: 'Check-in Popout',
    purpose: 'Fingerprint check-in hero cutout',
    category: 'Character',
    aspect: '2:1',
    bestFor: ['CheckIn'],
    tags: ['checkin', 'fingerprint', 'popout'],
  ),
  OwnerAssetSpec(
    asset:
        'assets/material_pack/inbox/PulseVault/ownerpack/fitness_athlete_female.png',
    name: 'Athlete Female',
    purpose: 'Athlete cutout for body / workout panels',
    category: 'Character',
    aspect: '0.64:1',
    bestFor: ['Portrait', 'Body', 'Workout'],
    tags: ['athlete', 'character', 'body', 'workout'],
  ),
  OwnerAssetSpec(
    asset:
        'assets/material_pack/inbox/PulseVault/ownerpack/blueberry_hydration_glass.png',
    name: 'Hydration Glass',
    purpose: 'Blueberry hydration product shot (water metric)',
    category: 'Product',
    aspect: '0.7:1',
    bestFor: ['Body', 'Attend', 'PayKPI'],
    tags: ['water', 'hydration', 'product', 'blueberry'],
  ),
  OwnerAssetSpec(
    asset: 'assets/material_pack/inbox/PulseVault/mb_whey_leaves_cutout.png',
    name: 'MB Whey',
    purpose: 'Attendance tile protein tub with leaves',
    category: 'Product',
    aspect: '0.7:1',
    bestFor: ['Attend'],
    tags: ['whey', 'protein', 'attendance'],
  ),
  OwnerAssetSpec(
    asset: 'assets/material_pack/inbox/PulseVault/kpi_creatine_tall.png',
    name: 'Creatine Tall',
    purpose: 'Workout tile creatine tub',
    category: 'Product',
    aspect: '0.7:1',
    bestFor: ['Workout'],
    tags: ['creatine', 'workout', 'product'],
  ),
  OwnerAssetSpec(
    asset: 'assets/material_pack/inbox/PulseVault/kpi_camel_tall.png',
    name: 'Camel Hydration',
    purpose: 'Payment tile hydration mascot',
    category: 'Character',
    aspect: '0.7:1',
    bestFor: ['PayKPI'],
    tags: ['camel', 'hydration', 'payment'],
  ),
  OwnerAssetSpec(
    asset: 'assets/material_pack/inbox/PulseVault/kpi_fatloss_tall.png',
    name: 'Fat Loss Tub',
    purpose: 'Body tile fat-loss product',
    category: 'Product',
    aspect: '0.7:1',
    bestFor: ['Body'],
    tags: ['fatloss', 'body', 'product'],
  ),
  OwnerAssetSpec(
    asset: 'assets/material_pack/inbox/PulseVault/portrait_gold_plate_v2.png',
    name: 'Gold Plate',
    purpose: 'Member portrait gold ring backplate',
    category: 'Frame',
    aspect: '1:1',
    bestFor: ['Portrait'],
    tags: ['portrait', 'gold', 'ring', 'frame'],
  ),
  OwnerAssetSpec(
    asset: 'assets/material_pack/inbox/PulseVault/ashwani_hero_cutout.png',
    name: 'Hero Cutout',
    purpose: 'Member portrait cutout + urgent check-in hero',
    category: 'Character',
    aspect: '0.8:1',
    bestFor: ['Portrait', 'CheckIn'],
    tags: ['portrait', 'hero', 'character'],
  ),
  OwnerAssetSpec(
    asset:
        'assets/material_pack/inbox/PulseVault/checkin_emerald_biometric_clean.png',
    name: 'Emerald Biometric',
    purpose: 'Alternate green check-in shell art',
    category: 'Frame',
    aspect: '2:1',
    bestFor: ['CheckIn'],
    tags: ['checkin', 'biometric', 'green'],
  ),
  OwnerAssetSpec(
    asset:
        'assets/material_pack/inbox/PulseVault/freeze_ice_mountain_clean.png',
    name: 'Ice Mountain',
    purpose: 'Freeze shell ice-mountain art',
    category: 'Frame',
    aspect: '2:1',
    bestFor: ['Freeze'],
    tags: ['freeze', 'ice', 'mountain'],
  ),
  OwnerAssetSpec(
    asset: 'assets/material_pack/inbox/PulseVault/top_pass_glass_asset.png',
    name: 'Top Pass Glass',
    purpose: 'Membership pass glass shell',
    category: 'Frame',
    aspect: '1:1',
    bestFor: ['PassFrame'],
    tags: ['pass', 'glass', 'frame'],
  ),
  OwnerAssetSpec(
    asset:
        'assets/material_pack/inbox/PulseVault/spark_emerald_pass_tag_shell.png',
    name: 'Emerald Pass Tag',
    purpose: 'Spark plan hanging pass tag',
    category: 'Frame',
    aspect: '0.8:1',
    bestFor: ['Spark'],
    tags: ['spark', 'tag', 'pass'],
  ),
  OwnerAssetSpec(
    asset: 'assets/material_pack/inbox/PulseVault/upi_phone_coins_cutout.png',
    name: 'UPI Coins',
    purpose: 'Payment / store promo coins cutout',
    category: 'Product',
    aspect: '1:1',
    bestFor: ['PayKPI', 'Pay+Promo'],
    tags: ['upi', 'coins', 'payment'],
  ),
];

OwnerAssetSpec? ownerAssetFor(String assetPath) {
  for (final spec in kOwnerAssetLibrary) {
    if (spec.asset == assetPath) return spec;
  }
  return null;
}

bool isOwnerReferenceAsset(String assetPath) =>
    assetPath.contains('/owner_reference_batch/');

bool isExperimentalOwnerCutout(String assetPath) =>
    assetPath.contains('/owner_reference_batch/processed/') &&
    assetPath.endsWith('_experimental_cutout.png');

bool isVerifiedOwnerCutout(String assetPath) =>
    assetPath.contains('/owner_reference_batch/processed/') &&
    assetPath.endsWith('_cutout.png') &&
    !assetPath.endsWith('_experimental_cutout.png');

/// Owner-facing label used in the tray caption; unknown uploads fall back
/// to a humanised filename.
String ownerAssetLabel(String assetPath) {
  final spec = ownerAssetFor(assetPath);
  if (spec != null) return spec.name;
  if (isExperimentalOwnerCutout(assetPath)) {
    return '${assetPath.split('/').last.replaceFirst('_experimental_cutout.png', '')} · Experimental cutout';
  }
  if (isVerifiedOwnerCutout(assetPath)) {
    return '${assetPath.split('/').last.replaceFirst('_cutout.png', '')} · Verified cutout';
  }
  final name = assetPath.split('/').last;
  return name
      .replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '')
      .replaceAll('_', ' ')
      .replaceAll('-', ' ');
}

/// Assets sorted so the ones designed for [target] come first.
List<OwnerAssetSpec> ownerAssetsForTarget(String? target) {
  if (target == null || target.isEmpty) return kOwnerAssetLibrary;
  final hits = kOwnerAssetLibrary
      .where((spec) => spec.bestFor.contains(target))
      .toList();
  final rest = kOwnerAssetLibrary
      .where((spec) => !spec.bestFor.contains(target))
      .toList();
  return <OwnerAssetSpec>[...hits, ...rest];
}
