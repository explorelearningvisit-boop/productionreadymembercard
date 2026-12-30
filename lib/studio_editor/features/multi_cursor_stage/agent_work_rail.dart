import 'package:flutter/material.dart';

import 'multi_cursor_models.dart';
import 'multi_cursor_orchestrator.dart';

/// Compact left-side roster for the agents whose work is visible on the stage.
/// The task itself stays beside each pointer so identity and intent travel
/// together instead of becoming detached status cards.
class AgentWorkRail extends StatelessWidget {
  const AgentWorkRail({super.key, required this.orchestrator});

  final MultiCursorOrchestrator orchestrator;

  @override
  Widget build(BuildContext context) {
    final agents = orchestrator.activeCursors
        .where((agent) => agent.phase != AgentCursorPhase.parked)
        .take(6)
        .toList(growable: false);
    if (agents.isEmpty) return const SizedBox.shrink();

    return Semantics(
      label: 'AI agent work rail, ${agents.length} active agents',
      child: Container(
        key: const ValueKey('agent-work-rail'),
        width: 42,
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        decoration: BoxDecoration(
          color: const Color(0xE8101722),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x3338BDF8), width: 0.8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'AI',
              style: TextStyle(
                color: Color(0xFFB9C7D5),
                fontSize: 8,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            for (final agent in agents)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Tooltip(
                  message:
                      '${agent.identityLine}\n${agent.intentTitle}${agent.actionDetail.isEmpty ? '' : '\n${agent.actionDetail}'}',
                  child: InkWell(
                    onTap: () => orchestrator.selectBot(agent.id),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 32,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: agent.accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: agent.accentColor.withValues(alpha: 0.5),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        _shortName(agent),
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: TextStyle(
                          color: agent.accentColor,
                          fontSize: 7,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _shortName(AgentCursorState agent) {
    final source = agent.botName.trim().isNotEmpty
        ? agent.botName
        : agent.modelSlot;
    final cleaned = source.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    return cleaned.isEmpty
        ? 'AI'
        : cleaned.substring(0, cleaned.length.clamp(0, 4)).toUpperCase();
  }
}
