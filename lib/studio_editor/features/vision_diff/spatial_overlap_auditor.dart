import 'dart:math' as math;
import 'dart:ui';

import '../canva_shell/studio_chrome_geometry.dart';
import '../multi_cursor_stage/multi_cursor_models.dart';
import '../../studio_controller.dart';

class SpatialDefectRecord {
  const SpatialDefectRecord({
    required this.kind,
    required this.elementId,
    this.otherId,
    required this.overlapRatio,
    required this.severity,
    required this.message,
  });

  /// `'sibling_overlap' | 'toolbar_occlusion' | 'parent_overflow' | 'child_clipped'`
  final String kind;
  final String elementId;
  final String? otherId;
  final double overlapRatio;
  final String severity; // 'warn' | 'info'
  final String message;

  Map<String, dynamic> toJson() => {
    'kind': kind,
    'elementId': elementId,
    if (otherId != null) 'otherId': otherId,
    'overlapRatio': double.parse(overlapRatio.toStringAsFixed(3)),
    'severity': severity,
    'message': message,
  };
}

class SpatialAuditSummary {
  const SpatialAuditSummary({
    required this.defects,
    required this.occludedByMap,
    required this.overlapCount,
    required this.occlusionCount,
    required this.overflowCount,
  });

  final List<SpatialDefectRecord> defects;
  final Map<String, String> occludedByMap;
  final int overlapCount;
  final int occlusionCount;
  final int overflowCount;

  Map<String, dynamic> toJson() => {
    'overlapCount': overlapCount,
    'occlusionCount': occlusionCount,
    'overflowCount': overflowCount,
    'occludedBy': occludedByMap,
    'defects': [for (final d in defects) d.toJson()],
  };
}

/// Fuses registered widget bounds, parent-child ownership, and active Studio
/// chrome obstacles to catch real layout collisions, overflows, and drawer
/// occlusions on live screens and in headless tests.
abstract final class SpatialOverlapAuditor {
  static const Set<String> _containerShells = <String>{
    'PassFrame',
    'Info',
    'KPIStats',
    'KPIStats:StageBg',
    'TopActionRow',
    'Progress',
    'Attend',
    'Workout',
    'PayKPI',
    'Body',
    'Pay+Promo',
    'CheckIn',
    'Freeze',
    'Workspace',
    'Store',
    'Store:HeroBanner',
  };

  static bool _isExemptArt(LayoutDebugController ctrl, String id) {
    if (id == 'PromoGfx' || id.endsWith(':Art') || id.endsWith(':Wave')) {
      return true;
    }
    return ctrl.overrideFor(id).extraImages.any((e) => e.aboveContent);
  }

  static bool _isAncestorOrRelated(
    LayoutDebugController ctrl,
    String a,
    String b,
  ) {
    if (a == b) return true;
    if ((a == 'Workspace' && b.startsWith('Store')) ||
        (b == 'Workspace' && a.startsWith('Store'))) {
      return true;
    }
    if ((a == 'Store:HeroBanner' && b == 'Store:HeroImg') ||
        (b == 'Store:HeroBanner' && a == 'Store:HeroImg')) {
      return true;
    }
    if ((a.startsWith('Store:Week:') &&
            b == 'Store:WeekArt:${a.substring(11)}') ||
        (b.startsWith('Store:Week:') &&
            a == 'Store:WeekArt:${b.substring(11)}')) {
      return true;
    }
    if ((a.startsWith('Store:Pick:') &&
            b == 'Store:PickArt:${a.substring(11)}') ||
        (b.startsWith('Store:Pick:') &&
            a == 'Store:PickArt:${b.substring(11)}')) {
      return true;
    }
    var cur = ctrl.componentParentOf(a);
    var depth = 0;
    while (cur != null && depth < 6) {
      if (cur == b) return true;
      cur = ctrl.componentParentOf(cur);
      depth++;
    }
    cur = ctrl.componentParentOf(b);
    depth = 0;
    while (cur != null && depth < 6) {
      if (cur == a) return true;
      cur = ctrl.componentParentOf(cur);
      depth++;
    }
    if (_containerShells.contains(a) && b.startsWith('$a:')) return true;
    if (_containerShells.contains(b) && a.startsWith('$b:')) return true;
    if ((a.endsWith(':Offer') && b == '$a:Pill') ||
        (b.endsWith(':Offer') && a == '$b:Pill')) {
      return true;
    }
    // Any container shell enclosing a nested child/badge (e.g. PassFrame enclosing CheckIn/Info/BellBadge)
    if (_containerShells.contains(a) || _containerShells.contains(b)) {
      final ra = ctrl.rectFor(a);
      final rb = ctrl.rectFor(b);
      if (ra != null && rb != null && !ra.isEmpty && !rb.isEmpty) {
        final inter = ra.intersect(rb);
        if (!inter.isEmpty) {
          final interArea = inter.width * inter.height;
          final areaA = ra.width * ra.height;
          final areaB = rb.width * rb.height;
          final innerIsB = _containerShells.contains(a) && areaA > areaB * 1.15;
          final innerIsA = _containerShells.contains(b) && areaB > areaA * 1.15;
          if ((innerIsB && interArea / areaB >= 0.65) ||
              (innerIsA && interArea / areaA >= 0.65)) {
            return true;
          }
        }
      }
    }
    return false;
  }

  /// Active Studio chrome obstacles keyed by shell element name.
  static List<({String name, Rect rect})> activeNamedObstacles(
    LayoutDebugController ctrl, {
    Size? viewportOverride,
    bool includeManagerHud = false,
  }) {
    final vp = viewportOverride ?? ctrl.viewportSize;
    final out = <({String name, Rect rect})>[];
    if (!ctrl.enabled || vp.width < 16 || vp.height < 16) return out;

    for (final name in StudioChromeGeometry.shellElementIds) {
      if (!includeManagerHud && name == 'ManagerDirectorHud') continue;
      final r = ctrl.shellRects[name];
      if (r != null && !r.isEmpty) {
        out.add((name: name, rect: r));
      }
    }
    if (out.isNotEmpty) return out;

    // Fallback analytical chrome obstacles (used when shell widgets did not report RenderBox yet).
    if (!ctrl.toolBarHidden) {
      final topH = ctrl.selectedId != null && !ctrl.panelMaximized
          ? 76.0
          : 38.0;
      out.add((
        name: ctrl.selectedId != null ? 'contextualBar' : 'topBar',
        rect: Rect.fromLTWH(0, 0, vp.width, topH),
      ));
      if (!ctrl.canvaRailCollapsed) {
        out.add((
          name: 'rightRail',
          rect: Rect.fromLTWH(
            math.max(0.0, vp.width - 56.0),
            topH,
            56.0,
            440.0,
          ),
        ));
      }
      final dRect = StudioChromeGeometry.drawerRect(ctrl, vp);
      if (dRect != null) {
        out.add((name: 'categoryDrawer', rect: dRect));
      }
      final trayBottom = StudioChromeGeometry.dragBarTopFromBottom(ctrl);
      out.add((
        name: 'dragBar',
        rect: Rect.fromLTWH(
          0,
          math.max(topH, vp.height - trayBottom),
          vp.width,
          trayBottom,
        ),
      ));
    }
    return out;
  }

  static List<CursorObstacleRect> activeChromeObstacles(
    LayoutDebugController ctrl, {
    Size? viewportOverride,
  }) {
    final vp = viewportOverride ?? ctrl.viewportSize;
    return StudioChromeGeometry.buildShellObstacles(
      ctrl,
      vp,
      includeManagerHud: true,
    );
  }

  static SpatialAuditSummary audit(
    LayoutDebugController ctrl, {
    Size? viewportOverride,
  }) {
    final defects = <SpatialDefectRecord>[];
    final occludedBy = <String, String>{};
    var overlaps = 0;
    var occlusions = 0;
    var overflows = 0;

    final visible = <({String id, Rect rect, String kind})>[];
    for (final id in ctrl.registeredIds) {
      final ov = ctrl.overrideFor(id);
      if (ov.hidden) continue;
      final r = ctrl.rectFor(id);
      if (r == null || r.width < 2.0 || r.height < 2.0) continue;
      visible.add((id: id, rect: r, kind: ctrl.targetKindFor(id)));
    }

    // 1. Sibling overlap check (sweep along Y)
    visible.sort((a, b) => a.rect.top.compareTo(b.rect.top));
    for (int i = 0; i < visible.length; i++) {
      final a = visible[i];
      if (_isExemptArt(ctrl, a.id)) continue;
      for (int j = i + 1; j < visible.length; j++) {
        final b = visible[j];
        if (b.rect.top >= a.rect.bottom) break;
        if (_isExemptArt(ctrl, b.id)) continue;
        if (_isAncestorOrRelated(ctrl, a.id, b.id)) continue;
        // Two leaf containers might both wrap children in a Flex row; only compare
        // when at least one isn't an enclosing wrapper of unrelated subtree.
        final inter = a.rect.intersect(b.rect);
        if (inter.isEmpty || inter.width <= 4.0 || inter.height <= 4.0) {
          continue;
        }
        final areaA = a.rect.width * a.rect.height;
        final areaB = b.rect.width * b.rect.height;
        final minArea = math.min(areaA, areaB);
        if (minArea <= 0) continue;
        final ratio = (inter.width * inter.height) / minArea;
        if (ratio >= 0.08) {
          overlaps++;
          defects.add(
            SpatialDefectRecord(
              kind: 'sibling_overlap',
              elementId: a.id,
              otherId: b.id,
              overlapRatio: ratio,
              severity: ratio >= 0.25 ? 'warn' : 'info',
              message: '${a.id} overlaps ${b.id} (${(ratio * 100).round()}%)',
            ),
          );
        }
      }
    }

    // 2. Parent-child containment / overflow check
    for (final v in visible) {
      final parentId = ctrl.componentParentOf(v.id);
      if (parentId == null) continue;
      if (_isExemptArt(ctrl, v.id)) continue;
      final parentRect = ctrl.rectFor(parentId);
      if (parentRect == null || parentRect.isEmpty) continue;
      final pOv = ctrl.overrideFor(parentId);
      final cOv = ctrl.overrideFor(v.id);
      final clipped = cOv.clipContent == true || pOv.clipContent == true;
      final spillLeft = math.max(0.0, parentRect.left - v.rect.left);
      final spillRight = math.max(0.0, v.rect.right - parentRect.right);
      final spillTop = math.max(0.0, parentRect.top - v.rect.top);
      final spillBot = math.max(0.0, v.rect.bottom - parentRect.bottom);
      final maxSpill = math.max(
        math.max(spillLeft, spillRight),
        math.max(spillTop, spillBot),
      );
      if (!clipped && maxSpill > 4.5) {
        overflows++;
        defects.add(
          SpatialDefectRecord(
            kind: 'parent_overflow',
            elementId: v.id,
            otherId: parentId,
            overlapRatio: maxSpill / math.max(1.0, parentRect.height),
            severity: maxSpill > 12.0 ? 'warn' : 'info',
            message:
                '${v.id} overflows $parentId by ${maxSpill.toStringAsFixed(1)}dp',
          ),
        );
      }
    }

    // 3. Live toolbar / drawer occlusion check
    final obstacles = activeNamedObstacles(
      ctrl,
      viewportOverride: viewportOverride,
    );
    if (obstacles.isNotEmpty) {
      for (final v in visible) {
        final area = v.rect.width * v.rect.height;
        if (area <= 0) continue;
        String? bestObs;
        double bestRatio = 0.0;
        for (final obs in obstacles) {
          final inter = v.rect.intersect(obs.rect);
          if (inter.isEmpty) continue;
          final ratio = (inter.width * inter.height) / area;
          if (ratio > bestRatio) {
            bestRatio = ratio;
            bestObs = obs.name;
          }
        }
        if (bestObs != null && bestRatio >= 0.20) {
          occludedBy[v.id] = bestObs;
          if (v.kind == 'text' || v.kind == 'icon') {
            occlusions++;
            defects.add(
              SpatialDefectRecord(
                kind: 'toolbar_occlusion',
                elementId: v.id,
                otherId: bestObs,
                overlapRatio: bestRatio,
                severity: bestRatio >= 0.45 ? 'warn' : 'info',
                message:
                    '${v.id} covered ${(bestRatio * 100).round()}% by $bestObs',
              ),
            );
          }
        }
      }
    }

    return SpatialAuditSummary(
      defects: defects,
      occludedByMap: occludedBy,
      overlapCount: overlaps,
      occlusionCount: occlusions,
      overflowCount: overflows,
    );
  }

  /// Counts sibling overlaps involving [elementId].
  static int countOverlapsFor(LayoutDebugController ctrl, String elementId) {
    final summary = audit(ctrl);
    var hits = 0;
    for (final d in summary.defects) {
      if (d.kind == 'sibling_overlap' &&
          (d.elementId == elementId || d.otherId == elementId)) {
        hits++;
      }
    }
    return hits;
  }
}
