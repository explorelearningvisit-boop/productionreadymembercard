import 'package:flutter/material.dart';

import 'ref_51_catalog.dart';
import 'shade_catalog.dart';

/// Computes WCAG 2.1 contrast ratio (`1.0..21.0`) between two opaque/blended colors.
double studioContrastRatio(Color fg, Color bg) {
  final effectiveFg = fg.a < 0.99 ? Color.alphaBlend(fg, bg) : fg;
  final l1 = effectiveFg.computeLuminance();
  final l2 = bg.computeLuminance();
  final hi = l1 > l2 ? l1 : l2;
  final lo = l1 > l2 ? l2 : l1;
  return (hi + 0.05) / (lo + 0.05);
}

/// Returns dark slate `#0F172A` or pure white `#FFFFFF`, whichever gives higher WCAG contrast against [bg].
Color studioBestContrastInk(Color bg) {
  const darkInk = Color(0xFF0F172A);
  const lightInk = Color(0xFFFFFFFF);
  return studioContrastRatio(darkInk, bg) >= studioContrastRatio(lightInk, bg)
      ? darkInk
      : lightInk;
}

/// Animation preset available per element in the visual debug studio.
enum DebugAnimType {
  none,
  pulse,
  floatY,
  slideX,
  slideUp,
  popScale,
  zoomIn,
  zoomOut,
  fade,
  swing,
  breathe,
  shimmer,
  rotateSlow,
  glow,
  springPop,
  elasticBounce,
  flip3d,
  glitchJitter,
  neonFlicker,
  kenBurns,
  heartbeat,
  wobble,
  rubberBand,
  jello,
  tada,
  orbit,
  flipX,
  pendulum,
  spiralIn,
  radarPing,
  holoSweep,
  levitate,
  vortexSpin,
  cinematicZoom,
  blurRise,
}

/// Semantic motion attached to a complete dashboard theme.
///
/// Keeping this list small lets the dashboard own one animation controller and
/// provide a reliable reduced-motion fallback instead of creating a controller
/// for every image layer.
enum StudioThemeMotionPreset {
  none,
  floatY,
  glowPulse,
  parallaxSweep,
  ribbonDrift,
  productReveal,
  arcGlow,
}

/// Independent image layer attached inside any component (behind or above text/content),
/// allowing multi-graphic compositions per component with isolated zoom, crop, fade,
/// blur, flip, rotation, border, tint, hover/press feedback, and animations.
class StudioImageLayer {
  const StudioImageLayer({
    required this.id,
    required this.source,
    this.aboveContent = true,
    this.dx = 0.0,
    this.dy = 0.0,
    this.scale = 1.0,
    this.opacity = 1.0,
    this.blur = 0.0,
    this.rotationDeg = 0.0,
    this.flipH = false,
    this.flipV = false,
    this.fitMode = 2,
    this.cropTop = 0.0,
    this.cropBottom = 0.0,
    this.cropLeft = 0.0,
    this.cropRight = 0.0,
    this.clipInside = true,
    this.tintColorValue,
    this.featherFade = 0.0,
    this.borderWidth = 0.0,
    this.borderColorValue,
    this.borderRadius = 0.0,
    this.animType = DebugAnimType.none,
    this.animSpeed = 1.0,
    this.pressScale = 1.0,
    this.hidden = false,
    this.brightness = 0.0,
    this.contrast = 0.0,
    this.saturation = 0.0,
    this.temperature = 0.0,
    this.vignette = 0.0,
    this.invert = false,
    this.filterPreset,
  });

  final String id;
  final String source;
  final bool aboveContent;
  final double dx;
  final double dy;
  final double scale;
  final double opacity;
  final double blur;
  final double rotationDeg;
  final bool flipH;
  final bool flipV;
  final int fitMode; // 0=auto, 1=cover, 2=contain, 3=fill
  final double cropTop;
  final double cropBottom;
  final double cropLeft;
  final double cropRight;
  final bool clipInside;
  final int? tintColorValue;
  final double featherFade;
  final double borderWidth;
  final int? borderColorValue;
  final double borderRadius;
  final DebugAnimType animType;
  final double animSpeed;
  final double pressScale;
  final bool hidden;
  final double brightness;
  final double contrast;
  final double saturation;
  final double temperature;
  final double vignette;
  final bool invert;
  final String? filterPreset;

  StudioImageLayer copyWith({
    String? id,
    String? source,
    bool? aboveContent,
    double? dx,
    double? dy,
    double? scale,
    double? opacity,
    double? blur,
    double? rotationDeg,
    bool? flipH,
    bool? flipV,
    int? fitMode,
    double? cropTop,
    double? cropBottom,
    double? cropLeft,
    double? cropRight,
    bool? clipInside,
    int? tintColorValue,
    bool clearTint = false,
    double? featherFade,
    double? borderWidth,
    int? borderColorValue,
    bool clearBorderColor = false,
    double? borderRadius,
    DebugAnimType? animType,
    double? animSpeed,
    double? pressScale,
    bool? hidden,
    double? brightness,
    double? contrast,
    double? saturation,
    double? temperature,
    double? vignette,
    bool? invert,
    String? filterPreset,
    bool clearFilterPreset = false,
  }) {
    return StudioImageLayer(
      id: id ?? this.id,
      source: source ?? this.source,
      aboveContent: aboveContent ?? this.aboveContent,
      dx: dx ?? this.dx,
      dy: dy ?? this.dy,
      scale: scale ?? this.scale,
      opacity: opacity ?? this.opacity,
      blur: blur ?? this.blur,
      rotationDeg: rotationDeg ?? this.rotationDeg,
      flipH: flipH ?? this.flipH,
      flipV: flipV ?? this.flipV,
      fitMode: fitMode ?? this.fitMode,
      cropTop: cropTop ?? this.cropTop,
      cropBottom: cropBottom ?? this.cropBottom,
      cropLeft: cropLeft ?? this.cropLeft,
      cropRight: cropRight ?? this.cropRight,
      clipInside: clipInside ?? this.clipInside,
      tintColorValue: clearTint
          ? null
          : (tintColorValue ?? this.tintColorValue),
      featherFade: featherFade ?? this.featherFade,
      borderWidth: borderWidth ?? this.borderWidth,
      borderColorValue: clearBorderColor
          ? null
          : (borderColorValue ?? this.borderColorValue),
      borderRadius: borderRadius ?? this.borderRadius,
      animType: animType ?? this.animType,
      animSpeed: animSpeed ?? this.animSpeed,
      pressScale: pressScale ?? this.pressScale,
      hidden: hidden ?? this.hidden,
      brightness: brightness ?? this.brightness,
      contrast: contrast ?? this.contrast,
      saturation: saturation ?? this.saturation,
      temperature: temperature ?? this.temperature,
      vignette: vignette ?? this.vignette,
      invert: invert ?? this.invert,
      filterPreset: clearFilterPreset
          ? null
          : (filterPreset ?? this.filterPreset),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'source': source,
    if (!aboveContent) 'aboveContent': false,
    if (dx != 0.0) 'dx': double.parse(dx.toStringAsFixed(1)),
    if (dy != 0.0) 'dy': double.parse(dy.toStringAsFixed(1)),
    if (scale != 1.0) 'scale': double.parse(scale.toStringAsFixed(2)),
    if (opacity != 1.0) 'opacity': double.parse(opacity.toStringAsFixed(2)),
    if (blur != 0.0) 'blur': double.parse(blur.toStringAsFixed(1)),
    if (rotationDeg != 0.0)
      'rotationDeg': double.parse(rotationDeg.toStringAsFixed(1)),
    if (flipH) 'flipH': true,
    if (flipV) 'flipV': true,
    if (fitMode != 2) 'fitMode': fitMode,
    if (cropTop != 0.0) 'cropTop': double.parse(cropTop.toStringAsFixed(2)),
    if (cropBottom != 0.0)
      'cropBottom': double.parse(cropBottom.toStringAsFixed(2)),
    if (cropLeft != 0.0) 'cropLeft': double.parse(cropLeft.toStringAsFixed(2)),
    if (cropRight != 0.0)
      'cropRight': double.parse(cropRight.toStringAsFixed(2)),
    if (!clipInside) 'clipInside': false,
    if (tintColorValue != null) 'tintColorValue': tintColorValue,
    if (featherFade != 0.0)
      'featherFade': double.parse(featherFade.toStringAsFixed(2)),
    if (borderWidth != 0.0)
      'borderWidth': double.parse(borderWidth.toStringAsFixed(1)),
    if (borderColorValue != null) 'borderColorValue': borderColorValue,
    if (borderRadius != 0.0)
      'borderRadius': double.parse(borderRadius.toStringAsFixed(1)),
    if (animType != DebugAnimType.none) 'animType': animType.name,
    if (animSpeed != 1.0)
      'animSpeed': double.parse(animSpeed.toStringAsFixed(2)),
    if (pressScale != 1.0)
      'pressScale': double.parse(pressScale.toStringAsFixed(2)),
    if (hidden) 'hidden': true,
    if (brightness != 0.0)
      'brightness': double.parse(brightness.toStringAsFixed(2)),
    if (contrast != 0.0) 'contrast': double.parse(contrast.toStringAsFixed(2)),
    if (saturation != 0.0)
      'saturation': double.parse(saturation.toStringAsFixed(2)),
    if (temperature != 0.0)
      'temperature': double.parse(temperature.toStringAsFixed(2)),
    if (vignette != 0.0) 'vignette': double.parse(vignette.toStringAsFixed(2)),
    if (invert) 'invert': true,
    if (filterPreset != null) 'filterPreset': filterPreset,
  };

  factory StudioImageLayer.fromJson(Map<String, dynamic> json) {
    final animName = json['animType'] as String?;
    return StudioImageLayer(
      id: (json['id'] as String?) ?? 'layer',
      source: (json['source'] as String?) ?? '',
      aboveContent: (json['aboveContent'] as bool?) ?? true,
      dx: ((json['dx'] as num?)?.toDouble() ?? 0.0).clamp(-320.0, 320.0),
      dy: ((json['dy'] as num?)?.toDouble() ?? 0.0).clamp(-320.0, 320.0),
      scale: ((json['scale'] as num?)?.toDouble() ?? 1.0).clamp(0.15, 5.0),
      opacity: ((json['opacity'] as num?)?.toDouble() ?? 1.0).clamp(0.02, 1.0),
      blur: ((json['blur'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 24.0),
      rotationDeg: ((json['rotationDeg'] as num?)?.toDouble() ?? 0.0).clamp(
        -360.0,
        360.0,
      ),
      flipH: json['flipH'] == true,
      flipV: json['flipV'] == true,
      fitMode: ((json['fitMode'] as num?)?.toInt() ?? 2).clamp(0, 3),
      cropTop: ((json['cropTop'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 0.9),
      cropBottom: ((json['cropBottom'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        0.9,
      ),
      cropLeft: ((json['cropLeft'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 0.9),
      cropRight: ((json['cropRight'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        0.9,
      ),
      clipInside: (json['clipInside'] as bool?) ?? true,
      tintColorValue: json['tintColorValue'] as int?,
      featherFade: ((json['featherFade'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        1.0,
      ),
      borderWidth: ((json['borderWidth'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        10.0,
      ),
      borderColorValue: json['borderColorValue'] as int?,
      borderRadius: ((json['borderRadius'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        36.0,
      ),
      animType: DebugAnimType.values.firstWhere(
        (e) => e.name == animName,
        orElse: () => DebugAnimType.none,
      ),
      animSpeed: ((json['animSpeed'] as num?)?.toDouble() ?? 1.0).clamp(
        0.25,
        3.0,
      ),
      pressScale: ((json['pressScale'] as num?)?.toDouble() ?? 1.0).clamp(
        0.5,
        1.0,
      ),
      hidden: json['hidden'] == true,
      brightness: ((json['brightness'] as num?)?.toDouble() ?? 0.0).clamp(
        -1.0,
        1.0,
      ),
      contrast: ((json['contrast'] as num?)?.toDouble() ?? 0.0).clamp(
        -1.0,
        1.0,
      ),
      saturation: ((json['saturation'] as num?)?.toDouble() ?? 0.0).clamp(
        -1.0,
        1.0,
      ),
      temperature: ((json['temperature'] as num?)?.toDouble() ?? 0.0).clamp(
        -1.0,
        1.0,
      ),
      vignette: ((json['vignette'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0),
      invert: json['invert'] == true,
      filterPreset: json['filterPreset'] as String?,
    );
  }
}

/// Compile-time constant icon catalog so `--tree-shake-icons` works cleanly in release APK.
const kStudioIcons = <String, IconData>{
  'check': Icons.check_rounded,
  'close': Icons.close_rounded,
  'crown': Icons.workspace_premium_rounded,
  'bolt': Icons.bolt_rounded,
  'flame': Icons.local_fire_department_rounded,
  'dumbbell': Icons.fitness_center_rounded,
  'star': Icons.star_rounded,
  'verified': Icons.verified_rounded,
  'shield': Icons.shield_rounded,
  'heart': Icons.favorite_rounded,
  'clock': Icons.schedule_rounded,
  'wallet': Icons.account_balance_wallet_rounded,
  'snow': Icons.ac_unit_rounded,
  'fingerprint': Icons.fingerprint_rounded,
  'calendar': Icons.calendar_month_rounded,
  'body': Icons.accessibility_new_rounded,
  'insights': Icons.insights_rounded,
  'weight': Icons.monitor_weight_rounded,
  'ruler': Icons.straighten_rounded,
  'nutrition': Icons.restaurant_rounded,
  'goal': Icons.flag_rounded,
  'trophy': Icons.emoji_events_rounded,
  'sparkles': Icons.auto_awesome_rounded,
  'flash': Icons.flash_on_rounded,
  'tag': Icons.local_offer_rounded,
  'bell': Icons.notifications_rounded,
  'person': Icons.person_rounded,
  'qr': Icons.qr_code_2_rounded,
  'arrow_up': Icons.north_east_rounded,
  'arrow_down': Icons.south_east_rounded,
  'lock': Icons.lock_rounded,
  'play': Icons.play_circle_filled_rounded,
};

/// Curated PulseVault transparent cutouts & shells available in the Studio tray.
const kBundledStudioAssets = <String>[
  'assets/material_pack/inbox/PulseVault/upi_phone_coins_cutout.png',
  'assets/material_pack/inbox/PulseVault/01_whey_protein_tub_cutout.png',
  'assets/material_pack/inbox/PulseVault/07_creatine_monohydrate_tub_cutout.png',
  'assets/material_pack/inbox/PulseVault/04_fat_loss_support_tub_cutout.png',
  'assets/material_pack/inbox/PulseVault/04_purple_shaker.webp',
  'assets/material_pack/inbox/PulseVault/ashwani_hero_cutout.png',
  'assets/material_pack/inbox/PulseVault/whey_chocolate_tub_cutout.png',
  'assets/material_pack/inbox/PulseVault/mb_creatine_tub_cutout.png',
  'assets/material_pack/inbox/PulseVault/dumbbell_3d_cutout.png',
  'assets/material_pack/inbox/PulseVault/11_sbi_payment_card_cutout.png',
  'assets/material_pack/inbox/PulseVault/oziva_fat_loss_cutout_v2.png',
  'assets/material_pack/inbox/PulseVault/06_whey_recovery_tub_cutout.png',
  'assets/material_pack/inbox/PulseVault/berry_frozen_treat_cutout.png',
  'assets/material_pack/inbox/PulseVault/protein_yogurt_bottle_cutout.png',
  'assets/material_pack/inbox/PulseVault/zomato_healthy_meal_bowl_cutout.png',
  'assets/material_pack/inbox/PulseVault/hydration_7up_camel_cutout.png',
  'assets/material_pack/inbox/PulseVault/litchi_drink_camel_cutout.png',
  'assets/material_pack/inbox/PulseVault/beauty_grooming_partner_cutout.png',
  'assets/material_pack/inbox/PulseVault/amazon_parcel_box_cutout.png',
  'assets/material_pack/inbox/PulseVault/flipkart_tech_bundle_cutout.png',
  'assets/material_pack/inbox/PulseVault/brown_eggs_carton_cutout.png',
  'assets/material_pack/inbox/PulseVault/fitness_athlete_female_3d_cutout.png',
  'assets/material_pack/inbox/PulseVault/checkin_3d_popout_hero.png',
  'assets/material_pack/inbox/PulseVault/spark_emerald_pass_tag_shell.png',
  'assets/material_pack/inbox/PulseVault/checkin_emerald_biometric_clean.png',
  'assets/material_pack/inbox/PulseVault/freeze_ice_mountain_clean.png',
  'assets/material_pack/inbox/PulseVault/streetwear_girl_cutout.jpg',
  'assets/material_pack/inbox/PulseVault/cartoon_denim_character_cutout.jpg',
  'assets/material_pack/inbox/PulseVault/doraemon_face_cutout.jpg',
  'assets/material_pack/inbox/PulseVault/pink_skincare_model_cutout.jpg',
  'assets/material_pack/inbox/PulseVault/grain_jar_farmer_cutout.jpg',
  'assets/material_pack/inbox/PulseVault/ad_banner_pack_collage.jpg',
  // Owner b98: device se save kiye gaye assets (database/tray mein).
  'assets/material_pack/inbox/PulseVault/payment_red_gloss_banner.png',
  'assets/material_pack/inbox/PulseVault/top_pass_glass_asset.png',
  'assets/material_pack/inbox/PulseVault/bad_gym_card_01_fresh.png',
  // Owner b100 pack (device + repo): banners + product cutouts.
  'assets/material_pack/inbox/PulseVault/ownerpack/red_green_payment_banner.png',
  'assets/material_pack/inbox/PulseVault/ownerpack/purple_pill_dumbbell.png',
  'assets/material_pack/inbox/PulseVault/ownerpack/blue_purple_glass_banner.png',
  'assets/material_pack/inbox/PulseVault/ownerpack/red_gloss_tub_banner.png',
  'assets/material_pack/inbox/PulseVault/ownerpack/checkin_pill_popout.png',
  'assets/material_pack/inbox/PulseVault/ownerpack/fitness_athlete_female.png',
  'assets/material_pack/inbox/PulseVault/ownerpack/blueberry_hydration_glass.png',
];

/// Per-element live visual overrides (position, scale, text, border, icon, bg, image, anim).
class ElementOverride {
  const ElementOverride({
    this.dx = 0.0,
    this.dy = 0.0,
    this.scale = 1.0,
    this.widthScale = 1.0,
    this.heightScale = 1.0,
    this.heightAnchorBottom = false,
    this.widthAnchor = 0,
    this.neumorph = false,
    this.bgStrength,
    this.bgWash = false,
    this.fontSizeDelta = 0.0,
    this.fontWeightLevel,
    this.textOverride,
    this.textColorValue,
    this.textBgColorValue,
    this.textGradientValue,
    this.letterSpacingDelta = 0.0,
    this.textGlow = false,
    this.textFxStyle = 0,
    this.textUpper = false,
    this.textUnderline = false,
    this.underlineThickness = 2.0,
    this.underlineColorValue,
    this.borderColorValue,
    this.bgColorValue,
    this.bgGradientValue,
    this.bgGradientMidValue,
    this.bgGradientAngleDeg = 90.0,
    this.bgGradientType = 0,
    this.padTop = 0.0,
    this.padRight = 0.0,
    this.padBottom = 0.0,
    this.padLeft = 0.0,
    this.layoutSizing = 0,
    this.borderWidth,
    this.borderTop,
    this.borderRight,
    this.borderBottom,
    this.borderLeft,
    this.borderRadius,
    this.rTL,
    this.rTR,
    this.rBR,
    this.rBL,
    this.paddingDelta = 0.0,
    this.blendModeIndex = 0,
    this.opacity = 1.0,
    this.hidden = false,
    this.locked = false,
    this.clipContent,
    this.clipTop,
    this.clipRight,
    this.clipBottom,
    this.clipLeft,
    this.zLayer = 0,
    this.imageSource,
    this.bgImageSource,
    this.bgImageFit = 0,
    this.bgOpacity = 1.0,
    this.bgScale = 1.0,
    this.bgDx = 0.0,
    this.bgDy = 0.0,
    this.bgInside = true,
    this.bgBlur = 0.0,
    this.bgRotationDeg = 0.0,
    this.bgFlipH = false,
    this.bgFlipV = false,
    this.bgCropTop = 0.0,
    this.bgCropBottom = 0.0,
    this.bgCropLeft = 0.0,
    this.bgCropRight = 0.0,
    this.bgTintColorValue,
    this.bgFeatherFade = 0.0,
    this.bgAnimType = DebugAnimType.none,
    this.bgAnimSpeed = 1.0,
    this.iconName,
    this.animType = DebugAnimType.none,
    this.animSpeed = 1.0,
    this.motionCurveIndex = 0,
    this.animDelayMs = 0,
    this.hoverLift = 0.0,
    this.rotationDeg = 0.0,
    this.tiltXDeg = 0.0,
    this.tiltYDeg = 0.0,
    this.perspectiveDepth = 0.0016,
    this.depthZ = 0.0,
    this.specularSheen = 0.0,
    this.frostBlur = 0.0,
    this.glassOpacity = 0.14,
    this.shadowBlur = 0.0,
    this.shadowColorValue,
    this.pressScale = 1.0,
    this.blur = 0.0,
    this.imgScale = 1.0,
    this.cropTop = 0.0,
    this.cropBottom = 0.0,
    this.cropLeft = 0.0,
    this.cropRight = 0.0,
    this.imgFlipH = false,
    this.imgFlipV = false,
    this.imgFitMode = 0,
    this.imgDx = 0.0,
    this.imgDy = 0.0,
    this.imgOpacity = 1.0,
    this.imgBlur = 0.0,
    this.imgRotationDeg = 0.0,
    this.imgFeatherFade = 0.0,
    this.imgTintColorValue,
    this.extraImages = const [],
    this.tapModule,
    this.fontFamily,
    this.cornerSmoothing = 0.0,
    this.shapeMaskIndex = 0,
    this.springDragEnabled = false,
    this.springStiffness = 320.0,
    this.springDamping = 20.0,
    this.scrollParallax = 0.0,
    this.pressBgColorValue,
    this.animOnce = false,
    this.variantToggleEnabled = false,
    this.matcapPreset = 0,
    this.fresnelRim = 0.0,
    this.followCursor3D = false,
    this.scrollStoryEnabled = false,
    this.scrollStartPx = 0.0,
    this.scrollEndPx = 240.0,
    this.scrollPauseStart = 0.0,
    this.scrollPauseEnd = 0.0,
    this.scrollEndDx = 0.0,
    this.scrollEndDy = 0.0,
    this.scrollEndScale = 1.0,
    this.scrollEndRotateY = 0.0,
    this.scrollEndRotateZ = 0.0,
    this.scrollEndOpacity = 1.0,
    this.lightAzimuthDeg = 315.0,
    this.extrudeDepth = 0.0,
    this.fxPreset = 0,
    this.imgBrightness = 0.0,
    this.imgContrast = 0.0,
    this.imgSaturation = 0.0,
    this.imgTemperature = 0.0,
    this.imgVignette = 0.0,
    this.imgInvert = false,
    this.imgFilterPreset,
    this.videoOverlayPreset,
    this.videoOpacity = 0.55,
    this.videoClipInside = true,
    this.secondaryShadowColorValue,
    this.cornerFlares = false,
    this.mosaicTiles = false,
    this.mosaicTileW,
    this.mosaicTileH,
    this.mosaicGap = 5.0,
    this.mosaicCornerRadius = 8.0,
    this.mosaicGlow = 0.78,
    this.mosaicPaletteIndex = 0,
    this.leafGlassFrame = false,
    this.surfacePatternType = 0,
    this.patternScale = 1.0,
    this.patternIntensity = 0.75,
    this.patternAccentColorValue,
    this.innerShadowBlur = 0.0,
    this.innerShadowColorValue,
    this.innerShadowOffsetY = 4.0,
    this.outerGlowBlur = 0.0,
    this.outerGlowColorValue,
    this.bevelIntensity = 0.0,
    this.glassDiagonalSheen = 0.0,
    this.rainbowEdgeGlow = 0.0,
    this.dividerShapeIndex = 0,
    this.dividerEdge = 0,
    this.dividerHeight = 18.0,
    this.dividerColorValue,
  });

  final double dx;
  final double dy;
  final double scale;
  final double widthScale;
  final double heightScale;

  /// Owner b69: when true the Height × clip anchors at the BOTTOM
  /// (top-corner resizes reveal/hide the photo's top part instead of
  /// shifting the whole box) — the camel "kata hua face" fix.
  final bool heightAnchorBottom;

  /// Owner b81: which horizontal edge stays FIXED while Width × changes:
  /// -1 = left edge, 0 = centre (old behaviour), 1 = right edge.
  /// Double-tapping a blue side handle pins that side, so shrinking no
  /// longer collapses toward the middle.
  final int widthAnchor;

  /// Owner b82: soft-UI (double shadow) depth from the style guide:
  /// light from the top-left, cool grey from the bottom-right.
  final bool neumorph;

  /// Owner b83: how strongly the BG tint/gradient paints (0–1). Null =
  /// the default 0.6. At 1.0 the chosen colour really covers the card.
  final double? bgStrength;

  /// Owner b84: false = tint/gradient/image paint BEHIND the component's
  /// content (a real background). true = the old translucent wash above
  /// the content. Both are available; behind is the default.
  final bool bgWash;
  final double fontSizeDelta;
  final int? fontWeightLevel; // 0: w400, 1: w600, 2: w700, 3: w900
  final String? textOverride;
  final int? textColorValue;
  final int? textBgColorValue;
  final int? textGradientValue;
  final double letterSpacingDelta;
  final bool textGlow;

  /// Canva-style text effect preset (`0=None`, `1=Shadow`, `2=Lift`,
  /// `3=Hollow`, `4=Splice`, `5=Echo`, `6=Glitch`, `7=Neon`).
  final int textFxStyle;
  final bool textUpper;
  final bool textUnderline;
  final double underlineThickness;
  final int? underlineColorValue;
  final int? borderColorValue;
  final int? bgColorValue;

  /// Second gradient stop: when set together with [bgColorValue] the
  /// box paints a top→bottom gradient instead of the flat tint
  /// (owner b66: per-component colour combinations).
  final int? bgGradientValue;
  final int? bgGradientMidValue;
  final double bgGradientAngleDeg;
  final int bgGradientType; // 0=Linear, 1=Radial, 2=Sweep
  final double padTop;
  final double padRight;
  final double padBottom;
  final double padLeft;
  final int layoutSizing; // 0=Auto, 1=Hug, 2=Fill, 3=Fixed
  final double? borderWidth;

  /// Owner b75: per-side border widths (null = use [borderWidth]).
  /// Lets a border be reduced/thickened on ONE side only (e.g. the
  /// gold frame's left edge) without touching the other three.
  final double? borderTop;
  final double? borderRight;
  final double? borderBottom;
  final double? borderLeft;
  final double? borderRadius;

  /// Stage 1 Figma per-corner radii (TL, TR, BR, BL), live inner padding, and
  /// hardware BlendMode index (0=Normal, 1=Multiply, 2=Screen, 3=Overlay, 4=SoftLight, 5=Darken).
  final double? rTL;
  final double? rTR;
  final double? rBR;
  final double? rBL;
  final double paddingDelta;
  final int blendModeIndex;
  final double opacity;
  final bool hidden;
  final bool locked;
  final bool?
  clipContent; // null = default, true = clip inside box, false = Clip.none
  /// Independent 4-edge clip/overflow controls (null inherits [clipContent]).
  /// Set `false` on specific edges (e.g., Top/Left) while keeping Bottom/Right `true`
  /// to let artwork break only out of the chosen borders.
  final bool? clipTop;
  final bool? clipRight;
  final bool? clipBottom;
  final bool? clipLeft;
  final int zLayer; // -1 = behind, 0 = normal, 1 = front

  bool get hasPerEdgeClip =>
      clipTop != null ||
      clipRight != null ||
      clipBottom != null ||
      clipLeft != null;

  bool effectiveEdgeClip(bool fallback, String edge) {
    return switch (edge) {
      'top' => clipTop ?? clipContent ?? fallback,
      'right' => clipRight ?? clipContent ?? fallback,
      'bottom' => clipBottom ?? clipContent ?? fallback,
      'left' => clipLeft ?? clipContent ?? fallback,
      _ => clipContent ?? fallback,
    };
  }

  final String? imageSource; // asset path, file path, or '' (removed)
  final String? bgImageSource; // background graphic inside container

  /// Owner b84: fit for a component's own background image —
  /// 0 = Cover, 1 = Contain, 2 = Stretch (paint fills the frame).
  final int bgImageFit;

  /// Owner b84: opacity of the component's own background image.
  final double bgOpacity;

  /// Owner b86: a background image can be zoomed and nudged without
  /// ever leaving the component (unless [bgInside] is switched off).
  final double bgScale;
  final double bgDx;
  final double bgDy;
  final bool bgInside;
  final double bgBlur;
  final double bgRotationDeg;
  final bool bgFlipH;
  final bool bgFlipV;
  final double bgCropTop;
  final double bgCropBottom;
  final double bgCropLeft;
  final double bgCropRight;
  final int? bgTintColorValue;
  final double bgFeatherFade;
  final DebugAnimType bgAnimType;
  final double bgAnimSpeed;
  final String? iconName; // key in kStudioIcons
  final DebugAnimType animType;
  final double animSpeed;

  /// Stage 2 Framer motion physics: spring/easing curve (0=Ease, 1=Linear,
  /// 2=Bouncy, 3=Snappy, 4=Elastic), stagger entrance delay in ms, and
  /// interactive hover/press elevation lift (0..12dp).
  final int motionCurveIndex;
  final int animDelayMs;
  final double hoverLift;
  final double rotationDeg;

  /// Spline-style 3D perspective pitch/yaw angles (degrees) and camera depth.
  final double tiltXDeg;
  final double tiltYDeg;
  final double perspectiveDepth;

  /// Stage 3 Spline 3D materials & depth: Z-axis offset (-120..120),
  /// dynamic directional specular catchlight (0..1), and BackdropFilter frost (0..24dp).
  final double depthZ;
  final double specularSheen;
  final double frostBlur;

  /// Translucent material fill behind a frosted element (0..0.92).
  final double glassOpacity;
  final double shadowBlur;
  final int? shadowColorValue;

  /// Hover/press feedback scale (mobile press = Figma hover state).
  /// 1.0 = off; e.g. 0.94 gently shrinks the element while pressed.
  final double pressScale;

  /// Backdrop-style blur radius applied to the element (Figma layer blur).
  /// 0 = off.
  final double blur;

  /// In-place image crop: zoom the element's content around its centre
  /// (clipped to the element bounds) and pan it. 1.0 = no crop zoom.
  final double imgScale;
  final double imgDx;
  final double imgDy;

  /// Owner b70: directional crop — fraction (0..0.9) of the natural
  /// box cut off each side. All zero = no crop (no wrapper built).
  /// Cut from any side independently, or not at all.
  final double cropTop;
  final double cropBottom;
  final double cropLeft;
  final double cropRight;

  /// Mirror the content horizontally/vertically (Figma flip).
  final bool imgFlipH;
  final bool imgFlipV;

  /// Owner b71: art fit mode — 0=auto (applied images contain=whole
  /// photo visible, bundled art cover=fill), 1=cover (fill+crop),
  /// 2=contain (whole photo, letterboxed), 3=fill (stretch).
  final int imgFitMode;
  final double imgOpacity;
  final double imgBlur;
  final double imgRotationDeg;
  final double imgFeatherFade;
  final int? imgTintColorValue;

  /// Multiple independent extra image layers mounted on this component
  /// (each with isolated position, zoom, crop, fade, blur, border, and animation).
  final List<StudioImageLayer> extraImages;

  /// Prototype link: dashboard module name this element navigates to
  /// when tapped in Tap (preview) mode. Null = no link.
  final String? tapModule;

  /// Optional font family override ('PlusJakartaSans', 'Roboto',
  /// 'serif', 'monospace'). Null = inherit the widget's own style.
  final String? fontFamily;

  /// Figma continuous squircle smoothing (`0.0..1.0`) and vector shape mask
  /// (`0=None, 1=Circle, 2=Arch, 3=Diamond, 4=Hexagon, 5=Star`).
  final double cornerSmoothing;
  final int shapeMaskIndex;

  /// Framer spring physics drag-snapback, stiffness/damping, scroll-linked parallax,
  /// and interactive hover/press tint state.
  final bool springDragEnabled;
  final double springStiffness;
  final double springDamping;
  final double scrollParallax;
  final int? pressBgColorValue;
  final bool animOnce;
  final bool variantToggleEnabled;

  /// Spline 3D Material Capture surface (`0=None, 1=Chrome, 2=Clay, 3=Emerald, 4=Hologram`),
  /// Fresnel edge glow intensity (`0..1`), live Look-At / Follow Cursor 3D tilt,
  /// Directional Light Azimuth (`0..360°`), and 3D Extrude thickness (`0..24dp`).
  final int matcapPreset;
  final double fresnelRim;
  final bool followCursor3D;
  final double lightAzimuthDeg;
  final double extrudeDepth;
  final int fxPreset;

  /// Canva Edit -> Adjust & Filters/Duotone non-destructive GPU image controls.
  final double imgBrightness;
  final double imgContrast;
  final double imgSaturation;
  final double imgTemperature;
  final double imgVignette;
  final bool imgInvert;
  final String? imgFilterPreset;

  /// Canva Video-over-Image / Animated Loop layer controls (`neon_pulse`,
  /// `liquid_glass`, `gym_sparks`, `holo_matrix`, `ember_flow`, `aurora_drift`,
  /// or local `.gif` file path).
  final String? videoOverlayPreset;
  final double videoOpacity;
  final bool videoClipInside;

  /// Dual luminous underglow / mirror floor reflection color + asymmetric
  /// corner starburst flares (Ref Image 3) + 5x5 Frosted Glass Mosaic overlay (Refs 2 & 4).
  final int? secondaryShadowColorValue;
  final bool cornerFlares;
  final bool mosaicTiles;
  final double? mosaicTileW;
  final double? mosaicTileH;
  final double mosaicGap;
  final double mosaicCornerRadius;
  final double mosaicGlow;
  final int mosaicPaletteIndex;
  final bool leafGlassFrame;

  /// Surface pattern overlay (`0=none, 1=flutedGlass, 2=hexGrid, 3=voronoiWeb,
  /// 4=waterDroplets, 5=iceCubes, 6=confettiSparks, 7=steppedBars,
  /// 8=satinWave, 9=grainTexture, 10=plushBezel`), inner shadow, outer glow,
  /// bevel/sheen/rainbow edge treatments, and shaped edge divider band
  /// (`dividerShapeIndex: 0=none, 1..18`, `dividerEdge: 0=bottom, 1=top`).
  final int surfacePatternType;
  final double patternScale;
  final double patternIntensity;
  final int? patternAccentColorValue;
  final double innerShadowBlur;
  final int? innerShadowColorValue;
  final double innerShadowOffsetY;
  final double outerGlowBlur;
  final int? outerGlowColorValue;
  final double bevelIntensity;
  final double glassDiagonalSheen;
  final double rainbowEdgeGlow;
  final int dividerShapeIndex;
  final int dividerEdge;
  final double dividerHeight;
  final int? dividerColorValue;

  /// Stage 4 Framer/Spline Scroll-3D Storytelling & Sticky Pause Range:
  /// drives swim (`scrollEndDx/Dy`), 3D yaw (`scrollEndRotateY`), spin (`scrollEndRotateZ`),
  /// scale (`scrollEndScale`), and opacity across `[scrollStartPx..scrollEndPx]`
  /// with optional sticky pause zone `[scrollPauseStart..scrollPauseEnd]`.
  final bool scrollStoryEnabled;
  final double scrollStartPx;
  final double scrollEndPx;
  final double scrollPauseStart;
  final double scrollPauseEnd;
  final double scrollEndDx;
  final double scrollEndDy;
  final double scrollEndScale;
  final double scrollEndRotateY;
  final double scrollEndRotateZ;
  final double scrollEndOpacity;

  bool get isDefault =>
      dx == 0.0 &&
      dy == 0.0 &&
      scale == 1.0 &&
      widthScale == 1.0 &&
      heightScale == 1.0 &&
      heightAnchorBottom == false &&
      widthAnchor == 0 &&
      !neumorph &&
      bgStrength == null &&
      !bgWash &&
      fontSizeDelta == 0.0 &&
      fontWeightLevel == null &&
      textOverride == null &&
      textColorValue == null &&
      textBgColorValue == null &&
      textGradientValue == null &&
      letterSpacingDelta == 0.0 &&
      !textGlow &&
      textFxStyle == 0 &&
      !textUpper &&
      !textUnderline &&
      (underlineThickness - 2.0).abs() < 0.01 &&
      underlineColorValue == null &&
      borderColorValue == null &&
      bgColorValue == null &&
      bgGradientValue == null &&
      bgGradientMidValue == null &&
      bgGradientAngleDeg == 90.0 &&
      bgGradientType == 0 &&
      padTop == 0.0 &&
      padRight == 0.0 &&
      padBottom == 0.0 &&
      padLeft == 0.0 &&
      layoutSizing == 0 &&
      borderWidth == null &&
      borderTop == null &&
      borderRight == null &&
      borderBottom == null &&
      borderLeft == null &&
      borderRadius == null &&
      rTL == null &&
      rTR == null &&
      rBR == null &&
      rBL == null &&
      paddingDelta == 0.0 &&
      blendModeIndex == 0 &&
      opacity == 1.0 &&
      !hidden &&
      !locked &&
      clipContent == null &&
      clipTop == null &&
      clipRight == null &&
      clipBottom == null &&
      clipLeft == null &&
      zLayer == 0 &&
      imageSource == null &&
      bgImageSource == null &&
      bgImageFit == 0 &&
      bgOpacity == 1.0 &&
      bgScale == 1.0 &&
      bgDx == 0.0 &&
      bgDy == 0.0 &&
      bgInside &&
      bgBlur == 0.0 &&
      bgRotationDeg == 0.0 &&
      !bgFlipH &&
      !bgFlipV &&
      bgCropTop == 0.0 &&
      bgCropBottom == 0.0 &&
      bgCropLeft == 0.0 &&
      bgCropRight == 0.0 &&
      bgTintColorValue == null &&
      bgFeatherFade == 0.0 &&
      bgAnimType == DebugAnimType.none &&
      bgAnimSpeed == 1.0 &&
      iconName == null &&
      animType == DebugAnimType.none &&
      animSpeed == 1.0 &&
      motionCurveIndex == 0 &&
      animDelayMs == 0 &&
      hoverLift == 0.0 &&
      rotationDeg == 0.0 &&
      tiltXDeg == 0.0 &&
      tiltYDeg == 0.0 &&
      (perspectiveDepth - 0.0016).abs() < 0.0001 &&
      depthZ == 0.0 &&
      specularSheen == 0.0 &&
      frostBlur == 0.0 &&
      (glassOpacity - 0.14).abs() < 0.0001 &&
      shadowBlur == 0.0 &&
      shadowColorValue == null &&
      pressScale == 1.0 &&
      blur == 0.0 &&
      imgScale == 1.0 &&
      cropTop == 0.0 &&
      cropBottom == 0.0 &&
      cropLeft == 0.0 &&
      cropRight == 0.0 &&
      !imgFlipH &&
      !imgFlipV &&
      imgFitMode == 0 &&
      imgDx == 0.0 &&
      imgDy == 0.0 &&
      imgOpacity == 1.0 &&
      imgBlur == 0.0 &&
      imgRotationDeg == 0.0 &&
      imgFeatherFade == 0.0 &&
      imgTintColorValue == null &&
      extraImages.isEmpty &&
      tapModule == null &&
      fontFamily == null &&
      cornerSmoothing == 0.0 &&
      shapeMaskIndex == 0 &&
      !springDragEnabled &&
      (springStiffness - 320.0).abs() < 0.01 &&
      (springDamping - 20.0).abs() < 0.01 &&
      scrollParallax == 0.0 &&
      pressBgColorValue == null &&
      !animOnce &&
      !variantToggleEnabled &&
      matcapPreset == 0 &&
      fresnelRim == 0.0 &&
      !followCursor3D &&
      !scrollStoryEnabled &&
      scrollStartPx == 0.0 &&
      (scrollEndPx - 240.0).abs() < 0.01 &&
      scrollPauseStart == 0.0 &&
      scrollPauseEnd == 0.0 &&
      scrollEndDx == 0.0 &&
      scrollEndDy == 0.0 &&
      scrollEndScale == 1.0 &&
      scrollEndRotateY == 0.0 &&
      scrollEndRotateZ == 0.0 &&
      scrollEndOpacity == 1.0 &&
      (lightAzimuthDeg - 315.0).abs() < 0.01 &&
      extrudeDepth == 0.0 &&
      fxPreset == 0 &&
      imgBrightness == 0.0 &&
      imgContrast == 0.0 &&
      imgSaturation == 0.0 &&
      imgTemperature == 0.0 &&
      imgVignette == 0.0 &&
      !imgInvert &&
      imgFilterPreset == null &&
      videoOverlayPreset == null &&
      (videoOpacity - 0.55).abs() < 0.01 &&
      videoClipInside &&
      secondaryShadowColorValue == null &&
      !cornerFlares &&
      !mosaicTiles &&
      mosaicTileW == null &&
      mosaicTileH == null &&
      (mosaicGap - 5.0).abs() < 0.01 &&
      (mosaicCornerRadius - 8.0).abs() < 0.01 &&
      (mosaicGlow - 0.78).abs() < 0.01 &&
      mosaicPaletteIndex == 0 &&
      !leafGlassFrame &&
      surfacePatternType == 0 &&
      (patternScale - 1.0).abs() < 0.01 &&
      (patternIntensity - 0.75).abs() < 0.01 &&
      patternAccentColorValue == null &&
      innerShadowBlur == 0.0 &&
      innerShadowColorValue == null &&
      (innerShadowOffsetY - 4.0).abs() < 0.05 &&
      outerGlowBlur == 0.0 &&
      outerGlowColorValue == null &&
      bevelIntensity == 0.0 &&
      glassDiagonalSheen == 0.0 &&
      rainbowEdgeGlow == 0.0 &&
      dividerShapeIndex == 0 &&
      dividerEdge == 0 &&
      (dividerHeight - 18.0).abs() < 0.05 &&
      dividerColorValue == null;

  FontWeight? get resolvedFontWeight {
    switch (fontWeightLevel) {
      case 0:
        return FontWeight.w400;
      case 1:
        return FontWeight.w600;
      case 2:
        return FontWeight.w700;
      case 3:
        return FontWeight.w900;
      default:
        return null;
    }
  }

  IconData? get resolvedIcon =>
      iconName == null ? null : kStudioIcons[iconName];

  /// Returns a copy containing only visual styling (font, colors, border, opacity, anim)
  /// so users can Copy Style from one element (e.g. `58 min`) and Paste Style to another (`₹500 Due`).
  ElementOverride applyStyleFrom(ElementOverride source) => copyWith(
    fontSizeDelta: source.fontSizeDelta,
    fontWeightLevel: source.fontWeightLevel,
    clearFontWeight: source.fontWeightLevel == null,
    textColorValue: source.textColorValue,
    clearTextColor: source.textColorValue == null,
    textBgColorValue: source.textBgColorValue,
    clearTextBgColor: source.textBgColorValue == null,
    textGradientValue: source.textGradientValue,
    clearTextGradient: source.textGradientValue == null,
    letterSpacingDelta: source.letterSpacingDelta,
    textGlow: source.textGlow,
    textFxStyle: source.textFxStyle,
    textUpper: source.textUpper,
    textUnderline: source.textUnderline,
    underlineThickness: source.underlineThickness,
    underlineColorValue: source.underlineColorValue,
    clearUnderlineColor: source.underlineColorValue == null,
    borderColorValue: source.borderColorValue,
    clearBorderColor: source.borderColorValue == null,
    bgColorValue: source.bgColorValue,
    clearBgColor: source.bgColorValue == null,
    bgGradientValue: source.bgGradientValue,
    clearBgGradient: source.bgGradientValue == null,
    bgGradientMidValue: source.bgGradientMidValue,
    clearBgGradientMid: source.bgGradientMidValue == null,
    bgGradientAngleDeg: source.bgGradientAngleDeg,
    bgGradientType: source.bgGradientType,
    bgStrength: source.bgStrength,
    bgWash: source.bgWash,
    neumorph: source.neumorph,
    fxPreset: source.fxPreset,
    padTop: source.padTop,
    padRight: source.padRight,
    padBottom: source.padBottom,
    padLeft: source.padLeft,
    layoutSizing: source.layoutSizing,
    clipContent: source.clipContent,
    borderWidth: source.borderWidth,
    clearBorderWidth: source.borderWidth == null,
    borderTop: source.borderTop,
    borderRight: source.borderRight,
    borderBottom: source.borderBottom,
    borderLeft: source.borderLeft,
    clearBorderSides:
        source.borderTop == null &&
        source.borderRight == null &&
        source.borderBottom == null &&
        source.borderLeft == null,
    borderRadius: source.borderRadius,
    clearBorderRadius: source.borderRadius == null,
    rTL: source.rTL,
    rTR: source.rTR,
    rBR: source.rBR,
    rBL: source.rBL,
    clearCornerRadii:
        source.rTL == null &&
        source.rTR == null &&
        source.rBR == null &&
        source.rBL == null,
    paddingDelta: source.paddingDelta,
    blendModeIndex: source.blendModeIndex,
    opacity: source.opacity,
    animType: source.animType,
    animSpeed: source.animSpeed,
    motionCurveIndex: source.motionCurveIndex,
    animDelayMs: source.animDelayMs,
    hoverLift: source.hoverLift,
    rotationDeg: source.rotationDeg,
    tiltXDeg: source.tiltXDeg,
    tiltYDeg: source.tiltYDeg,
    perspectiveDepth: source.perspectiveDepth,
    depthZ: source.depthZ,
    specularSheen: source.specularSheen,
    frostBlur: source.frostBlur,
    glassOpacity: source.glassOpacity,
    shadowBlur: source.shadowBlur,
    shadowColorValue: source.shadowColorValue,
    clearShadowColor: source.shadowColorValue == null,
    secondaryShadowColorValue: source.secondaryShadowColorValue,
    clearSecondaryShadowColor: source.secondaryShadowColorValue == null,
    cornerFlares: source.cornerFlares,
    mosaicTiles: source.mosaicTiles,
    mosaicTileW: source.mosaicTileW,
    clearMosaicTileW: source.mosaicTileW == null,
    mosaicTileH: source.mosaicTileH,
    clearMosaicTileH: source.mosaicTileH == null,
    mosaicGap: source.mosaicGap,
    mosaicCornerRadius: source.mosaicCornerRadius,
    mosaicGlow: source.mosaicGlow,
    mosaicPaletteIndex: source.mosaicPaletteIndex,
    leafGlassFrame: source.leafGlassFrame,
    surfacePatternType: source.surfacePatternType,
    patternScale: source.patternScale,
    patternIntensity: source.patternIntensity,
    patternAccentColorValue: source.patternAccentColorValue,
    clearPatternAccentColor: source.patternAccentColorValue == null,
    innerShadowBlur: source.innerShadowBlur,
    innerShadowColorValue: source.innerShadowColorValue,
    clearInnerShadowColor: source.innerShadowColorValue == null,
    innerShadowOffsetY: source.innerShadowOffsetY,
    outerGlowBlur: source.outerGlowBlur,
    outerGlowColorValue: source.outerGlowColorValue,
    clearOuterGlowColor: source.outerGlowColorValue == null,
    bevelIntensity: source.bevelIntensity,
    glassDiagonalSheen: source.glassDiagonalSheen,
    rainbowEdgeGlow: source.rainbowEdgeGlow,
    dividerShapeIndex: source.dividerShapeIndex,
    dividerEdge: source.dividerEdge,
    dividerHeight: source.dividerHeight,
    dividerColorValue: source.dividerColorValue,
    clearDividerColor: source.dividerColorValue == null,
    pressScale: source.pressScale,
    blur: source.blur,
    imgScale: source.imgScale,
    imgDx: source.imgDx,
    imgDy: source.imgDy,
    tapModule: source.tapModule,
    fontFamily: source.fontFamily,
    cornerSmoothing: source.cornerSmoothing,
    shapeMaskIndex: source.shapeMaskIndex,
    springDragEnabled: source.springDragEnabled,
    springStiffness: source.springStiffness,
    springDamping: source.springDamping,
    scrollParallax: source.scrollParallax,
    pressBgColorValue: source.pressBgColorValue,
    clearPressBgColor: source.pressBgColorValue == null,
    animOnce: source.animOnce,
    variantToggleEnabled: source.variantToggleEnabled,
    matcapPreset: source.matcapPreset,
    fresnelRim: source.fresnelRim,
    followCursor3D: source.followCursor3D,
    scrollStoryEnabled: source.scrollStoryEnabled,
    scrollStartPx: source.scrollStartPx,
    scrollEndPx: source.scrollEndPx,
    scrollPauseStart: source.scrollPauseStart,
    scrollPauseEnd: source.scrollPauseEnd,
    scrollEndDx: source.scrollEndDx,
    scrollEndDy: source.scrollEndDy,
    scrollEndScale: source.scrollEndScale,
    scrollEndRotateY: source.scrollEndRotateY,
    scrollEndRotateZ: source.scrollEndRotateZ,
    scrollEndOpacity: source.scrollEndOpacity,
    lightAzimuthDeg: source.lightAzimuthDeg,
    extrudeDepth: source.extrudeDepth,
  );

  ElementOverride copyWith({
    double? dx,
    double? dy,
    double? scale,
    double? widthScale,
    double? heightScale,
    bool? heightAnchorBottom,
    int? widthAnchor,
    bool? neumorph,
    double? bgStrength,
    bool? bgWash,
    double? fontSizeDelta,
    int? fontWeightLevel,
    bool clearFontWeight = false,
    String? textOverride,
    bool clearTextOverride = false,
    int? textColorValue,
    bool clearTextColor = false,
    int? textBgColorValue,
    bool clearTextBgColor = false,
    int? textGradientValue,
    bool clearTextGradient = false,
    double? letterSpacingDelta,
    bool? textGlow,
    int? textFxStyle,
    bool? textUpper,
    bool? textUnderline,
    double? underlineThickness,
    int? underlineColorValue,
    bool clearUnderlineColor = false,
    int? borderColorValue,
    bool clearBorderColor = false,
    int? bgColorValue,
    bool clearBgColor = false,
    int? bgGradientValue,
    bool clearBgGradient = false,
    int? bgGradientMidValue,
    bool clearBgGradientMid = false,
    double? bgGradientAngleDeg,
    int? bgGradientType,
    double? padTop,
    double? padRight,
    double? padBottom,
    double? padLeft,
    int? layoutSizing,
    double? borderWidth,
    double? borderTop,
    double? borderRight,
    double? borderBottom,
    double? borderLeft,
    bool clearBorderSides = false,
    bool clearBorderWidth = false,
    double? borderRadius,
    bool clearBorderRadius = false,
    double? rTL,
    double? rTR,
    double? rBR,
    double? rBL,
    bool clearCornerRadii = false,
    double? paddingDelta,
    int? blendModeIndex,
    double? opacity,
    bool? hidden,
    bool? locked,
    bool? clipContent,
    bool clearClipContent = false,
    bool? clipTop,
    bool? clipRight,
    bool? clipBottom,
    bool? clipLeft,
    bool clearClipEdges = false,
    int? zLayer,
    String? imageSource,
    bool clearImageSource = false,
    String? bgImageSource,
    bool clearBgImageSource = false,
    int? bgImageFit,
    double? bgOpacity,
    double? bgScale,
    double? bgDx,
    double? bgDy,
    bool? bgInside,
    double? bgBlur,
    double? bgRotationDeg,
    bool? bgFlipH,
    bool? bgFlipV,
    double? bgCropTop,
    double? bgCropBottom,
    double? bgCropLeft,
    double? bgCropRight,
    int? bgTintColorValue,
    bool clearBgTint = false,
    double? bgFeatherFade,
    DebugAnimType? bgAnimType,
    double? bgAnimSpeed,
    String? iconName,
    bool clearIconName = false,
    DebugAnimType? animType,
    double? animSpeed,
    int? motionCurveIndex,
    int? animDelayMs,
    double? hoverLift,
    double? rotationDeg,
    double? tiltXDeg,
    double? tiltYDeg,
    double? perspectiveDepth,
    double? depthZ,
    double? specularSheen,
    double? frostBlur,
    double? glassOpacity,
    double? shadowBlur,
    int? shadowColorValue,
    bool clearShadowColor = false,
    int? secondaryShadowColorValue,
    bool clearSecondaryShadowColor = false,
    bool? cornerFlares,
    bool? mosaicTiles,
    double? mosaicTileW,
    bool clearMosaicTileW = false,
    double? mosaicTileH,
    bool clearMosaicTileH = false,
    double? mosaicGap,
    double? mosaicCornerRadius,
    double? mosaicGlow,
    int? mosaicPaletteIndex,
    bool? leafGlassFrame,
    int? surfacePatternType,
    double? patternScale,
    double? patternIntensity,
    int? patternAccentColorValue,
    bool clearPatternAccentColor = false,
    double? innerShadowBlur,
    int? innerShadowColorValue,
    bool clearInnerShadowColor = false,
    double? innerShadowOffsetY,
    double? outerGlowBlur,
    int? outerGlowColorValue,
    bool clearOuterGlowColor = false,
    double? bevelIntensity,
    double? glassDiagonalSheen,
    double? rainbowEdgeGlow,
    int? dividerShapeIndex,
    int? dividerEdge,
    double? dividerHeight,
    int? dividerColorValue,
    bool clearDividerColor = false,
    double? pressScale,
    double? blur,
    double? imgScale,
    double? cropTop,
    double? cropBottom,
    double? cropLeft,
    double? cropRight,
    bool? imgFlipH,
    bool? imgFlipV,
    int? imgFitMode,
    double? imgDx,
    double? imgDy,
    double? imgOpacity,
    double? imgBlur,
    double? imgRotationDeg,
    double? imgFeatherFade,
    int? imgTintColorValue,
    bool clearImgTint = false,
    List<StudioImageLayer>? extraImages,
    String? tapModule,
    bool clearTapModule = false,
    String? fontFamily,
    bool clearFontFamily = false,
    double? cornerSmoothing,
    int? shapeMaskIndex,
    bool? springDragEnabled,
    double? springStiffness,
    double? springDamping,
    double? scrollParallax,
    int? pressBgColorValue,
    bool clearPressBgColor = false,
    bool? animOnce,
    bool? variantToggleEnabled,
    int? matcapPreset,
    double? fresnelRim,
    bool? followCursor3D,
    bool? scrollStoryEnabled,
    double? scrollStartPx,
    double? scrollEndPx,
    double? scrollPauseStart,
    double? scrollPauseEnd,
    double? scrollEndDx,
    double? scrollEndDy,
    double? scrollEndScale,
    double? scrollEndRotateY,
    double? scrollEndRotateZ,
    double? scrollEndOpacity,
    double? lightAzimuthDeg,
    double? extrudeDepth,
    int? fxPreset,
    double? imgBrightness,
    double? imgContrast,
    double? imgSaturation,
    double? imgTemperature,
    double? imgVignette,
    bool? imgInvert,
    String? imgFilterPreset,
    bool clearImgFilterPreset = false,
    String? videoOverlayPreset,
    bool clearVideoOverlay = false,
    double? videoOpacity,
    bool? videoClipInside,
  }) {
    return ElementOverride(
      dx: dx ?? this.dx,
      dy: dy ?? this.dy,
      scale: scale ?? this.scale,
      widthScale: widthScale ?? this.widthScale,
      heightScale: heightScale ?? this.heightScale,
      heightAnchorBottom: heightAnchorBottom ?? this.heightAnchorBottom,
      widthAnchor: widthAnchor ?? this.widthAnchor,
      neumorph: neumorph ?? this.neumorph,
      bgStrength: bgStrength ?? this.bgStrength,
      bgWash: bgWash ?? this.bgWash,
      fontSizeDelta: fontSizeDelta ?? this.fontSizeDelta,
      fontWeightLevel: clearFontWeight
          ? null
          : (fontWeightLevel ?? this.fontWeightLevel),
      textOverride: clearTextOverride
          ? null
          : (textOverride ?? this.textOverride),
      textColorValue: clearTextColor
          ? null
          : (textColorValue ?? this.textColorValue),
      textBgColorValue: clearTextBgColor
          ? null
          : (textBgColorValue ?? this.textBgColorValue),
      textGradientValue: clearTextGradient
          ? null
          : (textGradientValue ?? this.textGradientValue),
      letterSpacingDelta: letterSpacingDelta ?? this.letterSpacingDelta,
      textGlow: textGlow ?? this.textGlow,
      textFxStyle: textFxStyle ?? this.textFxStyle,
      textUpper: textUpper ?? this.textUpper,
      textUnderline: textUnderline ?? this.textUnderline,
      underlineThickness: underlineThickness ?? this.underlineThickness,
      underlineColorValue: clearUnderlineColor
          ? null
          : (underlineColorValue ?? this.underlineColorValue),
      borderColorValue: clearBorderColor
          ? null
          : (borderColorValue ?? this.borderColorValue),
      bgColorValue: clearBgColor ? null : (bgColorValue ?? this.bgColorValue),
      bgGradientValue: clearBgGradient
          ? null
          : (bgGradientValue ?? this.bgGradientValue),
      bgGradientMidValue: clearBgGradientMid
          ? null
          : (bgGradientMidValue ?? this.bgGradientMidValue),
      bgGradientAngleDeg: bgGradientAngleDeg ?? this.bgGradientAngleDeg,
      bgGradientType: bgGradientType ?? this.bgGradientType,
      padTop: padTop ?? this.padTop,
      padRight: padRight ?? this.padRight,
      padBottom: padBottom ?? this.padBottom,
      padLeft: padLeft ?? this.padLeft,
      layoutSizing: layoutSizing ?? this.layoutSizing,
      borderWidth: clearBorderWidth ? null : (borderWidth ?? this.borderWidth),
      borderTop: clearBorderSides ? null : (borderTop ?? this.borderTop),
      borderRight: clearBorderSides ? null : (borderRight ?? this.borderRight),
      borderBottom: clearBorderSides
          ? null
          : (borderBottom ?? this.borderBottom),
      borderLeft: clearBorderSides ? null : (borderLeft ?? this.borderLeft),
      borderRadius: clearBorderRadius
          ? null
          : (borderRadius ?? this.borderRadius),
      rTL: clearCornerRadii ? null : (rTL ?? this.rTL),
      rTR: clearCornerRadii ? null : (rTR ?? this.rTR),
      rBR: clearCornerRadii ? null : (rBR ?? this.rBR),
      rBL: clearCornerRadii ? null : (rBL ?? this.rBL),
      paddingDelta: paddingDelta ?? this.paddingDelta,
      blendModeIndex: blendModeIndex ?? this.blendModeIndex,
      opacity: opacity ?? this.opacity,
      hidden: hidden ?? this.hidden,
      locked: locked ?? this.locked,
      clipContent: clearClipContent ? null : (clipContent ?? this.clipContent),
      clipTop: clearClipEdges ? null : (clipTop ?? this.clipTop),
      clipRight: clearClipEdges ? null : (clipRight ?? this.clipRight),
      clipBottom: clearClipEdges ? null : (clipBottom ?? this.clipBottom),
      clipLeft: clearClipEdges ? null : (clipLeft ?? this.clipLeft),
      zLayer: zLayer ?? this.zLayer,
      imageSource: clearImageSource ? null : (imageSource ?? this.imageSource),
      bgImageSource: clearBgImageSource
          ? null
          : (bgImageSource ?? this.bgImageSource),
      bgImageFit: bgImageFit ?? this.bgImageFit,
      bgOpacity: bgOpacity ?? this.bgOpacity,
      bgScale: bgScale ?? this.bgScale,
      bgDx: bgDx ?? this.bgDx,
      bgDy: bgDy ?? this.bgDy,
      bgInside: bgInside ?? this.bgInside,
      bgBlur: bgBlur ?? this.bgBlur,
      bgRotationDeg: bgRotationDeg ?? this.bgRotationDeg,
      bgFlipH: bgFlipH ?? this.bgFlipH,
      bgFlipV: bgFlipV ?? this.bgFlipV,
      bgCropTop: bgCropTop ?? this.bgCropTop,
      bgCropBottom: bgCropBottom ?? this.bgCropBottom,
      bgCropLeft: bgCropLeft ?? this.bgCropLeft,
      bgCropRight: bgCropRight ?? this.bgCropRight,
      bgTintColorValue: clearBgTint
          ? null
          : (bgTintColorValue ?? this.bgTintColorValue),
      bgFeatherFade: bgFeatherFade ?? this.bgFeatherFade,
      bgAnimType: bgAnimType ?? this.bgAnimType,
      bgAnimSpeed: bgAnimSpeed ?? this.bgAnimSpeed,
      iconName: clearIconName ? null : (iconName ?? this.iconName),
      animType: animType ?? this.animType,
      animSpeed: animSpeed ?? this.animSpeed,
      motionCurveIndex: motionCurveIndex ?? this.motionCurveIndex,
      animDelayMs: animDelayMs ?? this.animDelayMs,
      hoverLift: hoverLift ?? this.hoverLift,
      rotationDeg: rotationDeg ?? this.rotationDeg,
      tiltXDeg: tiltXDeg ?? this.tiltXDeg,
      tiltYDeg: tiltYDeg ?? this.tiltYDeg,
      perspectiveDepth: perspectiveDepth ?? this.perspectiveDepth,
      depthZ: depthZ ?? this.depthZ,
      specularSheen: specularSheen ?? this.specularSheen,
      frostBlur: frostBlur ?? this.frostBlur,
      glassOpacity: glassOpacity ?? this.glassOpacity,
      shadowBlur: shadowBlur ?? this.shadowBlur,
      shadowColorValue: clearShadowColor
          ? null
          : (shadowColorValue ?? this.shadowColorValue),
      secondaryShadowColorValue: clearSecondaryShadowColor
          ? null
          : (secondaryShadowColorValue ?? this.secondaryShadowColorValue),
      cornerFlares: cornerFlares ?? this.cornerFlares,
      mosaicTiles: mosaicTiles ?? this.mosaicTiles,
      mosaicTileW: clearMosaicTileW ? null : (mosaicTileW ?? this.mosaicTileW),
      mosaicTileH: clearMosaicTileH ? null : (mosaicTileH ?? this.mosaicTileH),
      mosaicGap: mosaicGap ?? this.mosaicGap,
      mosaicCornerRadius: mosaicCornerRadius ?? this.mosaicCornerRadius,
      mosaicGlow: mosaicGlow ?? this.mosaicGlow,
      mosaicPaletteIndex: mosaicPaletteIndex ?? this.mosaicPaletteIndex,
      leafGlassFrame: leafGlassFrame ?? this.leafGlassFrame,
      surfacePatternType: surfacePatternType ?? this.surfacePatternType,
      patternScale: patternScale ?? this.patternScale,
      patternIntensity: patternIntensity ?? this.patternIntensity,
      patternAccentColorValue: clearPatternAccentColor
          ? null
          : (patternAccentColorValue ?? this.patternAccentColorValue),
      innerShadowBlur: innerShadowBlur ?? this.innerShadowBlur,
      innerShadowColorValue: clearInnerShadowColor
          ? null
          : (innerShadowColorValue ?? this.innerShadowColorValue),
      innerShadowOffsetY: innerShadowOffsetY ?? this.innerShadowOffsetY,
      outerGlowBlur: outerGlowBlur ?? this.outerGlowBlur,
      outerGlowColorValue: clearOuterGlowColor
          ? null
          : (outerGlowColorValue ?? this.outerGlowColorValue),
      bevelIntensity: bevelIntensity ?? this.bevelIntensity,
      glassDiagonalSheen: glassDiagonalSheen ?? this.glassDiagonalSheen,
      rainbowEdgeGlow: rainbowEdgeGlow ?? this.rainbowEdgeGlow,
      dividerShapeIndex: dividerShapeIndex ?? this.dividerShapeIndex,
      dividerEdge: dividerEdge ?? this.dividerEdge,
      dividerHeight: dividerHeight ?? this.dividerHeight,
      dividerColorValue: clearDividerColor
          ? null
          : (dividerColorValue ?? this.dividerColorValue),
      pressScale: pressScale ?? this.pressScale,
      blur: blur ?? this.blur,
      imgScale: imgScale ?? this.imgScale,
      cropTop: cropTop ?? this.cropTop,
      cropBottom: cropBottom ?? this.cropBottom,
      cropLeft: cropLeft ?? this.cropLeft,
      cropRight: cropRight ?? this.cropRight,
      imgFlipH: imgFlipH ?? this.imgFlipH,
      imgFlipV: imgFlipV ?? this.imgFlipV,
      imgFitMode: imgFitMode ?? this.imgFitMode,
      imgDx: imgDx ?? this.imgDx,
      imgDy: imgDy ?? this.imgDy,
      imgOpacity: imgOpacity ?? this.imgOpacity,
      imgBlur: imgBlur ?? this.imgBlur,
      imgRotationDeg: imgRotationDeg ?? this.imgRotationDeg,
      imgFeatherFade: imgFeatherFade ?? this.imgFeatherFade,
      imgTintColorValue: clearImgTint
          ? null
          : (imgTintColorValue ?? this.imgTintColorValue),
      extraImages: extraImages ?? this.extraImages,
      tapModule: clearTapModule ? null : (tapModule ?? this.tapModule),
      fontFamily: clearFontFamily ? null : (fontFamily ?? this.fontFamily),
      cornerSmoothing: cornerSmoothing ?? this.cornerSmoothing,
      shapeMaskIndex: shapeMaskIndex ?? this.shapeMaskIndex,
      springDragEnabled: springDragEnabled ?? this.springDragEnabled,
      springStiffness: springStiffness ?? this.springStiffness,
      springDamping: springDamping ?? this.springDamping,
      scrollParallax: scrollParallax ?? this.scrollParallax,
      pressBgColorValue: clearPressBgColor
          ? null
          : (pressBgColorValue ?? this.pressBgColorValue),
      animOnce: animOnce ?? this.animOnce,
      variantToggleEnabled: variantToggleEnabled ?? this.variantToggleEnabled,
      matcapPreset: matcapPreset ?? this.matcapPreset,
      fresnelRim: fresnelRim ?? this.fresnelRim,
      followCursor3D: followCursor3D ?? this.followCursor3D,
      scrollStoryEnabled: scrollStoryEnabled ?? this.scrollStoryEnabled,
      scrollStartPx: scrollStartPx ?? this.scrollStartPx,
      scrollEndPx: scrollEndPx ?? this.scrollEndPx,
      scrollPauseStart: scrollPauseStart ?? this.scrollPauseStart,
      scrollPauseEnd: scrollPauseEnd ?? this.scrollPauseEnd,
      scrollEndDx: scrollEndDx ?? this.scrollEndDx,
      scrollEndDy: scrollEndDy ?? this.scrollEndDy,
      scrollEndScale: scrollEndScale ?? this.scrollEndScale,
      scrollEndRotateY: scrollEndRotateY ?? this.scrollEndRotateY,
      scrollEndRotateZ: scrollEndRotateZ ?? this.scrollEndRotateZ,
      scrollEndOpacity: scrollEndOpacity ?? this.scrollEndOpacity,
      lightAzimuthDeg: lightAzimuthDeg ?? this.lightAzimuthDeg,
      extrudeDepth: extrudeDepth ?? this.extrudeDepth,
      fxPreset: fxPreset ?? this.fxPreset,
      imgBrightness: imgBrightness ?? this.imgBrightness,
      imgContrast: imgContrast ?? this.imgContrast,
      imgSaturation: imgSaturation ?? this.imgSaturation,
      imgTemperature: imgTemperature ?? this.imgTemperature,
      imgVignette: imgVignette ?? this.imgVignette,
      imgInvert: imgInvert ?? this.imgInvert,
      imgFilterPreset: clearImgFilterPreset
          ? null
          : (imgFilterPreset ?? this.imgFilterPreset),
      videoOverlayPreset: clearVideoOverlay
          ? null
          : (videoOverlayPreset ?? this.videoOverlayPreset),
      videoOpacity: videoOpacity ?? this.videoOpacity,
      videoClipInside: videoClipInside ?? this.videoClipInside,
    );
  }

  Map<String, dynamic> toJson() => {
    if (dx != 0) 'dx': double.parse(dx.toStringAsFixed(1)),
    if (dy != 0) 'dy': double.parse(dy.toStringAsFixed(1)),
    if (scale != 1.0) 'scale': double.parse(scale.toStringAsFixed(2)),
    if (widthScale != 1.0)
      'widthScale': double.parse(widthScale.toStringAsFixed(2)),
    if (heightScale != 1.0)
      'heightScale': double.parse(heightScale.toStringAsFixed(2)),
    if (heightAnchorBottom) 'heightAnchorBottom': true,
    if (widthAnchor != 0) 'widthAnchor': widthAnchor,
    if (neumorph) 'neumorph': true,
    if (bgWash) 'bgWash': true,
    if (bgStrength != null)
      'bgStrength': double.parse(bgStrength!.toStringAsFixed(2)),
    if (fontSizeDelta != 0)
      'fontSizeDelta': double.parse(fontSizeDelta.toStringAsFixed(1)),
    if (fontWeightLevel != null) 'fontWeightLevel': fontWeightLevel,
    if (textOverride != null) 'textOverride': textOverride,
    if (textColorValue != null) 'textColorValue': textColorValue,
    if (textBgColorValue != null) 'textBgColorValue': textBgColorValue,
    if (textGradientValue != null) 'textGradientValue': textGradientValue,
    if (letterSpacingDelta != 0.0)
      'letterSpacingDelta': double.parse(letterSpacingDelta.toStringAsFixed(1)),
    if (textGlow) 'textGlow': true,
    if (textFxStyle != 0) 'textFxStyle': textFxStyle,
    if (textUpper) 'textUpper': true,
    if (textUnderline) 'textUnderline': true,
    if ((underlineThickness - 2.0).abs() > 0.01)
      'underlineThickness': double.parse(underlineThickness.toStringAsFixed(1)),
    if (underlineColorValue != null) 'underlineColorValue': underlineColorValue,
    if (borderColorValue != null) 'borderColorValue': borderColorValue,
    if (bgColorValue != null) 'bgColorValue': bgColorValue,
    if (bgGradientValue != null) 'bgGradientValue': bgGradientValue,
    if (bgGradientMidValue != null) 'bgGradientMidValue': bgGradientMidValue,
    if (bgGradientAngleDeg != 90.0)
      'bgGradientAngleDeg': double.parse(bgGradientAngleDeg.toStringAsFixed(1)),
    if (bgGradientType != 0) 'bgGradientType': bgGradientType,
    if (padTop != 0.0) 'padTop': double.parse(padTop.toStringAsFixed(1)),
    if (padRight != 0.0) 'padRight': double.parse(padRight.toStringAsFixed(1)),
    if (padBottom != 0.0)
      'padBottom': double.parse(padBottom.toStringAsFixed(1)),
    if (padLeft != 0.0) 'padLeft': double.parse(padLeft.toStringAsFixed(1)),
    if (layoutSizing != 0) 'layoutSizing': layoutSizing,
    if (borderWidth != null)
      'borderWidth': double.parse(borderWidth!.toStringAsFixed(1)),
    if (borderTop != null)
      'borderTop': double.parse(borderTop!.toStringAsFixed(1)),
    if (borderRight != null)
      'borderRight': double.parse(borderRight!.toStringAsFixed(1)),
    if (borderBottom != null)
      'borderBottom': double.parse(borderBottom!.toStringAsFixed(1)),
    if (borderLeft != null)
      'borderLeft': double.parse(borderLeft!.toStringAsFixed(1)),
    if (borderRadius != null)
      'borderRadius': double.parse(borderRadius!.toStringAsFixed(1)),
    if (rTL != null) 'rTL': double.parse(rTL!.toStringAsFixed(1)),
    if (rTR != null) 'rTR': double.parse(rTR!.toStringAsFixed(1)),
    if (rBR != null) 'rBR': double.parse(rBR!.toStringAsFixed(1)),
    if (rBL != null) 'rBL': double.parse(rBL!.toStringAsFixed(1)),
    if (paddingDelta != 0.0)
      'paddingDelta': double.parse(paddingDelta.toStringAsFixed(1)),
    if (blendModeIndex != 0) 'blendModeIndex': blendModeIndex,
    if (opacity != 1.0) 'opacity': double.parse(opacity.toStringAsFixed(2)),
    if (hidden) 'hidden': true,
    if (locked) 'locked': true,
    if (clipContent != null) 'clipContent': clipContent,
    if (clipTop != null) 'clipTop': clipTop,
    if (clipRight != null) 'clipRight': clipRight,
    if (clipBottom != null) 'clipBottom': clipBottom,
    if (clipLeft != null) 'clipLeft': clipLeft,
    if (zLayer != 0) 'zLayer': zLayer,
    if (imageSource != null) 'imageSource': imageSource,
    if (bgImageSource != null) 'bgImageSource': bgImageSource,
    if (bgImageFit != 0) 'bgImageFit': bgImageFit,
    if (bgOpacity != 1.0)
      'bgOpacity': double.parse(bgOpacity.toStringAsFixed(2)),
    if (bgScale != 1.0) 'bgScale': double.parse(bgScale.toStringAsFixed(2)),
    if (bgDx != 0) 'bgDx': double.parse(bgDx.toStringAsFixed(1)),
    if (bgDy != 0) 'bgDy': double.parse(bgDy.toStringAsFixed(1)),
    if (!bgInside) 'bgInside': false,
    if (bgBlur != 0) 'bgBlur': double.parse(bgBlur.toStringAsFixed(1)),
    if (bgRotationDeg != 0)
      'bgRotationDeg': double.parse(bgRotationDeg.toStringAsFixed(1)),
    if (bgFlipH) 'bgFlipH': true,
    if (bgFlipV) 'bgFlipV': true,
    if (bgCropTop != 0) 'bgCropTop': double.parse(bgCropTop.toStringAsFixed(2)),
    if (bgCropBottom != 0)
      'bgCropBottom': double.parse(bgCropBottom.toStringAsFixed(2)),
    if (bgCropLeft != 0)
      'bgCropLeft': double.parse(bgCropLeft.toStringAsFixed(2)),
    if (bgCropRight != 0)
      'bgCropRight': double.parse(bgCropRight.toStringAsFixed(2)),
    if (bgTintColorValue != null) 'bgTintColorValue': bgTintColorValue,
    if (bgFeatherFade != 0)
      'bgFeatherFade': double.parse(bgFeatherFade.toStringAsFixed(2)),
    if (bgAnimType != DebugAnimType.none) 'bgAnimType': bgAnimType.name,
    if (bgAnimSpeed != 1.0)
      'bgAnimSpeed': double.parse(bgAnimSpeed.toStringAsFixed(2)),
    if (iconName != null) 'iconName': iconName,
    if (animType != DebugAnimType.none) 'animType': animType.name,
    if (animSpeed != 1.0)
      'animSpeed': double.parse(animSpeed.toStringAsFixed(2)),
    if (motionCurveIndex != 0) 'motionCurveIndex': motionCurveIndex,
    if (animDelayMs != 0) 'animDelayMs': animDelayMs,
    if (hoverLift != 0.0)
      'hoverLift': double.parse(hoverLift.toStringAsFixed(1)),
    if (rotationDeg != 0)
      'rotationDeg': double.parse(rotationDeg.toStringAsFixed(1)),
    if (tiltXDeg != 0) 'tiltXDeg': double.parse(tiltXDeg.toStringAsFixed(1)),
    if (tiltYDeg != 0) 'tiltYDeg': double.parse(tiltYDeg.toStringAsFixed(1)),
    if ((perspectiveDepth - 0.0016).abs() >= 0.0001)
      'perspectiveDepth': double.parse(perspectiveDepth.toStringAsFixed(4)),
    if (depthZ != 0.0) 'depthZ': double.parse(depthZ.toStringAsFixed(1)),
    if (specularSheen != 0.0)
      'specularSheen': double.parse(specularSheen.toStringAsFixed(2)),
    if (frostBlur != 0.0)
      'frostBlur': double.parse(frostBlur.toStringAsFixed(1)),
    if ((glassOpacity - 0.14).abs() >= 0.005)
      'glassOpacity': double.parse(glassOpacity.toStringAsFixed(2)),
    if (shadowBlur != 0)
      'shadowBlur': double.parse(shadowBlur.toStringAsFixed(1)),
    if (shadowColorValue != null) 'shadowColorValue': shadowColorValue,
    if (secondaryShadowColorValue != null)
      'secondaryShadowColorValue': secondaryShadowColorValue,
    if (cornerFlares) 'cornerFlares': true,
    if (mosaicTiles) 'mosaicTiles': true,
    if (mosaicTileW != null)
      'mosaicTileW': double.parse(mosaicTileW!.toStringAsFixed(1)),
    if (mosaicTileH != null)
      'mosaicTileH': double.parse(mosaicTileH!.toStringAsFixed(1)),
    if ((mosaicGap - 5.0).abs() >= 0.05)
      'mosaicGap': double.parse(mosaicGap.toStringAsFixed(1)),
    if ((mosaicCornerRadius - 8.0).abs() >= 0.05)
      'mosaicCornerRadius': double.parse(mosaicCornerRadius.toStringAsFixed(1)),
    if ((mosaicGlow - 0.78).abs() >= 0.02)
      'mosaicGlow': double.parse(mosaicGlow.toStringAsFixed(2)),
    if (mosaicPaletteIndex != 0) 'mosaicPaletteIndex': mosaicPaletteIndex,
    if (leafGlassFrame) 'leafGlassFrame': true,
    if (surfacePatternType != 0) 'surfacePatternType': surfacePatternType,
    if ((patternScale - 1.0).abs() >= 0.01)
      'patternScale': double.parse(patternScale.toStringAsFixed(2)),
    if ((patternIntensity - 0.75).abs() >= 0.01)
      'patternIntensity': double.parse(patternIntensity.toStringAsFixed(2)),
    if (patternAccentColorValue != null)
      'patternAccentColorValue': patternAccentColorValue,
    if (innerShadowBlur != 0.0)
      'innerShadowBlur': double.parse(innerShadowBlur.toStringAsFixed(1)),
    if (innerShadowColorValue != null)
      'innerShadowColorValue': innerShadowColorValue,
    if ((innerShadowOffsetY - 4.0).abs() >= 0.05)
      'innerShadowOffsetY': double.parse(innerShadowOffsetY.toStringAsFixed(1)),
    if (outerGlowBlur != 0.0)
      'outerGlowBlur': double.parse(outerGlowBlur.toStringAsFixed(1)),
    if (outerGlowColorValue != null) 'outerGlowColorValue': outerGlowColorValue,
    if (bevelIntensity != 0.0)
      'bevelIntensity': double.parse(bevelIntensity.toStringAsFixed(2)),
    if (glassDiagonalSheen != 0.0)
      'glassDiagonalSheen': double.parse(glassDiagonalSheen.toStringAsFixed(2)),
    if (rainbowEdgeGlow != 0.0)
      'rainbowEdgeGlow': double.parse(rainbowEdgeGlow.toStringAsFixed(2)),
    if (dividerShapeIndex != 0) 'dividerShapeIndex': dividerShapeIndex,
    if (dividerEdge != 0) 'dividerEdge': dividerEdge,
    if ((dividerHeight - 18.0).abs() >= 0.05)
      'dividerHeight': double.parse(dividerHeight.toStringAsFixed(1)),
    if (dividerColorValue != null) 'dividerColorValue': dividerColorValue,
    if (pressScale != 1.0)
      'pressScale': double.parse(pressScale.toStringAsFixed(2)),
    if (blur != 0) 'blur': double.parse(blur.toStringAsFixed(1)),
    if (imgScale != 1.0) 'imgScale': double.parse(imgScale.toStringAsFixed(2)),
    if (cropTop != 0) 'cropTop': double.parse(cropTop.toStringAsFixed(2)),
    if (cropBottom != 0)
      'cropBottom': double.parse(cropBottom.toStringAsFixed(2)),
    if (cropLeft != 0) 'cropLeft': double.parse(cropLeft.toStringAsFixed(2)),
    if (cropRight != 0) 'cropRight': double.parse(cropRight.toStringAsFixed(2)),
    if (imgFlipH) 'imgFlipH': true,
    if (imgFlipV) 'imgFlipV': true,
    if (imgFitMode != 0) 'imgFitMode': imgFitMode,
    if (imgDx != 0) 'imgDx': double.parse(imgDx.toStringAsFixed(1)),
    if (imgDy != 0) 'imgDy': double.parse(imgDy.toStringAsFixed(1)),
    if (imgOpacity != 1.0)
      'imgOpacity': double.parse(imgOpacity.toStringAsFixed(2)),
    if (imgBlur != 0) 'imgBlur': double.parse(imgBlur.toStringAsFixed(1)),
    if (imgRotationDeg != 0)
      'imgRotationDeg': double.parse(imgRotationDeg.toStringAsFixed(1)),
    if (imgFeatherFade != 0)
      'imgFeatherFade': double.parse(imgFeatherFade.toStringAsFixed(2)),
    if (imgTintColorValue != null) 'imgTintColorValue': imgTintColorValue,
    if (extraImages.isNotEmpty)
      'extraImages': [for (final l in extraImages) l.toJson()],
    if (tapModule != null) 'tapModule': tapModule,
    if (fontFamily != null) 'fontFamily': fontFamily,
    if (cornerSmoothing != 0.0)
      'cornerSmoothing': double.parse(cornerSmoothing.toStringAsFixed(2)),
    if (shapeMaskIndex != 0) 'shapeMaskIndex': shapeMaskIndex,
    if (springDragEnabled) 'springDragEnabled': true,
    if ((springStiffness - 320.0).abs() >= 0.1)
      'springStiffness': double.parse(springStiffness.toStringAsFixed(0)),
    if ((springDamping - 20.0).abs() >= 0.1)
      'springDamping': double.parse(springDamping.toStringAsFixed(1)),
    if (scrollParallax != 0.0)
      'scrollParallax': double.parse(scrollParallax.toStringAsFixed(2)),
    if (pressBgColorValue != null) 'pressBgColorValue': pressBgColorValue,
    if (animOnce) 'animOnce': true,
    if (variantToggleEnabled) 'variantToggleEnabled': true,
    if (matcapPreset != 0) 'matcapPreset': matcapPreset,
    if (fresnelRim != 0.0)
      'fresnelRim': double.parse(fresnelRim.toStringAsFixed(2)),
    if (followCursor3D) 'followCursor3D': true,
    if (scrollStoryEnabled) 'scrollStoryEnabled': true,
    if (scrollStartPx != 0.0)
      'scrollStartPx': double.parse(scrollStartPx.toStringAsFixed(1)),
    if ((scrollEndPx - 240.0).abs() >= 0.1)
      'scrollEndPx': double.parse(scrollEndPx.toStringAsFixed(1)),
    if (scrollPauseStart != 0.0)
      'scrollPauseStart': double.parse(scrollPauseStart.toStringAsFixed(2)),
    if (scrollPauseEnd != 0.0)
      'scrollPauseEnd': double.parse(scrollPauseEnd.toStringAsFixed(2)),
    if (scrollEndDx != 0.0)
      'scrollEndDx': double.parse(scrollEndDx.toStringAsFixed(1)),
    if (scrollEndDy != 0.0)
      'scrollEndDy': double.parse(scrollEndDy.toStringAsFixed(1)),
    if (scrollEndScale != 1.0)
      'scrollEndScale': double.parse(scrollEndScale.toStringAsFixed(2)),
    if (scrollEndRotateY != 0.0)
      'scrollEndRotateY': double.parse(scrollEndRotateY.toStringAsFixed(1)),
    if (scrollEndRotateZ != 0.0)
      'scrollEndRotateZ': double.parse(scrollEndRotateZ.toStringAsFixed(1)),
    if (scrollEndOpacity != 1.0)
      'scrollEndOpacity': double.parse(scrollEndOpacity.toStringAsFixed(2)),
    if ((lightAzimuthDeg - 315.0).abs() >= 0.5)
      'lightAzimuthDeg': double.parse(lightAzimuthDeg.toStringAsFixed(0)),
    if (extrudeDepth != 0.0)
      'extrudeDepth': double.parse(extrudeDepth.toStringAsFixed(1)),
    if (fxPreset != 0) 'fxPreset': fxPreset,
    if (imgBrightness != 0.0)
      'imgBrightness': double.parse(imgBrightness.toStringAsFixed(2)),
    if (imgContrast != 0.0)
      'imgContrast': double.parse(imgContrast.toStringAsFixed(2)),
    if (imgSaturation != 0.0)
      'imgSaturation': double.parse(imgSaturation.toStringAsFixed(2)),
    if (imgTemperature != 0.0)
      'imgTemperature': double.parse(imgTemperature.toStringAsFixed(2)),
    if (imgVignette != 0.0)
      'imgVignette': double.parse(imgVignette.toStringAsFixed(2)),
    if (imgInvert) 'imgInvert': true,
    if (imgFilterPreset != null) 'imgFilterPreset': imgFilterPreset,
    if (videoOverlayPreset != null) 'videoOverlayPreset': videoOverlayPreset,
    if ((videoOpacity - 0.55).abs() >= 0.01)
      'videoOpacity': double.parse(videoOpacity.toStringAsFixed(2)),
    if (!videoClipInside) 'videoClipInside': false,
  };

  factory ElementOverride.fromJson(Map<String, dynamic> json) {
    final animName = json['animType'] as String?;
    final bgAnimName = json['bgAnimType'] as String?;
    final rawLayers = json['extraImages'];
    return ElementOverride(
      dx: (json['dx'] as num?)?.toDouble() ?? 0.0,
      dy: (json['dy'] as num?)?.toDouble() ?? 0.0,
      scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
      widthScale: (json['widthScale'] as num?)?.toDouble() ?? 1.0,
      heightScale: (json['heightScale'] as num?)?.toDouble() ?? 1.0,
      heightAnchorBottom: json['heightAnchorBottom'] == true,
      widthAnchor: (json['widthAnchor'] as num?)?.toInt() ?? 0,
      neumorph: json['neumorph'] == true,
      bgStrength: (json['bgStrength'] as num?)?.toDouble(),
      bgWash: json['bgWash'] == true,
      fontSizeDelta: (json['fontSizeDelta'] as num?)?.toDouble() ?? 0.0,
      fontWeightLevel: json['fontWeightLevel'] as int?,
      textOverride: json['textOverride'] as String?,
      textColorValue: json['textColorValue'] as int?,
      textBgColorValue: json['textBgColorValue'] as int?,
      textGradientValue: json['textGradientValue'] as int?,
      letterSpacingDelta:
          (json['letterSpacingDelta'] as num?)?.toDouble() ?? 0.0,
      textGlow: json['textGlow'] == true,
      textFxStyle: ((json['textFxStyle'] as num?)?.toInt() ?? 0).clamp(0, 7),
      textUpper: json['textUpper'] == true,
      textUnderline: json['textUnderline'] == true,
      underlineThickness:
          ((json['underlineThickness'] as num?)?.toDouble() ?? 2.0).clamp(
            0.5,
            8.0,
          ),
      underlineColorValue: json['underlineColorValue'] as int?,
      borderColorValue: json['borderColorValue'] as int?,
      bgColorValue: json['bgColorValue'] as int?,
      bgGradientValue: json['bgGradientValue'] as int?,
      bgGradientMidValue: json['bgGradientMidValue'] as int?,
      bgGradientAngleDeg:
          ((json['bgGradientAngleDeg'] as num?)?.toDouble() ?? 90.0).clamp(
            0.0,
            360.0,
          ),
      bgGradientType: ((json['bgGradientType'] as num?)?.toInt() ?? 0).clamp(
        0,
        2,
      ),
      padTop: ((json['padTop'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 32.0),
      padRight: ((json['padRight'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        32.0,
      ),
      padBottom: ((json['padBottom'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        32.0,
      ),
      padLeft: ((json['padLeft'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 32.0),
      layoutSizing: ((json['layoutSizing'] as num?)?.toInt() ?? 0).clamp(0, 3),
      borderWidth: (json['borderWidth'] as num?)?.toDouble(),
      borderTop: (json['borderTop'] as num?)?.toDouble(),
      borderRight: (json['borderRight'] as num?)?.toDouble(),
      borderBottom: (json['borderBottom'] as num?)?.toDouble(),
      borderLeft: (json['borderLeft'] as num?)?.toDouble(),
      borderRadius: (json['borderRadius'] as num?)?.toDouble(),
      rTL: (json['rTL'] as num?)?.toDouble(),
      rTR: (json['rTR'] as num?)?.toDouble(),
      rBR: (json['rBR'] as num?)?.toDouble(),
      rBL: (json['rBL'] as num?)?.toDouble(),
      paddingDelta: ((json['paddingDelta'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        24.0,
      ),
      blendModeIndex: ((json['blendModeIndex'] as num?)?.toInt() ?? 0).clamp(
        0,
        5,
      ),
      opacity: (json['opacity'] as num?)?.toDouble() ?? 1.0,
      hidden: (json['hidden'] as bool?) ?? false,
      locked: (json['locked'] as bool?) ?? false,
      clipContent: json['clipContent'] as bool?,
      clipTop: json['clipTop'] as bool?,
      clipRight: json['clipRight'] as bool?,
      clipBottom: json['clipBottom'] as bool?,
      clipLeft: json['clipLeft'] as bool?,
      zLayer: (json['zLayer'] as int?) ?? 0,
      imageSource: json['imageSource'] as String?,
      bgImageSource: json['bgImageSource'] as String?,
      bgImageFit: (json['bgImageFit'] as num?)?.toInt() ?? 0,
      bgOpacity: (json['bgOpacity'] as num?)?.toDouble() ?? 1.0,
      bgScale: ((json['bgScale'] as num?)?.toDouble() ?? 1.0).clamp(
        0.05,
        100.0,
      ),
      bgDx: ((json['bgDx'] as num?)?.toDouble() ?? 0.0).clamp(-240.0, 240.0),
      bgDy: ((json['bgDy'] as num?)?.toDouble() ?? 0.0).clamp(-240.0, 240.0),
      bgInside: (json['bgInside'] as bool?) ?? true,
      bgBlur: ((json['bgBlur'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 64.0),
      bgRotationDeg: ((json['bgRotationDeg'] as num?)?.toDouble() ?? 0.0).clamp(
        -360.0,
        360.0,
      ),
      bgFlipH: json['bgFlipH'] == true,
      bgFlipV: json['bgFlipV'] == true,
      bgCropTop: ((json['bgCropTop'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        0.9,
      ),
      bgCropBottom: ((json['bgCropBottom'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        0.9,
      ),
      bgCropLeft: ((json['bgCropLeft'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        0.9,
      ),
      bgCropRight: ((json['bgCropRight'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        0.9,
      ),
      bgTintColorValue: json['bgTintColorValue'] as int?,
      bgFeatherFade: ((json['bgFeatherFade'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        1.0,
      ),
      bgAnimType: DebugAnimType.values.firstWhere(
        (e) => e.name == bgAnimName,
        orElse: () => DebugAnimType.none,
      ),
      bgAnimSpeed: ((json['bgAnimSpeed'] as num?)?.toDouble() ?? 1.0).clamp(
        0.25,
        3.0,
      ),
      iconName: json['iconName'] as String?,
      animType: DebugAnimType.values.firstWhere(
        (e) => e.name == animName,
        orElse: () => DebugAnimType.none,
      ),
      animSpeed: (json['animSpeed'] as num?)?.toDouble() ?? 1.0,
      motionCurveIndex: ((json['motionCurveIndex'] as num?)?.toInt() ?? 0)
          .clamp(0, 4),
      animDelayMs: ((json['animDelayMs'] as num?)?.toInt() ?? 0).clamp(0, 600),
      hoverLift: ((json['hoverLift'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        12.0,
      ),
      rotationDeg: ((json['rotationDeg'] as num?)?.toDouble() ?? 0.0).clamp(
        -360.0,
        360.0,
      ),
      tiltXDeg: ((json['tiltXDeg'] as num?)?.toDouble() ?? 0.0).clamp(
        -40.0,
        40.0,
      ),
      tiltYDeg: ((json['tiltYDeg'] as num?)?.toDouble() ?? 0.0).clamp(
        -40.0,
        40.0,
      ),
      perspectiveDepth:
          ((json['perspectiveDepth'] as num?)?.toDouble() ?? 0.0016).clamp(
            0.0005,
            0.005,
          ),
      depthZ: ((json['depthZ'] as num?)?.toDouble() ?? 0.0).clamp(
        -120.0,
        120.0,
      ),
      specularSheen: ((json['specularSheen'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        1.0,
      ),
      frostBlur: ((json['frostBlur'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        24.0,
      ),
      glassOpacity: ((json['glassOpacity'] as num?)?.toDouble() ?? 0.14).clamp(
        0.0,
        0.92,
      ),
      shadowBlur: ((json['shadowBlur'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        48.0,
      ),
      shadowColorValue: json['shadowColorValue'] as int?,
      pressScale: ((json['pressScale'] as num?)?.toDouble() ?? 1.0).clamp(
        0.5,
        1.0,
      ),
      blur: ((json['blur'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 20.0),
      imgScale: ((json['imgScale'] as num?)?.toDouble() ?? 1.0).clamp(0.3, 3.0),
      cropTop: ((json['cropTop'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 0.9),
      cropBottom: ((json['cropBottom'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        0.9,
      ),
      cropLeft: ((json['cropLeft'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 0.9),
      cropRight: ((json['cropRight'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        0.9,
      ),
      imgFlipH: json['imgFlipH'] == true,
      imgFlipV: json['imgFlipV'] == true,
      imgFitMode: ((json['imgFitMode'] as num?)?.toInt() ?? 0).clamp(0, 3),
      imgDx: ((json['imgDx'] as num?)?.toDouble() ?? 0.0).clamp(-240.0, 240.0),
      imgDy: ((json['imgDy'] as num?)?.toDouble() ?? 0.0).clamp(-240.0, 240.0),
      imgOpacity: ((json['imgOpacity'] as num?)?.toDouble() ?? 1.0).clamp(
        0.02,
        1.0,
      ),
      imgBlur: ((json['imgBlur'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 64.0),
      imgRotationDeg: ((json['imgRotationDeg'] as num?)?.toDouble() ?? 0.0)
          .clamp(-360.0, 360.0),
      imgFeatherFade: ((json['imgFeatherFade'] as num?)?.toDouble() ?? 0.0)
          .clamp(0.0, 1.0),
      imgTintColorValue: json['imgTintColorValue'] as int?,
      extraImages: rawLayers is List
          ? [
              for (final item in rawLayers)
                if (item is Map<String, dynamic>)
                  StudioImageLayer.fromJson(item)
                else if (item is Map)
                  StudioImageLayer.fromJson(Map<String, dynamic>.from(item)),
            ]
          : const [],
      tapModule: json['tapModule'] as String?,
      fontFamily: json['fontFamily'] as String?,
      cornerSmoothing: ((json['cornerSmoothing'] as num?)?.toDouble() ?? 0.0)
          .clamp(0.0, 1.0),
      shapeMaskIndex: ((json['shapeMaskIndex'] as num?)?.toInt() ?? 0).clamp(
        0,
        5,
      ),
      springDragEnabled: json['springDragEnabled'] == true,
      springStiffness: ((json['springStiffness'] as num?)?.toDouble() ?? 320.0)
          .clamp(100.0, 700.0),
      springDamping: ((json['springDamping'] as num?)?.toDouble() ?? 20.0)
          .clamp(6.0, 45.0),
      scrollParallax: ((json['scrollParallax'] as num?)?.toDouble() ?? 0.0)
          .clamp(-1.0, 1.0),
      pressBgColorValue: json['pressBgColorValue'] as int?,
      animOnce: json['animOnce'] == true,
      variantToggleEnabled: json['variantToggleEnabled'] == true,
      matcapPreset: ((json['matcapPreset'] as num?)?.toInt() ?? 0).clamp(0, 4),
      fresnelRim: ((json['fresnelRim'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        1.0,
      ),
      followCursor3D: json['followCursor3D'] == true,
      scrollStoryEnabled: json['scrollStoryEnabled'] == true,
      scrollStartPx: ((json['scrollStartPx'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        800.0,
      ),
      scrollEndPx: ((json['scrollEndPx'] as num?)?.toDouble() ?? 240.0).clamp(
        20.0,
        1200.0,
      ),
      scrollPauseStart: ((json['scrollPauseStart'] as num?)?.toDouble() ?? 0.0)
          .clamp(0.0, 0.95),
      scrollPauseEnd: ((json['scrollPauseEnd'] as num?)?.toDouble() ?? 0.0)
          .clamp(0.0, 0.98),
      scrollEndDx: ((json['scrollEndDx'] as num?)?.toDouble() ?? 0.0).clamp(
        -320.0,
        320.0,
      ),
      scrollEndDy: ((json['scrollEndDy'] as num?)?.toDouble() ?? 0.0).clamp(
        -420.0,
        420.0,
      ),
      scrollEndScale: ((json['scrollEndScale'] as num?)?.toDouble() ?? 1.0)
          .clamp(0.2, 2.5),
      scrollEndRotateY: ((json['scrollEndRotateY'] as num?)?.toDouble() ?? 0.0)
          .clamp(-180.0, 180.0),
      scrollEndRotateZ: ((json['scrollEndRotateZ'] as num?)?.toDouble() ?? 0.0)
          .clamp(-180.0, 180.0),
      scrollEndOpacity: ((json['scrollEndOpacity'] as num?)?.toDouble() ?? 1.0)
          .clamp(0.0, 1.0),
      lightAzimuthDeg: ((json['lightAzimuthDeg'] as num?)?.toDouble() ?? 315.0)
          .clamp(0.0, 360.0),
      extrudeDepth: ((json['extrudeDepth'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        24.0,
      ),
      fxPreset: ((json['fxPreset'] as num?)?.toInt() ?? 0).clamp(0, 6),
      imgBrightness: ((json['imgBrightness'] as num?)?.toDouble() ?? 0.0).clamp(
        -1.0,
        1.0,
      ),
      imgContrast: ((json['imgContrast'] as num?)?.toDouble() ?? 0.0).clamp(
        -1.0,
        1.0,
      ),
      imgSaturation: ((json['imgSaturation'] as num?)?.toDouble() ?? 0.0).clamp(
        -1.0,
        1.0,
      ),
      imgTemperature: ((json['imgTemperature'] as num?)?.toDouble() ?? 0.0)
          .clamp(-1.0, 1.0),
      imgVignette: ((json['imgVignette'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        1.0,
      ),
      imgInvert: json['imgInvert'] == true,
      imgFilterPreset: json['imgFilterPreset'] as String?,
      videoOverlayPreset: json['videoOverlayPreset'] as String?,
      videoOpacity: ((json['videoOpacity'] as num?)?.toDouble() ?? 0.55).clamp(
        0.05,
        1.0,
      ),
      videoClipInside: (json['videoClipInside'] as bool?) ?? true,
      secondaryShadowColorValue: json['secondaryShadowColorValue'] as int?,
      cornerFlares: json['cornerFlares'] == true,
      mosaicTiles: json['mosaicTiles'] == true,
      mosaicTileW: (json['mosaicTileW'] as num?)?.toDouble().clamp(12.0, 120.0),
      mosaicTileH: (json['mosaicTileH'] as num?)?.toDouble().clamp(12.0, 120.0),
      mosaicGap: ((json['mosaicGap'] as num?)?.toDouble() ?? 5.0).clamp(
        0.0,
        24.0,
      ),
      mosaicCornerRadius:
          ((json['mosaicCornerRadius'] as num?)?.toDouble() ?? 8.0).clamp(
            0.0,
            28.0,
          ),
      mosaicGlow: ((json['mosaicGlow'] as num?)?.toDouble() ?? 0.78).clamp(
        0.0,
        1.0,
      ),
      mosaicPaletteIndex: ((json['mosaicPaletteIndex'] as num?)?.toInt() ?? 0)
          .clamp(0, 6),
      leafGlassFrame: json['leafGlassFrame'] == true,
      surfacePatternType: ((json['surfacePatternType'] as num?)?.toInt() ?? 0)
          .clamp(0, 14),
      patternScale: ((json['patternScale'] as num?)?.toDouble() ?? 1.0).clamp(
        0.2,
        4.0,
      ),
      patternIntensity: ((json['patternIntensity'] as num?)?.toDouble() ?? 0.75)
          .clamp(0.0, 1.0),
      patternAccentColorValue: json['patternAccentColorValue'] as int?,
      innerShadowBlur: ((json['innerShadowBlur'] as num?)?.toDouble() ?? 0.0)
          .clamp(0.0, 48.0),
      innerShadowColorValue: json['innerShadowColorValue'] as int?,
      innerShadowOffsetY:
          ((json['innerShadowOffsetY'] as num?)?.toDouble() ?? 4.0).clamp(
            -32.0,
            32.0,
          ),
      outerGlowBlur: ((json['outerGlowBlur'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        64.0,
      ),
      outerGlowColorValue: json['outerGlowColorValue'] as int?,
      bevelIntensity: ((json['bevelIntensity'] as num?)?.toDouble() ?? 0.0)
          .clamp(0.0, 1.0),
      glassDiagonalSheen:
          ((json['glassDiagonalSheen'] as num?)?.toDouble() ?? 0.0).clamp(
            0.0,
            1.0,
          ),
      rainbowEdgeGlow: ((json['rainbowEdgeGlow'] as num?)?.toDouble() ?? 0.0)
          .clamp(0.0, 1.0),
      dividerShapeIndex: ((json['dividerShapeIndex'] as num?)?.toInt() ?? 0)
          .clamp(0, 18),
      dividerEdge: ((json['dividerEdge'] as num?)?.toInt() ?? 0).clamp(0, 1),
      dividerHeight: ((json['dividerHeight'] as num?)?.toDouble() ?? 18.0)
          .clamp(4.0, 96.0),
      dividerColorValue: json['dividerColorValue'] as int?,
    );
  }
}

/// Curated Canva Edit -> Filters & Duotone presets extracted from Canva DOM.
const kCanvaFilterCatalog = <({String? id, String label, String cat})>[
  (id: null, label: 'Original', cat: 'All'),
  (id: 'Fresco', label: 'Fresco', cat: 'Natural'),
  (id: 'Belvedere', label: 'Belvedere', cat: 'Natural'),
  (id: 'Bali', label: 'Bali', cat: 'Warm'),
  (id: 'Latte', label: 'Latte', cat: 'Warm'),
  (id: 'Scandi', label: 'Scandi', cat: 'Cool'),
  (id: 'Arctic', label: 'Arctic', cat: 'Cool'),
  (id: 'Chroma', label: 'Chroma', cat: 'Vivid'),
  (id: 'Retro', label: 'Retro', cat: 'Vintage'),
  (id: 'Noir', label: 'Noir', cat: 'Mono'),
  (id: 'Film', label: 'Film', cat: 'Mono'),
  (id: 'Outrun', label: 'Outrun', cat: 'Colour Pop'),
  (id: 'Cherry', label: 'Cherry', cat: 'Duotone'),
  (id: 'Violet', label: 'Violet', cat: 'Duotone'),
  (id: 'Sea Blue', label: 'Sea Blue', cat: 'Duotone'),
  (id: 'Amber', label: 'Amber', cat: 'Duotone'),
  (id: 'Lavender', label: 'Lavender', cat: 'Duotone'),
  (id: 'Mint Choc', label: 'Mint Choc', cat: 'Duotone'),
  (id: 'Sepia', label: 'Sepia', cat: 'Duotone'),
];

/// Animated Video/Motion overlays stackable onto any image, card, or canvas layer.
const kStudioVideoOverlayPresets = <({String? id, String label})>[
  (id: null, label: 'Off'),
  (id: 'neon_pulse', label: 'Neon Pulse'),
  (id: 'liquid_glass', label: 'Liquid Shimmer'),
  (id: 'gym_sparks', label: 'Energy Sparks'),
  (id: 'holo_matrix', label: 'Holo Prism'),
  (id: 'ember_flow', label: 'Ember Wave'),
  (id: 'aurora_drift', label: 'Aurora Veil'),
];

/// Free-form canvas & poster vector primitives the studio can compose layer by layer:
/// rectangles, pills, diagonal ribbons, wavy dividers, flower blobs, starbursts,
/// radial action rays, glowing blur orbs, Bezier pen paths and 3D extruded text.
enum StudioShapeKind {
  pen,
  rect,
  triangle,
  line,
  text,
  ellipse,
  star,
  arrow,
  polygon,
  ribbon,
  wave,
  flowerBlob,
  starburst,
  rayBurst,
  pill,
  glowOrb,
  archWindow,
  sCurveSplit,
  neumorphCard,
  capsulePortal,
  neonBacklitCard,
  goldRingBadge,
  leafBanner,
  waterSplash,
  mosaicTile,
  dividerBand,
}

/// Dynamic stop for the multi-stop gradient editor (2–6 stops on any shape).
class StudioGradientStop {
  const StudioGradientStop({required this.color, required this.pos});

  final int color;
  final double pos;

  StudioGradientStop copyWith({int? color, double? pos}) =>
      StudioGradientStop(color: color ?? this.color, pos: pos ?? this.pos);

  Map<String, dynamic> toJson() => {
    'c': color,
    'p': double.parse(pos.clamp(0.0, 1.0).toStringAsFixed(3)),
  };

  factory StudioGradientStop.fromJson(Map<String, dynamic> json) =>
      StudioGradientStop(
        color: json['c'] as int? ?? 0xFFFFFFFF,
        pos: ((json['p'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0),
      );
}

/// One layer in a multi-shadow stack (outer drop/ambient glow OR inner/inset bevel).
class StudioShadowLayer {
  const StudioShadowLayer({
    this.dx = 0.0,
    this.dy = 6.0,
    this.blur = 14.0,
    this.spread = 0.0,
    this.color = 0x80000000,
    this.inset = false,
  });

  final double dx;
  final double dy;
  final double blur;
  final double spread;
  final int color;
  final bool inset;

  StudioShadowLayer copyWith({
    double? dx,
    double? dy,
    double? blur,
    double? spread,
    int? color,
    bool? inset,
  }) => StudioShadowLayer(
    dx: dx ?? this.dx,
    dy: dy ?? this.dy,
    blur: blur ?? this.blur,
    spread: spread ?? this.spread,
    color: color ?? this.color,
    inset: inset ?? this.inset,
  );

  Map<String, dynamic> toJson() => {
    'dx': double.parse(dx.toStringAsFixed(1)),
    'dy': double.parse(dy.toStringAsFixed(1)),
    'b': double.parse(blur.toStringAsFixed(1)),
    if (spread != 0.0) 's': double.parse(spread.toStringAsFixed(1)),
    'c': color,
    if (inset) 'i': true,
  };

  factory StudioShadowLayer.fromJson(Map<String, dynamic> json) =>
      StudioShadowLayer(
        dx: ((json['dx'] as num?)?.toDouble() ?? 0.0).clamp(-48.0, 48.0),
        dy: ((json['dy'] as num?)?.toDouble() ?? 6.0).clamp(-48.0, 48.0),
        blur: ((json['b'] as num?)?.toDouble() ?? 14.0).clamp(0.0, 64.0),
        spread: ((json['s'] as num?)?.toDouble() ?? 0.0).clamp(-16.0, 24.0),
        color: json['c'] as int? ?? 0x80000000,
        inset: json['i'] as bool? ?? false,
      );
}

/// Tree-shake-safe curated vector icon catalog for badges, rings & UI buttons.
const List<({String id, String label, IconData icon})> kStudioCuratedIcons = [
  (id: 'star', label: 'Star', icon: Icons.star_outline_rounded),
  (id: 'crown', label: 'Crown', icon: Icons.workspace_premium_outlined),
  (id: 'bolt', label: 'Bolt', icon: Icons.bolt_rounded),
  (id: 'heart', label: 'Heart', icon: Icons.favorite_border_rounded),
  (id: 'shield', label: 'Shield', icon: Icons.shield_outlined),
  (id: 'fire', label: 'Fire', icon: Icons.local_fire_department_outlined),
  (id: 'diamond', label: 'Gem', icon: Icons.diamond_outlined),
  (id: 'check', label: 'Check', icon: Icons.verified_outlined),
  (id: 'sparkles', label: 'Spark', icon: Icons.auto_awesome_outlined),
  (id: 'trophy', label: 'Award', icon: Icons.emoji_events_outlined),
  (id: 'eye', label: 'Eye', icon: Icons.visibility_outlined),
  (id: 'lock', label: 'Lock', icon: Icons.lock_outline_rounded),
  (id: 'camera', label: 'Cam', icon: Icons.photo_camera_outlined),
  (id: 'music', label: 'Music', icon: Icons.music_note_outlined),
  (id: 'palette', label: 'Art', icon: Icons.palette_outlined),
  (id: 'layers', label: 'Layer', icon: Icons.layers_outlined),
  (id: 'leaf', label: 'Leaf', icon: Icons.eco_outlined),
  (id: 'droplet', label: 'Drop', icon: Icons.water_drop_outlined),
  (id: 'sun', label: 'Sun', icon: Icons.wb_sunny_outlined),
  (id: 'moon', label: 'Moon', icon: Icons.nightlight_outlined),
  (id: 'globe', label: 'Globe', icon: Icons.public_rounded),
  (id: 'compass', label: 'Nav', icon: Icons.explore_outlined),
  (id: 'gift', label: 'Gift', icon: Icons.card_giftcard_outlined),
  (id: 'rocket', label: 'Boost', icon: Icons.rocket_launch_outlined),
];

IconData? studioCuratedIconById(String? id) {
  if (id == null || id.isEmpty) return null;
  for (final item in kStudioCuratedIcons) {
    if (item.id == id) return item.icon;
  }
  return null;
}

/// A persisted user-added vector shape, backdrop band, or 3D text block.
/// Position is resting top-left in overlay logical dp; rotation, multi-stop
/// angled gradients, multi-shadow outer/inset stack, gradient neon border glow,
/// universal image clip masking, 3D specular gloss, floor reflections,
/// metallic gradient typography, built-in icons, and Z-layering (-1..+1)
/// replicate Figma / Framer / Spline vector workflows natively on Android.
class StudioShape {
  const StudioShape({
    required this.id,
    required this.kind,
    this.x = 16,
    this.y = 120,
    this.width = 120,
    this.height = 64,
    this.fillValue = 0xFF10B981,
    this.fillMidValue,
    this.fillGradientValue,
    this.gradientStops = const [],
    this.gradientType = 0,
    this.gradientAngleDeg = 45.0,
    this.sides = 6,
    this.pointsCount = 12,
    this.waveAmplitude = 0.22,
    this.skewDeg = 14.0,
    this.cornerRadius = 10.0,
    this.rotationDeg = 0.0,
    this.opacity = 1.0,
    this.blurSigma = 0.0,
    this.blendModeIndex = 0,
    this.zLayer = 0,
    this.strokeValue = 0xFF0F172A,
    this.strokeGradientValue,
    this.strokeGlowBlur = 0.0,
    this.strokeWidth = 0,
    this.text = '',
    this.fontSize = 14,
    this.fontFamily,
    this.fontWeightLevel = 2,
    this.letterSpacing = 0.0,
    this.textLineHeight = 1.12,
    this.textAllCaps = false,
    this.textItalic = false,
    this.textColorValue,
    this.textGradientStart,
    this.textGradientMid,
    this.textGradientEnd,
    this.textShadowBlur = 0.0,
    this.textShadowColorValue = 0x88000000,
    this.textStrokeWidth = 0.0,
    this.textStrokeColorValue = 0xFFFFFFFF,
    this.extrudeDepth = 0.0,
    this.extrudeColorValue = 0xFF0F4C5C,
    this.iconId,
    this.iconSize = 24.0,
    this.iconColorValue,
    this.maskImageSource,
    this.maskImageScale = 1.0,
    this.maskImageDx = 0.0,
    this.maskImageDy = 0.0,
    this.maskImageOpacity = 1.0,
    this.glossIntensity = 0.0,
    this.reflectionOpacity = 0.0,
    this.reflectionHeight = 0.35,
    this.points = const [],
    this.penClosed = true,
    this.penSmooth = true,
    this.shadowDx = 0.0,
    this.shadowDy = 4.0,
    this.shadowBlur = 0.0,
    this.shadowColorValue = 0x66000000,
    this.shadows = const [],
    this.glass = false,
    this.locked = false,
    this.hidden = false,
    this.animType = DebugAnimType.none,
    this.animSpeed = 1.0,
    this.boolOpIndex = 0,
    this.boolSecondaryKind,
    this.boolOffsetX = 18.0,
    this.boolOffsetY = 12.0,
    this.svgMarkup,
    this.lottieJson,
    this.motionGraphicPreset,
    this.motionVideoPreset,
    this.videoPath,
  });

  final String id;
  final StudioShapeKind kind;
  final double x;
  final double y;
  final double width;
  final double height;
  final int fillValue;
  final int? fillMidValue;

  /// Optional end gradient stop: when set, fills render as a
  /// 2-stop or 3-stop Linear / Radial / Sweep gradient.
  final int? fillGradientValue;

  /// Dynamic multi-stop gradient list (2–6 stops). Takes precedence over
  /// [fillValue]/[fillMidValue]/[fillGradientValue] when length >= 2.
  final List<StudioGradientStop> gradientStops;

  /// 0 = Linear, 1 = Radial, 2 = Sweep.
  final int gradientType;
  final double gradientAngleDeg;

  /// Regular-polygon side count (polygon kind only), clamped 3..12.
  final int sides;

  /// Petal/spike/bump count for starburst, flowerBlob, rayBurst, wave (4..28).
  final int pointsCount;
  final double waveAmplitude;
  final double skewDeg;
  final double cornerRadius;
  final double rotationDeg;
  final double opacity;
  final double blurSigma;
  final int blendModeIndex;

  /// `-1` = Behind dashboard cards, `0` = Mid canvas, `1` = Front overlay.
  final int zLayer;

  final int strokeValue;
  final int? strokeGradientValue;
  final double strokeGlowBlur;
  final double strokeWidth;
  final String text;
  final double fontSize;
  final String? fontFamily;
  final int fontWeightLevel;
  final double letterSpacing;
  final double textLineHeight;
  final bool textAllCaps;
  final bool textItalic;
  final int? textColorValue;
  final int? textGradientStart;
  final int? textGradientMid;
  final int? textGradientEnd;
  final double textShadowBlur;
  final int textShadowColorValue;
  final double textStrokeWidth;
  final int textStrokeColorValue;
  final double extrudeDepth;
  final int extrudeColorValue;

  /// Tree-shake-safe curated vector icon rendered centered inside the shape.
  final String? iconId;
  final double iconSize;
  final int? iconColorValue;

  /// Universal image clip mask applied inside ANY [StudioShapeKind].
  final String? maskImageSource;
  final double maskImageScale;
  final double maskImageDx;
  final double maskImageDy;
  final double maskImageOpacity;

  /// Curved 3D specular rim/gloss highlight (0..1).
  final double glossIntensity;

  /// Mirror floor reflection underneath the shape (opacity 0..0.8, height ratio 0.1..0.8).
  final double reflectionOpacity;
  final double reflectionHeight;

  /// Free-form pen anchors, normalised to the shape box (0..1 x/y).
  /// Only meaningful for [StudioShapeKind.pen].
  final List<Offset> points;

  /// Pen path close-back-to-first-anchor flag (pen kind only).
  final bool penClosed;

  /// Smooth Catmull-Rom cubic Bezier curve interpolation vs straight segments.
  final bool penSmooth;

  /// Directional drop shadow offset, blur radius & color.
  final double shadowDx;
  final double shadowDy;
  final double shadowBlur;
  final int shadowColorValue;

  /// Dynamic multi-shadow stack (up to 4 outer or inset/inner shadows).
  final List<StudioShadowLayer> shadows;

  /// Frosted-glass fill: translucent gradient over a backdrop blur.
  final bool glass;
  final bool locked;
  final bool hidden;
  final DebugAnimType animType;
  final double animSpeed;

  /// Figma Boolean Path Operation (`0=None, 1=Union, 2=Subtract, 3=Intersect, 4=Exclude`)
  /// combining [kind] with [boolSecondaryKind] offset by ([boolOffsetX], [boolOffsetY]).
  final int boolOpIndex;
  final StudioShapeKind? boolSecondaryKind;
  final double boolOffsetX;
  final double boolOffsetY;
  final String? svgMarkup;
  final String? lottieJson;
  final String? motionGraphicPreset;
  final String? motionVideoPreset;
  final String? videoPath;

  StudioShape copyWith({
    String? id,
    StudioShapeKind? kind,
    double? x,
    double? y,
    double? width,
    double? height,
    int? fillValue,
    int? fillMidValue,
    bool clearMidGradient = false,
    int? fillGradientValue,
    bool clearGradient = false,
    List<StudioGradientStop>? gradientStops,
    int? gradientType,
    double? gradientAngleDeg,
    int? sides,
    int? pointsCount,
    double? waveAmplitude,
    double? skewDeg,
    double? cornerRadius,
    double? rotationDeg,
    double? opacity,
    double? blurSigma,
    int? blendModeIndex,
    int? zLayer,
    int? strokeValue,
    int? strokeGradientValue,
    bool clearStrokeGradient = false,
    double? strokeGlowBlur,
    double? strokeWidth,
    String? text,
    double? fontSize,
    String? fontFamily,
    bool clearFontFamily = false,
    int? fontWeightLevel,
    double? letterSpacing,
    double? textLineHeight,
    bool? textAllCaps,
    bool? textItalic,
    int? textColorValue,
    int? textGradientStart,
    int? textGradientMid,
    int? textGradientEnd,
    bool clearTextGradient = false,
    double? textShadowBlur,
    int? textShadowColorValue,
    double? textStrokeWidth,
    int? textStrokeColorValue,
    double? extrudeDepth,
    int? extrudeColorValue,
    String? iconId,
    bool clearIcon = false,
    double? iconSize,
    int? iconColorValue,
    String? maskImageSource,
    bool clearMaskImage = false,
    double? maskImageScale,
    double? maskImageDx,
    double? maskImageDy,
    double? maskImageOpacity,
    double? glossIntensity,
    double? reflectionOpacity,
    double? reflectionHeight,
    List<Offset>? points,
    bool? penClosed,
    bool? penSmooth,
    double? shadowDx,
    double? shadowDy,
    double? shadowBlur,
    int? shadowColorValue,
    List<StudioShadowLayer>? shadows,
    bool? glass,
    bool? locked,
    bool? hidden,
    DebugAnimType? animType,
    double? animSpeed,
    int? boolOpIndex,
    StudioShapeKind? boolSecondaryKind,
    double? boolOffsetX,
    double? boolOffsetY,
    String? svgMarkup,
    String? lottieJson,
    String? motionGraphicPreset,
    String? motionVideoPreset,
    String? videoPath,
  }) => StudioShape(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    x: x ?? this.x,
    y: y ?? this.y,
    width: width ?? this.width,
    height: height ?? this.height,
    fillValue: fillValue ?? this.fillValue,
    fillMidValue: clearMidGradient ? null : (fillMidValue ?? this.fillMidValue),
    fillGradientValue: clearGradient
        ? null
        : (fillGradientValue ?? this.fillGradientValue),
    gradientStops: gradientStops ?? this.gradientStops,
    gradientType: gradientType ?? this.gradientType,
    gradientAngleDeg: gradientAngleDeg ?? this.gradientAngleDeg,
    sides: sides ?? this.sides,
    pointsCount: pointsCount ?? this.pointsCount,
    waveAmplitude: waveAmplitude ?? this.waveAmplitude,
    skewDeg: skewDeg ?? this.skewDeg,
    cornerRadius: cornerRadius ?? this.cornerRadius,
    rotationDeg: rotationDeg ?? this.rotationDeg,
    opacity: opacity ?? this.opacity,
    blurSigma: blurSigma ?? this.blurSigma,
    blendModeIndex: blendModeIndex ?? this.blendModeIndex,
    zLayer: zLayer ?? this.zLayer,
    strokeValue: strokeValue ?? this.strokeValue,
    strokeGradientValue: clearStrokeGradient
        ? null
        : (strokeGradientValue ?? this.strokeGradientValue),
    strokeGlowBlur: strokeGlowBlur ?? this.strokeGlowBlur,
    strokeWidth: strokeWidth ?? this.strokeWidth,
    text: text ?? this.text,
    fontSize: fontSize ?? this.fontSize,
    fontFamily: clearFontFamily ? null : (fontFamily ?? this.fontFamily),
    fontWeightLevel: fontWeightLevel ?? this.fontWeightLevel,
    letterSpacing: letterSpacing ?? this.letterSpacing,
    textLineHeight: textLineHeight ?? this.textLineHeight,
    textAllCaps: textAllCaps ?? this.textAllCaps,
    textItalic: textItalic ?? this.textItalic,
    textColorValue: textColorValue ?? this.textColorValue,
    textGradientStart: clearTextGradient
        ? null
        : (textGradientStart ?? this.textGradientStart),
    textGradientMid: clearTextGradient
        ? null
        : (textGradientMid ?? this.textGradientMid),
    textGradientEnd: clearTextGradient
        ? null
        : (textGradientEnd ?? this.textGradientEnd),
    textShadowBlur: textShadowBlur ?? this.textShadowBlur,
    textShadowColorValue: textShadowColorValue ?? this.textShadowColorValue,
    textStrokeWidth: textStrokeWidth ?? this.textStrokeWidth,
    textStrokeColorValue: textStrokeColorValue ?? this.textStrokeColorValue,
    extrudeDepth: extrudeDepth ?? this.extrudeDepth,
    extrudeColorValue: extrudeColorValue ?? this.extrudeColorValue,
    iconId: clearIcon ? null : (iconId ?? this.iconId),
    iconSize: iconSize ?? this.iconSize,
    iconColorValue: iconColorValue ?? this.iconColorValue,
    maskImageSource: clearMaskImage
        ? null
        : (maskImageSource ?? this.maskImageSource),
    maskImageScale: maskImageScale ?? this.maskImageScale,
    maskImageDx: maskImageDx ?? this.maskImageDx,
    maskImageDy: maskImageDy ?? this.maskImageDy,
    maskImageOpacity: maskImageOpacity ?? this.maskImageOpacity,
    glossIntensity: glossIntensity ?? this.glossIntensity,
    reflectionOpacity: reflectionOpacity ?? this.reflectionOpacity,
    reflectionHeight: reflectionHeight ?? this.reflectionHeight,
    points: points ?? this.points,
    penClosed: penClosed ?? this.penClosed,
    penSmooth: penSmooth ?? this.penSmooth,
    shadowDx: shadowDx ?? this.shadowDx,
    shadowDy: shadowDy ?? this.shadowDy,
    shadowBlur: shadowBlur ?? this.shadowBlur,
    shadowColorValue: shadowColorValue ?? this.shadowColorValue,
    shadows: shadows ?? this.shadows,
    glass: glass ?? this.glass,
    locked: locked ?? this.locked,
    hidden: hidden ?? this.hidden,
    animType: animType ?? this.animType,
    animSpeed: animSpeed ?? this.animSpeed,
    boolOpIndex: boolOpIndex ?? this.boolOpIndex,
    boolSecondaryKind: boolSecondaryKind ?? this.boolSecondaryKind,
    boolOffsetX: boolOffsetX ?? this.boolOffsetX,
    boolOffsetY: boolOffsetY ?? this.boolOffsetY,
    svgMarkup: svgMarkup ?? this.svgMarkup,
    lottieJson: lottieJson ?? this.lottieJson,
    motionGraphicPreset: motionGraphicPreset ?? this.motionGraphicPreset,
    motionVideoPreset: motionVideoPreset ?? this.motionVideoPreset,
    videoPath: videoPath ?? this.videoPath,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'x': double.parse(x.toStringAsFixed(1)),
    'y': double.parse(y.toStringAsFixed(1)),
    'w': double.parse(width.toStringAsFixed(1)),
    'h': double.parse(height.toStringAsFixed(1)),
    'fill': fillValue,
    if (fillMidValue != null) 'fillMid': fillMidValue,
    if (fillGradientValue != null) 'fillGradient': fillGradientValue,
    if (gradientStops.isNotEmpty)
      'gradStops': [for (final st in gradientStops) st.toJson()],
    if (gradientType != 0) 'gradientType': gradientType,
    if (gradientAngleDeg != 45.0)
      'gradientAngleDeg': double.parse(gradientAngleDeg.toStringAsFixed(1)),
    'sides': sides,
    if (pointsCount != 12) 'pointsCount': pointsCount,
    if (waveAmplitude != 0.22)
      'waveAmplitude': double.parse(waveAmplitude.toStringAsFixed(2)),
    if (skewDeg != 14.0) 'skewDeg': double.parse(skewDeg.toStringAsFixed(1)),
    if (cornerRadius != 10.0)
      'cornerRadius': double.parse(cornerRadius.toStringAsFixed(1)),
    if (rotationDeg != 0.0)
      'rotationDeg': double.parse(rotationDeg.toStringAsFixed(1)),
    if (opacity != 1.0) 'opacity': double.parse(opacity.toStringAsFixed(2)),
    if (blurSigma > 0) 'blurSigma': double.parse(blurSigma.toStringAsFixed(1)),
    if (blendModeIndex != 0) 'blendModeIndex': blendModeIndex,
    if (zLayer != 0) 'zLayer': zLayer,
    'stroke': strokeValue,
    if (strokeGradientValue != null) 'strokeGrad': strokeGradientValue,
    if (strokeGlowBlur > 0)
      'strokeGlow': double.parse(strokeGlowBlur.toStringAsFixed(1)),
    'strokeW': double.parse(strokeWidth.toStringAsFixed(1)),
    'text': text,
    'fontSize': double.parse(fontSize.toStringAsFixed(1)),
    if (fontFamily != null) 'fontFamily': fontFamily,
    if (fontWeightLevel != 2) 'fontWeightLevel': fontWeightLevel,
    if (letterSpacing != 0.0)
      'letterSpacing': double.parse(letterSpacing.toStringAsFixed(2)),
    if (textLineHeight != 1.12)
      'textLH': double.parse(textLineHeight.toStringAsFixed(2)),
    if (textAllCaps) 'textCaps': true,
    if (textItalic) 'textItalic': true,
    if (textColorValue != null) 'textColor': textColorValue,
    if (textGradientStart != null) 'txtGradS': textGradientStart,
    if (textGradientMid != null) 'txtGradM': textGradientMid,
    if (textGradientEnd != null) 'txtGradE': textGradientEnd,
    if (textShadowBlur > 0)
      'txtShdB': double.parse(textShadowBlur.toStringAsFixed(1)),
    if (textShadowBlur > 0) 'txtShdC': textShadowColorValue,
    if (textStrokeWidth > 0)
      'textStrokeWidth': double.parse(textStrokeWidth.toStringAsFixed(1)),
    if (textStrokeWidth > 0) 'textStrokeColor': textStrokeColorValue,
    if (extrudeDepth > 0)
      'extrudeDepth': double.parse(extrudeDepth.toStringAsFixed(1)),
    if (extrudeDepth > 0) 'extrudeColor': extrudeColorValue,
    if (iconId != null) 'iconId': iconId,
    if (iconId != null && iconSize != 24.0)
      'iconSize': double.parse(iconSize.toStringAsFixed(1)),
    if (iconId != null && iconColorValue != null) 'iconColor': iconColorValue,
    if (maskImageSource != null) 'maskImg': maskImageSource,
    if (maskImageSource != null && maskImageScale != 1.0)
      'maskS': double.parse(maskImageScale.toStringAsFixed(2)),
    if (maskImageSource != null && maskImageDx != 0.0)
      'maskDx': double.parse(maskImageDx.toStringAsFixed(1)),
    if (maskImageSource != null && maskImageDy != 0.0)
      'maskDy': double.parse(maskImageDy.toStringAsFixed(1)),
    if (maskImageSource != null && maskImageOpacity != 1.0)
      'maskOp': double.parse(maskImageOpacity.toStringAsFixed(2)),
    if (glossIntensity > 0)
      'gloss': double.parse(glossIntensity.toStringAsFixed(2)),
    if (reflectionOpacity > 0)
      'reflOp': double.parse(reflectionOpacity.toStringAsFixed(2)),
    if (reflectionOpacity > 0 && reflectionHeight != 0.35)
      'reflH': double.parse(reflectionHeight.toStringAsFixed(2)),
    if (points.isNotEmpty)
      'penPoints': [
        for (final pt in points)
          [
            double.parse(((pt.dx).clamp(0.0, 1.0)).toStringAsFixed(3)),
            double.parse(((pt.dy).clamp(0.0, 1.0)).toStringAsFixed(3)),
          ],
      ],
    if (kind == StudioShapeKind.pen) 'penClosed': penClosed,
    if (kind == StudioShapeKind.pen && !penSmooth) 'penSmooth': false,
    if (shadowDx != 0.0) 'shadowDx': double.parse(shadowDx.toStringAsFixed(1)),
    if (shadowDy != 4.0) 'shadowDy': double.parse(shadowDy.toStringAsFixed(1)),
    if (shadowBlur > 0)
      'shadowBlur': double.parse(shadowBlur.toStringAsFixed(1)),
    if (shadowBlur > 0) 'shadowColor': shadowColorValue,
    if (shadows.isNotEmpty) 'shadows': [for (final sh in shadows) sh.toJson()],
    if (glass) 'glass': true,
    if (locked) 'locked': true,
    if (hidden) 'hidden': true,
    if (animType != DebugAnimType.none) 'animType': animType.name,
    if (animSpeed != 1.0)
      'animSpeed': double.parse(animSpeed.toStringAsFixed(2)),
    if (boolOpIndex != 0) 'boolOpIndex': boolOpIndex,
    if (boolSecondaryKind != null) 'boolSecondary': boolSecondaryKind!.name,
    if (boolOpIndex != 0)
      'boolDx': double.parse(boolOffsetX.toStringAsFixed(1)),
    if (boolOpIndex != 0)
      'boolDy': double.parse(boolOffsetY.toStringAsFixed(1)),
    if (svgMarkup != null && svgMarkup!.isNotEmpty) 'svgMarkup': svgMarkup,
    if (lottieJson != null && lottieJson!.isNotEmpty) 'lottieJson': lottieJson,
    if (motionGraphicPreset != null && motionGraphicPreset!.isNotEmpty)
      'motionGraphicPreset': motionGraphicPreset,
    if (motionVideoPreset != null && motionVideoPreset!.isNotEmpty)
      'motionVideoPreset': motionVideoPreset,
    if (videoPath != null && videoPath!.isNotEmpty) 'videoPath': videoPath,
  };

  factory StudioShape.fromJson(Map<String, dynamic> json) {
    final kindName = json['kind'] as String?;
    final secName = json['boolSecondary'] as String?;
    final animName = json['animType'] as String?;
    final rawStops = json['gradStops'];
    final stops = rawStops is List
        ? [
            for (final item in rawStops)
              if (item is Map<String, dynamic>)
                StudioGradientStop.fromJson(item),
          ]
        : const <StudioGradientStop>[];
    final rawShadows = json['shadows'];
    final shadows = rawShadows is List
        ? [
            for (final item in rawShadows)
              if (item is Map<String, dynamic>)
                StudioShadowLayer.fromJson(item),
          ]
        : const <StudioShadowLayer>[];
    return StudioShape(
      id: json['id'] as String? ?? 'Shape:Unknown',
      kind: StudioShapeKind.values.firstWhere(
        (e) => e.name == kindName,
        orElse: () => StudioShapeKind.rect,
      ),
      x: (json['x'] as num?)?.toDouble() ?? 16,
      y: (json['y'] as num?)?.toDouble() ?? 120,
      width: ((json['w'] as num?)?.toDouble() ?? 120).clamp(8, 960),
      height: ((json['h'] as num?)?.toDouble() ?? 64).clamp(8, 960),
      fillValue: json['fill'] as int? ?? 0xFF10B981,
      fillMidValue: json['fillMid'] as int?,
      fillGradientValue: json['fillGradient'] as int?,
      gradientStops: stops,
      gradientType: ((json['gradientType'] as num?)?.toInt() ?? 0).clamp(0, 2),
      gradientAngleDeg: ((json['gradientAngleDeg'] as num?)?.toDouble() ?? 45.0)
          .clamp(-360.0, 360.0),
      sides: (((json['sides'] as num?)?.toInt() ?? 6).clamp(3, 12)),
      pointsCount: ((json['pointsCount'] as num?)?.toInt() ?? 12).clamp(4, 28),
      waveAmplitude: ((json['waveAmplitude'] as num?)?.toDouble() ?? 0.22)
          .clamp(0.04, 0.5),
      skewDeg: ((json['skewDeg'] as num?)?.toDouble() ?? 14.0).clamp(
        -45.0,
        45.0,
      ),
      cornerRadius: ((json['cornerRadius'] as num?)?.toDouble() ?? 10.0).clamp(
        0.0,
        120.0,
      ),
      rotationDeg: ((json['rotationDeg'] as num?)?.toDouble() ?? 0.0).clamp(
        -180.0,
        180.0,
      ),
      opacity: ((json['opacity'] as num?)?.toDouble() ?? 1.0).clamp(0.05, 1.0),
      blurSigma: ((json['blurSigma'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        48.0,
      ),
      blendModeIndex: ((json['blendModeIndex'] as num?)?.toInt() ?? 0).clamp(
        0,
        5,
      ),
      zLayer: ((json['zLayer'] as num?)?.toInt() ?? 0).clamp(-1, 1),
      strokeValue: json['stroke'] as int? ?? 0xFF0F172A,
      strokeGradientValue: json['strokeGrad'] as int?,
      strokeGlowBlur: ((json['strokeGlow'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        36.0,
      ),
      strokeWidth: ((json['strokeW'] as num?)?.toDouble() ?? 0).clamp(0, 24),
      text: json['text'] as String? ?? '',
      fontSize: ((json['fontSize'] as num?)?.toDouble() ?? 14).clamp(6, 120),
      fontFamily: json['fontFamily'] as String?,
      fontWeightLevel: ((json['fontWeightLevel'] as num?)?.toInt() ?? 2).clamp(
        0,
        3,
      ),
      letterSpacing: ((json['letterSpacing'] as num?)?.toDouble() ?? 0.0).clamp(
        -2.0,
        16.0,
      ),
      textLineHeight: ((json['textLH'] as num?)?.toDouble() ?? 1.12).clamp(
        0.8,
        2.5,
      ),
      textAllCaps: json['textCaps'] as bool? ?? false,
      textItalic: json['textItalic'] as bool? ?? false,
      textColorValue: json['textColor'] as int?,
      textGradientStart: json['txtGradS'] as int?,
      textGradientMid: json['txtGradM'] as int?,
      textGradientEnd: json['txtGradE'] as int?,
      textShadowBlur: ((json['txtShdB'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        32.0,
      ),
      textShadowColorValue: json['txtShdC'] as int? ?? 0x88000000,
      textStrokeWidth: ((json['textStrokeWidth'] as num?)?.toDouble() ?? 0.0)
          .clamp(0.0, 10.0),
      textStrokeColorValue: json['textStrokeColor'] as int? ?? 0xFFFFFFFF,
      extrudeDepth: ((json['extrudeDepth'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        12.0,
      ),
      extrudeColorValue: json['extrudeColor'] as int? ?? 0xFF0F4C5C,
      iconId: json['iconId'] as String?,
      iconSize: ((json['iconSize'] as num?)?.toDouble() ?? 24.0).clamp(
        10.0,
        140.0,
      ),
      iconColorValue: json['iconColor'] as int?,
      maskImageSource: json['maskImg'] as String?,
      maskImageScale: ((json['maskS'] as num?)?.toDouble() ?? 1.0).clamp(
        0.4,
        4.0,
      ),
      maskImageDx: ((json['maskDx'] as num?)?.toDouble() ?? 0.0).clamp(
        -240.0,
        240.0,
      ),
      maskImageDy: ((json['maskDy'] as num?)?.toDouble() ?? 0.0).clamp(
        -240.0,
        240.0,
      ),
      maskImageOpacity: ((json['maskOp'] as num?)?.toDouble() ?? 1.0).clamp(
        0.05,
        1.0,
      ),
      glossIntensity: ((json['gloss'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        1.0,
      ),
      reflectionOpacity: ((json['reflOp'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        0.85,
      ),
      reflectionHeight: ((json['reflH'] as num?)?.toDouble() ?? 0.35).clamp(
        0.1,
        0.85,
      ),
      points: _penPointsFromJson(json['penPoints']),
      penClosed: json['penClosed'] as bool? ?? true,
      penSmooth: json['penSmooth'] as bool? ?? true,
      shadowDx: ((json['shadowDx'] as num?)?.toDouble() ?? 0.0).clamp(
        -48.0,
        48.0,
      ),
      shadowDy: ((json['shadowDy'] as num?)?.toDouble() ?? 4.0).clamp(
        -48.0,
        48.0,
      ),
      shadowBlur: ((json['shadowBlur'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        48.0,
      ),
      shadowColorValue: json['shadowColor'] as int? ?? 0x66000000,
      shadows: shadows,
      glass: json['glass'] as bool? ?? false,
      locked: json['locked'] as bool? ?? false,
      hidden: json['hidden'] as bool? ?? false,
      animType: DebugAnimType.values.firstWhere(
        (e) => e.name == animName,
        orElse: () => DebugAnimType.none,
      ),
      animSpeed: ((json['animSpeed'] as num?)?.toDouble() ?? 1.0).clamp(
        0.2,
        3.0,
      ),
      boolOpIndex: ((json['boolOpIndex'] as num?)?.toInt() ?? 0).clamp(0, 4),
      boolSecondaryKind: secName == null
          ? null
          : StudioShapeKind.values.firstWhere(
              (e) => e.name == secName,
              orElse: () => StudioShapeKind.ellipse,
            ),
      boolOffsetX: (json['boolDx'] as num?)?.toDouble() ?? 18.0,
      boolOffsetY: (json['boolDy'] as num?)?.toDouble() ?? 12.0,
      svgMarkup: json['svgMarkup'] as String?,
      lottieJson: json['lottieJson'] as String?,
      motionGraphicPreset: json['motionGraphicPreset'] as String?,
      motionVideoPreset: json['motionVideoPreset'] as String?,
      videoPath: json['videoPath'] as String?,
    );
  }

  static List<Offset> _penPointsFromJson(dynamic raw) {
    if (raw is! List) return const [];
    final out = <Offset>[];
    for (final item in raw) {
      if (item is List && item.length == 2) {
        out.add(
          Offset(
            ((item[0] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0),
            ((item[1] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0),
          ),
        );
      }
    }
    return out.length >= 2 ? out : const [];
  }
}

/// A named design-token palette: the swatch colours every colour picker
/// in the studio offers. Applying a set swaps the picker palette live;
/// custom sets persist in the spec JSON next to the overrides.
class StudioTokenSet {
  const StudioTokenSet({
    required this.name,
    required this.colors,
    this.builtin = false,
  });

  final String name;
  final List<int> colors;
  final bool builtin;

  StudioTokenSet copyWith({List<int>? colors}) => StudioTokenSet(
    name: name,
    colors: colors ?? this.colors,
    builtin: builtin,
  );

  Map<String, dynamic> toJson() => {'name': name, 'colors': colors};

  factory StudioTokenSet.fromJson(Map<String, dynamic> json) {
    final raw = json['colors'] as List<dynamic>? ?? const [];
    return StudioTokenSet(
      name: json['name'] as String? ?? 'Custom',
      colors: [
        for (final c in raw)
          if (c is num) c.toInt() else 0xFF000000,
      ],
    );
  }
}

/// Built-in token palettes (first entry = the historical default swatches).
const kBuiltinTokenSets = <StudioTokenSet>[
  StudioTokenSet(
    name: 'Emerald Pearl',
    builtin: true,
    colors: [
      0xFF0F172A,
      0xFFFFFFFF,
      0xFF10B981,
      0xFF3B82F6,
      0xFF8B5CF6,
      0xFFF59E0B,
      0xFFEF4444,
      0xFF06B6D4,
    ],
  ),
  StudioTokenSet(
    name: 'Neon Iron',
    builtin: true,
    colors: [
      0xFF111827,
      0xFFA3E635,
      0xFF22C55E,
      0xFF38BDF8,
      0xFFFACC15,
      0xFFF43F5E,
      0xFFFFFFFF,
      0xFF64748B,
    ],
  ),
  StudioTokenSet(
    name: 'Purple Neon',
    builtin: true,
    colors: [
      0xFF312E81,
      0xFFA855F7,
      0xFFEC4899,
      0xFF06B6D4,
      0xFFFACC15,
      0xFFFFFFFF,
      0xFF7C3AED,
      0xFF22D3EE,
    ],
  ),
  StudioTokenSet(
    name: 'Gold Luxe',
    builtin: true,
    colors: [
      0xFF78350F,
      0xFFF59E0B,
      0xFFFDE68A,
      0xFF92400E,
      0xFFFFFFFF,
      0xFFEF4444,
      0xFF065F46,
      0xFF111827,
    ],
  ),
  StudioTokenSet(
    name: 'Light Fusion',
    builtin: true,
    colors: [
      0xFFFFFFFF,
      0xFFF1F5F9,
      0xFFE2E8F0,
      0xFFFEF9E7,
      0xFFECFDF5,
      0xFFEFF6FF,
      0xFFFDF2F8,
      0xFFFEF3C7,
    ],
  ),
  StudioTokenSet(
    name: 'Neumorph Soft',
    builtin: true,
    colors: [
      0xFFECF0F3,
      0xFFFFFFFF,
      0xFF7B81BE,
      0xFF6B92E5,
      0xFFF88AB0,
      0xFFA6B4C8,
    ],
  ),
  StudioTokenSet(
    name: 'Soft Slider',
    builtin: true,
    colors: [
      0xFFECF0F3, // soft UI canvas
      0xFFFFFFFF, // raised highlight
      0xFFA6B4C8, // soft shadow
      0xFF7C5CFC, // Focus purple
      0xFF34C759, // Energy green
      0xFFFF9F0A, // Calm orange
      0xFFFF6B6B, // coral accent
      0xFF4A5568, // track ink
    ],
  ),
  StudioTokenSet(
    name: 'Lavender Store',
    builtin: true,
    colors: [
      0xFFC9BDF6, // lavender canvas
      0xFF8E7EF0, // sidebar purple
      0xFFFFFFFF, // white card
      0xFFE3F0FF, // blue card
      0xFFFDE5EE, // pink card
      0xFFFFF6D9, // yellow card
      0xFFDFF5EC, // mint card
      0xFFFFC94D, // accent yellow
      0xFFFF8FB1, // accent pink
      0xFF7C6FD0, // deep purple
      0xFF2B2B3A, // ink
    ],
  ),
  StudioTokenSet(
    name: 'Pastel Store',
    builtin: true,
    colors: [
      0xFFFBF7FF,
      0xFF8B7CF6,
      0xFFFDE7F1,
      0xFFE3F2FD,
      0xFFFFF3E0,
      0xFFE8F8F0,
    ],
  ),
  StudioTokenSet(
    name: 'Clean White',
    builtin: true,
    colors: [
      0xFFFFFFFF,
      0xFFF8FAFC,
      0xFF0F172A,
      0xFF10B981,
      0xFFF59E0B,
      0xFF3B82F6,
      0xFFEC4899,
    ],
  ),
  StudioTokenSet(
    name: 'Royal Purple',
    builtin: true,
    colors: [
      0xFF3A1078, // deep royal purple canvas top
      0xFF1E0845, // deep purple canvas bottom
      0xFFFACC15, // gold outer frame
      0xFF5B21B6, // violet card
      0xFF9333EA, // bright purple promo
      0xFFDC2626, // payment red
      0xFF22C55E, // emerald active
      0xFFFFFFFF, // crisp white card
    ],
  ),
  StudioTokenSet(
    name: 'Neumorph Guide',
    builtin: true,
    colors: [
      0xFFECF0F3, // exact style guide canvas
      0xFFE2E8F0, // soft mist gradient
      0xFF7B81BE, // lavender
      0xFF6B92E5, // periwinkle blue
      0xFFF88AB0, // soft rose
      0xFFA6B4C8, // bottom shadow
      0xFFFFFFFF, // top highlight
      0xFF20283A, // ink
    ],
  ),
  StudioTokenSet(
    name: 'Neumorph Ice',
    builtin: true,
    colors: [
      0xFFF3F7FD, // ice porcelain top
      0xFFDCE7F5, // soft blue bottom
      0xFF1E88FF, // electric blue CTA
      0xFF5E46E8, // royal violet CTA end
      0xFFFFFFFF, // raised white card
      0xFFB8C8DF, // soft outer shadow
      0xFF0B122B, // midnight navy ink
      0xFF5B6B8C, // slate muted ink
    ],
  ),
  StudioTokenSet(
    name: 'Smoothie Arch',
    builtin: true,
    colors: [
      0xFFF9A800, // amber orange col
      0xFF7E9A38, // olive apple green col
      0xFFF05270, // coral berry pink col
      0xFFFFFFFF, // crisp arch white
      0xFF0D9488, // thin teal outline
      0xFFF59E0B, // orange wave hill
      0xFF1C1917, // dark espresso ink
      0xFFFECDD3, // pastel pink wave
    ],
  ),
  StudioTokenSet(
    name: 'ICE POP Tri-Stripe',
    builtin: true,
    colors: [
      0xFF9D62A6, // violet purple stripe
      0xFF07A6AF, // turquoise teal stripe
      0xFFE6769E, // bubblegum pink stripe
      0xFFFACC15, // sunny yellow wave
      0xFFFDE047, // highlight yellow
      0xFFE11D48, // crimson ribbon pill
      0xFFFFFFFF, // crisp white ink
      0xFF2E1065, // deep plum accent
    ],
  ),
  StudioTokenSet(
    name: 'Açaí Berry',
    builtin: true,
    colors: [
      0xFFF6EFEA, // almond cream
      0xFF33143F, // deep plum
      0xFFD4A373, // warm gold
      0xFF5B1482, // royal berry
      0xFFE11D48, // crimson strawberry
      0xFFFFFFFF, // crisp arch white
      0xFF2B123F, // plum ink
      0xFF3E1D4B, // pedestal plum
    ],
  ),
  StudioTokenSet(
    name: 'Blueberry Boba',
    builtin: true,
    colors: [
      0xFF9A86D9, // boba lavender
      0xFF5B1482, // berry plum
      0xFF4ADE80, // fresh mint
      0xFFE9D8FD, // cream lavender
      0xFFEC4899, // orchid splash
      0xFFFFFFFF, // crisp white
      0xFF2E1065, // deep violet ink
      0xFFFDE68A, // butter accent
    ],
  ),
  StudioTokenSet(
    name: 'Strawberry Arch',
    builtin: true,
    colors: [
      0xFF7E0419, // ruby crimson
      0xFFA10722, // velvet berry red
      0xFFFFFFFF, // crisp white arch
      0xFF8B5A2B, // wood pedestal
      0xFFFFE4E6, // blush mist
      0xFFEC4899, // script magenta
      0xFF1E2838, // dark ink
      0xFFFACC15, // gold accent
    ],
  ),
  StudioTokenSet(
    name: 'Parlor Cream Teal',
    builtin: true,
    colors: [
      0xFFFFF3D9, // sunlit cream
      0xFF0B878F, // aqua teal
      0xFFF45B84, // coral pink
      0xFFF5B700, // scoop gold
      0xFF6D28D9, // grape badge
      0xFFFFFFFF, // crisp white
      0xFF3A2416, // espresso brown ink
      0xFF3BB2B8, // soft teal
    ],
  ),
  StudioTokenSet(
    name: 'Frost Mint Glass',
    builtin: true,
    colors: [
      0xFFE8FBF7, // arctic mint ice
      0xFF0D9488, // deep emerald teal
      0xFF38BDF8, // glacier cyan
      0xFF06B6D4, // frosted pill cyan
      0xFF10B981, // mint green
      0xFFFFFFFF, // glass white
      0xFF0F2F2E, // slate teal ink
      0xFF99F6E4, // frost rim
    ],
  ),
  StudioTokenSet(
    name: 'Cyber Lime Dark',
    builtin: true,
    colors: [
      0xFF141821, // charcoal obsidian
      0xFF8FD400, // neon lime
      0xFF22D3EE, // cyber cyan
      0xFF1E2430, // slate surface
      0xFFFACC15, // amber voltage
      0xFFFFFFFF, // crisp white ink
      0xFF94A3B8, // slate grey
      0xFFA3E635, // lime rim
    ],
  ),
  StudioTokenSet(
    name: 'Sunset Peach Clay',
    builtin: true,
    colors: [
      0xFFFFF1E6, // warm peach
      0xFFEA580C, // sunset orange
      0xFFF43F5E, // coral rose
      0xFFF59E0B, // marigold gold
      0xFFFFFFFF, // clay white
      0xFF431407, // deep cocoa ink
      0xFFFED7AA, // clay border
      0xFFFB7185, // warm rose
    ],
  ),
  StudioTokenSet(
    name: 'Cobalt Velvet',
    builtin: true,
    colors: [
      0xFFEFF6FF, // cobalt mist
      0xFF1D4ED8, // cobalt sapphire
      0xFF0EA5E9, // electric sky
      0xFF38BDF8, // glacier highlight
      0xFF10B981, // active emerald
      0xFFFFFFFF, // crisp white
      0xFF0F172A, // midnight navy ink
      0xFF93C5FD, // periwinkle border
    ],
  ),
  StudioTokenSet(
    name: 'Rose Gold Luxe',
    builtin: true,
    colors: [
      0xFFFFF5F7, // champagne rose
      0xFFBE185D, // roseberry
      0xFFE5A93B, // champagne gold
      0xFFF472B6, // petal blush
      0xFFFBCFE8, // satin pink
      0xFFFFFFFF, // pearl white
      0xFF4A0D28, // burgundy ink
      0xFFF3C677, // rose gold rim
    ],
  ),
  ...kShadeTokenSets,
];

/// Bundled font family choices shared between global & element text inspectors.
const kStudioFontChoices = <(String?, String)>[
  (null, 'Default'),
  ('PlusJakartaSans', 'Jakarta'),
  ('Poppins', 'Poppins'),
  ('Montserrat', 'Montserrat'),
  ('Outfit', 'Outfit'),
  ('Sora', 'Sora'),
  ('SpaceGrotesk', 'Space'),
  ('DMSans', 'DM Sans'),
  ('Rubik', 'Rubik'),
  ('Oswald', 'Oswald'),
  ('BebasNeue', 'Bebas'),
  ('SourceSans', 'SF/Sans'),
  ('NotoSerif', 'Serif'),
  ('PlayfairDisplay', 'Playfair'),
  ('ChamberiDisplay', 'Display'),
  ('DancingScript', 'Script'),
  ('ComingSoon', 'Hand'),
  ('NotoSansDevanagari', 'Hindi Safe'),
  ('DroidMono', 'Mono'),
  ('MouseMemoirs', 'Disney Pop'),
  ('BerkshireSwash', 'Fairytale'),
  ('CinzelDecorative', 'Royal Crest'),
  ('Fredoka', 'Fredoka'),
  ('Bangers', 'Bangers'),
  ('Righteous', 'Righteous'),
  ('Pacifico', 'Pacifico'),
  ('Lobster', 'Lobster'),
  ('PermanentMarker', 'Marker'),
  ('Satisfy', 'Satisfy'),
  ('Creepster', 'Poster FX'),
  ('gf:Orbitron', 'Orbitron (GF)'),
  ('gf:Syne', 'Syne (GF)'),
  ('gf:Chakra Petch', 'Chakra (GF)'),
  ('gf:Bricolage Grotesque', 'Bricolage (GF)'),
  ('gf:Anton', 'Anton (GF)'),
  ('gf:JetBrains Mono', 'JetBrains (GF)'),
];

/// Signature layout geometry cloned from the owner's poster & dashboard refs.
enum PosterStyleKind {
  neonLeatherRibbon,
  neumorphIce,
  cosmicNeonGlass,
  pearlAuroraWave,
  cyberRimCurve,
  twinGlossPlates,
  ecoHelixGrid,
  matteSlateGlow,
  smoothieArchTrio,
  icePopTriStripe,
  acaiSplit,
  berryWave,
  rubyArch,
  creamTeal,
  pastelClay,
  neumorph,
  royalPurple,
  emeraldPearl,
  blinkitEmerald,
  happiLoop,
  purelyClean,
  liquidGlassKit,
  frostedMosaicLime,
  leafVectorBanner,
  frostedMosaicCyan,
  recenterSoftDeck,
  waterDropGlass,
  velvetToneMirror,
  flutedPrismCurtain,
  hexNeonMatrix,
  waterDropletLayers,
  crystalLiquidMercury,
  pastelFrostBento,
  diagonalCampaignSplit,
  obsidianSparkStrips,
  radialSpotlightCard,
}

/// Global switchable card/surface treatment inside any theme.
enum StudioSurfaceStyle { auto, glass, neumorph, skeuoMatte, glossPlate }

/// Global switchable border treatment (e.g. switch any theme border to
/// frosted glass rim, neumorphic bevel, or neon under-glow).
enum StudioBorderStyle {
  auto,
  solid,
  gradient,
  glassRim,
  neumorphBevel,
  dualUnderGlow,
}

/// Global switchable typography finish (flat, embossed neumorphism,
/// metallic sheen, or neon edge glow).
enum StudioTextEffectMode { auto, flat, neumorphEmboss, metallic, neonGlow }

/// Complete 1-tap visual language preset derived from the owner's reference
/// posters, dashboards, and style guides (canvas, S-curve/arch backdrop,
/// borders, 3D pedestals, Neumorphism shadows, rail/workspace tokens, & font).
class StudioDesignTheme {
  const StudioDesignTheme({
    required this.name,
    required this.subtitle,
    required this.styleKind,
    required this.tokenSetName,
    required this.canvasTop,
    required this.canvasBottom,
    required this.accentPrimary,
    required this.accentSecondary,
    required this.accentBadge,
    required this.cardSurfaceTop,
    required this.cardSurfaceBottom,
    required this.cardBorder,
    required this.topLeftPillColors,
    required this.topRightPillColors,
    required this.topRightPillDarkText,
    required this.kpiColors,
    required this.pedestalColor,
    required this.railTop,
    required this.railBottom,
    required this.railPillTop,
    required this.railPillBottom,
    required this.railText,
    required this.railActiveText,
    required this.workspaceSurface,
    required this.workspaceBorder,
    this.isDarkPassCard = false,
    this.isDarkKpiCard = false,
    this.useNeumorph = false,
    this.usePosterArch = false,
    this.useSCurve = false,
    this.frameColor,
    this.fontFamily,
    this.radiusDelta = 0.0,
    this.borderWidthDelta = 0.0,
    this.isCustom = false,
    this.stripeColors,
    this.bottomWaveColor,
    this.waveHeightRatio = 0.20,
    this.surfaceStyle = StudioSurfaceStyle.auto,
    this.borderStyle = StudioBorderStyle.auto,
    this.textEffectMode = StudioTextEffectMode.auto,
    this.curveSwing = 0.0,
    this.rimGlowIntensity = 0.85,
    this.gridOpacity = 0.0,
    this.glossSheenIntensity = 0.45,
    this.referenceAsset,
    this.foregroundAsset,
    this.motionPreset = StudioThemeMotionPreset.none,
    this.assetKind = 'background-texture',
  });

  final String name;
  final String subtitle;
  final PosterStyleKind styleKind;
  final String tokenSetName;
  final int canvasTop;
  final int canvasBottom;
  final int accentPrimary;
  final int accentSecondary;
  final int accentBadge;
  final int cardSurfaceTop;
  final int cardSurfaceBottom;
  final int cardBorder;
  final List<int> topLeftPillColors;
  final List<int> topRightPillColors;
  final bool topRightPillDarkText;
  final List<int> kpiColors;
  final int pedestalColor;
  final int railTop;
  final int railBottom;
  final int railPillTop;
  final int railPillBottom;
  final int railText;
  final int railActiveText;
  final int workspaceSurface;
  final int workspaceBorder;
  final bool isDarkPassCard;
  final bool isDarkKpiCard;
  final bool useNeumorph;
  final bool usePosterArch;
  final bool useSCurve;
  final int? frameColor;
  final String? fontFamily;
  final double radiusDelta;
  final double borderWidthDelta;
  final bool isCustom;
  final List<int>? stripeColors;
  final int? bottomWaveColor;
  final double waveHeightRatio;
  final StudioSurfaceStyle surfaceStyle;
  final StudioBorderStyle borderStyle;
  final StudioTextEffectMode textEffectMode;
  final double curveSwing;
  final double rimGlowIntensity;
  final double gridOpacity;
  final double glossSheenIntensity;

  /// Optional owner-uploaded visual reference shown on the theme card.
  final String? referenceAsset;

  /// Optional transparent companion used as foreground art for the theme.
  final String? foregroundAsset;

  /// Theme-native backdrop motion preset.
  final StudioThemeMotionPreset motionPreset;

  /// Registry role for the owner asset (`background-texture` or cutout).
  final String assetKind;

  int get primaryInk => isDarkPassCard ? 0xFFFFFFFF : 0xFF2B123F;
  int get mutedInk => isDarkPassCard ? 0xFFE9D8FD : 0xFF6B537B;
  int get kpiInk => isDarkKpiCard ? 0xFFFFFFFF : 0xFF20182E;

  /// True for any Glass or Frost preset (including `Edit Theme -> Glass` or
  /// theme names such as `Futuristic Ice Glass`, `Frosted Crystal Obsidian`,
  /// and `Aurora Tinted Frost`).
  bool get isGlassSurface =>
      surfaceStyle == StudioSurfaceStyle.glass ||
      name.toLowerCase().contains('glass') ||
      name.toLowerCase().contains('frost');

  StudioDesignTheme copyWith({
    String? name,
    String? subtitle,
    PosterStyleKind? styleKind,
    String? tokenSetName,
    int? canvasTop,
    int? canvasBottom,
    int? accentPrimary,
    int? accentSecondary,
    int? accentBadge,
    int? cardSurfaceTop,
    int? cardSurfaceBottom,
    int? cardBorder,
    List<int>? topLeftPillColors,
    List<int>? topRightPillColors,
    bool? topRightPillDarkText,
    List<int>? kpiColors,
    int? pedestalColor,
    int? railTop,
    int? railBottom,
    int? railPillTop,
    int? railPillBottom,
    int? railText,
    int? railActiveText,
    int? workspaceSurface,
    int? workspaceBorder,
    bool? isDarkPassCard,
    bool? isDarkKpiCard,
    bool? useNeumorph,
    bool? usePosterArch,
    bool? useSCurve,
    int? frameColor,
    bool clearFrameColor = false,
    String? fontFamily,
    bool clearFontFamily = false,
    double? radiusDelta,
    double? borderWidthDelta,
    bool? isCustom,
    List<int>? stripeColors,
    int? bottomWaveColor,
    double? waveHeightRatio,
    StudioSurfaceStyle? surfaceStyle,
    StudioBorderStyle? borderStyle,
    StudioTextEffectMode? textEffectMode,
    double? curveSwing,
    double? rimGlowIntensity,
    double? gridOpacity,
    double? glossSheenIntensity,
    String? referenceAsset,
    bool clearReferenceAsset = false,
    String? foregroundAsset,
    bool clearForegroundAsset = false,
    StudioThemeMotionPreset? motionPreset,
    String? assetKind,
  }) => StudioDesignTheme(
    name: name ?? this.name,
    subtitle: subtitle ?? this.subtitle,
    styleKind: styleKind ?? this.styleKind,
    tokenSetName: tokenSetName ?? this.tokenSetName,
    canvasTop: canvasTop ?? this.canvasTop,
    canvasBottom: canvasBottom ?? this.canvasBottom,
    accentPrimary: accentPrimary ?? this.accentPrimary,
    accentSecondary: accentSecondary ?? this.accentSecondary,
    accentBadge: accentBadge ?? this.accentBadge,
    cardSurfaceTop: cardSurfaceTop ?? this.cardSurfaceTop,
    cardSurfaceBottom: cardSurfaceBottom ?? this.cardSurfaceBottom,
    cardBorder: cardBorder ?? this.cardBorder,
    topLeftPillColors: topLeftPillColors ?? this.topLeftPillColors,
    topRightPillColors: topRightPillColors ?? this.topRightPillColors,
    topRightPillDarkText: topRightPillDarkText ?? this.topRightPillDarkText,
    kpiColors: kpiColors ?? this.kpiColors,
    pedestalColor: pedestalColor ?? this.pedestalColor,
    railTop: railTop ?? this.railTop,
    railBottom: railBottom ?? this.railBottom,
    railPillTop: railPillTop ?? this.railPillTop,
    railPillBottom: railPillBottom ?? this.railPillBottom,
    railText: railText ?? this.railText,
    railActiveText: railActiveText ?? this.railActiveText,
    workspaceSurface: workspaceSurface ?? this.workspaceSurface,
    workspaceBorder: workspaceBorder ?? this.workspaceBorder,
    isDarkPassCard: isDarkPassCard ?? this.isDarkPassCard,
    isDarkKpiCard: isDarkKpiCard ?? this.isDarkKpiCard,
    useNeumorph: useNeumorph ?? this.useNeumorph,
    usePosterArch: usePosterArch ?? this.usePosterArch,
    useSCurve: useSCurve ?? this.useSCurve,
    frameColor: clearFrameColor ? null : (frameColor ?? this.frameColor),
    fontFamily: clearFontFamily ? null : (fontFamily ?? this.fontFamily),
    radiusDelta: radiusDelta ?? this.radiusDelta,
    borderWidthDelta: borderWidthDelta ?? this.borderWidthDelta,
    isCustom: isCustom ?? this.isCustom,
    stripeColors: stripeColors ?? this.stripeColors,
    bottomWaveColor: bottomWaveColor ?? this.bottomWaveColor,
    waveHeightRatio: waveHeightRatio ?? this.waveHeightRatio,
    surfaceStyle: surfaceStyle ?? this.surfaceStyle,
    borderStyle: borderStyle ?? this.borderStyle,
    textEffectMode: textEffectMode ?? this.textEffectMode,
    curveSwing: curveSwing ?? this.curveSwing,
    rimGlowIntensity: rimGlowIntensity ?? this.rimGlowIntensity,
    gridOpacity: gridOpacity ?? this.gridOpacity,
    glossSheenIntensity: glossSheenIntensity ?? this.glossSheenIntensity,
    referenceAsset: clearReferenceAsset
        ? null
        : (referenceAsset ?? this.referenceAsset),
    foregroundAsset: clearForegroundAsset
        ? null
        : (foregroundAsset ?? this.foregroundAsset),
    motionPreset: motionPreset ?? this.motionPreset,
    assetKind: assetKind ?? this.assetKind,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'subtitle': subtitle,
    'styleKind': styleKind.name,
    'tokenSetName': tokenSetName,
    'canvasTop': canvasTop,
    'canvasBottom': canvasBottom,
    'accentPrimary': accentPrimary,
    'accentSecondary': accentSecondary,
    'accentBadge': accentBadge,
    'cardSurfaceTop': cardSurfaceTop,
    'cardSurfaceBottom': cardSurfaceBottom,
    'cardBorder': cardBorder,
    'topLeftPillColors': topLeftPillColors,
    'topRightPillColors': topRightPillColors,
    'topRightPillDarkText': topRightPillDarkText,
    'kpiColors': kpiColors,
    'pedestalColor': pedestalColor,
    'railTop': railTop,
    'railBottom': railBottom,
    'railPillTop': railPillTop,
    'railPillBottom': railPillBottom,
    'railText': railText,
    'railActiveText': railActiveText,
    'workspaceSurface': workspaceSurface,
    'workspaceBorder': workspaceBorder,
    if (isDarkPassCard) 'isDarkPassCard': true,
    if (isDarkKpiCard) 'isDarkKpiCard': true,
    if (useNeumorph) 'useNeumorph': true,
    if (usePosterArch) 'usePosterArch': true,
    if (useSCurve) 'useSCurve': true,
    if (frameColor != null) 'frameColor': frameColor,
    if (fontFamily != null) 'fontFamily': fontFamily,
    if (radiusDelta != 0.0) 'radiusDelta': radiusDelta,
    if (borderWidthDelta != 0.0) 'borderWidthDelta': borderWidthDelta,
    if (stripeColors != null) 'stripeColors': stripeColors,
    if (bottomWaveColor != null) 'bottomWaveColor': bottomWaveColor,
    if (waveHeightRatio != 0.20) 'waveHeightRatio': waveHeightRatio,
    if (surfaceStyle != StudioSurfaceStyle.auto)
      'surfaceStyle': surfaceStyle.name,
    if (borderStyle != StudioBorderStyle.auto) 'borderStyle': borderStyle.name,
    if (textEffectMode != StudioTextEffectMode.auto)
      'textEffectMode': textEffectMode.name,
    if (curveSwing != 0.0) 'curveSwing': curveSwing,
    if (rimGlowIntensity != 0.85) 'rimGlowIntensity': rimGlowIntensity,
    if (gridOpacity != 0.0) 'gridOpacity': gridOpacity,
    if (glossSheenIntensity != 0.45) 'glossSheenIntensity': glossSheenIntensity,
    if (referenceAsset != null) 'referenceAsset': referenceAsset,
    if (foregroundAsset != null) 'foregroundAsset': foregroundAsset,
    if (motionPreset != StudioThemeMotionPreset.none)
      'motionPreset': motionPreset.name,
    if (assetKind != 'background-texture') 'assetKind': assetKind,
  };

  static StudioDesignTheme fromJson(Map<String, dynamic> j) {
    List<int> intList(dynamic raw, List<int> fallback) {
      if (raw is! List) return fallback;
      final out = [
        for (final v in raw)
          if (v is num) v.toInt(),
      ];
      return out.isEmpty ? fallback : out;
    }

    final kindName = j['styleKind'] as String?;
    final kind = PosterStyleKind.values.firstWhere(
      (k) => k.name == kindName,
      orElse: () => PosterStyleKind.neumorphIce,
    );
    return StudioDesignTheme(
      name: (j['name'] as String?) ?? 'Custom Theme',
      subtitle: (j['subtitle'] as String?) ?? 'Custom edited theme',
      styleKind: kind,
      tokenSetName: (j['tokenSetName'] as String?) ?? 'Neumorph Ice',
      canvasTop: (j['canvasTop'] as num?)?.toInt() ?? 0xFFF3F7FD,
      canvasBottom: (j['canvasBottom'] as num?)?.toInt() ?? 0xFFDCE7F5,
      accentPrimary: (j['accentPrimary'] as num?)?.toInt() ?? 0xFF1E88FF,
      accentSecondary: (j['accentSecondary'] as num?)?.toInt() ?? 0xFF5E46E8,
      accentBadge: (j['accentBadge'] as num?)?.toInt() ?? 0xFF2563EB,
      cardSurfaceTop: (j['cardSurfaceTop'] as num?)?.toInt() ?? 0xFFFFFFFF,
      cardSurfaceBottom:
          (j['cardSurfaceBottom'] as num?)?.toInt() ?? 0xFFEAF1FA,
      cardBorder: (j['cardBorder'] as num?)?.toInt() ?? 0xFFFFFFFF,
      topLeftPillColors: intList(j['topLeftPillColors'], const [
        0xFF1E88FF,
        0xFF5E46E8,
      ]),
      topRightPillColors: intList(j['topRightPillColors'], const [
        0xFFFFFFFF,
        0xFFECF2FB,
      ]),
      topRightPillDarkText: (j['topRightPillDarkText'] as bool?) ?? true,
      kpiColors: intList(j['kpiColors'], const [
        0xFFF4F8FF,
        0xFFF1F6FE,
        0xFFF5F8FF,
        0xFFF0F5FC,
      ]),
      pedestalColor: (j['pedestalColor'] as num?)?.toInt() ?? 0xFF93B4F5,
      railTop: (j['railTop'] as num?)?.toInt() ?? 0xFF1E3A8A,
      railBottom: (j['railBottom'] as num?)?.toInt() ?? 0xFF0F172A,
      railPillTop: (j['railPillTop'] as num?)?.toInt() ?? 0xFF1E88FF,
      railPillBottom: (j['railPillBottom'] as num?)?.toInt() ?? 0xFF5E46E8,
      railText: (j['railText'] as num?)?.toInt() ?? 0xFFDBEAFE,
      railActiveText: (j['railActiveText'] as num?)?.toInt() ?? 0xFFFFFFFF,
      workspaceSurface: (j['workspaceSurface'] as num?)?.toInt() ?? 0xFFF5F8FE,
      workspaceBorder: (j['workspaceBorder'] as num?)?.toInt() ?? 0xFFFFFFFF,
      isDarkPassCard: (j['isDarkPassCard'] as bool?) ?? false,
      isDarkKpiCard: (j['isDarkKpiCard'] as bool?) ?? false,
      useNeumorph: (j['useNeumorph'] as bool?) ?? true,
      usePosterArch: (j['usePosterArch'] as bool?) ?? false,
      useSCurve: (j['useSCurve'] as bool?) ?? false,
      frameColor: (j['frameColor'] as num?)?.toInt(),
      fontFamily: j['fontFamily'] as String?,
      radiusDelta: (j['radiusDelta'] as num?)?.toDouble() ?? 0.0,
      borderWidthDelta: (j['borderWidthDelta'] as num?)?.toDouble() ?? 0.0,
      isCustom: true,
      stripeColors: j['stripeColors'] is List
          ? intList(j['stripeColors'], const [
              0xFFF9A800,
              0xFF7E9A38,
              0xFFF05270,
            ])
          : null,
      bottomWaveColor: (j['bottomWaveColor'] as num?)?.toInt(),
      waveHeightRatio: (j['waveHeightRatio'] as num?)?.toDouble() ?? 0.20,
      surfaceStyle: StudioSurfaceStyle.values.firstWhere(
        (e) => e.name == j['surfaceStyle'],
        orElse: () => StudioSurfaceStyle.auto,
      ),
      borderStyle: StudioBorderStyle.values.firstWhere(
        (e) => e.name == j['borderStyle'],
        orElse: () => StudioBorderStyle.auto,
      ),
      textEffectMode: StudioTextEffectMode.values.firstWhere(
        (e) => e.name == j['textEffectMode'],
        orElse: () => StudioTextEffectMode.auto,
      ),
      curveSwing: (j['curveSwing'] as num?)?.toDouble() ?? 0.0,
      rimGlowIntensity: (j['rimGlowIntensity'] as num?)?.toDouble() ?? 0.85,
      gridOpacity: (j['gridOpacity'] as num?)?.toDouble() ?? 0.0,
      glossSheenIntensity:
          (j['glossSheenIntensity'] as num?)?.toDouble() ?? 0.45,
      referenceAsset: j['referenceAsset'] as String?,
      foregroundAsset: j['foregroundAsset'] as String?,
      motionPreset: StudioThemeMotionPreset.values.firstWhere(
        (e) => e.name == j['motionPreset'],
        orElse: () => StudioThemeMotionPreset.none,
      ),
      assetKind: (j['assetKind'] as String?) ?? 'background-texture',
    );
  }
}

const kBuiltinDesignThemes = <StudioDesignTheme>[
  StudioDesignTheme(
    name: 'Futuristic Ice Glass',
    subtitle:
        'Image 2 · Electric blue/violet curves · Frosted glass · 4-identity KPIs',
    styleKind: PosterStyleKind.neumorphIce,
    tokenSetName: 'Neumorph Ice',
    canvasTop: 0xFFEAF2FF,
    canvasBottom: 0xFFD4E4FF,
    accentPrimary: 0xFF1D4ED8,
    accentSecondary: 0xFF7C3AED,
    accentBadge: 0xFF4F46E5,
    cardSurfaceTop: 0xFFF9FCFF,
    cardSurfaceBottom: 0xFFE6EFFD,
    cardBorder: 0xFFFFFFFF,
    topLeftPillColors: [0xFF6366F1, 0xFF7C3AED],
    topRightPillColors: [0xFFF0F8FF, 0xFFCBE6FF],
    topRightPillDarkText: true,
    kpiColors: [0xFFFFF1F5, 0xFFEFF6FF, 0xFFECFEFF, 0xFFECFDF5],
    pedestalColor: 0xFF6366F1,
    railTop: 0xFF334B91,
    railBottom: 0xFF1B2B5E,
    railPillTop: 0xFF2563EB,
    railPillBottom: 0xFF7C3AED,
    railText: 0xFFDBEAFE,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0x99EEF4FF,
    workspaceBorder: 0xD8FFFFFF,
    useNeumorph: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 3.0,
  ),
  StudioDesignTheme(
    name: 'Cosmic Neon Glass',
    subtitle:
        'Image 3 · Deep midnight navy · Neon cyan/purple/magenta silk · Dark glass',
    styleKind: PosterStyleKind.cosmicNeonGlass,
    tokenSetName: 'Cobalt Velvet',
    canvasTop: 0xFF0A142D,
    canvasBottom: 0xFF1E1046,
    accentPrimary: 0xFF22D3EE,
    accentSecondary: 0xFFC084FC,
    accentBadge: 0xFF6366F1,
    cardSurfaceTop: 0xFF152447,
    cardSurfaceBottom: 0xFF1E1B4B,
    cardBorder: 0x9938BDF8,
    topLeftPillColors: [0xFF312E81, 0xFF581C87],
    topRightPillColors: [0xFF0F2C59, 0xFF0E7490],
    topRightPillDarkText: false,
    kpiColors: [0xFF1A2546, 0xFF132A4F, 0xFF143154, 0xFF123447],
    pedestalColor: 0xFF38BDF8,
    railTop: 0xFF0B142C,
    railBottom: 0xFF170B36,
    railPillTop: 0xFF2563EB,
    railPillBottom: 0xFFC084FC,
    railText: 0xFFCBD5E1,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xE60E1A36,
    workspaceBorder: 0x8038BDF8,
    isDarkPassCard: true,
    isDarkKpiCard: true,
    useNeumorph: true,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 3.0,
  ),
  StudioDesignTheme(
    name: 'Pearl Aurora Wave',
    subtitle:
        'Image 4 · Pearl porcelain · Gold avatar ring · Vivid silk-wave KPIs',
    styleKind: PosterStyleKind.pearlAuroraWave,
    tokenSetName: 'Neumorph Ice',
    canvasTop: 0xFFF7F5FF,
    canvasBottom: 0xFFE5ECFF,
    accentPrimary: 0xFFC026D3,
    accentSecondary: 0xFF2563EB,
    accentBadge: 0xFFF59E0B,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFF2F5FF,
    cardBorder: 0xFFFFFFFF,
    topLeftPillColors: [0xFFA855F7, 0xFF6366F1],
    topRightPillColors: [0xFFE0F7FA, 0xFFB3E5FC],
    topRightPillDarkText: true,
    kpiColors: [0xFFFDF2F8, 0xFFEFF6FF, 0xFFECFDF5, 0xFFFFF7ED],
    pedestalColor: 0xFFC084FC,
    railTop: 0xFF4C1D95,
    railBottom: 0xFF1E3A8A,
    railPillTop: 0xFFC026D3,
    railPillBottom: 0xFF2563EB,
    railText: 0xFFEDE9FE,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xF5FFFFFF,
    workspaceBorder: 0xFFFFFFFF,
    useNeumorph: true,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 4.0,
  ),
  StudioDesignTheme(
    name: 'Cyber Rim S-Curve',
    subtitle:
        'Image 2 · Midnight-to-magenta S-curve · Metallic neon rim · Dial reticle',
    styleKind: PosterStyleKind.cyberRimCurve,
    tokenSetName: 'Cobalt Velvet',
    canvasTop: 0xFF0A1434,
    canvasBottom: 0xFFC026D3,
    accentPrimary: 0xFF38BDF8,
    accentSecondary: 0xFFEC4899,
    accentBadge: 0xFF2563EB,
    cardSurfaceTop: 0xEB0E1E4A,
    cardSurfaceBottom: 0xEB1F1247,
    cardBorder: 0xCC7DD3FC,
    topLeftPillColors: [0xFF0F2960, 0xFF7E22CE],
    topRightPillColors: [0xFF1E3A8A, 0xFFDB2777],
    topRightPillDarkText: false,
    kpiColors: [0xEB122252, 0xEB14285A, 0xEB1F1654, 0xEB102A4F],
    pedestalColor: 0xFF38BDF8,
    railTop: 0xFF081029,
    railBottom: 0xFF2D0A3E,
    railPillTop: 0xFF38BDF8,
    railPillBottom: 0xFFEC4899,
    railText: 0xFFE0F2FE,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xEE0B1739,
    workspaceBorder: 0x997DD3FC,
    isDarkPassCard: true,
    isDarkKpiCard: true,
    useNeumorph: true,
    useSCurve: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    textEffectMode: StudioTextEffectMode.neonGlow,
    waveHeightRatio: 0.34,
    rimGlowIntensity: 1.15,
    glossSheenIntensity: 0.65,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 3.0,
  ),
  StudioDesignTheme(
    name: 'Twin Gloss Skew Plates',
    subtitle:
        'Image 3 · Dual lime/cyan & amber/crimson gloss plates · Diagonal sheen',
    styleKind: PosterStyleKind.twinGlossPlates,
    tokenSetName: 'Smoothie Arch',
    canvasTop: 0xFFF4FAEC,
    canvasBottom: 0xFFE4F2FE,
    accentPrimary: 0xFF84CC16,
    accentSecondary: 0xFF0EA5E9,
    accentBadge: 0xFFF59E0B,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFF2FCE4,
    cardBorder: 0xFF65A30D,
    topLeftPillColors: [0xFF84CC16, 0xFF0EA5E9],
    topRightPillColors: [0xFFF59E0B, 0xFFDC2626],
    topRightPillDarkText: true,
    kpiColors: [0xFFF7FEE7, 0xFFECFEFF, 0xFFFFFBEB, 0xFFFEF2F2],
    pedestalColor: 0xFF65A30D,
    railTop: 0xFF1E3A8A,
    railBottom: 0xFF3F6212,
    railPillTop: 0xFF84CC16,
    railPillBottom: 0xFFF59E0B,
    railText: 0xFFF7FEE7,
    railActiveText: 0xFF111827,
    workspaceSurface: 0xFAFFFFFF,
    workspaceBorder: 0xFF84CC16,
    useNeumorph: true,
    surfaceStyle: StudioSurfaceStyle.glossPlate,
    borderStyle: StudioBorderStyle.glassRim,
    textEffectMode: StudioTextEffectMode.metallic,
    waveHeightRatio: 0.24,
    glossSheenIntensity: 0.85,
    fontFamily: 'Poppins',
    radiusDelta: 4.0,
  ),
  StudioDesignTheme(
    name: 'Eco Lime Helix Grid',
    subtitle: 'Image 4 · Pure mint dot-grid · 3D folded lime corner ribbons',
    styleKind: PosterStyleKind.ecoHelixGrid,
    tokenSetName: 'Frost Mint Glass',
    canvasTop: 0xFFFFFFFF,
    canvasBottom: 0xFFF0FDF4,
    accentPrimary: 0xFF84CC16,
    accentSecondary: 0xFF16A34A,
    accentBadge: 0xFF4D7C0F,
    cardSurfaceTop: 0xFCFFFFFF,
    cardSurfaceBottom: 0xFFF7FEE7,
    cardBorder: 0xFFA3E635,
    topLeftPillColors: [0xFF84CC16, 0xFF16A34A],
    topRightPillColors: [0xFFECFCCB, 0xFFD9F99D],
    topRightPillDarkText: true,
    kpiColors: [0xFFFCFFF7, 0xFFF7FEE7, 0xFFF0FDF4, 0xFFFFFFFF],
    pedestalColor: 0xFF65A30D,
    railTop: 0xFF14532D,
    railBottom: 0xFF365314,
    railPillTop: 0xFFA3E635,
    railPillBottom: 0xFF16A34A,
    railText: 0xFFECFCCB,
    railActiveText: 0xFF052E16,
    workspaceSurface: 0xFCFFFFFF,
    workspaceBorder: 0xFFA3E635,
    useNeumorph: true,
    surfaceStyle: StudioSurfaceStyle.neumorph,
    borderStyle: StudioBorderStyle.neumorphBevel,
    gridOpacity: 0.34,
    waveHeightRatio: 0.26,
    glossSheenIntensity: 0.55,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 3.0,
  ),
  StudioDesignTheme(
    name: 'Matte Slate UnderGlow',
    subtitle:
        'Image 6 · Tactile dark slate skeuo planes · Amber/Magenta/Cyan back-glow',
    styleKind: PosterStyleKind.matteSlateGlow,
    tokenSetName: 'Cobalt Velvet',
    canvasTop: 0xFF161B22,
    canvasBottom: 0xFF1E242E,
    accentPrimary: 0xFFF59E0B,
    accentSecondary: 0xFF22D3EE,
    accentBadge: 0xFFD946EF,
    cardSurfaceTop: 0xFF262D38,
    cardSurfaceBottom: 0xFF1C212A,
    cardBorder: 0xAAFF9E2C,
    topLeftPillColors: [0xFF2B3240, 0xFF1F2530],
    topRightPillColors: [0xFF232B38, 0xFF1A222D],
    topRightPillDarkText: false,
    kpiColors: [0xFF232934, 0xFF222936, 0xFF272B36, 0xFF1F2833],
    pedestalColor: 0xFF22D3EE,
    railTop: 0xFF151921,
    railBottom: 0xFF0D1016,
    railPillTop: 0xFFF59E0B,
    railPillBottom: 0xFFEC4899,
    railText: 0xFFE2E8F0,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xFF1E242D,
    workspaceBorder: 0x8822D3EE,
    isDarkPassCard: true,
    isDarkKpiCard: true,
    useNeumorph: true,
    surfaceStyle: StudioSurfaceStyle.skeuoMatte,
    borderStyle: StudioBorderStyle.dualUnderGlow,
    textEffectMode: StudioTextEffectMode.neumorphEmboss,
    rimGlowIntensity: 1.25,
    waveHeightRatio: 0.22,
    fontFamily: 'Outfit',
    radiusDelta: 4.0,
  ),
  StudioDesignTheme(
    name: 'Smoothie Arch Trio',
    subtitle:
        'Orange #F9A800 · Olive #7E9A38 · Coral #F05270 · White Arch Cards',
    styleKind: PosterStyleKind.smoothieArchTrio,
    tokenSetName: 'Smoothie Arch',
    canvasTop: 0xFFF9A800,
    canvasBottom: 0xFF7E9A38,
    accentPrimary: 0xFFF05270,
    accentSecondary: 0xFF0D9488,
    accentBadge: 0xFF7E9A38,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFFFFDF8,
    cardBorder: 0xFF0D9488,
    topLeftPillColors: [0xFFF9A800, 0xFFEA580C],
    topRightPillColors: [0xFFFFFFFF, 0xFFFEF3C7],
    topRightPillDarkText: true,
    kpiColors: [0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF],
    pedestalColor: 0xFF7E9A38,
    railTop: 0xFF0F766E,
    railBottom: 0xFF115E59,
    railPillTop: 0xFFF9A800,
    railPillBottom: 0xFFF05270,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFF0D9488,
    usePosterArch: true,
    fontFamily: 'Poppins',
    radiusDelta: 4.0,
  ),
  StudioDesignTheme(
    name: 'ICE POP Tri-Stripe',
    subtitle:
        'Violet #9D62A6 · Teal #07A6AF · Pink #E6769E · Sunny Yellow Wave',
    styleKind: PosterStyleKind.icePopTriStripe,
    tokenSetName: 'ICE POP Tri-Stripe',
    canvasTop: 0xFF9D62A6,
    canvasBottom: 0xFF07A6AF,
    accentPrimary: 0xFFE11D48,
    accentSecondary: 0xFFFACC15,
    accentBadge: 0xFFFDE047,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFFFFBEB,
    cardBorder: 0xFFFDE047,
    topLeftPillColors: [0xFFE11D48, 0xFFBE123C],
    topRightPillColors: [0xFFFDE047, 0xFFFACC15],
    topRightPillDarkText: true,
    kpiColors: [0xFFFDF4FF, 0xFFECFEFF, 0xFFFFF1F2, 0xFFFEFCE8],
    pedestalColor: 0xFF9D62A6,
    railTop: 0xFF581C87,
    railBottom: 0xFF0F766E,
    railPillTop: 0xFFFDE047,
    railPillBottom: 0xFFFACC15,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF1E1B4B,
    workspaceSurface: 0xFFFFFDF5,
    workspaceBorder: 0xFFFACC15,
    fontFamily: 'Outfit',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Aura Pearl Glass',
    subtitle:
        'Periwinkle Aura × Snow Glass · Emerald Bar, Clean Cards & Unified Dock',
    styleKind: PosterStyleKind.purelyClean,
    tokenSetName: 'Açaí Berry Split',
    canvasTop: 0xFFC7CEFF,
    canvasBottom: 0xFFD9D5FF,
    accentPrimary: 0xFF7028D9,
    accentSecondary: 0xFF853BEF,
    accentBadge: 0xFFFFC83D,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFF3F5FF,
    cardBorder: 0xFFFFFFFF,
    topLeftPillColors: [0xFFF4ECFF, 0xFFFFFFFF],
    topRightPillColors: [0xFFE3F2FF, 0xFFFFFFFF],
    topRightPillDarkText: true,
    kpiColors: [0xFFFCE7F3, 0xFFE0F2FE, 0xFFFEF3C7, 0xFFDCFCE7],
    pedestalColor: 0xFF26154C,
    railTop: 0xFF5B21B6,
    railBottom: 0xFF3B0764,
    railPillTop: 0xFF8B5CF6,
    railPillBottom: 0xFF6D28D9,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xFFF8FAFF,
    workspaceBorder: 0xFFFFFFFF,
    useNeumorph: true,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Purely Yogurt',
    subtitle:
        'Royal Purple #28105B × Cream #FFF9F0 · Category KPIs & Violet Rail',
    styleKind: PosterStyleKind.purelyClean,
    tokenSetName: 'Açaí Berry Split',
    canvasTop: 0xFF28105B,
    canvasBottom: 0xFF35116B,
    accentPrimary: 0xFF7028D9,
    accentSecondary: 0xFF853BEF,
    accentBadge: 0xFFFFC83D,
    cardSurfaceTop: 0xFFFFF9F0,
    cardSurfaceBottom: 0xFFFFF4E3,
    cardBorder: 0xFFE9D7FF,
    topLeftPillColors: [0xFFF3EAFE, 0xFFFFFFFF],
    topRightPillColors: [0xFFEDE9FE, 0xFFDDEBFF],
    topRightPillDarkText: true,
    kpiColors: [0xFFF9DCE8, 0xFFDDEBFF, 0xFFFFF0BE, 0xFFE2F5D9],
    pedestalColor: 0xFF26154C,
    railTop: 0xFF35116B,
    railBottom: 0xFF28105B,
    railPillTop: 0xFF853BEF,
    railPillBottom: 0xFF7028D9,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xFFFFF9F0,
    workspaceBorder: 0xFFE9D7FF,
    useNeumorph: true,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'HappiLoop Squad',
    subtitle: 'Royal Indigo #28184B · Cloud #F5F4F0 · Lime & Squad Bento',
    styleKind: PosterStyleKind.happiLoop,
    tokenSetName: 'Açaí Berry Split',
    canvasTop: 0xFF28184B,
    canvasBottom: 0xFF1A0F35,
    accentPrimary: 0xFFA855F7,
    accentSecondary: 0xFFB6E62E,
    accentBadge: 0xFFFF6D3B,
    cardSurfaceTop: 0xFFF5F4F0,
    cardSurfaceBottom: 0xFFEDEAF8,
    cardBorder: 0xFFA855F7,
    topLeftPillColors: [0xFF3E2672, 0xFF28184B],
    topRightPillColors: [0xFFC4F033, 0xFFA5D91A],
    topRightPillDarkText: true,
    kpiColors: [0xFFCB9BF7, 0xFF5CAEFF, 0xFFFF6D3B, 0xFFBBE92B],
    pedestalColor: 0xFF28184B,
    railTop: 0xFF221342,
    railBottom: 0xFF140B29,
    railPillTop: 0xFFC4F033,
    railPillBottom: 0xFFA5D91A,
    railText: 0xFFE9D8FD,
    railActiveText: 0xFF141126,
    workspaceSurface: 0xFFF5F4F0,
    workspaceBorder: 0xFFD8CFF2,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Emerald Pearl',
    subtitle: 'Pearl #F3F8F4 · Emerald #0A8F4A · Sky #0EA5E9',
    styleKind: PosterStyleKind.emeraldPearl,
    tokenSetName: 'Emerald Pearl',
    canvasTop: 0xFFFFFFFF,
    canvasBottom: 0xFFEFF8F2,
    accentPrimary: 0xFF0A8F4A,
    accentSecondary: 0xFF00E676,
    accentBadge: 0xFFEF4444,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFEFF7F2,
    cardBorder: 0xFF00E676,
    topLeftPillColors: [0xFF18C954, 0xFF0A8F4A],
    topRightPillColors: [0xFF0EA5E9, 0xFFE0F4FE],
    topRightPillDarkText: true,
    kpiColors: [0xFFFFFFFF, 0xFFF5F3FF, 0xFFEFF6FF, 0xFFEFFBF3],
    pedestalColor: 0xFF0A8F4A,
    railTop: 0xFF0E7C44,
    railBottom: 0xFF065F33,
    railPillTop: 0xFFFFFDF0,
    railPillBottom: 0xFFFDF2BA,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF16233A,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFF86EFAC,
    fontFamily: 'PlusJakartaSans',
  ),
  StudioDesignTheme(
    name: 'Açaí Berry Split',
    subtitle: 'Almond cream × Deep plum S-curve · Gold rings · 3D pedestals',
    styleKind: PosterStyleKind.acaiSplit,
    tokenSetName: 'Açaí Berry',
    canvasTop: 0xFFF6EFEA,
    canvasBottom: 0xFFEBDDF0,
    accentPrimary: 0xFF33143F,
    accentSecondary: 0xFFD4A373,
    accentBadge: 0xFF5B1482,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFF6EFEA,
    cardBorder: 0xFFD4A373,
    topLeftPillColors: [0xFF4A1862, 0xFF2A0C38],
    topRightPillColors: [0xFFFFFFFF, 0xFFF3E8FF],
    topRightPillDarkText: true,
    kpiColors: [0xFFFBF6F1, 0xFFF3E8F6, 0xFFFCF3E8, 0xFFEBF7F2],
    pedestalColor: 0xFF3E1D4B,
    railTop: 0xFF3E1D4B,
    railBottom: 0xFF240B33,
    railPillTop: 0xFFF6EFEA,
    railPillBottom: 0xFFEAD4B4,
    railText: 0xFFF6EFEA,
    railActiveText: 0xFF2B123F,
    workspaceSurface: 0xFFFCF9F6,
    workspaceBorder: 0xFFD4A373,
    usePosterArch: true,
    useSCurve: true,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Blueberry Boba',
    subtitle: 'Lavender × Royal plum splash wave · Fresh mint · Bold cream',
    styleKind: PosterStyleKind.berryWave,
    tokenSetName: 'Blueberry Boba',
    canvasTop: 0xFF9A86D9,
    canvasBottom: 0xFF6F4AB5,
    accentPrimary: 0xFF5B1482,
    accentSecondary: 0xFF4ADE80,
    accentBadge: 0xFFEC4899,
    cardSurfaceTop: 0xFFFAF6FF,
    cardSurfaceBottom: 0xFFEDE4FA,
    cardBorder: 0xFFFFFFFF,
    topLeftPillColors: [0xFF6D28D9, 0xFF4C1D95],
    topRightPillColors: [0xFFEDE9FE, 0xFFDDD6FE],
    topRightPillDarkText: true,
    kpiColors: [0xFFF3EFFE, 0xFFFAE8FF, 0xFFECFEFF, 0xFFECFDF5],
    pedestalColor: 0xFF5B1482,
    railTop: 0xFF6F4AB5,
    railBottom: 0xFF4C1D95,
    railPillTop: 0xFF4ADE80,
    railPillBottom: 0xFF22C55E,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF0F172A,
    workspaceSurface: 0xFFFAF7FF,
    workspaceBorder: 0xFFE9D8FD,
    usePosterArch: true,
    useNeumorph: true,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Strawberry Arch',
    subtitle: 'Deep ruby crimson · Crisp white arches · Script flourish',
    styleKind: PosterStyleKind.rubyArch,
    tokenSetName: 'Strawberry Arch',
    canvasTop: 0xFF7E0419,
    canvasBottom: 0xFFA10722,
    accentPrimary: 0xFFA10722,
    accentSecondary: 0xFFEC4899,
    accentBadge: 0xFFD97706,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFFFF5F6,
    cardBorder: 0xFFFFCBD4,
    topLeftPillColors: [0xFF9F1239, 0xFF6B0215],
    topRightPillColors: [0xFFFFFFFF, 0xFFFFE4E6],
    topRightPillDarkText: true,
    kpiColors: [0xFFFFF5F6, 0xFFFDF2F8, 0xFFFFFBEB, 0xFFF0FDF4],
    pedestalColor: 0xFF8B5A2B,
    railTop: 0xFF88081F,
    railBottom: 0xFF560211,
    railPillTop: 0xFFFFFFFF,
    railPillBottom: 0xFFFFE4E6,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF7E0419,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFFDA4AF,
    frameColor: 0xFFFFE4E6,
    usePosterArch: true,
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Parlor Cream Teal',
    subtitle: 'Vanilla cream × Aqua teal ribbon · Coral & Amber stamps',
    styleKind: PosterStyleKind.creamTeal,
    tokenSetName: 'Parlor Cream Teal',
    canvasTop: 0xFFFFF3D9,
    canvasBottom: 0xFFD9F3F4,
    accentPrimary: 0xFF0B878F,
    accentSecondary: 0xFFF45B84,
    accentBadge: 0xFFF5B700,
    cardSurfaceTop: 0xFFFFFCF5,
    cardSurfaceBottom: 0xFFFFF5DE,
    cardBorder: 0xFF3BB2B8,
    topLeftPillColors: [0xFF0B878F, 0xFF086970],
    topRightPillColors: [0xFFFFF3D9, 0xFFFFD6DF],
    topRightPillDarkText: true,
    kpiColors: [0xFFE3F7F8, 0xFFFFE8F0, 0xFFFFF5D1, 0xFFE9FBF3],
    pedestalColor: 0xFF0B878F,
    railTop: 0xFF0E8A91,
    railBottom: 0xFF08646A,
    railPillTop: 0xFFFFD166,
    railPillBottom: 0xFFF45B84,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xFFFFFCF5,
    workspaceBorder: 0xFF3BB2B8,
    usePosterArch: true,
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: '3D Pastel Clay',
    subtitle: 'Lavender rail · Cream canvas · Pastel 3D clay KPIs',
    styleKind: PosterStyleKind.pastelClay,
    tokenSetName: 'Lavender Store',
    canvasTop: 0xFFFBF9F6,
    canvasBottom: 0xFFC9BDF6,
    accentPrimary: 0xFF8E7EF0,
    accentSecondary: 0xFF6B92E5,
    accentBadge: 0xFFFF8FB1,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFFBF9F6,
    cardBorder: 0xFFE9E2FF,
    topLeftPillColors: [0xFFE3F0FF, 0xFFD0E4FF],
    topRightPillColors: [0xFFFDE5EE, 0xFFFCD6E6],
    topRightPillDarkText: true,
    kpiColors: [0xFFE3F0FF, 0xFFFDE5EE, 0xFFFFF6D9, 0xFFDFF5EC],
    pedestalColor: 0xFF8E7EF0,
    railTop: 0xFF8E7EF0,
    railBottom: 0xFF6B92E5,
    railPillTop: 0xFFFFFFFF,
    railPillBottom: 0xFFF3EFFE,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF2B2B3A,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFE9E2FF,
    useNeumorph: true,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Neumorph Guide',
    subtitle: 'SF Display · #ECF0F3 · Dual-layer #A6B4C8 + #FFFFFF',
    styleKind: PosterStyleKind.neumorph,
    tokenSetName: 'Neumorph Guide',
    canvasTop: 0xFFECF0F3,
    canvasBottom: 0xFFE2E8F0,
    accentPrimary: 0xFF7B81BE,
    accentSecondary: 0xFF6B92E5,
    accentBadge: 0xFFF88AB0,
    cardSurfaceTop: 0xFFECF0F3,
    cardSurfaceBottom: 0xFFF5F7FA,
    cardBorder: 0xFFFFFFFF,
    topLeftPillColors: [0xFF7B81BE, 0xFF6B92E5],
    topRightPillColors: [0xFFECF0F3, 0xFFFFFFFF],
    topRightPillDarkText: true,
    kpiColors: [0xFFECF0F3, 0xFFECF0F3, 0xFFECF0F3, 0xFFECF0F3],
    pedestalColor: 0xFFA6B4C8,
    railTop: 0xFF7B81BE,
    railBottom: 0xFF6B92E5,
    railPillTop: 0xFFFFFFFF,
    railPillBottom: 0xFFECF0F3,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF20283A,
    workspaceSurface: 0xFFECF0F3,
    workspaceBorder: 0xFFFFFFFF,
    useNeumorph: true,
    fontFamily: 'SourceSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Royal Purple',
    subtitle: 'Deep purple · Gold border · Crisp white workspace',
    styleKind: PosterStyleKind.royalPurple,
    tokenSetName: 'Royal Purple',
    canvasTop: 0xFF3A1078,
    canvasBottom: 0xFF1E0845,
    accentPrimary: 0xFF7C3AED,
    accentSecondary: 0xFFFACC15,
    accentBadge: 0xFF22C55E,
    cardSurfaceTop: 0xFF4C1D95,
    cardSurfaceBottom: 0xFF2E1065,
    cardBorder: 0xFFA855F7,
    topLeftPillColors: [0xFF5B21B6, 0xFF3B0764],
    topRightPillColors: [0xFFFFFFFF, 0xFFF3E8FF],
    topRightPillDarkText: true,
    kpiColors: [0xFFFFFFFF, 0xFFF5F3FF, 0xFFEFF6FF, 0xFFECFDF5],
    pedestalColor: 0xFF4C1D95,
    railTop: 0xFF4C1D95,
    railBottom: 0xFF2E1065,
    railPillTop: 0xFFFFFFFF,
    railPillBottom: 0xFFF3E8FF,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF3B0764,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFD8B4FE,
    isDarkPassCard: true,
    frameColor: 0xFFFACC15,
  ),
  StudioDesignTheme(
    name: 'Frost Mint Glass',
    subtitle: 'Arctic aqua × glassmorphic white × neon mint rim',
    styleKind: PosterStyleKind.creamTeal,
    tokenSetName: 'Frost Mint Glass',
    canvasTop: 0xFFE6FFFA,
    canvasBottom: 0xFFCFFAFE,
    accentPrimary: 0xFF0D9488,
    accentSecondary: 0xFF06B6D4,
    accentBadge: 0xFF10B981,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFF0FDFA,
    cardBorder: 0xFF5EEAD4,
    topLeftPillColors: [0xFF0F766E, 0xFF115E59],
    topRightPillColors: [0xFFE0F2FE, 0xFFCCFBF1],
    topRightPillDarkText: true,
    kpiColors: [0xFFF0FDFA, 0xFFECFEFF, 0xFFEFF6FF, 0xFFECFDF5],
    pedestalColor: 0xFF0F766E,
    railTop: 0xFF0F766E,
    railBottom: 0xFF134E4A,
    railPillTop: 0xFF5EEAD4,
    railPillBottom: 0xFF2DD4BF,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF0F2F2E,
    workspaceSurface: 0xFFF8FFFE,
    workspaceBorder: 0xFF99F6E4,
    useNeumorph: true,
    fontFamily: 'Outfit',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Cyber Lime Dark',
    subtitle: 'Obsidian velvet × acid lime neon · Space Grotesk geometric',
    styleKind: PosterStyleKind.royalPurple,
    tokenSetName: 'Cyber Lime Dark',
    canvasTop: 0xFF111827,
    canvasBottom: 0xFF090D16,
    accentPrimary: 0xFF8FD400,
    accentSecondary: 0xFF22D3EE,
    accentBadge: 0xFFFACC15,
    cardSurfaceTop: 0xFF1E293B,
    cardSurfaceBottom: 0xFF0F172A,
    cardBorder: 0xFF8FD400,
    topLeftPillColors: [0xFF1E293B, 0xFF0F172A],
    topRightPillColors: [0xFF8FD400, 0xFF65A30D],
    topRightPillDarkText: true,
    kpiColors: [0xFFFFFFFF, 0xFFF8FAFC, 0xFFEFF6FF, 0xFFF0FDF4],
    pedestalColor: 0xFF1E293B,
    railTop: 0xFF1E293B,
    railBottom: 0xFF0F172A,
    railPillTop: 0xFFA3E635,
    railPillBottom: 0xFF84CC16,
    railText: 0xFFE2E8F0,
    railActiveText: 0xFF090D16,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFF8FD400,
    isDarkPassCard: true,
    frameColor: 0xFF8FD400,
    fontFamily: 'SpaceGrotesk',
    radiusDelta: 1.0,
  ),
  StudioDesignTheme(
    name: 'Sunset Peach Clay',
    subtitle: 'Warm tangerine cream · Soft clay 3D shadows · Poppins UI',
    styleKind: PosterStyleKind.pastelClay,
    tokenSetName: 'Sunset Peach Clay',
    canvasTop: 0xFFFFF1E6,
    canvasBottom: 0xFFFDE8D7,
    accentPrimary: 0xFFEA580C,
    accentSecondary: 0xFFF43F5E,
    accentBadge: 0xFFF59E0B,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFFFF7ED,
    cardBorder: 0xFFFDBA74,
    topLeftPillColors: [0xFFEA580C, 0xFFC2410C],
    topRightPillColors: [0xFFFFEDD5, 0xFFFED7AA],
    topRightPillDarkText: true,
    kpiColors: [0xFFFFF7ED, 0xFFFFF1F2, 0xFFFFFBEB, 0xFFECFDF5],
    pedestalColor: 0xFFC2410C,
    railTop: 0xFFC2410C,
    railBottom: 0xFF9A3412,
    railPillTop: 0xFFFFEDD5,
    railPillBottom: 0xFFFDBA74,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF431407,
    workspaceSurface: 0xFFFFFBF7,
    workspaceBorder: 0xFFFED7AA,
    useNeumorph: true,
    fontFamily: 'Poppins',
    radiusDelta: 3.0,
  ),
  StudioDesignTheme(
    name: 'Cobalt Velvet',
    subtitle: 'Sapphire slate · Electric sky pills · Clean Sora metric font',
    styleKind: PosterStyleKind.berryWave,
    tokenSetName: 'Cobalt Velvet',
    canvasTop: 0xFFE0ECFF,
    canvasBottom: 0xFFC7DCFE,
    accentPrimary: 0xFF1D4ED8,
    accentSecondary: 0xFF0EA5E9,
    accentBadge: 0xFF10B981,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFEFF6FF,
    cardBorder: 0xFF60A5FA,
    topLeftPillColors: [0xFF1E40AF, 0xFF1E3A8A],
    topRightPillColors: [0xFFDBEAFE, 0xFFBFDBFE],
    topRightPillDarkText: true,
    kpiColors: [0xFFEFF6FF, 0xFFF5F3FF, 0xFFECFEFF, 0xFFECFDF5],
    pedestalColor: 0xFF1E3A8A,
    railTop: 0xFF1E40AF,
    railBottom: 0xFF172554,
    railPillTop: 0xFF38BDF8,
    railPillBottom: 0xFF0284C7,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFF93C5FD,
    usePosterArch: true,
    useNeumorph: true,
    fontFamily: 'Sora',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Blinkit Emerald',
    subtitle: 'Obsidian Forest #0B2817 · Leaf #0C831F · Crisp Frost Cards',
    styleKind: PosterStyleKind.blinkitEmerald,
    tokenSetName: 'Emerald Pearl',
    canvasTop: 0xFFF4F7F5,
    canvasBottom: 0xFFEAF3EC,
    accentPrimary: 0xFF0C831F,
    accentSecondary: 0xFF22C55E,
    accentBadge: 0xFF7C3AED,
    cardSurfaceTop: 0xFF0B2817,
    cardSurfaceBottom: 0xFF14482A,
    cardBorder: 0xFF22C55E,
    topLeftPillColors: [0xFF0B2E1A, 0xFF14532D],
    topRightPillColors: [0xFF0C831F, 0xFF16A34A],
    topRightPillDarkText: false,
    kpiColors: [0xFFF3F6FA, 0xFFF0FDF4, 0xFFFAF5FF, 0xFFEFF6FF],
    pedestalColor: 0xFF0C831F,
    railTop: 0xFF0B2817,
    railBottom: 0xFF05180D,
    railPillTop: 0xFF0C831F,
    railPillBottom: 0xFF16A34A,
    railText: 0xFFE2E8F0,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFCBE6D3,
    isDarkPassCard: true,
    usePosterArch: false,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 1.0,
  ),
  StudioDesignTheme(
    name: 'Rose Gold Luxe',
    subtitle: 'Champagne rose mist · Satin gold borders · Playfair editorial',
    styleKind: PosterStyleKind.rubyArch,
    tokenSetName: 'Rose Gold Luxe',
    canvasTop: 0xFFFFF0F5,
    canvasBottom: 0xFFFCE7F3,
    accentPrimary: 0xFFBE185D,
    accentSecondary: 0xFFE5A93B,
    accentBadge: 0xFFF43F5E,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFFFF5F8,
    cardBorder: 0xFFF3C677,
    topLeftPillColors: [0xFF9D174D, 0xFF831843],
    topRightPillColors: [0xFFFDF2F8, 0xFFFCE7F3],
    topRightPillDarkText: true,
    kpiColors: [0xFFFFF1F2, 0xFFFDF4FF, 0xFFFFFBEB, 0xFFECFDF5],
    pedestalColor: 0xFF831843,
    railTop: 0xFF9D174D,
    railBottom: 0xFF500724,
    railPillTop: 0xFFFDE68A,
    railPillBottom: 0xFFF59E0B,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF4A0D28,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFFBCFE8,
    usePosterArch: true,
    fontFamily: 'PlayfairDisplay',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'HappiLoop Cloud',
    subtitle: 'Cloud #F5F4F0 · Indigo #28184B · Lavender / Blue / Coral / Lime',
    styleKind: PosterStyleKind.happiLoop,
    tokenSetName: 'Açaí Berry Split',
    canvasTop: 0xFFF5F4F0,
    canvasBottom: 0xFFECE7F7,
    accentPrimary: 0xFF6D28D9,
    accentSecondary: 0xFFB6E62E,
    accentBadge: 0xFFFF6D3B,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFF5F4F0,
    cardBorder: 0xFF28184B,
    topLeftPillColors: [0xFF28184B, 0xFF4C1D95],
    topRightPillColors: [0xFFC4F033, 0xFF9EDB14],
    topRightPillDarkText: true,
    kpiColors: [0xFFE9D5FF, 0xFFDBEAFE, 0xFFFFEDD5, 0xFFECFCCB],
    pedestalColor: 0xFF4C1D95,
    railTop: 0xFF28184B,
    railBottom: 0xFF1A0E33,
    railPillTop: 0xFFC4F033,
    railPillBottom: 0xFFA5D91A,
    railText: 0xFFF5F3FF,
    railActiveText: 0xFF141126,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFD8CEEC,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Porcelain Minimal',
    subtitle: 'Quiet Apple-clean ivory #F4F6F9 · Crisp 1px borders · Emerald',
    styleKind: PosterStyleKind.emeraldPearl,
    tokenSetName: 'Emerald Pearl',
    canvasTop: 0xFFF4F6F9,
    canvasBottom: 0xFFEAEFF5,
    accentPrimary: 0xFF059669,
    accentSecondary: 0xFF0F172A,
    accentBadge: 0xFFD97706,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFFAFBFD,
    cardBorder: 0xFFCBD5E1,
    topLeftPillColors: [0xFF065F46, 0xFF047857],
    topRightPillColors: [0xFF1E293B, 0xFF0F172A],
    topRightPillDarkText: false,
    kpiColors: [0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF],
    pedestalColor: 0xFF0F172A,
    railTop: 0xFF0F172A,
    railBottom: 0xFF090D16,
    railPillTop: 0xFF10B981,
    railPillBottom: 0xFF059669,
    railText: 0xFFE2E8F0,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFE2E8F0,
    usePosterArch: false,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 1.0,
  ),
  StudioDesignTheme(
    name: 'Obsidian Fitness Dark',
    subtitle: 'WHOOP matte charcoal #0E1116 · Elevated slate cards · Emerald',
    styleKind: PosterStyleKind.royalPurple,
    tokenSetName: 'Cyber Lime Dark',
    canvasTop: 0xFF0E1116,
    canvasBottom: 0xFF151A22,
    accentPrimary: 0xFF10B981,
    accentSecondary: 0xFFEAB308,
    accentBadge: 0xFFEF4444,
    cardSurfaceTop: 0xFF181E27,
    cardSurfaceBottom: 0xFF12171F,
    cardBorder: 0xFF2D3748,
    topLeftPillColors: [0xFF065F46, 0xFF047857],
    topRightPillColors: [0xFF1E293B, 0xFF0F172A],
    topRightPillDarkText: false,
    kpiColors: [0xFF1F2733, 0xFF1F2733, 0xFF1F2733, 0xFF1F2733],
    pedestalColor: 0xFF10B981,
    railTop: 0xFF141922,
    railBottom: 0xFF0B0E14,
    railPillTop: 0xFF10B981,
    railPillBottom: 0xFF059669,
    railText: 0xFFCBD5E1,
    railActiveText: 0xFF06150E,
    workspaceSurface: 0xFF171D26,
    workspaceBorder: 0xFF2D3748,
    isDarkPassCard: true,
    usePosterArch: false,
    frameColor: 0xFF2D3748,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 1.0,
  ),
  StudioDesignTheme(
    name: 'Spline 3D Bento',
    subtitle: 'Deep cosmic slate #0F172A · Isometric depth & frosted cards',
    styleKind: PosterStyleKind.berryWave,
    tokenSetName: 'Cobalt Velvet',
    canvasTop: 0xFF0F172A,
    canvasBottom: 0xFF1E1B4B,
    accentPrimary: 0xFF38BDF8,
    accentSecondary: 0xFFA855F7,
    accentBadge: 0xFFFACC15,
    cardSurfaceTop: 0xFFF8FAFC,
    cardSurfaceBottom: 0xFFEFF6FF,
    cardBorder: 0xFF7DD3FC,
    topLeftPillColors: [0xFF0284C7, 0xFF0369A1],
    topRightPillColors: [0xFF4F46E5, 0xFF3730A3],
    topRightPillDarkText: false,
    kpiColors: [0xFFFFFFFF, 0xFFF5F3FF, 0xFFEFF6FF, 0xFFECFDF5],
    pedestalColor: 0xFF1E1B4B,
    railTop: 0xFF1E1B4B,
    railBottom: 0xFF0F172A,
    railPillTop: 0xFF38BDF8,
    railPillBottom: 0xFF0284C7,
    railText: 0xFFE2E8F0,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFBAE6FD,
    usePosterArch: true,
    useNeumorph: true,
    fontFamily: 'SpaceGrotesk',
    radiusDelta: 3.0,
  ),
  StudioDesignTheme(
    name: 'Framer Motion Glass',
    subtitle: 'Titanium frost #E2E8F0 · Crisp indigo glass · Smooth depth',
    styleKind: PosterStyleKind.creamTeal,
    tokenSetName: 'Frost Mint Glass',
    canvasTop: 0xFFE2E8F0,
    canvasBottom: 0xFFF8FAFC,
    accentPrimary: 0xFF4F46E5,
    accentSecondary: 0xFF06B6D4,
    accentBadge: 0xFF10B981,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFF8FAFC,
    cardBorder: 0xFFC7D2FE,
    topLeftPillColors: [0xFF4F46E5, 0xFF3730A3],
    topRightPillColors: [0xFF0EA5E9, 0xFF0369A1],
    topRightPillDarkText: false,
    kpiColors: [0xFFFFFFFF, 0xFFEEF2FF, 0xFFF0F9FF, 0xFFECFDF5],
    pedestalColor: 0xFF4F46E5,
    railTop: 0xFF312E81,
    railBottom: 0xFF1E1B4B,
    railPillTop: 0xFF818CF8,
    railPillBottom: 0xFF4F46E5,
    railText: 0xFFE0E7FF,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFE0E7FF,
    useNeumorph: true,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Volt 270° Sphere',
    subtitle: '#18C729 emerald -> #FEF500 volt lime · 270° gradient sphere',
    styleKind: PosterStyleKind.purelyClean,
    tokenSetName: 'Cyber Lime Dark',
    canvasTop: 0xFF18C729,
    canvasBottom: 0xFFFEF500,
    accentPrimary: 0xFF18C729,
    accentSecondary: 0xFFFEF500,
    accentBadge: 0xFF0F7624,
    cardSurfaceTop: 0xF2FFFFFF,
    cardSurfaceBottom: 0xE6F7FEE7,
    cardBorder: 0xFF4ADE80,
    topLeftPillColors: [0xFF18C729, 0xFF0E9F1D],
    topRightPillColors: [0xFFFEF500, 0xFFD9F99D],
    topRightPillDarkText: true,
    kpiColors: [0xFFF7FEE7, 0xFFECFCCB, 0xFFDCFCE7, 0xFFFEF9C3],
    pedestalColor: 0xFF18C729,
    railTop: 0xFF14532D,
    railBottom: 0xFF0A2E18,
    railPillTop: 0xFFFEF500,
    railPillBottom: 0xFF84CC16,
    railText: 0xFFECFCCB,
    railActiveText: 0xFF0A2E18,
    workspaceSurface: 0xFAFFFFFF,
    workspaceBorder: 0xFF86EFAC,
    useNeumorph: true,
    fontFamily: 'SpaceGrotesk',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Neon Backlit Slate',
    subtitle:
        'Matte #1B2329 slate · Orange/Violet/Cyan ambient backlight pills',
    styleKind: PosterStyleKind.royalPurple,
    tokenSetName: 'Cyber Lime Dark',
    canvasTop: 0xFF1B2329,
    canvasBottom: 0xFF11171C,
    accentPrimary: 0xFFFF5A00,
    accentSecondary: 0xFF00E5FF,
    accentBadge: 0xFFA855F7,
    cardSurfaceTop: 0xFF263038,
    cardSurfaceBottom: 0xFF1E272E,
    cardBorder: 0xFF00E5FF,
    topLeftPillColors: [0xFFFF5A00, 0xFFA855F7],
    topRightPillColors: [0xFF00B8D9, 0xFF0E7490],
    topRightPillDarkText: false,
    kpiColors: [0xFF222C34, 0xFF252336, 0xFF1D2D34, 0xFF2C261F],
    pedestalColor: 0xFFFF5A00,
    railTop: 0xFF1D262D,
    railBottom: 0xFF0F1419,
    railPillTop: 0xFFFF5A00,
    railPillBottom: 0xFFA855F7,
    railText: 0xFFCBD5E1,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xFF1C252C,
    workspaceBorder: 0xFF334155,
    isDarkPassCard: true,
    frameColor: 0xFF334155,
    fontFamily: 'SpaceGrotesk',
    radiusDelta: 3.0,
  ),
  StudioDesignTheme(
    name: 'Tri-Portal Neon',
    subtitle: 'Obsidian #03040A · Purple / Cyan / Sunset neon rimmed capsules',
    styleKind: PosterStyleKind.royalPurple,
    tokenSetName: 'Cobalt Velvet',
    canvasTop: 0xFF03040A,
    canvasBottom: 0xFF090D1F,
    accentPrimary: 0xFFA855F7,
    accentSecondary: 0xFF00A8FF,
    accentBadge: 0xFFFF9E2C,
    cardSurfaceTop: 0xFF11162B,
    cardSurfaceBottom: 0xFF090D1C,
    cardBorder: 0xFFA855F7,
    topLeftPillColors: [0xFF6D28D9, 0xFFA855F7],
    topRightPillColors: [0xFF0077FF, 0xFFFF9E2C],
    topRightPillDarkText: false,
    kpiColors: [0xFF130F2D, 0xFF0B1F3A, 0xFF2B160B, 0xFF111827],
    pedestalColor: 0xFF00A8FF,
    railTop: 0xFF0B0F1F,
    railBottom: 0xFF03040A,
    railPillTop: 0xFFA855F7,
    railPillBottom: 0xFF00A8FF,
    railText: 0xFFE2E8F0,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xFF0B0F1E,
    workspaceBorder: 0xFF312E81,
    isDarkPassCard: true,
    frameColor: 0xFF6D28D9,
    fontFamily: 'Outfit',
    radiusDelta: 4.0,
  ),
  StudioDesignTheme(
    name: 'Sparcli Emerald Glass',
    subtitle: 'Silver #EAECEF studio · Glossy emerald orbs · Hairline pills',
    styleKind: PosterStyleKind.purelyClean,
    tokenSetName: 'Frost Mint Glass',
    canvasTop: 0xFFEAECEF,
    canvasBottom: 0xFFD4D8DF,
    accentPrimary: 0xFF2E7D12,
    accentSecondary: 0xFF76C718,
    accentBadge: 0xFF1B5E08,
    cardSurfaceTop: 0xFAFFFFFF,
    cardSurfaceBottom: 0xFFF3F6F1,
    cardBorder: 0xFF65A30D,
    topLeftPillColors: [0xFF2E7D12, 0xFF1B5E08],
    topRightPillColors: [0xFF76C718, 0xFF4D9E0E],
    topRightPillDarkText: true,
    kpiColors: [0xFFFFFFFF, 0xFFF7FEE7, 0xFFF0FDF4, 0xFFF1F5F9],
    pedestalColor: 0xFF2E7D12,
    railTop: 0xFF1A3A12,
    railBottom: 0xFF0D2009,
    railPillTop: 0xFF76C718,
    railPillBottom: 0xFF2E7D12,
    railText: 0xFFE2F5D8,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xFFFFFFFF,
    workspaceBorder: 0xFFCBD5E1,
    useNeumorph: true,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 1.0,
  ),
  StudioDesignTheme(
    name: 'Velvet Burgundy Gold',
    subtitle: 'Deep wine #2A050A -> #680B18 · Champagne gold #E8C688 serif',
    styleKind: PosterStyleKind.royalPurple,
    tokenSetName: 'Cobalt Velvet',
    canvasTop: 0xFF1A0306,
    canvasBottom: 0xFF5A0B16,
    accentPrimary: 0xFFE8C688,
    accentSecondary: 0xFFC89B5B,
    accentBadge: 0xFF9F1239,
    cardSurfaceTop: 0xFF3E0810,
    cardSurfaceBottom: 0xFF240409,
    cardBorder: 0xFFC89B5B,
    topLeftPillColors: [0xFF881337, 0xFF4C0519],
    topRightPillColors: [0xFFE8C688, 0xFFB48446],
    topRightPillDarkText: true,
    kpiColors: [0xFF380810, 0xFF4A0A14, 0xFF2E060D, 0xFF3D0C14],
    pedestalColor: 0xFFE8C688,
    railTop: 0xFF28040A,
    railBottom: 0xFF120205,
    railPillTop: 0xFFF6D99F,
    railPillBottom: 0xFFB48446,
    railText: 0xFFF3E2C2,
    railActiveText: 0xFF240409,
    workspaceSurface: 0xFF2B050B,
    workspaceBorder: 0xFFC89B5B,
    isDarkPassCard: true,
    frameColor: 0xFFC89B5B,
    fontFamily: 'serif',
    radiusDelta: 0.0,
  ),
  ...kShadeCollectionThemes,
  StudioDesignTheme(
    name: 'Training Floor Graphite',
    subtitle: 'Graphite equipment · Chalk type · Electric-lime training signal',
    styleKind: PosterStyleKind.matteSlateGlow,
    tokenSetName: 'Cyber Lime Dark',
    canvasTop: 0xFF151A1E,
    canvasBottom: 0xFF20272B,
    accentPrimary: 0xFFB7E445,
    accentSecondary: 0xFF9DA9A2,
    accentBadge: 0xFFB7E445,
    cardSurfaceTop: 0xFF242B30,
    cardSurfaceBottom: 0xFF1D2428,
    cardBorder: 0xFF414A4F,
    topLeftPillColors: [0xFF353E42, 0xFF252D31],
    topRightPillColors: [0xFFB7E445, 0xFF9FCA35],
    topRightPillDarkText: true,
    kpiColors: [0xFF293136, 0xFF272F33, 0xFF2B3236, 0xFF283035],
    pedestalColor: 0xFFB7E445,
    railTop: 0xFF171C20,
    railBottom: 0xFF20272B,
    railPillTop: 0xFFB7E445,
    railPillBottom: 0xFF9FCA35,
    railText: 0xFFD5DCD7,
    railActiveText: 0xFF17200D,
    workspaceSurface: 0xF222292D,
    workspaceBorder: 0xFF414A4F,
    isDarkPassCard: true,
    isDarkKpiCard: true,
    surfaceStyle: StudioSurfaceStyle.skeuoMatte,
    borderStyle: StudioBorderStyle.solid,
    textEffectMode: StudioTextEffectMode.flat,
    rimGlowIntensity: 0.16,
    glossSheenIntensity: 0.08,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 0.0,
  ),
  StudioDesignTheme(
    name: 'Neon Leather Cyber',
    subtitle: 'Dark pebbled slate · Neon ribbon sweep · Multi-glow glass cards',
    styleKind: PosterStyleKind.neonLeatherRibbon,
    tokenSetName: 'Neon Iron',
    canvasTop: 0xFF0B0E14,
    canvasBottom: 0xFF141A22,
    accentPrimary: 0xFF16E14A,
    accentSecondary: 0xFF00B8FF,
    accentBadge: 0xFF7D2AE8,
    cardSurfaceTop: 0xFF161D28,
    cardSurfaceBottom: 0xFF0E141D,
    cardBorder: 0x6BFFFFFF,
    topLeftPillColors: [0x000E1B2E, 0x000B1422],
    topRightPillColors: [0x00112A22, 0x000B1822],
    topRightPillDarkText: false,
    kpiColors: [0xFF330A20, 0xFF082714, 0xFF081C38, 0xFF082716],
    pedestalColor: 0xFF18E24B,
    railTop: 0xFF10151D,
    railBottom: 0xFF18202B,
    railPillTop: 0xFF18E24B,
    railPillBottom: 0xFF059669,
    railText: 0xFFE2E8F0,
    railActiveText: 0xFF061B0D,
    workspaceSurface: 0xF0121822,
    workspaceBorder: 0x66FFFFFF,
    isDarkPassCard: true,
    isDarkKpiCard: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    textEffectMode: StudioTextEffectMode.flat,
    rimGlowIntensity: 0.72,
    glossSheenIntensity: 0.40,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 1.0,
  ),
  StudioDesignTheme(
    name: 'Neon Iron',
    subtitle:
        'Dark iron obsidian · Electric lime check-in · High-contrast chrome',
    styleKind: PosterStyleKind.neonLeatherRibbon,
    tokenSetName: 'Neon Iron',
    canvasTop: 0xFF0B0E14,
    canvasBottom: 0xFF131922,
    accentPrimary: 0xFFA3E635,
    accentSecondary: 0xFF22C55E,
    accentBadge: 0xFF38BDF8,
    cardSurfaceTop: 0xFF151C26,
    cardSurfaceBottom: 0xFF0E141C,
    cardBorder: 0xFF334155,
    topLeftPillColors: [0xFF1F2937, 0xFF111827],
    topRightPillColors: [0xFFA3E635, 0xFF65A30D],
    topRightPillDarkText: true,
    kpiColors: [0xFF1E293B, 0xFF112A22, 0xFF162338, 0xFF152922],
    pedestalColor: 0xFFA3E635,
    railTop: 0xFF111827,
    railBottom: 0xFF1A2230,
    railPillTop: 0xFFA3E635,
    railPillBottom: 0xFF22C55E,
    railText: 0xFFE2E8F0,
    railActiveText: 0xFF0B1406,
    workspaceSurface: 0xF2111827,
    workspaceBorder: 0xFF334155,
    isDarkPassCard: true,
    isDarkKpiCard: true,
    surfaceStyle: StudioSurfaceStyle.skeuoMatte,
    borderStyle: StudioBorderStyle.solid,
    textEffectMode: StudioTextEffectMode.flat,
    rimGlowIntensity: 0.24,
    glossSheenIntensity: 0.14,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 1.0,
  ),
  StudioDesignTheme(
    name: 'Frosted Crystal Obsidian',
    subtitle:
        'Full-dashboard optical frost glass · Translucent plates · Vivid ambient depth',
    styleKind: PosterStyleKind.cosmicNeonGlass,
    tokenSetName: 'Cosmic Neon Glass',
    canvasTop: 0xFF0A1228,
    canvasBottom: 0xFF171033,
    accentPrimary: 0xFF38BDF8,
    accentSecondary: 0xFFA855F7,
    accentBadge: 0xFF22C55E,
    cardSurfaceTop: 0x661E3A5F,
    cardSurfaceBottom: 0x52172554,
    cardBorder: 0x9EBAE6FD,
    topLeftPillColors: [0x660284C7, 0x771D4ED8],
    topRightPillColors: [0x666D28D9, 0x660369A1],
    topRightPillDarkText: false,
    kpiColors: [0x66271645, 0x660E2A4D, 0x66133554, 0x660A362C],
    pedestalColor: 0xFF38BDF8,
    railTop: 0x88101E38,
    railBottom: 0x991E1B4B,
    railPillTop: 0xFF38BDF8,
    railPillBottom: 0xFF6366F1,
    railText: 0xFFE0F2FE,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xA8111D38,
    workspaceBorder: 0x88BAE6FD,
    isDarkPassCard: true,
    isDarkKpiCard: true,
    useNeumorph: true,
    useSCurve: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    textEffectMode: StudioTextEffectMode.flat,
    rimGlowIntensity: 0.92,
    glossSheenIntensity: 0.72,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Icy Smoke Frosted Glass',
    subtitle:
        'Smoked frost glass panels · Specular hairline rim · Clean sapphire bokeh',
    styleKind: PosterStyleKind.cosmicNeonGlass,
    tokenSetName: 'Cosmic Neon Glass',
    canvasTop: 0xFF0E1726,
    canvasBottom: 0xFF1A2238,
    accentPrimary: 0xFF7DD3FC,
    accentSecondary: 0xFF34D399,
    accentBadge: 0xFF0EA5E9,
    cardSurfaceTop: 0x73334155,
    cardSurfaceBottom: 0x5E1E293B,
    cardBorder: 0xA6E2E8F0,
    topLeftPillColors: [0x6B0F766E, 0x6B0369A1],
    topRightPillColors: [0x6B1E40AF, 0x6B334155],
    topRightPillDarkText: false,
    kpiColors: [0x6E2A3447, 0x6E1B3A4B, 0x6E1E3A5F, 0x6E173B34],
    pedestalColor: 0xFF7DD3FC,
    railTop: 0x991E293B,
    railBottom: 0xAA0F172A,
    railPillTop: 0xFF38BDF8,
    railPillBottom: 0xFF10B981,
    railText: 0xFFF1F5F9,
    railActiveText: 0xFF0F172A,
    workspaceSurface: 0xB81E293B,
    workspaceBorder: 0x80CBD5E1,
    isDarkPassCard: true,
    isDarkKpiCard: true,
    useNeumorph: true,
    useSCurve: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    textEffectMode: StudioTextEffectMode.flat,
    rimGlowIntensity: 0.78,
    glossSheenIntensity: 0.68,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Aurora Tinted Frost',
    subtitle:
        'Luminous frosted pearl glass · Sky/Lavender mesh · High-contrast ink',
    styleKind: PosterStyleKind.neumorphIce,
    tokenSetName: 'Neumorph Ice Blue',
    canvasTop: 0xFFD2E8FF,
    canvasBottom: 0xFFE9DEFF,
    accentPrimary: 0xFF2563EB,
    accentSecondary: 0xFF7C3AED,
    accentBadge: 0xFF059669,
    cardSurfaceTop: 0xADFFFFFF,
    cardSurfaceBottom: 0x88EBF4FF,
    cardBorder: 0xEBFFFFFF,
    topLeftPillColors: [0xD9312E81, 0xD91D4ED8],
    topRightPillColors: [0xCCFFFFFF, 0xCCE0F2FE],
    topRightPillDarkText: true,
    kpiColors: [0xB8FFFFFF, 0xB8EFF6FF, 0xB8F5F3FF, 0xB8ECFDF5],
    pedestalColor: 0xFF2563EB,
    railTop: 0xCCE0E7FF,
    railBottom: 0xCCF3E8FF,
    railPillTop: 0xFF2563EB,
    railPillBottom: 0xFF7C3AED,
    railText: 0xFF1E293B,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xB8FFFFFF,
    workspaceBorder: 0xE6FFFFFF,
    isDarkPassCard: false,
    isDarkKpiCard: false,
    useNeumorph: true,
    useSCurve: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    textEffectMode: StudioTextEffectMode.flat,
    rimGlowIntensity: 0.85,
    glossSheenIntensity: 0.78,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 3.0,
  ),
  StudioDesignTheme(
    name: 'Crystal Liquid Glass',
    subtitle:
        'Whole-dashboard frosted liquid crystal · Translucent glass cards · Ambient bleed',
    styleKind: PosterStyleKind.pearlAuroraWave,
    tokenSetName: 'Crystal Liquid Glass',
    canvasTop: 0xFFBAE6FD,
    canvasBottom: 0xFFE9D5FF,
    accentPrimary: 0xFF2563EB,
    accentSecondary: 0xFF10B981,
    accentBadge: 0xFFF59E0B,
    cardSurfaceTop: 0x99FFFFFF,
    cardSurfaceBottom: 0x72F0F9FF,
    cardBorder: 0xF2FFFFFF,
    topLeftPillColors: [0x883B82F6, 0x886366F1],
    topRightPillColors: [0x8806B6D4, 0x8810B981],
    topRightPillDarkText: false,
    kpiColors: [0x88FFFFFF, 0x88EFF6FF, 0x88ECFDF5, 0x88F5F3FF],
    pedestalColor: 0xFF2563EB,
    railTop: 0x8CFFFFFF,
    railBottom: 0x8CE0F2FE,
    railPillTop: 0xFF2563EB,
    railPillBottom: 0xFF7C3AED,
    railText: 0xFF0F172A,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0x94FFFFFF,
    workspaceBorder: 0xF2FFFFFF,
    isDarkPassCard: false,
    isDarkKpiCard: false,
    useNeumorph: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    textEffectMode: StudioTextEffectMode.flat,
    rimGlowIntensity: 0.88,
    glossSheenIntensity: 0.82,
    fontFamily: 'Outfit',
    radiusDelta: 3.0,
  ),
  StudioDesignTheme(
    name: 'Smoked Prism Glass',
    subtitle:
        'Smoked glass obsidian cards · Neon prism bleed-through · Tunable frost opacity',
    styleKind: PosterStyleKind.cosmicNeonGlass,
    tokenSetName: 'Smoked Prism Glass',
    canvasTop: 0xFF0B1120,
    canvasBottom: 0xFF1E1B4B,
    accentPrimary: 0xFF22D3EE,
    accentSecondary: 0xFFA855F7,
    accentBadge: 0xFF39E75F,
    cardSurfaceTop: 0x5C0F172A,
    cardSurfaceBottom: 0x4A1E293B,
    cardBorder: 0x8FFFFFFF,
    topLeftPillColors: [0x660EA5E9, 0x667C3AED],
    topRightPillColors: [0x66059669, 0x660284C7],
    topRightPillDarkText: false,
    kpiColors: [0x591E293B, 0x59172554, 0x591E1B4B, 0x59064E3B],
    pedestalColor: 0xFF22D3EE,
    railTop: 0x660F172A,
    railBottom: 0x731E1B4B,
    railPillTop: 0xFF06B6D4,
    railPillBottom: 0xFF8B5CF6,
    railText: 0xFFF1F5F9,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0x7A0F172A,
    workspaceBorder: 0x80FFFFFF,
    isDarkPassCard: true,
    isDarkKpiCard: true,
    useNeumorph: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    textEffectMode: StudioTextEffectMode.neonGlow,
    rimGlowIntensity: 0.90,
    glossSheenIntensity: 0.76,
    fontFamily: 'SpaceGrotesk',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Copperline Gym Obsidian',
    subtitle:
        'Obsidian charcoal #0F0B0A · Warm copper apricot #E8B48A · Glass rim',
    styleKind: PosterStyleKind.matteSlateGlow,
    tokenSetName: 'Neon Iron',
    canvasTop: 0xFF0F0B0A,
    canvasBottom: 0xFF1B1410,
    accentPrimary: 0xFFE8B48A,
    accentSecondary: 0xFFC88A5B,
    accentBadge: 0xFFE8B48A,
    cardSurfaceTop: 0xCC1E1612,
    cardSurfaceBottom: 0xB8140F0C,
    cardBorder: 0x66E8B48A,
    topLeftPillColors: [0xFF281D17, 0xFF19120E],
    topRightPillColors: [0xFFE8B48A, 0xFFC88A5B],
    topRightPillDarkText: true,
    kpiColors: [0xCC1C1410, 0xCC241913, 0xCC191310, 0xCC211712],
    pedestalColor: 0xFFE8B48A,
    railTop: 0xE6140E0C,
    railBottom: 0xF20D0908,
    railPillTop: 0xFFE8B48A,
    railPillBottom: 0xFFC88A5B,
    railText: 0xFFF5EAE0,
    railActiveText: 0xFF170F0A,
    workspaceSurface: 0xEA17110E,
    workspaceBorder: 0x66E8B48A,
    isDarkPassCard: true,
    isDarkKpiCard: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    textEffectMode: StudioTextEffectMode.flat,
    rimGlowIntensity: 0.78,
    glossSheenIntensity: 0.42,
    fontFamily: 'SpaceGrotesk',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Liquid-Glass Emerald Rim',
    subtitle:
        'Deep slate-sea #061B1E · Emerald #10B981 · Luminous liquid glass rim',
    styleKind: PosterStyleKind.liquidGlassKit,
    tokenSetName: 'Cosmic Neon Glass',
    canvasTop: 0xFF061B1E,
    canvasBottom: 0xFF0B272B,
    accentPrimary: 0xFF10B981,
    accentSecondary: 0xFF34D399,
    accentBadge: 0xFF10B981,
    cardSurfaceTop: 0x880B292E,
    cardSurfaceBottom: 0x72071F23,
    cardBorder: 0x8010B981,
    topLeftPillColors: [0x990D343A, 0x99072024],
    topRightPillColors: [0xFF10B981, 0xFF059669],
    topRightPillDarkText: true,
    kpiColors: [0x800B2A2F, 0x80082529, 0x800C2E33, 0x80072226],
    pedestalColor: 0xFF10B981,
    railTop: 0xCC071E22,
    railBottom: 0xE6041417,
    railPillTop: 0xFF34D399,
    railPillBottom: 0xFF059669,
    railText: 0xFFD1FAE5,
    railActiveText: 0xFF031A14,
    workspaceSurface: 0xD9082125,
    workspaceBorder: 0x7310B981,
    isDarkPassCard: true,
    isDarkKpiCard: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    textEffectMode: StudioTextEffectMode.flat,
    rimGlowIntensity: 0.88,
    glossSheenIntensity: 0.62,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 3.0,
  ),
  StudioDesignTheme(
    name: 'Editorial Bone Couture',
    subtitle:
        'Warm editorial paper #F4F1EA · Deep forest #1B4332 · Crisp hairline',
    styleKind: PosterStyleKind.purelyClean,
    tokenSetName: 'Clean White',
    canvasTop: 0xFFF4F1EA,
    canvasBottom: 0xFFEDE7DB,
    accentPrimary: 0xFF1B4332,
    accentSecondary: 0xFF2D6A4F,
    accentBadge: 0xFF1B4332,
    cardSurfaceTop: 0xFFFCFBF7,
    cardSurfaceBottom: 0xFFF5F1E8,
    cardBorder: 0xFFD6CFC2,
    topLeftPillColors: [0xFF1B4332, 0xFF122E22],
    topRightPillColors: [0xFF2D6A4F, 0xFF1B4332],
    topRightPillDarkText: false,
    kpiColors: [0xFFFCFBF7, 0xFFF7F4EC, 0xFFF2EEE4, 0xFFF8F5EE],
    pedestalColor: 0xFF1B4332,
    railTop: 0xFF1B4332,
    railBottom: 0xFF112A1F,
    railPillTop: 0xFF40916C,
    railPillBottom: 0xFF2D6A4F,
    railText: 0xFFEDE7DB,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xFFFCFBF7,
    workspaceBorder: 0xFFD6CFC2,
    isDarkPassCard: false,
    isDarkKpiCard: false,
    surfaceStyle: StudioSurfaceStyle.auto,
    borderStyle: StudioBorderStyle.solid,
    textEffectMode: StudioTextEffectMode.flat,
    rimGlowIntensity: 0.12,
    glossSheenIntensity: 0.10,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 0.0,
  ),
  StudioDesignTheme(
    name: 'Cyber Bento Electric Lime',
    subtitle:
        'Obsidian slate #0B0E14 · Electric lime #B6FF2B · Bento glass rim',
    styleKind: PosterStyleKind.cosmicNeonGlass,
    tokenSetName: 'Cyber Lime Dark',
    canvasTop: 0xFF0B0E14,
    canvasBottom: 0xFF141B29,
    accentPrimary: 0xFFB6FF2B,
    accentSecondary: 0xFF38BDF8,
    accentBadge: 0xFFB6FF2B,
    cardSurfaceTop: 0xBF151C2B,
    cardSurfaceBottom: 0xA60F1521,
    cardBorder: 0x73B6FF2B,
    topLeftPillColors: [0xFF1B2436, 0xFF111827],
    topRightPillColors: [0xFFB6FF2B, 0xFF84CC16],
    topRightPillDarkText: true,
    kpiColors: [0xBF141B2A, 0xBF122026, 0xBF161D2E, 0xBF142124],
    pedestalColor: 0xFFB6FF2B,
    railTop: 0xE60E131D,
    railBottom: 0xF2090D14,
    railPillTop: 0xFFB6FF2B,
    railPillBottom: 0xFF84CC16,
    railText: 0xFFE2E8F0,
    railActiveText: 0xFF0B1204,
    workspaceSurface: 0xE6101623,
    workspaceBorder: 0x66B6FF2B,
    isDarkPassCard: true,
    isDarkKpiCard: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    textEffectMode: StudioTextEffectMode.flat,
    rimGlowIntensity: 0.86,
    glossSheenIntensity: 0.50,
    fontFamily: 'SpaceGrotesk',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Prism Chrome Aura',
    subtitle:
        'Fluid violet-ice wave · Glossy prism PassFrame · Liquid pink-cyan chrome rims',
    styleKind: PosterStyleKind.cosmicNeonGlass,
    tokenSetName: 'Cosmic Neon Glass',
    canvasTop: 0xFFF472B6,
    canvasBottom: 0xFFEFF6FF,
    accentPrimary: 0xFFA855F7,
    accentSecondary: 0xFF38BDF8,
    accentBadge: 0xFFEC4899,
    cardSurfaceTop: 0xD9E0F2FE,
    cardSurfaceBottom: 0xD9FCE7F3,
    cardBorder: 0xFFF472B6,
    topLeftPillColors: [0xD967E8F9, 0xD9A5F3FC],
    topRightPillColors: [0xD9C084FC, 0xD9F9A8D4],
    topRightPillDarkText: true,
    kpiColors: [0xD9FCE7F3, 0xD9E0F2FE, 0xD9F3E8FF, 0xD9DBEAFE],
    pedestalColor: 0xFFA855F7,
    railTop: 0xEEA855F7,
    railBottom: 0xEE38BDF8,
    railPillTop: 0xFFF472B6,
    railPillBottom: 0xFF38BDF8,
    railText: 0xFFFFFFFF,
    railActiveText: 0xFF0F172A,
    workspaceSurface: 0xEBEEF2FF,
    workspaceBorder: 0x99F472B6,
    isDarkPassCard: false,
    isDarkKpiCard: false,
    useNeumorph: true,
    useSCurve: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    textEffectMode: StudioTextEffectMode.flat,
    rimGlowIntensity: 0.88,
    glossSheenIntensity: 0.72,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Crystal Suitcase Glass',
    subtitle:
        'Image 1 vibe · Cool mist #A4B6BE · Double-rim crystal acrylic vertical rail & cards',
    styleKind: PosterStyleKind.waterDropGlass,
    tokenSetName: 'Cosmic Neon Glass',
    canvasTop: 0xFF9EB1B9,
    canvasBottom: 0xFFCFDADF,
    accentPrimary: 0xFF0E7490,
    accentSecondary: 0xFF38BDF8,
    accentBadge: 0xFF0284C7,
    cardSurfaceTop: 0xD4E8F5FA,
    cardSurfaceBottom: 0xB8C8DFE8,
    cardBorder: 0xF0FFFFFF,
    topLeftPillColors: [0xD9D4EFF7, 0xCC9FD5E6],
    topRightPillColors: [0xD9BAE6FD, 0xCC7DD3FC],
    topRightPillDarkText: true,
    kpiColors: [0xD4E2F3F9, 0xD4D4ECF5, 0xD4DCF1F8, 0xD4CBE7F2],
    pedestalColor: 0xFF0284C7,
    railTop: 0xCCF0F9FF,
    railBottom: 0xC4B8DAE8,
    railPillTop: 0xFF0284C7,
    railPillBottom: 0xFF0E7490,
    railText: 0xFF0F172A,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xE6E4F2F7,
    workspaceBorder: 0xF5FFFFFF,
    isDarkPassCard: false,
    isDarkKpiCard: false,
    useNeumorph: true,
    useSCurve: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    textEffectMode: StudioTextEffectMode.flat,
    rimGlowIntensity: 0.94,
    glossSheenIntensity: 0.86,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Smitton Electric Wire',
    subtitle:
        'Image 2 vibe · Studio white #F4F7FA · Electric cyan pill with 3D USB-C cable wrap',
    styleKind: PosterStyleKind.twinGlossPlates,
    tokenSetName: 'Emerald Pearl',
    canvasTop: 0xFFF4F7FA,
    canvasBottom: 0xFFE5ECF2,
    accentPrimary: 0xFF0284C7,
    accentSecondary: 0xFF0EA5E9,
    accentBadge: 0xFFF97316,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFF1F5F9,
    cardBorder: 0xFFCBD5E1,
    topLeftPillColors: [0xFFFFFFFF, 0xFFEFF6FF],
    topRightPillColors: [0xFF0284C7, 0xFF0369A1],
    topRightPillDarkText: false,
    kpiColors: [0xFFFFFFFF, 0xFFF0F9FF, 0xFFFFFFFF, 0xFFF8FAFC],
    pedestalColor: 0xFF0284C7,
    railTop: 0xF2F8FAFC,
    railBottom: 0xEAE2E8F0,
    railPillTop: 0xFF0284C7,
    railPillBottom: 0xFF0369A1,
    railText: 0xFF0F172A,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xF5FFFFFF,
    workspaceBorder: 0xFFCBD5E1,
    isDarkPassCard: false,
    isDarkKpiCard: false,
    foregroundAsset:
        'assets/material_pack/inbox/PulseVault/shared_vault/smitton_cable_wrap_cutout.png',
    surfaceStyle: StudioSurfaceStyle.glossPlate,
    borderStyle: StudioBorderStyle.solid,
    textEffectMode: StudioTextEffectMode.flat,
    rimGlowIntensity: 0.36,
    glossSheenIntensity: 0.28,
    fontFamily: 'SpaceGrotesk',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Balance Boost Lime-Indigo',
    subtitle:
        'Image 3 vibe · Royal indigo #2B1867 · Acid lime #DDF838 pills & 45deg studio shadows',
    styleKind: PosterStyleKind.royalPurple,
    tokenSetName: 'Cosmic Neon Glass',
    canvasTop: 0xFF2B1867,
    canvasBottom: 0xFF45279C,
    accentPrimary: 0xFFDDF838,
    accentSecondary: 0xFFA78BFA,
    accentBadge: 0xFFDDF838,
    cardSurfaceTop: 0xFFF5F3FF,
    cardSurfaceBottom: 0xFFEDE9FE,
    cardBorder: 0xFFDDF838,
    topLeftPillColors: [0xFF3B1E8A, 0xFF2B1867],
    topRightPillColors: [0xFFDDF838, 0xFFC5EA18],
    topRightPillDarkText: true,
    kpiColors: [0xFF3B1E8A, 0xFFF5F3FF, 0xFF43238E, 0xFFEDE9FE],
    pedestalColor: 0xFFDDF838,
    railTop: 0xEE2B1867,
    railBottom: 0xEE45279C,
    railPillTop: 0xFFDDF838,
    railPillBottom: 0xFFBEF264,
    railText: 0xFFF5F3FF,
    railActiveText: 0xFF1E1046,
    workspaceSurface: 0xF22B1867,
    workspaceBorder: 0xFFDDF838,
    isDarkPassCard: false,
    isDarkKpiCard: false,
    foregroundAsset:
        'assets/material_pack/inbox/PulseVault/shared_vault/balance_purple_jar_cutout.png',
    surfaceStyle: StudioSurfaceStyle.glossPlate,
    borderStyle: StudioBorderStyle.solid,
    textEffectMode: StudioTextEffectMode.flat,
    rimGlowIntensity: 0.62,
    glossSheenIntensity: 0.24,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Ocean Capsule Liquid',
    subtitle:
        'Image 4 vibe · Deep oceanic teal #1D343E · Domed optical capsule glass highlights',
    styleKind: PosterStyleKind.liquidGlassKit,
    tokenSetName: 'Cosmic Neon Glass',
    canvasTop: 0xFF1D343E,
    canvasBottom: 0xFF0E232C,
    accentPrimary: 0xFF38BDF8,
    accentSecondary: 0xFF0E7490,
    accentBadge: 0xFFF97316,
    cardSurfaceTop: 0xCC13323F,
    cardSurfaceBottom: 0xBF0B202A,
    cardBorder: 0x997DD3FC,
    topLeftPillColors: [0xCC0E7490, 0xCC155E75],
    topRightPillColors: [0xCC0284C7, 0xCC0369A1],
    topRightPillDarkText: false,
    kpiColors: [0xCC11303C, 0xCC0D2936, 0xCC133745, 0xCC0E2A36],
    pedestalColor: 0xFF38BDF8,
    railTop: 0xD9102A36,
    railBottom: 0xE60B1E28,
    railPillTop: 0xFF38BDF8,
    railPillBottom: 0xFF0284C7,
    railText: 0xFFE0F2FE,
    railActiveText: 0xFF082F49,
    workspaceSurface: 0xE0102A36,
    workspaceBorder: 0x887DD3FC,
    isDarkPassCard: true,
    isDarkKpiCard: true,
    useNeumorph: true,
    useSCurve: true,
    foregroundAsset:
        'assets/material_pack/inbox/PulseVault/shared_vault/ocean_glass_capsule.png',
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    textEffectMode: StudioTextEffectMode.flat,
    rimGlowIntensity: 0.90,
    glossSheenIntensity: 0.84,
    fontFamily: 'SpaceGrotesk',
    radiusDelta: 3.0,
  ),
  StudioDesignTheme(
    name: 'Prism Wire Fusion',
    subtitle:
        'Fusion 1 · Molded crystal glass rail + Electric cyan USB-C wrapped promo plate',
    styleKind: PosterStyleKind.waterDropGlass,
    tokenSetName: 'Cosmic Neon Glass',
    canvasTop: 0xFFDCE7EE,
    canvasBottom: 0xFFF5F8FA,
    accentPrimary: 0xFF0284C7,
    accentSecondary: 0xFFA855F7,
    accentBadge: 0xFF38BDF8,
    cardSurfaceTop: 0xDCF0F9FF,
    cardSurfaceBottom: 0xCCE2EFFE,
    cardBorder: 0xF0FFFFFF,
    topLeftPillColors: [0xD9BAE6FD, 0xD9DDD6FE],
    topRightPillColors: [0xFF0284C7, 0xFF0EA5E9],
    topRightPillDarkText: false,
    kpiColors: [0xDCF0F9FF, 0xDCE0F2FE, 0xDCF5F3FF, 0xDCECEFFE],
    pedestalColor: 0xFF0284C7,
    railTop: 0xD9E8F4FA,
    railBottom: 0xCCE0F2FE,
    railPillTop: 0xFF0284C7,
    railPillBottom: 0xFF6D28D9,
    railText: 0xFF0F172A,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xE6EFF6FF,
    workspaceBorder: 0xF2FFFFFF,
    isDarkPassCard: false,
    isDarkKpiCard: false,
    useNeumorph: true,
    useSCurve: true,
    foregroundAsset:
        'assets/material_pack/inbox/PulseVault/shared_vault/smitton_cable_wrap_cutout.png',
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    textEffectMode: StudioTextEffectMode.flat,
    rimGlowIntensity: 0.92,
    glossSheenIntensity: 0.80,
    fontFamily: 'SpaceGrotesk',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Indigo Crystal Bento',
    subtitle:
        'Fusion 2 · Royal indigo & acid lime bento framed inside crystal double-rim glass',
    styleKind: PosterStyleKind.cosmicNeonGlass,
    tokenSetName: 'Cosmic Neon Glass',
    canvasTop: 0xFF1F1646,
    canvasBottom: 0xFF35247A,
    accentPrimary: 0xFFDDF838,
    accentSecondary: 0xFF38BDF8,
    accentBadge: 0xFFDDF838,
    cardSurfaceTop: 0xD9301F6B,
    cardSurfaceBottom: 0xCC211450,
    cardBorder: 0xB3BAE6FD,
    topLeftPillColors: [0xD93B258A, 0xD927175C],
    topRightPillColors: [0xFFDDF838, 0xFF38BDF8],
    topRightPillDarkText: true,
    kpiColors: [0xD42A1B61, 0xD41D2D59, 0xD42E1B6A, 0xD419354F],
    pedestalColor: 0xFFDDF838,
    railTop: 0xD926185B,
    railBottom: 0xE61A1142,
    railPillTop: 0xFFDDF838,
    railPillBottom: 0xFF38BDF8,
    railText: 0xFFF5F3FF,
    railActiveText: 0xFF160B36,
    workspaceSurface: 0xDE22164D,
    workspaceBorder: 0x99BAE6FD,
    isDarkPassCard: true,
    isDarkKpiCard: true,
    useNeumorph: true,
    useSCurve: true,
    foregroundAsset:
        'assets/material_pack/inbox/PulseVault/shared_vault/balance_purple_jar_cutout.png',
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    textEffectMode: StudioTextEffectMode.flat,
    rimGlowIntensity: 0.90,
    glossSheenIntensity: 0.78,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Golden Attendance Glow',
    subtitle:
        'Ref Quartet 1 · Warm amber sunshine glass · Emerald attendance pills & gold trend',
    styleKind: PosterStyleKind.neumorphIce,
    tokenSetName: 'Gold Luxe',
    canvasTop: 0xFFFFFBEB,
    canvasBottom: 0xFFFDE68A,
    accentPrimary: 0xFFF59E0B,
    accentSecondary: 0xFF16A34A,
    accentBadge: 0xFFEA580C,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFFFFBEB,
    cardBorder: 0xFFFCD34D,
    topLeftPillColors: [0xFFFACC15, 0xFFF59E0B],
    topRightPillColors: [0xFFFEF3C7, 0xFFFDE68A],
    topRightPillDarkText: true,
    kpiColors: [0xFFFFF7D6, 0xFFEFF6FF, 0xFFECFDF5, 0xFFF5F3FF],
    pedestalColor: 0xFFF59E0B,
    railTop: 0xFFFFFBEB,
    railBottom: 0xFFFEF3C7,
    railPillTop: 0xFFFACC15,
    railPillBottom: 0xFFF59E0B,
    railText: 0xFF334155,
    railActiveText: 0xFF1E293B,
    workspaceSurface: 0xF5FFFDF5,
    workspaceBorder: 0xFFFCD34D,
    useNeumorph: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Sky Cobalt Analytics',
    subtitle:
        'Ref Quartet 2 · Luminous ice-blue gradient · Royal cobalt pill & emerald trend line',
    styleKind: PosterStyleKind.neumorphIce,
    tokenSetName: 'Neumorph Ice',
    canvasTop: 0xFFEFF6FF,
    canvasBottom: 0xFFBFDBFE,
    accentPrimary: 0xFF2563EB,
    accentSecondary: 0xFF10B981,
    accentBadge: 0xFF1D4ED8,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFF0F9FF,
    cardBorder: 0xFF93C5FD,
    topLeftPillColors: [0xFF3B82F6, 0xFF1D4ED8],
    topRightPillColors: [0xFFE0F2FE, 0xFFBAE6FD],
    topRightPillDarkText: true,
    kpiColors: [0xFFFFFBEB, 0xFFE0F2FE, 0xFFECFDF5, 0xFFF5F3FF],
    pedestalColor: 0xFF2563EB,
    railTop: 0xFFEFF6FF,
    railBottom: 0xFFDBEAFE,
    railPillTop: 0xFF2563EB,
    railPillBottom: 0xFF1D4ED8,
    railText: 0xFF1E3A8A,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xF2F8FBFF,
    workspaceBorder: 0xFF93C5FD,
    useNeumorph: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Mint Emerald Payment',
    subtitle:
        'Ref Payment · Translucent mint frost · Vivid emerald CTA & warm amber pending chip',
    styleKind: PosterStyleKind.emeraldPearl,
    tokenSetName: 'Emerald Pearl',
    canvasTop: 0xFFECFDF5,
    canvasBottom: 0xFFA7F3D0,
    accentPrimary: 0xFF0B9F4B,
    accentSecondary: 0xFFF59E0B,
    accentBadge: 0xFF16A34A,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFF0FDF4,
    cardBorder: 0xFF6EE7B7,
    topLeftPillColors: [0xFF22C55E, 0xFF0B9F4B],
    topRightPillColors: [0xFFD1FAE5, 0xFFA7F3D0],
    topRightPillDarkText: true,
    kpiColors: [0xFFECFDF5, 0xFFEFF6FF, 0xFFFFFBEB, 0xFFF5F3FF],
    pedestalColor: 0xFF10B981,
    railTop: 0xFFECFDF5,
    railBottom: 0xFFD1FAE5,
    railPillTop: 0xFF22C55E,
    railPillBottom: 0xFF0B9F4B,
    railText: 0xFF065F46,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xF5F4FFF9,
    workspaceBorder: 0xFF6EE7B7,
    useNeumorph: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Violet Transformation Pro',
    subtitle:
        'Ref Quartet 4 · Royal lavender mist · Electric purple PRO badge & rose/emerald metrics',
    styleKind: PosterStyleKind.purelyClean,
    tokenSetName: 'Royal Purple',
    canvasTop: 0xFFF5F3FF,
    canvasBottom: 0xFFDDD6FE,
    accentPrimary: 0xFF7C3AED,
    accentSecondary: 0xFFEC4899,
    accentBadge: 0xFF9333EA,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFFAF5FF,
    cardBorder: 0xFFC4B5FD,
    topLeftPillColors: [0xFF9333EA, 0xFF6D28D9],
    topRightPillColors: [0xFFF3E8FF, 0xFFE9D5FF],
    topRightPillDarkText: true,
    kpiColors: [0xFFFFFBEB, 0xFFEFF6FF, 0xFFECFDF5, 0xFFF3E8FF],
    pedestalColor: 0xFF7C3AED,
    railTop: 0xFFF5F3FF,
    railBottom: 0xFFEDE9FE,
    railPillTop: 0xFF9333EA,
    railPillBottom: 0xFF6D28D9,
    railText: 0xFF3B0764,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xF5FBF9FF,
    workspaceBorder: 0xFFC4B5FD,
    useNeumorph: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.5,
  ),
  StudioDesignTheme(
    name: 'Ice Mint Analytics',
    subtitle:
        'Ref Workout Trio · Cool aqua-mint frost · Green curve, violet stable band & coral low alerts',
    styleKind: PosterStyleKind.neumorphIce,
    tokenSetName: 'Frost Mint Glass',
    canvasTop: 0xFFE6FBF7,
    canvasBottom: 0xFFD8F3EE,
    accentPrimary: 0xFF16A34A,
    accentSecondary: 0xFF7C3AED,
    accentBadge: 0xFFEF4444,
    cardSurfaceTop: 0xFFF8FFFE,
    cardSurfaceBottom: 0xFFECFDF5,
    cardBorder: 0xFF99F6E4,
    topLeftPillColors: [0xFF10B981, 0xFF059669],
    topRightPillColors: [0xFFCCFBF1, 0xFF99F6E4],
    topRightPillDarkText: true,
    kpiColors: [0xFFF0FDF4, 0xFFFEFCE8, 0xFFFFF1F2, 0xFFECFDF5],
    pedestalColor: 0xFF10B981,
    railTop: 0xFFF0FDFA,
    railBottom: 0xFFCCFBF1,
    railPillTop: 0xFF10B981,
    railPillBottom: 0xFF059669,
    railText: 0xFF134E4A,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xEBF4FFFC,
    workspaceBorder: 0xFFFFFFFF,
    useNeumorph: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Pearl Teal Intelligence',
    subtitle:
        'Ref Body Pro · Clinical pearl-mint glass · Emerald pro active bar, orange check-in & purple strength',
    styleKind: PosterStyleKind.emeraldPearl,
    tokenSetName: 'Emerald Pearl',
    canvasTop: 0xFFF0FDF9,
    canvasBottom: 0xFFE0F2FE,
    accentPrimary: 0xFF059669,
    accentSecondary: 0xFF7C3AED,
    accentBadge: 0xFFF97316,
    cardSurfaceTop: 0xFFFFFFFF,
    cardSurfaceBottom: 0xFFF8FAFC,
    cardBorder: 0xFFA7F3D0,
    topLeftPillColors: [0xFFF97316, 0xFFEA580C],
    topRightPillColors: [0xFFFFEDD5, 0xFFFED7AA],
    topRightPillDarkText: true,
    kpiColors: [0xFFECFDF5, 0xFFF5F3FF, 0xFFFFF7ED, 0xFFEFF6FF],
    pedestalColor: 0xFF059669,
    railTop: 0xFFFFFFFF,
    railBottom: 0xFFECFDF5,
    railPillTop: 0xFF16A34A,
    railPillBottom: 0xFF0D9488,
    railText: 0xFF0F172A,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xF5FFFFFF,
    workspaceBorder: 0xFFA7F3D0,
    useNeumorph: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
  StudioDesignTheme(
    name: 'Clinical Pearl Aqua Pro',
    subtitle: 'Ice-mint pearl glass · emerald, electric blue & royal purple',
    styleKind: PosterStyleKind.neumorphIce,
    tokenSetName: 'Clinical Pearl Aqua',
    canvasTop: 0xFFE9FBF8,
    canvasBottom: 0xFFE7ECFF,
    accentPrimary: 0xFF10B981,
    accentSecondary: 0xFF2563EB,
    accentBadge: 0xFF7C3AED,
    cardSurfaceTop: 0xFFFCFFFF,
    cardSurfaceBottom: 0xFFF0FAFC,
    cardBorder: 0xFFBDEFE8,
    topLeftPillColors: [0xFF10B981, 0xFF059669],
    topRightPillColors: [0xFFE0F7FA, 0xFFDBEAFE],
    topRightPillDarkText: true,
    kpiColors: [0xFFFFF1F5, 0xFFEFF6FF, 0xFFE8FBFC, 0xFFECFDF5],
    pedestalColor: 0xFF10B981,
    railTop: 0xFFF8FFFE,
    railBottom: 0xFFEAF7F7,
    railPillTop: 0xFF10B981,
    railPillBottom: 0xFF059669,
    railText: 0xFF475569,
    railActiveText: 0xFFFFFFFF,
    workspaceSurface: 0xDDFBFFFF,
    workspaceBorder: 0xCCBDEFE8,
    useNeumorph: true,
    surfaceStyle: StudioSurfaceStyle.glass,
    borderStyle: StudioBorderStyle.glassRim,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
  ),
];

/// Complete theme catalog used by Studio's scrollable visual-language tray.
/// The legacy [kBuiltinDesignThemes] list remains stable for shade/token APIs;
/// this merged view adds one selectable theme for every uploaded reference.
final kAllBuiltinDesignThemes = <StudioDesignTheme>[
  ...kBuiltinDesignThemes,
  ...kOwnerReferenceImageThemes,
  ...kOwner51VisualThemes,
];

/// Independent 4-edge directional rectangle clipper: any edge marked
/// `true` clips flush at that card border, while `false` lets overlapping
/// artwork/graphics bleed past only the chosen side(s) (e.g., Top + Left +
/// Right overflow with Bottom clipped).
class StudioPerEdgeClipper extends CustomClipper<Rect> {
  const StudioPerEdgeClipper({
    required this.clipTop,
    required this.clipRight,
    required this.clipBottom,
    required this.clipLeft,
  });

  final bool clipTop;
  final bool clipRight;
  final bool clipBottom;
  final bool clipLeft;

  @override
  Rect getClip(Size size) {
    const bleed = 4000.0;
    return Rect.fromLTRB(
      clipLeft ? 0.0 : -bleed,
      clipTop ? 0.0 : -bleed,
      size.width + (clipRight ? 0.0 : bleed),
      size.height + (clipBottom ? 0.0 : bleed),
    );
  }

  @override
  bool shouldReclip(covariant StudioPerEdgeClipper old) =>
      old.clipTop != clipTop ||
      old.clipRight != clipRight ||
      old.clipBottom != clipBottom ||
      old.clipLeft != clipLeft;
}
