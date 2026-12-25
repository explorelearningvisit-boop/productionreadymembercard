import 'dart:math' as math;
import 'dart:typed_data';

/// Lightweight pure-Dart gradient palette container preserved for User Edition
/// theme compatibility.
class ExtractedGradientPalette {
  const ExtractedGradientPalette({
    required this.topColor,
    required this.midColor,
    required this.bottomColor,
    required this.leftColor,
    required this.rightColor,
    required this.corners,
    required this.stops,
    required this.swatches,
  });

  final int topColor;
  final int midColor;
  final int bottomColor;
  final int leftColor;
  final int rightColor;
  final List<int> corners;
  final List<int> stops;
  final List<int> swatches;

  static String hexOf(int argb) =>
      '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// Lightweight pure-Dart bitmap pixel sampler (no PhotoLab/ONNX dependencies).
class StudioBitmapEngine {
  static int samplePixelArgb(Uint8List rgba, int w, int h, int x, int y) {
    if (w <= 0 || h <= 0 || rgba.length < w * h * 4) return 0xFF000000;
    final px = x.clamp(0, w - 1);
    final py = y.clamp(0, h - 1);
    final i = (py * w + px) * 4;
    return (rgba[i + 3] << 24) |
        (rgba[i] << 16) |
        (rgba[i + 1] << 8) |
        rgba[i + 2];
  }

  static ExtractedGradientPalette extractGradientPalette(
    Uint8List rgba,
    int w,
    int h,
  ) {
    int avgBox(double x0n, double y0n, double x1n, double y1n, int fallback) {
      if (w <= 0 || h <= 0 || rgba.length < w * h * 4) return fallback;
      final x0 = (x0n * w).floor().clamp(0, w - 1);
      final x1 = (x1n * w).ceil().clamp(x0 + 1, w);
      final y0 = (y0n * h).floor().clamp(0, h - 1);
      final y1 = (y1n * h).ceil().clamp(y0 + 1, h);
      final stepX = math.max(1, (x1 - x0) ~/ 16);
      final stepY = math.max(1, (y1 - y0) ~/ 16);
      var rs = 0;
      var gs = 0;
      var bs = 0;
      var count = 0;
      for (var y = y0; y < y1; y += stepY) {
        for (var x = x0; x < x1; x += stepX) {
          final i = (y * w + x) * 4;
          if (rgba[i + 3] < 24) continue;
          rs += rgba[i];
          gs += rgba[i + 1];
          bs += rgba[i + 2];
          count++;
        }
      }
      if (count == 0) return fallback;
      return (0xFF << 24) |
          ((rs ~/ count) << 16) |
          ((gs ~/ count) << 8) |
          (bs ~/ count);
    }

    final top = avgBox(0.2, 0.0, 0.8, 0.25, 0xFF1E3A8A);
    final mid = avgBox(0.25, 0.35, 0.75, 0.65, 0xFF38BDF8);
    final bot = avgBox(0.2, 0.75, 0.8, 1.0, 0xFF0F172A);
    return ExtractedGradientPalette(
      topColor: top,
      midColor: mid,
      bottomColor: bot,
      leftColor: top,
      rightColor: bot,
      corners: [top, top, bot, bot],
      stops: [top, mid, bot],
      swatches: [top, mid, bot],
    );
  }
}
