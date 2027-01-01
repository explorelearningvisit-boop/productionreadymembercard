import 'package:flutter/foundation.dart';

import 'agent_lifecycle_models.dart';

/// Auth & capability metadata for one model/provider adapter (Part 3).
/// Stores ONLY non-secret capability/quota metadata (zero API keys or cookies).
class ModelCapabilityProfile {
  ModelCapabilityProfile({
    required this.provider,
    required this.modelId,
    required this.displayName,
    required this.visionSupport,
    required this.codingAbility,
    required this.reasoningAbility,
    required this.toolCallingSupport,
    required this.contextCapacity,
    required this.streamingCapability,
    required this.authMethod,
    this.quotaRemainingPct = 1.0,
    this.rateLimitRpm = 30,
    this.estimatedCostTier = 1, // 0=free/local, 1=included CLI, 2=metered API
    this.priorityBias = 0.0,
    this.cooldownUntilMs = 0,
    this.consecutiveQuotaFailures = 0,
    this.isLocal = false,
    this.available = true,
  });

  final String provider;
  final String modelId;
  final String displayName;
  final bool visionSupport;
  final int codingAbility; // 0..100
  final int reasoningAbility; // 0..100
  final bool toolCallingSupport;
  final int contextCapacity;
  final bool streamingCapability;
  final String
  authMethod; // cli_oauth | bridge_env | local_runtime | mcp_header
  double quotaRemainingPct;
  int rateLimitRpm;
  final int estimatedCostTier;
  final double priorityBias;
  int cooldownUntilMs;
  int consecutiveQuotaFailures;
  final bool isLocal;
  bool available;

  bool isCoolingDown([int? nowMs]) =>
      !isLocal &&
      cooldownUntilMs > (nowMs ?? DateTime.now().millisecondsSinceEpoch);

  bool isHealthy([int? nowMs]) =>
      available &&
      (isLocal || (quotaRemainingPct > 0.02 && !isCoolingDown(nowMs)));

  Map<String, dynamic> toJson() => <String, dynamic>{
    'provider': provider,
    'modelId': modelId,
    'displayName': displayName,
    'visionSupport': visionSupport,
    'codingAbility': codingAbility,
    'reasoningAbility': reasoningAbility,
    'toolCallingSupport': toolCallingSupport,
    'contextCapacity': contextCapacity,
    'streamingCapability': streamingCapability,
    'authMethod': authMethod,
    'quotaRemainingPct': quotaRemainingPct,
    'rateLimitRpm': rateLimitRpm,
    'estimatedCostTier': estimatedCostTier,
    'priorityBias': priorityBias,
    'cooldownUntilMs': cooldownUntilMs,
    'consecutiveQuotaFailures': consecutiveQuotaFailures,
    'isLocal': isLocal,
    'available': available,
  };
}

/// Capability-aware router selecting the right authorized model per subtask
/// instead of blasting every request to every cloud model (Part 3 & Part 12).
class ModelCapabilityRegistry extends ChangeNotifier {
  ModelCapabilityRegistry._();
  static final ModelCapabilityRegistry instance = ModelCapabilityRegistry._();

  final List<ModelCapabilityProfile> _profiles = <ModelCapabilityProfile>[
    ModelCapabilityProfile(
      provider: 'local',
      modelId: 'local-dart-coordinator',
      displayName: '0-Tok Local Coordinator',
      visionSupport: false,
      codingAbility: 45,
      reasoningAbility: 40,
      toolCallingSupport: true,
      contextCapacity: 32000,
      streamingCapability: false,
      authMethod: 'local_runtime',
      estimatedCostTier: 0,
      isLocal: true,
    ),
    ModelCapabilityProfile(
      provider: 'codex',
      modelId: 'gpt-6-luna',
      displayName: 'OpenAI Codex (Luna)',
      visionSupport: true,
      codingAbility: 98,
      reasoningAbility: 98,
      toolCallingSupport: true,
      contextCapacity: 200000,
      streamingCapability: true,
      authMethod: 'cli_oauth',
      estimatedCostTier: 1,
      priorityBias: 2.0,
    ),
    ModelCapabilityProfile(
      provider: 'antigravity',
      modelId: 'gemini-4-hydrogen',
      displayName: 'Google Gemini Hydrogen',
      visionSupport: true,
      codingAbility: 97,
      reasoningAbility: 97,
      toolCallingSupport: true,
      contextCapacity: 1000000,
      streamingCapability: true,
      authMethod: 'cli_oauth',
      estimatedCostTier: 1,
    ),
    ModelCapabilityProfile(
      provider: 'antigravity',
      modelId: 'gemini-3.5-flash-lite',
      displayName: 'Google Gemini 3.5 Flash-Lite',
      visionSupport: true,
      codingAbility: 89,
      reasoningAbility: 91,
      toolCallingSupport: true,
      contextCapacity: 1000000,
      streamingCapability: true,
      authMethod: 'cli_oauth',
      estimatedCostTier: 1,
      priorityBias: 3.0,
    ),
    ModelCapabilityProfile(
      provider: 'antigravity',
      modelId: 'gemini-helium',
      displayName: 'Google Gemini Helium',
      visionSupport: true,
      codingAbility: 92,
      reasoningAbility: 93,
      toolCallingSupport: true,
      contextCapacity: 1000000,
      streamingCapability: true,
      authMethod: 'cli_oauth',
      estimatedCostTier: 1,
    ),
    ModelCapabilityProfile(
      provider: 'opencode',
      modelId: 'nvidia/nemotron-3.5-super-vl-120b-a12b',
      displayName: 'NVIDIA Nemotron 3.5 Super VL 120B',
      visionSupport: true,
      codingAbility: 89,
      reasoningAbility: 92,
      toolCallingSupport: true,
      contextCapacity: 128000,
      streamingCapability: true,
      authMethod: 'cli_oauth',
      estimatedCostTier: 0,
      priorityBias: 2.0,
    ),
    ModelCapabilityProfile(
      provider: 'opencode',
      modelId: 'opencode/nemotron-3.5-super-vl-free',
      displayName: 'NVIDIA Nemotron 3.5 Super VL (Free)',
      visionSupport: true,
      codingAbility: 88,
      reasoningAbility: 91,
      toolCallingSupport: true,
      contextCapacity: 128000,
      streamingCapability: true,
      authMethod: 'cli_oauth',
      estimatedCostTier: 0,
    ),
    ModelCapabilityProfile(
      provider: 'opencode',
      modelId: 'opencode/nemotron-3.5-lightning-free',
      displayName: 'NVIDIA Nemotron 3.5 Lightning (Free)',
      visionSupport: false,
      codingAbility: 87,
      reasoningAbility: 89,
      toolCallingSupport: true,
      contextCapacity: 128000,
      streamingCapability: true,
      authMethod: 'cli_oauth',
      estimatedCostTier: 0,
    ),
    ModelCapabilityProfile(
      provider: 'opencode',
      modelId: 'opencode/muse-ember-1.1-free',
      displayName: 'OpenCode Muse Ember (Low Priority)',
      visionSupport: true,
      codingAbility: 74,
      reasoningAbility: 72,
      toolCallingSupport: true,
      contextCapacity: 128000,
      streamingCapability: true,
      authMethod: 'cli_oauth',
      estimatedCostTier: 0,
      priorityBias: -35.0,
    ),
    ModelCapabilityProfile(
      provider: 'claude',
      modelId: 'claude-sonnet',
      displayName: 'Claude CLI',
      visionSupport: true,
      codingAbility: 96,
      reasoningAbility: 95,
      toolCallingSupport: true,
      contextCapacity: 200000,
      streamingCapability: true,
      authMethod: 'cli_oauth',
      estimatedCostTier: 1,
    ),
    ModelCapabilityProfile(
      provider: 'openrouter',
      modelId: 'openrouter-multi',
      displayName: 'OpenRouter Pool',
      visionSupport: true,
      codingAbility: 88,
      reasoningAbility: 88,
      toolCallingSupport: true,
      contextCapacity: 128000,
      streamingCapability: true,
      authMethod: 'bridge_env',
      estimatedCostTier: 2,
      available: false, // Enabled only when bridge env key is configured
    ),
    ModelCapabilityProfile(
      provider: 'stitch',
      modelId: 'stitch-mcp',
      displayName: 'Google Stitch MCP',
      visionSupport: true,
      codingAbility: 60,
      reasoningAbility: 80,
      toolCallingSupport: true,
      contextCapacity: 128000,
      streamingCapability: false,
      authMethod: 'mcp_header',
      estimatedCostTier: 1,
      available: false,
    ),
  ];

  String _lastSyncSource = 'default';
  int _lastSyncMs = 0;

  List<ModelCapabilityProfile> get profiles => List.unmodifiable(_profiles);
  String get lastSyncSource => _lastSyncSource;
  int get lastSyncMs => _lastSyncMs;

  /// Syncs genuine local/bridge CLI & auth readiness from Termux Bridge `:8765`.
  /// Never marks offline or unauthenticated cloud CLIs as available once synced.
  void syncFromBridgeState({
    required bool bridgeOnline,
    Map<String, bool> cliTools = const {},
    Map<String, bool> authReady = const {},
  }) {
    _lastSyncMs = DateTime.now().millisecondsSinceEpoch;
    _lastSyncSource = bridgeOnline ? 'bridge_live' : 'bridge_offline';

    for (final p in _profiles) {
      if (p.isLocal) {
        p.available = true;
        p.cooldownUntilMs = 0;
        continue;
      }
      if (_lastSyncMs >= p.cooldownUntilMs) {
        p.cooldownUntilMs = 0;
      }
      if (!bridgeOnline) {
        p.available = false;
        continue;
      }
      final ok = switch (p.provider) {
        'codex' => (cliTools['codex'] ?? false) && (authReady['codex'] ?? true),
        'claude' =>
          (cliTools['claude'] ?? false) && (authReady['claude'] ?? true),
        'opencode' => cliTools['opencode'] ?? false,
        'antigravity' =>
          (cliTools['agy'] ?? false) || (authReady['antigravity'] ?? false),
        'openrouter' => authReady['openrouter'] ?? false,
        'stitch' => authReady['stitch'] ?? false,
        _ => false,
      };
      p.available = ok;
    }
    notifyListeners();
  }

  void setAvailability(
    String modelId, {
    required bool available,
    double? quotaRemainingPct,
  }) {
    for (final p in _profiles) {
      if (p.modelId == modelId || p.provider == modelId) {
        p.available = available;
        if (quotaRemainingPct != null) {
          p.quotaRemainingPct = quotaRemainingPct.clamp(0.0, 1.0);
          if (!p.isLocal && p.quotaRemainingPct <= 0.02) {
            p.consecutiveQuotaFailures++;
            p.cooldownUntilMs =
                DateTime.now().millisecondsSinceEpoch +
                const Duration(minutes: 5).inMilliseconds;
          } else if (p.quotaRemainingPct > 0.02) {
            p.cooldownUntilMs = 0;
            p.consecutiveQuotaFailures = 0;
          }
        } else if (available) {
          p.cooldownUntilMs = 0;
        }
        notifyListeners();
        return;
      }
    }
  }

  /// Marks a cloud model as quota-exhausted (`quota == 0`) and puts it on
  /// cooldown so subsequent routing skips it in favor of healthy models or
  /// the deterministic `0-Tok` local fixer.
  void markQuotaExhausted(
    String modelId, {
    Duration cooldown = const Duration(minutes: 5),
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final p in _profiles) {
      if (p.modelId == modelId && !p.isLocal) {
        p.quotaRemainingPct = 0.0;
        p.consecutiveQuotaFailures++;
        p.cooldownUntilMs = now + cooldown.inMilliseconds;
        notifyListeners();
        return;
      }
    }
  }

  void clearCooldowns({bool restoreQuota = false}) {
    for (final p in _profiles) {
      p.cooldownUntilMs = 0;
      p.consecutiveQuotaFailures = 0;
      if (restoreQuota && !p.isLocal) {
        p.quotaRemainingPct = 1.0;
      }
    }
    notifyListeners();
  }

  /// Selects the best authorized, in-quota, non-cooldown model matching [capability].
  ModelCapabilityProfile selectBestModel(
    AgentCapability capability, {
    bool requiresVision = false,
    bool offlineOnly = false,
    String? preferredModelId,
    Set<String> excludeModelIds = const <String>{},
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (preferredModelId != null && preferredModelId.isNotEmpty) {
      for (final p in _profiles) {
        if (p.modelId == preferredModelId &&
            p.isHealthy(now) &&
            (!offlineOnly || p.isLocal) &&
            !excludeModelIds.contains(p.modelId)) {
          return p;
        }
      }
    }

    final candidates = _profiles.where((p) {
      if (!p.isHealthy(now)) return false;
      if (offlineOnly && !p.isLocal) return false;
      if (requiresVision && !p.visionSupport) return false;
      if (excludeModelIds.contains(p.modelId)) return false;
      return true;
    }).toList();

    if (candidates.isEmpty) {
      return _profiles.first; // Safe deterministic 0-Tok Local Coordinator
    }

    candidates.sort(
      (a, b) => _score(b, capability).compareTo(_score(a, capability)),
    );
    return candidates.first;
  }

  /// Smart Difficulty-Tier routing (`T1·0TOK` -> `T2·FAST` -> `T3·PRO`):
  /// - **Tier 1 (`light`)**: Single border, padding, contrast, or bounds repair
  ///   -> zero-token local Dart coordinator (`0-Tok`).
  /// - **Tier 2 (`medium`)**: Multi-property style/typography/glass polish
  ///   -> healthy fast model (`gemini-3.5-flash-lite` /
  ///      `nvidia/nemotron-3.5-super-vl-120b-a12b`), falling back to `0-Tok`.
  /// - **Tier 3 (`heavy`)**: Multi-card layout, vision verification, or complex
  ///   repair -> Pro/VL model (`gemini-4-hydrogen` / `gpt-6-luna` /
  ///   `nvidia/nemotron-3.5-super-vl-120b-a12b`), with automatic `0-Tok` local
  ///   fallback when budget, offline mode, or `quota == 0` blocks cloud inference.
  ({String tierBadge, ModelCapabilityProfile profile}) selectForDifficulty({
    required AgentCapability capability,
    required String difficulty,
    bool offlineOnly = false,
    bool requiresVision = false,
  }) {
    final norm = difficulty.trim().toLowerCase();
    if (norm == 'light' || norm == 'easy' || norm == 't1') {
      return (tierBadge: 'T1·0TOK', profile: _profiles.first);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    if (norm == 'medium' || norm == 't2') {
      if (!offlineOnly) {
        final fastCandidates = _profiles.where((p) {
          if (!p.isHealthy(now)) return false;
          if (requiresVision && !p.visionSupport) return false;
          return !p.isLocal && p.estimatedCostTier <= 2;
        }).toList();
        if (fastCandidates.isNotEmpty) {
          fastCandidates.sort(
            (a, b) => _score(b, capability).compareTo(_score(a, capability)),
          );
          return (tierBadge: 'T2·FAST', profile: fastCandidates.first);
        }
      }
      final fallback = selectBestModel(
        capability,
        offlineOnly: offlineOnly,
        requiresVision: requiresVision,
      );
      return (
        tierBadge: fallback.isLocal ? 'T1·0TOK' : 'T2·FAST',
        profile: fallback,
      );
    }
    final pro = selectBestModel(
      capability,
      offlineOnly: offlineOnly,
      requiresVision: requiresVision,
    );
    return (tierBadge: pro.isLocal ? 'T1·0TOK' : 'T3·PRO', profile: pro);
  }

  double _score(ModelCapabilityProfile p, AgentCapability cap) {
    final quotaBonus = p.quotaRemainingPct * 25.0;
    final costPenalty = p.estimatedCostTier * 6.0;
    final failurePenalty = p.consecutiveQuotaFailures * 12.0;
    final base = switch (cap) {
      AgentCapability.coordination => p.isLocal ? 120.0 : 40.0,
      AgentCapability.qa =>
        (p.isLocal ? 85.0 : 60.0) + p.reasoningAbility * 0.4,
      AgentCapability.vision =>
        (p.visionSupport ? 50.0 : -100.0) + p.reasoningAbility * 0.5,
      AgentCapability.coding => p.codingAbility.toDouble(),
      AgentCapability.design =>
        p.reasoningAbility * 0.7 + (p.visionSupport ? 25.0 : 0.0),
      AgentCapability.research => p.reasoningAbility * 0.8,
      AgentCapability.tooling =>
        p.codingAbility * 0.7 + (p.toolCallingSupport ? 20.0 : 0.0),
    };
    return base + quotaBonus + p.priorityBias - costPenalty - failurePenalty;
  }
}
