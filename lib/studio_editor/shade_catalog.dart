import 'studio_models.dart';

/// One editable visual-language preset per uploaded owner reference. The
/// dashboard layout stays stable; these tokens control its palette, surfaces,
/// borders, radius, typography mood and motion-ready backdrop treatment.
StudioDesignTheme _ownerReferenceTheme({
  required String name,
  required String asset,
  required int family,
}) {
  var top = 0xFFF5F8FF;
  var bottom = 0xFFDCE8FF;
  var primary = 0xFF2563EB;
  var secondary = 0xFF7C3AED;
  var badge = 0xFFB8D7FF;
  var cardTop = 0xFFFFFFFF;
  var cardBottom = 0xFFEAF2FF;
  var border = 0xFFB8D4F4;
  var railTop = 0xFF2563EB;
  var railBottom = 0xFF142A65;
  var railPillTop = 0xFF8BC4FF;
  var railPillBottom = 0xFF6D35D9;
  var railText = 0xFFFFFFFF;
  var activeText = 0xFF142A65;
  var workspace = 0xFFFFFFFF;
  var style = PosterStyleKind.neumorphIce;
  var font = 'PlusJakartaSans';
  var dark = false;
  var neumorph = true;
  var arch = false;
  var curve = false;
  var surface = StudioSurfaceStyle.glass;
  var borderMode = StudioBorderStyle.glassRim;
  var textEffect = StudioTextEffectMode.flat;
  final motion = switch (family) {
    1 => StudioThemeMotionPreset.parallaxSweep,
    2 => StudioThemeMotionPreset.floatY,
    3 => StudioThemeMotionPreset.ribbonDrift,
    4 => StudioThemeMotionPreset.glowPulse,
    5 => StudioThemeMotionPreset.floatY,
    6 => StudioThemeMotionPreset.productReveal,
    7 => StudioThemeMotionPreset.arcGlow,
    8 => StudioThemeMotionPreset.ribbonDrift,
    9 => StudioThemeMotionPreset.parallaxSweep,
    _ => StudioThemeMotionPreset.floatY,
  };
  final fileName = asset.split('/').last;
  const cutoutIds = <String>{
    'owner_ref_batch_1000338103_1798033625338.png',
    'owner_ref_batch_1000338918_1798042150756.png',
    'owner_ref_batch_1000339424_1798041799354.png',
    'owner_ref_batch_1000339439_1798041799027.png',
    'owner_ref_batch_1000339440_1798041799146.png',
    'owner_ref_batch_1000339443_1798041799088.png',
    'owner_ref_batch_1000339444_1798041799178.png',
    'owner_ref_batch_1000339445_1798041799204.png',
    'owner_ref_batch_1000339446_1798041799228.png',
  };
  final cutout = cutoutIds.contains(fileName)
      ? 'assets/material_pack/inbox/PulseVault/owner_reference_batch/processed/${fileName.replaceFirst(RegExp(r'\.[^.]+$'), '')}_cutout.png'
      : null;

  switch (family) {
    case 1: // midnight navy, cyan, violet and magenta arcs
      top = 0xFF050B2A;
      bottom = 0xFF4A087A;
      primary = 0xFF22D3EE;
      secondary = 0xFFE900FF;
      badge = 0xFF6D5DFB;
      cardTop = 0xFF15224D;
      cardBottom = 0xFF0A1230;
      border = 0xFF24D7FF;
      railTop = 0xFF111D50;
      railBottom = 0xFF050817;
      railPillTop = 0xFF27D8FF;
      railPillBottom = 0xFF7136FF;
      railText = 0xFFEAF7FF;
      activeText = 0xFF071027;
      workspace = 0xFF0B1534;
      style = PosterStyleKind.cosmicNeonGlass;
      font = 'SpaceGrotesk';
      dark = true;
      neumorph = false;
      arch = true;
      curve = true;
      surface = StudioSurfaceStyle.glossPlate;
      borderMode = StudioBorderStyle.dualUnderGlow;
      textEffect = StudioTextEffectMode.neonGlow;
    case 2: // lavender nutrition and soft product ads
      top = 0xFFDCC5E8;
      bottom = 0xFF858CEB;
      primary = 0xFF54238F;
      secondary = 0xFF9B7BEA;
      badge = 0xFFB9E94D;
      cardBottom = 0xFFEBDDF5;
      border = 0xFFC7A7DE;
      railTop = 0xFF5B2A91;
      railBottom = 0xFF32144F;
      railPillTop = 0xFFC5F27D;
      railPillBottom = 0xFF81C934;
      activeText = 0xFF32144F;
      style = PosterStyleKind.pastelClay;
      font = 'Poppins';
      arch = true;
      borderMode = StudioBorderStyle.gradient;
    case 3: // citrus, fruit, seasonal and warm editorial bands
      top = 0xFFFFE4A5;
      bottom = 0xFFFF7A18;
      primary = 0xFFE34878;
      secondary = 0xFF5CAC45;
      badge = 0xFFFFA219;
      cardBottom = 0xFFFFE7D0;
      border = 0xFFFFAA4A;
      railTop = 0xFFE34878;
      railBottom = 0xFF9C2D59;
      railPillTop = 0xFFFFD23F;
      railPillBottom = 0xFFFF8A21;
      activeText = 0xFF70213C;
      style = PosterStyleKind.twinGlossPlates;
      font = 'Outfit';
      curve = true;
      surface = StudioSurfaceStyle.glossPlate;
      borderMode = StudioBorderStyle.gradient;
    case 4: // charcoal panels, lime edge-light and neon controls
      top = 0xFF11151D;
      bottom = 0xFF242B35;
      primary = 0xFFB7FF00;
      secondary = 0xFF00E5FF;
      badge = 0xFFFF4B00;
      cardTop = 0xFF303742;
      cardBottom = 0xFF171C24;
      border = 0xFF5D6B78;
      railTop = 0xFF1D252E;
      railBottom = 0xFF0B0E13;
      railPillTop = 0xFFB7FF00;
      railPillBottom = 0xFF00D8FF;
      railText = 0xFFE7EEF5;
      activeText = 0xFF11151D;
      workspace = 0xFF1A2028;
      style = PosterStyleKind.matteSlateGlow;
      font = 'SpaceGrotesk';
      dark = true;
      neumorph = false;
      borderMode = StudioBorderStyle.dualUnderGlow;
      textEffect = StudioTextEffectMode.neonGlow;
    case 5: // botanical greens, daisies and fresh organic surfaces
      top = 0xFFE5F6B5;
      bottom = 0xFF7CC52D;
      primary = 0xFF2D8E2F;
      secondary = 0xFFF2C900;
      badge = 0xFF9BE33E;
      cardBottom = 0xFFF0F9DA;
      border = 0xFFA9D66C;
      railTop = 0xFF4F9C2C;
      railBottom = 0xFF1E5D2A;
      railPillTop = 0xFFE8F95C;
      railPillBottom = 0xFF8EDB35;
      activeText = 0xFF214A24;
      style = PosterStyleKind.emeraldPearl;
      font = 'PlusJakartaSans';
    case 6: // petal pink, rose and beauty campaign language
      top = 0xFFFFD8EC;
      bottom = 0xFFF00086;
      primary = 0xFFD40073;
      secondary = 0xFFFF8EC8;
      badge = 0xFFFFC0E5;
      cardBottom = 0xFFFFEEF8;
      border = 0xFFFF9ED1;
      railTop = 0xFFDA197A;
      railBottom = 0xFF79104E;
      railPillTop = 0xFFFFB8E3;
      railPillBottom = 0xFFFF4AA8;
      activeText = 0xFF5F0A3F;
      style = PosterStyleKind.berryWave;
      font = 'Poppins';
    case 7: // white canvas, sapphire ribbon and gold keyline
      top = 0xFFFFFFFF;
      bottom = 0xFFE8F0FB;
      primary = 0xFF0B4EA2;
      secondary = 0xFF1B78D0;
      badge = 0xFFD9A72C;
      cardBottom = 0xFFF3F7FC;
      border = 0xFFD9A72C;
      railTop = 0xFF0B4EA2;
      railBottom = 0xFF062B62;
      railPillTop = 0xFFE8C456;
      railPillBottom = 0xFFC79520;
      activeText = 0xFF062B62;
      style = PosterStyleKind.creamTeal;
      font = 'Sora';
      arch = true;
      borderMode = StudioBorderStyle.gradient;
      textEffect = StudioTextEffectMode.metallic;
    case 8: // hot magenta, white inset and editorial gold rim
      top = 0xFFFFF8FD;
      bottom = 0xFFFF0099;
      primary = 0xFFE60087;
      secondary = 0xFF9B2B9E;
      badge = 0xFFE5B83F;
      cardBottom = 0xFFFFE8F6;
      border = 0xFFE5B83F;
      railTop = 0xFFE60087;
      railBottom = 0xFF6A084F;
      railPillTop = 0xFFFFD06D;
      railPillBottom = 0xFFE09B21;
      activeText = 0xFF650543;
      style = PosterStyleKind.rubyArch;
      font = 'SpaceGrotesk';
      arch = true;
      borderMode = StudioBorderStyle.gradient;
      textEffect = StudioTextEffectMode.metallic;
    case 9: // grape splash, lilac field and rich purple product focus
      top = 0xFFF0E9FF;
      bottom = 0xFFD8C4F1;
      primary = 0xFF5B1A9B;
      secondary = 0xFF9C4DCC;
      badge = 0xFFD8B7FF;
      cardBottom = 0xFFF3E8FF;
      border = 0xFFB98ADE;
      railTop = 0xFF60208D;
      railBottom = 0xFF2E1149;
      railPillTop = 0xFFD9A6FF;
      railPillBottom = 0xFF9B4CCC;
      activeText = 0xFF2E1149;
      style = PosterStyleKind.berryWave;
      font = 'Poppins';
  }
  return StudioDesignTheme(
    name: name,
    referenceAsset: asset,
    subtitle: 'One-image owner visual language · editable dashboard preset',
    styleKind: style,
    tokenSetName: name,
    canvasTop: top,
    canvasBottom: bottom,
    accentPrimary: primary,
    accentSecondary: secondary,
    accentBadge: badge,
    cardSurfaceTop: cardTop,
    cardSurfaceBottom: cardBottom,
    cardBorder: border,
    topLeftPillColors: [primary, secondary],
    topRightPillColors: [badge, cardBottom],
    topRightPillDarkText: !dark,
    kpiColors: [cardBottom, badge, top, bottom],
    pedestalColor: primary,
    railTop: railTop,
    railBottom: railBottom,
    railPillTop: railPillTop,
    railPillBottom: railPillBottom,
    railText: railText,
    railActiveText: activeText,
    workspaceSurface: workspace,
    workspaceBorder: border,
    isDarkPassCard: dark,
    isDarkKpiCard: dark,
    useNeumorph: neumorph,
    usePosterArch: arch,
    useSCurve: curve,
    frameColor: secondary,
    fontFamily: font,
    radiusDelta: family == 6 || family == 8 ? 5.0 : 3.0,
    surfaceStyle: surface,
    borderStyle: borderMode,
    textEffectMode: textEffect,
    curveSwing: curve ? 0.32 : 0.0,
    rimGlowIntensity: dark ? 1.0 : 0.85,
    glossSheenIntensity: family == 3 || family == 4 ? 0.8 : 0.45,
    foregroundAsset: cutout,
    motionPreset: motion,
    assetKind: cutout == null ? 'background-texture' : 'transparent-cutout',
  );
}

/// A single numbered color shade extracted from the owner's 10 reference
/// shade charts (Green, Gold, Red, Strawberry, Halloween, Candy, Cool Water,
/// Blue, Pastel, Neon).
class StudioShade {
  const StudioShade({
    required this.number,
    required this.name,
    required this.hexValue,
  });

  final int number;
  final String name;
  final int hexValue;

  /// Two-digit index label matching the chart badges (`01` .. `30`).
  String get numberLabel => number.toString().padLeft(2, '0');

  /// Uppercase RGB hex string (`#RRGGBB`).
  String get hexCode =>
      '#${hexValue.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

  /// Display summary combining number, shade name, and hex code.
  String get fullLabel => '$numberLabel $name · $hexCode';
}

/// Auto-generated two-stop gradient pair curated for a shade family.
class StudioGradientPreset {
  const StudioGradientPreset({
    required this.name,
    required this.topHex,
    required this.bottomHex,
    required this.subtitle,
  });

  final String name;
  final int topHex;
  final int bottomHex;
  final String subtitle;
}

/// Named shade family holding all chart shades and matching 2-stop gradients.
class StudioShadeFamily {
  const StudioShadeFamily({
    required this.id,
    required this.title,
    required this.tagline,
    required this.badgeHex,
    required this.shades,
    required this.gradients,
  });

  final String id;
  final String title;
  final String tagline;
  final int badgeHex;
  final List<StudioShade> shades;
  final List<StudioGradientPreset> gradients;
}

/// Lookup result pairing a matched shade with its parent family title.
class StudioShadeMatch {
  const StudioShadeMatch({required this.familyTitle, required this.shade});

  final String familyTitle;
  final StudioShade shade;
}

/// Finds an exact 24-bit RGB match across all 260 catalog shades, if any.
StudioShadeMatch? findStudioShade(int? argb) {
  if (argb == null) return null;
  final targetRgb = argb & 0x00FFFFFF;
  for (final family in kStudioShadeFamilies) {
    for (final shade in family.shades) {
      if ((shade.hexValue & 0x00FFFFFF) == targetRgb) {
        return StudioShadeMatch(familyTitle: family.title, shade: shade);
      }
    }
  }
  return null;
}

/// Formats any color integer as `#RRGGBB`.
String formatColorHex(int argb) =>
    '#${argb.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

/// Complete 10-family / 260-shade catalog with auto-curated Silk, Pastel,
/// Velvet, Aqua, and Neon gradients.
const kStudioShadeFamilies = <StudioShadeFamily>[
  StudioShadeFamily(
    id: 'green',
    title: 'Green',
    tagline: '30 Shades of Green · Fresh, Calm, Classy',
    badgeHex: 0xFF046A38,
    shades: [
      StudioShade(number: 1, name: 'Deep Forest', hexValue: 0xFF013220),
      StudioShade(number: 2, name: 'Emerald Green', hexValue: 0xFF046A38),
      StudioShade(number: 3, name: 'Hunter Green', hexValue: 0xFF1B4D3E),
      StudioShade(number: 4, name: 'Pine Green', hexValue: 0xFF1F5D3A),
      StudioShade(number: 5, name: 'Bottle Green', hexValue: 0xFF0A3D2E),
      StudioShade(number: 6, name: 'Teal Green', hexValue: 0xFF006D5B),
      StudioShade(number: 7, name: 'Jade Green', hexValue: 0xFF00A86B),
      StudioShade(number: 8, name: 'Shamrock Green', hexValue: 0xFF009E60),
      StudioShade(number: 9, name: 'Kelly Green', hexValue: 0xFF4CBB17),
      StudioShade(number: 10, name: 'Lime Green', hexValue: 0xFF84CC16),
      StudioShade(number: 11, name: 'Apple Green', hexValue: 0xFF76B947),
      StudioShade(number: 12, name: 'Moss Green', hexValue: 0xFF6B8E23),
      StudioShade(number: 13, name: 'Olive Green', hexValue: 0xFF556B2F),
      StudioShade(number: 14, name: 'Army Green', hexValue: 0xFF4B5320),
      StudioShade(number: 15, name: 'Khaki Green', hexValue: 0xFFB7C197),
      StudioShade(number: 16, name: 'Sage Green', hexValue: 0xFF9CAF88),
      StudioShade(number: 17, name: 'Pistachio Green', hexValue: 0xFFB2C248),
      StudioShade(number: 18, name: 'Mint Green', hexValue: 0xFF98FF98),
      StudioShade(number: 19, name: 'Seafoam Green', hexValue: 0xFF93E9BE),
      StudioShade(number: 20, name: 'Celadon Green', hexValue: 0xFFBFD8B8),
      StudioShade(number: 21, name: 'Eucalyptus Green', hexValue: 0xFF70927C),
      StudioShade(number: 22, name: 'Willow Green', hexValue: 0xFFA3B18A),
      StudioShade(number: 23, name: 'Fern Green', hexValue: 0xFF4F7942),
      StudioShade(number: 24, name: 'Avocado Green', hexValue: 0xFF568203),
      StudioShade(number: 25, name: 'Chartreuse', hexValue: 0xFFDFFF00),
      StudioShade(number: 26, name: 'Parrot Green', hexValue: 0xFF7CFC00),
      StudioShade(number: 27, name: 'Spring Green', hexValue: 0xFF00FF7F),
      StudioShade(number: 28, name: 'Mint Leaf', hexValue: 0xFFC1E1C1),
      StudioShade(number: 29, name: 'Pale Green', hexValue: 0xFFD6EFD8),
      StudioShade(number: 30, name: 'Ivy Green', hexValue: 0xFF2E5D32),
    ],
    gradients: [
      StudioGradientPreset(
        name: 'Emerald Jade',
        topHex: 0xFF013220,
        bottomHex: 0xFF00A86B,
        subtitle: 'Deep Forest → Jade Green',
      ),
      StudioGradientPreset(
        name: 'Mint Seafoam',
        topHex: 0xFFD6EFD8,
        bottomHex: 0xFF93E9BE,
        subtitle: 'Pale Green → Seafoam Green',
      ),
      StudioGradientPreset(
        name: 'Lime Spring',
        topHex: 0xFF84CC16,
        bottomHex: 0xFF00FF7F,
        subtitle: 'Lime Green → Spring Green',
      ),
    ],
  ),
  StudioShadeFamily(
    id: 'gold',
    title: 'Gold',
    tagline: '10 Shades of Gold · Rich, Lustrous Silk',
    badgeHex: 0xFFC89B2B,
    shades: [
      StudioShade(number: 1, name: '24K Pure Gold', hexValue: 0xFFC89B2B),
      StudioShade(number: 2, name: 'Royal Amber Gold', hexValue: 0xFFB36F1A),
      StudioShade(number: 3, name: 'Antique Bronze', hexValue: 0xFF7E5C25),
      StudioShade(number: 4, name: 'Tuscan Sunset', hexValue: 0xFFD46F27),
      StudioShade(number: 5, name: 'Sandstone Gold', hexValue: 0xFFC7A267),
      StudioShade(number: 6, name: 'Champagne Gold', hexValue: 0xFFDEC6A2),
      StudioShade(number: 7, name: 'Rose Gold Tint', hexValue: 0xFFE4AE9B),
      StudioShade(number: 8, name: 'Satin Peach Gold', hexValue: 0xFFEDC1A9),
      StudioShade(number: 9, name: 'Creamy Palladium', hexValue: 0xFFE5DBD0),
      StudioShade(number: 10, name: 'Ivory Shimmer', hexValue: 0xFFF4EBD9),
    ],
    gradients: [
      StudioGradientPreset(
        name: '24K Champagne Silk',
        topHex: 0xFFC89B2B,
        bottomHex: 0xFFDEC6A2,
        subtitle: '24K Pure Gold → Champagne Gold',
      ),
      StudioGradientPreset(
        name: 'Rose Gold Shimmer',
        topHex: 0xFFE4AE9B,
        bottomHex: 0xFFF4EBD9,
        subtitle: 'Rose Gold Tint → Ivory Shimmer',
      ),
      StudioGradientPreset(
        name: 'Bronze Amber Velvet',
        topHex: 0xFF7E5C25,
        bottomHex: 0xFFD46F27,
        subtitle: 'Antique Bronze → Tuscan Sunset',
      ),
    ],
  ),
  StudioShadeFamily(
    id: 'red',
    title: 'Red',
    tagline: '30 Shades of Red · Bold, Velvet, Crimson',
    badgeHex: 0xFFD21404,
    shades: [
      StudioShade(number: 1, name: 'Cherry Red', hexValue: 0xFF990024),
      StudioShade(number: 2, name: 'Scarlet Red', hexValue: 0xFFD21404),
      StudioShade(number: 3, name: 'Crimson Red', hexValue: 0xFF9E1B32),
      StudioShade(number: 4, name: 'Wine Red', hexValue: 0xFF722F37),
      StudioShade(number: 5, name: 'Ruby Red', hexValue: 0xFF9B111E),
      StudioShade(number: 6, name: 'Burgundy', hexValue: 0xFF800020),
      StudioShade(number: 7, name: 'Maroon', hexValue: 0xFF5E0B15),
      StudioShade(number: 8, name: 'Brick Red', hexValue: 0xFFA42A04),
      StudioShade(number: 9, name: 'Garnet Red', hexValue: 0xFF731B26),
      StudioShade(number: 10, name: 'Cabernet', hexValue: 0xFF4C0612),
      StudioShade(number: 11, name: 'Rust Red', hexValue: 0xFFB7410E),
      StudioShade(number: 12, name: 'Tomato Red', hexValue: 0xFFE03C31),
      StudioShade(number: 13, name: 'Fire Red', hexValue: 0xFFCE2029),
      StudioShade(number: 14, name: 'Poppy Red', hexValue: 0xFFE31B23),
      StudioShade(number: 15, name: 'Candy Apple', hexValue: 0xFFD9081E),
      StudioShade(number: 16, name: 'Watermelon', hexValue: 0xFFFD4659),
      StudioShade(number: 17, name: 'Strawberry Red', hexValue: 0xFFC82838),
      StudioShade(number: 18, name: 'Coral Red', hexValue: 0xFFE24A42),
      StudioShade(number: 19, name: 'Rose Red', hexValue: 0xFFB5233E),
      StudioShade(number: 20, name: 'Pinkish Red', hexValue: 0xFFD6335C),
      StudioShade(number: 21, name: 'Raspberry', hexValue: 0xFFC21E56),
      StudioShade(number: 22, name: 'Cranberry', hexValue: 0xFF9D1D3B),
      StudioShade(number: 23, name: 'Blood Red', hexValue: 0xFF780606),
      StudioShade(number: 24, name: 'Venetian Red', hexValue: 0xFFA91D22),
      StudioShade(number: 25, name: 'Mahogany', hexValue: 0xFF4A1410),
      StudioShade(number: 26, name: 'Red Ochre', hexValue: 0xFF96281B),
      StudioShade(number: 27, name: 'Chili Red', hexValue: 0xFFC61A09),
      StudioShade(number: 28, name: 'Red Velvet', hexValue: 0xFFA10E25),
      StudioShade(number: 29, name: 'Saffron Red', hexValue: 0xFFD9381E),
      StudioShade(number: 30, name: 'Blushing Red', hexValue: 0xFFD95865),
    ],
    gradients: [
      StudioGradientPreset(
        name: 'Ruby Scarlet',
        topHex: 0xFF9B111E,
        bottomHex: 0xFFD21404,
        subtitle: 'Ruby Red → Scarlet Red',
      ),
      StudioGradientPreset(
        name: 'Cabernet Rose',
        topHex: 0xFF4C0612,
        bottomHex: 0xFFB5233E,
        subtitle: 'Cabernet → Rose Red',
      ),
      StudioGradientPreset(
        name: 'Coral Blushing',
        topHex: 0xFFFD4659,
        bottomHex: 0xFFD95865,
        subtitle: 'Watermelon → Blushing Red',
      ),
    ],
  ),
  StudioShadeFamily(
    id: 'strawberry',
    title: 'Strawberry',
    tagline: '10 Shades of Strawberry · Silk Berry Gradient',
    badgeHex: 0xFFD91D32,
    shades: [
      StudioShade(number: 1, name: 'Crimson Rose', hexValue: 0xFF6C0813),
      StudioShade(number: 2, name: 'Ruby Berry', hexValue: 0xFF920B1F),
      StudioShade(number: 3, name: 'Cherry Blossom', hexValue: 0xFFBD112B),
      StudioShade(number: 4, name: 'Strawberry Kiss', hexValue: 0xFFD91D32),
      StudioShade(number: 5, name: 'Watermelon Red', hexValue: 0xFFE3334B),
      StudioShade(number: 6, name: 'Rose Petal', hexValue: 0xFFDC455B),
      StudioShade(number: 7, name: 'Pomegranate', hexValue: 0xFFE86375),
      StudioShade(number: 8, name: 'Blooming Peony', hexValue: 0xFFEB7D90),
      StudioShade(number: 9, name: 'Lychee Blush', hexValue: 0xFFF2A4AF),
      StudioShade(number: 10, name: 'Blushing Apple', hexValue: 0xFFF7C4CD),
    ],
    gradients: [
      StudioGradientPreset(
        name: 'Strawberry Silk',
        topHex: 0xFF6C0813,
        bottomHex: 0xFFD91D32,
        subtitle: 'Crimson Rose → Strawberry Kiss',
      ),
      StudioGradientPreset(
        name: 'Peony Blush',
        topHex: 0xFFE86375,
        bottomHex: 0xFFF7C4CD,
        subtitle: 'Pomegranate → Blushing Apple',
      ),
      StudioGradientPreset(
        name: 'Berry Rose Petal',
        topHex: 0xFFBD112B,
        bottomHex: 0xFFEB7D90,
        subtitle: 'Cherry Blossom → Blooming Peony',
      ),
    ],
  ),
  StudioShadeFamily(
    id: 'halloween',
    title: 'Halloween',
    tagline: '30 Shades of Halloween · Spooky Velvet & Ember',
    badgeHex: 0xFFF97316,
    shades: [
      StudioShade(number: 1, name: 'Pumpkin Orange', hexValue: 0xFFF97316),
      StudioShade(number: 2, name: 'Ghost White', hexValue: 0xFFF3F4F6),
      StudioShade(number: 3, name: 'Witch Hat Black', hexValue: 0xFF17191C),
      StudioShade(number: 4, name: 'Spellbook Purple', hexValue: 0xFF581C87),
      StudioShade(number: 5, name: 'Blood Red', hexValue: 0xFF7F1D1D),
      StudioShade(number: 6, name: 'Potion Green', hexValue: 0xFF0E6F3A),
      StudioShade(number: 7, name: 'Candy Corn Orange', hexValue: 0xFFFB923C),
      StudioShade(number: 8, name: 'Skeleton Beige', hexValue: 0xFFD6C3A5),
      StudioShade(number: 9, name: 'Bat Grey', hexValue: 0xFF7A7F8A),
      StudioShade(number: 10, name: 'Vampire Wine', hexValue: 0xFF670C28),
      StudioShade(number: 11, name: 'Spider Black', hexValue: 0xFF121417),
      StudioShade(number: 12, name: 'Moonlight Silver', hexValue: 0xFFCBD5E1),
      StudioShade(number: 13, name: 'Autumn Brown', hexValue: 0xFF6E3F1D),
      StudioShade(number: 14, name: 'Eerie Teal', hexValue: 0xFF065F5B),
      StudioShade(number: 15, name: 'Midnight Navy', hexValue: 0xFF172554),
      StudioShade(number: 16, name: 'Haunted Lilac', hexValue: 0xFFB374D6),
      StudioShade(number: 17, name: 'Fog Grey', hexValue: 0xFF94A3B8),
      StudioShade(number: 18, name: 'Mustard Harvest', hexValue: 0xFFEAB308),
      StudioShade(number: 19, name: 'Burnt Sienna', hexValue: 0xFF9A3412),
      StudioShade(number: 20, name: 'Gothic Pink', hexValue: 0xFFE598A8),
      StudioShade(number: 21, name: 'Slime Green', hexValue: 0xFF6C8B12),
      StudioShade(number: 22, name: 'Cobweb White', hexValue: 0xFFE5E7EB),
      StudioShade(number: 23, name: 'Enchanted Plum', hexValue: 0xFF4A145E),
      StudioShade(number: 24, name: 'Rust Orange', hexValue: 0xFFB44318),
      StudioShade(number: 25, name: 'Forest Olive', hexValue: 0xFF4A5D23),
      StudioShade(number: 26, name: 'Raven Black', hexValue: 0xFF14171F),
      StudioShade(number: 27, name: 'Cosmic Purple', hexValue: 0xFF5B21B6),
      StudioShade(number: 28, name: 'Candlelight Cream', hexValue: 0xFFF5EAD4),
      StudioShade(number: 29, name: 'Phantom Blue', hexValue: 0xFF647AA3),
      StudioShade(number: 30, name: 'Wicked Maroon', hexValue: 0xFF781223),
    ],
    gradients: [
      StudioGradientPreset(
        name: 'Pumpkin Spell',
        topHex: 0xFF581C87,
        bottomHex: 0xFFF97316,
        subtitle: 'Spellbook Purple → Pumpkin Orange',
      ),
      StudioGradientPreset(
        name: 'Midnight Obsidian',
        topHex: 0xFF121417,
        bottomHex: 0xFF172554,
        subtitle: 'Spider Black → Midnight Navy',
      ),
      StudioGradientPreset(
        name: 'Vampire Cauldron',
        topHex: 0xFF670C28,
        bottomHex: 0xFF0E6F3A,
        subtitle: 'Vampire Wine → Potion Green',
      ),
    ],
  ),
  StudioShadeFamily(
    id: 'candy',
    title: 'Candy',
    tagline: '30 Shades of Candy · Sweet Pop & Glaze',
    badgeHex: 0xFFE74694,
    shades: [
      StudioShade(number: 1, name: 'Cotton Candy', hexValue: 0xFFF472B6),
      StudioShade(number: 2, name: 'Bubblegum', hexValue: 0xFFE74694),
      StudioShade(number: 3, name: 'Pink Lemonade', hexValue: 0xFFE13B6C),
      StudioShade(number: 4, name: 'Strawberry Chews', hexValue: 0xFFD72D4B),
      StudioShade(number: 5, name: 'Watermelon Twist', hexValue: 0xFFDD365B),
      StudioShade(number: 6, name: 'Cherry Pop', hexValue: 0xFFD81F3D),
      StudioShade(number: 7, name: 'Raspberry Rush', hexValue: 0xFFBC1E4F),
      StudioShade(number: 8, name: 'Cranberry Crush', hexValue: 0xFFA61844),
      StudioShade(number: 9, name: 'Hot Pink', hexValue: 0xFFD91E63),
      StudioShade(number: 10, name: 'Peach Rings', hexValue: 0xFFDF5A49),
      StudioShade(number: 11, name: 'Orange Pop', hexValue: 0xFFD9681F),
      StudioShade(number: 12, name: 'Mango Tango', hexValue: 0xFFD48A1C),
      StudioShade(number: 13, name: 'Lemon Drop', hexValue: 0xFFD9A720),
      StudioShade(number: 14, name: 'Pineapple Blast', hexValue: 0xFFCBA427),
      StudioShade(number: 15, name: 'Banana Split', hexValue: 0xFFCAA931),
      StudioShade(number: 16, name: 'Lime Zing', hexValue: 0xFF7FB81E),
      StudioShade(number: 17, name: 'Green Apple', hexValue: 0xFF65A817),
      StudioShade(number: 18, name: 'Spearmint', hexValue: 0xFF2FA889),
      StudioShade(number: 19, name: 'Blue Raspberry', hexValue: 0xFF17759B),
      StudioShade(number: 20, name: 'Blueberry Pop', hexValue: 0xFF1D67A8),
      StudioShade(number: 21, name: 'Grape Gum', hexValue: 0xFF6E4699),
      StudioShade(number: 22, name: 'Violet Swirl', hexValue: 0xFF7A4BA4),
      StudioShade(number: 23, name: 'Lavender Treat', hexValue: 0xFF845AA0),
      StudioShade(number: 24, name: 'Taro Candy', hexValue: 0xFF9C6487),
      StudioShade(number: 25, name: 'Chocolate Fudge', hexValue: 0xFF5E2C12),
      StudioShade(number: 26, name: 'Caramel Swirl', hexValue: 0xFF9C5119),
      StudioShade(number: 27, name: 'Butterscotch', hexValue: 0xFFB76E1C),
      StudioShade(number: 28, name: 'Coconut Crunch', hexValue: 0xFFC8BA9F),
      StudioShade(number: 29, name: 'Vanilla Bean', hexValue: 0xFFD6C9AF),
      StudioShade(number: 30, name: 'Licorice Black', hexValue: 0xFF16181A),
    ],
    gradients: [
      StudioGradientPreset(
        name: 'Bubblegum Pop',
        topHex: 0xFFF472B6,
        bottomHex: 0xFFE74694,
        subtitle: 'Cotton Candy → Bubblegum',
      ),
      StudioGradientPreset(
        name: 'Blueberry Grape',
        topHex: 0xFF1D67A8,
        bottomHex: 0xFF7A4BA4,
        subtitle: 'Blueberry Pop → Violet Swirl',
      ),
      StudioGradientPreset(
        name: 'Mango Lime Zing',
        topHex: 0xFFD9681F,
        bottomHex: 0xFF7FB81E,
        subtitle: 'Orange Pop → Lime Zing',
      ),
    ],
  ),
  StudioShadeFamily(
    id: 'cool_water',
    title: 'Cool Water',
    tagline: '30 Shades of Cool Water · Frost, Aqua & Marine',
    badgeHex: 0xFF00B7D6,
    shades: [
      StudioShade(number: 1, name: 'Pure Water', hexValue: 0xFFECF4F9),
      StudioShade(number: 2, name: 'Frosted Ice', hexValue: 0xFFDAEAF5),
      StudioShade(number: 3, name: 'Glacier Blue', hexValue: 0xFFAAD7EE),
      StudioShade(number: 4, name: 'Mist Aqua', hexValue: 0xFF94E2DE),
      StudioShade(number: 5, name: 'Seafoam', hexValue: 0xFF86E4D9),
      StudioShade(number: 6, name: 'Cloud Blue', hexValue: 0xFFA0CCF3),
      StudioShade(number: 7, name: 'Breeze Blue', hexValue: 0xFF6DBEF4),
      StudioShade(number: 8, name: 'Crystal Lake', hexValue: 0xFF3ACAE7),
      StudioShade(number: 9, name: 'Turquoise Wave', hexValue: 0xFF00B7D6),
      StudioShade(number: 10, name: 'Ocean Mist', hexValue: 0xFF4CA9BE),
      StudioShade(number: 11, name: 'Aqua Breeze', hexValue: 0xFF0FB0D8),
      StudioShade(number: 12, name: 'Pool Blue', hexValue: 0xFF00B4EE),
      StudioShade(number: 13, name: 'Tropical Teal', hexValue: 0xFF0B889B),
      StudioShade(number: 14, name: 'Deep Aqua', hexValue: 0xFF09566C),
      StudioShade(number: 15, name: 'Marine Blue', hexValue: 0xFF0A3D86),
      StudioShade(number: 16, name: 'Sky Reflection', hexValue: 0xFFC5D5FA),
      StudioShade(number: 17, name: 'Blue Hydrangea', hexValue: 0xFF9BB2F3),
      StudioShade(number: 18, name: 'Periwinkle Water', hexValue: 0xFF8AAAE6),
      StudioShade(number: 19, name: 'Cornflower', hexValue: 0xFF4E82E5),
      StudioShade(number: 20, name: 'Summer Rain', hexValue: 0xFF356CD7),
      StudioShade(number: 21, name: 'Sapphire Splash', hexValue: 0xFF0B34AC),
      StudioShade(number: 22, name: 'Royal Water', hexValue: 0xFF0A33B5),
      StudioShade(number: 23, name: 'Lagoon Blue', hexValue: 0xFF0A568E),
      StudioShade(number: 24, name: 'Deep Sea', hexValue: 0xFF09364F),
      StudioShade(number: 25, name: 'Midnight Water', hexValue: 0xFF0D194E),
      StudioShade(number: 26, name: 'Indigo Current', hexValue: 0xFF0E0E52),
      StudioShade(number: 27, name: 'Storm Blue', hexValue: 0xFF4A5568),
      StudioShade(number: 28, name: 'Steel Water', hexValue: 0xFF5E6B7A),
      StudioShade(number: 29, name: 'Graphite Water', hexValue: 0xFF2C3540),
      StudioShade(number: 30, name: 'Black Ocean', hexValue: 0xFF0D1216),
    ],
    gradients: [
      StudioGradientPreset(
        name: 'Glacier Frost',
        topHex: 0xFFECF4F9,
        bottomHex: 0xFFAAD7EE,
        subtitle: 'Pure Water → Glacier Blue',
      ),
      StudioGradientPreset(
        name: 'Crystal Turquoise',
        topHex: 0xFF3ACAE7,
        bottomHex: 0xFF0A568E,
        subtitle: 'Crystal Lake → Lagoon Blue',
      ),
      StudioGradientPreset(
        name: 'Periwinkle Splash',
        topHex: 0xFFC5D5FA,
        bottomHex: 0xFF356CD7,
        subtitle: 'Sky Reflection → Summer Rain',
      ),
    ],
  ),
  StudioShadeFamily(
    id: 'blue',
    title: 'Blue',
    tagline: '30 Shades of Blue · Baby Blue to Arctic Sapphire',
    badgeHex: 0xFF085AE0,
    shades: [
      StudioShade(number: 1, name: 'Baby Blue', hexValue: 0xFFDCEAF7),
      StudioShade(number: 2, name: 'Powder Blue', hexValue: 0xFFB8D4F1),
      StudioShade(number: 3, name: 'Sky Blue', hexValue: 0xFFA9CEF4),
      StudioShade(number: 4, name: 'Pastel Blue', hexValue: 0xFF94C0F2),
      StudioShade(number: 5, name: 'Ice Blue', hexValue: 0xFF83B4EE),
      StudioShade(number: 6, name: 'Periwinkle Blue', hexValue: 0xFF798CE6),
      StudioShade(number: 7, name: 'Cerulean Blue', hexValue: 0xFF659FEF),
      StudioShade(number: 8, name: 'Cornflower Blue', hexValue: 0xFF558EEB),
      StudioShade(number: 9, name: 'Azure Blue', hexValue: 0xFF2A8CEB),
      StudioShade(number: 10, name: 'Capri Blue', hexValue: 0xFF26A4ED),
      StudioShade(number: 11, name: 'Cobalt Blue', hexValue: 0xFF085AE0),
      StudioShade(number: 12, name: 'Royal Blue', hexValue: 0xFF0940C5),
      StudioShade(number: 13, name: 'Sapphire Blue', hexValue: 0xFF0834A1),
      StudioShade(number: 14, name: 'Indigo Blue', hexValue: 0xFF0B2078),
      StudioShade(number: 15, name: 'Navy Blue', hexValue: 0xFF0A1D56),
      StudioShade(number: 16, name: 'Teal Blue', hexValue: 0xFF30B7DC),
      StudioShade(number: 17, name: 'Turquoise Blue', hexValue: 0xFF4CC9E6),
      StudioShade(number: 18, name: 'Aqua Blue', hexValue: 0xFF2FC4E5),
      StudioShade(number: 19, name: 'Duck Blue', hexValue: 0xFF0B97C9),
      StudioShade(number: 20, name: 'Denim Blue', hexValue: 0xFF246DBB),
      StudioShade(number: 21, name: 'Aegean Blue', hexValue: 0xFF2E7FD3),
      StudioShade(number: 22, name: 'Baltic Blue', hexValue: 0xFF4A81BF),
      StudioShade(number: 23, name: 'Yale Blue', hexValue: 0xFF0D4E98),
      StudioShade(number: 24, name: 'Prussian Blue', hexValue: 0xFF0C3971),
      StudioShade(number: 25, name: 'Midnight Blue', hexValue: 0xFF081C4C),
      StudioShade(number: 26, name: 'Oxford Blue', hexValue: 0xFF0A1E47),
      StudioShade(number: 27, name: 'Space Blue', hexValue: 0xFF0C1C45),
      StudioShade(number: 28, name: 'Deep Blue', hexValue: 0xFF09183E),
      StudioShade(number: 29, name: 'Ink Blue', hexValue: 0xFF0A1432),
      StudioShade(number: 30, name: 'Arctic Blue', hexValue: 0xFF0B1A3A),
    ],
    gradients: [
      StudioGradientPreset(
        name: 'Cobalt Sapphire',
        topHex: 0xFF2A8CEB,
        bottomHex: 0xFF0834A1,
        subtitle: 'Azure Blue → Sapphire Blue',
      ),
      StudioGradientPreset(
        name: 'Powder Ice Sky',
        topHex: 0xFFDCEAF7,
        bottomHex: 0xFF798CE6,
        subtitle: 'Baby Blue → Periwinkle Blue',
      ),
      StudioGradientPreset(
        name: 'Midnight Arctic',
        topHex: 0xFF0D4E98,
        bottomHex: 0xFF0A1432,
        subtitle: 'Yale Blue → Ink Blue',
      ),
    ],
  ),
  StudioShadeFamily(
    id: 'pastel',
    title: 'Pastel',
    tagline: '30 Shades of Pastel · Soft, Subtle, Timeless',
    badgeHex: 0xFFD8C7E8,
    shades: [
      StudioShade(number: 1, name: 'Baby Pink', hexValue: 0xFFF7D1DA),
      StudioShade(number: 2, name: 'Blush Pink', hexValue: 0xFFF4CBD0),
      StudioShade(number: 3, name: 'Peach', hexValue: 0xFFFAD5C5),
      StudioShade(number: 4, name: 'Coral', hexValue: 0xFFF7B9A8),
      StudioShade(number: 5, name: 'Apricot', hexValue: 0xFFF5C4A9),
      StudioShade(number: 6, name: 'Lavender', hexValue: 0xFFD8C7E8),
      StudioShade(number: 7, name: 'Lilac', hexValue: 0xFFDFCAE8),
      StudioShade(number: 8, name: 'Misty Purple', hexValue: 0xFFD5C3DF),
      StudioShade(number: 9, name: 'Baby Blue', hexValue: 0xFFCFE0EC),
      StudioShade(number: 10, name: 'Sky Blue', hexValue: 0xFFC3DCEB),
      StudioShade(number: 11, name: 'Powder Blue', hexValue: 0xFFC4DCE6),
      StudioShade(number: 12, name: 'Mint Green', hexValue: 0xFFD2E5D0),
      StudioShade(number: 13, name: 'Sage Green', hexValue: 0xFFCEDDC8),
      StudioShade(number: 14, name: 'Seafoam', hexValue: 0xFFCBE1DA),
      StudioShade(number: 15, name: 'Pistachio', hexValue: 0xFFDFE4BD),
      StudioShade(number: 16, name: 'Butter Yellow', hexValue: 0xFFF9E48E),
      StudioShade(number: 17, name: 'Lemonade', hexValue: 0xFFFAECAE),
      StudioShade(number: 18, name: 'Vanilla', hexValue: 0xFFF7E8CC),
      StudioShade(number: 19, name: 'Cream', hexValue: 0xFFF5ECD7),
      StudioShade(number: 20, name: 'Ivory', hexValue: 0xFFF4EFE3),
      StudioShade(number: 21, name: 'Sand', hexValue: 0xFFE7DFCE),
      StudioShade(number: 22, name: 'Taupe', hexValue: 0xFFD9C9BC),
      StudioShade(number: 23, name: 'Rose Dust', hexValue: 0xFFEABEC3),
      StudioShade(number: 24, name: 'Dusty Rose', hexValue: 0xFFE3BFC3),
      StudioShade(number: 25, name: 'Mauve', hexValue: 0xFFE1BAD0),
      StudioShade(number: 26, name: 'Horizon', hexValue: 0xFFC7CEEA),
      StudioShade(number: 27, name: 'Periwinkle', hexValue: 0xFFC4CBEA),
      StudioShade(number: 28, name: 'Duck Egg', hexValue: 0xFFBFDFDF),
      StudioShade(number: 29, name: 'Cool Grey', hexValue: 0xFFCBD1D4),
      StudioShade(number: 30, name: 'Light Greige', hexValue: 0xFFD7D2CC),
    ],
    gradients: [
      StudioGradientPreset(
        name: 'Lavender Horizon',
        topHex: 0xFFD8C7E8,
        bottomHex: 0xFFC7CEEA,
        subtitle: 'Lavender → Horizon',
      ),
      StudioGradientPreset(
        name: 'Blush Peach Cloud',
        topHex: 0xFFF7D1DA,
        bottomHex: 0xFFFAD5C5,
        subtitle: 'Baby Pink → Peach',
      ),
      StudioGradientPreset(
        name: 'Mint Vanilla',
        topHex: 0xFFD2E5D0,
        bottomHex: 0xFFF7E8CC,
        subtitle: 'Mint Green → Vanilla',
      ),
    ],
  ),
  StudioShadeFamily(
    id: 'neon',
    title: 'Neon',
    tagline: '30 Shades of Neon · Electric Voltage & Glow',
    badgeHex: 0xFFA600FF,
    shades: [
      StudioShade(number: 1, name: 'Electric White', hexValue: 0xFFF4F7FA),
      StudioShade(number: 2, name: 'Neon Lemon', hexValue: 0xFFE8FF00),
      StudioShade(number: 3, name: 'Volt Chartreuse', hexValue: 0xFF9EFF00),
      StudioShade(number: 4, name: 'Toxic Green', hexValue: 0xFF00E639),
      StudioShade(number: 5, name: 'Cyber Mint', hexValue: 0xFF00F0A8),
      StudioShade(number: 6, name: 'Neon Turquoise', hexValue: 0xFF00D8D6),
      StudioShade(number: 7, name: 'Electric Aqua', hexValue: 0xFF00F0FF),
      StudioShade(number: 8, name: 'Neon Sky Blue', hexValue: 0xFF00A6FF),
      StudioShade(number: 9, name: 'Hyper Blue', hexValue: 0xFF0044FF),
      StudioShade(number: 10, name: 'Ultraviolet', hexValue: 0xFF6600FF),
      StudioShade(number: 11, name: 'Neon Indigo', hexValue: 0xFF4B00B5),
      StudioShade(number: 12, name: 'Cyber Purple', hexValue: 0xFFA600FF),
      StudioShade(number: 13, name: 'Fuchsia Flash', hexValue: 0xFFFF0099),
      StudioShade(number: 14, name: 'Neon Magenta', hexValue: 0xFFE6007A),
      StudioShade(number: 15, name: 'Electric Pink', hexValue: 0xFFFF4D9E),
      StudioShade(number: 16, name: 'Neon Barbie', hexValue: 0xFFFF1A8C),
      StudioShade(number: 17, name: 'Coral Neon', hexValue: 0xFFFF4F64),
      StudioShade(number: 18, name: 'Sunset Neon', hexValue: 0xFFFF6A00),
      StudioShade(number: 19, name: 'Tangerine Glow', hexValue: 0xFFFF4800),
      StudioShade(number: 20, name: 'Neon Red', hexValue: 0xFFFF082D),
      StudioShade(number: 21, name: 'Crimson Neon', hexValue: 0xFFC70024),
      StudioShade(number: 22, name: 'Hot Neon Orange', hexValue: 0xFFFF3300),
      StudioShade(number: 23, name: 'Amber Neon', hexValue: 0xFFFFB800),
      StudioShade(number: 24, name: 'Nuclear Yellow', hexValue: 0xFFEEFF00),
      StudioShade(number: 25, name: 'Neon Lime', hexValue: 0xFFA4FF00),
      StudioShade(number: 26, name: 'Galaxy Teal', hexValue: 0xFF008B99),
      StudioShade(number: 27, name: 'Cyber Rose', hexValue: 0xFFF48FB1),
      StudioShade(number: 28, name: 'Neon Lavender', hexValue: 0xFFC084FC),
      StudioShade(number: 29, name: 'Electric Plum', hexValue: 0xFF7A1CAC),
      StudioShade(number: 30, name: 'Black Neon', hexValue: 0xFF16181E),
    ],
    gradients: [
      StudioGradientPreset(
        name: 'Cyber Electric',
        topHex: 0xFFA600FF,
        bottomHex: 0xFF00F0FF,
        subtitle: 'Cyber Purple → Electric Aqua',
      ),
      StudioGradientPreset(
        name: 'Fuchsia Sunset',
        topHex: 0xFFFF0099,
        bottomHex: 0xFFFF6A00,
        subtitle: 'Fuchsia Flash → Sunset Neon',
      ),
      StudioGradientPreset(
        name: 'Volt Mint',
        topHex: 0xFFA4FF00,
        bottomHex: 0xFF00F0A8,
        subtitle: 'Neon Lime → Cyber Mint',
      ),
    ],
  ),
];

/// Token sets derived from the 10 curated shade families so inline swatch rows
/// reflect each collection immediately when its theme or token set is active.
const kShadeTokenSets = <StudioTokenSet>[
  StudioTokenSet(
    name: '30 Shades Green',
    builtin: true,
    colors: [
      0xFF013220,
      0xFF046A38,
      0xFF006D5B,
      0xFF00A86B,
      0xFF4CBB17,
      0xFF84CC16,
      0xFF98FF98,
      0xFFD6EFD8,
    ],
  ),
  StudioTokenSet(
    name: '10 Shades Gold',
    builtin: true,
    colors: [
      0xFFC89B2B,
      0xFFB36F1A,
      0xFF7E5C25,
      0xFFD46F27,
      0xFFDEC6A2,
      0xFFE4AE9B,
      0xFFEDC1A9,
      0xFFF4EBD9,
    ],
  ),
  StudioTokenSet(
    name: '30 Shades Red',
    builtin: true,
    colors: [
      0xFF4C0612,
      0xFF990024,
      0xFFD21404,
      0xFF9B111E,
      0xFFE31B23,
      0xFFFD4659,
      0xFFC21E56,
      0xFFD95865,
    ],
  ),
  StudioTokenSet(
    name: '10 Shades Strawberry',
    builtin: true,
    colors: [
      0xFF6C0813,
      0xFF920B1F,
      0xFFBD112B,
      0xFFD91D32,
      0xFFE3334B,
      0xFFE86375,
      0xFFF2A4AF,
      0xFFF7C4CD,
    ],
  ),
  StudioTokenSet(
    name: '30 Shades Halloween',
    builtin: true,
    colors: [
      0xFF121417,
      0xFFF97316,
      0xFF581C87,
      0xFF0E6F3A,
      0xFF7F1D1D,
      0xFFEAB308,
      0xFF6C8B12,
      0xFFF5EAD4,
    ],
  ),
  StudioTokenSet(
    name: '30 Shades Candy',
    builtin: true,
    colors: [
      0xFFF472B6,
      0xFFE74694,
      0xFFD81F3D,
      0xFFD9681F,
      0xFF7FB81E,
      0xFF2FA889,
      0xFF1D67A8,
      0xFF7A4BA4,
    ],
  ),
  StudioTokenSet(
    name: '30 Shades Cool Water',
    builtin: true,
    colors: [
      0xFFECF4F9,
      0xFFAAD7EE,
      0xFF3ACAE7,
      0xFF00B7D6,
      0xFF0B889B,
      0xFF4E82E5,
      0xFF0B34AC,
      0xFF0D194E,
    ],
  ),
  StudioTokenSet(
    name: '30 Shades Blue',
    builtin: true,
    colors: [
      0xFFDCEAF7,
      0xFF83B4EE,
      0xFF798CE6,
      0xFF2A8CEB,
      0xFF085AE0,
      0xFF0940C5,
      0xFF30B7DC,
      0xFF0A1D56,
    ],
  ),
  StudioTokenSet(
    name: '30 Shades Pastel',
    builtin: true,
    colors: [
      0xFFF7D1DA,
      0xFFFAD5C5,
      0xFFD8C7E8,
      0xFFCFE0EC,
      0xFFD2E5D0,
      0xFFF9E48E,
      0xFFC7CEEA,
      0xFFF5ECD7,
    ],
  ),
  StudioTokenSet(
    name: '30 Shades Neon',
    builtin: true,
    colors: [
      0xFF16181E,
      0xFFA600FF,
      0xFF00F0FF,
      0xFFFF0099,
      0xFFA4FF00,
      0xFFFF6A00,
      0xFF00E639,
      0xFFE8FF00,
    ],
  ),
  StudioTokenSet(
    name: 'Owner Blue Glass',
    builtin: true,
    colors: [
      0xFF155EEF,
      0xFF68A7FF,
      0xFFB9D7FF,
      0xFFF6FAFF,
      0xFFDCE9FF,
      0xFFBFD5F7,
      0xFF0C2E76,
      0xFFFFFFFF,
    ],
  ),
  StudioTokenSet(
    name: 'Owner Midnight Arc',
    builtin: true,
    colors: [
      0xFF050B2A,
      0xFF4A087A,
      0xFF22D3EE,
      0xFFE900FF,
      0xFF6D5DFB,
      0xFF15224D,
      0xFF24D7FF,
      0xFFEAF7FF,
    ],
  ),
  StudioTokenSet(
    name: 'Owner Lavender Pop',
    builtin: true,
    colors: [
      0xFFD8BCE7,
      0xFF858CEB,
      0xFF54238F,
      0xFF8C7AE8,
      0xFFB9E94D,
      0xFFFDFBFF,
      0xFFC7A7DE,
      0xFF32144F,
    ],
  ),
  StudioTokenSet(
    name: 'Owner Citrus Bands',
    builtin: true,
    colors: [
      0xFFFFE4A5,
      0xFFFFB54A,
      0xFFE34878,
      0xFF5CAC45,
      0xFFFFA219,
      0xFFFFFEF5,
      0xFFFFAA4A,
      0xFF9C2D59,
    ],
  ),
  StudioTokenSet(
    name: 'Owner Neon Panel',
    builtin: true,
    colors: [
      0xFF11151D,
      0xFF242B35,
      0xFFB7FF00,
      0xFF00E5FF,
      0xFFFF4B00,
      0xFF303742,
      0xFF5D6B78,
      0xFFE7EEF5,
    ],
  ),
  StudioTokenSet(
    name: 'Owner Botanical Daisy',
    builtin: true,
    colors: [
      0xFFE5F6B5,
      0xFF7CC52D,
      0xFF2D8E2F,
      0xFFF2C900,
      0xFF9BE33E,
      0xFFFFFFFF,
      0xFFA9D66C,
      0xFF1E5D2A,
    ],
  ),
  StudioTokenSet(
    name: 'Owner Petal Pink',
    builtin: true,
    colors: [
      0xFFFFD8EC,
      0xFFF00086,
      0xFFD40073,
      0xFFFF8EC8,
      0xFFFFC0E5,
      0xFFFFFFFF,
      0xFFFF9ED1,
      0xFF79104E,
    ],
  ),
  StudioTokenSet(
    name: 'Owner Royal Frame',
    builtin: true,
    colors: [
      0xFFFFFFFF,
      0xFFE8F0FB,
      0xFF0B4EA2,
      0xFF1B78D0,
      0xFFD9A72C,
      0xFFF3F7FC,
      0xFF062B62,
      0xFFFFF7D7,
    ],
  ),
  StudioTokenSet(
    name: 'Owner Magenta Frame',
    builtin: true,
    colors: [
      0xFFFFF8FD,
      0xFFFF0099,
      0xFFE60087,
      0xFF9B2B9E,
      0xFFE5B83F,
      0xFFFFE8F6,
      0xFF6A084F,
      0xFFFFFFFF,
    ],
  ),
  StudioTokenSet(
    name: 'Owner Grape Splash',
    builtin: true,
    colors: [
      0xFFF0E9FF,
      0xFFD8C4F1,
      0xFF5B1A9B,
      0xFF9C4DCC,
      0xFFD8B7FF,
      0xFFFFFFFF,
      0xFFB98ADE,
      0xFF2E1149,
    ],
  ),
  StudioTokenSet(
    name: 'Owner Orange Glow',
    builtin: true,
    colors: [
      0xFFFFE5B8,
      0xFFFF6A00,
      0xFFE85B00,
      0xFFFFB21A,
      0xFFFFE27A,
      0xFFFFFCF4,
      0xFFFFA13B,
      0xFF8E2800,
    ],
  ),
  StudioTokenSet(
    name: 'Owner Halo Aura',
    builtin: true,
    colors: [
      0xFFFFFFFF,
      0xFFEAF8FF,
      0xFF00BFEA,
      0xFF7E3BFF,
      0xFFFF36B7,
      0xFFF3FBFF,
      0xFF9CE6F7,
      0xFF332079,
    ],
  ),
];

/// Full 1-tap Dashboard Themes built from the 10 owner-uploaded shade charts.
/// One theme per uploaded image (55 images currently available in this workspace).
final kOwnerReferenceImageThemes = <StudioDesignTheme>[
  _ownerReferenceTheme(
    name: 'Member Dashboard',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338097_1798033625241.png',
    family: 0,
  ),
  _ownerReferenceTheme(
    name: 'Blush Ice Dashboard',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338103_1798033625338.png',
    family: 0,
  ),
  _ownerReferenceTheme(
    name: 'Lavender Skeleton Dashboard',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338158_1798033625395.jpg',
    family: 2,
  ),
  _ownerReferenceTheme(
    name: 'Neon Shades Board',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338197_1798033625413.jpg',
    family: 4,
  ),
  _ownerReferenceTheme(
    name: 'Cool Water Shades Board',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338199_1798033625447.jpg',
    family: 0,
  ),
  _ownerReferenceTheme(
    name: 'Blue Shades Board',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338200_1798033625434.jpg',
    family: 7,
  ),
  _ownerReferenceTheme(
    name: 'Halloween Shades Board',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338201_1798033625479.jpg',
    family: 4,
  ),
  _ownerReferenceTheme(
    name: 'Candy Shades Board',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338202_1798033625465.jpg',
    family: 6,
  ),
  _ownerReferenceTheme(
    name: 'Strawberry Shades Board',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338203_1798033625492.jpg',
    family: 6,
  ),
  _ownerReferenceTheme(
    name: 'Gold Shades Board',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338205_1798033625502.jpg',
    family: 7,
  ),
  _ownerReferenceTheme(
    name: 'Grape Splash',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338277_1798042152141.jpg',
    family: 9,
  ),
  _ownerReferenceTheme(
    name: 'Purple Wave Lines',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338278_1798042152250.jpg',
    family: 9,
  ),
  _ownerReferenceTheme(
    name: 'Purple Gold Wave',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338279_1798042152196.jpg',
    family: 9,
  ),
  _ownerReferenceTheme(
    name: 'Purple Scroll Label',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338280_1798042152356.jpg',
    family: 9,
  ),
  _ownerReferenceTheme(
    name: 'Magenta Quote Badge',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338281_1798042152303.jpg',
    family: 8,
  ),
  _ownerReferenceTheme(
    name: 'Cyan Magenta Halo',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338282_1798042152069.jpg',
    family: 1,
  ),
  _ownerReferenceTheme(
    name: 'Magenta Gold Center',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338283_1798042151897.jpg',
    family: 8,
  ),
  _ownerReferenceTheme(
    name: 'Pink Gold Frame',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338284_1798042152013.jpg',
    family: 8,
  ),
  _ownerReferenceTheme(
    name: 'Cyan Gold Frame',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338285_1798042151952.jpg',
    family: 7,
  ),
  _ownerReferenceTheme(
    name: 'Magenta Gold Frame Detail',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338286_1798042151844.jpg',
    family: 8,
  ),
  _ownerReferenceTheme(
    name: 'Orange Gold Frame',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338287_1798042151792.jpg',
    family: 3,
  ),
  _ownerReferenceTheme(
    name: 'Yellow Navy Wave',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338288_1798042151739.jpg',
    family: 7,
  ),
  _ownerReferenceTheme(
    name: 'Pink Ribbon Wave',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338289_1798042151604.jpg',
    family: 6,
  ),
  _ownerReferenceTheme(
    name: 'Lime Black Panel',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338290_1798042151672.jpg',
    family: 4,
  ),
  _ownerReferenceTheme(
    name: 'Royal Blue Gold Frame',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338291_1798042151690.jpg',
    family: 7,
  ),
  _ownerReferenceTheme(
    name: 'Split Cyan Flower',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338302_1798042151549.jpg',
    family: 0,
  ),
  _ownerReferenceTheme(
    name: 'Split Purple Flower',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338303_1798042151493.jpg',
    family: 9,
  ),
  _ownerReferenceTheme(
    name: 'Orange Daisy',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338304_1798042151441.jpg',
    family: 3,
  ),
  _ownerReferenceTheme(
    name: 'Botanical Daisy',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338305_1798042151277.jpg',
    family: 5,
  ),
  _ownerReferenceTheme(
    name: 'Yellow Fruit Glow',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338308_1798042151391.jpg',
    family: 3,
  ),
  _ownerReferenceTheme(
    name: 'Petal Pink Daisy',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338309_1798042151337.jpg',
    family: 6,
  ),
  _ownerReferenceTheme(
    name: 'Orange Gradient Texture',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338310_1798042151067.jpg',
    family: 3,
  ),
  _ownerReferenceTheme(
    name: 'Green Gradient Texture',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338311_1798042151075.jpg',
    family: 5,
  ),
  _ownerReferenceTheme(
    name: 'Red Curved Bands',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338312_1798042151122.jpg',
    family: 8,
  ),
  _ownerReferenceTheme(
    name: 'Hot Magenta Geometry',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338313_1798042151174.jpg',
    family: 8,
  ),
  _ownerReferenceTheme(
    name: 'Blurred Glass Blobs',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338314_1798042151222.jpg',
    family: 0,
  ),
  _ownerReferenceTheme(
    name: 'Orange Editorial',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338718_1798042151016.jpg',
    family: 3,
  ),
  _ownerReferenceTheme(
    name: 'Seasonal Product Collage',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338719_1798042150858.jpg',
    family: 3,
  ),
  _ownerReferenceTheme(
    name: 'Pink Skincare Collage',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338720_1798042150910.jpg',
    family: 6,
  ),
  _ownerReferenceTheme(
    name: 'Product Color Bands',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338721_1798042150961.jpg',
    family: 3,
  ),
  _ownerReferenceTheme(
    name: 'Vogue Leaf Editorial',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338889_1798042150806.jpg',
    family: 5,
  ),
  _ownerReferenceTheme(
    name: 'Lavender Nutrition Ad',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338914_1798042150719.jpg',
    family: 2,
  ),
  _ownerReferenceTheme(
    name: 'Cow Character Cutout',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338918_1798042150756.png',
    family: 5,
  ),
  _ownerReferenceTheme(
    name: 'Midnight Focus Arc',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338998_1798042150662.jpg',
    family: 1,
  ),
  _ownerReferenceTheme(
    name: 'Soft Blue Login Glass',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338999_1798042150645.jpg',
    family: 0,
  ),
  _ownerReferenceTheme(
    name: 'Dark Neon Background',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000339024_1798041799459.jpg',
    family: 4,
  ),
  _ownerReferenceTheme(
    name: 'Smoothie Label System',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000339037_1798041799374.jpg',
    family: 3,
  ),
  _ownerReferenceTheme(
    name: 'Neon Panel Texture',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000339038_1798041799430.jpg',
    family: 4,
  ),
  _ownerReferenceTheme(
    name: 'Fitness Duo Cutout',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000339424_1798041799354.png',
    family: 5,
  ),
  _ownerReferenceTheme(
    name: 'Juice Basket Cutout',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000339439_1798041799027.png',
    family: 5,
  ),
  _ownerReferenceTheme(
    name: 'Watermelon Editorial Cutout',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000339440_1798041799146.png',
    family: 6,
  ),
  _ownerReferenceTheme(
    name: 'Harley Character Cutout',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000339443_1798041799088.png',
    family: 4,
  ),
  _ownerReferenceTheme(
    name: 'Anime Stretch Cutout',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000339444_1798041799178.png',
    family: 1,
  ),
  _ownerReferenceTheme(
    name: 'Red Lingerie Cutout',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000339445_1798041799204.png',
    family: 8,
  ),
  _ownerReferenceTheme(
    name: 'Red Bikini Cutout',
    asset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000339446_1798041799228.png',
    family: 8,
  ),
];

const kShadeCollectionThemes = <StudioDesignTheme>[
  StudioDesignTheme(
    name: 'Green Botanical 30',
    referenceAsset: 'assets/studio_reference_themes/member_board.png',
    subtitle: 'Pale Green #D6EFD8 · Emerald #046A38 · Jade #00A86B',
    styleKind: PosterStyleKind.emeraldPearl,
    tokenSetName: '30 Shades Green',
    canvasTop: 0xFFD6EFD8,
    canvasBottom: 0xFFC1E1C1,
    accentPrimary: 0xFF046A38,
    accentSecondary: 0xFF00A86B,
    accentBadge: 0xFF84CC16,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFEBF8ED,
    cardBorder: 0xFF9CAF88,
    topLeftPillColors: [0xFF013220, 0xFF046A38],
    topRightPillColors: [0xFF93E9BE, 0xFFD6EFD8],
    topRightPillDarkText: true,
    kpiColors: [0xFFEBF8ED, 0xFFD6EFD8, 0xFFBFD8B8, 0xFFC1E1C1],
    pedestalColor: 0xFF1B4D3E,
    railTop: 0xFF046A38,
    railBottom: 0xFF013220,
    railPillTop: 0xFF98FF98,
    railPillBottom: 0xFF00FF7F,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF013220,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFB7C197,
    useNeumorph: true,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Gold Silk 10',
    referenceAsset: 'assets/studio_reference_themes/gold_shades.jpg',
    subtitle: 'Ivory Shimmer #F4EBD9 · 24K Gold #C89B2B · Champagne Silk',
    styleKind: PosterStyleKind.acaiSplit,
    tokenSetName: '10 Shades Gold',
    canvasTop: 0xFFF4EBD9,
    canvasBottom: 0xFFE5DBD0,
    accentPrimary: 0xFFC89B2B,
    accentSecondary: 0xFFB36F1A,
    accentBadge: 0xFFD46F27,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFF8F1E3,
    cardBorder: 0xFFC7A267,
    topLeftPillColors: [0xFF7E5C25, 0xFFB36F1A],
    topRightPillColors: [0xFFEDC1A9, 0xFFF4EBD9],
    topRightPillDarkText: true,
    kpiColors: [0xFFF8F1E3, 0xFFFAECE4, 0xFFF3E5CF, 0xFFFAF5EC],
    pedestalColor: 0xFF7E5C25,
    railTop: 0xFFB36F1A,
    railBottom: 0xFF7E5C25,
    railPillTop: 0xFFDEC6A2,
    railPillBottom: 0xFFC89B2B,
    railText: 0xFFFFFBF2,
    railActiveText: 0xFF3E2708,
    workspaceSurface: 0xFFFFFCF7,
    workspaceBorder: 0xFFDEC6A2,
    useNeumorph: true,
    fontFamily: 'PlayfairDisplay',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Crimson Velvet 30',
    referenceAsset: 'assets/studio_reference_themes/strawberry_shades.jpg',
    subtitle: 'Blushing Mist · Cherry #990024 · Scarlet #D21404 · Ruby Rail',
    styleKind: PosterStyleKind.rubyArch,
    tokenSetName: '30 Shades Red',
    canvasTop: 0xFFFFECEF,
    canvasBottom: 0xFFF9D5DC,
    accentPrimary: 0xFFD21404,
    accentSecondary: 0xFF990024,
    accentBadge: 0xFFFD4659,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFFFF5F6,
    cardBorder: 0xFFD95865,
    topLeftPillColors: [0xFF990024, 0xFF5E0B15],
    topRightPillColors: [0xFFFFE4E8, 0xFFFECDD3],
    topRightPillDarkText: true,
    kpiColors: [0xFFFFF1F2, 0xFFFFE4E6, 0xFFFFF5F5, 0xFFFDF2F8],
    pedestalColor: 0xFF780606,
    railTop: 0xFF9B111E,
    railBottom: 0xFF4C0612,
    railPillTop: 0xFFFD4659,
    railPillBottom: 0xFFD21404,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFFDA4AF,
    usePosterArch: true,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Strawberry Silk 10',
    referenceAsset: 'assets/studio_reference_themes/strawberry_shades.jpg',
    subtitle: 'Blushing Apple #F7C4CD · Strawberry Kiss #D91D32 · Rose',
    styleKind: PosterStyleKind.berryWave,
    tokenSetName: '10 Shades Strawberry',
    canvasTop: 0xFFF7C4CD,
    canvasBottom: 0xFFF2A4AF,
    accentPrimary: 0xFFD91D32,
    accentSecondary: 0xFFBD112B,
    accentBadge: 0xFFE86375,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFFFF2F4,
    cardBorder: 0xFFEB7D90,
    topLeftPillColors: [0xFF6C0813, 0xFFBD112B],
    topRightPillColors: [0xFFFFE8EC, 0xFFF7C4CD],
    topRightPillDarkText: true,
    kpiColors: [0xFFFFF2F4, 0xFFFDE8EC, 0xFFFFF5F7, 0xFFFCE7EE],
    pedestalColor: 0xFF920B1F,
    railTop: 0xFFBD112B,
    railBottom: 0xFF6C0813,
    railPillTop: 0xFFF7C4CD,
    railPillBottom: 0xFFEB7D90,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF6C0813,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFF2A4AF,
    useNeumorph: true,
    fontFamily: 'PlayfairDisplay',
    radiusDelta: 3.0,
  ),
  StudioDesignTheme(
    name: 'Halloween Spooky 30',
    referenceAsset: 'assets/studio_reference_themes/halloween_shades.jpg',
    subtitle: 'Witch Black #121417 · Pumpkin #F97316 · Spellbook #581C87',
    styleKind: PosterStyleKind.royalPurple,
    tokenSetName: '30 Shades Halloween',
    canvasTop: 0xFF121417,
    canvasBottom: 0xFF172554,
    accentPrimary: 0xFFF97316,
    accentSecondary: 0xFFB374D6,
    accentBadge: 0xFFEAB308,
    cardSurfaceTop: 0xFF1D2029,
    cardSurfaceBottom: 0xFF14171F,
    cardBorder: 0xFFF97316,
    topLeftPillColors: [0xFF581C87, 0xFF4A145E],
    topRightPillColors: [0xFFF97316, 0xFFFB923C],
    topRightPillDarkText: false,
    kpiColors: [0xFF1F2430, 0xFF231B33, 0xFF281D18, 0xFF172922],
    pedestalColor: 0xFF581C87,
    railTop: 0xFF581C87,
    railBottom: 0xFF17191C,
    railPillTop: 0xFFF97316,
    railPillBottom: 0xFFEAB308,
    railText: 0xFFF3F4F6,
    railActiveText: 0xFF121417,
    workspaceSurface: 0xFF181B24,
    workspaceBorder: 0xFF581C87,
    isDarkPassCard: true,
    isDarkKpiCard: true,
    frameColor: 0xFFF97316,
    fontFamily: 'SpaceGrotesk',
    radiusDelta: 1.0,
  ),
  StudioDesignTheme(
    name: 'Candy Pop 30',
    referenceAsset: 'assets/studio_reference_themes/candy_shades.jpg',
    subtitle: 'Cotton Candy #F472B6 · Spearmint #2FA889 · Violet #7A4BA4',
    styleKind: PosterStyleKind.pastelClay,
    tokenSetName: '30 Shades Candy',
    canvasTop: 0xFFFFE6F2,
    canvasBottom: 0xFFE8FAFF,
    accentPrimary: 0xFFE74694,
    accentSecondary: 0xFF7A4BA4,
    accentBadge: 0xFF7FB81E,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFFFF5FA,
    cardBorder: 0xFFF472B6,
    topLeftPillColors: [0xFFE74694, 0xFFBC1E4F],
    topRightPillColors: [0xFF7FB81E, 0xFF2FA889],
    topRightPillDarkText: false,
    kpiColors: [0xFFFCE7F3, 0xFFE0F2FE, 0xFFFEF3C7, 0xFFECFDF5],
    pedestalColor: 0xFF7A4BA4,
    railTop: 0xFF7A4BA4,
    railBottom: 0xFFBC1E4F,
    railPillTop: 0xFF7FB81E,
    railPillBottom: 0xFF2FA889,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFF472B6,
    useNeumorph: true,
    fontFamily: 'Poppins',
    radiusDelta: 3.0,
  ),
  StudioDesignTheme(
    name: 'Cool Water 30',
    referenceAsset: 'assets/studio_reference_themes/water_shades.jpg',
    subtitle: 'Pure Water #ECF4F9 · Crystal Lake #3ACAE7 · Turquoise #00B7D6',
    styleKind: PosterStyleKind.creamTeal,
    tokenSetName: '30 Shades Cool Water',
    canvasTop: 0xFFECF4F9,
    canvasBottom: 0xFFC5D5FA,
    accentPrimary: 0xFF00B7D6,
    accentSecondary: 0xFF356CD7,
    accentBadge: 0xFF3ACAE7,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFDAEAF5,
    cardBorder: 0xFF6DBEF4,
    topLeftPillColors: [0xFF0A568E, 0xFF0B889B],
    topRightPillColors: [0xFF94E2DE, 0xFFAAD7EE],
    topRightPillDarkText: true,
    kpiColors: [0xFFECF4F9, 0xFFE3F4FC, 0xFFE8EEFD, 0xFFE6FAF6],
    pedestalColor: 0xFF09566C,
    railTop: 0xFF0A568E,
    railBottom: 0xFF0D194E,
    railPillTop: 0xFF86E4D9,
    railPillBottom: 0xFF3ACAE7,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF09364F,
    workspaceSurface: 0xFFF8FCFF,
    workspaceBorder: 0xFFAAD7EE,
    useNeumorph: true,
    fontFamily: 'Outfit',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Sapphire Blue 30',
    referenceAsset: 'assets/studio_reference_themes/blue_shades.jpg',
    subtitle: 'Baby Blue #DCEAF7 · Cobalt #085AE0 · Periwinkle #798CE6',
    styleKind: PosterStyleKind.berryWave,
    tokenSetName: '30 Shades Blue',
    canvasTop: 0xFFDCEAF7,
    canvasBottom: 0xFFB8D4F1,
    accentPrimary: 0xFF085AE0,
    accentSecondary: 0xFF798CE6,
    accentBadge: 0xFF30B7DC,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFECF4FD,
    cardBorder: 0xFF83B4EE,
    topLeftPillColors: [0xFF0834A1, 0xFF085AE0],
    topRightPillColors: [0xFFDCEAF7, 0xFFA9CEF4],
    topRightPillDarkText: true,
    kpiColors: [0xFFECF4FD, 0xFFE6ECFC, 0xFFE3F6FB, 0xFFE8F4FD],
    pedestalColor: 0xFF0A1D56,
    railTop: 0xFF0940C5,
    railBottom: 0xFF0A1432,
    railPillTop: 0xFF4CC9E6,
    railPillBottom: 0xFF2A8CEB,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF0A1432,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFF94C0F2,
    useNeumorph: true,
    fontFamily: 'Sora',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Pastel Dream 30',
    referenceAsset: 'assets/studio_reference_themes/soft_glass_board.jpg',
    subtitle: 'Cream #F5ECD7 · Lavender #D8C7E8 · Baby Pink #F7D1DA · Mint',
    styleKind: PosterStyleKind.pastelClay,
    tokenSetName: '30 Shades Pastel',
    canvasTop: 0xFFF5ECD7,
    canvasBottom: 0xFFC7CEEA,
    accentPrimary: 0xFF8B7CF6,
    accentSecondary: 0xFFEABEC3,
    accentBadge: 0xFFF9E48E,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFFBF7F2,
    cardBorder: 0xFFD8C7E8,
    topLeftPillColors: [0xFFD8C7E8, 0xFFC4CBEA],
    topRightPillColors: [0xFFD2E5D0, 0xFFCBE1DA],
    topRightPillDarkText: true,
    kpiColors: [0xFFF7D1DA, 0xFFCFE0EC, 0xFFF9E48E, 0xFFD2E5D0],
    pedestalColor: 0xFFD5C3DF,
    railTop: 0xFFC7CEEA,
    railBottom: 0xFFD8C7E8,
    railPillTop: 0xFFF7D1DA,
    railPillBottom: 0xFFFAD5C5,
    railText: 0xFF2B2B3A,
    railActiveText: 0xFF2B123F,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFD8C7E8,
    useNeumorph: true,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 3.0,
  ),
  StudioDesignTheme(
    name: 'Neon Voltage 30',
    referenceAsset: 'assets/studio_reference_themes/neon_shades.jpg',
    subtitle: 'Black Neon #16181E · Cyber Purple #A600FF · Electric Aqua',
    styleKind: PosterStyleKind.royalPurple,
    tokenSetName: '30 Shades Neon',
    canvasTop: 0xFF0E1017,
    canvasBottom: 0xFF16181E,
    accentPrimary: 0xFFA600FF,
    accentSecondary: 0xFF00F0FF,
    accentBadge: 0xFFA4FF00,
    cardSurfaceTop: 0xFF1B1E29,
    cardSurfaceBottom: 0xFF12141C,
    cardBorder: 0xFF00F0FF,
    topLeftPillColors: [0xFF4B00B5, 0xFFA600FF],
    topRightPillColors: [0xFFFF0099, 0xFFFF6A00],
    topRightPillDarkText: false,
    kpiColors: [0xFF1C2030, 0xFF18242E, 0xFF27182A, 0xFF16281F],
    pedestalColor: 0xFF6600FF,
    railTop: 0xFF4B00B5,
    railBottom: 0xFF16181E,
    railPillTop: 0xFFA4FF00,
    railPillBottom: 0xFF00E639,
    railText: 0xFFF4F7FA,
    railActiveText: 0xFF16181E,
    workspaceSurface: 0xFF151821,
    workspaceBorder: 0xFFA600FF,
    isDarkPassCard: true,
    isDarkKpiCard: true,
    frameColor: 0xFF00F0FF,
    fontFamily: 'SpaceGrotesk',
    radiusDelta: 1.0,
  ),
  // Owner reference language pack: the latest uploaded references are mapped
  // into reusable systems instead of being flattened into one poster image.
  StudioDesignTheme(
    name: 'Soft Blue Login Glass',
    referenceAsset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338999_1798042150645.jpg',
    subtitle: 'Ice blue glass · white space · cobalt action controls',
    styleKind: PosterStyleKind.neumorphIce,
    tokenSetName: 'Owner Blue Glass',
    canvasTop: 0xFFF6FAFF,
    canvasBottom: 0xFFDCE9FF,
    accentPrimary: 0xFF155EEF,
    accentSecondary: 0xFF68A7FF,
    accentBadge: 0xFFB9D7FF,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFEAF2FF,
    cardBorder: 0xFFBFD5F7,
    topLeftPillColors: [0xFFDCEBFF, 0xFFFFFFFF],
    topRightPillColors: [0xFFB7D5FF, 0xFFEAF3FF],
    topRightPillDarkText: true,
    kpiColors: [0xFFE7F0FF, 0xFFF1F7FF, 0xFFDCEBFF, 0xFFE8F7FF],
    pedestalColor: 0xFFB9D7FF,
    railTop: 0xFF155EEF,
    railBottom: 0xFF0C2E76,
    railPillTop: 0xFF7EB6FF,
    railPillBottom: 0xFF2F75E8,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF0C2E76,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFBFD5F7,
    useNeumorph: true,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 4.0,
    surfaceStyle: StudioSurfaceStyle.neumorph,
    borderStyle: StudioBorderStyle.glassRim,
    textEffectMode: StudioTextEffectMode.neumorphEmboss,
    glossSheenIntensity: 0.7,
  ),
  StudioDesignTheme(
    name: 'Midnight Focus Arc',
    referenceAsset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338998_1798042150662.jpg',
    subtitle: 'Midnight navy · cyan rim · violet-magenta focus glow',
    styleKind: PosterStyleKind.cosmicNeonGlass,
    tokenSetName: 'Owner Midnight Arc',
    canvasTop: 0xFF050B2A,
    canvasBottom: 0xFF4A087A,
    accentPrimary: 0xFF22D3EE,
    accentSecondary: 0xFFE900FF,
    accentBadge: 0xFF6D5DFB,
    cardSurfaceTop: 0xFF15224D,
    cardSurfaceBottom: 0xFF0A1230,
    cardBorder: 0xFF24D7FF,
    topLeftPillColors: [0xFF122C68, 0xFF2669B3],
    topRightPillColors: [0xFF7B1FE8, 0xFFD900FF],
    topRightPillDarkText: false,
    kpiColors: [0xFF152A54, 0xFF102E42, 0xFF32174B, 0xFF1B214C],
    pedestalColor: 0xFF6E2DE2,
    railTop: 0xFF111D50,
    railBottom: 0xFF050817,
    railPillTop: 0xFF27D8FF,
    railPillBottom: 0xFF7136FF,
    railText: 0xFFEAF7FF,
    railActiveText: 0xFF071027,
    workspaceSurface: 0xFF0B1534,
    workspaceBorder: 0xFF1BD8FF,
    isDarkPassCard: true,
    isDarkKpiCard: true,
    frameColor: 0xFFE900FF,
    fontFamily: 'SpaceGrotesk',
    usePosterArch: true,
    useSCurve: true,
    borderStyle: StudioBorderStyle.dualUnderGlow,
    textEffectMode: StudioTextEffectMode.neonGlow,
    rimGlowIntensity: 1.0,
    gridOpacity: 0.08,
  ),
  StudioDesignTheme(
    name: 'Lavender Nutrition Pop',
    referenceAsset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338914_1798042150719.jpg',
    subtitle: 'Lavender nutrition card · playful rounded type · clean CTA',
    styleKind: PosterStyleKind.pastelClay,
    tokenSetName: 'Owner Lavender Pop',
    canvasTop: 0xFFD8BCE7,
    canvasBottom: 0xFF858CEB,
    accentPrimary: 0xFF54238F,
    accentSecondary: 0xFF8C7AE8,
    accentBadge: 0xFFB9E94D,
    cardSurfaceTop: 0xFFFDFBFF,
    cardSurfaceBottom: 0xFFEBDDF5,
    cardBorder: 0xFFC7A7DE,
    topLeftPillColors: [0xFFEEDBFA, 0xFFD0B2E7],
    topRightPillColors: [0xFFC7F27F, 0xFFA7D93F],
    topRightPillDarkText: true,
    kpiColors: [0xFFF0DDF8, 0xFFE3D9FF, 0xFFD7E6FF, 0xFFE8F5C6],
    pedestalColor: 0xFF7655C9,
    railTop: 0xFF5B2A91,
    railBottom: 0xFF32144F,
    railPillTop: 0xFFC5F27D,
    railPillBottom: 0xFF81C934,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF32144F,
    workspaceSurface: 0xFFFFFCFF,
    workspaceBorder: 0xFFC7A7DE,
    useNeumorph: true,
    fontFamily: 'Poppins',
    radiusDelta: 5.0,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.gradient,
  ),
  StudioDesignTheme(
    name: 'Citrus Product Bands',
    referenceAsset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338721_1798042150961.jpg',
    subtitle: 'Fruit bands · coral pink · mango orange · avocado green',
    styleKind: PosterStyleKind.twinGlossPlates,
    tokenSetName: 'Owner Citrus Bands',
    canvasTop: 0xFFFFE4A5,
    canvasBottom: 0xFFFFB54A,
    accentPrimary: 0xFFE34878,
    accentSecondary: 0xFF5CAC45,
    accentBadge: 0xFFFFA219,
    cardSurfaceTop: 0xFFFFFEF5,
    cardSurfaceBottom: 0xFFFFE7D0,
    cardBorder: 0xFFFFAA4A,
    topLeftPillColors: [0xFFFFB347, 0xFFFF6A3D],
    topRightPillColors: [0xFFFFC6D6, 0xFFE34878],
    topRightPillDarkText: false,
    kpiColors: [0xFFFFE1A8, 0xFFFFD1E1, 0xFFD8F0C8, 0xFFFFE4C2],
    pedestalColor: 0xFFE77E2C,
    railTop: 0xFFE34878,
    railBottom: 0xFF9C2D59,
    railPillTop: 0xFFFFD23F,
    railPillBottom: 0xFFFF8A21,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF70213C,
    workspaceSurface: 0xFFFFFCF7,
    workspaceBorder: 0xFFFFB37A,
    fontFamily: 'Outfit',
    useSCurve: true,
    radiusDelta: 3.0,
    surfaceStyle: StudioSurfaceStyle.glossPlate,
    borderStyle: StudioBorderStyle.gradient,
    glossSheenIntensity: 0.8,
  ),
  StudioDesignTheme(
    name: 'Neon Panel Studio',
    referenceAsset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338290_1798042151672.jpg',
    subtitle: 'Charcoal panels · lime edge light · cyan/magenta accents',
    styleKind: PosterStyleKind.matteSlateGlow,
    tokenSetName: 'Owner Neon Panel',
    canvasTop: 0xFF11151D,
    canvasBottom: 0xFF242B35,
    accentPrimary: 0xFFB7FF00,
    accentSecondary: 0xFF00E5FF,
    accentBadge: 0xFFFF4B00,
    cardSurfaceTop: 0xFF303742,
    cardSurfaceBottom: 0xFF171C24,
    cardBorder: 0xFF5D6B78,
    topLeftPillColors: [0xFF252E37, 0xFF4CFF00],
    topRightPillColors: [0xFF173D4A, 0xFF00D8FF],
    topRightPillDarkText: true,
    kpiColors: [0xFF202731, 0xFF26352C, 0xFF32261E, 0xFF24263A],
    pedestalColor: 0xFFB7FF00,
    railTop: 0xFF1D252E,
    railBottom: 0xFF0B0E13,
    railPillTop: 0xFFB7FF00,
    railPillBottom: 0xFF00D8FF,
    railText: 0xFFE7EEF5,
    railActiveText: 0xFF11151D,
    workspaceSurface: 0xFF1A2028,
    workspaceBorder: 0xFFB7FF00,
    isDarkPassCard: true,
    isDarkKpiCard: true,
    frameColor: 0xFF00E5FF,
    fontFamily: 'SpaceGrotesk',
    borderStyle: StudioBorderStyle.dualUnderGlow,
    textEffectMode: StudioTextEffectMode.neonGlow,
    rimGlowIntensity: 0.95,
    gridOpacity: 0.1,
  ),
  StudioDesignTheme(
    name: 'Botanical Daisy Glass',
    referenceAsset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338305_1798042151277.jpg',
    subtitle: 'Daisy shadows · fresh lime field · white organic surfaces',
    styleKind: PosterStyleKind.emeraldPearl,
    tokenSetName: 'Owner Botanical Daisy',
    canvasTop: 0xFFE5F6B5,
    canvasBottom: 0xFF7CC52D,
    accentPrimary: 0xFF2D8E2F,
    accentSecondary: 0xFFF2C900,
    accentBadge: 0xFF9BE33E,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFF0F9DA,
    cardBorder: 0xFFA9D66C,
    topLeftPillColors: [0xFFFFFFFF, 0xFFDFF2A9],
    topRightPillColors: [0xFFB9E56D, 0xFFF6D534],
    topRightPillDarkText: true,
    kpiColors: [0xFFF6FBEF, 0xFFE4F2C9, 0xFFFFF4B8, 0xFFE2F6D9],
    pedestalColor: 0xFF4B9F2B,
    railTop: 0xFF4F9C2C,
    railBottom: 0xFF1E5D2A,
    railPillTop: 0xFFE8F95C,
    railPillBottom: 0xFF8EDB35,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF214A24,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFA9D66C,
    useNeumorph: true,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 4.0,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
  ),
  StudioDesignTheme(
    name: 'Petal Pink Glass',
    referenceAsset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338309_1798042151337.jpg',
    subtitle: 'Dewy white petals · hot pink field · soft beauty campaign',
    styleKind: PosterStyleKind.berryWave,
    tokenSetName: 'Owner Petal Pink',
    canvasTop: 0xFFFFD8EC,
    canvasBottom: 0xFFF00086,
    accentPrimary: 0xFFD40073,
    accentSecondary: 0xFFFF8EC8,
    accentBadge: 0xFFFFC0E5,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFFFEEF8,
    cardBorder: 0xFFFF9ED1,
    topLeftPillColors: [0xFFFFD1EA, 0xFFFFFFFF],
    topRightPillColors: [0xFFFFA7D4, 0xFFFF4EAA],
    topRightPillDarkText: false,
    kpiColors: [0xFFFFEAF5, 0xFFFFD7EC, 0xFFFBE5F0, 0xFFFFCDE7],
    pedestalColor: 0xFFE43791,
    railTop: 0xFFDA197A,
    railBottom: 0xFF79104E,
    railPillTop: 0xFFFFB8E3,
    railPillBottom: 0xFFFF4AA8,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF5F0A3F,
    workspaceSurface: 0xFFFFFBFE,
    workspaceBorder: 0xFFFF9ED1,
    useNeumorph: true,
    fontFamily: 'Poppins',
    radiusDelta: 5.0,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
  ),
  StudioDesignTheme(
    name: 'Royal Blue Gold Frame',
    referenceAsset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338291_1798042151690.jpg',
    subtitle: 'White canvas · sapphire ribbon · restrained gold keyline',
    styleKind: PosterStyleKind.creamTeal,
    tokenSetName: 'Owner Royal Frame',
    canvasTop: 0xFFFFFFFF,
    canvasBottom: 0xFFE8F0FB,
    accentPrimary: 0xFF0B4EA2,
    accentSecondary: 0xFF1B78D0,
    accentBadge: 0xFFD9A72C,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFF3F7FC,
    cardBorder: 0xFFD9A72C,
    topLeftPillColors: [0xFF0B4EA2, 0xFF1F7BD0],
    topRightPillColors: [0xFFFFF7D7, 0xFFE2B843],
    topRightPillDarkText: true,
    kpiColors: [0xFFEAF3FF, 0xFFF8F1D5, 0xFFE2F2FF, 0xFFF4F7FB],
    pedestalColor: 0xFF0B4EA2,
    railTop: 0xFF0B4EA2,
    railBottom: 0xFF062B62,
    railPillTop: 0xFFE8C456,
    railPillBottom: 0xFFC79520,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF062B62,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFD9A72C,
    fontFamily: 'Sora',
    usePosterArch: true,
    radiusDelta: 2.0,
    borderStyle: StudioBorderStyle.gradient,
    textEffectMode: StudioTextEffectMode.metallic,
  ),
  StudioDesignTheme(
    name: 'Magenta Gold Frame',
    referenceAsset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338286_1798042151844.jpg',
    subtitle: 'Hot magenta · white inset · gold editorial rim',
    styleKind: PosterStyleKind.rubyArch,
    tokenSetName: 'Owner Magenta Frame',
    canvasTop: 0xFFFFF8FD,
    canvasBottom: 0xFFFF0099,
    accentPrimary: 0xFFE60087,
    accentSecondary: 0xFF9B2B9E,
    accentBadge: 0xFFE5B83F,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFFFE8F6,
    cardBorder: 0xFFE5B83F,
    topLeftPillColors: [0xFFE60087, 0xFFFA3BAC],
    topRightPillColors: [0xFFFFF1FA, 0xFFFFB2DF],
    topRightPillDarkText: true,
    kpiColors: [0xFFFFE6F4, 0xFFFFD4EB, 0xFFF7E5F8, 0xFFFFEED2],
    pedestalColor: 0xFFB10D78,
    railTop: 0xFFE60087,
    railBottom: 0xFF6A084F,
    railPillTop: 0xFFFFD06D,
    railPillBottom: 0xFFE09B21,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF650543,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFE5B83F,
    fontFamily: 'SpaceGrotesk',
    usePosterArch: true,
    radiusDelta: 3.0,
    borderStyle: StudioBorderStyle.gradient,
    textEffectMode: StudioTextEffectMode.metallic,
  ),
  StudioDesignTheme(
    name: 'Purple Grape Splash',
    referenceAsset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338277_1798042152141.jpg',
    subtitle: 'Grape splash · pale lilac field · rich purple product focus',
    styleKind: PosterStyleKind.berryWave,
    tokenSetName: 'Owner Grape Splash',
    canvasTop: 0xFFF0E9FF,
    canvasBottom: 0xFFD8C4F1,
    accentPrimary: 0xFF5B1A9B,
    accentSecondary: 0xFF9C4DCC,
    accentBadge: 0xFFD8B7FF,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFF3E8FF,
    cardBorder: 0xFFB98ADE,
    topLeftPillColors: [0xFF6C22A5, 0xFFB752D0],
    topRightPillColors: [0xFFE7D3FF, 0xFFCBA3EC],
    topRightPillDarkText: true,
    kpiColors: [0xFFF5EFFF, 0xFFECE0FF, 0xFFE3D5F7, 0xFFF4E2FF],
    pedestalColor: 0xFF6D2A9F,
    railTop: 0xFF60208D,
    railBottom: 0xFF2E1149,
    railPillTop: 0xFFD9A6FF,
    railPillBottom: 0xFF9B4CCC,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF2E1149,
    workspaceSurface: 0xFFFFFCFF,
    workspaceBorder: 0xFFB98ADE,
    fontFamily: 'Poppins',
    radiusDelta: 4.0,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
  ),
  StudioDesignTheme(
    name: 'Orange Fruit Glow',
    referenceAsset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338304_1798042151441.jpg',
    subtitle: 'Tangerine glow · cream fruit highlights · warm campaign cards',
    styleKind: PosterStyleKind.twinGlossPlates,
    tokenSetName: 'Owner Orange Glow',
    canvasTop: 0xFFFFE5B8,
    canvasBottom: 0xFFFF6A00,
    accentPrimary: 0xFFE85B00,
    accentSecondary: 0xFFFFB21A,
    accentBadge: 0xFFFFE27A,
    cardSurfaceTop: 0xFFFFFCF4,
    cardSurfaceBottom: 0xFFFFE9C7,
    cardBorder: 0xFFFFA13B,
    topLeftPillColors: [0xFFFFC248, 0xFFFF7724],
    topRightPillColors: [0xFFFFEAB3, 0xFFFFB329],
    topRightPillDarkText: true,
    kpiColors: [0xFFFFE7B7, 0xFFFFD49C, 0xFFFFF1C9, 0xFFFFD0A1],
    pedestalColor: 0xFFE3620B,
    railTop: 0xFFE85B00,
    railBottom: 0xFF8E2800,
    railPillTop: 0xFFFFE372,
    railPillBottom: 0xFFFF991A,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF6B1D00,
    workspaceSurface: 0xFFFFFCF7,
    workspaceBorder: 0xFFFFA13B,
    fontFamily: 'Outfit',
    radiusDelta: 3.0,
    surfaceStyle: StudioSurfaceStyle.glossPlate,
    borderStyle: StudioBorderStyle.gradient,
    glossSheenIntensity: 0.8,
  ),
  StudioDesignTheme(
    name: 'Halo Cyan Magenta',
    referenceAsset:
        'assets/material_pack/inbox/PulseVault/owner_reference_batch/owner_ref_batch_1000338282_1798042152069.jpg',
    subtitle: 'White halo canvas · cyan edge · violet-to-blue aura',
    styleKind: PosterStyleKind.neumorphIce,
    tokenSetName: 'Owner Halo Aura',
    canvasTop: 0xFFFFFFFF,
    canvasBottom: 0xFFEAF8FF,
    accentPrimary: 0xFF00BFEA,
    accentSecondary: 0xFF7E3BFF,
    accentBadge: 0xFFFF36B7,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFF3FBFF,
    cardBorder: 0xFF9CE6F7,
    topLeftPillColors: [0xFFE9FBFF, 0xFFBCEFFF],
    topRightPillColors: [0xFFECDFFF, 0xFFD2B4FF],
    topRightPillDarkText: true,
    kpiColors: [0xFFE5FAFF, 0xFFEDE6FF, 0xFFFFE7F5, 0xFFF1FBFF],
    pedestalColor: 0xFF7C4DFF,
    railTop: 0xFF0BAFD8,
    railBottom: 0xFF332079,
    railPillTop: 0xFFB5F5FF,
    railPillBottom: 0xFF8C4DFF,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF22134F,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFF9CE6F7,
    useNeumorph: true,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 5.0,
    surfaceStyle: StudioSurfaceStyle.neumorph,
    borderStyle: StudioBorderStyle.glassRim,
    rimGlowIntensity: 0.95,
  ),
  // --- 9-Image Visual Language Systems (Liquid Glass, Mosaic, Leaf Banner, Recenter, Water-Drop, Red/Blue Mirror Tones) ---
  StudioDesignTheme(
    name: 'Liquid Glass UI Kit',
    subtitle:
        'Metallic frost grid · prismatic caustic glass · luminous dual glow',
    styleKind: PosterStyleKind.liquidGlassKit,
    tokenSetName: '30 Shades Cool Water',
    canvasTop: 0xFFB8CADE,
    canvasBottom: 0xFF8FA7C0,
    accentPrimary: 0xFF38BDF8,
    accentSecondary: 0xFF9B74FF,
    accentBadge: 0xFFFF7A6B,
    cardSurfaceTop: 0xE6FFFFFF,
    cardSurfaceBottom: 0xB8E0F2FE,
    cardBorder: 0xEEFFFFFF,
    topLeftPillColors: [0xFFFFC46B, 0xFFFF6B78],
    topRightPillColors: [0xFF6684FF, 0xFF6AE3FF],
    topRightPillDarkText: false,
    kpiColors: [0xFFFFB284, 0xFF6AE3FF, 0xFF69F5CE, 0xFF9B74FF],
    pedestalColor: 0xFF1A6AC9,
    railTop: 0xFF0F264A,
    railBottom: 0xFF071A38,
    railPillTop: 0xFF6AE3FF,
    railPillBottom: 0xFF4B46D9,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF071A38,
    workspaceSurface: 0xCCFFFFFF,
    workspaceBorder: 0xEEFFFFFF,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 6.0,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    rimGlowIntensity: 1.0,
    glossSheenIntensity: 0.92,
  ),
  StudioDesignTheme(
    name: 'Emerald Frosted Mosaic 5x5',
    subtitle:
        'Pearl grid · 5x5 sculpted frosted tiles · lime-emerald radiant core',
    styleKind: PosterStyleKind.frostedMosaicLime,
    tokenSetName: '30 Shades Green',
    canvasTop: 0xFFF8FAF9,
    canvasBottom: 0xFFE9F7EA,
    accentPrimary: 0xFF16A34A,
    accentSecondary: 0xFF84CC16,
    accentBadge: 0xFFD4F128,
    cardSurfaceTop: 0xE6FFFFFF,
    cardSurfaceBottom: 0xD9DCFCE7,
    cardBorder: 0xFFFFFFFF,
    topLeftPillColors: [0xFF0D7A22, 0xFF3ED416],
    topRightPillColors: [0xFFBBF7D0, 0xFFD4F128],
    topRightPillDarkText: true,
    kpiColors: [0xFFDCFCE7, 0xFFECFCCB, 0xFFD1FAE5, 0xFFE2FBE6],
    pedestalColor: 0xFF15803D,
    railTop: 0xFF15803D,
    railBottom: 0xFF064E3B,
    railPillTop: 0xFF3ED416,
    railPillBottom: 0xFFD4F128,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF064E3B,
    workspaceSurface: 0xEBF7FFF8,
    workspaceBorder: 0xFFFFFFFF,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 4.0,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    gridOpacity: 0.14,
  ),
  StudioDesignTheme(
    name: 'Frosted Cyan Mosaic Pattern',
    subtitle: 'Figma light grid · 5x5 aqua-to-mint frosted glass mosaic',
    styleKind: PosterStyleKind.frostedMosaicCyan,
    tokenSetName: '30 Shades Cool Water',
    canvasTop: 0xFFFFFFFF,
    canvasBottom: 0xFFE6FCFF,
    accentPrimary: 0xFF18C6E8,
    accentSecondary: 0xFF2DD99A,
    accentBadge: 0xFF6BE5FA,
    cardSurfaceTop: 0xEEFFFFFF,
    cardSurfaceBottom: 0xD9E0F7FA,
    cardBorder: 0xFFFFFFFF,
    topLeftPillColors: [0xFF6BE5FA, 0xFF18C6E8],
    topRightPillColors: [0xFFCCFBF1, 0xFF2DD99A],
    topRightPillDarkText: true,
    kpiColors: [0xFFE0F7FA, 0xFFD1FAE5, 0xFFE0F2FE, 0xFFECFEFF],
    pedestalColor: 0xFF0891B2,
    railTop: 0xFF0E7490,
    railBottom: 0xFF115E59,
    railPillTop: 0xFF6BE5FA,
    railPillBottom: 0xFF2DD99A,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF083344,
    workspaceSurface: 0xF2FFFFFF,
    workspaceBorder: 0xFF99F6E4,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 4.0,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    gridOpacity: 0.12,
  ),
  StudioDesignTheme(
    name: 'Leaf Banner Azure Glass',
    subtitle:
        'Asymmetric leaf corners · corner starburst flares · curved sheen',
    styleKind: PosterStyleKind.leafVectorBanner,
    tokenSetName: '30 Shades Blue',
    canvasTop: 0xFFB8C3CD,
    canvasBottom: 0xFF7D8995,
    accentPrimary: 0xFF006CE0,
    accentSecondary: 0xFF21A6FF,
    accentBadge: 0xFF4CE0EC,
    cardSurfaceTop: 0xFF21A6FF,
    cardSurfaceBottom: 0xFF006CE0,
    cardBorder: 0xEEFFFFFF,
    topLeftPillColors: [0xFF21A6FF, 0xFF006CE0],
    topRightPillColors: [0xFF4CE0EC, 0xFF0099AD],
    topRightPillDarkText: false,
    kpiColors: [0xFF21A6FF, 0xFF839EB3, 0xFF4CE0EC, 0xFF9C94FF],
    pedestalColor: 0xFF006CE0,
    railTop: 0xFF0F2B5B,
    railBottom: 0xFF091B3A,
    railPillTop: 0xFF21A6FF,
    railPillBottom: 0xFF4CE0EC,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF061530,
    workspaceSurface: 0xEBFFFFFF,
    workspaceBorder: 0xEEFFFFFF,
    fontFamily: 'SpaceGrotesk',
    radiusDelta: 4.0,
    surfaceStyle: StudioSurfaceStyle.glossPlate,
    borderStyle: StudioBorderStyle.glassRim,
    rimGlowIntensity: 1.0,
    glossSheenIntensity: 0.90,
  ),
  StudioDesignTheme(
    name: 'Leaf Banner Crimson Tangerine',
    subtitle:
        'Rose-magenta #E05285 · sunset tangerine #FFA86B · asymmetric flare frame',
    styleKind: PosterStyleKind.leafVectorBanner,
    tokenSetName: '30 Shades Red',
    canvasTop: 0xFFC8D0D8,
    canvasBottom: 0xFF8A939E,
    accentPrimary: 0xFFE05285,
    accentSecondary: 0xFFF55B0A,
    accentBadge: 0xFFFFA86B,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFFFF1F5,
    cardBorder: 0xEEFFFFFF,
    topLeftPillColors: [0xFFE05285, 0xFFBE0E44],
    topRightPillColors: [0xFFFFA86B, 0xFFF55B0A],
    topRightPillDarkText: false,
    kpiColors: [0xFFE05285, 0xFFFFA86B, 0xFF9C94FF, 0xFF4CE0EC],
    pedestalColor: 0xFFBE0E44,
    railTop: 0xFF9F1239,
    railBottom: 0xFF4C0519,
    railPillTop: 0xFFFFA86B,
    railPillBottom: 0xFFE05285,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xEBFFFFFF,
    workspaceBorder: 0xEEFFFFFF,
    fontFamily: 'SpaceGrotesk',
    radiusDelta: 4.0,
    surfaceStyle: StudioSurfaceStyle.glossPlate,
    borderStyle: StudioBorderStyle.glassRim,
    rimGlowIntensity: 0.95,
    glossSheenIntensity: 0.88,
  ),
  StudioDesignTheme(
    name: 'Recenter Mint Soft Deck',
    subtitle:
        'Mint graph grid · layered soft white cards · deep pine #142E22 CTA',
    styleKind: PosterStyleKind.recenterSoftDeck,
    tokenSetName: '30 Shades Pastel',
    canvasTop: 0xFFEBF9EC,
    canvasBottom: 0xFFD9F3DC,
    accentPrimary: 0xFF142E22,
    accentSecondary: 0xFF55C57A,
    accentBadge: 0xFF81E6A5,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFF4FFF5,
    cardBorder: 0xFFFFFFFF,
    topLeftPillColors: [0xFF142E22, 0xFF1E4633],
    topRightPillColors: [0xFFE4FBE6, 0xFFC7F4CC],
    topRightPillDarkText: true,
    kpiColors: [0xFFE4FBE6, 0xFFFFF3D6, 0xFFEAEFFF, 0xFFFFEFE5],
    pedestalColor: 0xFF142E22,
    railTop: 0xFF142E22,
    railBottom: 0xFF0A1B14,
    railPillTop: 0xFF81E6A5,
    railPillBottom: 0xFF34D399,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF0A1B14,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFFFFFFF,
    fontFamily: 'Outfit',
    radiusDelta: 6.0,
    useNeumorph: true,
    surfaceStyle: StudioSurfaceStyle.skeuoMatte,
    borderStyle: StudioBorderStyle.solid,
    gridOpacity: 0.10,
  ),
  StudioDesignTheme(
    name: 'Water-Drop Crystal Login',
    subtitle:
        'Sky crystal glass · organic water splashes · glossy #0061FF CTA pills',
    styleKind: PosterStyleKind.waterDropGlass,
    tokenSetName: '30 Shades Blue',
    canvasTop: 0xFFEDF4FF,
    canvasBottom: 0xFFD4E6FF,
    accentPrimary: 0xFF0061FF,
    accentSecondary: 0xFF00D2FF,
    accentBadge: 0xFF38BDF8,
    cardSurfaceTop: 0xF0FFFFFF,
    cardSurfaceBottom: 0xE6EFF6FF,
    cardBorder: 0xFFFFFFFF,
    topLeftPillColors: [0xFF00D2FF, 0xFF0061FF],
    topRightPillColors: [0xFFFFFFFF, 0xFFE0F2FE],
    topRightPillDarkText: true,
    kpiColors: [0xFFEFF6FF, 0xFFE0F2FE, 0xFFF0F9FF, 0xFFE6F4FF],
    pedestalColor: 0xFF0061FF,
    railTop: 0xFF0284C7,
    railBottom: 0xFF0C2E76,
    railPillTop: 0xFF00D2FF,
    railPillBottom: 0xFF0061FF,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xEEFFFFFF,
    workspaceBorder: 0xFFFFFFFF,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 6.0,
    useNeumorph: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    rimGlowIntensity: 0.96,
    glossSheenIntensity: 0.85,
  ),
  StudioDesignTheme(
    name: 'Red Tone Velvet Mirror',
    subtitle:
        '#660000 to #FF9999 crimson pill spectrum · white rim · floor reflection',
    styleKind: PosterStyleKind.velvetToneMirror,
    tokenSetName: '30 Shades Red',
    canvasTop: 0xFFFFF8F9,
    canvasBottom: 0xFFFCE2E6,
    accentPrimary: 0xFFFF0000,
    accentSecondary: 0xFF990000,
    accentBadge: 0xFFFF4D4D,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFFFEFF1,
    cardBorder: 0xFFFFFFFF,
    topLeftPillColors: [0xFF990000, 0xFFCC0000],
    topRightPillColors: [0xFFFF4D4D, 0xFFFF9999],
    topRightPillDarkText: false,
    kpiColors: [0xFFFFE4E6, 0xFFFFD5DA, 0xFFFFECEE, 0xFFFFF1F2],
    pedestalColor: 0xFF990000,
    railTop: 0xFFCC0000,
    railBottom: 0xFF660000,
    railPillTop: 0xFFFF4D4D,
    railPillBottom: 0xFFFF0000,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFFFB3B8,
    fontFamily: 'Montserrat',
    radiusDelta: 5.0,
    useNeumorph: true,
    borderStyle: StudioBorderStyle.dualUnderGlow,
    rimGlowIntensity: 0.90,
  ),
  StudioDesignTheme(
    name: '30 Shades of Blue Luxury',
    subtitle:
        'Navy #0B1B4D · Peacock #045C7A · Blue Jay #257AFD · Glacier #7FD4F0',
    styleKind: PosterStyleKind.velvetToneMirror,
    tokenSetName: '30 Shades Blue',
    canvasTop: 0xFFEFF5FF,
    canvasBottom: 0xFFCBE0FA,
    accentPrimary: 0xFF0047AB,
    accentSecondary: 0xFF045C7A,
    accentBadge: 0xFF7FD4F0,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFEBF4FF,
    cardBorder: 0xFFFFFFFF,
    topLeftPillColors: [0xFF0B1B4D, 0xFF0047AB],
    topRightPillColors: [0xFF89CFF0, 0xFF7FD4F0],
    topRightPillDarkText: true,
    kpiColors: [0xFFE3EEFF, 0xFFD9F3FA, 0xFFE8F1FC, 0xFFE0F7FF],
    pedestalColor: 0xFF0B2D82,
    railTop: 0xFF0B2D82,
    railBottom: 0xFF091740,
    railPillTop: 0xFF64B5F6,
    railPillBottom: 0xFF257AFD,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF091740,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFB3D7FF,
    fontFamily: 'PlayfairDisplay',
    radiusDelta: 4.0,
    useNeumorph: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
  ),
  StudioDesignTheme(
    name: 'Blue Tone Crystal Mirror',
    subtitle: '#001F3F to #66CCFF vertical azure pill deck · mirror floor glow',
    styleKind: PosterStyleKind.velvetToneMirror,
    tokenSetName: '30 Shades Blue',
    canvasTop: 0xFFF2F8FF,
    canvasBottom: 0xFFD4E9FF,
    accentPrimary: 0xFF0066CC,
    accentSecondary: 0xFF3399FF,
    accentBadge: 0xFF66CCFF,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFEAF4FF,
    cardBorder: 0xFFFFFFFF,
    topLeftPillColors: [0xFF001F3F, 0xFF0047AB],
    topRightPillColors: [0xFF3399FF, 0xFF66CCFF],
    topRightPillDarkText: false,
    kpiColors: [0xFFE6F2FF, 0xFFDCF0FF, 0xFFEEF7FF, 0xFFE0F4FF],
    pedestalColor: 0xFF0047AB,
    railTop: 0xFF0047AB,
    railBottom: 0xFF001F3F,
    railPillTop: 0xFF66CCFF,
    railPillBottom: 0xFF0066CC,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF001F3F,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFF99CCFF,
    fontFamily: 'SpaceGrotesk',
    radiusDelta: 6.0,
    useNeumorph: true,
    borderStyle: StudioBorderStyle.dualUnderGlow,
    rimGlowIntensity: 0.92,
  ),
];

/// Curated 6-recipe & 6-tone surface presets directly scanned from the 9
/// owner reference images (Liquid Glass Kit, Leaf Banner, Recenter Pine, WaterDrop,
/// Red Tone Mirror #660000..#FF9999 & Blue Tone Mirror #001F3F..#66CCFF).
const kLiquidGlassSurfaceRecipes =
    <
      ({
        String label,
        int topColor,
        int bottomColor,
        int borderColor,
        int shadowColor,
        double frostBlur,
        bool cornerFlares,
        bool mosaicTiles,
        double rTL,
        double rTR,
        double rBR,
        double rBL,
      })
    >[
      (
        label: 'Surface 01 Peach',
        topColor: 0xFFFFC46B,
        bottomColor: 0xFFFF6B78,
        borderColor: 0xEEFFFFFF,
        shadowColor: 0x66FF6B78,
        frostBlur: 14.0,
        cornerFlares: false,
        mosaicTiles: false,
        rTL: 20.0,
        rTR: 20.0,
        rBR: 20.0,
        rBL: 20.0,
      ),
      (
        label: 'Blur Sky Recipe',
        topColor: 0xFF6684FF,
        bottomColor: 0xFF6AE3FF,
        borderColor: 0xEEFFFFFF,
        shadowColor: 0x6638BDF8,
        frostBlur: 18.0,
        cornerFlares: false,
        mosaicTiles: false,
        rTL: 20.0,
        rTR: 20.0,
        rBR: 20.0,
        rBL: 20.0,
      ),
      (
        label: 'Mint SurRecipe',
        topColor: 0xFF18BA88,
        bottomColor: 0xFF69F5CE,
        borderColor: 0xEEFFFFFF,
        shadowColor: 0x6610B981,
        frostBlur: 16.0,
        cornerFlares: false,
        mosaicTiles: false,
        rTL: 20.0,
        rTR: 20.0,
        rBR: 20.0,
        rBL: 20.0,
      ),
      (
        label: 'Iris Violet Glass',
        topColor: 0xFF4B46D9,
        bottomColor: 0xFF9B74FF,
        borderColor: 0xEEFFFFFF,
        shadowColor: 0x667C3AED,
        frostBlur: 16.0,
        cornerFlares: false,
        mosaicTiles: false,
        rTL: 20.0,
        rTR: 20.0,
        rBR: 20.0,
        rBL: 20.0,
      ),
      (
        label: 'Glass Blur 24',
        topColor: 0xFF071A38,
        bottomColor: 0xFF1A6AC9,
        borderColor: 0xCC93C5FD,
        shadowColor: 0x8838BDF8,
        frostBlur: 24.0,
        cornerFlares: true,
        mosaicTiles: false,
        rTL: 20.0,
        rTR: 20.0,
        rBR: 20.0,
        rBL: 20.0,
      ),
      (
        label: 'Highlight 12%',
        topColor: 0xFF0C0A09,
        bottomColor: 0xFFEA8C2A,
        borderColor: 0xDDFFFFFF,
        shadowColor: 0x77F59E0B,
        frostBlur: 14.0,
        cornerFlares: true,
        mosaicTiles: false,
        rTL: 20.0,
        rTR: 20.0,
        rBR: 20.0,
        rBL: 20.0,
      ),
      (
        label: 'Mosaic Lime 5x5',
        topColor: 0xFFD4F128,
        bottomColor: 0xFF16A34A,
        borderColor: 0xEEFFFFFF,
        shadowColor: 0x6622C55E,
        frostBlur: 12.0,
        cornerFlares: false,
        mosaicTiles: true,
        rTL: 18.0,
        rTR: 18.0,
        rBR: 18.0,
        rBL: 18.0,
      ),
      (
        label: 'Mosaic Cyan 5x5',
        topColor: 0xFF6BE5FA,
        bottomColor: 0xFF2DD99A,
        borderColor: 0xEEFFFFFF,
        shadowColor: 0x6618C6E8,
        frostBlur: 12.0,
        cornerFlares: false,
        mosaicTiles: true,
        rTL: 18.0,
        rTR: 18.0,
        rBR: 18.0,
        rBL: 18.0,
      ),
      (
        label: 'Leaf Azure Flare',
        topColor: 0xFF21A6FF,
        bottomColor: 0xFF006CE0,
        borderColor: 0xEEFFFFFF,
        shadowColor: 0x7721A6FF,
        frostBlur: 8.0,
        cornerFlares: true,
        mosaicTiles: false,
        rTL: 26.0,
        rTR: 3.0,
        rBR: 26.0,
        rBL: 3.0,
      ),
      (
        label: 'Leaf Crimson Flare',
        topColor: 0xFFE05285,
        bottomColor: 0xFFBE0E44,
        borderColor: 0xEEFFFFFF,
        shadowColor: 0x77E05285,
        frostBlur: 8.0,
        cornerFlares: true,
        mosaicTiles: false,
        rTL: 26.0,
        rTR: 3.0,
        rBR: 26.0,
        rBL: 3.0,
      ),
      (
        label: 'Recenter Pine CTA',
        topColor: 0xFF142E22,
        bottomColor: 0xFF1F4735,
        borderColor: 0xFFFFFFFF,
        shadowColor: 0x44142E22,
        frostBlur: 0.0,
        cornerFlares: false,
        mosaicTiles: false,
        rTL: 24.0,
        rTR: 24.0,
        rBR: 24.0,
        rBL: 24.0,
      ),
      (
        label: 'WaterDrop Pill',
        topColor: 0xFF00D2FF,
        bottomColor: 0xFF0061FF,
        borderColor: 0xEEFFFFFF,
        shadowColor: 0x880EA5E9,
        frostBlur: 10.0,
        cornerFlares: true,
        mosaicTiles: false,
        rTL: 99.0,
        rTR: 99.0,
        rBR: 99.0,
        rBL: 99.0,
      ),
    ];

/// Exact hex swatches extracted from Refs Images 7 (Red Tone), 8 (30 Blue), & 9 (Blue Tone).
const kReferenceToneSwatches = <({String group, String name, int hex})>[
  // Image 7: Red Tone Color Palette
  (group: 'Red Tone', name: 'RT #660000', hex: 0xFF660000),
  (group: 'Red Tone', name: 'RT #990000', hex: 0xFF990000),
  (group: 'Red Tone', name: 'RT #CC0000', hex: 0xFFCC0000),
  (group: 'Red Tone', name: 'RT #FF0000', hex: 0xFFFF0000),
  (group: 'Red Tone', name: 'RT #FF4D4D', hex: 0xFFFF4D4D),
  (group: 'Red Tone', name: 'RT #FF9999', hex: 0xFFFF9999),
  // Image 9: Blue Tone Color Palette
  (group: 'Blue Tone', name: 'BT #001F3F', hex: 0xFF001F3F),
  (group: 'Blue Tone', name: 'BT #003366', hex: 0xFF003366),
  (group: 'Blue Tone', name: 'BT #0047AB', hex: 0xFF0047AB),
  (group: 'Blue Tone', name: 'BT #0066CC', hex: 0xFF0066CC),
  (group: 'Blue Tone', name: 'BT #3399FF', hex: 0xFF3399FF),
  (group: 'Blue Tone', name: 'BT #66CCFF', hex: 0xFF66CCFF),
  // Image 8: 30 Shades of Blue Luxury highlights
  (group: '30 Blue Luxury', name: '04 Peacock Blue', hex: 0xFF045C7A),
  (group: '30 Blue Luxury', name: '11 Electric Blue', hex: 0xFF0057FF),
  (group: '30 Blue Luxury', name: '12 Blue Jay', hex: 0xFF257AFD),
  (group: '30 Blue Luxury', name: '21 Breeze Blue', hex: 0xFF64B5F6),
  (group: '30 Blue Luxury', name: '23 Lapis Blue', hex: 0xFF003594),
  (group: '30 Blue Luxury', name: '24 Steel Blue', hex: 0xFF3B6E9C),
  (group: '30 Blue Luxury', name: '26 Glacier Blue', hex: 0xFF7FD4F0),
  (group: '30 Blue Luxury', name: '29 Harbor Blue', hex: 0xFF1C5D88),
  (group: '30 Blue Luxury', name: '30 Slate Blue', hex: 0xFF3D526B),
];

/// Named tone swatch model for Red/Blue mirror decks and all 30 Luxury Blue shades.
class PaletteToneSwatch {
  const PaletteToneSwatch({
    required this.code,
    required this.name,
    required this.hex,
    this.darkText = false,
  });

  final String code;
  final String name;
  final int hex;
  final bool darkText;
}

/// Image 7 — Red Tone Color Palette (`#660000` .. `#FF9999`) with mirror reflection.
const kRedTonePalette = <PaletteToneSwatch>[
  PaletteToneSwatch(code: 'R1', name: 'Oxblood', hex: 0xFF660000),
  PaletteToneSwatch(code: 'R2', name: 'Dark Crimson', hex: 0xFF990000),
  PaletteToneSwatch(code: 'R3', name: 'Rich Scarlet', hex: 0xFFCC0000),
  PaletteToneSwatch(code: 'R4', name: 'Pure Red', hex: 0xFFFF0000),
  PaletteToneSwatch(
    code: 'R5',
    name: 'Coral Red',
    hex: 0xFFFF4D4D,
    darkText: true,
  ),
  PaletteToneSwatch(
    code: 'R6',
    name: 'Rose Pink',
    hex: 0xFFFF9999,
    darkText: true,
  ),
];

/// Image 9 — Blue Tone Color Palette (`#001F3F` .. `#66CCFF`) with mirror reflection.
const kBlueTonePalette = <PaletteToneSwatch>[
  PaletteToneSwatch(code: 'B1', name: 'Deep Navy', hex: 0xFF001F3F),
  PaletteToneSwatch(code: 'B2', name: 'Midnight', hex: 0xFF003366),
  PaletteToneSwatch(code: 'B3', name: 'Cobalt Blue', hex: 0xFF0047AB),
  PaletteToneSwatch(code: 'B4', name: 'Medium Azure', hex: 0xFF0066CC),
  PaletteToneSwatch(
    code: 'B5',
    name: 'Dodger Blue',
    hex: 0xFF3399FF,
    darkText: true,
  ),
  PaletteToneSwatch(
    code: 'B6',
    name: 'Ice Cyan',
    hex: 0xFF66CCFF,
    darkText: true,
  ),
];

/// Image 8 — Complete 30 Shades of Blue Luxury (`01 NAVY BLUE` .. `30 SLATE BLUE`).
const kThirtyShadesOfBlue = <PaletteToneSwatch>[
  PaletteToneSwatch(code: '01', name: 'NAVY BLUE', hex: 0xFF061642),
  PaletteToneSwatch(code: '02', name: 'ROYAL BLUE', hex: 0xFF123BA8),
  PaletteToneSwatch(code: '03', name: 'SAPPHIRE BLUE', hex: 0xFF032673),
  PaletteToneSwatch(code: '04', name: 'PEACOCK BLUE', hex: 0xFF04416E),
  PaletteToneSwatch(code: '05', name: 'TEAL BLUE', hex: 0xFF024F74),
  PaletteToneSwatch(code: '06', name: 'DENIM BLUE', hex: 0xFF033566),
  PaletteToneSwatch(code: '07', name: 'INDIGO BLUE', hex: 0xFF12337B),
  PaletteToneSwatch(code: '08', name: 'OCEAN BLUE', hex: 0xFF033670),
  PaletteToneSwatch(code: '09', name: 'MIDNIGHT BLUE', hex: 0xFF022460),
  PaletteToneSwatch(code: '10', name: 'COBALT BLUE', hex: 0xFF0133AB),
  PaletteToneSwatch(code: '11', name: 'ELECTRIC BLUE', hex: 0xFF0152DE),
  PaletteToneSwatch(code: '12', name: 'BLUE JAY', hex: 0xFF2C82DD),
  PaletteToneSwatch(
    code: '13',
    name: 'SKY BLUE',
    hex: 0xFF93B3ED,
    darkText: true,
  ),
  PaletteToneSwatch(
    code: '14',
    name: 'PERIWINKLE',
    hex: 0xFF879AE1,
    darkText: true,
  ),
  PaletteToneSwatch(code: '15', name: 'CORNFLOWER BLUE', hex: 0xFF557BD4),
  PaletteToneSwatch(
    code: '16',
    name: 'BABY BLUE',
    hex: 0xFFA0BDE6,
    darkText: true,
  ),
  PaletteToneSwatch(
    code: '17',
    name: 'ICE BLUE',
    hex: 0xFFA3C2EC,
    darkText: true,
  ),
  PaletteToneSwatch(
    code: '18',
    name: 'POWDER BLUE',
    hex: 0xFFA2C1ED,
    darkText: true,
  ),
  PaletteToneSwatch(
    code: '19',
    name: 'AQUA BLUE',
    hex: 0xFF8BCDEF,
    darkText: true,
  ),
  PaletteToneSwatch(
    code: '20',
    name: 'TURQUOISE BLUE',
    hex: 0xFF25ABD9,
    darkText: true,
  ),
  PaletteToneSwatch(
    code: '21',
    name: 'BREEZE BLUE',
    hex: 0xFF8EC4EC,
    darkText: true,
  ),
  PaletteToneSwatch(
    code: '22',
    name: 'CERULEAN BLUE',
    hex: 0xFF3091E6,
    darkText: true,
  ),
  PaletteToneSwatch(code: '23', name: 'LAPIS BLUE', hex: 0xFF013092),
  PaletteToneSwatch(code: '24', name: 'STEEL BLUE', hex: 0xFF2D63AB),
  PaletteToneSwatch(
    code: '25',
    name: 'ARCTIC BLUE',
    hex: 0xFFA2C3E8,
    darkText: true,
  ),
  PaletteToneSwatch(
    code: '26',
    name: 'GLACIER BLUE',
    hex: 0xFFA3D0EF,
    darkText: true,
  ),
  PaletteToneSwatch(code: '27', name: 'PRUSSIAN BLUE', hex: 0xFF043A76),
  PaletteToneSwatch(code: '28', name: 'YALE BLUE', hex: 0xFF09306E),
  PaletteToneSwatch(code: '29', name: 'HARBOR BLUE', hex: 0xFF0B4D92),
  PaletteToneSwatch(code: '30', name: 'SLATE BLUE', hex: 0xFF334F79),
];

/// Image 2 — Exact 25-tile 5x5 Green Frosted Mosaic color matrix (R0C0..R4C4).
const kGreenMosaicTiles25 =
    <({String label, int tlHex, int centerHex, int brHex})>[
      (
        label: 'R0C0',
        tlHex: 0xFFF1F1F1,
        centerHex: 0xFFEFF4EE,
        brHex: 0xFFE9F3E8,
      ),
      (
        label: 'R0C1',
        tlHex: 0xFFDCE6DB,
        centerHex: 0xFFC8DEC7,
        brHex: 0xFFAFD2AA,
      ),
      (
        label: 'R0C2',
        tlHex: 0xFFC1D7C0,
        centerHex: 0xFFA9CBA6,
        brHex: 0xFF97C390,
      ),
      (
        label: 'R0C3',
        tlHex: 0xFFCADBC9,
        centerHex: 0xFFC2DAC2,
        brHex: 0xFFC1DCBD,
      ),
      (
        label: 'R0C4',
        tlHex: 0xFFE8EDE7,
        centerHex: 0xFFEDF2EC,
        brHex: 0xFFF4F9F3,
      ),
      (
        label: 'R1C0',
        tlHex: 0xFFD8E6D7,
        centerHex: 0xFFC2DDBC,
        brHex: 0xFFA4D699,
      ),
      (
        label: 'R1C1',
        tlHex: 0xFF7EB572,
        centerHex: 0xFF5DAE48,
        brHex: 0xFF4CAF30,
      ),
      (
        label: 'R1C2',
        tlHex: 0xFF419631,
        centerHex: 0xFF36951F,
        brHex: 0xFF389B1C,
      ),
      (
        label: 'R1C3',
        tlHex: 0xFF4E9644,
        centerHex: 0xFF4F9944,
        brHex: 0xFF579F4B,
      ),
      (
        label: 'R1C4',
        tlHex: 0xFFAAC9A7,
        centerHex: 0xFFB8D3B4,
        brHex: 0xFFCBE2C8,
      ),
      (
        label: 'R2C0',
        tlHex: 0xFFB1D7A6,
        centerHex: 0xFF96D383,
        brHex: 0xFF85D469,
      ),
      (
        label: 'R2C1',
        tlHex: 0xFF48B71B,
        centerHex: 0xFF47C40E,
        brHex: 0xFF52D10E,
      ),
      (
        label: 'R2C2',
        tlHex: 0xFF43B600,
        centerHex: 0xFF68C900,
        brHex: 0xFF8DD907,
      ),
      (
        label: 'R2C3',
        tlHex: 0xFF529F05,
        centerHex: 0xFF6DAD11,
        brHex: 0xFF83BA21,
      ),
      (
        label: 'R2C4',
        tlHex: 0xFF75A961,
        centerHex: 0xFF92BE83,
        brHex: 0xFFB2D2A9,
      ),
      (
        label: 'R3C0',
        tlHex: 0xFFAFDAA2,
        centerHex: 0xFFA2DC8F,
        brHex: 0xFF9EE386,
      ),
      (
        label: 'R3C1',
        tlHex: 0xFF52C919,
        centerHex: 0xFF59D118,
        brHex: 0xFF65D821,
      ),
      (
        label: 'R3C2',
        tlHex: 0xFF84D900,
        centerHex: 0xFFA3E006,
        brHex: 0xFFB6E618,
      ),
      (
        label: 'R3C3',
        tlHex: 0xFFC0D904,
        centerHex: 0xFFC3D91E,
        brHex: 0xFFC2DA46,
      ),
      (
        label: 'R3C4',
        tlHex: 0xFF9BBF67,
        centerHex: 0xFFB5D099,
        brHex: 0xFFD0E3C3,
      ),
      (
        label: 'R4C0',
        tlHex: 0xFFD4E8CF,
        centerHex: 0xFFDAECD6,
        brHex: 0xFFE0F2DC,
      ),
      (
        label: 'R4C1',
        tlHex: 0xFF8DD071,
        centerHex: 0xFF9BD684,
        brHex: 0xFFAFDE9A,
      ),
      (
        label: 'R4C2',
        tlHex: 0xFF7CC43E,
        centerHex: 0xFF93CC63,
        brHex: 0xFFACD68A,
      ),
      (
        label: 'R4C3',
        tlHex: 0xFFAACD4F,
        centerHex: 0xFFBBD58C,
        brHex: 0xFFCEE2BD,
      ),
      (
        label: 'R4C4',
        tlHex: 0xFFC8D9B5,
        centerHex: 0xFFDEE9D9,
        brHex: 0xFFEFF4EE,
      ),
    ];

/// Image 3 — All 6 Leaf Vector Banner variants (`Sky Blue` .. `Crimson Rose`).
const kLeafBannerVariants6 =
    <({String name, int topHex, int midHex, int botHex, int shadowHex})>[
      (
        name: 'Sky Blue',
        topHex: 0xFF67CAF1,
        midHex: 0xFF2398E5,
        botHex: 0xFF0B71C5,
        shadowHex: 0x7704A5EB,
      ),
      (
        name: 'Frost Steel',
        topHex: 0xFFC7D9E3,
        midHex: 0xFFA0B6C3,
        botHex: 0xFF8299A7,
        shadowHex: 0x6691ADB9,
      ),
      (
        name: 'Cyan Aqua',
        topHex: 0xFF6AD9E4,
        midHex: 0xFF27A8BD,
        botHex: 0xFF0ABBCD,
        shadowHex: 0x770A9CB3,
      ),
      (
        name: 'Tangerine Orange',
        topHex: 0xFFF5B27D,
        midHex: 0xFFF38041,
        botHex: 0xFFED6221,
        shadowHex: 0x77F36A24,
      ),
      (
        name: 'Periwinkle Violet',
        topHex: 0xFFAEABF2,
        midHex: 0xFF7774CB,
        botHex: 0xFF6260C5,
        shadowHex: 0x777572E7,
      ),
      (
        name: 'Crimson Rose',
        topHex: 0xFFD97E9D,
        midHex: 0xFFB93159,
        botHex: 0xFFAF1342,
        shadowHex: 0x77CA5E78,
      ),
    ];

/// Image 5 — Recenter 3-tier soft deck cards + badges + CTA style.
const kRecenterDeckCards =
    <
      ({
        String title,
        String tag,
        int frameHex,
        int stageTopHex,
        int stageBotHex,
        int ctaBgHex,
        int ctaFgHex,
        int accentHex,
      })
    >[
      (
        title: 'Mint Calm',
        tag: 'A calmer you',
        frameHex: 0xFFFAFAF8,
        stageTopHex: 0xFFECFBE6,
        stageBotHex: 0xFFB3E0B9,
        ctaBgHex: 0xFF153820,
        ctaFgHex: 0xFFEFFFF4,
        accentHex: 0xFF4DB254,
      ),
      (
        title: 'Butter Gold',
        tag: 'Build better days',
        frameHex: 0xFFF7F5DE,
        stageTopHex: 0xFFFBF7DF,
        stageBotHex: 0xFFEDECD7,
        ctaBgHex: 0xFF153820,
        ctaFgHex: 0xFFEFFFF4,
        accentHex: 0xFFDABD45,
      ),
      (
        title: 'Periwinkle Soft',
        tag: 'Feel in control',
        frameHex: 0xFFE8ECF7,
        stageTopHex: 0xFFEEF2FF,
        stageBotHex: 0xFFDEE0F9,
        ctaBgHex: 0xFF153820,
        ctaFgHex: 0xFFEFFFF4,
        accentHex: 0xFF4B6BE4,
      ),
    ];

/// Metadata for all 9 Owner Reference Kits shown as real visual cards inside Studio.
class OwnerRefKitEntry {
  const OwnerRefKitEntry({
    required this.index,
    required this.shortTitle,
    required this.title,
    required this.subtitle,
    required this.badgeCount,
    required this.assetPath,
    required this.themeName,
    required this.accentHex,
    required this.bgHex,
  });

  final int index;
  final String shortTitle;
  final String title;
  final String subtitle;
  final String badgeCount;
  final String assetPath;
  final String themeName;
  final int accentHex;
  final int bgHex;
}

const kOwnerRefKits9 = <OwnerRefKitEntry>[
  OwnerRefKitEntry(
    index: 0,
    shortTitle: '1 · Liquid Glass',
    title: 'Liquid Glass UI Kit',
    subtitle: '6 Frost Recipes · Blur 4/12/24/32 · Highlight · 3 Dials',
    badgeCount: '6+7 FX',
    assetPath: 'assets/studio_reference_themes/ref_kit_01_liquid_glass.jpg',
    themeName: 'Liquid Glass UI Kit',
    accentHex: 0xFF38BDF8,
    bgHex: 0xFF9FB8D0,
  ),
  OwnerRefKitEntry(
    index: 1,
    shortTitle: '2 · Green Mosaic',
    title: 'Green 5x5 Frosted Mosaic',
    subtitle: 'Attached 5x5 Grid vs 25 Individual Lime/Emerald Tiles',
    badgeCount: '25 Tiles',
    assetPath: 'assets/studio_reference_themes/ref_kit_02_green_mosaic.jpg',
    themeName: 'Emerald Frosted Mosaic 5x5',
    accentHex: 0xFF3ED416,
    bgHex: 0xFFDDF5DF,
  ),
  OwnerRefKitEntry(
    index: 2,
    shortTitle: '3 · Leaf Banners',
    title: 'Leaf Vector Banners',
    subtitle: '6 Leaf Colors · Asym 26/2 Corners · Wave Sheen · Flares',
    badgeCount: '6 Cards',
    assetPath: 'assets/studio_reference_themes/ref_kit_03_leaf_banners.jpg',
    themeName: 'Leaf Banner Azure Glass',
    accentHex: 0xFF2398E5,
    bgHex: 0xFF929292,
  ),
  OwnerRefKitEntry(
    index: 3,
    shortTitle: '4 · Cyan Pattern',
    title: 'Cyan Frosted Pattern',
    subtitle: 'Figma Tutorial Light Grid · Aqua-Mint Bevel Matrix · Pills',
    badgeCount: 'Pattern',
    assetPath: 'assets/studio_reference_themes/ref_kit_04_cyan_frosted.jpg',
    themeName: 'Frosted Cyan Mosaic Pattern',
    accentHex: 0xFF18C6E8,
    bgHex: 0xFFE8FAFE,
  ),
  OwnerRefKitEntry(
    index: 4,
    shortTitle: '5 · Recenter Deck',
    title: 'Recenter Soft Deck',
    subtitle: 'Mint Graph Grid · 3 Stack Cards · Badges · Deep Pine CTA',
    badgeCount: '3 Cards',
    assetPath: 'assets/studio_reference_themes/ref_kit_05_recenter_deck.jpg',
    themeName: 'Recenter Mint Soft Deck',
    accentHex: 0xFF153820,
    bgHex: 0xFFEDFAE9,
  ),
  OwnerRefKitEntry(
    index: 5,
    shortTitle: '6 · Water-Drop',
    title: 'Water-Drop Crystal UI',
    subtitle: 'Double-Rim Glass · Avatar Orb · Splashes & Dewdrops · Gel CTA',
    badgeCount: 'Fluid FX',
    assetPath: 'assets/studio_reference_themes/ref_kit_06_waterdrop_login.jpg',
    themeName: 'Water-Drop Crystal Login',
    accentHex: 0xFF067EF6,
    bgHex: 0xFFE6F2FC,
  ),
  OwnerRefKitEntry(
    index: 6,
    shortTitle: '7 · Red Mirror',
    title: 'Red Tone Color Palette',
    subtitle: '6 Crimson Mirror Pills · White Rim · Floor Reflections',
    badgeCount: '6 Red',
    assetPath: 'assets/studio_reference_themes/ref_kit_07_red_tone.jpg',
    themeName: 'Red Tone Velvet Mirror',
    accentHex: 0xFFCC0000,
    bgHex: 0xFFFAF7F7,
  ),
  OwnerRefKitEntry(
    index: 7,
    shortTitle: '8 · 30 Blue Luxe',
    title: '30 Shades of Blue Luxury',
    subtitle: 'All 30 Numbered Blues (01 Navy .. 30 Slate) · Luxury Swatches',
    badgeCount: '30 Blue',
    assetPath: 'assets/studio_reference_themes/ref_kit_08_blue_30_shades.jpg',
    themeName: '30 Shades of Blue Luxury',
    accentHex: 0xFF0152DE,
    bgHex: 0xFFE8F1FA,
  ),
  OwnerRefKitEntry(
    index: 8,
    shortTitle: '9 · Blue Mirror',
    title: 'Blue Tone Color Palette',
    subtitle: '6 Azure Mirror Pills · White Rim · Floor Reflections',
    badgeCount: '6 Blue',
    assetPath: 'assets/studio_reference_themes/ref_kit_09_blue_tone.jpg',
    themeName: 'Blue Tone Crystal Mirror',
    accentHex: 0xFF0066CC,
    bgHex: 0xFFF6F7F9,
  ),
];
