import 'dart:ui';

import '../../studio_bridge_lint.dart';
import '../../studio_controller.dart';

/// Structured visual + geometry snapshot for one element before/after an AI edit.
class ElementGeometrySnapshot {
  const ElementGeometrySnapshot({
    required this.elementId,
    required this.rect,
    required this.dx,
    required this.dy,
    required this.scale,
    required this.widthScale,
    required this.heightScale,
    required this.rotationDeg,
    required this.borderRadius,
    required this.borderWidth,
    required this.frostBlur,
    required this.shadowBlur,
    required this.opacity,
    required this.textFxStyle,
    required this.fontSizeDelta,
    required this.bgColorValue,
    required this.borderColorValue,
    required this.textColorValue,
    required this.hidden,
    required this.locked,
    required this.contrastRatio,
  });

  final String elementId;
  final Rect? rect;
  final double dx;
  final double dy;
  final double scale;
  final double widthScale;
  final double heightScale;
  final double rotationDeg;
  final double borderRadius;
  final double borderWidth;
  final double frostBlur;
  final double shadowBlur;
  final double opacity;
  final int textFxStyle;
  final double fontSizeDelta;
  final int? bgColorValue;
  final int? borderColorValue;
  final int? textColorValue;
  final bool hidden;
  final bool locked;
  final double contrastRatio;

  static ElementGeometrySnapshot capture(
    LayoutDebugController ctrl,
    String id,
  ) {
    final ov = ctrl.overrideFor(id);
    return ElementGeometrySnapshot(
      elementId: id,
      rect: ctrl.rectFor(id),
      dx: ov.dx,
      dy: ov.dy,
      scale: ov.scale,
      widthScale: ov.widthScale,
      heightScale: ov.heightScale,
      rotationDeg: ov.rotationDeg,
      borderRadius: ov.borderRadius ?? 14.0,
      borderWidth: ov.borderWidth ?? 1.0,
      frostBlur: ov.frostBlur,
      shadowBlur: ov.shadowBlur,
      opacity: ov.opacity,
      textFxStyle: ov.textFxStyle,
      fontSizeDelta: ov.fontSizeDelta,
      bgColorValue: ov.bgColorValue,
      borderColorValue: ov.borderColorValue,
      textColorValue: ov.textColorValue,
      hidden: ov.hidden,
      locked: ov.locked,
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

    void addNumDelta(String key, double a, double b, {double eps = 0.05}) {
      if ((a - b).abs() > eps) {
        deltas[key] = {'from': a, 'to': b};
      }
    }

    addNumDelta('dx', before.dx, after.dx);
    addNumDelta('dy', before.dy, after.dy);
    addNumDelta('scale', before.scale, after.scale, eps: 0.01);
    addNumDelta('widthScale', before.widthScale, after.widthScale, eps: 0.01);
    addNumDelta(
      'heightScale',
      before.heightScale,
      after.heightScale,
      eps: 0.01,
    );
    addNumDelta('rotationDeg', before.rotationDeg, after.rotationDeg);
    addNumDelta('borderRadius', before.borderRadius, after.borderRadius);
    addNumDelta('borderWidth', before.borderWidth, after.borderWidth);
    addNumDelta('frostBlur', before.frostBlur, after.frostBlur);
    addNumDelta('shadowBlur', before.shadowBlur, after.shadowBlur);
    addNumDelta('opacity', before.opacity, after.opacity, eps: 0.01);
    addNumDelta('fontSizeDelta', before.fontSizeDelta, after.fontSizeDelta);

    if (before.textFxStyle != after.textFxStyle) {
      deltas['textFxStyle'] = {
        'from': before.textFxStyle,
        'to': after.textFxStyle,
      };
    }
    if (before.bgColorValue != after.bgColorValue) {
      deltas['bgColorValue'] = {
        'from': before.bgColorValue,
        'to': after.bgColorValue,
      };
    }
    if (before.borderColorValue != after.borderColorValue) {
      deltas['borderColorValue'] = {
        'from': before.borderColorValue,
        'to': after.borderColorValue,
      };
    }
    if (before.textColorValue != after.textColorValue) {
      deltas['textColorValue'] = {
        'from': before.textColorValue,
        'to': after.textColorValue,
      };
    }
    if (before.hidden != after.hidden) {
      deltas['hidden'] = {'from': before.hidden, 'to': after.hidden};
    }
    if (before.locked != after.locked) {
      deltas['locked'] = {'from': before.locked, 'to': after.locked};
    }

    final overlappingIds = <String>[];
    if (ctrl != null && after.rect != null && !after.rect!.isEmpty) {
      for (final otherId in ctrl.registeredIds) {
        if (otherId == after.elementId) continue;
        if (ctrl.componentParentOf(otherId) == after.elementId ||
            ctrl.componentParentOf(after.elementId) == otherId) {
          continue;
        }
        final other = ctrl.rectFor(otherId);
        if (other == null || other.isEmpty) continue;
        final inter = after.rect!.intersect(other);
        if (!inter.isEmpty && inter.width > 4.0 && inter.height > 4.0) {
          overlappingIds.add(otherId);
        }
      }
    }

    final lint = ctrl != null ? StudioLintEngine.audit(ctrl) : null;
    final contrastOk =
        after.contrastRatio >= 4.5 ||
        ctrl?.targetKindFor(after.elementId) != 'text';
    final contrastDelta = double.parse(
      (after.contrastRatio - before.contrastRatio).toStringAsFixed(2),
    );

    return <String, dynamic>{
      'elementId': after.elementId,
      'changed': deltas.isNotEmpty,
      'deltas': deltas,
      'siblingOverlapCount': overlappingIds.length,
      'overlappingIds': overlappingIds.take(5).toList(growable: false),
      'contrastRatio': double.parse(after.contrastRatio.toStringAsFixed(2)),
      'contrastDelta': contrastDelta,
      'contrastPass': contrastOk,
      'lintScore': lint?.score,
    };
  }
}
