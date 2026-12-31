import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import '../canva_shell/canva_theme.dart';
import 'spatial_scene_layer.dart';

/// Compact interactive **2.5D Camera Orbit & Z-Depth Mini HUD** restoring direct
/// yaw, pitch, focus-target, and reset-2D controls when `spatialMode` is active.
/// Freely draggable across the stage via `Transform.translate`.
class SpatialOrbitHud extends StatefulWidget {
  const SpatialOrbitHud({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<SpatialOrbitHud> createState() => _SpatialOrbitHudState();
}

class _SpatialOrbitHudState extends State<SpatialOrbitHud> {
  double _dragDx = 0.0;
  double _dragDy = 0.0;

  @override
  Widget build(BuildContext context) {
    final sp = SpatialSceneController.instance;
    final ctrl = widget.ctrl;
    return ListenableBuilder(
      listenable: Listenable.merge([sp, ctrl]),
      builder: (_, _) {
        if (!sp.spatialMode) return const SizedBox.shrink();
        final size = MediaQuery.sizeOf(context);
        final maxW = (size.width - 20.0).clamp(160.0, 420.0);
        final yawDeg = (sp.cameraYaw * 57.3).round();
        final pitchDeg = (sp.cameraPitch * 57.3).round();
        final focus = sp.focusedId ?? ctrl.selectedId ?? 'Canvas';
        final zDepth = sp.nodes
            .where((n) => n.id == focus)
            .map((n) => n.zDepth.round())
            .firstOrNull;

        return Transform.translate(
          offset: Offset(_dragDx, _dragDy),
          child: AnimatedOpacity(
            opacity: ctrl.toolBarPeek ? 0.28 : 1.0,
            duration: const Duration(milliseconds: 140),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (d) => setState(() {
                final minDx = -(size.width * 0.25).clamp(10.0, 120.0);
                final maxDx = (size.width - 120.0).clamp(40.0, size.width);
                final minDy = -(size.height - 180.0).clamp(60.0, size.height);
                const maxDy = 120.0;
                _dragDx = (_dragDx + d.delta.dx).clamp(minDx, maxDx);
                _dragDy = (_dragDy + d.delta.dy).clamp(minDy, maxDy);
              }),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxW),
                child: Material(
                  key: const ValueKey('spatial-orbit-hud'),
                  color: const Color(0xD90F172A),
                  borderRadius: BorderRadius.circular(14),
                  elevation: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: CanvaStudioTokens.headerTeal.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        GestureDetector(
                          key: const ValueKey('spatial-orbit-drag-grip'),
                          behavior: HitTestBehavior.opaque,
                          onDoubleTap: () => setState(() {
                            _dragDx = 0.0;
                            _dragDy = 0.0;
                          }),
                          child: const Icon(
                            Icons.drag_indicator_rounded,
                            size: 13,
                            color: Colors.white70,
                          ),
                        ),
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: maxW - 44),
                          child: Text(
                            '2.5D ${yawDeg >= 0 ? "+$yawDeg" : yawDeg}°/${pitchDeg >= 0 ? "+$pitchDeg" : pitchDeg}° · $focus${zDepth != null ? " Z+$zDepth" : ""}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.0,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        _HudPillBtn(
                          key: const ValueKey('spatial-yaw-left'),
                          label: '◀',
                          onTap: () => sp.setCamera(yaw: sp.cameraYaw - 0.05),
                        ),
                        _HudPillBtn(
                          key: const ValueKey('spatial-yaw-right'),
                          label: '▶',
                          onTap: () => sp.setCamera(yaw: sp.cameraYaw + 0.05),
                        ),
                        _HudPillBtn(
                          key: const ValueKey('spatial-pitch-up'),
                          label: '▲',
                          onTap: () =>
                              sp.setCamera(pitch: sp.cameraPitch + 0.04),
                        ),
                        _HudPillBtn(
                          key: const ValueKey('spatial-pitch-down'),
                          label: '▼',
                          onTap: () =>
                              sp.setCamera(pitch: sp.cameraPitch - 0.04),
                        ),
                        _HudPillBtn(
                          key: const ValueKey('spatial-focus-selected'),
                          label: 'Focus',
                          onTap: () {
                            final tid = ctrl.selectedId ?? 'PassFrame';
                            sp.focusObject(
                              tid,
                              bounds: ctrl.rectFor(tid),
                              viewport: ctrl.viewportSize,
                            );
                          },
                        ),
                        _HudPillBtn(
                          key: const ValueKey('spatial-z-up'),
                          label: '+Z',
                          onTap: () => sp.setLayerDepth(
                            focus,
                            ((zDepth ?? 16) + 8).toDouble(),
                          ),
                        ),
                        _HudPillBtn(
                          key: const ValueKey('spatial-z-down'),
                          label: '-Z',
                          onTap: () => sp.setLayerDepth(
                            focus,
                            ((zDepth ?? 16) - 8).toDouble(),
                          ),
                        ),
                        _HudPillBtn(
                          key: const ValueKey('spatial-reset-2d'),
                          label: '2D',
                          onTap: () => sp.setSpatialMode(false),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HudPillBtn extends StatelessWidget {
  const _HudPillBtn({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 8.8,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
