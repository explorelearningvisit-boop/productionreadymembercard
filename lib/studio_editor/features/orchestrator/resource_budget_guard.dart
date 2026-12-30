import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

/// Resource-aware operating modes defined in Living AI Ecosystem Part 8.
enum AutonomyPowerMode { lowPower, balanced, advanced }

extension AutonomyPowerModeMeta on AutonomyPowerMode {
  String get label => switch (this) {
    AutonomyPowerMode.lowPower => 'Low Power',
    AutonomyPowerMode.balanced => 'Balanced',
    AutonomyPowerMode.advanced => 'Advanced',
  };

  String get shortLabel => switch (this) {
    AutonomyPowerMode.lowPower => 'Low',
    AutonomyPowerMode.balanced => 'Bal',
    AutonomyPowerMode.advanced => 'Adv',
  };
}

/// Explicit owner-configurable compute, token, API, and hardware ceilings.
class ResourceBudgetLimits {
  const ResourceBudgetLimits({
    required this.maxTokensPerTask,
    required this.maxTokensPerHour,
    required this.maxConcurrentAgents,
    required this.maxApiRequestsPerHour,
    required this.allowCloudInference,
    required this.allowBackgroundProcessing,
    required this.allowTrainingExport,
    required this.minimalCursorAnimations,
    this.maxMemoryMb = 1024,
    this.maxCpuPct = 65,
    this.maxGpuPct = 60,
    this.maxStorageMb = 512,
  });

  final int maxTokensPerTask;
  final int maxTokensPerHour;
  final int maxConcurrentAgents;
  final int maxApiRequestsPerHour;
  final bool allowCloudInference;
  final bool allowBackgroundProcessing;
  final bool allowTrainingExport;
  final bool minimalCursorAnimations;
  final int maxMemoryMb;
  final int maxCpuPct;
  final int maxGpuPct;
  final int maxStorageMb;

  factory ResourceBudgetLimits.forMode(AutonomyPowerMode mode) =>
      switch (mode) {
        AutonomyPowerMode.lowPower => const ResourceBudgetLimits(
          maxTokensPerTask: 0,
          maxTokensPerHour: 0,
          maxConcurrentAgents: 1,
          maxApiRequestsPerHour: 0,
          allowCloudInference: false,
          allowBackgroundProcessing: false,
          allowTrainingExport: false,
          minimalCursorAnimations: true,
          maxMemoryMb: 512,
          maxCpuPct: 35,
          maxGpuPct: 30,
          maxStorageMb: 256,
        ),
        AutonomyPowerMode.balanced => const ResourceBudgetLimits(
          maxTokensPerTask: 4000,
          maxTokensPerHour: 40000,
          maxConcurrentAgents: 3,
          maxApiRequestsPerHour: 40,
          allowCloudInference: true,
          allowBackgroundProcessing: true,
          allowTrainingExport: false,
          minimalCursorAnimations: false,
          maxMemoryMb: 1024,
          maxCpuPct: 65,
          maxGpuPct: 60,
          maxStorageMb: 512,
        ),
        AutonomyPowerMode.advanced => const ResourceBudgetLimits(
          maxTokensPerTask: 16000,
          maxTokensPerHour: 120000,
          maxConcurrentAgents: 5,
          maxApiRequestsPerHour: 120,
          allowCloudInference: true,
          allowBackgroundProcessing: true,
          allowTrainingExport: true,
          minimalCursorAnimations: false,
          maxMemoryMb: 2048,
          maxCpuPct: 85,
          maxGpuPct: 85,
          maxStorageMb: 1024,
        ),
      };

  ResourceBudgetLimits copyWith({
    int? maxTokensPerTask,
    int? maxTokensPerHour,
    int? maxConcurrentAgents,
    int? maxApiRequestsPerHour,
    bool? allowCloudInference,
    bool? allowBackgroundProcessing,
    bool? allowTrainingExport,
    bool? minimalCursorAnimations,
    int? maxMemoryMb,
    int? maxCpuPct,
    int? maxGpuPct,
    int? maxStorageMb,
  }) {
    return ResourceBudgetLimits(
      maxTokensPerTask: maxTokensPerTask ?? this.maxTokensPerTask,
      maxTokensPerHour: maxTokensPerHour ?? this.maxTokensPerHour,
      maxConcurrentAgents: maxConcurrentAgents ?? this.maxConcurrentAgents,
      maxApiRequestsPerHour:
          maxApiRequestsPerHour ?? this.maxApiRequestsPerHour,
      allowCloudInference: allowCloudInference ?? this.allowCloudInference,
      allowBackgroundProcessing:
          allowBackgroundProcessing ?? this.allowBackgroundProcessing,
      allowTrainingExport: allowTrainingExport ?? this.allowTrainingExport,
      minimalCursorAnimations:
          minimalCursorAnimations ?? this.minimalCursorAnimations,
      maxMemoryMb: maxMemoryMb ?? this.maxMemoryMb,
      maxCpuPct: maxCpuPct ?? this.maxCpuPct,
      maxGpuPct: maxGpuPct ?? this.maxGpuPct,
      maxStorageMb: maxStorageMb ?? this.maxStorageMb,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'maxTokensPerTask': maxTokensPerTask,
    'maxTokensPerHour': maxTokensPerHour,
    'maxConcurrentAgents': maxConcurrentAgents,
    'maxApiRequestsPerHour': maxApiRequestsPerHour,
    'allowCloudInference': allowCloudInference,
    'allowBackgroundProcessing': allowBackgroundProcessing,
    'allowTrainingExport': allowTrainingExport,
    'minimalCursorAnimations': minimalCursorAnimations,
    'maxMemoryMb': maxMemoryMb,
    'maxCpuPct': maxCpuPct,
    'maxGpuPct': maxGpuPct,
    'maxStorageMb': maxStorageMb,
  };

  factory ResourceBudgetLimits.fromJson(Map<String, dynamic> json) {
    final fallback = ResourceBudgetLimits.forMode(AutonomyPowerMode.balanced);
    return ResourceBudgetLimits(
      maxTokensPerTask:
          (json['maxTokensPerTask'] as num?)?.toInt() ??
          fallback.maxTokensPerTask,
      maxTokensPerHour:
          (json['maxTokensPerHour'] as num?)?.toInt() ??
          fallback.maxTokensPerHour,
      maxConcurrentAgents:
          (json['maxConcurrentAgents'] as num?)?.toInt() ??
          fallback.maxConcurrentAgents,
      maxApiRequestsPerHour:
          (json['maxApiRequestsPerHour'] as num?)?.toInt() ??
          fallback.maxApiRequestsPerHour,
      allowCloudInference:
          json['allowCloudInference'] as bool? ?? fallback.allowCloudInference,
      allowBackgroundProcessing:
          json['allowBackgroundProcessing'] as bool? ??
          fallback.allowBackgroundProcessing,
      allowTrainingExport:
          json['allowTrainingExport'] as bool? ?? fallback.allowTrainingExport,
      minimalCursorAnimations:
          json['minimalCursorAnimations'] as bool? ??
          fallback.minimalCursorAnimations,
      maxMemoryMb:
          (json['maxMemoryMb'] as num?)?.toInt() ?? fallback.maxMemoryMb,
      maxCpuPct: (json['maxCpuPct'] as num?)?.toInt() ?? fallback.maxCpuPct,
      maxGpuPct: (json['maxGpuPct'] as num?)?.toInt() ?? fallback.maxGpuPct,
      maxStorageMb:
          (json['maxStorageMb'] as num?)?.toInt() ?? fallback.maxStorageMb,
    );
  }
}

class BudgetCheckResult {
  const BudgetCheckResult({
    required this.allowed,
    required this.reason,
    required this.remainingTokens,
    required this.remainingApiCalls,
  });

  final bool allowed;
  final String reason;
  final int remainingTokens;
  final int remainingApiCalls;
}

/// Strict owner-configured resource limiter preventing silent quota/CPU overrun.
class ResourceBudgetGuard extends ChangeNotifier {
  ResourceBudgetGuard._();
  static final ResourceBudgetGuard instance = ResourceBudgetGuard._();

  AutonomyPowerMode _mode = AutonomyPowerMode.balanced;
  ResourceBudgetLimits _limits = ResourceBudgetLimits.forMode(
    AutonomyPowerMode.balanced,
  );
  int _tokensSpentWindow = 0;
  int _apiCallsWindow = 0;
  int _windowStartedMs = DateTime.now().millisecondsSinceEpoch;

  AutonomyPowerMode get mode => _mode;
  ResourceBudgetLimits get limits => _limits;
  int get tokensSpentWindow => _tokensSpentWindow;
  int get apiCallsWindow => _apiCallsWindow;

  static bool get _isTestBinding {
    try {
      return WidgetsBinding.instance.runtimeType.toString().contains(
        'TestWidgetsFlutterBinding',
      );
    } catch (_) {
      return true;
    }
  }

  void resetForTest() {
    _mode = AutonomyPowerMode.balanced;
    _limits = ResourceBudgetLimits.forMode(AutonomyPowerMode.balanced);
    _tokensSpentWindow = 0;
    _apiCallsWindow = 0;
    _windowStartedMs = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();
  }

  void setMode(AutonomyPowerMode next) {
    _mode = next;
    _limits = ResourceBudgetLimits.forMode(next);
    notifyListeners();
    saveToFile();
  }

  void updateLimits(ResourceBudgetLimits custom) {
    _limits = custom;
    notifyListeners();
    saveToFile();
  }

  void _rollWindowIfNeeded() {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _windowStartedMs >= 3600000) {
      _windowStartedMs = now;
      _tokensSpentWindow = 0;
      _apiCallsWindow = 0;
    }
  }

  BudgetCheckResult checkTaskBudget({
    required bool requiresCloud,
    int estimatedTokens = 0,
    bool requiresBackground = false,
  }) {
    _rollWindowIfNeeded();
    final remTok = (_limits.maxTokensPerHour - _tokensSpentWindow).clamp(
      0,
      _limits.maxTokensPerHour,
    );
    final remApi = (_limits.maxApiRequestsPerHour - _apiCallsWindow).clamp(
      0,
      _limits.maxApiRequestsPerHour,
    );

    if (requiresBackground && !_limits.allowBackgroundProcessing) {
      return BudgetCheckResult(
        allowed: false,
        reason: 'Blocked: background processing disabled in ${_mode.label}',
        remainingTokens: remTok,
        remainingApiCalls: remApi,
      );
    }
    if (requiresCloud && !_limits.allowCloudInference) {
      return BudgetCheckResult(
        allowed: false,
        reason: 'Blocked: cloud inference disabled in ${_mode.label}',
        remainingTokens: remTok,
        remainingApiCalls: remApi,
      );
    }
    if (requiresCloud && _apiCallsWindow >= _limits.maxApiRequestsPerHour) {
      return BudgetCheckResult(
        allowed: false,
        reason: 'Blocked: hourly API request ceiling reached',
        remainingTokens: remTok,
        remainingApiCalls: 0,
      );
    }
    if (estimatedTokens > _limits.maxTokensPerTask &&
        _limits.maxTokensPerTask > 0) {
      return BudgetCheckResult(
        allowed: false,
        reason:
            'Blocked: estimated $estimatedTokens tokens exceeds per-task limit ${_limits.maxTokensPerTask}',
        remainingTokens: remTok,
        remainingApiCalls: remApi,
      );
    }
    if (estimatedTokens > 0 &&
        _tokensSpentWindow + estimatedTokens > _limits.maxTokensPerHour) {
      return BudgetCheckResult(
        allowed: false,
        reason: 'Blocked: hourly token limit reached',
        remainingTokens: remTok,
        remainingApiCalls: remApi,
      );
    }
    return BudgetCheckResult(
      allowed: true,
      reason: 'Within ${_mode.label} budget',
      remainingTokens: remTok,
      remainingApiCalls: remApi,
    );
  }

  void recordUsage({int tokens = 0, bool usedApi = false}) {
    _rollWindowIfNeeded();
    if (tokens > 0) _tokensSpentWindow += tokens;
    if (usedApi) _apiCallsWindow += 1;
    notifyListeners();
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'mode': _mode.name,
    'limits': _limits.toJson(),
    'tokensSpentWindow': _tokensSpentWindow,
    'apiCallsWindow': _apiCallsWindow,
    'windowStartedMs': _windowStartedMs,
  };

  Future<File?> _resolveFile([File? override]) async {
    if (override != null) return override;
    if (_isTestBinding) return null;
    try {
      final dir = await getApplicationDocumentsDirectory();
      return File('${dir.path}/ecosystem_budget.json');
    } catch (_) {
      return null;
    }
  }

  Future<bool> saveToFile([File? override]) async {
    final file = await _resolveFile(override);
    if (file == null) return false;
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode(toJson()));
    return true;
  }

  Future<bool> loadFromFile([File? override]) async {
    final file = await _resolveFile(override);
    if (file == null || !await file.exists()) return false;
    try {
      final raw = await file.readAsString();
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final modeName = (m['mode'] ?? 'balanced').toString();
      _mode = AutonomyPowerMode.values.firstWhere(
        (e) => e.name == modeName,
        orElse: () => AutonomyPowerMode.balanced,
      );
      if (m['limits'] is Map) {
        _limits = ResourceBudgetLimits.fromJson(
          (m['limits'] as Map).cast<String, dynamic>(),
        );
      } else {
        _limits = ResourceBudgetLimits.forMode(_mode);
      }
      _tokensSpentWindow = (m['tokensSpentWindow'] as num?)?.toInt() ?? 0;
      _apiCallsWindow = (m['apiCallsWindow'] as num?)?.toInt() ?? 0;
      _windowStartedMs =
          (m['windowStartedMs'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch;
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }
}
