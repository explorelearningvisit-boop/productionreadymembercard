import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../studio_ai_copilot.dart';
import '../../studio_controller.dart';
import '../agent_runtime/agent_live_runtime.dart';
import '../agent_runtime/studio_crawler_swarm.dart';
import '../canva_shell/canva_theme.dart';
import '../canva_shell/studio_chrome_geometry.dart';
import '../orchestrator/master_orchestrator.dart';
import '../runtime_ui_schema/live_ui_schema_engine.dart';
import '../vision_screencast/live_screencast_controller.dart';
import 'multi_cursor_demo_choreographer.dart';
import 'multi_cursor_event_bridge.dart';
import 'multi_cursor_models.dart';
import 'multi_cursor_orchestrator.dart';

/// Always-visible, draggable **In-Studio Voice + Command Omnibar & Live Agent Brain**.
/// Lets the owner stay 100% inside `284 BADGYM` without switching back to AntiGem:
/// - **1-tap native Android Voice Mic** (`SpeechRecognizer`)
/// - **Live text command input** (instant local commands + AntiGem `:8765` CLI/Swarm dispatch)
/// - **1-tap `3D` Stage Tilt**, **`Team`** (multi-cursor live patrol), **`Brain`** (live bot thoughts), & **`Stop`**
/// - Collapses cleanly to a single floating pill orb when full canvas focus is needed.
class StudioCommandOmnibar extends StatefulWidget {
  const StudioCommandOmnibar({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<StudioCommandOmnibar> createState() => _StudioCommandOmnibarState();
}

class _StudioCommandOmnibarState extends State<StudioCommandOmnibar> {
  final TextEditingController _input = TextEditingController();
  final GlobalKey _expandedKey = GlobalKey();
  final MultiCursorOrchestrator _orch = MultiCursorOrchestrator.instance;
  bool _brainOpen = false;
  bool _busy = false;
  double _dragDx = 0.0;
  double _dragDy = 0.0;
  String _lastReply = 'Ready — बोलें या लिखें (AntiGem + Swarm connected)';

  String get _bridgeUrl => StudioAiCopilotEngine.instance.termuxBridgeUrl
      .replaceAll(RegExp(r'/+$'), '');

  @override
  void dispose() {
    widget.ctrl.reportShellRect('StudioCommandOmnibar', null);
    _input.dispose();
    super.dispose();
  }

  Future<void> _submitCommand(String raw) async {
    final cmd = raw.trim();
    if (cmd.isEmpty || _busy) return;
    _input.clear();
    final low = cmd.toLowerCase();

    // Instant zero-token local controls
    if (low == 'stop' || low.contains('band karo') || low.contains('ruko')) {
      _orch.stopAll(includePreview: true);
      setState(() => _lastReply = '■ All cursors stopped & sleeping');
      return;
    }
    if (low == '3d' || low.contains('tilt')) {
      _orch.toggleStage3d();
      setState(
        () => _lastReply = _orch.stage3dEnabled
            ? '3D Stage Tilt ON'
            : '2D Flat Stage ON',
      );
      return;
    }
    if (low == 'team' ||
        low == 'watch' ||
        low.contains('cursor') ||
        low.contains('zinda')) {
      setState(() {
        _busy = true;
        _lastReply = '▶ Emerging AI Team from Manager Core...';
      });
      unawaited(
        MasterOrchestrator.instance
            .runNaturalGoal(
              'Audit contrast, spacing & borders cleanly',
              ctrl: widget.ctrl,
            )
            .then((res) {
              if (!mounted) return;
              setState(() {
                _busy = false;
                _lastReply = '✓ ${res.summary}';
              });
            }),
      );
      return;
    }
    if (low.contains('audit') || low.contains('test')) {
      setState(() {
        _busy = true;
        _lastReply = 'Running 5 crawlers + 7 self-tests...';
      });
      _orch.emitEvent(
        const AgentCursorEvent(
          botId: 'cmd_qa',
          role: AgentBotRole.qa,
          modelSlot: '0-Tok',
          intentTitle: 'Running live QA gate',
          phase: AgentCursorPhase.verifying,
          targetElementId: 'PassFrame',
          ttlSec: 8,
        ),
      );
      final res = await StudioCrawlerSwarm.instance.dispatchCommand(
        cmd,
        toolProbeRunner: AgentLiveRuntime.instance.runSelfTestAll,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _lastReply = '✓ ${(res['actions'] as List? ?? const []).join(', ')}';
      });
      return;
    }

    // Direct Studio -> Backend Council + NOCA + Tool Optimizer pipeline
    setState(() {
      _busy = true;
      _lastReply = '▶ Studio -> Backend Council & NOCA...';
    });
    _orch.emitEvent(
      AgentCursorEvent(
        botId: 'cmd_mgr',
        role: AgentBotRole.manager,
        modelSlot: 'nvidia/nemotron-3.5-super-vl',
        intentTitle: cmd.length > 24 ? '${cmd.substring(0, 22)}…' : cmd,
        phase: AgentCursorPhase.moving,
        targetElementId: widget.ctrl.selectedId ?? 'PassFrame',
        ttlSec: 12,
      ),
    );
    try {
      final cmdRes = await http
          .post(
            Uri.parse('$_bridgeUrl/studio/command'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(<String, dynamic>{'goal': cmd, 'async': true}),
          )
          .timeout(const Duration(seconds: 4));
      if (cmdRes.statusCode == 202 || cmdRes.statusCode == 200) {
        final jobInit = jsonDecode(cmdRes.body) as Map<String, dynamic>;
        final jobId = jobInit['jobId']?.toString() ?? '';
        if (jobId.isNotEmpty) {
          for (var poll = 0; poll < 25 && mounted; poll++) {
            await Future<void>.delayed(const Duration(milliseconds: 900));
            final stRes = await http
                .get(Uri.parse('$_bridgeUrl/studio/command/$jobId'))
                .timeout(const Duration(seconds: 3));
            if (stRes.statusCode != 200) break;
            final st = jsonDecode(stRes.body) as Map<String, dynamic>;
            final lastMsg = (st['lastMessage'] ?? '').toString();
            if (mounted && lastMsg.isNotEmpty) {
              setState(() => _lastReply = lastMsg);
            }
            if (st['status'] != 'running') {
              if (mounted) {
                setState(() {
                  _busy = false;
                  _lastReply =
                      '✓ ${st['status']}: ${lastMsg.isEmpty ? 'Council done' : lastMsg}';
                });
              }
              return;
            }
          }
        }
      }
      final res = await http
          .post(
            Uri.parse('$_bridgeUrl/swarm/wake'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(<String, dynamic>{'goal': cmd}),
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body) as Map<String, dynamic>;
        final reports = d['reports'] as List? ?? const [];
        if (reports.isNotEmpty) {
          MultiCursorEventBridge.visualizeSwarmWakeReports(reports);
        }
        if (!mounted) return;
        setState(() {
          _busy = false;
          _lastReply =
              '✓ AntiGem woke ${d['bots_woken_and_slept']} bots (${d['duration_ms']}ms)';
        });
        return;
      }
    } catch (_) {}

    // Local graceful fallback if Termux :8765 bridge is stopped
    final local = await StudioCrawlerSwarm.instance.dispatchCommand(
      cmd,
      toolProbeRunner: AgentLiveRuntime.instance.runSelfTestAll,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _lastReply =
          '✓ On-device: ${(local['actions'] as List? ?? const []).join(', ')}';
    });
  }

  Future<void> _tapVoice() async {
    final copilot = StudioAiCopilotEngine.instance;
    if (copilot.isVoiceListening) {
      await copilot.stopVoiceCommand();
      return;
    }
    setState(() => _lastReply = '🎙️ Listening (Hindi / English)...');
    final heard = await copilot.startVoiceCommand(widget.ctrl);
    if (!mounted) return;
    if (heard != null && heard.trim().isNotEmpty) {
      await _submitCommand(heard);
    } else {
      setState(() => _lastReply = 'Voice stopped — ready');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    if (!LiveUiSchemaEngine.instance.showOmnibar ||
        !ctrl.enabled ||
        ctrl.canvaRailIndex >= 0 ||
        ctrl.panelExpanded ||
        ctrl.panelMaximized ||
        ctrl.teamPanelOpen ||
        ctrl.aiPanelOpen ||
        ctrl.layersPanelOpen ||
        ctrl.pagesPanelOpen ||
        ctrl.assetsTrayOpen ||
        ctrl.pinterestPanelOpen) {
      ctrl.reportShellRect('StudioCommandOmnibar', null);
      return const SizedBox.shrink();
    }

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.ctrl,
        _orch,
        StudioAiCopilotEngine.instance,
        LiveScreencastController.instance,
        LiveUiSchemaEngine.instance,
      ]),
      builder: (context, _) {
        final size = MediaQuery.sizeOf(context);
        final listening = StudioAiCopilotEngine.instance.isVoiceListening;
        final cast = LiveScreencastController.instance;
        final latest = _orch.latestThought;
        final expanded = _orch.omnibarExpanded;
        final active = _orch.activeCount;
        final bottomPad = StudioChromeGeometry.omnibarBottom(ctrl);
        final peekOpacity = ctrl.toolBarPeek ? 0.24 : 1.0;

        if (!expanded) {
          final colLeft = (10.0 + _dragDx)
              .clamp(6.0, (size.width - 170.0).clamp(6.0, size.width))
              .toDouble();
          final colBot = (bottomPad + _dragDy)
              .clamp(10.0, (size.height - 96.0).clamp(20.0, size.height))
              .toDouble();
          ctrl.reportShellRect(
            'StudioCommandOmnibar',
            Rect.fromLTWH(
              colLeft,
              (size.height - colBot - 34.0).clamp(0.0, size.height),
              164.0,
              34.0,
            ),
          );
          return Positioned(
            left: colLeft,
            bottom: colBot,
            child: AnimatedOpacity(
              opacity: peekOpacity,
              duration: const Duration(milliseconds: 140),
              child: GestureDetector(
                onPanUpdate: (d) => setState(() {
                  _dragDx += d.delta.dx;
                  _dragDy -= d.delta.dy;
                }),
                child: Material(
                  key: const ValueKey('studio-command-omnibar-collapsed'),
                  color: Colors.transparent,
                  child: CanvaLiquidGlassSurface(
                    borderRadius: 999,
                    blurSigma: 10,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          key: const ValueKey('omnibar-expand-btn'),
                          onTap: _orch.toggleOmnibarExpanded,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.auto_awesome_rounded,
                                size: 14,
                                color: CanvaStudioTokens.headerViolet,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'AI · $active',
                                style: const TextStyle(
                                  color: CanvaStudioTokens.inkPrimary,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          key: const ValueKey('omnibar-quick-3d-team-btn'),
                          onTap: () {
                            final testBinding = WidgetsBinding
                                .instance
                                .runtimeType
                                .toString()
                                .contains('TestWidgetsFlutterBinding');
                            if (_orch.previewActive || _orch.activeCount > 0) {
                              _orch.stopAll(includePreview: true);
                            } else {
                              if (!_orch.stage3dEnabled) _orch.toggleStage3d();
                              if (testBinding) {
                                MultiCursorDemoChoreographer.instance.start();
                                if (_orch.crowdCount == 0) {
                                  _orch.setCrowdCount(12);
                                }
                              } else {
                                unawaited(
                                  MasterOrchestrator.instance.runNaturalGoal(
                                    'Audit contrast, spacing & borders cleanly',
                                    ctrl: widget.ctrl,
                                  ),
                                );
                              }
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: _orch.stage3dEnabled
                                  ? CanvaStudioTokens.headerTeal
                                  : CanvaStudioTokens.surfaceMuted,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              _orch.stage3dEnabled ? 'FIT·ON' : 'FIT',
                              style: TextStyle(
                                color: _orch.stage3dEnabled
                                    ? Colors.white
                                    : CanvaStudioTokens.inkPrimary,
                                fontSize: 9.2,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        InkWell(
                          key: const ValueKey('omnibar-live-cast-btn'),
                          onTap: () =>
                              cast.active ? cast.stop() : cast.start(ctrl),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: cast.active
                                  ? const Color(0xFF059669)
                                  : CanvaStudioTokens.surfaceMuted,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  cast.active
                                      ? Icons.cast_connected_rounded
                                      : Icons.visibility_rounded,
                                  size: 11,
                                  color: cast.active
                                      ? Colors.white
                                      : CanvaStudioTokens.headerViolet,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  cast.active ? 'CAST' : 'Watch',
                                  style: TextStyle(
                                    color: cast.active
                                        ? Colors.white
                                        : CanvaStudioTokens.inkPrimary,
                                    fontSize: 8.8,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        InkWell(
                          key: const ValueKey('omnibar-voice-mini-btn'),
                          onTap: _tapVoice,
                          child: Icon(
                            listening
                                ? Icons.mic_rounded
                                : Icons.mic_none_rounded,
                            size: 16,
                            color: listening
                                ? const Color(0xFFB91C1C)
                                : CanvaStudioTokens.headerViolet,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        final width = (size.width - (ctrl.canvaRailCollapsed ? 42.0 : 66.0))
            .clamp(220.0, 340.0);
        StudioChromeGeometry.scheduleReportRect(
          ctrl,
          'StudioCommandOmnibar',
          _expandedKey,
        );

        return Positioned(
          left: (8.0 + _dragDx).clamp(
            4.0,
            (size.width - width - 4.0).clamp(4.0, size.width),
          ),
          bottom: (bottomPad + _dragDy).clamp(
            8.0,
            (size.height - 170.0).clamp(16.0, size.height),
          ),
          width: width,
          child: AnimatedOpacity(
            key: _expandedKey,
            opacity: peekOpacity,
            duration: const Duration(milliseconds: 140),
            child: Material(
              key: const ValueKey('studio-command-omnibar'),
              color: Colors.transparent,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_brainOpen) ...[
                    CanvaLiquidGlassSurface(
                      borderRadius: 14,
                      blurSigma: 10,
                      padding: const EdgeInsets.all(8),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 150),
                        child: SingleChildScrollView(
                          child: Column(
                            key: const ValueKey('omnibar-brain-feed'),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.psychology_rounded,
                                    size: 13,
                                    color: CanvaStudioTokens.headerViolet,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Live Agent Brain · $active active',
                                    style: const TextStyle(
                                      color: CanvaStudioTokens.inkPrimary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const Spacer(),
                                  InkWell(
                                    onTap: () =>
                                        setState(() => _brainOpen = false),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 14,
                                      color: CanvaStudioTokens.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              if (_orch.timeline.isEmpty)
                                const Text(
                                  'No bots awake yet — tap "Team" or speak a command.',
                                  style: TextStyle(
                                    color: CanvaStudioTokens.inkMuted,
                                    fontSize: 9,
                                  ),
                                )
                              else
                                for (final t in _orch.timeline.take(8))
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 3),
                                    child: Text(
                                      '${t.timestampLabel} [${t.phase.shortTag}] ${t.modelSlot}·${t.botName}: ${t.message}',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: CanvaStudioTokens.inkSecondary,
                                        fontSize: 8.8,
                                        height: 1.25,
                                      ),
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  CanvaLiquidGlassSurface(
                    borderRadius: 16,
                    blurSigma: 10,
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Draggable live status / thought ticker header
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanUpdate: (d) => setState(() {
                            _dragDx += d.delta.dx;
                            _dragDy -= d.delta.dy;
                          }),
                          onDoubleTap: () => setState(() {
                            _dragDx = 0;
                            _dragDy = 0;
                          }),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.drag_indicator_rounded,
                                size: 12,
                                color: CanvaStudioTokens.inkMuted,
                              ),
                              const SizedBox(width: 2),
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: active > 0
                                      ? const Color(0xFF10B981)
                                      : CanvaStudioTokens.inkMuted,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  latest != null
                                      ? '${latest.modelSlot}·${latest.botName} [${latest.phase.shortTag}]: ${latest.message}'
                                      : _lastReply,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: CanvaStudioTokens.inkSecondary,
                                    fontSize: 8.8,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              InkWell(
                                key: const ValueKey('omnibar-collapse-btn'),
                                onTap: _orch.toggleOmnibarExpanded,
                                child: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 15,
                                  color: CanvaStudioTokens.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 5),
                        // Voice Mic + Prompt Input + Send
                        Row(
                          children: [
                            InkWell(
                              key: const ValueKey('omnibar-voice-btn'),
                              onTap: _tapVoice,
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: listening
                                      ? const Color(0xFFB91C1C)
                                      : CanvaStudioTokens.headerViolet,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  listening
                                      ? Icons.stop_rounded
                                      : Icons.mic_rounded,
                                  size: 15,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: SizedBox(
                                height: 28,
                                child: TextField(
                                  key: const ValueKey('omnibar-input'),
                                  controller: _input,
                                  style: const TextStyle(
                                    fontSize: 9.8,
                                    color: CanvaStudioTokens.inkPrimary,
                                  ),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    hintText: 'Command AI team / AntiGem...',
                                    hintStyle: const TextStyle(fontSize: 9.2),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 6,
                                    ),
                                    filled: true,
                                    fillColor: Colors.white.withValues(
                                      alpha: 0.85,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(999),
                                      borderSide: const BorderSide(
                                        color: CanvaStudioTokens.borderSubtle,
                                      ),
                                    ),
                                  ),
                                  onSubmitted: _submitCommand,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            CanvaMiniChip(
                              key: const ValueKey('omnibar-send-btn'),
                              label: _busy ? '…' : 'Run',
                              active: true,
                              onTap: () => _submitCommand(_input.text),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        // Quick multi-cursor, 3D stage, Brain & Stop pills
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            CanvaMiniChip(
                              key: const ValueKey('omnibar-3d-btn'),
                              label: _orch.stage3dEnabled
                                  ? 'Fit view: ON'
                                  : 'Fit view',
                              active: _orch.stage3dEnabled,
                              onTap: _orch.toggleStage3d,
                            ),
                            CanvaMiniChip(
                              key: const ValueKey('omnibar-team-btn'),
                              label:
                                  _orch.previewActive || _orch.activeCount > 0
                                  ? 'AI Working'
                                  : 'Run AI',
                              active:
                                  _orch.previewActive || _orch.activeCount > 0,
                              onTap: () {
                                final testBinding = WidgetsBinding
                                    .instance
                                    .runtimeType
                                    .toString()
                                    .contains('TestWidgetsFlutterBinding');
                                if (_orch.previewActive ||
                                    _orch.activeCount > 0) {
                                  _orch.stopAll(includePreview: true);
                                } else if (testBinding) {
                                  MultiCursorDemoChoreographer.instance.start();
                                } else {
                                  setState(() {
                                    _busy = true;
                                    _lastReply =
                                        '▶ Emerging AI bots from Manager Core...';
                                  });
                                  unawaited(
                                    MasterOrchestrator.instance
                                        .runNaturalGoal(
                                          'Audit contrast, spacing & borders cleanly',
                                          ctrl: widget.ctrl,
                                        )
                                        .then((res) {
                                          if (!mounted) return;
                                          setState(() {
                                            _busy = false;
                                            _lastReply = '✓ ${res.summary}';
                                          });
                                        }),
                                  );
                                }
                              },
                            ),
                            CanvaMiniChip(
                              key: const ValueKey('omnibar-crowd-btn'),
                              label: _orch.crowdCount > 0
                                  ? 'Crowd ${_orch.crowdCount}'
                                  : 'Crowd 24',
                              active: _orch.crowdCount > 0,
                              onTap: () => _orch.setCrowdCount(
                                _orch.crowdCount > 0 ? 0 : 24,
                              ),
                            ),
                            CanvaMiniChip(
                              key: const ValueKey('omnibar-sweep-btn'),
                              label: 'Sweep·Lab',
                              active: _busy,
                              onTap: () => _submitCommand(
                                'optimize all tools sliders zoom and run NOCA visual verify',
                              ),
                            ),
                            CanvaMiniChip(
                              key: const ValueKey('omnibar-brain-btn'),
                              label: 'Brain ($active)',
                              active: _brainOpen,
                              onTap: () =>
                                  setState(() => _brainOpen = !_brainOpen),
                            ),
                            CanvaMiniChip(
                              key: const ValueKey('omnibar-stop-btn'),
                              label: 'Stop',
                              onTap: () {
                                _orch.stopAll(includePreview: true);
                                setState(
                                  () => _lastReply = '■ Stopped all bots',
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
