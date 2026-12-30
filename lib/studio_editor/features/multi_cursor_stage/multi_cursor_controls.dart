import 'package:flutter/material.dart';

import '../canva_shell/canva_theme.dart';
import 'agent_pool_picker_sheet.dart';
import 'multi_cursor_demo_choreographer.dart';
import 'multi_cursor_orchestrator.dart';

/// Compact live lifecycle + Google Stitch-style Crowd (`12/24/40`) + Model Pool
/// control card embedded inside `Apps & Stitch AI`.
class MultiCursorControlCard extends StatelessWidget {
  const MultiCursorControlCard({super.key});

  @override
  Widget build(BuildContext context) {
    final orch = MultiCursorOrchestrator.instance;
    return ListenableBuilder(
      listenable: orch,
      builder: (_, _) {
        final count = orch.activeCount;
        final preview = orch.previewActive;
        final crowd = orch.crowdCount;
        final timeline = orch.timeline.take(3).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              key: const ValueKey('multi-cursor-control-card'),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: CanvaStudioTokens.surfaceSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color:
                      (preview || crowd > 0
                              ? const Color(0xFF10B981)
                              : const Color(0xFF6D28D9))
                          .withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.mouse_rounded,
                        size: 14,
                        color: Color(0xFF6D28D9),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          '3D AI Office · $count Hero + $crowd Crowd',
                          style: const TextStyle(
                            color: CanvaStudioTokens.inkPrimary,
                            fontSize: 10.2,
                            fontWeight: FontWeight.w800,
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
                        key: const ValueKey('multi-cursor-preview-btn'),
                        label: preview ? 'Stop Team' : 'Watch AI Team',
                        active: preview,
                        onTap: () {
                          if (preview) {
                            orch.stopAll(includePreview: true);
                          } else {
                            MultiCursorDemoChoreographer.instance.start();
                          }
                        },
                      ),
                      for (final n in const [12, 24, 40])
                        CanvaMiniChip(
                          key: ValueKey('crowd-count-$n-btn'),
                          label: crowd == n ? 'Crowd $n ✓' : 'Crowd $n',
                          active: crowd == n,
                          onTap: () => orch.setCrowdCount(crowd == n ? 0 : n),
                        ),
                      if (count > 0 || crowd > 0)
                        CanvaMiniChip(
                          key: const ValueKey('multi-cursor-sleep-all-btn'),
                          label: 'Sleep All',
                          onTap: () => orch.stopAll(includePreview: true),
                        ),
                    ],
                  ),
                  if (timeline.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    for (final t in timeline)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          '${t.timestampLabel} ${t.modelSlot}·${t.botName}: ${t.message}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: CanvaStudioTokens.inkSecondary,
                            fontSize: 8.6,
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 6),
            const AgentPoolPickerCard(),
          ],
        );
      },
    );
  }
}
