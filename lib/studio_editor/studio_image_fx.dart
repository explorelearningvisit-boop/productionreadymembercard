import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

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
    errorBuilder: (_, __, ___) {
      // Fallback transparently to the shared phone Asset Vault so slim APKs
      // keep resolving phone-only / shared_vault images identically across
      // Studio & User Edition without bloating APK downloads.
      final slash = source.lastIndexOf('/');
      final baseName = slash >= 0 ? source.substring(slash + 1) : source;
      for (final vaultDir in const [
        '/sdcard/Download/BADGYM_ASSETS_INBOX/shared_vault',
        '/sdcard/Download/BADGYM_ASSETS_INBOX/AI_DESIGN_MEMORY/assets',
        '/sdcard/Download/BADGYM_ASSETS_INBOX/from_chat',
        '/sdcard/Pictures/BADGYM_Studio',
      ]) {
        final candidate = File('$vaultDir/$baseName');
        if (candidate.existsSync()) {
          return Image.file(
            candidate,
            fit: fit,
            alignment: alignment,
            width: width,
            height: height,
            filterQuality: FilterQuality.high,
          );
        }
      }
      if (!shrinkOnError &&
          fallbackAsset != null &&
          fallbackAsset.isNotEmpty &&
          fallbackAsset != source) {
        return Image.asset(
          fallbackAsset,
          fit: fit,
          alignment: alignment,
          width: width,
          height: height,
          filterQuality: FilterQuality.high,
        );
      }
      return shrinkOnError
          ? const SizedBox.shrink()
          : const Center(
              child: Icon(
                Icons.broken_image_outlined,
                size: 18,
                color: Color(0x99F87171),
              ),
            );
    },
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
    this.once = false,
    required this.child,
  });

  final DebugAnimType animType;
  final double speed;
  final int curveIndex;
  final int delayMs;
  final bool once;
  final Widget child;

  @override
  State<StudioAnimWrapper> createState() => _StudioAnimWrapperState();
}

class _StudioAnimWrapperState extends State<StudioAnimWrapper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _delayTimer;

  bool _animationsDisabled = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _durationForSpeed(widget.speed),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disabled != _animationsDisabled || !_controller.isAnimating) {
      _animationsDisabled = disabled;
      _scheduleStart();
    }
  }

  void _scheduleStart() {
    _delayTimer?.cancel();
    if (_animationsDisabled) {
      _controller.stop();
      _controller.value = 1.0;
      return;
    }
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
    if (widget.once) {
      _controller.forward(from: 0.0);
    } else if (widget.animType == DebugAnimType.rotateSlow ||
        widget.animType == DebugAnimType.orbit ||
        widget.animType == DebugAnimType.vortexSpin) {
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
        oldWidget.delayMs != widget.delayMs ||
        oldWidget.once != widget.once) {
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
    if (_animationsDisabled ||
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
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
                    color: const Color(
                      0xFF38BDF8,
                    ).withValues(alpha: (0.45 * v).clamp(0.0, 1.0)),
                    blurRadius: (8.0 + 16.0 * v).clamp(0.0, 48.0),
                    spreadRadius: (1.0 + 2.0 * v).clamp(0.0, 8.0),
                  ),
                ],
              ),
              child: child,
            );
          case DebugAnimType.springPop:
            final s = 0.88 + 0.16 * Curves.easeOutBack.transform(v);
            return Transform.scale(scale: s, child: child);
          case DebugAnimType.elasticBounce:
            final dy = -12.0 * Curves.bounceOut.transform(v).abs();
            return Transform.translate(offset: Offset(0, dy), child: child);
          case DebugAnimType.flip3d:
            final angle = (raw * math.pi * 2.0);
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0014)
                ..rotateY(angle),
              child: child,
            );
          case DebugAnimType.glitchJitter:
            final phase = math.sin(raw * math.pi * 12.0);
            final active = phase.abs() > 0.78 ? phase * 3.5 : 0.0;
            return Transform.translate(
              offset: Offset(active, -active * 0.4),
              child: child,
            );
          case DebugAnimType.neonFlicker:
            final flick =
                (math.sin(raw * math.pi * 10.0) +
                        math.cos(raw * math.pi * 6.0)) >
                    0.2
                ? 1.0
                : 0.62;
            return Opacity(
              opacity: flick,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: const Color(
                        0xFFEC4899,
                      ).withValues(alpha: 0.48 * flick),
                      blurRadius: 16 * flick,
                    ),
                  ],
                ),
                child: child,
              ),
            );
          case DebugAnimType.kenBurns:
            return Transform.translate(
              offset: Offset((v - 0.5) * 8.0, (0.5 - v) * 5.0),
              child: Transform.scale(scale: 1.0 + 0.08 * v, child: child),
            );
          case DebugAnimType.heartbeat:
            final beat = math.sin(raw * math.pi * 2.0).abs();
            return Transform.scale(scale: 1.0 + 0.14 * beat, child: child);
          case DebugAnimType.wobble:
            final angle =
                math.sin(raw * math.pi * 4.0) * 0.08 * (1.0 - v * 0.3);
            final dx = math.sin(raw * math.pi * 4.0) * 6.0 * (1.0 - v * 0.3);
            return Transform.translate(
              offset: Offset(dx, 0),
              child: Transform.rotate(angle: angle, child: child),
            );
          case DebugAnimType.rubberBand:
            final stretch = math.sin(v * math.pi * 2.0);
            return Transform.scale(
              scaleX: 1.0 + 0.16 * stretch,
              scaleY: 1.0 - 0.11 * stretch,
              child: child,
            );
          case DebugAnimType.jello:
            final sk = math.sin(raw * math.pi * 4.0) * 0.12 * (1.0 - raw * 0.4);
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.skewX(sk)..rotateZ(sk * 0.3),
              child: child,
            );
          case DebugAnimType.tada:
            final s = 0.94 + 0.14 * math.sin(v * math.pi);
            final a = math.sin(raw * math.pi * 6.0) * 0.06;
            return Transform.rotate(
              angle: a,
              child: Transform.scale(scale: s, child: child),
            );
          case DebugAnimType.orbit:
            final theta = raw * math.pi * 2.0;
            return Transform.translate(
              offset: Offset(math.cos(theta) * 6.0, math.sin(theta) * 6.0),
              child: child,
            );
          case DebugAnimType.flipX:
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0014)
                ..rotateX(raw * math.pi * 2.0),
              child: child,
            );
          case DebugAnimType.pendulum:
            return Transform.rotate(
              alignment: Alignment.topCenter,
              angle: math.sin(v * math.pi - math.pi / 2) * 0.14,
              child: child,
            );
          case DebugAnimType.spiralIn:
            return Transform.rotate(
              angle: (1.0 - v) * 0.85,
              child: Transform.scale(scale: 0.72 + 0.28 * v, child: child),
            );
          case DebugAnimType.radarPing:
            return DecoratedBox(
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: const Color(
                      0xFF10B981,
                    ).withValues(alpha: (0.55 * (1.0 - v)).clamp(0.0, 1.0)),
                    blurRadius: (6.0 + 26.0 * v),
                    spreadRadius: 2.0 + 8.0 * v,
                  ),
                ],
              ),
              child: child,
            );
          case DebugAnimType.holoSweep:
            return ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: (bounds) => LinearGradient(
                colors: const [
                  Color(0x00FFFFFF),
                  Color(0x5538BDF8),
                  Color(0x66EC4899),
                  Color(0x55FACC15),
                  Color(0x00FFFFFF),
                ],
                stops: const [0.0, 0.3, 0.5, 0.7, 1.0],
                transform: _ShimmerTransform(v),
              ).createShader(bounds),
              child: child,
            );
          case DebugAnimType.levitate:
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateX(0.06 * (v - 0.5))
                ..translateByDouble(0.0, -7.0 * v, 0.0, 1.0),
              child: child,
            );
          case DebugAnimType.vortexSpin:
            return Transform.rotate(
              angle: raw * math.pi * 2.0,
              child: Transform.scale(
                scale: 0.88 + 0.16 * math.sin(raw * math.pi * 2.0).abs(),
                child: child,
              ),
            );
          case DebugAnimType.cinematicZoom:
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateY((v - 0.5) * 0.12)
                ..scaleByDouble(1.0 + 0.14 * v, 1.0 + 0.14 * v, 1.0, 1.0),
              child: child,
            );
          case DebugAnimType.blurRise:
            final t = const Cubic(
              0.16,
              1.0,
              0.3,
              1.0,
            ).transform(raw.clamp(0.0, 1.0));
            final sigma = ((1.0 - t) * 10.0).clamp(0.0, 10.0);
            final dy = (1.0 - t) * 22.0;
            final op = t.clamp(0.0, 1.0);
            final risen = Opacity(
              opacity: op,
              child: Transform.translate(offset: Offset(0, dy), child: child),
            );
            if (sigma <= 0.01) return risen;
            return ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
              child: risen,
            );
        }
      },
    );
  }
}

/// Builds a real GPU 4x5 RGBA color matrix combining Canva-style `Adjust`
/// (`brightness`, `contrast`, `saturation`, `temperature`, `invert`) and named
/// `Filters` / `Duotone` presets (`Fresco`, `Noir`, `Outrun`, `Cherry`, etc.).
List<double>? buildCanvaColorMatrix({
  double brightness = 0.0,
  double contrast = 0.0,
  double saturation = 0.0,
  double temperature = 0.0,
  bool invert = false,
  String? filterPreset,
}) {
  var b = brightness;
  var c = contrast;
  var s = saturation;
  var t = temperature;
  List<double>? duotoneRgb;

  switch (filterPreset) {
    case 'Fresco':
      b += 0.06;
      c += 0.14;
      s += 0.18;
    case 'Belvedere':
      b += 0.04;
      c += 0.22;
      s -= 0.12;
      t += 0.14;
    case 'Bali':
      b += 0.05;
      s += 0.30;
      t += 0.35;
    case 'Latte':
      b += 0.08;
      c -= 0.08;
      s -= 0.18;
      t += 0.28;
    case 'Scandi':
      b += 0.08;
      c += 0.10;
      s -= 0.15;
      t -= 0.24;
    case 'Arctic':
      b += 0.06;
      c += 0.20;
      s -= 0.22;
      t -= 0.42;
    case 'Chroma':
      c += 0.22;
      s += 0.48;
    case 'Retro':
      c -= 0.10;
      s -= 0.25;
      t += 0.26;
      b += 0.03;
    case 'Noir':
      s = -1.0;
      c += 0.36;
      b -= 0.04;
    case 'Film':
      s = -0.88;
      c += 0.16;
    case 'Outrun':
      c += 0.28;
      s += 0.45;
      t -= 0.18;
      duotoneRgb = const [0.92, 0.28, 0.85];
    case 'Cherry':
      duotoneRgb = const [0.96, 0.18, 0.36];
    case 'Violet':
      duotoneRgb = const [0.58, 0.26, 0.96];
    case 'Sea Blue':
      duotoneRgb = const [0.06, 0.68, 0.94];
    case 'Amber':
      duotoneRgb = const [0.96, 0.62, 0.08];
    case 'Lavender':
      duotoneRgb = const [0.76, 0.56, 0.98];
    case 'Mint Choc':
      duotoneRgb = const [0.16, 0.86, 0.56];
    case 'Sepia':
      duotoneRgb = const [0.84, 0.62, 0.38];
  }

  final isIdentity =
      b.abs() < 0.005 &&
      c.abs() < 0.005 &&
      s.abs() < 0.005 &&
      t.abs() < 0.005 &&
      !invert &&
      duotoneRgb == null;
  if (isIdentity) return null;

  final sat = (1.0 + s).clamp(0.0, 2.5);
  final invSat = 1.0 - sat;
  const lr = 0.2126;
  const lg = 0.7152;
  const lb = 0.0722;

  final cf = (1.0 + c).clamp(0.25, 2.4);
  final cb = (1.0 - cf) * 127.5 + (b * 120.0);

  var r0 = (invSat * lr + sat) * cf;
  var r1 = (invSat * lg) * cf;
  var r2 = (invSat * lb) * cf;
  var g0 = (invSat * lr) * cf;
  var g1 = (invSat * lg + sat) * cf;
  var g2 = (invSat * lb) * cf;
  var b0 = (invSat * lr) * cf;
  var b1 = (invSat * lg) * cf;
  var b2 = (invSat * lb + sat) * cf;

  var oR = cb + (t * 36.0);
  var oG = cb + (t * 8.0);
  var oB = cb - (t * 36.0);

  if (duotoneRgb != null) {
    final dr = duotoneRgb[0];
    final dg = duotoneRgb[1];
    final db = duotoneRgb[2];
    r0 = lr * dr * cf * 1.15;
    r1 = lg * dr * cf * 1.15;
    r2 = lb * dr * cf * 1.15;
    g0 = lr * dg * cf * 1.15;
    g1 = lg * dg * cf * 1.15;
    g2 = lb * dg * cf * 1.15;
    b0 = lr * db * cf * 1.15;
    b1 = lg * db * cf * 1.15;
    b2 = lb * db * cf * 1.15;
    oR += 12.0 * dr;
    oG += 12.0 * dg;
    oB += 12.0 * db;
  }

  if (invert) {
    r0 = -r0;
    r1 = -r1;
    r2 = -r2;
    g0 = -g0;
    g1 = -g1;
    g2 = -g2;
    b0 = -b0;
    b1 = -b1;
    b2 = -b2;
    oR = 255.0 - oR;
    oG = 255.0 - oG;
    oB = 255.0 - oB;
  }

  return <double>[
    r0,
    r1,
    r2,
    0.0,
    oR,
    g0,
    g1,
    g2,
    0.0,
    oG,
    b0,
    b1,
    b2,
    0.0,
    oB,
    0.0,
    0.0,
    0.0,
    1.0,
    0.0,
  ];
}

/// Looping animated overlay ("Video over Image") composable over any card,
/// background layer, or canvas frame using either a procedural GPU loop preset
/// or a local `.gif` file.
class StudioVideoLoopOverlay extends StatefulWidget {
  const StudioVideoLoopOverlay({
    required this.preset,
    this.opacity = 0.55,
    this.speed = 1.0,
    super.key,
  });

  final String preset;
  final double opacity;
  final double speed;

  @override
  State<StudioVideoLoopOverlay> createState() => _StudioVideoLoopOverlayState();
}

class _StudioVideoLoopOverlayState extends State<StudioVideoLoopOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ac = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds: (3400 / widget.speed.clamp(0.25, 3.0)).round(),
    ),
  );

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
  void didUpdateWidget(covariant StudioVideoLoopOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.speed != widget.speed) {
      _ac.duration = Duration(
        milliseconds: (3400 / widget.speed.clamp(0.25, 3.0)).round(),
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
    if (widget.preset.startsWith('/') || widget.preset.startsWith('file://')) {
      final f = File(widget.preset.replaceFirst('file://', ''));
      if (f.existsSync()) {
        return IgnorePointer(
          child: Opacity(
            opacity: widget.opacity.clamp(0.05, 1.0),
            child: Image.file(
              f,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        );
      }
    }
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return IgnorePointer(
      child: Opacity(
        opacity: widget.opacity.clamp(0.05, 1.0),
        child: disableAnim
            ? CustomPaint(
                painter: _VideoOverlayPainter(t: 0.35, preset: widget.preset),
                child: const SizedBox.expand(),
              )
            : AnimatedBuilder(
                animation: _ac,
                builder: (_, __) => CustomPaint(
                  painter: _VideoOverlayPainter(
                    t: _ac.value,
                    preset: widget.preset,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
      ),
    );
  }
}

class _VideoOverlayPainter extends CustomPainter {
  const _VideoOverlayPainter({required this.t, required this.preset});

  final double t;
  final String preset;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final phase = t * 2 * math.pi;

    switch (preset) {
      case 'liquid_glass':
        final bandX = w * (0.1 + 0.8 * (0.5 + 0.5 * math.sin(phase)));
        canvas.drawRect(
          Offset.zero & size,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment((bandX / w) * 2 - 1.4, -1.0),
              end: Alignment((bandX / w) * 2 + 0.4, 1.0),
              colors: const [
                Color(0x00FFFFFF),
                Color(0x55FFFFFF),
                Color(0x2838BDF8),
                Color(0x00FFFFFF),
              ],
            ).createShader(Offset.zero & size),
        );
      case 'gym_sparks':
        for (var i = 0; i < 14; i++) {
          final seed = i * 1.37;
          final x = (w * ((i * 0.173 + math.sin(phase + seed) * 0.08) % 1.0))
              .abs();
          final y = h - ((h * ((t * 1.2 + i * 0.09) % 1.0)));
          final r = 1.6 + (i % 3) * 1.1;
          canvas.drawCircle(
            Offset(x, y),
            r,
            Paint()
              ..color =
                  (i.isEven ? const Color(0xFF84CC16) : const Color(0xFF38BDF8))
                      .withValues(alpha: 0.78),
          );
        }
      case 'holo_matrix':
        canvas.drawRect(
          Offset.zero & size,
          Paint()
            ..shader = SweepGradient(
              center: Alignment(0.4 * math.cos(phase), 0.4 * math.sin(phase)),
              colors: const [
                Color(0x4438BDF8),
                Color(0x44A855F7),
                Color(0x44EC4899),
                Color(0x4422C55E),
                Color(0x4438BDF8),
              ],
            ).createShader(Offset.zero & size),
        );
      case 'ember_flow':
        for (var i = 0; i < 3; i++) {
          final c = Offset(
            w * (0.25 + 0.5 * math.sin(phase + i * 2.1).abs()),
            h * (0.2 + 0.6 * ((t + i * 0.33) % 1.0)),
          );
          canvas.drawCircle(
            c,
            w * 0.32,
            Paint()
              ..shader = RadialGradient(
                colors: [
                  (i.isEven
                      ? const Color(0x88F97316)
                      : const Color(0x88EF4444)),
                  Colors.transparent,
                ],
              ).createShader(Rect.fromCircle(center: c, radius: w * 0.32)),
          );
        }
      case 'aurora_drift':
        final y0 = h * (0.38 + 0.12 * math.sin(phase));
        final wave = Path()
          ..moveTo(0, y0)
          ..cubicTo(
            w * 0.33,
            y0 - h * 0.16 * math.cos(phase),
            w * 0.66,
            y0 + h * 0.16 * math.sin(phase),
            w,
            y0 - h * 0.08,
          )
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          wave,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0x5522C55E), Color(0x550EA5E9), Color(0x558B5CF6)],
            ).createShader(Offset.zero & size),
        );
      default: // neon_pulse
        canvas.drawRect(
          Offset.zero & size,
          Paint()
            ..shader = RadialGradient(
              center: Alignment(0.55 * math.cos(phase), 0.55 * math.sin(phase)),
              radius: 0.9,
              colors: const [
                Color(0x6606B6D4),
                Color(0x44A855F7),
                Color(0x00000000),
              ],
            ).createShader(Offset.zero & size),
        );
    }
  }

  @override
  bool shouldRepaint(covariant _VideoOverlayPainter old) =>
      old.t != t || old.preset != preset;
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
  double brightness = 0.0,
  double contrast = 0.0,
  double saturation = 0.0,
  double temperature = 0.0,
  double vignette = 0.0,
  bool invert = false,
  String? filterPreset,
}) {
  Widget out = child;

  final canvaMatrix = buildCanvaColorMatrix(
    brightness: brightness,
    contrast: contrast,
    saturation: saturation,
    temperature: temperature,
    invert: invert,
    filterPreset: filterPreset,
  );
  if (canvaMatrix != null) {
    out = ColorFiltered(
      colorFilter: ColorFilter.matrix(canvaMatrix),
      child: out,
    );
  }

  if (tintColorValue != null && Color(tintColorValue).a > 0) {
    out = ColorFiltered(
      colorFilter: ColorFilter.mode(
        Color(tintColorValue).withValues(alpha: 0.42),
        BlendMode.srcATop,
      ),
      child: out,
    );
  }

  if (vignette > 0.01) {
    final vigAlpha = (vignette * 0.78).clamp(0.0, 0.85);
    out = Stack(
      fit: StackFit.passthrough,
      children: [
        out,
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: 0.85,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: vigAlpha),
                  ],
                  stops: const [0.45, 1.0],
                ),
              ),
            ),
          ),
        ),
      ],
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

/// Framer Physics Drag & Spring Snapback: pulls directly with finger/cursor and
/// releases using real [SpringSimulation] inheriting fling velocity, interruptible mid-flight.
class StudioSpringDragWrapper extends StatefulWidget {
  const StudioSpringDragWrapper({
    super.key,
    required this.stiffness,
    required this.damping,
    required this.child,
  });

  final double stiffness;
  final double damping;
  final Widget child;

  @override
  State<StudioSpringDragWrapper> createState() =>
      _StudioSpringDragWrapperState();
}

class _StudioSpringDragWrapperState extends State<StudioSpringDragWrapper>
    with TickerProviderStateMixin {
  late final AnimationController _ctrlX;
  late final AnimationController _ctrlY;

  @override
  void initState() {
    super.initState();
    _ctrlX = AnimationController.unbounded(vsync: this, value: 0.0);
    _ctrlY = AnimationController.unbounded(vsync: this, value: 0.0);
  }

  void _snapBack(Velocity velocity) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _ctrlX.value = 0.0;
      _ctrlY.value = 0.0;
      return;
    }
    final desc = SpringDescription(
      mass: 1.0,
      stiffness: widget.stiffness.clamp(80.0, 900.0),
      damping: widget.damping.clamp(4.0, 60.0),
    );
    _ctrlX.animateWith(
      SpringSimulation(desc, _ctrlX.value, 0.0, velocity.pixelsPerSecond.dx),
    );
    _ctrlY.animateWith(
      SpringSimulation(desc, _ctrlY.value, 0.0, velocity.pixelsPerSecond.dy),
    );
  }

  @override
  void dispose() {
    _ctrlX.dispose();
    _ctrlY.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onPanStart: (_) {
        _ctrlX.stop();
        _ctrlY.stop();
      },
      onPanUpdate: (details) {
        _ctrlX.value = (_ctrlX.value + details.delta.dx).clamp(-140.0, 140.0);
        _ctrlY.value = (_ctrlY.value + details.delta.dy).clamp(-140.0, 140.0);
      },
      onPanEnd: (details) => _snapBack(details.velocity),
      onPanCancel: () => _snapBack(Velocity.zero),
      child: AnimatedBuilder(
        animation: Listenable.merge([_ctrlX, _ctrlY]),
        child: widget.child,
        builder: (_, child) => Transform.translate(
          offset: Offset(_ctrlX.value, _ctrlY.value),
          child: child,
        ),
      ),
    );
  }
}

/// Framer Scroll-Driven Parallax: shifts child smoothly when its nearest
/// ancestor [Scrollable] scrolls.
class StudioScrollParallaxWrapper extends StatefulWidget {
  const StudioScrollParallaxWrapper({
    super.key,
    required this.factor,
    required this.child,
  });

  final double factor;
  final Widget child;

  @override
  State<StudioScrollParallaxWrapper> createState() =>
      _StudioScrollParallaxWrapperState();
}

class _StudioScrollParallaxWrapperState
    extends State<StudioScrollParallaxWrapper> {
  ScrollPosition? _position;
  double _shift = 0.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextPos = Scrollable.maybeOf(context)?.position;
    if (nextPos != _position) {
      _position?.removeListener(_onScroll);
      _position = nextPos;
      _position?.addListener(_onScroll);
      _onScroll();
    }
  }

  void _onScroll() {
    if (!mounted) return;
    final px = _position?.pixels ?? 0.0;
    final nextShift = (px * 0.14 * widget.factor).clamp(-36.0, 36.0);
    if ((nextShift - _shift).abs() > 0.2) {
      setState(() => _shift = nextShift);
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_onScroll);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(0.0, _shift),
      child: widget.child,
    );
  }
}

/// Spline 3D Look-At / Follow Cursor interactive camera tilt:
/// tracks pointer/touch position across the bounds and applies 3D perspective pitch/yaw,
/// springing cleanly back to rest on exit or release.
class StudioLookAt3DWrapper extends StatefulWidget {
  const StudioLookAt3DWrapper({
    super.key,
    required this.perspectiveDepth,
    required this.child,
  });

  final double perspectiveDepth;
  final Widget child;

  @override
  State<StudioLookAt3DWrapper> createState() => _StudioLookAt3DWrapperState();
}

class _StudioLookAt3DWrapperState extends State<StudioLookAt3DWrapper> {
  double _pitchDeg = 0.0;
  double _yawDeg = 0.0;

  void _trackLocal(Offset local, Size size) {
    if (size.width <= 1 || size.height <= 1) return;
    final nx = ((local.dx / size.width) - 0.5) * 2.0;
    final ny = ((local.dy / size.height) - 0.5) * 2.0;
    setState(() {
      _yawDeg = (nx * 16.0).clamp(-18.0, 18.0);
      _pitchDeg = (-ny * 14.0).clamp(-18.0, 18.0);
    });
  }

  void _reset() {
    if (_pitchDeg != 0.0 || _yawDeg != 0.0) {
      setState(() {
        _pitchDeg = 0.0;
        _yawDeg = 0.0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (boxCtx) => MouseRegion(
        onHover: (e) {
          final box = boxCtx.findRenderObject() as RenderBox?;
          if (box != null && box.hasSize) {
            _trackLocal(e.localPosition, box.size);
          }
        },
        onExit: (_) => _reset(),
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (e) {
            final box = boxCtx.findRenderObject() as RenderBox?;
            if (box != null && box.hasSize) {
              _trackLocal(e.localPosition, box.size);
            }
          },
          onPointerMove: (e) {
            final box = boxCtx.findRenderObject() as RenderBox?;
            if (box != null && box.hasSize) {
              _trackLocal(e.localPosition, box.size);
            }
          },
          onPointerUp: (_) => _reset(),
          onPointerCancel: (_) => _reset(),
          child: TweenAnimationBuilder<Offset>(
            tween: Tween<Offset>(end: Offset(_pitchDeg, _yawDeg)),
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            child: widget.child,
            builder: (_, deg, child) {
              if (deg.dx.abs() < 0.05 && deg.dy.abs() < 0.05) {
                return child!;
              }
              final m = Matrix4.identity()
                ..setEntry(3, 2, widget.perspectiveDepth)
                ..rotateX(deg.dx * math.pi / 180.0)
                ..rotateY(deg.dy * math.pi / 180.0);
              return Transform(
                alignment: Alignment.center,
                transform: m,
                child: child,
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Computes normalized `[0..1]` progress for scroll-3D storytelling across
/// `[startPx..endPx]`, holding flat at `0.5` inside optional sticky pause
/// zone `[pauseStart..pauseEnd]` (`0..1` normalized range).
double computeScrollStoryProgress(
  double scrollPx, {
  required double startPx,
  required double endPx,
  double pauseStart = 0.0,
  double pauseEnd = 0.0,
}) {
  final span = math.max(1.0, endPx - startPx);
  final raw = ((scrollPx - startPx) / span).clamp(0.0, 1.0);
  if (pauseEnd > pauseStart + 0.01 && pauseStart > 0.0 && pauseEnd < 1.0) {
    if (raw <= pauseStart) {
      return Curves.easeOutCubic.transform(raw / pauseStart) * 0.5;
    }
    if (raw <= pauseEnd) {
      return 0.5;
    }
    final afterSpan = math.max(0.01, 1.0 - pauseEnd);
    return 0.5 +
        Curves.easeInOutCubic.transform((raw - pauseEnd) / afterSpan) * 0.5;
  }
  return Curves.easeInOutCubic.transform(raw);
}

/// Framer + Spline Scroll-3D Storytelling Engine: smoothly animates any card,
/// badge, or 3D cutout across a scroll track (`dx`, `dy`, `scale`, `3D yaw Y`,
/// `spin Z`, `opacity`) with an optional Sticky Pause Range. Driven by both
/// real dashboard scroll and the Studio Timeline Scrub slider.
class StudioScrollStoryWrapper extends StatefulWidget {
  const StudioScrollStoryWrapper({
    super.key,
    required this.storyOverride,
    required this.previewScrollPx,
    required this.child,
  });

  final ElementOverride storyOverride;
  final double previewScrollPx;
  final Widget child;

  @override
  State<StudioScrollStoryWrapper> createState() =>
      _StudioScrollStoryWrapperState();
}

class _StudioScrollStoryWrapperState extends State<StudioScrollStoryWrapper> {
  ScrollPosition? _position;
  double _realScrollPx = 0.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextPos = Scrollable.maybeOf(context)?.position;
    if (nextPos != _position) {
      _position?.removeListener(_onScroll);
      _position = nextPos;
      _position?.addListener(_onScroll);
      _onScroll();
    }
  }

  void _onScroll() {
    if (!mounted) return;
    final px = _position?.pixels ?? 0.0;
    if ((px - _realScrollPx).abs() > 0.3) {
      setState(() => _realScrollPx = px);
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_onScroll);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ov = widget.storyOverride;
    final effectivePx = math.max(_realScrollPx, widget.previewScrollPx);
    final t = computeScrollStoryProgress(
      effectivePx,
      startPx: ov.scrollStartPx,
      endPx: ov.scrollEndPx,
      pauseStart: ov.scrollPauseStart,
      pauseEnd: ov.scrollPauseEnd,
    );
    if (t <= 0.001) return widget.child;

    final tx = ov.scrollEndDx * t;
    final ty = ov.scrollEndDy * t;
    final sc = (1.0 + (ov.scrollEndScale - 1.0) * t).clamp(0.2, 2.5);
    final ry = ov.scrollEndRotateY * t * math.pi / 180.0;
    final rz = ov.scrollEndRotateZ * t * math.pi / 180.0;
    final op = (1.0 + (ov.scrollEndOpacity - 1.0) * t).clamp(0.05, 1.0);

    final m = Matrix4.identity()
      ..setEntry(3, 2, ov.perspectiveDepth)
      ..rotateY(ry)
      ..rotateZ(rz)
      ..scaleByDouble(sc, sc, 1.0, 1.0);

    Widget res = Transform(
      alignment: Alignment.center,
      transform: m,
      child: widget.child,
    );
    if (tx.abs() > 0.05 || ty.abs() > 0.05) {
      res = Transform.translate(offset: Offset(tx, ty), child: res);
    }
    if (op < 0.995) {
      res = Opacity(opacity: op, child: res);
    }
    return res;
  }
}

/// Renders a luminous MotionSites gradient hairline rim around a rounded box
/// using `shaders/liquid_glass_rim.frag` when available, with a seamless
/// [LinearGradient] fallback for widget tests and non-Impeller renderers.
class LiquidGlassHairlineRim extends StatefulWidget {
  const LiquidGlassHairlineRim({
    super.key,
    this.borderRadius = 20.0,
    this.rimWidth = 1.25,
    this.tint = const Color(0x88FFFFFF),
    this.accent = const Color(0x8810B981),
    this.child,
  });

  final double borderRadius;
  final double rimWidth;
  final Color tint;
  final Color accent;
  final Widget? child;

  @override
  State<LiquidGlassHairlineRim> createState() => _LiquidGlassHairlineRimState();
}

class _LiquidGlassHairlineRimState extends State<LiquidGlassHairlineRim> {
  static ui.FragmentProgram? _cachedProgram;
  static Future<ui.FragmentProgram?>? _loadingProgram;

  ui.FragmentProgram? _program = _cachedProgram;

  static Future<ui.FragmentProgram?> _ensureProgram() {
    if (_cachedProgram != null) {
      return Future<ui.FragmentProgram?>.value(_cachedProgram);
    }
    return _loadingProgram ??= () async {
      try {
        final prog = await ui.FragmentProgram.fromAsset(
          'shaders/liquid_glass_rim.frag',
        );
        _cachedProgram = prog;
        return prog;
      } catch (_) {
        return null;
      }
    }();
  }

  @override
  void initState() {
    super.initState();
    if (_program == null) {
      _ensureProgram().then((prog) {
        if (mounted && prog != null) {
          setState(() => _program = prog);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _LiquidGlassRimPainter(
        program: _program,
        borderRadius: widget.borderRadius,
        rimWidth: widget.rimWidth,
        tint: widget.tint,
        accent: widget.accent,
      ),
      child: widget.child ?? const SizedBox.expand(),
    );
  }
}

class _LiquidGlassRimPainter extends CustomPainter {
  const _LiquidGlassRimPainter({
    required this.program,
    required this.borderRadius,
    required this.rimWidth,
    required this.tint,
    required this.accent,
  });

  final ui.FragmentProgram? program;
  final double borderRadius;
  final double rimWidth;
  final Color tint;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;

    if (program != null) {
      final shader = program!.fragmentShader()
        ..setFloat(0, size.width)
        ..setFloat(1, size.height)
        ..setFloat(2, borderRadius)
        ..setFloat(3, rimWidth)
        ..setFloat(4, tint.r)
        ..setFloat(5, tint.g)
        ..setFloat(6, tint.b)
        ..setFloat(7, tint.a)
        ..setFloat(8, accent.r)
        ..setFloat(9, accent.g)
        ..setFloat(10, accent.b)
        ..setFloat(11, accent.a);
      canvas.drawRect(rect, Paint()..shader = shader);
      return;
    }

    final clampedRadius = math.min(
      borderRadius,
      math.min(size.width, size.height) * 0.5,
    );
    final strokeW = math.max(0.5, rimWidth);
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(strokeW * 0.5),
      Radius.circular(math.max(0.0, clampedRadius - strokeW * 0.5)),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          tint,
          tint.withValues(alpha: tint.a * 0.34),
          tint.withValues(alpha: tint.a * 0.14),
          accent.withValues(alpha: accent.a * 0.38),
          accent,
        ],
        stops: const [0.0, 0.24, 0.5, 0.76, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassRimPainter old) =>
      old.program != program ||
      old.borderRadius != borderRadius ||
      old.rimWidth != rimWidth ||
      old.tint != tint ||
      old.accent != accent;
}
