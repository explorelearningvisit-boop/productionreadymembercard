import 'package:flutter/material.dart';

import '../canva_shell/canva_theme.dart';
import 'agent_pool_ledger.dart';

/// Manual Model/Provider Pool Picker & Live `5h` Quota Filler panel.
/// Lets the owner run **ONLY** `AGY Hydrogen` (`#1..#3`), `AGY Helium`,
/// `OpenCode (Muse Amber / Nemotron)`, `OpenRouter`, `0-Tok Local`, or `All Mixed`.
class AgentPoolPickerCard extends StatelessWidget {
  const AgentPoolPickerCard({super.key});

  @override
  Widget build(BuildContext context) {
    final ledger = AgentPoolLedger.instance;
    return ListenableBuilder(
      listenable: ledger,
      builder: (_, _) => Container(
        key: const ValueKey('agent-pool-picker-card'),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: CanvaStudioTokens.surfaceSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: CanvaStudioTokens.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.tune_rounded,
                  size: 13,
                  color: CanvaStudioTokens.headerViolet,
                ),
                SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Model Pool & 5h Quota (Local Tracker)',
                    style: TextStyle(
                      color: CanvaStudioTokens.inkPrimary,
                      fontSize: 9.6,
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
                for (final f in AgentPoolFilter.values)
                  CanvaMiniChip(
                    key: ValueKey('pool-filter-${f.name}'),
                    label: f.shortLabel,
                    active: ledger.filter == f,
                    onTap: () => ledger.setFilter(f),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            for (final acc in ledger.accounts)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: InkWell(
                  key: ValueKey('pool-account-${acc.id}'),
                  onTap: () => ledger.toggleAccount(acc.id),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: acc.enabled
                          ? Colors.white.withValues(alpha: 0.85)
                          : Colors.white.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: acc.enabled
                            ? acc.accentColor.withValues(alpha: 0.7)
                            : CanvaStudioTokens.borderSubtle,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: acc.accentColor.withValues(alpha: 0.14),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: acc.enabled
                                      ? acc.accentColor
                                      : CanvaStudioTokens.inkMuted,
                                  width: 2.0,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${(acc.remainingPct * 100).round()}',
                                style: TextStyle(
                                  color: CanvaStudioTokens.inkPrimary,
                                  fontSize: 6.4,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    acc.displayTag,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: CanvaStudioTokens.inkPrimary,
                                      fontSize: 8.8,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    '${(acc.remainingPct * 100).round()}% left · ${acc.formattedWindow} · ${acc.effortLabel}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: CanvaStudioTokens.inkSecondary,
                                      fontSize: 7.4,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: acc.remainingPct,
                            minHeight: 3.5,
                            backgroundColor: CanvaStudioTokens.surfaceMuted,
                            color: acc.enabled
                                ? acc.accentColor
                                : CanvaStudioTokens.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
