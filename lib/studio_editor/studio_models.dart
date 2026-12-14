import 'package:flutter/material.dart';

/// Animation preset available per element in the visual debug studio.
enum DebugAnimType {
  none,
  pulse,
  floatY,
  slideX,
  popScale,
  fade,
  swing,
  breathe,
  shimmer,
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
    this.borderColorValue,
    this.bgColorValue,
    this.bgGradientValue,
    this.borderWidth,
    this.borderTop,
    this.borderRight,
    this.borderBottom,
    this.borderLeft,
    this.borderRadius,
    this.opacity = 1.0,
    this.hidden = false,
    this.locked = false,
    this.clipContent,
    this.zLayer = 0,
    this.imageSource,
    this.bgImageSource,
    this.bgImageFit = 0,
    this.bgOpacity = 1.0,
    this.bgScale = 1.0,
    this.bgDx = 0.0,
    this.bgDy = 0.0,
    this.bgInside = true,
    this.iconName,
    this.animType = DebugAnimType.none,
    this.animSpeed = 1.0,
    this.rotationDeg = 0.0,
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
    this.tapModule,
    this.fontFamily,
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
  final int? borderColorValue;
  final int? bgColorValue;

  /// Second gradient stop: when set together with [bgColorValue] the
  /// box paints a top→bottom gradient instead of the flat tint
  /// (owner b66: per-component colour combinations).
  final int? bgGradientValue;
  final double? borderWidth;

  /// Owner b75: per-side border widths (null = use [borderWidth]).
  /// Lets a border be reduced/thickened on ONE side only (e.g. the
  /// gold frame's left edge) without touching the other three.
  final double? borderTop;
  final double? borderRight;
  final double? borderBottom;
  final double? borderLeft;
  final double? borderRadius;
  final double opacity;
  final bool hidden;
  final bool locked;
  final bool?
  clipContent; // null = default, true = clip inside box, false = Clip.none
  final int zLayer; // -1 = behind, 0 = normal, 1 = front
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
  final String? iconName; // key in kStudioIcons
  final DebugAnimType animType;
  final double animSpeed;
  final double rotationDeg;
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

  /// Prototype link: dashboard module name this element navigates to
  /// when tapped in Tap (preview) mode. Null = no link.
  final String? tapModule;

  /// Optional font family override ('PlusJakartaSans', 'Roboto',
  /// 'serif', 'monospace'). Null = inherit the widget's own style.
  final String? fontFamily;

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
      borderColorValue == null &&
      bgColorValue == null &&
      bgGradientValue == null &&
      borderWidth == null &&
      borderTop == null &&
      borderRight == null &&
      borderBottom == null &&
      borderLeft == null &&
      borderRadius == null &&
      opacity == 1.0 &&
      !hidden &&
      !locked &&
      clipContent == null &&
      zLayer == 0 &&
      imageSource == null &&
      bgImageSource == null &&
      bgImageFit == 0 &&
      bgOpacity == 1.0 &&
      bgScale == 1.0 &&
      bgDx == 0.0 &&
      bgDy == 0.0 &&
      bgInside &&
      iconName == null &&
      animType == DebugAnimType.none &&
      animSpeed == 1.0 &&
      rotationDeg == 0.0 &&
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
      tapModule == null &&
      fontFamily == null;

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
    borderColorValue: source.borderColorValue,
    clearBorderColor: source.borderColorValue == null,
    bgColorValue: source.bgColorValue,
    clearBgColor: source.bgColorValue == null,
    bgGradientValue: source.bgGradientValue,
    clearBgGradient: source.bgGradientValue == null,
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
    opacity: source.opacity,
    animType: source.animType,
    animSpeed: source.animSpeed,
    rotationDeg: source.rotationDeg,
    shadowBlur: source.shadowBlur,
    shadowColorValue: source.shadowColorValue,
    clearShadowColor: source.shadowColorValue == null,
    pressScale: source.pressScale,
    blur: source.blur,
    imgScale: source.imgScale,
    imgDx: source.imgDx,
    imgDy: source.imgDy,
    tapModule: source.tapModule,
    fontFamily: source.fontFamily,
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
    int? borderColorValue,
    bool clearBorderColor = false,
    int? bgColorValue,
    bool clearBgColor = false,
    int? bgGradientValue,
    bool clearBgGradient = false,
    double? borderWidth,
    double? borderTop,
    double? borderRight,
    double? borderBottom,
    double? borderLeft,
    bool clearBorderSides = false,
    bool clearBorderWidth = false,
    double? borderRadius,
    bool clearBorderRadius = false,
    double? opacity,
    bool? hidden,
    bool? locked,
    bool? clipContent,
    bool clearClipContent = false,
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
    String? iconName,
    bool clearIconName = false,
    DebugAnimType? animType,
    double? animSpeed,
    double? rotationDeg,
    double? shadowBlur,
    int? shadowColorValue,
    bool clearShadowColor = false,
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
    String? tapModule,
    bool clearTapModule = false,
    String? fontFamily,
    bool clearFontFamily = false,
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
      borderColorValue: clearBorderColor
          ? null
          : (borderColorValue ?? this.borderColorValue),
      bgColorValue: clearBgColor ? null : (bgColorValue ?? this.bgColorValue),
      bgGradientValue: clearBgGradient
          ? null
          : (bgGradientValue ?? this.bgGradientValue),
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
      opacity: opacity ?? this.opacity,
      hidden: hidden ?? this.hidden,
      locked: locked ?? this.locked,
      clipContent: clearClipContent ? null : (clipContent ?? this.clipContent),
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
      iconName: clearIconName ? null : (iconName ?? this.iconName),
      animType: animType ?? this.animType,
      animSpeed: animSpeed ?? this.animSpeed,
      rotationDeg: rotationDeg ?? this.rotationDeg,
      shadowBlur: shadowBlur ?? this.shadowBlur,
      shadowColorValue: clearShadowColor
          ? null
          : (shadowColorValue ?? this.shadowColorValue),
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
      tapModule: clearTapModule ? null : (tapModule ?? this.tapModule),
      fontFamily: clearFontFamily ? null : (fontFamily ?? this.fontFamily),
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
    if (borderColorValue != null) 'borderColorValue': borderColorValue,
    if (bgColorValue != null) 'bgColorValue': bgColorValue,
    if (bgGradientValue != null) 'bgGradientValue': bgGradientValue,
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
    if (opacity != 1.0) 'opacity': double.parse(opacity.toStringAsFixed(2)),
    if (hidden) 'hidden': true,
    if (locked) 'locked': true,
    if (clipContent != null) 'clipContent': clipContent,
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
    if (iconName != null) 'iconName': iconName,
    if (animType != DebugAnimType.none) 'animType': animType.name,
    if (animSpeed != 1.0)
      'animSpeed': double.parse(animSpeed.toStringAsFixed(2)),
    if (rotationDeg != 0)
      'rotationDeg': double.parse(rotationDeg.toStringAsFixed(1)),
    if (shadowBlur != 0)
      'shadowBlur': double.parse(shadowBlur.toStringAsFixed(1)),
    if (shadowColorValue != null) 'shadowColorValue': shadowColorValue,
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
    if (tapModule != null) 'tapModule': tapModule,
    if (fontFamily != null) 'fontFamily': fontFamily,
  };

  factory ElementOverride.fromJson(Map<String, dynamic> json) {
    final animName = json['animType'] as String?;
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
      borderColorValue: json['borderColorValue'] as int?,
      bgColorValue: json['bgColorValue'] as int?,
      bgGradientValue: json['bgGradientValue'] as int?,
      borderWidth: (json['borderWidth'] as num?)?.toDouble(),
      borderTop: (json['borderTop'] as num?)?.toDouble(),
      borderRight: (json['borderRight'] as num?)?.toDouble(),
      borderBottom: (json['borderBottom'] as num?)?.toDouble(),
      borderLeft: (json['borderLeft'] as num?)?.toDouble(),
      borderRadius: (json['borderRadius'] as num?)?.toDouble(),
      opacity: (json['opacity'] as num?)?.toDouble() ?? 1.0,
      hidden: (json['hidden'] as bool?) ?? false,
      locked: (json['locked'] as bool?) ?? false,
      clipContent: json['clipContent'] as bool?,
      zLayer: (json['zLayer'] as int?) ?? 0,
      imageSource: json['imageSource'] as String?,
      bgImageSource: json['bgImageSource'] as String?,
      bgImageFit: (json['bgImageFit'] as num?)?.toInt() ?? 0,
      bgOpacity: (json['bgOpacity'] as num?)?.toDouble() ?? 1.0,
      bgScale: ((json['bgScale'] as num?)?.toDouble() ?? 1.0).clamp(0.3, 4.0),
      bgDx: ((json['bgDx'] as num?)?.toDouble() ?? 0.0).clamp(-240.0, 240.0),
      bgDy: ((json['bgDy'] as num?)?.toDouble() ?? 0.0).clamp(-240.0, 240.0),
      bgInside: (json['bgInside'] as bool?) ?? true,
      iconName: json['iconName'] as String?,
      animType: DebugAnimType.values.firstWhere(
        (e) => e.name == animName,
        orElse: () => DebugAnimType.none,
      ),
      animSpeed: (json['animSpeed'] as num?)?.toDouble() ?? 1.0,
      rotationDeg: ((json['rotationDeg'] as num?)?.toDouble() ?? 0.0).clamp(
        -360.0,
        360.0,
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
      tapModule: json['tapModule'] as String?,
      fontFamily: json['fontFamily'] as String?,
    );
  }
}

/// Free-form canvas primitives the studio can add on top of the dashboard:
/// rectangles, triangles, divider lines and standalone text blocks.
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
}

/// A persisted user-added shape. Position is the resting top-left in overlay
/// logical dp; live move/resize still flows through [ElementOverride] on the
/// same id, so drag, corner handles and zoom keep working unchanged.
class StudioShape {
  const StudioShape({
    required this.id,
    required this.kind,
    this.x = 16,
    this.y = 120,
    this.width = 120,
    this.height = 64,
    this.fillValue = 0xFF10B981,
    this.fillGradientValue,
    this.sides = 6,
    this.strokeValue = 0xFF0F172A,
    this.strokeWidth = 0,
    this.text = '',
    this.fontSize = 14,
    this.points = const [],
    this.penClosed = true,
    this.glass = false,
  });

  final String id;
  final StudioShapeKind kind;
  final double x;
  final double y;
  final double width;
  final double height;
  final int fillValue;

  /// Optional second gradient stop: when set, fills render as a
  /// fillValue -> fillGradientValue linear gradient (Figma gradient fill).
  final int? fillGradientValue;

  /// Regular-polygon side count (polygon kind only), clamped 3..12.
  final int sides;
  final int strokeValue;
  final double strokeWidth;
  final String text;
  final double fontSize;

  /// Free-form pen anchors, normalised to the shape box (0..1 x/y).
  /// Only meaningful for [StudioShapeKind.pen].
  final List<Offset> points;

  /// Pen path close-back-to-first-anchor flag (pen kind only).
  final bool penClosed;

  /// Frosted-glass fill (rect/ellipse): translucent gradient over a
  /// backdrop blur instead of a solid fill.
  final bool glass;

  StudioShape copyWith({
    String? id,
    double? x,
    double? y,
    double? width,
    double? height,
    int? fillValue,
    int? fillGradientValue,
    bool clearGradient = false,
    int? sides,
    int? strokeValue,
    double? strokeWidth,
    String? text,
    double? fontSize,
    List<Offset>? points,
    bool? penClosed,
    bool? glass,
  }) => StudioShape(
    id: id ?? this.id,
    kind: kind,
    x: x ?? this.x,
    y: y ?? this.y,
    width: width ?? this.width,
    height: height ?? this.height,
    fillValue: fillValue ?? this.fillValue,
    fillGradientValue: clearGradient
        ? null
        : (fillGradientValue ?? this.fillGradientValue),
    sides: sides ?? this.sides,
    strokeValue: strokeValue ?? this.strokeValue,
    strokeWidth: strokeWidth ?? this.strokeWidth,
    text: text ?? this.text,
    fontSize: fontSize ?? this.fontSize,
    points: points ?? this.points,
    penClosed: penClosed ?? this.penClosed,
    glass: glass ?? this.glass,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'x': double.parse(x.toStringAsFixed(1)),
    'y': double.parse(y.toStringAsFixed(1)),
    'w': double.parse(width.toStringAsFixed(1)),
    'h': double.parse(height.toStringAsFixed(1)),
    'fill': fillValue,
    if (fillGradientValue != null) 'fillGradient': fillGradientValue,
    'sides': sides,
    'stroke': strokeValue,
    'strokeW': double.parse(strokeWidth.toStringAsFixed(1)),
    'text': text,
    'fontSize': double.parse(fontSize.toStringAsFixed(1)),
    if (points.isNotEmpty)
      'penPoints': [
        for (final pt in points)
          [
            double.parse(((pt.dx).clamp(0.0, 1.0)).toStringAsFixed(3)),
            double.parse(((pt.dy).clamp(0.0, 1.0)).toStringAsFixed(3)),
          ],
      ],
    if (kind == StudioShapeKind.pen) 'penClosed': penClosed,
    if (glass) 'glass': true,
  };

  factory StudioShape.fromJson(Map<String, dynamic> json) {
    final kindName = json['kind'] as String?;
    return StudioShape(
      id: json['id'] as String? ?? 'Shape:Unknown',
      kind: StudioShapeKind.values.firstWhere(
        (e) => e.name == kindName,
        orElse: () => StudioShapeKind.rect,
      ),
      x: (json['x'] as num?)?.toDouble() ?? 16,
      y: (json['y'] as num?)?.toDouble() ?? 120,
      width: ((json['w'] as num?)?.toDouble() ?? 120).clamp(8, 720),
      height: ((json['h'] as num?)?.toDouble() ?? 64).clamp(8, 720),
      fillValue: json['fill'] as int? ?? 0xFF10B981,
      fillGradientValue: json['fillGradient'] as int?,
      sides: (((json['sides'] as num?)?.toInt() ?? 6).clamp(3, 12)),
      strokeValue: json['stroke'] as int? ?? 0xFF0F172A,
      strokeWidth: ((json['strokeW'] as num?)?.toDouble() ?? 0).clamp(0, 24),
      text: json['text'] as String? ?? '',
      fontSize: ((json['fontSize'] as num?)?.toDouble() ?? 14).clamp(6, 96),
      points: _penPointsFromJson(json['penPoints']),
      penClosed: json['penClosed'] as bool? ?? true,
      glass: json['glass'] as bool? ?? false,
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
];

/// Bundled font family choices shared between global & element text inspectors.
const kStudioFontChoices = <(String?, String)>[
  (null, 'Default'),
  ('PlusJakartaSans', 'Jakarta'),
  ('SourceSans', 'SF/Sans'),
  ('NotoSerif', 'Serif'),
  ('DroidMono', 'Mono'),
  ('ComingSoon', 'Hand'),
  ('DancingScript', 'Script'),
  ('ChamberiDisplay', 'Display'),
];

/// Complete 1-tap visual language preset derived from the owner's reference
/// dashboards and style guides (canvas, gradients, borders, shadows, fonts,
/// Neumorphism depth, and per-component tokens).
class StudioDesignTheme {
  const StudioDesignTheme({
    required this.name,
    required this.subtitle,
    required this.tokenSetName,
    required this.canvasTop,
    required this.canvasBottom,
    this.frameColor,
    this.fontFamily,
    this.radiusDelta = 0.0,
    this.borderWidthDelta = 0.0,
    this.elements = const {},
  });

  final String name;
  final String subtitle;
  final String tokenSetName;
  final int canvasTop;
  final int canvasBottom;
  final int? frameColor;
  final String? fontFamily;
  final double radiusDelta;
  final double borderWidthDelta;
  final Map<String, ElementOverride> elements;
}

const kBuiltinDesignThemes = <StudioDesignTheme>[
  StudioDesignTheme(
    name: '3D Pastel Clay',
    subtitle: 'Lavender rail · Cream canvas · Pastel 3D KPIs',
    tokenSetName: 'Lavender Store',
    canvasTop: 0xFFFBF9F6,
    canvasBottom: 0xFFC9BDF6,
    fontFamily: 'PlusJakartaSans',
    radiusDelta: 2.0,
    elements: {
      'PassFrame': ElementOverride(
        bgColorValue: 0xFFFFFFFF,
        bgGradientValue: 0xFFFBF9F6,
        bgStrength: 0.92,
        borderColorValue: 0xFFE9E2FF,
        borderWidth: 1.4,
        borderRadius: 20,
        neumorph: true,
        shadowBlur: 18,
      ),
      'CheckIn': ElementOverride(
        bgColorValue: 0xFFE3F0FF,
        bgGradientValue: 0xFFD0E4FF,
        bgStrength: 0.85,
        textColorValue: 0xFF2B2B3A,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 16,
        neumorph: true,
      ),
      'Freeze': ElementOverride(
        bgColorValue: 0xFFFDE5EE,
        bgGradientValue: 0xFFFCD6E6,
        bgStrength: 0.85,
        textColorValue: 0xFF2B2B3A,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 16,
        neumorph: true,
      ),
      'Pay+Promo': ElementOverride(
        bgColorValue: 0xFFFDE5EE,
        bgGradientValue: 0xFFEFE7FF,
        bgStrength: 0.80,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 16,
        neumorph: true,
      ),
      'Progress': ElementOverride(
        bgColorValue: 0xFFFFFFFF,
        bgGradientValue: 0xFFF8F5FF,
        bgStrength: 0.90,
        borderColorValue: 0xFFE9E2FF,
        borderRadius: 14,
        neumorph: true,
      ),
      'Attend': ElementOverride(
        bgColorValue: 0xFFE3F0FF,
        bgGradientValue: 0xFFD2E7FF,
        bgStrength: 0.88,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 16,
        neumorph: true,
      ),
      'Workout': ElementOverride(
        bgColorValue: 0xFFFDE5EE,
        bgGradientValue: 0xFFFBD5E5,
        bgStrength: 0.88,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 16,
        neumorph: true,
      ),
      'PayKPI': ElementOverride(
        bgColorValue: 0xFFFFF6D9,
        bgGradientValue: 0xFFFFEDC2,
        bgStrength: 0.88,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 16,
        neumorph: true,
      ),
      'Body': ElementOverride(
        bgColorValue: 0xFFDFF5EC,
        bgGradientValue: 0xFFC8EFE0,
        bgStrength: 0.88,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 16,
        neumorph: true,
      ),
      'PerfAd': ElementOverride(
        bgColorValue: 0xFFFFE4EC,
        bgGradientValue: 0xFFEFE7FF,
        bgStrength: 0.82,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 18,
        neumorph: true,
      ),
      'Rail': ElementOverride(
        bgColorValue: 0xFF8E7EF0,
        bgGradientValue: 0xFF6B92E5,
        bgStrength: 0.92,
        textColorValue: 0xFFFFFFFF,
        borderColorValue: 0xFFC9BDF6,
        borderRadius: 20,
        neumorph: true,
      ),
      'Workspace': ElementOverride(
        bgColorValue: 0xFFFFFFFF,
        bgGradientValue: 0xFFFBF9F6,
        bgStrength: 0.95,
        borderColorValue: 0xFFE9E2FF,
        borderRadius: 20,
        neumorph: true,
      ),
    },
  ),
  StudioDesignTheme(
    name: 'Neumorph Guide',
    subtitle: 'SF Display · #ECF0F3 · Dual-layer #A6B4C8 + #FFFFFF',
    tokenSetName: 'Neumorph Guide',
    canvasTop: 0xFFECF0F3,
    canvasBottom: 0xFFE2E8F0,
    fontFamily: 'SourceSans',
    radiusDelta: 2.0,
    elements: {
      'PassFrame': ElementOverride(
        bgColorValue: 0xFFECF0F3,
        bgGradientValue: 0xFFF5F7FA,
        bgStrength: 0.94,
        borderColorValue: 0xFFFFFFFF,
        borderWidth: 1.2,
        borderRadius: 20,
        neumorph: true,
      ),
      'CheckIn': ElementOverride(
        bgColorValue: 0xFFECF0F3,
        bgGradientValue: 0xFFE6EBF2,
        bgStrength: 0.90,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 16,
        neumorph: true,
      ),
      'Freeze': ElementOverride(
        bgColorValue: 0xFFECF0F3,
        bgGradientValue: 0xFFE6EBF2,
        bgStrength: 0.90,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 16,
        neumorph: true,
      ),
      'Pay+Promo': ElementOverride(
        bgColorValue: 0xFFECF0F3,
        bgGradientValue: 0xFFF3E8EE,
        bgStrength: 0.82,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 16,
        neumorph: true,
      ),
      'Progress': ElementOverride(
        bgColorValue: 0xFFECF0F3,
        bgGradientValue: 0xFFFFFFFF,
        bgStrength: 0.90,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 14,
        neumorph: true,
      ),
      'Attend': ElementOverride(
        bgColorValue: 0xFFECF0F3,
        bgGradientValue: 0xFFE8EEFA,
        bgStrength: 0.90,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 16,
        neumorph: true,
      ),
      'Workout': ElementOverride(
        bgColorValue: 0xFFECF0F3,
        bgGradientValue: 0xFFECEAF8,
        bgStrength: 0.90,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 16,
        neumorph: true,
      ),
      'PayKPI': ElementOverride(
        bgColorValue: 0xFFECF0F3,
        bgGradientValue: 0xFFF9EBF0,
        bgStrength: 0.90,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 16,
        neumorph: true,
      ),
      'Body': ElementOverride(
        bgColorValue: 0xFFECF0F3,
        bgGradientValue: 0xFFE6F4EE,
        bgStrength: 0.90,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 16,
        neumorph: true,
      ),
      'PerfAd': ElementOverride(
        bgColorValue: 0xFFECF0F3,
        bgGradientValue: 0xFFEAE8F6,
        bgStrength: 0.85,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 18,
        neumorph: true,
      ),
      'Rail': ElementOverride(
        bgColorValue: 0xFF7B81BE,
        bgGradientValue: 0xFF6B92E5,
        bgStrength: 0.92,
        textColorValue: 0xFFFFFFFF,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 20,
        neumorph: true,
      ),
      'Workspace': ElementOverride(
        bgColorValue: 0xFFECF0F3,
        bgGradientValue: 0xFFFFFFFF,
        bgStrength: 0.94,
        borderColorValue: 0xFFFFFFFF,
        borderRadius: 20,
        neumorph: true,
      ),
    },
  ),
  StudioDesignTheme(
    name: 'Royal Purple',
    subtitle: 'Deep purple · Gold border · Crisp white workspace',
    tokenSetName: 'Royal Purple',
    canvasTop: 0xFF3A1078,
    canvasBottom: 0xFF1E0845,
    frameColor: 0xFFFACC15,
    elements: {
      'PassFrame': ElementOverride(
        bgColorValue: 0xFF4C1D95,
        bgGradientValue: 0xFF2E1065,
        bgStrength: 0.92,
        textColorValue: 0xFFFFFFFF,
        borderColorValue: 0xFF8B5CF6,
        borderWidth: 1.2,
        borderRadius: 18,
        shadowBlur: 14,
      ),
      'CheckIn': ElementOverride(
        bgColorValue: 0xFF5B21B6,
        bgGradientValue: 0xFF3B0764,
        bgStrength: 0.94,
        textColorValue: 0xFFFFFFFF,
        borderColorValue: 0xFFA855F7,
        borderRadius: 16,
      ),
      'Freeze': ElementOverride(
        bgColorValue: 0xFFFFFFFF,
        bgGradientValue: 0xFFF3E8FF,
        bgStrength: 0.95,
        textColorValue: 0xFF1E2838,
        borderColorValue: 0xFFD8B4FE,
        borderRadius: 16,
      ),
      'Pay+Promo': ElementOverride(
        bgColorValue: 0xFFDC2626,
        bgGradientValue: 0xFF7C3AED,
        bgStrength: 0.88,
        borderColorValue: 0xFFA855F7,
        borderRadius: 16,
      ),
      'Progress': ElementOverride(
        bgColorValue: 0xFF3B0764,
        bgGradientValue: 0xFF2E1065,
        bgStrength: 0.92,
        textColorValue: 0xFFFFFFFF,
        borderColorValue: 0xFF7C3AED,
        borderRadius: 14,
      ),
      'Attend': ElementOverride(
        bgColorValue: 0xFFFFFFFF,
        bgGradientValue: 0xFFF5F3FF,
        bgStrength: 0.96,
        borderColorValue: 0xFFC4B5FD,
        borderRadius: 14,
      ),
      'Workout': ElementOverride(
        bgColorValue: 0xFFFFFFFF,
        bgGradientValue: 0xFFF5F3FF,
        bgStrength: 0.96,
        borderColorValue: 0xFFC4B5FD,
        borderRadius: 14,
      ),
      'PayKPI': ElementOverride(
        bgColorValue: 0xFFFFFFFF,
        bgGradientValue: 0xFFEFF6FF,
        bgStrength: 0.96,
        borderColorValue: 0xFF93C5FD,
        borderRadius: 14,
      ),
      'Body': ElementOverride(
        bgColorValue: 0xFFFFFFFF,
        bgGradientValue: 0xFFECFDF5,
        bgStrength: 0.96,
        borderColorValue: 0xFF86EFAC,
        borderRadius: 14,
      ),
      'PerfAd': ElementOverride(
        bgColorValue: 0xFF4C1D95,
        bgGradientValue: 0xFF2E1065,
        bgStrength: 0.90,
        borderColorValue: 0xFFFACC15,
        borderRadius: 16,
      ),
      'Rail': ElementOverride(
        bgColorValue: 0xFF4C1D95,
        bgGradientValue: 0xFF2E1065,
        bgStrength: 0.96,
        textColorValue: 0xFFFFFFFF,
        borderColorValue: 0xFF8B5CF6,
        borderRadius: 18,
      ),
      'Workspace': ElementOverride(
        bgColorValue: 0xFFFFFFFF,
        bgGradientValue: 0xFFF8FAFC,
        bgStrength: 0.98,
        borderColorValue: 0xFFE9D5FF,
        borderRadius: 20,
      ),
    },
  ),
  StudioDesignTheme(
    name: 'Emerald Pearl',
    subtitle: 'Pearl #F3F8F4 · Emerald #0A8F4A · Sky #0EA5E9',
    tokenSetName: 'Emerald Pearl',
    canvasTop: 0xFFFFFFFF,
    canvasBottom: 0xFFF3F8F4,
    elements: {
      'PassFrame': ElementOverride(
        bgColorValue: 0xFFFFFFFF,
        bgGradientValue: 0xFFF3F8F4,
        bgStrength: 0.90,
        borderColorValue: 0xFFD7E1EC,
        borderRadius: 18,
        shadowBlur: 10,
      ),
      'CheckIn': ElementOverride(
        bgColorValue: 0xFF0A8F4A,
        bgGradientValue: 0xFF18C954,
        bgStrength: 0.85,
        textColorValue: 0xFFFFFFFF,
        borderColorValue: 0xFF86EFAC,
        borderRadius: 16,
      ),
      'Freeze': ElementOverride(
        bgColorValue: 0xFF0EA5E9,
        bgGradientValue: 0xFF38BDF8,
        bgStrength: 0.85,
        textColorValue: 0xFFFFFFFF,
        borderColorValue: 0xFFBAE6FD,
        borderRadius: 16,
      ),
      'Pay+Promo': ElementOverride(
        bgColorValue: 0xFFEF4444,
        bgGradientValue: 0xFF0A8F4A,
        bgStrength: 0.78,
        borderColorValue: 0xFFD7E1EC,
        borderRadius: 16,
      ),
      'Progress': ElementOverride(
        bgColorValue: 0xFFFFFFFF,
        bgGradientValue: 0xFFF3F8F4,
        bgStrength: 0.90,
        borderColorValue: 0xFFD7E1EC,
        borderRadius: 14,
      ),
      'Rail': ElementOverride(
        bgColorValue: 0xFF0A8F4A,
        bgGradientValue: 0xFF18C954,
        bgStrength: 0.92,
        textColorValue: 0xFFFFFFFF,
        borderColorValue: 0xFF86EFAC,
        borderRadius: 18,
      ),
      'Workspace': ElementOverride(
        bgColorValue: 0xFFFFFFFF,
        bgGradientValue: 0xFFF3F8F4,
        bgStrength: 0.96,
        borderColorValue: 0xFFD7E1EC,
        borderRadius: 18,
      ),
    },
  ),
];
