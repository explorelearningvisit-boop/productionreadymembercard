import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'studio_models.dart';

/// Maps Stage 2 motion curve index to a deterministic Flutter [Curve].
/// `0=EaseInOut`, `1=Linear`, `2=Bouncy`, `3=Snappy`, `4=Elastic`.
Curve resolveStudioCurve(int curveIndex) {
  switch (curveIndex) {
    case 1:
      return Curves.linear;
    case 2:
      return Curves.easeOutBack;
    case 3:
      return Curves.fastOutSlowIn;
    case 4:
      return Curves.elasticOut;
    default:
      return Curves.easeInOut;
  }
}

/// Resolves BoxFit from Studio's 4-mode fit selector (`0=Auto`, `1=Cover`, `2=Contain`, `3=Stretch`).
BoxFit studioImageFitForMode(int mode, {BoxFit autoFallback = BoxFit.contain}) {
  switch (mode) {
    case 1:
      return BoxFit.cover;
    case 2:
      return BoxFit.contain;
    case 3:
      return BoxFit.fill;
    default:
      return autoFallback;
  }
}

/// Loads either an on-device file path or a bundled Flutter asset cleanly.
Widget buildStudioRawImage({
  required String source,
  String? fallbackAsset,
  Key? key,
  BoxFit fit = BoxFit.contain,
  AlignmentGeometry alignment = Alignment.center,
  double? width,
  double? height,
  bool shrinkOnError = false,
}) {
  if (source.startsWith('/') || source.startsWith('file://')) {
    final path = source.replaceFirst('file://', '');
    return Image.file(
      File(path),
      key: key ?? ValueKey('file-$source'),
      fit: fit,
      alignment: alignment,
      width: width,
      height: height,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, __, ___) {
        if (!shrinkOnError &&
            fallbackAsset != null &&
            fallbackAsset.isNotEmpty) {
          return Image.asset(
            fallbackAsset,
            fit: fit,
            alignment: alignment,
            width: width,
            height: height,
            filterQuality: FilterQuality.high,
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
  return Image.asset(
    source,
    key: key ?? ValueKey('asset-$source'),
    fit: fit,
    alignment: alignment,
    width: width,
    height: height,
    filterQuality: FilterQuality.high,
    errorBuilder: (_, __, ___) => shrinkOnError
        ? const SizedBox.shrink()
        : const Center(
            child: Icon(
              Icons.broken_image_outlined,
              size: 18,
              color: Color(0x99F87171),
            ),
          ),
  );
}

/// Clips an image layer to fractional Top / Bottom / Left / Right trim percentages
/// without squashing or shrinking the parent card container.
class StudioFractionalCropClipper extends CustomClipper<Rect> {
  const StudioFractionalCropClipper({
    this.top = 0.0,
    this.bottom = 0.0,
    this.left = 0.0,
    this.right = 0.0,
  });

  final double top;
  final double bottom;
  final double left;
  final double right;

  @override
  Rect getClip(Size size) {
    final l = (size.width * left.clamp(0.0, 0.9)).clamp(0.0, size.width - 1.0);
    final t = (size.height * top.clamp(0.0, 0.9)).clamp(0.0, size.height - 1.0);
    final r = (size.width * (1.0 - right.clamp(0.0, 0.9))).clamp(
      l + 1.0,
      size.width,
    );
    final b = (size.height * (1.0 - bottom.clamp(0.0, 0.9))).clamp(
      t + 1.0,
      size.height,
    );
    return Rect.fromLTRB(l, t, r, b);
  }

  @override
  bool shouldReclip(covariant StudioFractionalCropClipper oldClipper) =>
      oldClipper.top != top ||
      oldClipper.bottom != bottom ||
      oldClipper.left != left ||
      oldClipper.right != right;
}

/// Non-intrusive press/hover feedback wrapper for individual widgets and image layers.
class StudioPressFeedback extends StatefulWidget {
  const StudioPressFeedback({
    super.key,
    required this.pressScale,
    required this.child,
  });

  final double pressScale;
  final Widget child;

  @override
  State<StudioPressFeedback> createState() => _StudioPressFeedbackState();
}

class _StudioPressFeedbackState extends State<StudioPressFeedback> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    if (widget.pressScale >= 0.999) return widget.child;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) {
        if (mounted && !_pressed) setState(() => _pressed = true);
      },
      onPointerUp: (_) {
        if (mounted && _pressed) setState(() => _pressed = false);
      },
      onPointerCancel: (_) {
        if (mounted && _pressed) setState(() => _pressed = false);
      },
      child: AnimatedScale(
        scale: _pressed ? widget.pressScale : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

class _ShimmerTransform extends GradientTransform {
  const _ShimmerTransform(this.t);

  final double t;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * (t * 2.2 - 1.1), 0, 0);
  }
}

/// Unified loop & entrance animation wrapper shared across components, BG images, and extra image layers.
class StudioAnimWrapper extends StatefulWidget {
  const StudioAnimWrapper({
    super.key,
    required this.animType,
    required this.speed,
    this.curveIndex = 0,
    this.delayMs = 0,
    required this.child,
  });

  final DebugAnimType animType;
  final double speed;
  final int curveIndex;
  final int delayMs;
  final Widget child;

  @override
  State<StudioAnimWrapper> createState() => _StudioAnimWrapperState();
}

class _StudioAnimWrapperState extends State<StudioAnimWrapper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _durationForSpeed(widget.speed),
    );
    _scheduleStart();
  }

  void _scheduleStart() {
    _delayTimer?.cancel();
    if (widget.delayMs > 0) {
      _controller.stop();
      _controller.value = 0.0;
      _delayTimer = Timer(Duration(milliseconds: widget.delayMs), () {
        if (mounted) _startForType();
      });
    } else {
      _startForType();
    }
  }

  void _startForType() {
    if (widget.animType == DebugAnimType.rotateSlow) {
      _controller.repeat(reverse: false);
    } else {
      _controller.repeat(reverse: true);
    }
  }

  Duration _durationForSpeed(double speed) {
    final baseMs = widget.animType == DebugAnimType.rotateSlow ? 4800 : 1200;
    return Duration(milliseconds: (baseMs / speed).round().clamp(250, 9000));
  }

  @override
  void didUpdateWidget(covariant StudioAnimWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.speed != widget.speed ||
        oldWidget.animType != widget.animType ||
        oldWidget.delayMs != widget.delayMs) {
      _controller.duration = _durationForSpeed(widget.speed);
      _scheduleStart();
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final raw = _controller.value;
        final v = resolveStudioCurve(widget.curveIndex).transform(raw);
        switch (widget.animType) {
          case DebugAnimType.none:
            return child!;
          case DebugAnimType.pulse:
            return Transform.scale(scale: 0.94 + 0.12 * v, child: child);
          case DebugAnimType.floatY:
            return Transform.translate(
              offset: Offset(0, -6.0 + 12.0 * v),
              child: child,
            );
          case DebugAnimType.slideX:
            return Transform.translate(
              offset: Offset(-8.0 + 16.0 * v, 0),
              child: child,
            );
          case DebugAnimType.slideUp:
            return Transform.translate(
              offset: Offset(0, 10.0 * (1.0 - v)),
              child: Opacity(
                opacity: (0.65 + 0.35 * v).clamp(0.0, 1.0),
                child: child,
              ),
            );
          case DebugAnimType.popScale:
            return Transform.scale(
              scale: 0.85 + 0.25 * math.sin(v * math.pi),
              child: child,
            );
          case DebugAnimType.zoomIn:
            return Transform.scale(scale: 0.90 + 0.16 * v, child: child);
          case DebugAnimType.zoomOut:
            return Transform.scale(scale: 1.12 - 0.16 * v, child: child);
          case DebugAnimType.fade:
            return Opacity(
              opacity: (0.45 + 0.55 * v).clamp(0.0, 1.0),
              child: child,
            );
          case DebugAnimType.swing:
            return Transform.rotate(angle: (v - 0.5) * 0.09, child: child);
          case DebugAnimType.breathe:
            return Opacity(
              opacity: (0.72 + 0.28 * v).clamp(0.0, 1.0),
              child: Transform.scale(scale: 1.0 + 0.035 * v, child: child),
            );
          case DebugAnimType.shimmer:
            return ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: (bounds) => LinearGradient(
                colors: const [
                  Color(0x00FFFFFF),
                  Color(0x66FFFFFF),
                  Color(0x00FFFFFF),
                ],
                stops: const [0.2, 0.5, 0.8],
                transform: _ShimmerTransform(v),
              ).createShader(bounds),
              child: child,
            );
          case DebugAnimType.rotateSlow:
            return Transform.rotate(angle: raw * math.pi * 2.0, child: child);
          case DebugAnimType.glow:
            return DecoratedBox(
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF38BDF8)
                        .withValues(alpha: (0.45 * v).clamp(0.0, 1.0)),
                    blurRadius: (8.0 + 16.0 * v).clamp(0.0, 48.0),
                    spreadRadius: (1.0 + 2.0 * v).clamp(0.0, 8.0),
                  ),
                ],
              ),
              child: child,
            );
        }
      },
    );
  }
}

/// Applies the full non-destructive image FX pipeline cleanly to BG slots,
/// Front/Art slots, and independent `StudioImageLayer` overlays.
Widget applyStudioImageFx({
  required Widget child,
  double scale = 1.0,
  double dx = 0.0,
  double dy = 0.0,
  double opacity = 1.0,
  double blur = 0.0,
  double rotationDeg = 0.0,
  bool flipH = false,
  bool flipV = false,
  double cropTop = 0.0,
  double cropBottom = 0.0,
  double cropLeft = 0.0,
  double cropRight = 0.0,
  int? tintColorValue,
  double featherFade = 0.0,
  double borderWidth = 0.0,
  int? borderColorValue,
  double borderRadius = 0.0,
  DebugAnimType animType = DebugAnimType.none,
  double animSpeed = 1.0,
  double pressScale = 1.0,
}) {
  Widget out = child;

  if (tintColorValue != null && Color(tintColorValue).a > 0) {
    out = ColorFiltered(
      colorFilter: ColorFilter.mode(
        Color(tintColorValue).withValues(alpha: 0.42),
        BlendMode.srcATop,
      ),
      child: out,
    );
  }

  if (cropTop > 0.001 ||
      cropBottom > 0.001 ||
      cropLeft > 0.001 ||
      cropRight > 0.001) {
    out = ClipRect(
      clipper: StudioFractionalCropClipper(
        top: cropTop,
        bottom: cropBottom,
        left: cropLeft,
        right: cropRight,
      ),
      child: out,
    );
  }

  if (featherFade > 0.01) {
    final fade = featherFade.clamp(0.0, 1.0);
    final innerStop = (1.0 - fade * 0.72).clamp(0.18, 0.96);
    out = ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => RadialGradient(
        radius: 0.72,
        colors: const [Color(0xFFFFFFFF), Color(0x00FFFFFF)],
        stops: [innerStop, 1.0],
      ).createShader(bounds),
      child: out,
    );
  }

  if (blur > 0.05) {
    out = ImageFiltered(
      imageFilter: ui.ImageFilter.blur(
        sigmaX: blur.clamp(0.0, 24.0),
        sigmaY: blur.clamp(0.0, 24.0),
        tileMode: ui.TileMode.decal,
      ),
      child: out,
    );
  }

  if (opacity < 0.999) {
    out = Opacity(opacity: opacity.clamp(0.02, 1.0), child: out);
  }

  if (borderWidth > 0.05 || borderRadius > 0.05) {
    out = Container(
      clipBehavior: borderRadius > 0.05 ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        borderRadius: borderRadius > 0.05
            ? BorderRadius.circular(borderRadius)
            : null,
        border: borderWidth > 0.05
            ? Border.all(
                color: borderColorValue != null
                    ? Color(borderColorValue)
                    : const Color(0xCCFFFFFF),
                width: borderWidth.clamp(0.0, 10.0),
              )
            : null,
      ),
      child: out,
    );
  }

  if (scale != 1.0 || flipH || flipV) {
    out = Transform.scale(
      scaleX: scale.clamp(0.15, 5.0) * (flipH ? -1.0 : 1.0),
      scaleY: scale.clamp(0.15, 5.0) * (flipV ? -1.0 : 1.0),
      child: out,
    );
  }

  if (rotationDeg.abs() > 0.05) {
    out = Transform.rotate(angle: rotationDeg * math.pi / 180.0, child: out);
  }

  if (dx.abs() > 0.05 || dy.abs() > 0.05) {
    out = Transform.translate(offset: Offset(dx, dy), child: out);
  }

  if (pressScale < 0.999) {
    out = StudioPressFeedback(pressScale: pressScale, child: out);
  }

  if (animType != DebugAnimType.none) {
    out = StudioAnimWrapper(animType: animType, speed: animSpeed, child: out);
  }

  return out;
}
