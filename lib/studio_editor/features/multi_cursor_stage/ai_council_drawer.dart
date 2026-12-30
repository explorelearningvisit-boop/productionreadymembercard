import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../agent_runtime/menu_friction_tracker.dart';
import '../canva_shell/canva_theme.dart';
import 'multi_cursor_demo_choreographer.dart';
import 'multi_cursor_orchestrator.dart';

/// In-app **AI Council & Persistent ChatGPT (`gpt-6-luna`) Boss Drawer**.
///
/// Connects directly over loopback to the local Termux Bridge (`:8765`) so the
/// owner can switch Head (`ChatGPT Luna`, `AGY`, `OpenCode`, `Claude`), monitor
/// the active persistent drawer `thread_id`, inspect quota fallback readiness,
/// trigger live value audits (`:8766`), and watch live two-way replies without
/// blocking the Studio canvas.
class AiCouncilDrawerCard extends StatefulWidget {
  const AiCouncilDrawerCard({
    super.key,
    this.bridgeUrl = 'http://127.0.0.1:8765',
  });

  final String bridgeUrl;

  @override
  State<AiCouncilDrawerCard> createState() => _AiCouncilDrawerCardState();
}

class _AiCouncilDrawerCardState extends State<AiCouncilDrawerCard> {
  final TextEditingController _goalCtrl = TextEditingController();
  String _head = 'codex';
  bool _busy = false;
  bool _bridgeOnline = false;
  String _statusLine = 'Tap Refresh to sync persistent Luna thread (:8765)';
  String _threadLabel = 'No active thread yet';
  List<Map<String, dynamic>> _messages = const [];

  @override
  void initState() {
    super.initState();
    _refreshStatus();
  }

  @override
  void dispose() {
    _goalCtrl.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>?> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
    try {
      final uri = Uri.parse('${widget.bridgeUrl}$path');
      final req = await client
          .openUrl(method, uri)
          .timeout(const Duration(seconds: 2));
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode(body));
      }
      final resp = await req.close().timeout(const Duration(seconds: 4));
      final raw = await resp
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 3));
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _refreshStatus() async {
    final res = await _request('GET', '/swarm/council/status');
    if (!mounted) return;
    if (res == null) {
      setState(() {
        _bridgeOnline = false;
        _statusLine = 'Bridge :8765 offline (start in Termux for Luna sync)';
      });
      return;
    }
    final threads = (res['threads'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
    final active = threads.cast<Map<String, dynamic>?>().firstWhere(
      (t) => t?['state'] == 'active',
      orElse: () => threads.isNotEmpty ? threads.first : null,
    );
    final msgs = (res['messages'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
    setState(() {
      _bridgeOnline = true;
      _messages = msgs.reversed.take(6).toList();
      if (active != null) {
        final tid = (active['thread_id'] ?? '').toString();
        final shortTid = tid.length > 8 ? tid.substring(0, 8) : tid;
        final turns = active['turns'] ?? 0;
        final tok = active['input_tokens'] ?? 0;
        final model = active['model'] ?? 'gpt-6-luna';
        _threadLabel = '$model · $shortTid · T$turns · ${tok}t';
      } else {
        _threadLabel = 'Ready · Persistent thread starts on 1st send';
      }
      _statusLine =
          'Bridge :8765 online · Fallback: AGY → Luna → OpenCode → 0-Tok';
    });
  }

  Future<void> _forwardToLuna({bool newChat = false}) async {
    final text = _goalCtrl.text.trim();
    if (text.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _statusLine = newChat
          ? 'Rolling over context & starting new Luna thread...'
          : 'Forwarding directly to persistent gpt-6-luna thread...';
    });
    final res = await _request(
      'POST',
      '/swarm/boss/forward',
      body: {'prompt': text, 'model': 'gpt-6-luna', 'new_chat': newChat},
    );
    if (!mounted) return;
    if (res == null) {
      setState(() {
        _busy = false;
        _bridgeOnline = false;
        _statusLine = 'Bridge :8765 unreachable — run studio_bridge_server.py';
      });
      return;
    }
    _goalCtrl.clear();
    setState(() {
      _busy = false;
      _bridgeOnline = true;
      final reply = (res['reply'] ?? '').toString();
      _statusLine = res['ok'] == true
          ? '✓ Luna (${res['duration_ms']}ms): ${reply.replaceAll('\n', ' ')}'
          : '⚠ ${res['status'] ?? 'error'}';
    });
    await _refreshStatus();
  }

  Future<void> _runTwoWayCouncil() async {
    final text = _goalCtrl.text.trim();
    if (text.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _statusLine = 'Starting 2-way Council (HEAD: $_head)...';
    });
    final res = await _request(
      'POST',
      '/swarm/council/start',
      body: {
        'goal': text,
        'head': _head,
        'workers': const ['agy', 'opencode', 'local'],
        'max_rounds': 3,
        'live': true,
      },
    );
    if (!mounted) return;
    if (res != null) _goalCtrl.clear();
    setState(() {
      _busy = false;
      _statusLine = res == null
          ? 'Bridge :8765 unreachable'
          : '✓ 2-Way Council active (HEAD: $_head) — watching live bots';
    });
  }

  Future<void> _wake3dAndAudit() async {
    final orch = MultiCursorOrchestrator.instance;
    if (!orch.stage3dEnabled) orch.toggleStage3d();
    MultiCursorDemoChoreographer.instance.start();
    if (orch.crowdCount == 0) orch.setCrowdCount(12);
    final res = await _request(
      'POST',
      '/swarm/value-audit',
      body: {'delay': 0.3},
    );
    if (!mounted) return;
    setState(() {
      _statusLine = res != null
          ? '✓ Side Workspace + Team + Crowd 12 + Value Audit running'
          : '✓ Side Workspace + Team + Crowd 12 live locally (bridge offline)';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('ai-council-drawer-card'),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: CanvaStudioTokens.surfaceSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              (_bridgeOnline
                      ? CanvaStudioTokens.headerTeal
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
                Icons.forum_rounded,
                size: 14,
                color: _bridgeOnline
                    ? CanvaStudioTokens.headerTeal
                    : CanvaStudioTokens.headerViolet,
              ),
              const SizedBox(width: 5),
              const Expanded(
                child: Text(
                  'AI Council · Persistent ChatGPT Luna',
                  style: TextStyle(
                    color: CanvaStudioTokens.inkPrimary,
                    fontSize: 10.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              InkWell(
                key: const ValueKey('council-refresh-btn'),
                onTap: _refreshStatus,
                child: const Icon(
                  Icons.refresh_rounded,
                  size: 14,
                  color: CanvaStudioTokens.inkSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            _threadLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: CanvaStudioTokens.headerTeal,
              fontSize: 8.6,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final h in const [
                ('codex', 'Head: Luna'),
                ('agy', 'Head: AGY'),
                ('opencode', 'Head: OpenCode'),
                ('claude', 'Head: Claude'),
              ])
                CanvaMiniChip(
                  key: ValueKey('council-head-${h.$1}'),
                  label: h.$2,
                  active: _head == h.$1,
                  onTap: () => setState(() => _head = h.$1),
                ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 30,
                  child: TextField(
                    key: const ValueKey('council-goal-input'),
                    controller: _goalCtrl,
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: CanvaStudioTokens.inkPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Goal / Hindi prompt straight to Luna...',
                      hintStyle: const TextStyle(
                        fontSize: 8.6,
                        color: CanvaStudioTokens.inkSecondary,
                      ),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.92),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(
                          color: CanvaStudioTokens.borderSubtle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              CanvaMiniChip(
                key: const ValueKey('council-forward-luna-btn'),
                label: _busy ? 'Working...' : 'Send → Luna',
                active: true,
                onTap: () => _forwardToLuna(),
              ),
              CanvaMiniChip(
                key: const ValueKey('council-start-loop-btn'),
                label: '2-Way Loop',
                onTap: _runTwoWayCouncil,
              ),
              CanvaMiniChip(
                key: const ValueKey('council-wake-audit-btn'),
                label: '3D+Team+Audit',
                onTap: _wake3dAndAudit,
              ),
              CanvaMiniChip(
                key: const ValueKey('council-new-chat-btn'),
                label: 'Rollover Chat',
                onTap: () => _forwardToLuna(newChat: true),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _statusLine,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: CanvaStudioTokens.inkSecondary,
              fontSize: 8.6,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (_messages.isNotEmpty) ...[
            const SizedBox(height: 4),
            for (final m in _messages.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  'R${m['round_no']} ${m['speaker']}(${m['status']}): ${(m['content'] ?? '').toString().replaceAll('\n', ' ')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: CanvaStudioTokens.inkPrimary,
                    fontSize: 8.4,
                  ),
                ),
              ),
          ],
          ListenableBuilder(
            listenable: MenuFrictionTracker.instance,
            builder: (_, _) {
              final recs = MenuFrictionTracker.instance.recommendations;
              if (recs.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final rec in recs.take(2))
                      CanvaMiniChip(
                        key: ValueKey('friction-pin-${rec.targetId}'),
                        label: 'Pin ${rec.targetId} (${rec.maxHops} hops)',
                        onTap: () => MenuFrictionTracker.instance.pinByOwner(
                          rec.targetId,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
