import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'studio_controller.dart';
import 'studio_image_fx.dart';
import 'studio_live_fx_renderer.dart';
import 'studio_models.dart';
import 'studio_surface_fx_painters.dart';

/// Wraps [child] with surface pattern, graphic lighting/edge FX, and section
/// divider treatments configured on [ov], shared across Studio preview and
/// User Member Edition runtime rendering.
Widget wrapStudioSurfaceAndGraphicFxLayers({
  required ElementOverride ov,
  required BorderRadius borderRadius,
  required Widget child,
  bool includeInner = true,
  bool includeOuter = true,
}) {
  final bool hasPattern =
      includeInner && ov.surfacePatternType > 0 && ov.patternIntensity > 0.001;
  final bool hasInnerGraphicFx =
      includeInner &&
      (ov.innerShadowBlur > 0.1 ||
          ov.bevelIntensity > 0.01 ||
          ov.glassDiagonalSheen > 0.01);
  final bool hasOuterGraphicFx =
      includeOuter && (ov.outerGlowBlur > 0.1 || ov.rainbowEdgeGlow > 0.01);
  final bool hasDivider =
      includeInner && ov.dividerShapeIndex > 0 && ov.dividerHeight > 0.5;

  if (!hasPattern && !hasInnerGraphicFx && !hasOuterGraphicFx && !hasDivider) {
    return child;
  }

  Widget out = child;

  // 1. Procedural surface texture / pattern clipped cleanly inside [borderRadius].
  if (hasPattern) {
    final Color? topTint = ov.bgColorValue != null
        ? Color(ov.bgColorValue!)
        : null;
    final Color? botTint = ov.bgGradientValue != null
        ? Color(ov.bgGradientValue!)
        : null;
    final Color? accent = ov.patternAccentColorValue != null
        ? Color(ov.patternAccentColorValue!)
        : topTint;
    out = Stack(
      fit: StackFit.passthrough,
      children: [
        out,
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: borderRadius,
              child: CustomPaint(
                painter: StudioPatternOverlayPainter(
                  patternType: ov.surfacePatternType.clamp(0, 14),
                  patternScale: ov.patternScale.clamp(0.4, 2.5),
                  intensity: ov.patternIntensity.clamp(0.0, 1.0),
                  accentColor: accent,
                  tintTop: topTint,
                  tintBot: botTint,
                  borderRadius: borderRadius,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  final int divIdx = ov.dividerShapeIndex.clamp(1, 18);
  final int divEdge = ov.dividerEdge == 1 ? 1 : 0;
  final double divH = ov.dividerHeight.clamp(1.0, 240.0);

  // 2a. Colored section divider band painted along top/bottom edge inside [borderRadius].
  if (hasDivider && ov.dividerColorValue != null) {
    final Color divColor = Color(
      ov.dividerColorValue ??
          ov.bgGradientValue ??
          ov.bgColorValue ??
          0xFF6366F1,
    );
    out = Stack(
      fit: StackFit.passthrough,
      children: [
        out,
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: borderRadius,
              child: CustomPaint(
                painter: StudioSectionDividerPainter(
                  dividerIndex: divIdx,
                  edge: divEdge,
                  bandHeight: divH,
                  color: divColor,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // 3a. Inner shadow, 3D bevel, and curved glass sheen clipped inside [borderRadius].
  if (hasInnerGraphicFx) {
    final Color innerCol = ov.innerShadowColorValue != null
        ? Color(ov.innerShadowColorValue!)
        : const Color(0x66000000);
    out = Stack(
      fit: StackFit.passthrough,
      children: [
        out,
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: borderRadius,
              child: CustomPaint(
                painter: StudioGraphicFxPainter(
                  borderRadius: borderRadius,
                  innerShadowBlur: ov.innerShadowBlur.clamp(0.0, 48.0),
                  innerShadowOffsetX: 0.0,
                  innerShadowOffsetY: ov.innerShadowOffsetY.clamp(-32.0, 32.0),
                  innerShadowColor: innerCol,
                  bevelIntensity: ov.bevelIntensity.clamp(0.0, 1.0),
                  glassDiagonalSheen: ov.glassDiagonalSheen.clamp(0.0, 1.0),
                  drawInner: true,
                  drawOuter: false,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // 2b. When no divider color is specified, carve the edge using StudioDividerClipper.
  if (hasDivider && ov.dividerColorValue == null) {
    out = ClipPath(
      clipper: StudioDividerClipper(
        dividerIndex: divIdx,
        edge: divEdge,
        bandHeight: divH,
      ),
      clipBehavior: Clip.antiAlias,
      child: out,
    );
    if (borderRadius != BorderRadius.zero) {
      out = ClipRRect(
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: out,
      );
    }
  }

  // 3b. Outer glow and rainbow neon rim kept unclipped outside bounds when needed.
  if (hasOuterGraphicFx) {
    final Color outerCol = ov.outerGlowColorValue != null
        ? Color(ov.outerGlowColorValue!)
        : const Color(0x8000E5FF);
    out = Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        out,
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: StudioGraphicFxPainter(
                borderRadius: borderRadius,
                outerGlowBlur: ov.outerGlowBlur.clamp(0.0, 48.0),
                outerGlowColor: outerCol,
                rainbowEdgeGlow: ov.rainbowEdgeGlow.clamp(0.0, 1.0),
                drawInner: false,
                drawOuter: true,
              ),
            ),
          ),
        ),
      ],
    );
  }

  return out;
}

/// Shared pure-Flutter runtime wrapper rendering EVERY [ElementOverride]
/// visual transform, typography gradient/underline/glow, per-edge clip/crop,
/// frost glass blur, asymmetric corners, 5x5 mosaic, corner flares, dual
/// mirror shadow, extra image layers, and motion effects identically across
/// both Studio preview mode and User Member Edition (`user-member-app`).
class StudioRuntimeElementShell extends StatefulWidget {
  const StudioRuntimeElementShell({
    super.key,
    required this.label,
    required this.child,
    this.radius,
    this.borderWidth,
    this.fontSize,
    this.isGraphic = false,
    this.color = const Color(0xFFEF4444),
  });

  final String label;
  final Widget child;
  final double? radius;
  final double? borderWidth;
  final double? fontSize;
  final bool isGraphic;
  final Color color;

  @override
  State<StudioRuntimeElementShell> createState() =>
      _StudioRuntimeElementShellState();
}

class _StudioRuntimeElementShellState extends State<StudioRuntimeElementShell> {
  bool _pressed = false;
  bool _hovered = false;
  bool _variantActive = false;

  @override
  void initState() {
    super.initState();
    LayoutDebugController.instance.claimElement(widget.label);
  }

  @override
  void didUpdateWidget(covariant StudioRuntimeElementShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.label != widget.label) {
      LayoutDebugController.instance.claimElement(widget.label);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = LayoutDebugController.instance;
    ctrl.registerElement(widget.label);
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final ov = ctrl.overrideFor(widget.label);
        if (ov.hidden) {
          return const SizedBox.shrink();
        }
        var content = widget.child;
        if (ov.textGradientValue != null) {
          final startClr = Color(ov.textColorValue ?? 0xFF0F1E3D);
          final endClr = Color(ov.textGradientValue!);
          content = ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) => LinearGradient(
              colors: [startClr, endClr],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ).createShader(Rect.fromLTWH(0, 0, bounds.width, bounds.height)),
            child: content,
          );
        }
        if (ov.textUnderline) {
          final lineClr = Color(
            ov.underlineColorValue ??
                ov.textColorValue ??
                ctrl.effectiveDesignTheme.accentPrimary,
          );
          if (ctrl.targetKindFor(widget.label) == 'text') {
            content = DefaultTextStyle.merge(
              style: TextStyle(
                decoration: TextDecoration.underline,
                decorationColor: lineClr,
                decorationThickness: ov.underlineThickness,
              ),
              child: content,
            );
          } else {
            content = Stack(
              fit: StackFit.passthrough,
              children: [
                content,
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 0,
                  child: IgnorePointer(
                    child: Container(
                      height: ov.underlineThickness,
                      decoration: BoxDecoration(
                        color: lineClr,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
        }
        if (ov.textBgColorValue != null || ov.textGlow) {
          content = Container(
            padding: ov.textBgColorValue != null
                ? const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5)
                : EdgeInsets.zero,
            decoration: BoxDecoration(
              color: ov.textBgColorValue != null
                  ? Color(ov.textBgColorValue!)
                  : null,
              borderRadius: BorderRadius.circular(ov.borderRadius ?? 8),
              boxShadow: ov.textGlow
                  ? [
                      BoxShadow(
                        color: Color(
                          ov.textColorValue ??
                              ov.textBgColorValue ??
                              0xFFFACC15,
                        ).withValues(alpha: 0.72),
                        blurRadius: 8,
                        spreadRadius: 0.5,
                      ),
                    ]
                  : null,
            ),
            child: content,
          );
        }
        if (ov.textFxStyle > 0) {
          content = wrapStudioTextFxLayer(
            fxStyle: ov.textFxStyle,
            accent: Color(ctrl.effectiveDesignTheme.accentPrimary),
            textColor: ov.textColorValue != null
                ? Color(ov.textColorValue!)
                : null,
            child: content,
          );
        }
        if (ov.cropTop > 0 ||
            ov.cropBottom > 0 ||
            ov.cropLeft > 0 ||
            ov.cropRight > 0) {
          content = _RuntimeCropBox(
            top: ov.cropTop,
            bottom: ov.cropBottom,
            left: ov.cropLeft,
            right: ov.cropRight,
            child: content,
          );
        }
        if (ov.heightScale != 1.0 && widget.label != 'Portrait') {
          final hasBorder =
              widget.borderWidth != null ||
              ov.borderWidth != null ||
              ov.borderColorValue != null;
          content = _RuntimeHeightClip(
            factor: ov.heightScale,
            alignBottom: ov.heightAnchorBottom,
            borderColor: hasBorder
                ? (ov.borderColorValue != null
                      ? Color(ov.borderColorValue!)
                      : widget.color)
                : null,
            borderWidth: ov.borderWidth ?? widget.borderWidth ?? 1.2,
            radius: ov.borderRadius ?? widget.radius ?? 12.0,
            child: content,
          );
        }
        final transformed = _applyBoxAndSpatialTransforms(ctrl, content, ov);
        return _wrapPhysicsAndLookAt(_withPressFeedback(transformed, ov), ov);
      },
    );
  }

  Widget _applyBoxAndSpatialTransforms(
    LayoutDebugController ctrl,
    Widget child,
    ElementOverride ov,
  ) {
    Widget out = child;
    final hasBgImg =
        !ctrl.rendersOwnBgImage(widget.label) &&
        ov.bgImageSource != null &&
        ov.bgImageSource!.isNotEmpty;
    final hasFrontImg =
        widget.label != 'PassFrame' &&
        ov.imageSource != null &&
        ov.imageSource!.isNotEmpty &&
        !ctrl.rendersOwnImage(widget.label);
    final hasExtraBehind = ov.extraImages.any(
      (l) => !l.hidden && !l.aboveContent && l.source.isNotEmpty,
    );
    final hasExtraAbove = ov.extraImages.any(
      (l) => !l.hidden && l.aboveContent && l.source.isNotEmpty,
    );
    final hasExtraLayers = hasExtraBehind || hasExtraAbove;
    final hasVisibleBgColor =
        (ov.bgColorValue != null && Color(ov.bgColorValue!).a > 0) ||
        (ov.bgGradientValue != null && Color(ov.bgGradientValue!).a > 0) ||
        (ov.bgGradientMidValue != null && Color(ov.bgGradientMidValue!).a > 0);
    final hasCornerRadii =
        ov.rTL != null || ov.rTR != null || ov.rBR != null || ov.rBL != null;
    final hasPerSidePad =
        ov.padTop > 0.05 ||
        ov.padRight > 0.05 ||
        ov.padBottom > 0.05 ||
        ov.padLeft > 0.05;
    if (ov.paddingDelta > 0.05 || hasPerSidePad) {
      out = Padding(
        padding: EdgeInsets.fromLTRB(
          (ov.paddingDelta + ov.padLeft).clamp(0.0, 48.0),
          (ov.paddingDelta + ov.padTop).clamp(0.0, 48.0),
          (ov.paddingDelta + ov.padRight).clamp(0.0, 48.0),
          (ov.paddingDelta + ov.padBottom).clamp(0.0, 48.0),
        ),
        child: out,
      );
    }
    if (ov.layoutSizing != 0) {
      final mode = ov.layoutSizing;
      out = LayoutBuilder(
        builder: (context, constraints) {
          if (mode == 1) {
            // Hug: shrink-wrap intrinsic child without overflowing tight bounds.
            return Align(
              alignment: Alignment.center,
              widthFactor: 1.0,
              heightFactor: 1.0,
              child: out,
            );
          }
          if (mode == 2 && constraints.hasBoundedWidth) {
            // Fill: expand safely to bounded parent width.
            return SizedBox(width: constraints.maxWidth, child: out);
          }
          if (mode == 3 &&
              constraints.hasBoundedWidth &&
              constraints.hasBoundedHeight) {
            // Fixed: lock rendered footprint to current bounded box.
            return SizedBox(
              width: constraints.maxWidth,
              height: constraints.maxHeight,
              child: out,
            );
          }
          return out;
        },
      );
    }

    if (hasBgImg ||
        hasFrontImg ||
        hasExtraLayers ||
        hasVisibleBgColor ||
        ov.borderColorValue != null ||
        ov.borderWidth != null ||
        ov.borderRadius != null ||
        ov.borderTop != null ||
        ov.borderRight != null ||
        ov.borderBottom != null ||
        ov.borderLeft != null ||
        hasCornerRadii) {
      final r = ov.borderRadius ?? widget.radius ?? 0.0;
      final effectiveBorderRadius = hasCornerRadii
          ? BorderRadius.only(
              topLeft: Radius.circular(ov.rTL ?? r),
              topRight: Radius.circular(ov.rTR ?? r),
              bottomRight: Radius.circular(ov.rBR ?? r),
              bottomLeft: Radius.circular(ov.rBL ?? r),
            )
          : (r > 0 ? BorderRadius.circular(r) : null);
      final defaultClip =
          hasCornerRadii ||
          ((hasFrontImg || hasBgImg || hasExtraLayers) &&
              widget.label != 'PassFrame' &&
              widget.label != 'Workspace');
      final effectiveInnerClip = ov.clipContent ?? defaultClip;
      final usePerEdgeClip = !widget.isGraphic && ov.hasPerEdgeClip;
      final containerClip = usePerEdgeClip
          ? Clip.none
          : ((widget.isGraphic && !hasCornerRadii)
                ? Clip.none
                : (effectiveInnerClip ? Clip.antiAlias : Clip.none));
      out = Container(
        clipBehavior: containerClip,
        decoration: BoxDecoration(
          borderRadius: effectiveBorderRadius,
          border:
              (ov.borderColorValue != null ||
                  ov.borderWidth != null ||
                  ov.borderTop != null ||
                  ov.borderRight != null ||
                  ov.borderBottom != null ||
                  ov.borderLeft != null)
              ? Border(
                  top: BorderSide(
                    color: ov.borderColorValue != null
                        ? Color(ov.borderColorValue!)
                        : widget.color,
                    width: ov.borderTop ?? ov.borderWidth ?? 1.5,
                  ),
                  right: BorderSide(
                    color: ov.borderColorValue != null
                        ? Color(ov.borderColorValue!)
                        : widget.color,
                    width: ov.borderRight ?? ov.borderWidth ?? 1.5,
                  ),
                  bottom: BorderSide(
                    color: ov.borderColorValue != null
                        ? Color(ov.borderColorValue!)
                        : widget.color,
                    width: ov.borderBottom ?? ov.borderWidth ?? 1.5,
                  ),
                  left: BorderSide(
                    color: ov.borderColorValue != null
                        ? Color(ov.borderColorValue!)
                        : widget.color,
                    width: ov.borderLeft ?? ov.borderWidth ?? 1.5,
                  ),
                )
              : null,
        ),
        child: (hasBgImg || hasFrontImg || hasExtraLayers)
            ? Stack(
                fit: StackFit.passthrough,
                clipBehavior: containerClip,
                children: [
                  if (hasBgImg) ctrl.buildBgLayer(widget.label, radius: r),
                  if (hasFrontImg)
                    ctrl.buildImageLayer(widget.label, radius: r),
                  if (hasExtraBehind)
                    ...ctrl.buildExtraImageLayers(
                      widget.label,
                      aboveContent: false,
                      radius: r,
                    ),
                  out,
                  if (hasExtraAbove)
                    ...ctrl.buildExtraImageLayers(
                      widget.label,
                      aboveContent: true,
                      radius: r,
                    ),
                ],
              )
            : out,
      );
    } else if (!widget.isGraphic && ov.hasPerEdgeClip) {
      out = ClipRect(
        clipper: StudioPerEdgeClipper(
          clipTop: ov.effectiveEdgeClip(true, 'top'),
          clipRight: ov.effectiveEdgeClip(true, 'right'),
          clipBottom: ov.effectiveEdgeClip(true, 'bottom'),
          clipLeft: ov.effectiveEdgeClip(true, 'left'),
        ),
        clipBehavior: Clip.antiAlias,
        child: out,
      );
    } else if (!widget.isGraphic && ov.clipContent == true) {
      out = ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius ?? 0.0),
        child: out,
      );
    }

    if (!widget.isGraphic &&
        ov.hasPerEdgeClip &&
        (hasBgImg ||
            hasFrontImg ||
            hasExtraLayers ||
            ov.borderColorValue != null ||
            ov.borderRadius != null ||
            ov.borderWidth != null)) {
      out = ClipRect(
        clipper: StudioPerEdgeClipper(
          clipTop: ov.effectiveEdgeClip(true, 'top'),
          clipRight: ov.effectiveEdgeClip(true, 'right'),
          clipBottom: ov.effectiveEdgeClip(true, 'bottom'),
          clipLeft: ov.effectiveEdgeClip(true, 'left'),
        ),
        clipBehavior: Clip.antiAlias,
        child: out,
      );
    }

    final isVectorShape = widget.label.startsWith('Shape:');
    final shouldPaintTint =
        hasVisibleBgColor &&
        !isVectorShape &&
        (ov.bgWash || !ctrl.rendersOwnBgImage(widget.label));
    if (shouldPaintTint) {
      final r2 = ov.borderRadius ?? widget.radius ?? 0.0;
      final strength = (ov.bgStrength ?? 0.6).clamp(0.0, 1.0);
      Widget paintBg(double alpha) {
        final hasGrad =
            ov.bgGradientValue != null || ov.bgGradientMidValue != null;
        final cTop = ov.bgColorValue != null
            ? Color(
                ov.bgColorValue!,
              ).withValues(alpha: Color(ov.bgColorValue!).a * alpha)
            : const Color(0x00000000);
        final cBot = ov.bgGradientValue != null
            ? Color(
                ov.bgGradientValue!,
              ).withValues(alpha: Color(ov.bgGradientValue!).a * alpha)
            : cTop;
        final gradColors = <Color>[
          cTop,
          if (ov.bgGradientMidValue != null)
            Color(
              ov.bgGradientMidValue!,
            ).withValues(alpha: Color(ov.bgGradientMidValue!).a * alpha),
          cBot,
        ];
        final rad = ov.bgGradientAngleDeg * math.pi / 180.0;
        final dirX = math.cos(rad);
        final dirY = math.sin(rad);
        final bgCorners =
            ov.rTL != null ||
            ov.rTR != null ||
            ov.rBR != null ||
            ov.rBL != null;
        final bgRad = bgCorners
            ? BorderRadius.only(
                topLeft: Radius.circular(ov.rTL ?? r2),
                topRight: Radius.circular(ov.rTR ?? r2),
                bottomRight: Radius.circular(ov.rBR ?? r2),
                bottomLeft: Radius.circular(ov.rBL ?? r2),
              )
            : BorderRadius.circular(r2);
        return Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: bgRad,
              child: Container(
                decoration: BoxDecoration(
                  gradient: hasGrad
                      ? (ov.bgGradientType == 1
                            ? RadialGradient(colors: gradColors, radius: 0.95)
                            : ov.bgGradientType == 2
                            ? SweepGradient(colors: gradColors)
                            : LinearGradient(
                                begin: Alignment(-dirX, -dirY),
                                end: Alignment(dirX, dirY),
                                colors: gradColors,
                              ))
                      : null,
                  color: !hasGrad && ov.bgColorValue != null
                      ? Color(
                          ov.bgColorValue!,
                        ).withValues(alpha: Color(ov.bgColorValue!).a * alpha)
                      : null,
                ),
              ),
            ),
          ),
        );
      }

      out = Stack(
        fit: StackFit.passthrough,
        children: [paintBg(1.0), out, if (ov.bgWash) paintBg(strength)],
      );
    }

    final hasImgFx =
        ov.imgScale != 1.0 ||
        ov.imgDx != 0 ||
        ov.imgDy != 0 ||
        ov.imgFlipH ||
        ov.imgFlipV ||
        ov.imgOpacity < 0.999 ||
        ov.imgBlur > 0.05 ||
        ov.imgRotationDeg.abs() > 0.05 ||
        ov.imgFeatherFade > 0.01 ||
        ov.imgTintColorValue != null ||
        ov.imgBrightness.abs() > 0.01 ||
        ov.imgContrast.abs() > 0.01 ||
        ov.imgSaturation.abs() > 0.01 ||
        ov.imgTemperature.abs() > 0.01 ||
        ov.imgVignette > 0.01 ||
        ov.imgInvert ||
        ov.imgFilterPreset != null ||
        ov.cropTop > 0.001 ||
        ov.cropBottom > 0.001 ||
        ov.cropLeft > 0.001 ||
        ov.cropRight > 0.001;
    if ((widget.label == 'Portrait' || !ctrl.rendersOwnImage(widget.label)) &&
        hasImgFx) {
      final fxChild = applyStudioImageFx(
        child: out,
        scale: ov.imgScale,
        dx: ov.imgDx,
        dy: ov.imgDy,
        opacity: ov.imgOpacity,
        blur: ov.imgBlur,
        rotationDeg: ov.imgRotationDeg,
        flipH: ov.imgFlipH,
        flipV: ov.imgFlipV,
        cropTop: ov.cropTop,
        cropBottom: ov.cropBottom,
        cropLeft: ov.cropLeft,
        cropRight: ov.cropRight,
        tintColorValue: ov.imgTintColorValue,
        featherFade: ov.imgFeatherFade,
        brightness: ov.imgBrightness,
        contrast: ov.imgContrast,
        saturation: ov.imgSaturation,
        temperature: ov.imgTemperature,
        vignette: ov.imgVignette,
        invert: ov.imgInvert,
        filterPreset: ov.imgFilterPreset,
      );
      out = (!widget.isGraphic && ov.clipContent != false && !ov.hasPerEdgeClip)
          ? ClipRRect(
              borderRadius: BorderRadius.circular(
                ov.borderRadius ?? widget.radius ?? 0,
              ),
              clipBehavior: Clip.antiAlias,
              child: fxChild,
            )
          : fxChild;
    }
    if (ov.neumorph) {
      out = Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(
            ov.borderRadius ?? widget.radius ?? 14,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x88FFFFFF),
              blurRadius: 10,
              offset: Offset(-3, -3),
            ),
            BoxShadow(
              color: Color(0x4D94A3B8),
              blurRadius: 12,
              offset: Offset(4, 4),
            ),
          ],
        ),
        child: out,
      );
    }
    if (ov.mosaicTiles) {
      final baseR = ov.borderRadius ?? widget.radius ?? 14.0;
      final mRad = hasCornerRadii
          ? BorderRadius.only(
              topLeft: Radius.circular(ov.rTL ?? baseR),
              topRight: Radius.circular(ov.rTR ?? baseR),
              bottomRight: Radius.circular(ov.rBR ?? baseR),
              bottomLeft: Radius.circular(ov.rBL ?? baseR),
            )
          : BorderRadius.circular(baseR);
      out = Stack(
        fit: StackFit.passthrough,
        children: [
          out,
          Positioned.fill(
            child: IgnorePointer(
              child: ClipRRect(
                borderRadius: mRad,
                child: CustomPaint(
                  painter: StudioRuntimeMosaicOverlayPainter(
                    tileW: ov.mosaicTileW,
                    tileH: ov.mosaicTileH,
                    gap: ov.mosaicGap,
                    cornerRadius: ov.mosaicCornerRadius,
                    glow: ov.mosaicGlow,
                    paletteIndex: ov.mosaicPaletteIndex,
                    tintTop: ov.bgColorValue != null
                        ? Color(ov.bgColorValue!)
                        : null,
                    tintBot: ov.bgGradientValue != null
                        ? Color(ov.bgGradientValue!)
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }
    final fxBaseR = ov.borderRadius ?? widget.radius ?? 14.0;
    final fxRadius = hasCornerRadii
        ? BorderRadius.only(
            topLeft: Radius.circular(ov.rTL ?? fxBaseR),
            topRight: Radius.circular(ov.rTR ?? fxBaseR),
            bottomRight: Radius.circular(ov.rBR ?? fxBaseR),
            bottomLeft: Radius.circular(ov.rBL ?? fxBaseR),
          )
        : BorderRadius.circular(fxBaseR);
    out = wrapStudioSurfaceAndGraphicFxLayers(
      ov: ov,
      borderRadius: fxRadius,
      includeOuter: false,
      child: out,
    );
    if (ov.leafGlassFrame) {
      final baseR = ov.rTL ?? ov.borderRadius ?? widget.radius ?? 24.0;
      out = Container(
        padding: const EdgeInsets.all(4.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(baseR),
            topRight: Radius.circular(ov.rTR ?? 2.0),
            bottomRight: Radius.circular(ov.rBR ?? baseR),
            bottomLeft: Radius.circular(ov.rBL ?? 2.0),
          ),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white.withValues(alpha: 0.40),
              Colors.white.withValues(alpha: 0.14),
            ],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.78),
            width: 1.15,
          ),
          boxShadow: [
            BoxShadow(
              color: Color(
                ov.shadowColorValue ?? ov.bgColorValue ?? 0x44006CE0,
              ).withValues(alpha: 0.28),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular((baseR - 4).clamp(4.0, 28.0)),
            topRight: Radius.circular(ov.rTR ?? 2.0),
            bottomRight: Radius.circular((baseR - 4).clamp(4.0, 28.0)),
            bottomLeft: Radius.circular(ov.rBL ?? 2.0),
          ),
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              out,
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _RuntimeLeafWaveSheenPainter()),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (ov.cornerFlares) {
      out = Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [
          out,
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _RuntimeCornerFlaresPainter(
                  accent: ov.borderColorValue != null
                      ? Color(ov.borderColorValue!)
                      : Colors.white,
                ),
              ),
            ),
          ),
        ],
      );
    }
    if (ov.shadowBlur > 0 || ov.secondaryShadowColorValue != null) {
      final shBlur = ov.shadowBlur > 0 ? ov.shadowBlur : 16.0;
      final baseR = ov.borderRadius ?? widget.radius ?? 0;
      final shRad = hasCornerRadii
          ? BorderRadius.only(
              topLeft: Radius.circular(ov.rTL ?? baseR),
              topRight: Radius.circular(ov.rTR ?? baseR),
              bottomRight: Radius.circular(ov.rBR ?? baseR),
              bottomLeft: Radius.circular(ov.rBL ?? baseR),
            )
          : BorderRadius.circular(baseR);
      out = Container(
        decoration: BoxDecoration(
          borderRadius: shRad,
          boxShadow: [
            if (ov.shadowBlur > 0)
              BoxShadow(
                color: ov.shadowColorValue != null
                    ? Color(ov.shadowColorValue!)
                    : const Color(0x66000000),
                blurRadius: shBlur,
                offset: Offset(0, shBlur / 3),
              ),
            if (ov.secondaryShadowColorValue != null)
              BoxShadow(
                color: Color(ov.secondaryShadowColorValue!),
                blurRadius: shBlur * 1.15,
                spreadRadius: 1.0,
                offset: Offset(0, -shBlur * 0.22),
              ),
          ],
        ),
        child: out,
      );
    }
    if (ov.fxPreset > 0) {
      out = StudioElementFxWrapper(
        fxPreset: ov.fxPreset,
        radius: ov.borderRadius ?? widget.radius ?? 14.0,
        frostBlur: ov.frostBlur,
        depthZ: ov.depthZ,
        theme: ctrl.effectiveDesignTheme,
        child: out,
      );
    }
    if (ov.blur > 0) {
      out = ImageFiltered(
        imageFilter: ui.ImageFilter.blur(
          sigmaX: ov.blur,
          sigmaY: ov.blur,
          tileMode: ui.TileMode.decal,
        ),
        child: out,
      );
    }
    if (ov.animType != DebugAnimType.none) {
      out = StudioAnimWrapper(
        animType: ov.animType,
        speed: ov.animSpeed,
        curveIndex: ov.motionCurveIndex,
        delayMs: ov.animDelayMs,
        once: ov.animOnce,
        child: out,
      );
    }
    final zScale = ov.zLayer == 1 ? 1.03 : (ov.zLayer == -1 ? 0.96 : 1.0);
    final scaleHeightPaint = widget.label == 'Portrait';
    if (ov.widthScale != 1.0 ||
        (scaleHeightPaint && ov.heightScale != 1.0) ||
        ov.scale != 1.0 ||
        zScale != 1.0) {
      final ax = ov.widthAnchor < 0
          ? -1.0
          : ov.widthAnchor > 0
          ? 1.0
          : 0.0;
      out = Transform.scale(
        alignment: Alignment(ax, ov.heightAnchorBottom ? 1.0 : 0.0),
        scaleX: ov.scale * ov.widthScale * zScale,
        scaleY: ov.scale * (scaleHeightPaint ? ov.heightScale : 1.0) * zScale,
        child: out,
      );
    }
    if (ov.frostBlur > 0.1) {
      final baseR = ov.borderRadius ?? widget.radius ?? 14.0;
      final frostRadius = hasCornerRadii
          ? BorderRadius.only(
              topLeft: Radius.circular(ov.rTL ?? baseR),
              topRight: Radius.circular(ov.rTR ?? baseR),
              bottomRight: Radius.circular(ov.rBR ?? baseR),
              bottomLeft: Radius.circular(ov.rBL ?? baseR),
            )
          : BorderRadius.circular(baseR);
      out = ClipRRect(
        borderRadius: frostRadius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(
            sigmaX: ov.frostBlur,
            sigmaY: ov.frostBlur,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: frostRadius,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.24),
                width: 0.8,
              ),
              color: Colors.white.withValues(alpha: ov.glassOpacity),
            ),
            child: out,
          ),
        ),
      );
    }
    // Outer glow & rainbow RGB edge bloom render AFTER frost clip so blur never chops them.
    out = wrapStudioSurfaceAndGraphicFxLayers(
      ov: ov,
      borderRadius: fxRadius,
      includeInner: false,
      child: out,
    );
    if (ov.specularSheen > 0.01) {
      final lx = (-ov.tiltYDeg / 35.0).clamp(-1.0, 1.0);
      final ly = (-ov.tiltXDeg / 35.0).clamp(-1.0, 1.0);
      final baseR = ov.borderRadius ?? widget.radius ?? 14.0;
      final sheenRadius = hasCornerRadii
          ? BorderRadius.only(
              topLeft: Radius.circular(ov.rTL ?? baseR),
              topRight: Radius.circular(ov.rTR ?? baseR),
              bottomRight: Radius.circular(ov.rBR ?? baseR),
              bottomLeft: Radius.circular(ov.rBL ?? baseR),
            )
          : BorderRadius.circular(baseR);
      out = Stack(
        fit: StackFit.passthrough,
        children: [
          out,
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: sheenRadius,
                  gradient: LinearGradient(
                    begin: Alignment(lx - 0.8, ly - 0.8),
                    end: Alignment(lx + 0.8, ly + 0.8),
                    colors: [
                      Colors.white.withValues(
                        alpha: (0.48 * ov.specularSheen).clamp(0.0, 0.7),
                      ),
                      Colors.transparent,
                      Colors.white.withValues(
                        alpha: (0.14 * ov.specularSheen).clamp(0.0, 0.35),
                      ),
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }
    if (ov.cornerSmoothing > 0.05) {
      final baseR = ov.borderRadius ?? widget.radius ?? 14.0;
      final mult = 1.0 + ov.cornerSmoothing * 0.45;
      final sqBorderRadius = hasCornerRadii
          ? BorderRadius.only(
              topLeft: Radius.circular((ov.rTL ?? baseR) * mult),
              topRight: Radius.circular((ov.rTR ?? baseR) * mult),
              bottomRight: Radius.circular((ov.rBR ?? baseR) * mult),
              bottomLeft: Radius.circular((ov.rBL ?? baseR) * mult),
            )
          : BorderRadius.circular(baseR * mult);
      out = ClipPath(
        clipper: ShapeBorderClipper(
          shape: ContinuousRectangleBorder(borderRadius: sqBorderRadius),
        ),
        child: out,
      );
    }
    if (ov.shapeMaskIndex > 0) {
      out = ClipPath(
        clipper: _RuntimeShapeMaskClipper(ov.shapeMaskIndex),
        child: out,
      );
    }
    if (ov.matcapPreset > 0 || ov.fresnelRim > 0.01) {
      final baseR = ov.borderRadius ?? widget.radius ?? 14.0;
      final matRadius = hasCornerRadii
          ? BorderRadius.only(
              topLeft: Radius.circular(ov.rTL ?? baseR),
              topRight: Radius.circular(ov.rTR ?? baseR),
              bottomRight: Radius.circular(ov.rBR ?? baseR),
              bottomLeft: Radius.circular(ov.rBL ?? baseR),
            )
          : BorderRadius.circular(baseR);
      final rimCol = ov.matcapPreset == 2
          ? const Color(0xFFFDE68A)
          : ov.matcapPreset == 3
          ? const Color(0xFF93C5FD)
          : const Color(0xFFFFFFFF);
      out = Stack(
        fit: StackFit.passthrough,
        children: [
          out,
          if (ov.fresnelRim > 0.01)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: matRadius,
                    border: Border.all(
                      color: rimCol.withValues(
                        alpha: (0.65 * ov.fresnelRim).clamp(0.0, 0.85),
                      ),
                      width: (1.0 + 1.8 * ov.fresnelRim),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: rimCol.withValues(
                          alpha: (0.28 * ov.fresnelRim).clamp(0.0, 0.45),
                        ),
                        blurRadius: 10.0 * ov.fresnelRim,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    }
    if (ov.rotationDeg != 0.0) {
      out = Transform.rotate(angle: ov.rotationDeg * math.pi / 180, child: out);
    }
    if (ov.tiltXDeg != 0.0 || ov.tiltYDeg != 0.0 || ov.depthZ != 0.0) {
      final zScaleFactor = (1.0 + ov.depthZ / 420.0).clamp(0.65, 1.45);
      final m = Matrix4.identity()
        ..setEntry(3, 2, ov.perspectiveDepth)
        ..rotateX(ov.tiltXDeg * math.pi / 180)
        ..rotateY(ov.tiltYDeg * math.pi / 180)
        ..setEntry(0, 0, zScaleFactor)
        ..setEntry(1, 1, zScaleFactor);
      out = Transform(alignment: Alignment.center, transform: m, child: out);
      if (ov.depthZ > 4.0) {
        out = DecoratedBox(
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: (ov.depthZ / 260.0).clamp(0.08, 0.45),
                ),
                blurRadius: (ov.depthZ * 0.25).clamp(4.0, 28.0),
                offset: Offset(0, (ov.depthZ * 0.14).clamp(2.0, 18.0)),
              ),
            ],
          ),
          child: out,
        );
      }
    }
    if (ov.extrudeDepth > 0.1) {
      final azRad = ov.lightAzimuthDeg * math.pi / 180.0;
      final shDx = -math.cos(azRad);
      final shDy = -math.sin(azRad);
      out = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(ov.borderRadius ?? 14.0),
          boxShadow: [
            BoxShadow(
              color: Color(
                ov.borderColorValue ?? 0xFF0F172A,
              ).withValues(alpha: 0.72),
              blurRadius: 0.5,
              offset: Offset(
                shDx * (ov.extrudeDepth * 0.45),
                shDy * (ov.extrudeDepth * 0.45),
              ),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.36),
              blurRadius: ov.extrudeDepth * 0.9,
              offset: Offset(shDx * ov.extrudeDepth, shDy * ov.extrudeDepth),
            ),
          ],
        ),
        child: out,
      );
    }
    if (ov.dx != 0.0 || ov.dy != 0.0) {
      out = Transform.translate(offset: Offset(ov.dx, ov.dy), child: out);
    }
    if (ov.scrollParallax.abs() > 0.01) {
      out = StudioScrollParallaxWrapper(factor: ov.scrollParallax, child: out);
    }
    if (ov.scrollStoryEnabled) {
      out = StudioScrollStoryWrapper(
        storyOverride: ov,
        previewScrollPx: ctrl.studioScrollPreviewPx,
        child: out,
      );
    }
    if (ov.zLayer == 1) {
      out = Container(
        decoration: const BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Color(0x40000000),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: out,
      );
    }
    final effectiveOpacity = ov.opacity * (ov.zLayer == -1 ? 0.82 : 1.0);
    if (effectiveOpacity < 0.99) {
      out = Opacity(opacity: effectiveOpacity.clamp(0.05, 1.0), child: out);
    }
    if (ov.blendModeIndex > 0) {
      const blendModes = <BlendMode>[
        BlendMode.srcOver,
        BlendMode.multiply,
        BlendMode.screen,
        BlendMode.overlay,
        BlendMode.softLight,
        BlendMode.darken,
      ];
      final mode =
          blendModes[ov.blendModeIndex.clamp(0, blendModes.length - 1)];
      final tintCol = Color(
        ov.imgTintColorValue ?? ov.bgColorValue ?? 0x386366F1,
      );
      out = ColorFiltered(
        colorFilter: ColorFilter.mode(tintCol, mode),
        child: out,
      );
    }
    return out;
  }

  Widget _withPressFeedback(Widget child, ElementOverride ov) {
    final hasScale = ov.pressScale < 0.999;
    final hasLift = ov.hoverLift > 0.05;
    final hasTint = ov.pressBgColorValue != null;
    final hasVariant = ov.variantToggleEnabled;
    if (!hasScale && !hasLift && !hasTint && !hasVariant) return child;
    final active = _pressed || _hovered || (hasVariant && _variantActive);
    final curve = resolveStudioCurve(ov.motionCurveIndex);
    final liftY = _pressed
        ? -(ov.hoverLift * 0.5)
        : (active ? -math.max(ov.hoverLift, hasVariant ? 4.0 : 0.0) : 0.0);
    Widget inner = child;
    if (hasTint || (hasVariant && _variantActive)) {
      final tintCol = Color(ov.pressBgColorValue ?? 0xFF38BDF8);
      inner = Stack(
        fit: StackFit.passthrough,
        children: [
          inner,
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(ov.borderRadius ?? 14),
                  color: active
                      ? tintCol.withValues(alpha: 0.22)
                      : Colors.transparent,
                  border: (hasVariant && _variantActive)
                      ? Border.all(color: tintCol, width: 1.8)
                      : null,
                ),
              ),
            ),
          ),
        ],
      );
    }
    if (hasLift || hasVariant) {
      inner = AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        decoration: active
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(ov.borderRadius ?? 14),
                boxShadow: [
                  BoxShadow(
                    color: Color(
                      ov.pressBgColorValue ?? 0xFF38BDF8,
                    ).withValues(alpha: 0.28),
                    blurRadius: math.max(ov.hoverLift, 4.0) * 1.8,
                    offset: Offset(0, math.max(ov.hoverLift, 4.0) * 0.6),
                  ),
                ],
              )
            : null,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: liftY),
          duration: const Duration(milliseconds: 220),
          curve: curve,
          builder: (_, dy, c) =>
              Transform.translate(offset: Offset(0.0, dy), child: c),
          child: inner,
        ),
      );
    }
    if (hasScale || (hasVariant && _variantActive)) {
      final targetScale = _pressed
          ? ov.pressScale
          : (hasVariant && _variantActive ? 1.04 : 1.0);
      inner = AnimatedScale(
        scale: targetScale,
        duration: const Duration(milliseconds: 160),
        curve: curve,
        child: inner,
      );
    }
    return MouseRegion(
      onEnter: (_) {
        if (mounted && !_hovered) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (mounted && _hovered) setState(() => _hovered = false);
      },
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) {
          if (mounted && !_pressed) setState(() => _pressed = true);
        },
        onPointerUp: (_) {
          if (!mounted) return;
          setState(() {
            _pressed = false;
            if (ov.variantToggleEnabled) _variantActive = !_variantActive;
          });
        },
        onPointerCancel: (_) {
          if (mounted && _pressed) setState(() => _pressed = false);
        },
        child: inner,
      ),
    );
  }

  Widget _wrapPhysicsAndLookAt(Widget child, ElementOverride ov) {
    var res = child;
    if (ov.followCursor3D) {
      res = StudioLookAt3DWrapper(
        perspectiveDepth: ov.perspectiveDepth,
        child: res,
      );
    }
    if (ov.springDragEnabled) {
      res = StudioSpringDragWrapper(
        stiffness: ov.springStiffness,
        damping: ov.springDamping,
        child: res,
      );
    }
    return res;
  }
}

/// Renders all visible front-layer Studio shapes (`zLayer >= 0`) inside User
/// Edition so every vector/card/splash/mosaic shape pushed from Studio appears
/// identically without dragging interactive Studio editor panels into User APK.
class StudioRuntimeFrontShapesOverlay extends StatelessWidget {
  const StudioRuntimeFrontShapesOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = LayoutDebugController.instance;
    return ListenableBuilder(
      listenable: ctrl,
      builder: (_, _) {
        final frontShapes =
            ctrl.shapes.where((s) => !s.hidden && s.zLayer >= 0).toList()
              ..sort((a, b) => a.zLayer.compareTo(b.zLayer));
        if (frontShapes.isEmpty) return const SizedBox.shrink();
        return Positioned.fill(
          key: const ValueKey('canvas-shapes-layer'),
          child: IgnorePointer(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (final shape in frontShapes)
                  Positioned(
                    key: ValueKey('canvas-shape-${shape.id}'),
                    left: shape.x,
                    top: shape.y,
                    child: buildStudioRuntimeShape(shape),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

FontWeight _runtimeShapeWeight(int level) => switch (level.clamp(0, 3)) {
  0 => FontWeight.w400,
  1 => FontWeight.w600,
  2 => FontWeight.w700,
  _ => FontWeight.w900,
};

/// Renders any [StudioShape] (back or front layer) at full fidelity without
/// depending on Studio-only SVG/Lottie/Video packages.
Widget buildStudioRuntimeShape(StudioShape shape) {
  if (shape.hidden) return const SizedBox.shrink();
  final ctrl = LayoutDebugController.instance;
  final shapeOv = ctrl.overrideFor(shape.id);
  final textId = '${shape.id}:Text';
  final textOv = ctrl.overrideFor(textId);
  final label = ctrl.effectiveText(textId, shape.text);
  final grad = _buildRuntimeShapeGradient(shape);
  final curatedIcon = studioCuratedIconById(shape.iconId);

  Widget? textChild;
  if (label.isNotEmpty) {
    final baseStyle = TextStyle(
      color: Color(textOv.textColorValue ?? shape.textColorValue ?? 0xFFFFFFFF),
      fontSize: (shape.fontSize + textOv.fontSizeDelta).clamp(8.0, 72.0),
      fontFamily: textOv.fontFamily ?? shape.fontFamily,
      fontWeight:
          textOv.resolvedFontWeight ??
          _runtimeShapeWeight(shape.fontWeightLevel),
      letterSpacing: shape.letterSpacing + textOv.letterSpacingDelta,
      fontStyle: shape.textItalic ? FontStyle.italic : FontStyle.normal,
      shadows: shape.textShadowBlur > 0.2
          ? [
              Shadow(
                color: Colors.black.withValues(alpha: 0.55),
                blurRadius: shape.textShadowBlur,
                offset: const Offset(0, 2),
              ),
            ]
          : null,
    );
    textChild = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text(
        shape.textAllCaps ? label.toUpperCase() : label,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: baseStyle,
      ),
    );
    if (shape.textGradientStart != null && shape.textGradientEnd != null) {
      textChild = ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => LinearGradient(
          colors: [
            Color(shape.textGradientStart!),
            if (shape.textGradientMid != null) Color(shape.textGradientMid!),
            Color(shape.textGradientEnd!),
          ],
        ).createShader(bounds),
        child: textChild,
      );
    }
  }

  final content = (curatedIcon != null && textChild != null)
      ? Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              curatedIcon,
              size: shape.iconSize.clamp(10.0, 140.0),
              color: Color(
                shape.iconColorValue ?? shape.textColorValue ?? 0xFFFFFFFF,
              ),
            ),
            const SizedBox(height: 2),
            textChild,
          ],
        )
      : (curatedIcon != null
            ? Icon(
                curatedIcon,
                size: shape.iconSize.clamp(10.0, 140.0),
                color: Color(
                  shape.iconColorValue ?? shape.textColorValue ?? 0xFFFFFFFF,
                ),
              )
            : textChild);

  Widget body = SizedBox(
    width: shape.width,
    height: shape.height,
    child: Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _RuntimeShapePainter(shape: shape, shaderSpec: grad),
          ),
        ),
        if (content != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: content,
          ),
      ],
    ),
  );

  if (shape.kind != StudioShapeKind.dividerBand &&
      shape.kind != StudioShapeKind.line &&
      (shapeOv.surfacePatternType > 0 ||
          shapeOv.frostBlur > 0.1 ||
          shapeOv.bevelIntensity > 0.01 ||
          shapeOv.outerGlowBlur > 0.1 ||
          shapeOv.innerShadowBlur > 0.1 ||
          shapeOv.rainbowEdgeGlow > 0.01)) {
    body = wrapStudioSurfaceAndGraphicFxLayers(
      ov: shapeOv,
      borderRadius: BorderRadius.circular(
        shape.cornerRadius.clamp(
          0.0,
          math.max(0.0, math.min(shape.width, shape.height) / 2),
        ),
      ),
      child: body,
    );
  }

  if (shape.blurSigma > 0.2) {
    body = ImageFiltered(
      imageFilter: ui.ImageFilter.blur(
        sigmaX: shape.blurSigma,
        sigmaY: shape.blurSigma,
        tileMode: ui.TileMode.decal,
      ),
      child: body,
    );
  }
  if (shape.opacity < 0.995) {
    body = Opacity(opacity: shape.opacity.clamp(0.05, 1.0), child: body);
  }
  if (shape.rotationDeg.abs() > 0.2) {
    body = Transform.rotate(
      angle: shape.rotationDeg * math.pi / 180.0,
      child: body,
    );
  }
  if (shape.animType != DebugAnimType.none) {
    body = StudioAnimWrapper(
      animType: shape.animType,
      speed: shape.animSpeed,
      child: body,
    );
  }
  return body;
}

Gradient? _buildRuntimeShapeGradient(StudioShape s) {
  final List<Color> colors;
  final List<double> stops;
  if (s.gradientStops.length >= 2) {
    final sorted = List<StudioGradientStop>.from(s.gradientStops)
      ..sort((a, b) => a.pos.compareTo(b.pos));
    colors = [for (final st in sorted) Color(st.color)];
    stops = [for (final st in sorted) st.pos.clamp(0.0, 1.0)];
  } else if (s.fillGradientValue != null || s.fillMidValue != null) {
    final cStart = Color(s.fillValue);
    final cEnd = Color(s.fillGradientValue ?? s.fillValue);
    colors = <Color>[
      cStart,
      if (s.fillMidValue != null) Color(s.fillMidValue!),
      cEnd,
    ];
    stops = colors.length == 3 ? const [0.0, 0.5, 1.0] : const [0.0, 1.0];
  } else {
    return null;
  }
  if (s.gradientType == 1) {
    return RadialGradient(colors: colors, stops: stops, radius: 0.72);
  }
  if (s.gradientType == 2) {
    return SweepGradient(colors: colors, stops: stops);
  }
  final rad = s.gradientAngleDeg * math.pi / 180.0;
  final dx = math.cos(rad);
  final dy = math.sin(rad);
  return LinearGradient(
    colors: colors,
    stops: stops,
    begin: Alignment(-dx, -dy),
    end: Alignment(dx, dy),
  );
}

class _RuntimeShapePainter extends CustomPainter {
  const _RuntimeShapePainter({required this.shape, this.shaderSpec});

  final StudioShape shape;
  final Gradient? shaderSpec;

  Path _buildPath(Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path();
    switch (shape.kind) {
      case StudioShapeKind.ellipse:
      case StudioShapeKind.glowOrb:
      case StudioShapeKind.goldRingBadge:
        path.addOval(Offset.zero & size);
        return path;
      case StudioShapeKind.pill:
      case StudioShapeKind.capsulePortal:
        path.addRRect(
          RRect.fromRectAndRadius(
            Offset.zero & size,
            Radius.circular(math.min(w, h) / 2),
          ),
        );
        return path;
      case StudioShapeKind.rect:
      case StudioShapeKind.neumorphCard:
      case StudioShapeKind.neonBacklitCard:
      case StudioShapeKind.mosaicTile:
        path.addRRect(
          RRect.fromRectAndRadius(
            Offset.zero & size,
            Radius.circular(
              shape.cornerRadius.clamp(0.0, math.max(0.0, math.min(w, h) / 2)),
            ),
          ),
        );
        return path;
      case StudioShapeKind.leafBanner:
        path.addRRect(
          RRect.fromRectAndCorners(
            Offset.zero & size,
            topLeft: Radius.circular(math.min(w, h) * 0.34),
            topRight: const Radius.circular(3.0),
            bottomRight: Radius.circular(math.min(w, h) * 0.34),
            bottomLeft: const Radius.circular(3.0),
          ),
        );
        return path;
      case StudioShapeKind.waterSplash:
        path.moveTo(w * 0.14, h * 0.45);
        path.cubicTo(
          w * 0.02,
          h * 0.18,
          w * 0.34,
          h * 0.02,
          w * 0.56,
          h * 0.12,
        );
        path.cubicTo(
          w * 0.86,
          h * 0.05,
          w * 0.99,
          h * 0.32,
          w * 0.86,
          h * 0.58,
        );
        path.cubicTo(
          w * 0.96,
          h * 0.86,
          w * 0.68,
          h * 0.98,
          w * 0.44,
          h * 0.88,
        );
        path.cubicTo(
          w * 0.18,
          h * 0.96,
          w * 0.04,
          h * 0.72,
          w * 0.14,
          h * 0.45,
        );
        path.close();
        return path;
      case StudioShapeKind.triangle:
        path
          ..moveTo(w / 2, 0)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        return path;
      case StudioShapeKind.star:
        final cx = w / 2;
        final cy = h / 2;
        final outer = math.min(w, h) * 0.48;
        final inner = outer * 0.45;
        for (var i = 0; i < 10; i++) {
          final a = -math.pi / 2 + i * math.pi / 5;
          final r = i.isEven ? outer : inner;
          final px = cx + r * math.cos(a);
          final py = cy + r * math.sin(a);
          if (i == 0) {
            path.moveTo(px, py);
          } else {
            path.lineTo(px, py);
          }
        }
        path.close();
        return path;
      case StudioShapeKind.polygon:
        final n = shape.sides.clamp(3, 12);
        final cx = w / 2;
        final cy = h / 2;
        final r = math.min(w, h) * 0.48;
        for (var i = 0; i < n; i++) {
          final a = -math.pi / 2 + i * 2 * math.pi / n;
          final px = cx + r * math.cos(a);
          final py = cy + r * math.sin(a);
          if (i == 0) {
            path.moveTo(px, py);
          } else {
            path.lineTo(px, py);
          }
        }
        path.close();
        return path;
      case StudioShapeKind.wave:
        final cycles = shape.pointsCount.clamp(2, 12);
        final amp = h * shape.waveAmplitude.clamp(0.05, 0.42);
        final step = w / cycles;
        path.moveTo(0, h * 0.5);
        for (var i = 0; i < cycles; i++) {
          final x0 = i * step;
          final xMid = x0 + step * 0.5;
          final x1 = x0 + step;
          final dir = i.isEven ? -1.0 : 1.0;
          path.quadraticBezierTo(xMid, h * 0.5 + dir * amp, x1, h * 0.5);
        }
        path.lineTo(w, h);
        path.lineTo(0, h);
        path.close();
        return path;
      case StudioShapeKind.arrow:
        path
          ..moveTo(2, h * 0.35)
          ..lineTo(w * 0.6, h * 0.35)
          ..lineTo(w * 0.6, h * 0.08)
          ..lineTo(math.max(4.0, w - 2), h * 0.5)
          ..lineTo(w * 0.6, h * 0.92)
          ..lineTo(w * 0.6, h * 0.65)
          ..lineTo(2, h * 0.65)
          ..close();
        return path;
      case StudioShapeKind.starburst:
      case StudioShapeKind.flowerBlob:
        final pts = shape.pointsCount.clamp(6, 24);
        final cx = w / 2;
        final cy = h / 2;
        final outer = math.max(1.0, math.min(w, h) * 0.48);
        final inner =
            outer * (shape.kind == StudioShapeKind.flowerBlob ? 0.72 : 0.52);
        for (var i = 0; i < pts * 2; i++) {
          final a = -math.pi / 2 + i * math.pi / pts;
          final r = i.isEven ? outer : inner;
          final px = cx + r * math.cos(a);
          final py = cy + r * math.sin(a);
          if (i == 0) {
            path.moveTo(px, py);
          } else {
            path.lineTo(px, py);
          }
        }
        path.close();
        return path;
      case StudioShapeKind.ribbon:
        path
          ..moveTo(0, h * 0.25)
          ..quadraticBezierTo(w * 0.5, 0, w, h * 0.25)
          ..lineTo(w, h * 0.75)
          ..quadraticBezierTo(w * 0.5, h, 0, h * 0.75)
          ..close();
        return path;
      case StudioShapeKind.dividerBand:
        return StudioDividerPathBuilder.buildPath(
          dividerIndex: shape.pointsCount.clamp(1, 18),
          size: size,
          bandHeight: size.height,
          edge: shape.skewDeg < 0 ? 1 : 0,
        );
      default:
        path.addRRect(
          RRect.fromRectAndRadius(
            Offset.zero & size,
            Radius.circular(
              shape.cornerRadius.clamp(0.0, math.max(0.0, math.min(w, h) / 2)),
            ),
          ),
        );
        return path;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildPath(size);
    if (shape.shadowBlur > 0.2) {
      canvas.drawPath(
        path.shift(Offset(shape.shadowDx, shape.shadowDy)),
        Paint()
          ..color = Color(shape.shadowColorValue)
          ..style = PaintingStyle.fill
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, shape.shadowBlur),
      );
    }
    for (final sh in shape.shadows) {
      if (sh.inset || sh.blur <= 0.1) continue;
      canvas.drawPath(
        path.shift(Offset(sh.dx, sh.dy)),
        Paint()
          ..color = Color(sh.color)
          ..style = PaintingStyle.fill
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            sh.blur.clamp(0.5, 64.0),
          ),
      );
    }
    if (shape.kind == StudioShapeKind.dividerBand) {
      final dividerLayers = StudioDividerPathBuilder.buildLayers(
        dividerIndex: shape.pointsCount.clamp(1, 18),
        size: size,
        bandHeight: size.height,
        edge: shape.skewDeg < 0 ? 1 : 0,
      );
      if (dividerLayers.length > 1) {
        for (var i = 0; i < dividerLayers.length - 1; i++) {
          final layer = dividerLayers[i];
          final layerPaint = Paint()..style = PaintingStyle.fill;
          if (shaderSpec != null) {
            layerPaint
              ..shader = shaderSpec!.createShader(Offset.zero & size)
              ..colorFilter = ColorFilter.mode(
                Colors.white.withValues(alpha: layer.opacity.clamp(0.0, 1.0)),
                BlendMode.modulate,
              );
          } else {
            final baseColor = Color(shape.fillValue);
            layerPaint.color = baseColor.withValues(
              alpha: (baseColor.a * layer.opacity).clamp(0.0, 1.0),
            );
          }
          canvas.drawPath(layer.path, layerPaint);
        }
      }
    }
    if (shape.kind == StudioShapeKind.line) {
      canvas.drawLine(
        Offset(0, size.height / 2),
        Offset(size.width, size.height / 2),
        Paint()
          ..color = Color(shape.strokeValue)
          ..strokeWidth = shape.strokeWidth <= 0 ? 3.0 : shape.strokeWidth
          ..strokeCap = StrokeCap.round,
      );
      return;
    }
    if (shape.kind != StudioShapeKind.text) {
      final fillPaint = Paint()..style = PaintingStyle.fill;
      if (shaderSpec != null) {
        fillPaint.shader = shaderSpec!.createShader(Offset.zero & size);
      } else {
        fillPaint.color = Color(shape.fillValue);
      }
      canvas.drawPath(path, fillPaint);
    }

    final insetShadows = shape.shadows.where((s) => s.inset).toList();
    if (insetShadows.isNotEmpty) {
      canvas.save();
      canvas.clipPath(path);
      for (final sh in insetShadows) {
        final effBlur = sh.blur.clamp(0.5, 48.0);
        final pad = effBlur * 2.0 + sh.dx.abs() + sh.dy.abs() + 24.0;
        final hole = Path()
          ..fillType = PathFillType.evenOdd
          ..addRect((Offset.zero & size).inflate(pad))
          ..addPath(path, Offset(sh.dx, sh.dy));
        canvas.drawPath(
          hole,
          Paint()
            ..color = Color(sh.color)
            ..style = PaintingStyle.fill
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, effBlur),
        );
      }
      canvas.restore();
    }

    if (shape.glossIntensity > 0.02 &&
        shape.kind != StudioShapeKind.leafBanner) {
      canvas.save();
      canvas.clipPath(path);
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height * 0.45),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(
                alpha: (0.45 * shape.glossIntensity).clamp(0.0, 0.7),
              ),
              Colors.white.withValues(alpha: 0.0),
            ],
          ).createShader(Offset.zero & size),
      );
      canvas.restore();
    }
    if (shape.kind == StudioShapeKind.leafBanner) {
      final outerR = math.min(size.width, size.height) * 0.34;
      final outerPath = Path()
        ..addRRect(
          RRect.fromRectAndCorners(
            Offset.zero & size,
            topLeft: Radius.circular(outerR),
            topRight: const Radius.circular(3.0),
            bottomRight: Radius.circular(outerR),
            bottomLeft: const Radius.circular(3.0),
          ),
        );
      final sleeveRect = (Offset.zero & size).deflate(4.5);
      final innerPath = Path()
        ..addRRect(
          RRect.fromRectAndCorners(
            sleeveRect,
            topLeft: Radius.circular((outerR - 4).clamp(4.0, 48.0)),
            topRight: const Radius.circular(2.0),
            bottomRight: Radius.circular((outerR - 4).clamp(4.0, 48.0)),
            bottomLeft: const Radius.circular(2.0),
          ),
        );
      canvas.drawPath(
        outerPath,
        Paint()..color = Colors.white.withValues(alpha: 0.24),
      );
      canvas.drawPath(
        outerPath,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.15,
      );
      canvas.save();
      canvas.clipPath(innerPath);
      canvas.drawRect(
        sleeveRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(shape.fillValue),
              Color(shape.fillGradientValue ?? shape.fillValue),
            ],
          ).createShader(sleeveRect),
      );
      const _RuntimeLeafWaveSheenPainter().paint(canvas, sleeveRect.size);
      canvas.restore();
      const _RuntimeCornerFlaresPainter(
        accent: Colors.white,
      ).paint(canvas, size);
    } else if (shape.kind == StudioShapeKind.waterSplash) {
      canvas.save();
      canvas.clipPath(path);
      canvas.drawOval(
        Rect.fromLTWH(
          size.width * 0.18,
          size.height * 0.14,
          size.width * 0.34,
          size.height * 0.18,
        ),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.restore();
    } else if (shape.kind == StudioShapeKind.mosaicTile) {
      canvas.save();
      canvas.clipPath(path);
      const StudioRuntimeMosaicOverlayPainter(
        gap: 4.5,
        cornerRadius: 7.0,
        glow: 0.85,
        paletteIndex: 1,
      ).paint(canvas, size);
      canvas.restore();
    }
    if (shape.strokeWidth > 0.1) {
      canvas.drawPath(
        path,
        Paint()
          ..color = Color(shape.strokeValue)
          ..style = PaintingStyle.stroke
          ..strokeWidth = shape.strokeWidth
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RuntimeShapePainter old) =>
      old.shape != shape || old.shaderSpec != shaderSpec;
}

class StudioRuntimeMosaicOverlayPainter extends CustomPainter {
  const StudioRuntimeMosaicOverlayPainter({
    this.tileW,
    this.tileH,
    this.gap = 5.0,
    this.cornerRadius = 8.0,
    this.glow = 0.78,
    this.paletteIndex = 0,
    this.tintTop,
    this.tintBot,
  });

  final double? tileW;
  final double? tileH;
  final double gap;
  final double cornerRadius;
  final double glow;
  final int paletteIndex;
  final Color? tintTop;
  final Color? tintBot;

  List<Color> _paletteColors() {
    switch (paletteIndex) {
      case 1:
        return const [
          Color(0xFF3FA629),
          Color(0xFF3ED416),
          Color(0xFFCFEA15),
          Color(0xFF8BE23E),
        ];
      case 2:
        return const [
          Color(0xFF8ECBF7),
          Color(0xFF61E5EA),
          Color(0xFF2DD99A),
          Color(0xFF18BA88),
        ];
      case 3:
        return const [
          Color(0xFF0A2E73),
          Color(0xFF0F52BA),
          Color(0xFF38BDF8),
          Color(0xFF7DD3FC),
        ];
      case 4:
        return const [
          Color(0xFF990000),
          Color(0xFFFF0000),
          Color(0xFFFF4D4D),
          Color(0xFFFF9999),
        ];
      case 5:
        return const [
          Color(0xFF60B7FD),
          Color(0xFF7F5AF0),
          Color(0xFFEC4899),
          Color(0xFF3CDCA7),
        ];
      default:
        if (tintTop != null || tintBot != null) {
          final c1 = tintTop ?? tintBot!;
          final c2 = tintBot ?? c1;
          return [c1, c2, Color.lerp(c1, c2, 0.5)!];
        }
        return const [Color(0x55FFFFFF), Color(0x33CBD5E1), Color(0x447DD3FC)];
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 4 || size.height <= 4) return;
    final g = gap.clamp(0.0, 20.0);
    final autoSide = ((math.min(size.width, size.height) - g * 6) / 5.0).clamp(
      12.0,
      72.0,
    );
    final cw = (tileW ?? autoSide)
        .clamp(10.0, math.max(12.0, size.width))
        .toDouble();
    final ch = (tileH ?? cw)
        .clamp(10.0, math.max(12.0, size.height))
        .toDouble();
    final stepX = cw + g;
    final stepY = ch + g;
    final cols = math.max(1, ((size.width + g) / stepX).ceil());
    final rows = math.max(1, ((size.height + g) / stepY).ceil());
    final totalW = cols * cw + (cols - 1) * g;
    final totalH = rows * ch + (rows - 1) * g;
    final startX = (size.width - totalW) / 2;
    final startY = (size.height - totalH) / 2;
    final rad = cornerRadius.clamp(0.0, math.min(cw, ch) * 0.48);

    final colsPal = _paletteColors();
    if (glow > 0.02) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0.15, 0.15),
            radius: 0.9,
            colors: [
              colsPal[1 % colsPal.length].withValues(
                alpha: (0.42 * glow).clamp(0.0, 0.65),
              ),
              colsPal[0].withValues(alpha: (0.28 * glow).clamp(0.0, 0.45)),
              Colors.transparent,
            ],
          ).createShader((Offset.zero & size).deflate(4)),
      );
    }

    final midC = math.max(1.0, (cols - 1) * 0.5);
    final midR = math.max(1.0, (rows - 1) * 0.5);
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final rect = Rect.fromLTWH(
          startX + c * stepX,
          startY + r * stepY,
          cw,
          ch,
        );
        final rr = RRect.fromRectAndRadius(rect, Radius.circular(rad));
        final dx = ((c - midC) / math.max(1.0, midC)).abs();
        final dy = ((r - midR) / math.max(1.0, midR)).abs();
        final centerWeight = (1.0 - (dx * dx + dy * dy) * 0.48).clamp(
          0.18,
          1.0,
        );
        final palClr = colsPal[(c + r) % colsPal.length];
        final tileAlpha = paletteIndex == 0
            ? (0.14 * centerWeight)
            : (0.34 * centerWeight * glow.clamp(0.35, 1.0));
        canvas.drawRRect(
          rr,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.24 * centerWeight),
                palClr.withValues(alpha: tileAlpha),
                Colors.white.withValues(alpha: 0.08 * centerWeight),
              ],
            ).createShader(rect),
        );
        canvas.drawRRect(
          rr,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.46 * centerWeight),
                Colors.white.withValues(alpha: 0.06 * centerWeight),
              ],
            ).createShader(rect)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.85,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant StudioRuntimeMosaicOverlayPainter old) =>
      old.tileW != tileW ||
      old.tileH != tileH ||
      old.gap != gap ||
      old.cornerRadius != cornerRadius ||
      old.glow != glow ||
      old.paletteIndex != paletteIndex ||
      old.tintTop != tintTop ||
      old.tintBot != tintBot;
}

class _RuntimeLeafWaveSheenPainter extends CustomPainter {
  const _RuntimeLeafWaveSheenPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final gloss = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.45)
      ..quadraticBezierTo(
        size.width * 0.48,
        size.height * 0.34,
        0,
        size.height * 0.50,
      )
      ..close();
    canvas.drawPath(
      gloss,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.24),
            Colors.white.withValues(alpha: 0.06),
          ],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _RuntimeLeafWaveSheenPainter old) => false;
}

class _RuntimeCornerFlaresPainter extends CustomPainter {
  const _RuntimeCornerFlaresPainter({this.accent = Colors.white});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    void drawFlare(Offset c) {
      canvas.drawCircle(
        c,
        6.5,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.white.withValues(alpha: 0.72),
              accent.withValues(alpha: 0.22),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: c, radius: 6.5)),
      );
      final ray = Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..strokeWidth = 0.95
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(c.dx - 5.5, c.dy), Offset(c.dx + 5.5, c.dy), ray);
      canvas.drawLine(Offset(c.dx, c.dy - 5.5), Offset(c.dx, c.dy + 5.5), ray);
    }

    drawFlare(Offset(size.width * 0.20, 2));
    drawFlare(Offset(2, size.height * 0.66));
  }

  @override
  bool shouldRepaint(covariant _RuntimeCornerFlaresPainter old) =>
      old.accent != accent;
}

class _RuntimeShapeMaskClipper extends CustomClipper<Path> {
  const _RuntimeShapeMaskClipper(this.maskIndex);

  final int maskIndex;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    switch (maskIndex) {
      case 1:
        return Path()..addOval(Rect.fromLTWH(0, 0, w, h));
      case 2:
        return Path()..addRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(0, 0, w, h),
            topLeft: Radius.circular(w * 0.45),
            topRight: Radius.circular(w * 0.45),
            bottomLeft: const Radius.circular(8),
            bottomRight: const Radius.circular(8),
          ),
        );
      case 3:
        return Path()
          ..moveTo(w / 2, 0)
          ..lineTo(w, h / 2)
          ..lineTo(w / 2, h)
          ..lineTo(0, h / 2)
          ..close();
      default:
        return Path()..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(0, 0, w, h),
            Radius.circular(math.min(w, h) * 0.25),
          ),
        );
    }
  }

  @override
  bool shouldReclip(covariant _RuntimeShapeMaskClipper old) =>
      old.maskIndex != maskIndex;
}

class _RuntimeHeightClip extends StatelessWidget {
  const _RuntimeHeightClip({
    required this.factor,
    required this.child,
    this.alignBottom = false,
    this.borderColor,
    this.borderWidth = 0.0,
    this.radius = 0.0,
  });

  final double factor;
  final Widget child;
  final Color? borderColor;
  final double borderWidth;
  final double radius;
  final bool alignBottom;

  @override
  Widget build(BuildContext context) {
    return _RuntimeHeightClipRenderWidget(
      factor: factor,
      alignBottom: alignBottom,
      borderColor: borderColor,
      borderWidth: borderWidth,
      radius: radius,
      child: child,
    );
  }
}

class _RuntimeHeightClipRenderWidget extends SingleChildRenderObjectWidget {
  const _RuntimeHeightClipRenderWidget({
    required this.factor,
    required this.alignBottom,
    required this.borderColor,
    required this.borderWidth,
    required this.radius,
    required super.child,
  });

  final double factor;
  final bool alignBottom;
  final Color? borderColor;
  final double borderWidth;
  final double radius;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RuntimeHeightClipRender(
        factor: factor,
        alignBottom: alignBottom,
        borderColor: borderColor,
        borderWidth: borderWidth,
        radius: radius,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    _RuntimeHeightClipRender renderObject,
  ) {
    renderObject.factor = factor;
    renderObject.alignBottom = alignBottom;
    renderObject.borderColor = borderColor;
    renderObject.borderWidth = borderWidth;
    renderObject.radius = radius;
  }
}

class _RuntimeHeightClipRender extends RenderProxyBox {
  _RuntimeHeightClipRender({
    required this._factor,
    required this._alignBottom,
    required this._borderColor,
    required this._borderWidth,
    required this._radius,
  });

  Color? _borderColor;
  set borderColor(Color? value) {
    if (value == _borderColor) return;
    _borderColor = value;
    markNeedsPaint();
  }

  double _borderWidth;
  set borderWidth(double value) {
    if (value == _borderWidth) return;
    _borderWidth = value;
    markNeedsPaint();
  }

  double _radius;
  set radius(double value) {
    if (value == _radius) return;
    _radius = value;
    markNeedsPaint();
  }

  double _factor;
  set factor(double value) {
    if (value == _factor) return;
    _factor = value;
    markNeedsLayout();
  }

  bool _alignBottom;
  set alignBottom(bool value) {
    if (value == _alignBottom) return;
    _alignBottom = value;
    markNeedsPaint();
  }

  BoxConstraints _childConstraints(BoxConstraints c) => BoxConstraints(
    minWidth: c.minWidth,
    minHeight: 0.0,
    maxWidth: c.maxWidth,
    maxHeight: c.maxHeight,
  );

  @override
  void performLayout() {
    child!.layout(_childConstraints(constraints), parentUsesSize: true);
    size = Size(child!.size.width, child!.size.height * _factor);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final c = child;
    if (c == null) return Size.zero;
    final s = c.getDryLayout(_childConstraints(constraints));
    return Size(s.width, s.height * _factor);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final c = child;
    if (c == null) return;
    final dy = _alignBottom ? size.height - c.size.height : 0.0;
    context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      (context, offset) => c.paint(context, offset + Offset(0, dy)),
    );
    final stroke = _borderColor;
    if (stroke != null &&
        _borderWidth > 0 &&
        size.width > 1 &&
        size.height > 1) {
      final box = (Offset.zero & size).shift(offset);
      final inset = _borderWidth / 2;
      final rr = RRect.fromRectAndRadius(
        box.deflate(inset),
        Radius.circular(_radius.clamp(0.0, size.shortestSide / 2)),
      );
      context.canvas.drawRRect(
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = stroke
          ..strokeWidth = _borderWidth,
      );
    }
  }
}

class _RuntimeCropBox extends StatelessWidget {
  const _RuntimeCropBox({
    required this.top,
    required this.bottom,
    required this.left,
    required this.right,
    required this.child,
  });

  final double top;
  final double bottom;
  final double left;
  final double right;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return _RuntimeCropBoxRenderWidget(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: child,
    );
  }
}

class _RuntimeCropBoxRenderWidget extends SingleChildRenderObjectWidget {
  const _RuntimeCropBoxRenderWidget({
    required this.top,
    required this.bottom,
    required this.left,
    required this.right,
    required super.child,
  });

  final double top;
  final double bottom;
  final double left;
  final double right;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RuntimeCropBoxRender(top: top, bottom: bottom, left: left, right: right);

  @override
  void updateRenderObject(
    BuildContext context,
    _RuntimeCropBoxRender renderObject,
  ) {
    renderObject
      ..top = top
      ..bottom = bottom
      ..left = left
      ..right = right;
  }
}

class _RuntimeCropBoxRender extends RenderProxyBox {
  _RuntimeCropBoxRender({
    required this._top,
    required this._bottom,
    required this._left,
    required this._right,
  });

  double _top;
  set top(double v) {
    if (v == _top) return;
    _top = v;
    markNeedsLayout();
  }

  double _bottom;
  set bottom(double v) {
    if (v == _bottom) return;
    _bottom = v;
    markNeedsLayout();
  }

  double _left;
  set left(double v) {
    if (v == _left) return;
    _left = v;
    markNeedsLayout();
  }

  double _right;
  set right(double v) {
    if (v == _right) return;
    _right = v;
    markNeedsLayout();
  }

  Size _cropped(Size s) =>
      Size(s.width * (1 - _left - _right), s.height * (1 - _top - _bottom));

  @override
  void performLayout() {
    child!.layout(
      BoxConstraints(
        minWidth: 0.0,
        minHeight: 0.0,
        maxWidth: constraints.maxWidth,
        maxHeight: constraints.maxHeight,
      ),
      parentUsesSize: true,
    );
    size = _cropped(child!.size);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final c = child;
    if (c == null) return Size.zero;
    final s = c.getDryLayout(
      BoxConstraints(
        minWidth: 0.0,
        minHeight: 0.0,
        maxWidth: constraints.maxWidth,
        maxHeight: constraints.maxHeight,
      ),
    );
    return _cropped(s);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final c = child;
    if (c == null) return;
    final shift = Offset(-_left * c.size.width, -_top * c.size.height);
    context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      (context, offset) => c.paint(context, offset + shift),
    );
  }
}
