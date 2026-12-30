import 'dart:ui';

import '../../studio_bridge_lint.dart';
import '../../studio_controller.dart';

/// Structured visual + geometry snapshot for one element before/after an AI edit.
class ElementGeometrySnapshot {
  const ElementGeometrySnapshot({
    required this.elementId,
    required this.rect,
    required this.borderRadius,
    required this.borderWidth,
    required this.frostBlur,
    required this.opacity,
    required this.contrastRatio,
  });

  final String elementId;
  final Rect? rect;
  final double borderRadius;
  final double borderWidth;
  final double frostBlur;
  final double opacity;
  final double contrastRatio;

  static ElementGeometrySnapshot capture(
    LayoutDebugController ctrl,
    String id,
  ) {
    final ov = ctrl.overrideFor(id);
    return ElementGeometrySnapshot(
      elementId: id,
      rect: ctrl.rectFor(id),
      borderRadius: ov.borderRadius ?? 14.0,
      borderWidth: ov.borderWidth ?? 1.0,
      frostBlur: ov.frostBlur,
      opacity: ov.opacity,
      contrastRatio: ctrl.contrastRatioForElement(id),
    );
  }
}

/// Difference report comparing live widget geometry & styling against a pre-edit
/// snapshot or target expectations (Part 6 — Post-Edit Verification).
class ElementVisualDiffEngine {
  ElementVisualDiffEngine._();

  static Map<String, dynamic> compare({
    required ElementGeometrySnapshot before,
    required ElementGeometrySnapshot after,
    LayoutDebugController? ctrl,
  }) {
    final deltas = <String, dynamic>{};
    if ((before.borderRadius - after.borderRadius).abs() > 0.05) {
      deltas['borderRadius'] = {
        'from': before.borderRadius,
        'to': after.borderRadius,
      };
    }
    if ((before.borderWidth - after.borderWidth).abs() > 0.05) {
      deltas['borderWidth'] = {
        'from': before.borderWidth,
        'to': after.borderWidth,
      };
    }
    if ((before.frostBlur - after.frostBlur).abs() > 0.05) {
      deltas['frostBlur'] = {'from': before.frostBlur, 'to': after.frostBlur};
    }
    if ((before.opacity - after.opacity).abs() > 0.01) {
      deltas['opacity'] = {'from': before.opacity, 'to': after.opacity};
    }

    var overlapCount = 0;
    if (ctrl != null && after.rect != null && !after.rect!.isEmpty) {
      for (final otherId in ctrl.registeredIds) {
        if (otherId == after.elementId) continue;
        // Skip parent-child relationships so containers don't flag their children
        if (ctrl.componentParentOf(otherId) == after.elementId ||
            ctrl.componentParentOf(after.elementId) == otherId) {
          continue;
        }
        final other = ctrl.rectFor(otherId);
        if (other == null || other.isEmpty) continue;
        final inter = after.rect!.intersect(other);
        if (!inter.isEmpty && inter.width > 4.0 && inter.height > 4.0) {
          overlapCount++;
        }
      }
    }

    final lint = ctrl != null ? StudioLintEngine.audit(ctrl) : null;
    final contrastOk =
        after.contrastRatio >= 4.5 ||
        ctrl?.targetKindFor(after.elementId) != 'text';

    return <String, dynamic>{
      'elementId': after.elementId,
      'changed': deltas.isNotEmpty,
      'deltas': deltas,
      'siblingOverlapCount': overlapCount,
      'contrastRatio': double.parse(after.contrastRatio.toStringAsFixed(2)),
      'contrastPass': contrastOk,
      if (lint != null) 'lintScore': lint.score,
    };
  }
}
