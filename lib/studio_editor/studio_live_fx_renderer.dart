import 'package:flutter/material.dart';
import 'package:flutter_glass/flutter_glass.dart';
import 'package:flutter_neumorphic_plus/flutter_neumorphic.dart' as neu;
import 'package:flutter_shaders_ui/flutter_shaders_ui.dart';

import 'studio_models.dart';

/// Live Dashboard Canvas Shader Backdrop presets powered by
/// `erykkruk/flutter_shaders_ui` (MIT) and `muhittincamdali/FlutterGlass` (MIT).
enum StudioCanvasShaderMode {
  autoTheme('Auto (Theme)'),
  off('Off'),
  aurora('Aurora GPU'),
  meshGradient('Mesh Shader'),
  water('Water'),
  wave('Wave'),
  fire('Fire'),
  pulse('Pulse'),
  glowOrb('Glow Orb'),
  snow('Snow'),
  frosted('Frosted');

  const StudioCanvasShaderMode(this.label);
  final String label;

  static StudioCanvasShaderMode fromIndex(int idx) =>
      values[idx.clamp(0, values.length - 1)];
}

/// Renders real GPU GLSL fragment shaders directly behind the live BAD GYM
/// dashboard canvas, driven either by explicit user selection or automatically
/// from the active [StudioDesignTheme]'s visual language.
class StudioCanvasShaderLayer extends StatelessWidget {
  const StudioCanvasShaderLayer({
    super.key,
    required this.presetIndex,
    required this.opacity,
    required this.theme,
  });

  final int presetIndex;
  final double opacity;
  final StudioDesignTheme theme;

  StudioCanvasShaderMode? _resolvedMode() {
    final mode = StudioCanvasShaderMode.fromIndex(presetIndex);
    if (mode == StudioCanvasShaderMode.off) return null;
    if (mode != StudioCanvasShaderMode.autoTheme) return mode;

    // Auto-select GPU shader ONLY when theme explicitly represents dark/glow
    // aurora aesthetics so classic clean pearl/minimal themes stay crisp.
    if (theme.styleKind == PosterStyleKind.cosmicNeonGlass ||
        theme.styleKind == PosterStyleKind.matteSlateGlow ||
        theme.rimGlowIntensity >= 0.92) {
      return switch (theme.motionPreset) {
        StudioThemeMotionPreset.arcGlow ||
        StudioThemeMotionPreset.glowPulse => StudioCanvasShaderMode.aurora,
        StudioThemeMotionPreset.ribbonDrift ||
        StudioThemeMotionPreset.parallaxSweep => StudioCanvasShaderMode.wave,
        StudioThemeMotionPreset.productReveal =>
          StudioCanvasShaderMode.meshGradient,
        _ => null,
      };
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    final mode = _resolvedMode();
    if (mode == null) return const SizedBox.shrink();

    final c1 = Color(theme.accentPrimary);
    final c2 = Color(theme.accentSecondary);
    final c3 = Color(theme.accentBadge);
    final c4 = Color(theme.canvasBottom);

    final Widget shader = switch (mode) {
      StudioCanvasShaderMode.aurora => AuroraEffect(
        intensity: 0.65,
        color1: c1,
        color2: c2,
      ),
      StudioCanvasShaderMode.meshGradient => ShaderMeshGradient(
        colors: [c1, c2, c3, c4],
      ),
      StudioCanvasShaderMode.water => WaterEffect(color1: c1, color2: c2),
      StudioCanvasShaderMode.wave => WaveBackground(color1: c1, color2: c2),
      StudioCanvasShaderMode.fire => FireEffect(
        intensity: 0.55,
        color1: c1,
        color2: c2,
      ),
      StudioCanvasShaderMode.pulse => PulseEffect(
        color: c1,
        child: const SizedBox.expand(),
      ),
      StudioCanvasShaderMode.glowOrb => GlowOrb(
        color: c1,
        child: const SizedBox.expand(),
      ),
      StudioCanvasShaderMode.snow => SnowEffect(child: const SizedBox.expand()),
      StudioCanvasShaderMode.frosted => FrostedSurface(
        blurSigma: 14,
        frost: 0.25,
        child: const SizedBox.expand(),
      ),
      _ => const SizedBox.shrink(),
    };

    return Positioned.fill(
      key: ValueKey('canvas-gpu-shader-${mode.name}'),
      child: IgnorePointer(
        child: Opacity(opacity: opacity.clamp(0.08, 0.92), child: shader),
      ),
    );
  }
}

/// Applies real **`FlutterGlass`**, **`flutter_shaders_ui`**, or
/// **`flutter_neumorphic_plus`** interactive effects directly onto any dashboard
/// component or card (`ov.fxPreset > 0`).
class StudioElementFxWrapper extends StatelessWidget {
  const StudioElementFxWrapper({
    super.key,
    required this.fxPreset,
    required this.radius,
    required this.frostBlur,
    required this.depthZ,
    required this.theme,
    required this.child,
  });

  /// `0 = None, 1 = Liquid Glass, 2 = Glow Border, 3 = Neumorphic 3D,
  ///  4 = Shimmer, 5 = Pulse, 6 = Ripple`
  final int fxPreset;
  final double radius;
  final double frostBlur;
  final double depthZ;
  final StudioDesignTheme theme;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (fxPreset <= 0) return child;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final c1 = Color(theme.accentPrimary);
    final c2 = Color(theme.accentSecondary);
    final c3 = Color(theme.accentBadge);

    switch (fxPreset) {
      case 1:
        return GlassSurface(
          style: GlassStyle(
            blurSigma: frostBlur > 0 ? frostBlur : 14,
            tintOpacity: 0.22,
            borderRadius: BorderRadius.circular(radius),
            corners: GlassCorners.continuous,
            borderWidth: 1.2,
          ),
          child: child,
        );
      case 2:
        if (reducedMotion) {
          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: c1, width: 2.0),
            ),
            child: child,
          );
        }
        return AnimatedGradientBorder(
          borderRadius: radius,
          borderWidth: 2.2,
          glow: 0.4,
          colors: [c1, c2, c3, c1],
          child: child,
        );
      case 3:
        final baseColor = Color(theme.cardSurfaceTop);
        return neu.Neumorphic(
          style: neu.NeumorphicStyle(
            shape: neu.NeumorphicShape.convex,
            depth: depthZ > 0 ? depthZ.clamp(2.0, 12.0) : 6.0,
            intensity: 0.72,
            color: baseColor.withValues(alpha: 0.92),
            boxShape: neu.NeumorphicBoxShape.roundRect(
              BorderRadius.circular(radius),
            ),
          ),
          child: child,
        );
      case 4:
        return reducedMotion ? child : ShimmerEffect(child: child);
      case 5:
        return reducedMotion ? child : PulseEffect(color: c1, child: child);
      case 6:
        return reducedMotion ? child : RippleEffect(child: child);
      default:
        return child;
    }
  }
}

/// Shared Canva-authentic typography & label effect layer (`fxStyle 1..7`)
/// rendered uniformly across Studio preview boxes and User Edition runtime.
///
/// `1 = Shadow, 2 = Lift, 3 = Hollow Outline, 4 = Splice Offset,
///  5 = Echo Layered, 6 = Glitch Cyan/Magenta, 7 = Neon Glow`.
Widget wrapStudioTextFxLayer({
  required int fxStyle,
  required Color accent,
  Color? textColor,
  required Widget child,
}) {
  if (fxStyle <= 0) return child;
  final baseCol = textColor ?? accent;
  return switch (fxStyle) {
    1 => DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.48),
            blurRadius: 6,
            offset: const Offset(2, 3),
          ),
        ],
      ),
      child: child,
    ),
    2 => DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 14,
            spreadRadius: 1,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    ),
    3 => DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: baseCol.withValues(alpha: 0.85), width: 1.4),
      ),
      child: Opacity(opacity: 0.86, child: child),
    ),
    4 => Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        Transform.translate(
          offset: const Offset(2.5, 2.5),
          child: Opacity(
            opacity: 0.42,
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(accent, BlendMode.srcATop),
              child: child,
            ),
          ),
        ),
        child,
      ],
    ),
    5 => Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        Transform.translate(
          offset: const Offset(-2.5, 2.5),
          child: Opacity(opacity: 0.28, child: child),
        ),
        Transform.translate(
          offset: const Offset(-1.2, 1.2),
          child: Opacity(opacity: 0.52, child: child),
        ),
        child,
      ],
    ),
    6 => Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        Transform.translate(
          offset: const Offset(-2.0, 0.0),
          child: ColorFiltered(
            colorFilter: const ColorFilter.mode(
              Color(0x8800F0FF),
              BlendMode.srcATop,
            ),
            child: child,
          ),
        ),
        Transform.translate(
          offset: const Offset(2.0, 0.0),
          child: ColorFiltered(
            colorFilter: const ColorFilter.mode(
              Color(0x88FF007F),
              BlendMode.srcATop,
            ),
            child: child,
          ),
        ),
        child,
      ],
    ),
    7 => DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: baseCol.withValues(alpha: 0.78),
            blurRadius: 12,
            spreadRadius: 1.0,
          ),
          BoxShadow(
            color: accent.withValues(alpha: 0.42),
            blurRadius: 20,
            spreadRadius: 2.0,
          ),
        ],
      ),
      child: child,
    ),
    _ => child,
  };
}
