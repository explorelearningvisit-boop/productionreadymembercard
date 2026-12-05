import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Compact, touch-aware perspective depth for a dashboard surface.
///
/// This is a native Flutter transform, not a WebGL scene. Pointer motion is
/// scoped to this widget so a hover never rebuilds the whole dashboard.
class PerspectiveTilt extends StatefulWidget {
  const PerspectiveTilt({
    required this.child,
    this.enabled = true,
    this.maxTiltRadians = 0.045,
    this.perspective = 0.0014,
    this.hoverDepth = 3,
    this.pressedDepth = 7,
    super.key,
  }) : assert(maxTiltRadians >= 0),
       assert(perspective > 0),
       assert(hoverDepth >= 0),
       assert(pressedDepth >= 0);

  final Widget child;
  final bool enabled;
  final double maxTiltRadians;
  final double perspective;
  final double hoverDepth;
  final double pressedDepth;

  @override
  State<PerspectiveTilt> createState() => _PerspectiveTiltState();
}

class _PerspectiveTiltState extends State<PerspectiveTilt> {
  Offset _tilt = Offset.zero;
  bool _hovered = false;
  bool _pressed = false;
  bool _pointerDown = false;

  void _updateTilt(Offset position, Size size) {
    if (size.width <= 0 ||
        size.height <= 0 ||
        !size.width.isFinite ||
        !size.height.isFinite) {
      return;
    }
    final next = Offset(
      ((position.dx / size.width) * 2 - 1).clamp(-1.0, 1.0).toDouble(),
      ((position.dy / size.height) * 2 - 1).clamp(-1.0, 1.0).toDouble(),
    );
    if ((next - _tilt).distance < 0.01) return;
    setState(() => _tilt = next);
  }

  void _exit() {
    if (!_hovered && !_pressed && _tilt == Offset.zero) return;
    setState(() {
      _hovered = false;
      _pressed = false;
      _pointerDown = false;
      _tilt = Offset.zero;
    });
  }

  void _press(PointerDownEvent event, Size size) {
    if (!widget.enabled || event.kind == PointerDeviceKind.mouse) return;
    _pointerDown = true;
    setState(() => _pressed = true);
    _updateTilt(event.localPosition, size);
  }

  void _move(PointerMoveEvent event, Size size) {
    if (widget.enabled && _pointerDown) {
      _updateTilt(event.localPosition, size);
    }
  }

  void _release({bool cancelled = false}) {
    if (!_pointerDown && !_pressed) return;
    _pointerDown = false;
    setState(() {
      _pressed = false;
      if (cancelled || !_hovered) _tilt = Offset.zero;
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final interactive = widget.enabled && !reduceMotion;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final canMeasure =
            size.width.isFinite &&
            size.height.isFinite &&
            size.width > 0 &&
            size.height > 0;
        final active = interactive && canMeasure && (_hovered || _pressed);
        final tilt = active ? _tilt : Offset.zero;
        final transform = Matrix4.identity();

        if (active) {
          transform
            ..setEntry(3, 2, widget.perspective)
            ..rotateX(-tilt.dy * widget.maxTiltRadians)
            ..rotateY(tilt.dx * widget.maxTiltRadians)
            ..translate(
              0.0,
              0.0,
              _pressed ? widget.pressedDepth : widget.hoverDepth,
            );
        }

        return MouseRegion(
          onHover: (event) {
            if (!interactive || !canMeasure) return;
            if (!_hovered) setState(() => _hovered = true);
            _updateTilt(event.localPosition, size);
          },
          onExit: (_) => _exit(),
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (event) => _press(event, size),
            onPointerMove: (event) => _move(event, size),
            onPointerUp: (_) => _release(),
            onPointerCancel: (_) => _release(cancelled: true),
            child: Transform(
              key: const ValueKey('perspective-tilt-transform'),
              alignment: Alignment.center,
              transform: transform,
              child: AnimatedScale(
                scale: !interactive
                    ? 1
                    : _pressed
                    ? 0.988
                    : 1,
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 120),
                curve: Curves.easeOutCubic,
                child: widget.child,
              ),
            ),
          ),
        );
      },
    );
  }
}
