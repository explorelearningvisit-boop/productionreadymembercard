import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';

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

/// Self-Optimizing **Menu Friction & Adaptive Usage Tracker**:
/// - Logs hop counts, scroll-clip issues, and real tool usage frequency
/// - Syncs with Termux SQLite (`:8765/studio/telemetry` & `/studio/learning`)
/// - Dynamically sorts contextual toolbar pills so frequently used tools appear
///   first and rarely used ones drift cleanly to the tail.
class MenuFrictionTracker extends ChangeNotifier {
  MenuFrictionTracker._();
  static final MenuFrictionTracker instance = MenuFrictionTracker._();

  final Map<String, ({String drawer, int hops, int lookups, int failures})>
  _stats = {};
  final Set<String> _pinnedIds = <String>{};
  final Map<String, int> _useCounts = <String, int>{};
  final List<String> _bridgePreferredOrder = <String>[];

  static bool get _isTestBinding {
    try {
      return WidgetsBinding.instance.runtimeType.toString().contains(
        'TestWidgetsFlutterBinding',
      );
    } catch (_) {
      return false;
    }
  }

  Set<String> get pinnedIds => Set.unmodifiable(_pinnedIds);
  Map<String, int> get useCounts => Map.unmodifiable(_useCounts);

  void recordToolUse(
    String toolId, {
    String surface = 'contextual_bar',
    int hops = 1,
    bool scrollClip = false,
  }) {
    final clean = toolId.trim();
    if (clean.isEmpty) return;
    _useCounts[clean] = (_useCounts[clean] ?? 0) + 1;
    notifyListeners();
    if (!_isTestBinding) {
      unawaited(
        _postTelemetry({
          'kind': 'tool',
          'toolId': clean,
          'surface': surface,
          'hops': hops,
          'scrollClip': scrollClip,
        }),
      );
    }
  }

  /// Orders arbitrary UI tool entries `(toolId, item)` cleanly: pinned items &
  /// heavily used tools (>=2 taps or SQLite-ranked) float first; untouched
  /// items preserve their exact deterministic default order.
  List<T> sortItems<T>(List<T> items, String Function(T) idOf) {
    final idxMap = <String, int>{};
    for (var i = 0; i < items.length; i++) {
      idxMap[idOf(items[i])] = i;
    }
    int scoreFor(String id) {
      final use = _useCounts[id] ?? 0;
      final pinBoost = _pinnedIds.contains(id) ? 1000 : 0;
      final bIdx = _bridgePreferredOrder.indexOf(id);
      final bridgeBoost = bIdx >= 0 ? (200 - bIdx * 8).clamp(0, 200) : 0;
      // Only reorder past base order once real signal (>=2 uses, pin, or SQLite rank) exists.
      return pinBoost + (use >= 2 ? use * 10 : 0) + bridgeBoost;
    }

    final sorted = List<T>.from(items);
    sorted.sort((a, b) {
      final ia = idOf(a);
      final ib = idOf(b);
      final diff = scoreFor(ib).compareTo(scoreFor(ia));
      if (diff != 0) return diff;
      return (idxMap[ia] ?? 0).compareTo(idxMap[ib] ?? 0);
    });
    return sorted;
  }

  Future<void> syncOrderFromBridge({
    String bridgeUrl = 'http://127.0.0.1:8765',
  }) async {
    if (_isTestBinding) return;
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 900);
    try {
      final req = await client
          .getUrl(Uri.parse('$bridgeUrl/studio/learning'))
          .timeout(const Duration(seconds: 2));
      final resp = await req.close().timeout(const Duration(seconds: 2));
      if (resp.statusCode != 200) return;
      final body = await utf8.decodeStream(resp);
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic> &&
          decoded['orderedToolIds'] is List) {
        _bridgePreferredOrder
          ..clear()
          ..addAll((decoded['orderedToolIds'] as List).map((e) => '$e'));
        notifyListeners();
      }
    } catch (_) {
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _postTelemetry(
    Map<String, dynamic> payload, {
    String bridgeUrl = 'http://127.0.0.1:8765',
  }) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 800);
    try {
      final req = await client
          .postUrl(Uri.parse('$bridgeUrl/studio/telemetry'))
          .timeout(const Duration(seconds: 2));
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(payload));
      await req.close().timeout(const Duration(seconds: 2));
    } catch (_) {
    } finally {
      client.close(force: true);
    }
  }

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
    _useCounts.clear();
    _bridgePreferredOrder.clear();
  }
}
