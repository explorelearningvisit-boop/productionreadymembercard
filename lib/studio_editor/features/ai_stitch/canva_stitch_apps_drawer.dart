import 'package:flutter/material.dart';

import '../../studio_ai_copilot.dart';
import '../../studio_controller.dart';
import '../agent_runtime/agent_live_runtime.dart';
import '../agent_runtime/studio_crawler_swarm.dart';
import '../agent_runtime/studio_swarm_console.dart';
import '../multi_cursor_stage/ai_council_drawer.dart';
import '../multi_cursor_stage/multi_cursor_controls.dart';
import '../orchestrator/master_ecosystem_panel.dart';
import '../vision_screencast/screencast_vision_card.dart';
import '../canva_shell/canva_theme.dart';

/// Canva-style Apps & AI Studio drawer integrating Google Stitch AI Design,
/// Pinterest AI Extractor, Embedded Live Agent (`127.0.0.1:8766`), **5-Bot
/// Crawler Swarm**, Natural-Language Multi-Tool Command Runner, Voice & Collab.
class CanvaStitchAppsDrawer extends StatefulWidget {
  const CanvaStitchAppsDrawer({
    super.key,
    required this.ctrl,
    required this.onOpenHub,
  });

  final LayoutDebugController ctrl;
  final VoidCallback onOpenHub;

  @override
  State<CanvaStitchAppsDrawer> createState() => _CanvaStitchAppsDrawerState();
}

class _CanvaStitchAppsDrawerState extends State<CanvaStitchAppsDrawer> {
  final TextEditingController _cmdCtrl = TextEditingController();
  bool _crawling = false;
  bool _showDevPools = false;
  String? _crawlerSummary;
  List<StudioCrawlerReport> _botReports = const <StudioCrawlerReport>[];

  @override
  void dispose() {
    _cmdCtrl.dispose();
    super.dispose();
  }

  Future<void> _deployCrawlers() async {
    if (_crawling) return;
    setState(() {
      _crawling = true;
      _crawlerSummary = 'Deploying 5 live crawlers...';
    });
    final report = await StudioCrawlerSwarm.instance.runAllCrawlers(
      toolProbeRunner: AgentLiveRuntime.instance.runSelfTestAll,
    );
    if (!mounted) return;
    setState(() {
      _crawling = false;
      _botReports = StudioCrawlerSwarm.instance.lastReports.values.toList();
      _crawlerSummary =
          '${report['ok'] == true ? '✓' : '⚠'} ${report['pass']}/${report['totalBots']} bots PASS · ${report['warn']} warn · ${report['durationMs']}ms';
    });
  }

  Future<void> _runAgentCommand() async {
    final text = _cmdCtrl.text.trim();
    if (text.isEmpty || _crawling) return;
    setState(() {
      _crawling = true;
      _crawlerSummary = 'Orchestrating: "$text"...';
    });
    final res = await StudioCrawlerSwarm.instance.dispatchCommand(
      text,
      toolProbeRunner: AgentLiveRuntime.instance.runSelfTestAll,
    );
    if (!mounted) return;
    final acts = (res['actions'] as List? ?? const []).join(', ');
    setState(() {
      _crawling = false;
      _botReports = StudioCrawlerSwarm.instance.lastReports.values.toList();
      _crawlerSummary = '✓ Done → $acts';
      _cmdCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final agent = AgentLiveRuntime.instance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CanvaDrawerPrimaryCta(
          key: const ValueKey('canva-pinterest-rebuilder-btn'),
          label: 'Pinterest AI Rebuilder',
          icon: Icons.auto_fix_high_rounded,
          onTap: ctrl.togglePinterestPanel,
        ),
        const SizedBox(height: 6),
        Container(
          key: const ValueKey('canva-agent-runtime-card'),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: CanvaStudioTokens.surfaceSoft,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: CanvaStudioTokens.headerTeal.withValues(alpha: 0.72),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    agent.isRunning ? Icons.hub_rounded : Icons.sensors_rounded,
                    size: 14,
                    color: CanvaStudioTokens.headerTeal,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        agent.isRunning
                            ? 'Crawler Swarm :8766 ON'
                            : 'Crawler Swarm (5 Bots)',
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(
                          color: CanvaStudioTokens.inkPrimary,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_crawlerSummary != null) ...[
                const SizedBox(height: 3),
                Text(
                  _crawlerSummary!,
                  key: const ValueKey('canva-agent-selftest-result'),
                  style: const TextStyle(
                    color: Color(0xFF059669),
                    fontSize: 9.0,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
              if (_botReports.isNotEmpty) ...[
                const SizedBox(height: 4),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final b in _botReports)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: b.status == 'PASS'
                              ? const Color(0x1E10B981)
                              : b.status == 'WARN'
                              ? const Color(0x26F59E0B)
                              : const Color(0x26EF4444),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: b.status == 'PASS'
                                ? const Color(0xFF10B981)
                                : b.status == 'WARN'
                                ? const Color(0xFFF59E0B)
                                : const Color(0xFFEF4444),
                            width: 0.7,
                          ),
                        ),
                        child: Text(
                          '${b.botId.toUpperCase()}: ${b.status}',
                          style: TextStyle(
                            fontSize: 8.2,
                            fontWeight: FontWeight.w800,
                            color: b.status == 'PASS'
                                ? const Color(0xFF047857)
                                : b.status == 'WARN'
                                ? const Color(0xFFB45309)
                                : const Color(0xFFB91C1C),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 5),
              CanvaDrawerPrimaryCta(
                key: const ValueKey('canva-agent-selftest-btn'),
                label: _crawling
                    ? 'Crawlers Working...'
                    : 'Deploy 5 Swarm Bots',
                icon: Icons.radar_rounded,
                gradient: false,
                onTap: _deployCrawlers,
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 28,
                      child: TextField(
                        key: const ValueKey('canva-agent-cmd-input'),
                        controller: _cmdCtrl,
                        style: const TextStyle(
                          fontSize: 9.5,
                          color: CanvaStudioTokens.inkPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Cmd: "PassFrame red glass" / "extract"',
                          hintStyle: const TextStyle(
                            fontSize: 8.8,
                            color: CanvaStudioTokens.inkSecondary,
                          ),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.85),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(7),
                            borderSide: const BorderSide(
                              color: CanvaStudioTokens.borderSubtle,
                            ),
                          ),
                        ),
                        onSubmitted: (_) => _runAgentCommand(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  CanvaMiniChip(
                    key: const ValueKey('canva-agent-cmd-send-btn'),
                    label: 'Run',
                    active: true,
                    onTap: _runAgentCommand,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        ScreencastVisionCard(ctrl: ctrl),
        const SizedBox(height: 6),
        StudioSwarmConsoleCard(ctrl: ctrl),
        const SizedBox(height: 6),
        CanvaDrawerPrimaryCta(
          key: const ValueKey('canva-dev-pools-toggle-btn'),
          label: _showDevPools
              ? 'Hide Agent Pools & Council ▴'
              : 'Agent Pools & AI Council ▸',
          icon: Icons.tune_rounded,
          gradient: false,
          onTap: () => setState(() => _showDevPools = !_showDevPools),
        ),
        if (_showDevPools) ...[
          const SizedBox(height: 6),
          MasterEcosystemPanel(ctrl: ctrl),
          const SizedBox(height: 6),
          const MultiCursorControlCard(),
          const SizedBox(height: 6),
          const AiCouncilDrawerCard(),
        ],
        const SizedBox(height: 6),
        Container(
          key: const ValueKey('canva-stitch-bridge-card'),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: CanvaStudioTokens.surfaceSoft,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: CanvaStudioTokens.headerViolet.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.design_services_rounded,
                    size: 14,
                    color: CanvaStudioTokens.headerViolet,
                  ),
                  SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Google Stitch × Canva AI',
                      style: TextStyle(
                        color: CanvaStudioTokens.inkPrimary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              const Text(
                'Generate screens/tokens via Stitch MCP and apply live onto Studio canvas.',
                style: TextStyle(
                  color: CanvaStudioTokens.inkSecondary,
                  fontSize: 9.0,
                ),
              ),
              const SizedBox(height: 6),
              CanvaDrawerPrimaryCta(
                label: 'Open Stitch & Pro Hub',
                icon: Icons.hub_rounded,
                onTap: widget.onOpenHub,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        CanvaDrawerPrimaryCta(
          label: 'AntiGem AI Copilot ✨',
          icon: Icons.auto_awesome_rounded,
          onTap: ctrl.toggleAiPanel,
        ),
        const SizedBox(height: 6),
        CanvaDrawerPrimaryCta(
          label: 'Voice AI Command 🎙️',
          icon: Icons.mic_rounded,
          gradient: false,
          onTap: () {
            ctrl.openAiPanel();
            StudioAiCopilotEngine.instance.startVoiceCommand(ctrl);
          },
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            CanvaMiniChip(label: 'Pro Studio', onTap: ctrl.toggleProToolsPanel),
            CanvaMiniChip(label: '</> Codegen', onTap: ctrl.toggleCodePanel),
            CanvaMiniChip(
              label: 'Features Lab',
              onTap: ctrl.toggleFeaturesPanel,
            ),
            CanvaMiniChip(label: 'Team Collab', onTap: ctrl.toggleTeamPanel),
          ],
        ),
      ],
    );
  }
}
