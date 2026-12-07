import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/member_theme.dart';

/// Velocity-preserving spring press response using Flutter's physics engine.
/// Respects reduced-motion accessibility settings and keeps tap semantics intact.
class SpringTapCard extends StatefulWidget {
  const SpringTapCard({
    required this.child,
    this.onTap,
    this.pressedScale = 0.968,
    this.borderRadius = BorderRadius.zero,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final BorderRadius borderRadius;

  @override
  State<SpringTapCard> createState() => _SpringTapCardState();
}

class _SpringTapCardState extends State<SpringTapCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  static const _spring = SpringDescription(
    mass: 0.9,
    stiffness: 420.0,
    damping: 26.0,
  );

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this, value: 1.0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _animateScale(double target) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _controller.value = 1.0;
      return;
    }
    final velocity = _controller.velocity;
    final simulation = SpringSimulation(
      _spring,
      _controller.value,
      target,
      velocity,
    );
    _controller.animateWith(simulation);
  }

  @override
  Widget build(BuildContext context) {
    final interactive = widget.onTap != null;
    if (!interactive) return widget.child;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _animateScale(widget.pressedScale),
      onPointerUp: (_) => _animateScale(1.0),
      onPointerCancel: (_) => _animateScale(1.0),
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final scale = _controller.value.clamp(0.92, 1.04).toDouble();
          return Transform.scale(
            scale: scale,
            alignment: Alignment.center,
            child: child,
          );
        },
      ),
    );
  }
}

/// Multi-layer 3D frosted crystal glass surface with top inner specular bevel.
class GlassSpecularSurface extends StatelessWidget {
  const GlassSpecularSurface({
    required this.child,
    this.colors = const [Color(0xFF151E16), Color(0xFF0C130D)],
    this.borderColor = const Color(0xFF2E3E2A),
    this.borderWidth = 1.5,
    this.shadowColor = const Color(0xFF4C7BE8),
    this.shadowOpacity = 0.22,
    this.radius = 16,
    this.padding = EdgeInsets.zero,
    this.clip = true,
    super.key,
  });

  final Widget child;
  final List<Color> colors;
  final Color borderColor;
  final double borderWidth;
  final Color shadowColor;
  final double shadowOpacity;
  final double radius;
  final EdgeInsetsGeometry padding;
  final bool clip;

  @override
  Widget build(BuildContext context) {
    final radiusGeometry = BorderRadius.circular(radius);
    return Container(
      padding: padding,
      clipBehavior: clip ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: radiusGeometry,
        border: Border.all(
          color: borderColor.withOpacity(0.95),
          width: borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: shadowColor.withOpacity(shadowOpacity),
            blurRadius: 10,
            spreadRadius: 0.3,
            offset: const Offset(0, 3),
          ),
          BoxShadow(
            color: MemberTheme.neon.withOpacity(0.08),
            blurRadius: 1.5,
            offset: const Offset(0, -0.6),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Soft elliptical ambient shadow under transparent product/avatar PNG cutouts
/// so artwork feels physically anchored in 3D space.
class GroundShadowWrapper extends StatelessWidget {
  const GroundShadowWrapper({
    required this.child,
    this.shadowColor = const Color(0xFF10203A),
    this.intensity = 0.24,
    this.backlightColor,
    super.key,
  });

  final Widget child;
  final Color shadowColor;
  final double intensity;
  final Color? backlightColor;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        if (backlightColor != null)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    backlightColor!.withOpacity(0.28),
                    backlightColor!.withOpacity(0.0),
                  ],
                  radius: 0.72,
                ),
              ),
            ),
          ),
        Positioned(
          left: 6,
          right: 6,
          bottom: 0,
          height: 7,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              gradient: RadialGradient(
                colors: [
                  shadowColor.withOpacity(intensity),
                  shadowColor.withOpacity(0.0),
                ],
                radius: 0.85,
              ),
            ),
          ),
        ),
        Padding(padding: const EdgeInsets.only(bottom: 2), child: child),
      ],
    );
  }
}
