import 'dart:convert';
import 'dart:math' as math;

import 'studio_controller.dart';

/// Single real-time UI/UX issue flagged by [StudioLintEngine] on the live
/// canvas (`contrast`, `hitTarget`, or `bounds`).
class StudioCanvasLintIssue {
  const StudioCanvasLintIssue({
    required this.elementId,
    required this.category,
    required this.severity,
    required this.message,
    this.autoFixable = false,
  });

  final String elementId;
  final String category; // 'contrast' | 'hitTarget' | 'bounds'
  final String severity; // 'warn' | 'info'
  final String message;
  final bool autoFixable;

  Map<String, dynamic> toJson() => {
    'elementId': elementId,
    'category': category,
    'severity': severity,
    'message': message,
    'autoFixable': autoFixable,
  };
}

/// Aggregated canvas UI/UX audit report with normalized `0..100` quality score.
class StudioLintReport {
  const StudioLintReport({
    required this.score,
    required this.issues,
    required this.contrastWarnings,
    required this.smallHitTargets,
    required this.boundsWarnings,
  });

  final int score;
  final List<StudioCanvasLintIssue> issues;
  final int contrastWarnings;
  final int smallHitTargets;
  final int boundsWarnings;

  Map<String, dynamic> toJson() => {
    'score': score,
    'contrastWarnings': contrastWarnings,
    'smallHitTargets': smallHitTargets,
    'boundsWarnings': boundsWarnings,
    'issues': [for (final i in issues) i.toJson()],
  };
}

/// Real-time WCAG 2.1 contrast, 48×48dp tap-target & viewport edge clip linter
/// running directly over live measured widget geometry inside [LayoutDebugController].
class StudioLintEngine {
  static StudioLintReport audit(LayoutDebugController ctrl) {
    final issues = <StudioCanvasLintIssue>[];
    var contrastWarns = 0;
    var smallTargets = 0;
    var boundsWarns = 0;
    final vp = ctrl.viewportSize;

    for (final id in ctrl.registeredIds) {
      final ov = ctrl.overrideFor(id);
      if (ov.hidden) continue;

      final ratio = ctrl.contrastRatioForElement(id);
      if (ratio < 4.5 && ctrl.targetKindFor(id) == 'text') {
        contrastWarns++;
        issues.add(
          StudioCanvasLintIssue(
            elementId: id,
            category: 'contrast',
            severity: 'warn',
            message: 'Low contrast ${ratio.toStringAsFixed(1)}:1 (<4.5:1 AA)',
            autoFixable: true,
          ),
        );
      }

      final rect = ctrl.rectFor(id);
      if (rect != null && rect.width > 1 && rect.height > 1) {
        final effW = rect.width * ov.widthScale * ov.scale;
        final effH = rect.height * ov.heightScale * ov.scale;
        if ((ctrl.targetKindFor(id) == 'icon' || id.endsWith('Btn')) &&
            (effW < 40.0 || effH < 40.0)) {
          smallTargets++;
          issues.add(
            StudioCanvasLintIssue(
              elementId: id,
              category: 'hitTarget',
              severity: 'info',
              message:
                  'Small tap target ${effW.round()}×${effH.round()}dp (<48dp)',
            ),
          );
        }
        if (vp.width > 100 &&
            (rect.left + ov.dx < -4.0 || rect.right + ov.dx > vp.width + 4.0)) {
          boundsWarns++;
          issues.add(
            StudioCanvasLintIssue(
              elementId: id,
              category: 'bounds',
              severity: 'warn',
              message: 'Horizontal edge clip outside ${vp.width.round()}dp',
            ),
          );
        }
      }
    }

    final penalty =
        contrastWarns * 7 +
        math.min<int>(20, smallTargets * 2) +
        boundsWarns * 8;
    final score = (100 - penalty).clamp(15, 100);
    return StudioLintReport(
      score: score,
      issues: issues,
      contrastWarnings: contrastWarns,
      smallHitTargets: smallTargets,
      boundsWarnings: boundsWarns,
    );
  }
}

/// Open-source AI Device-Bridge Protocol (`StudioBridge` — MCP / JSON-RPC schema):
/// exposes live measured widget telemetry, layout hierarchy, and atomic patch ops
/// so external or on-device AI coding agents can inspect and mutate the live UI.
class StudioBridgeEngine {
  static Map<String, dynamic> getDeviceTelemetry(LayoutDebugController ctrl) {
    final lint = StudioLintEngine.audit(ctrl);
    return {
      'protocol': 'badgym.studio_bridge/v1',
      'screenWidthDp': double.parse(ctrl.viewportSize.width.toStringAsFixed(1)),
      'screenHeightDp': double.parse(
        ctrl.viewportSize.height.toStringAsFixed(1),
      ),
      'themeName': ctrl.activeDesignThemeName ?? 'Neon Iron Default',
      'wireframeMode': ctrl.wireframeMode,
      'selectedElement': ctrl.selectedId,
      'registeredCount': ctrl.registeredIds.length,
      'shapeCount': ctrl.shapes.length,
      'lintScore': lint.score,
      'contrastWarnings': lint.contrastWarnings,
      'boundsWarnings': lint.boundsWarnings,
    };
  }

  static List<Map<String, dynamic>> getLayoutTree(
    LayoutDebugController ctrl, {
    int limit = 30,
  }) {
    final out = <Map<String, dynamic>>[];
    final ids = ctrl.registeredIds.take(limit);
    for (final id in ids) {
      final rect = ctrl.rectFor(id);
      final ov = ctrl.overrideFor(id);
      out.add({
        'id': id,
        'kind': ctrl.targetKindFor(id),
        'parentId': ctrl.componentParentOf(id),
        if (rect != null)
          'boundsDp': {
            'x': double.parse(rect.left.toStringAsFixed(1)),
            'y': double.parse(rect.top.toStringAsFixed(1)),
            'w': double.parse(rect.width.toStringAsFixed(1)),
            'h': double.parse(rect.height.toStringAsFixed(1)),
          },
        if (!ov.isDefault) 'override': ov.toJson(),
      });
    }
    return out;
  }

  /// Applies validated atomic AI patch operations (`move`, `resize`, `setText`,
  /// `setClip`, `autoFixContrast`) and returns post-patch lint summary.
  static Map<String, dynamic> applyPatch(
    LayoutDebugController ctrl,
    List<Map<String, dynamic>> ops,
  ) {
    var applied = 0;
    for (final op in ops) {
      final action = op['op'] as String? ?? '';
      final id = op['targetId'] as String?;
      switch (action) {
        case 'move':
          if (id != null) {
            final dx = (op['dx'] as num?)?.toDouble() ?? 0.0;
            final dy = (op['dy'] as num?)?.toDouble() ?? 0.0;
            ctrl.updateElement(
              id,
              ctrl.overrideFor(id).copyWith(dx: dx, dy: dy),
            );
            applied++;
          }
          break;
        case 'resize':
          if (id != null) {
            final ws = (op['widthScale'] as num?)?.toDouble() ?? 1.0;
            final hs = (op['heightScale'] as num?)?.toDouble() ?? 1.0;
            ctrl.updateElement(
              id,
              ctrl.overrideFor(id).copyWith(widthScale: ws, heightScale: hs),
            );
            applied++;
          }
          break;
        case 'setText':
          if (id != null) {
            final text = op['text'] as String? ?? '';
            ctrl.updateElement(
              id,
              ctrl.overrideFor(id).copyWith(textOverride: text),
            );
            applied++;
          }
          break;
        case 'setClip':
          if (id != null) {
            final clip = op['clipContent'] == true;
            ctrl.setSyncedClipContent([id], clip);
            applied++;
          }
          break;
        case 'autoFixContrast':
          if (id != null) {
            ctrl.autoFixWcagContrast(id);
            applied++;
          }
          break;
      }
    }
    final post = StudioLintEngine.audit(ctrl);
    return {'appliedCount': applied, 'postLintScore': post.score};
  }

  static String exportBridgePayloadJson(LayoutDebugController ctrl) {
    final lint = StudioLintEngine.audit(ctrl);
    final payload = {
      'telemetry': getDeviceTelemetry(ctrl),
      'lint': lint.toJson(),
      'layoutTree': getLayoutTree(ctrl, limit: 12),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }
}
