import 'package:flutter/foundation.dart';

/// Suggestion surfaced when an AI agent needs >=3 clicks or fails lookups.
class MenuPromotionSuggestion {
  const MenuPromotionSuggestion({
    required this.targetId,
    required this.drawerName,
    required this.maxHops,
    required this.lookups,
    required this.failures,
    required this.reason,
  });

  final String targetId;
  final String drawerName;
  final int maxHops;
  final int lookups;
  final int failures;
  final String reason;
}

/// Self-Optimizing **Menu Friction Tracker** (`gpt-6-luna` Step 4):
/// Logs hop counts and failed target lookups locally, then surfaces non-destructive
/// pin recommendations so the owner decides before mutating any saved layout.
class MenuFrictionTracker extends ChangeNotifier {
  MenuFrictionTracker._();
  static final MenuFrictionTracker instance = MenuFrictionTracker._();

  final Map<String, ({String drawer, int hops, int lookups, int failures})>
  _stats = {};
  final Set<String> _pinnedIds = <String>{};

  Set<String> get pinnedIds => Set.unmodifiable(_pinnedIds);

  void recordLookup({
    required String targetId,
    required String drawerName,
    required int hops,
    required bool found,
  }) {
    final prev = _stats[targetId];
    _stats[targetId] = (
      drawer: drawerName,
      hops: prev == null ? hops : (hops > prev.hops ? hops : prev.hops),
      lookups: (prev?.lookups ?? 0) + 1,
      failures: (prev?.failures ?? 0) + (found ? 0 : 1),
    );
    notifyListeners();
  }

  /// Accepts an owner tap to pin a buried tool into the top quick-strip.
  void pinByOwner(String targetId) {
    _pinnedIds.add(targetId);
    notifyListeners();
  }

  List<MenuPromotionSuggestion> get recommendations {
    final out = <MenuPromotionSuggestion>[];
    _stats.forEach((id, st) {
      if (_pinnedIds.contains(id)) return;
      if (st.hops >= 3 || st.failures >= 2) {
        out.add(
          MenuPromotionSuggestion(
            targetId: id,
            drawerName: st.drawer,
            maxHops: st.hops,
            lookups: st.lookups,
            failures: st.failures,
            reason: st.failures >= 2
                ? '${st.failures} missed lookups inside ${st.drawer}'
                : '${st.hops} clicks deep inside ${st.drawer} → pin to Top Rail',
          ),
        );
      }
    });
    return out;
  }

  void clearForTest() {
    _stats.clear();
    _pinnedIds.clear();
  }
}
