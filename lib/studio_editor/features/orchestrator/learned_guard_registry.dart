import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';

import '../vision_diff/spatial_overlap_auditor.dart';
import '../../studio_bridge_lint.dart';
import '../../studio_controller.dart';

class LearnedGuardRule {
  const LearnedGuardRule({
    required this.ruleId,
    required this.category,
    required this.targetPattern,
    required this.predicate,
    this.severity = 'warn',
    this.originBug = '',
    this.active = true,
  });

  final String ruleId;
  final String category; // 'overlap' | 'contrast' | 'clip' | 'occlusion'
  final String targetPattern; // '*' or prefix/exact ID
  final Map<String, dynamic> predicate;
  final String severity; // 'block' | 'warn'
  final String originBug;
  final bool active;

  bool matchesTarget(String id) {
    if (targetPattern == '*' || targetPattern.isEmpty) return true;
    if (targetPattern.endsWith('*')) {
      return id.startsWith(
        targetPattern.substring(0, targetPattern.length - 1),
      );
    }
    return id == targetPattern;
  }

  factory LearnedGuardRule.fromJson(Map<String, dynamic> json) {
    return LearnedGuardRule(
      ruleId: (json['ruleId'] ?? json['rule_id'] ?? '').toString(),
      category: (json['category'] ?? 'invariant').toString(),
      targetPattern: (json['targetPattern'] ?? json['target_pattern'] ?? '*')
          .toString(),
      predicate: json['predicate'] is Map<String, dynamic>
          ? json['predicate'] as Map<String, dynamic>
          : (json['predicate_json'] is String
                ? (jsonDecode(json['predicate_json'] as String)
                      as Map<String, dynamic>)
                : const <String, dynamic>{}),
      severity: (json['severity'] ?? 'warn').toString(),
      originBug: (json['originBug'] ?? json['origin_bug'] ?? '').toString(),
      active: json['active'] is bool
          ? json['active'] as bool
          : (json['active'] ?? 1) != 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'ruleId': ruleId,
    'category': category,
    'targetPattern': targetPattern,
    'predicate': predicate,
    'severity': severity,
    'originBug': originBug,
    'active': active,
  };
}

/// Persistent self-evolving rule registry: turns verified bug catches and
/// rollbacks into active lint & pre-commit guards inside Studio.
class LearnedGuardRegistry extends ChangeNotifier {
  LearnedGuardRegistry._() {
    _seedBuiltinGuards();
  }

  static final LearnedGuardRegistry instance = LearnedGuardRegistry._();

  final Map<String, LearnedGuardRule> _rules = <String, LearnedGuardRule>{};

  static bool get _isTestBinding {
    try {
      return WidgetsBinding.instance.runtimeType.toString().contains(
        'TestWidgetsFlutterBinding',
      );
    } catch (_) {
      return false;
    }
  }

  void _seedBuiltinGuards() {
    _rules['guard_wcag_aa_text'] = const LearnedGuardRule(
      ruleId: 'guard_wcag_aa_text',
      category: 'contrast',
      targetPattern: '*',
      predicate: {'minContrast': 4.5},
      severity: 'block',
      originBug: 'Theme text contrast regression below WCAG 4.5:1',
    );
    _rules['guard_no_sibling_overlap'] = const LearnedGuardRule(
      ruleId: 'guard_no_sibling_overlap',
      category: 'overlap',
      targetPattern: '*',
      predicate: {'maxSiblingOverlapRatio': 0.25},
      severity: 'block',
      originBug: 'Sibling cards/labels overlapping on edited canvas',
    );
    _rules['guard_safe_zoom_bounds'] = const LearnedGuardRule(
      ruleId: 'guard_safe_zoom_bounds',
      category: 'zoom',
      targetPattern: 'Viewport',
      predicate: {'minZoom': 0.65, 'maxZoom': 1.40},
      severity: 'warn',
      originBug:
          'Extreme zoom levels clip 360dp cards or shrink text below readability',
    );
  }

  List<LearnedGuardRule> get activeRules =>
      _rules.values.where((r) => r.active).toList(growable: false);

  void upsertRule(LearnedGuardRule rule) {
    if (rule.ruleId.isEmpty) return;
    _rules[rule.ruleId] = rule;
    notifyListeners();
  }

  /// Syncs active learned guards from the Termux Bridge (`:8765/ecosystem/guards`).
  Future<int> syncFromBridge({
    String bridgeUrl = 'http://127.0.0.1:8765',
  }) async {
    if (_isTestBinding) return 0;
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 900);
    try {
      final req = await client
          .getUrl(Uri.parse('$bridgeUrl/ecosystem/guards'))
          .timeout(const Duration(seconds: 2));
      final resp = await req.close().timeout(const Duration(seconds: 2));
      if (resp.statusCode != 200) return 0;
      final body = await utf8.decodeStream(resp);
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return 0;
      final list = decoded['guards'];
      if (list is! List) return 0;
      var loaded = 0;
      for (final raw in list) {
        if (raw is Map<String, dynamic>) {
          final r = LearnedGuardRule.fromJson(raw);
          if (r.ruleId.isNotEmpty) {
            _rules[r.ruleId] = r;
            loaded++;
          }
        }
      }
      if (loaded > 0) notifyListeners();
      // Also pull learned parameter/zoom bounds from SQLite studio_learning_db
      try {
        final lReq = await client
            .getUrl(Uri.parse('$bridgeUrl/studio/learning'))
            .timeout(const Duration(seconds: 2));
        final lResp = await lReq.close().timeout(const Duration(seconds: 2));
        if (lResp.statusCode == 200) {
          final lJson = jsonDecode(await utf8.decodeStream(lResp));
          if (lJson is Map<String, dynamic> && lJson['bounds'] is Map) {
            final zb = (lJson['bounds'] as Map)['zoomScale'];
            if (zb is Map && zb['min_safe'] != null && zb['max_safe'] != null) {
              _rules['guard_safe_zoom_bounds'] = LearnedGuardRule(
                ruleId: 'guard_safe_zoom_bounds',
                category: 'zoom',
                targetPattern: 'Viewport',
                predicate: {
                  'minZoom': (zb['min_safe'] as num).toDouble(),
                  'maxZoom': (zb['max_safe'] as num).toDouble(),
                },
                severity: 'warn',
                originBug: 'Learned SQLite viewport zoom envelope',
              );
              notifyListeners();
            }
          }
        }
      } catch (_) {}
      return loaded;
    } catch (_) {
      return 0;
    } finally {
      client.close(force: true);
    }
  }

  /// Evaluates all active guards against current [LayoutDebugController] state.
  List<StudioCanvasLintIssue> evaluate(
    LayoutDebugController ctrl, {
    String? onlyTargetId,
  }) {
    final issues = <StudioCanvasLintIssue>[];
    final spatial = SpatialOverlapAuditor.audit(ctrl);
    for (final rule in activeRules) {
      if (rule.category == 'contrast') {
        final minC = (rule.predicate['minContrast'] as num?)?.toDouble() ?? 4.5;
        for (final id in ctrl.registeredIds) {
          if (onlyTargetId != null && id != onlyTargetId) continue;
          if (!rule.matchesTarget(id)) continue;
          if (ctrl.overrideFor(id).hidden) continue;
          if (ctrl.targetKindFor(id) != 'text') continue;
          final ratio = ctrl.contrastRatioForElement(id);
          if (ratio < minC) {
            issues.add(
              StudioCanvasLintIssue(
                elementId: id,
                category: 'guard:${rule.category}',
                severity: rule.severity,
                message:
                    '${rule.ruleId}: ${ratio.toStringAsFixed(1)}:1 < ${minC.toStringAsFixed(1)}:1',
                autoFixable: true,
              ),
            );
          }
        }
      } else if (rule.category == 'overlap') {
        final maxR =
            (rule.predicate['maxSiblingOverlapRatio'] as num?)?.toDouble() ??
            0.25;
        for (final d in spatial.defects) {
          if (d.kind != 'sibling_overlap') continue;
          if (onlyTargetId != null &&
              d.elementId != onlyTargetId &&
              d.otherId != onlyTargetId) {
            continue;
          }
          if (!rule.matchesTarget(d.elementId)) continue;
          if (d.overlapRatio >= maxR) {
            issues.add(
              StudioCanvasLintIssue(
                elementId: d.elementId,
                category: 'guard:overlap',
                severity: rule.severity,
                message: '${rule.ruleId}: ${d.message}',
              ),
            );
          }
        }
      }
    }
    return issues;
  }

  /// Checks whether any `'block'` severity guard fails for [targetId].
  bool hasBlockingViolation(LayoutDebugController ctrl, String targetId) {
    final res = evaluate(ctrl, onlyTargetId: targetId);
    return res.any((i) => i.severity == 'block');
  }
}
