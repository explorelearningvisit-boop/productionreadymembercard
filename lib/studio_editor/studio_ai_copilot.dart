import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../services/ai_alert_service.dart';
import 'features/orchestrator/model_capability_registry.dart';
import 'studio_bridge_lint.dart';
import 'studio_collab.dart';
import 'studio_controller.dart';

/// Available AI execution backends & model presets inside the BAD GYM Toolbar.
enum StudioAiModelId {
  geminiHydrogen(
    label: 'Gemini 4 Hydrogen',
    shortLabel: 'Hydrogen',
    provider: 'antigem',
    defaultModel: 'google/gemini-4-hydrogen',
    supportsVision: true,
  ),
  geminiHelium(
    label: 'Gemini Helium',
    shortLabel: 'Helium',
    provider: 'antigem',
    defaultModel: 'google/gemini-helium',
    supportsVision: true,
  ),
  geminiFlash(
    label: 'Gemini 3.8 Flash',
    shortLabel: 'Gemini Flash',
    provider: 'gemini',
    defaultModel: 'gemini-3.8-flash',
    supportsVision: true,
  ),
  geminiPro(
    label: 'Gemini 3.1 Pro',
    shortLabel: 'Gemini Pro',
    provider: 'gemini',
    defaultModel: 'gemini-3.1-pro-preview',
    supportsVision: true,
  ),
  claudeSonnet(
    label: 'Claude Opus 5.5 / Sonnet',
    shortLabel: 'Claude',
    provider: 'anthropic',
    defaultModel: 'claude-3-7-sonnet-latest',
    supportsVision: true,
  ),
  gpt4o(
    label: 'Codex GPT-6 Luna',
    shortLabel: 'GPT-4o',
    provider: 'openai',
    defaultModel: 'gpt-6-luna',
    supportsVision: true,
  ),
  termuxBridge(
    label: 'AntiGem Bridge :8765',
    shortLabel: 'Termux Bridge',
    provider: 'termux',
    defaultModel: 'google/gemini-4-hydrogen',
    supportsVision: true,
  ),
  customEndpoint(
    label: 'Custom OpenAI API',
    shortLabel: 'Custom URL',
    provider: 'custom',
    defaultModel: 'google/gemini-4-hydrogen',
    supportsVision: true,
  );

  const StudioAiModelId({
    required this.label,
    required this.shortLabel,
    required this.provider,
    required this.defaultModel,
    required this.supportsVision,
  });

  final String label;
  final String shortLabel;
  final String provider;
  final String defaultModel;
  final bool supportsVision;
}

/// Curated fallback catalog mirroring AntiGem's active CLI & Antigravity
/// models with benchmark ratings, speed tags & token cost indicators.
const List<Map<String, dynamic>> kSeededAntiGemModels = [
  {
    'id': 'gemini-3.5-flash-lite',
    'name': 'Gemini 3.5 Flash-Lite',
    'agent': 'gemini',
    'cliTool': 'gemini-vision',
    'rating': 9.9,
    'badge': 'Live Vision ✓',
    'speed': 'Turbo',
    'costTier': 'Low Tok · Active',
  },
  {
    'id': 'nvidia/nemotron-3.5-super-vl-120b-a12b',
    'name': 'NVIDIA Nemotron 3.5 Super VL',
    'agent': 'nvidia',
    'cliTool': 'noca-nim',
    'rating': 9.8,
    'badge': 'NOCA 120B VL ✓',
    'speed': 'Deep',
    'costTier': 'NVIDIA NIM · Active',
  },
  {
    'id': 'google/gemini-4-hydrogen',
    'name': 'Gemini 4 Hydrogen',
    'agent': 'antigem',
    'cliTool': 'opencode',
    'rating': 9.9,
    'badge': '#1 Top Flagship',
    'speed': 'Deep',
    'costTier': 'Pro · Low Tok',
  },
  {
    'id': 'google/gemini-helium',
    'name': 'Gemini Helium',
    'agent': 'antigem',
    'cliTool': 'opencode',
    'rating': 9.7,
    'badge': '#2 Visual Pro',
    'speed': 'Fast',
    'costTier': 'Pro',
  },
  {
    'id': 'gpt-6-luna',
    'name': 'Codex GPT-6 Luna',
    'agent': 'codex',
    'cliTool': 'codex',
    'rating': 9.6,
    'badge': 'Top Code',
    'speed': 'Deep',
    'costTier': 'Codex Free',
  },
  {
    'id': 'google/gemini-3.8-flash',
    'name': 'Gemini 3.8 Flash',
    'agent': 'gemini',
    'cliTool': 'opencode',
    'rating': 9.5,
    'badge': '#3 Balanced',
    'speed': 'Fast',
    'costTier': 'Low Tok',
  },
  {
    'id': 'google/gemini-4-neon',
    'name': 'Gemini 4 Neon',
    'agent': 'antigem',
    'cliTool': 'opencode',
    'rating': 9.4,
    'badge': 'Neon UI',
    'speed': 'Fast',
    'costTier': 'Pro',
  },
  {
    'id': 'opencode/deepseek-v4.1-flash-free',
    'name': 'DeepSeek V4.1 Flash',
    'agent': 'opencode',
    'cliTool': 'opencode',
    'rating': 9.4,
    'badge': 'Free Top',
    'speed': 'Fast',
    'costTier': 'Free',
  },
  {
    'id': 'openai/gpt-6-astra-ultrafast',
    'name': 'GPT-6 Astra Ultrafast',
    'agent': 'opencode',
    'cliTool': 'opencode',
    'rating': 9.3,
    'badge': 'Turbo #1',
    'speed': 'Turbo',
    'costTier': 'Low Tok',
  },
  {
    'id': 'opencode/muse-ember-1.1-free',
    'name': 'Muse Ember 1.1',
    'agent': 'opencode',
    'cliTool': 'opencode',
    'rating': 9.1,
    'badge': 'Free UI',
    'speed': 'Fast',
    'costTier': 'Free',
  },
];

/// One completed or running command turn inside the in-app AI Copilot history.
class AiCopilotTurn {
  const AiCopilotTurn({
    required this.id,
    required this.prompt,
    required this.targetId,
    required this.modelLabel,
    required this.opsCount,
    required this.savedTokensPercent,
    required this.summary,
    required this.timestampMs,
    this.isError = false,
  });

  final String id;
  final String prompt;
  final String targetId;
  final String modelLabel;
  final int opsCount;
  final int savedTokensPercent;
  final String summary;
  final int timestampMs;
  final bool isError;
}

/// In-App Multi-Model AI Copilot + Scoped `DESIGN_IR` Live Patcher +
/// Optional Termux Loopback Bridge (`http://127.0.0.1:8765`).
class StudioAiCopilotEngine extends ChangeNotifier {
  StudioAiCopilotEngine._();

  static final StudioAiCopilotEngine instance = StudioAiCopilotEngine._();
  static const MethodChannel _channel = MethodChannel('bad_gym/asset_picker');

  StudioAiModelId _selectedModel = StudioAiModelId.geminiHydrogen;
  String _geminiKey = '';
  String _openAiKey = '';
  String _anthropicKey = '';
  String _customEndpointUrl = 'https://openrouter.ai/api/v1/chat/completions';
  String _customApiKey = '';
  String _customModelName = 'google/gemini-3.8-flash';
  String _termuxBridgeUrl = 'http://127.0.0.1:8765';
  String _selectedCliTool = 'auto';
  String _selectedLiveModelId = 'google/gemini-4-hydrogen';
  String _thinkingEffort = 'high';
  bool _turboMode = false;
  bool _fullAccess = true;
  String _executionMode = 'auto';
  bool _bridgeOnline = false;
  bool _inAppAgentOnline = false;
  bool _bridgeProbing = false;
  Map<String, bool> _bridgeCliTools = const {};
  List<Map<String, dynamic>> _liveModels = kSeededAntiGemModels;
  String _accountLabel = 'AntiGem Local';
  int _memoryFileCount = 0;
  int _memoryTokens = 0;
  String _repoVersion = '';
  String _repoHead = '';
  String _sessionTitle = 'BAD GYM · AntiGem Live Copilot';
  String _sessionId = '';
  int _archivedContextFiles = 0;
  int _compressedContextTokens = 0;
  Map<String, bool> _authReady = const {};
  bool _autoSendVoice = true;
  String _lastVoiceTranscript = '';
  bool _allowLocalHeuristicFallback = true;

  bool _configLoaded = false;
  int _activeJobCount = 0;
  String _lastDispatchedKey = '';
  int _lastDispatchedMs = 0;
  double _progress = 0.0;
  String _stageLabel = 'Ready';
  String? _lastError;
  int _lastScopedTokens = 0;
  int _lastSavedPercent = 0;
  String? _referenceImagePath;
  bool _isVoiceListening = false;
  String _voicePartialText = '';
  double _voiceRms = 0.0;
  int _voiceDurationSec = 0;
  Timer? _voiceTimer;
  Timer? _autoReconnectTimer;
  final List<String> _liveWorkLog = [];
  final List<AiCopilotTurn> _history = [];

  StudioAiModelId get selectedModel => _selectedModel;
  String get geminiKey => _geminiKey;
  String get openAiKey => _openAiKey;
  String get anthropicKey => _anthropicKey;
  String get customEndpointUrl => _customEndpointUrl;
  String get customApiKey => _customApiKey;
  String get customModelName => _customModelName;
  String get termuxBridgeUrl => _termuxBridgeUrl;
  String get selectedCliTool => _selectedCliTool;
  String get selectedLiveModelId => _selectedLiveModelId;
  String get thinkingEffort => _thinkingEffort;
  bool get turboMode => _turboMode;
  bool get fullAccess => _fullAccess;
  String get executionMode => _executionMode;
  bool get bridgeOnline => _bridgeOnline;
  bool get inAppAgentOnline => _inAppAgentOnline;
  bool get bridgeProbing => _bridgeProbing;
  Map<String, bool> get bridgeCliTools => Map.unmodifiable(_bridgeCliTools);
  List<Map<String, dynamic>> get liveModels => List.unmodifiable(_liveModels);
  String get accountLabel => _accountLabel;
  int get memoryFileCount => _memoryFileCount;
  int get memoryTokens => _memoryTokens;
  String get repoVersion => _repoVersion;
  String get repoHead => _repoHead;
  String get sessionTitle => _sessionTitle;
  String get sessionId => _sessionId;
  int get archivedContextFiles => _archivedContextFiles;
  int get compressedContextTokens => _compressedContextTokens;
  Map<String, bool> get authReady => Map.unmodifiable(_authReady);
  bool get autoSendVoice => _autoSendVoice;
  String get lastVoiceTranscript => _lastVoiceTranscript;
  bool get allowLocalHeuristicFallback => _allowLocalHeuristicFallback;

  bool get isBusy => _activeJobCount > 0;
  int get activeJobCount => _activeJobCount;
  double get progress => _progress;
  String get stageLabel => _stageLabel;
  String? get lastError => _lastError;
  int get lastScopedTokens => _lastScopedTokens;
  int get lastSavedPercent => _lastSavedPercent;
  String? get referenceImagePath => _referenceImagePath;
  bool get isVoiceListening => _isVoiceListening;
  String get voicePartialText => _voicePartialText;
  double get voiceRms => _voiceRms;
  int get voiceDurationSec => _voiceDurationSec;
  List<String> get liveWorkLog => List.unmodifiable(_liveWorkLog);
  List<AiCopilotTurn> get history => List.unmodifiable(_history);

  bool get hasProgressBanner => _activeJobCount > 0 || _history.isNotEmpty;

  void _logWork(String step) {
    _liveWorkLog.insert(0, step);
    if (_liveWorkLog.length > 6) _liveWorkLog.removeLast();
  }

  void _beginJob(String stage) {
    _activeJobCount++;
    _lastError = null;
    _progress = 0.14;
    _stageLabel = stage;
    _logWork(stage);
    notifyListeners();
  }

  /// Ensures AntiGem Bridge auto-connects on launch & panel open with low-overhead 30s backoff.
  void startAutoBridgeLoop() {
    probeTermuxBridge();
    _autoReconnectTimer?.cancel();
    _autoReconnectTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!_bridgeOnline && !_bridgeProbing) {
        probeTermuxBridge();
      }
    });
  }

  void stopAutoBridgeLoop() {
    _autoReconnectTimer?.cancel();
    _autoReconnectTimer = null;
  }

  void _endJob() {
    if (_activeJobCount > 0) _activeJobCount--;
    notifyListeners();
  }

  String activeKeyFor(StudioAiModelId model) => switch (model) {
    StudioAiModelId.geminiHydrogen ||
    StudioAiModelId.geminiHelium ||
    StudioAiModelId.termuxBridge => 'local',
    StudioAiModelId.geminiFlash || StudioAiModelId.geminiPro => _geminiKey,
    StudioAiModelId.claudeSonnet => _anthropicKey,
    StudioAiModelId.gpt4o => _openAiKey,
    StudioAiModelId.customEndpoint => _customApiKey,
  };

  void setSelectedModel(StudioAiModelId model) {
    if (_selectedModel == model) return;
    _selectedModel = model;
    if (model == StudioAiModelId.geminiHydrogen) {
      _selectedLiveModelId = 'google/gemini-4-hydrogen';
    } else if (model == StudioAiModelId.geminiHelium) {
      _selectedLiveModelId = 'google/gemini-helium';
    } else if (model == StudioAiModelId.geminiFlash) {
      _selectedLiveModelId = 'google/gemini-3.8-flash';
    } else if (model == StudioAiModelId.geminiPro) {
      _selectedLiveModelId = 'google/gemini-3.1-pro-preview';
    } else if (model == StudioAiModelId.gpt4o) {
      _selectedLiveModelId = 'gpt-6-luna';
    }
    notifyListeners();
    saveConfig();
  }

  void setSelectedCliTool(String cliTool) {
    final normalized = cliTool.trim().toLowerCase();
    if (!const [
      'auto',
      'claude',
      'opencode',
      'codex',
      'agy',
    ].contains(normalized)) {
      return;
    }
    if (_selectedCliTool == normalized) return;
    _selectedCliTool = normalized;
    notifyListeners();
    saveConfig();
  }

  void setSelectedLiveModelId(String modelId, {String? cliTool}) {
    final cleaned = modelId.trim();
    if (cleaned.isEmpty) return;
    _selectedLiveModelId = cleaned;
    if (cliTool != null && cliTool.isNotEmpty) {
      _selectedCliTool = cliTool;
    }
    if (cleaned.contains('hydrogen')) {
      _selectedModel = StudioAiModelId.geminiHydrogen;
    } else if (cleaned.contains('helium')) {
      _selectedModel = StudioAiModelId.geminiHelium;
    }
    notifyListeners();
    saveConfig();
  }

  void setThinkingEffort(String level) {
    final norm = level.trim().toLowerCase();
    if (!const ['low', 'medium', 'high', 'xhigh', 'max'].contains(norm)) {
      return;
    }
    if (_thinkingEffort == norm) return;
    _thinkingEffort = norm;
    notifyListeners();
    saveConfig();
  }

  void setTurboMode(bool value) {
    if (_turboMode == value) return;
    _turboMode = value;
    notifyListeners();
    saveConfig();
  }

  void setFullAccess(bool value) {
    if (_fullAccess == value) return;
    _fullAccess = value;
    _executionMode = value ? 'auto' : 'acceptEdits';
    notifyListeners();
    saveConfig();
  }

  void setExecutionMode(String mode) {
    if (!const ['auto', 'acceptEdits', 'plan'].contains(mode)) return;
    _executionMode = mode;
    if (mode == 'auto') _fullAccess = true;
    if (mode == 'plan') _fullAccess = false;
    notifyListeners();
    saveConfig();
  }

  void setAutoSendVoice(bool value) {
    if (_autoSendVoice == value) return;
    _autoSendVoice = value;
    notifyListeners();
  }

  /// Clears stored voice transcript preview after syncing into text controller.
  void consumeLastVoiceTranscript() {
    _lastVoiceTranscript = '';
  }

  void updateCredentials({
    String? geminiKey,
    String? openAiKey,
    String? anthropicKey,
    String? customEndpointUrl,
    String? customApiKey,
    String? customModelName,
    String? termuxBridgeUrl,
    String? selectedCliTool,
    bool? allowLocalHeuristicFallback,
  }) {
    if (geminiKey != null) _geminiKey = geminiKey.trim();
    if (openAiKey != null) _openAiKey = openAiKey.trim();
    if (anthropicKey != null) _anthropicKey = anthropicKey.trim();
    if (customEndpointUrl != null && customEndpointUrl.trim().isNotEmpty) {
      _customEndpointUrl = customEndpointUrl.trim();
    }
    if (customApiKey != null) _customApiKey = customApiKey.trim();
    if (customModelName != null && customModelName.trim().isNotEmpty) {
      _customModelName = customModelName.trim();
    }
    if (termuxBridgeUrl != null && termuxBridgeUrl.trim().isNotEmpty) {
      _termuxBridgeUrl = termuxBridgeUrl.trim();
    }
    if (selectedCliTool != null &&
        const [
          'auto',
          'claude',
          'opencode',
          'codex',
        ].contains(selectedCliTool.trim().toLowerCase())) {
      _selectedCliTool = selectedCliTool.trim().toLowerCase();
    }
    if (allowLocalHeuristicFallback != null) {
      _allowLocalHeuristicFallback = allowLocalHeuristicFallback;
    }
    notifyListeners();
    saveConfig();
  }

  void setReferenceImagePath(String? path) {
    _referenceImagePath = (path != null && path.trim().isEmpty) ? null : path;
    notifyListeners();
  }

  Future<void> loadConfig() async {
    if (_configLoaded) return;
    _configLoaded = true;
    try {
      final raw = await _channel.invokeMethod<String>('loadAiCopilotConfig');
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return;
      final modelName = map['selectedModel'] as String?;
      if (modelName != null) {
        _selectedModel = StudioAiModelId.values.firstWhere(
          (m) => m.name == modelName,
          orElse: () => _selectedModel,
        );
      }
      _geminiKey = (map['geminiKey'] as String?) ?? '';
      _openAiKey = (map['openAiKey'] as String?) ?? '';
      _anthropicKey = (map['anthropicKey'] as String?) ?? '';
      _customEndpointUrl =
          (map['customEndpointUrl'] as String?) ?? _customEndpointUrl;
      _customApiKey = (map['customApiKey'] as String?) ?? '';
      _customModelName =
          (map['customModelName'] as String?) ?? _customModelName;
      _termuxBridgeUrl =
          (map['termuxBridgeUrl'] as String?) ?? _termuxBridgeUrl;
      _selectedCliTool =
          (map['selectedCliTool'] as String?) ?? _selectedCliTool;
      _selectedLiveModelId =
          (map['selectedLiveModelId'] as String?) ?? _selectedLiveModelId;
      _thinkingEffort = (map['thinkingEffort'] as String?) ?? _thinkingEffort;
      _turboMode = (map['turboMode'] as bool?) ?? _turboMode;
      _fullAccess = (map['fullAccess'] as bool?) ?? _fullAccess;
      _executionMode = (map['executionMode'] as String?) ?? _executionMode;
      _allowLocalHeuristicFallback =
          (map['allowLocalHeuristicFallback'] as bool?) ?? true;
      notifyListeners();
    } on MissingPluginException {
      // Headless / test environment.
    } catch (_) {}
  }

  Future<void> saveConfig() async {
    try {
      final payload = jsonEncode({
        'selectedModel': _selectedModel.name,
        'geminiKey': _geminiKey,
        'openAiKey': _openAiKey,
        'anthropicKey': _anthropicKey,
        'customEndpointUrl': _customEndpointUrl,
        'customApiKey': _customApiKey,
        'customModelName': _customModelName,
        'termuxBridgeUrl': _termuxBridgeUrl,
        'selectedCliTool': _selectedCliTool,
        'selectedLiveModelId': _selectedLiveModelId,
        'thinkingEffort': _thinkingEffort,
        'turboMode': _turboMode,
        'fullAccess': _fullAccess,
        'executionMode': _executionMode,
        'allowLocalHeuristicFallback': _allowLocalHeuristicFallback,
      });
      await _channel.invokeMethod<void>('saveAiCopilotConfig', {
        'json': payload,
      });
    } on MissingPluginException {
      // Test environment.
    } catch (_) {}
  }

  /// Probes `$_termuxBridgeUrl/health` and falls back to the built-in Studio
  /// Agent loopback (`127.0.0.1:8766/health`) so Copilot accurately reports
  /// live vision/bridge status even when Termux bridge :8765 is idle.
  Future<bool> probeTermuxBridge() async {
    if (_bridgeProbing) return _bridgeOnline || _inAppAgentOnline;
    _bridgeProbing = true;
    notifyListeners();
    try {
      final uri = Uri.parse('$_termuxBridgeUrl/health');
      final raw = await _getJson(uri, timeoutSeconds: 4);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final ok = decoded['ok'] == true || decoded['status'] == 'ok';
      final toolsRaw = decoded['tools'] as Map? ?? const {};
      final parsedTools = <String, bool>{};
      for (final entry in toolsRaw.entries) {
        parsedTools[entry.key.toString()] = entry.value == true;
      }
      final telem = decoded['telemetry'] as Map?;
      if (telem != null) {
        final acct = telem['account']?.toString() ?? '';
        final tier = telem['tier']?.toString() ?? '';
        if (acct.isNotEmpty) {
          _accountLabel = tier.isNotEmpty ? '$acct ($tier)' : acct;
        }
        _repoVersion = telem['pubspecVersion']?.toString() ?? _repoVersion;
        _repoHead = telem['repoHead']?.toString() ?? _repoHead;
        _sessionTitle = telem['sessionTitle']?.toString() ?? _sessionTitle;
        _sessionId = telem['sessionId']?.toString() ?? _sessionId;
        final authRaw = telem['auth'] as Map?;
        if (authRaw != null) {
          _authReady = {
            for (final entry in authRaw.entries)
              entry.key.toString(): entry.value == true,
          };
        }
        final mem = telem['memory'] as Map?;
        if (mem != null) {
          _memoryFileCount = (mem['fileCount'] as num?)?.toInt() ?? 0;
          _memoryTokens = (mem['approxTokens'] as num?)?.toInt() ?? 0;
          _archivedContextFiles =
              (mem['archivedContextFiles'] as num?)?.toInt() ?? 0;
          _compressedContextTokens =
              (mem['compressedContextTokens'] as num?)?.toInt() ?? 0;
        }
      }
      final modelsRaw = decoded['models'] as List?;
      if (modelsRaw != null && modelsRaw.isNotEmpty) {
        _liveModels = modelsRaw
            .whereType<Map>()
            .map((m) => Map<String, dynamic>.from(m))
            .toList();
      }
      _bridgeOnline = ok;
      // Only the :8765 Termux bridge responded here; the local Studio
      // agent loopback (:8766) was not verified.
      _inAppAgentOnline = false;
      _bridgeCliTools = parsedTools;
      ModelCapabilityRegistry.instance.syncFromBridgeState(
        bridgeOnline: ok,
        cliTools: parsedTools,
        authReady: _authReady,
      );
      return ok;
    } catch (_) {
      _bridgeOnline = false;
      try {
        final rawLocal = await _getJson(
          Uri.parse('http://127.0.0.1:8766/health'),
          timeoutSeconds: 2,
        );
        final decLocal = jsonDecode(rawLocal) as Map<String, dynamic>;
        _inAppAgentOnline =
            decLocal['ok'] == true ||
            decLocal['edition'] != null ||
            decLocal['port'] == 8766;
      } catch (_) {
        _inAppAgentOnline = false;
      }
      ModelCapabilityRegistry.instance.syncFromBridgeState(
        bridgeOnline: _inAppAgentOnline,
      );
      return _inAppAgentOnline;
    } finally {
      _bridgeProbing = false;
      notifyListeners();
    }
  }

  /// Fetches full live model catalog (`opencode models` + Antigravity/Codex/Claude).
  Future<void> refreshLiveModels() async {
    try {
      final raw = await _getJson(
        Uri.parse('$_termuxBridgeUrl/models?refresh=1'),
        timeoutSeconds: 8,
      );
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = decoded['models'] as List?;
      if (list != null && list.isNotEmpty) {
        _liveModels = list
            .whereType<Map>()
            .map((m) => Map<String, dynamic>.from(m))
            .toList();
        _bridgeOnline = true;
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Runs a short visual/code command scoped to the currently tapped component
  /// (plus optional uploaded reference image) and animates the Live AI Cursor
  /// while locking the canvas and logging a Team Audit entry.
  Future<AiCopilotTurn> runCommand(
    LayoutDebugController ctrl,
    String rawCommand, {
    bool forceLocalHeuristic = false,
    String? voiceTranscript,
  }) async {
    final prompt = rawCommand.trim();
    if (prompt.isEmpty) {
      return AiCopilotTurn(
        id: 'empty',
        prompt: '',
        targetId: ctrl.selectedId ?? 'Canvas',
        modelLabel: _selectedModel.shortLabel,
        opsCount: 0,
        savedTokensPercent: 0,
        summary: 'कृपया छोटा कमांड लिखें।',
        timestampMs: DateTime.now().millisecondsSinceEpoch,
        isError: true,
      );
    }

    final targetId = ctrl.selectedId ?? 'Canvas';
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final dedupKey = '$targetId::${prompt.toLowerCase()}';
    if (dedupKey == _lastDispatchedKey && (nowMs - _lastDispatchedMs) < 5000) {
      if (_history.isNotEmpty) return _history.first;
    }
    _lastDispatchedKey = dedupKey;
    _lastDispatchedMs = nowMs;

    _beginJob('Step 1/4 · Scoping $targetId context & layers...');

    final scoped = StudioBridgeEngine.exportScopedElementContext(
      ctrl,
      prompt: prompt,
      hasReferenceImage: _referenceImagePath != null,
    );
    final tokenStats =
        scoped['tokenStats'] as Map<String, dynamic>? ?? const {};
    _lastScopedTokens = (tokenStats['scopedTokens'] as num?)?.toInt() ?? 0;
    _lastSavedPercent = (tokenStats['savedPercent'] as num?)?.toInt() ?? 0;

    try {
      String? refBase64;
      String? refMime;
      if (_referenceImagePath != null) {
        _progress = 0.30;
        _stageLabel = 'Step 2/4 · Encoding Reference UI...';
        _logWork(_stageLabel);
        notifyListeners();
        final loaded = await _loadReferenceImageBase64(_referenceImagePath!);
        if (loaded != null) {
          refBase64 = loaded.$1;
          refMime = loaded.$2;
        }
      }

      List<Map<String, dynamic>> ops;
      String engineSummary;
      var matchedExplicitJson = false;
      final key = activeKeyFor(_selectedModel);

      // If API key is blank for Gemini/Claude/GPT, auto-probe & route via AntiGem Bridge if online!
      if (!forceLocalHeuristic &&
          _selectedModel != StudioAiModelId.termuxBridge &&
          key.isEmpty &&
          !_bridgeOnline) {
        await probeTermuxBridge();
      }
      final routeViaBridge =
          !forceLocalHeuristic &&
          (_selectedModel == StudioAiModelId.termuxBridge ||
              _selectedModel == StudioAiModelId.geminiHydrogen ||
              _selectedModel == StudioAiModelId.geminiHelium ||
              (key.isEmpty && _bridgeOnline));

      if (forceLocalHeuristic || (!routeViaBridge && key.isEmpty)) {
        _progress = 0.62;
        _stageLabel = 'Step 2/4 · Analyzing Layer Context & Diagnostics...';
        _logWork(_stageLabel);
        notifyListeners();
        if (StudioBridgeEngine.isDiagnosticPrompt(prompt)) {
          ops = const [];
          matchedExplicitJson = true;
          engineSummary = StudioBridgeEngine.buildDiagnosticReport(
            ctrl,
            prompt,
          );
        } else {
          ops = StudioBridgeEngine.buildLocalHeuristicPatch(ctrl, prompt);
          if (ops.isEmpty &&
              StudioBridgeEngine.isConversationalPrompt(prompt)) {
            matchedExplicitJson = true;
            engineSummary = _bridgeOnline
                ? 'AntiGem Bridge तैयार है — कोई UI कमांड या सवाल बोलें।'
                : 'Local Context Copilot ऑनलाइन है! Termux में bridge चल रहा हो तो Auto-Connect दबाएं या सीधे UI कमांड बोलें (e.g. "glass 18dp", "kya khula hai").';
          } else {
            engineSummary = key.isEmpty && !forceLocalHeuristic
                ? (_inAppAgentOnline
                      ? 'Local Smart Engine (${_selectedModel.shortLabel} · Studio :8766 ON)'
                      : 'Local Smart Engine (${_selectedModel.shortLabel} · Termux :8765 Idle)')
                : 'Local Instant Engine';
          }
        }
      } else {
        _progress = 0.56;
        _stageLabel =
            'Step 2/4 · Running ${routeViaBridge ? "AntiGem (${_selectedModel.shortLabel})" : _selectedModel.shortLabel}...';
        _logWork(_stageLabel);
        notifyListeners();
        final rawText = await _dispatchToBackend(
          scoped: scoped,
          prompt: prompt,
          refBase64: refBase64,
          refMime: refMime,
          preferBridge: routeViaBridge,
        );
        _progress = 0.80;
        _stageLabel = 'Step 3/4 · Applying DESIGN_IR Changes...';
        _logWork(_stageLabel);
        notifyListeners();
        final parsed = _extractPatchOpsFromResponse(rawText, targetId);
        ops = parsed.$1;
        engineSummary = parsed.$2;
        matchedExplicitJson = parsed.$3;
      }

      if (!matchedExplicitJson && ops.isEmpty) {
        ops = _allowLocalHeuristicFallback
            ? StudioBridgeEngine.buildLocalHeuristicPatch(ctrl, prompt)
            : const [];
      }

      final int appliedCount;
      if (ops.isEmpty) {
        appliedCount = 0;
      } else {
        _progress = 0.88;
        _stageLabel = 'AI Cursor Locking & Dragging...';
        notifyListeners();

        appliedCount = await StudioCollabEngine.instance
            .executeAnimatedCursorOps(
              ctrl,
              ops,
              source: voiceTranscript != null ? 'voice' : 'ai',
              prompt: prompt,
              voiceTranscript: voiceTranscript,
              summaryOverride: '$engineSummary · $prompt',
            );
      }

      final turn = AiCopilotTurn(
        id: 'turn_${DateTime.now().millisecondsSinceEpoch}',
        prompt: prompt,
        targetId: targetId,
        modelLabel: _selectedModel.shortLabel,
        opsCount: appliedCount,
        savedTokensPercent: _lastSavedPercent,
        summary: appliedCount == 0
            ? engineSummary
            : '$engineSummary · $appliedCount बदलाव · $_lastSavedPercent% टोकन बचे',
        timestampMs: DateTime.now().millisecondsSinceEpoch,
      );
      _history.insert(0, turn);
      if (_history.length > 20) _history.removeLast();

      _progress = 1.0;
      _stageLabel = appliedCount == 0
          ? 'Ready ($targetId)'
          : 'Unlocked · $appliedCount ops ($targetId)';
      notifyListeners();
      return turn;
    } catch (e) {
      if (_allowLocalHeuristicFallback) {
        final fallbackOps = StudioBridgeEngine.buildLocalHeuristicPatch(
          ctrl,
          prompt,
        );
        final applied = fallbackOps.isEmpty
            ? 0
            : await StudioCollabEngine.instance.executeAnimatedCursorOps(
                ctrl,
                fallbackOps,
                source: voiceTranscript != null ? 'voice' : 'ai',
                prompt: prompt,
                voiceTranscript: voiceTranscript,
                summaryOverride: 'Local Fallback · $prompt',
              );
        final isRefused =
            '$e'.contains('Connection refused') || '$e'.contains('errno = 111');
        final friendlySummary = isRefused
            ? 'Termux Bridge बंद है — Local Fallback से $applied बदलाव। Bridge चालू करने के लिए Termux में चलाएं: bash tool/start_bridge.sh --bg'
            : 'Backend ऑफ़लाइन/एरर -> Local Fallback से $applied बदलाव ($e)';
        final turn = AiCopilotTurn(
          id: 'turn_${DateTime.now().millisecondsSinceEpoch}',
          prompt: prompt,
          targetId: targetId,
          modelLabel: '${_selectedModel.shortLabel} -> Local',
          opsCount: applied,
          savedTokensPercent: _lastSavedPercent,
          summary: friendlySummary,
          timestampMs: DateTime.now().millisecondsSinceEpoch,
          isError: true,
        );
        _history.insert(0, turn);
        _lastError = '$e';
        _progress = 1.0;
        _stageLabel = 'Fallback Applied ($applied ops)';
        notifyListeners();
        return turn;
      }

      _lastError = '$e';
      _progress = 0.0;
      _stageLabel = 'Error';
      final errTurn = AiCopilotTurn(
        id: 'err_${DateTime.now().millisecondsSinceEpoch}',
        prompt: prompt,
        targetId: targetId,
        modelLabel: _selectedModel.shortLabel,
        opsCount: 0,
        savedTokensPercent: _lastSavedPercent,
        summary: 'Error: $e',
        timestampMs: DateTime.now().millisecondsSinceEpoch,
        isError: true,
      );
      _history.insert(0, errTurn);
      notifyListeners();
      return errTurn;
    } finally {
      _endJob();
    }
  }

  /// Starts in-app Voice Command capture via Android SpeechRecognizer, notifies
  /// connected collaborators (`speaking`), and executes spoken prompt live.
  Future<String?> startVoiceCommand(
    LayoutDebugController ctrl, {
    String locale = 'en-IN',
  }) async {
    if (_isVoiceListening) return null;
    _isVoiceListening = true;
    _voicePartialText = '';
    _voiceRms = 0.0;
    _voiceDurationSec = 0;
    _voiceTimer?.cancel();
    _voiceTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_isVoiceListening) {
        _voiceDurationSec++;
        notifyListeners();
      }
    });
    _stageLabel = '🎙️ Mic ON · बोलिए (Stop दबाकर भेजें)...';
    _logWork('Mic ON ($locale)');
    notifyListeners();
    StudioCollabEngine.instance.broadcastVoiceStatus(
      true,
      selectedId: ctrl.selectedId,
    );

    AiAlertService.instance.onVoicePartial = (partial) {
      _voicePartialText = partial;
      notifyListeners();
    };
    AiAlertService.instance.onVoiceRms = (rms) {
      _voiceRms = rms;
      notifyListeners();
    };
    AiAlertService.instance.onVoiceState = (active) {
      if (!active && _isVoiceListening) {
        _isVoiceListening = false;
        _voiceRms = 0.0;
        _voiceTimer?.cancel();
        notifyListeners();
      }
    };
    AiAlertService.instance.onVoiceError = (_) {
      _isVoiceListening = false;
      _voiceRms = 0.0;
      _voiceTimer?.cancel();
      _voicePartialText = '';
      notifyListeners();
    };

    try {
      final spoken = await _channel.invokeMethod<String>('startVoiceCommand', {
        'locale': locale,
      });
      _isVoiceListening = false;
      _voiceRms = 0.0;
      _voiceTimer?.cancel();
      _voicePartialText = '';
      StudioCollabEngine.instance.broadcastVoiceStatus(
        false,
        transcript: spoken,
        selectedId: ctrl.selectedId,
      );
      notifyListeners();
      if (spoken != null && spoken.trim().isNotEmpty) {
        final clean = spoken.trim();
        if (_autoSendVoice) {
          // Do NOT leave duplicate spoken text in the input box after auto-dispatch.
          _lastVoiceTranscript = '';
          _logWork('Voice Sent (${clean.length} chars)');
          await runCommand(ctrl, clean, voiceTranscript: clean);
        } else {
          _lastVoiceTranscript = clean;
          _stageLabel = 'Voice Ready · Send दबाएं';
          notifyListeners();
        }
      } else {
        _stageLabel = 'Mic OFF';
        notifyListeners();
      }
      return spoken;
    } on MissingPluginException {
      _isVoiceListening = false;
      _voiceRms = 0.0;
      _voiceTimer?.cancel();
      _voicePartialText = '';
      StudioCollabEngine.instance.broadcastVoiceStatus(false);
      notifyListeners();
      return null;
    } catch (_) {
      _isVoiceListening = false;
      _voiceRms = 0.0;
      _voiceTimer?.cancel();
      _voicePartialText = '';
      StudioCollabEngine.instance.broadcastVoiceStatus(false);
      notifyListeners();
      return null;
    }
  }

  Future<void> stopVoiceCommand() async {
    _isVoiceListening = false;
    _voiceRms = 0.0;
    _voiceTimer?.cancel();
    StudioCollabEngine.instance.broadcastVoiceStatus(false);
    notifyListeners();
    try {
      await _channel.invokeMethod<void>('stopVoiceCommand');
    } catch (_) {}
  }

  /// Syncs full `DESIGN_IR` spec to the optional local Termux Bridge (`127.0.0.1:8765`).
  Future<String> syncIrToTermuxBridge(LayoutDebugController ctrl) async {
    _beginJob('Syncing DESIGN_IR -> Termux...');
    _progress = 0.45;
    notifyListeners();
    try {
      final body = jsonEncode({
        'specJson': ctrl.exportFullCodeSpecJson(),
        'bridgePayload': StudioBridgeEngine.getDeviceTelemetry(ctrl),
      });
      final resp = await _postJson(
        Uri.parse('$_termuxBridgeUrl/sync-ir'),
        body: body,
        timeoutSeconds: 8,
      );
      _progress = 1.0;
      _stageLabel = 'Synced to Termux';
      notifyListeners();
      return resp;
    } catch (e) {
      _progress = 0.0;
      _stageLabel = 'Termux Bridge Offline';
      _lastError = '$e';
      notifyListeners();
      rethrow;
    } finally {
      _endJob();
    }
  }

  Future<(String base64, String mime)?> _loadReferenceImageBase64(
    String path,
  ) async {
    try {
      Uint8List bytes;
      if (path.startsWith('assets/')) {
        final data = await rootBundle.load(path);
        bytes = data.buffer.asUint8List();
      } else {
        final f = File(path);
        if (!await f.exists()) return null;
        bytes = await f.readAsBytes();
      }
      // Guard payload size at ~1.5MB raw to stay snappy over mobile networks.
      if (bytes.length > 1600000) return null;
      final lower = path.toLowerCase();
      final mime = lower.endsWith('.jpg') || lower.endsWith('.jpeg')
          ? 'image/jpeg'
          : lower.endsWith('.webp')
          ? 'image/webp'
          : 'image/png';
      return (base64Encode(bytes), mime);
    } catch (_) {
      return null;
    }
  }

  String _systemPrompt(String targetId) =>
      'You are BAD GYM UI Copilot. Edit ONLY the target `$targetId` cleanly using StudioBridge DESIGN_IR JSON ops.\n'
      'Respond strictly with JSON object: {"summary":"short note","ops":[...]}.\n'
      'If the user asks a conversational question/greeting (e.g. "hello", "are you working") without requesting a visual change, return {"summary":"short friendly reply","ops":[]}.\n'
      'Allowed op schemas:\n'
      '- {"op":"setStyle","targetId":"$targetId","bgColor":"#RRGGBB","bgGradientEnd":"#RRGGBB","gradientAngleDeg":135,"borderColor":"#RRGGBB","borderWidth":1.5,"borderRadius":18,"blurSigma":10,"opacity":0.95,"padding":8}\n'
      '- {"op":"setTypography","targetId":"$targetId","fontSizeDelta":2,"fontWeightLevel":2,"textColor":"#RRGGBB","letterSpacingDelta":0.3}\n'
      '- {"op":"setImageFx","targetId":"$targetId","imgScale":1.2,"imgDx":0,"imgDy":0,"clipContent":true,"imgOpacity":1.0}\n'
      '- {"op":"setBgImage","targetId":"$targetId","imageSource":"assets/material_pack/inbox/PulseVault/...","fit":1,"opacity":0.88,"inside":true}\n'
      '- {"op":"setImage","targetId":"$targetId","imageSource":"assets/material_pack/inbox/PulseVault/...","clipContent":true}\n'
      '- {"op":"setSpring","targetId":"$targetId","springDrag":true,"stiffness":360,"damping":22,"hoverLift":4}\n'
      '- {"op":"setMotion","targetId":"$targetId","animType":"pulse|floatY|shimmer|glow|none","animSpeed":1.0,"tiltXDeg":4,"tiltYDeg":-4}\n'
      '- {"op":"move","targetId":"$targetId","dx":0,"dy":0} | {"op":"resize","targetId":"$targetId","widthScale":1.0,"heightScale":1.0}\n'
      '- {"op":"setText","targetId":"$targetId","text":"..."} | {"op":"autoFixContrast","targetId":"$targetId"} | {"op":"setTheme","themeName":"Emerald Pearl|Neon Iron|..."}';

  Future<String> _dispatchToBackend({
    required Map<String, dynamic> scoped,
    required String prompt,
    String? refBase64,
    String? refMime,
    bool preferBridge = false,
  }) async {
    final targetId = (scoped['target'] as Map?)?['id']?.toString() ?? 'Canvas';
    final sys = _systemPrompt(targetId);
    final userMsg = 'Command: $prompt\nScopedContext: ${jsonEncode(scoped)}';

    if (preferBridge) {
      final uri = Uri.parse('$_termuxBridgeUrl/run');
      final effectiveModel =
          (_selectedModel == StudioAiModelId.termuxBridge ||
              _selectedModel == StudioAiModelId.geminiHydrogen)
          ? _selectedLiveModelId
          : _selectedModel.defaultModel;
      final body = jsonEncode({
        'prompt': prompt,
        'cliTool': _selectedCliTool,
        'modelId': effectiveModel,
        'effort': _thinkingEffort,
        'turbo': _turboMode,
        'fullAccess': _fullAccess,
        'executionMode': _executionMode,
        'scopedContext': scoped,
        'referenceImageBase64': refBase64,
        'referenceImageMime': refMime,
      });
      final raw = await _postJson(uri, body: body, timeoutSeconds: 90);
      _bridgeOnline = true;
      return raw;
    }

    switch (_selectedModel) {
      case StudioAiModelId.geminiHydrogen:
      case StudioAiModelId.geminiHelium:
      case StudioAiModelId.termuxBridge:
        final uri = Uri.parse('$_termuxBridgeUrl/run');
        final body = jsonEncode({
          'prompt': prompt,
          'cliTool': _selectedCliTool,
          'modelId': _selectedLiveModelId,
          'effort': _thinkingEffort,
          'turbo': _turboMode,
          'fullAccess': _fullAccess,
          'executionMode': _executionMode,
          'scopedContext': scoped,
          'referenceImageBase64': refBase64,
          'referenceImageMime': refMime,
        });
        final raw = await _postJson(uri, body: body, timeoutSeconds: 90);
        _bridgeOnline = true;
        return raw;

      case StudioAiModelId.geminiFlash:
      case StudioAiModelId.geminiPro:
        final parts = <Map<String, dynamic>>[
          {'text': '$sys\n\n$userMsg'},
          if (refBase64 != null && refMime != null)
            {
              'inlineData': {'mimeType': refMime, 'data': refBase64},
            },
        ];
        final body = jsonEncode({
          'contents': [
            {'parts': parts},
          ],
          'generationConfig': {
            'responseMimeType': 'application/json',
            'temperature': 0.2,
          },
        });
        String resp;
        try {
          final uri = Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/${_selectedModel.defaultModel}:generateContent?key=$_geminiKey',
          );
          resp = await _postJson(uri, body: body);
        } on HttpException catch (e) {
          // Auto-fallback to gemini-3.8-flash if preview model returns HTTP 404.
          if (_selectedModel != StudioAiModelId.geminiFlash &&
              e.message.contains('HTTP 404')) {
            final fallbackUri = Uri.parse(
              'https://generativelanguage.googleapis.com/v1beta/models/${StudioAiModelId.geminiFlash.defaultModel}:generateContent?key=$_geminiKey',
            );
            resp = await _postJson(fallbackUri, body: body);
          } else {
            rethrow;
          }
        }
        final decoded = jsonDecode(resp) as Map<String, dynamic>;
        final cands = decoded['candidates'] as List?;
        final content = (cands?.first as Map?)?['content'] as Map?;
        final resParts = content?['parts'] as List?;
        return (resParts?.first as Map?)?['text']?.toString() ?? resp;

      case StudioAiModelId.claudeSonnet:
        final uri = Uri.parse('https://api.anthropic.com/v1/messages');
        final contentBlocks = <Map<String, dynamic>>[
          if (refBase64 != null && refMime != null)
            {
              'type': 'image',
              'source': {
                'type': 'base64',
                'media_type': refMime,
                'data': refBase64,
              },
            },
          {'type': 'text', 'text': userMsg},
        ];
        final body = jsonEncode({
          'model': _selectedModel.defaultModel,
          'max_tokens': 1024,
          'system': sys,
          'messages': [
            {'role': 'user', 'content': contentBlocks},
          ],
        });
        final resp = await _postJson(
          uri,
          body: body,
          headers: {
            'x-api-key': _anthropicKey,
            'anthropic-version': '2023-06-01',
          },
        );
        final decoded = jsonDecode(resp) as Map<String, dynamic>;
        final blocks = decoded['content'] as List?;
        return (blocks?.first as Map?)?['text']?.toString() ?? resp;

      case StudioAiModelId.gpt4o:
      case StudioAiModelId.customEndpoint:
        final isCustom = _selectedModel == StudioAiModelId.customEndpoint;
        final uri = Uri.parse(
          isCustom
              ? _customEndpointUrl
              : 'https://api.openai.com/v1/chat/completions',
        );
        final apiKey = isCustom ? _customApiKey : _openAiKey;
        final model = isCustom ? _customModelName : _selectedModel.defaultModel;
        final userContent = (refBase64 != null && refMime != null)
            ? <Map<String, dynamic>>[
                {'type': 'text', 'text': userMsg},
                {
                  'type': 'image_url',
                  'image_url': {'url': 'data:$refMime;base64,$refBase64'},
                },
              ]
            : userMsg;
        final body = jsonEncode({
          'model': model,
          'temperature': 0.2,
          'messages': [
            {'role': 'system', 'content': sys},
            {'role': 'user', 'content': userContent},
          ],
        });
        final resp = await _postJson(
          uri,
          body: body,
          headers: {'Authorization': 'Bearer $apiKey'},
        );
        final decoded = jsonDecode(resp) as Map<String, dynamic>;
        final choices = decoded['choices'] as List?;
        final msg = (choices?.first as Map?)?['message'] as Map?;
        return msg?['content']?.toString() ?? resp;
    }
  }

  /// Launches a deep Termux CLI code scan/fix + optional Git push job on
  /// `$_termuxBridgeUrl/code-task` with live capacity/thinking settings.
  Future<AiCopilotTurn> runTermuxCodeTask(
    LayoutDebugController ctrl,
    String rawCommand, {
    bool autoPush = true,
  }) async {
    final prompt = rawCommand.trim().isEmpty
        ? 'Scan lib/ for UI bugs on target ${ctrl.selectedId ?? "Canvas"}, fix cleanly, run dart format and flutter test'
        : rawCommand.trim();
    final targetId = ctrl.selectedId ?? 'Canvas';
    return _runAsyncBridgeJob(
      endpoint: '/code-task',
      prompt: prompt,
      targetId: targetId,
      startStage:
          'Starting AntiGem CLI ($_selectedLiveModelId · $_thinkingEffort)...',
      doneStagePrefix: 'CLI Done',
      maxPollSteps: 120,
      payload: {
        'prompt': prompt,
        'targetId': targetId,
        'cliTool': _selectedCliTool,
        'modelId': _selectedLiveModelId,
        'effort': _thinkingEffort,
        'turbo': _turboMode,
        'fullAccess': _fullAccess,
        'autoPush': autoPush,
      },
    );
  }

  /// Re-generates or fine-tunes the selected target's artwork on AntiGem Termux
  /// via `POST /image-task`.
  Future<AiCopilotTurn> runTermuxImageTask(
    LayoutDebugController ctrl, {
    String fineTuneMode = 'fine_tune',
    String? rawCommand,
  }) async {
    final targetId = ctrl.selectedId ?? 'Canvas';
    final ov = ctrl.selectedId != null
        ? ctrl.overrideFor(ctrl.selectedId!)
        : null;
    final assetPath =
        _referenceImagePath ?? ov?.imageSource ?? ov?.bgImageSource ?? '';
    final prompt = (rawCommand != null && rawCommand.trim().isNotEmpty)
        ? rawCommand.trim()
        : 'Fine-tune and polish 3D cutout artwork for $targetId';
    return _runAsyncBridgeJob(
      endpoint: '/image-task',
      prompt: prompt,
      targetId: targetId,
      startStage: 'Re-generating/Fine-tuning art for $targetId...',
      doneStagePrefix: 'Art Done',
      maxPollSteps: 100,
      payload: {
        'prompt': prompt,
        'targetId': targetId,
        'assetPath': assetPath,
        'fineTuneMode': fineTuneMode,
        'cliTool': _selectedCliTool,
        'modelId': _selectedLiveModelId,
        'effort': _thinkingEffort,
      },
      onJobDone: (job) {
        final newAsset = job['assetPath']?.toString() ?? '';
        if (newAsset.isNotEmpty) {
          _referenceImagePath = newAsset;
        }
      },
    );
  }

  /// Saves finalized `DESIGN_IR` into `assets/studio_default_design.json`,
  /// bumps build number, pushes to GitHub CI, downloads the APK, and launches installer.
  Future<AiCopilotTurn> runFinalizeAndBuildApk(
    LayoutDebugController ctrl, {
    String note = 'studio live finalize',
  }) async {
    final targetId = ctrl.selectedId ?? 'Canvas';
    final specJson = ctrl.exportFullCodeSpecJson();
    return _runAsyncBridgeJob(
      endpoint: '/build-apk',
      prompt: 'Finalize Design -> Build & Update APK',
      targetId: targetId,
      startStage: 'Saving DESIGN_IR & Starting APK Build...',
      doneStagePrefix: 'APK Ready',
      maxPollSteps: 220,
      payload: {'specJson': specJson, 'note': note},
    );
  }

  Future<AiCopilotTurn> _runAsyncBridgeJob({
    required String endpoint,
    required String prompt,
    required String targetId,
    required String startStage,
    required String doneStagePrefix,
    required int maxPollSteps,
    required Map<String, dynamic> payload,
    void Function(Map<String, dynamic> job)? onJobDone,
  }) async {
    _beginJob(startStage);

    try {
      final startUri = Uri.parse('$_termuxBridgeUrl$endpoint');
      final startRaw = await _postJson(
        startUri,
        body: jsonEncode(payload),
        timeoutSeconds: 15,
      );
      final startJson = jsonDecode(startRaw) as Map<String, dynamic>;
      final jobId = startJson['jobId']?.toString() ?? '';
      if (jobId.isEmpty) {
        throw const HttpException('Termux Bridge did not return a jobId');
      }

      _bridgeOnline = true;
      var status = 'queued';
      var message = 'Task queued ($jobId)';
      var cliUsed = startJson['cliTool']?.toString() ?? _selectedCliTool;
      var pushed = false;
      var commitSha = '';
      Map<String, dynamic> lastJob = const {};
      var step = 0;

      while (status != 'done' && status != 'error' && step < maxPollSteps) {
        await Future<void>.delayed(const Duration(seconds: 2));
        step++;
        final jobRaw = await _getJson(
          Uri.parse('$_termuxBridgeUrl/job/$jobId'),
          timeoutSeconds: 8,
        );
        final job = jsonDecode(jobRaw) as Map<String, dynamic>;
        lastJob = job;
        status =
            job['status']?.toString() ??
            (job['done'] == true
                ? (job['error'] != null ? 'error' : 'done')
                : status);
        message = (job['message'] ?? job['stage'])?.toString() ?? message;
        cliUsed = job['cliTool']?.toString() ?? cliUsed;
        pushed = job['pushed'] == true;
        commitSha = job['commitSha']?.toString() ?? '';
        _progress = (job['progress'] as num?)?.toDouble() ?? _progress;
        _stageLabel = '[$cliUsed] $message';
        notifyListeners();
      }

      if (status == 'error') {
        throw HttpException(message);
      }
      onJobDone?.call(lastJob);

      final pushNote = pushed && commitSha.isNotEmpty
          ? ' · Pushed ($commitSha)'
          : '';
      final turn = AiCopilotTurn(
        id: 'job_${DateTime.now().millisecondsSinceEpoch}',
        prompt: prompt,
        targetId: targetId,
        modelLabel: '$cliUsed · $_thinkingEffort',
        opsCount: pushed ? 1 : 0,
        savedTokensPercent: _lastSavedPercent,
        summary: '$message$pushNote',
        timestampMs: DateTime.now().millisecondsSinceEpoch,
      );
      _history.insert(0, turn);
      if (_history.length > 20) _history.removeLast();
      _progress = 1.0;
      _stageLabel = '$doneStagePrefix ($cliUsed)';
      notifyListeners();
      return turn;
    } catch (e) {
      _lastError = '$e';
      _progress = 0.0;
      _stageLabel = 'Bridge Error';
      final errTurn = AiCopilotTurn(
        id: 'job_err_${DateTime.now().millisecondsSinceEpoch}',
        prompt: prompt,
        targetId: targetId,
        modelLabel: 'Bridge ($_selectedCliTool)',
        opsCount: 0,
        savedTokensPercent: _lastSavedPercent,
        summary: 'AntiGem Bridge Error: $e',
        timestampMs: DateTime.now().millisecondsSinceEpoch,
        isError: true,
      );
      _history.insert(0, errTurn);
      if (_history.length > 20) _history.removeLast();
      notifyListeners();
      return errTurn;
    } finally {
      _endJob();
    }
  }

  Future<String> _getJson(Uri uri, {int timeoutSeconds = 6}) async {
    final client = HttpClient()
      ..connectionTimeout = Duration(seconds: timeoutSeconds);
    try {
      final req = await client.getUrl(uri);
      final res = await req.close().timeout(Duration(seconds: timeoutSeconds));
      final text = await res.transform(utf8.decoder).join();
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException('HTTP ${res.statusCode}: ${text.takeSafe(180)}');
      }
      return text;
    } finally {
      client.close(force: true);
    }
  }

  Future<String> _postJson(
    Uri uri, {
    required String body,
    Map<String, String> headers = const {},
    int timeoutSeconds = 25,
  }) async {
    final client = HttpClient()
      ..connectionTimeout = Duration(seconds: timeoutSeconds);
    try {
      final req = await client.postUrl(uri);
      final encoded = utf8.encode(body);
      req.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json; charset=utf-8',
      );
      req.contentLength = encoded.length;
      headers.forEach(req.headers.set);
      req.add(encoded);
      final res = await req.close().timeout(Duration(seconds: timeoutSeconds));
      final text = await res.transform(utf8.decoder).join();
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException('HTTP ${res.statusCode}: ${text.takeSafe(180)}');
      }
      return text;
    } finally {
      client.close(force: true);
    }
  }

  (List<Map<String, dynamic>>, String, bool) _extractPatchOpsFromResponse(
    String rawText,
    String fallbackTarget,
  ) {
    try {
      var cleaned = rawText.trim();
      final fence = RegExp(r'```(?:json)?\s*([\s\S]*?)```').firstMatch(cleaned);
      if (fence != null) cleaned = fence.group(1)!.trim();
      final parsed = jsonDecode(cleaned);
      if (parsed is Map<String, dynamic>) {
        final rawOps = parsed['ops'] as List? ?? const [];
        final ops = rawOps
            .whereType<Map>()
            .map((m) => Map<String, dynamic>.from(m))
            .toList();
        final summary =
            (parsed['summary'] as String?) ??
            '${_selectedModel.shortLabel} IR Patch';
        return (ops, summary, true);
      }
      if (parsed is List) {
        final ops = parsed
            .whereType<Map>()
            .map((m) => Map<String, dynamic>.from(m))
            .toList();
        return (ops, '${_selectedModel.shortLabel} IR Patch', true);
      }
    } catch (_) {
      // Fall back to empty -> caller can use local heuristic if allowed.
    }
    return (const <Map<String, dynamic>>[], fallbackTarget, false);
  }

  /// Resets transient progress & history for widget tests.
  @visibleForTesting
  void resetForTest() {
    _activeJobCount = 0;
    _lastDispatchedKey = '';
    _lastDispatchedMs = 0;
    _progress = 0.0;
    _stageLabel = 'Ready';
    _lastError = null;
    _lastScopedTokens = 0;
    _lastSavedPercent = 0;
    _referenceImagePath = null;
    _history.clear();
    _selectedModel = StudioAiModelId.geminiHydrogen;
    _selectedCliTool = 'auto';
    _selectedLiveModelId = 'google/gemini-4-hydrogen';
    _thinkingEffort = 'high';
    _turboMode = false;
    _fullAccess = true;
    _executionMode = 'auto';
    _liveModels = kSeededAntiGemModels;
    _inAppAgentOnline = false;
    _bridgeOnline = false;
    _bridgeProbing = false;
    _bridgeCliTools = const {};
    _sessionId = '';
    _archivedContextFiles = 0;
    _compressedContextTokens = 0;
    _authReady = const {};
    _autoSendVoice = true;
    _lastVoiceTranscript = '';
    _isVoiceListening = false;
    _voicePartialText = '';
    _voiceRms = 0.0;
    _voiceDurationSec = 0;
    _voiceTimer?.cancel();
    _autoReconnectTimer?.cancel();
    _liveWorkLog.clear();
    _geminiKey = '';
    _openAiKey = '';
    _anthropicKey = '';
    _customApiKey = '';
    notifyListeners();
  }
}

extension _SafeStringPreview on String {
  String takeSafe(int maxLen) => length <= maxLen ? this : substring(0, maxLen);
}
