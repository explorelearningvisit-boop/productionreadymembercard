import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import '../canva_shell/studio_chrome_geometry.dart';
import '../orchestrator/resource_budget_guard.dart';
import '../runtime_ui_schema/live_ui_schema_engine.dart';
import 'agent_pool_ledger.dart';
import 'multi_cursor_models.dart';
import 'multi_cursor_orchestrator.dart';
import 'robot_avatar_painter.dart';

/// Draggable floating **Main AI Manager Robot Companion HUD** displayed on the
/// Studio stage whenever [MultiCursorOrchestrator.managerState.active] is true.
///
/// Zero `BackdropFilter` for locked 60/90/120fps performance on mobile GPUs.
class ManagerDirectorHud extends StatefulWidget {
  const ManagerDirectorHud({
    super.key,
    required this.orch,
    this.ctrl,
    this.topOffset = 56.0,
    this.rightChrome = 0.0,
  });

  final MultiCursorOrchestrator orch;
  final LayoutDebugController? ctrl;
  final double topOffset;
  final double rightChrome;

  @override
  State<ManagerDirectorHud> createState() => _ManagerDirectorHudState();
}

class _ManagerDirectorHudState extends State<ManagerDirectorHud> {
  final GlobalKey _hudKey = GlobalKey();
  double _dragDx = 0.0;
  double _dragDy = 0.0;
  bool? _userCompactOverride;

  @override
  void dispose() {
    widget.orch.setManagerHubAnchor(null);
    super.dispose();
  }

  String _liveQuotaSummary() {
    final accs = AgentPoolLedger.instance.accounts;
    double bestPct = 1.0;
    for (final a in accs) {
      if (a.provider != 'Local' && a.remainingPct < bestPct) {
        bestPct = a.remainingPct;
      }
    }
    final budget = ResourceBudgetGuard.instance;
    final remTok = (budget.limits.maxTokensPerHour - budget.tokensSpentWindow)
        .clamp(0, budget.limits.maxTokensPerHour);
    final poolPct = (bestPct * 100).round();
    final active = widget.orch.activeCursors;
    final topTier = active.isNotEmpty && active.first.difficultyTier.isNotEmpty
        ? active.first.difficultyTier
        : 'T1·0TOK';
    if (remTok <= 0 || budget.mode == AutonomyPowerMode.lowPower) {
      return '$topTier · 0-Tok';
    }
    return '$topTier · $poolPct%';
  }

  void _reportHudRect() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ro = _hudKey.currentContext?.findRenderObject();
      if (ro is RenderBox && ro.hasSize) {
        final tl = ro.localToGlobal(Offset.zero);
        final rect = tl & ro.size;
        widget.orch.setManagerHubAnchor(rect.center);
        widget.ctrl?.reportShellRect('ManagerDirectorHud', rect);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final listenable = widget.ctrl != null
        ? Listenable.merge([widget.orch, widget.ctrl!])
        : widget.orch;
    return ListenableBuilder(
      listenable: listenable,
      builder: (context, _) {
        final state = widget.orch.managerState;
        if (!state.active) {
          widget.ctrl?.reportShellRect('ManagerDirectorHud', null);
          return const SizedBox.shrink();
        }

        final screen = MediaQuery.sizeOf(context);
        final ctrl = widget.ctrl;
        final defaults = ctrl != null
            ? StudioChromeGeometry.managerHudDefaults(
                ctrl,
                screen,
                aiLocked: widget.orch.aiControlling,
              )
            : (
                top: widget.topOffset,
                left: 10.0,
                width: (screen.width - widget.rightChrome - 18.0).clamp(
                  156.0,
                  196.0,
                ),
                forceCompact: false,
              );
        final statusKey = state.status.trim().toLowerCase();
        final passiveMode =
            statusKey == 'watching' ||
            statusKey == 'idle' ||
            statusKey == 'observing' ||
            statusKey == 'scanning';
        final effectiveMinimized =
            _userCompactOverride ?? (defaults.forceCompact || passiveMode);
        final maxCompactWidth = effectiveMinimized ? 182.0 : 196.0;
        final hudWidth = math
            .min(defaults.width, maxCompactWidth)
            .clamp(152.0, maxCompactWidth);
        final maxLeft = math.max(
          8.0,
          screen.width - widget.rightChrome - hudWidth - 8.0,
        );
        final maxTop = math.max(defaults.top, screen.height - 134.0);
        final left = (defaults.left + _dragDx).clamp(8.0, maxLeft);
        final top = (defaults.top + _dragDy).clamp(8.0, maxTop);
        final peekOpacity = (ctrl?.toolBarPeek ?? false) ? 0.24 : 1.0;
        _reportHudRect();

        final badge = _resolveStatusBadge(state);
        final quotaLabel = _liveQuotaSummary();
        final seesText = state.screenSummary.trim().isNotEmpty
            ? state.screenSummary.trim()
            : (state.targetElementId?.trim().isNotEmpty == true
                  ? 'Focusing ${state.targetElementId!.trim()}'
                  : 'Scanning Studio canvas');
        final thinksText = state.thoughtText.trim().isNotEmpty
            ? state.thoughtText.trim()
            : 'Planning next agent pass';
        final callsText = _formatCallsLine(state);

        return Positioned(
          left: left,
          top: top,
          width: hudWidth,
          child: AnimatedOpacity(
            opacity: peekOpacity,
            duration: const Duration(milliseconds: 140),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (details) {
                setState(() {
                  final nextLeft = (left + details.delta.dx).clamp(
                    8.0,
                    maxLeft,
                  );
                  final nextTop = (top + details.delta.dy).clamp(8.0, maxTop);
                  _dragDx = nextLeft - defaults.left;
                  _dragDy = nextTop - defaults.top;
                });
              },
              child: Semantics(
                label: 'Main AI Manager Robot Companion, status ${badge.label}',
                child: Material(
                  key: const ValueKey('manager-director-hud'),
                  color: Colors.transparent,
                  child: Container(
                    key: _hudKey,
                    padding: EdgeInsets.fromLTRB(
                      effectiveMinimized ? 6 : 7,
                      effectiveMinimized ? 3.5 : 5,
                      effectiveMinimized ? 4 : 6,
                      effectiveMinimized ? 3.5 : 5,
                    ),
                    decoration: BoxDecoration(
                      color: effectiveMinimized
                          ? const Color(0xC80B1120)
                          : const Color(0xDC0B1120),
                      borderRadius: BorderRadius.circular(
                        effectiveMinimized ? 999 : 12,
                      ),
                      border: Border.all(
                        color: badge.isCalling
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFF6366F1),
                        width: 1.1,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x366366F1),
                          blurRadius: 10,
                          offset: Offset(0, 2),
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
                              width: effectiveMinimized ? 22 : 26,
                              height: effectiveMinimized ? 22 : 26,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  effectiveMinimized ? 999 : 8,
                                ),
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0x33F59E0B),
                                    Color(0x386366F1),
                                  ],
                                ),
                                border: Border.all(
                                  color: const Color(0x88F59E0B),
                                  width: 0.85,
                                ),
                              ),
                              child: ValueListenableBuilder<int>(
                                valueListenable: widget.orch.trailPaintTick,
                                builder: (_, _, _) => SizedBox(
                                  width: effectiveMinimized ? 18 : 24,
                                  height: effectiveMinimized ? 18 : 24,
                                  child: CustomPaint(
                                    painter: ExpressiveRobotPainter(
                                      accentColor: badge.robotAccent,
                                      mood: state.mood,
                                      animPhase: widget.orch.animClock,
                                      paused: !state.active,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          LiveUiSchemaEngine
                                              .instance
                                              .managerTitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Color(0xFFF8FAFC),
                                            fontSize: 7.8,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.25,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 1,
                                        ),
                                        decoration: BoxDecoration(
                                          color: badge.color.withValues(
                                            alpha: 0.2,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color: badge.color.withValues(
                                              alpha: 0.85,
                                            ),
                                            width: 0.7,
                                          ),
                                        ),
                                        child: Text(
                                          badge.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: badge.color,
                                            fontSize: 6.2,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.2,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (!effectiveMinimized)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 1.5),
                                      child: Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                              vertical: 1,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF132136),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              border: Border.all(
                                                color: const Color(0x5538BDF8),
                                                width: 0.7,
                                              ),
                                            ),
                                            child: Text(
                                              quotaLabel,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Color(0xFF93C5FD),
                                                fontSize: 6.2,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          if (state.targetElementId
                                                  ?.trim()
                                                  .isNotEmpty ==
                                              true) ...[
                                            const SizedBox(width: 4),
                                            Flexible(
                                              child: Text(
                                                state.targetElementId!.trim(),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Color(0xFFA5B4FC),
                                                  fontSize: 6.8,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 2),
                            Semantics(
                              button: true,
                              label: effectiveMinimized
                                  ? 'Expand manager companion'
                                  : 'Minimize manager companion',
                              child: InkWell(
                                key: const ValueKey('manager-hud-min-btn'),
                                onTap: () => setState(() {
                                  _userCompactOverride = !effectiveMinimized;
                                }),
                                borderRadius: BorderRadius.circular(8),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minWidth: 26,
                                    minHeight: 26,
                                  ),
                                  child: Icon(
                                    effectiveMinimized
                                        ? Icons.keyboard_arrow_down_rounded
                                        : Icons.keyboard_arrow_up_rounded,
                                    size: 15,
                                    color: const Color(0xFFCBD5E1),
                                  ),
                                ),
                              ),
                            ),
                            Semantics(
                              button: true,
                              label: 'Close manager companion',
                              child: InkWell(
                                key: const ValueKey('manager-hud-close-btn'),
                                onTap: () {
                                  _dragDx = 0.0;
                                  _dragDy = 0.0;
                                  _userCompactOverride = null;
                                  widget.orch.setManagerState(
                                    active: false,
                                    status: 'idle',
                                    clearTargetElementId: true,
                                    clearCalledBotName: true,
                                  );
                                },
                                borderRadius: BorderRadius.circular(8),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minWidth: 26,
                                    minHeight: 26,
                                  ),
                                  child: const Icon(
                                    Icons.close_rounded,
                                    size: 14,
                                    color: Color(0xFFCBD5E1),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (!effectiveMinimized) ...[
                          const SizedBox(height: 5),
                          Container(
                            height: 0.8,
                            color: const Color(
                              0xFF6366F1,
                            ).withValues(alpha: 0.3),
                          ),
                          const SizedBox(height: 4),
                          _ManagerLine(
                            prefix: 'Sees: ',
                            value: seesText,
                            prefixColor: const Color(0xFF38BDF8),
                          ),
                          const SizedBox(height: 2),
                          _ManagerLine(
                            prefix: 'Thinks: ',
                            value: thinksText,
                            prefixColor: const Color(0xFFA5B4FC),
                          ),
                          const SizedBox(height: 2),
                          _ManagerLine(
                            prefix: 'Calls: ',
                            value: callsText,
                            prefixColor: const Color(0xFFFBBF24),
                          ),
                        ],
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

  static String _formatCallsLine(ManagerRobotState s) {
    final bot = s.calledBotName?.trim() ?? '';
    final cmd = s.spokenCommand.trim();
    if (bot.isNotEmpty && cmd.isNotEmpty) {
      if (cmd.toLowerCase().startsWith(bot.toLowerCase())) {
        return cmd;
      }
      return '$bot · $cmd';
    }
    if (cmd.isNotEmpty) return cmd;
    if (bot.isNotEmpty) return bot;
    return 'Standby';
  }

  static _ManagerBadgeStyle _resolveStatusBadge(ManagerRobotState s) {
    final st = s.status.trim().toLowerCase();
    if (st == 'calling' || st == 'handoff' || st == 'delegating') {
      return const _ManagerBadgeStyle(
        label: 'CALLING',
        color: Color(0xFFFBBF24),
        robotAccent: Color(0xFFF59E0B),
        isCalling: true,
      );
    }
    if (st == 'thinking' || st == 'planning') {
      return const _ManagerBadgeStyle(
        label: 'THINKING',
        color: Color(0xFFF59E0B),
        robotAccent: Color(0xFFF59E0B),
        isCalling: false,
      );
    }
    if (st == 'verifying' || st == 'checking' || st == 'done') {
      return const _ManagerBadgeStyle(
        label: 'VERIFYING',
        color: Color(0xFF34D399),
        robotAccent: Color(0xFF818CF8),
        isCalling: false,
      );
    }
    if (st == 'watching' || st == 'scanning' || st == 'observing') {
      return const _ManagerBadgeStyle(
        label: 'WATCHING',
        color: Color(0xFF818CF8),
        robotAccent: Color(0xFF6366F1),
        isCalling: false,
      );
    }
    if (st.isNotEmpty && st != 'idle') {
      return _ManagerBadgeStyle(
        label: st.toUpperCase(),
        color: const Color(0xFF818CF8),
        robotAccent: const Color(0xFF6366F1),
        isCalling: false,
      );
    }
    return switch (s.mood) {
      RobotMood.talking => const _ManagerBadgeStyle(
        label: 'CALLING',
        color: Color(0xFFFBBF24),
        robotAccent: Color(0xFFF59E0B),
        isCalling: true,
      ),
      RobotMood.thinking => const _ManagerBadgeStyle(
        label: 'THINKING',
        color: Color(0xFFF59E0B),
        robotAccent: Color(0xFFF59E0B),
        isCalling: false,
      ),
      RobotMood.happy => const _ManagerBadgeStyle(
        label: 'VERIFYING',
        color: Color(0xFF34D399),
        robotAccent: Color(0xFF818CF8),
        isCalling: false,
      ),
      _ => const _ManagerBadgeStyle(
        label: 'WATCHING',
        color: Color(0xFF818CF8),
        robotAccent: Color(0xFF6366F1),
        isCalling: false,
      ),
    };
  }
}

class _ManagerBadgeStyle {
  const _ManagerBadgeStyle({
    required this.label,
    required this.color,
    required this.robotAccent,
    required this.isCalling,
  });

  final String label;
  final Color color;
  final Color robotAccent;
  final bool isCalling;
}

class _ManagerLine extends StatelessWidget {
  const _ManagerLine({
    required this.prefix,
    required this.value,
    required this.prefixColor,
  });

  final String prefix;
  final String value;
  final Color prefixColor;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: prefix,
            style: TextStyle(
              color: prefixColor,
              fontSize: 8.3,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(
              color: Color(0xFFF1F5F9),
              fontSize: 8.3,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
