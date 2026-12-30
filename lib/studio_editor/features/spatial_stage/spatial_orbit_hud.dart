import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import '../canva_shell/canva_theme.dart';
import 'spatial_scene_layer.dart';

/// Compact interactive **2.5D Camera Orbit & Z-Depth Mini HUD** restoring direct
/// yaw, pitch, focus-target, and reset-2D controls when `spatialMode` is active.
class SpatialOrbitHud extends StatelessWidget {
  const SpatialOrbitHud({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  Widget build(BuildContext context) {
    final sp = SpatialSceneController.instance;
    return ListenableBuilder(
      listenable: sp,
      builder: (_, _) {
        if (!sp.spatialMode) return const SizedBox.shrink();
        final yawDeg = (sp.cameraYaw * 57.3).round();
        final pitchDeg = (sp.cameraPitch * 57.3).round();
        final focus = sp.focusedId ?? ctrl.selectedId ?? 'Canvas';
        final zDepth = sp.nodes
            .where((n) => n.id == focus)
            .map((n) => n.zDepth.round())
            .firstOrNull;

        return Material(
          key: const ValueKey('spatial-orbit-hud'),
          color: const Color(0xD90F172A),
          borderRadius: BorderRadius.circular(14),
          elevation: 4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: CanvaStudioTokens.headerTeal.withValues(alpha: 0.6),
              ),
            ),
            child: Wrap(
              spacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '2.5D ${yawDeg >= 0 ? "+$yawDeg" : yawDeg}°/${pitchDeg >= 0 ? "+$pitchDeg" : pitchDeg}° · $focus${zDepth != null ? " Z+$zDepth" : ""}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9.0,
                    fontWeight: FontWeight.w800,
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
                  onTap: () => sp.setCamera(pitch: sp.cameraPitch + 0.04),
                ),
                _HudPillBtn(
                  key: const ValueKey('spatial-pitch-down'),
                  label: '▼',
                  onTap: () => sp.setCamera(pitch: sp.cameraPitch - 0.04),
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
                  onTap: () =>
                      sp.setLayerDepth(focus, ((zDepth ?? 16) + 8).toDouble()),
                ),
                _HudPillBtn(
                  key: const ValueKey('spatial-z-down'),
                  label: '-Z',
                  onTap: () =>
                      sp.setLayerDepth(focus, ((zDepth ?? 16) - 8).toDouble()),
                ),
                _HudPillBtn(
                  key: const ValueKey('spatial-reset-2d'),
                  label: '2D',
                  onTap: () => sp.setSpatialMode(false),
                ),
              ],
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
