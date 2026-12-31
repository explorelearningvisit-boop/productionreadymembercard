import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import '../multi_cursor_stage/multi_cursor_models.dart';

/// Shared deterministic layout geometry & obstacle source of truth across
/// Canva toolbars, drawers, Telemetry HUD, Omnibar, Manager HUD, Lock banner,
/// cursor collision solver, and `:8766/agent/spatial-map`.
abstract final class StudioChromeGeometry {
  /// Stable shell widget IDs exported to `:8766/agent/spatial-map` and usable
  /// as `targetElementId` targets for cursor orchestration.
  static const List<String> shellElementIds = <String>[
    'CanvaTopBar',
    'CanvaContextualBar',
    'CanvaRightRail',
    'CanvaCategoryDrawer',
    'CanvaFocusedTray',
    'StudioDragBar',
    'StudioTelemetryHud',
    'StudioCommandOmnibar',
    'ManagerDirectorHud',
  ];

  static bool isToolbarElementId(String id) => shellElementIds.contains(id);

  /// Shared top offset (below [topChrome]) for the category drawer when the
  /// Manager Director HUD is visibly docked above it.
  static const double managerDrawerTopOffset = 54.0;

  /// Post-frame zero-rebuild global-rect reporter shared by floating shell widgets.
  static void scheduleReportRect(
    LayoutDebugController ctrl,
    String id,
    GlobalKey key,
  ) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = key.currentContext;
      if (ctx == null) return;
      final ro = ctx.findRenderObject();
      if (ro is RenderBox && ro.hasSize) {
        final tl = ro.localToGlobal(Offset.zero);
        ctrl.reportShellRect(id, tl & ro.size);
      }
    });
  }

  /// Standard top offset for [CanvaContextualActionBar] cleanly below [CanvaTopWorkspaceBar].
  static double contextualBarTop(LayoutDebugController ctrl) =>
      ctrl.topBarMinimized ? 36.0 : 40.0;

  /// Vertical height reserved at the top by visible Canva bars so HUDs,
  /// edge docks, drawers, and cursors never slice contextual action pills.
  static double topChrome(LayoutDebugController ctrl) {
    if (!ctrl.enabled || ctrl.toolBarHidden) return 28.0;
    if (ctrl.selectedId != null &&
        !ctrl.panelMaximized &&
        !ctrl.canvaResizeOpen) {
      return 78.0;
    }
    return ctrl.topBarMinimized ? 38.0 : 42.0;
  }

  /// Horizontal inset reserved along the right edge by [CanvaRightVerticalRail].
  static double rightChrome(LayoutDebugController ctrl) =>
      ctrl.enabled && !ctrl.canvaRailCollapsed && !ctrl.toolBarHidden
      ? 56.0
      : 0.0;

  /// Top edge (measured from bottom) of the bottom Studio Drag Bar.
  static double dragBarTopFromBottom(LayoutDebugController ctrl) {
    if (!ctrl.enabled || ctrl.toolBarHidden) return 8.0;
    if (ctrl.toolBarMinimized) return 44.0;
    final h = ctrl.toolBarSize?.height.clamp(46.0, 320.0) ?? 76.0;
    return (h + ctrl.toolBarOffset.dy + 8.0).clamp(44.0, 340.0);
  }

  /// Bottom offset for [StudioTelemetryHudRibbon] sitting cleanly above Drag Bar.
  static double telemetryBottom(LayoutDebugController ctrl) =>
      dragBarTopFromBottom(ctrl) + 2.0;

  /// Bottom offset for [CanvaFocusedToolTray], clearing Telemetry HUD when active.
  static double focusedTrayBottom(LayoutDebugController ctrl) {
    final base = dragBarTopFromBottom(ctrl);
    return base + (ctrl.showHudBanner ? 34.0 : 4.0);
  }

  /// Bottom offset for [StudioCommandOmnibar], stepping cleanly above open
  /// Telemetry HUD and [CanvaFocusedToolTray] so color swatches are never covered.
  static double omnibarBottom(LayoutDebugController ctrl) {
    if (!ctrl.enabled || ctrl.toolBarHidden) return 10.0;
    if (ctrl.focusedToolTrayOpen && ctrl.selectedId != null) {
      return focusedTrayBottom(ctrl) + 124.0;
    }
    final base = dragBarTopFromBottom(ctrl);
    return ctrl.showHudBanner ? base + 34.0 : base + 2.0;
  }

  /// Top offset for `ai-canvas-lock-banner` below active Canva top/context bars.
  static double lockBannerTop(LayoutDebugController ctrl) {
    if (!ctrl.enabled || ctrl.toolBarHidden) return 8.0;
    if (ctrl.selectedId != null && !ctrl.panelMaximized) return 78.0;
    return ctrl.topBarMinimized ? 38.0 : 42.0;
  }

  static bool anyDrawerOpen(LayoutDebugController ctrl) =>
      ctrl.enabled &&
      !ctrl.toolBarHidden &&
      !ctrl.panelExpanded &&
      !ctrl.panelMaximized &&
      (ctrl.canvaRailIndex >= 0 ||
          ctrl.assetsTrayOpen ||
          ctrl.layersPanelOpen ||
          ctrl.pagesPanelOpen ||
          ctrl.proToolsPanelOpen ||
          ctrl.pinterestPanelOpen ||
          ctrl.aiPanelOpen);

  /// Computes exact [CanvaCategoryDrawer] rectangle using actual drawer sizing,
  /// leaving a top band below [ManagerDirectorHud] when active.
  static Rect? drawerRect(
    LayoutDebugController ctrl,
    Size stageSize, {
    bool managerActive = false,
  }) {
    if (!ctrl.enabled ||
        ctrl.toolBarHidden ||
        ctrl.canvaRailCollapsed ||
        ctrl.panelExpanded ||
        ctrl.panelMaximized) {
      return null;
    }
    final isCanvaDrawer = ctrl.canvaRailIndex >= 0;
    if (!isCanvaDrawer && !anyDrawerOpen(ctrl)) return null;

    final maxW = isCanvaDrawer
        ? (stageSize.width - 68.0).clamp(176.0, 214.0).toDouble()
        : (stageSize.width * 0.58).clamp(180.0, 232.0).toDouble();
    final rightPos = isCanvaDrawer ? 60.0 : rightChrome(ctrl) + 8.0;
    final left = (stageSize.width - rightPos - maxW)
        .clamp(8.0, math.max<double>(8.0, stageSize.width - 80.0))
        .toDouble();
    final top =
        topChrome(ctrl) + (managerActive ? managerDrawerTopOffset : 4.0);
    final bottomReserve = ctrl.focusedToolTrayOpen && ctrl.selectedId != null
        ? focusedTrayBottom(ctrl) + 124.0
        : (ctrl.toolBarMinimized ? 54.0 : 84.0);
    final height = (stageSize.height - top - bottomReserve)
        .clamp(120.0, stageSize.height)
        .toDouble();
    return Rect.fromLTWH(left, top, maxW, height);
  }

  /// Resolves default `(top, left, width, forceCompact)` for [ManagerDirectorHud]
  /// so it clears contextual bars and compacts cleanly above open drawers.
  static ({double top, double left, double width, bool forceCompact})
  managerHudDefaults(
    LayoutDebugController ctrl,
    Size stageSize, {
    bool aiLocked = false,
  }) {
    final baseTop = topChrome(ctrl) + 4.0 + (aiLocked ? 34.0 : 0.0);
    final rightPad = rightChrome(ctrl);
    final drawerOpen = anyDrawerOpen(ctrl) && !ctrl.canvaRailCollapsed;
    final capW = stageSize.width <= 340.0 ? 216.0 : 228.0;
    final avail = (stageSize.width - rightPad - 18.0).clamp(164.0, capW);
    return (
      top: baseTop,
      left: 10.0,
      width: drawerOpen
          ? (stageSize.width - rightPad - 18.0).clamp(164.0, 280.0)
          : avail,
      forceCompact: drawerOpen,
    );
  }

  /// Aggregates active shell obstacles (drawers, trays, telemetry, omnibar,
  /// Manager HUD) for [CursorCollisionSolver] and [SpatialOverlapAuditor].
  static List<CursorObstacleRect> buildShellObstacles(
    LayoutDebugController ctrl,
    Size stageSize, {
    double? topChromeOverride,
    double? bottomChromeOverride,
    double? rightChromeOverride,
    bool includeManagerHud = false,
    Rect? managerHudRect,
  }) {
    final obs = <CursorObstacleRect>[];
    if (!ctrl.enabled || ctrl.toolBarHidden) return obs;

    final topPad = topChromeOverride ?? topChrome(ctrl);
    final rightPad = rightChromeOverride ?? rightChrome(ctrl);
    final bottomPad = bottomChromeOverride ?? dragBarTopFromBottom(ctrl);

    final dRect =
        ctrl.shellRects['CanvaCategoryDrawer'] ??
        drawerRect(ctrl, stageSize, managerActive: includeManagerHud);
    if (dRect != null && !dRect.isEmpty) {
      obs.add(CursorObstacleRect(rect: dRect, weight: 10.0));
    }

    if (ctrl.focusedToolTrayOpen && ctrl.selectedId != null) {
      final trayRect =
          ctrl.shellRects['CanvaFocusedTray'] ??
          Rect.fromLTWH(
            8.0,
            (stageSize.height - focusedTrayBottom(ctrl) - 118.0).clamp(
              topPad,
              stageSize.height,
            ),
            (stageSize.width - rightPad - 16.0).clamp(120.0, stageSize.width),
            114.0,
          );
      obs.add(CursorObstacleRect(rect: trayRect, weight: 9.0));
    }

    if (ctrl.showHudBanner && ctrl.selectedId != null) {
      final hudRect =
          ctrl.shellRects['StudioTelemetryHud'] ??
          Rect.fromLTWH(
            8.0,
            (stageSize.height - telemetryBottom(ctrl) - 28.0).clamp(
              topPad,
              stageSize.height,
            ),
            (stageSize.width - 16.0).clamp(120.0, stageSize.width),
            26.0,
          );
      obs.add(CursorObstacleRect(rect: hudRect, weight: 8.5));
    }

    final omniRect = ctrl.shellRects['StudioCommandOmnibar'];
    if (omniRect != null && !omniRect.isEmpty) {
      obs.add(CursorObstacleRect(rect: omniRect, weight: 9.5));
    } else {
      obs.add(
        CursorObstacleRect(
          rect: Rect.fromLTWH(
            10.0,
            (stageSize.height - omnibarBottom(ctrl) - 34.0).clamp(
              topPad,
              stageSize.height,
            ),
            165.0,
            34.0,
          ),
          weight: 8.0,
        ),
      );
    }

    if (includeManagerHud) {
      final mRect = managerHudRect ?? ctrl.shellRects['ManagerDirectorHud'];
      if (mRect != null && !mRect.isEmpty) {
        obs.add(CursorObstacleRect(rect: mRect, weight: 12.0));
      } else {
        final d = managerHudDefaults(ctrl, stageSize);
        obs.add(
          CursorObstacleRect(
            rect: Rect.fromLTWH(d.left, d.top, d.width, 112.0),
            weight: 12.0,
          ),
        );
      }
    }

    if (bottomPad > 24.0) {
      obs.add(
        CursorObstacleRect(
          rect: Rect.fromLTWH(
            4.0,
            math.max(topPad, stageSize.height - bottomPad),
            math.max(80.0, stageSize.width - 8.0),
            bottomPad,
          ),
          weight: 7.5,
        ),
      );
    }
    return obs;
  }
}
