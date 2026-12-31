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
    this.entryType = 'canvas',
    this.opAction,
    this.parentRouteId,
    this.categoryColor = const Color(0xFF6D28D9),
  });

  final String id;
  final String keyName;
  final String drawerName;
  final List<String> clickPath;
  final int? railTabIndex;
  final String
  entryType; // 'canvas' | 'rail_tab' | 'drawer' | 'topbar' | 'ctxbar' | 'overlay'
  final String? opAction;
  final String? parentRouteId;
  final Color categoryColor;

  int get hopDepth => clickPath.length;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'keyName': keyName,
    'drawerName': drawerName,
    'railTabIndex': railTabIndex,
    'entryType': entryType,
    if (opAction != null) 'opAction': opAction,
    if (parentRouteId != null) 'parentRouteId': parentRouteId,
    'clickPath': clickPath,
    'hops': hopDepth,
  };
}

/// Live **Spatial Navigation Graph** bridging static menu paths with **real
/// measured widget bounds** (`LayoutDebugController.rectFor(id)`).
///
/// Gives AI cursors and external subagents exact zero-screenshot coordinates,
/// full Studio toolbar/feature paths, and live hop-depth awareness so bots always
/// know where every widget sits and how to reach every feature.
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
      id: 'CheckIn',
      keyName: 'CheckIn',
      drawerName: 'Design',
      railTabIndex: 0,
      clickPath: ['Select CheckIn', 'Glass·FX'],
      categoryColor: Color(0xFF10B981),
    ),
    SpatialRouteNode(
      id: 'Freeze',
      keyName: 'Freeze',
      drawerName: 'Design',
      railTabIndex: 0,
      clickPath: ['Select Freeze', 'Glass·FX'],
      categoryColor: Color(0xFF06B6D4),
    ),
    SpatialRouteNode(
      id: 'Profile',
      keyName: 'Profile',
      drawerName: 'Canvas',
      railTabIndex: 4,
      clickPath: ['Select Profile', 'Edit'],
      categoryColor: Color(0xFF0EA5E9),
    ),
    SpatialRouteNode(
      id: 'ai_council',
      keyName: 'ai-council-drawer-card',
      drawerName: 'Apps',
      railTabIndex: 7,
      entryType: 'drawer',
      parentRouteId: 'rail_apps',
      clickPath: ['Apps', 'Agent Pools & AI Council ▸', 'AI Council', 'Send'],
      categoryColor: Color(0xFF6D28D9),
    ),
    SpatialRouteNode(
      id: 'master_ecosystem',
      keyName: 'master-ecosystem-panel',
      drawerName: 'Apps',
      railTabIndex: 7,
      entryType: 'drawer',
      parentRouteId: 'rail_apps',
      clickPath: ['Apps', 'Agent Pools & AI Council ▸', 'Living AI Hub'],
      categoryColor: Color(0xFF10B981),
    ),
    SpatialRouteNode(
      id: 'crawler_swarm',
      keyName: 'canva-agent-runtime-card',
      drawerName: 'Apps',
      railTabIndex: 7,
      entryType: 'drawer',
      clickPath: ['Apps', 'Deploy 5 Crawlers & Self-Test'],
      categoryColor: Color(0xFF0EA5E9),
    ),
    SpatialRouteNode(
      id: 'swarm_console',
      keyName: 'studio-swarm-console-card',
      drawerName: 'Apps',
      railTabIndex: 7,
      entryType: 'drawer',
      clickPath: ['Apps', 'Swarm Manager · 1032 Bots'],
      categoryColor: Color(0xFF8B5CF6),
    ),
    SpatialRouteNode(
      id: 'pinterest_ai',
      keyName: 'canva-pinterest-rebuilder-btn',
      drawerName: 'Apps',
      railTabIndex: 7,
      entryType: 'drawer',
      opAction: 'open_pinterest',
      clickPath: ['Apps', 'Pinterest AI Extractor'],
      categoryColor: Color(0xFFEC4899),
    ),
    SpatialRouteNode(
      id: 'font_fx',
      keyName: 'canva-focused-tray',
      drawerName: 'ContextBar',
      entryType: 'ctxbar',
      opAction: 'toggle_focused_tray',
      clickPath: ['Select Label', 'Glass·FX', 'TextFX', 'Neon'],
      categoryColor: Color(0xFF06B6D4),
    ),
    SpatialRouteNode(
      id: 'rail_design',
      keyName: 'canva-rail-tab-0',
      drawerName: 'Design',
      railTabIndex: 0,
      entryType: 'rail_tab',
      opAction: 'rail_tab',
      clickPath: ['Right Rail', 'Design'],
    ),
    SpatialRouteNode(
      id: 'rail_elements',
      keyName: 'canva-rail-tab-1',
      drawerName: 'Elements',
      railTabIndex: 1,
      entryType: 'rail_tab',
      opAction: 'rail_tab',
      clickPath: ['Right Rail', 'Elements'],
    ),
    SpatialRouteNode(
      id: 'rail_type',
      keyName: 'canva-rail-tab-2',
      drawerName: 'Type',
      railTabIndex: 2,
      entryType: 'rail_tab',
      opAction: 'rail_tab',
      clickPath: ['Right Rail', 'Type'],
    ),
    SpatialRouteNode(
      id: 'rail_uploads',
      keyName: 'canva-rail-tab-3',
      drawerName: 'Uploads',
      railTabIndex: 3,
      entryType: 'rail_tab',
      opAction: 'rail_tab',
      clickPath: ['Right Rail', 'Uploads'],
    ),
    SpatialRouteNode(
      id: 'rail_canvas',
      keyName: 'canva-rail-tab-4',
      drawerName: 'Canvas',
      railTabIndex: 4,
      entryType: 'rail_tab',
      opAction: 'rail_tab',
      clickPath: ['Right Rail', 'Canvas'],
    ),
    SpatialRouteNode(
      id: 'rail_stack',
      keyName: 'canva-rail-tab-5',
      drawerName: 'Stack',
      railTabIndex: 5,
      entryType: 'rail_tab',
      opAction: 'rail_tab',
      clickPath: ['Right Rail', 'Stack'],
    ),
    SpatialRouteNode(
      id: 'rail_animate',
      keyName: 'canva-rail-tab-6',
      drawerName: 'Animate',
      railTabIndex: 6,
      entryType: 'rail_tab',
      opAction: 'rail_tab',
      clickPath: ['Right Rail', 'Animate'],
    ),
    SpatialRouteNode(
      id: 'rail_apps',
      keyName: 'canva-rail-tab-7',
      drawerName: 'Apps',
      railTabIndex: 7,
      entryType: 'rail_tab',
      opAction: 'rail_tab',
      clickPath: ['Right Rail', 'Apps'],
    ),
    SpatialRouteNode(
      id: 'topbar_peek',
      keyName: 'canva-top-peek-btn',
      drawerName: 'TopBar',
      entryType: 'topbar',
      opAction: 'toggle_peek',
      clickPath: ['Top Bar', 'Peek (See-Through)'],
    ),
    SpatialRouteNode(
      id: 'topbar_min',
      keyName: 'canva-top-min-btn',
      drawerName: 'TopBar',
      entryType: 'topbar',
      opAction: 'toggle_top_min',
      clickPath: ['Top Bar', 'Minimize'],
    ),
    SpatialRouteNode(
      id: 'topbar_hide',
      keyName: 'canva-top-hide-btn',
      drawerName: 'TopBar',
      entryType: 'topbar',
      opAction: 'toggle_hide_toolbar',
      clickPath: ['Top Bar', 'Hide Toolbars'],
    ),
    SpatialRouteNode(
      id: 'spatial_orbit_hud',
      keyName: 'spatial-orbit-hud',
      drawerName: 'Canvas',
      railTabIndex: 4,
      entryType: 'overlay',
      clickPath: ['Canvas', '2.5D Orbit HUD'],
    ),
    SpatialRouteNode(
      id: 'manager_director_hud',
      keyName: 'manager-director-hud',
      drawerName: 'Overlay',
      entryType: 'overlay',
      clickPath: ['Overlay', 'Main AI Manager Robot'],
    ),
    SpatialRouteNode(
      id: 'command_omnibar',
      keyName: 'studio-command-omnibar',
      drawerName: 'Overlay',
      entryType: 'overlay',
      clickPath: ['Bottom Dock', 'AI · Voice & Swarm Omnibar'],
    ),
  ];

  List<SpatialRouteNode> routesForDrawer(String drawerName) => catalog
      .where((n) => n.drawerName.toLowerCase() == drawerName.toLowerCase())
      .toList(growable: false);

  List<Map<String, dynamic>> exportCatalogJson() =>
      catalog.map((n) => n.toJson()).toList(growable: false);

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
      'entryType': node?.entryType ?? 'canvas',
      'railTabIndex': node?.railTabIndex,
      if (node?.opAction != null) 'opAction': node!.opAction,
      'clickPath': node?.clickPath ?? [targetId],
      'hops': hops,
      'measured': foundBounds,
      if (foundBounds)
        'rect': {
          'x': rect.left.round(),
          'y': rect.top.round(),
          'w': rect.width.round(),
          'h': rect.height.round(),
          'cx': rect.center.dx.round(),
          'cy': rect.center.dy.round(),
        },
    };
  }
}
