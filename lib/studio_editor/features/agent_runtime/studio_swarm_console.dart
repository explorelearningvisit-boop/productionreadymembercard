import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../studio_ai_copilot.dart';
import '../../studio_controller.dart';
import '../canva_shell/canva_theme.dart';
import 'agent_live_runtime.dart';
import 'studio_crawler_swarm.dart';

/// Compact Liquid Glass **Ultra-Swarm Manager Console** embedded inside
/// `Apps & Stitch AI`. Connects to the local Termux Manager (`:8765/swarm/*`)
/// for the `1,032` dormant SQLite bot army, multi-account failover health,
/// and Ashwani taste-learning (`Like / Skip`) feedback — falling back seamlessly
/// to the on-device Dart 5-bot Crawler Swarm when the Termux bridge is idle.
class StudioSwarmConsoleCard extends StatefulWidget {
  const StudioSwarmConsoleCard({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<StudioSwarmConsoleCard> createState() => _StudioSwarmConsoleCardState();
}

class _StudioSwarmConsoleCardState extends State<StudioSwarmConsoleCard> {
  int _totalDormant = 1032;
  String _modeLabel = 'DORMANT · 0 RAM';
  String _statusLine = 'Ready — bots sleep until summoned';
  bool _busy = false;
  bool _bridgeLive = false;

  String get _baseUrl => StudioAiCopilotEngine.instance.termuxBridgeUrl
      .replaceAll(RegExp(r'/+$'), '');

  Future<void> _refreshStatus() async {
    try {
      final res = await http
          .get(Uri.parse('$_baseUrl/swarm/status'))
          .timeout(const Duration(seconds: 2));
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body) as Map<String, dynamic>;
        final r = d['resources'] as Map<String, dynamic>? ?? const {};
        if (!mounted) return;
        setState(() {
          _bridgeLive = true;
          _totalDormant = (d['dormant_bots'] as num?)?.toInt() ?? 1032;
          _modeLabel =
              '${r['mode'] ?? 'SAFE'} · RAM ${r['ram_avail_mb'] ?? '?'}MB';
          _statusLine =
              '$_totalDormant dormant · ${(d['provider_slots'] as List?)?.length ?? 7} failover slots';
        });
        return;
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _bridgeLive = false;
      _modeLabel = 'ON-DEVICE · 5 BOTS';
      _statusLine = 'Bridge idle (start_bridge.sh for 1,032 SQLite swarm)';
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
        ],
      ),
    );
  }
}
