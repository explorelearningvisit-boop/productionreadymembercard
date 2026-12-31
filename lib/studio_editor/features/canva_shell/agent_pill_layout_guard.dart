import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import '../multi_cursor_stage/multi_cursor_models.dart';
import 'studio_chrome_geometry.dart';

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
    bool includeManagerHud = false,
  }) {
    return StudioChromeGeometry.buildShellObstacles(
      ctrl,
      stageSize,
      topChromeOverride: topChrome,
      bottomChromeOverride: bottomChrome,
      rightChromeOverride: rightChrome,
      includeManagerHud: includeManagerHud,
    );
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
