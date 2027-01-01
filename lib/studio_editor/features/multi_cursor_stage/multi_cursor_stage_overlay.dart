import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import '../canva_shell/agent_pill_layout_guard.dart';
import '../canva_shell/curved_quota_edge_dock.dart';
import '../canva_shell/studio_chrome_geometry.dart';
import '../runtime_ui_schema/live_schema_dock.dart';
import '../runtime_ui_schema/live_ui_schema_engine.dart';
import '../spatial_stage/canvas_coordinate_mapper.dart';
import 'cursor_collision_solver.dart';
import 'cursor_tool_painters.dart';
import 'crowd_swarm_painter.dart';
import 'agent_work_rail.dart';
import 'manager_director_hud.dart';
import 'multi_cursor_models.dart';
import 'multi_cursor_orchestrator.dart';
import 'robot_avatar_painter.dart';

export 'manager_director_hud.dart';

/// Sibling GPU-composited multi-cursor overlay mounted inside
/// `DebugInspectorOverlay` without ever triggering dashboard rebuilds.
///
/// Zero `BackdropFilter` inside cursors for smooth 60/90/120fps on Xiaomi RAM.
class MultiCursorStageOverlay extends StatefulWidget {
  const MultiCursorStageOverlay({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<MultiCursorStageOverlay> createState() =>
      _MultiCursorStageOverlayState();
}

class _MultiCursorStageOverlayState extends State<MultiCursorStageOverlay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final MultiCursorOrchestrator _orch = MultiCursorOrchestrator.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _orch.attachTicker(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _orch.detachTicker(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _orch.resumeFromBackground();
    } else {
      _orch.pauseForBackground();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stageSize = Size(constraints.maxWidth, constraints.maxHeight);
          final reduced = MediaQuery.disableAnimationsOf(context);
          final rightChrome = StudioChromeGeometry.rightChrome(widget.ctrl);
          final bottomChrome = StudioChromeGeometry.dragBarTopFromBottom(
            widget.ctrl,
          );
          final topChrome = StudioChromeGeometry.topChrome(widget.ctrl);
          final drawerObstacles = AgentPillLayoutGuard.buildDrawerObstacles(
            widget.ctrl,
            stageSize,
            topChrome: topChrome,
            bottomChrome: bottomChrome,
            rightChrome: rightChrome,
            includeManagerHud: _orch.managerState.active,
          );

          _orch.configureStage(
            stageSize: stageSize,
            topChrome: topChrome,
            bottomChrome: bottomChrome,
            rightChrome: rightChrome,
            reducedMotion: reduced,
            obstacles: drawerObstacles,
            rectResolver: (elementId, slotIndex) {
              final raw =
                  widget.ctrl.rectFor(elementId) ??
                  widget.ctrl.shellRects[elementId];
              if (raw == null || raw.isEmpty) return null;
              final box = context.findRenderObject() as RenderBox?;
              final localTopLeft = box != null && box.hasSize
                  ? box.globalToLocal(raw.topLeft)
                  : raw.topLeft;
              final localRect = localTopLeft & raw.size;
              final isToolbar = StudioChromeGeometry.isToolbarElementId(
                elementId,
              );
              final mappedRect = isToolbar
                  ? localRect
                  : CanvasCoordinateMapper(
                      viewportSize: stageSize,
                      zoomScale: widget.ctrl.canvasZoomScale,
                      workspaceFitMode: _orch.stage3dEnabled,
                    ).rectCanvasToScreen(localRect);
              return CursorCollisionSolver.perimeterAnchor(
                mappedRect,
                slotIndex: slotIndex,
                stageSize: stageSize,
                topChrome: topChrome,
                bottomChrome: bottomChrome,
                obstacles: isToolbar ? const [] : drawerObstacles,
                allowOutsideChrome: isToolbar,
              );
            },
          );

          return RepaintBoundary(
            child: ListenableBuilder(
              listenable: Listenable.merge([_orch, widget.ctrl]),
              builder: (_, _) {
                final cursors = _orch.activeCursors;
                final crowdCount = _orch.crowdCount;
                final aiControlling = _orch.aiControlling;
                final managerActive = _orch.managerState.active;
                final peekOpacity = widget.ctrl.toolBarPeek ? 0.24 : 1.0;
                if ((!widget.ctrl.enabled && !aiControlling) ||
                    (!aiControlling &&
                        !managerActive &&
                        cursors.isEmpty &&
                        crowdCount == 0)) {
                  return const SizedBox.shrink();
                }
                final crowdAgents = crowdCount > 0
                    ? CrowdSwarmPainter.buildCrowd(crowdCount)
                    : const <CrowdSwarmAgent>[];
                final box = context.findRenderObject() as RenderBox?;
                // Deduplicate ownership spotlight highlights by targetElementId
                // (1 crisp outer rim per unique element, zero interior fill fade).
                final ownershipByTarget =
                    <
                      String,
                      ({Rect rect, Color color, bool pinned, bool active})
                    >{};
                for (final c in cursors) {
                  final tid = c.targetElementId;
                  if (tid == null || c.phase == AgentCursorPhase.parked) {
                    continue;
                  }
                  final raw = widget.ctrl.rectFor(tid);
                  if (raw == null || raw.isEmpty) continue;
                  final isActive =
                      c.phase == AgentCursorPhase.mutating ||
                      c.phase == AgentCursorPhase.handoff;
                  final existing = ownershipByTarget[tid];
                  if (existing != null &&
                      !c.pinned &&
                      (!isActive || existing.active || existing.pinned)) {
                    continue;
                  }
                  final lt = box != null && box.hasSize
                      ? box.globalToLocal(raw.topLeft)
                      : raw.topLeft;
                  ownershipByTarget[tid] = (
                    rect: (lt & raw.size).inflate(2.0),
                    color: c.accentColor,
                    pinned: c.pinned,
                    active: isActive,
                  );
                }
                final ownershipRects = ownershipByTarget.entries.toList();
                final stageBounds = Rect.fromLTWH(
                  8.0,
                  topChrome + 6.0,
                  math.max(40.0, stageSize.width - rightChrome - 16.0),
                  math.max(
                    40.0,
                    stageSize.height - topChrome - bottomChrome - 16.0,
                  ),
                );
                final selectedId = _orch.selectedBotId;
                final selectedBot = selectedId == null
                    ? null
                    : cursors.cast<AgentCursorState?>().firstWhere(
                        (c) => c?.id == selectedId,
                        orElse: () => null,
                      );

                return Stack(
                  key: const ValueKey('multi-cursor-stage-overlay'),
                  clipBehavior: Clip.none,
                  children: [
                    // Chrome-MCP style touch-shield while AI holds live control
                    if (aiControlling)
                      const Positioned.fill(
                        key: ValueKey('ai-touch-lock'),
                        child: AbsorbPointer(
                          absorbing: true,
                          child: SizedBox.expand(),
                        ),
                      ),
                    // Chrome-MCP soft yellow/amber glowing perimeter border
                    if (aiControlling)
                      Positioned.fill(
                        key: const ValueKey('ai-controlling-border'),
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFFF59E0B),
                                width: 3.0,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x55F59E0B),
                                  blurRadius: 16,
                                  spreadRadius: 1,
                                  blurStyle: BlurStyle.outer,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    // 0. Color-matched Target Ownership Spotlight Borders
                    // Always Colors.transparent inside + BlurStyle.outer halo
                    // so the underlying dashboard never dims or fades.
                    for (final entry in ownershipRects)
                      Positioned(
                        key: ValueKey('ownership-rim-${entry.key}'),
                        left: entry.value.rect.left.clamp(0.0, stageSize.width),
                        top: entry.value.rect.top.clamp(0.0, stageSize.height),
                        width: entry.value.rect.width.clamp(
                          0.0,
                          stageSize.width,
                        ),
                        height: entry.value.rect.height.clamp(
                          0.0,
                          stageSize.height,
                        ),
                        child: IgnorePointer(
                          child: AnimatedContainer(
                            duration: reduced
                                ? Duration.zero
                                : const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: entry.value.color.withValues(
                                  alpha: entry.value.pinned ? 0.96 : 0.88,
                                ),
                                width: entry.value.pinned || entry.value.active
                                    ? 2.4
                                    : 1.9,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: entry.value.color.withValues(
                                    alpha: entry.value.pinned ? 0.48 : 0.32,
                                  ),
                                  blurRadius: entry.value.pinned ? 14 : 10,
                                  spreadRadius: 1,
                                  blurStyle: BlurStyle.outer,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    // 0.5. Google Stitch-style Crowd Micro-Cursor Swarm (12/24/40)
                    if (crowdAgents.isNotEmpty)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: ValueListenableBuilder<int>(
                            valueListenable: _orch.trailPaintTick,
                            builder: (_, _, _) => CustomPaint(
                              painter: CrowdSwarmPainter(
                                agents: crowdAgents,
                                timeSec: _orch.crowdTimeSec,
                                topChrome: topChrome,
                                bottomChrome: bottomChrome,
                                rightChrome: rightChrome,
                              ),
                            ),
                          ),
                        ),
                      ),
                    // 1. Trails, leader lines, spotlight dots & handoff arcs
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _MultiCursorEffectsPainter(
                            orch: _orch,
                            repaint: _orch.trailPaintTick,
                          ),
                        ),
                      ),
                    ),
                    // 2. Pooled Transform.translate pointer tips + clickable pills
                    for (int idx = 0; idx < cursors.length; idx++)
                      Opacity(
                        opacity: peekOpacity,
                        child: _SingleBotCursorView(
                          key: ValueKey('bot-cursor-${cursors[idx].id}'),
                          cursor: cursors[idx],
                          poseListenable: _orch.poseNotifierFor(
                            cursors[idx].id,
                          ),
                          selected: cursors[idx].id == selectedId,
                          compactMode:
                              cursors.length >= 2 || stageSize.width < 350.0,
                          expandedPill:
                              cursors.length == 1 ||
                              cursors[idx].id == selectedId ||
                              cursors[idx].phase == AgentCursorPhase.mutating ||
                              cursors[idx].phase == AgentCursorPhase.handoff,
                          showThought:
                              (cursors.length == 1 &&
                                  stageSize.width >= 350.0) ||
                              cursors[idx].id == selectedId ||
                              cursors[idx].phase == AgentCursorPhase.mutating ||
                              cursors[idx].phase == AgentCursorPhase.handoff,
                          cursorIndex: idx,
                          priorPoseNotifiers: [
                            for (int j = 0; j < idx; j++)
                              _orch.poseNotifierFor(cursors[j].id),
                          ],
                          stageBounds: stageBounds,
                          onTap: () => _orch.selectBot(cursors[idx].id),
                        ),
                      ),
                    // Keep Edge Quota Dock strictly clear when CanvaRightRail or a drawer is open
                    if ((!widget.ctrl.enabled ||
                            widget.ctrl.canvaRailCollapsed) &&
                        widget.ctrl.canvaRailIndex < 0 &&
                        cursors.isNotEmpty &&
                        (_orch.previewActive || _orch.stage3dEnabled))
                      Positioned(
                        right: rightChrome + 6.0,
                        top: topChrome + 6.0,
                        child: AnimatedOpacity(
                          opacity: peekOpacity,
                          duration:
                              (MediaQuery.maybeDisableAnimationsOf(context) ??
                                  false)
                              ? Duration.zero
                              : const Duration(milliseconds: 140),
                          child: CurvedQuotaEdgeDock(
                            onOpenSettings: () =>
                                widget.ctrl.selectCanvaRailTab(7),
                          ),
                        ),
                      ),
                    if (widget.ctrl.enabled &&
                        _orch.stage3dEnabled &&
                        cursors.isNotEmpty)
                      Positioned(
                        left: 6,
                        top: topChrome + 6,
                        bottom: bottomChrome + 6,
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: AnimatedOpacity(
                            opacity: peekOpacity,
                            duration:
                                (MediaQuery.maybeDisableAnimationsOf(context) ??
                                    false)
                                ? Duration.zero
                                : const Duration(milliseconds: 140),
                            child: AgentWorkRail(orchestrator: _orch),
                          ),
                        ),
                      ),
                    // Chrome-MCP top "AI is controlling" banner + emergency Release pill
                    if (aiControlling)
                      Positioned(
                        top: 8,
                        left: 16,
                        right: 16,
                        child: Center(
                          child: Material(
                            key: const ValueKey('ai-controlling-banner'),
                            color: Colors.transparent,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xF21C1404),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: const Color(0xFFFBBF24),
                                  width: 1.2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x40F59E0B),
                                    blurRadius: 10,
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFFBBF24),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'AI is controlling · ${_orch.aiControlModel} · ${_orch.aiControlTask}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFFFEF3C7),
                                        fontSize: 9.8,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    key: const ValueKey(
                                      'ai-release-control-btn',
                                    ),
                                    onTap: () => _orch.releaseAiControl(
                                      clearStage: true,
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF59E0B),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: const Text(
                                        'Release',
                                        style: TextStyle(
                                          color: Color(0xFF0A0A0A),
                                          fontSize: 9.0,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    // 4. Inline per-bot lifecycle control popover when tapped
                    if (selectedBot != null)
                      _BotControlPopover(
                        bot: selectedBot,
                        stageSize: stageSize,
                        rightChrome: rightChrome,
                        onPauseToggle: () =>
                            _orch.togglePauseBot(selectedBot.id),
                        onKill: () => _orch.killBot(
                          selectedBot.id,
                          reason: 'Stopped by owner',
                        ),
                        onClose: () => _orch.selectBot(null),
                      ),
                    // 5. Draggable Main AI Manager Robot Companion HUD
                    if (managerActive)
                      ManagerDirectorHud(
                        orch: _orch,
                        ctrl: widget.ctrl,
                        topOffset: topChrome + 6,
                        rightChrome: rightChrome,
                      ),
                    // 6. Live JSON-Schema Programmable Floating Dock (0 APK rebuilds)
                    LiveSchemaDock(ctrl: widget.ctrl),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _MultiCursorEffectsPainter extends CustomPainter {
  _MultiCursorEffectsPainter({required this.orch, required Listenable repaint})
    : super(repaint: repaint);

  final MultiCursorOrchestrator orch;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;
    final hub = orch.managerHubCenter;
    for (final c in orch.activeCursors) {
      // Manager Core emerge / return tether beam
      if (hub != null &&
          (c.phase == AgentCursorPhase.born ||
              c.phase == AgentCursorPhase.returning)) {
        final returning = c.phase == AgentCursorPhase.returning;
        paint
          ..color = c.accentColor.withValues(alpha: returning ? 0.36 : 0.48)
          ..strokeWidth = returning ? 1.2 : 1.5
          ..style = PaintingStyle.stroke;
        canvas.drawLine(hub, c.position, paint);
        paint
          ..color = c.accentColor.withValues(alpha: 0.7)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(hub, 4.5, paint);
      }
      // Smooth fading trail ribbon
      if (c.trail.length >= 2) {
        for (int i = 1; i < c.trail.length; i++) {
          final frac = i / c.trail.length;
          paint
            ..color = c.accentColor.withValues(alpha: frac * 0.28)
            ..strokeWidth = 1.0 + frac * 1.6
            ..style = PaintingStyle.stroke;
          canvas.drawLine(c.trail[i - 1], c.trail[i], paint);
        }
      }
      final pose = orch.poseNotifierFor(c.id)?.value;
      final p = (pose?.haloProgress ?? 1.0).clamp(0.0, 1.0);
      // Expanding & smoothly fading Assignment Halo Circle driven by pose.haloProgress
      if (p < 1.0) {
        final outerR = 10.0 + p * 30.0;
        final innerR = 6.0 + p * 18.0;
        paint
          ..color = c.accentColor.withValues(
            alpha: ((1.0 - p) * 0.88).clamp(0.0, 1.0),
          )
          ..strokeWidth = (2.2 - p * 1.0).clamp(1.0, 2.2)
          ..style = PaintingStyle.stroke;
        canvas.drawCircle(c.position, outerR, paint);

        paint
          ..color = c.accentColor.withValues(
            alpha: ((1.0 - p) * 0.35).clamp(0.0, 1.0),
          )
          ..style = PaintingStyle.fill;
        canvas.drawCircle(c.position, innerR, paint);

        if (p < 0.72) {
          final pillAlpha = (1.0 - (p / 0.72)).clamp(0.0, 1.0);
          final tp = TextPainter(
            text: TextSpan(
              text: 'ASSIGNED',
              style: TextStyle(
                color: Colors.white.withValues(alpha: pillAlpha),
                fontSize: 7.0,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.45,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          final pillW = tp.width + 10.0;
          final pillH = tp.height + 4.0;
          final maxCx = math.max(pillW / 2 + 4.0, size.width - pillW / 2 - 4.0);
          final pillCx = c.position.dx.clamp(pillW / 2 + 4.0, maxCx);
          final pillBottom = (c.position.dy - outerR - 4.0).clamp(
            pillH + 4.0,
            math.max(pillH + 4.0, size.height - 4.0),
          );
          final pillRect = Rect.fromLTWH(
            pillCx - pillW / 2,
            pillBottom - pillH,
            pillW,
            pillH,
          );
          final pillRRect = RRect.fromRectAndRadius(
            pillRect,
            const Radius.circular(999),
          );
          canvas.drawRRect(
            pillRRect,
            Paint()
              ..color = const Color(
                0xFF0B1220,
              ).withValues(alpha: pillAlpha * 0.92),
          );
          canvas.drawRRect(
            pillRRect,
            Paint()
              ..color = c.accentColor.withValues(alpha: pillAlpha * 0.88)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.0,
          );
          tp.paint(canvas, Offset(pillRect.left + 5.0, pillRect.top + 2.0));
        }
      }
      // Thin leader line when collision solver displaced pill away from tip
      if (c.pillOffset.distance > 18.0) {
        final pillEdge =
            c.position + c.pillOffset + Offset(6, c.pillSize.height / 2);
        paint
          ..color = c.accentColor.withValues(alpha: 0.45)
          ..strokeWidth = 0.9
          ..style = PaintingStyle.stroke;
        canvas.drawLine(c.position, pillEdge, paint);
      }
      // Handoff arc + glowing traveling data-packet bead between talking bots
      if (pose?.handoffTargetTip != null) {
        paint
          ..color = c.accentColor.withValues(alpha: 0.72)
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke;
        final a = c.position;
        final b = pose!.handoffTargetTip!;
        final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2 - 26);
        final path = Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy);
        canvas.drawPath(path, paint);
        final t = (orch.trailPaintTick.value % 40) / 40.0;
        final omt = 1.0 - t;
        final bead = Offset(
          omt * omt * a.dx + 2 * omt * t * mid.dx + t * t * b.dx,
          omt * omt * a.dy + 2 * omt * t * mid.dy + t * t * b.dy,
        );
        canvas.drawCircle(bead, 3.4, Paint()..color = Colors.white);
        canvas.drawCircle(
          bead,
          5.2,
          Paint()..color = c.accentColor.withValues(alpha: 0.55),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MultiCursorEffectsPainter oldDelegate) => false;
}

class _SingleBotCursorView extends StatelessWidget {
  const _SingleBotCursorView({
    super.key,
    required this.cursor,
    required this.poseListenable,
    required this.selected,
    required this.onTap,
    this.compactMode = false,
    this.expandedPill = true,
    this.showThought = true,
    this.cursorIndex = 0,
    this.priorPoseNotifiers = const <ValueNotifier<CursorFramePose>?>[],
    this.stageBounds,
  });

  final AgentCursorState cursor;
  final ValueNotifier<CursorFramePose>? poseListenable;
  final bool selected;
  final VoidCallback onTap;
  final bool compactMode;
  final bool expandedPill;
  final bool showThought;
  final int cursorIndex;
  final List<ValueNotifier<CursorFramePose>?> priorPoseNotifiers;
  final Rect? stageBounds;

  Offset _resolveNonStackedTip(Offset rawTip) {
    if (priorPoseNotifiers.isEmpty) return rawTip;
    var nearbyCount = 0;
    for (final p in priorPoseNotifiers) {
      final other = p?.value.tip;
      if (other != null && (other - rawTip).distance < 20.0) {
        nearbyCount++;
      }
    }
    if (nearbyCount == 0) return rawTip;
    final angle = (cursorIndex * 2.3999632) % (2 * math.pi);
    final radius = 24.0 + (nearbyCount - 1) * 14.0;
    final nudged =
        rawTip + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
    final bounds = stageBounds;
    if (bounds == null) return nudged;
    return Offset(
      nudged.dx.clamp(bounds.left, bounds.right),
      nudged.dy.clamp(bounds.top, bounds.bottom),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (poseListenable == null) return const SizedBox.shrink();
    return ValueListenableBuilder<CursorFramePose>(
      valueListenable: poseListenable!,
      builder: (_, pose, _) {
        final assignText = pose.assignmentLabel.isNotEmpty
            ? pose.assignmentLabel
            : cursor.assignmentLabel;
        final tip = _resolveNonStackedTip(pose.tip);
        final ultraCompact = compactMode && !expandedPill;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            // Realistic Multi-Tool Pointer (Arrow / Tap Finger+Ripple / Grab Hand / Text I-Beam)
            IgnorePointer(
              child: Transform.translate(
                offset: tip,
                child: Opacity(
                  opacity: pose.opacity,
                  child: CustomPaint(
                    size: const Size(18, 22),
                    painter: MultiToolCursorPainter(
                      kind: cursor.toolKind,
                      color: cursor.accentColor,
                      animPhase: pose.animPhase,
                      pressing:
                          cursor.phase == AgentCursorPhase.mutating ||
                          cursor.phase == AgentCursorPhase.handoff,
                    ),
                  ),
                ),
              ),
            ),
            if (MultiCursorOrchestrator.instance.stage3dEnabled)
              Align(
                alignment: Alignment.topLeft,
                child: Transform.translate(
                  offset: tip + pose.pillOffset,
                  child: Opacity(
                    opacity: pose.opacity,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onTap,
                      child: ultraCompact
                          ? _UltraCompactCursorPill(
                              key: ValueKey('multi-cursor-card-${cursor.id}'),
                              cursor: cursor,
                              pose: pose,
                              selected: selected,
                            )
                          : Container(
                              key: ValueKey('multi-cursor-card-${cursor.id}'),
                              constraints: const BoxConstraints(
                                minWidth: 108,
                                maxWidth: 156,
                                maxHeight: 68,
                              ),
                              padding: const EdgeInsets.fromLTRB(
                                6,
                                4.5,
                                7,
                                4.5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xF0090E18),
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(
                                  color: selected
                                      ? Colors.white
                                      : (pose.diffSummary.isNotEmpty
                                            ? const Color(0xFF34D399)
                                            : cursor.accentColor.withValues(
                                                alpha: 0.78,
                                              )),
                                  width: selected ? 1.4 : 0.95,
                                ),
                              ),
                              child: IntrinsicWidth(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 2.5,
                                      height: pose.diffSummary.isNotEmpty
                                          ? 31
                                          : 23,
                                      decoration: BoxDecoration(
                                        color: pose.diffSummary.isNotEmpty
                                            ? const Color(0xFF34D399)
                                            : cursor.accentColor,
                                        borderRadius: BorderRadius.circular(1),
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (pose
                                                  .difficultyTier
                                                  .isNotEmpty) ...[
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 3,
                                                        vertical: 0.5,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: cursor.accentColor
                                                        .withValues(
                                                          alpha: 0.22,
                                                        ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          3,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    pose.difficultyTier,
                                                    style: TextStyle(
                                                      color: cursor.accentColor,
                                                      fontSize: 5.8,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 3),
                                              ],
                                              Flexible(
                                                child: Text(
                                                  cursor.botName.isEmpty
                                                      ? cursor.modelSlot
                                                      : cursor.botName,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: Color(0xFFE7EEF5),
                                                    fontSize: 7.4,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            cursor.intentTitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Color(0xFF9DB2C2),
                                              fontSize: 6.9,
                                            ),
                                          ),
                                          if (pose.diffSummary.isNotEmpty)
                                            Text(
                                              '✓ ${pose.diffSummary}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Color(0xFF6EE7B7),
                                                fontSize: 6.7,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            )
                                          else if (assignText.isNotEmpty)
                                            Text(
                                              assignText,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: cursor.accentColor,
                                                fontSize: 6.4,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              )
            else
              // Futuristic square/rectangular tactical bot card with Before->After diff & fade
              Align(
                alignment: Alignment.topLeft,
                child: Transform.translate(
                  offset: tip + pose.pillOffset,
                  child: Opacity(
                    opacity: pose.opacity,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onTap,
                      child: ultraCompact
                          ? _UltraCompactCursorPill(
                              key: ValueKey('multi-cursor-card-${cursor.id}'),
                              cursor: cursor,
                              pose: pose,
                              selected: selected,
                              showRobot: true,
                            )
                          : Container(
                              key: ValueKey('multi-cursor-card-${cursor.id}'),
                              width: pose.pillSize.width,
                              constraints: BoxConstraints(
                                minHeight: pose.pillSize.height.clamp(
                                  36.0,
                                  56.0,
                                ),
                                maxHeight: LiveUiSchemaEngine
                                    .instance
                                    .cursorCardMaxHeight
                                    .clamp(42.0, 120.0),
                              ),
                              padding: const EdgeInsets.fromLTRB(5, 4, 6, 4),
                              decoration: BoxDecoration(
                                color: const Color(0xF4080D18),
                                borderRadius: BorderRadius.circular(
                                  LiveUiSchemaEngine.instance.cursorCardRadius,
                                ),
                                border: Border.all(
                                  color: selected
                                      ? Colors.white
                                      : (pose.diffSummary.isNotEmpty
                                            ? const Color(0xFF34D399)
                                            : (cursor.isPreview
                                                  ? const Color(0xFFF59E0B)
                                                  : cursor.accentColor
                                                        .withValues(
                                                          alpha: 0.85,
                                                        ))),
                                  width: selected ? 1.6 : 1.1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: cursor.accentColor.withValues(
                                      alpha: 0.24,
                                    ),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: compactMode ? 18 : 22,
                                    height: compactMode ? 20 : 24,
                                    child: CustomPaint(
                                      painter: ExpressiveRobotPainter(
                                        accentColor: cursor.accentColor,
                                        mood: cursor.paused
                                            ? RobotMood.idle
                                            : cursor.mood,
                                        animPhase: pose.animPhase,
                                        paused: cursor.paused,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 3,
                                                    vertical: 0.5,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: cursor.effort.color
                                                    .withValues(alpha: 0.22),
                                                borderRadius:
                                                    BorderRadius.circular(3),
                                              ),
                                              child: Text(
                                                pose.difficultyTier.isNotEmpty
                                                    ? pose.difficultyTier
                                                    : cursor.effort.label,
                                                style: TextStyle(
                                                  color: cursor.effort.color,
                                                  fontSize: 5.9,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 3),
                                            Expanded(
                                              child: Text(
                                                cursor.identityLine,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 7.4,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: -0.1,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 3),
                                            Text(
                                              cursor.phase.shortTag,
                                              style: TextStyle(
                                                color:
                                                    pose.diffSummary.isNotEmpty
                                                    ? const Color(0xFF6EE7B7)
                                                    : cursor.accentColor,
                                                fontSize: 6.2,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 1.5),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                pose.diffSummary.isNotEmpty
                                                    ? '✓ ${pose.diffSummary}'
                                                    : (cursor
                                                                  .thought
                                                                  .isNotEmpty &&
                                                              showThought
                                                          ? cursor.thought
                                                          : cursor.intentTitle),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color:
                                                      pose
                                                          .diffSummary
                                                          .isNotEmpty
                                                      ? const Color(0xFF6EE7B7)
                                                      : Colors.white.withValues(
                                                          alpha: 0.88,
                                                        ),
                                                  fontSize: 7.0,
                                                  fontWeight:
                                                      pose
                                                          .diffSummary
                                                          .isNotEmpty
                                                      ? FontWeight.w800
                                                      : FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 3),
                                            Text(
                                              '${(cursor.quotaPct * 100).round()}%',
                                              style: TextStyle(
                                                color: Colors.white.withValues(
                                                  alpha: 0.68,
                                                ),
                                                fontSize: 5.8,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (assignText.isNotEmpty) ...[
                                          const SizedBox(height: 1.5),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                              vertical: 0.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: cursor.accentColor
                                                  .withValues(alpha: 0.16),
                                              borderRadius:
                                                  BorderRadius.circular(3),
                                              border: Border.all(
                                                color: cursor.accentColor
                                                    .withValues(alpha: 0.42),
                                                width: 0.6,
                                              ),
                                            ),
                                            child: Text(
                                              assignText,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: Colors.white.withValues(
                                                  alpha: 0.94,
                                                ),
                                                fontSize: 6.2,
                                                fontWeight: FontWeight.w800,
                                                height: 1.15,
                                              ),
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 2),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            2,
                                          ),
                                          child: LinearProgressIndicator(
                                            value: cursor.quotaPct.clamp(
                                              0.0,
                                              1.0,
                                            ),
                                            minHeight: 2.0,
                                            backgroundColor: Colors.white
                                                .withValues(alpha: 0.14),
                                            color: pose.diffSummary.isNotEmpty
                                                ? const Color(0xFF34D399)
                                                : cursor.accentColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Ultra-compact single-row pill used for secondary/idle cursors when
/// 2 or more bots share the stage, preventing 6-pill clutter and speech-box overlap.
class _UltraCompactCursorPill extends StatelessWidget {
  const _UltraCompactCursorPill({
    super.key,
    required this.cursor,
    required this.pose,
    required this.selected,
    this.showRobot = false,
  });

  final AgentCursorState cursor;
  final CursorFramePose pose;
  final bool selected;
  final bool showRobot;

  @override
  Widget build(BuildContext context) {
    final name = cursor.botName.isEmpty ? cursor.modelSlot : cursor.botName;
    final hasDiff = pose.diffSummary.isNotEmpty;
    return Container(
      constraints: const BoxConstraints(
        minWidth: 72,
        maxWidth: 112,
        maxHeight: 24,
      ),
      padding: const EdgeInsets.fromLTRB(5, 3, 6, 3),
      decoration: BoxDecoration(
        color: const Color(0xEB080D18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: selected
              ? Colors.white
              : (hasDiff
                    ? const Color(0xFF34D399)
                    : cursor.accentColor.withValues(alpha: 0.82)),
          width: selected ? 1.3 : 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: cursor.accentColor.withValues(alpha: 0.22),
            blurRadius: 6,
            blurStyle: BlurStyle.outer,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showRobot) ...[
            SizedBox(
              width: 13,
              height: 14,
              child: CustomPaint(
                painter: ExpressiveRobotPainter(
                  accentColor: cursor.accentColor,
                  mood: cursor.paused ? RobotMood.idle : cursor.mood,
                  animPhase: pose.animPhase,
                  paused: cursor.paused,
                ),
              ),
            ),
            const SizedBox(width: 4),
          ] else ...[
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: hasDiff ? const Color(0xFF34D399) : cursor.accentColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFE7EEF5),
                fontSize: 7.0,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 3),
          Text(
            hasDiff ? '✓' : cursor.phase.shortTag,
            style: TextStyle(
              color: hasDiff ? const Color(0xFF6EE7B7) : cursor.accentColor,
              fontSize: 6.0,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _BotControlPopover extends StatelessWidget {
  const _BotControlPopover({
    required this.bot,
    required this.stageSize,
    required this.rightChrome,
    required this.onPauseToggle,
    required this.onKill,
    required this.onClose,
  });

  final AgentCursorState bot;
  final Size stageSize;
  final double rightChrome;
  final VoidCallback onPauseToggle;
  final VoidCallback onKill;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final maxW = (stageSize.width - rightChrome - 20).clamp(180.0, 236.0);
    return Positioned(
      left: 10,
      top: 56,
      width: maxW,
      child: Material(
        key: const ValueKey('multi-cursor-bot-popover'),
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xF2F8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: bot.accentColor, width: 1.2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x260F172A),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: bot.accentColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${bot.modelSlot} · ${bot.botName}',
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: onClose,
                    child: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                '${bot.phase.shortTag} · ${bot.intentTitle}${bot.actionDetail.isNotEmpty ? '\n${bot.actionDetail}' : ''}${bot.isPreview ? '\n(PREVIEW · Simulated)' : ''}',
                style: const TextStyle(
                  color: Color(0xFF334155),
                  fontSize: 9.8,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onPauseToggle,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                      ),
                      child: Text(
                        bot.paused ? 'Resume' : 'Pause',
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: FilledButton(
                      onPressed: onKill,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFB91C1C),
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                      ),
                      child: const Text(
                        'Sleep Bot',
                        style: TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
