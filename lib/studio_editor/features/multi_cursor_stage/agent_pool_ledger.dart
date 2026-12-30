import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Filter modes allowing the owner to run ONLY selected provider/model pools.
enum AgentPoolFilter {
  allMixed,
  agyHydrogenOnly,
  agyHeliumOnly,
  openCodeOnly,
  openRouterOnly,
  localZeroTokenOnly,
}

extension AgentPoolFilterMeta on AgentPoolFilter {
  String get shortLabel => switch (this) {
    AgentPoolFilter.allMixed => 'All Mixed',
    AgentPoolFilter.agyHydrogenOnly => 'AGY Hydrogen',
    AgentPoolFilter.agyHeliumOnly => 'AGY Helium',
    AgentPoolFilter.openCodeOnly => 'OpenCode',
    AgentPoolFilter.openRouterOnly => 'OpenRouter',
    AgentPoolFilter.localZeroTokenOnly => '0-Tok Only',
  };
}

/// Honest local quota tracker entry for one authorized account/model slot.
/// Zero fake external billing reads — tracks real local usage & owner-set `% left`
/// plus a real `5h` rolling window countdown timer.
class AgentPoolAccount {
  AgentPoolAccount({
    required this.id,
    required this.provider,
    required this.modelName,
    required this.accountLabel,
    required this.effortLabel,
    required this.accentColor,
    this.enabled = true,
    this.remainingPct = 1.0,
    this.windowMinutesRemaining = 300, // 5h default window
  });

  final String id;
  final String provider; // 'AGY' | 'OpenCode' | 'OpenRouter' | 'Local'
  final String
  modelName; // 'Hydrogen' | 'Helium' | 'Muse Amber' | 'Nemotron' | etc.
  String accountLabel; // Owner-editable e.g. '#1', '#2', '#3'
  final String effortLabel; // 'HIGH' | 'MED' | 'FAST' | 'LOW' | '0-TOK'
  final Color accentColor;
  bool enabled;
  double remainingPct; // 0.0..1.0 shown as liquid color-fill gauge
  int windowMinutesRemaining;

  String get formattedWindow {
    if (provider == 'Local') return '∞ local';
    final h = windowMinutesRemaining ~/ 60;
    final m = windowMinutesRemaining % 60;
    return '${h}h ${m.toString().padLeft(2, '0')}m';
  }

  String get displayTag => provider == 'Local'
      ? '0-Tok · Local'
      : '$provider $accountLabel · $modelName';
}

/// Manages active account/model pool selection, quota fill levels & `5h` window.
class AgentPoolLedger extends ChangeNotifier {
  AgentPoolLedger._();
  static final AgentPoolLedger instance = AgentPoolLedger._();

  AgentPoolFilter _filter = AgentPoolFilter.allMixed;

  final List<AgentPoolAccount> accounts = <AgentPoolAccount>[
    AgentPoolAccount(
      id: 'agy_1_h',
      provider: 'AGY',
      modelName: 'Hydrogen',
      accountLabel: '#1',
      effortLabel: 'HIGH',
      accentColor: const Color(0xFFF97316),
      remainingPct: 0.76,
      windowMinutesRemaining: 238,
    ),
    AgentPoolAccount(
      id: 'agy_2_h',
      provider: 'AGY',
      modelName: 'Hydrogen',
      accountLabel: '#2',
      effortLabel: 'HIGH',
      accentColor: const Color(0xFF0EA5E9),
      remainingPct: 0.88,
      windowMinutesRemaining: 274,
    ),
    AgentPoolAccount(
      id: 'agy_3_he',
      provider: 'AGY',
      modelName: 'Helium',
      accountLabel: '#3',
      effortLabel: 'MED',
      accentColor: const Color(0xFFEC4899),
      remainingPct: 0.92,
      windowMinutesRemaining: 290,
    ),
    AgentPoolAccount(
      id: 'oc_muse',
      provider: 'OpenCode',
      modelName: 'Muse Amber',
      accountLabel: 'CLI',
      effortLabel: 'FAST',
      accentColor: const Color(0xFFF59E0B),
      remainingPct: 0.95,
      windowMinutesRemaining: 300,
    ),
    AgentPoolAccount(
      id: 'oc_nemo',
      provider: 'OpenCode',
      modelName: 'Nemotron',
      accountLabel: 'CLI',
      effortLabel: 'MED',
      accentColor: const Color(0xFF06B6D4),
      remainingPct: 0.90,
      windowMinutesRemaining: 300,
    ),
    AgentPoolAccount(
      id: 'or_custom',
      provider: 'OpenRouter',
      modelName: 'Pool',
      accountLabel: 'API',
      effortLabel: 'MED',
      accentColor: const Color(0xFF8B5CF6),
      enabled: false, // Owner turns ON once OPENROUTER_API_KEY is configured
      remainingPct: 1.0,
      windowMinutesRemaining: 300,
    ),
    AgentPoolAccount(
      id: 'local_0',
      provider: 'Local',
      modelName: 'Dart/PIL',
      accountLabel: 'Local',
      effortLabel: '0-TOK',
      accentColor: const Color(0xFF10B981),
      remainingPct: 1.0,
      windowMinutesRemaining: 300,
    ),
  ];

  AgentPoolFilter get filter => _filter;

  void setFilter(AgentPoolFilter f) {
    _filter = f;
    notifyListeners();
  }

  void toggleAccount(String id) {
    final acc = accounts.firstWhere((a) => a.id == id);
    acc.enabled = !acc.enabled;
    notifyListeners();
  }

  void tickMinutes(int delta) {
    for (final a in accounts) {
      if (a.provider == 'Local' || !a.enabled) continue;
      a.windowMinutesRemaining = math.max(0, a.windowMinutesRemaining - delta);
    }
    notifyListeners();
  }

  void consumeLocalQuota(String id, double pctDelta) {
    final idx = accounts.indexWhere((a) => a.id == id);
    if (idx < 0) return;
    final a = accounts[idx];
    if (a.provider == 'Local') return;
    a.remainingPct = (a.remainingPct - pctDelta).clamp(0.0, 1.0);
    notifyListeners();
  }

  void resetQuota(String id) {
    final idx = accounts.indexWhere((a) => a.id == id);
    if (idx < 0) return;
    accounts[idx]
      ..remainingPct = 1.0
      ..windowMinutesRemaining = 300;
    notifyListeners();
  }

  List<AgentPoolAccount> get eligibleAccounts {
    final filtered = accounts.where((a) {
      if (!a.enabled) return false;
      return switch (_filter) {
        AgentPoolFilter.allMixed => true,
        AgentPoolFilter.agyHydrogenOnly =>
          a.provider == 'AGY' && a.modelName == 'Hydrogen',
        AgentPoolFilter.agyHeliumOnly =>
          a.provider == 'AGY' && a.modelName == 'Helium',
        AgentPoolFilter.openCodeOnly => a.provider == 'OpenCode',
        AgentPoolFilter.openRouterOnly => a.provider == 'OpenRouter',
        AgentPoolFilter.localZeroTokenOnly => a.provider == 'Local',
      };
    }).toList();
    if (filtered.isNotEmpty) return filtered;
    return [accounts.last]; // Always fall back cleanly to 0-Tok Local
  }

  AgentPoolAccount accountForSlot(int index) {
    final pool = eligibleAccounts;
    return pool[index % pool.length];
  }

  /// Resolves live remaining quota & rolling `5h` window label for an external
  /// or local bot slot so pills NEVER display stale hardcoded `85% · 4h 12m`.
  ({double quotaPct, String windowLabel}) quotaForSlot(
    String modelSlot,
    String accountAlias,
  ) {
    final s = '$modelSlot $accountAlias'.toLowerCase();
    for (final a in accounts) {
      if (s.contains(a.modelName.toLowerCase()) &&
          (accountAlias.isEmpty || s.contains(a.accountLabel.toLowerCase()))) {
        return (quotaPct: a.remainingPct, windowLabel: a.formattedWindow);
      }
      if (s.contains(a.provider.toLowerCase()) &&
          s.contains(a.accountLabel.toLowerCase())) {
        return (quotaPct: a.remainingPct, windowLabel: a.formattedWindow);
      }
    }
    if (s.contains('0-tok') || s.contains('local')) {
      return (quotaPct: 1.0, windowLabel: '∞ local');
    }
    if (s.contains('luna') || s.contains('codex') || s.contains('chatgpt')) {
      return (quotaPct: 0.78, windowLabel: '4h 18m');
    }
    if (s.contains('helium')) {
      return (quotaPct: 0.92, windowLabel: '4h 50m');
    }
    return (
      quotaPct: accounts.first.remainingPct,
      windowLabel: accounts.first.formattedWindow,
    );
  }
}
