import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:full_svg_flutter/full_svg_flutter.dart'
    as full_svg
    show AnimatedSvgPicture;
import 'package:lottie/lottie.dart';

import '../services/ai_alert_service.dart';
import '../services/fleet_sync_service.dart';
import 'external_workspace_sheet.dart';
import 'image_studio_editor.dart';
import 'owner_asset_library.dart';
import 'pro_ecosystem_engines.dart';
import 'pro_studio_engines.dart';
import 'reference_ui_decoder.dart';
import 'shade_catalog.dart';
import 'studio_ai_copilot.dart';
import 'studio_bridge_lint.dart';
import 'studio_canva_export_sheet.dart';
import 'studio_codegen.dart';
import 'studio_collab.dart';
import 'studio_controller.dart';
import 'studio_format_exporter.dart';
import 'studio_glass_chrome.dart';
import 'studio_ref_kits_panel.dart';
import 'studio_image_fx.dart';
import 'studio_live_fx_renderer.dart';
import 'studio_menu_presets.dart';
import 'studio_models.dart';
import 'studio_pro_ide_workspace.dart';
import 'studio_svg_lottie_hub.dart'
    show kStudioLottiePresets, kStudioSvgPresets;

/// Optional pinch-to-zoom & pan canvas wrapper + Wireframe Audit + Laptop/TV keyboard & D-Pad shortcuts.
class StudioZoomCanvas extends StatelessWidget {
  const StudioZoomCanvas({super.key, required this.child});

  final Widget child;

  static const _grayscaleFilter = ColorFilter.matrix(<double>[
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ]);

  @override
  Widget build(BuildContext context) {
    final ctrl = LayoutDebugController.instance;
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        Widget out = child;
        if (ctrl.wireframeMode) {
          out = ColorFiltered(colorFilter: _grayscaleFilter, child: out);
        }
        if ((ctrl.canvasZoomScale - 1.0).abs() > 0.01) {
          out = Transform.scale(scale: ctrl.canvasZoomScale, child: out);
        }
        if (ctrl.canvasZoomEnabled) {
          out = InteractiveViewer(
            minScale: 1.0,
            maxScale: 3.5,
            panEnabled: true,
            scaleEnabled: true,
            child: out,
          );
        }
        if (!ctrl.enabled) return out;
        return FocusTraversalGroup(
          child: CallbackShortcuts(
            bindings: <ShortcutActivator, VoidCallback>{
              const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
                  ctrl.undo,
              const SingleActivator(LogicalKeyboardKey.keyY, control: true):
                  ctrl.redo,
              const SingleActivator(LogicalKeyboardKey.arrowLeft): () {
                final id = ctrl.selectedId;
                if (id != null) ctrl.nudgeElement(id, -ctrl.nudgeStep, 0);
              },
              const SingleActivator(LogicalKeyboardKey.arrowRight): () {
                final id = ctrl.selectedId;
                if (id != null) ctrl.nudgeElement(id, ctrl.nudgeStep, 0);
              },
              const SingleActivator(LogicalKeyboardKey.arrowUp): () {
                final id = ctrl.selectedId;
                if (id != null) ctrl.nudgeElement(id, 0, -ctrl.nudgeStep);
              },
              const SingleActivator(LogicalKeyboardKey.arrowDown): () {
                final id = ctrl.selectedId;
                if (id != null) ctrl.nudgeElement(id, 0, ctrl.nudgeStep);
              },
            },
            child: out,
          ),
        );
      },
    );
  }
}

/// Interactive wrapper for any dashboard component, image, border, icon, or text.
class DebugBoundsTag extends StatefulWidget {
  const DebugBoundsTag({
    super.key,
    required this.label,
    required this.child,
    this.radius,
    this.borderWidth,
    this.fontSize,
    this.isGraphic = false,
    this.bottomTag = false,
    this.defaultText,
    this.color = const Color(0xFFEF4444),
  });

  final String label;
  final Widget child;
  final double? radius;
  final double? borderWidth;
  final double? fontSize;
  final bool isGraphic;
  final bool bottomTag;
  final String? defaultText;
  final Color color;

  @override
  State<DebugBoundsTag> createState() => _DebugBoundsTagState();
}

class _DebugBoundsTagState extends State<DebugBoundsTag> {
  final GlobalKey _key = GlobalKey();
  final GlobalKey _lockPillKey = GlobalKey();
  Size? _size;
  bool _pressed = false;
  bool _hovered = false;
  bool _variantActive = false;

  @override
  void initState() {
    super.initState();
    LayoutDebugController.instance.claimElement(widget.label);
  }

  @override
  void didUpdateWidget(covariant DebugBoundsTag oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.label != widget.label) {
      LayoutDebugController.instance.claimElement(widget.label);
      LayoutDebugController.instance.releaseElement(oldWidget.label);
    }
  }

  @override
  void dispose() {
    LayoutDebugController.instance.releaseElement(widget.label);
    super.dispose();
  }

  void _measure() {
    if (!mounted) return;
    final ctx = _key.currentContext;
    if (ctx == null) return;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      final ctrl = LayoutDebugController.instance;
      final newSize = box.size;
      ctrl.reportSize(widget.label, newSize);
      if (_size != newSize) {
        setState(() => _size = newSize);
      }
      // Global rect in the same space the edit-mode barrier uses.
      // localToGlobal already includes every ancestor transform (move,
      // scale, rotate, animation, canvas zoom), so build the axis-aligned
      // bounds from the transformed corners and mirror nothing by hand.
      // (The old manual dx/scale mirroring double-counted the offset as
      // soon as an element was dragged, so taps landed on a ghost rect.)
      final corners = <Offset>[
        Offset.zero,
        Offset(newSize.width, 0),
        Offset(0, newSize.height),
        newSize.bottomRight(Offset.zero),
      ].map(box.localToGlobal).toList();
      var minX = corners.first.dx;
      var minY = corners.first.dy;
      var maxX = corners.first.dx;
      var maxY = corners.first.dy;
      for (final c in corners) {
        if (c.dx < minX) minX = c.dx;
        if (c.dy < minY) minY = c.dy;
        if (c.dx > maxX) maxX = c.dx;
        if (c.dy > maxY) maxY = c.dy;
      }
      ctrl.reportRect(widget.label, Rect.fromLTRB(minX, minY, maxX, maxY));
      final lockBox =
          _lockPillKey.currentContext?.findRenderObject() as RenderBox?;
      if (lockBox != null && lockBox.hasSize) {
        final tl = lockBox.localToGlobal(Offset.zero);
        final br = lockBox.localToGlobal(lockBox.size.bottomRight(Offset.zero));
        ctrl.reportLockChipRect(widget.label, Rect.fromPoints(tl, br));
      } else {
        ctrl.reportLockChipRect(widget.label, null);
      }
    }
  }

  /// Mobile press + Desktop/Tablet hover feedback: drives [pressScale],
  /// [hoverLift], and [motionCurveIndex] using a translucent [Listener] +
  /// [MouseRegion] without competing in the gesture arena.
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
          if (mounted) {
            setState(() {
              _pressed = false;
              if (hasVariant) _variantActive = !_variantActive;
            });
          }
        },
        onPointerCancel: (_) {
          if (mounted && _pressed) setState(() => _pressed = false);
        },
        child: inner,
      ),
    );
  }

  Widget _applyElementTransforms(
    LayoutDebugController ctrl,
    Widget child,
    ElementOverride ov,
  ) {
    if (ov.hidden) {
      return const SizedBox.shrink();
    }

    Widget out = child;
    // Owner b84: PassFrame paints its own background image (behind its
    // cards), so the generic wrapper must not paint a second copy behind
    // the opaque frame.
    final hasBgImg =
        !ctrl.rendersOwnBgImage(widget.label) &&
        ov.bgImageSource != null &&
        ov.bgImageSource!.isNotEmpty;
    // Owner b101: front-slot image — agar component khud image render
    // nahi karta to yahan se andar (child ke peeche) paint hota hai.
    // Isse kisi bhi component par asset tap ka visible result aata hai.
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
    if (hasBgImg ||
        hasFrontImg ||
        hasExtraLayers ||
        hasVisibleBgColor ||
        ov.borderColorValue != null ||
        ov.borderWidth != null ||
        ov.borderRadius != null ||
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
      final containerClip = (widget.isGraphic || usePerEdgeClip)
          ? Clip.none
          : (effectiveInnerClip ? Clip.antiAlias : Clip.none);
      out = Container(
        clipBehavior: containerClip,
        decoration: BoxDecoration(
          // Owner b68: the tint/gradient is NO LONGER painted here —
          // most components carry their own opaque decoration, so a
          // behind-the-child tint was invisible ("background change
          // nahi hota" on the Info card etc.). It now paints as an
          // overlay ABOVE the child (below), so every component's
          // background visibly responds. Border stays here.
          borderRadius: effectiveBorderRadius,
          border:
              (ov.borderColorValue != null ||
                  ov.borderWidth != null ||
                  ov.borderTop != null ||
                  ov.borderRight != null ||
                  ov.borderBottom != null ||
                  ov.borderLeft != null)
              ? Border(
                  // Owner b75: per-side widths — any side can be
                  // thinned/thickened independently (null side falls
                  // back to the uniform borderWidth).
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

    // Owner b68: visible-on-every-component tint/gradient overlay.
    // Skip transparent (alpha == 0) overrides so Clear/No-Fill never paints
    // black, and let self-rendering pills (CheckIn/Freeze) own their fill
    // unless BG Wash is explicitly turned on.
    final shouldPaintTint =
        hasVisibleBgColor &&
        widget.label != 'PassFrame' &&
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
      out = (!widget.isGraphic && ov.clipContent != false)
          ? ClipRRect(
              borderRadius: BorderRadius.circular(
                ov.borderRadius ?? widget.radius ?? 0,
              ),
              clipBehavior: Clip.antiAlias,
              child: fxChild,
            )
          : fxChild;
    }
    final vidPreset = ov.videoOverlayPreset;
    if (vidPreset != null && vidPreset.isNotEmpty) {
      final vidLayer = Positioned.fill(
        child: IgnorePointer(
          child: StudioVideoLoopOverlay(
            preset: vidPreset,
            opacity: ov.videoOpacity,
          ),
        ),
      );
      out = ov.videoClipInside
          ? ClipRRect(
              borderRadius: BorderRadius.circular(
                ov.borderRadius ?? widget.radius ?? 0,
              ),
              child: Stack(
                fit: StackFit.passthrough,
                children: [out, vidLayer],
              ),
            )
          : Stack(
              clipBehavior: Clip.none,
              fit: StackFit.passthrough,
              children: [out, vidLayer],
            );
    }
    // Owner b82 + Ref 2 Style Guide: Neumorphism (bottom layer #A6B4C8 @70%
    // 10,10 blur 24 + top layer #FFFFFF @80% -12,-12 blur 20) on light
    // canvases, and deep-shadow + subtle highlight on dark canvases.
    if (ov.neumorph) {
      final rn = ov.borderRadius ?? widget.radius ?? 12.0;
      final bgCol = ctrl.dashboardBgColor;
      final isLightCanvas =
          bgCol == null || Color(bgCol).computeLuminance() > 0.42;
      out = Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(rn),
          boxShadow: isLightCanvas
              ? const [
                  BoxShadow(
                    color: Color(0xB3A6B4C8),
                    offset: Offset(10, 10),
                    blurRadius: 24,
                  ),
                  BoxShadow(
                    color: Color(0xCCFFFFFF),
                    offset: Offset(-12, -12),
                    blurRadius: 20,
                  ),
                ]
              : const [
                  BoxShadow(
                    color: Color(0x99000000),
                    offset: Offset(6, 6),
                    blurRadius: 16,
                  ),
                  BoxShadow(
                    color: Color(0x2EFFFFFF),
                    offset: Offset(-4, -4),
                    blurRadius: 12,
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
                  painter: const _FrostedMosaicOverlayPainter(),
                ),
              ),
            ),
          ),
        ],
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
                painter: _CornerFlaresOverlayPainter(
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
    // Owner b65: heightScale is a layout clip (_HeightClip wraps the
    // body), never a paint squash — only the uniform Scale / Width × /
    // z-layer emphasis still scale paint here.
    final scaleHeightPaint = widget.label == 'Portrait';
    if (ov.widthScale != 1.0 ||
        (scaleHeightPaint && ov.heightScale != 1.0) ||
        ov.scale != 1.0 ||
        zScale != 1.0) {
      // Owner b81: scale around the pinned edge instead of the centre,
      // so shrinking keeps the side being edited in place.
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
        clipper: _FigmaShapeMaskClipper(ov.shapeMaskIndex),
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
      final matColors = switch (ov.matcapPreset) {
        1 => const [Color(0x55FFFFFF), Color(0x2694A3B8), Color(0x380F172A)],
        2 => const [Color(0x4DFEF3C7), Color(0x26FDBA74), Color(0x337C2D12)],
        3 => const [Color(0x4DA7F3D0), Color(0x2610B981), Color(0x33064E3B)],
        4 => const [Color(0x4DF0ABFC), Color(0x2638BDF8), Color(0x33312E81)],
        _ => null,
      };
      out = Stack(
        fit: StackFit.passthrough,
        children: [
          out,
          if (matColors != null)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: matRadius,
                    gradient: RadialGradient(
                      center: const Alignment(-0.35, -0.45),
                      radius: 1.15,
                      colors: matColors,
                    ),
                  ),
                ),
              ),
            ),
          if (ov.fresnelRim > 0.01)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: matRadius,
                    border: Border.all(
                      color: Color(
                        ov.borderColorValue ?? 0xFF38BDF8,
                      ).withValues(alpha: (0.85 * ov.fresnelRim).clamp(0, 1)),
                      width: (1.0 + ov.fresnelRim * 2.2),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Color(
                          ov.borderColorValue ?? 0xFF38BDF8,
                        ).withValues(alpha: (0.32 * ov.fresnelRim).clamp(0, 1)),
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
              spreadRadius: 0.0,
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

  @override
  Widget build(BuildContext context) {
    final ctrl = LayoutDebugController.instance;
    ctrl.registerElement(widget.label);
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final ov = ctrl.overrideFor(widget.label);
        // Owner b65: Height × clips the body to a shorter box instead of
        // paint-squashing it (see _HeightClip).
        // Owner b70: directional crop wraps inside the height clip —
        // crop cuts chosen sides, Height × then clips the remainder.
        Widget content = widget.child;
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
        if (ov.cropTop > 0 ||
            ov.cropBottom > 0 ||
            ov.cropLeft > 0 ||
            ov.cropRight > 0) {
          content = _CropBox(
            top: ov.cropTop,
            bottom: ov.cropBottom,
            left: ov.cropLeft,
            right: ov.cropRight,
            child: content,
          );
        }
        if (ov.heightScale != 1.0 && widget.label != 'Portrait') {
          // Owner b85: cutting height from the bottom used to cut the
          // component's OWN border with it (yellow progress bar). The
          // clip now repaints the border around the shortened box, so
          // no component ever loses its outline when resized.
          final hasBorder =
              widget.borderWidth != null ||
              ov.borderWidth != null ||
              ov.borderColorValue != null;
          content = _HeightClip(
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
        final rawChild = KeyedSubtree(key: _key, child: content);
        final transformed = _applyElementTransforms(ctrl, rawChild, ov);

        if (!ctrl.enabled) {
          return _wrapPhysicsAndLookAt(_withPressFeedback(transformed, ov), ov);
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _measure();
          if (widget.isGraphic) ctrl.registerGraphic(widget.label);
        });
        final isSelected = ctrl.selectedId == widget.label;
        final isEdit = ctrl.editMode && !ov.locked;
        // While the inspector is open it already names the selection and its
        // size, so the floating pill is only needed when it is closed. It
        // then sits just above the element so small text layers such as
        // `PayKPI:Val` are never covered by their own label.
        final showTagPill =
            (isSelected && !ctrl.panelExpanded) ||
            (ctrl.showAllTags && !isSelected);
        final rectTop = ctrl.rectFor(widget.label)?.top;
        final placeAbove =
            isSelected &&
            !ctrl.panelExpanded &&
            !widget.bottomTag &&
            (rectTop == null || rectTop > 44);

        Widget interactive = DragTarget<String>(
          onWillAcceptWithDetails: (_) => true,
          onAcceptWithDetails: (details) {
            if (ctrl.assetsAddAsLayer) {
              ctrl.addImageLayer(
                widget.label,
                details.data,
                aboveContent: ctrl.assetsNewLayerAbove,
              );
            } else if (ctrl.isContainerTarget(widget.label)) {
              ctrl.applyBgImageToElement(widget.label, details.data);
            } else {
              ctrl.applyImageToElement(widget.label, details.data);
            }
            ctrl.selectElement(
              widget.label,
              openPanel: !ctrl.keepAssetsDrawerOpen,
            );
          },
          builder: (context, candidateData, _) {
            final isHoveringDrop = candidateData.isNotEmpty;
            final borderColor = isHoveringDrop
                ? const Color(0xFF22C55E)
                : ov.locked
                ? const Color(0xFF94A3B8)
                : ov.hidden
                ? const Color(0xFFF59E0B)
                : isSelected
                ? const Color(0xFF06B6D4)
                : widget.color.withValues(alpha: 0.32);

            final sizeText = _size == null
                ? '...'
                : '${_size!.width.toStringAsFixed(0)}×${_size!.height.toStringAsFixed(0)}';
            final extra = <String>[
              if (ov.dx != 0 || ov.dy != 0)
                '(${ov.dx.toStringAsFixed(0)},${ov.dy.toStringAsFixed(0)})',
              if (ov.borderWidth != null || widget.borderWidth != null)
                'B${(ov.borderWidth ?? (widget.borderWidth! + ctrl.borderWidthDelta)).clamp(0, 8).toStringAsFixed(1)}',
              if (ov.borderRadius != null || widget.radius != null)
                'R${(ov.borderRadius ?? (widget.radius! + ctrl.radiusDelta)).clamp(0, 40).toStringAsFixed(0)}',
              if (widget.fontSize != null)
                'F${((widget.fontSize! + ov.fontSizeDelta) * ctrl.fontScale).toStringAsFixed(1)}',
              if (widget.isGraphic)
                'G${(ctrl.graphicScale * ov.scale).toStringAsFixed(2)}x',
            ].join(' ');
            final tag = extra.isEmpty
                ? '${widget.label} $sizeText'
                : '${widget.label} $sizeText $extra';

            // The selection Stack must not loosen tight incoming
            // constraints: without the min-width/min-height floor below,
            // shells sized by a tight parent (SizedBox/Expanded) collapse
            // to content height the moment DBG turns on (65.5dp -> 41dp
            // on the check-in shell). ConstrainedBox re-applies the
            // incoming minimums so tight stays tight, loose stays loose.
            Widget chrome = LayoutBuilder(
              builder: (context, constraints) => Stack(
                clipBehavior: Clip.none,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: constraints.minWidth,
                      minHeight: constraints.minHeight,
                    ),
                    child: rawChild,
                  ),
                  if (ctrl.showBounds || isSelected || isHoveringDrop)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            color: isHoveringDrop
                                ? const Color(
                                    0xFF22C55E,
                                  ).withValues(alpha: 0.18)
                                : null,
                            border: Border.all(
                              color: isSelected
                                  ? Colors.transparent
                                  : borderColor,
                              width: isHoveringDrop ? 1.8 : 0.6,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (isSelected || ctrl.isMultiSelected(widget.label)) ...[
                    // Subtle faint translucent selection hairline so the component's
                    // own real borders & glass rims remain clearly visible underneath.
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.32),
                              width: 1.0,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Container(
                          margin: const EdgeInsets.all(1.0),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: const Color(
                                0xFF38BDF8,
                              ).withValues(alpha: 0.42),
                              width: 0.9,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (showTagPill)
                    Positioned(
                      top: widget.bottomTag ? null : (placeAbove ? -19.0 : 0),
                      bottom: widget.bottomTag ? 0 : null,
                      left: 0,
                      child: IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 3.5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF2563EB)
                                : widget.color.withValues(alpha: 0.90),
                            borderRadius: BorderRadius.only(
                              bottomRight: widget.bottomTag
                                  ? Radius.zero
                                  : const Radius.circular(4),
                              topRight: widget.bottomTag
                                  ? const Radius.circular(4)
                                  : Radius.zero,
                            ),
                          ),
                          child: Text(
                            ov.hidden
                                ? 'Hidden · $tag'
                                : isSelected
                                ? '★ $tag'
                                : tag,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8.2,
                              fontWeight: isSelected
                                  ? FontWeight.w900
                                  : FontWeight.w700,
                              height: 1.05,
                              letterSpacing: 0.05,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if ((isSelected || ov.locked) &&
                      ctrl.editMode &&
                      widget.label != LayoutDebugController.canvasBgId)
                    Positioned(
                      // Bottom-right clear of resize grip & top bell badge;
                      // barrier checks _lockChipRects first so tapping toggles
                      // lock without deselecting.
                      bottom: 2,
                      right: 16,
                      child: KeyedSubtree(
                        key: ValueKey('canvas-lock-${widget.label}'),
                        child: Container(
                          key: _lockPillKey,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: ov.locked
                                ? const Color(0xFFF59E0B)
                                : const Color(0xE6111827),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: ov.locked
                                  ? Colors.white
                                  : const Color(0xFF60A5FA),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                ov.locked ? Icons.lock : Icons.lock_open,
                                size: 9,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                ov.locked ? 'UNLOCK' : 'LOCK',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 7,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (isSelected && isEdit) ...[
                    _resizeHandle(
                      ctrl,
                      Alignment.topLeft,
                      horizontalSign: -1,
                      verticalSign: -1,
                    ),
                    _resizeHandle(
                      ctrl,
                      Alignment.topRight,
                      horizontalSign: 1,
                      verticalSign: -1,
                    ),
                    _resizeHandle(
                      ctrl,
                      Alignment.bottomLeft,
                      horizontalSign: -1,
                      verticalSign: 1,
                    ),
                    _resizeHandle(
                      ctrl,
                      Alignment.bottomRight,
                      horizontalSign: 1,
                      verticalSign: 1,
                    ),
                    // Owner b77: edge-midpoint handles — grab ONE side
                    // to resize only that axis (top edge moves the top,
                    // right edge moves the right, Figma-style).
                    _resizeHandle(
                      ctrl,
                      Alignment.topCenter,
                      horizontalSign: 0,
                      verticalSign: -1,
                    ),
                    _resizeHandle(
                      ctrl,
                      Alignment.bottomCenter,
                      horizontalSign: 0,
                      verticalSign: 1,
                    ),
                    _resizeHandle(
                      ctrl,
                      Alignment.centerLeft,
                      horizontalSign: -1,
                      verticalSign: 0,
                    ),
                    _resizeHandle(
                      ctrl,
                      Alignment.centerRight,
                      horizontalSign: 1,
                      verticalSign: 0,
                    ),
                  ],
                ],
              ),
            );
            // Owner b65: drop the height floor so the selection chrome
            // (ring, tag pill, handles) shrinks together with the
            // clipped body instead of snapping back to the tight-parent
            // height. At Height × = 1 this wrapper is never created.
            if (ov.heightScale != 1.0 && widget.label != 'Portrait') {
              chrome = _HeightClip(factor: 1.0, child: chrome);
            }
            return chrome;
          },
        );

        // Transforms wrap the WHOLE stack (body + ring + pill + handles) so
        // the selection chrome follows move/scale instead of staying behind
        // at the layout position while the body moved away.
        interactive = _applyElementTransforms(ctrl, interactive, ov);

        // The edit-mode barrier is the single pointer owner: it selects on
        // tap-down and runs move/pinch/corner-resize for the locked target.
        // Per-tag recognizers are gone — they only fought the barrier in
        // the gesture arena and dropped first-touch drags on shapes
        // (shapes selected on pointer-up, after the drag had already
        // been rejected as "not selected yet").
        final pressed = _withPressFeedback(interactive, ov);
        return ctrl.editMode ? pressed : _wrapPhysicsAndLookAt(pressed, ov);
      },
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

  Widget _resizeHandle(
    LayoutDebugController ctrl,
    Alignment alignment, {
    required int horizontalSign,
    required int verticalSign,
  }) {
    final size = _size ?? ctrl.sizeFor(widget.label) ?? const Size(1, 1);
    return Positioned(
      top: alignment.y < 0
          ? -12
          : alignment.y == 0
          ? size.height / 2 - 12
          : null,
      bottom: alignment.y > 0 ? -12 : null,
      left: alignment.x < 0
          ? -12
          : alignment.x == 0
          ? size.width / 2 - 12
          : null,
      right: alignment.x > 0 ? -12 : null,
      child: _StudioResizeHandle(
        onStart: ctrl.beginEditTransaction,
        onEnd: ctrl.endEditTransaction,
        onDoubleTap: () {
          // Pin the touched side: left/right edge for width, top/bottom
          // for the height clip. Then sliders shrink away from it.
          final cur = ctrl.overrideFor(widget.label);
          var next = cur;
          if (horizontalSign < 0) next = next.copyWith(widthAnchor: -1);
          if (horizontalSign > 0) next = next.copyWith(widthAnchor: 1);
          if (verticalSign < 0) next = next.copyWith(heightAnchorBottom: false);
          if (verticalSign > 0) next = next.copyWith(heightAnchorBottom: true);
          ctrl.updateElement(widget.label, next);
        },
        onUpdate: (delta) {
          final current = ctrl.overrideFor(widget.label);
          if (ctrl.resizeSelectedImageSlotFromDrag(
            widget.label,
            delta,
            size,
            horizontalSign: horizontalSign,
            verticalSign: verticalSign,
          )) {
            return;
          }
          // size.height is the CLIPPED box, so scale the delta by the
          // current factor to keep a 1:1 drag feel with the visible edge
          // (at Height × = 1 this is the exact old formula).
          final newW =
              (current.widthScale + delta.dx * horizontalSign / size.width)
                  .clamp(0.05, 100.0);
          final newH =
              (current.heightScale +
                      delta.dy *
                          verticalSign *
                          current.heightScale /
                          size.height)
                  .clamp(0.05, 100.0);
          // Owner b80: ratio lock sirf CORNER ke liye hai. Edge handle
          // (ek axis) hamesha sirf wahi axis badalta hai warna "sirf
          // height kam karni thi par pura dashboard scale ho gaya".
          if (ctrl.aspectLock && horizontalSign != 0 && verticalSign != 0) {
            final fW = delta.dx * horizontalSign / size.width;
            final fH = delta.dy * verticalSign / size.height;
            final f = fW.abs() >= fH.abs() ? fW : fH;
            ctrl.updateElement(
              widget.label,
              current.copyWith(
                scale: (current.scale * (1 + f)).clamp(0.05, 100.0),
                widthAnchor: horizontalSign > 0 ? -1 : 1,
                heightAnchorBottom: verticalSign < 0,
              ),
            );
            return;
          }
          // Owner b84: anchored paint scaling already moves the
          // grabbed edge; an extra translate here moved it twice and
          // made the whole card look like it shrank uniformly. Only
          // the pinned axis changes, existing dx/dy stay put.
          ctrl.updateElement(
            widget.label,
            current.copyWith(
              widthScale: newW,
              heightScale: newH,
              widthAnchor: horizontalSign > 0
                  ? -1
                  : horizontalSign < 0
                  ? 1
                  : current.widthAnchor,
              heightAnchorBottom: verticalSign != 0
                  ? verticalSign < 0
                  : current.heightAnchorBottom,
              dx: current.dx,
              dy: current.dy,
            ),
          );
        },
      ),
    );
  }
}

class _StudioResizeHandle extends StatelessWidget {
  const _StudioResizeHandle({
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
    this.onDoubleTap,
  });

  final VoidCallback onStart;
  final ValueChanged<Offset> onUpdate;
  final VoidCallback onEnd;

  /// Owner b81: double-tap pins this side as the anchor for later
  /// Width/Height changes.
  final VoidCallback? onDoubleTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onDoubleTap: onDoubleTap,
      onPanStart: (_) => onStart(),
      onPanUpdate: (details) => onUpdate(details.delta),
      onPanEnd: (_) => onEnd(),
      onPanCancel: onEnd,
      child: SizedBox(
        width: 24,
        height: 24,
        child: Center(
          child: Container(
            width: 7.5,
            height: 7.5,
            decoration: BoxDecoration(
              color: const Color(0xFF38BDF8).withValues(alpha: 0.38),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.62),
                width: 1.0,
              ),
              boxShadow: const [
                BoxShadow(color: Color(0x28000000), blurRadius: 2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Owner b65: Height × must SHORTEN the box without squashing what is
/// inside it — glyphs, borders and images keep their natural ratios and
/// the box simply cuts off at the new height (clip, never distort). The
/// child lays out with the incoming width but a dropped height minimum
/// (so a tight-parented shell can actually shrink), the box reports
/// `child height × factor`, and paint is clipped to that box. A factor
/// of 1.0 never instantiates this, so default geometry stays identical.
class _HeightClip extends StatelessWidget {
  const _HeightClip({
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

  /// Owner b69: true anchors the visible window at the child's
  /// BOTTOM (top-corner resizes reveal/hide the top part — the
  /// "kata hua face" the owner kept fighting).
  final bool alignBottom;

  @override
  Widget build(BuildContext context) {
    return _HeightClipRenderWidget(
      factor: factor,
      alignBottom: alignBottom,
      borderColor: borderColor,
      borderWidth: borderWidth,
      radius: radius,
      child: child,
    );
  }
}

class _HeightClipRenderWidget extends SingleChildRenderObjectWidget {
  const _HeightClipRenderWidget({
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
  RenderObject createRenderObject(BuildContext context) => _HeightClipRender(
    factor: factor,
    alignBottom: alignBottom,
    borderColor: borderColor,
    borderWidth: borderWidth,
    radius: radius,
  );

  @override
  void updateRenderObject(
    BuildContext context,
    _HeightClipRender renderObject,
  ) {
    renderObject.factor = factor;
    renderObject.alignBottom = alignBottom;
    renderObject.borderColor = borderColor;
    renderObject.borderWidth = borderWidth;
    renderObject.radius = radius;
  }
}

class _HeightClipRender extends RenderProxyBox {
  _HeightClipRender({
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
    // Cut off at the clipped height instead of stretching the child.
    // Bottom-anchored windows shift the child so its bottom edge
    // stays pinned (the top part reveals/hides instead).
    final dy = _alignBottom ? size.height - c.size.height : 0.0;
    context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      (context, offset) => c.paint(context, offset + Offset(0, dy)),
    );
    // Owner b85: the child's original border lived at the OLD bottom
    // edge and vanished with the clip. Repaint the outline around the
    // shortened box so height edits never eat a component's border.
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

  @override
  double computeMinIntrinsicHeight(double width) =>
      child!.getMinIntrinsicHeight(width) * _factor;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      child!.getMaxIntrinsicHeight(width) * _factor;
}

/// Shared directional clipper now lives in `studio_models.dart` (`StudioPerEdgeClipper`).

class _CropBox extends StatelessWidget {
  const _CropBox({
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
    return _CropBoxRenderWidget(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: child,
    );
  }
}

class _CropBoxRenderWidget extends SingleChildRenderObjectWidget {
  const _CropBoxRenderWidget({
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
      _CropBoxRender(top: top, bottom: bottom, left: left, right: right);

  @override
  void updateRenderObject(BuildContext context, _CropBoxRender renderObject) {
    renderObject
      ..top = top
      ..bottom = bottom
      ..left = left
      ..right = right;
  }
}

class _CropBoxRender extends RenderProxyBox {
  _CropBoxRender({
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

  @override
  double computeMinIntrinsicWidth(double height) =>
      child!.getMinIntrinsicWidth(height) * (1 - _left - _right);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      child!.getMaxIntrinsicWidth(height) * (1 - _left - _right);

  @override
  double computeMinIntrinsicHeight(double width) =>
      child!.getMinIntrinsicHeight(width) * (1 - _top - _bottom);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      child!.getMaxIntrinsicHeight(width) * (1 - _top - _bottom);
}

/// Paints Figma-style faded vertical column bands, horizontal row bands,
/// 16dp horizontal & vertical grid lines, and center alignment crosshairs.
/// Tap-mode pointer helper (owner b66): prototype navigation still
/// fires on pointer-down, but a drag starting on the selected element
/// moves it and a long-press multi-selects — both tracked with a raw
/// Listener so tile InkWells/SpringTapCards cannot swallow the gesture
/// the way they did from the recognizer-based Edit barrier.
class _TapModeDragBarrier extends StatefulWidget {
  const _TapModeDragBarrier({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<_TapModeDragBarrier> createState() => _TapModeDragBarrierState();
}

class _TapModeDragBarrierState extends State<_TapModeDragBarrier> {
  int? _pointerId;
  Offset _downPos = Offset.zero;
  Offset _lastPos = Offset.zero;
  DateTime _downAt = DateTime.now();
  bool _dragging = false;
  bool _longPressed = false;

  void _reset() {
    _pointerId = null;
    _dragging = false;
    _longPressed = false;
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) {
        _pointerId = event.pointer;
        _downPos = event.position;
        _lastPos = event.position;
        _downAt = DateTime.now();
        _dragging = false;
        _longPressed = false;
        final module = ctrl.prototypeTargetAt(event.position);
        if (module != null) {
          ctrl.onPrototypeNavigate?.call(module);
        }
      },
      onPointerMove: (event) {
        if (event.pointer != _pointerId) return;
        final total = event.position - _downPos;
        if (!_dragging && !_longPressed) {
          final held = DateTime.now().difference(_downAt);
          if (held >= const Duration(milliseconds: 450) &&
              total.distance < 10) {
            _longPressed = true;
            ctrl.longPressAddAt(_downPos);
            return;
          }
          if (total.distance > 8) {
            final selected = ctrl.selectedId;
            final rect = selected == null ? null : ctrl.rectFor(selected);
            if (rect != null && rect.contains(_downPos)) {
              ctrl.beginCanvasGesture(_downPos);
              _dragging = true;
            }
          }
        }
        if (_dragging) {
          ctrl.canvasGestureUpdate(event.position - _lastPos, 1.0, 1);
        }
        _lastPos = event.position;
      },
      onPointerUp: (event) {
        if (event.pointer != _pointerId) return;
        if (_dragging) ctrl.endCanvasGesture();
        _reset();
      },
      onPointerCancel: (_) {
        if (_dragging) ctrl.endCanvasGesture();
        _reset();
      },
      child: const SizedBox.expand(),
    );
  }
}

class FigmaGridOverlay extends StatelessWidget {
  const FigmaGridOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = LayoutDebugController.instance;
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        if (!ctrl.enabled || !ctrl.showGrid) {
          return const SizedBox.shrink();
        }
        return const IgnorePointer(
          child: CustomPaint(
            painter: _FigmaGridPainter(),
            child: SizedBox.expand(),
          ),
        );
      },
    );
  }
}

class _FigmaGridPainter extends CustomPainter {
  const _FigmaGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const margin = 12.0;
    const gutter = 8.0;
    const cols = 4;
    final usableWidth = (size.width - margin * 2 - gutter * (cols - 1)).clamp(
      0.0,
      double.infinity,
    );
    final colWidth = usableWidth / cols;
    final colBandPaint = Paint()
      ..color = const Color(0xFFEF4444).withValues(alpha: 0.09)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < cols; i++) {
      final left = margin + i * (colWidth + gutter);
      canvas.drawRect(
        Rect.fromLTWH(left, 0, colWidth, size.height),
        colBandPaint,
      );
    }

    final rowBandPaint = Paint()
      ..color = const Color(0xFF0EA5E9).withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;
    const rowHeight = 24.0;
    for (double y = 0, idx = 0; y < size.height; y += rowHeight, idx += 1) {
      if (idx.toInt().isEven) {
        canvas.drawRect(
          Rect.fromLTWH(0, y, size.width, rowHeight),
          rowBandPaint,
        );
      }
    }

    final linePaint = Paint()
      ..color = const Color(0xFF2563EB).withValues(alpha: 0.38)
      ..strokeWidth = 0.9;
    final majorLinePaint = Paint()
      ..color = const Color(0xFF2563EB).withValues(alpha: 0.28)
      ..strokeWidth = 0.85;
    const step = 16.0;
    for (double x = 0; x <= size.width; x += step) {
      final isMajor = (x % 64.0) == 0;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        isMajor ? majorLinePaint : linePaint,
      );
    }
    for (double y = 0; y <= size.height; y += step) {
      final isMajor = (y % 64.0) == 0;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        isMajor ? majorLinePaint : linePaint,
      );
    }

    final centerPaint = Paint()
      ..color = const Color(0xFF10B981).withValues(alpha: 0.45)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(size.width / 2, 0),
      Offset(size.width / 2, size.height),
      centerPaint,
    );
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      centerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Cyan freehand outline traced while lasso multi-selecting (b57).
class _LassoPainter extends CustomPainter {
  const _LassoPainter(this.points);

  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final pt in points.skip(1)) {
      path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0x3306B6D4));
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF06B6D4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_LassoPainter oldDelegate) =>
      !identical(oldDelegate.points, points);
}

/// Drag grip at the top of every studio panel: drag to move the panel
/// anywhere on screen, double-tap to reset it to the docked position.
/// Raw Listener tracking (like the edit barrier) so the grip never
/// loses the gesture arena to panel scroll views or sliders.
/// Owner b74: drag grip for the packed bottom tool bar (mirrors the
/// panel grips — raw Listener, arena-proof).
class _ToolBarGripHandle extends StatefulWidget {
  const _ToolBarGripHandle({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<_ToolBarGripHandle> createState() => _ToolBarGripHandleState();
}

class _ToolBarGripHandleState extends State<_ToolBarGripHandle> {
  int? _pointerId;
  Offset _lastPosition = Offset.zero;
  Offset _downPosition = Offset.zero;
  DateTime? _lastTapAt;

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final spec = StudioGlassSpec.resolve(ctrl.glassSkin, ctrl.panelOpacity);
    final pct = (ctrl.panelOpacity * 100).round();

    Widget miniIconBtn({
      required Key key,
      required IconData icon,
      required VoidCallback onTap,
      Color? bg,
    }) {
      return InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        child: Container(
          width: 19,
          height: 17,
          margin: const EdgeInsets.only(left: 3),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg ?? Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: Colors.white24, width: 0.7),
          ),
          child: Icon(icon, size: 11, color: Colors.white),
        ),
      );
    }

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) {
        _pointerId = event.pointer;
        _lastPosition = event.position;
        _downPosition = event.position;
      },
      onPointerMove: (event) {
        if (event.pointer != _pointerId) return;
        final d = event.position - _lastPosition;
        ctrl.moveToolBarBy(Offset(d.dx, -d.dy));
        _lastPosition = event.position;
      },
      onPointerUp: (event) {
        if (event.pointer == _pointerId) {
          _pointerId = null;
          if ((event.position - _downPosition).distance < 6) {
            final now = DateTime.now();
            if (_lastTapAt != null &&
                now.difference(_lastTapAt!).inMilliseconds < 320) {
              ctrl.resetToolBarGeometry();
              _lastTapAt = null;
            } else {
              _lastTapAt = now;
            }
          }
        }
      },
      onPointerCancel: (_) => _pointerId = null,
      child: Container(
        width: double.infinity,
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: spec.headerFill,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
          border: Border(
            bottom: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Listener(
                key: const ValueKey('toolbar-drag-handle'),
                behavior: HitTestBehavior.opaque,
                onPointerDown: (event) {
                  _pointerId = event.pointer;
                  _lastPosition = event.position;
                  _downPosition = event.position;
                },
                onPointerMove: (event) {
                  if (event.pointer != _pointerId) return;
                  final d = event.position - _lastPosition;
                  ctrl.moveToolBarBy(Offset(d.dx, -d.dy));
                  _lastPosition = event.position;
                },
                onPointerUp: (event) {
                  if (event.pointer != _pointerId) return;
                  _pointerId = null;
                  final moved = (event.position - _downPosition).distance;
                  final now = DateTime.now();
                  if (moved < 8 &&
                      _lastTapAt != null &&
                      now.difference(_lastTapAt!) <
                          const Duration(milliseconds: 350)) {
                    ctrl.resetToolBarGeometry();
                  }
                  _lastTapAt = now;
                },
                onPointerCancel: (_) => _pointerId = null,
                child: Row(
                  children: [
                    const Icon(
                      Icons.drag_indicator_rounded,
                      size: 12,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        ctrl.toolBarSize != null
                            ? 'Drag Bar · ${ctrl.toolBarSize!.width.round()}×${ctrl.toolBarSize!.height.round()}dp'
                            : 'Drag Bar',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            InkWell(
              key: const ValueKey('toolbar-dual-mode-btn'),
              onTap: ctrl.toggleSimpleCreativeMode,
              borderRadius: BorderRadius.circular(5),
              child: Container(
                margin: const EdgeInsets.only(right: 3),
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 1.5,
                ),
                decoration: BoxDecoration(
                  color: ctrl.simpleCreativeMode
                      ? const Color(0xFF10B981).withValues(alpha: 0.35)
                      : const Color(0xFF6366F1).withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(
                    color: ctrl.simpleCreativeMode
                        ? const Color(0xFF6EE7B7)
                        : const Color(0xFFA5B4FC),
                    width: 0.7,
                  ),
                ),
                child: Text(
                  ctrl.simpleCreativeMode ? 'Simple' : 'Pro',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            InkWell(
              key: const ValueKey('toolbar-skin-btn'),
              onTap: ctrl.cycleGlassSkin,
              borderRadius: BorderRadius.circular(5),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 1.5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: Colors.white24, width: 0.7),
                ),
                child: Text(
                  '${spec.label} $pct%',
                  style: const TextStyle(
                    color: Color(0xFFBAE6FD),
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            miniIconBtn(
              key: const ValueKey('toolbar-minimize-btn'),
              icon: ctrl.toolBarMinimized
                  ? Icons.expand_less_rounded
                  : Icons.minimize_rounded,
              onTap: ctrl.toggleToolBarMinimized,
            ),
            miniIconBtn(
              key: const ValueKey('toolbar-maximize-btn'),
              icon: ctrl.toolBarMaximized
                  ? Icons.fullscreen_exit_rounded
                  : Icons.open_in_full_rounded,
              onTap: ctrl.toggleToolBarMaximized,
            ),
            miniIconBtn(
              key: const ValueKey('toolbar-close-btn'),
              icon: Icons.close_rounded,
              bg: const Color(0xFFEF4444).withValues(alpha: 0.34),
              onTap: ctrl.toggleToolBarHidden,
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolBarResizeHandle extends StatefulWidget {
  const _ToolBarResizeHandle({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<_ToolBarResizeHandle> createState() => _ToolBarResizeHandleState();
}

class _ToolBarResizeHandleState extends State<_ToolBarResizeHandle> {
  int? _pointerId;
  Offset _lastPosition = Offset.zero;

  @override
  Widget build(BuildContext context) {
    return Listener(
      key: const ValueKey('toolbar-resize-handle'),
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        _pointerId = e.pointer;
        _lastPosition = e.position;
      },
      onPointerMove: (e) {
        if (e.pointer != _pointerId) return;
        final d = e.position - _lastPosition;
        widget.ctrl.resizeToolBarBy(Offset(d.dx, -d.dy));
        _lastPosition = e.position;
      },
      onPointerUp: (e) {
        if (e.pointer == _pointerId) _pointerId = null;
      },
      onPointerCancel: (_) => _pointerId = null,
      child: const SizedBox(
        width: 22,
        height: 22,
        child: Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: EdgeInsets.only(right: 3, bottom: 3),
            child: Icon(
              Icons.open_in_full_rounded,
              size: 11,
              color: Colors.white70,
            ),
          ),
        ),
      ),
    );
  }
}

class _PanelGripHandle extends StatefulWidget {
  const _PanelGripHandle({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<_PanelGripHandle> createState() => _PanelGripHandleState();
}

class _PanelGripHandleState extends State<_PanelGripHandle> {
  int? _pointerId;
  Offset _lastPosition = Offset.zero;
  Offset _downPosition = Offset.zero;
  DateTime? _lastTapAt;

  void _onDown(event) {
    _pointerId = event.pointer;
    _lastPosition = event.position;
    _downPosition = event.position;
  }

  void _onMove(event) {
    if (event.pointer != _pointerId) return;
    widget.ctrl.movePanelBy(event.position - _lastPosition);
    _lastPosition = event.position;
  }

  void _onUp(event) {
    if (event.pointer != _pointerId) return;
    _pointerId = null;
    final moved = (event.position - _downPosition).distance;
    final now = DateTime.now();
    final last = _lastTapAt;
    if (moved < 8 &&
        last != null &&
        now.difference(last) < const Duration(milliseconds: 350)) {
      widget.ctrl.resetPanelGeometry();
    }
    _lastTapAt = now;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      key: const ValueKey('panel-drag-handle'),
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onDown,
      onPointerMove: _onMove,
      onPointerUp: _onUp,
      onPointerCancel: (_) => _pointerId = null,
      child: Container(
        width: double.infinity,
        height: 18,
        alignment: Alignment.center,
        child: Container(
          width: 44,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.white30,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
      ),
    );
  }
}

/// Corner grip on every floating panel: drag to resize width/height.
/// Listener-tracked for the same arena-proof reason as the drag grip.
class _PanelResizeHandle extends StatefulWidget {
  const _PanelResizeHandle({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<_PanelResizeHandle> createState() => _PanelResizeHandleState();
}

class _PanelResizeHandleState extends State<_PanelResizeHandle> {
  int? _pointerId;
  Offset _lastPosition = Offset.zero;
  Offset _downPosition = Offset.zero;
  DateTime? _lastTapAt;

  void _onDown(event) {
    _pointerId = event.pointer;
    _lastPosition = event.position;
    _downPosition = event.position;
  }

  void _onMove(event) {
    if (event.pointer != _pointerId) return;
    widget.ctrl.resizePanelBy(event.position - _lastPosition);
    _lastPosition = event.position;
  }

  void _onUp(event) {
    if (event.pointer != _pointerId) return;
    _pointerId = null;
    final moved = (event.position - _downPosition).distance;
    final now = DateTime.now();
    final last = _lastTapAt;
    if (moved < 8 &&
        last != null &&
        now.difference(last) < const Duration(milliseconds: 350)) {
      widget.ctrl.resetPanelGeometry();
    }
    _lastTapAt = now;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      key: const ValueKey('panel-resize-handle'),
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onDown,
      onPointerMove: _onMove,
      onPointerUp: _onUp,
      onPointerCancel: (_) => _pointerId = null,
      child: const SizedBox(
        width: 26,
        height: 26,
        child: Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: EdgeInsets.only(right: 5, bottom: 5),
            child: Icon(
              Icons.open_in_full_rounded,
              size: 13,
              color: Colors.white70,
            ),
          ),
        ),
      ),
    );
  }
}

class _PanelChromeTopBar extends StatefulWidget {
  const _PanelChromeTopBar({required this.ctrl, required this.title});

  final LayoutDebugController ctrl;
  final String title;

  @override
  State<_PanelChromeTopBar> createState() => _PanelChromeTopBarState();
}

class _PanelChromeTopBarState extends State<_PanelChromeTopBar> {
  int? _pointerId;
  Offset _lastPosition = Offset.zero;
  Offset _downPosition = Offset.zero;
  DateTime? _lastTapAt;

  Future<void> _showGlassControls() async {
    final ctrl = widget.ctrl;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xF21A2233),
          surfaceTintColor: Colors.transparent,
          title: const Text(
            'Studio glass opacity',
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
          content: SizedBox(
            width: 300,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${(ctrl.panelOpacity * 100).round()}% · ${StudioGlassSpec.resolve(ctrl.glassSkin, ctrl.panelOpacity).label}',
                  key: const ValueKey('panel-glass-value'),
                  style: const TextStyle(
                    color: Color(0xFF7DD3FC),
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Slider(
                  key: const ValueKey('panel-glass-opacity-slider'),
                  value: ctrl.panelOpacity,
                  min: 0.10,
                  max: 0.92,
                  divisions: 82,
                  label: '${(ctrl.panelOpacity * 100).round()}%',
                  onChanged: (value) {
                    ctrl.setPanelOpacity(value);
                    setDialogState(() {});
                  },
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final value in const [0.14, 0.34, 0.68])
                      TextButton(
                        onPressed: () {
                          ctrl.setPanelOpacity(value);
                          setDialogState(() {});
                        },
                        child: Text('${(value * 100).round()}%'),
                      ),
                  ],
                ),
                const Text(
                  'Lower values show more of the dashboard behind the panel.',
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              key: const ValueKey('panel-glass-done'),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }

  void _onDown(PointerDownEvent e) {
    _pointerId = e.pointer;
    _lastPosition = e.position;
    _downPosition = e.position;
  }

  void _onMove(PointerMoveEvent e) {
    if (e.pointer != _pointerId) return;
    widget.ctrl.movePanelBy(e.position - _lastPosition);
    _lastPosition = e.position;
  }

  void _onUp(PointerUpEvent e) {
    if (e.pointer != _pointerId) return;
    _pointerId = null;
    final moved = (e.position - _downPosition).distance;
    final now = DateTime.now();
    final last = _lastTapAt;
    if (moved < 8 &&
        last != null &&
        now.difference(last) < const Duration(milliseconds: 350)) {
      widget.ctrl.resetPanelGeometry();
    }
    _lastTapAt = now;
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final pct = (ctrl.panelOpacity * 100).round();
    final spec = StudioGlassSpec.resolve(ctrl.glassSkin, ctrl.panelOpacity);
    final sel = ctrl.selectedId;
    final hasArtChild =
        sel != null &&
        const [
          'Attend',
          'Workout',
          'PayKPI',
          'Body',
          'CheckIn',
          'Freeze',
          'Portrait',
        ].contains(sel);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onDown,
      onPointerMove: _onMove,
      onPointerUp: _onUp,
      onPointerCancel: (_) => _pointerId = null,
      child: Container(
        decoration: BoxDecoration(
          color: spec.headerFill,
          border: Border(
            bottom: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 30,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Listener(
                        key: const ValueKey('panel-drag-header'),
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: _onDown,
                        onPointerMove: _onMove,
                        onPointerUp: _onUp,
                        onPointerCancel: (_) => _pointerId = null,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.drag_indicator_rounded,
                              size: 13,
                              color: Colors.white60,
                            ),
                            const SizedBox(width: 2),
                            Expanded(
                              child: Text(
                                widget.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    InkWell(
                      key: const ValueKey('panel-skin-btn'),
                      onTap: ctrl.cycleGlassSkin,
                      borderRadius: BorderRadius.circular(5),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Text(
                          spec.label,
                          style: const TextStyle(
                            color: Color(0xFFE0F2FE),
                            fontSize: 8.4,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 2.5),
                    InkWell(
                      key: const ValueKey('panel-glass-btn'),
                      onTap: _showGlassControls,
                      borderRadius: BorderRadius.circular(5),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Text(
                          'Glass $pct%',
                          style: const TextStyle(
                            color: Color(0xFF7DD3FC),
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 2.5),
                    InkWell(
                      key: const ValueKey('panel-maximize-btn'),
                      onTap: ctrl.togglePanelMaximized,
                      borderRadius: BorderRadius.circular(5),
                      child: Container(
                        width: 19,
                        height: 19,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: ctrl.panelMaximized
                              ? const Color(0xFF0EA5E9).withValues(alpha: 0.35)
                              : Colors.white.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Icon(
                          ctrl.panelMaximized
                              ? Icons.fullscreen_exit_rounded
                              : Icons.fullscreen_rounded,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2.5),
                    InkWell(
                      key: const ValueKey('panel-minimize-btn'),
                      onTap: ctrl.togglePanelMinimized,
                      borderRadius: BorderRadius.circular(5),
                      child: Container(
                        width: 19,
                        height: 19,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Icon(
                          ctrl.panelMinimized
                              ? Icons.open_in_full_rounded
                              : Icons.minimize_rounded,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2.5),
                    InkWell(
                      key: const ValueKey('panel-close-btn'),
                      onTap: ctrl.closeActivePanel,
                      borderRadius: BorderRadius.circular(5),
                      child: Container(
                        width: 19,
                        height: 19,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFFEF4444,
                          ).withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: const Color(
                              0xFFF87171,
                            ).withValues(alpha: 0.7),
                          ),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              height: 21,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Row(
                  children: [
                    InkWell(
                      key: const ValueKey('panel-back-btn'),
                      onTap: ctrl.canNavigatePanelBack
                          ? ctrl.navigatePanelBack
                          : null,
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.chevron_left_rounded,
                              size: 13,
                              color: ctrl.canNavigatePanelBack
                                  ? Colors.white
                                  : Colors.white30,
                            ),
                            Text(
                              'Back',
                              style: TextStyle(
                                fontSize: 8.2,
                                fontWeight: FontWeight.w700,
                                color: ctrl.canNavigatePanelBack
                                    ? Colors.white70
                                    : Colors.white30,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    InkWell(
                      key: const ValueKey('panel-forward-btn'),
                      onTap: ctrl.canNavigatePanelForward
                          ? ctrl.navigatePanelForward
                          : null,
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Fwd',
                              style: TextStyle(
                                fontSize: 8.2,
                                fontWeight: FontWeight.w700,
                                color: ctrl.canNavigatePanelForward
                                    ? Colors.white70
                                    : Colors.white30,
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 13,
                              color: ctrl.canNavigatePanelForward
                                  ? Colors.white
                                  : Colors.white30,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      key: const ValueKey('panel-undo-btn'),
                      onTap: ctrl.canUndo ? ctrl.undo : null,
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Icon(
                          Icons.undo_rounded,
                          size: 12.5,
                          color: ctrl.canUndo
                              ? const Color(0xFFFCD34D)
                              : Colors.white30,
                        ),
                      ),
                    ),
                    InkWell(
                      key: const ValueKey('panel-redo-btn'),
                      onTap: ctrl.canRedo ? ctrl.redo : null,
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Icon(
                          Icons.redo_rounded,
                          size: 12.5,
                          color: ctrl.canRedo
                              ? const Color(0xFF7DD3FC)
                              : Colors.white30,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (hasArtChild)
                      InkWell(
                        key: const ValueKey('panel-edit-art-btn'),
                        onTap: () =>
                            ctrl.selectElement('$sel:Art', openPanel: true),
                        borderRadius: BorderRadius.circular(5),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF0EA5E9,
                            ).withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: const Color(
                                0xFF38BDF8,
                              ).withValues(alpha: 0.7),
                            ),
                          ),
                          child: const Text(
                            'Art Img',
                            style: TextStyle(
                              color: Color(0xFFE0F2FE),
                              fontSize: 8.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Floating studio toolbar + layers sheet + asset drawer + contextual inspector.
class DebugInspectorOverlay extends StatelessWidget {
  const DebugInspectorOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = LayoutDebugController.instance;
    ctrl.reportViewport(MediaQuery.sizeOf(context));
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        // Owner b59: panels float. Drag the grip handle to move a panel
        // anywhere on screen; drag the corner grip to resize it. The
        // widget clamps the final rect into the viewport so a panel can
        // never be lost off-screen.
        // The overlay lives inside the host's SafeArea, so panel
        // geometry must use the safe-area size, not the full media size.
        final media = MediaQuery.sizeOf(context);
        final insets = MediaQuery.paddingOf(context);
        final screen = Size(
          media.width,
          media.height - insets.top - insets.bottom,
        );
        Widget floatingPanel(Widget child, {required String title}) {
          final size = ctrl.panelSize;
          final minimized = ctrl.panelMinimized;
          final maximized = ctrl.panelMaximized && !minimized;
          // On phones, keep the selected-element inspector docked to the
          // right edge so the user can keep the canvas context visible while
          // editing. Other drawers remain freely movable as before.
          final dockInspectorRight =
              screen.width <= 480 &&
              ctrl.enabled &&
              title.startsWith('Properties ·') &&
              !maximized &&
              !minimized;
          final spec = StudioGlassSpec.resolve(
            ctrl.glassSkin,
            ctrl.panelOpacity,
          );
          final baseBottom = ctrl.enabled
              ? (ctrl.toolBarHidden
                    ? 54.0
                    : ctrl.toolBarMinimized
                    ? 54.0
                    : 124.0)
              : 48.0;
          final maxPanelW = (screen.width - 4) < 136.0
              ? 136.0
              : (screen.width - 4);
          final w = dockInspectorRight
              ? (size?.width ?? screen.width - 12).clamp(136.0, maxPanelW)
              : maximized
              ? maxPanelW
              : (size?.width ??
                        (screen.width > 480 ? 440.0 : screen.width - 16))
                    .clamp(136.0, maxPanelW);
          final panelBody = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PanelChromeTopBar(ctrl: ctrl, title: title),
              if (!minimized)
                if (size != null || maximized)
                  Expanded(child: child)
                else
                  child,
            ],
          );
          final decorated = Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(
                    sigmaX: spec.blurSigma,
                    sigmaY: spec.blurSigma,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [spec.gradientTop, spec.gradientBottom],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: spec.borderColor, width: 1.0),
                    ),
                    child: panelBody,
                  ),
                ),
              ),
              if (!minimized)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: _PanelResizeHandle(ctrl: ctrl),
                ),
            ],
          );
          if (maximized) {
            return Positioned(
              left: 2,
              right: 2,
              top: 38,
              bottom: baseBottom,
              child: decorated,
            );
          }
          if (dockInspectorRight) {
            final left = (screen.width - w - 6.0 + ctrl.panelOffset.dx)
                .clamp(0.0, math.max(0.0, screen.width - w))
                .toDouble();
            final top = (72.0 + ctrl.panelOffset.dy)
                .clamp(8.0, math.max(8.0, screen.height - baseBottom - 110.0))
                .toDouble();
            final maxH = math
                .max(110.0, screen.height - top - baseBottom)
                .toDouble();
            return Positioned(
              left: left,
              top: top,
              width: w,
              height: size?.height.clamp(110.0, maxH).toDouble(),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxH),
                child: decorated,
              ),
            );
          }
          if (size == null || minimized) {
            final left = (8.0 + ctrl.panelOffset.dx).clamp(
              0.0,
              screen.width - w,
            );
            final minBottom = ctrl.enabled
                ? (ctrl.toolBarHidden ? 56.0 : 186.0)
                : 52.0;
            final anchorBottom = minimized ? minBottom : baseBottom;
            final bottom = (anchorBottom - ctrl.panelOffset.dy).clamp(
              8.0,
              screen.height - 90.0,
            );
            return Positioned(
              left: left,
              width: w,
              bottom: bottom,
              child: decorated,
            );
          }
          final h = size.height.clamp(84.0, screen.height - 24);
          final left = (8.0 + ctrl.panelOffset.dx).clamp(0.0, screen.width - w);
          final top = (screen.height - baseBottom - h + ctrl.panelOffset.dy)
              .clamp(0.0, screen.height - h);
          return Positioned(
            left: left,
            top: top,
            width: w,
            height: h,
            child: decorated,
          );
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            const FigmaGridOverlay(),
            // Edit mode owns every pointer over the dashboard. The barrier
            // resolves taps by measured geometry, so member cards, tabs and
            // page transitions never fire while the owner is designing.
            // User-added canvas primitives sit just below the barrier:
            // the barrier paints nothing, so shapes stay fully visible,
            // but every pointer (dashboard, image or shape) is resolved
            // by the one barrier hit-test instead of competing arenas.
            // Owner b168: user-added shapes and floating PNG cutout layers
            // must ALWAYS render at their exact canvas position even after
            // Editing / Studio mode is turned OFF (never vanish or shift!).
            Positioned.fill(
              key: const ValueKey('canvas-shapes-layer'),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final shape
                      in (ctrl.shapes
                          .where((s) => !s.hidden && s.zLayer >= 0)
                          .toList()
                        ..sort((a, b) => a.zLayer.compareTo(b.zLayer))))
                    Positioned(
                      key: ValueKey('canvas-shape-${shape.id}'),
                      left: shape.x,
                      top: shape.y,
                      child: IgnorePointer(
                        ignoring:
                            !ctrl.enabled || !ctrl.editMode || shape.locked,
                        child: _ShapeLayerItem(shape: shape),
                      ),
                    ),
                ],
              ),
            ),
            if (ctrl.enabled &&
                ctrl.traceRefVisible &&
                ctrl.traceRefImage != null &&
                ctrl.traceRefImage!.isNotEmpty)
              Positioned.fill(
                key: const ValueKey('canvas-trace-ref-overlay'),
                child: IgnorePointer(
                  child: Opacity(
                    opacity: ctrl.traceRefOpacity.clamp(0.05, 0.95),
                    child: ctrl.traceRefImage!.startsWith('/')
                        ? Image.file(
                            File(ctrl.traceRefImage!),
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          )
                        : Image.asset(
                            ctrl.traceRefImage!,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
                  ),
                ),
              ),
            if (ctrl.editMode && !ctrl.canvasZoomEnabled)
              Positioned.fill(
                child: Builder(
                  builder: (context) {
                    // Lasso hit-testing runs in global measured-rect
                    // space; the trace paints in overlay-local space,
                    // so the barrier reports its global origin once.
                    Offset lassoOrigin() {
                      final box = context.findRenderObject() as RenderBox?;
                      return box?.localToGlobal(Offset.zero) ?? Offset.zero;
                    }

                    return DragTarget<String>(
                      key: const ValueKey('canvas-edit-drop-target'),
                      onWillAcceptWithDetails: (_) => true,
                      onAcceptWithDetails: (details) {
                        final target = ctrl.dropAssetAtPosition(
                          details.offset,
                          details.data,
                        );
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text('Asset dropped → $target'),
                              duration: const Duration(milliseconds: 1400),
                            ),
                          );
                      },
                      builder: (context, candidates, _) => GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (details) {
                          if (!ctrl.eyedropperMode && !ctrl.traceDrawMode) {
                            ctrl.selectOnPointerDown(details.globalPosition);
                          }
                        },
                        onTapUp: (details) async {
                          if (ctrl.eyedropperMode) {
                            final picked = await ctrl.sampleColorAtCanvas(
                              details.globalPosition,
                            );
                            if (context.mounted && picked != null) {
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Eyedropper picked ${ExtractedGradientPalette.hexOf(picked)}',
                                    ),
                                    duration: const Duration(
                                      milliseconds: 1500,
                                    ),
                                  ),
                                );
                            }
                          } else if (ctrl.penDrawMode) {
                            ctrl.addPenPointAtCanvas(details.localPosition);
                          } else if (!ctrl.traceDrawMode) {
                            ctrl.handleCleanTap(details.globalPosition);
                          }
                        },
                        onScaleStart: (details) {
                          if (ctrl.traceDrawMode) {
                            ctrl.beginFreehandTrace(details.localFocalPoint);
                          } else if (ctrl.multiMode) {
                            ctrl.beginLassoDrag(
                              details.localFocalPoint,
                              lassoOrigin(),
                            );
                          } else {
                            ctrl.beginCanvasGesture(details.focalPoint);
                          }
                        },
                        onScaleUpdate: (details) {
                          if (ctrl.traceDrawMode) {
                            ctrl.updateFreehandTrace(details.localFocalPoint);
                            return;
                          }
                          if (ctrl.lassoActive) {
                            ctrl.updateLassoDrag(details.localFocalPoint);
                          }
                          ctrl.canvasGestureUpdate(
                            details.focalPointDelta,
                            details.scale,
                            details.pointerCount,
                          );
                        },
                        onScaleEnd: (_) {
                          if (ctrl.traceDrawMode) {
                            ctrl.endFreehandTrace();
                          } else {
                            ctrl.endCanvasGesture();
                          }
                        },
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: candidates.isNotEmpty
                                ? Border.all(
                                    color: const Color(0xFF22C55E),
                                    width: 3,
                                  )
                                : null,
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    );
                  },
                ),
              ),
            if (ctrl.traceFreehandPoints.length > 1)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _LassoPainter(ctrl.traceFreehandPoints),
                  ),
                ),
              ),
            if (ctrl.lassoActive && ctrl.lassoPoints.length > 1)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _LassoPainter(ctrl.lassoPoints)),
                ),
              ),
            if (ctrl.isCanvasDragging && ctrl.draggingElementId != null)
              Builder(
                builder: (overlayCtx) {
                  final id = ctrl.draggingElementId!;
                  final globalRect = ctrl.rectFor(id);
                  if (globalRect == null) return const SizedBox.shrink();
                  final box = overlayCtx.findRenderObject() as RenderBox?;
                  final origin = box?.localToGlobal(Offset.zero) ?? Offset.zero;
                  final localRect = globalRect.shift(-origin);
                  final siblings = [
                    for (final s in ctrl.redlineSiblingRects(id))
                      s.shift(-origin),
                  ];
                  final snapX =
                      (localRect.center.dx - screen.width / 2).abs() <= 6.0;
                  final snapY =
                      (localRect.center.dy - screen.height / 2).abs() <= 6.0;
                  return Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: StudioRedlineGuidesPainter(
                          targetRect: localRect,
                          siblingRects: siblings,
                          snapCenterX: snapX,
                          snapCenterY: snapY,
                        ),
                      ),
                    ),
                  );
                },
              ),
            if (ctrl.enabled && !ctrl.editMode && !ctrl.canvasZoomEnabled)
              Positioned.fill(
                // Owner b66: Tap mode keeps owner behaviour (prototype
                // navigation on pointer-down, dashboard gestures pass
                // through translucently), but a drag that STARTS on the
                // selected element now moves it, and a long-press adds
                // the pressed element to the multi-selection. Raw
                // Listener = no gesture-arena fight with tile InkWells
                // (the "slide nahi hota" report from component taps).
                child: _TapModeDragBarrier(ctrl: ctrl),
              ),
            if (ctrl.shapesPanelOpen)
              floatingPanel(
                _ShapesDrawerPanel(ctrl: ctrl),
                title: 'Shapes & Vectors',
              ),
            if (ctrl.motionPanelOpen)
              floatingPanel(
                _MotionStudioDrawerPanel(ctrl: ctrl),
                title: 'Motion Graphics, Vector & Video',
              ),
            if (ctrl.menuPanelOpen)
              floatingPanel(
                _MenuRailStudioDrawerPanel(ctrl: ctrl),
                title: 'Menus & Vertical Rail Studio',
              ),
            if (ctrl.quickThemeTrayOpen)
              floatingPanel(
                _QuickThemeTray(ctrl: ctrl),
                title: 'Themes & Visual Styles',
              ),
            if (ctrl.refKitsPanelOpen)
              floatingPanel(
                StudioRefKitsDrawerPanel(ctrl: ctrl),
                title: 'Ref Visuals Studio',
              ),
            if (ctrl.layersPanelOpen)
              floatingPanel(
                _LayersDrawerPanel(ctrl: ctrl),
                title: 'Layers & Parent-Child Stack',
              ),
            if (ctrl.assetsTrayOpen)
              floatingPanel(
                _AssetDrawerPanel(ctrl: ctrl),
                title: 'Assets Pack & Gallery',
              ),
            if (ctrl.enabled && ctrl.panelExpanded)
              floatingPanel(
                _StudioInspectorPanel(ctrl: ctrl),
                title: ctrl.selectedId != null
                    ? 'Properties · ${ctrl.selectedId}'
                    : 'Live Inspector',
              ),
            if (ctrl.pagesPanelOpen)
              floatingPanel(
                _PagesDrawerPanel(ctrl: ctrl),
                title: 'Pages & Snapshots',
              ),
            if (ctrl.featuresPanelOpen)
              floatingPanel(
                _FeaturesDrawerPanel(ctrl: ctrl),
                title: 'UI/UX Features Lab',
              ),
            if (ctrl.proToolsPanelOpen)
              floatingPanel(
                _ProToolsDrawerPanel(
                  key: const ValueKey('pro-tools-drawer-state'),
                  ctrl: ctrl,
                ),
                title: 'Pro Studio · ${ctrl.selectedId ?? "Canvas"}',
              ),
            if (ctrl.codePanelOpen)
              floatingPanel(
                StudioCodeDrawerPanel(ctrl: ctrl),
                title: 'Live Codegen · Flutter & Compose',
              ),
            if (ctrl.aiPanelOpen)
              floatingPanel(
                _AiCopilotDrawerPanel(
                  key: const ValueKey('ai-copilot-drawer-state'),
                  ctrl: ctrl,
                ),
                title: 'AI Copilot · ${ctrl.selectedId ?? "Canvas"}',
              ),
            if (ctrl.teamPanelOpen)
              floatingPanel(
                _TeamCollabDrawerPanel(
                  key: const ValueKey('team-collab-drawer'),
                  ctrl: ctrl,
                ),
                title:
                    'Team Collab & Decide · ${StudioCollabEngine.instance.pendingCount} pending',
              ),
            _AiLiveCursorOverlay(ctrl: ctrl),
            _AiFloatingProgressPill(ctrl: ctrl),
            StudioTelemetryHudRibbon(ctrl: ctrl),
            if (ctrl.multiMode &&
                ctrl.multiSelectedIds.isNotEmpty &&
                !ctrl.panelExpanded)
              Positioned(
                right: 8,
                bottom: 118,
                child: _DraggableFloatingMiniDock(
                  title: 'Multi (${ctrl.multiSelectedIds.length})',
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xB30F172A),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF334155)),
                    ),
                    // FittedBox keeps the bar on-screen at 360dp even with
                    // the extra Space pills (intrinsic row would overflow).
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: _multiActionPills(ctrl),
                      ),
                    ),
                  ),
                ),
              ),
            if (ctrl.pendingAssetSrc != null)
              Positioned(
                right: 12,
                top: 56,
                child: GestureDetector(
                  onTap: ctrl.clearPendingAsset,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFF38BDF8)),
                    ),
                    child: const Text(
                      'Image ready — component tap karo (cancel: tap here)',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            if (ctrl.enabled &&
                ctrl.quickTransformDockOpen &&
                !ctrl.panelExpanded &&
                !ctrl.toolBarHidden)
              Positioned(
                left: 8,
                right: 8,
                bottom: ctrl.toolBarMinimized ? 46 : 74,
                child: _DraggableFloatingMiniDock(
                  title: 'Quick FX',
                  child: _QuickTransformFloatingDock(ctrl: ctrl),
                ),
              ),
            if (ctrl.enabled && ctrl.toolBarHidden)
              Positioned(
                right: 10,
                bottom: 8,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      key: const ValueKey('hiddenbar-ai-button'),
                      borderRadius: BorderRadius.circular(999),
                      onTap: ctrl.toggleAiPanel,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFF0F172A,
                          ).withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: ctrl.aiPanelOpen
                                ? const Color(0xFF22C55E)
                                : const Color(0xFF38BDF8),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 13,
                              color: Color(0xFF38BDF8),
                            ),
                            SizedBox(width: 4),
                            Text(
                              'AI',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      key: const ValueKey('hiddenbar-voice-button'),
                      borderRadius: BorderRadius.circular(999),
                      onTap: () {
                        ctrl.openAiPanel();
                        StudioAiCopilotEngine.instance.startVoiceCommand(ctrl);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFF0F172A,
                          ).withValues(alpha: 0.88),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF38BDF8)),
                        ),
                        child: const Icon(
                          Icons.mic_rounded,
                          size: 14,
                          color: Color(0xFF38BDF8),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      key: const ValueKey('restore-toolbar-button'),
                      borderRadius: BorderRadius.circular(999),
                      onTap: ctrl.toggleToolBarHidden,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFF0F172A,
                          ).withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: const Color(0xFF22C55E)),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.tune_rounded,
                              size: 13,
                              color: Color(0xFFBFE33A),
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Show Tools',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else if (!ctrl.uiAuraPearlMode || ctrl.enabled)
              Builder(
                builder: (context) {
                  final glass = StudioGlassSpec.resolve(
                    ctrl.glassSkin,
                    ctrl.panelOpacity,
                  );
                  final tbMaxW = (screen.width - 8).clamp(104.0, 960.0);
                  final tbW = ctrl.toolBarMaximized
                      ? tbMaxW
                      : ctrl.toolBarSize?.width.clamp(104.0, tbMaxW) ??
                            (screen.width <= 480 ? tbMaxW : null);
                  final tbH = ctrl.toolBarMaximized
                      ? (screen.height * 0.44).clamp(120.0, 380.0)
                      : ctrl.toolBarSize?.height.clamp(
                          46.0,
                          screen.height - 60,
                        );
                  final wrapPills = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (ctrl.enabled) ...[
                        _MiniPill(
                          label: ctrl.editMode ? 'Editing ✓' : 'Edit',
                          active: ctrl.editMode,
                          onTap: ctrl.toggleEditMode,
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          key: const ValueKey('toolbar-zoom-out-btn'),
                          label: 'Z-',
                          active: false,
                          onTap: () => ctrl.adjustQuickZoom(-0.15),
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          key: const ValueKey('toolbar-zoom-in-btn'),
                          label: 'Z+',
                          active: false,
                          onTap: () => ctrl.adjustQuickZoom(0.15),
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          key: const ValueKey('toolbar-rot-toggle-btn'),
                          label: ctrl.quickTransformDockOpen
                              ? 'Rot/Blur ✓'
                              : 'Rot/Blur',
                          active: ctrl.quickTransformDockOpen,
                          onTap: ctrl.toggleQuickTransformDock,
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          key: const ValueKey('toolbar-motion-btn'),
                          label: 'Motion',
                          active: ctrl.motionPanelOpen,
                          onTap: ctrl.toggleMotionPanel,
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          key: const ValueKey('toolbar-menus-btn'),
                          label: 'Menus',
                          active: ctrl.menuPanelOpen,
                          onTap: ctrl.toggleMenuPanel,
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          label: ctrl.canvasZoomEnabled ? 'Zoom:ON' : 'Zoom',
                          active: ctrl.canvasZoomEnabled,
                          onTap: ctrl.toggleCanvasZoom,
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          label: 'Layers',
                          active: ctrl.layersPanelOpen,
                          onTap: ctrl.toggleLayersPanel,
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          label: ctrl.showGrid ? 'Grid' : 'NoGrid',
                          active: ctrl.showGrid,
                          onTap: ctrl.toggleGrid,
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          label: 'Box',
                          active: ctrl.showBounds,
                          onTap: ctrl.toggleBounds,
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          label: ctrl.showAllTags ? 'Tags:All' : 'Tags:Sel',
                          active: ctrl.showAllTags,
                          onTap: ctrl.toggleShowAllTags,
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          label: ctrl.previewWidth == 0
                              ? 'W:Auto'
                              : 'W:${ctrl.previewWidth.toInt()}',
                          active: ctrl.previewWidth > 0,
                          onTap: ctrl.cyclePreviewWidth,
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          label: 'Assets',
                          active:
                              ctrl.assetsTrayOpen && ctrl.assetsSourceTab == 0,
                          onTap: () {
                            if (ctrl.assetsTrayOpen &&
                                ctrl.assetsSourceTab != 0) {
                              ctrl.setAssetsSourceTab(0);
                            } else {
                              ctrl.setAssetsSourceTab(0);
                              ctrl.toggleAssetsTray();
                            }
                          },
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          key: const ValueKey('toolbar-gallery-btn'),
                          label: 'Gallery',
                          active:
                              ctrl.assetsTrayOpen && ctrl.assetsSourceTab == 1,
                          onTap: ctrl.openGalleryInAssetsTray,
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          key: const ValueKey('toolbar-photolab-btn'),
                          label: 'PhotoLab',
                          active: false,
                          onTap: () => _openQuickPhotoLab(context, ctrl),
                        ),
                        const SizedBox(width: 3),
                        StudioRefKitsToolbarButton(ctrl: ctrl),
                        if (!ctrl.simpleCreativeMode) ...[
                          const SizedBox(width: 3),
                          _MiniPill(
                            label: 'Shapes',
                            active: ctrl.shapesPanelOpen,
                            onTap: ctrl.toggleShapesPanel,
                          ),
                          const SizedBox(width: 3),
                          _MiniPill(
                            key: const ValueKey('toolbar-square-box-btn'),
                            label: '+Box',
                            active: false,
                            onTap: () =>
                                ctrl.createSquareBoxForTarget(ctrl.selectedId),
                          ),
                          const SizedBox(width: 3),
                          _MiniPill(
                            label: ctrl.multiMode
                                ? 'Multi:${ctrl.multiSelectedIds.length}'
                                : 'Multi',
                            active: ctrl.multiMode,
                            onTap: () => ctrl.setMultiMode(!ctrl.multiMode),
                          ),
                          const SizedBox(width: 3),
                          _MiniPill(
                            label: 'Pages',
                            active: ctrl.pagesPanelOpen,
                            onTap: ctrl.togglePagesPanel,
                          ),
                          const SizedBox(width: 3),
                          _MiniPill(
                            label: 'Features',
                            active: ctrl.featuresPanelOpen,
                            onTap: ctrl.toggleFeaturesPanel,
                          ),
                          const SizedBox(width: 3),
                          _MiniPill(
                            label: 'Pro',
                            active: ctrl.proToolsPanelOpen,
                            onTap: ctrl.toggleProToolsPanel,
                          ),
                          const SizedBox(width: 3),
                          _MiniPill(
                            key: const ValueKey('toolbar-code-btn'),
                            label: '</> Code',
                            active: ctrl.codePanelOpen,
                            onTap: ctrl.toggleCodePanel,
                          ),
                        ],
                        const SizedBox(width: 3),
                        _MiniPill(
                          key: const ValueKey('toolbar-full-ide-btn'),
                          label: 'IDE',
                          active: false,
                          onTap: () =>
                              StudioProIdeWorkspace.show(context, ctrl),
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          key: const ValueKey('toolbar-push-all-btn'),
                          label: FleetSyncService.instance.isPushing
                              ? 'Syncing...'
                              : 'Push All',
                          active: FleetSyncService.instance.autoPushOnEdit,
                          onTap: () async {
                            final messenger = ScaffoldMessenger.maybeOf(
                              context,
                            );
                            final okLocal = await ctrl.publishLiveSyncToUser();
                            final pkg = await ctrl.exportLiveSyncPackageJson();
                            final okFleet = await FleetSyncService.instance
                                .pushSpecToFleet(pkg, reason: 'toolbar-push');
                            if (messenger != null) {
                              messenger
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      okFleet
                                          ? 'Pushed live (${ctrl.collectActiveAssetMappings().length} assets) to User app & all online phones!'
                                          : okLocal
                                          ? 'Live synced (${ctrl.collectActiveAssetMappings().length} assets) directly to BAD GYM User!'
                                          : 'Live spec staged locally for User app.',
                                    ),
                                    duration: const Duration(
                                      milliseconds: 1800,
                                    ),
                                  ),
                                );
                            }
                          },
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          key: const ValueKey('toolbar-ecosystem-hub-btn'),
                          label: 'Hub',
                          active: false,
                          onTap: () => showDialog<void>(
                            context: context,
                            barrierColor: Colors.transparent,
                            builder: (_) =>
                                ExternalEcosystemHubSheet(ctrl: ctrl),
                          ),
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          key: const ValueKey('toolbar-export-btn'),
                          label: 'Export',
                          active: false,
                          onTap: () =>
                              StudioCanvaExportSheet.show(context, ctrl),
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          key: const ValueKey('toolbar-ai-copilot-btn'),
                          label: 'AI',
                          active: ctrl.aiPanelOpen,
                          onTap: ctrl.toggleAiPanel,
                        ),
                        if (!ctrl.simpleCreativeMode) ...[
                          const SizedBox(width: 3),
                          _MiniPill(
                            key: const ValueKey('toolbar-team-collab-btn'),
                            label: 'Team',
                            active: ctrl.teamPanelOpen,
                            onTap: ctrl.toggleTeamPanel,
                          ),
                          const SizedBox(width: 3),
                          _MiniPill(
                            label: ctrl.showHudBanner ? 'HUD ✓' : 'HUD',
                            active: ctrl.showHudBanner,
                            onTap: ctrl.toggleHudBanner,
                          ),
                        ],
                        const SizedBox(width: 3),
                        _MiniPill(
                          label: 'Undo',
                          active: ctrl.canUndo,
                          onTap: () {
                            if (ctrl.canUndo) ctrl.undo();
                          },
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          label: 'Redo',
                          active: ctrl.canRedo,
                          onTap: () {
                            if (ctrl.canRedo) ctrl.redo();
                          },
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          label: ctrl.panelExpanded ? 'Hide' : 'Tune',
                          active: ctrl.panelExpanded,
                          onTap: ctrl.togglePanel,
                        ),
                        const SizedBox(width: 3),
                        _MiniPill(
                          label: 'HideBar',
                          active: false,
                          onTap: ctrl.toggleToolBarHidden,
                        ),
                        const SizedBox(width: 3),
                      ],
                      if (!ctrl.enabled) ...[
                        Semantics(
                          label: 'Theme switcher',
                          button: true,
                          child: InkWell(
                            key: const ValueKey('quick-theme-button'),
                            onTap: ctrl.toggleQuickThemeTray,
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              height: 20,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: ctrl.quickThemeTrayOpen
                                      ? [
                                          Color(
                                            ctrl
                                                .effectiveDesignTheme
                                                .accentSecondary,
                                          ),
                                          Color(
                                            ctrl
                                                .effectiveDesignTheme
                                                .accentPrimary,
                                          ),
                                        ]
                                      : const [
                                          Color(0xFF7028D9),
                                          Color(0xFF28105B),
                                        ],
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                ),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: const Color(
                                    0xFFE9D7FF,
                                  ).withValues(alpha: 0.72),
                                  width: 1.0,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x3328105B),
                                    blurRadius: 6,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        colors: [
                                          Color(
                                            ctrl.effectiveDesignTheme.canvasTop,
                                          ),
                                          Color(
                                            ctrl
                                                .effectiveDesignTheme
                                                .accentPrimary,
                                          ),
                                        ],
                                      ),
                                      border: Border.all(
                                        color: Colors.white70,
                                        width: 0.6,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Text(
                                    'Theme',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Semantics(
                          label: 'Open AI Copilot',
                          button: true,
                          child: InkWell(
                            key: const ValueKey('quick-ai-button'),
                            onTap: ctrl.openAiPanel,
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              height: 20,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF0EA5E9),
                                    Color(0xFF1E3A8A),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: const Color(
                                    0xFFBAE6FD,
                                  ).withValues(alpha: 0.75),
                                  width: 0.9,
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 10,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 3),
                                  Text(
                                    'AI',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Semantics(
                          label: 'Voice AI Command',
                          button: true,
                          child: InkWell(
                            key: const ValueKey('quick-voice-button'),
                            onTap: () {
                              ctrl.openAiPanel();
                              StudioAiCopilotEngine.instance.startVoiceCommand(
                                ctrl,
                              );
                            },
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF065F46,
                                ).withValues(alpha: 0.85),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF6EE7B7),
                                  width: 0.9,
                                ),
                              ),
                              child: const Icon(
                                Icons.mic_rounded,
                                size: 11,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Semantics(
                        label: 'Studio toggle',
                        button: true,
                        child: InkWell(
                          key: const ValueKey('studio-toggle-button'),
                          onTap: ctrl.toggleEnabled,
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: ctrl.enabled
                                  ? const Color(
                                      0xFF0F172A,
                                    ).withValues(alpha: 0.92)
                                  : const Color(
                                      0xFF0F172A,
                                    ).withValues(alpha: 0.55),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: ctrl.enabled
                                    ? const Color(0xFF22C55E)
                                    : Colors.white54,
                                width: 0.9,
                              ),
                            ),
                            child: Icon(
                              Icons.tune_rounded,
                              size: 12,
                              color: ctrl.enabled
                                  ? const Color(0xFFBFE33A)
                                  : Colors.white70,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                  return Positioned(
                    left: ctrl.toolBarMaximized
                        ? 4.0
                        : (8 + ctrl.toolBarOffset.dx).clamp(
                            0.0,
                            math.max(0.0, screen.width - 104),
                          ),
                    bottom: (4 + ctrl.toolBarOffset.dy).clamp(
                      4.0,
                      math.max(4.0, screen.height - 72),
                    ),
                    child: ctrl.enabled
                        ? Stack(
                            clipBehavior: Clip.none,
                            children: [
                              ClipRRect(
                                key: const ValueKey('studio-toolbar-glass'),
                                borderRadius: BorderRadius.circular(14),
                                child: BackdropFilter(
                                  filter: ui.ImageFilter.blur(
                                    sigmaX: glass.blurSigma,
                                    sigmaY: glass.blurSigma,
                                  ),
                                  child: Container(
                                    width: tbW,
                                    height: ctrl.toolBarMinimized ? null : tbH,
                                    constraints: BoxConstraints(
                                      maxWidth: tbMaxW,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          glass.gradientTop,
                                          glass.gradientBottom,
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: glass.borderColor,
                                        width: 1.0,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        _ToolBarGripHandle(ctrl: ctrl),
                                        if (!ctrl.toolBarMinimized)
                                          Flexible(
                                            fit: tbH != null
                                                ? FlexFit.tight
                                                : FlexFit.loose,
                                            child: SingleChildScrollView(
                                              key: const ValueKey(
                                                'studio-toolbar-control-rail',
                                              ),
                                              physics: const BouncingScrollPhysics(
                                                parent:
                                                    AlwaysScrollableScrollPhysics(),
                                              ),
                                              scrollDirection: Axis.horizontal,
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                    6,
                                                    4,
                                                    28,
                                                    6,
                                                  ),
                                              child: wrapPills,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              if (!ctrl.toolBarMinimized)
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: _ToolBarResizeHandle(ctrl: ctrl),
                                ),
                            ],
                          )
                        : ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: math.max(0.0, screen.width - 16),
                            ),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(6, 2, 6, 4),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF0F172A,
                                ).withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: glass.borderColor),
                              ),
                              child: SingleChildScrollView(
                                key: const ValueKey(
                                  'studio-toolbar-control-rail',
                                ),
                                physics: const BouncingScrollPhysics(
                                  parent: AlwaysScrollableScrollPhysics(),
                                ),
                                scrollDirection: Axis.horizontal,
                                child: wrapPills,
                              ),
                            ),
                          ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

/// Public entrypoint so MemberDashboardScreen can render `zLayer < 0` shapes
/// behind dashboard cards using the identical vector/gradient/3D-text engine.
Widget buildStudioBackShapeLayer(
  StudioShape shape, {
  bool interactive = false,
}) => _ShapeLayerItem(shape: shape, renderCleanOnly: !interactive);

Gradient? _buildShapeGradient(StudioShape s) {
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

List<BoxShadow>? _buildShapeOuterShadows(StudioShape s) {
  final list = <BoxShadow>[];
  if (s.shadowBlur > 0.1) {
    list.add(
      BoxShadow(
        color: Color(s.shadowColorValue),
        blurRadius: s.shadowBlur,
        offset: Offset(s.shadowDx, s.shadowDy),
      ),
    );
  }
  for (final sh in s.shadows) {
    if (!sh.inset && sh.blur > 0.05) {
      list.add(
        BoxShadow(
          color: Color(sh.color),
          blurRadius: sh.blur,
          spreadRadius: sh.spread,
          offset: Offset(sh.dx, sh.dy),
        ),
      );
    }
  }
  return list.isEmpty ? null : list;
}

Path _buildUniversalShapePath(StudioShape shape, Size size) {
  final w = size.width;
  final h = size.height;
  if (shape.kind == StudioShapeKind.ellipse ||
      shape.kind == StudioShapeKind.glowOrb ||
      shape.kind == StudioShapeKind.goldRingBadge) {
    return Path()..addOval(Offset.zero & size);
  }
  if (shape.kind == StudioShapeKind.pill ||
      shape.kind == StudioShapeKind.capsulePortal) {
    return Path()..addRRect(
      RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(math.min(w, h) / 2),
      ),
    );
  }
  if (shape.kind == StudioShapeKind.rect ||
      shape.kind == StudioShapeKind.neumorphCard ||
      shape.kind == StudioShapeKind.neonBacklitCard) {
    return Path()..addRRect(
      RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(shape.cornerRadius.clamp(0.0, math.min(w, h) / 2)),
      ),
    );
  }
  if (shape.kind == StudioShapeKind.ribbon ||
      shape.kind == StudioShapeKind.wave ||
      shape.kind == StudioShapeKind.flowerBlob ||
      shape.kind == StudioShapeKind.starburst ||
      shape.kind == StudioShapeKind.archWindow ||
      shape.kind == StudioShapeKind.sCurveSplit ||
      shape.kind == StudioShapeKind.leafBanner ||
      shape.kind == StudioShapeKind.waterSplash ||
      shape.kind == StudioShapeKind.mosaicTile) {
    return _PosterVectorShapePainter(shape: shape)._buildPath(size);
  }
  if (shape.kind == StudioShapeKind.pen && shape.points.length >= 2) {
    return _PenVectorClipper(
      points: shape.points,
      closed: shape.penClosed,
      smooth: shape.penSmooth,
    ).getClip(size);
  }
  return buildStudioShapePath(shape.kind, w, h, sides: shape.sides);
}

class _UniversalShapeClipper extends CustomClipper<Path> {
  const _UniversalShapeClipper(this.shape);

  final StudioShape shape;

  @override
  Path getClip(Size size) => _buildUniversalShapePath(shape, size);

  @override
  bool shouldReclip(covariant _UniversalShapeClipper old) =>
      old.shape.kind != shape.kind ||
      old.shape.cornerRadius != shape.cornerRadius ||
      old.shape.skewDeg != shape.skewDeg ||
      old.shape.pointsCount != shape.pointsCount ||
      old.shape.waveAmplitude != shape.waveAmplitude ||
      old.shape.sides != shape.sides ||
      old.shape.points != shape.points;
}

/// Paints real outer multi-shadows, inner/inset bevel shadows, gradient border
/// strokes, outer neon rim glow, and 3D Fresnel gloss across ANY shape path.
class _ShapeFxOverlayPainter extends CustomPainter {
  const _ShapeFxOverlayPainter({required this.shape, this.isBackLayer = false});

  final StudioShape shape;
  final bool isBackLayer;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildUniversalShapePath(shape, size);
    if (isBackLayer) {
      for (final sh in shape.shadows) {
        if (sh.inset || sh.blur <= 0.1) continue;
        canvas.drawPath(
          path.shift(Offset(sh.dx, sh.dy)),
          Paint()
            ..color = Color(sh.color)
            ..style = PaintingStyle.fill
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, sh.blur),
        );
      }
      return;
    }

    // Inner / inset shadows clipped strictly inside shape contour
    final insetList = shape.shadows.where((s) => s.inset).toList();
    if (insetList.isNotEmpty) {
      canvas.save();
      canvas.clipPath(path);
      final bounds = (Offset.zero & size).inflate(40);
      for (final sh in insetList) {
        final hole = Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(bounds)
          ..addPath(path, Offset(sh.dx, sh.dy));
        canvas.drawPath(
          hole,
          Paint()
            ..color = Color(sh.color)
            ..style = PaintingStyle.fill
            ..maskFilter = MaskFilter.blur(
              BlurStyle.normal,
              sh.blur.clamp(0.5, 48.0),
            ),
        );
      }
      canvas.restore();
    }

    // 3D curved specular Fresnel gloss highlight near top rim
    if (shape.glossIntensity > 0.02) {
      canvas.save();
      canvas.clipPath(path);
      final glossRect = Rect.fromLTWH(0, 0, size.width, size.height * 0.48);
      canvas.drawRect(
        glossRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(
                alpha: (0.58 * shape.glossIntensity).clamp(0.0, 0.72),
              ),
              Colors.white.withValues(alpha: 0.0),
            ],
          ).createShader(glossRect),
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(
            alpha: (0.65 * shape.glossIntensity).clamp(0.0, 0.78),
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      canvas.restore();
    }

    // Gradient Border Stroke + Neon Rim Glow Blur (works on EVERY shape)
    final hasGradBorder =
        shape.strokeGradientValue != null && shape.strokeWidth > 0.1;
    final hasNeonGlow = shape.strokeGlowBlur > 0.2 && shape.strokeWidth > 0.1;
    if (hasGradBorder || hasNeonGlow) {
      final shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(shape.strokeValue),
          Color(shape.strokeGradientValue ?? shape.strokeValue),
        ],
      ).createShader(Offset.zero & size);
      if (hasNeonGlow) {
        canvas.drawPath(
          path,
          Paint()
            ..shader = shader
            ..style = PaintingStyle.stroke
            ..strokeWidth = shape.strokeWidth + 3.0
            ..maskFilter = MaskFilter.blur(
              BlurStyle.normal,
              shape.strokeGlowBlur,
            ),
        );
      }
      if (hasGradBorder) {
        canvas.drawPath(
          path,
          Paint()
            ..shader = shader
            ..style = PaintingStyle.stroke
            ..strokeWidth = shape.strokeWidth
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ShapeFxOverlayPainter old) =>
      old.shape != shape || old.isBackLayer != isBackLayer;
}

/// Interactive 0°–360° circular Gradient Angle Dial (Volt 270° style).
class _GradientAngleDial extends StatelessWidget {
  const _GradientAngleDial({
    required this.angleDeg,
    required this.startColor,
    required this.endColor,
    required this.onChanged,
  });

  final double angleDeg;
  final Color startColor;
  final Color endColor;
  final ValueChanged<double> onChanged;

  void _updateFromLocal(Offset local, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final rad = math.atan2(local.dy - center.dy, local.dx - center.dx);
    var deg = rad * 180.0 / math.pi;
    if (deg < 0) deg += 360.0;
    onChanged(deg);
  }

  @override
  Widget build(BuildContext context) {
    const dialSize = 48.0;
    final norm = ((angleDeg % 360) + 360) % 360;
    final rad = norm * math.pi / 180.0;
    final knobX = dialSize / 2 + math.cos(rad) * 18;
    final knobY = dialSize / 2 + math.sin(rad) * 18;
    return GestureDetector(
      key: const ValueKey('shape-gradient-angle-dial'),
      onTapDown: (d) =>
          _updateFromLocal(d.localPosition, const Size(dialSize, dialSize)),
      onPanUpdate: (d) =>
          _updateFromLocal(d.localPosition, const Size(dialSize, dialSize)),
      child: SizedBox(
        width: dialSize,
        height: dialSize,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: dialSize,
              height: dialSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [startColor, endColor],
                  begin: Alignment(-math.cos(rad), -math.sin(rad)),
                  end: Alignment(math.cos(rad), math.sin(rad)),
                ),
                border: Border.all(color: Colors.white70, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Text(
                '${norm.round()}°',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w900,
                  shadows: [Shadow(color: Colors.black87, blurRadius: 3)],
                ),
              ),
            ),
            Positioned(
              left: knobX - 4.5,
              top: knobY - 4.5,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.black54, width: 1),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

FontWeight _shapeWeightForLevel(int level) => switch (level.clamp(0, 3)) {
  0 => FontWeight.w400,
  1 => FontWeight.w600,
  2 => FontWeight.w700,
  _ => FontWeight.w900,
};

Widget? _buildRichShapeText(
  StudioShape shape,
  String rawLabel,
  ElementOverride textOv,
) {
  final label = shape.textAllCaps ? rawLabel.toUpperCase() : rawLabel;
  if (label.isEmpty) return null;
  final fColor = textOv.textColorValue != null
      ? Color(textOv.textColorValue!)
      : shape.textColorValue != null
      ? Color(shape.textColorValue!)
      : (shape.kind == StudioShapeKind.text
            ? Color(shape.fillValue)
            : Colors.white);
  final fSize = (shape.fontSize + textOv.fontSizeDelta).clamp(6.0, 120.0);
  final fWeight =
      textOv.resolvedFontWeight ?? _shapeWeightForLevel(shape.fontWeightLevel);
  final fFamily = textOv.fontFamily ?? shape.fontFamily;
  final lSpacing = shape.letterSpacing + textOv.letterSpacingDelta;
  final align = shape.kind == StudioShapeKind.text
      ? TextAlign.start
      : TextAlign.center;
  final baseStyle = TextStyle(
    fontFamily: fFamily,
    color: fColor,
    fontSize: fSize,
    fontWeight: fWeight,
    fontStyle: shape.textItalic ? FontStyle.italic : FontStyle.normal,
    letterSpacing: lSpacing,
    height: shape.textLineHeight.clamp(0.8, 2.5),
    shadows: shape.textShadowBlur > 0.2
        ? [
            Shadow(
              color: Color(shape.textShadowColorValue),
              blurRadius: shape.textShadowBlur,
              offset: const Offset(0, 2),
            ),
          ]
        : null,
  );
  final hasGradText =
      shape.textGradientStart != null && shape.textGradientEnd != null;
  final hasExtrude = shape.extrudeDepth > 0.2;
  final hasStroke = shape.textStrokeWidth > 0.1;

  Widget coreText = Text(
    label,
    maxLines: 3,
    overflow: TextOverflow.ellipsis,
    textAlign: align,
    style: hasGradText ? baseStyle.copyWith(color: Colors.white) : baseStyle,
  );
  if (hasGradText) {
    final gColors = <Color>[
      Color(shape.textGradientStart!),
      if (shape.textGradientMid != null) Color(shape.textGradientMid!),
      Color(shape.textGradientEnd!),
    ];
    coreText = ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => LinearGradient(
        colors: gColors,
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(bounds),
      child: coreText,
    );
  }
  if (!hasExtrude && !hasStroke) return coreText;

  final steps = shape.extrudeDepth.ceil().clamp(0, 10);
  return Stack(
    clipBehavior: Clip.none,
    alignment: shape.kind == StudioShapeKind.text
        ? Alignment.centerLeft
        : Alignment.center,
    children: [
      for (var i = steps; i >= 1; i--)
        Transform.translate(
          offset: Offset(i * 0.9, i * 1.0),
          child: Text(
            label,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            textAlign: align,
            style: baseStyle.copyWith(color: Color(shape.extrudeColorValue)),
          ),
        ),
      if (hasStroke)
        Text(
          label,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          textAlign: align,
          style: baseStyle.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = shape.textStrokeWidth * 2
              ..strokeJoin = StrokeJoin.round
              ..color = Color(shape.textStrokeColorValue),
          ),
        ),
      coreText,
    ],
  );
}

/// One user-added primitive, positioned by its resting x/y and wrapped in
/// the usual bounds tag so selection, drag, resize handles and the
/// tri-tone ring all behave exactly like a dashboard component.
class _ShapeLayerItem extends StatelessWidget {
  const _ShapeLayerItem({required this.shape, this.renderCleanOnly = false});

  final StudioShape shape;
  final bool renderCleanOnly;

  @override
  Widget build(BuildContext context) {
    if (shape.hidden) return const SizedBox.shrink();
    final ctrl = LayoutDebugController.instance;
    final textId = '${shape.id}:Text';
    final textOv = ctrl.overrideFor(textId);
    final label = ctrl.effectiveText(textId, shape.text);
    final textChild = _buildRichShapeText(shape, label, textOv);
    final grad = _buildShapeGradient(shape);
    final radius = BorderRadius.circular(shape.cornerRadius.clamp(0.0, 120.0));
    final shadows = _buildShapeOuterShadows(shape);
    final curatedIcon = studioCuratedIconById(shape.iconId);
    final iconWidget = curatedIcon == null
        ? null
        : Icon(
            curatedIcon,
            size: shape.iconSize.clamp(10.0, 140.0),
            color: Color(
              shape.iconColorValue ?? shape.textColorValue ?? 0xFFFFFFFF,
            ),
          );
    final combinedOverlay = iconWidget == null
        ? textChild
        : (textChild == null
              ? iconWidget
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [iconWidget, const SizedBox(height: 2), textChild],
                ));

    Widget buildCustomVector(CustomPainter painter, {bool withText = true}) {
      return SizedBox(
        width: shape.width,
        height: shape.height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(child: CustomPaint(painter: painter)),
            if (withText && textChild != null) Center(child: textChild),
          ],
        ),
      );
    }

    final hasLottie = shape.lottieJson != null && shape.lottieJson!.isNotEmpty;
    final hasSvg = shape.svgMarkup != null && shape.svgMarkup!.isNotEmpty;
    final hasMotionGraphic =
        shape.motionGraphicPreset != null &&
        shape.motionGraphicPreset!.isNotEmpty;
    final hasMotionVideo =
        shape.motionVideoPreset != null && shape.motionVideoPreset!.isNotEmpty;
    Widget body = hasMotionGraphic || hasMotionVideo
        ? _StudioMotionLoopLayer(
            width: shape.width,
            height: shape.height,
            preset: hasMotionVideo
                ? shape.motionVideoPreset!
                : shape.motionGraphicPreset!,
            isVideoLoop: hasMotionVideo,
            speed: shape.animSpeed,
          )
        : hasLottie
        ? SizedBox(
            width: shape.width,
            height: shape.height,
            child: Lottie.memory(
              Uint8List.fromList(utf8.encode(shape.lottieJson!)),
              fit: BoxFit.contain,
            ),
          )
        : hasSvg
        ? SizedBox(
            width: shape.width,
            height: shape.height,
            child: full_svg.AnimatedSvgPicture.string(
              shape.svgMarkup!,
              width: shape.width,
              height: shape.height,
              fit: BoxFit.contain,
            ),
          )
        : shape.boolOpIndex > 0
        ? SizedBox(
            width: shape.width,
            height: shape.height,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _BooleanVectorShapePainter(
                      primaryKind: shape.kind,
                      secondaryKind:
                          shape.boolSecondaryKind ?? StudioShapeKind.ellipse,
                      opIndex: shape.boolOpIndex,
                      offsetX: shape.boolOffsetX,
                      offsetY: shape.boolOffsetY,
                      sides: shape.sides,
                      fill: Color(shape.fillValue),
                      gradientTo: shape.fillGradientValue == null
                          ? null
                          : Color(shape.fillGradientValue!),
                      stroke: Color(shape.strokeValue),
                      strokeWidth: shape.strokeWidth,
                    ),
                  ),
                ),
                if (textChild != null) Center(child: textChild),
              ],
            ),
          )
        : switch (shape.kind) {
            StudioShapeKind.pen => Container(
              width: shape.width,
              height: shape.height,
              color: Colors.transparent,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _PenShapePainter(
                        points: shape.points,
                        closed: shape.penClosed,
                        smooth: shape.penSmooth,
                        fill: Color(shape.fillValue),
                        gradientTo: shape.fillGradientValue == null
                            ? null
                            : Color(shape.fillGradientValue!),
                        stroke: Color(shape.strokeValue),
                        strokeWidth: shape.strokeWidth,
                        shadowBlur: shape.shadowBlur,
                        shadowColor: Color(shape.shadowColorValue),
                        showHandles:
                            !renderCleanOnly &&
                            ctrl.enabled &&
                            ctrl.editMode &&
                            ctrl.selectedId == shape.id,
                        activePointIndex: ctrl.penPointIndex,
                      ),
                    ),
                  ),
                  if ((ctrl.overrideFor(shape.id).imageSource ?? '').isNotEmpty)
                    Positioned.fill(
                      child: ClipPath(
                        clipper: _PenVectorClipper(
                          points: shape.points,
                          closed: shape.penClosed,
                          smooth: shape.penSmooth,
                        ),
                        child: Builder(
                          builder: (_) {
                            final ov = ctrl.overrideFor(shape.id);
                            final src = ov.imageSource!;
                            return Opacity(
                              opacity: ov.opacity.clamp(0.0, 1.0),
                              child: src.startsWith('assets/')
                                  ? Image.asset(src, fit: BoxFit.cover)
                                  : Image.file(
                                      File(src),
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          const SizedBox.shrink(),
                                    ),
                            );
                          },
                        ),
                      ),
                    ),
                  if (textChild != null) Center(child: textChild),
                ],
              ),
            ),
            StudioShapeKind.rect || StudioShapeKind.pill =>
              shape.glass
                  ? ClipRRect(
                      borderRadius: shape.kind == StudioShapeKind.pill
                          ? BorderRadius.circular(999)
                          : radius,
                      child: BackdropFilter(
                        filter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                        child: Container(
                          width: shape.width,
                          height: shape.height,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient:
                                grad ??
                                const LinearGradient(
                                  colors: [
                                    Color(0x59FFFFFF),
                                    Color(0x1AFFFFFF),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                            borderRadius: shape.kind == StudioShapeKind.pill
                                ? BorderRadius.circular(999)
                                : radius,
                            boxShadow: shadows,
                            border: Border.all(
                              color: shape.strokeWidth > 0
                                  ? Color(shape.strokeValue)
                                  : const Color(0x8CFFFFFF),
                              width: shape.strokeWidth > 0
                                  ? shape.strokeWidth
                                  : 1.5,
                            ),
                          ),
                          child: textChild,
                        ),
                      ),
                    )
                  : Container(
                      width: shape.width,
                      height: shape.height,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: grad == null ? Color(shape.fillValue) : null,
                        gradient: grad,
                        borderRadius: shape.kind == StudioShapeKind.pill
                            ? BorderRadius.circular(999)
                            : radius,
                        boxShadow: shadows,
                        border: shape.strokeWidth > 0
                            ? Border.all(
                                color: Color(shape.strokeValue),
                                width: shape.strokeWidth,
                              )
                            : null,
                      ),
                      child: textChild,
                    ),
            StudioShapeKind.ellipse || StudioShapeKind.glowOrb =>
              shape.glass
                  ? ClipOval(
                      child: BackdropFilter(
                        filter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                        child: Container(
                          width: shape.width,
                          height: shape.height,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient:
                                grad ??
                                const LinearGradient(
                                  colors: [
                                    Color(0x59FFFFFF),
                                    Color(0x1AFFFFFF),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                            shape: BoxShape.circle,
                            boxShadow: shadows,
                            border: Border.all(
                              color: shape.strokeWidth > 0
                                  ? Color(shape.strokeValue)
                                  : const Color(0x8CFFFFFF),
                              width: shape.strokeWidth > 0
                                  ? shape.strokeWidth
                                  : 1.5,
                            ),
                          ),
                          child: textChild,
                        ),
                      ),
                    )
                  : Container(
                      width: shape.width,
                      height: shape.height,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: grad == null ? Color(shape.fillValue) : null,
                        gradient: grad,
                        shape: BoxShape.circle,
                        boxShadow: shadows,
                        border: shape.strokeWidth > 0
                            ? Border.all(
                                color: Color(shape.strokeValue),
                                width: shape.strokeWidth,
                              )
                            : null,
                      ),
                      child: textChild,
                    ),
            StudioShapeKind.ribbon ||
            StudioShapeKind.wave ||
            StudioShapeKind.flowerBlob ||
            StudioShapeKind.starburst ||
            StudioShapeKind.rayBurst ||
            StudioShapeKind.archWindow ||
            StudioShapeKind.sCurveSplit ||
            StudioShapeKind.neumorphCard ||
            StudioShapeKind.capsulePortal ||
            StudioShapeKind.neonBacklitCard ||
            StudioShapeKind.goldRingBadge ||
            StudioShapeKind.leafBanner ||
            StudioShapeKind.waterSplash ||
            StudioShapeKind.mosaicTile => buildCustomVector(
              _PosterVectorShapePainter(shape: shape, shaderSpec: grad),
              withText: shape.kind != StudioShapeKind.rayBurst,
            ),
            StudioShapeKind.triangle => buildCustomVector(
              _TriangleShapePainter(
                fill: Color(shape.fillValue),
                gradientTo: shape.fillGradientValue == null
                    ? null
                    : Color(shape.fillGradientValue!),
                stroke: Color(shape.strokeValue),
                strokeWidth: shape.strokeWidth,
              ),
            ),
            StudioShapeKind.star => buildCustomVector(
              _StarShapePainter(
                fill: Color(shape.fillValue),
                gradientTo: shape.fillGradientValue == null
                    ? null
                    : Color(shape.fillGradientValue!),
                stroke: Color(shape.strokeValue),
                strokeWidth: shape.strokeWidth,
              ),
            ),
            StudioShapeKind.arrow => buildCustomVector(
              _ArrowShapePainter(
                fill: Color(shape.fillValue),
                gradientTo: shape.fillGradientValue == null
                    ? null
                    : Color(shape.fillGradientValue!),
                stroke: Color(shape.strokeValue),
                strokeWidth: shape.strokeWidth,
              ),
            ),
            StudioShapeKind.polygon => buildCustomVector(
              _PolygonShapePainter(
                fill: Color(shape.fillValue),
                gradientTo: shape.fillGradientValue == null
                    ? null
                    : Color(shape.fillGradientValue!),
                stroke: Color(shape.strokeValue),
                strokeWidth: shape.strokeWidth,
                sides: shape.sides,
              ),
            ),
            StudioShapeKind.line => SizedBox(
              width: shape.width,
              height: shape.height < 24 ? 24 : shape.height,
              child: CustomPaint(
                painter: _LineShapePainter(
                  color: Color(shape.strokeValue),
                  strokeWidth: shape.strokeWidth <= 0 ? 3 : shape.strokeWidth,
                ),
              ),
            ),
            StudioShapeKind.text => SizedBox(
              width: shape.width,
              height: shape.height,
              child: Align(alignment: Alignment.centerLeft, child: textChild),
            ),
          };

    final hasMask =
        shape.maskImageSource != null && shape.maskImageSource!.isNotEmpty;
    final hasBackShadows = shape.shadows.any((s) => !s.inset && s.blur > 0.1);
    final hasOverlayFx =
        shape.shadows.any((s) => s.inset) ||
        shape.glossIntensity > 0.02 ||
        shape.strokeGradientValue != null ||
        shape.strokeGlowBlur > 0.2 ||
        hasMask ||
        (iconWidget != null &&
            shape.kind != StudioShapeKind.text &&
            shape.kind != StudioShapeKind.line);

    if (hasBackShadows || hasOverlayFx) {
      final baseVisual = body;
      body = SizedBox(
        width: shape.width,
        height: shape.height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (hasBackShadows &&
                shape.kind != StudioShapeKind.rect &&
                shape.kind != StudioShapeKind.pill &&
                shape.kind != StudioShapeKind.ellipse &&
                shape.kind != StudioShapeKind.glowOrb)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _ShapeFxOverlayPainter(
                      shape: shape,
                      isBackLayer: true,
                    ),
                  ),
                ),
              ),
            Positioned.fill(child: baseVisual),
            if (hasMask)
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipPath(
                    clipper: _UniversalShapeClipper(shape),
                    child: Opacity(
                      opacity: shape.maskImageOpacity.clamp(0.05, 1.0),
                      child: Transform.translate(
                        offset: Offset(shape.maskImageDx, shape.maskImageDy),
                        child: Transform.scale(
                          scale: shape.maskImageScale.clamp(0.05, 100.0),
                          child: shape.maskImageSource!.startsWith('/')
                              ? Image.file(
                                  File(shape.maskImageSource!),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox.shrink(),
                                )
                              : Image.asset(
                                  shape.maskImageSource!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox.shrink(),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (shape.shadows.any((s) => s.inset) ||
                shape.glossIntensity > 0.02 ||
                shape.strokeGradientValue != null ||
                shape.strokeGlowBlur > 0.2)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _ShapeFxOverlayPainter(shape: shape),
                  ),
                ),
              ),
            if (combinedOverlay != null && hasMask)
              Positioned.fill(child: Center(child: combinedOverlay))
            else if (iconWidget != null && textChild == null)
              Positioned.fill(child: Center(child: iconWidget)),
          ],
        ),
      );
    }

    if (shape.reflectionOpacity > 0.02) {
      final reflH = (shape.height * shape.reflectionHeight.clamp(0.1, 0.85))
          .clamp(10.0, 220.0);
      final reflected = body;
      body = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          reflected,
          IgnorePointer(
            child: SizedBox(
              width: shape.width,
              height: reflH,
              child: ClipRect(
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(
                        alpha: shape.reflectionOpacity.clamp(0.05, 0.85),
                      ),
                      Colors.transparent,
                    ],
                  ).createShader(bounds),
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.diagonal3Values(1.0, -1.0, 1.0),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: reflected,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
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
    if (renderCleanOnly) {
      return body;
    }

    return DebugBoundsTag(
      label: shape.id,
      radius: shape.cornerRadius.clamp(0.0, 40.0),
      fontSize: shape.fontSize,
      isGraphic: true,
      color: const Color(0xFF0EA5E9),
      child: body,
    );
  }
}

/// Renders Figma/Framer/Poppi/Revital/Light+Fit/AMX vector poster primitives:
/// angled ribbons, sine/scalloped section waves, flower blobs, jagged starbursts
/// and radial highlight rays — each with gradient shader + directional shadow.
class _PosterVectorShapePainter extends CustomPainter {
  const _PosterVectorShapePainter({required this.shape, this.shaderSpec});

  final StudioShape shape;
  final Gradient? shaderSpec;

  Path _buildPath(Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path();
    switch (shape.kind) {
      case StudioShapeKind.ribbon:
        final skew =
            (h * math.tan(shape.skewDeg.clamp(-40.0, 40.0) * math.pi / 180.0))
                .clamp(-w * 0.35, w * 0.35);
        final leftTop = skew >= 0 ? skew : 0.0;
        final leftBot = skew >= 0 ? 0.0 : -skew;
        final rightTop = skew >= 0 ? w : w + skew;
        final rightBot = skew >= 0 ? w - skew : w;
        path
          ..moveTo(leftTop, 0)
          ..lineTo(rightTop, 0)
          ..lineTo(rightBot, h)
          ..lineTo(leftBot, h)
          ..close();
        return path;
      case StudioShapeKind.wave:
        final bumps = shape.pointsCount.clamp(3, 20);
        final seg = w / bumps;
        final amp = (h * shape.waveAmplitude.clamp(0.05, 0.45));
        path.moveTo(0, amp);
        for (var i = 0; i < bumps; i++) {
          final x0 = i * seg;
          final dir = i.isEven ? -amp : amp;
          path.quadraticBezierTo(x0 + seg * 0.5, amp + dir, x0 + seg, amp);
        }
        path
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        return path;
      case StudioShapeKind.flowerBlob:
        final lobes = shape.pointsCount.clamp(6, 24);
        final cx = w / 2;
        final cy = h / 2;
        final rx = math.min(w, h) / 2 - 2;
        final inner = rx * 0.78;
        for (var i = 0; i < lobes; i++) {
          final a0 = i * 2 * math.pi / lobes;
          final aMid = (i + 0.5) * 2 * math.pi / lobes;
          final a1 = (i + 1) * 2 * math.pi / lobes;
          final p0 = Offset(
            cx + inner * math.cos(a0),
            cy + inner * math.sin(a0),
          );
          final pCtrl = Offset(
            cx + rx * 1.08 * math.cos(aMid),
            cy + rx * 1.08 * math.sin(aMid),
          );
          final p1 = Offset(
            cx + inner * math.cos(a1),
            cy + inner * math.sin(a1),
          );
          if (i == 0) path.moveTo(p0.dx, p0.dy);
          path.quadraticBezierTo(pCtrl.dx, pCtrl.dy, p1.dx, p1.dy);
        }
        path.close();
        return path;
      case StudioShapeKind.starburst:
        final pts = shape.pointsCount.clamp(8, 28) * 2;
        final cx = w / 2;
        final cy = h / 2;
        final outer = math.min(w, h) / 2 - 2;
        final inner = outer * 0.72;
        for (var i = 0; i < pts; i++) {
          final r = i.isEven ? outer : inner;
          final ang = -math.pi / 2 + i * 2 * math.pi / pts;
          final pt = Offset(cx + r * math.cos(ang), cy + r * math.sin(ang));
          if (i == 0) {
            path.moveTo(pt.dx, pt.dy);
          } else {
            path.lineTo(pt.dx, pt.dy);
          }
        }
        path.close();
        return path;
      case StudioShapeKind.archWindow:
        final archR = w / 2;
        final botR = shape.cornerRadius.clamp(0.0, 28.0);
        path
          ..moveTo(0, archR)
          ..arcToPoint(Offset(w, archR), radius: Radius.circular(archR))
          ..lineTo(w, h - botR)
          ..quadraticBezierTo(w, h, w - botR, h)
          ..lineTo(botR, h)
          ..quadraticBezierTo(0, h, 0, h - botR)
          ..close();
        return path;
      case StudioShapeKind.sCurveSplit:
        path
          ..moveTo(0, 0)
          ..lineTo(w * 0.88, 0)
          ..cubicTo(w * 0.35, h * 0.28, w * 1.12, h * 0.62, w * 0.42, h)
          ..lineTo(0, h)
          ..close();
        return path;
      case StudioShapeKind.neumorphCard:
        path.addRRect(
          RRect.fromRectAndRadius(
            Offset.zero & size,
            Radius.circular(shape.cornerRadius.clamp(4.0, 48.0)),
          ),
        );
        return path;
      case StudioShapeKind.capsulePortal:
        path.addRRect(
          RRect.fromRectAndRadius(
            Offset.zero & size,
            Radius.circular(math.min(w, h) / 2),
          ),
        );
        return path;
      case StudioShapeKind.neonBacklitCard:
        path.addRRect(
          RRect.fromRectAndRadius(
            Offset.zero & size,
            Radius.circular(shape.cornerRadius.clamp(12.0, math.min(w, h) / 2)),
          ),
        );
        return path;
      case StudioShapeKind.goldRingBadge:
        path.addOval(Offset.zero & size);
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
      case StudioShapeKind.mosaicTile:
        path.addRRect(
          RRect.fromRectAndRadius(
            Offset.zero & size,
            Radius.circular(shape.cornerRadius.clamp(6.0, math.min(w, h) / 2)),
          ),
        );
        return path;
      default:
        path.addRect(Offset.zero & size);
        return path;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (shape.kind == StudioShapeKind.rayBurst) {
      final count = shape.pointsCount.clamp(4, 16);
      final half = count ~/ 2;
      final strokePaint = Paint()
        ..color = Color(shape.strokeValue)
        ..strokeWidth = shape.strokeWidth > 0 ? shape.strokeWidth : 3.2
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < half; i++) {
        final t = half == 1 ? 0.5 : i / (half - 1);
        final y = size.height * (0.2 + 0.6 * t);
        final tilt = (t - 0.5) * 14.0;
        canvas.drawLine(Offset(2, y + tilt), Offset(22, y), strokePaint);
        canvas.drawLine(
          Offset(size.width - 22, y),
          Offset(size.width - 2, y + tilt),
          strokePaint,
        );
      }
      return;
    }

    final path = _buildPath(size);
    if (shape.kind == StudioShapeKind.neumorphCard) {
      final blur = (shape.shadowBlur > 0 ? shape.shadowBlur : 10.0).clamp(
        2.0,
        24.0,
      );
      final d = (shape.shadowDx.abs() > 0 ? shape.shadowDx.abs() : 6.0).clamp(
        2.0,
        16.0,
      );
      // Soft-UI dual opposing highlight (top-left white) + cool shadow (bottom-right)
      canvas.drawPath(
        path.shift(Offset(-d * 0.7, -d * 0.7)),
        Paint()
          ..color = const Color(0xEAFFFFFF)
          ..style = PaintingStyle.fill
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
      );
      canvas.drawPath(
        path.shift(Offset(d, d)),
        Paint()
          ..color = const Color(0x6694A3B8)
          ..style = PaintingStyle.fill
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
      );
    } else if (shape.kind == StudioShapeKind.neonBacklitCard) {
      final glowBlur = (shape.shadowBlur > 0 ? shape.shadowBlur : 20.0).clamp(
        6.0,
        36.0,
      );
      // Dual-tone top/bottom neon backlight behind matte slate stadium panel
      final topColor = Color(
        shape.strokeValue != 0 ? shape.strokeValue : 0xFFFF5A00,
      );
      final botColor = Color(
        shape.extrudeColorValue != 0 ? shape.extrudeColorValue : 0xFFA855F7,
      );
      canvas.drawPath(
        path.shift(const Offset(-4, -10)),
        Paint()
          ..color = topColor.withValues(alpha: 0.90)
          ..style = PaintingStyle.fill
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowBlur),
      );
      canvas.drawPath(
        path.shift(const Offset(4, 12)),
        Paint()
          ..color = botColor.withValues(alpha: 0.85)
          ..style = PaintingStyle.fill
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowBlur),
      );
    } else if (shape.kind == StudioShapeKind.capsulePortal) {
      final neon = Color(
        shape.strokeValue != 0 ? shape.strokeValue : 0xFF00A8FF,
      );
      final glowBlur = (shape.shadowBlur > 0 ? shape.shadowBlur : 16.0).clamp(
        4.0,
        30.0,
      );
      // Outer neon rim glow + subtle floor reflection beneath vertical capsule
      canvas.drawPath(
        path,
        Paint()
          ..color = neon.withValues(alpha: 0.78)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.0
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowBlur * 0.65),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width / 2, size.height + 10),
          width: size.width * 0.82,
          height: 16,
        ),
        Paint()
          ..color = neon.withValues(alpha: 0.65)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowBlur * 0.7),
      );
    } else if (shape.shadowBlur > 0.2) {
      canvas.drawPath(
        path.shift(Offset(shape.shadowDx, shape.shadowDy)),
        Paint()
          ..color = Color(shape.shadowColorValue)
          ..style = PaintingStyle.fill
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, shape.shadowBlur),
      );
    }
    final fillPaint = Paint()..style = PaintingStyle.fill;
    if (shaderSpec != null) {
      fillPaint.shader = shaderSpec!.createShader(Offset.zero & size);
    } else {
      fillPaint.color = Color(shape.fillValue);
    }
    canvas.drawPath(path, fillPaint);

    // Extra luminous specular neon edge for sCurveSplit (INSIDE reference aesthetic)
    if (shape.kind == StudioShapeKind.sCurveSplit) {
      final w = size.width;
      final h = size.height;
      final curve = Path()
        ..moveTo(w * 0.88, 0)
        ..cubicTo(w * 0.35, h * 0.28, w * 1.12, h * 0.62, w * 0.42, h);
      canvas.drawPath(
        curve,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFF00B4FF), Color(0xFF6D28D9), Color(0xFFEC4899)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(Offset.zero & size)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (shape.strokeWidth > 0 ? shape.strokeWidth : 3.5) + 4
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
      canvas.drawPath(
        curve,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.92)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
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
    if (shape.kind == StudioShapeKind.leafBanner) {
      final gloss = Path()
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, size.height * 0.48)
        ..quadraticBezierTo(
          size.width * 0.5,
          size.height * 0.38,
          0,
          size.height * 0.52,
        )
        ..close();
      canvas.save();
      canvas.clipPath(path);
      canvas.drawPath(
        gloss,
        Paint()..color = Colors.white.withValues(alpha: 0.22),
      );
      canvas.restore();
      _drawStarFlare(canvas, Offset(size.width * 0.18, 2));
      _drawStarFlare(canvas, Offset(2, size.height * 0.72));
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
      const cols = 5;
      const rows = 5;
      final cw = size.width / cols;
      final ch = size.height / rows;
      final gridPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8;
      for (var c = 0; c < cols; c++) {
        for (var r = 0; r < rows; r++) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(c * cw + 1, r * ch + 1, cw - 2, ch - 2),
              const Radius.circular(4),
            ),
            gridPaint,
          );
        }
      }
      canvas.restore();
    }
  }

  void _drawStarFlare(Canvas canvas, Offset center) {
    canvas.drawCircle(
      center,
      7.0,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.78)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    final p = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx - 7, center.dy),
      Offset(center.dx + 7, center.dy),
      p,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - 7),
      Offset(center.dx, center.dy + 7),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant _PosterVectorShapePainter old) =>
      old.shape != shape || old.shaderSpec != shaderSpec;
}

class _TriangleShapePainter extends CustomPainter {
  const _TriangleShapePainter({
    required this.fill,
    this.gradientTo,
    required this.stroke,
    required this.strokeWidth,
  });

  final Color fill;
  final Color? gradientTo;
  final Color stroke;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 2)
      ..lineTo(size.width - 2, size.height - 2)
      ..lineTo(2, size.height - 2)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = fill
        ..shader = gradientTo == null
            ? null
            : LinearGradient(
                colors: [fill, gradientTo!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ).createShader(Offset.zero & size),
    );
    if (strokeWidth > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TriangleShapePainter old) =>
      old.fill != fill ||
      old.gradientTo != gradientTo ||
      old.stroke != stroke ||
      old.strokeWidth != strokeWidth;
}

class _StarShapePainter extends CustomPainter {
  const _StarShapePainter({
    required this.fill,
    this.gradientTo,
    required this.stroke,
    required this.strokeWidth,
  });

  final Color fill;
  final Color? gradientTo;
  final Color stroke;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = math.min(size.width, size.height) / 2 - 2;
    final inner = outer * 0.45;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outer : inner;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final point = Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = fill
        ..shader = gradientTo == null
            ? null
            : LinearGradient(
                colors: [fill, gradientTo!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ).createShader(Offset.zero & size),
    );
    if (strokeWidth > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarShapePainter old) =>
      old.fill != fill ||
      old.gradientTo != gradientTo ||
      old.stroke != stroke ||
      old.strokeWidth != strokeWidth;
}

class _ArrowShapePainter extends CustomPainter {
  const _ArrowShapePainter({
    required this.fill,
    this.gradientTo,
    required this.stroke,
    required this.strokeWidth,
  });

  final Color fill;
  final Color? gradientTo;
  final Color stroke;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(2, h * 0.35)
      ..lineTo(w * 0.6, h * 0.35)
      ..lineTo(w * 0.6, h * 0.08)
      ..lineTo(w - 2, h * 0.5)
      ..lineTo(w * 0.6, h * 0.92)
      ..lineTo(w * 0.6, h * 0.65)
      ..lineTo(2, h * 0.65)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = fill
        ..shader = gradientTo == null
            ? null
            : LinearGradient(
                colors: [fill, gradientTo!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ).createShader(Offset.zero & size),
    );
    if (strokeWidth > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ArrowShapePainter old) =>
      old.fill != fill ||
      old.gradientTo != gradientTo ||
      old.stroke != stroke ||
      old.strokeWidth != strokeWidth;
}

class _PolygonShapePainter extends CustomPainter {
  const _PolygonShapePainter({
    required this.fill,
    this.gradientTo,
    required this.stroke,
    required this.strokeWidth,
    required this.sides,
  });

  final Color fill;
  final Color? gradientTo;
  final Color stroke;
  final double strokeWidth;
  final int sides;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 2;
    final n = sides.clamp(3, 12);
    final path = Path();
    for (var i = 0; i < n; i++) {
      final angle = -math.pi / 2 + i * 2 * math.pi / n;
      final point = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = fill
        ..shader = gradientTo == null
            ? null
            : LinearGradient(
                colors: [fill, gradientTo!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ).createShader(Offset.zero & size),
    );
    if (strokeWidth > 0) {
      canvas.drawPath(
        path,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PolygonShapePainter old) =>
      old.fill != fill ||
      old.gradientTo != gradientTo ||
      old.stroke != stroke ||
      old.strokeWidth != strokeWidth ||
      old.sides != sides;
}

class _LineShapePainter extends CustomPainter {
  const _LineShapePainter({required this.color, required this.strokeWidth});

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    canvas.drawLine(
      Offset(strokeWidth / 2, y),
      Offset(size.width - strokeWidth / 2, y),
      Paint()
        ..color = color
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _LineShapePainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}

/// Builds straight vector segments or smooth Catmull-Rom cubic Bezier curves
/// across normalized anchors for Figma-style Pen drawing & vector masking.
Path _buildPenVectorPath(
  List<Offset> points,
  Size size, {
  required bool closed,
  required bool smooth,
}) {
  final path = Path();
  if (points.length < 2) return path;
  final pts = [
    for (final p in points) Offset(p.dx * size.width, p.dy * size.height),
  ];
  if (!smooth || pts.length < 3) {
    path.moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    if (closed) path.close();
    return path;
  }

  path.moveTo(pts.first.dx, pts.first.dy);
  final segCount = closed ? pts.length : pts.length - 1;
  for (var i = 0; i < segCount; i++) {
    final p0 = pts[(i - 1 + pts.length) % pts.length];
    final p1 = pts[i];
    final p2 = pts[(i + 1) % pts.length];
    final p3 = pts[(i + 2) % pts.length];
    final prev = (!closed && i == 0) ? p1 : p0;
    final next = (!closed && i + 2 >= pts.length) ? p2 : p3;
    final c1 = Offset(
      p1.dx + (p2.dx - prev.dx) / 6.0,
      p1.dy + (p2.dy - prev.dy) / 6.0,
    );
    final c2 = Offset(
      p2.dx - (next.dx - p1.dx) / 6.0,
      p2.dy - (next.dy - p1.dy) / 6.0,
    );
    path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
  }
  if (closed) path.close();
  return path;
}

class _PenVectorClipper extends CustomClipper<Path> {
  const _PenVectorClipper({
    required this.points,
    required this.closed,
    required this.smooth,
  });

  final List<Offset> points;
  final bool closed;
  final bool smooth;

  @override
  Path getClip(Size size) =>
      _buildPenVectorPath(points, size, closed: closed, smooth: smooth);

  @override
  bool shouldReclip(_PenVectorClipper oldClipper) =>
      oldClipper.points != points ||
      oldClipper.closed != closed ||
      oldClipper.smooth != smooth;
}

/// Bottom drawer for creating and managing free-form shapes.
/// Free-form pen path: cubic Bezier curves when smooth, solid or linear
/// gradient fill when closed, drop shadow, rounded joins & anchor handles.
class _PenShapePainter extends CustomPainter {
  const _PenShapePainter({
    required this.points,
    required this.closed,
    this.smooth = true,
    required this.fill,
    this.gradientTo,
    required this.stroke,
    required this.strokeWidth,
    this.shadowBlur = 0.0,
    this.shadowColor = const Color(0x66000000),
    this.showHandles = false,
    this.activePointIndex = 0,
  });

  final List<Offset> points;
  final bool closed;
  final bool smooth;
  final Color fill;
  final Color? gradientTo;
  final Color stroke;
  final double strokeWidth;
  final double shadowBlur;
  final Color shadowColor;
  final bool showHandles;
  final int activePointIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    if (points.length >= 2) {
      final path = _buildPenVectorPath(
        points,
        size,
        closed: closed,
        smooth: smooth,
      );
      if (shadowBlur > 0.5) {
        canvas.drawPath(
          path.shift(const Offset(0, 3)),
          Paint()
            ..color = shadowColor
            ..style = closed ? PaintingStyle.fill : PaintingStyle.stroke
            ..strokeWidth = math.max(strokeWidth, 2.0)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, shadowBlur),
        );
      }
      if (closed) {
        final fillPaint = Paint()..style = PaintingStyle.fill;
        if (gradientTo != null) {
          fillPaint.shader = ui.Gradient.linear(
            Offset.zero,
            Offset(size.width, size.height),
            [fill, gradientTo!],
          );
        } else {
          fillPaint.color = fill;
        }
        canvas.drawPath(path, fillPaint);
      }
      final effectiveStroke = strokeWidth > 0
          ? strokeWidth
          : (closed ? 0.0 : 2.5);
      if (effectiveStroke > 0) {
        canvas.drawPath(
          path,
          Paint()
            ..color = stroke
            ..style = PaintingStyle.stroke
            ..strokeWidth = effectiveStroke
            ..strokeJoin = StrokeJoin.round
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    if (showHandles) {
      for (var i = 0; i < points.length; i++) {
        final pt = Offset(
          points[i].dx * size.width,
          points[i].dy * size.height,
        );
        final active = i == activePointIndex;
        canvas.drawCircle(
          pt,
          active ? 5.5 : 4.0,
          Paint()..color = active ? const Color(0xFF06B6D4) : Colors.white,
        );
        canvas.drawCircle(
          pt,
          active ? 5.5 : 4.0,
          Paint()
            ..color = const Color(0xFF0F172A)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PenShapePainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.closed != closed ||
      oldDelegate.smooth != smooth ||
      oldDelegate.fill != fill ||
      oldDelegate.gradientTo != gradientTo ||
      oldDelegate.stroke != stroke ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.shadowBlur != shadowBlur ||
      oldDelegate.showHandles != showHandles ||
      oldDelegate.activePointIndex != activePointIndex;
}

class _ShapesDrawerPanel extends StatelessWidget {
  const _ShapesDrawerPanel({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          shadows: [
            Shadow(
              color: Color(0xE6000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Container(
          constraints: BoxConstraints(maxHeight: ctrl.panelSize?.height ?? 260),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF38BDF8).withValues(alpha: 0.65),
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PanelGripHandle(ctrl: ctrl),
                const Text(
                  'Vector & Poster Shapes (Tap to Add)',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    for (final entry in const [
                      (StudioShapeKind.rect, 'Rect', Icons.crop_square_rounded),
                      (
                        StudioShapeKind.pill,
                        'Pill',
                        Icons.smart_button_rounded,
                      ),
                      (
                        StudioShapeKind.ribbon,
                        'Ribbon',
                        Icons.view_carousel_rounded,
                      ),
                      (StudioShapeKind.wave, 'Wave', Icons.waves_rounded),
                      (
                        StudioShapeKind.flowerBlob,
                        'Scallop',
                        Icons.filter_vintage_rounded,
                      ),
                      (
                        StudioShapeKind.starburst,
                        'Burst',
                        Icons.brightness_high_rounded,
                      ),
                      (StudioShapeKind.rayBurst, 'Rays', Icons.flare_rounded),
                      (StudioShapeKind.glowOrb, 'Glow', Icons.blur_on_rounded),
                      (
                        StudioShapeKind.archWindow,
                        'Arch',
                        Icons.door_front_door_outlined,
                      ),
                      (
                        StudioShapeKind.sCurveSplit,
                        'S-Curve',
                        Icons.timeline_rounded,
                      ),
                      (
                        StudioShapeKind.neumorphCard,
                        'Soft3D',
                        Icons.layers_rounded,
                      ),
                      (
                        StudioShapeKind.capsulePortal,
                        'Portal',
                        Icons.view_column_rounded,
                      ),
                      (
                        StudioShapeKind.neonBacklitCard,
                        'Backlit',
                        Icons.light_mode_rounded,
                      ),
                      (
                        StudioShapeKind.goldRingBadge,
                        'Ring',
                        Icons.radio_button_unchecked_rounded,
                      ),
                      (StudioShapeKind.leafBanner, 'Leaf', Icons.eco_rounded),
                      (
                        StudioShapeKind.waterSplash,
                        'Splash',
                        Icons.water_drop_rounded,
                      ),
                      (
                        StudioShapeKind.mosaicTile,
                        'Mosaic',
                        Icons.grid_view_rounded,
                      ),
                      (
                        StudioShapeKind.ellipse,
                        'Circle',
                        Icons.circle_outlined,
                      ),
                      (StudioShapeKind.star, 'Star', Icons.star_border_rounded),
                      (StudioShapeKind.polygon, 'Poly', Icons.hexagon_outlined),
                      (
                        StudioShapeKind.triangle,
                        'Tri',
                        Icons.change_history_rounded,
                      ),
                      (
                        StudioShapeKind.arrow,
                        'Arrow',
                        Icons.arrow_forward_rounded,
                      ),
                      (
                        StudioShapeKind.line,
                        'Line',
                        Icons.horizontal_rule_rounded,
                      ),
                      (
                        StudioShapeKind.text,
                        '3D Text',
                        Icons.text_fields_rounded,
                      ),
                      (StudioShapeKind.pen, 'Pen', Icons.edit_rounded),
                    ])
                      InkWell(
                        key: ValueKey('add-shape-${entry.$1.name}'),
                        onTap: () {
                          final shape = ctrl.addShape(entry.$1);
                          ctrl.selectElement(shape.id);
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 50,
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(entry.$3, color: Colors.white, size: 17),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  entry.$2,
                                  maxLines: 1,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  '1-Tap Multi-Layer Poster Kits',
                  style: TextStyle(
                    color: Color(0xFF93C5FD),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final kit in const [
                        (
                          'revital_ribbons',
                          'Diagonal Ribbons',
                          Color(0xFFE11D48),
                        ),
                        (
                          'nivea_split',
                          'Pastel Split + Pill',
                          Color(0xFFEC4899),
                        ),
                        ('poppi_scallop', 'Scallop + Burst', Color(0xFFF59E0B)),
                        (
                          'lightfit_horizon',
                          '2-Zone + Rays',
                          Color(0xFF6366F1),
                        ),
                        ('amx_panels', 'AMX 3D Panels', Color(0xFF0EA5E9)),
                        ('shaammeel_wave', 'SHAAMMEEL Wave', Color(0xFFFACC15)),
                        (
                          'inside_neon_curve',
                          'INSIDE Neon S',
                          Color(0xFFEC4899),
                        ),
                        ('neumorph_login', 'Neumorph Login', Color(0xFF2563EB)),
                        (
                          'smoothie_arch_trio',
                          'Smoothie Arch',
                          Color(0xFFF59E0B),
                        ),
                        ('icepop_stripes', 'ICE POP 3D', Color(0xFF07A6AF)),
                        ('volt_sphere_270', 'Volt 270°', Color(0xFF18C729)),
                        (
                          'neon_backlit_slate',
                          'Neon Backlit',
                          Color(0xFFFF5A00),
                        ),
                        ('tri_portal_neon', 'Tri-Portal', Color(0xFFA855F7)),
                        (
                          'sparcli_emerald_glass',
                          'Sparcli Green',
                          Color(0xFF76C718),
                        ),
                        (
                          'velvet_burgundy_gold',
                          'Velvet Gold',
                          Color(0xFFC89B5B),
                        ),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 5),
                          child: _ActionChip(
                            key: ValueKey('poster-kit-${kit.$1}'),
                            label: '+ ${kit.$2}',
                            color: kit.$3,
                            onTap: () => ctrl.applyPosterKit(kit.$1),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFFE8C688).withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Canvas Stage Spotlight',
                              style: TextStyle(
                                color: Color(0xFFF6D99F),
                                fontSize: 9.8,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          _TabChip(
                            key: const ValueKey('canvas-spotlight-toggle'),
                            label: ctrl.spotlightEnabled ? 'ON' : 'OFF',
                            active: ctrl.spotlightEnabled,
                            onTap: () => ctrl.setSpotlight(
                              enabled: !ctrl.spotlightEnabled,
                            ),
                          ),
                        ],
                      ),
                      if (ctrl.spotlightEnabled) ...[
                        _SliderRow(
                          label: 'Spot X',
                          valueText: '${(ctrl.spotlightX * 100).round()}%',
                          value: ctrl.spotlightX,
                          min: 0.0,
                          max: 1.0,
                          onChanged: (v) => ctrl.setSpotlight(x: v),
                        ),
                        _SliderRow(
                          label: 'Spot Y',
                          valueText: '${(ctrl.spotlightY * 100).round()}%',
                          value: ctrl.spotlightY,
                          min: 0.0,
                          max: 1.0,
                          onChanged: (v) => ctrl.setSpotlight(y: v),
                        ),
                        _SliderRow(
                          label: 'Radius',
                          valueText: ctrl.spotlightRadius.toStringAsFixed(2),
                          value: ctrl.spotlightRadius,
                          min: 0.2,
                          max: 1.4,
                          onChanged: (v) => ctrl.setSpotlight(radius: v),
                        ),
                        _SliderRow(
                          label: 'Strength',
                          valueText:
                              '${(ctrl.spotlightOpacity * 100).round()}%',
                          value: ctrl.spotlightOpacity,
                          min: 0.05,
                          max: 0.95,
                          onChanged: (v) => ctrl.setSpotlight(opacity: v),
                        ),
                        Wrap(
                          spacing: 4,
                          children: [
                            for (final c in const [
                              0xFFB8382A,
                              0xFFE8C688,
                              0xFF00B4FF,
                              0xFFEC4899,
                              0xFF76C718,
                              0xFFFEF500,
                            ])
                              InkWell(
                                onTap: () => ctrl.setSpotlight(color: c),
                                child: Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: Color(c),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: ctrl.spotlightColor == c
                                          ? Colors.white
                                          : Colors.white30,
                                      width: ctrl.spotlightColor == c ? 2 : 1,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    _TabChip(
                      key: const ValueKey('shapes-pen-draw-btn'),
                      label: ctrl.penDrawMode
                          ? '✏️ Pen Draw ON (Canvas टैप करें)'
                          : '✏️ Pen Draw on Canvas',
                      active: ctrl.penDrawMode,
                      onTap: ctrl.togglePenDrawMode,
                    ),
                    _TabChip(
                      key: const ValueKey('shapes-freehand-trace-btn'),
                      label: ctrl.traceDrawMode
                          ? '〰️ Trace Draw ON'
                          : '〰️ Freehand Trace',
                      active: ctrl.traceDrawMode,
                      onTap: ctrl.toggleTraceDrawMode,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFF14B8A6).withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Onion-Skin Trace · Eyedropper · Smart BG Gradient',
                        style: TextStyle(
                          color: Color(0xFF5EEAD4),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          _ActionChip(
                            key: const ValueKey('shapes-load-trace-ref-btn'),
                            label: ctrl.traceRefImage == null
                                ? 'Load Ref UI'
                                : 'Swap Ref',
                            color: const Color(0xFF14B8A6),
                            onTap: () {
                              final pool = <String>[
                                if (ctrl.dashboardBgImage != null &&
                                    ctrl.dashboardBgImage!.isNotEmpty)
                                  ctrl.dashboardBgImage!,
                                ...ctrl.uploadedImages,
                                ...kBundledStudioAssets.take(6),
                              ];
                              if (pool.isEmpty) return;
                              final curIdx = ctrl.traceRefImage == null
                                  ? -1
                                  : pool.indexOf(ctrl.traceRefImage!);
                              ctrl.setTraceRefImage(
                                pool[(curIdx + 1) % pool.length],
                              );
                            },
                          ),
                          if (ctrl.traceRefImage != null) ...[
                            _TabChip(
                              key: const ValueKey('trace-ref-toggle-btn'),
                              label: ctrl.traceRefVisible ? 'Hide Ref' : 'Show',
                              active: ctrl.traceRefVisible,
                              onTap: ctrl.toggleTraceRefVisible,
                            ),
                            _ActionChip(
                              key: const ValueKey('trace-ref-clear-btn'),
                              label: 'Remove Ref',
                              color: const Color(0xFFF43F5E),
                              onTap: ctrl.clearTraceRef,
                            ),
                          ],
                          _TabChip(
                            key: const ValueKey('shapes-eyedropper-btn'),
                            label: ctrl.eyedropperMode
                                ? '💧 Pick Tap ON'
                                : '💧 Eyedropper',
                            active: ctrl.eyedropperMode,
                            onTap: ctrl.toggleEyedropperMode,
                          ),
                          _ActionChip(
                            key: const ValueKey('shapes-extract-bg-btn'),
                            label: 'Extract BG Grad',
                            color: const Color(0xFFEC4899),
                            onTap: () async {
                              final src =
                                  ctrl.traceRefImage ??
                                  ctrl.dashboardBgImage ??
                                  (ctrl.uploadedImages.isNotEmpty
                                      ? ctrl.uploadedImages.first
                                      : null);
                              if (src == null) return;
                              await ctrl.extractPaletteFromSource(src);
                            },
                          ),
                        ],
                      ),
                      if (ctrl.traceRefImage != null)
                        Row(
                          children: [
                            const Text(
                              'Fade',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 9,
                              ),
                            ),
                            Expanded(
                              child: Slider(
                                value: ctrl.traceRefOpacity.clamp(0.05, 0.95),
                                min: 0.05,
                                max: 0.95,
                                onChanged: ctrl.setTraceRefOpacity,
                              ),
                            ),
                            Text(
                              '${(ctrl.traceRefOpacity * 100).round()}%',
                              style: const TextStyle(
                                color: Color(0xFF5EEAD4),
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      if (ctrl.lastPickedColor != null) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: Color(ctrl.lastPickedColor!),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              ExtractedGradientPalette.hexOf(
                                ctrl.lastPickedColor!,
                              ),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 6),
                            _ActionChip(
                              label: 'Apply Color',
                              color: const Color(0xFF0EA5E9),
                              onTap: () => ctrl.setLastPickedColor(
                                ctrl.lastPickedColor!,
                                applyToSelected: true,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (ctrl.extractedPalette != null) ...[
                        const SizedBox(height: 4),
                        Container(
                          height: 14,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(5),
                            gradient: LinearGradient(
                              colors: [
                                for (final c in ctrl.extractedPalette!.stops)
                                  Color(c),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            _ActionChip(
                              key: const ValueKey('shapes-apply-bg-btn'),
                              label: 'Apply Canvas BG',
                              color: const Color(0xFF22C55E),
                              onTap: () {
                                final p = ctrl.extractedPalette!;
                                ctrl.applyGradientToCanvas(
                                  p.topColor,
                                  p.bottomColor,
                                  p.stops,
                                );
                              },
                            ),
                            _ActionChip(
                              label: 'Apply Selected',
                              color: const Color(0xFFA855F7),
                              onTap: ctrl.applyExtractedGradientToSelected,
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Preset components — add your own after deleting',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final preset in const [
                      ('button', 'Button', Color(0xFF2563EB)),
                      ('badge', 'Badge', Color(0xFFF87171)),
                      ('card', 'Card', Color(0xFF94A3B8)),
                      ('image', 'Image', Color(0xFF334155)),
                      ('banner', 'Banner', Color(0xFF064E24)),
                      ('pricetag', 'Price', Color(0xFFFACC15)),
                      ('avatar', 'Avatar', Color(0xFF475569)),
                    ])
                      _ActionChip(
                        label: '+ ${preset.$2}',
                        color: preset.$3,
                        onTap: () => ctrl.addPresetComponent(preset.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (ctrl.shapes.isEmpty)
                  const Text(
                    'No shapes yet — tap one above, then drag it, resize from its corners, and edit fill/text in the inspector.',
                    style: TextStyle(color: Colors.white54, fontSize: 10),
                  )
                else
                  for (final shape in ctrl.shapes)
                    InkWell(
                      onTap: () => ctrl.selectElement(shape.id),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: ctrl.selectedId == shape.id
                              ? const Color(0xFF2563EB).withValues(alpha: 0.35)
                              : Colors.white.withValues(alpha: 0.04),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: Color(shape.fillValue),
                                shape: shape.kind == StudioShapeKind.triangle
                                    ? BoxShape.circle
                                    : BoxShape.rectangle,
                                borderRadius: shape.kind == StudioShapeKind.rect
                                    ? BorderRadius.circular(3)
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${shape.id} · ${shape.width.round()}×${shape.height.round()}dp · ${shape.rotationDeg.round()}° · ${shape.zLayer < 0 ? "Back" : (shape.zLayer > 0 ? "Front" : "Mid")}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                shape.hidden
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                                color: Colors.white70,
                                size: 15,
                              ),
                              onPressed: () => ctrl.toggleShapeHidden(shape.id),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                shape.locked
                                    ? Icons.lock_rounded
                                    : Icons.lock_open_rounded,
                                color: shape.locked
                                    ? const Color(0xFFFACC15)
                                    : Colors.white54,
                                size: 15,
                              ),
                              onPressed: () => ctrl.toggleShapeLocked(shape.id),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: Color(0xFFF87171),
                                size: 16,
                              ),
                              onPressed: () => ctrl.deleteShape(shape.id),
                            ),
                          ],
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

/// Align / distribute / space pills shared by the floating multi bar and
/// the inspector strip, so the grouping tools stay reachable whether the
/// panel is open or closed (the bar used to vanish while tuning).
List<Widget> _multiActionPills(LayoutDebugController ctrl) => [
  _MiniPill(
    label: 'Centre H',
    active: false,
    onTap: () => ctrl.alignMultiToCenter(horizontal: true),
  ),
  const SizedBox(width: 3),
  _MiniPill(
    label: 'Centre V',
    active: false,
    onTap: () => ctrl.alignMultiToCenter(horizontal: false),
  ),
  const SizedBox(width: 3),
  _MiniPill(
    label: 'Dist H',
    active: false,
    onTap: () => ctrl.distributeMulti(horizontal: true),
  ),
  const SizedBox(width: 3),
  _MiniPill(
    label: 'Dist V',
    active: false,
    onTap: () => ctrl.distributeMulti(horizontal: false),
  ),
  const SizedBox(width: 3),
  _MiniPill(
    label: 'Space H',
    active: false,
    onTap: () => ctrl.spaceMulti(horizontal: true),
  ),
  const SizedBox(width: 3),
  _MiniPill(
    label: 'Space V',
    active: false,
    onTap: () => ctrl.spaceMulti(horizontal: false),
  ),
  const SizedBox(width: 3),
  _MiniPill(
    label: 'Gap-',
    active: false,
    onTap: () => ctrl.applyLinearGapMulti(gapDelta: -4.0, horizontal: true),
  ),
  const SizedBox(width: 3),
  _MiniPill(
    label: 'Gap+',
    active: false,
    onTap: () => ctrl.applyLinearGapMulti(gapDelta: 4.0, horizontal: true),
  ),
  const SizedBox(width: 3),
  _MiniPill(
    label: 'VGap+',
    active: false,
    onTap: () => ctrl.applyLinearGapMulti(gapDelta: 4.0, horizontal: false),
  ),
  const SizedBox(width: 3),
  _MiniPill(
    key: const ValueKey('multi-parent-frame-btn'),
    label: '+ParentBox',
    active: false,
    onTap: ctrl.createParentFrameFromSelection,
  ),
  const SizedBox(width: 3),
  _MiniPill(
    label: 'Same A±',
    active: false,
    onTap: () => ctrl.syncTypographyAndStyleMulti(syncFontSize: true),
  ),
  const SizedBox(width: 3),
  _MiniPill(
    label: 'Same Clr',
    active: false,
    onTap: () => ctrl.syncTypographyAndStyleMulti(syncTextColor: true),
  ),
  const SizedBox(width: 3),
  _MiniPill(
    label: 'Same Box',
    active: false,
    onTap: () => ctrl.syncTypographyAndStyleMulti(syncBoxSize: true),
  ),
  const SizedBox(width: 3),
  _MiniPill(label: 'Delete', active: false, onTap: ctrl.deleteMultiSelection),
  const SizedBox(width: 3),
  _MiniPill(label: 'Done', active: true, onTap: () => ctrl.setMultiMode(false)),
];

class _MiniPill extends StatelessWidget {
  const _MiniPill({
    required this.label,
    required this.active,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: active ? 8 : 7,
            vertical: active ? 4.5 : 3.5,
          ),
          decoration: BoxDecoration(
            color: active
                ? const Color(0xFF0F172A).withValues(alpha: 0.92)
                : const Color(0xFF0F172A).withValues(alpha: 0.36),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active ? const Color(0xFF22C55E) : Colors.white54,
              width: 0.9,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: active ? 9.2 : 8.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

/// Owner b92: selected component ki hierarchy card — Parent tap karke
/// upar wale main component ko select karo (saare children saath move
/// honge), children tap karke individual edit karo, Unpack se alag karo.
class _ComponentHierarchyCard extends StatelessWidget {
  const _ComponentHierarchyCard({required this.ctrl, required this.id});

  final LayoutDebugController ctrl;
  final String id;

  @override
  Widget build(BuildContext context) {
    if (id == LayoutDebugController.canvasBgId) {
      return const SizedBox.shrink();
    }
    final parent = ctrl.componentParentOf(id);
    final children = ctrl.componentChildrenOf(id);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E3325).withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFF8FD400).withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            children: [
              Icon(
                Icons.account_tree_outlined,
                size: 14,
                color: Color(0xFFBFE33A),
              ),
              SizedBox(width: 6),
              Text(
                'Component Hierarchy',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (parent != null)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Parent: ',
                    style: TextStyle(color: Colors.white54, fontSize: 10),
                  ),
                  _TabChip(
                    label: parent,
                    active: true,
                    onTap: () => ctrl.selectElement(parent),
                  ),
                  const SizedBox(width: 6),
                  TextButton(
                    onPressed: () => ctrl.unpackFromParent(id),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Unpack',
                      style: TextStyle(color: Color(0xFFF87171), fontSize: 10),
                    ),
                  ),
                ],
              ),
            )
          else
            const Text(
              'Parent nahi hai — Layers mein is row ko kisi main component row par drag karke pack karo (child banegi).',
              style: TextStyle(color: Colors.white54, fontSize: 9.5),
            ),
          if (children.isNotEmpty) ...[
            const SizedBox(height: 6),
            const Text(
              'Iske children — select karke properties badlo; is main component ko drag karo to sab saath move honge:',
              style: TextStyle(color: Colors.white54, fontSize: 9.5),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final c in children)
                  _TabChip(
                    label: c,
                    active: false,
                    onTap: () => ctrl.selectElement(c),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _LayersDrawerPanel extends StatefulWidget {
  const _LayersDrawerPanel({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<_LayersDrawerPanel> createState() => _LayersDrawerPanelState();
}

class _LayersDrawerPanelState extends State<_LayersDrawerPanel> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  int _filterMode = 0; // 0=All, 1=Images, 2=Text, 3=Hidden, 4=Locked

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final allIds = ctrl.registeredIds;
    final ids = allIds.where((id) {
      if (_query.isNotEmpty && !id.toLowerCase().contains(_query)) {
        return false;
      }
      final ov = ctrl.overrideFor(id);
      return switch (_filterMode) {
        1 => ctrl.targetKindFor(id) == 'image',
        2 => ctrl.targetKindFor(id) == 'text',
        3 => ov.hidden,
        4 => ov.locked,
        5 => (() {
          final selId = ctrl.selectedId;
          final selRect = selId == null ? null : ctrl.rectFor(selId);
          if (selRect == null) return id == selId || ov.zLayer != 0;
          final r = ctrl.rectFor(id);
          if (r == null) return false;
          return id == selId || selRect.overlaps(r);
        })(),
        _ => true,
      };
    }).toList();
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          shadows: [
            Shadow(
              color: Color(0xE6000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Container(
          constraints: BoxConstraints(maxHeight: ctrl.panelSize?.height ?? 295),
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF38BDF8).withValues(alpha: 0.65),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PanelGripHandle(ctrl: ctrl),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      ids.length == allIds.length
                          ? 'All Layers (${allIds.length}) · Drag = Pack'
                          : 'All Layers (${ids.length}/${allIds.length}) · Drag = Pack',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 3,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _HeaderUndoRedo(ctrl: ctrl, scope: 'layers'),
                            _HeaderBtn(
                              key: const ValueKey('layers-show-all-btn'),
                              label: 'Show All',
                              color: const Color(0xFF34D399),
                              onTap: ctrl.showAllHiddenElements,
                            ),
                            _HeaderBtn(
                              key: const ValueKey('layers-unlock-all-btn'),
                              label: 'Unlock',
                              color: const Color(0xFFFACC15),
                              onTap: ctrl.unlockAllElements,
                            ),
                            TextButton(
                              onPressed: ctrl.resetAll,
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFFF87171),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                ),
                                minimumSize: const Size(0, 22),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                              ),
                              child: const Text(
                                'Reset',
                                style: TextStyle(fontSize: 10),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 26,
                      child: TextField(
                        key: const ValueKey('layers-search-input'),
                        controller: _searchCtrl,
                        onChanged: (v) =>
                            setState(() => _query = v.trim().toLowerCase()),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: 'Filter layers...',
                          hintStyle: const TextStyle(
                            color: Colors.white38,
                            fontSize: 10,
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 13,
                            color: Colors.white54,
                          ),
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 24,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          filled: true,
                          fillColor: Colors.white10,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(7),
                            borderSide: const BorderSide(color: Colors.white24),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              SingleChildScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final f in const [
                      (0, 'All'),
                      (1, 'Images'),
                      (2, 'Text'),
                      (3, 'Hidden'),
                      (4, 'Locked'),
                      (5, 'Overlapping'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: _TabChip(
                          key: ValueKey('layers-filter-${f.$1}'),
                          label: f.$2,
                          active: _filterMode == f.$1,
                          onTap: () => setState(() => _filterMode = f.$1),
                        ),
                      ),
                    _ActionChip(
                      key: const ValueKey('layers-toggle-waves-btn'),
                      label: ctrl.backdropWavesVisible
                          ? 'Curves:ON (Hide)'
                          : 'Curves:OFF',
                      color: ctrl.backdropWavesVisible
                          ? const Color(0xFF0EA5E9)
                          : const Color(0xFF64748B),
                      onTap: ctrl.toggleBackdropWavesVisible,
                    ),
                    const SizedBox(width: 4),
                    _ActionChip(
                      key: const ValueKey('layers-split-waves-btn'),
                      label: 'Split Curves',
                      color: const Color(0xFFA855F7),
                      onTap: ctrl.convertBackdropWavesToEditableLayers,
                    ),
                    const SizedBox(width: 4),
                    _ActionChip(
                      key: const ValueKey('layers-kpi-stage-bg-btn'),
                      label: ctrl.overrideFor('KPIStats:StageBg').hidden
                          ? 'KPI BG:Hidden'
                          : 'KPI Outer BG',
                      color: const Color(0xFF22C55E),
                      onTap: () => ctrl.selectElement('KPIStats:StageBg'),
                    ),
                    if (ctrl.selectedId != null) ...[
                      const SizedBox(width: 4),
                      _ActionChip(
                        key: const ValueKey('layers-quick-copy-style-btn'),
                        label: 'Copy Style',
                        color: const Color(0xFF38BDF8),
                        onTap: () => ctrl.copyStyle(ctrl.selectedId!),
                      ),
                      if (ctrl.canPasteStyle) ...[
                        const SizedBox(width: 4),
                        _ActionChip(
                          key: const ValueKey('layers-quick-paste-style-btn'),
                          label: 'Paste Style',
                          color: const Color(0xFFF59E0B),
                          onTap: () => ctrl.pasteStyle(ctrl.selectedId!),
                        ),
                      ],
                      const SizedBox(width: 4),
                      _ActionChip(
                        key: const ValueKey('layers-quick-front-btn'),
                        label: 'To Front',
                        color: const Color(0xFF34D399),
                        onTap: () => ctrl.bringToFront(ctrl.selectedId!),
                      ),
                      const SizedBox(width: 4),
                      _ActionChip(
                        key: const ValueKey('layers-quick-back-btn'),
                        label: 'To Back',
                        color: const Color(0xFF94A3B8),
                        onTap: () => ctrl.sendToBack(ctrl.selectedId!),
                      ),
                      if (ctrl.selectedId!.startsWith('Shape:')) ...[
                        const SizedBox(width: 4),
                        _ActionChip(
                          key: const ValueKey('layers-quick-dup-btn'),
                          label: 'Dup Shape',
                          color: const Color(0xFFEC4899),
                          onTap: () => ctrl.duplicateShape(ctrl.selectedId!),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Flexible(
                child: ListView.separated(
                  itemCount: ids.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 3),
                  itemBuilder: (context, idx) {
                    final id = ids[idx];
                    final ov = ctrl.overrideFor(id);
                    final sz = ctrl.sizeFor(id);
                    final selected = ctrl.selectedId == id;
                    final depth = ctrl.componentDepth(id);
                    final kids = ctrl.componentChildrenOf(id);
                    final row = InkWell(
                      onTap: () => ctrl.selectElement(id),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        // Owner b92: hierarchy indent — child rows
                        // parent ke andar dab kar dikhte hain.
                        padding: EdgeInsets.fromLTRB(
                          8.0 + depth * 14.0,
                          4,
                          8,
                          4,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? const Color(0xFF06B6D4).withValues(alpha: 0.22)
                              : Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: selected
                                ? const Color(0xFF06B6D4)
                                : Colors.white12,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.drag_indicator,
                              size: 14,
                              color: Colors.white38,
                            ),
                            const SizedBox(width: 2),
                            if (kids.isNotEmpty) ...[
                              const Icon(
                                Icons.account_tree_outlined,
                                size: 13,
                                color: Color(0xFFBFE33A),
                              ),
                              const SizedBox(width: 2),
                            ],
                            Expanded(
                              child: Text(
                                sz == null
                                    ? id
                                    : '$id · ${sz.width.toStringAsFixed(0)}×${sz.height.toStringAsFixed(0)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : Colors.white70,
                                  fontSize: 10.5,
                                  fontWeight: selected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => ctrl.updateElement(
                                id,
                                ov.copyWith(locked: !ov.locked),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: Icon(
                                  ov.locked ? Icons.lock : Icons.lock_open,
                                  size: 14,
                                  color: ov.locked
                                      ? const Color(0xFFF59E0B)
                                      : Colors.white38,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => ctrl.updateElement(
                                id,
                                ov.copyWith(hidden: !ov.hidden),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: Icon(
                                  ov.hidden
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  size: 14,
                                  color: ov.hidden
                                      ? const Color(0xFFF87171)
                                      : Colors.white70,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () =>
                                  ctrl.setZLayer(id, ov.zLayer == 1 ? 0 : 1),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                child: Icon(
                                  Icons.arrow_upward_rounded,
                                  size: 13,
                                  color: ov.zLayer == 1
                                      ? const Color(0xFF4ADE80)
                                      : Colors.white38,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () =>
                                  ctrl.setZLayer(id, ov.zLayer == -1 ? 0 : -1),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                child: Icon(
                                  Icons.arrow_downward_rounded,
                                  size: 13,
                                  color: ov.zLayer == -1
                                      ? const Color(0xFF38BDF8)
                                      : Colors.white38,
                                ),
                              ),
                            ),
                            if (id.startsWith('Shape:'))
                              InkWell(
                                key: ValueKey('layers-delete-$id'),
                                onTap: () => ctrl.deleteShape(id),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 4),
                                  child: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 14,
                                    color: Color(0xFFF87171),
                                  ),
                                ),
                              ),
                            if (!ov.isDefault)
                              InkWell(
                                onTap: () => ctrl.resetElement(id),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 4),
                                  child: Icon(
                                    Icons.refresh,
                                    size: 14,
                                    color: Color(0xFF38BDF8),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                    // Owner b92: row ko long-press drag karke dusri row
                    // par chhodo = uske andar pack (child banao). Pack
                    // ke baad component ek saath move/resize hota hai.
                    return LongPressDraggable<String>(
                      data: id,
                      feedback: Material(
                        color: Colors.transparent,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E3325),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF8FD400)),
                          ),
                          child: Text(
                            id,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      childWhenDragging: Opacity(opacity: 0.35, child: row),
                      child: DragTarget<String>(
                        onWillAcceptWithDetails: (d) => d.data != id,
                        onAcceptWithDetails: (d) {
                          ctrl.packInto(d.data, id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              behavior: SnackBarBehavior.floating,
                              content: Text(
                                '${d.data} → $id ke andar pack ho gaya (child ban gaya). Ab saath move hoga.',
                              ),
                              duration: const Duration(seconds: 3),
                            ),
                          );
                        },
                        builder: (context, candidates, _) => Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: candidates.isNotEmpty
                                  ? const Color(0xFFBFE33A)
                                  : Colors.transparent,
                              width: 1.6,
                            ),
                          ),
                          child: row,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Named spec pages (branches): save the current design under a name,
/// load it back, start blank, or delete a page. Pages persist inside
/// the studio spec JSON.
class _PagesDrawerPanel extends StatefulWidget {
  const _PagesDrawerPanel({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<_PagesDrawerPanel> createState() => _PagesDrawerPanelState();
}

class _PagesDrawerPanelState extends State<_PagesDrawerPanel> {
  final TextEditingController _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final names = ctrl.pageNames;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          shadows: [
            Shadow(
              color: Color(0xE6000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Container(
          constraints: BoxConstraints(
            maxHeight:
                ctrl.panelSize?.height ??
                (MediaQuery.sizeOf(context).height * 0.56).clamp(320.0, 420.0),
          ),
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF38BDF8).withValues(alpha: 0.65),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PanelGripHandle(ctrl: ctrl),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Pages & Workspace Checkpoints',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  _HeaderBtn(
                    key: const ValueKey('pages-backup-zip-btn'),
                    label: 'Backup ZIP',
                    color: const Color(0xFF10B981),
                    onTap: () async {
                      final path = await ctrl.exportAssetsBackup();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(
                              path == null
                                  ? 'Workspace ZIP backup failed'
                                  : 'Workspace ZIP: $path',
                            ),
                            duration: const Duration(milliseconds: 1600),
                          ),
                        );
                    },
                  ),
                  _HeaderBtn(
                    key: const ValueKey('pages-restore-zip-btn'),
                    label: 'Restore ZIP',
                    color: const Color(0xFF38BDF8),
                    onTap: () async {
                      final ok = await ctrl.importWorkspaceBackup();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'Workspace restored from ZIP'
                                  : 'Restore cancelled / no DESIGN_IR.json',
                            ),
                            duration: const Duration(milliseconds: 1600),
                          ),
                        );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nameController,
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Page name (e.g. Promo Layout)',
                        hintStyle: const TextStyle(
                          color: Colors.white38,
                          fontSize: 10.5,
                        ),
                        filled: true,
                        fillColor: Colors.white10,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Colors.white24),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _MiniPill(
                    label: 'Save page',
                    active: false,
                    onTap: () {
                      ctrl.savePage(_nameController.text);
                      _nameController.clear();
                    },
                  ),
                  const SizedBox(width: 4),
                  _MiniPill(
                    label: 'Blank',
                    active: false,
                    onTap: ctrl.newBlankPage,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (names.isEmpty)
                const Text(
                  'No saved pages yet — name the current design and tap Save page.',
                  style: TextStyle(color: Colors.white54, fontSize: 10),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: names.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 4),
                    itemBuilder: (context, index) {
                      final name = names[index];
                      final diff = ctrl.diffPageSummary(name);
                      return Row(
                        children: [
                          Expanded(
                            child: Text(
                              diff.isEmpty ? name : '$name · $diff',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          _MiniPill(
                            label: 'Load',
                            active: false,
                            onTap: () => ctrl.loadPage(name),
                          ),
                          const SizedBox(width: 4),
                          _MiniPill(
                            key: ValueKey('page-dup-$index'),
                            label: 'Dup',
                            active: false,
                            onTap: () => ctrl.duplicatePage(name),
                          ),
                          const SizedBox(width: 4),
                          _MiniPill(
                            label: 'Delete',
                            active: false,
                            onTap: () => ctrl.deletePage(name),
                          ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AssetDrawerPanel extends StatefulWidget {
  const _AssetDrawerPanel({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<_AssetDrawerPanel> createState() => _AssetDrawerPanelState();
}

class _AssetDrawerPanelState extends State<_AssetDrawerPanel> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _urlController = TextEditingController();
  String _query = '';
  // Owner b86: tapping an asset should land in the BACKGROUND by
  // default — that is what the owner kept asking for. Switch to
  // `As Img` for a foreground art layer.
  // Owner b92: default FRONT (replace). Pehle default As BG tha, isse
  // asset tap karne par purani art ke peeche nayi image lag jati thi
  // (camel + icecream double-layer bug).
  bool _applyAsBg = false;
  // Canvas is a first-class asset target. With no component selected, tapping
  // an asset used to create a floating placeholder and queue a later drop;
  // that was easy to mistake for a failed background selection.
  bool _applyToCanvas = false;
  bool _insertAsCanvasLayer = false;
  bool _urlBusy = false;
  bool _gridMode = true;
  bool _showUrlBar = false;
  String? _selectedAssetPath;

  @override
  void dispose() {
    _searchController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  String _assetName(String path) => path.split('/').last;

  Future<void> _importUrl(
    LayoutDebugController ctrl,
    BuildContext context,
  ) async {
    if (_urlBusy) return;
    final url = _urlController.text.trim();
    if (url.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _urlBusy = true);
    final path = await ctrl.importImageFromUrl(url);
    if (!mounted) return;
    setState(() => _urlBusy = false);
    if (path != null) _urlController.clear();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          path == null
              ? 'URL import failed — link check kijiye'
              : 'Imported: ${path.split('/').last}',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _folderChip(LayoutDebugController ctrl, String key, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: _TabChip(
        label: label,
        active: ctrl.selectedAssetFolder == key,
        onTap: () => ctrl.selectAssetFolder(key),
      ),
    );
  }

  /// Owner b74: insert an asset as a NEW layer shape at canvas centre
  /// (Canva-style: unlimited stacked graphics over any component,
  /// each independently draggable/animatable). Returns its id.
  String? _insertAsLayer(LayoutDebugController ctrl, String src) {
    final shape = ctrl.addPresetComponent('image');
    if (shape == null) return null;
    ctrl.applyBgImageToElement(shape.id, src);
    if (ctrl.assetsTrayOpen) ctrl.toggleAssetsTray();
    ctrl.selectElement(shape.id);
    return shape.id;
  }

  Future<void> _showNewFolderDialog(
    BuildContext context,
    LayoutDebugController ctrl,
  ) async {
    final nameCtrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        title: const Text(
          'New asset folder',
          style: TextStyle(color: Colors.white, fontSize: 14),
        ),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: const InputDecoration(
            hintText: 'e.g. Posters, Gym Art',
            hintStyle: TextStyle(color: Colors.white38, fontSize: 11),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(nameCtrl.text),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    if (name != null && context.mounted) {
      await ctrl.createAssetFolder(name);
    }
  }

  Future<void> _showMoveSheet(
    BuildContext context,
    LayoutDebugController ctrl,
    String path,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(14, 12, 14, 4),
              child: Text(
                'Move asset to folder',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(
                Icons.brightness_high_rounded,
                color: Color(0xFF22C55E),
                size: 18,
              ),
              title: const Text(
                'Enhance (contrast/saturation)',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
              onTap: () async {
                Navigator.of(sheetContext).pop();
                await ctrl.enhanceImageFromFile(path);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.content_cut_rounded,
                color: Color(0xFF38BDF8),
                size: 18,
              ),
              title: const Text(
                'Cutout / Crop / Edit Photo',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
              onTap: () async {
                Navigator.of(sheetContext).pop();
                await _openStudioImageEditor(
                  context,
                  ctrl,
                  source: path,
                  targetId: ctrl.selectedId,
                );
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.auto_fix_high_rounded,
                color: Color(0xFFA855F7),
                size: 18,
              ),
              title: const Text(
                'Remove background',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
              onTap: () async {
                Navigator.of(sheetContext).pop();
                await ctrl.removeBackgroundFromFile(path);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.folder_open_rounded,
                color: Colors.white70,
                size: 18,
              ),
              title: const Text(
                'Root',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
              onTap: () async {
                Navigator.of(sheetContext).pop();
                await ctrl.moveUploadedImageToFolder(path, '');
              },
            ),
            for (final folder in ctrl.assetFolders.where((f) => f.isNotEmpty))
              ListTile(
                leading: const Icon(
                  Icons.folder_rounded,
                  color: Color(0xFF38BDF8),
                  size: 18,
                ),
                title: Text(
                  folder,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  await ctrl.moveUploadedImageToFolder(path, folder);
                },
              ),
            ListTile(
              leading: const Icon(
                Icons.create_new_folder_rounded,
                color: Color(0xFF22C55E),
                size: 18,
              ),
              title: const Text(
                'New folder…',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
              onTap: () async {
                Navigator.of(sheetContext).pop();
                await _showNewFolderDialog(context, ctrl);
                await ctrl.moveUploadedImageToFolder(
                  path,
                  ctrl.selectedAssetFolder == '__all__'
                      ? ''
                      : ctrl.selectedAssetFolder,
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final selected = ctrl.selectedId;
    final bundled = ctrl.bundledAssets.isNotEmpty
        ? ctrl.bundledAssets
        : kBundledStudioAssets;
    final folders = ctrl.assetFolders;
    final visibleUploaded = ctrl.uploadedInFolder(ctrl.selectedAssetFolder);
    // Owner b101: selected component ke liye designed assets pehle —
    // "kaun sa image kis liye hai" ka jawab tray khud deta hai.
    final suggested = <String>{
      for (final spec in ownerAssetsForTarget(selected))
        if (bundled.contains(spec.asset)) spec.asset,
    };
    final sortedBundled = <String>[
      ...suggested,
      ...bundled.where((p) => !suggested.contains(p)),
    ];
    final allAssets =
        <String>[
              ...visibleUploaded,
              if (ctrl.showingAllAssetFolders) ...sortedBundled,
            ]
            .where(
              (p) =>
                  _query.isEmpty ||
                  p.toLowerCase().contains(_query) ||
                  (ownerAssetFor(p)?.matches(_query) ?? false),
            )
            .toList();

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          shadows: [
            Shadow(
              color: Color(0xE6000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Container(
          constraints: BoxConstraints(
            maxHeight:
                ctrl.panelSize?.height ??
                (MediaQuery.sizeOf(context).height * 0.56).clamp(320.0, 420.0),
          ),
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF38BDF8).withValues(alpha: 0.65),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PanelGripHandle(ctrl: ctrl),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Builder(
                      builder: (_) {
                        final sz = selected == null
                            ? null
                            : ctrl.sizeFor(selected);
                        final ratio = sz != null && sz.height > 0
                            ? (sz.width / sz.height).toStringAsFixed(2)
                            : null;
                        final mode = selected == null
                            ? ''
                            : ctrl.assetsAddAsLayer
                            ? ' · +Layer (${ctrl.assetsNewLayerAbove ? 'Above' : 'Behind'})'
                            : (ctrl.isContainerTarget(selected) ||
                                  (_applyAsBg && !selected.endsWith(':Art')))
                            ? ' · BG'
                            : ' · Img';
                        return Text(
                          selected == null
                              ? 'Assets (${allAssets.length}) · Pehle component tap karo, phir image'
                              : sz == null
                              ? 'Target: $selected$mode'
                              : '$selected ${sz.width.toStringAsFixed(0)}×${sz.height.toStringAsFixed(0)} ($ratio:1)$mode',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 3,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _HeaderUndoRedo(ctrl: ctrl, scope: 'assets'),
                            _TabChip(
                              key: const ValueKey('assets-grid-toggle'),
                              label: _gridMode ? '2-Row Grid' : '1-Row',
                              active: _gridMode,
                              onTap: () =>
                                  setState(() => _gridMode = !_gridMode),
                            ),
                            const SizedBox(width: 4),
                            TextButton.icon(
                              onPressed: () => ctrl.pickAndUploadImage(
                                asBackground: _applyAsBg,
                              ),
                              icon: const Icon(
                                Icons.upload_file_rounded,
                                size: 14,
                              ),
                              label: const Text(
                                'Upload PNG/ZIP',
                                style: TextStyle(fontSize: 10),
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFF22C55E),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                minimumSize: const Size(0, 24),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                            if (selected != null) ...[
                              _TabChip(
                                label: 'Pin Tray',
                                active: ctrl.keepAssetsDrawerOpen,
                                onTap: () => ctrl.setKeepAssetsDrawerOpen(
                                  !ctrl.keepAssetsDrawerOpen,
                                ),
                              ),
                              const SizedBox(width: 4),
                              _TabChip(
                                label: '+Layer',
                                active: ctrl.assetsAddAsLayer,
                                onTap: () => ctrl.setAssetAddLayerMode(
                                  !ctrl.assetsAddAsLayer,
                                ),
                              ),
                              if (ctrl.assetsAddAsLayer) ...[
                                const SizedBox(width: 4),
                                _TabChip(
                                  label: ctrl.assetsNewLayerAbove
                                      ? 'Above'
                                      : 'Behind',
                                  active: ctrl.assetsNewLayerAbove,
                                  onTap: () => ctrl.setAssetAddLayerMode(
                                    true,
                                    aboveContent: !ctrl.assetsNewLayerAbove,
                                  ),
                                ),
                              ] else ...[
                                const SizedBox(width: 4),
                                _TabChip(
                                  label: _applyAsBg ? 'As BG' : 'As Img',
                                  active: _applyAsBg,
                                  onTap: () =>
                                      setState(() => _applyAsBg = !_applyAsBg),
                                ),
                              ],
                              const SizedBox(width: 4),
                              TextButton(
                                // Owner b92: Remove ab dono slots saaf
                                // karta hai (front + background) — mode
                                // jo bhi ho, purani image wapas nahi aati.
                                onPressed: () {
                                  if (selected ==
                                      LayoutDebugController.canvasBgId) {
                                    ctrl.clearDashboardBgImage();
                                  } else {
                                    ctrl.removeImageFromElement(selected);
                                    ctrl.removeBgImageFromElement(selected);
                                  }
                                },
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFFF87171),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  minimumSize: const Size(0, 24),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: const Text(
                                  'Remove',
                                  style: TextStyle(fontSize: 10),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _TabChip(
                      key: const ValueKey('assets-target-canvas-bg'),
                      label: 'Canvas BG',
                      active: _applyToCanvas,
                      onTap: () => setState(() {
                        _applyToCanvas = !_applyToCanvas;
                        if (_applyToCanvas) {
                          _applyAsBg = false;
                          _insertAsCanvasLayer = false;
                        }
                      }),
                    ),
                    const SizedBox(width: 5),
                    _TabChip(
                      key: const ValueKey('assets-target-free-layer'),
                      label: 'Free Layer',
                      active: _insertAsCanvasLayer,
                      onTap: () => setState(() {
                        _insertAsCanvasLayer = !_insertAsCanvasLayer;
                        if (_insertAsCanvasLayer) _applyToCanvas = false;
                      }),
                    ),
                    const SizedBox(width: 5),
                    _TabChip(
                      key: const ValueKey('assets-tab-vault'),
                      label: 'Asset Pack (${allAssets.length})',
                      active: ctrl.assetsSourceTab == 0,
                      onTap: () => ctrl.setAssetsSourceTab(0),
                    ),
                    const SizedBox(width: 5),
                    _TabChip(
                      key: const ValueKey('assets-tab-gallery'),
                      label: ctrl.galleryImages.isNotEmpty
                          ? 'Phone Gallery (${ctrl.galleryImages.length})'
                          : 'Phone Gallery',
                      active: ctrl.assetsSourceTab == 1,
                      onTap: () => ctrl.setAssetsSourceTab(1),
                    ),
                    const SizedBox(width: 5),
                    _ActionChip(
                      key: const ValueKey('assets-open-photolab'),
                      label: '✂️ PhotoLab',
                      color: const Color(0xFFA855F7),
                      onTap: () => _openQuickPhotoLab(context, ctrl),
                    ),
                  ],
                ),
              ),
              if (ctrl.assetsSourceTab == 1) ...[
                const SizedBox(height: 5),
                Flexible(child: _PhoneGalleryVaultView(ctrl: ctrl)),
              ] else ...[
                const SizedBox(height: 5),
                SizedBox(
                  height: 28,
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: (v) =>
                              setState(() => _query = v.trim().toLowerCase()),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText:
                                'Search ${bundled.length} PulseVault + uploaded...',
                            hintStyle: const TextStyle(
                              color: Colors.white38,
                              fontSize: 10.5,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              size: 14,
                              color: Colors.white54,
                            ),
                            prefixIconConstraints: const BoxConstraints(
                              minWidth: 28,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            filled: true,
                            fillColor: Colors.white10,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(
                                color: Colors.white24,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      _TabChip(
                        key: const ValueKey('assets-url-toggle'),
                        label: '+URL',
                        active: _showUrlBar,
                        onTap: () => setState(() => _showUrlBar = !_showUrlBar),
                      ),
                      const SizedBox(width: 5),
                      _TabChip(
                        label: 'Backup ZIP',
                        active: false,
                        onTap: () async {
                          final path = await ctrl.exportAssetsBackup();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                margin: EdgeInsets.only(
                                  left: 16,
                                  right: 16,
                                  bottom:
                                      (MediaQuery.sizeOf(context).height - 150)
                                          .clamp(160.0, 520.0),
                                ),
                                content: Text(
                                  path == null
                                      ? 'Backup fail ho gaya'
                                      : 'Backup ready: $path',
                                ),
                                duration: const Duration(milliseconds: 1600),
                              ),
                            );
                        },
                      ),
                    ],
                  ),
                ),
                if (_showUrlBar) ...[
                  const SizedBox(height: 5),
                  // Owner b66: paste an internet image URL → it downloads
                  // into uploads and appears in the grid like a gallery pick.
                  SizedBox(
                    height: 28,
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _urlController,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              hintText: 'Paste image URL (https://…png)',
                              hintStyle: const TextStyle(
                                color: Colors.white38,
                                fontSize: 10.5,
                              ),
                              prefixIcon: const Icon(
                                Icons.link_rounded,
                                size: 14,
                                color: Colors.white54,
                              ),
                              prefixIconConstraints: const BoxConstraints(
                                minWidth: 28,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 5,
                              ),
                              filled: true,
                              fillColor: Colors.white10,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(
                                  color: Colors.white24,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        _TabChip(
                          label: _urlBusy ? '…' : 'Import',
                          active: false,
                          onTap: () => _importUrl(ctrl, context),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                SizedBox(
                  height: 26,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _folderChip(
                        ctrl,
                        LayoutDebugController.allAssetFoldersKey,
                        'All (${ctrl.uploadedImages.length})',
                      ),
                      _folderChip(
                        ctrl,
                        '',
                        'Root (${ctrl.uploadedInFolder('').length})',
                      ),
                      for (final folder in folders.where((f) => f.isNotEmpty))
                        _folderChip(
                          ctrl,
                          folder,
                          '$folder (${ctrl.uploadedInFolder(folder).length})',
                        ),
                      TextButton.icon(
                        onPressed: () => _showNewFolderDialog(context, ctrl),
                        icon: const Icon(
                          Icons.create_new_folder_rounded,
                          size: 13,
                        ),
                        label: const Text(
                          'New folder',
                          style: TextStyle(fontSize: 10),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF38BDF8),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: const Size(0, 24),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Flexible(
                  child: Builder(
                    builder: (context) {
                      Widget buildTile(BuildContext context, int idx) {
                        final src = allAssets[idx];
                        final isFile = src.startsWith('/');
                        final spec = ownerAssetFor(src);
                        final isChosen = _selectedAssetPath == src;
                        final isSuggested =
                            selected != null &&
                            (spec?.bestFor.contains(selected) ?? false);
                        final thumb = isFile
                            ? Image.file(File(src), fit: BoxFit.contain)
                            : Image.asset(src, fit: BoxFit.contain);
                        final tile = Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSuggested
                                  ? const Color(0xFFFFC93C)
                                  : isChosen
                                  ? const Color(0xFF38BDF8)
                                  : isFile
                                  ? const Color(0xFF22C55E)
                                  : Colors.white24,
                              width: isSuggested || isChosen ? 1.8 : 1.0,
                            ),
                          ),
                          child: Column(
                            children: [
                              Expanded(child: thumb),
                              const SizedBox(height: 2),
                              Text(
                                isFile &&
                                        LayoutDebugController.folderOfUploaded(
                                          src,
                                        ).isNotEmpty
                                    ? '${LayoutDebugController.folderOfUploaded(src)}/${_assetName(src)}'
                                    : ownerAssetLabel(src),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isSuggested
                                      ? const Color(0xFFFFC93C)
                                      : Colors.white70,
                                  fontSize: 7.5,
                                  fontWeight: isSuggested
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                ),
                              ),
                              if (spec != null)
                                Text(
                                  spec.category,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white38,
                                    fontSize: 6.4,
                                  ),
                                ),
                              if (spec == null && isOwnerReferenceAsset(src))
                                Text(
                                  isExperimentalOwnerCutout(src)
                                      ? 'Experimental cutout'
                                      : isVerifiedOwnerCutout(src)
                                      ? 'Verified cutout'
                                      : 'Reference texture',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isExperimentalOwnerCutout(src)
                                        ? const Color(0xFFF59E0B)
                                        : const Color(0xFF38BDF8),
                                    fontSize: 6.4,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                        );

                        return Stack(
                          children: [
                            LongPressDraggable<String>(
                              delay: const Duration(milliseconds: 140),
                              data: src,
                              feedback: Material(
                                color: Colors.transparent,
                                child: Container(
                                  width: 62,
                                  height: 62,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: const Color(0xFF22C55E),
                                      width: 2,
                                    ),
                                    color: const Color(0xCC0F172A),
                                  ),
                                  child: thumb,
                                ),
                              ),
                              child: InkWell(
                                key: ValueKey('asset-tile-$src'),
                                borderRadius: BorderRadius.circular(10),
                                onTap: () {
                                  setState(() => _selectedAssetPath = src);
                                  if (_applyToCanvas) {
                                    ctrl.setDashboardBgImagePath(src);
                                    ScaffoldMessenger.of(context)
                                      ..hideCurrentSnackBar()
                                      ..showSnackBar(
                                        SnackBar(
                                          behavior: SnackBarBehavior.floating,
                                          margin: EdgeInsets.only(
                                            left: 16,
                                            right: 16,
                                            bottom:
                                                (MediaQuery.sizeOf(
                                                          context,
                                                        ).height -
                                                        150)
                                                    .clamp(160.0, 520.0),
                                          ),
                                          content: const Text(
                                            'Canvas background set',
                                          ),
                                          duration: const Duration(
                                            milliseconds: 1400,
                                          ),
                                          action: SnackBarAction(
                                            label: 'Undo',
                                            onPressed: ctrl.undo,
                                          ),
                                        ),
                                      );
                                  } else if (_insertAsCanvasLayer) {
                                    _insertAsLayer(ctrl, src);
                                  } else if (selected != null) {
                                    if (selected ==
                                        LayoutDebugController.canvasBgId) {
                                      // Owner b73: background itself selected —
                                      // asset tap sets the dashboard bg image
                                      // (invisible override otherwise).
                                      ctrl.setDashboardBgImagePath(src);
                                    } else if (ctrl.assetsAddAsLayer) {
                                      ctrl.addImageLayer(
                                        selected,
                                        src,
                                        aboveContent: ctrl.assetsNewLayerAbove,
                                      );
                                    } else {
                                      // Owner b98: parent/container target par
                                      // image background ban kar integrate hota
                                      // hai (controller routing ke hisaab se).
                                      final asBgEff =
                                          ctrl.isContainerTarget(selected) ||
                                          (_applyAsBg &&
                                              !selected.endsWith(':Art'));
                                      if (asBgEff) {
                                        ctrl.applyBgImageToElement(
                                          selected,
                                          src,
                                        );
                                      } else {
                                        ctrl.applyImageToElement(selected, src);
                                      }
                                    }
                                    if (selected !=
                                            LayoutDebugController.canvasBgId &&
                                        !ctrl.keepAssetsDrawerOpen) {
                                      ctrl.requestInspectorTab(4);
                                    }
                                    final isLayerAdd =
                                        selected !=
                                            LayoutDebugController.canvasBgId &&
                                        ctrl.assetsAddAsLayer;
                                    final isBgApplied =
                                        !isLayerAdd &&
                                        (ctrl.isContainerTarget(selected) ||
                                            (_applyAsBg &&
                                                !selected.endsWith(':Art')));
                                    final msg = isLayerAdd
                                        ? 'Layer ${ctrl.overrideFor(selected).extraImages.length} $selected par add hui (${ctrl.assetsNewLayerAbove ? 'Above' : 'Behind'})'
                                        : 'Image $selected ke ${isBgApplied ? 'background' : 'front'} par lagi';
                                    ScaffoldMessenger.of(context)
                                      ..hideCurrentSnackBar()
                                      ..showSnackBar(
                                        SnackBar(
                                          behavior: SnackBarBehavior.floating,
                                          margin: EdgeInsets.only(
                                            left: 16,
                                            right: 16,
                                            bottom:
                                                (MediaQuery.sizeOf(
                                                          context,
                                                        ).height -
                                                        150)
                                                    .clamp(160.0, 520.0),
                                          ),
                                          content: Text(msg),
                                          duration: const Duration(
                                            milliseconds: 1400,
                                          ),
                                          action: SnackBarAction(
                                            label: isLayerAdd
                                                ? 'Edit FX'
                                                : 'Undo',
                                            onPressed: isLayerAdd
                                                ? () => ctrl
                                                      .requestInspectorTab(4)
                                                : ctrl.undo,
                                          ),
                                        ),
                                      );
                                  } else {
                                    // Owner b69 (+b61 contract): nothing
                                    // selected — insert the asset as a new
                                    // image shape at centre AND queue it so
                                    // the next component tap receives it and
                                    // removes the temporary placeholder.
                                    final shapeId = _insertAsLayer(ctrl, src);
                                    if (shapeId != null) {
                                      ctrl.queueAssetApply(
                                        src,
                                        _applyAsBg,
                                        placeholderId: shapeId,
                                      );
                                    }
                                  }
                                },
                                onLongPress: isFile
                                    ? () => _showMoveSheet(context, ctrl, src)
                                    : null,
                                child: tile,
                              ),
                            ),
                            Positioned(
                              top: 2,
                              left: 2,
                              child: InkWell(
                                onTap: () => _openStudioImageEditor(
                                  context,
                                  ctrl,
                                  source: src,
                                  targetId: selected,
                                  asBackground: _applyAsBg,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(2.5),
                                  decoration: const BoxDecoration(
                                    color: Color(0xCCA855F7),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.content_cut_rounded,
                                    size: 9,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              right: 2,
                              bottom: 2,
                              child: InkWell(
                                key: ValueKey('asset-layer-$src'),
                                onTap: () => _insertAsLayer(ctrl, src),
                                child: Tooltip(
                                  message: 'Add as movable canvas layer',
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: const BoxDecoration(
                                      color: Color(0xCC2563EB),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.add,
                                      size: 10,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (isFile)
                              Positioned(
                                top: 2,
                                right: 2,
                                child: InkWell(
                                  onTap: () => ctrl.deleteUploadedImage(src),
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: const BoxDecoration(
                                      color: Color(0xCCEF4444),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close,
                                      size: 9,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      }

                      if (!_gridMode) {
                        return SizedBox(
                          height: 84,
                          child: ListView.separated(
                            key: const PageStorageKey('asset-drawer-row'),
                            scrollDirection: Axis.horizontal,
                            itemCount: allAssets.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 6),
                            itemBuilder: (context, idx) => SizedBox(
                              width: 78,
                              child: buildTile(context, idx),
                            ),
                          ),
                        );
                      }
                      return GridView.builder(
                        key: const PageStorageKey('asset-drawer-grid'),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              mainAxisSpacing: 5,
                              crossAxisSpacing: 5,
                              childAspectRatio: 1.0,
                            ),
                        itemCount: allAssets.length,
                        itemBuilder: buildTile,
                      );
                    },
                  ),
                ),
                if (selected != null &&
                    selected != LayoutDebugController.canvasBgId) ...[
                  const SizedBox(height: 5),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _TabChip(
                          key: const ValueKey('assets-clip-inside-btn'),
                          label: 'Clip Inside',
                          active:
                              ctrl.overrideFor(selected).clipContent != false,
                          onTap: () =>
                              ctrl.setSyncedClipContent([selected], true),
                        ),
                        const SizedBox(width: 4),
                        _TabChip(
                          key: const ValueKey('assets-overflow-btn'),
                          label: 'Overflow',
                          active:
                              ctrl.overrideFor(selected).clipContent == false,
                          onTap: () =>
                              ctrl.setSyncedClipContent([selected], false),
                        ),
                        const SizedBox(width: 4),
                        for (final edge in const [
                          ('T', 'top'),
                          ('R', 'right'),
                          ('B', 'bottom'),
                          ('L', 'left'),
                        ]) ...[
                          _TabChip(
                            key: ValueKey('edge-clip-${edge.$2}'),
                            label:
                                '${edge.$1}${ctrl.overrideFor(selected).effectiveEdgeClip(true, edge.$2) ? "✓" : "↗"}',
                            active: !ctrl
                                .overrideFor(selected)
                                .effectiveEdgeClip(true, edge.$2),
                            onTap: () {
                              final ovCur = ctrl.overrideFor(selected);
                              final cur = ovCur.effectiveEdgeClip(
                                true,
                                edge.$2,
                              );
                              ctrl.setPerEdgeClip(
                                [selected],
                                top: edge.$2 == 'top' ? !cur : null,
                                right: edge.$2 == 'right' ? !cur : null,
                                bottom: edge.$2 == 'bottom' ? !cur : null,
                                left: edge.$2 == 'left' ? !cur : null,
                              );
                            },
                          ),
                          const SizedBox(width: 3),
                        ],
                        const SizedBox(width: 4),
                        _ActionChip(
                          key: const ValueKey('assets-trace-ref-btn'),
                          label: 'Trace Ref',
                          color: const Color(0xFF14B8A6),
                          onTap: () {
                            final ov = ctrl.overrideFor(selected);
                            final src =
                                ov.imageSource ??
                                ov.bgImageSource ??
                                (ctrl.uploadedImages.isNotEmpty
                                    ? ctrl.uploadedImages.first
                                    : null);
                            if (src != null) {
                              ctrl.setTraceRefImage(src);
                              ctrl.toggleShapesPanel();
                            }
                          },
                        ),
                        const SizedBox(width: 3),
                        _ActionChip(
                          label: 'W-',
                          color: const Color(0xFF38BDF8),
                          onTap: () {
                            final ov = ctrl.overrideFor(selected);
                            ctrl.updateElement(
                              selected,
                              ov.copyWith(
                                widthScale: (ov.widthScale - 0.1).clamp(
                                  0.05,
                                  100.0,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 3),
                        _ActionChip(
                          label: 'W+',
                          color: const Color(0xFF22C55E),
                          onTap: () {
                            final ov = ctrl.overrideFor(selected);
                            ctrl.updateElement(
                              selected,
                              ov.copyWith(
                                widthScale: (ov.widthScale + 0.1).clamp(
                                  0.05,
                                  100.0,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 3),
                        _ActionChip(
                          label: 'H-',
                          color: const Color(0xFF38BDF8),
                          onTap: () {
                            final ov = ctrl.overrideFor(selected);
                            ctrl.updateElement(
                              selected,
                              ov.copyWith(
                                heightScale: (ov.heightScale - 0.1).clamp(
                                  0.05,
                                  100.0,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 3),
                        _ActionChip(
                          label: 'H+',
                          color: const Color(0xFF22C55E),
                          onTap: () {
                            final ov = ctrl.overrideFor(selected);
                            ctrl.updateElement(
                              selected,
                              ov.copyWith(
                                heightScale: (ov.heightScale + 0.1).clamp(
                                  0.05,
                                  100.0,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 4),
                        _ActionChip(
                          label: 'Zoom -',
                          color: const Color(0xFF38BDF8),
                          onTap: () {
                            final ov = ctrl.overrideFor(selected);
                            ctrl.updateElement(
                              selected,
                              ov.copyWith(
                                imgScale:
                                    (ov.imgScale -
                                            (ov.imgScale > 10
                                                ? 1.0
                                                : ov.imgScale > 4
                                                ? 0.5
                                                : 0.15))
                                        .clamp(0.05, 100.0),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 4),
                        _ActionChip(
                          label: 'Zoom +',
                          color: const Color(0xFF22C55E),
                          onTap: () {
                            final ov = ctrl.overrideFor(selected);
                            ctrl.updateElement(
                              selected,
                              ov.copyWith(
                                imgScale:
                                    (ov.imgScale +
                                            (ov.imgScale >= 10
                                                ? 1.0
                                                : ov.imgScale >= 4
                                                ? 0.5
                                                : 0.15))
                                        .clamp(0.05, 100.0),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 4),
                        _TabChip(
                          label: '◀',
                          active: false,
                          onTap: () {
                            final ov = ctrl.overrideFor(selected);
                            ctrl.updateElement(
                              selected,
                              ov.copyWith(
                                imgDx: (ov.imgDx - 4.0).clamp(-240.0, 240.0),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 3),
                        _TabChip(
                          label: '▲',
                          active: false,
                          onTap: () {
                            final ov = ctrl.overrideFor(selected);
                            ctrl.updateElement(
                              selected,
                              ov.copyWith(
                                imgDy: (ov.imgDy - 4.0).clamp(-240.0, 240.0),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 3),
                        _TabChip(
                          label: '▼',
                          active: false,
                          onTap: () {
                            final ov = ctrl.overrideFor(selected);
                            ctrl.updateElement(
                              selected,
                              ov.copyWith(
                                imgDy: (ov.imgDy + 4.0).clamp(-240.0, 240.0),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 3),
                        _TabChip(
                          label: '▶',
                          active: false,
                          onTap: () {
                            final ov = ctrl.overrideFor(selected);
                            ctrl.updateElement(
                              selected,
                              ov.copyWith(
                                imgDx: (ov.imgDx + 4.0).clamp(-240.0, 240.0),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 4),
                        _ActionChip(
                          label: 'Edit FX',
                          color: const Color(0xFF0EA5E9),
                          onTap: () => ctrl.requestInspectorTab(4),
                        ),
                        const SizedBox(width: 4),
                        _ActionChip(
                          label: 'Front+Ovfl',
                          color: const Color(0xFFF59E0B),
                          onTap: () => ctrl.promoteFrontOverflow([selected]),
                        ),
                        const SizedBox(width: 4),
                        _ActionChip(
                          label: 'Behind+Clip',
                          color: const Color(0xFF94A3B8),
                          onTap: () => ctrl.demoteBehindClip([selected]),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PhoneGalleryVaultView extends StatelessWidget {
  const _PhoneGalleryVaultView({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  Widget build(BuildContext context) {
    final selIds = ctrl.gallerySelectedIds;
    if (!ctrl.galleryPermitted) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: const Color(0xFF38BDF8).withValues(alpha: 0.45),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Phone Gallery -> Protected Shared Vault',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Tap-tap karke photos select karo -> automatic /sdcard/Download/BADGYM_ASSETS_INBOX/shared_vault aur Pictures/BADGYM_Studio mein permanent save honge (app delete par bhi safe).',
                  style: TextStyle(color: Colors.white70, fontSize: 9.5),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _ActionChip(
                      key: const ValueKey('gallery-grant-access-btn'),
                      label: ctrl.galleryLoading
                          ? 'Opening...'
                          : 'Allow Gallery Access',
                      color: const Color(0xFF22C55E),
                      onTap: () =>
                          ctrl.checkAndLoadGallery(requestPermission: true),
                    ),
                    _ActionChip(
                      label: 'System Picker / ZIP',
                      color: const Color(0xFF38BDF8),
                      onTap: ctrl.pickAndUploadImage,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }

    final albums = ctrl.galleryAlbums;
    final images = ctrl.galleryImages;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Vault: /sdcard/Download/BADGYM_ASSETS_INBOX/shared_vault · Tap = Multi-select · ✂️ = Cutout PNG',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Color(0xFF7DD3FC), fontSize: 9),
        ),
        if (albums.isNotEmpty) ...[
          const SizedBox(height: 4),
          SizedBox(
            height: 24,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final a in albums)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _TabChip(
                      label: '${a['name']} (${a['count']})',
                      active: ctrl.selectedGalleryAlbum == a['id'],
                      onTap: () => ctrl.loadGalleryAlbum('${a['id']}'),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 5),
        Flexible(
          child: images.isEmpty
              ? Center(
                  child: ctrl.galleryLoading
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : const Text(
                          'Is album mein koi photo nahi mila.',
                          style: TextStyle(color: Colors.white60, fontSize: 10),
                        ),
                )
              : GridView.builder(
                  key: const ValueKey('gallery-vault-grid'),
                  shrinkWrap: true,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 5,
                    crossAxisSpacing: 5,
                    childAspectRatio: 0.95,
                  ),
                  itemCount: images.length,
                  itemBuilder: (context, idx) {
                    final item = images[idx];
                    final id = '${item['id']}';
                    final isSel = selIds.contains(id);
                    return Stack(
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(9),
                          onTap: () => ctrl.toggleGalleryImageSelection(id),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                color: isSel
                                    ? const Color(0xFF22C55E)
                                    : Colors.white24,
                                width: isSel ? 2.0 : 1.0,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(7),
                              child: FutureBuilder<Uint8List?>(
                                future: ctrl.fetchGalleryThumbnail(id),
                                builder: (_, snap) {
                                  final bytes = snap.data;
                                  if (bytes != null && bytes.isNotEmpty) {
                                    return Image.memory(
                                      bytes,
                                      fit: BoxFit.cover,
                                      width: double.infinity,
                                      height: double.infinity,
                                    );
                                  }
                                  return Container(
                                    color: Colors.white10,
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.photo_outlined,
                                      color: Colors.white38,
                                      size: 20,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        if (isSel)
                          const Positioned(
                            top: 3,
                            right: 3,
                            child: CircleAvatar(
                              radius: 8,
                              backgroundColor: Color(0xFF22C55E),
                              child: Icon(
                                Icons.check,
                                size: 11,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        Positioned(
                          bottom: 3,
                          right: 3,
                          child: InkWell(
                            onTap: () async {
                              final paths = await ctrl.importGalleryIdsToVault([
                                id,
                              ]);
                              if (paths.isNotEmpty && context.mounted) {
                                await _openStudioImageEditor(
                                  context,
                                  ctrl,
                                  source: paths.first,
                                  targetId: ctrl.selectedId,
                                );
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                color: Color(0xDDA855F7),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.content_cut_rounded,
                                size: 10,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
        ),
        const SizedBox(height: 5),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _ActionChip(
                key: const ValueKey('gallery-add-selected-btn'),
                label: selIds.isEmpty
                    ? 'Tap photos to select'
                    : 'Add ${selIds.length} to Vault + Assets',
                color: selIds.isEmpty
                    ? const Color(0xFF64748B)
                    : const Color(0xFF22C55E),
                onTap: () async {
                  if (selIds.isEmpty) return;
                  final added = await ctrl.importSelectedGalleryImages();
                  ctrl.setAssetsSourceTab(0);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(
                          '${added.length} photos Vault + Asset Pack mein add ho gayi!',
                        ),
                        duration: const Duration(milliseconds: 1600),
                      ),
                    );
                },
              ),
              if (selIds.isNotEmpty) ...[
                const SizedBox(width: 5),
                _TabChip(
                  label: 'Clear (${selIds.length})',
                  active: false,
                  onTap: ctrl.clearGallerySelection,
                ),
              ],
              const SizedBox(width: 5),
              _TabChip(
                label: 'Refresh',
                active: false,
                onTap: () => ctrl.checkAndLoadGallery(requestPermission: false),
              ),
              const SizedBox(width: 5),
              _TabChip(
                label: 'Picker/ZIP',
                active: false,
                onTap: ctrl.pickAndUploadImage,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StudioInspectorPanel extends StatefulWidget {
  const _StudioInspectorPanel({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<_StudioInspectorPanel> createState() => _StudioInspectorPanelState();
}

class _StudioInspectorPanelState extends State<_StudioInspectorPanel> {
  int _tabIndex = 0; // 0: Move, 1: Text, 2: Box/BG, 3: Icon, 4: Img/Anim
  final TextEditingController _textController = TextEditingController();
  final ScrollController _bodyScrollController = ScrollController();
  String? _syncedId;
  String? _autoRoutedId;
  bool _showLayerTree = false;
  bool _showQuickTransformStrip = false;
  String? _expandedLayerKey;
  String _iconFilterCategory = 'All';
  String _fontFilterCategory = 'All';
  String _animFilterCategory = 'All';

  static int _tabForKind(String kind) => switch (kind) {
    'text' => 1,
    'box' => 2,
    'icon' => 3,
    'image' => 4,
    _ => 0,
  };

  Widget _buildInlineAssetStrip(
    LayoutDebugController ctrl,
    String id,
    List<String> targets, {
    required bool asBackground,
    StudioImageLayer? activeLayer,
    bool compact = false,
  }) {
    final bundled = ctrl.bundledAssets.isNotEmpty
        ? ctrl.bundledAssets
        : kBundledStudioAssets;
    final suggested = <String>{
      for (final spec in ownerAssetsForTarget(id))
        if (bundled.contains(spec.asset)) spec.asset,
    };
    final quickAssets = <String>[
      ...ctrl.uploadedImages,
      ...suggested,
      ...bundled.where((p) => !suggested.contains(p)),
    ].take(24).toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                activeLayer != null
                    ? 'Swap Active Layer Graphic'
                    : asBackground
                    ? 'Quick BG Assets'
                    : 'Quick Asset Pack',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 4),
            _TabChip(
              label: '+ Add Layer',
              active: false,
              onTap: () => ctrl.openAssetsForNewLayer(aboveContent: true),
            ),
            const SizedBox(width: 4),
            _TabChip(
              label: 'Browse All',
              active: false,
              onTap: ctrl.toggleAssetsTray,
            ),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: compact ? 36 : 52,
          child: ListView.separated(
            key: PageStorageKey('inline-asset-strip-$asBackground-$id'),
            scrollDirection: Axis.horizontal,
            itemCount: quickAssets.length,
            separatorBuilder: (_, __) => const SizedBox(width: 5),
            itemBuilder: (_, idx) {
              final src = quickAssets[idx];
              final isFile = src.startsWith('/');
              return InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () {
                  if (id == LayoutDebugController.canvasBgId) {
                    ctrl.setDashboardBgImagePath(src);
                    return;
                  }
                  if (activeLayer != null) {
                    ctrl.updateImageLayer(
                      id,
                      activeLayer.id,
                      activeLayer.copyWith(source: src),
                    );
                    return;
                  }
                  for (final t in targets) {
                    if (asBackground && !t.endsWith(':Art')) {
                      ctrl.applyBgImageToElement(t, src);
                    } else {
                      ctrl.applyImageToElement(t, src);
                    }
                  }
                  if (_tabIndex != 4) {
                    setState(() => _tabIndex = 4);
                  }
                },
                child: Container(
                  width: compact ? 42 : 52,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: isFile
                      ? Image.file(
                          File(src),
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.broken_image, size: 16),
                        )
                      : Image.asset(
                          src,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.broken_image, size: 16),
                        ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildQuickZoomAndNudgeBar({
    required double scale,
    required double dx,
    required double dy,
    required ValueChanged<double> onScale,
    required ValueChanged<double> onDx,
    required ValueChanged<double> onDy,
    required VoidCallback onResetTransform,
  }) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _ActionChip(
          label: 'Zoom -',
          color: const Color(0xFF38BDF8),
          onTap: () => onScale(
            (scale -
                    (scale > 10
                        ? 1.0
                        : scale > 4
                        ? 0.5
                        : 0.15))
                .clamp(0.05, 100.0),
          ),
        ),
        _ActionChip(
          label: 'Zoom +',
          color: const Color(0xFF22C55E),
          onTap: () => onScale(
            (scale +
                    (scale >= 10
                        ? 1.0
                        : scale >= 4
                        ? 0.5
                        : 0.15))
                .clamp(0.05, 100.0),
          ),
        ),
        _TabChip(
          label: '◀',
          active: false,
          onTap: () => onDx((dx - 4.0).clamp(-240.0, 240.0)),
        ),
        _TabChip(
          label: '▲',
          active: false,
          onTap: () => onDy((dy - 4.0).clamp(-240.0, 240.0)),
        ),
        _TabChip(
          label: '▼',
          active: false,
          onTap: () => onDy((dy + 4.0).clamp(-240.0, 240.0)),
        ),
        _TabChip(
          label: '▶',
          active: false,
          onTap: () => onDx((dx + 4.0).clamp(-240.0, 240.0)),
        ),
        _ActionChip(
          label: 'Reset Img',
          color: const Color(0xFFF59E0B),
          onTap: onResetTransform,
        ),
      ],
    );
  }

  /// Sticky non-scrolling bar pinned at top of `Text` tab: lets the owner
  /// shift any selected text (`Freeze:Sub`, `Freeze:Date`, `Info:Name`, etc.)
  /// left/right/up/down, step font size `-`/`+`, toggle Bold, unlock, cycle
  /// text animation, and save immediately without scrolling.
  Widget _buildPinnedTextQuickDock(
    LayoutDebugController ctrl,
    String id,
    ElementOverride ov,
  ) {
    final targetId = ctrl.textTargetFor(id);
    final targets = ctrl.multiSelectedIds.contains(id)
        ? ctrl.multiSelectedIds.toList()
        : <String>[id];
    final textTargets = <String>{
      for (final t in targets) ctrl.textTargetFor(t),
    };
    final targetOv = ctrl.overrideFor(targetId);
    final anyLocked = ov.locked || targetOv.locked;
    final step = (ctrl.nudgeStep * 3).clamp(2.0, 24.0);
    const animCycle = <DebugAnimType>[
      DebugAnimType.none,
      DebugAnimType.pulse,
      DebugAnimType.floatY,
      DebugAnimType.shimmer,
      DebugAnimType.glow,
      DebugAnimType.popScale,
      DebugAnimType.swing,
    ];
    final nextAnim =
        animCycle[(animCycle.indexOf(targetOv.animType) + 1) %
            animCycle.length];

    void nudgeText(double ddx, double ddy) {
      for (final t in textTargets) {
        final cur = ctrl.overrideFor(t);
        ctrl.updateElement(
          t,
          cur.copyWith(
            locked: false,
            dx: (cur.dx + ddx).clamp(-600.0, 600.0),
            dy: (cur.dy + ddy).clamp(-900.0, 900.0),
          ),
        );
      }
    }

    return SizedBox(
      key: const ValueKey('studio-pinned-text-quick-dock'),
      height: 26,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            if (anyLocked) ...[
              _ActionChip(
                key: const ValueKey('text-quick-unlock'),
                label: 'Unlock',
                color: const Color(0xFFF59E0B),
                onTap: () {
                  ctrl.updateElement(id, ov.copyWith(locked: false));
                  for (final t in textTargets) {
                    ctrl.updateElement(
                      t,
                      ctrl.overrideFor(t).copyWith(locked: false),
                    );
                  }
                },
              ),
              const SizedBox(width: 4),
            ],
            _TabChip(
              key: const ValueKey('text-nudge-left'),
              label: '◀',
              active: false,
              onTap: () => nudgeText(-step, 0),
            ),
            const SizedBox(width: 3),
            _TabChip(
              key: const ValueKey('text-nudge-up'),
              label: '▲',
              active: false,
              onTap: () => nudgeText(0, -step),
            ),
            const SizedBox(width: 3),
            _TabChip(
              key: const ValueKey('text-nudge-down'),
              label: '▼',
              active: false,
              onTap: () => nudgeText(0, step),
            ),
            const SizedBox(width: 3),
            _TabChip(
              key: const ValueKey('text-nudge-right'),
              label: '▶',
              active: false,
              onTap: () => nudgeText(step, 0),
            ),
            const SizedBox(width: 4),
            _ActionChip(
              key: const ValueKey('text-size-minus'),
              label: 'A-',
              color: const Color(0xFF38BDF8),
              onTap: () {
                for (final t in textTargets) {
                  final cur = ctrl.overrideFor(t);
                  ctrl.updateElement(
                    t,
                    cur.copyWith(
                      fontSizeDelta: (cur.fontSizeDelta - 2.0).clamp(
                        -10.0,
                        48.0,
                      ),
                    ),
                  );
                }
              },
            ),
            const SizedBox(width: 3),
            _ActionChip(
              key: const ValueKey('text-size-plus'),
              label: 'A+',
              color: const Color(0xFF22C55E),
              onTap: () {
                for (final t in textTargets) {
                  final cur = ctrl.overrideFor(t);
                  ctrl.updateElement(
                    t,
                    cur.copyWith(
                      fontSizeDelta: (cur.fontSizeDelta + 2.0).clamp(
                        -10.0,
                        48.0,
                      ),
                    ),
                  );
                }
              },
            ),
            const SizedBox(width: 3),
            _TabChip(
              key: const ValueKey('text-bold-toggle'),
              label: 'Bold',
              active: targetOv.fontWeightLevel == 3,
              onTap: () {
                final nextLevel = targetOv.fontWeightLevel == 3 ? 0 : 3;
                for (final t in textTargets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(fontWeightLevel: nextLevel),
                  );
                }
              },
            ),
            const SizedBox(width: 3),
            _ActionChip(
              key: const ValueKey('text-anim-cycle'),
              label: targetOv.animType == DebugAnimType.none
                  ? 'Anim'
                  : 'Anim:${targetOv.animType.name}',
              color: const Color(0xFFA855F7),
              onTap: () {
                for (final t in textTargets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(animType: nextAnim),
                  );
                }
              },
            ),
            const SizedBox(width: 4),
            _ActionChip(
              label: ctrl.lastSavedLabel ?? 'Save ✓',
              color: const Color(0xFF16A34A),
              onTap: () async {
                final path = await ctrl.saveSpecToDownloads();
                if (!mounted) return;
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(
                        path == null ? 'Saved locally' : 'Saved ✓ $path',
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Sticky non-scrolling bar pinned at top of `Img/Anim`: keeps the asset pack
  /// thumbnails + quick Zoom/Shift/Save controls visible even while scrolling
  /// advanced FX sliders below.
  Widget _buildPinnedImageQuickDock(
    LayoutDebugController ctrl,
    String id,
    ElementOverride ov,
  ) {
    final targets = ctrl.multiSelectedIds.contains(id)
        ? ctrl.multiSelectedIds.toList()
        : <String>[id];
    final activeSlot = ctrl.resolveActiveImageSlot(id);
    StudioImageLayer? activeLayer;
    for (final l in ov.extraImages) {
      if (l.id == activeSlot) {
        activeLayer = l;
        break;
      }
    }
    final isBg = activeSlot == '__bg__';
    final double curScale = activeLayer != null
        ? activeLayer.scale
        : isBg
        ? ov.bgScale
        : ov.imgScale;
    final double curDx = activeLayer != null
        ? activeLayer.dx
        : isBg
        ? ov.bgDx
        : ov.imgDx;
    final double curDy = activeLayer != null
        ? activeLayer.dy
        : isBg
        ? ov.bgDy
        : ov.imgDy;

    void patchScale(double next) {
      if (activeLayer != null) {
        ctrl.updateImageLayer(
          id,
          activeLayer.id,
          activeLayer.copyWith(scale: next),
        );
        return;
      }
      for (final t in targets) {
        final tov = ctrl.overrideFor(t);
        ctrl.updateElement(
          t,
          isBg ? tov.copyWith(bgScale: next) : tov.copyWith(imgScale: next),
        );
      }
    }

    void patchDx(double next) {
      if (activeLayer != null) {
        ctrl.updateImageLayer(
          id,
          activeLayer.id,
          activeLayer.copyWith(dx: next),
        );
        return;
      }
      for (final t in targets) {
        final tov = ctrl.overrideFor(t);
        ctrl.updateElement(
          t,
          isBg ? tov.copyWith(bgDx: next) : tov.copyWith(imgDx: next),
        );
      }
    }

    void patchDy(double next) {
      if (activeLayer != null) {
        ctrl.updateImageLayer(
          id,
          activeLayer.id,
          activeLayer.copyWith(dy: next),
        );
        return;
      }
      for (final t in targets) {
        final tov = ctrl.overrideFor(t);
        ctrl.updateElement(
          t,
          isBg ? tov.copyWith(bgDy: next) : tov.copyWith(imgDy: next),
        );
      }
    }

    return Column(
      key: const ValueKey('studio-pinned-image-quick-dock'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInlineAssetStrip(
          ctrl,
          id,
          targets,
          asBackground: isBg,
          activeLayer: activeLayer,
          compact: true,
        ),
        const SizedBox(height: 4),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _ActionChip(
                label: 'W-',
                color: const Color(0xFF38BDF8),
                onTap: () {
                  for (final t in targets) {
                    final tov = ctrl.overrideFor(t);
                    ctrl.updateElement(
                      t,
                      tov.copyWith(
                        widthScale:
                            (tov.widthScale -
                                    (tov.widthScale > 10
                                        ? 1.0
                                        : tov.widthScale > 4
                                        ? 0.5
                                        : 0.1))
                                .clamp(0.05, 100.0),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(width: 3),
              _ActionChip(
                label: 'W+',
                color: const Color(0xFF22C55E),
                onTap: () {
                  for (final t in targets) {
                    final tov = ctrl.overrideFor(t);
                    ctrl.updateElement(
                      t,
                      tov.copyWith(
                        widthScale:
                            (tov.widthScale +
                                    (tov.widthScale >= 10
                                        ? 1.0
                                        : tov.widthScale >= 4
                                        ? 0.5
                                        : 0.1))
                                .clamp(0.05, 100.0),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(width: 3),
              _ActionChip(
                label: 'H-',
                color: const Color(0xFF38BDF8),
                onTap: () {
                  for (final t in targets) {
                    final tov = ctrl.overrideFor(t);
                    ctrl.updateElement(
                      t,
                      tov.copyWith(
                        heightScale:
                            (tov.heightScale -
                                    (tov.heightScale > 10
                                        ? 1.0
                                        : tov.heightScale > 4
                                        ? 0.5
                                        : 0.1))
                                .clamp(0.05, 100.0),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(width: 3),
              _ActionChip(
                label: 'H+',
                color: const Color(0xFF22C55E),
                onTap: () {
                  for (final t in targets) {
                    final tov = ctrl.overrideFor(t);
                    ctrl.updateElement(
                      t,
                      tov.copyWith(
                        heightScale:
                            (tov.heightScale +
                                    (tov.heightScale >= 10
                                        ? 1.0
                                        : tov.heightScale >= 4
                                        ? 0.5
                                        : 0.1))
                                .clamp(0.05, 100.0),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(width: 4),
              _ActionChip(
                label: 'Q-Zoom-',
                color: const Color(0xFF38BDF8),
                onTap: () => patchScale(
                  (curScale -
                          (curScale > 10
                              ? 1.0
                              : curScale > 4
                              ? 0.5
                              : 0.15))
                      .clamp(0.05, 100.0),
                ),
              ),
              const SizedBox(width: 4),
              _ActionChip(
                label: 'Q-Zoom+',
                color: const Color(0xFF22C55E),
                onTap: () => patchScale(
                  (curScale +
                          (curScale >= 10
                              ? 1.0
                              : curScale >= 4
                              ? 0.5
                              : 0.15))
                      .clamp(0.05, 100.0),
                ),
              ),
              const SizedBox(width: 4),
              _TabChip(
                label: '◀',
                active: false,
                onTap: () => patchDx((curDx - 4.0).clamp(-240.0, 240.0)),
              ),
              const SizedBox(width: 3),
              _TabChip(
                label: '▲',
                active: false,
                onTap: () => patchDy((curDy - 4.0).clamp(-240.0, 240.0)),
              ),
              const SizedBox(width: 3),
              _TabChip(
                label: '▼',
                active: false,
                onTap: () => patchDy((curDy + 4.0).clamp(-240.0, 240.0)),
              ),
              const SizedBox(width: 3),
              _TabChip(
                label: '▶',
                active: false,
                onTap: () => patchDx((curDx + 4.0).clamp(-240.0, 240.0)),
              ),
              const SizedBox(width: 4),
              _TabChip(
                key: const ValueKey('img-quick-clip-inside'),
                label: 'Clip Inside',
                active: ctrl.overrideFor(id).clipContent == true,
                onTap: () => ctrl.setSyncedClipContent(targets, true),
              ),
              const SizedBox(width: 3),
              _TabChip(
                key: const ValueKey('img-quick-overflow'),
                label: 'Overflow',
                active: ctrl.overrideFor(id).clipContent == false,
                onTap: () => ctrl.setSyncedClipContent(targets, false),
              ),
              const SizedBox(width: 3),
              _TabChip(
                label: 'Behind',
                active: ctrl.overrideFor(id).zLayer < 0,
                onTap: () {
                  for (final t in targets) {
                    ctrl.setZLayer(t, -1);
                  }
                },
              ),
              const SizedBox(width: 3),
              _TabChip(
                label: 'Front',
                active: ctrl.overrideFor(id).zLayer > 0,
                onTap: () {
                  for (final t in targets) {
                    ctrl.setZLayer(t, 1);
                  }
                },
              ),
              const SizedBox(width: 3),
              _ActionChip(
                label: 'Front+Ovfl',
                color: const Color(0xFFF59E0B),
                onTap: () => ctrl.promoteFrontOverflow(targets),
              ),
              const SizedBox(width: 3),
              _ActionChip(
                label: 'Behind+Clip',
                color: const Color(0xFF94A3B8),
                onTap: () => ctrl.demoteBehindClip(targets),
              ),
              const SizedBox(width: 4),
              _ActionChip(
                label: 'Upload',
                color: const Color(0xFFA855F7),
                onTap: () => ctrl.pickAndUploadImage(asBackground: isBg),
              ),
              const SizedBox(width: 4),
              _ActionChip(
                label: 'Cutout',
                color: const Color(0xFF0EA5E9),
                onTap: () async {
                  final src = isBg
                      ? ctrl.effectiveBgImage(id)
                      : ctrl.effectiveImage(id, null);
                  if (src == null || src.isEmpty) return;
                  await _openStudioImageEditor(
                    context,
                    ctrl,
                    source: src,
                    targetId: id,
                    asBackground: isBg,
                  );
                },
              ),
              const SizedBox(width: 4),
              _ActionChip(
                key: const ValueKey('trim-visible-frame-btn'),
                label: 'Trim Visible ✂',
                color: const Color(0xFF14B8A6),
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final src = isBg
                      ? ctrl.effectiveBgImage(id)
                      : ctrl.effectiveImage(id, null);
                  if (src == null || src.isEmpty) return;
                  final ov = ctrl.overrideFor(id);
                  final scale = (isBg ? ov.bgScale : ov.imgScale).clamp(
                    0.2,
                    100.0,
                  );
                  final dx = isBg ? ov.bgDx : ov.imgDx;
                  final dy = isBg ? ov.bgDy : ov.imgDy;
                  final box = ctrl.sizeFor(id) ?? const Size(180, 90);
                  final fracW = (1.0 / scale).clamp(0.05, 1.0);
                  final fracH = (1.0 / scale).clamp(0.05, 1.0);
                  final shiftX =
                      (0.5 - fracW * 0.5 - (dx / (box.width * scale))).clamp(
                        0.0,
                        1.0 - fracW,
                      );
                  final shiftY =
                      (0.5 - fracH * 0.5 - (dy / (box.height * scale))).clamp(
                        0.0,
                        1.0 - fracH,
                      );
                  Uint8List? rawBytes;
                  String? filePath;
                  if (src.startsWith('/')) {
                    filePath = src;
                  } else if (src.startsWith('assets/')) {
                    try {
                      final bd = await rootBundle.load(src);
                      rawBytes = bd.buffer.asUint8List();
                    } catch (_) {}
                  }
                  final trimmed = await StudioFormatExporter.trimVisibleRegion(
                    filePath: filePath,
                    bytes: rawBytes,
                    cropLeft: shiftX,
                    cropTop: shiftY,
                    cropWidth: fracW,
                    cropHeight: fracH,
                    maxDim: (box.longestSide * 3.0).round().clamp(240, 960),
                  );
                  if (!mounted) return;
                  if (trimmed != null) {
                    if (isBg) {
                      ctrl.applyBgImageToElement(id, trimmed.path);
                      ctrl.updateElement(
                        id,
                        ctrl
                            .overrideFor(id)
                            .copyWith(bgScale: 1.0, bgDx: 0.0, bgDy: 0.0),
                      );
                    } else {
                      ctrl.applyImageToElement(id, trimmed.path);
                      ctrl.updateElement(
                        id,
                        ctrl
                            .overrideFor(id)
                            .copyWith(imgScale: 1.0, imgDx: 0.0, imgDy: 0.0),
                      );
                    }
                    messenger
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            'Trimmed to ${trimmed.width}×${trimmed.height} WebP (${(trimmed.bytesLen / 1024).round()} KB)',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                  }
                },
              ),
              const SizedBox(width: 4),
              _ActionChip(
                label: 'Remove Img',
                color: const Color(0xFFF87171),
                onTap: () {
                  for (final t in targets) {
                    if (activeLayer != null && t == id) {
                      ctrl.removeImageLayer(id, activeLayer.id);
                    } else if (isBg) {
                      ctrl.removeBgImageFromElement(t);
                    } else {
                      ctrl.removeImageFromElement(t);
                    }
                  }
                },
              ),
              const SizedBox(width: 4),
              _ActionChip(
                label: ctrl.lastSavedLabel ?? 'Save ✓',
                color: const Color(0xFF16A34A),
                onTap: () async {
                  final path = await ctrl.saveSpecToDownloads();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(
                          path == null ? 'Saved locally' : 'Saved ✓ $path',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildImageSlotFxEditor({
    required double scale,
    required double dx,
    required double dy,
    required double opacity,
    required double featherFade,
    required double blur,
    required double cropTop,
    required double cropBottom,
    required double cropLeft,
    required double cropRight,
    required double rotationDeg,
    required bool flipH,
    required bool flipV,
    required int? tintColorValue,
    required DebugAnimType animType,
    required double animSpeed,
    required ValueChanged<double> onScale,
    required ValueChanged<double> onDx,
    required ValueChanged<double> onDy,
    required ValueChanged<double> onOpacity,
    required ValueChanged<double> onFeatherFade,
    required ValueChanged<double> onBlur,
    required ValueChanged<double> onCropTop,
    required ValueChanged<double> onCropBottom,
    required ValueChanged<double> onCropLeft,
    required ValueChanged<double> onCropRight,
    required ValueChanged<double> onRotation,
    required VoidCallback onToggleFlipH,
    required VoidCallback onToggleFlipV,
    required ValueChanged<int?> onTint,
    required ValueChanged<DebugAnimType> onAnimType,
    required ValueChanged<double> onAnimSpeed,
    required VoidCallback onResetTransform,
    String prefix = '',
  }) {
    final p = prefix.isEmpty ? '' : '$prefix ';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildQuickZoomAndNudgeBar(
          scale: scale,
          dx: dx,
          dy: dy,
          onScale: onScale,
          onDx: onDx,
          onDy: onDy,
          onResetTransform: onResetTransform,
        ),
        const SizedBox(height: 4),
        _SliderRow(
          label: '${p}Zoom',
          valueText: '${scale.toStringAsFixed(2)}x',
          value: scale,
          min: 0.05,
          max: 20.0,
          onChanged: onScale,
        ),
        _SliderRow(
          label: '${p}X',
          valueText: '${dx.toStringAsFixed(0)}dp',
          value: dx,
          min: -600,
          max: 600,
          onChanged: onDx,
        ),
        _SliderRow(
          label: '${p}Y',
          valueText: '${dy.toStringAsFixed(0)}dp',
          value: dy,
          min: -600,
          max: 600,
          onChanged: onDy,
        ),
        _SliderRow(
          label: '${p}Fade',
          valueText: '${(opacity * 100).round()}%',
          value: opacity,
          min: 0.05,
          max: 1.0,
          onChanged: onOpacity,
        ),
        _SliderRow(
          label: '${p}Edge',
          valueText: '${(featherFade * 100).round()}%',
          value: featherFade,
          min: 0.0,
          max: 1.0,
          onChanged: onFeatherFade,
        ),
        _SliderRow(
          label: '${p}Blur',
          valueText: '${blur.toStringAsFixed(1)}dp',
          value: blur,
          min: 0.0,
          max: 64.0,
          onChanged: onBlur,
        ),
        _SliderRow(
          label: '${p}Rot',
          valueText: '${rotationDeg.toStringAsFixed(0)}°',
          value: rotationDeg,
          min: -180.0,
          max: 180.0,
          onChanged: onRotation,
        ),
        _SliderRow(
          label: '${p}CutTop',
          valueText: '${(cropTop * 100).round()}%',
          value: cropTop,
          min: 0.0,
          max: 0.8,
          onChanged: onCropTop,
        ),
        _SliderRow(
          label: '${p}CutBot',
          valueText: '${(cropBottom * 100).round()}%',
          value: cropBottom,
          min: 0.0,
          max: 0.8,
          onChanged: onCropBottom,
        ),
        _SliderRow(
          label: '${p}CutLeft',
          valueText: '${(cropLeft * 100).round()}%',
          value: cropLeft,
          min: 0.0,
          max: 0.8,
          onChanged: onCropLeft,
        ),
        _SliderRow(
          label: '${p}CutRight',
          valueText: '${(cropRight * 100).round()}%',
          value: cropRight,
          min: 0.0,
          max: 0.8,
          onChanged: onCropRight,
        ),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            _TabChip(label: 'Flip H', active: flipH, onTap: onToggleFlipH),
            _TabChip(label: 'Flip V', active: flipV, onTap: onToggleFlipV),
          ],
        ),
        const SizedBox(height: 4),
        _ColorSwatchRow(
          label: '${p}Tint',
          selected: tintColorValue,
          onSelect: onTint,
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final anim in DebugAnimType.values)
              _TabChip(
                label: anim.name,
                active: animType == anim,
                onTap: () => onAnimType(anim),
              ),
          ],
        ),
        _SliderRow(
          label: '${p}Spd',
          valueText: '${animSpeed.toStringAsFixed(2)}x',
          value: animSpeed,
          min: 0.25,
          max: 3.0,
          onChanged: onAnimSpeed,
        ),
      ],
    );
  }

  Widget _buildBgFxForTargets(
    LayoutDebugController ctrl,
    ElementOverride ov,
    List<String> targets, {
    String prefix = 'BG',
  }) {
    return _buildImageSlotFxEditor(
      prefix: prefix,
      scale: ov.bgScale,
      dx: ov.bgDx,
      dy: ov.bgDy,
      opacity: ov.bgOpacity,
      featherFade: ov.bgFeatherFade,
      blur: ov.bgBlur,
      cropTop: ov.bgCropTop,
      cropBottom: ov.bgCropBottom,
      cropLeft: ov.bgCropLeft,
      cropRight: ov.bgCropRight,
      rotationDeg: ov.bgRotationDeg,
      flipH: ov.bgFlipH,
      flipV: ov.bgFlipV,
      tintColorValue: ov.bgTintColorValue,
      animType: ov.bgAnimType,
      animSpeed: ov.bgAnimSpeed,
      onScale: (v) {
        for (final t in targets) {
          ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(bgScale: v));
        }
      },
      onDx: (v) {
        for (final t in targets) {
          ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(bgDx: v));
        }
      },
      onDy: (v) {
        for (final t in targets) {
          ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(bgDy: v));
        }
      },
      onOpacity: (v) {
        for (final t in targets) {
          ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(bgOpacity: v));
        }
      },
      onFeatherFade: (v) {
        for (final t in targets) {
          ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(bgFeatherFade: v));
        }
      },
      onBlur: (v) {
        for (final t in targets) {
          ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(bgBlur: v));
        }
      },
      onCropTop: (v) {
        for (final t in targets) {
          ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(bgCropTop: v));
        }
      },
      onCropBottom: (v) {
        for (final t in targets) {
          ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(bgCropBottom: v));
        }
      },
      onCropLeft: (v) {
        for (final t in targets) {
          ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(bgCropLeft: v));
        }
      },
      onCropRight: (v) {
        for (final t in targets) {
          ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(bgCropRight: v));
        }
      },
      onRotation: (v) {
        for (final t in targets) {
          ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(bgRotationDeg: v));
        }
      },
      onToggleFlipH: () {
        for (final t in targets) {
          final tov = ctrl.overrideFor(t);
          ctrl.updateElement(t, tov.copyWith(bgFlipH: !tov.bgFlipH));
        }
      },
      onToggleFlipV: () {
        for (final t in targets) {
          final tov = ctrl.overrideFor(t);
          ctrl.updateElement(t, tov.copyWith(bgFlipV: !tov.bgFlipV));
        }
      },
      onTint: (c) {
        for (final t in targets) {
          final tov = ctrl.overrideFor(t);
          ctrl.updateElement(
            t,
            c == null
                ? tov.copyWith(clearBgTint: true)
                : tov.copyWith(bgTintColorValue: c),
          );
        }
      },
      onAnimType: (anim) {
        for (final t in targets) {
          ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(bgAnimType: anim));
        }
      },
      onAnimSpeed: (v) {
        for (final t in targets) {
          ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(bgAnimSpeed: v));
        }
      },
      onResetTransform: () {
        for (final t in targets) {
          ctrl.updateElement(
            t,
            ctrl
                .overrideFor(t)
                .copyWith(
                  bgScale: 1.0,
                  bgDx: 0.0,
                  bgDy: 0.0,
                  bgOpacity: 1.0,
                  bgBlur: 0.0,
                  bgRotationDeg: 0.0,
                  bgFlipH: false,
                  bgFlipV: false,
                  bgCropTop: 0.0,
                  bgCropBottom: 0.0,
                  bgCropLeft: 0.0,
                  bgCropRight: 0.0,
                  clearBgTint: true,
                  bgFeatherFade: 0.0,
                  bgAnimType: DebugAnimType.none,
                  bgAnimSpeed: 1.0,
                ),
          );
        }
      },
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _bodyScrollController.dispose();
    super.dispose();
  }

  void _syncTextController(String? id) {
    final textId = id == null ? null : widget.ctrl.textTargetFor(id);
    final target = textId == null
        ? ''
        : (widget.ctrl.overrideFor(textId).textOverride ?? '');
    if (textId != _syncedId || _textController.text != target) {
      _syncedId = textId;
      _textController.value = TextEditingValue(
        text: target,
        selection: TextSelection.collapsed(offset: target.length),
      );
    }
  }

  // Owner b129: kisi component par tap karo to UPAR hi dikhe uspar
  // kya-kya applied hai — layer by layer, aur har layer yahi se
  // remove bhi ho jati hai ("blur/background hatane ka option nahi
  // mil raha" wala problem khatam).
  Widget _appliedSummary(
    LayoutDebugController ctrl,
    String id,
    ElementOverride ov,
  ) {
    final rows = <Widget>[];
    void rowOf(String label, String value, String action, VoidCallback fn) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Row(
            children: [
              SizedBox(
                width: 88,
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              GestureDetector(
                onTap: fn,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7F1D1D),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    action,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    String base(String path) => path.split('/').last;
    final bg = ov.bgImageSource;
    if (bg != null && bg.isNotEmpty) {
      rowOf('Background', base(bg), 'Remove', () {
        ctrl.removeBgImageFromElement(id);
      });
    }
    final fg = ov.imageSource;
    if (fg != null && fg.isNotEmpty) {
      rowOf('Front image', base(fg), 'Remove', () {
        ctrl.removeImageFromElement(id);
      });
    }
    final txt = ov.textOverride;
    if (txt != null && txt.isNotEmpty) {
      rowOf('Text', '"$txt"', 'Clear', () {
        ctrl.updateElement(id, ov.copyWith(clearTextOverride: true));
      });
    }
    if (ov.animType != DebugAnimType.none) {
      rowOf(
        'Animation',
        '${ov.animType.name} x${ov.animSpeed.toStringAsFixed(1)}',
        'Off',
        () {
          ctrl.updateElement(id, ov.copyWith(animType: DebugAnimType.none));
        },
      );
    }
    final hasPosSize =
        ov.dx != 0.0 ||
        ov.dy != 0.0 ||
        ov.scale != 1.0 ||
        ov.widthScale != 1.0 ||
        ov.heightScale != 1.0 ||
        ov.rotationDeg != 0.0;
    if (hasPosSize) {
      final parts = <String>[
        if (ov.dx != 0.0) 'dx ${ov.dx.round()}',
        if (ov.dy != 0.0) 'dy ${ov.dy.round()}',
        if (ov.scale != 1.0) 'x${ov.scale.toStringAsFixed(2)}',
        if (ov.widthScale != 1.0) 'W x${ov.widthScale.toStringAsFixed(2)}',
        if (ov.heightScale != 1.0) 'H x${ov.heightScale.toStringAsFixed(2)}',
        if (ov.rotationDeg != 0.0) '${ov.rotationDeg.round()}deg',
      ];
      rowOf('Pos / Size', parts.join(' '), 'Reset', () {
        ctrl.updateElement(
          id,
          ov.copyWith(
            dx: 0.0,
            dy: 0.0,
            scale: 1.0,
            widthScale: 1.0,
            heightScale: 1.0,
            rotationDeg: 0.0,
          ),
        );
      });
    }
    final hasTextStyle =
        ov.fontSizeDelta != 0.0 ||
        ov.textColorValue != null ||
        ov.fontFamily != null ||
        ov.fontWeightLevel != null;
    if (hasTextStyle) {
      final parts = <String>[
        if (ov.fontSizeDelta != 0.0)
          'size ${ov.fontSizeDelta > 0 ? '+' : ''}${ov.fontSizeDelta.toStringAsFixed(1)}',
        if (ov.fontFamily != null) ov.fontFamily!,
        if (ov.fontWeightLevel != null) 'wt ${ov.fontWeightLevel}',
        if (ov.textColorValue != null) 'color',
      ];
      rowOf('Text style', parts.join(' '), 'Reset', () {
        ctrl.updateElement(
          id,
          ov.copyWith(
            fontSizeDelta: 0.0,
            clearTextColor: true,
            clearFontFamily: true,
            clearFontWeight: true,
          ),
        );
      });
    }
    final hasBoxStyle =
        ov.bgColorValue != null ||
        ov.bgGradientValue != null ||
        ov.borderColorValue != null ||
        ov.borderWidth != null ||
        ov.borderTop != null ||
        ov.borderRight != null ||
        ov.borderBottom != null ||
        ov.borderLeft != null ||
        ov.borderRadius != null;
    if (hasBoxStyle) {
      final boxSummary = ov.bgColorValue == 0x00000000
          ? 'transparent (no solid color)'
          : 'custom color/border';
      rowOf('Box/BG style', boxSummary, 'Reset', () {
        ctrl.updateElement(
          id,
          ov.copyWith(
            clearBgColor: true,
            clearBgGradient: true,
            bgStrength: 1.0,
            clearBorderColor: true,
            clearBorderWidth: true,
            clearBorderSides: true,
            clearBorderRadius: true,
          ),
        );
      });
    }
    if (ov.iconName != null) {
      rowOf('Icon', ov.iconName!, 'Reset', () {
        ctrl.updateElement(id, ov.copyWith(clearIconName: true));
      });
    }
    final hasFx =
        ov.hidden ||
        ov.opacity != 1.0 ||
        ov.blur > 0.0 ||
        ov.shadowBlur > 0.0 ||
        ov.neumorph ||
        ov.zLayer != 0 ||
        ov.clipContent != null;
    if (hasFx) {
      final parts = <String>[
        if (ov.hidden) 'Hidden',
        if (ov.opacity != 1.0) 'alpha ${ov.opacity.toStringAsFixed(2)}',
        if (ov.blur > 0.0) 'blur ${ov.blur.toStringAsFixed(1)}',
        if (ov.shadowBlur > 0.0) 'shadow ${ov.shadowBlur.toStringAsFixed(0)}',
        if (ov.neumorph) '3D',
        if (ov.zLayer != 0) 'z ${ov.zLayer}',
        if (ov.clipContent != null) ov.clipContent! ? 'Clip' : 'Overflow',
      ];
      rowOf('Visibility/FX', parts.join(' '), 'Reset', () {
        ctrl.updateElement(
          id,
          ov.copyWith(
            hidden: false,
            opacity: 1.0,
            blur: 0.0,
            shadowBlur: 0.0,
            clearShadowColor: true,
            neumorph: false,
            zLayer: 0,
            clearClipContent: true,
          ),
        );
      });
    }
    final tapLayers = ctrl.lastTapLayers;
    final parent = ctrl.componentParentOf(id) ?? 'Root';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(9, 6, 9, 7),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF2DD4BF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Applied on $id \u00b7 andar: $parent',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF5EEAD4),
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _HeaderBtn(
                  label: ov.locked ? 'UNLOCK' : 'LOCK',
                  color: ov.locked
                      ? const Color(0xFFFBBF24)
                      : const Color(0xFF93C5FD),
                  onTap: () => ctrl.toggleElementLock(id),
                ),
                _HeaderBtn(
                  label: ov.hidden ? 'Show' : 'Hide',
                  color: ov.hidden
                      ? const Color(0xFF4ADE80)
                      : const Color(0xFFCBD5E1),
                  onTap: () =>
                      ctrl.updateElement(id, ov.copyWith(hidden: !ov.hidden)),
                ),
                _HeaderBtn(
                  label: ov.zLayer == 1 ? 'Front*' : 'Front',
                  color: ov.zLayer == 1
                      ? const Color(0xFF4ADE80)
                      : const Color(0xFFA78BFA),
                  onTap: () => ctrl.setZLayer(id, ov.zLayer == 1 ? 0 : 1),
                ),
                _HeaderBtn(
                  label: ov.zLayer == -1 ? 'Back*' : 'Back',
                  color: ov.zLayer == -1
                      ? const Color(0xFF38BDF8)
                      : const Color(0xFFA78BFA),
                  onTap: () => ctrl.setZLayer(id, ov.zLayer == -1 ? 0 : -1),
                ),
                _HeaderBtn(
                  label: ov.hidden ? 'Restore' : 'Del',
                  color: ov.hidden
                      ? const Color(0xFF22C55E)
                      : const Color(0xFFF87171),
                  onTap: () {
                    if (ov.hidden) {
                      ctrl.updateElement(id, ov.copyWith(hidden: false));
                    } else {
                      ctrl.deleteElement(id);
                    }
                  },
                ),
                _HeaderBtn(
                  label: 'Reset sab',
                  color: const Color(0xFFFCA5A5),
                  onTap: () => ctrl.resetElement(id),
                ),
              ],
            ),
          ),
          if (tapLayers.length > 1 ||
              (tapLayers.isNotEmpty && !tapLayers.contains(id))) ...[
            const SizedBox(height: 5),
            SingleChildScrollView(
              key: const ValueKey('studio-at-tap-row'),
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Text(
                    'At tap (${tapLayers.length}): ',
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  for (final layerId in tapLayers) ...[
                    Builder(
                      builder: (context) {
                        final layerOv = ctrl.overrideFor(layerId);
                        final suffix = layerOv.hidden
                            ? ' (Hidden)'
                            : layerOv.locked
                            ? ' (Locked)'
                            : '';
                        return Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: _TabChip(
                            label: '$layerId$suffix',
                            active: layerId == id,
                            onTap: () => ctrl.selectElement(layerId),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
          Builder(
            builder: (_) {
              final sz = ctrl.sizeFor(id);
              final tId = ctrl.textTargetFor(id);
              final tOv = ctrl.overrideFor(tId);
              final fontName =
                  tOv.fontFamily ??
                  ctrl.effectiveDesignTheme.fontFamily ??
                  'PlusJakartaSans';
              final inkHex = tOv.textColorValue == null
                  ? 'Theme'
                  : '#${(tOv.textColorValue! & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
              final fillHex = ov.bgColorValue == null
                  ? 'Theme'
                  : '#${(ov.bgColorValue! & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
              final szText = sz == null
                  ? '--'
                  : '${sz.width.toStringAsFixed(0)}×${sz.height.toStringAsFixed(0)}dp';
              return Padding(
                padding: const EdgeInsets.only(top: 3),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _TabChip(
                        key: const ValueKey('inspector-multi-toggle'),
                        label: ctrl.multiMode
                            ? 'Multi ON (${ctrl.multiSelectedIds.length})'
                            : '+ Multi',
                        active: ctrl.multiMode,
                        onTap: () => ctrl.setMultiMode(!ctrl.multiMode),
                      ),
                      if (ctrl.siblingGroupFor(id).length > 1 ||
                          ctrl.multiSelectedIds.length > 1) ...[
                        const SizedBox(width: 4),
                        _ActionChip(
                          key: const ValueKey('sync-style-siblings-btn'),
                          label: ctrl.multiSelectedIds.length > 1
                              ? 'Sync → ${ctrl.multiSelectedIds.length}'
                              : 'Sync → ${ctrl.siblingGroupFor(id).length}',
                          color: const Color(0xFF10B981),
                          onTap: () => ctrl.syncStyleToSiblings(id),
                        ),
                      ],
                      const SizedBox(width: 4),
                      Container(
                        key: const ValueKey('inspector-live-spec-chip'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFF0F172A,
                          ).withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Text(
                          '$szText · $fontName (${tOv.fontSizeDelta >= 0 ? "+" : ""}${tOv.fontSizeDelta.toStringAsFixed(0)}sp) · Ink:$inkHex · Fill:$fillHex · Op ${(ov.opacity * 100).round()}%',
                          style: const TextStyle(
                            color: Color(0xFFBAE6FD),
                            fontSize: 8.8,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          if (rows.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 68),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: rows,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Interactive Component Layer Stack showing every visual layer inside the
  /// tapped component (BG/Border, Back Plate/Wave, Art, Badge, Derived Texts &
  /// Extra image overlays) with 1-tap selection, Eye Visibility toggle & Solo.
  Widget _buildComponentLayerTree(
    LayoutDebugController ctrl,
    String selectedId,
  ) {
    final stack = ctrl.componentLayerStackFor(selectedId);
    final root = selectedId.contains(':')
        ? selectedId.split(':').first
        : selectedId;
    return Container(
      key: const ValueKey('component-layer-tree'),
      constraints: const BoxConstraints(maxHeight: 132),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xCC0F172A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFF38BDF8).withValues(alpha: 0.45),
        ),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: stack.length,
        separatorBuilder: (_, __) => const SizedBox(height: 3),
        itemBuilder: (_, idx) {
          final item = stack[idx];
          final isExtra = item.extraLayerId != null;
          final layerOv = ctrl.overrideFor(item.id);
          final extraObj = isExtra
              ? layerOv.extraImages
                    .where((e) => e.id == item.extraLayerId)
                    .firstOrNull
              : null;
          final isHidden = isExtra
              ? (extraObj?.hidden ?? false)
              : layerOv.hidden;
          final active = isExtra
              ? (ctrl.resolveActiveImageSlot(item.id) == item.extraLayerId)
              : (item.id == selectedId);
          final rowKey = isExtra ? item.extraLayerId! : item.id;
          final isExpanded = _expandedLayerKey == rowKey;
          final curOp = isExtra ? (extraObj?.opacity ?? 1.0) : layerOv.opacity;
          final curBlur = isExtra ? (extraObj?.blur ?? 0.0) : layerOv.blur;
          final curRot = isExtra
              ? (extraObj?.rotationDeg ?? 0.0)
              : layerOv.rotationDeg;
          final curAnim = isExtra
              ? (extraObj?.animType ?? DebugAnimType.none)
              : layerOv.animType;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3.5),
            decoration: BoxDecoration(
              color: active
                  ? const Color(0xFF2563EB).withValues(alpha: 0.32)
                  : Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: active ? const Color(0xFF7DD3FC) : Colors.white12,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: item.role == 'BG'
                            ? const Color(0xFF0EA5E9).withValues(alpha: 0.35)
                            : item.role == 'Plate'
                            ? const Color(0xFF10B981).withValues(alpha: 0.35)
                            : item.role == 'Art'
                            ? const Color(0xFFA855F7).withValues(alpha: 0.35)
                            : const Color(0xFFF59E0B).withValues(alpha: 0.30),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        item.role,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: InkWell(
                        key: ValueKey(
                          isExtra
                              ? 'layer-select-${item.extraLayerId}'
                              : 'layer-select-${item.id}',
                        ),
                        onTap: () {
                          if (isExtra) {
                            ctrl.selectElement(item.id);
                            ctrl.selectLayerId(item.extraLayerId);
                            setState(() => _tabIndex = 4);
                          } else {
                            ctrl.selectElement(item.id);
                          }
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isExtra ? '${item.id} · Extra' : item.id,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isHidden ? Colors.white38 : Colors.white,
                                fontSize: 9.8,
                                fontWeight: FontWeight.w700,
                                decoration: isHidden
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            Text(
                              '${item.detail} · Op ${(curOp * 100).round()}%${curAnim != DebugAnimType.none ? " · ${curAnim.name}" : ""}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 8.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    InkWell(
                      key: ValueKey('layer-fx-$rowKey'),
                      borderRadius: BorderRadius.circular(5),
                      onTap: () => setState(() {
                        _expandedLayerKey = isExpanded ? null : rowKey;
                      }),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Icon(
                          Icons.tune_rounded,
                          color: isExpanded
                              ? const Color(0xFF38BDF8)
                              : Colors.white60,
                          size: 13,
                        ),
                      ),
                    ),
                    if (!isExtra && item.id != root)
                      InkWell(
                        key: ValueKey('layer-solo-${item.id}'),
                        borderRadius: BorderRadius.circular(5),
                        onTap: () => ctrl.soloComponentChild(root, item.id),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          child: Text(
                            '◎',
                            style: TextStyle(
                              color: Color(0xFF7DD3FC),
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    InkWell(
                      key: ValueKey(
                        isExtra
                            ? 'layer-eye-${item.extraLayerId}'
                            : 'layer-eye-${item.id}',
                      ),
                      borderRadius: BorderRadius.circular(5),
                      onTap: () {
                        if (isExtra && extraObj != null) {
                          ctrl.updateImageLayer(
                            item.id,
                            extraObj.id,
                            extraObj.copyWith(hidden: !extraObj.hidden),
                          );
                        } else {
                          ctrl.updateElement(
                            item.id,
                            layerOv.copyWith(hidden: !layerOv.hidden),
                          );
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Icon(
                          isHidden
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          color: isHidden
                              ? Colors.white38
                              : const Color(0xFF4ADE80),
                          size: 14,
                        ),
                      ),
                    ),
                    if (isExtra || item.id != root)
                      InkWell(
                        key: ValueKey(
                          isExtra
                              ? 'layer-del-${item.extraLayerId}'
                              : 'layer-del-${item.id}',
                        ),
                        borderRadius: BorderRadius.circular(5),
                        onTap: () {
                          if (isExtra && extraObj != null) {
                            ctrl.removeImageLayer(item.id, extraObj.id);
                          } else {
                            ctrl.deleteElement(item.id);
                          }
                        },
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 3,
                            vertical: 2,
                          ),
                          child: Icon(
                            Icons.delete_outline_rounded,
                            color: Color(0xFFF87171),
                            size: 13.5,
                          ),
                        ),
                      ),
                  ],
                ),
                if (isExpanded) ...[
                  const SizedBox(height: 4),
                  _SliderRow(
                    label: 'Opacity',
                    valueText: '${(curOp * 100).round()}%',
                    value: curOp.clamp(0.05, 1.0),
                    min: 0.05,
                    max: 1.0,
                    onChanged: (v) {
                      if (isExtra && extraObj != null) {
                        ctrl.updateImageLayer(
                          item.id,
                          extraObj.id,
                          extraObj.copyWith(opacity: v),
                        );
                      } else {
                        ctrl.updateElement(
                          item.id,
                          layerOv.copyWith(opacity: v),
                        );
                      }
                    },
                  ),
                  _SliderRow(
                    label: 'Blur',
                    valueText: '${curBlur.toStringAsFixed(0)}dp',
                    value: curBlur.clamp(0.0, 24.0),
                    min: 0.0,
                    max: 24.0,
                    onChanged: (v) {
                      if (isExtra && extraObj != null) {
                        ctrl.updateImageLayer(
                          item.id,
                          extraObj.id,
                          extraObj.copyWith(blur: v),
                        );
                      } else {
                        ctrl.updateElement(
                          item.id,
                          layerOv.copyWith(blur: v, frostBlur: v),
                        );
                      }
                    },
                  ),
                  _SliderRow(
                    label: 'Rotate',
                    valueText: '${curRot.round()}°',
                    value: curRot.clamp(-180.0, 180.0),
                    min: -180.0,
                    max: 180.0,
                    onChanged: (v) {
                      if (isExtra && extraObj != null) {
                        ctrl.updateImageLayer(
                          item.id,
                          extraObj.id,
                          extraObj.copyWith(rotationDeg: v),
                        );
                      } else {
                        ctrl.updateElement(
                          item.id,
                          layerOv.copyWith(rotationDeg: v),
                        );
                      }
                    },
                  ),
                  Wrap(
                    spacing: 4,
                    runSpacing: 3,
                    children: [
                      _ActionChip(
                        label: curAnim == DebugAnimType.none
                            ? 'Anim: OFF → Float'
                            : 'Anim: ${curAnim.name} (Cycle)',
                        color: const Color(0xFF0EA5E9),
                        onTap: () {
                          final idx = DebugAnimType.values.indexOf(curAnim);
                          final next = DebugAnimType
                              .values[(idx + 1) % DebugAnimType.values.length];
                          if (isExtra && extraObj != null) {
                            ctrl.updateImageLayer(
                              item.id,
                              extraObj.id,
                              extraObj.copyWith(animType: next),
                            );
                          } else {
                            ctrl.updateElement(
                              item.id,
                              layerOv.copyWith(animType: next),
                            );
                          }
                        },
                      ),
                      if (curAnim != DebugAnimType.none)
                        _ActionChip(
                          label: 'Anim OFF',
                          color: const Color(0xFFF87171),
                          onTap: () {
                            if (isExtra && extraObj != null) {
                              ctrl.updateImageLayer(
                                item.id,
                                extraObj.id,
                                extraObj.copyWith(animType: DebugAnimType.none),
                              );
                            } else {
                              ctrl.updateElement(
                                item.id,
                                layerOv.copyWith(animType: DebugAnimType.none),
                              );
                            }
                          },
                        ),
                      _ActionChip(
                        label: '+Img Layer',
                        color: const Color(0xFF22C55E),
                        onTap: () {
                          ctrl.selectElement(item.id);
                          ctrl.openAssetsForNewLayer(aboveContent: true);
                        },
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final selectedId = ctrl.selectedId;
    final requestedTab = ctrl.consumeRequestedTab();
    if (requestedTab != null) {
      _tabIndex = requestedTab;
      _autoRoutedId = selectedId;
      if (_bodyScrollController.hasClients) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_bodyScrollController.hasClients) {
            _bodyScrollController.jumpTo(0.0);
          }
        });
      }
    } else if (selectedId != null && selectedId != _autoRoutedId) {
      _autoRoutedId = selectedId;
      _tabIndex = _tabForKind(ctrl.targetKindFor(selectedId));
    } else if (selectedId == null) {
      _autoRoutedId = null;
    }
    _syncTextController(
      selectedId == null ? null : ctrl.textTargetFor(selectedId),
    );
    final ov = selectedId == null
        ? const ElementOverride()
        : ctrl.overrideFor(selectedId);
    final size = selectedId == null ? null : ctrl.sizeFor(selectedId);
    final title = selectedId == null
        ? 'Live Layout Tuner'
        : '$selectedId ${size != null ? '${size.width.toStringAsFixed(0)}×${size.height.toStringAsFixed(0)}' : ''}';

    return Material(
      key: const ValueKey('studio-inspector-panel'),
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          shadows: [
            Shadow(
              color: Color(0xE6000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Container(
          width: ctrl.panelSize?.width,
          height: ctrl.panelSize?.height,
          constraints: ctrl.panelSize == null
              ? BoxConstraints(
                  maxHeight:
                      ((_tabIndex == 4 ||
                              _tabIndex == 3 ||
                              _tabIndex == 1 ||
                              _showLayerTree) &&
                          selectedId != null)
                      ? 368
                      : 300,
                )
              : null,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selectedId != null
                  ? const Color(0xFF06B6D4).withValues(alpha: 0.8)
                  : const Color(0xFF38BDF8).withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PanelGripHandle(ctrl: ctrl),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _HeaderUndoRedo(ctrl: ctrl, scope: 'inspector'),
                          if (selectedId != null) ...[
                            const SizedBox(width: 3),
                            _HeaderBtn(
                              label: 'Reset El',
                              color: const Color(0xFFF59E0B),
                              onTap: () => ctrl.resetElement(selectedId),
                            ),
                          ],
                          const SizedBox(width: 3),
                          _HeaderBtn(
                            label: 'Reset All',
                            color: const Color(0xFFF87171),
                            onTap: ctrl.resetAll,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              if (selectedId != null && ov.locked)
                InkWell(
                  key: const ValueKey('header-unlock-banner'),
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => ctrl.toggleElementLock(selectedId),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFF59E0B)),
                    ),
                    child: Text(
                      '🔓 $selectedId LOCKED hai — Move/Edit ke liye yahan tap karke UNLOCK karo',
                      style: const TextStyle(
                        color: Color(0xFFFEF08A),
                        fontSize: 9.8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (selectedId != null)
                      _HeaderBtn(
                        label: 'Global',
                        color: Colors.white70,
                        onTap: () => ctrl.selectElement(null),
                      ),
                    _HeaderBtn(
                      label: 'Copy',
                      color: const Color(0xFF38BDF8),
                      onTap: () {
                        Clipboard.setData(
                          ClipboardData(text: ctrl.exportFullCodeSpecJson()),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Full Studio spec copied to clipboard',
                            ),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                    _HeaderBtn(
                      label: ctrl.lastSavedLabel != null ? 'Save ✓' : 'Save',
                      color: const Color(0xFF22C55E),
                      onTap: () async {
                        final path = await ctrl.saveSpecToDownloads();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              path == null
                                  ? 'Copied spec to clipboard'
                                  : 'Saved spec: $path',
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                    _HeaderBtn(
                      label: 'Design',
                      color: const Color(0xFFA78BFA),
                      onTap: () async {
                        final path = await ctrl.saveDesignDecisionsFile();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              path == null
                                  ? 'Design file export failed'
                                  : 'Design file: $path',
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      // Owner b180: long-press = design file wapas
                      // import (clipboard me paste ki hui .md).
                      onLongPress: () async {
                        final data = await Clipboard.getData('text/plain');
                        final ok = data?.text == null
                            ? false
                            : ctrl.importDesignDecisions(data!.text!);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'Design file import ho gayi'
                                    : 'Clipboard me design file JSON nahi mila',
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                      },
                    ),
                    _HeaderBtn(
                      label: 'Fresh',
                      color: const Color(0xFF10B981),
                      onTap: ctrl.resetElementOverridesKeepTheme,
                    ),
                    if (selectedId != null) ...[
                      _HeaderBtn(
                        label: ov.hidden ? 'Restore' : 'Delete',
                        color: ov.hidden
                            ? const Color(0xFF22C55E)
                            : const Color(0xFFF87171),
                        onTap: () {
                          if (ov.hidden) {
                            ctrl.updateElement(
                              selectedId,
                              ov.copyWith(hidden: false),
                            );
                          } else {
                            ctrl.deleteElement(selectedId);
                          }
                        },
                      ),
                      _HeaderBtn(
                        label: 'Copy Style',
                        color: const Color(0xFFA78BFA),
                        onTap: () => ctrl.copyStyle(selectedId),
                      ),
                      _HeaderBtn(
                        label: 'Paste Style',
                        color: ctrl.canPasteStyle
                            ? const Color(0xFF34D399)
                            : Colors.white24,
                        onTap: ctrl.canPasteStyle
                            ? () => ctrl.pasteStyle(selectedId)
                            : null,
                      ),
                    ],
                  ],
                ),
              ),
              // Multi-select tools live here too: the floating bar hides
              // while the panel is open, which is exactly when someone is
              // tuning items one-by-one and needs equal spacing.
              if (ctrl.multiSelectedIds.isNotEmpty) ...[
                const SizedBox(height: 4),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: _multiActionPills(ctrl),
                  ),
                ),
              ],
              if (selectedId != null) ...[
                const SizedBox(height: 3),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      key: const ValueKey('frequent-quick-bar'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _TabChip(
                          key: const ValueKey('quick-layer-tree-toggle'),
                          label:
                              'Layers (${ctrl.componentLayerStackFor(selectedId).length})',
                          active: _showLayerTree,
                          onTap: () =>
                              setState(() => _showLayerTree = !_showLayerTree),
                        ),
                        if (const [
                          'Attend',
                          'Workout',
                          'PayKPI',
                          'Body',
                        ].contains(selectedId)) ...[
                          const SizedBox(width: 4),
                          _ActionChip(
                            key: const ValueKey('quick-select-parent-btn'),
                            label: '↑ Stage BG',
                            color: const Color(0xFF0EA5E9),
                            onTap: () => ctrl.selectElement('KPIStats:StageBg'),
                          ),
                        ] else if (ctrl.componentParentOf(selectedId) !=
                            null) ...[
                          const SizedBox(width: 4),
                          _ActionChip(
                            key: const ValueKey('quick-select-parent-btn'),
                            label: '↑ ${ctrl.componentParentOf(selectedId)}',
                            color: const Color(0xFF0EA5E9),
                            onTap: () => ctrl.selectElement(
                              ctrl.componentParentOf(selectedId),
                            ),
                          ),
                        ],
                        const SizedBox(width: 4),
                        _TabChip(
                          key: const ValueKey('quick-clip-toggle-btn'),
                          label: ov.clipContent != false
                              ? 'Clip ✓'
                              : 'FreeOvfl',
                          active: ov.clipContent != false,
                          onTap: () {
                            final nextClip = ov.clipContent == false;
                            ctrl.setSyncedClipContent([selectedId], nextClip);
                          },
                        ),
                        const SizedBox(width: 3),
                        for (final edge in const [
                          ('T', 'top'),
                          ('R', 'right'),
                          ('B', 'bottom'),
                          ('L', 'left'),
                        ]) ...[
                          _TabChip(
                            key: ValueKey('quick-edge-clip-${edge.$2}'),
                            label:
                                '${edge.$1}${ov.effectiveEdgeClip(true, edge.$2) ? "✓" : "↗"}',
                            active: !ov.effectiveEdgeClip(true, edge.$2),
                            onTap: () {
                              final cur = ov.effectiveEdgeClip(true, edge.$2);
                              ctrl.setPerEdgeClip(
                                [selectedId],
                                top: edge.$2 == 'top' ? !cur : null,
                                right: edge.$2 == 'right' ? !cur : null,
                                bottom: edge.$2 == 'bottom' ? !cur : null,
                                left: edge.$2 == 'left' ? !cur : null,
                              );
                            },
                          ),
                          const SizedBox(width: 2.5),
                        ],
                        const SizedBox(width: 2),
                        _ActionChip(
                          key: const ValueKey('quick-add-box-btn'),
                          label: '+Box',
                          color: const Color(0xFF8B5CF6),
                          onTap: () =>
                              ctrl.createSquareBoxForTarget(selectedId),
                        ),
                        const SizedBox(width: 3),
                        _ActionChip(
                          key: const ValueKey('quick-zoom-out-btn'),
                          label: 'Z-',
                          color: const Color(0xFF38BDF8),
                          onTap: () => ctrl.adjustQuickZoom(-0.12),
                        ),
                        const SizedBox(width: 2.5),
                        _ActionChip(
                          key: const ValueKey('quick-zoom-in-btn'),
                          label: 'Z+',
                          color: const Color(0xFF10B981),
                          onTap: () => ctrl.adjustQuickZoom(0.12),
                        ),
                        const SizedBox(width: 3),
                        _TabChip(
                          key: const ValueKey('quick-rot-blur-toggle'),
                          label: _showQuickTransformStrip
                              ? 'Rot/Blur ✓'
                              : 'Rot/Blur',
                          active:
                              _showQuickTransformStrip ||
                              ov.rotationDeg.abs() > 0.5 ||
                              ov.blur > 0.2,
                          onTap: () => setState(
                            () => _showQuickTransformStrip =
                                !_showQuickTransformStrip,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_showQuickTransformStrip) ...[
                  const SizedBox(height: 3),
                  Container(
                    key: const ValueKey('quick-transform-strip'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xBB0F172A),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF38BDF8).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            _TabChip(
                              key: const ValueKey('quick-rot-onoff'),
                              label: ov.rotationDeg.abs() > 0.5
                                  ? 'Rot ON'
                                  : 'Rot OFF',
                              active: ov.rotationDeg.abs() > 0.5,
                              onTap: ctrl.toggleQuickRotation,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: _SliderRow(
                                label: 'Rot',
                                valueText: '${ov.rotationDeg.round()}°',
                                value: ov.rotationDeg.clamp(-180.0, 180.0),
                                min: -180.0,
                                max: 180.0,
                                onChanged: ctrl.setQuickRotation,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            _TabChip(
                              key: const ValueKey('quick-blur-onoff'),
                              label: ov.blur > 0.2 ? 'Blur ON' : 'Blur OFF',
                              active: ov.blur > 0.2,
                              onTap: () =>
                                  ctrl.setQuickBlur(ov.blur > 0.2 ? 0.0 : 8.0),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: _SliderRow(
                                label: 'Blur',
                                valueText: '${ov.blur.round()}dp',
                                value: ov.blur.clamp(0.0, 24.0),
                                min: 0.0,
                                max: 24.0,
                                onChanged: ctrl.setQuickBlur,
                              ),
                            ),
                          ],
                        ),
                        _SliderRow(
                          label: 'Zoom/Op',
                          valueText:
                              '${ov.scale.toStringAsFixed(2)}x · ${(ov.opacity * 100).round()}%',
                          value: ov.scale.clamp(0.25, 3.0),
                          min: 0.25,
                          max: 3.0,
                          onChanged: (v) => ctrl.updateElement(
                            selectedId,
                            ov.copyWith(scale: v),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 3),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _TabChip(
                          label: 'Move/Size',
                          active: _tabIndex == 0,
                          onTap: () => setState(() => _tabIndex = 0),
                        ),
                        const SizedBox(width: 4),
                        _TabChip(
                          label: 'Text',
                          active: _tabIndex == 1,
                          onTap: () => setState(() => _tabIndex = 1),
                        ),
                        const SizedBox(width: 4),
                        _TabChip(
                          label: 'Box/BG',
                          active: _tabIndex == 2,
                          onTap: () => setState(() => _tabIndex = 2),
                        ),
                        const SizedBox(width: 4),
                        _TabChip(
                          label: 'Icon',
                          active: _tabIndex == 3,
                          onTap: () => setState(() => _tabIndex = 3),
                        ),
                        const SizedBox(width: 4),
                        _TabChip(
                          label: 'Img/Anim',
                          active: _tabIndex == 4,
                          onTap: () => setState(() => _tabIndex = 4),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 3),
              ],
              if (selectedId != null && _tabIndex == 1) ...[
                _buildPinnedTextQuickDock(ctrl, selectedId, ov),
                const Divider(height: 8, color: Colors.white12),
              ],
              if (selectedId != null && _tabIndex == 4) ...[
                _buildPinnedImageQuickDock(ctrl, selectedId, ov),
                const Divider(height: 8, color: Colors.white12),
              ],
              Flexible(
                child: SingleChildScrollView(
                  controller: _bodyScrollController,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (selectedId != null && _showLayerTree) ...[
                        _buildComponentLayerTree(ctrl, selectedId),
                        const SizedBox(height: 5),
                      ],
                      if (selectedId == null ||
                          _tabIndex == 0 ||
                          _tabIndex == 1 ||
                          ctrl.multiMode) ...[
                        _MultiGroupQuickStrip(ctrl: ctrl),
                        const SizedBox(height: 5),
                      ],
                      if (selectedId == null)
                        _buildGlobalSliders(ctrl)
                      else ...[
                        _appliedSummary(ctrl, selectedId, ov),
                        const SizedBox(height: 6),
                        _buildElementInspector(ctrl, selectedId, ov),
                        const SizedBox(height: 6),
                        _ComponentHierarchyCard(ctrl: ctrl, id: selectedId),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<String?> _promptTokenName() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text(
          'Save token set',
          style: TextStyle(color: Colors.white, fontSize: 13),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white, fontSize: 12),
          decoration: const InputDecoration(
            hintText: 'Set name (e.g. My Palette)',
            hintStyle: TextStyle(color: Colors.white38, fontSize: 11),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Widget _buildTokenSection(LayoutDebugController ctrl) {
    final sets = ctrl.tokenSets;
    final active = ctrl.activeTokenSet;
    final cycle = <int>{};
    for (final set in kBuiltinTokenSets) {
      cycle.addAll(set.colors);
    }
    final cycleColors = cycle.toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Tokens ',
              style: TextStyle(color: Colors.white70, fontSize: 10),
            ),
            Expanded(
              child: Text(
                active.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final set in sets)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: _TabChip(
                    label: set.name,
                    active: set.name == active.name,
                    onTap: () => ctrl.applyTokenSet(set.name),
                  ),
                ),
            ],
          ),
        ),
        if (ctrl.activeTokenSetIsCustom) ...[
          const SizedBox(height: 4),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < active.colors.length; i++)
                  InkWell(
                    onTap: () {
                      final cur = active.colors[i];
                      final next =
                          cycleColors[(cycleColors.indexOf(cur) + 1) %
                              cycleColors.length];
                      ctrl.updateTokenSetColor(active.name, i, next);
                    },
                    child: Container(
                      width: 18,
                      height: 18,
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        color: Color(active.colors[i]),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white30),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Text(
            'Tap a slot to cycle its colour.',
            style: TextStyle(color: Colors.white54, fontSize: 9),
          ),
        ],
        const SizedBox(height: 3),
        Wrap(
          spacing: 6,
          children: [
            _ActionChip(
              label: 'Save set',
              color: const Color(0xFF22C55E),
              onTap: () async {
                final name = await _promptTokenName();
                if (name != null) ctrl.saveTokenSet(name);
              },
            ),
            if (ctrl.activeTokenSetIsCustom)
              _ActionChip(
                label: 'Delete set',
                color: const Color(0xFFF87171),
                onTap: () => ctrl.deleteTokenSet(active.name),
              ),
          ],
        ),
        const SizedBox(height: 5),
      ],
    );
  }

  Widget _buildElementInspector(
    LayoutDebugController ctrl,
    String id,
    ElementOverride ov,
  ) {
    // Owner b66: with a multi-selection live (long-press adds, or the
    // Multi lasso), every panel change applies the same field values
    // to ALL ringed elements — CHECK-IN + FREEZE, or the four KPI
    // tiles, restyle in one go instead of one-by-one.
    final targets =
        ctrl.multiMode &&
            ctrl.multiSelectedIds.length > 1 &&
            ctrl.multiSelectedIds.contains(id)
        ? ctrl.multiSelectedIds
        : [id];
    // Owner b67: the tappable canvas background gets its own compact
    // inspector (colour + gradient stop + image), mirroring Global's
    // Canvas section without the global sliders.
    if (id == LayoutDebugController.canvasBgId) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Dashboard background — colour, gradient aur image yahin se badlo.',
            style: TextStyle(color: Colors.white54, fontSize: 9.5),
          ),
          const SizedBox(height: 4),
          _ColorSwatchRow(
            label: 'BG',
            selected: ctrl.dashboardBgColor,
            onSelect: ctrl.setDashboardBgColor,
            onSelectGradient: (top, bot) {
              ctrl.setDashboardBgColor(top);
              ctrl.setDashboardBgGradient(bot);
            },
          ),
          const SizedBox(height: 4),
          _ColorSwatchRow(
            label: 'BG2',
            selected: ctrl.dashboardBgGradient,
            onSelect: ctrl.setDashboardBgGradient,
          ),
          const SizedBox(height: 4),
          _CanvasBgFitRow(ctrl: ctrl),
          _SliderRow(
            label: 'BG Op',
            valueText: '${(ctrl.dashboardBgOpacity * 100).round()}%',
            value: ctrl.dashboardBgOpacity,
            min: 0.2,
            max: 1.0,
            onChanged: ctrl.setDashboardBgOpacity,
          ),
          _SliderRow(
            label: 'White Veil',
            valueText: ctrl.backdropVeilOpacity < 0
                ? (ctrl.dashboardBgImage != null ? 'Auto 0%' : 'Auto')
                : '${(ctrl.backdropVeilOpacity * 100).round()}%',
            value: ctrl.backdropVeilOpacity < 0
                ? (ctrl.dashboardBgImage != null ? 0.0 : 0.9)
                : ctrl.backdropVeilOpacity.clamp(0.0, 0.95),
            min: 0.0,
            max: 0.95,
            onChanged: ctrl.setBackdropVeilOpacity,
          ),
          _SliderRow(
            label: 'Waves Op',
            valueText: '${(ctrl.backdropWaveOpacity * 100).round()}%',
            value: ctrl.backdropWaveOpacity,
            min: 0.0,
            max: 1.0,
            onChanged: ctrl.setBackdropWaveOpacity,
          ),
          _SliderRow(
            label: 'Curve H',
            valueText:
                '${((ctrl.backdropWaveHeight >= 0 ? ctrl.backdropWaveHeight : ctrl.effectiveDesignTheme.waveHeightRatio) * 100).round()}%',
            value:
                (ctrl.backdropWaveHeight >= 0
                        ? ctrl.backdropWaveHeight
                        : ctrl.effectiveDesignTheme.waveHeightRatio)
                    .clamp(0.02, 0.72),
            min: 0.02,
            max: 0.72,
            onChanged: (v) {
              ctrl.setBackdropWaveHeight(v);
              ctrl.editActiveTheme((cur) => cur.copyWith(waveHeightRatio: v));
            },
          ),
          _SliderRow(
            label: 'Swing',
            valueText:
                '${((ctrl.backdropCurveSwing < 500 ? ctrl.backdropCurveSwing : ctrl.effectiveDesignTheme.curveSwing) * 100).round()}%',
            value:
                (ctrl.backdropCurveSwing < 500
                        ? ctrl.backdropCurveSwing
                        : ctrl.effectiveDesignTheme.curveSwing)
                    .clamp(-0.6, 0.6),
            min: -0.6,
            max: 0.6,
            onChanged: (v) {
              ctrl.setBackdropCurveSwing(v);
              ctrl.editActiveTheme((cur) => cur.copyWith(curveSwing: v));
            },
          ),
          SingleChildScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: _TabChip(
                    key: const ValueKey('backdrop-waves-toggle-btn'),
                    label: ctrl.backdropWavesVisible
                        ? 'Curves: ON'
                        : 'Curves: OFF',
                    active: ctrl.backdropWavesVisible,
                    onTap: ctrl.toggleBackdropWavesVisible,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: _ActionChip(
                    key: const ValueKey('backdrop-split-waves-btn'),
                    label: 'Split Waves → Layers',
                    color: const Color(0xFF0EA5E9),
                    onTap: ctrl.convertBackdropWavesToEditableLayers,
                  ),
                ),
                const Text(
                  'Back Layer ',
                  style: TextStyle(color: Colors.white70, fontSize: 10),
                ),
                for (final sk in const [
                  (StudioShapeKind.wave, '+Wave', 0xFF38BDF8),
                  (StudioShapeKind.ribbon, '+Ribbon', 0xFFA855F7),
                  (StudioShapeKind.sCurveSplit, '+S-Curve', 0xFF22C55E),
                  (StudioShapeKind.rect, '+Stripe', 0xFFF59E0B),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _ActionChip(
                      label: sk.$2,
                      color: Color(sk.$3),
                      onTap: () {
                        final added = ctrl.addShape(sk.$1);
                        ctrl.setShapeZLayer(added.id, -1);
                      },
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: _ActionChip(
                    key: const ValueKey('convert-stripes-shapes-btn'),
                    label: 'Stripes→Shapes',
                    color: const Color(0xFF10B981),
                    onTap: () => ctrl.convertThemeStripesToEditableShapes(),
                  ),
                ),
                _ActionChip(
                  label: 'Draw Curve',
                  color: const Color(0xFFEC4899),
                  onTap: () {
                    final pen = ctrl.addShape(StudioShapeKind.pen);
                    ctrl.setShapeZLayer(pen.id, -1);
                    if (!ctrl.penDrawMode) ctrl.togglePenDrawMode();
                  },
                ),
              ],
            ),
          ),
          if (ctrl.shapes
              .where((s) => s.zLayer < 0 && !s.hidden)
              .isNotEmpty) ...[
            const SizedBox(height: 4),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Select Back ',
                    style: TextStyle(color: Color(0xFF93C5FD), fontSize: 9.5),
                  ),
                  for (final bs in ctrl.shapes.where(
                    (s) => s.zLayer < 0 && !s.hidden,
                  ))
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        label:
                            '${bs.kind.name} (${bs.width.round()}×${bs.height.round()})',
                        active: ctrl.selectedId == bs.id,
                        onTap: () => ctrl.selectElement(bs.id),
                      ),
                    ),
                ],
              ),
            ),
          ],
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                const Text(
                  'Shader ',
                  style: TextStyle(color: Colors.white70, fontSize: 10),
                ),
                for (final m in StudioCanvasShaderMode.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _TabChip(
                      key: ValueKey('global-shader-${m.name}'),
                      label: m.label,
                      active: ctrl.canvasShaderPresetIndex == m.index,
                      onTap: () => ctrl.setCanvasShaderPreset(m.index),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              _HeaderBtn(
                label: 'Set BG Img',
                color: const Color(0xFF38BDF8),
                onTap: () => ctrl.pickDashboardBgImage(),
              ),
              if (ctrl.dashboardBgImage != null)
                _HeaderBtn(
                  label: 'Clear BG Img',
                  color: const Color(0xFFF87171),
                  onTap: ctrl.clearDashboardBgImage,
                ),
              if (ctrl.dashboardBgImage != null)
                Expanded(
                  child: Text(
                    ctrl.dashboardBgImage!.split('/').last,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white38, fontSize: 9),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              _TabChip(
                key: const ValueKey('dashboard-waves-toggle-btn'),
                label: ctrl.backdropWavesVisible ? 'Waves:ON' : 'Waves:OFF',
                active: ctrl.backdropWavesVisible,
                onTap: ctrl.toggleBackdropWavesVisible,
              ),
              _ActionChip(
                key: const ValueKey('dashboard-split-waves-btn'),
                label: 'Waves → Editable Layers',
                color: const Color(0xFFA855F7),
                onTap: () {
                  ctrl.convertBackdropWavesToEditableLayers();
                  ctrl.toggleLayersPanel();
                },
              ),
            ],
          ),
        ],
      );
    }
    switch (_tabIndex) {
      case 1: // Text
        // A container such as `PayKPI` has no rendered string of its own; the
        // visible amount lives on `PayKPI:Val`. Route every Text-tab action to
        // that layer so typing actually changes what the member sees.
        final targetId = ctrl.textTargetFor(id);
        final targetOv = ctrl.overrideFor(targetId);
        // Multi-apply routes each ringed element to ITS text layer.
        final textTargets = <String>{
          for (final t in targets) ctrl.textTargetFor(t),
        };
        const fontGroups = <String, Set<String?>>{
          'Disney/FX': {
            null,
            'MouseMemoirs',
            'BerkshireSwash',
            'CinzelDecorative',
            'Fredoka',
            'Bangers',
            'Righteous',
            'Creepster',
          },
          'Script': {
            null,
            'Pacifico',
            'Lobster',
            'DancingScript',
            'Satisfy',
            'PermanentMarker',
            'ComingSoon',
          },
          'Sans': {
            null,
            'PlusJakartaSans',
            'Poppins',
            'Montserrat',
            'Outfit',
            'Sora',
            'SpaceGrotesk',
            'DMSans',
            'Rubik',
            'Oswald',
            'BebasNeue',
            'SourceSans',
            'NotoSerif',
            'PlayfairDisplay',
            'ChamberiDisplay',
            'NotoSansDevanagari',
            'DroidMono',
          },
          'Google Fonts': {
            'gf:Orbitron',
            'gf:Syne',
            'gf:Chakra Petch',
            'gf:Bricolage Grotesque',
            'gf:Anton',
            'gf:JetBrains Mono',
          },
        };
        final filteredFonts = _fontFilterCategory == 'All'
            ? kStudioFontChoices
            : kStudioFontChoices
                  .where(
                    (f) => (fontGroups[_fontFilterCategory] ?? const {})
                        .contains(f.$1),
                  )
                  .toList();
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Text(
                  'Font ',
                  style: TextStyle(color: Colors.white70, fontSize: 10),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final fc in const [
                          'All',
                          'Google Fonts',
                          'Disney/FX',
                          'Script',
                          'Sans',
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: _TabChip(
                              key: ValueKey('font-cat-$fc'),
                              label: fc,
                              active: _fontFilterCategory == fc,
                              onTap: () =>
                                  setState(() => _fontFilterCategory = fc),
                            ),
                          ),
                        const SizedBox(width: 4),
                        for (final choice in filteredFonts)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: _TabChip(
                              label: choice.$2,
                              active: targetOv.fontFamily == choice.$1,
                              onTap: () {
                                for (final t in textTargets) {
                                  final tov = ctrl.overrideFor(t);
                                  ctrl.updateElement(
                                    t,
                                    choice.$1 == null
                                        ? tov.copyWith(clearFontFamily: true)
                                        : tov.copyWith(fontFamily: choice.$1),
                                  );
                                }
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (targetId != id)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Editing text layer · $targetId',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF93C5FD),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            SizedBox(
              height: 30,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      onChanged: (val) {
                        for (final t in textTargets) {
                          ctrl.updateElement(
                            t,
                            ctrl
                                .overrideFor(t)
                                .copyWith(
                                  textOverride: val.isEmpty ? null : val,
                                  clearTextOverride: val.isEmpty,
                                ),
                          );
                        }
                      },
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Rename / Edit label text...',
                        hintStyle: const TextStyle(
                          color: Colors.white38,
                          fontSize: 10.5,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        filled: true,
                        fillColor: Colors.white10,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Colors.white24),
                        ),
                      ),
                    ),
                  ),
                  if (targetOv.textOverride != null) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      onPressed: () {
                        _textController.clear();
                        for (final t in textTargets) {
                          ctrl.updateElement(
                            t,
                            ctrl
                                .overrideFor(t)
                                .copyWith(clearTextOverride: true),
                          );
                        }
                      },
                      icon: const Icon(Icons.close_rounded, size: 15),
                      color: const Color(0xFFF87171),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 26,
                        minHeight: 26,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 4),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Quick ',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  for (final preset in const [
                    (0xFFFFFFFF, 'White'),
                    (0xFF0F1E3D, 'Navy'),
                    (0xFFF5F4F0, 'Cloud'),
                    (0xFF141126, 'Ink'),
                    (0xFFFACC15, 'Yellow'),
                    (0xFFC4F033, 'Lime'),
                    (0xFFE11D38, 'Berry'),
                    (0xFF65A30D, 'Leaf'),
                    (0xFFA855F7, 'Violet'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        key: ValueKey('text-quick-${preset.$2}'),
                        label: preset.$2,
                        active: targetOv.textColorValue == preset.$1,
                        onTap: () {
                          for (final t in textTargets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(textColorValue: preset.$1),
                            );
                          }
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            _SliderRow(
              label: 'Font Δ',
              valueText: '${targetOv.fontSizeDelta.toStringAsFixed(1)}dp',
              value: targetOv.fontSizeDelta.clamp(-10.0, 48.0),
              min: -10,
              max: 48,
              onChanged: (v) {
                for (final t in textTargets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(fontSizeDelta: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'Track Δ',
              valueText: targetOv.letterSpacingDelta.toStringAsFixed(1),
              value: targetOv.letterSpacingDelta.clamp(-1.5, 8.0),
              min: -1.5,
              max: 8.0,
              onChanged: (v) {
                for (final t in textTargets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(letterSpacingDelta: v),
                  );
                }
              },
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Weight ',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  for (final entry in const [
                    (0, 'Reg'),
                    (1, 'Semi'),
                    (2, 'Bold'),
                    (3, 'Black'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        label: entry.$2,
                        active: targetOv.fontWeightLevel == entry.$1,
                        onTap: () {
                          for (final t in textTargets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(fontWeightLevel: entry.$1),
                            );
                          }
                        },
                      ),
                    ),
                  _TabChip(
                    key: const ValueKey('text-fx-upper'),
                    label: 'UPPER',
                    active: targetOv.textUpper,
                    onTap: () {
                      for (final t in textTargets) {
                        final cur = ctrl.overrideFor(t);
                        ctrl.updateElement(
                          t,
                          cur.copyWith(textUpper: !cur.textUpper),
                        );
                      }
                    },
                  ),
                  const SizedBox(width: 4),
                  _TabChip(
                    key: const ValueKey('text-fx-glow'),
                    label: 'Glow',
                    active: targetOv.textGlow,
                    onTap: () {
                      for (final t in textTargets) {
                        final cur = ctrl.overrideFor(t);
                        ctrl.updateElement(
                          t,
                          cur.copyWith(textGlow: !cur.textGlow),
                        );
                      }
                    },
                  ),
                  const SizedBox(width: 4),
                  _TabChip(
                    key: const ValueKey('text-fx-underline'),
                    label: 'Underline',
                    active: targetOv.textUnderline,
                    onTap: () {
                      for (final t in textTargets) {
                        final cur = ctrl.overrideFor(t);
                        ctrl.updateElement(
                          t,
                          cur.copyWith(textUnderline: !cur.textUnderline),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            _ColorSwatchRow(
              label: 'Txt Clr',
              selected: targetOv.textColorValue,
              onSelect: (c) {
                for (final t in textTargets) {
                  final tov = ctrl.overrideFor(t);
                  ctrl.updateElement(
                    t,
                    c == null
                        ? tov.copyWith(clearTextColor: true)
                        : tov.copyWith(textColorValue: c),
                  );
                }
              },
            ),
            const SizedBox(height: 4),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Txt BG ',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _TabChip(
                      label: 'None',
                      active: targetOv.textBgColorValue == null,
                      onTap: () {
                        for (final t in textTargets) {
                          ctrl.updateElement(
                            t,
                            ctrl
                                .overrideFor(t)
                                .copyWith(clearTextBgColor: true),
                          );
                        }
                      },
                    ),
                  ),
                  for (final bg in const [
                    (0xFFFACC15, 'Yellow'),
                    (0xFFC4F033, 'Lime'),
                    (0xFFE11D38, 'Berry'),
                    (0xFF28184B, 'Indigo'),
                    (0xFF65A30D, 'Leaf'),
                    (0xE6FFFFFF, 'Glass'),
                    (0xB30F172A, 'Dark'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        key: ValueKey('text-bg-${bg.$2}'),
                        label: bg.$2,
                        active: targetOv.textBgColorValue == bg.$1,
                        onTap: () {
                          for (final t in textTargets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(textBgColorValue: bg.$1),
                            );
                          }
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Canva FX ',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  for (final fx in const [
                    (0, 'None'),
                    (1, 'Shadow'),
                    (2, 'Lift'),
                    (3, 'Hollow'),
                    (4, 'Splice'),
                    (5, 'Echo'),
                    (6, 'Glitch'),
                    (7, 'Neon'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        key: ValueKey('text-fx-style-${fx.$1}'),
                        label: fx.$2,
                        active: targetOv.textFxStyle == fx.$1,
                        onTap: () {
                          for (final t in textTargets) {
                            ctrl.updateElement(
                              t,
                              ctrl.overrideFor(t).copyWith(textFxStyle: fx.$1),
                            );
                          }
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            _ColorSwatchRow(
              label: 'TxtGrad2',
              selected: targetOv.textGradientValue,
              onSelect: (c) {
                for (final t in textTargets) {
                  final tov = ctrl.overrideFor(t);
                  ctrl.updateElement(
                    t,
                    c == null
                        ? tov.copyWith(clearTextGradient: true)
                        : tov.copyWith(textGradientValue: c),
                  );
                }
              },
            ),
            const SizedBox(height: 4),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'TxtAnim ',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  for (final entry in DebugAnimType.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        key: ValueKey('text-anim-${entry.name}'),
                        label: entry == DebugAnimType.none
                            ? 'None'
                            : entry.name,
                        active: targetOv.animType == entry,
                        onTap: () {
                          for (final t in textTargets) {
                            ctrl.updateElement(
                              t,
                              ctrl.overrideFor(t).copyWith(animType: entry),
                            );
                          }
                        },
                      ),
                    ),
                ],
              ),
            ),
            _SliderRow(
              label: 'Anim Spd',
              valueText: '${targetOv.animSpeed.toStringAsFixed(2)}x',
              value: targetOv.animSpeed.clamp(0.25, 3.0),
              min: 0.25,
              max: 3.0,
              onChanged: (v) {
                for (final t in textTargets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(animSpeed: v),
                  );
                }
              },
            ),
          ],
        );
      case 2: // Box / Border / BG / Clip
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Surface ',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _TabChip(
                      label: 'No Fill',
                      active: ov.bgColorValue == 0x00000000,
                      onTap: () {
                        final isNoFill = ov.bgColorValue == 0x00000000;
                        for (final t in targets) {
                          ctrl.updateElement(
                            t,
                            ctrl
                                .overrideFor(t)
                                .copyWith(
                                  bgColorValue: isNoFill ? null : 0x00000000,
                                  clearBgColor: isNoFill,
                                  clearBgGradient: true,
                                  bgStrength: isNoFill ? 1.0 : 0.0,
                                ),
                          );
                        }
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _ActionChip(
                      label: 'Change BG Img',
                      color: const Color(0xFF22C55E),
                      onTap: () => ctrl.pickAndUploadImage(asBackground: true),
                    ),
                  ),
                  for (final preset in const [
                    ('Glass', 0xFFFFFFFF, 0xFFEFF6FF, 0xFF93C5FD, 14.0, true),
                    ('Clay', 0xFFECF0F3, 0xFFDDE5EE, 0xFFFFFFFF, 16.0, true),
                    ('Neon', 0xFF1E293B, 0xFF0F172A, 0xFF8FD400, 14.0, false),
                    ('Berry', 0xFF4A1862, 0xFF2A0C38, 0xFFD4A373, 16.0, false),
                    ('Ruby', 0xFF9F1239, 0xFF7F1D1D, 0xFFFDA4AF, 16.0, false),
                    ('Gold', 0xFFFFEA47, 0xFFF59E0B, 0xFFFFFBEB, 14.0, false),
                    (
                      'Emerald',
                      0xFF0A8F4A,
                      0xFF065F33,
                      0xFF00E676,
                      14.0,
                      false,
                    ),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        label: preset.$1,
                        active: ov.bgColorValue == preset.$2,
                        onTap: () {
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(
                                    bgColorValue: preset.$2,
                                    bgGradientValue: preset.$3,
                                    borderColorValue: preset.$4,
                                    borderWidth: 1.4,
                                    borderRadius: preset.$5,
                                    bgStrength: 1.0,
                                    neumorph: preset.$6,
                                  ),
                            );
                          }
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 5),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Liquid Kits ',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  for (final recipe in kLiquidGlassSurfaceRecipes)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: InkWell(
                        key: ValueKey('liquid-recipe-${recipe.label}'),
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(
                                    bgColorValue: recipe.topColor,
                                    bgGradientValue: recipe.bottomColor,
                                    clearBgGradientMid: true,
                                    borderColorValue: recipe.borderColor,
                                    borderWidth: 1.3,
                                    shadowColorValue: recipe.shadowColor,
                                    secondaryShadowColorValue:
                                        recipe.shadowColor,
                                    shadowBlur: 18.0,
                                    frostBlur: recipe.frostBlur,
                                    cornerFlares: recipe.cornerFlares,
                                    mosaicTiles: recipe.mosaicTiles,
                                    rTL: recipe.rTL,
                                    rTR: recipe.rTR,
                                    rBR: recipe.rBR,
                                    rBL: recipe.rBL,
                                    bgStrength: 1.0,
                                  ),
                            );
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Color(recipe.topColor),
                                Color(recipe.bottomColor),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.72),
                              width: 1.0,
                            ),
                          ),
                          child: Text(
                            recipe.label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              shadows: [
                                Shadow(color: Colors.black54, blurRadius: 4),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Ref Visuals (9) · Tap image',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Color(0xFF7DD3FC),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                _ActionChip(
                  key: const ValueKey('boxbg-open-refkits-btn'),
                  label: 'Sub-Studio',
                  color: const Color(0xFF38BDF8),
                  onTap: ctrl.toggleRefKitsPanel,
                ),
              ],
            ),
            const SizedBox(height: 4),
            StudioRefKitsVisualStrip(ctrl: ctrl, compact: true),
            const SizedBox(height: 5),
            _buildInlineAssetStrip(ctrl, id, targets, asBackground: true),
            const SizedBox(height: 5),
            _buildTokenSection(ctrl),
            const SizedBox(height: 4),
            _ColorSwatchRow(
              label: 'BG Tint',
              selected: ov.bgColorValue,
              onSelect: (c) {
                for (final t in targets) {
                  final tov = ctrl.overrideFor(t);
                  ctrl.updateElement(
                    t,
                    c == null
                        ? tov.copyWith(clearBgColor: true)
                        : tov.copyWith(bgColorValue: c),
                  );
                }
              },
              onSelectGradient: (top, bot) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl
                        .overrideFor(t)
                        .copyWith(
                          bgColorValue: top,
                          bgGradientValue: bot,
                          bgStrength: 1.0,
                        ),
                  );
                }
              },
            ),
            const SizedBox(height: 4),
            // Owner b66: second gradient stop — BG Tint (top) + BG2
            // (bottom) paints a per-component vertical gradient.
            _ColorSwatchRow(
              label: 'BG2',
              selected: ov.bgGradientValue,
              onSelect: (c) {
                for (final t in targets) {
                  final tov = ctrl.overrideFor(t);
                  ctrl.updateElement(
                    t,
                    c == null
                        ? tov.copyWith(clearBgGradient: true)
                        : tov.copyWith(bgGradientValue: c),
                  );
                }
              },
            ),
            const SizedBox(height: 4),
            _ColorSwatchRow(
              label: 'BG Mid',
              selected: ov.bgGradientMidValue,
              onSelect: (c) {
                for (final t in targets) {
                  final tov = ctrl.overrideFor(t);
                  ctrl.updateElement(
                    t,
                    c == null
                        ? tov.copyWith(clearBgGradientMid: true)
                        : tov.copyWith(bgGradientMidValue: c),
                  );
                }
              },
            ),
            const SizedBox(height: 4),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Grad ',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  for (final g in const [
                    (0, 'Linear'),
                    (1, 'Radial'),
                    (2, 'Sweep'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        key: ValueKey('grad-type-${g.$1}'),
                        label: g.$2,
                        active: ov.bgGradientType == g.$1,
                        onTap: () {
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(bgGradientType: g.$1),
                            );
                          }
                        },
                      ),
                    ),
                ],
              ),
            ),
            _SliderRow(
              label: 'Angle',
              valueText: '${ov.bgGradientAngleDeg.round()}°',
              value: ov.bgGradientAngleDeg,
              min: 0,
              max: 360,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(bgGradientAngleDeg: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'BG Str',
              valueText:
                  '${((ov.bgStrength ?? 0.6) * 100).toStringAsFixed(0)}%',
              value: ov.bgStrength ?? 0.6,
              min: 0.0,
              max: 1.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(bgStrength: v),
                  );
                }
              },
            ),
            Row(
              children: [
                const Text(
                  'BG Mode ',
                  style: TextStyle(color: Colors.white70, fontSize: 10),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: _TabChip(
                    label: 'Behind',
                    active: !ov.bgWash,
                    onTap: () {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(bgWash: false),
                        );
                      }
                    },
                  ),
                ),
                _TabChip(
                  label: 'Wash',
                  active: ov.bgWash,
                  onTap: () {
                    for (final t in targets) {
                      ctrl.updateElement(
                        t,
                        ctrl.overrideFor(t).copyWith(bgWash: true),
                      );
                    }
                  },
                ),
              ],
            ),
            Row(
              children: [
                const Text(
                  'Board BG ',
                  style: TextStyle(color: Colors.white54, fontSize: 9.5),
                ),
                _TabChip(
                  label: '→ Canvas',
                  active: false,
                  onTap: () {
                    if (ov.bgColorValue != null) {
                      ctrl.setDashboardBgColor(ov.bgColorValue);
                    }
                    if (ov.bgGradientValue != null) {
                      ctrl.setDashboardBgGradient(ov.bgGradientValue);
                    }
                  },
                ),
              ],
            ),
            _SliderRow(
              label: 'Border',
              valueText: '${(ov.borderWidth ?? 1.2).toStringAsFixed(1)}dp',
              value: ov.borderWidth ?? 1.2,
              min: 0.0,
              max: 6.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(borderWidth: v),
                  );
                }
              },
            ),
            // Owner b75: per-side border widths — har side ko kam
            // ya zyada kar sakte ho bina baaki sides ko chhede.
            _SliderRow(
              label: 'B.Top',
              valueText:
                  '${(ov.borderTop ?? ov.borderWidth ?? 0).toStringAsFixed(1)}dp',
              value: ov.borderTop ?? ov.borderWidth ?? 0.0,
              min: 0.0,
              max: 12.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(borderTop: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'B.Right',
              valueText:
                  '${(ov.borderRight ?? ov.borderWidth ?? 0).toStringAsFixed(1)}dp',
              value: ov.borderRight ?? ov.borderWidth ?? 0.0,
              min: 0.0,
              max: 12.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(borderRight: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'B.Bottom',
              valueText:
                  '${(ov.borderBottom ?? ov.borderWidth ?? 0).toStringAsFixed(1)}dp',
              value: ov.borderBottom ?? ov.borderWidth ?? 0.0,
              min: 0.0,
              max: 12.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(borderBottom: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'B.Left',
              valueText:
                  '${(ov.borderLeft ?? ov.borderWidth ?? 0).toStringAsFixed(1)}dp',
              value: ov.borderLeft ?? ov.borderWidth ?? 0.0,
              min: 0.0,
              max: 12.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(borderLeft: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'Radius',
              valueText: '${(ov.borderRadius ?? 14.0).toStringAsFixed(0)}dp',
              value: ov.borderRadius ?? 14.0,
              min: 0.0,
              max: 36.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(borderRadius: v),
                  );
                }
              },
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Corner ',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  for (final rPreset in const [
                    (0.0, 'Sharp 0'),
                    (8.0, 'Soft 8'),
                    (14.0, 'Card 14'),
                    (22.0, 'Pill 22'),
                    (99.0, 'Cap 99'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        label: rPreset.$2,
                        active:
                            (ov.borderRadius ?? 14.0).round() ==
                            rPreset.$1.round(),
                        onTap: () {
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(borderRadius: rPreset.$1),
                            );
                          }
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Asym ',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _TabChip(
                      key: const ValueKey('boxbg-corner-leaf'),
                      label: 'Leaf 26/2',
                      active: ov.rTL == 26.0 && ov.rTR == 2.0,
                      onTap: () {
                        for (final t in targets) {
                          ctrl.updateElement(
                            t,
                            ctrl
                                .overrideFor(t)
                                .copyWith(
                                  rTL: 26.0,
                                  rTR: 2.0,
                                  rBR: 26.0,
                                  rBL: 2.0,
                                ),
                          );
                        }
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _TabChip(
                      key: const ValueKey('boxbg-corner-mirror'),
                      label: 'Mirror 2/26',
                      active: ov.rTL == 2.0 && ov.rTR == 26.0,
                      onTap: () {
                        for (final t in targets) {
                          ctrl.updateElement(
                            t,
                            ctrl
                                .overrideFor(t)
                                .copyWith(
                                  rTL: 2.0,
                                  rTR: 26.0,
                                  rBR: 2.0,
                                  rBL: 26.0,
                                ),
                          );
                        }
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _TabChip(
                      key: const ValueKey('boxbg-corner-top-pill'),
                      label: 'Top Pill',
                      active: ov.rTL == 28.0 && ov.rBR == 8.0,
                      onTap: () {
                        for (final t in targets) {
                          ctrl.updateElement(
                            t,
                            ctrl
                                .overrideFor(t)
                                .copyWith(
                                  rTL: 28.0,
                                  rTR: 28.0,
                                  rBR: 8.0,
                                  rBL: 8.0,
                                ),
                          );
                        }
                      },
                    ),
                  ),
                  _TabChip(
                    key: const ValueKey('boxbg-corner-uniform'),
                    label: 'Uniform',
                    active: ov.rTL == null && ov.rTR == null,
                    onTap: () {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(clearCornerRadii: true),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
            _SliderRow(
              label: 'TL Rad',
              valueText: '${(ov.rTL ?? ov.borderRadius ?? 14.0).round()}',
              value: ov.rTL ?? ov.borderRadius ?? 14.0,
              min: 0.0,
              max: 36.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(rTL: v));
                }
              },
            ),
            _SliderRow(
              label: 'TR Rad',
              valueText: '${(ov.rTR ?? ov.borderRadius ?? 14.0).round()}',
              value: ov.rTR ?? ov.borderRadius ?? 14.0,
              min: 0.0,
              max: 36.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(rTR: v));
                }
              },
            ),
            const SizedBox(height: 4),
            _SliderRow(
              label: 'Opacity',
              valueText: ov.opacity.toStringAsFixed(2),
              value: ov.opacity,
              min: 0.1,
              max: 1.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(opacity: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'Shadow',
              valueText: '${ov.shadowBlur.toStringAsFixed(0)}dp',
              value: ov.shadowBlur,
              min: 0.0,
              max: 24.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(shadowBlur: v),
                  );
                }
              },
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Style ',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _TabChip(
                      label: 'Neumorph',
                      active: ov.neumorph,
                      onTap: () {
                        for (final t in targets) {
                          final tov = ctrl.overrideFor(t);
                          ctrl.updateElement(
                            t,
                            tov.copyWith(neumorph: !tov.neumorph),
                          );
                        }
                      },
                    ),
                  ),
                  for (final fx in const [
                    (1, 'GlassFX'),
                    (2, 'GlowRim'),
                    (3, 'Neu3D'),
                    (4, 'Shimmer'),
                    (5, 'Pulse'),
                    (6, 'Ripple'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        key: ValueKey('boxbg-fx-${fx.$1}'),
                        label: fx.$2,
                        active: ov.fxPreset == fx.$1,
                        onTap: () {
                          final next = ov.fxPreset == fx.$1 ? 0 : fx.$1;
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl.overrideFor(t).copyWith(fxPreset: next),
                            );
                          }
                        },
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _TabChip(
                      key: const ValueKey('boxbg-corner-flares-btn'),
                      label: 'Corner Flares ✨',
                      active: ov.cornerFlares,
                      onTap: () {
                        for (final t in targets) {
                          final cur = ctrl.overrideFor(t);
                          ctrl.updateElement(
                            t,
                            cur.copyWith(cornerFlares: !cur.cornerFlares),
                          );
                        }
                      },
                    ),
                  ),
                  _TabChip(
                    key: const ValueKey('boxbg-mosaic-tiles-btn'),
                    label: '5x5 Mosaic',
                    active: ov.mosaicTiles,
                    onTap: () {
                      for (final t in targets) {
                        final cur = ctrl.overrideFor(t);
                        ctrl.updateElement(
                          t,
                          cur.copyWith(mosaicTiles: !cur.mosaicTiles),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
            _SliderRow(
              label: 'Blur',
              valueText: '${ov.blur.toStringAsFixed(1)}dp',
              value: ov.blur,
              min: 0.0,
              max: 12.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(blur: v));
                }
              },
            ),
            _SliderRow(
              label: 'Box Op',
              valueText: '${(ov.opacity * 100).round()}%',
              value: ov.opacity.clamp(0.15, 1.0),
              min: 0.15,
              max: 1.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(opacity: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'ShdwBlur',
              valueText: '${ov.shadowBlur.round()}dp',
              value: ov.shadowBlur.clamp(0.0, 40.0),
              min: 0.0,
              max: 40.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(shadowBlur: v),
                  );
                }
              },
            ),
            _ColorSwatchRow(
              label: 'ShdwClr',
              selected: ov.shadowColorValue,
              onSelect: (c) {
                for (final t in targets) {
                  final tov = ctrl.overrideFor(t);
                  ctrl.updateElement(
                    t,
                    c == null
                        ? tov.copyWith(clearShadowColor: true)
                        : tov.copyWith(shadowColorValue: c),
                  );
                }
              },
            ),
            _ColorSwatchRow(
              label: 'MirrorGlow',
              selected: ov.secondaryShadowColorValue,
              onSelect: (c) {
                for (final t in targets) {
                  final tov = ctrl.overrideFor(t);
                  ctrl.updateElement(
                    t,
                    c == null
                        ? tov.copyWith(clearSecondaryShadowColor: true)
                        : tov.copyWith(secondaryShadowColorValue: c),
                  );
                }
              },
            ),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _TabChip(
                  label: 'Overflow',
                  active: ov.clipContent != true,
                  onTap: () => ctrl.setSyncedClipContent(targets, false),
                ),
                _TabChip(
                  label: 'Clip Inside',
                  active: ov.clipContent == true,
                  onTap: () => ctrl.setSyncedClipContent(targets, true),
                ),
                for (final edge in const [
                  ('T', 'top'),
                  ('R', 'right'),
                  ('B', 'bottom'),
                  ('L', 'left'),
                ])
                  _TabChip(
                    key: ValueKey('box-edge-clip-${edge.$2}'),
                    label:
                        '${edge.$1}${ov.effectiveEdgeClip(true, edge.$2) ? "✓" : "↗"}',
                    active: !ov.effectiveEdgeClip(true, edge.$2),
                    onTap: () {
                      final cur = ov.effectiveEdgeClip(true, edge.$2);
                      ctrl.setPerEdgeClip(
                        targets,
                        top: edge.$2 == 'top' ? !cur : null,
                        right: edge.$2 == 'right' ? !cur : null,
                        bottom: edge.$2 == 'bottom' ? !cur : null,
                        left: edge.$2 == 'left' ? !cur : null,
                      );
                    },
                  ),
                _TabChip(
                  key: const ValueKey('box-fx-underline'),
                  label: 'Underline',
                  active: ov.textUnderline,
                  onTap: () {
                    for (final t in targets) {
                      final cur = ctrl.overrideFor(t);
                      ctrl.updateElement(
                        t,
                        cur.copyWith(textUnderline: !cur.textUnderline),
                      );
                    }
                  },
                ),
                _TabChip(
                  label: 'Behind BG',
                  active: ov.zLayer < 0,
                  onTap: () {
                    for (final t in targets) {
                      ctrl.setZLayer(t, -1);
                    }
                  },
                ),
                _TabChip(
                  label: 'Front',
                  active: ov.zLayer > 0,
                  onTap: () {
                    for (final t in targets) {
                      ctrl.setZLayer(t, 1);
                    }
                  },
                ),
                _ActionChip(
                  label: 'Front+Ovfl',
                  color: const Color(0xFFF59E0B),
                  onTap: () => ctrl.promoteFrontOverflow(targets),
                ),
                _ActionChip(
                  label: 'Behind+Clip',
                  color: const Color(0xFF94A3B8),
                  onTap: () => ctrl.demoteBehindClip(targets),
                ),
                _ActionChip(
                  label: 'Set BG Img',
                  color: const Color(0xFF22C55E),
                  onTap: () => ctrl.pickAndUploadImage(asBackground: true),
                ),
                if (ov.bgImageSource != null)
                  _ActionChip(
                    label: 'Clear BG Img',
                    color: const Color(0xFFF87171),
                    onTap: () {
                      for (final t in targets) {
                        ctrl.removeBgImageFromElement(t);
                      }
                    },
                  ),
              ],
            ),
            // Owner b84: missing options aapne maange the — ab har
            // component ke background image ke liye Fit + Opacity bhi
            // type karke set hote hain (asli background, overlay nahi).
            if (ov.bgImageSource != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Text(
                    'BG Fit ',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  for (final entry in const [
                    (0, 'Cov'),
                    (1, 'Con'),
                    (2, 'Str'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        label: entry.$2,
                        active: ov.bgImageFit == entry.$1,
                        onTap: () {
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(bgImageFit: entry.$1),
                            );
                          }
                        },
                      ),
                    ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _TabChip(
                    label: 'BG Inside',
                    active: ov.bgInside,
                    onTap: () {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(bgInside: true),
                        );
                      }
                    },
                  ),
                  _TabChip(
                    label: 'BG Overflow',
                    active: !ov.bgInside,
                    onTap: () {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(bgInside: false),
                        );
                      }
                    },
                  ),
                  _ActionChip(
                    label: '+ Add Layer',
                    color: const Color(0xFF22C55E),
                    onTap: () => ctrl.openAssetsForNewLayer(aboveContent: true),
                  ),
                  _ActionChip(
                    label: 'Img FX',
                    color: const Color(0xFF38BDF8),
                    onTap: () {
                      ctrl.selectLayerId('__bg__');
                      setState(() => _tabIndex = 4);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 4),
              _buildBgFxForTargets(ctrl, ov, targets),
            ],
            const SizedBox(height: 4),
            _ActionChip(
              label: 'Clear All BG',
              color: const Color(0xFFF87171),
              onTap: () {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl
                        .overrideFor(t)
                        .copyWith(
                          clearBgColor: true,
                          clearBgGradient: true,
                          clearBgImageSource: true,
                        ),
                  );
                }
              },
            ),
            const SizedBox(height: 4),
            _ColorSwatchRow(
              label: 'Border',
              selected: ov.borderColorValue,
              onSelect: (c) {
                for (final t in targets) {
                  final tov = ctrl.overrideFor(t);
                  ctrl.updateElement(
                    t,
                    c == null
                        ? tov.copyWith(clearBorderColor: true)
                        : tov.copyWith(borderColorValue: c),
                  );
                }
              },
            ),
          ],
        );
      case 3: // Icon & Clipart Vector Picker
        const iconGroups = <String, List<String>>{
          'Fitness': [
            'dumbbell',
            'flame',
            'bolt',
            'flash',
            'body',
            'weight',
            'nutrition',
            'trophy',
          ],
          'Status': [
            'check',
            'close',
            'crown',
            'star',
            'verified',
            'shield',
            'heart',
            'sparkles',
            'lock',
          ],
          'UI': [
            'clock',
            'wallet',
            'snow',
            'fingerprint',
            'calendar',
            'insights',
            'ruler',
            'goal',
            'tag',
            'bell',
            'person',
            'qr',
            'arrow_up',
            'arrow_down',
            'play',
          ],
        };
        final filteredIcons = _iconFilterCategory == 'All'
            ? kStudioIcons.entries.toList()
            : kStudioIcons.entries
                  .where(
                    (e) => (iconGroups[_iconFilterCategory] ?? const [])
                        .contains(e.key),
                  )
                  .toList();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final cat in const ['All', 'Fitness', 'Status', 'UI'])
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        key: ValueKey('icon-cat-$cat'),
                        label: cat,
                        active: _iconFilterCategory == cat,
                        onTap: () => setState(() => _iconFilterCategory = cat),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 5),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                InkWell(
                  onTap: () {
                    for (final t in targets) {
                      ctrl.updateElement(
                        t,
                        ctrl
                            .overrideFor(t)
                            .copyWith(clearIconName: true, hidden: false),
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: !ov.hidden && ov.iconName == null
                          ? const Color(0xFF06B6D4)
                          : Colors.white10,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Default',
                      style: TextStyle(
                        color: !ov.hidden && ov.iconName == null
                            ? Colors.black
                            : Colors.white70,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                _ActionChip(
                  label: ov.hidden ? 'Show Icon' : 'Remove Icon',
                  color: ov.hidden
                      ? const Color(0xFF22C55E)
                      : const Color(0xFFF87171),
                  onTap: () {
                    for (final t in targets) {
                      final cur = ctrl.overrideFor(t);
                      ctrl.updateElement(
                        t,
                        cur.hidden
                            ? cur.copyWith(hidden: false)
                            : cur.copyWith(hidden: true, clearIconName: true),
                      );
                    }
                  },
                ),
                for (final entry in filteredIcons)
                  InkWell(
                    onTap: () {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl
                              .overrideFor(t)
                              .copyWith(iconName: entry.key, hidden: false),
                        );
                      }
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: !ov.hidden && ov.iconName == entry.key
                            ? const Color(0xFF06B6D4)
                            : Colors.white10,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        entry.value,
                        size: 16,
                        color: !ov.hidden && ov.iconName == entry.key
                            ? Colors.black
                            : Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            _SliderRow(
              label: 'Icon Δ',
              valueText: '${ov.fontSizeDelta.toStringAsFixed(1)}dp',
              value: ov.fontSizeDelta.clamp(-8.0, 24.0),
              min: -8.0,
              max: 24.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(fontSizeDelta: v),
                  );
                }
              },
            ),
            _ColorSwatchRow(
              label: 'IconClr',
              selected: ov.textColorValue,
              onSelect: (c) {
                for (final t in targets) {
                  final cur = ctrl.overrideFor(t);
                  ctrl.updateElement(
                    t,
                    c == null
                        ? cur.copyWith(clearTextColor: true)
                        : cur.copyWith(textColorValue: c),
                  );
                }
              },
            ),
          ],
        );
      case 4: // Image & Animation
        final elSz = ctrl.sizeFor(id);
        final elRatio = elSz != null && elSz.height > 0
            ? (elSz.width / elSz.height).toStringAsFixed(2)
            : '--';
        final elParent = ctrl.componentParentOf(id) ?? 'Root';
        final hasBg = ov.bgImageSource != null && ov.bgImageSource!.isNotEmpty;
        final hasFront =
            (ov.imageSource != null && ov.imageSource!.isNotEmpty) ||
            id.endsWith(':Art') ||
            id.endsWith(':Img') ||
            id == 'Store:HeroImg' ||
            id.contains(':PickArt:') ||
            id.contains(':WeekArt:') ||
            id == 'Portrait' ||
            id == 'PromoGfx';
        final activeSlot = ctrl.resolveActiveImageSlot(id);
        StudioImageLayer? activeLayer;
        for (final l in ov.extraImages) {
          if (l.id == activeSlot) {
            activeLayer = l;
            break;
          }
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white12),
              ),
              child: Text(
                elSz == null
                    ? 'Layer: $elParent · Multi-Image Stack (${ov.extraImages.length} extra)'
                    : '${elSz.width.toStringAsFixed(0)}×${elSz.height.toStringAsFixed(0)} dp · Ratio $elRatio:1 · Layers: ${ov.extraImages.length}',
                style: const TextStyle(
                  color: Color(0xFF93C5FD),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 5),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Slot ',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  if (hasBg || ctrl.isContainerTarget(id))
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        label: hasBg ? 'BG Img*' : 'BG Slot',
                        active: activeSlot == '__bg__',
                        onTap: () => ctrl.selectLayerId('__bg__'),
                      ),
                    ),
                  if (hasFront || !ctrl.isContainerTarget(id))
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        label: hasFront ? 'Front*' : 'Front',
                        active: activeSlot == '__front__',
                        onTap: () => ctrl.selectLayerId('__front__'),
                      ),
                    ),
                  for (var i = 0; i < ov.extraImages.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        label:
                            'L${i + 1} ${ov.extraImages[i].aboveContent ? '↑' : '↓'}',
                        active: activeLayer?.id == ov.extraImages[i].id,
                        onTap: () => ctrl.selectLayerId(ov.extraImages[i].id),
                      ),
                    ),
                  _ActionChip(
                    label: '+ Add Layer',
                    color: const Color(0xFF22C55E),
                    onTap: () => ctrl.openAssetsForNewLayer(aboveContent: true),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 5),
            _SliderRow(
              label: 'Box W×',
              valueText: '${ov.widthScale.toStringAsFixed(2)}x',
              value: ov.widthScale,
              min: 0.25,
              max: 2.5,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(widthScale: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'Box H×',
              valueText: '${ov.heightScale.toStringAsFixed(2)}x',
              value: ov.heightScale,
              min: 0.25,
              max: 2.5,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(heightScale: v),
                  );
                }
              },
            ),
            const SizedBox(height: 4),
            if (activeLayer != null) ...[
              Builder(
                builder: (_) {
                  final layer = activeLayer!;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 5,
                        runSpacing: 4,
                        children: [
                          _TabChip(
                            label: layer.aboveContent
                                ? 'Above Text'
                                : 'Behind Text',
                            active: layer.aboveContent,
                            onTap: () =>
                                ctrl.toggleImageLayerOrder(id, layer.id),
                          ),
                          _TabChip(
                            label: layer.clipInside ? 'Inside' : 'Overflow',
                            active: layer.clipInside,
                            onTap: () => ctrl.updateImageLayer(
                              id,
                              layer.id,
                              layer.copyWith(clipInside: !layer.clipInside),
                            ),
                          ),
                          _TabChip(
                            label: layer.hidden ? 'Show Layer' : 'Hide Layer',
                            active: layer.hidden,
                            onTap: () => ctrl.updateImageLayer(
                              id,
                              layer.id,
                              layer.copyWith(hidden: !layer.hidden),
                            ),
                          ),
                          _ActionChip(
                            label: 'Z ↑',
                            color: const Color(0xFF38BDF8),
                            onTap: () =>
                                ctrl.moveImageLayerIndex(id, layer.id, 1),
                          ),
                          _ActionChip(
                            label: 'Z ↓',
                            color: const Color(0xFF64748B),
                            onTap: () =>
                                ctrl.moveImageLayerIndex(id, layer.id, -1),
                          ),
                          _ActionChip(
                            label: 'Delete Layer',
                            color: const Color(0xFFF87171),
                            onTap: () => ctrl.removeImageLayer(id, layer.id),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            const Text(
                              'Fit ',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                              ),
                            ),
                            for (final entry in const [
                              (0, 'Auto'),
                              (1, 'Cover'),
                              (2, 'Contain'),
                              (3, 'Stretch'),
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: _TabChip(
                                  label: entry.$2,
                                  active: layer.fitMode == entry.$1,
                                  onTap: () => ctrl.updateImageLayer(
                                    id,
                                    layer.id,
                                    layer.copyWith(fitMode: entry.$1),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 5),
                      _buildImageSlotFxEditor(
                        scale: layer.scale,
                        dx: layer.dx,
                        dy: layer.dy,
                        opacity: layer.opacity,
                        featherFade: layer.featherFade,
                        blur: layer.blur,
                        cropTop: layer.cropTop,
                        cropBottom: layer.cropBottom,
                        cropLeft: layer.cropLeft,
                        cropRight: layer.cropRight,
                        rotationDeg: layer.rotationDeg,
                        flipH: layer.flipH,
                        flipV: layer.flipV,
                        tintColorValue: layer.tintColorValue,
                        animType: layer.animType,
                        animSpeed: layer.animSpeed,
                        onScale: (v) => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(scale: v),
                        ),
                        onDx: (v) => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(dx: v),
                        ),
                        onDy: (v) => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(dy: v),
                        ),
                        onOpacity: (v) => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(opacity: v),
                        ),
                        onFeatherFade: (v) => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(featherFade: v),
                        ),
                        onBlur: (v) => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(blur: v),
                        ),
                        onCropTop: (v) => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(cropTop: v),
                        ),
                        onCropBottom: (v) => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(cropBottom: v),
                        ),
                        onCropLeft: (v) => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(cropLeft: v),
                        ),
                        onCropRight: (v) => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(cropRight: v),
                        ),
                        onRotation: (v) => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(rotationDeg: v),
                        ),
                        onToggleFlipH: () => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(flipH: !layer.flipH),
                        ),
                        onToggleFlipV: () => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(flipV: !layer.flipV),
                        ),
                        onTint: (c) => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          c == null
                              ? layer.copyWith(clearTint: true)
                              : layer.copyWith(tintColorValue: c),
                        ),
                        onAnimType: (anim) => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(animType: anim),
                        ),
                        onAnimSpeed: (v) => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(animSpeed: v),
                        ),
                        onResetTransform: () => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(
                            dx: 0.0,
                            dy: 0.0,
                            scale: 1.0,
                            opacity: 1.0,
                            blur: 0.0,
                            rotationDeg: 0.0,
                            flipH: false,
                            flipV: false,
                            cropTop: 0.0,
                            cropBottom: 0.0,
                            cropLeft: 0.0,
                            cropRight: 0.0,
                            clearTint: true,
                            featherFade: 0.0,
                            animType: DebugAnimType.none,
                            animSpeed: 1.0,
                          ),
                        ),
                      ),
                      _SliderRow(
                        label: 'L.Border',
                        valueText: '${layer.borderWidth.toStringAsFixed(1)}dp',
                        value: layer.borderWidth,
                        min: 0.0,
                        max: 8.0,
                        onChanged: (v) => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(borderWidth: v),
                        ),
                      ),
                      _SliderRow(
                        label: 'L.Radius',
                        valueText: '${layer.borderRadius.toStringAsFixed(0)}dp',
                        value: layer.borderRadius,
                        min: 0.0,
                        max: 36.0,
                        onChanged: (v) => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(borderRadius: v),
                        ),
                      ),
                      _ColorSwatchRow(
                        label: 'L.BdrClr',
                        selected: layer.borderColorValue,
                        onSelect: (c) => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          c == null
                              ? layer.copyWith(clearBorderColor: true)
                              : layer.copyWith(borderColorValue: c),
                        ),
                      ),
                      _SliderRow(
                        label: 'L.Press',
                        valueText: layer.pressScale >= 0.999
                            ? 'off'
                            : '${(layer.pressScale * 100).round()}%',
                        value: layer.pressScale,
                        min: 0.8,
                        max: 1.0,
                        onChanged: (v) => ctrl.updateImageLayer(
                          id,
                          layer.id,
                          layer.copyWith(pressScale: v),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ] else if (activeSlot == '__bg__') ...[
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _TabChip(
                    label: 'BG Inside',
                    active: ov.bgInside,
                    onTap: () {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(bgInside: true),
                        );
                      }
                    },
                  ),
                  _TabChip(
                    label: 'BG Overflow',
                    active: !ov.bgInside,
                    onTap: () {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(bgInside: false),
                        );
                      }
                    },
                  ),
                  _ActionChip(
                    label: 'Upload BG',
                    color: const Color(0xFF22C55E),
                    onTap: () => ctrl.pickAndUploadImage(asBackground: true),
                  ),
                  if (hasBg)
                    _ActionChip(
                      label: 'Clear BG Img',
                      color: const Color(0xFFF87171),
                      onTap: () {
                        for (final t in targets) {
                          ctrl.removeBgImageFromElement(t);
                        }
                      },
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Text(
                    'BG Fit ',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  for (final entry in const [
                    (0, 'Cov'),
                    (1, 'Con'),
                    (2, 'Str'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        label: entry.$2,
                        active: ov.bgImageFit == entry.$1,
                        onTap: () {
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(bgImageFit: entry.$1),
                            );
                          }
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              _buildBgFxForTargets(ctrl, ov, targets),
            ] else ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const Text(
                      'Img Fit ',
                      style: TextStyle(color: Colors.white70, fontSize: 10),
                    ),
                    for (final entry in const [
                      (0, 'Auto'),
                      (1, 'Cover'),
                      (2, 'Contain'),
                      (3, 'Stretch'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: _TabChip(
                          label: entry.$2,
                          active: ov.imgFitMode == entry.$1,
                          onTap: () {
                            for (final t in targets) {
                              ctrl.updateElement(
                                t,
                                ctrl
                                    .overrideFor(t)
                                    .copyWith(imgFitMode: entry.$1),
                              );
                            }
                          },
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _ActionChip(
                    label: 'Upload PNG/ZIP',
                    color: const Color(0xFF22C55E),
                    onTap: () => ctrl.pickAndUploadImage(),
                  ),
                  _ActionChip(
                    label: 'Asset Pack',
                    color: const Color(0xFF38BDF8),
                    onTap: ctrl.toggleAssetsTray,
                  ),
                  _ActionChip(
                    label: ov.hidden ? 'Show Element' : 'Hide Element',
                    color: const Color(0xFFF59E0B),
                    onTap: () {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl
                              .overrideFor(t)
                              .copyWith(hidden: !ctrl.overrideFor(t).hidden),
                        );
                      }
                    },
                  ),
                  _ActionChip(
                    label: 'Remove Img',
                    color: const Color(0xFFF87171),
                    onTap: () => ctrl.removeImageFromElement(id),
                  ),
                  _ActionChip(
                    label: 'Bring Front',
                    color: const Color(0xFF2563EB),
                    onTap: () => ctrl.bringToFront(id),
                  ),
                  _ActionChip(
                    label: 'Send Back',
                    color: const Color(0xFF64748B),
                    onTap: () => ctrl.sendToBack(id),
                  ),
                  _ActionChip(
                    key: const ValueKey('element-open-image-studio'),
                    label: 'Cutout / Edit',
                    color: const Color(0xFF0EA5E9),
                    onTap: () async {
                      final asBg =
                          ov.bgImageSource != null &&
                          ov.bgImageSource!.isNotEmpty;
                      final src = asBg
                          ? ov.bgImageSource!
                          : (ctrl.effectiveImage(id, null) ??
                                'assets/material_pack/inbox/PulseVault/01_member_bodybuilder.webp');
                      await _openStudioImageEditor(
                        context,
                        ctrl,
                        source: src,
                        targetId: id,
                        asBackground: asBg,
                      );
                    },
                  ),
                  _ActionChip(
                    label: 'Remove BG',
                    color: const Color(0xFFA855F7),
                    onTap: () => ctrl.removeBackgroundFromElement(id),
                  ),
                  _ActionChip(
                    label: 'Enhance',
                    color: const Color(0xFF22C55E),
                    onTap: () => ctrl.enhanceImageOnElement(id),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const Text(
                      'Link ',
                      style: TextStyle(color: Colors.white70, fontSize: 10),
                    ),
                    for (final module in const [
                      null,
                      'attendance',
                      'workouts',
                      'payments',
                      'body',
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: _TabChip(
                          label: module ?? 'None',
                          active: ov.tapModule == module,
                          onTap: () => ctrl.updateElement(
                            id,
                            module == null
                                ? ov.copyWith(clearTapModule: true)
                                : ov.copyWith(tapModule: module),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              _buildImageSlotFxEditor(
                scale: ov.imgScale,
                dx: ov.imgDx,
                dy: ov.imgDy,
                opacity: ov.imgOpacity,
                featherFade: ov.imgFeatherFade,
                blur: ov.imgBlur,
                cropTop: ov.cropTop,
                cropBottom: ov.cropBottom,
                cropLeft: ov.cropLeft,
                cropRight: ov.cropRight,
                rotationDeg: ov.imgRotationDeg,
                flipH: ov.imgFlipH,
                flipV: ov.imgFlipV,
                tintColorValue: ov.imgTintColorValue,
                animType: ov.animType,
                animSpeed: ov.animSpeed,
                onScale: (v) {
                  for (final t in targets) {
                    ctrl.updateElement(
                      t,
                      ctrl.overrideFor(t).copyWith(imgScale: v),
                    );
                  }
                },
                onDx: (v) {
                  for (final t in targets) {
                    ctrl.updateElement(
                      t,
                      ctrl.overrideFor(t).copyWith(imgDx: v),
                    );
                  }
                },
                onDy: (v) {
                  for (final t in targets) {
                    ctrl.updateElement(
                      t,
                      ctrl.overrideFor(t).copyWith(imgDy: v),
                    );
                  }
                },
                onOpacity: (v) {
                  for (final t in targets) {
                    ctrl.updateElement(
                      t,
                      ctrl.overrideFor(t).copyWith(imgOpacity: v),
                    );
                  }
                },
                onFeatherFade: (v) {
                  for (final t in targets) {
                    ctrl.updateElement(
                      t,
                      ctrl.overrideFor(t).copyWith(imgFeatherFade: v),
                    );
                  }
                },
                onBlur: (v) {
                  for (final t in targets) {
                    ctrl.updateElement(
                      t,
                      ctrl.overrideFor(t).copyWith(imgBlur: v),
                    );
                  }
                },
                onCropTop: (v) {
                  for (final t in targets) {
                    ctrl.updateElement(
                      t,
                      ctrl.overrideFor(t).copyWith(cropTop: v),
                    );
                  }
                },
                onCropBottom: (v) {
                  for (final t in targets) {
                    ctrl.updateElement(
                      t,
                      ctrl.overrideFor(t).copyWith(cropBottom: v),
                    );
                  }
                },
                onCropLeft: (v) {
                  for (final t in targets) {
                    ctrl.updateElement(
                      t,
                      ctrl.overrideFor(t).copyWith(cropLeft: v),
                    );
                  }
                },
                onCropRight: (v) {
                  for (final t in targets) {
                    ctrl.updateElement(
                      t,
                      ctrl.overrideFor(t).copyWith(cropRight: v),
                    );
                  }
                },
                onRotation: (v) {
                  for (final t in targets) {
                    ctrl.updateElement(
                      t,
                      ctrl.overrideFor(t).copyWith(imgRotationDeg: v),
                    );
                  }
                },
                onToggleFlipH: () {
                  for (final t in targets) {
                    final tov = ctrl.overrideFor(t);
                    ctrl.updateElement(
                      t,
                      tov.copyWith(imgFlipH: !tov.imgFlipH),
                    );
                  }
                },
                onToggleFlipV: () {
                  for (final t in targets) {
                    final tov = ctrl.overrideFor(t);
                    ctrl.updateElement(
                      t,
                      tov.copyWith(imgFlipV: !tov.imgFlipV),
                    );
                  }
                },
                onTint: (c) {
                  for (final t in targets) {
                    final tov = ctrl.overrideFor(t);
                    ctrl.updateElement(
                      t,
                      c == null
                          ? tov.copyWith(clearImgTint: true)
                          : tov.copyWith(imgTintColorValue: c),
                    );
                  }
                },
                onAnimType: (anim) {
                  for (final t in targets) {
                    ctrl.updateElement(
                      t,
                      ctrl.overrideFor(t).copyWith(animType: anim),
                    );
                  }
                },
                onAnimSpeed: (v) {
                  for (final t in targets) {
                    ctrl.updateElement(
                      t,
                      ctrl.overrideFor(t).copyWith(animSpeed: v),
                    );
                  }
                },
                onResetTransform: () {
                  for (final t in targets) {
                    ctrl.updateElement(
                      t,
                      ctrl
                          .overrideFor(t)
                          .copyWith(
                            imgScale: 1.0,
                            imgDx: 0.0,
                            imgDy: 0.0,
                            imgOpacity: 1.0,
                            imgBlur: 0.0,
                            imgRotationDeg: 0.0,
                            imgFlipH: false,
                            imgFlipV: false,
                            cropTop: 0.0,
                            cropBottom: 0.0,
                            cropLeft: 0.0,
                            cropRight: 0.0,
                            clearImgTint: true,
                            imgFeatherFade: 0.0,
                          ),
                    );
                  }
                },
              ),
            ],
            // Canva Adjust & Filters + Video Loop Overlay controls
            const SizedBox(height: 6),
            Container(
              key: const ValueKey('inspector-canva-adjust-section'),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFF38BDF8).withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Canva Adjust & Filters',
                          style: TextStyle(
                            color: Color(0xFF38BDF8),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      _ActionChip(
                        key: const ValueKey('canva-adjust-invert-btn'),
                        label: ov.imgInvert ? 'Invert:ON' : 'Invert',
                        color: ov.imgInvert
                            ? const Color(0xFFEC4899)
                            : const Color(0xFF64748B),
                        onTap: () {
                          for (final t in targets) {
                            final tov = ctrl.overrideFor(t);
                            ctrl.updateElement(
                              t,
                              tov.copyWith(imgInvert: !tov.imgInvert),
                            );
                          }
                        },
                      ),
                      const SizedBox(width: 4),
                      _ActionChip(
                        key: const ValueKey('canva-adjust-reset-btn'),
                        label: 'Reset Adj',
                        color: const Color(0xFFF87171),
                        onTap: () {
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(
                                    imgBrightness: 0.0,
                                    imgContrast: 0.0,
                                    imgSaturation: 0.0,
                                    imgTemperature: 0.0,
                                    imgVignette: 0.0,
                                    imgInvert: false,
                                    clearImgFilterPreset: true,
                                  ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in kCanvaFilterCatalog)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: _TabChip(
                              key: ValueKey(
                                'canva-filter-${f.id ?? "original"}',
                              ),
                              label: f.label,
                              active: ov.imgFilterPreset == f.id,
                              onTap: () {
                                for (final t in targets) {
                                  final tov = ctrl.overrideFor(t);
                                  ctrl.updateElement(
                                    t,
                                    f.id == null
                                        ? tov.copyWith(
                                            clearImgFilterPreset: true,
                                          )
                                        : tov.copyWith(imgFilterPreset: f.id),
                                  );
                                }
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                  _SliderRow(
                    label: 'Temp',
                    valueText: '${(ov.imgTemperature * 100).round()}',
                    value: ov.imgTemperature.clamp(-1.0, 1.0),
                    min: -1.0,
                    max: 1.0,
                    onChanged: (v) {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(imgTemperature: v),
                        );
                      }
                    },
                  ),
                  _SliderRow(
                    label: 'Bright',
                    valueText: '${(ov.imgBrightness * 100).round()}',
                    value: ov.imgBrightness.clamp(-1.0, 1.0),
                    min: -1.0,
                    max: 1.0,
                    onChanged: (v) {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(imgBrightness: v),
                        );
                      }
                    },
                  ),
                  _SliderRow(
                    label: 'Contrast',
                    valueText: '${(ov.imgContrast * 100).round()}',
                    value: ov.imgContrast.clamp(-1.0, 1.0),
                    min: -1.0,
                    max: 1.0,
                    onChanged: (v) {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(imgContrast: v),
                        );
                      }
                    },
                  ),
                  _SliderRow(
                    label: 'Satur',
                    valueText: '${(ov.imgSaturation * 100).round()}',
                    value: ov.imgSaturation.clamp(-1.0, 1.0),
                    min: -1.0,
                    max: 1.0,
                    onChanged: (v) {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(imgSaturation: v),
                        );
                      }
                    },
                  ),
                  _SliderRow(
                    label: 'Vignette',
                    valueText: '${(ov.imgVignette * 100).round()}%',
                    value: ov.imgVignette.clamp(0.0, 1.0),
                    min: 0.0,
                    max: 1.0,
                    onChanged: (v) {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(imgVignette: v),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Container(
              key: const ValueKey('inspector-canva-video-section'),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFFEC4899).withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Video Loop Overlay (On Layer)',
                          style: TextStyle(
                            color: Color(0xFFF472B6),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      _ActionChip(
                        key: const ValueKey('video-clip-inside-btn'),
                        label: ov.videoClipInside ? 'VidClip:IN' : 'VidOvfl:ON',
                        color: ov.videoClipInside
                            ? const Color(0xFF34D399)
                            : const Color(0xFFA855F7),
                        onTap: () {
                          for (final t in targets) {
                            final tov = ctrl.overrideFor(t);
                            ctrl.updateElement(
                              t,
                              tov.copyWith(
                                videoClipInside: !tov.videoClipInside,
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final p in kStudioVideoOverlayPresets)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: _TabChip(
                              key: ValueKey('video-overlay-${p.id ?? "off"}'),
                              label: p.label,
                              active: ov.videoOverlayPreset == p.id,
                              onTap: () {
                                for (final t in targets) {
                                  final tov = ctrl.overrideFor(t);
                                  ctrl.updateElement(
                                    t,
                                    p.id == null
                                        ? tov.copyWith(clearVideoOverlay: true)
                                        : tov.copyWith(
                                            videoOverlayPreset: p.id,
                                          ),
                                  );
                                }
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (ov.videoOverlayPreset != null)
                    _SliderRow(
                      label: 'Vid Alpha',
                      valueText: '${(ov.videoOpacity * 100).round()}%',
                      value: ov.videoOpacity.clamp(0.05, 1.0),
                      min: 0.05,
                      max: 1.0,
                      onChanged: (v) {
                        for (final t in targets) {
                          ctrl.updateElement(
                            t,
                            ctrl.overrideFor(t).copyWith(videoOpacity: v),
                          );
                        }
                      },
                    ),
                ],
              ),
            ),
            // Owner b73: one-tap effect presets (shadow/glow values +
            // entrance animation combos), multi-apply like everything.
            const SizedBox(height: 5),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final ac in const [
                    'All',
                    'Bounce/Pop',
                    '3D/Spin',
                    'Glow/Holo',
                    'Loop',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        key: ValueKey('anim-cat-$ac'),
                        label: ac,
                        active: _animFilterCategory == ac,
                        onTap: () => setState(() => _animFilterCategory = ac),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final a in DebugAnimType.values.where((a) {
                  if (_animFilterCategory == 'All') return true;
                  if (a == DebugAnimType.none) return true;
                  return switch (_animFilterCategory) {
                    'Bounce/Pop' => const {
                      DebugAnimType.popScale,
                      DebugAnimType.springPop,
                      DebugAnimType.elasticBounce,
                      DebugAnimType.heartbeat,
                      DebugAnimType.wobble,
                      DebugAnimType.rubberBand,
                      DebugAnimType.jello,
                      DebugAnimType.tada,
                    }.contains(a),
                    '3D/Spin' => const {
                      DebugAnimType.flip3d,
                      DebugAnimType.flipX,
                      DebugAnimType.rotateSlow,
                      DebugAnimType.orbit,
                      DebugAnimType.spiralIn,
                      DebugAnimType.vortexSpin,
                      DebugAnimType.pendulum,
                      DebugAnimType.levitate,
                    }.contains(a),
                    'Glow/Holo' => const {
                      DebugAnimType.shimmer,
                      DebugAnimType.glow,
                      DebugAnimType.neonFlicker,
                      DebugAnimType.glitchJitter,
                      DebugAnimType.radarPing,
                      DebugAnimType.holoSweep,
                    }.contains(a),
                    _ => const {
                      DebugAnimType.pulse,
                      DebugAnimType.floatY,
                      DebugAnimType.slideX,
                      DebugAnimType.slideUp,
                      DebugAnimType.zoomIn,
                      DebugAnimType.zoomOut,
                      DebugAnimType.fade,
                      DebugAnimType.swing,
                      DebugAnimType.breathe,
                      DebugAnimType.kenBurns,
                      DebugAnimType.cinematicZoom,
                    }.contains(a),
                  };
                }))
                  _TabChip(
                    key: ValueKey('img-anim-${a.name}'),
                    label: a == DebugAnimType.none ? 'None' : a.name,
                    active: ov.animType == a,
                    onTap: () {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(animType: a),
                        );
                      }
                    },
                  ),
                _ActionChip(
                  label: 'Clear FX',
                  color: const Color(0xFF94A3B8),
                  onTap: () {
                    for (final t in targets) {
                      ctrl.updateElement(
                        t,
                        ctrl
                            .overrideFor(t)
                            .copyWith(
                              shadowBlur: 0.0,
                              animType: DebugAnimType.none,
                            ),
                      );
                    }
                  },
                ),
              ],
            ),
            _SliderRow(
              label: 'Press',
              valueText: ov.pressScale >= 0.999
                  ? 'off'
                  : '${(ov.pressScale * 100).toStringAsFixed(0)}%',
              value: ov.pressScale,
              min: 0.8,
              max: 1.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(pressScale: v),
                  );
                }
              },
            ),
            const SizedBox(height: 3),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Curve ',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  for (final c in const [
                    (0, 'Ease'),
                    (1, 'Linear'),
                    (2, 'Bouncy'),
                    (3, 'Snappy'),
                    (4, 'Elastic'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        key: ValueKey('anim-curve-${c.$1}'),
                        label: c.$2,
                        active: ov.motionCurveIndex == c.$1,
                        onTap: () {
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(motionCurveIndex: c.$1),
                            );
                          }
                        },
                      ),
                    ),
                ],
              ),
            ),
            _SliderRow(
              label: 'Delay',
              valueText: '${ov.animDelayMs}ms',
              value: ov.animDelayMs.toDouble().clamp(0, 600),
              min: 0,
              max: 600,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(animDelayMs: v.round()),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'HoverLift',
              valueText: '${ov.hoverLift.toStringAsFixed(1)}dp',
              value: ov.hoverLift.clamp(0.0, 12.0),
              min: 0.0,
              max: 12.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(hoverLift: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'Tilt X',
              valueText: '${ov.tiltXDeg.round()}°',
              value: ov.tiltXDeg.clamp(-24.0, 24.0),
              min: -24.0,
              max: 24.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(tiltXDeg: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'Tilt Y',
              valueText: '${ov.tiltYDeg.round()}°',
              value: ov.tiltYDeg.clamp(-24.0, 24.0),
              min: -24.0,
              max: 24.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(tiltYDeg: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'Rotate',
              valueText: '${ov.rotationDeg.round()}°',
              value: ov.rotationDeg.clamp(-180.0, 180.0),
              min: -180.0,
              max: 180.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(rotationDeg: v),
                  );
                }
              },
            ),
          ],
        );
      case 0: // Move / Size
      default:
        final shape = ctrl.shapeById(id);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Figma Align ',
                    style: TextStyle(
                      color: Color(0xFF93C5FD),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  for (final al in const [
                    ('left', '←L'),
                    ('centerH', '↔C'),
                    ('right', 'R→'),
                    ('top', '↑T'),
                    ('centerV', '↕M'),
                    ('bottom', 'B↓'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _ActionChip(
                        key: ValueKey('figma-align-${al.$1}'),
                        label: al.$2,
                        color: const Color(0xFF38BDF8),
                        onTap: () => ctrl.alignElementToCanvas(targets, al.$1),
                      ),
                    ),
                  _TabChip(
                    key: const ValueKey('figma-snap-grid'),
                    label: ctrl.snapToGrid ? 'Snap 8✓' : 'Snap 8',
                    active: ctrl.snapToGrid,
                    onTap: ctrl.toggleSnapToGrid,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            if (shape != null) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _ActionChip(
                      key: const ValueKey('shape-dup-btn'),
                      label: 'Dup',
                      color: const Color(0xFF38BDF8),
                      onTap: () => ctrl.duplicateShape(shape.id),
                    ),
                    const SizedBox(width: 4),
                    _ActionChip(
                      key: const ValueKey('shape-mirror-x-btn'),
                      label: 'Mirror X↔',
                      color: const Color(0xFFE8C688),
                      onTap: () => ctrl.mirrorShape(shape.id, horizontal: true),
                    ),
                    const SizedBox(width: 4),
                    _ActionChip(
                      key: const ValueKey('shape-mirror-y-btn'),
                      label: 'Mirror Y↕',
                      color: const Color(0xFFC084FC),
                      onTap: () =>
                          ctrl.mirrorShape(shape.id, horizontal: false),
                    ),
                    const SizedBox(width: 4),
                    _ActionChip(
                      key: const ValueKey('shape-up-btn'),
                      label: 'Up',
                      color: const Color(0xFF22C55E),
                      onTap: () =>
                          ctrl.moveShapeInStack(shape.id, forward: true),
                    ),
                    const SizedBox(width: 4),
                    _ActionChip(
                      key: const ValueKey('shape-down-btn'),
                      label: 'Down',
                      color: const Color(0xFF64748B),
                      onTap: () =>
                          ctrl.moveShapeInStack(shape.id, forward: false),
                    ),
                    const SizedBox(width: 4),
                    for (final z in const [
                      (-1, 'Behind Cards'),
                      (0, 'Mid'),
                      (1, 'Front'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: _TabChip(
                          key: ValueKey('shape-z-${z.$1}'),
                          label: z.$2,
                          active: shape.zLayer == z.$1,
                          onTap: () => ctrl.setShapeZLayer(shape.id, z.$1),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              _ColorSwatchRow(
                label: 'Fill',
                selected: shape.fillValue,
                onSelect: (c) {
                  if (c != null) ctrl.updateShape(shape.copyWith(fillValue: c));
                },
              ),
              _ColorSwatchRow(
                label: 'Mid',
                selected: shape.fillMidValue,
                onSelect: (c) => ctrl.updateShape(
                  shape.copyWith(fillMidValue: c, clearMidGradient: c == null),
                ),
              ),
              _ColorSwatchRow(
                label: 'Grad',
                selected: shape.fillGradientValue,
                onSelect: (c) => ctrl.updateShape(
                  shape.copyWith(
                    fillGradientValue: c,
                    clearGradient: c == null,
                  ),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const Text(
                      'Grad Type ',
                      style: TextStyle(color: Colors.white70, fontSize: 10),
                    ),
                    for (final gt in const [
                      (0, 'Linear'),
                      (1, 'Radial'),
                      (2, 'Sweep'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: _TabChip(
                          label: gt.$2,
                          active: shape.gradientType == gt.$1,
                          onTap: () => ctrl.updateShape(
                            shape.copyWith(gradientType: gt.$1),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Row(
                children: [
                  _GradientAngleDial(
                    angleDeg: shape.gradientAngleDeg,
                    startColor: Color(shape.fillValue),
                    endColor: Color(shape.fillGradientValue ?? shape.fillValue),
                    onChanged: (deg) =>
                        ctrl.updateShape(shape.copyWith(gradientAngleDeg: deg)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 4,
                          runSpacing: 3,
                          children: [
                            for (final deg in const [0, 45, 90, 135, 270])
                              _TabChip(
                                label: '$deg°',
                                active:
                                    (shape.gradientAngleDeg - deg).abs() < 2,
                                onTap: () => ctrl.updateShape(
                                  shape.copyWith(
                                    gradientAngleDeg: deg.toDouble(),
                                  ),
                                ),
                              ),
                            _ActionChip(
                              key: const ValueKey('shape-add-grad-stop-btn'),
                              label: '+ Stop',
                              color: const Color(0xFFEC4899),
                              onTap: () =>
                                  ctrl.addGradientStopToShape(shape.id),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (shape.gradientStops.isNotEmpty) ...[
                const SizedBox(height: 4),
                Container(
                  height: 14,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: Colors.white30),
                    gradient: LinearGradient(
                      colors: [
                        for (final st in shape.gradientStops) Color(st.color),
                      ],
                      stops: [for (final st in shape.gradientStops) st.pos],
                    ),
                  ),
                ),
                for (var i = 0; i < shape.gradientStops.length; i++)
                  Row(
                    children: [
                      Text(
                        'S${i + 1}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      InkWell(
                        onTap: () {
                          const cycle = [
                            0xFF18C729,
                            0xFFFEF500,
                            0xFFFF5A00,
                            0xFFA855F7,
                            0xFF00E5FF,
                            0xFFEC4899,
                            0xFFE8C688,
                            0xFFFFFFFF,
                          ];
                          final curIdx = cycle.indexOf(
                            shape.gradientStops[i].color,
                          );
                          final nextCol = cycle[(curIdx + 1) % cycle.length];
                          ctrl.updateGradientStopOnShape(
                            shape.id,
                            i,
                            shape.gradientStops[i].copyWith(color: nextCol),
                          );
                        },
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: Color(shape.gradientStops[i].color),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: Colors.white70),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          value: shape.gradientStops[i].pos.clamp(0.0, 1.0),
                          onChanged: (v) => ctrl.updateGradientStopOnShape(
                            shape.id,
                            i,
                            shape.gradientStops[i].copyWith(pos: v),
                          ),
                        ),
                      ),
                      Text(
                        '${(shape.gradientStops[i].pos * 100).round()}%',
                        style: const TextStyle(
                          color: Color(0xFF7DD3FC),
                          fontSize: 8.5,
                        ),
                      ),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 22,
                          minHeight: 22,
                        ),
                        icon: const Icon(
                          Icons.close,
                          size: 13,
                          color: Color(0xFFF87171),
                        ),
                        onPressed: () =>
                            ctrl.removeGradientStopOnShape(shape.id, i),
                      ),
                    ],
                  ),
              ],
              _SliderRow(
                label: 'Grad Ang',
                valueText: '${shape.gradientAngleDeg.round()}°',
                value: shape.gradientAngleDeg.clamp(-180.0, 360.0),
                min: -180,
                max: 360,
                onChanged: (v) =>
                    ctrl.updateShape(shape.copyWith(gradientAngleDeg: v)),
              ),
              _SliderRow(
                label: 'Rotate',
                valueText: '${shape.rotationDeg.round()}°',
                value: shape.rotationDeg,
                min: -180,
                max: 180,
                onChanged: (v) =>
                    ctrl.updateShape(shape.copyWith(rotationDeg: v)),
              ),
              _SliderRow(
                label: 'Radius',
                valueText: '${shape.cornerRadius.round()}dp',
                value: shape.cornerRadius.clamp(0.0, 60.0),
                min: 0,
                max: 60,
                onChanged: (v) =>
                    ctrl.updateShape(shape.copyWith(cornerRadius: v)),
              ),
              _SliderRow(
                label: 'Opacity',
                valueText: '${(shape.opacity * 100).round()}%',
                value: shape.opacity.clamp(0.05, 1.0),
                min: 0.05,
                max: 1.0,
                onChanged: (v) => ctrl.updateShape(shape.copyWith(opacity: v)),
              ),
              _SliderRow(
                label: 'GlowBlur',
                valueText: '${shape.blurSigma.round()}dp',
                value: shape.blurSigma.clamp(0.0, 48.0),
                min: 0,
                max: 48,
                onChanged: (v) =>
                    ctrl.updateShape(shape.copyWith(blurSigma: v)),
              ),
              _ColorSwatchRow(
                label: 'Stroke',
                selected: shape.strokeWidth > 0 ? shape.strokeValue : null,
                onSelect: (c) => ctrl.updateShape(
                  shape.copyWith(
                    strokeValue: c ?? shape.strokeValue,
                    strokeWidth: c == null
                        ? 0
                        : (shape.strokeWidth == 0 ? 2 : shape.strokeWidth),
                  ),
                ),
              ),
              _SliderRow(
                label: 'Strk W',
                valueText: shape.strokeWidth.toStringAsFixed(1),
                value: shape.strokeWidth,
                min: 0,
                max: 12,
                onChanged: (v) =>
                    ctrl.updateShape(shape.copyWith(strokeWidth: v)),
              ),
              _ColorSwatchRow(
                label: 'StrkGrad',
                selected: shape.strokeGradientValue,
                onSelect: (c) => ctrl.updateShape(
                  shape.copyWith(
                    strokeGradientValue: c,
                    clearStrokeGradient: c == null,
                    strokeWidth: c != null && shape.strokeWidth == 0
                        ? 2.2
                        : shape.strokeWidth,
                  ),
                ),
              ),
              _SliderRow(
                label: 'Rim Glow',
                valueText: '${shape.strokeGlowBlur.round()}dp',
                value: shape.strokeGlowBlur.clamp(0.0, 36.0),
                min: 0,
                max: 36,
                onChanged: (v) =>
                    ctrl.updateShape(shape.copyWith(strokeGlowBlur: v)),
              ),
              _SliderRow(
                label: 'Shd Blur',
                valueText: '${shape.shadowBlur.round()}dp',
                value: shape.shadowBlur.clamp(0.0, 48.0),
                min: 0,
                max: 48,
                onChanged: (v) =>
                    ctrl.updateShape(shape.copyWith(shadowBlur: v)),
              ),
              _SliderRow(
                label: 'Shd Dx',
                valueText: '${shape.shadowDx.round()}dp',
                value: shape.shadowDx.clamp(-32.0, 32.0),
                min: -32,
                max: 32,
                onChanged: (v) => ctrl.updateShape(shape.copyWith(shadowDx: v)),
              ),
              _SliderRow(
                label: 'Shd Dy',
                valueText: '${shape.shadowDy.round()}dp',
                value: shape.shadowDy.clamp(-32.0, 32.0),
                min: -32,
                max: 32,
                onChanged: (v) => ctrl.updateShape(shape.copyWith(shadowDy: v)),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  _ActionChip(
                    key: const ValueKey('shape-add-outer-shadow-btn'),
                    label: '+ Outer Shadow',
                    color: const Color(0xFFFF5A00),
                    onTap: () => ctrl.addShadowToShape(shape.id, inset: false),
                  ),
                  _ActionChip(
                    key: const ValueKey('shape-add-inner-shadow-btn'),
                    label: '+ Inner Glow',
                    color: const Color(0xFF0EA5E9),
                    onTap: () => ctrl.addShadowToShape(shape.id, inset: true),
                  ),
                ],
              ),
              for (var i = 0; i < shape.shadows.length; i++)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text(
                            'Sh${i + 1} ${shape.shadows[i].inset ? "IN" : "OUT"}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: () {
                              const cols = [
                                0xAAFF5A00,
                                0xAAA855F7,
                                0xAA00E5FF,
                                0xAA000000,
                                0x88FFFFFF,
                                0xAAE8C688,
                              ];
                              final idx = cols.indexOf(shape.shadows[i].color);
                              ctrl.updateShadowOnShape(
                                shape.id,
                                i,
                                shape.shadows[i].copyWith(
                                  color: cols[(idx + 1) % cols.length],
                                ),
                              );
                            },
                            child: Container(
                              width: 15,
                              height: 15,
                              decoration: BoxDecoration(
                                color: Color(shape.shadows[i].color),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: Colors.white),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          _TabChip(
                            label: shape.shadows[i].inset ? 'Inset' : 'Outer',
                            active: shape.shadows[i].inset,
                            onTap: () => ctrl.updateShadowOnShape(
                              shape.id,
                              i,
                              shape.shadows[i].copyWith(
                                inset: !shape.shadows[i].inset,
                              ),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 22,
                              minHeight: 22,
                            ),
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 14,
                              color: Color(0xFFF87171),
                            ),
                            onPressed: () =>
                                ctrl.removeShadowOnShape(shape.id, i),
                          ),
                        ],
                      ),
                      _SliderRow(
                        label: 'B${i + 1}',
                        valueText: '${shape.shadows[i].blur.round()}',
                        value: shape.shadows[i].blur.clamp(0.0, 48.0),
                        min: 0,
                        max: 48,
                        onChanged: (v) => ctrl.updateShadowOnShape(
                          shape.id,
                          i,
                          shape.shadows[i].copyWith(blur: v),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 4),
              _SliderRow(
                label: 'Gloss',
                valueText: '${(shape.glossIntensity * 100).round()}%',
                value: shape.glossIntensity.clamp(0.0, 1.0),
                min: 0,
                max: 1,
                onChanged: (v) =>
                    ctrl.updateShape(shape.copyWith(glossIntensity: v)),
              ),
              _SliderRow(
                label: 'Reflect',
                valueText: '${(shape.reflectionOpacity * 100).round()}%',
                value: shape.reflectionOpacity.clamp(0.0, 0.85),
                min: 0,
                max: 0.85,
                onChanged: (v) =>
                    ctrl.updateShape(shape.copyWith(reflectionOpacity: v)),
              ),
              if (shape.reflectionOpacity > 0.02)
                _SliderRow(
                  label: 'Refl H',
                  valueText: '${(shape.reflectionHeight * 100).round()}%',
                  value: shape.reflectionHeight.clamp(0.1, 0.85),
                  min: 0.1,
                  max: 0.85,
                  onChanged: (v) =>
                      ctrl.updateShape(shape.copyWith(reflectionHeight: v)),
                ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  _ActionChip(
                    key: const ValueKey('shape-pick-mask-btn'),
                    label: shape.maskImageSource == null
                        ? 'Clip Mask Image'
                        : 'Swap Mask Img',
                    color: const Color(0xFFA855F7),
                    onTap: () {
                      final pool = <String>[
                        ...ctrl.uploadedImages,
                        ...ctrl.bundledAssets,
                      ];
                      if (pool.isEmpty) return;
                      final idx = shape.maskImageSource == null
                          ? -1
                          : pool.indexOf(shape.maskImageSource!);
                      ctrl.applyMaskImageToShape(
                        shape.id,
                        pool[(idx + 1) % pool.length],
                      );
                    },
                  ),
                  if (shape.maskImageSource != null)
                    _ActionChip(
                      label: 'Clear Mask',
                      color: const Color(0xFFF43F5E),
                      onTap: () => ctrl.clearMaskImageOnShape(shape.id),
                    ),
                ],
              ),
              if (shape.maskImageSource != null) ...[
                _SliderRow(
                  label: 'Mask Z',
                  valueText: '${shape.maskImageScale.toStringAsFixed(2)}x',
                  value: shape.maskImageScale.clamp(0.05, 20.0),
                  min: 0.05,
                  max: 20.0,
                  onChanged: (v) =>
                      ctrl.updateShape(shape.copyWith(maskImageScale: v)),
                ),
                _SliderRow(
                  label: 'Mask X',
                  valueText: '${shape.maskImageDx.round()}',
                  value: shape.maskImageDx.clamp(-120.0, 120.0),
                  min: -120,
                  max: 120,
                  onChanged: (v) =>
                      ctrl.updateShape(shape.copyWith(maskImageDx: v)),
                ),
                _SliderRow(
                  label: 'Mask Y',
                  valueText: '${shape.maskImageDy.round()}',
                  value: shape.maskImageDy.clamp(-120.0, 120.0),
                  min: -120,
                  max: 120,
                  onChanged: (v) =>
                      ctrl.updateShape(shape.copyWith(maskImageDy: v)),
                ),
              ],
              const SizedBox(height: 4),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Metallic Text & Curated Vector Icons',
                  style: TextStyle(
                    color: Color(0xFFF6D99F),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Wrap(
                spacing: 4,
                runSpacing: 3,
                children: [
                  _TabChip(
                    label: 'Gold Grad',
                    active: shape.textGradientStart == 0xFFF6D99F,
                    onTap: () => ctrl.updateShape(
                      shape.copyWith(
                        textGradientStart: 0xFFF6D99F,
                        textGradientMid: 0xFFC89B5B,
                        textGradientEnd: 0xFF8F6331,
                      ),
                    ),
                  ),
                  _TabChip(
                    label: 'Neon Grad',
                    active: shape.textGradientStart == 0xFF00E5FF,
                    onTap: () => ctrl.updateShape(
                      shape.copyWith(
                        textGradientStart: 0xFF00E5FF,
                        textGradientMid: 0xFFA855F7,
                        textGradientEnd: 0xFFEC4899,
                      ),
                    ),
                  ),
                  _TabChip(
                    label: 'CAPS',
                    active: shape.textAllCaps,
                    onTap: () => ctrl.updateShape(
                      shape.copyWith(textAllCaps: !shape.textAllCaps),
                    ),
                  ),
                  _TabChip(
                    label: 'Italic',
                    active: shape.textItalic,
                    onTap: () => ctrl.updateShape(
                      shape.copyWith(textItalic: !shape.textItalic),
                    ),
                  ),
                  if (shape.textGradientStart != null)
                    _ActionChip(
                      label: 'Solid Txt',
                      color: const Color(0xFF64748B),
                      onTap: () => ctrl.updateShape(
                        shape.copyWith(clearTextGradient: true),
                      ),
                    ),
                ],
              ),
              _SliderRow(
                label: 'Txt Shd',
                valueText: '${shape.textShadowBlur.round()}dp',
                value: shape.textShadowBlur.clamp(0.0, 24.0),
                min: 0,
                max: 24,
                onChanged: (v) =>
                    ctrl.updateShape(shape.copyWith(textShadowBlur: v)),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _TabChip(
                      label: 'No Icon',
                      active: shape.iconId == null,
                      onTap: () =>
                          ctrl.updateShape(shape.copyWith(clearIcon: true)),
                    ),
                    const SizedBox(width: 4),
                    for (final ic in kStudioCuratedIcons)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: InkWell(
                          key: ValueKey('shape-icon-${ic.id}'),
                          onTap: () =>
                              ctrl.updateShape(shape.copyWith(iconId: ic.id)),
                          child: Container(
                            width: 26,
                            height: 26,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: shape.iconId == ic.id
                                  ? const Color(
                                      0xFF0EA5E9,
                                    ).withValues(alpha: 0.45)
                                  : Colors.white10,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: shape.iconId == ic.id
                                    ? const Color(0xFF7DD3FC)
                                    : Colors.white24,
                              ),
                            ),
                            child: Icon(ic.icon, size: 14, color: Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (shape.kind == StudioShapeKind.text ||
                  shape.kind == StudioShapeKind.pill ||
                  shape.kind == StudioShapeKind.ribbon ||
                  shape.kind == StudioShapeKind.starburst) ...[
                _SliderRow(
                  label: 'Txt Strk',
                  valueText: shape.textStrokeWidth.toStringAsFixed(1),
                  value: shape.textStrokeWidth.clamp(0.0, 10.0),
                  min: 0,
                  max: 10,
                  onChanged: (v) =>
                      ctrl.updateShape(shape.copyWith(textStrokeWidth: v)),
                ),
                _SliderRow(
                  label: '3D Ext',
                  valueText: '${shape.extrudeDepth.toStringAsFixed(1)}dp',
                  value: shape.extrudeDepth.clamp(0.0, 12.0),
                  min: 0,
                  max: 12,
                  onChanged: (v) =>
                      ctrl.updateShape(shape.copyWith(extrudeDepth: v)),
                ),
              ],
              if (shape.kind == StudioShapeKind.wave ||
                  shape.kind == StudioShapeKind.flowerBlob ||
                  shape.kind == StudioShapeKind.starburst ||
                  shape.kind == StudioShapeKind.rayBurst)
                _SliderRow(
                  label: 'Pts/Wave',
                  valueText: '${shape.pointsCount}',
                  value: shape.pointsCount.toDouble().clamp(4.0, 28.0),
                  min: 4,
                  max: 28,
                  onChanged: (v) =>
                      ctrl.updateShape(shape.copyWith(pointsCount: v.round())),
                ),
              if (shape.kind == StudioShapeKind.ribbon)
                _SliderRow(
                  label: 'Skew°',
                  valueText: '${shape.skewDeg.round()}°',
                  value: shape.skewDeg.clamp(-40.0, 40.0),
                  min: -40,
                  max: 40,
                  onChanged: (v) =>
                      ctrl.updateShape(shape.copyWith(skewDeg: v)),
                ),
              if (shape.kind == StudioShapeKind.polygon)
                _SliderRow(
                  label: 'Sides',
                  valueText: '${shape.sides}',
                  value: shape.sides.toDouble(),
                  min: 3,
                  max: 10,
                  onChanged: (v) =>
                      ctrl.updateShape(shape.copyWith(sides: v.round())),
                ),
              if (shape.kind == StudioShapeKind.pen &&
                  shape.points.isNotEmpty) ...[
                const SizedBox(height: 4),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (var i = 0; i < shape.points.length; i++)
                      _TabChip(
                        label: 'P${i + 1}',
                        active: i == ctrl.penPointIndex,
                        onTap: () => ctrl.selectPenPoint(i),
                      ),
                  ],
                ),
                _SliderRow(
                  label: 'Pt X',
                  valueText:
                      '${(shape.points[ctrl.penPointIndex.clamp(0, shape.points.length - 1)].dx * 100).toStringAsFixed(0)}%',
                  value:
                      shape
                          .points[ctrl.penPointIndex.clamp(
                            0,
                            shape.points.length - 1,
                          )]
                          .dx *
                      100,
                  min: 0,
                  max: 100,
                  onChanged: (v) => ctrl.updatePenPoint(
                    shape.id,
                    ctrl.penPointIndex.clamp(0, shape.points.length - 1),
                    Offset(
                      v / 100,
                      shape
                          .points[ctrl.penPointIndex.clamp(
                            0,
                            shape.points.length - 1,
                          )]
                          .dy,
                    ),
                  ),
                ),
                _SliderRow(
                  label: 'Pt Y',
                  valueText:
                      '${(shape.points[ctrl.penPointIndex.clamp(0, shape.points.length - 1)].dy * 100).toStringAsFixed(0)}%',
                  value:
                      shape
                          .points[ctrl.penPointIndex.clamp(
                            0,
                            shape.points.length - 1,
                          )]
                          .dy *
                      100,
                  min: 0,
                  max: 100,
                  onChanged: (v) => ctrl.updatePenPoint(
                    shape.id,
                    ctrl.penPointIndex.clamp(0, shape.points.length - 1),
                    Offset(
                      shape
                          .points[ctrl.penPointIndex.clamp(
                            0,
                            shape.points.length - 1,
                          )]
                          .dx,
                      v / 100,
                    ),
                  ),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _ActionChip(
                      label: 'Add point',
                      color: const Color(0xFF22C55E),
                      onTap: () => ctrl.addPenPoint(shape.id),
                    ),
                    _ActionChip(
                      label: 'Remove pt',
                      color: const Color(0xFFF87171),
                      onTap: () => ctrl.removePenPoint(
                        shape.id,
                        ctrl.penPointIndex.clamp(0, shape.points.length - 1),
                      ),
                    ),
                    _TabChip(
                      label: shape.penClosed ? 'Closed' : 'Open',
                      active: shape.penClosed,
                      onTap: () =>
                          ctrl.setPenClosed(shape.id, !shape.penClosed),
                    ),
                    _TabChip(
                      key: const ValueKey('pen-smooth-toggle'),
                      label: shape.penSmooth ? 'Bezier Curve' : 'Sharp Lines',
                      active: shape.penSmooth,
                      onTap: () =>
                          ctrl.setPenSmooth(shape.id, !shape.penSmooth),
                    ),
                    _TabChip(
                      key: const ValueKey('pen-draw-canvas-toggle'),
                      label: ctrl.penDrawMode ? 'Draw Canvas ✓' : 'Draw Canvas',
                      active: ctrl.penDrawMode,
                      onTap: ctrl.togglePenDrawMode,
                    ),
                    _ActionChip(
                      label: '+ Clip Asset',
                      color: const Color(0xFFA855F7),
                      onTap: () {
                        ctrl.selectElement(shape.id, openPanel: false);
                        ctrl.openAssetsForNewLayer(aboveContent: true);
                      },
                    ),
                  ],
                ),
              ],
              if (shape.kind == StudioShapeKind.rect ||
                  shape.kind == StudioShapeKind.pill ||
                  shape.kind == StudioShapeKind.glowOrb ||
                  shape.kind == StudioShapeKind.ellipse) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Text(
                      'Glass ',
                      style: TextStyle(color: Colors.white70, fontSize: 10),
                    ),
                    _TabChip(
                      label: shape.glass ? 'On' : 'Off',
                      active: shape.glass,
                      onTap: () =>
                          ctrl.updateShape(shape.copyWith(glass: !shape.glass)),
                    ),
                  ],
                ),
              ],
              if (shape.kind == StudioShapeKind.text ||
                  shape.kind == StudioShapeKind.pill ||
                  shape.kind == StudioShapeKind.ribbon ||
                  shape.kind == StudioShapeKind.starburst) ...[
                const SizedBox(height: 4),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      const Text(
                        'Font ',
                        style: TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                      for (final ff in kStudioFontChoices)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: _TabChip(
                            label: ff.$2,
                            active: shape.fontFamily == ff.$1,
                            onTap: () => ctrl.updateShape(
                              shape.copyWith(
                                fontFamily: ff.$1,
                                clearFontFamily: ff.$1 == null,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 4),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const Text(
                      'Motion ',
                      style: TextStyle(color: Colors.white70, fontSize: 10),
                    ),
                    for (final an in DebugAnimType.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: _TabChip(
                          label: an == DebugAnimType.none ? 'None' : an.name,
                          active: shape.animType == an,
                          onTap: () =>
                              ctrl.updateShape(shape.copyWith(animType: an)),
                        ),
                      ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => ctrl.deleteShape(shape.id),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFF87171),
                    size: 15,
                  ),
                  label: const Text(
                    'Delete shape',
                    style: TextStyle(color: Color(0xFFF87171), fontSize: 11),
                  ),
                ),
              ),
            ],
            _SliderRow(
              label: 'Zoom/Scl',
              valueText: '${ov.scale.toStringAsFixed(2)}x',
              value: ov.scale.clamp(0.05, 4.0),
              min: 0.05,
              max: 4.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(scale: v));
                }
              },
            ),
            Row(
              children: [
                _TabChip(
                  label: ov.rotationDeg.abs() > 0.5 ? 'Rot ON' : 'Rot OFF',
                  active: ov.rotationDeg.abs() > 0.5,
                  onTap: () {
                    for (final t in targets) {
                      final cur = ctrl.overrideFor(t);
                      ctrl.updateElement(
                        t,
                        cur.copyWith(
                          rotationDeg: cur.rotationDeg.abs() > 0.5 ? 0.0 : 12.0,
                        ),
                      );
                    }
                  },
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _SliderRow(
                    label: 'Rotate',
                    valueText: '${ov.rotationDeg.toStringAsFixed(0)}°',
                    value: ov.rotationDeg.clamp(-180.0, 180.0),
                    min: -180.0,
                    max: 180.0,
                    onChanged: (v) {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(rotationDeg: v),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
            _SliderRow(
              label: 'Blur',
              valueText: '${ov.blur.toStringAsFixed(0)}dp',
              value: ov.blur.clamp(0.0, 24.0),
              min: 0.0,
              max: 24.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(blur: v, frostBlur: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'Opacity',
              valueText: '${(ov.opacity * 100).round()}%',
              value: ov.opacity.clamp(0.05, 1.0),
              min: 0.05,
              max: 1.0,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(opacity: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'Move X',
              valueText: '${ov.dx.toStringAsFixed(0)}dp',
              value: ov.dx,
              min: -600,
              max: 600,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(dx: v));
                }
              },
            ),
            _SliderRow(
              label: 'Move Y',
              valueText: '${ov.dy.toStringAsFixed(0)}dp',
              value: ov.dy,
              min: -900,
              max: 900,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(t, ctrl.overrideFor(t).copyWith(dy: v));
                }
              },
            ),
            _SliderRow(
              label: 'Width ×',
              valueText: '${ov.widthScale.toStringAsFixed(2)}x',
              value: ov.widthScale,
              min: 0.05,
              max: 20.0,
              onChanged: (v) {
                for (final t in targets) {
                  // Owner b80: Width × sirf width badalta hai. Pehle
                  // Ratio Lock on hone par height bhi khinchti thi, isliye
                  // "sirf vertically kam karo" kabhi hota hi nahi tha.
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(widthScale: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'Height ×',
              valueText: '${ov.heightScale.toStringAsFixed(2)}x',
              value: ov.heightScale,
              min: 0.05,
              max: 20.0,
              onChanged: (v) {
                for (final t in targets) {
                  // Owner b80: Height × sirf height clip karta hai.
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(heightScale: v),
                  );
                }
              },
            ),
            Row(
              children: [
                const Text(
                  'Anchor ',
                  style: TextStyle(color: Colors.white70, fontSize: 10),
                ),
                for (final entry in const [
                  (-1, 'Left'),
                  (0, 'Centre'),
                  (1, 'Right'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _TabChip(
                      label: entry.$2,
                      active: ov.widthAnchor == entry.$1,
                      onTap: () {
                        for (final t in targets) {
                          ctrl.updateElement(
                            t,
                            ctrl.overrideFor(t).copyWith(widthAnchor: entry.$1),
                          );
                        }
                      },
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Text(
                  'Layer ',
                  style: TextStyle(color: Colors.white70, fontSize: 10),
                ),
                for (final entry in const [
                  (-1, 'Back'),
                  (0, 'Normal'),
                  (1, 'Front'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _TabChip(
                      label: entry.$2,
                      active: ov.zLayer == entry.$1,
                      onTap: () {
                        for (final t in targets) {
                          ctrl.updateElement(
                            t,
                            ctrl.overrideFor(t).copyWith(zLayer: entry.$1),
                          );
                        }
                      },
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _TabChip(
                  label: ctrl.aspectLock ? 'Ratio Locked' : 'Lock Ratio',
                  active: ctrl.aspectLock,
                  onTap: () => ctrl.setAspectLock(!ctrl.aspectLock),
                ),
                _ActionChip(
                  label: 'Reset Size',
                  color: const Color(0xFF38BDF8),
                  onTap: () {
                    for (final t in targets) {
                      ctrl.updateElement(
                        t,
                        ctrl
                            .overrideFor(t)
                            .copyWith(
                              scale: 1.0,
                              widthScale: 1.0,
                              heightScale: 1.0,
                              heightAnchorBottom: false,
                              cropTop: 0.0,
                              cropBottom: 0.0,
                              cropLeft: 0.0,
                              cropRight: 0.0,
                              imgFlipH: false,
                              imgFlipV: false,
                              imgFitMode: 0,
                            ),
                      );
                    }
                  },
                ),
                const Text(
                  'Spacing: step chuno → phir ↑↓←→ dabao (font bada karne ke baad niche/side wala gap yahin se set karo)',
                  style: TextStyle(color: Colors.white54, fontSize: 9.5),
                ),
                _ActionChip(
                  label: 'Centre H',
                  color: const Color(0xFF38BDF8),
                  onTap: () => ctrl.alignToCenter(id, horizontal: true),
                ),
                _ActionChip(
                  label: 'Centre V',
                  color: const Color(0xFF38BDF8),
                  onTap: () => ctrl.alignToCenter(id, horizontal: false),
                ),
                for (final step in const [1.0, 5.0, 10.0])
                  _TabChip(
                    label: '${step.toInt()}dp',
                    active: ctrl.nudgeStep == step,
                    onTap: () => ctrl.setNudgeStep(step),
                  ),
                _ActionChip(
                  label: '←',
                  color: const Color(0xFF94A3B8),
                  onTap: () => ctrl.stepNudge(id, -1, 0),
                ),
                _ActionChip(
                  label: '↑',
                  color: const Color(0xFF94A3B8),
                  onTap: () => ctrl.stepNudge(id, 0, -1),
                ),
                _ActionChip(
                  label: '↓',
                  color: const Color(0xFF94A3B8),
                  onTap: () => ctrl.stepNudge(id, 0, 1),
                ),
                _ActionChip(
                  label: '→',
                  color: const Color(0xFF94A3B8),
                  onTap: () => ctrl.stepNudge(id, 1, 0),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Spline 3D Perspective · Tilt X / Y + 1-Tap 3D Presets',
                style: TextStyle(
                  color: Color(0xFF7DD3FC),
                  fontSize: 9.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            _SliderRow(
              label: '3D Tilt X',
              valueText: '${ov.tiltXDeg.toStringAsFixed(0)}°',
              value: ov.tiltXDeg,
              min: -35,
              max: 35,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(tiltXDeg: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: '3D Tilt Y',
              valueText: '${ov.tiltYDeg.toStringAsFixed(0)}°',
              value: ov.tiltYDeg,
              min: -35,
              max: 35,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(tiltYDeg: v),
                  );
                }
              },
            ),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final preset in const [
                  ('Flat', Color(0xFF64748B)),
                  ('3D Card', Color(0xFF38BDF8)),
                  ('Iso Left', Color(0xFF818CF8)),
                  ('Iso Right', Color(0xFFA855F7)),
                  ('Hero Depth', Color(0xFF10B981)),
                ])
                  _ActionChip(
                    key: ValueKey('spline-3d-${preset.$1}'),
                    label: preset.$1,
                    color: preset.$2,
                    onTap: () => ctrl.apply3DPreset(targets, preset.$1),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text(
                    'Sizing ',
                    style: TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  for (final m in const [
                    (0, 'Auto'),
                    (1, 'Hug'),
                    (2, 'Fill'),
                    (3, 'Fixed'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _TabChip(
                        key: ValueKey('layout-sizing-${m.$1}'),
                        label: m.$2,
                        active: ov.layoutSizing == m.$1,
                        onTap: () {
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl.overrideFor(t).copyWith(layoutSizing: m.$1),
                            );
                          }
                        },
                      ),
                    ),
                ],
              ),
            ),
            _SliderRow(
              label: 'Pad T',
              valueText: '${ov.padTop.round()}dp',
              value: ov.padTop,
              min: 0,
              max: 32,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(padTop: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'Pad R',
              valueText: '${ov.padRight.round()}dp',
              value: ov.padRight,
              min: 0,
              max: 32,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(padRight: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'Pad B',
              valueText: '${ov.padBottom.round()}dp',
              value: ov.padBottom,
              min: 0,
              max: 32,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(padBottom: v),
                  );
                }
              },
            ),
            _SliderRow(
              label: 'Pad L',
              valueText: '${ov.padLeft.round()}dp',
              value: ov.padLeft,
              min: 0,
              max: 32,
              onChanged: (v) {
                for (final t in targets) {
                  ctrl.updateElement(
                    t,
                    ctrl.overrideFor(t).copyWith(padLeft: v),
                  );
                }
              },
            ),
            const SizedBox(height: 6),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Framer Motion + Adobe XD Quick Style Variants',
                style: TextStyle(
                  color: Color(0xFFC4B5FD),
                  fontSize: 9.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final mp in const [
                  ('Spring Pop', Color(0xFF22C55E)),
                  ('Float 3D', Color(0xFF38BDF8)),
                  ('Breathe', Color(0xFFF59E0B)),
                  ('Glow Pulse', Color(0xFFEC4899)),
                  ('Stop Anim', Color(0xFF64748B)),
                ])
                  _ActionChip(
                    key: ValueKey('framer-motion-${mp.$1}'),
                    label: mp.$1,
                    color: mp.$2,
                    onTap: () => ctrl.applyFramerMotionPreset(targets, mp.$1),
                  ),
                for (final sv in const [
                  ('Glass', Color(0xFF0EA5E9)),
                  ('Matte Dark', Color(0xFF334155)),
                  ('Outline', Color(0xFF10B981)),
                  ('Soft 3D', Color(0xFF6366F1)),
                ])
                  _ActionChip(
                    key: ValueKey('xd-variant-${sv.$1}'),
                    label: sv.$1,
                    color: sv.$2,
                    onTap: () => ctrl.applyQuickStyleVariant(targets, sv.$1),
                  ),
                if (shape != null) ...[
                  _ActionChip(
                    label: 'Square 1:1',
                    color: const Color(0xFF38BDF8),
                    onTap: () => ctrl.setShapeSquare(shape.id),
                  ),
                  _ActionChip(
                    label: 'Repeat 3×2',
                    color: const Color(0xFFF59E0B),
                    onTap: () =>
                        ctrl.repeatShapeGrid(shape.id, rows: 3, cols: 2),
                  ),
                  _ActionChip(
                    label: 'Duplicate',
                    color: const Color(0xFF22C55E),
                    onTap: () => ctrl.duplicateShape(shape.id),
                  ),
                  _ActionChip(
                    label: 'Forward',
                    color: const Color(0xFFA78BFA),
                    onTap: () => ctrl.moveShapeInStack(shape.id, forward: true),
                  ),
                  _ActionChip(
                    label: 'Backward',
                    color: const Color(0xFFA78BFA),
                    onTap: () =>
                        ctrl.moveShapeInStack(shape.id, forward: false),
                  ),
                ],
              ],
            ),
          ],
        );
    }
  }

  Widget _buildReferenceThemesStrip(LayoutDebugController ctrl) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Ref Themes ',
              style: TextStyle(color: Colors.white70, fontSize: 10),
            ),
            Expanded(
              child: Text(
                ctrl.activeDesignThemeName ?? 'Custom / Default',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF38BDF8),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (ctrl.activeDesignThemeName != null)
              _HeaderBtn(
                label: 'Reset',
                color: const Color(0xFFF87171),
                onTap: ctrl.resetDesignTheme,
              ),
          ],
        ),
        const SizedBox(height: 3),
        StudioRefKitsVisualStrip(ctrl: ctrl, compact: true),
        const SizedBox(height: 4),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final theme in kAllBuiltinDesignThemes)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: _TabChip(
                    label: theme.name,
                    active: ctrl.activeDesignThemeName == theme.name,
                    onTap: () => ctrl.applyDesignTheme(theme),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGlobalSliders(LayoutDebugController ctrl) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildReferenceThemesStrip(ctrl),
        const SizedBox(height: 5),
        _SliderRow(
          label: 'Glass %',
          valueText: '${(ctrl.panelOpacity * 100).round()}%',
          value: ctrl.panelOpacity,
          min: 0.10,
          max: 0.92,
          onChanged: ctrl.setPanelOpacity,
        ),
        const SizedBox(height: 6),
        _UiUxFeaturesStrip(ctrl: ctrl),
        const SizedBox(height: 5),
        Row(
          children: [
            const Text(
              'Ad Banner ',
              style: TextStyle(color: Colors.white70, fontSize: 10),
            ),
            _TabChip(
              label: ctrl.showBottomPromoBanner ? 'ON (Live)' : 'OFF (Default)',
              active: ctrl.showBottomPromoBanner,
              onTap: ctrl.toggleBottomPromoBanner,
            ),
          ],
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            const Text(
              'Font ',
              style: TextStyle(color: Colors.white70, fontSize: 10),
            ),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final choice in kStudioFontChoices)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: _TabChip(
                          label: choice.$2,
                          active: ctrl.dashboardFontFamily == choice.$1,
                          onTap: () => ctrl.setDashboardFontFamily(choice.$1),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        // Canvas: dashboard-level background the owner restyles without
        // selecting any element — colour sample or a gallery image.
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Canvas',
            style: TextStyle(color: Colors.white70, fontSize: 10),
          ),
        ),
        _ColorSwatchRow(
          label: 'BG',
          selected: ctrl.dashboardBgColor,
          onSelect: ctrl.setDashboardBgColor,
          onSelectGradient: (top, bot) {
            ctrl.setDashboardBgColor(top);
            ctrl.setDashboardBgGradient(bot);
          },
        ),
        _ColorSwatchRow(
          label: 'BG2',
          selected: ctrl.dashboardBgGradient,
          onSelect: ctrl.setDashboardBgGradient,
        ),
        _ColorSwatchRow(
          label: 'Frame',
          selected: ctrl.dashboardFrameColor,
          onSelect: ctrl.setDashboardFrameColor,
        ),
        _CanvasBgFitRow(ctrl: ctrl),
        _SliderRow(
          label: 'BG Op',
          valueText: '${(ctrl.dashboardBgOpacity * 100).round()}%',
          value: ctrl.dashboardBgOpacity,
          min: 0.2,
          max: 1.0,
          onChanged: ctrl.setDashboardBgOpacity,
        ),
        Row(
          children: [
            _HeaderBtn(
              label: 'Set BG Img',
              color: const Color(0xFF38BDF8),
              onTap: () => ctrl.pickDashboardBgImage(),
            ),
            if (ctrl.dashboardBgImage != null)
              _HeaderBtn(
                label: 'Clear BG Img',
                color: const Color(0xFFF87171),
                onTap: ctrl.clearDashboardBgImage,
              ),
            if (ctrl.dashboardBgImage != null)
              Expanded(
                child: Text(
                  ctrl.dashboardBgImage!.split('/').last,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white38, fontSize: 9),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        _SliderRow(
          label: 'Font',
          valueText: '${ctrl.fontScale.toStringAsFixed(2)}x',
          value: ctrl.fontScale,
          min: 0.75,
          max: 1.40,
          onChanged: (v) => ctrl.update(fontScale: v),
        ),
        _SliderRow(
          label: 'Border',
          valueText: '${ctrl.borderWidthDelta.toStringAsFixed(1)}dp',
          value: ctrl.borderWidthDelta,
          min: -1.0,
          max: 3.0,
          onChanged: (v) => ctrl.update(borderWidthDelta: v),
        ),
        _SliderRow(
          label: 'Radius',
          valueText: '${ctrl.radiusDelta.toStringAsFixed(0)}dp',
          value: ctrl.radiusDelta,
          min: -8,
          max: 12,
          onChanged: (v) => ctrl.update(radiusDelta: v),
        ),
        _SliderRow(
          label: 'Strip H',
          valueText: '${ctrl.topStripHeightDelta.toStringAsFixed(0)}dp',
          value: ctrl.topStripHeightDelta,
          min: -10,
          max: 28,
          onChanged: (v) => ctrl.update(topStripHeightDelta: v),
        ),
        _SliderRow(
          label: 'Pay H',
          valueText: '${ctrl.paymentHeightDelta.toStringAsFixed(0)}dp',
          value: ctrl.paymentHeightDelta,
          min: -8,
          max: 20,
          onChanged: (v) => ctrl.update(paymentHeightDelta: v),
        ),
        _SliderRow(
          label: 'KPI H',
          valueText: '${ctrl.kpiHeightDelta.toStringAsFixed(0)}dp',
          value: ctrl.kpiHeightDelta,
          min: -12,
          max: 24,
          onChanged: (v) => ctrl.update(kpiHeightDelta: v),
        ),
        _SliderRow(
          label: 'Rail W',
          valueText: '${ctrl.railWidthDelta.toStringAsFixed(0)}dp',
          value: ctrl.railWidthDelta,
          min: -12,
          max: 24,
          onChanged: (v) => ctrl.update(railWidthDelta: v),
        ),
        _SliderRow(
          label: 'Gfx Size',
          valueText: '${ctrl.graphicScale.toStringAsFixed(2)}x',
          value: ctrl.graphicScale,
          min: 0.70,
          max: 1.60,
          onChanged: (v) => ctrl.update(graphicScale: v),
        ),
        _SliderRow(
          label: 'Gfx X',
          valueText: '${ctrl.graphicOffsetX.toStringAsFixed(0)}dp',
          value: ctrl.graphicOffsetX,
          min: -24,
          max: 24,
          onChanged: (v) => ctrl.update(graphicOffsetX: v),
        ),
        _SliderRow(
          label: 'Gfx Y',
          valueText: '${ctrl.graphicOffsetY.toStringAsFixed(0)}dp',
          value: ctrl.graphicOffsetY,
          min: -24,
          max: 24,
          onChanged: (v) => ctrl.update(graphicOffsetY: v),
        ),
        _SliderRow(
          label: 'Anim',
          valueText: '${ctrl.animSpeed.toStringAsFixed(2)}x',
          value: ctrl.animSpeed,
          min: 0.25,
          max: 3.00,
          onChanged: (v) => ctrl.update(animSpeed: v),
        ),
      ],
    );
  }
}

class _HeaderUndoRedo extends StatelessWidget {
  const _HeaderUndoRedo({required this.ctrl, required this.scope});

  final LayoutDebugController ctrl;
  final String scope;

  @override
  Widget build(BuildContext context) {
    final u = ctrl.undoCount;
    final r = ctrl.redoCount;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _HeaderBtn(
          key: ValueKey('header-undo-$scope'),
          label: u > 0 ? '↶ $u' : '↶',
          color: ctrl.canUndo ? const Color(0xFFFBBF24) : Colors.white24,
          onTap: ctrl.canUndo ? ctrl.undo : null,
        ),
        _HeaderBtn(
          key: ValueKey('header-redo-$scope'),
          label: r > 0 ? '↷ $r' : '↷',
          color: ctrl.canRedo ? const Color(0xFF38BDF8) : Colors.white24,
          onTap: ctrl.canRedo ? ctrl.redo : null,
        ),
      ],
    );
  }
}

class _MultiGroupQuickStrip extends StatelessWidget {
  const _MultiGroupQuickStrip({required this.ctrl});

  final LayoutDebugController ctrl;

  static const _groups = <(String, List<String>)>[
    ('4 KPI Cards', ['Attend', 'Workout', 'PayKPI', 'Body']),
    ('4 KPI Values', ['Attend:Val', 'Workout:Val', 'PayKPI:Val', 'Body:Val']),
    (
      '4 KPI Labels',
      ['Attend:Label', 'Workout:Label', 'PayKPI:Label', 'Body:Label'],
    ),
    (
      '4 KPI Trends',
      ['Attend:Trend', 'Workout:Trend', 'PayKPI:Trend', 'Body:Trend'],
    ),
    (
      '4 KPI Offers',
      ['Attend:Offer', 'Workout:Offer', 'PayKPI:Offer', 'Body:Offer'],
    ),
    ('4 KPI Art', ['Attend:Art', 'Workout:Art', 'PayKPI:Art', 'Body:Art']),
    (
      'Pass+Top Texts',
      [
        'CheckIn:Title',
        'CheckIn:Time',
        'Freeze:Title',
        'Freeze:Sub',
        'Freeze:Date',
        'Freeze:Days',
        'Info:Name',
        'PlanPill',
        'StatusPill',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Groups ',
            style: TextStyle(color: Colors.white60, fontSize: 9.5),
          ),
          for (final g in _groups)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: _TabChip(
                label: g.$1,
                active:
                    ctrl.multiSelectedIds.length == g.$2.length &&
                    g.$2.every(ctrl.isMultiSelected),
                onTap: () => ctrl.selectMultiGroup(g.$2),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeaderBtn extends StatelessWidget {
  const _HeaderBtn({
    required this.label,
    required this.color,
    this.onTap,
    this.onLongPress,
    super.key,
  });

  final String label;
  final Color color;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final button = TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        backgroundColor: Color.lerp(
          const Color(0xFF0F172A),
          color,
          0.18,
        )!.withValues(alpha: 0.90),
        foregroundColor: Colors.white,
        side: BorderSide(color: color.withValues(alpha: 0.80), width: 0.9),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        minimumSize: const Size(0, 24),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    if (onLongPress == null) return button;
    return GestureDetector(onLongPress: onLongPress, child: button);
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.active,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF06B6D4) : const Color(0xD90F172A),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? const Color(0xFF67E8F9) : Colors.white30,
            width: 0.8,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.black : Colors.white,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    super.key,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = Color.lerp(const Color(0xFF0F172A), color, 0.24)!;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: bg.withValues(alpha: 0.90),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.90)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

/// Owner b78: core colours offered in EVERY picker, independent of the
/// active theme. The old picker only listed the active token set, so a
/// colour like the dashboard green could never be selected after another
/// theme was applied ("green aaj tak select nahi hua").
const kStudioCoreSwatches = <int>[
  0xFFFFFFFF,
  0xFF000000,
  0xFF22C55E,
  0xFF10B981,
  0xFFC6FF32,
  0xFF8B5CF6,
  0xFFA855F7,
  0xFFEF4444,
  0xFFE61D35,
  0xFF3B82F6,
  0xFF38BDF8,
  0xFF14B8A6,
  0xFFF59E0B,
  0xFFFFD84D,
  0xFFEC4899,
  0xFF64748B,
  0xFFE2E8F0,
  0xFF0F172A,
];

/// Fit chips for the dashboard background image (Cover / Contain /
/// Stretch), shared by the background inspector and Global → Canvas.
class _CanvasBgFitRow extends StatelessWidget {
  const _CanvasBgFitRow({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  Widget build(BuildContext context) {
    const labels = ['Cover', 'Contain', 'Stretch'];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          const SizedBox(
            width: 46,
            child: Text(
              'BG Fit',
              style: TextStyle(color: Colors.white70, fontSize: 10),
            ),
          ),
          for (var i = 0; i < labels.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: _TabChip(
                label: labels[i],
                active: ctrl.dashboardBgFit == i,
                onTap: () => ctrl.setDashboardBgFit(i),
              ),
            ),
        ],
      ),
    );
  }
}

Future<void> _openQuickPhotoLab(
  BuildContext context,
  LayoutDebugController ctrl,
) async {
  final sel = ctrl.selectedId;
  String? src;
  var asBg = false;
  if (sel != null) {
    final ov = ctrl.overrideFor(sel);
    if (ov.imageSource != null && ov.imageSource!.isNotEmpty) {
      src = ov.imageSource;
    } else if (ov.bgImageSource != null && ov.bgImageSource!.isNotEmpty) {
      src = ov.bgImageSource;
      asBg = true;
    }
  }
  src ??= ctrl.uploadedImages.isNotEmpty
      ? ctrl.uploadedImages.first
      : 'assets/material_pack/inbox/PulseVault/01_member_bodybuilder.webp';
  await _openStudioImageEditor(
    context,
    ctrl,
    source: src,
    targetId: sel,
    asBackground: asBg,
  );
}

Future<void> _openStudioImageEditor(
  BuildContext context,
  LayoutDebugController ctrl, {
  required String source,
  String? targetId,
  bool asBackground = false,
}) async {
  final decoded = await ctrl.loadImageSourceRgba(source);
  if (decoded == null || !context.mounted) return;
  await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => StudioImageCutoutAndEditSheet(
      initialRgba: decoded.rgba,
      initialWidth: decoded.width,
      initialHeight: decoded.height,
      title: targetId ?? source.split('/').last,
      onSavePng: (png, w, h) async {
        await ctrl.saveEditedPngBytes(
          png,
          applyToId: targetId,
          asBackground: asBackground,
        );
      },
      onSaveWithDestinations:
          (
            png,
            w,
            h, {
            required saveToVault,
            required saveToGallery,
            bool applyToTarget = true,
          }) async {
            final savedPath = await ctrl.saveEditedPngBytes(
              png,
              applyToId: applyToTarget ? targetId : null,
              asBackground: asBackground,
              saveToVault: saveToVault,
              saveToGallery: saveToGallery,
            );
            if (!context.mounted || savedPath == null) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(
                    'PNG ($w×$h HD) saved to Asset Pack'
                    '${saveToVault ? ' + Shared Vault' : ''}'
                    '${saveToGallery ? ' + Gallery' : ''}'
                    '${applyToTarget && targetId != null ? ' & $targetId par apply hua' : ''}!',
                  ),
                  duration: const Duration(milliseconds: 1800),
                ),
              );
          },
      onBatchSavePngs:
          (items, {required saveToVault, required saveToGallery}) async {
            await ctrl.saveBatchCutoutPngs(
              items,
              saveToVault: saveToVault,
              saveToGallery: saveToGallery,
            );
          },
      onApplyGradient: (top, bottom, stops) {
        ctrl.applyGradientToCanvas(top, bottom, stops);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Smart multi-stop BG gradient canvas par apply hua!',
              ),
              duration: Duration(milliseconds: 1600),
            ),
          );
      },
      onPickColor: (argb) {
        ctrl.setLastPickedColor(argb, applyToSelected: false);
      },
      onPickAnotherImage: (dlgCtx) async {
        final pool = <String>[...ctrl.uploadedImages, ...ctrl.bundledAssets];
        if (pool.isEmpty) return null;
        final picked = await showDialog<String>(
          context: dlgCtx,
          builder: (pickerCtx) => Dialog(
            backgroundColor: const Color(0xE61E293B),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFF7DD3FC)),
            ),
            child: SizedBox(
              width: 320,
              height: 400,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Select Image (Asset Pack / Vault)',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.of(pickerCtx).pop(),
                          child: const Icon(
                            Icons.close,
                            color: Colors.white70,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: () async {
                        final path = await ctrl.pickAndUploadImage();
                        if (pickerCtx.mounted &&
                            path != null &&
                            path.isNotEmpty) {
                          Navigator.of(pickerCtx).pop(path);
                        }
                      },
                      icon: const Icon(Icons.photo_library_rounded, size: 16),
                      label: const Text('Pick from Phone Gallery'),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: GridView.builder(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              mainAxisSpacing: 6,
                              crossAxisSpacing: 6,
                            ),
                        itemCount: pool.length,
                        itemBuilder: (_, idx) {
                          final p = pool[idx];
                          return InkWell(
                            onTap: () => Navigator.of(pickerCtx).pop(p),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.white10,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.white24),
                              ),
                              child: p.startsWith('/')
                                  ? Image.file(
                                      File(p),
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => const Icon(
                                        Icons.broken_image,
                                        color: Colors.white54,
                                      ),
                                    )
                                  : Image.asset(p, fit: BoxFit.contain),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        if (picked == null || picked.isEmpty) return null;
        final nextDecoded = await ctrl.loadImageSourceRgba(picked);
        if (nextDecoded == null) return null;
        return (
          rgba: nextDecoded.rgba,
          width: nextDecoded.width,
          height: nextDecoded.height,
          title: picked.split('/').last,
        );
      },
    ),
  );
}

class _PickedStudioColor {
  const _PickedStudioColor(this.color, {this.gradientTo});

  final int color;
  final int? gradientTo;
}

class _ColorSwatchRow extends StatelessWidget {
  const _ColorSwatchRow({
    required this.label,
    required this.selected,
    required this.onSelect,
    this.onSelectGradient,
  });

  final String label;
  final int? selected;
  final ValueChanged<int?> onSelect;
  final void Function(int top, int bottom)? onSelectGradient;

  Future<void> _openPicker(BuildContext context, {int initialTab = 0}) async {
    final picked = await showDialog<_PickedStudioColor>(
      context: context,
      barrierColor: Colors.black26,
      builder: (_) => _StudioColorPickerDialog(
        initial: selected ?? 0xFFFFFFFF,
        initialTab: initialTab,
        supportsGradient: onSelectGradient != null,
        onLiveSelect: (c) => onSelect(c),
        onLiveSelectGradient: onSelectGradient,
      ),
    );
    if (picked == null) return;
    if (picked.gradientTo != null && onSelectGradient != null) {
      onSelectGradient!(picked.color, picked.gradientTo!);
    } else {
      onSelect(picked.color);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = LayoutDebugController.instance;
    final merged = <int>[];
    for (final val in <int>[
      ...kStudioCoreSwatches,
      ...ctrl.activePalette,
      for (final set in ctrl.tokenSets.where((s) => !s.builtin)) ...set.colors,
      if (selected != null) selected!,
    ]) {
      if (!merged.contains(val)) merged.add(val);
    }
    final match = findStudioShade(selected);
    final selectedTag = selected == null
        ? null
        : match != null
        ? '${match.familyTitle} ${match.shade.fullLabel}'
        : formatColorHex(selected!);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              SizedBox(
                width: 46,
                child: Text(
                  label,
                  style: const TextStyle(color: Colors.white70, fontSize: 10),
                ),
              ),
              InkWell(
                onTap: () => onSelect(null),
                child: Container(
                  width: 18,
                  height: 18,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected == null
                          ? const Color(0xFF06B6D4)
                          : Colors.grey,
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.close,
                    size: 11,
                    color: Colors.white70,
                  ),
                ),
              ),
              for (final val in merged)
                InkWell(
                  onTap: () => onSelect(val),
                  child: Container(
                    width: 18,
                    height: 18,
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      color: Color(val),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected == val
                            ? const Color(0xFF22C55E)
                            : Colors.white30,
                        width: selected == val ? 2 : 1,
                      ),
                    ),
                  ),
                ),
              InkWell(
                onTap: () => _openPicker(context, initialTab: 2),
                child: Container(
                  width: 18,
                  height: 18,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white54),
                  ),
                  child: const Icon(Icons.add, size: 12, color: Colors.white70),
                ),
              ),
              InkWell(
                key: ValueKey('open-shade-catalog-$label'),
                borderRadius: BorderRadius.circular(9),
                onTap: () => _openPicker(context, initialTab: 0),
                child: Container(
                  height: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0EA5E9).withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: const Color(0xFF38BDF8).withValues(alpha: 0.7),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.palette_outlined,
                        size: 10.5,
                        color: Color(0xFF7DD3FC),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        onSelectGradient != null ? '260 + Grad' : '260 Shades',
                        style: const TextStyle(
                          color: Color(0xFFE0F2FE),
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (selectedTag != null)
          Padding(
            padding: const EdgeInsets.only(left: 46, top: 2),
            child: Text(
              selectedTag,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF93C5FD),
                fontSize: 8.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

/// Multi-tab studio picker offering all 10 curated shade families (260 named
/// shades with chart numbers + Hex codes), 30 auto-generated Silk/Neon/Pastel
/// gradients, and full HSV sliders + manual `#RRGGBB` Hex entry.
class _StudioColorPickerDialog extends StatefulWidget {
  const _StudioColorPickerDialog({
    required this.initial,
    this.initialTab = 0,
    this.supportsGradient = false,
    this.onLiveSelect,
    this.onLiveSelectGradient,
    this.initialIntensity,
    this.onLiveIntensity,
  });

  final int initial;
  final int initialTab;
  final bool supportsGradient;
  final ValueChanged<int>? onLiveSelect;
  final void Function(int top, int bottom)? onLiveSelectGradient;
  final double? initialIntensity;
  final ValueChanged<double>? onLiveIntensity;

  @override
  State<_StudioColorPickerDialog> createState() =>
      _StudioColorPickerDialogState();
}

class _StudioColorPickerDialogState extends State<_StudioColorPickerDialog> {
  late HSVColor _hsv;
  late int _tab;
  String? _selectedFamilyId;
  late final TextEditingController _searchCtrl;
  late final TextEditingController _hexCtrl;
  String _query = '';
  bool _stayOpen = true;
  late double _intensity;

  @override
  void initState() {
    super.initState();
    _hsv = HSVColor.fromColor(Color(widget.initial));
    _tab = widget.initialTab.clamp(0, 2);
    _searchCtrl = TextEditingController();
    _hexCtrl = TextEditingController(text: formatColorHex(widget.initial));
    _stayOpen =
        widget.onLiveSelect != null || widget.onLiveSelectGradient != null;
    _intensity = (widget.initialIntensity ?? 1.0).clamp(0.1, 1.0);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _hexCtrl.dispose();
    super.dispose();
  }

  void _emitOrClose(int color, {int? gradientTo}) {
    final nextHsv = HSVColor.fromColor(Color(color));
    setState(() {
      _hsv = nextHsv;
      _hexCtrl.text = formatColorHex(color);
    });
    if (_stayOpen &&
        (widget.onLiveSelect != null || widget.onLiveSelectGradient != null)) {
      if (gradientTo != null && widget.onLiveSelectGradient != null) {
        widget.onLiveSelectGradient!(color, gradientTo);
      } else {
        widget.onLiveSelect?.call(color);
      }
      return;
    }
    Navigator.of(
      context,
    ).pop(_PickedStudioColor(color, gradientTo: gradientTo));
  }

  void _syncHsv(HSVColor next) {
    final argb = next.toColor().toARGB32();
    setState(() {
      _hsv = next;
      _hexCtrl.text = formatColorHex(argb);
    });
    if (_stayOpen) {
      widget.onLiveSelect?.call(argb);
    }
  }

  void _applyTypedHex(String raw) {
    final clean = raw.replaceAll('#', '').trim().toUpperCase();
    if (clean.length != 6) return;
    final parsed = int.tryParse('FF$clean', radix: 16);
    if (parsed == null) return;
    setState(() => _hsv = HSVColor.fromColor(Color(parsed)));
    if (_stayOpen) {
      widget.onLiveSelect?.call(parsed);
    }
  }

  List<({StudioShadeFamily family, StudioShade shade})> _filteredShades() {
    final q = _query.trim().toLowerCase();
    final out = <({StudioShadeFamily family, StudioShade shade})>[];
    for (final fam in kStudioShadeFamilies) {
      if (_selectedFamilyId != null && fam.id != _selectedFamilyId) continue;
      for (final s in fam.shades) {
        if (q.isEmpty ||
            s.name.toLowerCase().contains(q) ||
            s.numberLabel.contains(q) ||
            s.hexCode.toLowerCase().contains(q) ||
            fam.title.toLowerCase().contains(q)) {
          out.add((family: fam, shade: s));
        }
      }
    }
    return out;
  }

  List<({StudioShadeFamily family, StudioGradientPreset preset})>
  _filteredGradients() {
    final q = _query.trim().toLowerCase();
    final out = <({StudioShadeFamily family, StudioGradientPreset preset})>[];
    for (final fam in kStudioShadeFamilies) {
      if (_selectedFamilyId != null && fam.id != _selectedFamilyId) continue;
      for (final g in fam.gradients) {
        if (q.isEmpty ||
            g.name.toLowerCase().contains(q) ||
            g.subtitle.toLowerCase().contains(q) ||
            fam.title.toLowerCase().contains(q)) {
          out.add((family: fam, preset: g));
        }
      }
    }
    return out;
  }

  Widget _slider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return SizedBox(
      height: 30,
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 9),
            ),
          ),
          Expanded(
            child: Slider(
              value: value,
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
          SizedBox(
            width: 38,
            child: Text(
              label == 'Hue'
                  ? value.toStringAsFixed(0)
                  : value.toStringAsFixed(2),
              style: const TextStyle(color: Colors.white38, fontSize: 9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _familyFilterStrip() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: _TabChip(
              label: 'All (260)',
              active: _selectedFamilyId == null,
              onTap: () => setState(() => _selectedFamilyId = null),
            ),
          ),
          for (final fam in kStudioShadeFamilies)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: InkWell(
                key: ValueKey('shade-family-${fam.id}'),
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() => _selectedFamilyId = fam.id),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _selectedFamilyId == fam.id
                        ? Color(fam.badgeHex).withValues(alpha: 0.30)
                        : Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _selectedFamilyId == fam.id
                          ? Color(fam.badgeHex)
                          : Colors.white24,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: Color(fam.badgeHex),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${fam.title} (${fam.shades.length})',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildShadeList() {
    final items = _filteredShades();
    if (items.isEmpty) {
      return const Center(
        child: Text(
          'No matching shade found.',
          style: TextStyle(color: Colors.white54, fontSize: 11),
        ),
      );
    }
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (_, idx) {
        final item = items[idx];
        final s = item.shade;
        final bgColor = Color(s.hexValue);
        final ink = studioBestContrastInk(bgColor);
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: InkWell(
            key: ValueKey('shade-${item.family.id}-${s.numberLabel}'),
            borderRadius: BorderRadius.circular(9),
            onTap: () => _emitOrClose(s.hexValue),
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: ink.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      s.numberLabel,
                      style: TextStyle(
                        color: ink,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (_selectedFamilyId == null)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(
                        item.family.title,
                        style: TextStyle(
                          color: ink.withValues(alpha: 0.72),
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  Text(
                    s.hexCode,
                    style: TextStyle(
                      color: ink.withValues(alpha: 0.90),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGradientList() {
    final items = _filteredGradients();
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (_, idx) {
        final item = items[idx];
        final g = item.preset;
        final ink = studioBestContrastInk(Color(g.topHex));
        return Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: InkWell(
            key: ValueKey('grad-${item.family.id}-${g.name}'),
            borderRadius: BorderRadius.circular(10),
            onTap: () => _emitOrClose(
              g.topHex,
              gradientTo: widget.supportsGradient ? g.bottomHex : null,
            ),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(g.topHex), Color(g.bottomHex)],
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${item.family.title} · ${g.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: ink,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${g.subtitle} (${formatColorHex(g.topHex)} → ${formatColorHex(g.bottomHex)})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: ink.withValues(alpha: 0.80),
                            fontSize: 8.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    widget.supportsGradient
                        ? Icons.gradient_rounded
                        : Icons.color_lens_rounded,
                    size: 15,
                    color: ink,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = _hsv.toColor();
    final argb = color.toARGB32();
    final match = findStudioShade(argb);
    final isLiveDocked =
        widget.onLiveSelect != null || widget.onLiveSelectGradient != null;
    return AlertDialog(
      alignment: isLiveDocked ? Alignment.bottomCenter : Alignment.center,
      insetPadding: isLiveDocked
          ? const EdgeInsets.fromLTRB(8, 24, 8, 10)
          : const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      backgroundColor: const Color(0xF20F172A),
      titlePadding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      contentPadding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Studio Color & 260 Shades',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (isLiveDocked)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: _TabChip(
                    key: const ValueKey('picker-stay-open-toggle'),
                    label: _stayOpen ? 'Stay Open: ON' : 'Auto Close',
                    active: _stayOpen,
                    onTap: () => setState(() => _stayOpen = !_stayOpen),
                  ),
                ),
              Container(
                width: 22,
                height: 16,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: Colors.white38),
                ),
              ),
            ],
          ),
          if (match != null)
            Text(
              'Current: ${match.familyTitle} ${match.shade.fullLabel}',
              style: const TextStyle(color: Color(0xFF7DD3FC), fontSize: 9.5),
            ),
          if (widget.onLiveIntensity != null)
            _slider('Int', _intensity, 0.15, 1.0, (v) {
              setState(() => _intensity = v);
              widget.onLiveIntensity!(v);
            }),
          const SizedBox(height: 4),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              _TabChip(
                key: const ValueKey('picker-tab-shades'),
                label: '260 Shades',
                active: _tab == 0,
                onTap: () => setState(() => _tab = 0),
              ),
              _TabChip(
                key: const ValueKey('picker-tab-gradients'),
                label: 'Gradients (30)',
                active: _tab == 1,
                onTap: () => setState(() => _tab = 1),
              ),
              _TabChip(
                key: const ValueKey('picker-tab-hsv'),
                label: 'HSV + Hex',
                active: _tab == 2,
                onTap: () => setState(() => _tab = 2),
              ),
            ],
          ),
        ],
      ),
      content: SizedBox(
        width: 344,
        height: isLiveDocked ? 232 : 300,
        child: _tab == 2
            ? SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white24),
                      ),
                    ),
                    const SizedBox(height: 6),
                    _slider(
                      'Hue',
                      _hsv.hue,
                      0,
                      360,
                      (v) => _syncHsv(_hsv.withHue(v)),
                    ),
                    _slider(
                      'Sat',
                      _hsv.saturation,
                      0,
                      1,
                      (v) => _syncHsv(_hsv.withSaturation(v)),
                    ),
                    _slider(
                      'Val',
                      _hsv.value,
                      0,
                      1,
                      (v) => _syncHsv(_hsv.withValue(v)),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _hexCtrl,
                      onChanged: _applyTypedHex,
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                      decoration: InputDecoration(
                        labelText: 'Hex (#RRGGBB)',
                        labelStyle: const TextStyle(
                          color: Colors.white54,
                          fontSize: 10,
                        ),
                        isDense: true,
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.06),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : Column(
                children: [
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                    decoration: InputDecoration(
                      hintText: _tab == 0
                          ? 'Search shade name, number (02), or #HEX...'
                          : 'Search Silk, Neon, Strawberry, Water...',
                      hintStyle: const TextStyle(
                        color: Colors.white38,
                        fontSize: 10,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        size: 16,
                        color: Colors.white54,
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 7,
                      ),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.06),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _familyFilterStrip(),
                  if (_tab == 0) ...[
                    const SizedBox(height: 4),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          const Text(
                            'Tones ',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          for (final sw in kReferenceToneSwatches)
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: InkWell(
                                key: ValueKey('tone-swatch-${sw.name}'),
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => _emitOrClose(sw.hex),
                                child: Tooltip(
                                  message: '${sw.group}: ${sw.name}',
                                  child: Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: Color(sw.hex),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: argb == sw.hex
                                            ? Colors.white
                                            : Colors.white38,
                                        width: argb == sw.hex ? 2.0 : 1.0,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Expanded(
                    child: _tab == 0 ? _buildShadeList() : _buildGradientList(),
                  ),
                ],
              ),
      ),
      actions: [
        TextButton(
          key: const ValueKey('picker-done-btn'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(_stayOpen && isLiveDocked ? 'Done' : 'Cancel'),
        ),
        if (_tab == 2 && !(_stayOpen && isLiveDocked))
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(_PickedStudioColor(argb)),
            child: const Text('Use'),
          ),
      ],
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 22,
      child: Row(
        children: [
          SizedBox(
            width: 58,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2,
                thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: 5.5,
                ),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 9),
              ),
              child: Slider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                activeColor: const Color(0xFF22C55E),
                inactiveColor: Colors.white24,
                onChanged: onChanged,
              ),
            ),
          ),
          SizedBox(
            width: 44,
            child: Text(
              valueText,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Color(0xFF38BDF8),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Instant 1-tap visual language picker surfaced cleanly via the bottom-right
/// `Theme` pill so every cloned poster concept & reference style can be
/// previewed live globally or applied per component/target (`Info`,
/// `KPIStats`, `Rail`, `Pay+Promo`, etc.) across All / BG / Border / Text / FX.
class _QuickThemeTray extends StatefulWidget {
  const _QuickThemeTray({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<_QuickThemeTray> createState() => _QuickThemeTrayState();
}

class _QuickThemeTrayState extends State<_QuickThemeTray> {
  String? _targetId;
  bool _multiMode = false;
  final Set<String> _multiTargets = {};
  String _applyMode = 'all';
  int _trayTab = 0; // 0 = Themes, 1 = UI/UX Features, 2 = Edit Theme
  bool _showTuneFx = false;
  double _tuneIntensity = 1.0;
  double _tuneBorder = 1.5;
  double _tuneRadius = 14.0;
  double _tuneGlow = 8.0;

  static const _targetPresets = <(String?, String)>[
    (null, 'Whole App'),
    ('Info', 'Ashwani Card'),
    ('KPIStats', 'KPI Row'),
    ('Rail', 'Vertical Rail'),
    ('Pay+Promo', 'Pay+Promo'),
    ('Progress', 'Progress Card'),
    ('Progress:Bar', 'Progress Bar'),
    ('TopActionRow', 'Top Strip'),
    ('PassFrame', 'PassFrame'),
    ('Workspace', 'Workspace'),
  ];

  static const _modePresets = <(String, String)>[
    ('all', 'All'),
    ('bg', 'BG Only'),
    ('border', 'Border'),
    ('text', 'Text/FG'),
    ('fx', '3D/Glow'),
  ];

  List<String?> get _resolvedTargets => _multiMode
      ? (_multiTargets.isEmpty ? [null] : _multiTargets.toList())
      : [_targetId];

  String get _targetSummary => _multiMode
      ? (_multiTargets.isEmpty
            ? 'Whole App (Multi)'
            : '${_multiTargets.length} targets (${_multiTargets.take(2).join(', ')}...)')
      : (_targetId ?? 'Whole App');

  @override
  void initState() {
    super.initState();
    final sel = widget.ctrl.selectedId;
    if (sel != null && sel != LayoutDebugController.canvasBgId) {
      _targetId = sel;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final activeTheme = ctrl.effectiveDesignTheme;
    final sel = ctrl.selectedId;
    final targetChips = <(String?, String)>[
      ..._targetPresets,
      if (sel != null &&
          sel != LayoutDebugController.canvasBgId &&
          !_targetPresets.any((p) => p.$1 == sel))
        (sel, 'Sel: $sel'),
    ];
    final currentFont = _targetId == null
        ? ctrl.dashboardFontFamily
        : ctrl.overrideFor(_targetId!).fontFamily;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      elevation: 0,
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          shadows: [
            Shadow(
              color: Color(0xE6000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Color(activeTheme.accentSecondary).withValues(alpha: 0.75),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Poster & Design Themes',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      _HeaderUndoRedo(ctrl: ctrl, scope: 'theme'),
                      const SizedBox(width: 4),
                      _HeaderBtn(
                        label: 'Done',
                        color: const Color(0xFF22C55E),
                        onTap: ctrl.toggleQuickThemeTray,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          (_targetId == null && !_multiMode)
                              ? '${activeTheme.name} · ${activeTheme.subtitle}'
                              : 'Target: $_targetSummary ($_applyMode) · live edit',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 9.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (ctrl.activeDesignThemeName != null ||
                          _targetId != null) ...[
                        _HeaderBtn(
                          label: _targetId == null
                              ? 'Reset'
                              : 'Clear $_targetId',
                          color: const Color(0xFFF87171),
                          onTap: _targetId == null
                              ? ctrl.resetDesignTheme
                              : () => ctrl.resetTargetStyling(_targetId!),
                        ),
                        const SizedBox(width: 4),
                      ],
                      _TabChip(
                        key: const ValueKey('ad-banner-toggle'),
                        label: ctrl.showBottomPromoBanner
                            ? 'Ad: ON'
                            : 'Ad: OFF',
                        active: ctrl.showBottomPromoBanner,
                        onTap: ctrl.toggleBottomPromoBanner,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _TabChip(
                      key: const ValueKey('quick-theme-tab-themes'),
                      label: 'Themes (${ctrl.allDesignThemes.length})',
                      active: _trayTab == 0,
                      onTap: () => setState(() => _trayTab = 0),
                    ),
                    const SizedBox(width: 6),
                    _TabChip(
                      key: const ValueKey('quick-theme-edit-toggle'),
                      label: 'Edit Theme',
                      active: _trayTab == 2,
                      onTap: () => setState(() => _trayTab = 2),
                    ),
                    const SizedBox(width: 6),
                    _TabChip(
                      key: const ValueKey('quick-theme-tab-features'),
                      label: 'Features (UI/UX)',
                      active: _trayTab == 1,
                      onTap: () => setState(() => _trayTab = 1),
                    ),
                    const SizedBox(width: 6),
                    _ActionChip(
                      key: const ValueKey('quick-theme-260-shades'),
                      label: '260 Shades',
                      color: const Color(0xFF38BDF8),
                      onTap: () async {
                        final picked = await showDialog<_PickedStudioColor>(
                          context: context,
                          barrierColor: Colors.black26,
                          builder: (_) => _StudioColorPickerDialog(
                            initial: activeTheme.accentPrimary,
                            supportsGradient:
                                _applyMode == 'all' || _applyMode == 'bg',
                            initialIntensity: _tuneIntensity,
                            onLiveSelect: (c) => ctrl.applyShadeColorToTargets(
                              _resolvedTargets,
                              c,
                              mode: _applyMode,
                              strength: _tuneIntensity,
                            ),
                            onLiveSelectGradient: (top, bot) =>
                                ctrl.applyShadeColorToTargets(
                                  _resolvedTargets,
                                  top,
                                  gradientToValue: bot,
                                  mode: _applyMode,
                                  strength: _tuneIntensity,
                                ),
                            onLiveIntensity: (v) {
                              setState(() => _tuneIntensity = v);
                              ctrl.adjustTargetIntensity(
                                _resolvedTargets,
                                bgStrength: v,
                              );
                            },
                          ),
                        );
                        if (picked != null) {
                          ctrl.applyShadeColorToTargets(
                            _resolvedTargets,
                            picked.color,
                            gradientToValue: picked.gradientTo,
                            mode: _applyMode,
                            strength: _tuneIntensity,
                          );
                        }
                      },
                    ),
                    const SizedBox(width: 6),
                    _TabChip(
                      key: const ValueKey('quick-theme-tune-fx'),
                      label: _showTuneFx ? 'Tune FX ✓' : 'Tune FX',
                      active: _showTuneFx,
                      onTap: () => setState(() => _showTuneFx = !_showTuneFx),
                    ),
                    const SizedBox(width: 6),
                    _TabChip(
                      key: const ValueKey('quick-theme-multi-toggle'),
                      label: _multiMode ? 'Multi ✓' : '+ Multi',
                      active: _multiMode,
                      onTap: () => setState(() {
                        _multiMode = !_multiMode;
                        if (_multiMode && _targetId != null) {
                          _multiTargets.add(_targetId!);
                        }
                      }),
                    ),
                    const SizedBox(width: 6),
                    _ActionChip(
                      key: const ValueKey('quick-theme-fresh-reset'),
                      label: 'Clean Cache',
                      color: const Color(0xFF10B981),
                      onTap: ctrl.resetElementOverridesKeepTheme,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              if (_trayTab == 1)
                _UiUxFeaturesStrip(ctrl: ctrl)
              else if (_trayTab == 2)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 255),
                  child: SingleChildScrollView(
                    child: _ThemeEditorPanel(ctrl: ctrl),
                  ),
                )
              else ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      const Text(
                        'Target ',
                        style: TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                      for (final item in targetChips)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: _TabChip(
                            label: item.$2,
                            active: _multiMode
                                ? (item.$1 == null
                                      ? _multiTargets.isEmpty
                                      : _multiTargets.contains(item.$1))
                                : _targetId == item.$1,
                            onTap: () => setState(() {
                              if (_multiMode) {
                                if (item.$1 == null) {
                                  _multiTargets.clear();
                                } else if (!_multiTargets.remove(item.$1!)) {
                                  _multiTargets.add(item.$1!);
                                }
                              } else {
                                _targetId = item.$1;
                              }
                            }),
                          ),
                        ),
                    ],
                  ),
                ),
                if (_targetId != null || _multiTargets.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        const Text(
                          'Apply ',
                          style: TextStyle(color: Colors.white70, fontSize: 10),
                        ),
                        for (final m in _modePresets)
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: _TabChip(
                              label: m.$2,
                              active: _applyMode == m.$1,
                              onTap: () => setState(() => _applyMode = m.$1),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                SizedBox(
                  height: 56,
                  child: ListView.separated(
                    key: const ValueKey('quick-theme-list'),
                    scrollDirection: Axis.horizontal,
                    itemCount: ctrl.allDesignThemes.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 7),
                    itemBuilder: (_, idx) {
                      final t = ctrl.allDesignThemes[idx];
                      final selected =
                          _targetId == null &&
                          !_multiMode &&
                          activeTheme.name == t.name;
                      return InkWell(
                        key: ValueKey('quick-theme-${t.name}'),
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          final targets = _resolvedTargets;
                          if (targets.length == 1 && targets.first == null) {
                            ctrl.applyDesignTheme(t);
                          } else {
                            for (final tid in targets) {
                              if (tid == null) {
                                ctrl.applyDesignTheme(t);
                              } else {
                                ctrl.applyThemeToTarget(
                                  tid,
                                  t,
                                  mode: _applyMode,
                                );
                              }
                            }
                          }
                        },
                        child: Container(
                          width: 112,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Color(t.canvasTop),
                                Color(t.accentPrimary).withValues(alpha: 0.25),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            color: const Color(0xFF1E293B),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? const Color(0xFF22C55E)
                                  : Color(t.cardBorder).withValues(alpha: 0.65),
                              width: selected ? 2.0 : 1.0,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  for (final hex in [
                                    t.canvasTop,
                                    t.accentPrimary,
                                    t.accentSecondary,
                                  ])
                                    Container(
                                      width: 10,
                                      height: 10,
                                      margin: const EdgeInsets.only(right: 3),
                                      decoration: BoxDecoration(
                                        color: Color(hex),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white70,
                                          width: 0.7,
                                        ),
                                      ),
                                    ),
                                  if (t.referenceAsset != null) ...[
                                    const SizedBox(width: 4),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(5),
                                      child: Image.asset(
                                        t.referenceAsset!,
                                        width: 25,
                                        height: 25,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(
                                              Icons
                                                  .image_not_supported_outlined,
                                              size: 13,
                                              color: Colors.white54,
                                            ),
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  if (selected)
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      size: 13,
                                      color: Color(0xFF22C55E),
                                    ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xCC0F172A),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  t.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      const Text(
                        'Font ',
                        style: TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                      for (final choice in kStudioFontChoices)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: _TabChip(
                            label: choice.$2,
                            active: currentFont == choice.$1,
                            onTap: () {
                              for (final tid in _resolvedTargets) {
                                ctrl.applyFontToTarget(tid, choice.$1);
                              }
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                if (_showTuneFx) ...[
                  const SizedBox(height: 4),
                  _SliderRow(
                    label: 'Intensity',
                    valueText: '${(_tuneIntensity * 100).round()}%',
                    value: _tuneIntensity,
                    min: 0.2,
                    max: 1.0,
                    onChanged: (v) {
                      setState(() => _tuneIntensity = v);
                      ctrl.adjustTargetIntensity(
                        _resolvedTargets,
                        bgStrength: v,
                      );
                    },
                  ),
                  _SliderRow(
                    label: 'Border',
                    valueText: '${_tuneBorder.toStringAsFixed(1)}dp',
                    value: _tuneBorder,
                    min: 0.0,
                    max: 4.5,
                    onChanged: (v) {
                      setState(() => _tuneBorder = v);
                      ctrl.adjustTargetIntensity(
                        _resolvedTargets,
                        borderWidth: v,
                      );
                    },
                  ),
                  _SliderRow(
                    label: 'Radius',
                    valueText: '${_tuneRadius.round()}dp',
                    value: _tuneRadius,
                    min: 4.0,
                    max: 28.0,
                    onChanged: (v) {
                      setState(() => _tuneRadius = v);
                      ctrl.adjustTargetIntensity(
                        _resolvedTargets,
                        borderRadius: v,
                      );
                    },
                  ),
                  _SliderRow(
                    label: 'Glow',
                    valueText: '${_tuneGlow.round()}dp',
                    value: _tuneGlow,
                    min: 0.0,
                    max: 24.0,
                    onChanged: (v) {
                      setState(() => _tuneGlow = v);
                      ctrl.adjustTargetIntensity(
                        _resolvedTargets,
                        shadowBlur: v,
                      );
                    },
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Inline full-layer Theme Editor letting the owner customize background
/// colors, multi-stripe/wave geometry, PosterStyleKind curve shape,
/// Neumorph/Glass/Arch/Dark toggles, corner radius, border width, and save
/// the customized result as a persistent ★ Custom Theme.
class _ThemeEditorPanel extends StatelessWidget {
  const _ThemeEditorPanel({required this.ctrl});

  final LayoutDebugController ctrl;

  Future<void> _pickColor(
    BuildContext context,
    int initial,
    void Function(int) onPick,
  ) async {
    final picked = await showDialog<_PickedStudioColor>(
      context: context,
      barrierColor: Colors.black26,
      builder: (_) => _StudioColorPickerDialog(
        initial: initial,
        supportsGradient: false,
        onLiveSelect: onPick,
      ),
    );
    if (picked != null) onPick(picked.color);
  }

  Widget _swatch(
    BuildContext context,
    String label,
    int colorVal,
    void Function(int) onPick, {
    Key? key,
  }) {
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(8),
      onTap: () => _pickColor(context, colorVal, onPick),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0x330F172A),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: Color(colorVal),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.0),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = ctrl.effectiveDesignTheme;
    final stripes =
        t.stripeColors ??
        (t.styleKind == PosterStyleKind.icePopTriStripe
            ? const [0xFF9D62A6, 0xFF07A6AF, 0xFFE6769E]
            : const [0xFFF9A800, 0xFF7E9A38, 0xFFF05270]);
    final isTriStyle =
        t.styleKind == PosterStyleKind.smoothieArchTrio ||
        t.styleKind == PosterStyleKind.icePopTriStripe;
    return Column(
      key: const ValueKey('theme-editor-panel'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Row 1: Save Custom / Clean Art / Reset / Quick Flagship Switches
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _ActionChip(
                key: const ValueKey('theme-editor-save-custom'),
                label: '★ Save Custom',
                color: const Color(0xFF10B981),
                onTap: () {
                  final saved = ctrl.saveCustomTheme();
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text('Saved custom theme: ${saved.name}'),
                        duration: const Duration(milliseconds: 1600),
                      ),
                    );
                },
              ),
              const SizedBox(width: 5),
              _ActionChip(
                key: const ValueKey('quick-theme-clean-art'),
                label: 'Clean Art',
                color: const Color(0xFFEC4899),
                onTap: () {
                  ctrl.resetElementOverridesKeepTheme();
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Stale custom art/stickers cleared — pure theme active!',
                        ),
                        duration: Duration(milliseconds: 1600),
                      ),
                    );
                },
              ),
              if (t.isCustom) ...[
                const SizedBox(width: 5),
                _ActionChip(
                  key: const ValueKey('theme-editor-delete-custom'),
                  label: 'Delete',
                  color: const Color(0xFFEF4444),
                  onTap: () => ctrl.deleteCustomTheme(t.name),
                ),
              ],
              const SizedBox(width: 5),
              _ActionChip(
                label: 'Reset',
                color: const Color(0xFFF59E0B),
                onTap: () =>
                    ctrl.applyDesignTheme(kAllBuiltinDesignThemes.first),
              ),
              const SizedBox(width: 6),
              Text(
                t.name,
                style: const TextStyle(
                  color: Color(0xFFBAE6FD),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        // Row 2: Backdrop curve/geometry picker
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              const Text(
                'Shape ',
                style: TextStyle(color: Colors.white70, fontSize: 9.5),
              ),
              for (final kind in PosterStyleKind.values)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: _TabChip(
                    key: ValueKey('theme-style-${kind.name}'),
                    label: kind.name,
                    active: t.styleKind == kind,
                    onTap: () => ctrl.editActiveTheme(
                      (cur) => cur.copyWith(styleKind: kind),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        // Row 3: Live color swatches
        Wrap(
          spacing: 5,
          runSpacing: 4,
          children: [
            _swatch(
              context,
              'BG Top',
              t.canvasTop,
              (c) => ctrl.editActiveTheme((cur) => cur.copyWith(canvasTop: c)),
              key: const ValueKey('theme-swatch-bg-top'),
            ),
            _swatch(
              context,
              'BG Bot',
              t.canvasBottom,
              (c) =>
                  ctrl.editActiveTheme((cur) => cur.copyWith(canvasBottom: c)),
            ),
            _swatch(
              context,
              'Accent 1',
              t.accentPrimary,
              (c) =>
                  ctrl.editActiveTheme((cur) => cur.copyWith(accentPrimary: c)),
            ),
            _swatch(
              context,
              'Accent 2',
              t.accentSecondary,
              (c) => ctrl.editActiveTheme(
                (cur) => cur.copyWith(accentSecondary: c),
              ),
            ),
            _swatch(
              context,
              'Card',
              t.cardSurfaceTop,
              (c) => ctrl.editActiveTheme(
                (cur) => cur.copyWith(cardSurfaceTop: c),
              ),
            ),
            _swatch(
              context,
              'Border',
              t.cardBorder,
              (c) => ctrl.editActiveTheme((cur) => cur.copyWith(cardBorder: c)),
            ),
            if (t.kpiColors.length >= 4) ...[
              _swatch(
                context,
                'KPI 1',
                t.kpiColors[0],
                (c) => ctrl.editActiveTheme(
                  (cur) => cur.copyWith(
                    kpiColors: [
                      c,
                      cur.kpiColors[1],
                      cur.kpiColors[2],
                      cur.kpiColors[3],
                    ],
                  ),
                ),
              ),
              _swatch(
                context,
                'KPI 2',
                t.kpiColors[1],
                (c) => ctrl.editActiveTheme(
                  (cur) => cur.copyWith(
                    kpiColors: [
                      cur.kpiColors[0],
                      c,
                      cur.kpiColors[2],
                      cur.kpiColors[3],
                    ],
                  ),
                ),
              ),
              _swatch(
                context,
                'KPI 3',
                t.kpiColors[2],
                (c) => ctrl.editActiveTheme(
                  (cur) => cur.copyWith(
                    kpiColors: [
                      cur.kpiColors[0],
                      cur.kpiColors[1],
                      c,
                      cur.kpiColors[3],
                    ],
                  ),
                ),
              ),
              _swatch(
                context,
                'KPI 4',
                t.kpiColors[3],
                (c) => ctrl.editActiveTheme(
                  (cur) => cur.copyWith(
                    kpiColors: [
                      cur.kpiColors[0],
                      cur.kpiColors[1],
                      cur.kpiColors[2],
                      c,
                    ],
                  ),
                ),
              ),
            ],
            if (isTriStyle) ...[
              _swatch(
                context,
                'Stripe 1',
                stripes[0],
                (c) => ctrl.editActiveTheme(
                  (cur) =>
                      cur.copyWith(stripeColors: [c, stripes[1], stripes[2]]),
                ),
              ),
              _swatch(
                context,
                'Stripe 2',
                stripes[1],
                (c) => ctrl.editActiveTheme(
                  (cur) =>
                      cur.copyWith(stripeColors: [stripes[0], c, stripes[2]]),
                ),
              ),
              _swatch(
                context,
                'Stripe 3',
                stripes[2],
                (c) => ctrl.editActiveTheme(
                  (cur) =>
                      cur.copyWith(stripeColors: [stripes[0], stripes[1], c]),
                ),
              ),
            ],
            if (t.styleKind == PosterStyleKind.icePopTriStripe)
              _swatch(
                context,
                'Wave',
                t.bottomWaveColor ?? 0xFFFACC15,
                (c) => ctrl.editActiveTheme(
                  (cur) => cur.copyWith(bottomWaveColor: c),
                ),
              ),
          ],
        ),
        const SizedBox(height: 5),
        // Row 4: Effect toggles
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _TabChip(
                label: 'Neumorph',
                active: t.useNeumorph,
                onTap: () => ctrl.editActiveTheme(
                  (cur) => cur.copyWith(useNeumorph: !cur.useNeumorph),
                ),
              ),
              const SizedBox(width: 4),
              _TabChip(
                label: 'Arch',
                active: t.usePosterArch,
                onTap: () => ctrl.editActiveTheme(
                  (cur) => cur.copyWith(usePosterArch: !cur.usePosterArch),
                ),
              ),
              const SizedBox(width: 4),
              _TabChip(
                key: const ValueKey('theme-editor-glass-toggle'),
                label: 'Glass',
                active:
                    t.surfaceStyle == StudioSurfaceStyle.glass ||
                    ctrl.uiPurelyGlass,
                onTap: () {
                  final nextGlass =
                      !(t.surfaceStyle == StudioSurfaceStyle.glass &&
                          ctrl.uiPurelyGlass);
                  ctrl.editActiveTheme(
                    (cur) => cur.copyWith(
                      surfaceStyle: nextGlass
                          ? StudioSurfaceStyle.glass
                          : StudioSurfaceStyle.auto,
                    ),
                  );
                  ctrl.setUiUxFeature('purelyGlass', nextGlass);
                },
              ),
              const SizedBox(width: 4),
              _TabChip(
                label: 'Scallop',
                active: ctrl.uiCloudScallop,
                onTap: () =>
                    ctrl.setUiUxFeature('cloudScallop', !ctrl.uiCloudScallop),
              ),
              const SizedBox(width: 4),
              _TabChip(
                label: 'Dark Pass',
                active: t.isDarkPassCard,
                onTap: () => ctrl.editActiveTheme(
                  (cur) => cur.copyWith(isDarkPassCard: !cur.isDarkPassCard),
                ),
              ),
              const SizedBox(width: 4),
              _TabChip(
                label: 'Dark KPI',
                active: t.isDarkKpiCard,
                onTap: () => ctrl.editActiveTheme(
                  (cur) => cur.copyWith(isDarkKpiCard: !cur.isDarkKpiCard),
                ),
              ),
            ],
          ),
        ),
        // Row 5: Geometry sliders
        _SliderRow(
          label: 'Radius',
          valueText: '${t.radiusDelta.toStringAsFixed(0)}dp',
          value: t.radiusDelta.clamp(-4.0, 14.0),
          min: -4.0,
          max: 14.0,
          onChanged: (v) =>
              ctrl.editActiveTheme((cur) => cur.copyWith(radiusDelta: v)),
        ),
        _SliderRow(
          label: 'Border',
          valueText: '${t.borderWidthDelta.toStringAsFixed(1)}dp',
          value: t.borderWidthDelta.clamp(-1.0, 4.0),
          min: -1.0,
          max: 4.0,
          onChanged: (v) =>
              ctrl.editActiveTheme((cur) => cur.copyWith(borderWidthDelta: v)),
        ),
        // Row 6: Global Surface / Border / Text effect switchers
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              const Text(
                'Box ',
                style: TextStyle(color: Colors.white70, fontSize: 9.5),
              ),
              for (final s in StudioSurfaceStyle.values)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: _TabChip(
                    key: ValueKey('theme-surface-${s.name}'),
                    label: s.name,
                    active: t.surfaceStyle == s,
                    onTap: () => ctrl.editActiveTheme(
                      (cur) => cur.copyWith(surfaceStyle: s),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              const Text(
                'Rim ',
                style: TextStyle(color: Colors.white70, fontSize: 9.5),
              ),
              for (final b in StudioBorderStyle.values)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: _TabChip(
                    key: ValueKey('theme-border-${b.name}'),
                    label: b.name,
                    active: t.borderStyle == b,
                    onTap: () => ctrl.editActiveTheme(
                      (cur) => cur.copyWith(borderStyle: b),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              const Text(
                'TextFx ',
                style: TextStyle(color: Colors.white70, fontSize: 9.5),
              ),
              for (final tf in StudioTextEffectMode.values)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: _TabChip(
                    key: ValueKey('theme-textfx-${tf.name}'),
                    label: tf.name,
                    active: t.textEffectMode == tf,
                    onTap: () => ctrl.editActiveTheme(
                      (cur) => cur.copyWith(textEffectMode: tf),
                    ),
                  ),
                ),
            ],
          ),
        ),
        // Row 7: Universal Live Vector Curve, Grid & Rim Glow sliders
        _SliderRow(
          label: 'Curve H',
          valueText: '${(t.waveHeightRatio * 100).round()}%',
          value: t.waveHeightRatio.clamp(0.05, 0.72),
          min: 0.05,
          max: 0.72,
          onChanged: (v) =>
              ctrl.editActiveTheme((cur) => cur.copyWith(waveHeightRatio: v)),
        ),
        _SliderRow(
          label: 'Swing',
          valueText: '${(t.curveSwing * 100).round()}%',
          value: t.curveSwing.clamp(-0.45, 0.45),
          min: -0.45,
          max: 0.45,
          onChanged: (v) =>
              ctrl.editActiveTheme((cur) => cur.copyWith(curveSwing: v)),
        ),
        _SliderRow(
          label: 'Rim Glow',
          valueText: '${(t.rimGlowIntensity * 100).round()}%',
          value: t.rimGlowIntensity.clamp(0.0, 1.5),
          min: 0.0,
          max: 1.5,
          onChanged: (v) =>
              ctrl.editActiveTheme((cur) => cur.copyWith(rimGlowIntensity: v)),
        ),
        _SliderRow(
          label: 'Dot Grid',
          valueText: '${(t.gridOpacity * 100).round()}%',
          value: t.gridOpacity.clamp(0.0, 0.65),
          min: 0.0,
          max: 0.65,
          onChanged: (v) =>
              ctrl.editActiveTheme((cur) => cur.copyWith(gridOpacity: v)),
        ),
        _SliderRow(
          label: 'Gloss',
          valueText: '${(t.glossSheenIntensity * 100).round()}%',
          value: t.glossSheenIntensity.clamp(0.0, 1.0),
          min: 0.0,
          max: 1.0,
          onChanged: (v) => ctrl.editActiveTheme(
            (cur) => cur.copyWith(glossSheenIntensity: v),
          ),
        ),
        _SliderRow(
          label: 'Glass Frost',
          valueText: '${(ctrl.panelOpacity * 100).round()}%',
          value: ctrl.panelOpacity.clamp(0.10, 0.92),
          min: 0.10,
          max: 0.92,
          onChanged: (v) {
            if (t.surfaceStyle != StudioSurfaceStyle.glass) {
              ctrl.editActiveTheme(
                (cur) => cur.copyWith(surfaceStyle: StudioSurfaceStyle.glass),
              );
            }
            ctrl.setPanelOpacity(v);
          },
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              const Text(
                'Frost ',
                style: TextStyle(color: Colors.white70, fontSize: 9.5),
              ),
              for (final preset in const [
                (0.14, '14% Clear'),
                (0.34, '34% Frost'),
                (0.68, '68% Dense'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: _TabChip(
                    label: preset.$2,
                    active: (ctrl.panelOpacity - preset.$1).abs() < 0.04,
                    onTap: () {
                      ctrl.editActiveTheme(
                        (cur) => cur.copyWith(
                          surfaceStyle: StudioSurfaceStyle.glass,
                        ),
                      );
                      ctrl.setUiUxFeature('purelyGlass', true);
                      ctrl.setPanelOpacity(preset.$1);
                    },
                  ),
                ),
              _ActionChip(
                key: const ValueKey('theme-stripes-to-shapes-btn'),
                label: 'Stripes→Shapes',
                color: const Color(0xFF10B981),
                onTap: () => ctrl.convertThemeStripesToEditableShapes(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Shared UI/UX Features strip wired into Quick Theme tray, Studio Global tab,
/// and the dedicated `Features` Studio drawer.
class _UiUxFeaturesStrip extends StatelessWidget {
  const _UiUxFeaturesStrip({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  Widget build(BuildContext context) {
    final featureToggles = <(String, String, bool, String)>[
      (
        'auraPearlMode',
        'Aura 9:50 Glass',
        ctrl.uiAuraPearlMode,
        'Clean frosted pass, full labels & unified footer',
      ),
      (
        'emeraldBar',
        'Emerald Bar +',
        ctrl.uiEmeraldProgressBar,
        'Green progress bar & + thumb',
      ),
      (
        'purelyGlass',
        'Purely Glass',
        ctrl.uiPurelyGlass,
        'Porcelain + Frost glass',
      ),
      (
        'advertiserStage',
        'Ad Yellow Stage',
        ctrl.uiAdvertiserStage,
        'Yellow/Green KPI ad stage',
      ),
      (
        'purelyFlavorCaps',
        'Flavor Caps',
        ctrl.uiPurelyFlavorCaps,
        'Strawberry/Berry/Leaf rims',
      ),
      ('cloudScallop', 'Cloud Scallop', ctrl.uiCloudScallop, 'Wavy cloud seam'),
      (
        'boundaryOverflow',
        '3D Break',
        ctrl.uiBoundaryOverflow,
        'Hero cuts bounds',
      ),
      (
        'squadBentoKpi',
        'Squad Bento',
        ctrl.uiSquadBentoKpi,
        '4-color solid KPIs',
      ),
      (
        'diagonalMarquee',
        'Marquee Strip',
        ctrl.uiDiagonalMarquee,
        'Crossed ticker',
      ),
      ('limePillCta', 'Lime Pill CTA', ctrl.uiLimePillCta, 'Neon lime arrow'),
      (
        'twoToneHeaders',
        'Two-Tone H1',
        ctrl.uiTwoToneHeaders,
        'Split accent title',
      ),
      (
        'radialCallouts',
        'Radial Callouts',
        ctrl.uiRadialCallouts,
        '4-point benefit',
      ),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'UI/UX Features',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            if (ctrl.anyUiUxFeatureActive)
              _HeaderBtn(
                label: 'Reset UX',
                color: const Color(0xFFF87171),
                onTap: ctrl.resetUiUxFeatures,
              ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 5,
          runSpacing: 4,
          children: [
            _ActionChip(
              key: const ValueKey('feature-preset-aura'),
              label: 'Aura 9:50 Clean',
              color: const Color(0xFF6366F1),
              onTap: ctrl.applyAuraCleanPreset,
            ),
            _ActionChip(
              key: const ValueKey('feature-preset-happiloop'),
              label: 'HappiLoop Full UX',
              color: const Color(0xFF7C3AED),
              onTap: ctrl.applyHappiLoopFullPreset,
            ),
            _ActionChip(
              key: const ValueKey('feature-preset-purely'),
              label: 'Purely Clean 3D',
              color: const Color(0xFF16A34A),
              onTap: ctrl.applyPurelyStudioPreset,
            ),
            _ActionChip(
              key: const ValueKey('feature-preset-liquid-glass'),
              label: '2026 Liquid Glass',
              color: const Color(0xFF0EA5E9),
              onTap: () {
                ctrl.setUiUxFeature('purelyGlass', true);
                ctrl.setUiUxFeature('auraPearlMode', true);
                ctrl.setPanelOpacity(0.28);
              },
            ),
            _ActionChip(
              key: const ValueKey('feature-preset-clay-bento'),
              label: '2026 Clay Bento',
              color: const Color(0xFFEC4899),
              onTap: () {
                final th = kAllBuiltinDesignThemes.firstWhere(
                  (t) => t.styleKind == PosterStyleKind.pastelClay,
                  orElse: () => kAllBuiltinDesignThemes.first,
                );
                ctrl.applyDesignTheme(th);
              },
            ),
            _ActionChip(
              key: const ValueKey('feature-preset-neon-bento'),
              label: '2026 Neon Bento HUD',
              color: const Color(0xFF22C55E),
              onTap: () {
                final th = kAllBuiltinDesignThemes.firstWhere(
                  (t) => t.styleKind == PosterStyleKind.neonLeatherRibbon,
                  orElse: () => kAllBuiltinDesignThemes.first,
                );
                ctrl.applyDesignTheme(th);
                ctrl.setUiUxFeature('boundaryOverflow', true);
              },
            ),
          ],
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final f in featureToggles)
              _TabChip(
                key: ValueKey('feature-toggle-${f.$1}'),
                label: f.$2,
                active: f.$3,
                onTap: () => ctrl.setUiUxFeature(f.$1, !f.$3),
              ),
          ],
        ),
      ],
    );
  }
}

class _FeaturesDrawerPanel extends StatelessWidget {
  const _FeaturesDrawerPanel({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          shadows: [
            Shadow(
              color: Color(0xE6000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Container(
          constraints: BoxConstraints(
            maxHeight:
                ctrl.panelSize?.height ??
                (MediaQuery.sizeOf(context).height * 0.56).clamp(320.0, 420.0),
          ),
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFB6E62E).withValues(alpha: 0.72),
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PanelGripHandle(ctrl: ctrl),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'UI/UX Features Lab',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _HeaderBtn(
                      label: 'Done',
                      color: const Color(0xFF22C55E),
                      onTap: ctrl.toggleFeaturesPanel,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Purely Yogurt + HappiLoop UI/UX systems: tap a 1-click recipe or toggle individual visual mechanics.',
                  style: TextStyle(color: Colors.white70, fontSize: 9.5),
                ),
                const SizedBox(height: 6),
                _UiUxFeaturesStrip(ctrl: ctrl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Complete Pro Design Suite Hub combining **Figma**, **Framer**, **Spline 3D**,
/// and **Adobe XD** tools in a simple, 1-tap interface for any user.
class _ProToolsDrawerPanel extends StatefulWidget {
  const _ProToolsDrawerPanel({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<_ProToolsDrawerPanel> createState() => _ProToolsDrawerPanelState();
}

class _ProToolsDrawerPanelState extends State<_ProToolsDrawerPanel> {
  int _suiteTab =
      0; // 0=Figma, 1=Framer, 2=Spline 3D, 3=Adobe XD, 4=Stitch & TV
  bool _showComposeCode = false;
  late final TextEditingController _stitchPromptCtrl = TextEditingController();

  @override
  void dispose() {
    _stitchPromptCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final rawSel = ctrl.selectedId;
    final selId = (rawSel == null || rawSel == LayoutDebugController.canvasBgId)
        ? 'PassFrame'
        : rawSel;
    final targets = ctrl.multiMode && ctrl.multiSelectedIds.isNotEmpty
        ? ctrl.multiSelectedIds
        : [selId];
    final ov = ctrl.overrideFor(selId);

    return Material(
      key: const ValueKey('pro-tools-panel'),
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          shadows: [
            Shadow(
              color: Color(0xE6000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Container(
          constraints: BoxConstraints(maxHeight: ctrl.panelSize?.height ?? 310),
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF38BDF8).withValues(alpha: 0.72),
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PanelGripHandle(ctrl: ctrl),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Pro Studio · $selId',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _HeaderBtn(
                      key: const ValueKey('pro-tools-expand-ide-btn'),
                      label: 'Full IDE',
                      color: const Color(0xFF38BDF8),
                      onTap: () {
                        final ideIdx = _suiteTab == 4
                            ? 5
                            : (_suiteTab == 5 ? 4 : _suiteTab.clamp(0, 5));
                        StudioProIdeWorkspace.show(
                          context,
                          ctrl,
                          initialWorkbench: ideIdx,
                        );
                      },
                    ),
                    _HeaderBtn(
                      label: 'Unlock All',
                      color: const Color(0xFFFACC15),
                      onTap: ctrl.unlockAllElements,
                    ),
                    _HeaderBtn(
                      label: 'Done',
                      color: const Color(0xFF22C55E),
                      onTap: ctrl.toggleProToolsPanel,
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                SingleChildScrollView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final suite in const [
                        (0, 'Figma'),
                        (1, 'Framer'),
                        (2, 'Spline 3D'),
                        (3, 'Adobe XD'),
                        (4, 'Stitch & TV'),
                        (5, 'Canva & Sync'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 5),
                          child: _TabChip(
                            key: ValueKey('pro-suite-tab-${suite.$1}'),
                            label: suite.$2,
                            active: _suiteTab == suite.$1,
                            onTap: () => setState(() => _suiteTab = suite.$1),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 7),
                if (_suiteTab == 0) ...[
                  const Text(
                    'Figma: Alignment, Snap Grid, Constraints, Layers & Vector Shapes',
                    style: TextStyle(color: Colors.white70, fontSize: 9.5),
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final al in const [
                        ('left', 'Align Left'),
                        ('centerH', 'Center H'),
                        ('right', 'Align Right'),
                        ('top', 'Align Top'),
                        ('centerV', 'Center V'),
                        ('bottom', 'Align Bottom'),
                      ])
                        _ActionChip(
                          label: al.$2,
                          color: const Color(0xFF38BDF8),
                          onTap: () =>
                              ctrl.alignElementToCanvas(targets, al.$1),
                        ),
                      _TabChip(
                        label: ctrl.snapToGrid ? 'Snap 8px ✓' : 'Snap 8px',
                        active: ctrl.snapToGrid,
                        onTap: ctrl.toggleSnapToGrid,
                      ),
                      _ActionChip(
                        label: 'Bring Front',
                        color: const Color(0xFF22C55E),
                        onTap: () => ctrl.setZLayer(selId, 1),
                      ),
                      _ActionChip(
                        label: 'Send Back',
                        color: const Color(0xFF64748B),
                        onTap: () => ctrl.setZLayer(selId, -1),
                      ),
                      _ActionChip(
                        label: ov.locked ? 'Unlock' : 'Lock',
                        color: const Color(0xFFF59E0B),
                        onTap: () => ctrl.toggleElementLock(selId),
                      ),
                      _ActionChip(
                        label: '+Rect',
                        color: const Color(0xFFA855F7),
                        onTap: () => ctrl.addPresetComponent('rect'),
                      ),
                      _ActionChip(
                        label: '+Circle',
                        color: const Color(0xFFA855F7),
                        onTap: () => ctrl.addPresetComponent('ellipse'),
                      ),
                      _ActionChip(
                        label: '+Star',
                        color: const Color(0xFFA855F7),
                        onTap: () => ctrl.addPresetComponent('star'),
                      ),
                      _ActionChip(
                        label: '+Arrow',
                        color: const Color(0xFFA855F7),
                        onTap: () => ctrl.addPresetComponent('arrow'),
                      ),
                      _ActionChip(
                        label: '+Text',
                        color: const Color(0xFFA855F7),
                        onTap: () => ctrl.addPresetComponent('text'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Stage 1 · Per-Corner Radius, Live Padding & Layer Blend Modes',
                    style: TextStyle(
                      color: Color(0xFF93C5FD),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      _ActionChip(
                        key: const ValueKey('figma-corner-leaf'),
                        label: 'Leaf 24/4',
                        color: const Color(0xFF10B981),
                        onTap: () {
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(
                                    rTL: 24.0,
                                    rTR: 4.0,
                                    rBR: 24.0,
                                    rBL: 4.0,
                                  ),
                            );
                          }
                        },
                      ),
                      _ActionChip(
                        key: const ValueKey('figma-corner-top-pill'),
                        label: 'Top Pill',
                        color: const Color(0xFF38BDF8),
                        onTap: () {
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(
                                    rTL: 24.0,
                                    rTR: 24.0,
                                    rBR: 6.0,
                                    rBL: 6.0,
                                  ),
                            );
                          }
                        },
                      ),
                      _ActionChip(
                        key: const ValueKey('figma-corner-reset'),
                        label: 'Uniform R',
                        color: const Color(0xFF64748B),
                        onTap: () {
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(clearCornerRadii: true),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                  _SliderRow(
                    label: 'Padding',
                    valueText: '${ov.paddingDelta.toStringAsFixed(0)}dp',
                    value: ov.paddingDelta,
                    min: 0.0,
                    max: 24.0,
                    onChanged: (v) {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(paddingDelta: v),
                        );
                      }
                    },
                  ),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Blend ',
                        style: TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                      for (final bm in const [
                        (0, 'Normal'),
                        (1, 'Multiply'),
                        (2, 'Screen'),
                        (3, 'Overlay'),
                        (4, 'SoftLight'),
                        (5, 'Darken'),
                      ])
                        _TabChip(
                          key: ValueKey('figma-blend-${bm.$1}'),
                          label: bm.$2,
                          active: ov.blendModeIndex == bm.$1,
                          onTap: () {
                            for (final t in targets) {
                              ctrl.updateElement(
                                t,
                                ctrl
                                    .overrideFor(t)
                                    .copyWith(blendModeIndex: bm.$1),
                              );
                            }
                          },
                        ),
                    ],
                  ),
                  _SliderRow(
                    label: 'Squircle',
                    valueText: '${(ov.cornerSmoothing * 100).round()}%',
                    value: ov.cornerSmoothing,
                    min: 0.0,
                    max: 1.0,
                    onChanged: (v) {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(cornerSmoothing: v),
                        );
                      }
                    },
                  ),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Mask ',
                        style: TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                      for (final mk in const [
                        (0, 'None'),
                        (1, 'Circle'),
                        (2, 'Arch'),
                        (3, 'Diamond'),
                        (4, 'Hex'),
                        (5, 'Star'),
                      ])
                        _TabChip(
                          key: ValueKey('figma-mask-${mk.$1}'),
                          label: mk.$2,
                          active: ov.shapeMaskIndex == mk.$1,
                          onTap: () {
                            for (final t in targets) {
                              ctrl.updateElement(
                                t,
                                ctrl
                                    .overrideFor(t)
                                    .copyWith(shapeMaskIndex: mk.$1),
                              );
                            }
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Boolean ',
                        style: TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                      for (final bop in const [
                        (1, 'Union'),
                        (2, 'Subtract'),
                        (3, 'Intersect'),
                        (4, 'Exclude'),
                      ])
                        _ActionChip(
                          key: ValueKey('figma-bool-${bop.$1}'),
                          label: bop.$2,
                          color: const Color(0xFFA855F7),
                          onTap: () => ctrl.combineShapesBoolean(bop.$1),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Container(
                    key: const ValueKey('figma-dev-specs'),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF38BDF8).withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Dev Specs: ${ctrl.devSpecsCodeFor(selId)}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFBAE6FD),
                                  fontSize: 9,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            _TabChip(
                              key: const ValueKey('figma-codegen-mode'),
                              label: _showComposeCode ? 'Compose' : 'Flutter',
                              active: _showComposeCode,
                              onTap: () => setState(
                                () => _showComposeCode = !_showComposeCode,
                              ),
                            ),
                            const SizedBox(width: 4),
                            _ActionChip(
                              key: const ValueKey('figma-copy-code'),
                              label: 'Copy Code',
                              color: const Color(0xFF0EA5E9),
                              onTap: () => Clipboard.setData(
                                ClipboardData(
                                  text: ctrl.generateComponentCode(
                                    selId,
                                    compose: _showComposeCode,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ctrl.generateComponentCode(
                            selId,
                            compose: _showComposeCode,
                          ),
                          maxLines: 5,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFE0F2FE),
                            fontSize: 8.2,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Figma Variables Mode, True Boolean Ops & Comment Pins',
                    style: TextStyle(
                      color: Color(0xFF93C5FD),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final vm in ProEcosystemCatalog.variableModes)
                        _TabChip(
                          key: ValueKey('pro-var-mode-${vm.id}'),
                          label: vm.label,
                          active: ctrl.activeVariableModeId == vm.id,
                          onTap: () => ctrl.applyProVariableMode(vm),
                        ),
                      for (final bop in const [
                        (1, 'Union'),
                        (2, 'Subtract'),
                        (3, 'Intersect'),
                        (4, 'XOR'),
                      ])
                        _ActionChip(
                          key: ValueKey('pro-bool-op-${bop.$1}'),
                          label: '+ ${bop.$2}',
                          color: const Color(0xFF6366F1),
                          onTap: () => ctrl.spawnBooleanVectorShape(
                            bop.$1,
                            targetId: selId,
                          ),
                        ),
                      _ActionChip(
                        key: const ValueKey('pro-add-comment-btn'),
                        label: '+ Pin Comment (${ctrl.commentPins.length})',
                        color: const Color(0xFFF59E0B),
                        onTap: () => ctrl.addCommentPin(
                          selId,
                          'Polish $selId spacing & contrast',
                        ),
                      ),
                    ],
                  ),
                  if (ctrl.commentPins.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        for (final pin in ctrl.commentPins.take(3))
                          _TabChip(
                            label:
                                '${pin.resolved ? "✓" : "💬"} ${pin.targetId}',
                            active: !pin.resolved,
                            onTap: () => ctrl.toggleCommentResolved(pin.id),
                          ),
                        _ActionChip(
                          label: 'Clear Done',
                          color: const Color(0xFF64748B),
                          onTap: ctrl.clearResolvedComments,
                        ),
                      ],
                    ),
                  ],
                ] else if (_suiteTab == 1) ...[
                  const Text(
                    'Framer: Spring Physics, Hover/Tap Squeeze, Glass Blur & Screen Links',
                    style: TextStyle(color: Colors.white70, fontSize: 9.5),
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final mp in const [
                        ('Spring Pop', Color(0xFF22C55E)),
                        ('Float 3D', Color(0xFF38BDF8)),
                        ('Breathe', Color(0xFFF59E0B)),
                        ('Glow Pulse', Color(0xFFEC4899)),
                        ('Appear Slide', Color(0xFF8B5CF6)),
                        ('Shimmer', Color(0xFF14B8A6)),
                        ('Stop Anim', Color(0xFF64748B)),
                      ])
                        _ActionChip(
                          label: mp.$1,
                          color: mp.$2,
                          onTap: () =>
                              ctrl.applyFramerMotionPreset(targets, mp.$1),
                        ),
                      _ActionChip(
                        key: const ValueKey('framer-kpi-wave'),
                        label: 'KPI Wave',
                        color: const Color(0xFF06B6D4),
                        onTap: ctrl.cascadeFramerKpiWave,
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  _SliderRow(
                    label: 'Speed',
                    valueText: '${ov.animSpeed.toStringAsFixed(1)}x',
                    value: ov.animSpeed,
                    min: 0.25,
                    max: 3.0,
                    onChanged: (v) =>
                        ctrl.updateElement(selId, ov.copyWith(animSpeed: v)),
                  ),
                  _SliderRow(
                    label: 'Tap Squeeze',
                    valueText: '${ov.pressScale.toStringAsFixed(2)}x',
                    value: ov.pressScale,
                    min: 0.80,
                    max: 1.0,
                    onChanged: (v) =>
                        ctrl.updateElement(selId, ov.copyWith(pressScale: v)),
                  ),
                  _SliderRow(
                    label: 'Glass Blur',
                    valueText: '${ov.blur.toStringAsFixed(0)}dp',
                    value: ov.blur,
                    min: 0.0,
                    max: 20.0,
                    onChanged: (v) =>
                        ctrl.updateElement(selId, ov.copyWith(blur: v)),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Stage 2 · Spring Curves, Hover/Tap Lift & Stagger Delay',
                    style: TextStyle(
                      color: Color(0xFF93C5FD),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Curve ',
                        style: TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                      for (final cv in const [
                        (0, 'Ease'),
                        (1, 'Linear'),
                        (2, 'Bouncy'),
                        (3, 'Snappy'),
                        (4, 'Elastic'),
                      ])
                        _TabChip(
                          key: ValueKey('framer-curve-${cv.$1}'),
                          label: cv.$2,
                          active: ov.motionCurveIndex == cv.$1,
                          onTap: () {
                            for (final t in targets) {
                              ctrl.updateElement(
                                t,
                                ctrl
                                    .overrideFor(t)
                                    .copyWith(motionCurveIndex: cv.$1),
                              );
                            }
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  StudioSpringCurveGraph(
                    curveIndex: ov.motionCurveIndex,
                    stiffness: ov.springStiffness,
                    damping: ov.springDamping,
                  ),
                  _SliderRow(
                    label: 'Hover/Tap Lift',
                    valueText: '${ov.hoverLift.toStringAsFixed(0)}dp',
                    value: ov.hoverLift,
                    min: 0.0,
                    max: 12.0,
                    onChanged: (v) {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(hoverLift: v),
                        );
                      }
                    },
                  ),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Stagger ',
                        style: TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                      for (final dMs in const [0, 120, 240, 400])
                        _TabChip(
                          key: ValueKey('framer-delay-$dMs'),
                          label: '${dMs}ms',
                          active: ov.animDelayMs == dMs,
                          onTap: () {
                            for (final t in targets) {
                              ctrl.updateElement(
                                t,
                                ctrl.overrideFor(t).copyWith(animDelayMs: dMs),
                              );
                            }
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _TabChip(
                        key: const ValueKey('framer-spring-drag-toggle'),
                        label: ov.springDragEnabled
                            ? 'Physics Drag ✓'
                            : 'Physics Drag',
                        active: ov.springDragEnabled,
                        onTap: () {
                          final next = !ov.springDragEnabled;
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(springDragEnabled: next),
                            );
                          }
                        },
                      ),
                      _TabChip(
                        key: const ValueKey('framer-anim-once-toggle'),
                        label: ov.animOnce ? 'Appear Once ✓' : 'Appear Once',
                        active: ov.animOnce,
                        onTap: () {
                          final next = !ov.animOnce;
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl.overrideFor(t).copyWith(animOnce: next),
                            );
                          }
                        },
                      ),
                      _TabChip(
                        key: const ValueKey('framer-variant-toggle'),
                        label: ov.variantToggleEnabled
                            ? 'Variant State ✓'
                            : 'Variant State',
                        active: ov.variantToggleEnabled,
                        onTap: () {
                          final next = !ov.variantToggleEnabled;
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(variantToggleEnabled: next),
                            );
                          }
                        },
                      ),
                      for (final pt in const [
                        (null, 'none', 'Tint: Off'),
                        (0xFF10B981, 'emerald', 'Emerald Tint'),
                        (0xFF38BDF8, 'sky', 'Sky Tint'),
                        (0xFFF43F5E, 'rose', 'Rose Tint'),
                      ])
                        _TabChip(
                          key: ValueKey('framer-press-tint-${pt.$2}'),
                          label: pt.$3,
                          active: ov.pressBgColorValue == pt.$1,
                          onTap: () {
                            for (final t in targets) {
                              ctrl.updateElement(
                                t,
                                pt.$1 == null
                                    ? ctrl
                                          .overrideFor(t)
                                          .copyWith(clearPressBgColor: true)
                                    : ctrl
                                          .overrideFor(t)
                                          .copyWith(pressBgColorValue: pt.$1),
                              );
                            }
                          },
                        ),
                    ],
                  ),
                  _SliderRow(
                    label: 'Stiffness',
                    valueText: ov.springStiffness.toStringAsFixed(0),
                    value: ov.springStiffness,
                    min: 100.0,
                    max: 700.0,
                    onChanged: (v) {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(springStiffness: v),
                        );
                      }
                    },
                  ),
                  _SliderRow(
                    label: 'Damping',
                    valueText: ov.springDamping.toStringAsFixed(0),
                    value: ov.springDamping,
                    min: 6.0,
                    max: 45.0,
                    onChanged: (v) {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(springDamping: v),
                        );
                      }
                    },
                  ),
                  _SliderRow(
                    label: 'Parallax',
                    valueText: '${(ov.scrollParallax * 100).round()}%',
                    value: ov.scrollParallax,
                    min: -1.0,
                    max: 1.0,
                    onChanged: (v) {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(scrollParallax: v),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final mod in const [
                        (null, 'Link: None'),
                        ('overview', '→ Overview'),
                        ('attendance', '→ Attend'),
                        ('workouts', '→ Workouts'),
                        ('payments', '→ Payments'),
                        ('nutrition', '→ Store'),
                      ])
                        _TabChip(
                          label: mod.$2,
                          active: ov.tapModule == mod.$1,
                          onTap: () => ctrl.updateElement(
                            selId,
                            mod.$1 == null
                                ? ov.copyWith(clearTapModule: true)
                                : ov.copyWith(tapModule: mod.$1),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Stage 4 · Scroll-3D Storytelling & Sticky Pause Timeline',
                    style: TextStyle(
                      color: Color(0xFF7DD3FC),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      _TabChip(
                        key: const ValueKey('framer-scroll-story-toggle'),
                        label: ov.scrollStoryEnabled
                            ? 'Scroll-3D ✓'
                            : 'Scroll-3D Off',
                        active: ov.scrollStoryEnabled,
                        onTap: () {
                          final next = !ov.scrollStoryEnabled;
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(scrollStoryEnabled: next),
                            );
                          }
                        },
                      ),
                      for (final sp in const [
                        ('Swim + Pause', 'swim', Color(0xFF38BDF8)),
                        ('3D Orbit', 'orbit', Color(0xFFA855F7)),
                        ('Sticky Dock', 'dock', Color(0xFF10B981)),
                        ('Clear Story', 'clear', Color(0xFF64748B)),
                      ])
                        _ActionChip(
                          key: ValueKey('framer-story-${sp.$2}'),
                          label: sp.$1,
                          color: sp.$3,
                          onTap: () =>
                              ctrl.applyScrollStoryPreset(targets, sp.$1),
                        ),
                    ],
                  ),
                  _SliderRow(
                    label: 'Scrub Y',
                    valueText:
                        '${ctrl.studioScrollPreviewPx.round()}dp (${(computeScrollStoryProgress(ctrl.studioScrollPreviewPx, startPx: ov.scrollStartPx, endPx: ov.scrollEndPx, pauseStart: ov.scrollPauseStart, pauseEnd: ov.scrollPauseEnd) * 100).round()}%)',
                    value: ctrl.studioScrollPreviewPx,
                    min: 0.0,
                    max: 360.0,
                    onChanged: ctrl.setStudioScrollPreviewPx,
                  ),
                  if (ov.scrollStoryEnabled) ...[
                    _SliderRow(
                      label: 'Swim X',
                      valueText: '${ov.scrollEndDx.round()}dp',
                      value: ov.scrollEndDx,
                      min: -200.0,
                      max: 200.0,
                      onChanged: (v) {
                        for (final t in targets) {
                          ctrl.updateElement(
                            t,
                            ctrl.overrideFor(t).copyWith(scrollEndDx: v),
                          );
                        }
                      },
                    ),
                    _SliderRow(
                      label: 'Swim Y',
                      valueText: '${ov.scrollEndDy.round()}dp',
                      value: ov.scrollEndDy,
                      min: -240.0,
                      max: 240.0,
                      onChanged: (v) {
                        for (final t in targets) {
                          ctrl.updateElement(
                            t,
                            ctrl.overrideFor(t).copyWith(scrollEndDy: v),
                          );
                        }
                      },
                    ),
                    _SliderRow(
                      label: 'End 3D Yaw',
                      valueText: '${ov.scrollEndRotateY.round()}°',
                      value: ov.scrollEndRotateY,
                      min: -180.0,
                      max: 180.0,
                      onChanged: (v) {
                        for (final t in targets) {
                          ctrl.updateElement(
                            t,
                            ctrl.overrideFor(t).copyWith(scrollEndRotateY: v),
                          );
                        }
                      },
                    ),
                    _SliderRow(
                      label: 'End Scale',
                      valueText: '${ov.scrollEndScale.toStringAsFixed(2)}×',
                      value: ov.scrollEndScale,
                      min: 0.3,
                      max: 2.0,
                      onChanged: (v) {
                        for (final t in targets) {
                          ctrl.updateElement(
                            t,
                            ctrl.overrideFor(t).copyWith(scrollEndScale: v),
                          );
                        }
                      },
                    ),
                  ],
                  const SizedBox(height: 6),
                  const Text(
                    'Framer CMS Collection Binder & Breakpoint Cascade',
                    style: TextStyle(
                      color: Color(0xFF93C5FD),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (
                        var i = 0;
                        i < ProEcosystemCatalog.gymCmsItems.length;
                        i++
                      )
                        _ActionChip(
                          key: ValueKey('pro-cms-bind-$i'),
                          label:
                              'Bind: ${ProEcosystemCatalog.gymCmsItems[i].title}',
                          color: const Color(0xFF10B981),
                          onTap: () => ctrl.bindCmsItemToSelection(
                            ProEcosystemCatalog.gymCmsItems[i],
                          ),
                        ),
                      _TabChip(
                        key: const ValueKey('pro-breakpoint-isolate-btn'),
                        label: ctrl.isolateBreakpointOverrides
                            ? 'Breakpoint Isolate: ON'
                            : 'Breakpoint Isolate: OFF',
                        active: ctrl.isolateBreakpointOverrides,
                        onTap: ctrl.toggleIsolateBreakpointOverrides,
                      ),
                    ],
                  ),
                ] else if (_suiteTab == 2) ...[
                  const Text(
                    'Spline 3D: Live 3D Pitch/Yaw Camera, Isometric Depth & Lighting',
                    style: TextStyle(color: Colors.white70, fontSize: 9.5),
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final p3d in const [
                        ('Flat', Color(0xFF64748B)),
                        ('3D Card', Color(0xFF38BDF8)),
                        ('Iso Left', Color(0xFF818CF8)),
                        ('Iso Right', Color(0xFFA855F7)),
                        ('Hero Depth', Color(0xFF10B981)),
                      ])
                        _ActionChip(
                          label: p3d.$1,
                          color: p3d.$2,
                          onTap: () => ctrl.apply3DPreset(targets, p3d.$1),
                        ),
                    ],
                  ),
                  _SliderRow(
                    label: '3D Pitch X',
                    valueText: '${ov.tiltXDeg.toStringAsFixed(0)}°',
                    value: ov.tiltXDeg,
                    min: -35,
                    max: 35,
                    onChanged: (v) =>
                        ctrl.updateElement(selId, ov.copyWith(tiltXDeg: v)),
                  ),
                  _SliderRow(
                    label: '3D Yaw Y',
                    valueText: '${ov.tiltYDeg.toStringAsFixed(0)}°',
                    value: ov.tiltYDeg,
                    min: -35,
                    max: 35,
                    onChanged: (v) =>
                        ctrl.updateElement(selId, ov.copyWith(tiltYDeg: v)),
                  ),
                  _SliderRow(
                    label: '3D Shadow',
                    valueText: '${ov.shadowBlur.toStringAsFixed(0)}dp',
                    value: ov.shadowBlur,
                    min: 0,
                    max: 48,
                    onChanged: (v) =>
                        ctrl.updateElement(selId, ov.copyWith(shadowBlur: v)),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Stage 3 · 2D Orbit Gimbal, Z-Depth, Glass Frost & Specular Sheen',
                    style: TextStyle(
                      color: Color(0xFF93C5FD),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _SplineGimbalPad(
                        key: const ValueKey('spline-gimbal-pad'),
                        pitchDeg: ov.tiltXDeg,
                        yawDeg: ov.tiltYDeg,
                        onOrbit: (pitch, yaw) {
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(tiltXDeg: pitch, tiltYDeg: yaw),
                            );
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _SliderRow(
                              label: 'Z-Depth',
                              valueText: '${ov.depthZ.toStringAsFixed(0)}dp',
                              value: ov.depthZ,
                              min: -120,
                              max: 120,
                              onChanged: (v) {
                                for (final t in targets) {
                                  ctrl.updateElement(
                                    t,
                                    ctrl.overrideFor(t).copyWith(depthZ: v),
                                  );
                                }
                              },
                            ),
                            _SliderRow(
                              label: 'Z-Roll',
                              valueText:
                                  '${ov.rotationDeg.toStringAsFixed(0)}°',
                              value: ov.rotationDeg,
                              min: -180,
                              max: 180,
                              onChanged: (v) {
                                for (final t in targets) {
                                  ctrl.updateElement(
                                    t,
                                    ctrl
                                        .overrideFor(t)
                                        .copyWith(rotationDeg: v),
                                  );
                                }
                              },
                            ),
                            _SliderRow(
                              label: 'Glass Frost',
                              valueText: '${ov.frostBlur.toStringAsFixed(0)}dp',
                              value: ov.frostBlur,
                              min: 0,
                              max: 24,
                              onChanged: (v) {
                                for (final t in targets) {
                                  ctrl.updateElement(
                                    t,
                                    ctrl.overrideFor(t).copyWith(frostBlur: v),
                                  );
                                }
                              },
                            ),
                            _SliderRow(
                              label: 'Glass Fill',
                              valueText: '${(ov.glassOpacity * 100).round()}%',
                              value: ov.glassOpacity,
                              min: 0.0,
                              max: 0.92,
                              onChanged: (v) {
                                for (final t in targets) {
                                  ctrl.updateElement(
                                    t,
                                    ctrl
                                        .overrideFor(t)
                                        .copyWith(
                                          glassOpacity: v,
                                          frostBlur:
                                              ctrl.overrideFor(t).frostBlur > 0
                                              ? ctrl.overrideFor(t).frostBlur
                                              : 8.0,
                                        ),
                                  );
                                }
                              },
                            ),
                            _SliderRow(
                              label: 'Light Sheen',
                              valueText: '${(ov.specularSheen * 100).round()}%',
                              value: ov.specularSheen,
                              min: 0.0,
                              max: 1.0,
                              onChanged: (v) {
                                for (final t in targets) {
                                  ctrl.updateElement(
                                    t,
                                    ctrl
                                        .overrideFor(t)
                                        .copyWith(specularSheen: v),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Studio3DMeshPreview(
                        pitchDeg: ov.tiltXDeg,
                        yawDeg: ov.tiltYDeg,
                        rollDeg: ov.rotationDeg,
                        matcapPreset: ov.matcapPreset,
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'MatCap ',
                        style: TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                      for (final mc in const [
                        (0, 'None'),
                        (1, 'Chrome'),
                        (2, 'Clay'),
                        (3, 'Emerald'),
                        (4, 'Holo'),
                      ])
                        _TabChip(
                          key: ValueKey('spline-matcap-${mc.$1}'),
                          label: mc.$2,
                          active: ov.matcapPreset == mc.$1,
                          onTap: () {
                            for (final t in targets) {
                              ctrl.updateElement(
                                t,
                                ctrl
                                    .overrideFor(t)
                                    .copyWith(matcapPreset: mc.$1),
                              );
                            }
                          },
                        ),
                    ],
                  ),
                  _SliderRow(
                    label: 'Fresnel Rim',
                    valueText: '${(ov.fresnelRim * 100).round()}%',
                    value: ov.fresnelRim,
                    min: 0.0,
                    max: 1.0,
                    onChanged: (v) {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(fresnelRim: v),
                        );
                      }
                    },
                  ),
                  _SliderRow(
                    label: 'Perspective',
                    valueText:
                        '${(ov.perspectiveDepth * 1000).toStringAsFixed(1)}×',
                    value: ov.perspectiveDepth,
                    min: 0.0005,
                    max: 0.0040,
                    onChanged: (v) {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(perspectiveDepth: v),
                        );
                      }
                    },
                  ),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _TabChip(
                        key: const ValueKey('spline-follow-3d'),
                        label: ov.followCursor3D
                            ? 'Look-At 3D ✓'
                            : 'Look-At 3D',
                        active: ov.followCursor3D,
                        onTap: () {
                          final next = !ov.followCursor3D;
                          for (final t in targets) {
                            ctrl.updateElement(
                              t,
                              ctrl
                                  .overrideFor(t)
                                  .copyWith(followCursor3D: next),
                            );
                          }
                        },
                      ),
                      _ActionChip(
                        key: const ValueKey('spline-cloner-radial'),
                        label: 'Cloner: Radial ×5',
                        color: const Color(0xFF818CF8),
                        onTap: () => ctrl.cloneSplinePattern('radial'),
                      ),
                      _ActionChip(
                        key: const ValueKey('spline-cloner-grid'),
                        label: 'Cloner: Grid 2×2',
                        color: const Color(0xFFA855F7),
                        onTap: () => ctrl.cloneSplinePattern('grid'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Stage 4/5 · Directional Light Azimuth & 3D Extrude',
                    style: TextStyle(
                      color: Color(0xFF93C5FD),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final lp in const [
                        ('Top-Left', 'tl', Color(0xFF38BDF8)),
                        ('Top-Right', 'tr', Color(0xFF0EA5E9)),
                        ('Rim Back', 'rim', Color(0xFFA855F7)),
                        ('Flat', 'flat', Color(0xFF64748B)),
                      ])
                        _ActionChip(
                          key: ValueKey('spline-light-${lp.$2}'),
                          label: lp.$1,
                          color: lp.$3,
                          onTap: () => ctrl.applyLightPreset(targets, lp.$1),
                        ),
                    ],
                  ),
                  _SliderRow(
                    label: 'Light °',
                    valueText: '${ov.lightAzimuthDeg.round()}°',
                    value: ov.lightAzimuthDeg,
                    min: 0.0,
                    max: 360.0,
                    onChanged: (v) {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(lightAzimuthDeg: v),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Spline Events Graph (OnTap -> 3D / Bounce) & MatCap Presets',
                    style: TextStyle(
                      color: Color(0xFF93C5FD),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final ev in const [
                        ('Bounce', Color(0xFF22C55E)),
                        ('Flip3D', Color(0xFF38BDF8)),
                        ('Spin360', Color(0xFFA855F7)),
                        ('PulseGlow', Color(0xFFEC4899)),
                      ])
                        _ActionChip(
                          key: ValueKey('pro-spline-event-${ev.$1}'),
                          label: 'OnTap -> ${ev.$1}',
                          color: ev.$2,
                          onTap: () {
                            for (final t in targets) {
                              ctrl.setProEventRule(t, 'OnTap', ev.$1);
                            }
                          },
                        ),
                    ],
                  ),
                  _SliderRow(
                    label: '3D Extrude',
                    valueText: '${ov.extrudeDepth.toStringAsFixed(1)}dp',
                    value: ov.extrudeDepth,
                    min: 0.0,
                    max: 24.0,
                    onChanged: (v) {
                      for (final t in targets) {
                        ctrl.updateElement(
                          t,
                          ctrl.overrideFor(t).copyWith(extrudeDepth: v),
                        );
                      }
                    },
                  ),
                ] else if (_suiteTab == 3) ...[
                  const Text(
                    'Adobe XD: Style Tokens, Repeat Grid, Multi-Layer Art & Snapshot Pages',
                    style: TextStyle(color: Colors.white70, fontSize: 9.5),
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final sv in const [
                        ('Glass', Color(0xFF0EA5E9)),
                        ('Matte Dark', Color(0xFF334155)),
                        ('Outline', Color(0xFF10B981)),
                        ('Soft 3D', Color(0xFF6366F1)),
                      ])
                        _ActionChip(
                          label: sv.$1,
                          color: sv.$2,
                          onTap: () =>
                              ctrl.applyQuickStyleVariant(targets, sv.$1),
                        ),
                      _ActionChip(
                        label: 'Copy Style',
                        color: const Color(0xFF38BDF8),
                        onTap: () => ctrl.copyStyle(selId),
                      ),
                      _ActionChip(
                        label: 'Paste Style',
                        color: const Color(0xFF22C55E),
                        onTap: () {
                          for (final t in targets) {
                            ctrl.pasteStyle(t);
                          }
                        },
                      ),
                      for (final spd in const [
                        (220, 'XD 220ms'),
                        (380, 'XD 380ms'),
                        (560, 'XD 560ms'),
                      ])
                        _TabChip(
                          key: ValueKey('pro-xd-anim-${spd.$1}'),
                          label: spd.$2,
                          active: ctrl.xdAutoAnimateMs == spd.$1,
                          onTap: () => ctrl.setXdAutoAnimateMs(spd.$1),
                        ),
                      _ActionChip(
                        label: '+Layer Above',
                        color: const Color(0xFFA855F7),
                        onTap: () =>
                            ctrl.openAssetsForNewLayer(aboveContent: true),
                      ),
                      _ActionChip(
                        label: 'Clean Cache',
                        color: const Color(0xFFF59E0B),
                        onTap: ctrl.resetElementOverridesKeepTheme,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Stage 4 · Peer Sync, WCAG Contrast Guard, Prototype Flow & Device Frame',
                    style: TextStyle(
                      color: Color(0xFF93C5FD),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Builder(
                    builder: (_) {
                      final ratio = ctrl.contrastRatioForElement(selId);
                      final passAa = ratio >= 4.5;
                      final flows = ctrl.prototypeFlows;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _ActionChip(
                                key: const ValueKey('xd-sync-peers'),
                                label: 'Sync Peers',
                                color: const Color(0xFF06B6D4),
                                onTap: () => ctrl.syncStyleToPeerGroup(selId),
                              ),
                              Container(
                                key: const ValueKey('xd-wcag-badge'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: passAa
                                      ? const Color(0x3310B981)
                                      : const Color(0x33EF4444),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: passAa
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFFEF4444),
                                  ),
                                ),
                                child: Text(
                                  'WCAG ${ratio.toStringAsFixed(1)}:1 ${passAa ? 'AA ✓' : 'Low !'}',
                                  style: TextStyle(
                                    color: passAa
                                        ? const Color(0xFF6EE7B7)
                                        : const Color(0xFFFCA5A5),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              _ActionChip(
                                key: const ValueKey('xd-wcag-fix'),
                                label: 'Auto Contrast',
                                color: const Color(0xFF22C55E),
                                onTap: () => ctrl.autoFixWcagContrast(selId),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text(
                                'Viewport ',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 10,
                                ),
                              ),
                              for (final vp in const [
                                (0.0, 'Auto'),
                                (320.0, '320'),
                                (360.0, '360'),
                                (680.0, 'Tablet 680'),
                              ])
                                _TabChip(
                                  key: ValueKey('xd-vp-${vp.$1.toInt()}'),
                                  label: vp.$2,
                                  active: (ctrl.previewWidth - vp.$1).abs() < 1,
                                  onTap: () => ctrl.setPreviewWidth(vp.$1),
                                ),
                            ],
                          ),
                          if (flows.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Wrap(
                              spacing: 4,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                const Text(
                                  'Flow Map ',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 10,
                                  ),
                                ),
                                for (final f in flows)
                                  _ActionChip(
                                    label: '${f.key} → ${f.value}',
                                    color: const Color(0xFF8B5CF6),
                                    onTap: () =>
                                        ctrl.onPrototypeNavigate?.call(f.value),
                                  ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text(
                                'Repeat Grid ',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 10,
                                ),
                              ),
                              _ActionChip(
                                key: const ValueKey('xd-repeat-2x2'),
                                label: '2×2 Cards',
                                color: const Color(0xFF0EA5E9),
                                onTap: () =>
                                    ctrl.createRepeatGrid(cols: 2, rows: 2),
                              ),
                              _ActionChip(
                                key: const ValueKey('xd-repeat-3x2'),
                                label: '3×2 Menu',
                                color: const Color(0xFF8B5CF6),
                                onTap: () => ctrl.createRepeatGrid(
                                  cols: 3,
                                  rows: 2,
                                  gap: 8.0,
                                ),
                              ),
                              _ActionChip(
                                key: const ValueKey('xd-bind-gym'),
                                label: 'Bind: Gym',
                                color: const Color(0xFF10B981),
                                onTap: () => ctrl.bindRepeatGridBatchData(
                                  'HIIT 45m,Deadlift PR,Zone 2,Protein 165g,Sleep 8h,Streak 22d',
                                ),
                              ),
                              _ActionChip(
                                key: const ValueKey('xd-bind-offers'),
                                label: 'Bind: Offers',
                                color: const Color(0xFFF59E0B),
                                onTap: () => ctrl.bindRepeatGridBatchData(
                                  '5% SBI,Gold -20%,Free PT,Whey Deal,14d Freeze,VIP Gate',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Builder(
                            builder: (_) {
                              final lint = StudioLintEngine.audit(ctrl);
                              return Container(
                                key: const ValueKey('xd-canvas-lint-box'),
                                width: double.infinity,
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.28),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: lint.contrastWarnings == 0
                                        ? const Color(
                                            0xFF10B981,
                                          ).withValues(alpha: 0.45)
                                        : const Color(
                                            0xFFF59E0B,
                                          ).withValues(alpha: 0.6),
                                  ),
                                ),
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      'Canvas Lint ${lint.score}/100 · AA:${lint.contrastWarnings} · Hit:${lint.smallHitTargets}',
                                      style: const TextStyle(
                                        color: Color(0xFFBAE6FD),
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    _ActionChip(
                                      key: const ValueKey(
                                        'xd-lint-autofix-all',
                                      ),
                                      label: lint.contrastWarnings > 0
                                          ? 'Auto-Fix ${lint.contrastWarnings} Low'
                                          : 'Contrast OK',
                                      color: lint.contrastWarnings > 0
                                          ? const Color(0xFF22C55E)
                                          : const Color(0xFF0EA5E9),
                                      onTap: ctrl.autoFixAllWcagContrast,
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      );
                    },
                  ),
                ] else if (_suiteTab == 4) ...[
                  const Text(
                    'Google Stitch & 4-Platform Engine · Prompt-to-UI, Wireframe & Multi-Device',
                    style: TextStyle(color: Colors.white70, fontSize: 9.5),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('stitch-prompt-input'),
                          controller: _stitchPromptCtrl,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 7,
                            ),
                            hintText:
                                'Prompt: neon dark 3d / porcelain tablet / tv',
                            hintStyle: const TextStyle(
                              color: Colors.white38,
                              fontSize: 10,
                            ),
                            filled: true,
                            fillColor: Colors.black.withValues(alpha: 0.35),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(
                                color: Colors.white24,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _ActionChip(
                        key: const ValueKey('stitch-generate-btn'),
                        label: 'Generate',
                        color: const Color(0xFF10B981),
                        onTap: () => ctrl.applyStitchPrompt(
                          _stitchPromptCtrl.text.trim().isEmpty
                              ? 'Purely Yogurt 3D'
                              : _stitchPromptCtrl.text,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final sp in const [
                        ('Neon 3D', 'Obsidian Dark 3D Neon', Color(0xFFA855F7)),
                        (
                          'Porcelain',
                          'Porcelain Clean Minimal',
                          Color(0xFF38BDF8),
                        ),
                        (
                          'Framer Glass',
                          'Framer Motion Glass 3D',
                          Color(0xFF0EA5E9),
                        ),
                        ('TV Kiosk', 'Obsidian Dark TV 3D', Color(0xFFF59E0B)),
                      ])
                        _ActionChip(
                          key: ValueKey('stitch-preset-${sp.$1}'),
                          label: sp.$1,
                          color: sp.$3,
                          onTap: () {
                            _stitchPromptCtrl.text = sp.$2;
                            ctrl.applyStitchPrompt(sp.$2);
                          },
                        ),
                      _TabChip(
                        key: const ValueKey('stitch-wireframe-toggle'),
                        label: ctrl.wireframeMode
                            ? 'Wireframe Audit ✓'
                            : 'Wireframe Audit',
                        active: ctrl.wireframeMode,
                        onTap: ctrl.toggleWireframeMode,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Device ',
                        style: TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                      for (final dp in const [
                        (0, 'Phone 360'),
                        (1, 'Tablet 680'),
                        (2, 'Laptop 960'),
                        (3, 'TV D-Pad'),
                      ])
                        _TabChip(
                          key: ValueKey('stitch-device-${dp.$1}'),
                          label: dp.$2,
                          active: ctrl.studioDeviceProfile == dp.$1,
                          onTap: () => ctrl.setStudioDeviceProfile(dp.$1),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Stage 6/7 · Multi-Section AI Composer & StudioBridge Telemetry',
                    style: TextStyle(
                      color: Color(0xFF7DD3FC),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final ms in const [
                        ('Hero Bento', 'hero', Color(0xFF8B5CF6)),
                        ('Coaching Plans', 'coaching', Color(0xFF0EA5E9)),
                        ('Split Analytics', 'split', Color(0xFF10B981)),
                        ('Clear Stitch', 'clear', Color(0xFF64748B)),
                      ])
                        _ActionChip(
                          key: ValueKey('stitch-multi-${ms.$2}'),
                          label: ms.$1,
                          color: ms.$3,
                          onTap: () => ctrl.applyStitchMultiSection(ms.$1),
                        ),
                      _ActionChip(
                        key: const ValueKey('stitch-bridge-code-btn'),
                        label: 'AI Bridge JSON',
                        color: const Color(0xFF38BDF8),
                        onTap: ctrl.toggleCodePanel,
                      ),
                    ],
                  ),
                  if (ctrl.lastStitchSummary.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      ctrl.lastStitchSummary,
                      style: const TextStyle(
                        color: Color(0xFF6EE7B7),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ] else ...[
                  const Text(
                    'Canva Magic Studio & Instant Studio → User Live Sync',
                    style: TextStyle(color: Colors.white70, fontSize: 9.5),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      _ActionChip(
                        key: const ValueKey('canva-bg-remover-btn'),
                        label: '✂️ 1-Tap AI BG Remover',
                        color: const Color(0xFFEC4899),
                        onTap: () => _openQuickPhotoLab(context, ctrl),
                      ),
                      _ActionChip(
                        key: const ValueKey('canva-elements-shapes-btn'),
                        label: '+ Elements / Shapes',
                        color: const Color(0xFF8B5CF6),
                        onTap: ctrl.toggleShapesPanel,
                      ),
                      _ActionChip(
                        key: const ValueKey('canva-magic-layers-btn'),
                        label: 'Magic Layers',
                        color: const Color(0xFF0EA5E9),
                        onTap: ctrl.toggleLayersPanel,
                      ),
                      _ActionChip(
                        key: const ValueKey('canva-uploads-vault-btn'),
                        label: 'Uploads / Vault',
                        color: const Color(0xFF10B981),
                        onTap: ctrl.toggleAssetsTray,
                      ),
                      _ActionChip(
                        key: const ValueKey('sync-studio-to-user-btn'),
                        label: '⚡ Sync → User App',
                        color: const Color(0xFF22C55E),
                        onTap: () async {
                          final okLocal = await ctrl.publishLiveSyncToUser();
                          final pkg = await ctrl.exportLiveSyncPackageJson();
                          final okFleet = await FleetSyncService.instance
                              .pushSpecToFleet(pkg, reason: 'canva-sync');
                          if (context.mounted) {
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(
                                    okFleet
                                        ? 'Pushed live to BAD GYM User & cloud fleet!'
                                        : (okLocal
                                              ? 'Live synced locally to BAD GYM User!'
                                              : 'Live sync staged cleanly.'),
                                  ),
                                  duration: const Duration(milliseconds: 1600),
                                ),
                              );
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Canva Font Pairings (Apply to All / Selection)',
                    style: TextStyle(
                      color: Color(0xFF93C5FD),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final pair in const [
                        ('Outfit', 'Modern Sans'),
                        ('CinzelDecorative', 'Royal Serif'),
                        ('Bangers', 'Poster Bold'),
                        ('MouseMemoirs', 'Disney Display'),
                        ('Righteous', 'Cyber HUD'),
                      ])
                        _ActionChip(
                          label: pair.$2,
                          color: const Color(0xFF6366F1),
                          onTap: () {
                            for (final t in targets) {
                              ctrl.updateElement(
                                ctrl.textTargetFor(t),
                                ctrl
                                    .overrideFor(ctrl.textTargetFor(t))
                                    .copyWith(fontFamily: pair.$1),
                              );
                            }
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Responsive Canvas (Mobile / Tablet / Laptop / Desktop)',
                    style: TextStyle(
                      color: Color(0xFF93C5FD),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final dp in const [
                        (0, 'Phone 360'),
                        (1, 'Tablet 680'),
                        (2, 'Laptop 960'),
                        (3, 'Desktop / TV'),
                      ])
                        _TabChip(
                          label: dp.$2,
                          active: ctrl.studioDeviceProfile == dp.$1,
                          onTap: () => ctrl.setStudioDeviceProfile(dp.$1),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Pinterest Visual DNA & 360/420dp Reference Decoder',
                    style: TextStyle(
                      color: Color(0xFFFDE68A),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (
                        var i = 0;
                        i < ReferenceUiDecoder.kPinterestExtractedThemes.length;
                        i++
                      )
                        _ActionChip(
                          key: ValueKey('pinterest-theme-btn-$i'),
                          label: ReferenceUiDecoder
                              .kPinterestExtractedThemes[i]
                              .name,
                          color: const Color(0xFFEC4899),
                          onTap: () => ctrl.applyDecodedReferenceTheme(
                            ReferenceUiDecoder.kPinterestExtractedThemes[i],
                            fontScale: 0.94,
                          ),
                        ),
                      _ActionChip(
                        key: const ValueKey('decode-latest-upload-btn'),
                        label: ctrl.uploadedImages.isEmpty
                            ? 'Decode Upload (420->360)'
                            : 'Decode Upload -> Theme',
                        color: const Color(0xFFF59E0B),
                        onTap: () async {
                          if (ctrl.uploadedImages.isEmpty) {
                            ctrl.openGalleryInAssetsTray();
                            return;
                          }
                          final dna = await ctrl
                              .decodeUploadedScreenshotToTheme(
                                ctrl.uploadedImages.last,
                                assumedSourceWidthDp: 420,
                              );
                          if (context.mounted && dna != null) {
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${dna.metrics.summary} (${dna.surfaceHint})',
                                  ),
                                  duration: const Duration(milliseconds: 1800),
                                ),
                              );
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Canva Magic Resize (Auto Font & Viewport Scale)',
                    style: TextStyle(
                      color: Color(0xFFC4B5FD),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final mr in ReferenceUiDecoder.kMagicResizePresets)
                        _ActionChip(
                          key: ValueKey('magic-resize-btn-${mr.id}'),
                          label: mr.label,
                          color: const Color(0xFF7C3AED),
                          onTap: () {
                            ctrl.setStudioDeviceProfile(mr.deviceProfileIndex);
                            ctrl.setPreviewWidth(mr.widthDp);
                            ctrl.update(fontScale: mr.fontScale);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _FleetSyncConsoleCard(ctrl: ctrl),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: const Text(
                      'Shared Phone Vault: /sdcard/Download/BADGYM_ASSETS_INBOX/shared_vault/\nBoth Studio & BAD GYM User read this folder directly without APK bloat.',
                      style: TextStyle(color: Color(0xFFBAE6FD), fontSize: 9.0),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Stage 3 Spline 2D Orbital Gimbal Trackpad: touch or drag to orbit 3D Pitch/Yaw.
class _SplineGimbalPad extends StatelessWidget {
  const _SplineGimbalPad({
    super.key,
    required this.pitchDeg,
    required this.yawDeg,
    required this.onOrbit,
  });

  final double pitchDeg;
  final double yawDeg;
  final void Function(double pitchDeg, double yawDeg) onOrbit;

  static const double _size = 86.0;

  void _updateFromLocal(Offset localPos) {
    const r = _size / 2;
    final nx = ((localPos.dx - r) / r).clamp(-1.0, 1.0);
    final ny = ((localPos.dy - r) / r).clamp(-1.0, 1.0);
    onOrbit(-ny * 35.0, nx * 35.0);
  }

  @override
  Widget build(BuildContext context) {
    const r = _size / 2;
    final px = (yawDeg / 35.0).clamp(-1.0, 1.0) * (r - 10);
    final py = (-pitchDeg / 35.0).clamp(-1.0, 1.0) * (r - 10);
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) => _updateFromLocal(e.localPosition),
      onPointerMove: (e) => _updateFromLocal(e.localPosition),
      child: GestureDetector(
        onDoubleTap: () => onOrbit(0.0, 0.0),
        child: Tooltip(
          message: 'Drag to orbit 3D camera • Double-tap reset',
          child: Container(
            width: _size,
            height: _size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                colors: [Color(0xFF1E293B), Color(0xFF090F1E)],
              ),
              border: Border.all(
                color: const Color(0xFF38BDF8).withValues(alpha: 0.72),
                width: 1.4,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(width: _size - 16, height: 1, color: Colors.white12),
                Container(width: 1, height: _size - 16, color: Colors.white12),
                Transform.translate(
                  offset: Offset(px, py),
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF38BDF8),
                      border: Border.all(color: Colors.white, width: 1.4),
                      boxShadow: const [
                        BoxShadow(color: Color(0xAA38BDF8), blurRadius: 8),
                      ],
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

/// Builds a closed geometric [Path] in `(w × h)` box coordinates for any
/// primitive [StudioShapeKind], reused across shape masks & Figma Boolean Ops.
Path buildStudioShapePath(
  StudioShapeKind kind,
  double w,
  double h, {
  int sides = 6,
}) {
  final path = Path();
  switch (kind) {
    case StudioShapeKind.ellipse:
    case StudioShapeKind.glowOrb:
      path.addOval(Rect.fromLTWH(0, 0, w, h));
    case StudioShapeKind.triangle:
      path
        ..moveTo(w / 2, 0)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
    case StudioShapeKind.star:
      final cx = w / 2;
      final cy = h / 2;
      final outer = math.min(w, h) * 0.48;
      final inner = outer * 0.45;
      for (var i = 0; i < 10; i++) {
        final angle = -math.pi / 2 + i * math.pi / 5;
        final rad = i.isEven ? outer : inner;
        final px = cx + rad * math.cos(angle);
        final py = cy + rad * math.sin(angle);
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      path.close();
    case StudioShapeKind.polygon:
      final n = sides.clamp(3, 12);
      final cx = w / 2;
      final cy = h / 2;
      final rad = math.min(w, h) * 0.48;
      for (var i = 0; i < n; i++) {
        final angle = -math.pi / 2 + i * 2 * math.pi / n;
        final px = cx + rad * math.cos(angle);
        final py = cy + rad * math.sin(angle);
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      path.close();
    case StudioShapeKind.arrow:
      path
        ..moveTo(0, h * 0.28)
        ..lineTo(w * 0.62, h * 0.28)
        ..lineTo(w * 0.62, 0)
        ..lineTo(w, h / 2)
        ..lineTo(w * 0.62, h)
        ..lineTo(w * 0.62, h * 0.72)
        ..lineTo(0, h * 0.72)
        ..close();
    case StudioShapeKind.rect:
    case StudioShapeKind.pill:
    case StudioShapeKind.ribbon:
    case StudioShapeKind.wave:
    case StudioShapeKind.flowerBlob:
    case StudioShapeKind.starburst:
    case StudioShapeKind.rayBurst:
    case StudioShapeKind.archWindow:
    case StudioShapeKind.sCurveSplit:
    case StudioShapeKind.neumorphCard:
    case StudioShapeKind.leafBanner:
      path.addRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(0, 0, w, h),
          topLeft: Radius.circular(math.min(w, h) * 0.34),
          topRight: const Radius.circular(3.0),
          bottomRight: Radius.circular(math.min(w, h) * 0.34),
          bottomLeft: const Radius.circular(3.0),
        ),
      );
    case StudioShapeKind.waterSplash:
      path
        ..moveTo(w * 0.14, h * 0.45)
        ..cubicTo(w * 0.02, h * 0.18, w * 0.34, h * 0.02, w * 0.56, h * 0.12)
        ..cubicTo(w * 0.86, h * 0.05, w * 0.99, h * 0.32, w * 0.86, h * 0.58)
        ..cubicTo(w * 0.96, h * 0.86, w * 0.68, h * 0.98, w * 0.44, h * 0.88)
        ..cubicTo(w * 0.18, h * 0.96, w * 0.04, h * 0.72, w * 0.14, h * 0.45)
        ..close();
    case StudioShapeKind.capsulePortal:
    case StudioShapeKind.neonBacklitCard:
    case StudioShapeKind.goldRingBadge:
    case StudioShapeKind.mosaicTile:
    case StudioShapeKind.line:
    case StudioShapeKind.text:
    case StudioShapeKind.pen:
      path.addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, w, h),
          Radius.circular(kind == StudioShapeKind.pill ? h / 2 : 10),
        ),
      );
  }
  return path;
}

/// Figma Shape Mask Clipper (`1=Circle`, `2=Arch`, `3=Diamond`, `4=Hex`, `5=Star`).
class _FigmaShapeMaskClipper extends CustomClipper<Path> {
  const _FigmaShapeMaskClipper(this.maskIndex);

  final int maskIndex;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    switch (maskIndex) {
      case 1:
        return buildStudioShapePath(StudioShapeKind.ellipse, w, h);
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
      case 4:
        return buildStudioShapePath(StudioShapeKind.polygon, w, h, sides: 6);
      case 5:
        return buildStudioShapePath(StudioShapeKind.star, w, h);
      default:
        return Path()..addRect(Rect.fromLTWH(0, 0, w, h));
    }
  }

  @override
  bool shouldReclip(covariant _FigmaShapeMaskClipper oldClipper) =>
      oldClipper.maskIndex != maskIndex;
}

/// Renders Figma Boolean Vector Path Operations (`Path.combine`) on canvas.
class _BooleanVectorShapePainter extends CustomPainter {
  const _BooleanVectorShapePainter({
    required this.primaryKind,
    required this.secondaryKind,
    required this.opIndex,
    required this.offsetX,
    required this.offsetY,
    required this.sides,
    required this.fill,
    this.gradientTo,
    required this.stroke,
    required this.strokeWidth,
  });

  final StudioShapeKind primaryKind;
  final StudioShapeKind secondaryKind;
  final int opIndex;
  final double offsetX;
  final double offsetY;
  final int sides;
  final Color fill;
  final Color? gradientTo;
  final Color stroke;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final p1 = buildStudioShapePath(
      primaryKind,
      size.width,
      size.height,
      sides: sides,
    );
    final p2 = buildStudioShapePath(
      secondaryKind,
      size.width * 0.78,
      size.height * 0.78,
      sides: sides,
    ).shift(Offset(offsetX, offsetY));
    final op = switch (opIndex) {
      1 => PathOperation.union,
      2 => PathOperation.difference,
      3 => PathOperation.intersect,
      _ => PathOperation.xor,
    };
    final result = Path.combine(op, p1, p2);
    final paint = Paint()..style = PaintingStyle.fill;
    if (gradientTo != null) {
      paint.shader = LinearGradient(
        colors: [fill, gradientTo!],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    } else {
      paint.color = fill;
    }
    canvas.drawPath(result, paint);
    if (strokeWidth > 0) {
      canvas.drawPath(
        result,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = stroke
          ..strokeWidth = strokeWidth,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BooleanVectorShapePainter old) =>
      old.primaryKind != primaryKind ||
      old.secondaryKind != secondaryKind ||
      old.opIndex != opIndex ||
      old.offsetX != offsetX ||
      old.offsetY != offsetY ||
      old.fill != fill ||
      old.gradientTo != gradientTo ||
      old.stroke != stroke ||
      old.strokeWidth != strokeWidth;
}

/// Compact floating progress badge visible when AI Copilot is running or has
/// completed a recent scoped edit while minimized/closed (`1-tap Maximize`).
class _AiFloatingProgressPill extends StatelessWidget {
  const _AiFloatingProgressPill({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  Widget build(BuildContext context) {
    final engine = StudioAiCopilotEngine.instance;
    return ListenableBuilder(
      listenable: engine,
      builder: (context, _) {
        if (!ctrl.enabled || ctrl.aiPanelOpen || !engine.hasProgressBanner) {
          return const SizedBox.shrink();
        }
        return Positioned(
          right: 10,
          top: ctrl.showHudBanner ? 48 : 8,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: const ValueKey('ai-floating-progress-pill'),
              borderRadius: BorderRadius.circular(14),
              onTap: ctrl.toggleAiPanel,
              child: Container(
                width: 196,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.90),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: engine.isBusy
                        ? const Color(0xFF38BDF8)
                        : const Color(0xFF22C55E),
                    width: 1.1,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          engine.isBusy
                              ? Icons.auto_awesome_rounded
                              : Icons.check_circle_rounded,
                          size: 13,
                          color: engine.isBusy
                              ? const Color(0xFF38BDF8)
                              : const Color(0xFF4ADE80),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            '${engine.selectedModel.shortLabel} · ${engine.stageLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.open_in_full_rounded,
                          size: 12,
                          color: Color(0xFF94A3B8),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: engine.isBusy
                            ? engine.progress.clamp(0.05, 1.0)
                            : 1.0,
                        minHeight: 3.5,
                        backgroundColor: Colors.white12,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          engine.isBusy
                              ? const Color(0xFF38BDF8)
                              : const Color(0xFF22C55E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Interactive in-app Multi-Model AI Copilot Drawer with scoped micro-context
/// patching, Reference UI visual compare upload, live progress bar, and
/// optional Termux local bridge (`127.0.0.1:8765`).
class _AiCopilotDrawerPanel extends StatefulWidget {
  const _AiCopilotDrawerPanel({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<_AiCopilotDrawerPanel> createState() => _AiCopilotDrawerPanelState();
}

class _AiCopilotDrawerPanelState extends State<_AiCopilotDrawerPanel> {
  final TextEditingController _promptCtrl = TextEditingController();
  final TextEditingController _keyCtrl = TextEditingController();
  final TextEditingController _urlCtrl = TextEditingController();
  bool _showSetup = false;

  @override
  void initState() {
    super.initState();
    final engine = StudioAiCopilotEngine.instance;
    engine.loadConfig().then((_) {
      if (mounted) _syncCredentialInputs();
      engine.startAutoBridgeLoop();
    });
    _syncCredentialInputs();
  }

  void _syncCredentialInputs() {
    final engine = StudioAiCopilotEngine.instance;
    _keyCtrl.text = switch (engine.selectedModel) {
      StudioAiModelId.geminiFlash ||
      StudioAiModelId.geminiPro => engine.geminiKey,
      StudioAiModelId.claudeSonnet => engine.anthropicKey,
      StudioAiModelId.gpt4o => engine.openAiKey,
      StudioAiModelId.customEndpoint => engine.customApiKey,
      StudioAiModelId.geminiHydrogen ||
      StudioAiModelId.geminiHelium ||
      StudioAiModelId.termuxBridge => '',
    };
    _urlCtrl.text =
        (engine.selectedModel == StudioAiModelId.termuxBridge ||
            engine.selectedModel == StudioAiModelId.geminiHydrogen ||
            engine.selectedModel == StudioAiModelId.geminiHelium)
        ? engine.termuxBridgeUrl
        : engine.customEndpointUrl;
  }

  @override
  void dispose() {
    StudioAiCopilotEngine.instance.stopAutoBridgeLoop();
    _promptCtrl.dispose();
    _keyCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickReferenceImage() async {
    try {
      const channel = MethodChannel('bad_gym/asset_picker');
      final picked = await channel.invokeMethod<String>('pickImage', {
        'folder': 'ai_refs',
      });
      if (picked != null && picked.isNotEmpty) {
        StudioAiCopilotEngine.instance.setReferenceImagePath(picked);
        return;
      }
    } catch (_) {}
    final bundled = widget.ctrl.bundledAssets.isNotEmpty
        ? widget.ctrl.bundledAssets
        : kBundledStudioAssets;
    final fallback = widget.ctrl.uploadedImages.isNotEmpty
        ? widget.ctrl.uploadedImages.first
        : (bundled.isNotEmpty ? bundled.first : null);
    if (fallback != null) {
      StudioAiCopilotEngine.instance.setReferenceImagePath(fallback);
    }
  }

  void _saveCredentials() {
    final engine = StudioAiCopilotEngine.instance;
    final keyVal = _keyCtrl.text.trim();
    final urlVal = _urlCtrl.text.trim();
    switch (engine.selectedModel) {
      case StudioAiModelId.geminiFlash:
      case StudioAiModelId.geminiPro:
        engine.updateCredentials(geminiKey: keyVal);
        break;
      case StudioAiModelId.claudeSonnet:
        engine.updateCredentials(anthropicKey: keyVal);
        break;
      case StudioAiModelId.gpt4o:
        engine.updateCredentials(openAiKey: keyVal);
        break;
      case StudioAiModelId.customEndpoint:
        engine.updateCredentials(
          customApiKey: keyVal,
          customEndpointUrl: urlVal,
        );
        break;
      case StudioAiModelId.geminiHydrogen:
      case StudioAiModelId.geminiHelium:
      case StudioAiModelId.termuxBridge:
        engine.updateCredentials(termuxBridgeUrl: urlVal);
        break;
    }
    setState(() => _showSetup = false);
  }

  Future<void> _runPrompt(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _promptCtrl.clear();
    await StudioAiCopilotEngine.instance.runCommand(widget.ctrl, trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final engine = StudioAiCopilotEngine.instance;
    final collab = StudioCollabEngine.instance;
    final alerts = AiAlertService.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([engine, collab, alerts]),
      builder: (context, _) {
        if (engine.lastVoiceTranscript.isNotEmpty) {
          final spoken = engine.lastVoiceTranscript;
          engine.consumeLastVoiceTranscript();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _promptCtrl.text != spoken) {
              _promptCtrl.text = spoken;
              _promptCtrl.selection = TextSelection.collapsed(
                offset: spoken.length,
              );
            }
          });
        }
        final activeMeta = engine.liveModels
            .cast<Map<String, dynamic>?>()
            .firstWhere(
              (m) => m?['id']?.toString() == engine.selectedLiveModelId,
              orElse: () => null,
            );
        final activeName =
            activeMeta?['name']?.toString() ?? engine.selectedModel.label;
        final activeRating = activeMeta?['rating']?.toString() ?? '9.9';
        final activeSpeed =
            activeMeta?['speed']?.toString() ??
            (engine.turboMode ? 'Turbo' : 'Deep');
        final scoped = StudioBridgeEngine.exportScopedElementContext(
          ctrl,
          hasReferenceImage: engine.referenceImagePath != null,
        );
        final tokenStats =
            scoped['tokenStats'] as Map<String, dynamic>? ?? const {};
        final scopedTok = tokenStats['scopedTokens'] ?? 0;
        final savedPct = tokenStats['savedPercent'] ?? 0;
        final maxH =
            ctrl.panelSize?.height ??
            (MediaQuery.sizeOf(context).height * 0.56).clamp(320.0, 440.0);

        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Pinned header bar: always stays visible even when scrolled down
                // so Stop/Mic OFF, Target & Undo are always 1 tap away.
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFF0F172A,
                          ).withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: const Color(
                              0xFF38BDF8,
                            ).withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          'Target: ${ctrl.selectedId ?? "Canvas"} · ~$scopedTok tok ($savedPct% saved)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFBAE6FD),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    if (engine.isVoiceListening) ...[
                      const SizedBox(width: 4),
                      _HeaderBtn(
                        key: const ValueKey('ai-pinned-mic-stop-btn'),
                        label: '⏹️ Mic OFF',
                        color: const Color(0xFFEF4444),
                        onTap: engine.stopVoiceCommand,
                      ),
                    ],
                    const SizedBox(width: 4),
                    _HeaderBtn(
                      label: _showSetup ? 'Hide Key' : 'API / URL',
                      color: const Color(0xFF38BDF8),
                      onTap: () {
                        _syncCredentialInputs();
                        setState(() => _showSetup = !_showSetup);
                      },
                    ),
                    const SizedBox(width: 3),
                    _HeaderBtn(
                      key: const ValueKey('ai-open-team-btn'),
                      label:
                          'Team (${StudioCollabEngine.instance.pendingCount})',
                      color: const Color(0xFFA78BFA),
                      onTap: ctrl.toggleTeamPanel,
                    ),
                    const SizedBox(width: 3),
                    _HeaderBtn(
                      label: 'Undo',
                      color: const Color(0xFFFACC15),
                      onTap: () {
                        if (ctrl.canUndo) ctrl.undo();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                LinearProgressIndicator(
                  key: const ValueKey('ai-copilot-progress-bar'),
                  value: engine.isBusy
                      ? engine.progress.clamp(0.05, 1.0)
                      : (engine.history.isNotEmpty ? 1.0 : 0.0),
                  minHeight: 4,
                  backgroundColor: Colors.white12,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    engine.isBusy
                        ? const Color(0xFF38BDF8)
                        : const Color(0xFF22C55E),
                  ),
                ),
                const SizedBox(height: 4),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$activeName · ★$activeRating · $activeSpeed · ${engine.stageLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFE2E8F0),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: TextField(
                                key: const ValueKey('ai-copilot-prompt-field'),
                                controller: _promptCtrl,
                                minLines: 2,
                                maxLines: 5,
                                keyboardType: TextInputType.multiline,
                                textInputAction: TextInputAction.newline,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  height: 1.3,
                                ),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 7,
                                  ),
                                  hintText:
                                      'लंबा कमांड लिखें या बोलें... (e.g. "kya khula hai?" / "background glass lagao")',
                                  hintStyle: TextStyle(
                                    color: Color(0xFF94A3B8),
                                    fontSize: 10.2,
                                  ),
                                  filled: true,
                                  fillColor: Color(0xE60B1220),
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _ActionChip(
                                  key: const ValueKey('ai-voice-mic-btn'),
                                  label: engine.isVoiceListening
                                      ? '⏹️ Stop ${engine.voiceDurationSec}s'
                                      : '🎙️ Voice',
                                  color: engine.isVoiceListening
                                      ? const Color(0xFFEF4444)
                                      : const Color(0xFF38BDF8),
                                  onTap: () {
                                    if (engine.isVoiceListening) {
                                      engine.stopVoiceCommand();
                                    } else {
                                      engine.startVoiceCommand(ctrl);
                                    }
                                  },
                                ),
                                const SizedBox(height: 4),
                                _ActionChip(
                                  key: const ValueKey('ai-copilot-run-btn'),
                                  label: engine.activeJobCount > 0
                                      ? 'Send (${engine.activeJobCount}) ➤'
                                      : 'Send ➤',
                                  color: const Color(0xFF22C55E),
                                  onTap: () => _runPrompt(_promptCtrl.text),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Container(
                          key: const ValueKey('ai-mic-status-bar'),
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: engine.isVoiceListening
                                ? const Color(0x887F1D1D)
                                : const Color(0xB30B1220),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: engine.isVoiceListening
                                  ? const Color(0xFFFCA5A5)
                                  : Colors.white24,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: engine.isVoiceListening
                                          ? const Color(0xFFEF4444)
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      engine.isVoiceListening
                                          ? 'MIC ON · ${engine.voiceDurationSec}s (Continuous)'
                                          : 'MIC OFF · Tap 🎙️ Voice for long speech',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: engine.isVoiceListening
                                            ? const Color(0xFFFECACA)
                                            : const Color(0xFFCBD5E1),
                                        fontSize: 9.2,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  if (engine.isVoiceListening) ...[
                                    const SizedBox(width: 6),
                                    SizedBox(
                                      width: 38,
                                      height: 5,
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(99),
                                        child: LinearProgressIndicator(
                                          value: engine.voiceRms.clamp(
                                            0.12,
                                            1.0,
                                          ),
                                          backgroundColor: Colors.white24,
                                          valueColor:
                                              const AlwaysStoppedAnimation<
                                                Color
                                              >(Color(0xFF4ADE80)),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (engine.isVoiceListening) ...[
                                const SizedBox(height: 4),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxHeight: 90,
                                  ),
                                  child: SingleChildScrollView(
                                    child: Text(
                                      engine.voicePartialText.isEmpty
                                          ? 'सुन रहा हूँ — आराम से पूरा लंबा वाक्य बोलें...'
                                          : engine.voicePartialText,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        height: 1.3,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 5,
                          runSpacing: 4,
                          children: [
                            for (final model in StudioAiModelId.values)
                              _TabChip(
                                key: ValueKey('ai-model-chip-${model.name}'),
                                label: model.shortLabel,
                                active: engine.selectedModel == model,
                                onTap: () {
                                  engine.setSelectedModel(model);
                                  _syncCredentialInputs();
                                  engine.probeTermuxBridge();
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Container(
                          key: const ValueKey('ai-termux-cli-bar'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xEC0F172A),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: engine.bridgeOnline
                                  ? const Color(
                                      0xFF22C55E,
                                    ).withValues(alpha: 0.75)
                                  : const Color(
                                      0xFFF59E0B,
                                    ).withValues(alpha: 0.75),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: engine.bridgeOnline
                                          ? const Color(0xFF22C55E)
                                          : const Color(0xFFF59E0B),
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      engine.bridgeOnline
                                          ? 'AntiGem Live · ${engine.accountLabel}'
                                          : (engine.bridgeProbing
                                                ? 'Checking AntiGem Bridge...'
                                                : 'Bridge Offline · Probe / Termux start'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFFE2E8F0),
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  _HeaderBtn(
                                    key: const ValueKey('ai-bridge-probe-btn'),
                                    label: engine.bridgeProbing
                                        ? '...'
                                        : 'Probe',
                                    color: const Color(0xFF38BDF8),
                                    onTap: () {
                                      engine.probeTermuxBridge();
                                      engine.refreshLiveModels();
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Model: $activeName (★$activeRating · $activeSpeed) · Think:${engine.thinkingEffort.toUpperCase()} · ${engine.turboMode ? 'TURBO' : 'DEEP'} · ${engine.fullAccess ? 'FULL ACCESS' : 'SAFE'}\n'
                                'Session: ${engine.sessionTitle}${engine.archivedContextFiles > 0 ? ' · CompCtx:${engine.archivedContextFiles} (~${engine.compressedContextTokens}tok)' : ''}'
                                '${engine.repoVersion.isNotEmpty ? ' · ${engine.repoVersion}' : ''}\n'
                                'APK Folder: /sdcard/Download/BADGYM_APP/bad-gym-latest.apk',
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF93C5FD),
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    _TabChip(
                                      key: const ValueKey(
                                        'ai-auto-send-toggle',
                                      ),
                                      label: engine.autoSendVoice
                                          ? 'Voice Auto-Send ✓'
                                          : 'Voice Manual Send',
                                      active: engine.autoSendVoice,
                                      onTap: () => engine.setAutoSendVoice(
                                        !engine.autoSendVoice,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    _TabChip(
                                      key: const ValueKey('ai-mouse-toggle'),
                                      label: collab.pinAiCursorVisible
                                          ? '🖱️ AI Mouse ON'
                                          : '🖱️ AI Mouse',
                                      active: collab.pinAiCursorVisible,
                                      onTap: () =>
                                          collab.togglePinAiCursor(ctrl),
                                    ),
                                    const SizedBox(width: 4),
                                    _TabChip(
                                      key: const ValueKey('ai-notif-perm-chip'),
                                      label:
                                          alerts.settings.notificationPermission
                                          ? '🔔 Alert Perm ✓'
                                          : '🔔 Enable Alert',
                                      active: alerts
                                          .settings
                                          .notificationPermission,
                                      onTap: alerts.requestPermission,
                                    ),
                                    const SizedBox(width: 4),
                                    _TabChip(
                                      label:
                                          'OpenCode ${engine.authReady['opencode'] != false ? '✓' : '·'} · Codex ${engine.authReady['codex'] == true ? '✓' : '·'} · AGY ✓ · Claude ${engine.authReady['claude'] == true ? '✓' : 'Login'}',
                                      active: engine.bridgeOnline,
                                      onTap: engine.probeTermuxBridge,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 5),
                              SingleChildScrollView(
                                key: const ValueKey('ai-capacity-bar'),
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    for (final lvl in const [
                                      ('low', 'Low'),
                                      ('medium', 'Med'),
                                      ('high', 'High'),
                                      ('xhigh', 'XHigh'),
                                      ('max', 'Ultra'),
                                    ])
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          right: 4,
                                        ),
                                        child: _TabChip(
                                          key: ValueKey('ai-effort-${lvl.$1}'),
                                          label: 'Think:${lvl.$2}',
                                          active:
                                              engine.thinkingEffort == lvl.$1,
                                          onTap: () =>
                                              engine.setThinkingEffort(lvl.$1),
                                        ),
                                      ),
                                    Padding(
                                      padding: const EdgeInsets.only(right: 4),
                                      child: _TabChip(
                                        key: const ValueKey('ai-turbo-toggle'),
                                        label: engine.turboMode
                                            ? '⚡ Turbo ON'
                                            : 'Turbo Off',
                                        active: engine.turboMode,
                                        onTap: () => engine.setTurboMode(
                                          !engine.turboMode,
                                        ),
                                      ),
                                    ),
                                    _TabChip(
                                      key: const ValueKey(
                                        'ai-full-access-toggle',
                                      ),
                                      label: engine.fullAccess
                                          ? '🔓 Full Access'
                                          : '🔒 Safe Ask',
                                      active: engine.fullAccess,
                                      onTap: () => engine.setFullAccess(
                                        !engine.fullAccess,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 5),
                              SingleChildScrollView(
                                key: const ValueKey('ai-live-models-bar'),
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    for (final item in engine.liveModels.take(
                                      12,
                                    ))
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          right: 4,
                                        ),
                                        child: _TabChip(
                                          key: ValueKey(
                                            'ai-live-model-${item['id']}',
                                          ),
                                          label:
                                              '★${item['rating'] ?? '9.0'} ${item['name'] ?? item['id']} · ${item['speed'] ?? 'Fast'}/${item['costTier'] ?? 'Pro'}',
                                          active:
                                              engine.selectedLiveModelId ==
                                              item['id']?.toString(),
                                          onTap: () =>
                                              engine.setSelectedLiveModelId(
                                                item['id'].toString(),
                                                cliTool: item['cliTool']
                                                    ?.toString(),
                                              ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 5),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    for (final tool in const [
                                      ('auto', 'Auto CLI'),
                                      ('opencode', 'OpenCode'),
                                      ('codex', 'Codex'),
                                      ('agy', 'AGY'),
                                      ('claude', 'Claude'),
                                    ])
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          right: 4,
                                        ),
                                        child: _TabChip(
                                          key: ValueKey(
                                            'ai-cli-chip-${tool.$1}',
                                          ),
                                          label: tool.$2,
                                          active:
                                              engine.selectedCliTool == tool.$1,
                                          onTap: () => engine
                                              .setSelectedCliTool(tool.$1),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 5),
                              Wrap(
                                spacing: 5,
                                runSpacing: 4,
                                children: [
                                  _ActionChip(
                                    key: const ValueKey('ai-regen-art-btn'),
                                    label: '🎨 Re-Gen / Tune Art',
                                    color: const Color(0xFFA855F7),
                                    onTap: () => engine.runTermuxImageTask(
                                      ctrl,
                                      rawCommand: _promptCtrl.text,
                                    ),
                                  ),
                                  _ActionChip(
                                    key: const ValueKey('ai-code-push-btn'),
                                    label: engine.activeJobCount > 0
                                        ? '⚡ Code + Push (${engine.activeJobCount})'
                                        : '⚡ Live Code + Push',
                                    color: const Color(0xFF22C55E),
                                    onTap: () => engine.runTermuxCodeTask(
                                      ctrl,
                                      _promptCtrl.text,
                                      autoPush: true,
                                    ),
                                  ),
                                  _ActionChip(
                                    key: const ValueKey('ai-build-apk-btn'),
                                    label: '📦 Finalize & Update APK',
                                    color: const Color(0xFF38BDF8),
                                    onTap: () => engine.runFinalizeAndBuildApk(
                                      ctrl,
                                      note: _promptCtrl.text.trim().isEmpty
                                          ? 'studio update'
                                          : _promptCtrl.text.trim(),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (_showSetup) ...[
                          const SizedBox(height: 7),
                          Container(
                            key: const ValueKey('ai-copilot-setup-card'),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF0F172A,
                              ).withValues(alpha: 0.90),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.white24),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (engine.selectedModel !=
                                        StudioAiModelId.termuxBridge &&
                                    engine.selectedModel !=
                                        StudioAiModelId.geminiHydrogen &&
                                    engine.selectedModel !=
                                        StudioAiModelId.geminiHelium)
                                  TextField(
                                    key: const ValueKey('ai-api-key-field'),
                                    controller: _keyCtrl,
                                    obscureText: true,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                    ),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      filled: true,
                                      fillColor: const Color(0xFF0B1220),
                                      labelText:
                                          '${engine.selectedModel.shortLabel} API Key (saved locally)',
                                      labelStyle: const TextStyle(
                                        color: Color(0xFFE2E8F0),
                                        fontSize: 10,
                                      ),
                                      border: const OutlineInputBorder(),
                                    ),
                                  ),
                                if (engine.selectedModel ==
                                        StudioAiModelId.customEndpoint ||
                                    engine.selectedModel ==
                                        StudioAiModelId.termuxBridge ||
                                    engine.selectedModel ==
                                        StudioAiModelId.geminiHydrogen ||
                                    engine.selectedModel ==
                                        StudioAiModelId.geminiHelium) ...[
                                  const SizedBox(height: 6),
                                  TextField(
                                    key: const ValueKey(
                                      'ai-endpoint-url-field',
                                    ),
                                    controller: _urlCtrl,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                    ),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      filled: true,
                                      fillColor: const Color(0xFF0B1220),
                                      labelText:
                                          engine.selectedModel ==
                                              StudioAiModelId.customEndpoint
                                          ? 'OpenAI-Compatible Endpoint URL'
                                          : 'AntiGem Termux Bridge URL (http://127.0.0.1:8765)',
                                      labelStyle: const TextStyle(
                                        color: Color(0xFFE2E8F0),
                                        fontSize: 10,
                                      ),
                                      border: const OutlineInputBorder(),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    _ActionChip(
                                      key: const ValueKey('ai-save-creds-btn'),
                                      label: 'Save Config',
                                      color: const Color(0xFF22C55E),
                                      onTap: _saveCredentials,
                                    ),
                                    _ActionChip(
                                      label: 'Sync -> Termux',
                                      color: const Color(0xFF38BDF8),
                                      onTap: () async {
                                        try {
                                          await engine.syncIrToTermuxBridge(
                                            ctrl,
                                          );
                                        } catch (_) {}
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 7),
                        Wrap(
                          spacing: 5,
                          runSpacing: 5,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _ActionChip(
                              key: const ValueKey('ai-pick-ref-btn'),
                              label: engine.referenceImagePath == null
                                  ? 'Pick Ref UI'
                                  : 'Change Ref',
                              color: const Color(0xFFA855F7),
                              onTap: _pickReferenceImage,
                            ),
                            if (engine.referenceImagePath != null) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child:
                                    engine.referenceImagePath!.startsWith(
                                      'assets/',
                                    )
                                    ? Image.asset(
                                        engine.referenceImagePath!,
                                        width: 28,
                                        height: 28,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(
                                              Icons.image_rounded,
                                              size: 20,
                                              color: Colors.white70,
                                            ),
                                      )
                                    : Image.file(
                                        File(engine.referenceImagePath!),
                                        width: 28,
                                        height: 28,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(
                                              Icons.image_rounded,
                                              size: 20,
                                              color: Colors.white70,
                                            ),
                                      ),
                              ),
                              _ActionChip(
                                key: const ValueKey('ai-compare-clone-btn'),
                                label: 'Clone Ref Style',
                                color: const Color(0xFF38BDF8),
                                onTap: () => _runPrompt(
                                  'Match reference UI colors, glass border and rounded styling',
                                ),
                              ),
                              _ActionChip(
                                label: 'Clear Ref',
                                color: const Color(0xFFF87171),
                                onTap: () => engine.setReferenceImagePath(null),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            for (final preset in const [
                              (
                                'Glass 18dp',
                                'Make glass card 18dp radius',
                                Color(0xFF38BDF8),
                              ),
                              (
                                'Clip & Zoom',
                                'Clip inside and zoom image 1.35x',
                                Color(0xFF22C55E),
                              ),
                              (
                                'Emerald Glow',
                                'Emerald gradient border glow',
                                Color(0xFF10B981),
                              ),
                              (
                                'Bold Type',
                                'Bold bigger font',
                                Color(0xFFFACC15),
                              ),
                              (
                                'Contrast Fix',
                                'Fix wcag contrast',
                                Color(0xFFF97316),
                              ),
                              (
                                'PulseVault BG',
                                'Integrate asset background graphic',
                                Color(0xFF14B8A6),
                              ),
                              (
                                'Spring Bounce',
                                'Add framer spring bounce physics',
                                Color(0xFFEC4899),
                              ),
                              (
                                'Pulse Anim',
                                'Add shimmer animation',
                                Color(0xFFC084FC),
                              ),
                            ])
                              _ActionChip(
                                label: preset.$1,
                                color: preset.$3,
                                onTap: () => _runPrompt(preset.$2),
                              ),
                          ],
                        ),
                        if (engine.liveWorkLog.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Container(
                            key: const ValueKey('ai-live-work-log'),
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0x990F172A),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(
                                  0xFF38BDF8,
                                ).withValues(alpha: 0.45),
                              ),
                            ),
                            child: Text(
                              'Live AI Steps: ${engine.liveWorkLog.take(3).join(' · ')}',
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFFBAE6FD),
                                fontSize: 9.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                        if (engine.history.isNotEmpty) ...[
                          const SizedBox(height: 7),
                          for (final turn in engine.history.take(3))
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: turn.isError
                                    ? const Color(0x557F1D1D)
                                    : const Color(0x55064E3B),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: turn.isError
                                      ? const Color(0xFFFCA5A5)
                                      : const Color(0xFF34D399),
                                ),
                              ),
                              child: Text(
                                '[${turn.targetId}] "${turn.prompt}" -> ${turn.summary}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Live animated AI Hand/Mouse Cursor + Canvas Lock HUD + Remote Teammate
/// presence cursors (`Speaking`, `Editing`, `AI Live Control`).
class _AiLiveCursorOverlay extends StatelessWidget {
  const _AiLiveCursorOverlay({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  Widget build(BuildContext context) {
    final collab = StudioCollabEngine.instance;
    return ListenableBuilder(
      listenable: collab,
      builder: (context, _) {
        final showLock = collab.aiLocked;
        final showCursor = collab.aiCursorVisible;
        final remotePeers = collab.peers;
        if (!showLock && !showCursor && remotePeers.isEmpty) {
          return const SizedBox.shrink();
        }
        return Positioned.fill(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (showLock)
                Positioned.fill(
                  child: AbsorbPointer(
                    absorbing: true,
                    child: Container(color: const Color(0x140EA5E9)),
                  ),
                ),
              if (showLock)
                Positioned(
                  key: const ValueKey('ai-canvas-lock-banner'),
                  left: 12,
                  right: 12,
                  top: 44,
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A).withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF38BDF8)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.lock_rounded,
                            size: 14,
                            color: Color(0xFF38BDF8),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${collab.aiLockOwner} Controlling · Canvas Locked (${collab.aiCursorLabel})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          InkWell(
                            key: const ValueKey('ai-unlock-canvas-btn'),
                            onTap: collab.unlockCanvas,
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF7F1D1D),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFFCA5A5),
                                ),
                              ),
                              child: const Text(
                                'Unlock',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.5,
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
              if (showCursor)
                Positioned(
                  key: const ValueKey('ai-live-cursor-overlay'),
                  left: collab.aiCursorPos.dx.clamp(4.0, 320.0),
                  top: collab.aiCursorPos.dy.clamp(24.0, 680.0),
                  child: IgnorePointer(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0EA5E9),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x660EA5E9),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.pan_tool_alt_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF38BDF8)),
                          ),
                          child: Text(
                            collab.aiCursorLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              for (final peer in remotePeers)
                Positioned(
                  key: ValueKey('peer-cursor-${peer.peerId}'),
                  left: peer.cursorX.clamp(4.0, 320.0),
                  top: peer.cursorY.clamp(24.0, 680.0),
                  child: IgnorePointer(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          peer.isSpeaking
                              ? Icons.mic_rounded
                              : Icons.near_me_rounded,
                          size: 15,
                          color: Color(peer.colorValue),
                        ),
                        const SizedBox(width: 3),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Color(peer.colorValue),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            peer.isSpeaking
                                ? '🎙️ ${peer.name} speaking...'
                                : peer.name,
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Canva-Style Team Collaboration, Voice/AI Change Audit & Final Decide Drawer,
/// plus Multi-Phone WebSocket Sync Room controls.
class _TeamCollabDrawerPanel extends StatefulWidget {
  const _TeamCollabDrawerPanel({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<_TeamCollabDrawerPanel> createState() => _TeamCollabDrawerPanelState();
}

class _TeamCollabDrawerPanelState extends State<_TeamCollabDrawerPanel> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _urlCtrl;
  late final TextEditingController _roomCtrl;

  @override
  void initState() {
    super.initState();
    final collab = StudioCollabEngine.instance;
    _nameCtrl = TextEditingController(text: collab.localAuthorName);
    _urlCtrl = TextEditingController(text: collab.syncServerUrl);
    _roomCtrl = TextEditingController(text: collab.roomId);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _urlCtrl.dispose();
    _roomCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final collab = StudioCollabEngine.instance;
    return ListenableBuilder(
      listenable: collab,
      builder: (context, _) {
        final maxH =
            ctrl.panelSize?.height ??
            (MediaQuery.sizeOf(context).height * 0.56).clamp(320.0, 440.0);
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Sync: ${collab.syncStatus} · Peers: ${collab.peers.length}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: collab.syncConnected
                              ? const Color(0xFF4ADE80)
                              : Colors.white70,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _HeaderBtn(
                      label: collab.syncConnected ? 'Disconnect' : 'Join Room',
                      color: collab.syncConnected
                          ? const Color(0xFFF87171)
                          : const Color(0xFF22C55E),
                      onTap: () {
                        collab.setIdentity(authorName: _nameCtrl.text);
                        if (collab.syncConnected) {
                          collab.disconnectSyncRoom();
                        } else {
                          collab.connectSyncRoom(
                            ctrl,
                            serverUrl: _urlCtrl.text,
                            roomId: _roomCtrl.text,
                          );
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('collab-author-field'),
                        controller: _nameCtrl,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          filled: true,
                          fillColor: Color(0xE60B1220),
                          labelText: 'Your Name',
                          labelStyle: TextStyle(
                            color: Color(0xFFE2E8F0),
                            fontSize: 9.5,
                          ),
                          border: OutlineInputBorder(),
                        ),
                        onSubmitted: (v) => collab.setIdentity(authorName: v),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: TextField(
                        key: const ValueKey('collab-room-field'),
                        controller: _roomCtrl,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          filled: true,
                          fillColor: Color(0xE60B1220),
                          labelText: 'Room ID',
                          labelStyle: TextStyle(
                            color: Color(0xFFE2E8F0),
                            fontSize: 9.5,
                          ),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                TextField(
                  key: const ValueKey('collab-server-url-field'),
                  controller: _urlCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 10.5),
                  decoration: const InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: Color(0xE60B1220),
                    labelText: 'Multi-Phone Relay URL (Termux / LAN Wi-Fi)',
                    labelStyle: TextStyle(
                      color: Color(0xFFE2E8F0),
                      fontSize: 9.5,
                    ),
                    border: OutlineInputBorder(),
                  ),
                ),
                if (collab.peers.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final peer in collab.peers)
                        Chip(
                          visualDensity: VisualDensity.compact,
                          backgroundColor: Color(
                            peer.colorValue,
                          ).withValues(alpha: 0.25),
                          label: Text(
                            peer.isSpeaking ? '🎙️ ${peer.name}' : peer.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                const Text(
                  'Team Audit & Final Design Decisions',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                if (collab.auditLog.isEmpty)
                  const Text(
                    'अभी कोई बदलाव लॉग नहीं हुआ — Voice, AI Copilot या Manual एडिट करने पर यहाँ ऑडिट और Approve/Revert दिखेगा।',
                    style: TextStyle(color: Colors.white60, fontSize: 10),
                  )
                else
                  for (var idx = 0; idx < collab.auditLog.length; idx++) ...[
                    Builder(
                      builder: (_) {
                        final item = collab.auditLog[idx];
                        final badgeColor = item.decision == 'approved'
                            ? const Color(0xFF22C55E)
                            : item.decision == 'rejected'
                            ? const Color(0xFFF87171)
                            : const Color(0xFFFACC15);
                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF0F172A,
                            ).withValues(alpha: 0.80),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: badgeColor.withValues(alpha: 0.65),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: Color(item.authorColorValue),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      '${item.authorName} · [${item.source.toUpperCase()}] ${item.targetId}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    item.decision.toUpperCase(),
                                    style: TextStyle(
                                      color: badgeColor,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item.summary,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 10,
                                ),
                              ),
                              if (item.voiceTranscript != null)
                                Text(
                                  '🎙️ "${item.voiceTranscript}"',
                                  style: const TextStyle(
                                    color: Color(0xFFBAE6FD),
                                    fontSize: 9.5,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              const SizedBox(height: 5),
                              Wrap(
                                spacing: 5,
                                runSpacing: 4,
                                children: [
                                  _ActionChip(
                                    label: collab.previewingChangeId == item.id
                                        ? 'Show After'
                                        : 'Compare Before',
                                    color: const Color(0xFF38BDF8),
                                    onTap: () => collab.previewChangeState(
                                      ctrl,
                                      item.id,
                                      showBefore:
                                          collab.previewingChangeId != item.id,
                                    ),
                                  ),
                                  _ActionChip(
                                    key: ValueKey('collab-approve-$idx'),
                                    label: 'Approve ✓',
                                    color: const Color(0xFF22C55E),
                                    onTap: () => collab.approveChange(item.id),
                                  ),
                                  _ActionChip(
                                    key: ValueKey('collab-revert-$idx'),
                                    label: 'Reject & Revert ↩',
                                    color: const Color(0xFFF87171),
                                    onTap: () => collab.rejectAndRevertChange(
                                      ctrl,
                                      item.id,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Floating compact Zoom / Rotate ON-OFF / Blur / Opacity bar near the bottom
/// toolbar so frequent adjustments stay 1 tap away without scrolling.
class _QuickTransformFloatingDock extends StatelessWidget {
  const _QuickTransformFloatingDock({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  Widget build(BuildContext context) {
    final id = ctrl.selectedId;
    final ov = id == null ? const ElementOverride() : ctrl.overrideFor(id);
    final shape = id != null && id.startsWith('Shape:')
        ? ctrl.shapeById(id)
        : null;
    final curRot = shape?.rotationDeg ?? ov.rotationDeg;
    final curBlur = shape?.blurSigma ?? ov.blur;
    final rotActive = curRot.abs() > 0.5;
    final blurActive = curBlur > 0.2;
    return Material(
      key: const ValueKey('quick-transform-floating-dock'),
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xE80F172A),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF38BDF8).withValues(alpha: 0.72),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(
                  id == null ? 'Canvas Zoom & FX' : 'Quick · $id',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                _ActionChip(
                  label: 'Z-',
                  color: const Color(0xFF38BDF8),
                  onTap: () => ctrl.adjustQuickZoom(-0.15),
                ),
                const SizedBox(width: 4),
                Text(
                  id == null
                      ? '${(ctrl.canvasZoomScale * 100).round()}%'
                      : '${(ov.scale * 100).round()}%',
                  style: const TextStyle(
                    color: Color(0xFFBAE6FD),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 4),
                _ActionChip(
                  label: 'Z+',
                  color: const Color(0xFF22C55E),
                  onTap: () => ctrl.adjustQuickZoom(0.15),
                ),
                const SizedBox(width: 6),
                _TabChip(
                  key: const ValueKey('floating-rot-onoff'),
                  label: rotActive ? 'Rot ON' : 'Rot OFF',
                  active: rotActive,
                  onTap: ctrl.toggleQuickRotation,
                ),
                const SizedBox(width: 4),
                _TabChip(
                  key: const ValueKey('floating-blur-onoff'),
                  label: blurActive ? 'Blur ON' : 'Blur OFF',
                  active: blurActive,
                  onTap: () => ctrl.setQuickBlur(blurActive ? 0.0 : 8.0),
                ),
              ],
            ),
            if (id != null) ...[
              const SizedBox(height: 2),
              _SliderRow(
                label: 'Rotate',
                valueText: '${curRot.round()}°',
                value: curRot.clamp(-180.0, 180.0),
                min: -180.0,
                max: 180.0,
                onChanged: ctrl.setQuickRotation,
              ),
              _SliderRow(
                label: 'Blur',
                valueText: '${curBlur.round()}dp',
                value: curBlur.clamp(0.0, 24.0),
                min: 0.0,
                max: 24.0,
                onChanged: ctrl.setQuickBlur,
              ),
            ] else ...[
              _SliderRow(
                label: 'Canvas Zoom',
                valueText: '${(ctrl.canvasZoomScale * 100).round()}%',
                value: ctrl.canvasZoomScale.clamp(0.65, 3.2),
                min: 0.65,
                max: 3.2,
                onChanged: ctrl.setCanvasZoomScale,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 60fps Procedural Motion Graphics & Motion Video Loop renderer for live canvas shapes.
class _StudioMotionLoopLayer extends StatefulWidget {
  const _StudioMotionLoopLayer({
    required this.width,
    required this.height,
    required this.preset,
    required this.isVideoLoop,
    required this.speed,
  });

  final double width;
  final double height;
  final String preset;
  final bool isVideoLoop;
  final double speed;

  @override
  State<_StudioMotionLoopLayer> createState() => _StudioMotionLoopLayerState();
}

class _StudioMotionLoopLayerState extends State<_StudioMotionLoopLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ac;

  @override
  void initState() {
    super.initState();
    _ac = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: (3200 / widget.speed.clamp(0.25, 3.0)).round(),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnim) {
      _ac.stop();
    } else if (!_ac.isAnimating) {
      _ac.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _StudioMotionLoopLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.speed != widget.speed) {
      _ac.duration = Duration(
        milliseconds: (3200 / widget.speed.clamp(0.25, 3.0)).round(),
      );
    }
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: disableAnim
            ? CustomPaint(
                painter: _StudioMotionLoopPainter(
                  t: 0.35,
                  preset: widget.preset,
                  isVideoLoop: widget.isVideoLoop,
                ),
              )
            : AnimatedBuilder(
                animation: _ac,
                builder: (_, __) => CustomPaint(
                  painter: _StudioMotionLoopPainter(
                    t: _ac.value,
                    preset: widget.preset,
                    isVideoLoop: widget.isVideoLoop,
                  ),
                ),
              ),
      ),
    );
  }
}

class _StudioMotionLoopPainter extends CustomPainter {
  const _StudioMotionLoopPainter({
    required this.t,
    required this.preset,
    required this.isVideoLoop,
  });

  final double t;
  final String preset;
  final bool isVideoLoop;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final phase = t * math.pi * 2.0;
    final c1 = switch (preset) {
      'emerald_pulse' => const Color(0xFF065F46),
      'gold_dust' => const Color(0xFF78350F),
      'cosmic_nebula' => const Color(0xFF4C1D95),
      'liquid_chrome' => const Color(0xFF1E293B),
      'neon_rings' => const Color(0xFF0F172A),
      'plasma_blob' => const Color(0xFF311042),
      _ => const Color(0xFF0F172A),
    };
    final c2 = switch (preset) {
      'emerald_pulse' => const Color(0xFF10B981),
      'gold_dust' => const Color(0xFFF59E0B),
      'cosmic_nebula' => const Color(0xFFEC4899),
      'liquid_chrome' => const Color(0xFF38BDF8),
      'neon_rings' => const Color(0xFF22C55E),
      'plasma_blob' => const Color(0xFF7C3AED),
      _ => const Color(0xFF38BDF8),
    };

    if (isVideoLoop) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment(math.cos(phase) * 0.9, math.sin(phase) * 0.9),
            end: Alignment(-math.cos(phase) * 0.9, -math.sin(phase) * 0.9),
            colors: [
              c1.withValues(alpha: 0.72),
              c2.withValues(alpha: 0.48),
              c1.withValues(alpha: 0.80),
            ],
          ).createShader(rect),
      );
    }

    // Vector waves / cyber rings / sparkles / light sweeps
    final wavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = c2.withValues(alpha: 0.65);
    for (var i = 0; i < 3; i++) {
      final path = Path();
      final baseY = size.height * (0.28 + i * 0.22);
      for (var x = 0.0; x <= size.width; x += 8.0) {
        final y =
            baseY +
            math.sin((x / size.width) * math.pi * 2.5 + phase + i * 1.1) *
                (size.height * 0.12);
        if (x == 0.0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, wavePaint);
    }

    if (preset == 'neon_rings' || preset == 'neon_tunnel') {
      for (var r = 1; r <= 4; r++) {
        final radius = ((r / 4.0 + t) % 1.0) * (size.shortestSide * 0.55);
        canvas.drawCircle(
          rect.center,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..color = c2.withValues(
              alpha: (1.0 - (radius / size.shortestSide)).clamp(0.1, 0.85),
            ),
        );
      }
    } else {
      for (var i = 0; i < 8; i++) {
        final px = size.width * ((0.12 * i + t * (0.4 + 0.08 * i)) % 1.0);
        final py =
            size.height *
            (0.2 + 0.6 * ((math.sin(phase + i * 1.7) + 1.0) * 0.5));
        canvas.drawCircle(
          Offset(px, py),
          2.2 + (i % 3),
          Paint()..color = Colors.white.withValues(alpha: 0.62),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StudioMotionLoopPainter old) =>
      old.t != t || old.preset != preset || old.isVideoLoop != isVideoLoop;
}

/// 1-Tap Motion Studio Drawer: 34 Animations, Predefault Motion Graphics,
/// Vector Animations (SVG + 8 Lottie), and Motion Videos directly on canvas.
class _MotionStudioDrawerPanel extends StatefulWidget {
  const _MotionStudioDrawerPanel({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<_MotionStudioDrawerPanel> createState() =>
      _MotionStudioDrawerPanelState();
}

class _MotionStudioDrawerPanelState extends State<_MotionStudioDrawerPanel> {
  int _tab = 0; // 0=34 Anims, 1=Motion GFX, 2=Vector SVG/Lottie, 3=Motion Video

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final selId = ctrl.selectedId ?? 'CheckIn';
    final ov = ctrl.overrideFor(selId);
    return Material(
      key: const ValueKey('motion-studio-panel'),
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      child: Container(
        constraints: BoxConstraints(maxHeight: ctrl.panelSize?.height ?? 320),
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF38BDF8).withValues(alpha: 0.72),
          ),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PanelGripHandle(ctrl: ctrl),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Motion & Vector Studio · $selId',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  _HeaderBtn(
                    label: 'Done',
                    color: const Color(0xFF22C55E),
                    onTap: ctrl.toggleMotionPanel,
                  ),
                ],
              ),
              const SizedBox(height: 5),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final entry in const [
                      (0, 'Animations (34)'),
                      (1, 'Motion GFX'),
                      (2, 'Vector (Lottie/SVG)'),
                      (3, 'Motion Videos'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 5),
                        child: _TabChip(
                          key: ValueKey('motion-tab-${entry.$1}'),
                          label: entry.$2,
                          active: _tab == entry.$1,
                          onTap: () => setState(() => _tab = entry.$1),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              if (_tab == 0) ...[
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final anim in DebugAnimType.values)
                      _TabChip(
                        key: ValueKey('motion-panel-anim-${anim.name}'),
                        label: anim == DebugAnimType.none ? 'None' : anim.name,
                        active: ov.animType == anim,
                        onTap: () => ctrl.updateElement(
                          selId,
                          ov.copyWith(animType: anim),
                        ),
                      ),
                  ],
                ),
              ] else if (_tab == 1) ...[
                const Text(
                  'Tap any predefault Motion Graphic to add directly onto the live canvas (Behind or Front layers):',
                  style: TextStyle(color: Colors.white70, fontSize: 9.5),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    for (final mg in const [
                      ('aurora_wave', 'Aurora Wave'),
                      ('cyber_grid', 'Cyber Grid'),
                      ('sparkle_field', 'Sparkle Field'),
                      ('neon_rings', 'Neon Rings'),
                      ('plasma_blob', 'Plasma Blob'),
                      ('laser_sweep', 'Laser Sweep'),
                    ])
                      _ActionChip(
                        key: ValueKey('add-motion-gfx-${mg.$1}'),
                        label: '+ ${mg.$2}',
                        color: const Color(0xFF8B5CF6),
                        onTap: () => ctrl.addMotionGraphicShape(mg.$1),
                      ),
                  ],
                ),
              ] else if (_tab == 2) ...[
                const Text(
                  'Lottie Vector Animations (Offline 60fps):',
                  style: TextStyle(color: Colors.white70, fontSize: 9.5),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (var i = 0; i < kStudioLottiePresets.length; i++)
                      _ActionChip(
                        key: ValueKey('add-lottie-preset-$i'),
                        label: '+ ${kStudioLottiePresets[i].name}',
                        color: const Color(0xFF0EA5E9),
                        onTap: () =>
                            ctrl.addLottieShape(kStudioLottiePresets[i].json),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'SVG Vector Graphics:',
                  style: TextStyle(color: Colors.white70, fontSize: 9.5),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (var i = 0; i < kStudioSvgPresets.length; i++)
                      _ActionChip(
                        key: ValueKey('add-svg-preset-$i'),
                        label: '+ ${kStudioSvgPresets[i].name}',
                        color: const Color(0xFF10B981),
                        onTap: () =>
                            ctrl.addVectorSvgShape(kStudioSvgPresets[i].svg),
                      ),
                  ],
                ),
              ] else ...[
                const Text(
                  'Predefault Motion Video Loops & Local MP4/WebM Clips:',
                  style: TextStyle(color: Colors.white70, fontSize: 9.5),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    for (final mv in const [
                      ('neon_tunnel', 'Neon Tunnel Loop'),
                      ('emerald_pulse', 'Emerald Pulse Video'),
                      ('liquid_chrome', 'Liquid Chrome Loop'),
                      ('cosmic_nebula', 'Cosmic Nebula Loop'),
                      ('gold_dust', 'Gold Dust Motion'),
                    ])
                      _ActionChip(
                        key: ValueKey('add-motion-video-${mv.$1}'),
                        label: '+ ${mv.$2}',
                        color: const Color(0xFFEC4899),
                        onTap: () => ctrl.addMotionVideoShape(mv.$1),
                      ),
                    _ActionChip(
                      key: const ValueKey('pick-motion-video-file'),
                      label: 'Pick MP4/WebM File',
                      color: const Color(0xFF22C55E),
                      onTap: ctrl.pickAndAddMotionVideoShape,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Interactive Menu & Vertical Rail Studio drawer: curated Pinterest / CodePen
/// / Blinkit / Zepto / Snapdeal / macOS Dock menu styles with live keyword search,
/// custom prompt generation, Tap-or-Drag onto Vertical Rail, and geometry sliders.
class _MenuRailStudioDrawerPanel extends StatefulWidget {
  const _MenuRailStudioDrawerPanel({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<_MenuRailStudioDrawerPanel> createState() =>
      _MenuRailStudioDrawerPanelState();
}

class _MenuRailStudioDrawerPanelState
    extends State<_MenuRailStudioDrawerPanel> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final query = _searchCtrl.text.trim();
    final filtered = filterMenuPresets(query);
    final customSynthesized = query.isNotEmpty
        ? synthesizeCustomMenuPreset(query)
        : null;
    final railOv = ctrl.overrideFor('Rail');
    final railWidth = (62.0 + ctrl.railWidthDelta).clamp(44.0, 92.0);
    final railRadius = railOv.borderRadius ?? 16.0;
    final railBorder = railOv.borderWidth ?? 1.2;
    return Material(
      key: const ValueKey('menu-rail-studio-panel'),
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      child: Container(
        constraints: BoxConstraints(maxHeight: ctrl.panelSize?.height ?? 332),
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF38BDF8).withValues(alpha: 0.72),
          ),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 30,
                      child: TextField(
                        key: const ValueKey('menu-studio-search-field'),
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 14,
                            color: Colors.white54,
                          ),
                          hintText:
                              'Type Blinkit, Zepto, Snapdeal, Neon, Glass...',
                          hintStyle: const TextStyle(
                            color: Colors.white38,
                            fontSize: 10,
                          ),
                          filled: true,
                          fillColor: Colors.white10,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Colors.white24),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  _ActionChip(
                    key: const ValueKey('menu-studio-reset-btn'),
                    label: 'Reset',
                    color: const Color(0xFFF59E0B),
                    onTap: ctrl.resetMenuPreset,
                  ),
                ],
              ),
              const SizedBox(height: 5),
              if (customSynthesized != null) ...[
                _ActionChip(
                  key: const ValueKey('menu-studio-apply-custom-btn'),
                  label: '✨ Apply "${customSynthesized.name}"',
                  color: const Color(0xFF10B981),
                  onTap: () => ctrl.applyMenuPreset(customSynthesized),
                ),
                const SizedBox(height: 5),
              ],
              const Text(
                'Tap OR Drag any card onto Vertical Rail (CodePen / Pinterest / Quick-Commerce):',
                style: TextStyle(color: Colors.white60, fontSize: 9.2),
              ),
              const SizedBox(height: 5),
              SizedBox(
                height: 82,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (_, idx) {
                    final preset = filtered[idx];
                    final selected = ctrl.activeMenuPresetId == preset.id;
                    final card = GestureDetector(
                      key: ValueKey('menu-preset-card-${preset.id}'),
                      onTap: () => ctrl.applyMenuPreset(preset),
                      child: Container(
                        width: 104,
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(preset.railTop),
                              Color(preset.railBottom),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? const Color(0xFF22C55E)
                                : Color(preset.railBorder),
                            width: selected ? 2.2 : 1.1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 24,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Color(preset.pillTop),
                                        Color(preset.pillBottom),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      (preset.pillRadius * 0.45).clamp(3, 8),
                                    ),
                                    border: Border.all(
                                      color: Color(preset.pillBorder),
                                      width: 0.9,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.grid_view_rounded,
                                    size: 10,
                                    color: Color(preset.activeIconText),
                                  ),
                                ),
                                const Spacer(),
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      preset.sourceTag,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 7.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Text(
                              preset.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(preset.inactiveIconText),
                                fontSize: 9.0,
                                fontWeight: FontWeight.w800,
                                height: 1.08,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                    return LongPressDraggable<StudioMenuPreset>(
                      delay: const Duration(milliseconds: 220),
                      data: preset,
                      feedback: Material(
                        color: Colors.transparent,
                        child: SizedBox(
                          width: 104,
                          height: 82,
                          child: Opacity(opacity: 0.88, child: card),
                        ),
                      ),
                      child: card,
                    );
                  },
                ),
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const Text(
                      'Indicator ',
                      style: TextStyle(color: Colors.white70, fontSize: 9.5),
                    ),
                    for (final entry in const [
                      ('capsule', 'Capsule'),
                      ('leftBar', 'SideBar'),
                      ('glowRim', 'GlowRim'),
                      ('floatingDot', 'Dot'),
                      ('notch', 'Notch'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: _TabChip(
                          key: ValueKey('menu-indicator-${entry.$1}'),
                          label: entry.$2,
                          active: ctrl.menuIndicatorStyle == entry.$1,
                          onTap: () => ctrl.setMenuIndicatorStyle(entry.$1),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              _SliderRow(
                label: 'Rail W',
                valueText: '${railWidth.round()}dp',
                value: railWidth,
                min: 44.0,
                max: 90.0,
                onChanged: (v) => ctrl.update(railWidthDelta: v - 62.0),
              ),
              _SliderRow(
                label: 'Rail Rad',
                valueText: '${railRadius.round()}dp',
                value: railRadius.clamp(4.0, 30.0),
                min: 4.0,
                max: 30.0,
                onChanged: (v) => ctrl.updateElement(
                  'Rail',
                  railOv.copyWith(borderRadius: v),
                ),
              ),
              _SliderRow(
                label: 'Pill Rad',
                valueText: '${ctrl.menuPillRadius.round()}dp',
                value: ctrl.menuPillRadius.clamp(4.0, 26.0),
                min: 4.0,
                max: 26.0,
                onChanged: ctrl.setMenuPillRadius,
              ),
              _SliderRow(
                label: 'Border',
                valueText: '${railBorder.toStringAsFixed(1)}dp',
                value: railBorder.clamp(0.0, 4.0),
                min: 0.0,
                max: 4.0,
                onChanged: (v) =>
                    ctrl.updateElement('Rail', railOv.copyWith(borderWidth: v)),
              ),
              _SliderRow(
                label: 'Glass Blur',
                valueText: '${railOv.frostBlur.round()}dp',
                value: railOv.frostBlur.clamp(0.0, 24.0),
                min: 0.0,
                max: 24.0,
                onChanged: (v) => ctrl.updateElement(
                  'Rail',
                  railOv.copyWith(frostBlur: v, blur: v),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FleetSyncConsoleCard extends StatelessWidget {
  const _FleetSyncConsoleCard({required this.ctrl});

  final LayoutDebugController ctrl;

  Future<void> _promptGithubPush(
    BuildContext context,
    LayoutDebugController ctrl,
    FleetSyncService fleet,
  ) async {
    final repoCtrl = TextEditingController(text: fleet.githubRepo);
    final branchCtrl = TextEditingController(text: fleet.githubBranch);
    final patCtrl = TextEditingController();
    final msgCtrl = TextEditingController(
      text: 'studio: live design spec from mobile',
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text(
          'Push Live Design to GitHub',
          style: TextStyle(color: Colors.white, fontSize: 14),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: repoCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: const InputDecoration(
                  labelText: 'Repository (owner/name)',
                  labelStyle: TextStyle(color: Colors.white70, fontSize: 11),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: branchCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: const InputDecoration(
                  labelText: 'Branch',
                  labelStyle: TextStyle(color: Colors.white70, fontSize: 11),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: patCtrl,
                obscureText: true,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: InputDecoration(
                  labelText: fleet.hasGithubPat
                      ? 'Fine-Grained PAT (saved — leave blank to keep)'
                      : 'Fine-Grained PAT (Contents: Read & Write)',
                  labelStyle: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: msgCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: const InputDecoration(
                  labelText: 'Commit message',
                  labelStyle: TextStyle(color: Colors.white70, fontSize: 11),
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Push Design'),
          ),
        ],
      ),
    );
    final repo = repoCtrl.text.trim();
    final branch = branchCtrl.text.trim();
    final pat = patCtrl.text.trim();
    final msg = msgCtrl.text.trim();
    repoCtrl.dispose();
    branchCtrl.dispose();
    patCtrl.dispose();
    msgCtrl.dispose();
    if (confirmed != true) return;
    await fleet.configureGithubSync(
      repo: repo,
      branch: branch,
      pat: pat.isEmpty ? null : pat,
    );
    final res = await fleet.pushDesignToGitHub(
      ctrl.exportJson(),
      commitMessage: msg.isEmpty ? 'studio: live design spec' : msg,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(res.message),
            duration: const Duration(milliseconds: 2200),
          ),
        );
    }
  }

  Future<void> _promptChannelEdit(
    BuildContext context,
    FleetSyncService fleet,
  ) async {
    final textCtrl = TextEditingController(text: fleet.channelId);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text(
          'Fleet Push Channel ID',
          style: TextStyle(color: Colors.white, fontSize: 15),
        ),
        content: TextField(
          controller: textCtrl,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: const InputDecoration(
            hintText: 'badgym-fleet-v1',
            hintStyle: TextStyle(color: Colors.white54),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, textCtrl.text.trim()),
            child: const Text('Save Channel'),
          ),
        ],
      ),
    );
    textCtrl.dispose();
    if (updated != null && updated.isNotEmpty) {
      await fleet.setChannelId(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fleet = FleetSyncService.instance;
    return AnimatedBuilder(
      animation: fleet,
      builder: (context, _) {
        final devices = fleet.connectedDevices;
        final lanTag = fleet.lanPort > 0
            ? '${fleet.localIp}:${fleet.lanPort}'
            : fleet.localIp;
        return Container(
          key: const ValueKey('fleet-sync-console-card'),
          width: double.infinity,
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A).withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: const Color(0xFF38BDF8).withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.sensors, size: 13, color: Color(0xFF4ADE80)),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      'Fleet Host · ${fleet.deviceId} · IP $lanTag',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  GestureDetector(
                    key: const ValueKey('fleet-channel-edit-btn'),
                    onTap: () => _promptChannelEdit(context, fleet),
                    child: Text(
                      '#${fleet.channelId}',
                      style: const TextStyle(
                        color: Color(0xFF38BDF8),
                        fontSize: 9.0,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  _ActionChip(
                    key: const ValueKey('fleet-push-all-btn'),
                    label: fleet.isPushing
                        ? 'Pushing Fleet...'
                        : '⚡ Push ALL User Mobiles',
                    color: const Color(0xFF10B981),
                    onTap: () async {
                      await ctrl.publishLiveSyncToUser();
                      final pkg = await ctrl.exportLiveSyncPackageJson();
                      final ok = await fleet.pushSpecToFleet(
                        pkg,
                        reason: 'fleet-all',
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'Broadcast live to #${fleet.channelId} (${devices.length} devices)'
                                    : 'Local sync done; cloud push offline/queued.',
                              ),
                              duration: const Duration(milliseconds: 1600),
                            ),
                          );
                      }
                    },
                  ),
                  _TabChip(
                    key: const ValueKey('fleet-autopush-toggle'),
                    label: fleet.autoPushOnEdit
                        ? 'Auto-Push: ON'
                        : 'Auto-Push: OFF',
                    active: fleet.autoPushOnEdit,
                    onTap: () => fleet.setAutoPushOnEdit(!fleet.autoPushOnEdit),
                  ),
                  _ActionChip(
                    key: const ValueKey('fleet-refresh-btn'),
                    label: 'Refresh (${devices.length})',
                    color: const Color(0xFF6366F1),
                    onTap: () async {
                      await fleet.sendHeartbeat();
                      await fleet.refreshRoster();
                    },
                  ),
                  _ActionChip(
                    key: const ValueKey('fleet-github-push-btn'),
                    label: fleet.hasGithubPat ? 'GitHub Push ✓' : 'GitHub Push',
                    color: const Color(0xFF0EA5E9),
                    onTap: () => _promptGithubPush(context, ctrl, fleet),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                'Status: ${fleet.lastStatus} · Pushes: ${fleet.pushCount}',
                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 8.6),
              ),
              if (devices.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 3),
                  child: Text(
                    'Open BAD GYM User on any mobile (same #channel) to auto-track ID & IP.',
                    style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 8.6),
                  ),
                )
              else
                ...devices
                    .take(4)
                    .map(
                      (d) => Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: d.isOnline
                                    ? const Color(0xFF4ADE80)
                                    : const Color(0xFFFBBF24),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                '${d.edition} • ${d.deviceId} (${d.ip}) v${d.appVersion}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFE2E8F0),
                                  fontSize: 8.7,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ],
          ),
        );
      },
    );
  }
}

/// Draggable and collapsible mini dock wrapper so secondary floating bars
/// (Quick FX, Multi-select actions) can slide freely anywhere on screen.
class _DraggableFloatingMiniDock extends StatefulWidget {
  const _DraggableFloatingMiniDock({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  State<_DraggableFloatingMiniDock> createState() =>
      _DraggableFloatingMiniDockState();
}

class _DraggableFloatingMiniDockState
    extends State<_DraggableFloatingMiniDock> {
  Offset _offset = Offset.zero;
  int? _pointerId;
  Offset _lastPos = Offset.zero;
  bool _collapsed = false;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: _offset,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) {
              _pointerId = e.pointer;
              _lastPos = e.position;
            },
            onPointerMove: (e) {
              if (e.pointer != _pointerId) return;
              final d = e.position - _lastPos;
              _lastPos = e.position;
              setState(() {
                _offset = Offset(
                  (_offset.dx + d.dx).clamp(-260.0, 260.0),
                  (_offset.dy + d.dy).clamp(-520.0, 120.0),
                );
              });
            },
            onPointerUp: (e) {
              if (e.pointer == _pointerId) _pointerId = null;
            },
            onPointerCancel: (_) => _pointerId = null,
            child: Container(
              margin: const EdgeInsets.only(bottom: 2),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xD80F172A),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: const Color(0xFF38BDF8).withValues(alpha: 0.55),
                  width: 0.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.drag_indicator_rounded,
                    size: 11,
                    color: Colors.white70,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    widget.title,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 5),
                  GestureDetector(
                    onTap: () => setState(() => _collapsed = !_collapsed),
                    child: Icon(
                      _collapsed
                          ? Icons.unfold_more_rounded
                          : Icons.unfold_less_rounded,
                      size: 12,
                      color: const Color(0xFF7DD3FC),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!_collapsed) widget.child,
        ],
      ),
    );
  }
}

/// Paints a translucent 5x5 beveled frosted mosaic tile matrix over any card
/// or element (Owner Ref Images 2 & 4).
class _FrostedMosaicOverlayPainter extends CustomPainter {
  const _FrostedMosaicOverlayPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const cols = 5;
    const rows = 5;
    final cw = size.width / cols;
    final ch = size.height / rows;
    final bevel = Paint()
      ..color = Colors.white.withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;
    final gloss = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;
    for (var c = 0; c < cols; c++) {
      for (var r = 0; r < rows; r++) {
        final rect = Rect.fromLTWH(c * cw + 1, r * ch + 1, cw - 2, ch - 2);
        final rr = RRect.fromRectAndRadius(rect, const Radius.circular(5));
        canvas.drawRRect(rr, gloss);
        canvas.drawRRect(rr, bevel);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FrostedMosaicOverlayPainter oldDelegate) =>
      false;
}

/// Paints crisp 4-point corner starburst flares & soft corner glow along the
/// asymmetric rims (Owner Ref Image 3).
class _CornerFlaresOverlayPainter extends CustomPainter {
  const _CornerFlaresOverlayPainter({this.accent = Colors.white});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    void drawFlare(Offset c) {
      canvas.drawCircle(
        c,
        7.5,
        Paint()
          ..color = accent.withValues(alpha: 0.65)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawCircle(
        c,
        3.0,
        Paint()..color = Colors.white.withValues(alpha: 0.96),
      );
      final ray = Paint()
        ..color = Colors.white
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(c.dx - 8, c.dy), Offset(c.dx + 8, c.dy), ray);
      canvas.drawLine(Offset(c.dx, c.dy - 8), Offset(c.dx, c.dy + 8), ray);
    }

    drawFlare(Offset(size.width * 0.20, 2));
    drawFlare(Offset(2, size.height * 0.66));
  }

  @override
  bool shouldRepaint(covariant _CornerFlaresOverlayPainter oldDelegate) =>
      oldDelegate.accent != accent;
}
