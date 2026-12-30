import 'package:flutter/material.dart';

import '../../studio_ai_copilot.dart';
import '../../studio_controller.dart';
import '../agent_runtime/agent_live_runtime.dart';
import '../canva_shell/canva_theme.dart';

/// Canva-style Apps & AI Studio drawer integrating Google Stitch AI Design,
/// Pinterest AI Extractor, Embedded Live Agent (`127.0.0.1:8766`) self-test,
/// AntiGem Copilot, Voice Command, Codegen, Pro Suite & Team Collab.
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
  bool _testing = false;
  String? _testSummary;

  Future<void> _runLiveSelfTest() async {
    if (_testing) return;
    setState(() {
      _testing = true;
      _testSummary = 'Probing all Studio tools & sliders...';
    });
    final report = await AgentLiveRuntime.instance.runSelfTestAll();
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testSummary =
          '${report['ok'] == true ? '✓' : '⚠'} ${report['passed']}/${report['total']} tools OK · ${report['newFlutterErrors']} err · ${report['durationMs']}ms';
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
          label: 'Pinterest AI Extractor & Rebuilder',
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
              color: CanvaStudioTokens.headerTeal.withValues(alpha: 0.65),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    agent.isRunning
                        ? Icons.memory_rounded
                        : Icons.sensors_rounded,
                    size: 14,
                    color: CanvaStudioTokens.headerTeal,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      agent.isRunning
                          ? 'Embedded AI Agent · :8766 ON'
                          : 'Embedded AI Agent · 1-dp Control',
                      style: const TextStyle(
                        color: CanvaStudioTokens.inkPrimary,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              if (_testSummary != null) ...[
                const SizedBox(height: 3),
                Text(
                  _testSummary!,
                  key: const ValueKey('canva-agent-selftest-result'),
                  style: const TextStyle(
                    color: Color(0xFF059669),
                    fontSize: 9.0,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
              const SizedBox(height: 5),
              CanvaDrawerPrimaryCta(
                key: const ValueKey('canva-agent-selftest-btn'),
                label: _testing
                    ? 'Running Self-Test...'
                    : 'Run All-Tools Self-Test',
                icon: Icons.verified_rounded,
                gradient: false,
                onTap: _runLiveSelfTest,
              ),
            ],
          ),
        ),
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
