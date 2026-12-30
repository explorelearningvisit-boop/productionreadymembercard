import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../studio_ai_copilot.dart';
import '../../studio_bridge_lint.dart';
import '../../studio_controller.dart';
import '../canva_shell/canva_theme.dart';
import '../orchestrator/goal_task_decomposer.dart';

/// In-App Autonomous Design Research & RAG Compatibility Panel (ChatGPT §6).
/// Probes public authorized patterns -> maps compatible Studio features -> drafts
/// awaiting-approval spec via `:8765/ecosystem/research` or offline fallback.
class DesignResearchPanel extends StatefulWidget {
  const DesignResearchPanel({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<DesignResearchPanel> createState() => _DesignResearchPanelState();
}

class _DesignResearchPanelState extends State<DesignResearchPanel> {
  final TextEditingController _topicCtrl = TextEditingController(
    text: 'Liquid glass frosted card shell',
  );
  bool _running = false;
  String _resultSummary =
      'Enter a feature pattern to check Studio compatibility & blueprint draft.';
  List<String> _discoveredTools = const <String>[];
  String _statusBadge = 'IDLE';

  @override
  void dispose() {
    _topicCtrl.dispose();
    super.dispose();
  }

  Future<void> _runResearch() async {
    final topic = _topicCtrl.text.trim();
    if (_running || topic.isEmpty) return;
    setState(() {
      _running = true;
      _statusBadge = 'RESEARCHING';
      _resultSummary = 'Analyzing compatibility & searching SQLite index...';
    });

    final featureName = topic
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final safeName = featureName.length >= 3 ? featureName : 'custom_feature';

    try {
      final baseUrl = StudioAiCopilotEngine.instance.termuxBridgeUrl;
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 3);
      final req = await client.postUrl(
        Uri.parse('$baseUrl/ecosystem/research'),
      );
      req.headers.contentType = ContentType.json;
      final body = jsonEncode(<String, dynamic>{
        'featureName': safeName,
        'domain': 'flutter.dev',
        'referenceTitle': topic,
        'summary': 'Research & compatibility map for $topic',
        'license': 'MIT',
      });
      req.contentLength = utf8.encode(body).length;
      req.write(body);
      final resp = await req.close().timeout(const Duration(seconds: 6));
      final raw = await utf8.decoder.bind(resp).join();
      client.close(force: true);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      if (!mounted) return;
      if (decoded['ok'] == true) {
        final tools = (decoded['discoveredTools'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(growable: false);
        setState(() {
          _running = false;
          _statusBadge = (decoded['status'] ?? 'AWAITING_OWNER_APPROVAL')
              .toString();
          _discoveredTools = tools;
          _resultSummary =
              'Bridge Spec Ready · FTS hits=${decoded['ftsMatches'] ?? 0} · Compat=${(decoded['reverseFeatureMap'] as Map?)?['studioCompatibility'] ?? 'high'}';
        });
        return;
      }
    } catch (_) {
      // Offline / bridge stopped -> local deterministic research summary
    }

    final tasks = GoalTaskDecomposer.decompose(topic, ctrl: widget.ctrl);
    final lint = StudioLintEngine.audit(widget.ctrl);
    if (!mounted) return;
    setState(() {
      _running = false;
      _statusBadge = 'LOCAL_DRAFT';
      _discoveredTools = const ['StudioBridgeEngine', 'MasterOrchestrator'];
      _resultSummary =
          'Offline Spec: ${tasks.length} steps planned for "$safeName" (Studio lint=${lint.score})';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('design-research-panel'),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: CanvaStudioTokens.surfaceSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CanvaStudioTokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.travel_explore_rounded,
                size: 13,
                color: CanvaStudioTokens.headerViolet,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Design Research · $_statusBadge',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: CanvaStudioTokens.inkPrimary,
                    fontSize: 9.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 28,
                  child: TextField(
                    key: const ValueKey('research-topic-input'),
                    controller: _topicCtrl,
                    style: const TextStyle(
                      fontSize: 9.0,
                      color: CanvaStudioTokens.inkPrimary,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'UI feature or pattern...',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: CanvaStudioTokens.borderSubtle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              CanvaMiniChip(
                key: const ValueKey('research-run-btn'),
                label: _running ? '...' : 'Research',
                active: true,
                onTap: _runResearch,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _resultSummary,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: CanvaStudioTokens.inkSecondary,
              fontSize: 8.2,
            ),
          ),
          if (_discoveredTools.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              'Tools: ${_discoveredTools.join(", ")}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: CanvaStudioTokens.headerTeal,
                fontSize: 7.9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
