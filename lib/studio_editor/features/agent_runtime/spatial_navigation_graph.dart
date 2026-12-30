import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import 'menu_friction_tracker.dart';

/// Descriptor of a navigable target inside the 3D Spatial UI Graph.
class SpatialRouteNode {
  const SpatialRouteNode({
    required this.id,
    required this.keyName,
    required this.drawerName,
    required this.clickPath,
    this.railTabIndex,
    this.categoryColor = const Color(0xFF6D28D9),
  });

  final String id;
  final String keyName;
  final String drawerName;
  final List<String> clickPath;
  final int? railTabIndex;
  final Color categoryColor;

  int get hopDepth => clickPath.length;
}

/// Live **Spatial Navigation Graph** bridging static menu paths with **real
/// measured widget bounds** (`LayoutDebugController.rectFor(id)`).
///
/// Gives AI cursors exact coordinates, visible parent click chains, and
/// live hop-depth awareness so bots always know where they are, where to tap
/// next, and which menu opens which tool.
class SpatialNavigationGraph {
  SpatialNavigationGraph._();
  static final SpatialNavigationGraph instance = SpatialNavigationGraph._();

  static const List<SpatialRouteNode> catalog = <SpatialRouteNode>[
    SpatialRouteNode(
      id: 'PassFrame',
      keyName: 'PassFrame',
      drawerName: 'Canvas',
      railTabIndex: 4,
      clickPath: ['Canvas', 'Select PassFrame', 'Tune Glass·R'],
      categoryColor: Color(0xFF0EA5E9),
    ),
    SpatialRouteNode(
      id: 'Attend',
      keyName: 'Attend',
      drawerName: 'Design',
      railTabIndex: 0,
      clickPath: ['Design', 'Theme & Ref Kits', 'Attend'],
      categoryColor: Color(0xFF10B981),
    ),
    SpatialRouteNode(
      id: 'PayKPI',
      keyName: 'PayKPI',
      drawerName: 'Stack',
      railTabIndex: 5,
      clickPath: ['Stack', 'Position', 'PayKPI'],
      categoryColor: Color(0xFFF59E0B),
    ),
    SpatialRouteNode(
      id: 'ai_council',
      keyName: 'ai-council-drawer-card',
      drawerName: 'Apps',
      railTabIndex: 7,
      clickPath: ['Apps', 'AI Council', 'Send → Luna'],
      categoryColor: Color(0xFF6D28D9),
    ),
    SpatialRouteNode(
      id: 'pinterest_ai',
      keyName: 'canva-pinterest-rebuilder-btn',
      drawerName: 'Apps',
      railTabIndex: 7,
      clickPath: ['Apps', 'Pinterest AI Extractor'],
      categoryColor: Color(0xFFEC4899),
    ),
    SpatialRouteNode(
      id: 'font_fx',
      keyName: 'canva-focused-tray',
      drawerName: 'Type',
      railTabIndex: 2,
      clickPath: ['Type', 'Select Label', 'TextFX', 'Neon'],
      categoryColor: Color(0xFF06B6D4),
    ),
  ];

  /// Resolves live measured screen bounds + click path for any [targetId],
  /// automatically recording hop depth / missing lookups into [MenuFrictionTracker].
  Map<String, dynamic> resolveRoute(
    LayoutDebugController ctrl,
    String targetId,
  ) {
    final node = catalog.cast<SpatialRouteNode?>().firstWhere(
      (n) => n?.id == targetId || n?.keyName == targetId,
      orElse: () => null,
    );
    final rect = ctrl.rectFor(targetId);
    final foundBounds = rect != null && !rect.isEmpty;
    final hops = node?.hopDepth ?? 1;
    MenuFrictionTracker.instance.recordLookup(
      targetId: targetId,
      drawerName: node?.drawerName ?? 'Canvas',
      hops: hops,
      found: foundBounds || node != null,
    );
    return {
      'id': targetId,
      'drawer': node?.drawerName ?? 'Direct',
      'railTabIndex': node?.railTabIndex,
      'clickPath': node?.clickPath ?? [targetId],
      'hops': hops,
      'measured': foundBounds,
      if (foundBounds)
        'rect': {
          'x': rect.left.round(),
          'y': rect.top.round(),
          'w': rect.width.round(),
          'h': rect.height.round(),
        },
    };
  }
}
