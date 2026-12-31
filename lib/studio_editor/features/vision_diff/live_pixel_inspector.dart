import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../studio_controller.dart';

class PixelContrastFinding {
  const PixelContrastFinding({
    required this.elementId,
    required this.measuredContrast,
    required this.fgLuminance,
    required this.bgLuminance,
    required this.edgeClipEnergy,
    required this.passed,
    required this.message,
  });

  final String elementId;
  final double measuredContrast;
  final double fgLuminance;
  final double bgLuminance;
  final double edgeClipEnergy;
  final bool passed;
  final String message;

  Map<String, dynamic> toJson() => {
    'elementId': elementId,
    'measuredContrast': double.parse(measuredContrast.toStringAsFixed(2)),
    'fgLuminance': double.parse(fgLuminance.toStringAsFixed(3)),
    'bgLuminance': double.parse(bgLuminance.toStringAsFixed(3)),
    'edgeClipEnergy': double.parse(edgeClipEnergy.toStringAsFixed(3)),
    'passed': passed,
    'message': message,
  };
}

class PixelAuditReport {
  const PixelAuditReport({
    required this.findings,
    required this.width,
    required this.height,
    required this.pixelRatio,
  });

  final List<PixelContrastFinding> findings;
  final int width;
  final int height;
  final double pixelRatio;

  int get failures => findings.where((f) => !f.passed).length;

  Map<String, dynamic> toJson() => {
    'width': width,
    'height': height,
    'pixelRatio': pixelRatio,
    'checked': findings.length,
    'failures': failures,
    'findings': [for (final f in findings) f.toJson()],
  };
}

/// Captures live canvas pixels via [LayoutDebugController.studioCanvasRepaintKey]
/// and measures rendered WCAG P10/P90 luminance contrast + border clip energy
/// directly on raw RGBA buffers (100% deterministic and unit-testable).
abstract final class LivePixelInspector {
  static double _srgbToLinear(int channel) {
    final c = channel / 255.0;
    if (c <= 0.04045) return c / 12.92;
    return math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  static double _relLum(int r, int g, int b) =>
      0.2126 * _srgbToLinear(r) +
      0.7152 * _srgbToLinear(g) +
      0.0722 * _srgbToLinear(b);

  static bool get _canCaptureGpuSurface {
    try {
      final b = WidgetsBinding.instance;
      if (b.runtimeType.toString().contains('TestWidgetsFlutterBinding')) {
        return true;
      }
      return b.lifecycleState == AppLifecycleState.resumed;
    } catch (_) {
      return false;
    }
  }

  /// Captures the dashboard repaint boundary as encoded PNG bytes, or `null` if
  /// unmounted/backgrounded/unavailable (prevents Impeller/Mali `1.raster` SIGSEGV).
  static Future<Uint8List?> capturePngBytes(
    LayoutDebugController ctrl, {
    double pixelRatio = 1.0,
    bool fullStage = false,
  }) async {
    if (!_canCaptureGpuSurface) return null;
    final ctx =
        (fullStage ? ctrl.fullStageRepaintKey.currentContext : null) ??
        ctrl.studioCanvasRepaintKey.currentContext;
    if (ctx == null) return null;
    final ro = ctx.findRenderObject();
    if (ro is! RenderRepaintBoundary ||
        !ro.attached ||
        !ro.hasSize ||
        ro.size.isEmpty ||
        ro.debugNeedsPaint) {
      return null;
    }
    final img = await ro.toImage(pixelRatio: pixelRatio.clamp(0.5, 3.0));
    try {
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      return bd?.buffer.asUint8List();
    } finally {
      img.dispose();
    }
  }

  /// Writes the live canvas PNG to a temporary file for Python bridge verification.
  static Future<String?> capturePngToTempFile(
    LayoutDebugController ctrl, {
    double pixelRatio = 1.0,
    bool fullStage = false,
  }) async {
    final png = await capturePngBytes(
      ctrl,
      pixelRatio: pixelRatio,
      fullStage: fullStage,
    );
    if (png == null || png.isEmpty) return null;
    final file = File(
      '${Directory.systemTemp.path}/badgym_live_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(png, flush: true);
    return file.path;
  }

  static Future<({Uint8List bytes, int width, int height, double ratio})?>
  captureRgbaBuffer(
    LayoutDebugController ctrl, {
    double pixelRatio = 1.0,
    bool fullStage = false,
  }) async {
    if (!_canCaptureGpuSurface) return null;
    final ratio = pixelRatio.clamp(0.5, 2.0);
    final ctx =
        (fullStage ? ctrl.fullStageRepaintKey.currentContext : null) ??
        ctrl.studioCanvasRepaintKey.currentContext;
    if (ctx == null) return null;
    final ro = ctx.findRenderObject();
    if (ro is! RenderRepaintBoundary ||
        !ro.attached ||
        !ro.hasSize ||
        ro.size.isEmpty ||
        ro.debugNeedsPaint) {
      return null;
    }
    final img = await ro.toImage(pixelRatio: ratio);
    try {
      final w = img.width;
      final h = img.height;
      final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (bd == null) return null;
      return (
        bytes: bd.buffer.asUint8List(),
        width: w,
        height: h,
        ratio: ratio,
      );
    } finally {
      img.dispose();
    }
  }

  /// Audits rendered RGBA pixel contrast & boundary clip energy across all
  /// visible text elements registered inside [ctrl].
  static PixelAuditReport auditRgbaBuffer(
    LayoutDebugController ctrl,
    Uint8List rgba,
    int width,
    int height, {
    double pixelRatio = 1.0,
    double minWcagRatio = 3.0,
  }) {
    final findings = <PixelContrastFinding>[];
    if (width < 4 || height < 4 || rgba.length < width * height * 4) {
      return PixelAuditReport(
        findings: findings,
        width: width,
        height: height,
        pixelRatio: pixelRatio,
      );
    }

    for (final id in ctrl.registeredIds) {
      if (ctrl.overrideFor(id).hidden) continue;
      if (ctrl.targetKindFor(id) != 'text') continue;
      final rect = ctrl.rectFor(id);
      if (rect == null || rect.width < 4 || rect.height < 4) continue;

      final x0 = (rect.left * pixelRatio).floor().clamp(0, width - 1);
      final y0 = (rect.top * pixelRatio).floor().clamp(0, height - 1);
      final x1 = (rect.right * pixelRatio).ceil().clamp(x0 + 1, width);
      final y1 = (rect.bottom * pixelRatio).ceil().clamp(y0 + 1, height);
      if (x1 - x0 < 3 || y1 - y0 < 3) continue;

      final pixelCount = (x1 - x0) * (y1 - y0);
      final stepX = pixelCount <= 2600
          ? 1
          : ((x1 - x0) / 28).ceil().clamp(1, 2);
      final stepY = pixelCount <= 2600
          ? 1
          : ((y1 - y0) / 18).ceil().clamp(1, 2);
      final lums = <double>[];
      double borderDiffSum = 0.0;
      int borderSamples = 0;

      for (int y = y0; y < y1; y += stepY) {
        for (int x = x0; x < x1; x += stepX) {
          final idx = (y * width + x) * 4;
          final l = _relLum(rgba[idx], rgba[idx + 1], rgba[idx + 2]);
          lums.add(l);
          final onBorder =
              x == x0 || y == y0 || x >= x1 - stepX || y >= y1 - stepY;
          if (onBorder && x + 1 < width) {
            final nIdx = (y * width + (x + 1)) * 4;
            final nl = _relLum(rgba[nIdx], rgba[nIdx + 1], rgba[nIdx + 2]);
            borderDiffSum += (l - nl).abs();
            borderSamples++;
          }
        }
      }
      if (lums.length < 4) continue;
      lums.sort();
      final pLow = lums[(lums.length * 0.02).floor().clamp(0, lums.length - 1)];
      final pHigh =
          lums[(lums.length * 0.98).floor().clamp(0, lums.length - 1)];
      final ratio = (pHigh + 0.05) / (pLow + 0.05);
      final clipEnergy = borderSamples > 0
          ? borderDiffSum / borderSamples
          : 0.0;
      final ok = ratio >= minWcagRatio;
      findings.add(
        PixelContrastFinding(
          elementId: id,
          measuredContrast: ratio,
          fgLuminance: pHigh,
          bgLuminance: pLow,
          edgeClipEnergy: clipEnergy,
          passed: ok,
          message: ok
              ? 'Rendered P02/P98 contrast ${ratio.toStringAsFixed(2)}:1'
              : 'Rendered pixel contrast ${ratio.toStringAsFixed(2)}:1 (<${minWcagRatio.toStringAsFixed(1)}:1)',
        ),
      );
    }

    return PixelAuditReport(
      findings: findings,
      width: width,
      height: height,
      pixelRatio: pixelRatio,
    );
  }
}
