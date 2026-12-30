import 'package:flutter/material.dart';

import '../canva_shell/canva_theme.dart';
import 'preference_memory_models.dart';
import 'preference_memory_store.dart';

/// Compact Personal Design Memory inspector allowing category filtering,
/// confidence/evidence audit, explicit corrections, and one-tap deletion.
class PreferenceMemoryDrawer extends StatefulWidget {
  const PreferenceMemoryDrawer({super.key});

  @override
  State<PreferenceMemoryDrawer> createState() => _PreferenceMemoryDrawerState();
}

class _PreferenceMemoryDrawerState extends State<PreferenceMemoryDrawer> {
  DesignPreferenceCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final store = PreferenceMemoryStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (_, _) {
        final list = _selectedCategory == null
            ? store.records
            : store.byCategory(_selectedCategory!);

        return Container(
          key: const ValueKey('preference-memory-drawer'),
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
                    Icons.psychology_alt_rounded,
                    size: 13,
                    color: CanvaStudioTokens.headerViolet,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      'Design Memory (${store.records.length})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CanvaStudioTokens.inkPrimary,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (store.records.isNotEmpty)
                    CanvaMiniChip(
                      key: const ValueKey('memory-clear-all-btn'),
                      label: 'Forget All',
                      onTap: store.clearAll,
                    ),
                ],
              ),
              const SizedBox(height: 5),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    CanvaMiniChip(
                      key: const ValueKey('memory-cat-all'),
                      label: 'All',
                      active: _selectedCategory == null,
                      onTap: () => setState(() => _selectedCategory = null),
                    ),
                    const SizedBox(width: 4),
                    for (final c in DesignPreferenceCategory.values) ...[
                      CanvaMiniChip(
                        key: ValueKey('memory-cat-${c.name}'),
                        label: c.label,
                        active: _selectedCategory == c,
                        onTap: () => setState(() => _selectedCategory = c),
                      ),
                      const SizedBox(width: 4),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 5),
              if (list.isEmpty)
                const Text(
                  'No stored design preferences in this category yet.',
                  style: TextStyle(
                    color: CanvaStudioTokens.inkSecondary,
                    fontSize: 8.4,
                  ),
                )
              else
                for (final r in list.take(6))
                  Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: CanvaStudioTokens.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${r.category.label} · ${r.prefKey} (${(r.confidence * 100).round()}%)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: CanvaStudioTokens.inkPrimary,
                                  fontSize: 8.6,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${r.valueSummary} · ${r.evidenceRef}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: CanvaStudioTokens.inkSecondary,
                                  fontSize: 8.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          key: ValueKey('memory-forget-${r.id}'),
                          onTap: () => store.forgetPreference(r.id),
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            size: 14,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}
