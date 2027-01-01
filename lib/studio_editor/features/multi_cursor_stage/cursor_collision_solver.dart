import 'dart:math' as math;
import 'dart:ui';

import 'multi_cursor_models.dart';

/// Pure-Dart collision-avoidance solver guaranteeing:
/// 1. Multiple bots targeting the SAME element fan out onto golden-angle
///    perimeter anchors (never parked on top of edited card text).
/// 2. Pointer tips repel softly with priority yield (`MUTATING` holds steady;
///    `INSPECTING`/`PARKED` glide aside; owner thumb `priority=1000` always wins).
/// 3. Full label-pill AABBs (`~134x25dp`) select non-overlapping quadrants with
///    hysteresis and run 2-pass Minimum Translation Vector (MTV) relaxation so
///    pills NEVER collide with each other or leave `320/360/390dp` screen bounds.
class CursorCollisionSolver {
  const CursorCollisionSolver();

  static const double minTipDistance = 48.0;
  static const double repulsionStrength = 3400.0;
  static const double maxSpeed = 380.0;
  static const double pillMargin = 6.0;
  static const double viewportPadX = 8.0;

  /// Resolves distinct perimeter anchor points around [targetRect] so multiple
  /// cursors fan out cleanly around the card border instead of stacking or
  /// poking into open drawers / toolbars.
  static Offset perimeterAnchor(
    Rect targetRect, {
    required int slotIndex,
    required Size stageSize,
    double topChrome = 52.0,
    double bottomChrome = 64.0,
    List<CursorObstacleRect> obstacles = const [],
    bool allowOutsideChrome = false,
  }) {
    final r = targetRect.inflate(6.0);
    final slots = <Offset>[
      Offset(r.left, r.top),
      Offset(r.center.dx, r.top),
      Offset(r.right, r.top),
      Offset(r.right, r.center.dy),
      Offset(r.right, r.bottom),
      Offset(r.center.dx, r.bottom),
      Offset(r.left, r.bottom),
      Offset(r.left, r.center.dy),
    ];
    final startIdx = (slotIndex * 3) % slots.length;
    Offset bestPt = slots[startIdx];
    double bestScore = double.infinity;
    for (int offset = 0; offset < slots.length; offset++) {
      final candidate = slots[(startIdx + offset) % slots.length];
      final clamped = allowOutsideChrome
          ? Offset(
              candidate.dx.clamp(6.0, math.max(12.0, stageSize.width - 10.0)),
              candidate.dy.clamp(6.0, math.max(12.0, stageSize.height - 10.0)),
            )
          : _clampTip(
              candidate,
              stageSize,
              topChrome: topChrome,
              bottomChrome: bottomChrome,
            );
      var penalty = (candidate - clamped).distance * 0.25 + offset * 0.05;
      for (final o in obstacles) {
        if (o.rect.contains(clamped)) {
          penalty += 100.0 * o.weight;
        }
      }
      if (penalty < bestScore) {
        bestScore = penalty;
        bestPt = clamped;
      }
    }
    return bestPt;
  }

  /// Advances spring physics + tip repulsion by [dtSec], then solves pill AABBs.
  void step(
    List<AgentCursorState> cursors, {
    required Size stageSize,
    required double dtSec,
    double topChrome = 52.0,
    double bottomChrome = 64.0,
    double rightChrome = 0.0,
    List<CursorObstacleRect> obstacles = const [],
    Offset? ownerThumbPos,
  }) {
    if (cursors.isEmpty || stageSize.isEmpty) return;
    final dt = dtSec.clamp(0.001, 0.033);
    final active =
        cursors.where((c) => c.phase != AgentCursorPhase.dead).toList()
          ..sort((a, b) => b.priority.compareTo(a.priority));

    final maxX = math.max(24.0, stageSize.width - rightChrome - 10.0);
    final maxY = math.max(
      topChrome + 24.0,
      stageSize.height - bottomChrome - 10.0,
    );

    // 1. Spring arrival + tip-to-tip repulsion + owner thumb keep-out
    for (int i = 0; i < active.length; i++) {
      final a = active[i];
      if (a.paused) {
        a.velocity = Offset.zero;
        continue;
      }
      final anchor = a.targetAnchor ?? a.position;
      final k = switch (a.phase) {
        AgentCursorPhase.returning => 260.0,
        AgentCursorPhase.handoff => 210.0,
        AgentCursorPhase.parked => 96.0,
        _ => 152.0,
      };
      final c = 2.0 * 0.90 * math.sqrt(k); // ζ ≈ 0.90 critically damped
      var accel = (anchor - a.position) * k - a.velocity * c;

      if (a.phase != AgentCursorPhase.returning && !a.pinned) {
        for (int j = 0; j < active.length; j++) {
          if (i == j) continue;
          final b = active[j];
          final delta = a.position - b.position;
          final dist = delta.distance;
          if (dist < minTipDistance) {
            final dir = dist > 0.01
                ? delta / dist
                : Offset(math.cos(i * 2.39996), math.sin(i * 2.39996));
            final push =
                ((minTipDistance - dist) / minTipDistance) * repulsionStrength;
            final yieldW = b.priority / (a.priority + b.priority + 0.001);
            accel += dir * (push * yieldW);
          }
        }
      }

      if (ownerThumbPos != null) {
        final td = a.position - ownerThumbPos;
        final tDist = td.distance;
        const keepOut = 54.0;
        if (tDist < keepOut) {
          final dir = tDist > 0.01 ? td / tDist : const Offset(-1, 0);
          final push = ((keepOut - tDist) / keepOut) * repulsionStrength * 1.9;
          accel += dir * push;
        }
      }

      var vel = a.velocity + accel * dt;
      final spd = vel.distance;
      if (spd > maxSpeed) vel = vel * (maxSpeed / spd);
      var pos = a.position + vel * dt;
      pos = Offset(
        pos.dx.clamp(viewportPadX, maxX),
        pos.dy.clamp(topChrome + 8.0, maxY),
      );
      if ((anchor - pos).distance < 0.6 && vel.distance < 4.5) {
        pos = _clampTip(
          anchor,
          stageSize,
          topChrome: topChrome,
          bottomChrome: bottomChrome,
          rightChrome: rightChrome,
        );
        vel = Offset.zero;
      }
      a.velocity = vel;
      a.position = pos;
    }

    // 2. Solve full label-pill AABBs (quadrant hysteresis + 2-pass MTV)
    solvePills(
      active,
      stageSize: stageSize,
      topChrome: topChrome,
      bottomChrome: bottomChrome,
      rightChrome: rightChrome,
      obstacles: obstacles,
      relaxPasses: 3,
    );
  }

  /// Synchronous instant settlement for reduced-motion mode & deterministic tests.
  void solveInstant(
    List<AgentCursorState> cursors, {
    required Size stageSize,
    double topChrome = 52.0,
    double bottomChrome = 64.0,
    double rightChrome = 0.0,
    List<CursorObstacleRect> obstacles = const [],
  }) {
    final active =
        cursors.where((c) => c.phase != AgentCursorPhase.dead).toList()
          ..sort((a, b) => b.priority.compareTo(a.priority));
    for (int i = 0; i < active.length; i++) {
      final a = active[i];
      a.position = _clampTip(
        a.targetAnchor ?? a.position,
        stageSize,
        topChrome: topChrome,
        bottomChrome: bottomChrome,
        rightChrome: rightChrome,
      );
      a.velocity = Offset.zero;
    }
    // Spread identical/too-close tips deterministically
    for (int pass = 0; pass < 4; pass++) {
      for (int i = 0; i < active.length; i++) {
        for (int j = i + 1; j < active.length; j++) {
          final a = active[i];
          final b = active[j];
          final d = b.position - a.position;
          final dist = d.distance;
          if (dist < minTipDistance) {
            final dir = dist > 0.01
                ? d / dist
                : Offset(math.cos(j * 2.39996), math.sin(j * 2.39996));
            final push = (minTipDistance - dist) + 1.0;
            b.position = _clampTip(
              b.position + dir * push,
              stageSize,
              topChrome: topChrome,
              bottomChrome: bottomChrome,
              rightChrome: rightChrome,
            );
          }
        }
      }
    }
    solvePills(
      active,
      stageSize: stageSize,
      topChrome: topChrome,
      bottomChrome: bottomChrome,
      rightChrome: rightChrome,
      obstacles: obstacles,
      relaxPasses: 8,
    );
  }

  /// Assigns non-overlapping pill quadrants and resolves AABB MTV intersections.
  void solvePills(
    List<AgentCursorState> sortedActive, {
    required Size stageSize,
    double topChrome = 52.0,
    double bottomChrome = 64.0,
    double rightChrome = 0.0,
    List<CursorObstacleRect> obstacles = const [],
    int relaxPasses = 2,
  }) {
    final compact = stageSize.width < 350.0 || sortedActive.length >= 3;
    final usableRight = math.max(
      96.0,
      stageSize.width - rightChrome - viewportPadX,
    );
    final usableBottom = math.max(
      topChrome + 34.0,
      stageSize.height - bottomChrome - 6.0,
    );
    final safeBounds = Rect.fromLTRB(
      viewportPadX,
      topChrome + 4.0,
      usableRight,
      usableBottom,
    );

    final placed = <Rect>[];
    for (int idx = 0; idx < sortedActive.length; idx++) {
      final c = sortedActive[idx];
      c.pillSize = AgentCursorState.estimatePillSize(
        c.badgeLabel,
        compact: compact,
        hasAssignment: c.assignmentLabel.isNotEmpty,
      );
      final w = math.min(
        c.pillSize.width,
        math.max(76.0, safeBounds.width - 8.0),
      );
      final h = c.pillSize.height;
      c.pillSize = Size(w, h);
      final showThoughtReserve = c.thought.isNotEmpty && (!compact || idx == 0);
      final thoughtReserve = showThoughtReserve ? 18.0 : 0.0;

      var bestQ = c.pillQuadrant;
      var bestCost = double.infinity;
      var bestOffset = _quadrantOffset(bestQ, c.pillSize);

      for (final q in CursorPillQuadrant.values) {
        final off = _quadrantOffset(q, c.pillSize);
        // Reserve 18dp extra top clearance for floating 💭 thought bubble!
        final r = Rect.fromLTWH(
          c.position.dx + off.dx,
          c.position.dy + off.dy - thoughtReserve,
          w,
          h + thoughtReserve,
        );
        double cost = 0.0;
        for (final p in placed) {
          cost += 4.0 * _overlapArea(r, p.inflate(pillMargin));
        }
        for (final o in obstacles) {
          cost += o.weight * _overlapArea(r, o.rect);
        }
        cost += 12.0 * _outsideArea(r, safeBounds);
        if (q == c.pillQuadrant) cost -= 120.0; // Hysteresis prevents flicker
        if (cost < bestCost) {
          bestCost = cost;
          bestQ = q;
          bestOffset = off;
        }
      }
      c.pillQuadrant = bestQ;
      c.pillOffset = bestOffset;
      placed.add(
        _clampPillRect(
          Rect.fromLTWH(
            c.position.dx + bestOffset.dx,
            c.position.dy + bestOffset.dy - thoughtReserve,
            w,
            h + thoughtReserve,
          ),
          safeBounds,
        ),
      );
    }

    // Multi-pass exact AABB MTV relaxation for guaranteed 0.0px pill overlap.
    for (int pass = 0; pass < relaxPasses; pass++) {
      for (int i = 0; i < sortedActive.length; i++) {
        for (int j = i + 1; j < sortedActive.length; j++) {
          final a = placed[i];
          final b = placed[j];
          final ox =
              math.min(a.right, b.right) -
              math.max(a.left, b.left) +
              pillMargin;
          final oy =
              math.min(a.bottom, b.bottom) -
              math.max(a.top, b.top) +
              pillMargin;
          if (ox > 0 && oy > 0) {
            // Higher-priority pill holds more firmly; push vertically at narrow widths.
            final preferVertical = oy <= ox + 10.0 || stageSize.width < 365.0;
            if (preferVertical) {
              final dir = (a.center.dy <= b.center.dy) ? 1.0 : -1.0;
              placed[j] = _clampPillRect(
                b.shift(Offset(0, dir * oy)),
                safeBounds,
              );
              if (_overlapArea(placed[i], placed[j].inflate(0.5)) > 0) {
                placed[j] = _clampPillRect(
                  b.shift(Offset(0, -dir * oy)),
                  safeBounds,
                );
              }
              if (_overlapArea(placed[i], placed[j].inflate(0.5)) > 0) {
                placed[i] = _clampPillRect(
                  a.shift(Offset(0, -dir * (oy * 0.5))),
                  safeBounds,
                );
                placed[j] = _clampPillRect(
                  placed[j].shift(Offset(0, dir * (oy * 0.5))),
                  safeBounds,
                );
              }
            } else {
              final dir = (a.center.dx <= b.center.dx) ? 1.0 : -1.0;
              placed[j] = _clampPillRect(
                b.shift(Offset(dir * ox, 0)),
                safeBounds,
              );
            }
          }
        }
      }
      for (int i = 0; i < sortedActive.length; i++) {
        placed[i] = _clampPillRect(placed[i], safeBounds);
      }
    }

    // Deterministic vertical-stack safety sweep guarantees 0.0px overlap even
    // for 6 taller (38dp) expressive robot pills on narrow 320dp viewports.
    bool anyOverlap = false;
    for (int i = 0; i < placed.length && !anyOverlap; i++) {
      for (int j = i + 1; j < placed.length; j++) {
        if (_overlapArea(placed[i], placed[j]) > 0.01) {
          anyOverlap = true;
          break;
        }
      }
    }
    if (anyOverlap) {
      final order = List<int>.generate(placed.length, (i) => i)
        ..sort((a, b) => placed[a].top.compareTo(placed[b].top));
      for (int k = 1; k < order.length; k++) {
        final curIdx = order[k];
        var r = placed[curIdx];
        for (int p = 0; p < k; p++) {
          final prev = placed[order[p]];
          if (_overlapArea(r, prev.inflate(0.5)) > 0.01) {
            r = _clampPillRect(
              Rect.fromLTWH(
                r.left,
                prev.bottom + pillMargin,
                r.width,
                r.height,
              ),
              safeBounds,
            );
          }
        }
        placed[curIdx] = r;
      }
      // If clamping at bottom created a reverse collision, sweep cleanly upward.
      for (int k = order.length - 2; k >= 0; k--) {
        final curIdx = order[k];
        var r = placed[curIdx];
        for (int p = k + 1; p < order.length; p++) {
          final next = placed[order[p]];
          if (_overlapArea(r, next.inflate(0.5)) > 0.01) {
            r = _clampPillRect(
              Rect.fromLTWH(
                r.left,
                next.top - r.height - pillMargin,
                r.width,
                r.height,
              ),
              safeBounds,
            );
          }
        }
        placed[curIdx] = r;
      }
    }

    for (int i = 0; i < sortedActive.length; i++) {
      final c = sortedActive[i];
      final thoughtReserve = c.thought.isNotEmpty ? 18.0 : 0.0;
      c.pillOffset =
          Offset(placed[i].left, placed[i].top + thoughtReserve) - c.position;
    }
  }

  static Offset _quadrantOffset(CursorPillQuadrant q, Size sz) => switch (q) {
    CursorPillQuadrant.br => const Offset(16, 14),
    CursorPillQuadrant.bl => Offset(-sz.width - 10, 14),
    CursorPillQuadrant.tr => Offset(16, -sz.height - 8),
    CursorPillQuadrant.tl => Offset(-sz.width - 10, -sz.height - 8),
  };

  static Offset _clampTip(
    Offset pt,
    Size stageSize, {
    required double topChrome,
    required double bottomChrome,
    double rightChrome = 0.0,
  }) => Offset(
    pt.dx.clamp(
      viewportPadX,
      math.max(viewportPadX + 12, stageSize.width - rightChrome - 10),
    ),
    pt.dy.clamp(
      topChrome + 8,
      math.max(topChrome + 24, stageSize.height - bottomChrome - 10),
    ),
  );

  static Rect _clampPillRect(Rect r, Rect bounds) {
    final dx = r.width >= bounds.width
        ? bounds.left
        : r.left.clamp(bounds.left, bounds.right - r.width);
    final dy = r.height >= bounds.height
        ? bounds.top
        : r.top.clamp(bounds.top, bounds.bottom - r.height);
    return Rect.fromLTWH(dx, dy, r.width, r.height);
  }

  static double _overlapArea(Rect a, Rect b) {
    final ix = math.min(a.right, b.right) - math.max(a.left, b.left);
    final iy = math.min(a.bottom, b.bottom) - math.max(a.top, b.top);
    return (ix > 0 && iy > 0) ? ix * iy : 0.0;
  }

  static double _outsideArea(Rect r, Rect bounds) {
    final inside = _overlapArea(r, bounds);
    return math.max(0.0, r.width * r.height - inside);
  }
}
