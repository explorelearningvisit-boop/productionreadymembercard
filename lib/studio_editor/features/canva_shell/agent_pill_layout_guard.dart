import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import '../multi_cursor_stage/multi_cursor_models.dart';

/// Enforces non-overlapping layout boundaries between animated AI robot pills
/// and open Canva Studio drawers / controls (`288 BADGYM` visual fix).
///
/// Prevents full robot badges & `💭` thought bubbles from stacking directly over
/// actionable drawer buttons (`Open Stitch & Pro Hub`, `Voice AI Command`, etc.).
abstract final class AgentPillLayoutGuard {
  /// Returns high-weight [CursorObstacleRect]s covering currently open drawers
  /// so [CursorCollisionSolver] steers robot pills cleanly outside action trays.
  static List<CursorObstacleRect> buildDrawerObstacles(
    LayoutDebugController ctrl,
    Size stageSize, {
    required double topChrome,
    required double bottomChrome,
    required double rightChrome,
  }) {
    final obs = <CursorObstacleRect>[];
    if (!ctrl.enabled) return obs;

    // 1. Open Canva category drawer (typically docked right beside vertical rail)
    final anyDrawerOpen =
        ctrl.canvaRailIndex >= 0 ||
        ctrl.assetsTrayOpen ||
        ctrl.layersPanelOpen ||
        ctrl.pagesPanelOpen ||
        ctrl.proToolsPanelOpen ||
        ctrl.pinterestPanelOpen ||
        ctrl.aiPanelOpen;

    if (anyDrawerOpen) {
      final drawerW = (stageSize.width * 0.58).clamp(185.0, 232.0);
      final drawerLeft = (stageSize.width - rightChrome - drawerW - 10.0).clamp(
        68.0,
        stageSize.width - 100.0,
      );
      obs.add(
        CursorObstacleRect(
          rect: Rect.fromLTWH(
            drawerLeft,
            topChrome + 4.0,
            drawerW,
            (stageSize.height - topChrome - bottomChrome - 12.0).clamp(
              140.0,
              stageSize.height,
            ),
          ),
          weight: 9.0,
        ),
      );
    }

    // 2. Focused bottom slider tray
    if (ctrl.focusedToolTrayOpen && ctrl.selectedId != null) {
      obs.add(
        CursorObstacleRect(
          rect: Rect.fromLTWH(
            8.0,
            (stageSize.height - bottomChrome - 124.0).clamp(
              topChrome,
              stageSize.height,
            ),
            (stageSize.width - rightChrome - 16.0).clamp(
              120.0,
              stageSize.width,
            ),
            118.0,
          ),
          weight: 8.0,
        ),
      );
    }
    return obs;
  }

  /// True when [cursorPos] lies inside an open drawer area, so the overlay
  /// collapses its bulky pill down to a crisp pointer arrow + tiny dot badge.
  static bool isInsideObstacle(
    Offset cursorPos,
    List<CursorObstacleRect> obstacles,
  ) {
    for (final o in obstacles) {
      if (o.rect.contains(cursorPos)) return true;
    }
    return false;
  }
}
