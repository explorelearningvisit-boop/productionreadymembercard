import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../studio_ai_copilot.dart';
import '../../studio_controller.dart';
import '../canva_shell/canva_theme.dart';
import '../multi_cursor_stage/multi_cursor_event_bridge.dart';
import 'agent_live_runtime.dart';
import 'studio_crawler_swarm.dart';

/// Compact Liquid Glass **Ultra-Swarm Command Center** (`282 BADGYM`) inside
/// `Apps & Stitch AI`. Unifies Phases 1–5 against `:8765`:
/// - `1,032` dormant SQLite bot army + RAM/disk ResourceGuard
/// - Live multi-CLI adapter health pills (`agy`, `claude`, `codex`, `opencode`, `colab`, `0-tok`)
/// - Opt-in Pinterest Companion scan (`GET /pinterest-companion`) + `Like / Skip` taste learning
/// - Failover Dispatcher (`POST /swarm/dispatch`, safe dry-run default)
/// - License-checked SkillScout Blueprint Forge (`POST /blueprint/draft`)
/// Falls back cleanly to the on-device Dart 5-bot Crawler Swarm when `:8765` is idle.
class StudioSwarmConsoleCard extends StatefulWidget {
  const StudioSwarmConsoleCard({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<StudioSwarmConsoleCard> createState() => _StudioSwarmConsoleCardState();
}

class _StudioSwarmConsoleCardState extends State<StudioSwarmConsoleCard> {
  final TextEditingController _dispatchCtrl = TextEditingController();
  int _totalDormant = 1032;
  String _modeLabel = 'DORMANT · 0 RAM';
  String _statusLine = 'Ready — bots sleep until summoned';
  bool _busy = false;
  bool _bridgeLive = false;
  bool _liveDispatch = false;
  List<Map<String, dynamic>> _adapters = const [];

  String get _baseUrl => StudioAiCopilotEngine.instance.termuxBridgeUrl
      .replaceAll(RegExp(r'/+$'), '');

  @override
  void initState() {
    super.initState();
    unawaited(_refreshStatus());
  }

  @override
  void dispose() {
    _dispatchCtrl.dispose();
    super.dispose();
  }

  String _shortAdapterLabel(String slotId, String binary) {
    return switch (slotId) {
      'antigem_slot_1' => 'agy',
      'antigem_slot_2' => 'claude',
      'antigem_slot_3' => 'codex',
      'opencode_pool' => 'opencode',
      'openrouter_pool' => 'router',
      'colab_gpu' => 'colab',
      'local_zero_token' => '0-tok',
      _ => binary,
    };
  }

  Future<void> _refreshStatus() async {
    try {
      final res = await http
          .get(Uri.parse('$_baseUrl/swarm/status'))
          .timeout(const Duration(seconds: 2));
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body) as Map<String, dynamic>;
        final r = d['resources'] as Map<String, dynamic>? ?? const {};
        List<Map<String, dynamic>> adapters = _adapters;
        try {
          final ar = await http
              .get(Uri.parse('$_baseUrl/swarm/adapters'))
              .timeout(const Duration(seconds: 2));
          if (ar.statusCode == 200) {
            final ad = jsonDecode(ar.body) as Map<String, dynamic>;
            adapters = (ad['adapters'] as List? ?? const [])
                .whereType<Map<String, dynamic>>()
                .toList();
          }
        } catch (_) {}
        if (!mounted) return;
        final readyCount = adapters.where((a) => a['ready'] == true).length;
        setState(() {
          _bridgeLive = true;
          _adapters = adapters;
          _totalDormant = (d['dormant_bots'] as num?)?.toInt() ?? 1032;
          _modeLabel =
              '${r['mode'] ?? 'SAFE'} · RAM ${r['ram_avail_mb'] ?? '?'}MB · Disk ${r['disk_free_gb'] ?? '?'}GB';
          _statusLine =
              '$_totalDormant dormant · $readyCount/${adapters.isEmpty ? 7 : adapters.length} CLIs ready';
        });
        return;
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _bridgeLive = false;
      _modeLabel = 'ON-DEVICE · 5 BOTS';
      _statusLine = 'Bridge idle (start :8765 for 1,032 SQLite swarm)';
    });
  }

  Future<void> _wakeSwarm(String goal) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _statusLine = 'Waking Manager for "$goal"...';
    });
    try {
      final res = await http
          .post(
            Uri.parse('$_baseUrl/swarm/wake'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(<String, dynamic>{'goal': goal}),
          )
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body) as Map<String, dynamic>;
        final reports = d['reports'] as List? ?? const [];
        if (reports.isNotEmpty) {
          MultiCursorEventBridge.visualizeSwarmWakeReports(reports);
        }
        if (!mounted) return;
        setState(() {
          _bridgeLive = true;
          _busy = false;
          _statusLine =
              '✓ Woke & slept ${d['bots_woken_and_slept']} bots in ${d['duration_ms']}ms';
        });
        return;
      }
    } catch (_) {}

    final local = await StudioCrawlerSwarm.instance.dispatchCommand(
      goal,
      toolProbeRunner: AgentLiveRuntime.instance.runSelfTestAll,
    );
    if (!mounted) return;
    final acts = (local['actions'] as List? ?? const []).join(', ');
    setState(() {
      _busy = false;
      _statusLine = '✓ Local swarm: $acts';
    });
  }

  Future<void> _scanPins() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _statusLine = 'Scanning opt-in Pinterest & vault folders...';
    });
    try {
      final res = await http
          .get(Uri.parse('$_baseUrl/pinterest-companion'))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body) as Map<String, dynamic>;
        final items = d['items'] as List? ?? const [];
        final first = items.isNotEmpty
            ? (items.first as Map<String, dynamic>)
            : null;
        if (!mounted) return;
        setState(() {
          _bridgeLive = true;
          _busy = false;
          _statusLine =
              '✓ Pins: ${d['unique_assets']} unique · ${d['duplicates_skipped']} dupes\n${first?['prompt_hi'] ?? 'Vault ready'}';
        });
        return;
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _busy = false;
      _statusLine = 'Bridge idle — start :8765 to scan Pinterest inbox';
    });
  }

  Future<void> _dispatchGoal() async {
    final goal = _dispatchCtrl.text.trim();
    if (goal.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _statusLine = _liveDispatch
          ? 'Dispatching live failover: "$goal"...'
          : 'Dry-run routing: "$goal"...';
    });
    try {
      final res = await http
          .post(
            Uri.parse('$_baseUrl/swarm/dispatch'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(<String, dynamic>{
              'goal': goal,
              'cap': 'code',
              'live': _liveDispatch,
            }),
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body) as Map<String, dynamic>;
        if (!mounted) return;
        setState(() {
          _bridgeLive = true;
          _busy = false;
          final handoffs = (d['handoffs'] as List? ?? const []).length;
          _statusLine =
              '✓ ${d['provider_used']} (${d['live'] == true ? 'LIVE' : 'dry-run'}, $handoffs handoffs)';
        });
        return;
      }
    } catch (_) {}
    final local = await StudioCrawlerSwarm.instance.dispatchCommand(
      goal,
      toolProbeRunner: AgentLiveRuntime.instance.runSelfTestAll,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _statusLine =
          '✓ Local fallback: ${(local['actions'] as List? ?? const []).join(', ')}';
    });
  }

  Future<void> _draftBlueprintCheck() async {
    if (_busy) return;
    final rawName = (widget.ctrl.selectedId ?? 'glass_card')
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final name = rawName.length < 3 ? 'glass_card' : rawName;
    setState(() => _busy = true);
    try {
      final res = await http
          .post(
            Uri.parse('$_baseUrl/blueprint/draft'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(<String, dynamic>{
              'name': name,
              'license': 'MIT',
              'source': 'badgym-studio',
              'summary': 'Modular Flutter enhancement for $name',
            }),
          )
          .timeout(const Duration(seconds: 4));
      final d = jsonDecode(res.body) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _bridgeLive = true;
        _busy = false;
        _statusLine = d['ok'] == true
            ? '✓ Draft: ${d['target_dir']}'
            : '✗ ${d['error']}';
      });
      return;
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _busy = false;
      _statusLine = 'Bridge idle — start :8765 for Blueprint Forge';
    });
  }

  Future<void> _sendTaste(String action) async {
    final tag = widget.ctrl.effectiveDesignTheme.name.toLowerCase().replaceAll(
      ' ',
      '_',
    );
    try {
      final res = await http
          .post(
            Uri.parse('$_baseUrl/swarm/taste'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(<String, dynamic>{
              'itemRef': widget.ctrl.selectedId ?? 'dashboard',
              'action': action,
              'tags': <String>['liquid_glass', tag],
            }),
          )
          .timeout(const Duration(seconds: 2));
      if (res.statusCode == 200 && mounted) {
        setState(() => _statusLine = '✓ Taste saved ($action: $tag)');
        return;
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() => _statusLine = 'Noted locally ($action: $tag)');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('studio-swarm-console-card'),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: CanvaStudioTokens.surfaceSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color:
              (_bridgeLive
                      ? const Color(0xFF10B981)
                      : CanvaStudioTokens.headerViolet)
                  .withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _bridgeLive
                    ? Icons.auto_awesome_rounded
                    : Icons.bedtime_rounded,
                size: 13,
                color: _bridgeLive
                    ? const Color(0xFF059669)
                    : CanvaStudioTokens.headerViolet,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Swarm Manager · $_totalDormant Bots',
                  style: const TextStyle(
                    color: CanvaStudioTokens.inkPrimary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              InkWell(
                key: const ValueKey('swarm-refresh-btn'),
                onTap: _refreshStatus,
                child: const Icon(
                  Icons.refresh_rounded,
                  size: 14,
                  color: CanvaStudioTokens.inkSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '$_modeLabel\n$_statusLine',
            key: const ValueKey('swarm-status-line'),
            style: const TextStyle(
              color: CanvaStudioTokens.inkSecondary,
              fontSize: 8.6,
              height: 1.25,
            ),
          ),
          if (_adapters.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              key: const ValueKey('swarm-adapters-strip'),
              spacing: 3,
              runSpacing: 3,
              children: [
                for (final a in _adapters)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: a['ready'] == true
                          ? const Color(0xFF10B981).withValues(alpha: 0.16)
                          : const Color(0xFF94A3B8).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${a['ready'] == true ? '●' : '○'} ${_shortAdapterLabel(a['slot_id']?.toString() ?? '', a['binary']?.toString() ?? '')}',
                      style: TextStyle(
                        fontSize: 7.8,
                        fontWeight: FontWeight.w700,
                        color: a['ready'] == true
                            ? const Color(0xFF047857)
                            : CanvaStudioTokens.inkSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 5),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              CanvaMiniChip(
                key: const ValueKey('swarm-wake-pinterest-btn'),
                label: 'Wake Pin DAG',
                active: _busy,
                onTap: () => _wakeSwarm('Pinterest Liquid Glass extract'),
              ),
              CanvaMiniChip(
                key: const ValueKey('swarm-wake-audit-btn'),
                label: 'Audit All',
                onTap: () => _wakeSwarm('audit layout asset style tools'),
              ),
              CanvaMiniChip(
                key: const ValueKey('swarm-scan-pins-btn'),
                label: 'Scan Pins',
                onTap: _scanPins,
              ),
              CanvaMiniChip(
                key: const ValueKey('swarm-blueprint-btn'),
                label: 'Blueprint',
                onTap: _draftBlueprintCheck,
              ),
              CanvaMiniChip(
                key: const ValueKey('swarm-taste-like-btn'),
                label: '👍 Like',
                onTap: () => _sendTaste('apply'),
              ),
              CanvaMiniChip(
                key: const ValueKey('swarm-taste-skip-btn'),
                label: '👎 Skip',
                onTap: () => _sendTaste('skip'),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 26,
                  child: TextField(
                    key: const ValueKey('swarm-dispatch-input'),
                    controller: _dispatchCtrl,
                    style: const TextStyle(
                      fontSize: 9,
                      color: CanvaStudioTokens.inkPrimary,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'Goal dispatch (e.g. contrast fix)...',
                      hintStyle: const TextStyle(fontSize: 8.5),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 5,
                      ),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.72),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(7),
                        borderSide: BorderSide(
                          color: CanvaStudioTokens.headerViolet.withValues(
                            alpha: 0.35,
                          ),
                        ),
                      ),
                    ),
                    onSubmitted: (_) => _dispatchGoal(),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              CanvaMiniChip(
                key: const ValueKey('swarm-dispatch-live-toggle'),
                label: _liveDispatch ? 'LIVE' : 'Dry',
                active: _liveDispatch,
                onTap: () => setState(() => _liveDispatch = !_liveDispatch),
              ),
              const SizedBox(width: 3),
              CanvaMiniChip(
                key: const ValueKey('swarm-dispatch-btn'),
                label: 'Go',
                active: _busy,
                onTap: _dispatchGoal,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
