import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Pure-Dart RGBA8888 pixel engine powering interactive Tap Magic Wand,
/// Freehand Lasso Circle, Keep/Erase Brushes, Invert/Subject Cutout,
/// Aspect/Free Crop, Bilinear Upscale/Resize, Auto-Trim Alpha, and Color Grading.
class StudioBitmapEngine {
  StudioBitmapEngine._();

  /// BFS flood-fill selection starting at ([seedX], [seedY]) within RGB
  /// Euclidean distance <= [tolerance]. Adds or removes from [existingMask].
  static Uint8List floodFillSelectMask(
    Uint8List rgba,
    int w,
    int h,
    int seedX,
    int seedY, {
    double tolerance = 48.0,
    Uint8List? existingMask,
    bool add = true,
  }) {
    final mask = existingMask != null && existingMask.length == w * h
        ? Uint8List.fromList(existingMask)
        : Uint8List(w * h);
    if (w <= 0 || h <= 0 || rgba.length < w * h * 4) return mask;
    final sx = seedX.clamp(0, w - 1);
    final sy = seedY.clamp(0, h - 1);
    final si = (sy * w + sx) * 4;
    final sr = rgba[si].toDouble();
    final sg = rgba[si + 1].toDouble();
    final sb = rgba[si + 2].toDouble();
    final sa = rgba[si + 3];
    final tolSq = tolerance * tolerance;

    final visited = Uint8List(w * h);
    final stack = <int>[sy * w + sx];
    visited[sy * w + sx] = 1;

    bool matches(int pxIdx) {
      final i = pxIdx * 4;
      if (sa < 12) {
        return rgba[i + 3] < 20;
      }
      if (rgba[i + 3] < 12) return false;
      final dr = rgba[i] - sr;
      final dg = rgba[i + 1] - sg;
      final db = rgba[i + 2] - sb;
      return (dr * dr + dg * dg + db * db) <= tolSq;
    }

    while (stack.isNotEmpty) {
      final idx = stack.removeLast();
      mask[idx] = add ? 255 : 0;
      final x = idx % w;
      final y = idx ~/ w;
      if (x > 0) {
        final n = idx - 1;
        if (visited[n] == 0 && matches(n)) {
          visited[n] = 1;
          stack.add(n);
        }
      }
      if (x + 1 < w) {
        final n = idx + 1;
        if (visited[n] == 0 && matches(n)) {
          visited[n] = 1;
          stack.add(n);
        }
      }
      if (y > 0) {
        final n = idx - w;
        if (visited[n] == 0 && matches(n)) {
          visited[n] = 1;
          stack.add(n);
        }
      }
      if (y + 1 < h) {
        final n = idx + w;
        if (visited[n] == 0 && matches(n)) {
          visited[n] = 1;
          stack.add(n);
        }
      }
    }
    return mask;
  }

  /// Ray-casting polygon selection inside normalized (`0..1`) lasso loop points.
  static Uint8List polygonSelectMask(
    int w,
    int h,
    List<Offset> normalizedPoints, {
    Uint8List? existingMask,
    bool add = true,
  }) {
    final mask = existingMask != null && existingMask.length == w * h
        ? Uint8List.fromList(existingMask)
        : Uint8List(w * h);
    if (w <= 0 || h <= 0 || normalizedPoints.length < 3) return mask;

    final pxPts = [
      for (final p in normalizedPoints)
        Offset(
          (p.dx.clamp(0.0, 1.0)) * (w - 1),
          (p.dy.clamp(0.0, 1.0)) * (h - 1),
        ),
    ];
    var minX = w - 1;
    var maxX = 0;
    var minY = h - 1;
    var maxY = 0;
    for (final p in pxPts) {
      minX = math.min(minX, p.dx.floor());
      maxX = math.max(maxX, p.dx.ceil());
      minY = math.min(minY, p.dy.floor());
      maxY = math.max(maxY, p.dy.ceil());
    }
    minX = minX.clamp(0, w - 1);
    maxX = maxX.clamp(0, w - 1);
    minY = minY.clamp(0, h - 1);
    maxY = maxY.clamp(0, h - 1);

    final n = pxPts.length;
    final val = add ? 255 : 0;
    for (var y = minY; y <= maxY; y++) {
      final fy = y + 0.5;
      final nodes = <double>[];
      var j = n - 1;
      for (var i = 0; i < n; i++) {
        final pi = pxPts[i];
        final pj = pxPts[j];
        if ((pi.dy < fy && pj.dy >= fy) || (pj.dy < fy && pi.dy >= fy)) {
          nodes.add(pi.dx + (fy - pi.dy) / (pj.dy - pi.dy) * (pj.dx - pi.dx));
        }
        j = i;
      }
      nodes.sort();
      for (var k = 0; k + 1 < nodes.length; k += 2) {
        final xStart = nodes[k].ceil().clamp(minX, maxX);
        final xEnd = nodes[k + 1].floor().clamp(minX, maxX);
        final rowOffset = y * w;
        for (var x = xStart; x <= xEnd; x++) {
          mask[rowOffset + x] = val;
        }
      }
    }
    return mask;
  }

  /// Paints or erases a smooth capsule stroke between two normalized points.
  static Uint8List brushStrokeMask(
    Uint8List mask,
    int w,
    int h,
    Offset fromNorm,
    Offset toNorm,
    double radiusPx, {
    required bool erase,
  }) {
    final out = mask.length == w * h
        ? Uint8List.fromList(mask)
        : Uint8List(w * h);
    if (w <= 0 || h <= 0) return out;
    final x0 = fromNorm.dx.clamp(0.0, 1.0) * (w - 1);
    final y0 = fromNorm.dy.clamp(0.0, 1.0) * (h - 1);
    final x1 = toNorm.dx.clamp(0.0, 1.0) * (w - 1);
    final y1 = toNorm.dy.clamp(0.0, 1.0) * (h - 1);
    final r = radiusPx.clamp(1.5, math.max(w, h) * 0.25);
    final rSq = r * r;
    final dx = x1 - x0;
    final dy = y1 - y0;
    final lenSq = dx * dx + dy * dy;

    final minX = (math.min(x0, x1) - r).floor().clamp(0, w - 1);
    final maxX = (math.max(x0, x1) + r).ceil().clamp(0, w - 1);
    final minY = (math.min(y0, y1) - r).floor().clamp(0, h - 1);
    final maxY = (math.max(y0, y1) + r).ceil().clamp(0, h - 1);
    final val = erase ? 0 : 255;

    for (var y = minY; y <= maxY; y++) {
      final row = y * w;
      for (var x = minX; x <= maxX; x++) {
        var t = lenSq > 0.0001 ? ((x - x0) * dx + (y - y0) * dy) / lenSq : 0.0;
        t = t.clamp(0.0, 1.0);
        final px = x0 + t * dx;
        final py = y0 + t * dy;
        final dSq = (x - px) * (x - px) + (y - py) * (y - py);
        if (dSq <= rSq) {
          out[row + x] = val;
        }
      }
    }
    return out;
  }

  /// Auto-detects connected border background pixels and returns a foreground
  /// selection mask (`255` = subject, `0` = background).
  static Uint8List autoSubjectMaskFromBorders(
    Uint8List rgba,
    int w,
    int h, {
    double tolerance = 68.0,
  }) {
    final mask = Uint8List(w * h);
    if (w <= 0 || h <= 0 || rgba.length < w * h * 4) return mask;
    var sr = 0.0, sg = 0.0, sb = 0.0;
    var cnt = 0;
    for (final (cx, cy) in [(2, 2), (w - 3, 2), (2, h - 3), (w - 3, h - 3)]) {
      final px = cx.clamp(0, w - 1);
      final py = cy.clamp(0, h - 1);
      final i = (py * w + px) * 4;
      sr += rgba[i];
      sg += rgba[i + 1];
      sb += rgba[i + 2];
      cnt++;
    }
    final cr = sr / cnt, cg = sg / cnt, cb = sb / cnt;
    final tolSq = tolerance * tolerance;
    final isBgVisited = Uint8List(w * h);
    final stack = <int>[];

    void trySeed(int x, int y) {
      final idx = y * w + x;
      if (isBgVisited[idx] != 0) return;
      final i = idx * 4;
      final dr = rgba[i] - cr;
      final dg = rgba[i + 1] - cg;
      final db = rgba[i + 2] - cb;
      if (rgba[i + 3] < 20 || (dr * dr + dg * dg + db * db) <= tolSq) {
        isBgVisited[idx] = 1;
        stack.add(idx);
      }
    }

    for (var x = 0; x < w; x++) {
      trySeed(x, 0);
      trySeed(x, h - 1);
    }
    for (var y = 0; y < h; y++) {
      trySeed(0, y);
      trySeed(w - 1, y);
    }
    while (stack.isNotEmpty) {
      final idx = stack.removeLast();
      final x = idx % w;
      final y = idx ~/ w;
      if (x > 0) trySeed(x - 1, y);
      if (x + 1 < w) trySeed(x + 1, y);
      if (y > 0) trySeed(x, y - 1);
      if (y + 1 < h) trySeed(x, y + 1);
    }
    for (var i = 0; i < w * h; i++) {
      mask[i] = isBgVisited[i] == 0 ? 255 : 0;
    }
    return mask;
  }

  /// Applies [mask] to [rgba] (`keepSelected = true` keeps mask & clears
  /// outside; `false` erases mask & keeps outside), with optional edge feather.
  static Uint8List applyMaskCutout(
    Uint8List rgba,
    int w,
    int h,
    Uint8List mask, {
    bool keepSelected = true,
    int featherPx = 1,
  }) {
    final out = Uint8List.fromList(rgba);
    if (w <= 0 || h <= 0 || rgba.length < w * h * 4 || mask.length != w * h) {
      return out;
    }
    final alphaMask = Uint8List(w * h);
    for (var i = 0; i < w * h; i++) {
      final selected = mask[i] >= 128;
      alphaMask[i] = (keepSelected ? selected : !selected) ? 255 : 0;
    }

    Uint8List finalAlpha = alphaMask;
    if (featherPx > 0) {
      final r = featherPx.clamp(1, 3);
      final feathered = Uint8List.fromList(alphaMask);
      for (var y = r; y < h - r; y++) {
        for (var x = r; x < w - r; x++) {
          final idx = y * w + x;
          final c = alphaMask[idx];
          final neighborsSame =
              alphaMask[idx - 1] == c &&
              alphaMask[idx + 1] == c &&
              alphaMask[idx - w] == c &&
              alphaMask[idx + w] == c;
          if (neighborsSame) continue;
          var sum = 0;
          var cnt = 0;
          for (var dy = -r; dy <= r; dy++) {
            final row = (y + dy) * w;
            for (var dx = -r; dx <= r; dx++) {
              sum += alphaMask[row + x + dx];
              cnt++;
            }
          }
          feathered[idx] = (sum / cnt).round().clamp(0, 255);
        }
      }
      finalAlpha = feathered;
    }

    for (var i = 0; i < w * h; i++) {
      final origA = out[i * 4 + 3];
      out[i * 4 + 3] = ((origA * finalAlpha[i]) ~/ 255).clamp(0, 255);
    }
    return out;
  }

  /// Finds the normalized tight bounding box around non-transparent pixels.
  static Rect computeAutoTrimRect(
    Uint8List rgba,
    int w,
    int h, {
    int alphaThreshold = 8,
  }) {
    if (w <= 0 || h <= 0 || rgba.length < w * h * 4) {
      return const Rect.fromLTWH(0, 0, 1, 1);
    }
    var minX = w;
    var minY = h;
    var maxX = -1;
    var maxY = -1;
    for (var y = 0; y < h; y++) {
      final row = y * w;
      for (var x = 0; x < w; x++) {
        if (rgba[(row + x) * 4 + 3] > alphaThreshold) {
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
        }
      }
    }
    if (maxX < minX || maxY < minY) {
      return const Rect.fromLTWH(0, 0, 1, 1);
    }
    final padX = math.max(1, (w * 0.02).round());
    final padY = math.max(1, (h * 0.02).round());
    final l = ((minX - padX).clamp(0, w - 1)) / w;
    final t = ((minY - padY).clamp(0, h - 1)) / h;
    final r = ((maxX + 1 + padX).clamp(1, w)) / w;
    final b = ((maxY + 1 + padY).clamp(1, h)) / h;
    return Rect.fromLTRB(l, t, r, b);
  }

  /// Crops RGBA pixels to a normalized rectangle (`0..1`).
  static ({Uint8List rgba, int width, int height}) cropRgba(
    Uint8List rgba,
    int w,
    int h,
    Rect normRect,
  ) {
    if (w <= 0 || h <= 0) return (rgba: rgba, width: w, height: h);
    final l = (normRect.left.clamp(0.0, 0.98) * w).floor().clamp(0, w - 2);
    final t = (normRect.top.clamp(0.0, 0.98) * h).floor().clamp(0, h - 2);
    final r = (normRect.right.clamp(0.02, 1.0) * w).ceil().clamp(l + 2, w);
    final b = (normRect.bottom.clamp(0.02, 1.0) * h).ceil().clamp(t + 2, h);
    final nw = r - l;
    final nh = b - t;
    final out = Uint8List(nw * nh * 4);
    for (var y = 0; y < nh; y++) {
      final srcStart = ((t + y) * w + l) * 4;
      final dstStart = y * nw * 4;
      out.setRange(dstStart, dstStart + nw * 4, rgba, srcStart);
    }
    return (rgba: out, width: nw, height: nh);
  }

  /// High-quality bilinear resample + optional sharpen pass for crisp upscaling.
  static Uint8List resizeRgbaBilinear(
    Uint8List rgba,
    int srcW,
    int srcH,
    int dstW,
    int dstH, {
    double sharpenAmount = 0.0,
  }) {
    if (srcW <= 0 || srcH <= 0 || dstW <= 0 || dstH <= 0) return rgba;
    final out = Uint8List(dstW * dstH * 4);
    final xRatio = srcW > 1 ? (srcW - 1) / math.max(1, dstW - 1) : 0.0;
    final yRatio = srcH > 1 ? (srcH - 1) / math.max(1, dstH - 1) : 0.0;

    for (var y = 0; y < dstH; y++) {
      final gy = y * yRatio;
      final y0 = gy.floor().clamp(0, srcH - 1);
      final y1 = (y0 + 1).clamp(0, srcH - 1);
      final wy = gy - y0;
      for (var x = 0; x < dstW; x++) {
        final gx = x * xRatio;
        final x0 = gx.floor().clamp(0, srcW - 1);
        final x1 = (x0 + 1).clamp(0, srcW - 1);
        final wx = gx - x0;

        final i00 = (y0 * srcW + x0) * 4;
        final i10 = (y0 * srcW + x1) * 4;
        final i01 = (y1 * srcW + x0) * 4;
        final i11 = (y1 * srcW + x1) * 4;
        final di = (y * dstW + x) * 4;
        final w00 = (1 - wx) * (1 - wy);
        final w10 = wx * (1 - wy);
        final w01 = (1 - wx) * wy;
        final w11 = wx * wy;
        for (var c = 0; c < 4; c++) {
          out[di + c] =
              (rgba[i00 + c] * w00 +
                      rgba[i10 + c] * w10 +
                      rgba[i01 + c] * w01 +
                      rgba[i11 + c] * w11)
                  .round()
                  .clamp(0, 255);
        }
      }
    }
    if (sharpenAmount > 0.01) {
      return _sharpenRgba(out, dstW, dstH, sharpenAmount);
    }
    return out;
  }

  /// Applies brightness, contrast, saturation, hue shift, warmth, and sharpness.
  static Uint8List adjustImageColorsRgba(
    Uint8List rgba,
    int w,
    int h, {
    double brightness = 0.0,
    double contrast = 1.0,
    double saturation = 1.0,
    double hueDeg = 0.0,
    double warmth = 0.0,
    double sharpen = 0.0,
  }) {
    final out = Uint8List.fromList(rgba);
    if (w <= 0 || h <= 0 || out.length < w * h * 4) return out;
    final hueRad = hueDeg * math.pi / 180.0;
    final cosA = math.cos(hueRad);
    final sinA = math.sin(hueRad);
    final hasHue = hueDeg.abs() > 0.5;
    final brightAdd = brightness * 255.0;
    final warmShift = warmth * 42.0;

    for (var i = 0; i + 3 < out.length; i += 4) {
      if (out[i + 3] == 0) continue;
      var r = out[i].toDouble();
      var g = out[i + 1].toDouble();
      var b = out[i + 2].toDouble();

      if (hasHue) {
        // Luminance-preserving RGB hue rotation matrix.
        const k = 1.0 / 3.0;
        final sq3 = math.sqrt(k);
        final r2 =
            r * (cosA + (1 - cosA) * k) +
            g * ((1 - cosA) * k - sq3 * sinA) +
            b * ((1 - cosA) * k + sq3 * sinA);
        final g2 =
            r * ((1 - cosA) * k + sq3 * sinA) +
            g * (cosA + (1 - cosA) * k) +
            b * ((1 - cosA) * k - sq3 * sinA);
        final b2 =
            r * ((1 - cosA) * k - sq3 * sinA) +
            g * ((1 - cosA) * k + sq3 * sinA) +
            b * (cosA + (1 - cosA) * k);
        r = r2;
        g = g2;
        b = b2;
      }

      if ((warmth).abs() > 0.005) {
        r += warmShift;
        b -= warmShift;
      }
      if ((saturation - 1.0).abs() > 0.005) {
        final luma = 0.299 * r + 0.587 * g + 0.114 * b;
        r = luma + (r - luma) * saturation;
        g = luma + (g - luma) * saturation;
        b = luma + (b - luma) * saturation;
      }
      if ((contrast - 1.0).abs() > 0.005 || brightness.abs() > 0.005) {
        r = (r - 128.0) * contrast + 128.0 + brightAdd;
        g = (g - 128.0) * contrast + 128.0 + brightAdd;
        b = (b - 128.0) * contrast + 128.0 + brightAdd;
      }

      out[i] = r.round().clamp(0, 255);
      out[i + 1] = g.round().clamp(0, 255);
      out[i + 2] = b.round().clamp(0, 255);
    }

    if (sharpen > 0.01) {
      return _sharpenRgba(out, w, h, sharpen);
    }
    return out;
  }

  static Uint8List _sharpenRgba(Uint8List rgba, int w, int h, double amount) {
    final k = amount.clamp(0.0, 1.5);
    final out = Uint8List.fromList(rgba);
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        final idx = (y * w + x) * 4;
        if (rgba[idx + 3] == 0) continue;
        final up = idx - w * 4;
        final dn = idx + w * 4;
        final lt = idx - 4;
        final rt = idx + 4;
        for (var c = 0; c < 3; c++) {
          final center = rgba[idx + c].toDouble();
          final avg =
              (rgba[up + c] + rgba[dn + c] + rgba[lt + c] + rgba[rt + c]) *
              0.25;
          out[idx + c] = (center + (center - avg) * k).round().clamp(0, 255);
        }
      }
    }
    return out;
  }

  /// Decodes raw RGBA buffer into a Flutter [ui.Image].
  static Future<ui.Image> rgbaToUiImage(Uint8List rgba, int w, int h) {
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      rgba,
      w,
      h,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    return completer.future;
  }

  /// Adds a crisp [rimPx] sticker outline around opaque alpha contours.
  static Uint8List applyStickerOutlineRim(
    Uint8List rgba,
    int w,
    int h, {
    int rimPx = 2,
    int rimColor = 0xFFFFFFFF,
  }) {
    if (w <= 0 || h <= 0 || rgba.length < w * h * 4) return rgba;
    final out = Uint8List.fromList(rgba);
    final rr = (rimColor >> 16) & 0xFF;
    final rg = (rimColor >> 8) & 0xFF;
    final rb = rimColor & 0xFF;
    final r = rimPx.clamp(1, 5);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final idx = (y * w + x) * 4;
        if (rgba[idx + 3] > 28) continue;
        var nearOpaque = false;
        for (var dy = -r; dy <= r && !nearOpaque; dy++) {
          final ny = y + dy;
          if (ny < 0 || ny >= h) continue;
          for (var dx = -r; dx <= r; dx++) {
            final nx = x + dx;
            if (nx < 0 || nx >= w) continue;
            if (dx * dx + dy * dy > r * r + 1) continue;
            if (rgba[(ny * w + nx) * 4 + 3] > 180) {
              nearOpaque = true;
              break;
            }
          }
        }
        if (nearOpaque) {
          out[idx] = rr;
          out[idx + 1] = rg;
          out[idx + 2] = rb;
          out[idx + 3] = 240;
        }
      }
    }
    return out;
  }

  /// Extracts the dominant design/subject onto a transparent background and
  /// auto-trims transparent outer margins in one pass.
  static ({Uint8List rgba, int width, int height}) extractDesignCutoutAndTrim(
    Uint8List rgba,
    int w,
    int h, {
    double tolerance = 68.0,
    int featherPx = 1,
  }) {
    final mask = autoSubjectMaskFromBorders(rgba, w, h, tolerance: tolerance);
    final cutout = applyMaskCutout(
      rgba,
      w,
      h,
      mask,
      keepSelected: true,
      featherPx: featherPx,
    );
    final trimRect = computeAutoTrimRect(cutout, w, h);
    return cropRgba(cutout, w, h, trimRect);
  }

  /// Encodes RGBA buffer to lossless PNG bytes.
  static Future<Uint8List?> rgbaToPngBytes(Uint8List rgba, int w, int h) async {
    final img = await rgbaToUiImage(rgba, w, h);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  }
}

enum _CutoutTool { wand, lasso, keepBrush, eraseBrush }

/// Full interactive Cutout, Crop/Upscale & Color Grading modal for any uploaded
/// or bundled graphic inside the studio editor.
class StudioImageCutoutAndEditSheet extends StatefulWidget {
  const StudioImageCutoutAndEditSheet({
    required this.initialRgba,
    required this.initialWidth,
    required this.initialHeight,
    required this.title,
    required this.onSavePng,
    this.onSaveWithDestinations,
    super.key,
  });

  final Uint8List initialRgba;
  final int initialWidth;
  final int initialHeight;
  final String title;
  final Future<void> Function(Uint8List pngBytes, int width, int height)
  onSavePng;
  final Future<void> Function(
    Uint8List pngBytes,
    int width,
    int height, {
    required bool saveToVault,
    required bool saveToGallery,
  })?
  onSaveWithDestinations;

  @override
  State<StudioImageCutoutAndEditSheet> createState() =>
      _StudioImageCutoutAndEditSheetState();
}

class _StudioImageCutoutAndEditSheetState
    extends State<StudioImageCutoutAndEditSheet> {
  late Uint8List _rgba;
  late int _w;
  late int _h;
  late Uint8List _mask;
  final List<({Uint8List rgba, int w, int h, Uint8List mask})> _undo = [];

  ui.Image? _previewImg;
  int _tab = 0; // 0 = Cutout, 1 = Crop & Size, 2 = Color & FX
  bool _saving = false;
  bool _saveToVault = true;
  bool _saveToGallery = true;

  // Cutout tool parameters
  _CutoutTool _tool = _CutoutTool.wand;
  double _tolerance = 52;
  double _brushPx = 22;
  int _featherPx = 1;
  bool _wandSubtract = false;
  List<Offset> _lassoPts = [];
  Offset? _lastBrushPt;

  // Crop & Resize parameters (normalized 0..1)
  Rect _cropRect = const Rect.fromLTWH(0, 0, 1, 1);
  double? _aspectRatio;

  // Color & FX parameters
  double _brightness = 0.0;
  double _contrast = 1.0;
  double _saturation = 1.0;
  double _hueDeg = 0.0;
  double _warmth = 0.0;
  double _sharpen = 0.0;

  @override
  void initState() {
    super.initState();
    _rgba = Uint8List.fromList(widget.initialRgba);
    _w = widget.initialWidth;
    _h = widget.initialHeight;
    _mask = Uint8List(_w * _h);
    _rebuildPreview();
  }

  void _pushUndo() {
    if (_undo.length > 14) _undo.removeAt(0);
    _undo.add((
      rgba: Uint8List.fromList(_rgba),
      w: _w,
      h: _h,
      mask: Uint8List.fromList(_mask),
    ));
  }

  void _popUndo() {
    if (_undo.isEmpty) return;
    final prev = _undo.removeLast();
    setState(() {
      _rgba = prev.rgba;
      _w = prev.w;
      _h = prev.h;
      _mask = prev.mask;
      _cropRect = const Rect.fromLTWH(0, 0, 1, 1);
    });
    _rebuildPreview();
  }

  Uint8List _currentGradedRgba() {
    final hasGrading =
        _brightness.abs() > 0.005 ||
        (_contrast - 1.0).abs() > 0.005 ||
        (_saturation - 1.0).abs() > 0.005 ||
        _hueDeg.abs() > 0.5 ||
        _warmth.abs() > 0.005 ||
        _sharpen > 0.01;
    if (!hasGrading) return _rgba;
    return StudioBitmapEngine.adjustImageColorsRgba(
      _rgba,
      _w,
      _h,
      brightness: _brightness,
      contrast: _contrast,
      saturation: _saturation,
      hueDeg: _hueDeg,
      warmth: _warmth,
      sharpen: _sharpen,
    );
  }

  Future<void> _rebuildPreview() async {
    final graded = _currentGradedRgba();
    final overlayRgba = Uint8List.fromList(graded);
    // Tint active selection mask cleanly in cyan so user sees selected area live.
    if (_tab == 0) {
      for (var i = 0; i < _w * _h; i++) {
        if (_mask[i] >= 128) {
          final p = i * 4;
          overlayRgba[p] = ((overlayRgba[p] * 0.55) + 14).round().clamp(0, 255);
          overlayRgba[p + 1] = ((overlayRgba[p + 1] * 0.55) + 92).round().clamp(
            0,
            255,
          );
          overlayRgba[p + 2] = ((overlayRgba[p + 2] * 0.55) + 115)
              .round()
              .clamp(0, 255);
        }
      }
    }
    final img = await StudioBitmapEngine.rgbaToUiImage(overlayRgba, _w, _h);
    if (!mounted) return;
    setState(() => _previewImg = img);
  }

  void _applyMaskAction({required bool keepSelected}) {
    final hasAny = _mask.any((v) => v >= 128);
    if (!hasAny) return;
    _pushUndo();
    setState(() {
      _rgba = StudioBitmapEngine.applyMaskCutout(
        _rgba,
        _w,
        _h,
        _mask,
        keepSelected: keepSelected,
        featherPx: _featherPx,
      );
      _mask = Uint8List(_w * _h);
    });
    _rebuildPreview();
  }

  void _invertMask() {
    _pushUndo();
    setState(() {
      for (var i = 0; i < _mask.length; i++) {
        _mask[i] = _mask[i] >= 128 ? 0 : 255;
      }
    });
    _rebuildPreview();
  }

  void _runAutoSubjectMask() {
    _pushUndo();
    setState(() {
      _mask = StudioBitmapEngine.autoSubjectMaskFromBorders(
        _rgba,
        _w,
        _h,
        tolerance: _tolerance,
      );
    });
    _rebuildPreview();
  }

  void _extractDesignTransparentPng() {
    _pushUndo();
    final res = StudioBitmapEngine.extractDesignCutoutAndTrim(
      _rgba,
      _w,
      _h,
      tolerance: _tolerance,
      featherPx: _featherPx,
    );
    setState(() {
      _rgba = res.rgba;
      _w = res.width;
      _h = res.height;
      _mask = Uint8List(_w * _h);
      _cropRect = const Rect.fromLTWH(0, 0, 1, 1);
    });
    _rebuildPreview();
  }

  void _applyStickerOutline() {
    _pushUndo();
    setState(() {
      _rgba = StudioBitmapEngine.applyStickerOutlineRim(
        _rgba,
        _w,
        _h,
        rimPx: 2,
      );
    });
    _rebuildPreview();
  }

  void _applyCropNow() {
    if (_cropRect == const Rect.fromLTWH(0, 0, 1, 1)) return;
    _pushUndo();
    final res = StudioBitmapEngine.cropRgba(_rgba, _w, _h, _cropRect);
    setState(() {
      _rgba = res.rgba;
      _w = res.width;
      _h = res.height;
      _mask = Uint8List(_w * _h);
      _cropRect = const Rect.fromLTWH(0, 0, 1, 1);
    });
    _rebuildPreview();
  }

  void _autoTrimAlpha() {
    _pushUndo();
    final rect = StudioBitmapEngine.computeAutoTrimRect(_rgba, _w, _h);
    final res = StudioBitmapEngine.cropRgba(_rgba, _w, _h, rect);
    setState(() {
      _rgba = res.rgba;
      _w = res.width;
      _h = res.height;
      _mask = Uint8List(_w * _h);
      _cropRect = const Rect.fromLTWH(0, 0, 1, 1);
    });
    _rebuildPreview();
  }

  void _resizeToLongEdge(int targetLongEdge) {
    final curLong = math.max(_w, _h);
    if (curLong <= 0) return;
    final clampedLong = targetLongEdge.clamp(128, 3200);
    final scale = clampedLong / curLong;
    final nw = (_w * scale).round().clamp(32, 3200);
    final nh = (_h * scale).round().clamp(32, 3200);
    if (nw == _w && nh == _h) return;
    _pushUndo();
    setState(() {
      _rgba = StudioBitmapEngine.resizeRgbaBilinear(
        _rgba,
        _w,
        _h,
        nw,
        nh,
        sharpenAmount: scale > 1.05 ? 0.35 : 0.0,
      );
      _w = nw;
      _h = nh;
      _mask = Uint8List(_w * _h);
    });
    _rebuildPreview();
  }

  Future<void> _saveAndFinish() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final finalRgba = _currentGradedRgba();
      final png = await StudioBitmapEngine.rgbaToPngBytes(finalRgba, _w, _h);
      if (png != null) {
        if (widget.onSaveWithDestinations != null) {
          await widget.onSaveWithDestinations!(
            png,
            _w,
            _h,
            saveToVault: _saveToVault,
            saveToGallery: _saveToGallery,
          );
        } else {
          await widget.onSavePng(png, _w, _h);
        }
      }
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _setAspectCrop(double? ratio) {
    setState(() {
      _aspectRatio = ratio;
      if (ratio == null) {
        _cropRect = const Rect.fromLTWH(0, 0, 1, 1);
        return;
      }
      final imgRatio = _w / math.max(1, _h);
      if (imgRatio > ratio) {
        final nw = (ratio / imgRatio).clamp(0.15, 1.0);
        _cropRect = Rect.fromLTWH((1.0 - nw) / 2, 0.0, nw, 1.0);
      } else {
        final nh = (imgRatio / ratio).clamp(0.15, 1.0);
        _cropRect = Rect.fromLTWH(0.0, (1.0 - nh) / 2, 1.0, nh);
      }
    });
  }

  Widget _chip(
    String label, {
    bool active = false,
    Color color = const Color(0xFF0EA5E9),
    required VoidCallback onTap,
    Key? key,
  }) {
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: active
              ? color.withValues(alpha: 0.28)
              : Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? color : Colors.white24),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      backgroundColor: const Color(0xFF090D16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: const Color(0xFF38BDF8).withValues(alpha: 0.5)),
      ),
      child: SizedBox(
        width: double.maxFinite,
        height: (screenH * 0.86).clamp(440.0, 740.0),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Photo & Cutout Studio · ${widget.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '$_w × $_h px · Tap, Circle Lasso, Brush BG Remove, Crop & Grading',
                          style: const TextStyle(
                            color: Color(0xFF7DD3FC),
                            fontSize: 9.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_undo.isNotEmpty)
                    _chip(
                      'Undo',
                      color: const Color(0xFFF59E0B),
                      onTap: _popUndo,
                    ),
                  const SizedBox(width: 4),
                  _chip(
                    _saving ? 'Saving...' : 'Save & Apply',
                    active: true,
                    color: const Color(0xFF22C55E),
                    key: const ValueKey('image-studio-save-btn'),
                    onTap: _saveAndFinish,
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: () => Navigator.of(context).pop(false),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(Icons.close, size: 18, color: Colors.white70),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _chip(
                    '1. Cutout / BG',
                    active: _tab == 0,
                    key: const ValueKey('image-studio-tab-cutout'),
                    onTap: () {
                      setState(() => _tab = 0);
                      _rebuildPreview();
                    },
                  ),
                  _chip(
                    '2. Crop & Size',
                    active: _tab == 1,
                    key: const ValueKey('image-studio-tab-crop'),
                    onTap: () {
                      setState(() => _tab = 1);
                      _rebuildPreview();
                    },
                  ),
                  _chip(
                    '3. Color & FX',
                    active: _tab == 2,
                    key: const ValueKey('image-studio-tab-color'),
                    onTap: () {
                      setState(() => _tab = 2);
                      _rebuildPreview();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    color: const Color(0xFF141B2D),
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final boxW = box.maxWidth;
                        final boxH = box.maxHeight;
                        final scale = math.min(
                          boxW / math.max(1, _w),
                          boxH / math.max(1, _h),
                        );
                        final dispW = _w * scale;
                        final dispH = _h * scale;
                        final dx = (boxW - dispW) / 2;
                        final dy = (boxH - dispH) / 2;

                        Offset toNorm(Offset local) => Offset(
                          ((local.dx - dx) / math.max(1, dispW)).clamp(
                            0.0,
                            1.0,
                          ),
                          ((local.dy - dy) / math.max(1, dispH)).clamp(
                            0.0,
                            1.0,
                          ),
                        );

                        return GestureDetector(
                          key: const ValueKey('image-studio-canvas'),
                          onTapDown: (d) {
                            if (_tab != 0 || _tool != _CutoutTool.wand) return;
                            final norm = toNorm(d.localPosition);
                            _pushUndo();
                            setState(() {
                              _mask = StudioBitmapEngine.floodFillSelectMask(
                                _rgba,
                                _w,
                                _h,
                                (norm.dx * _w).floor(),
                                (norm.dy * _h).floor(),
                                tolerance: _tolerance,
                                existingMask: _mask,
                                add: !_wandSubtract,
                              );
                            });
                            _rebuildPreview();
                          },
                          onPanStart: (d) {
                            final norm = toNorm(d.localPosition);
                            if (_tab == 0) {
                              _pushUndo();
                              if (_tool == _CutoutTool.lasso) {
                                setState(() => _lassoPts = [norm]);
                              } else if (_tool == _CutoutTool.keepBrush ||
                                  _tool == _CutoutTool.eraseBrush) {
                                _lastBrushPt = norm;
                                setState(() {
                                  _mask = StudioBitmapEngine.brushStrokeMask(
                                    _mask,
                                    _w,
                                    _h,
                                    norm,
                                    norm,
                                    _brushPx,
                                    erase: _tool == _CutoutTool.eraseBrush,
                                  );
                                });
                                _rebuildPreview();
                              }
                            }
                          },
                          onPanUpdate: (d) {
                            final norm = toNorm(d.localPosition);
                            if (_tab == 0) {
                              if (_tool == _CutoutTool.lasso) {
                                setState(
                                  () => _lassoPts = [..._lassoPts, norm],
                                );
                              } else if (_tool == _CutoutTool.keepBrush ||
                                  _tool == _CutoutTool.eraseBrush) {
                                final prev = _lastBrushPt ?? norm;
                                _lastBrushPt = norm;
                                setState(() {
                                  _mask = StudioBitmapEngine.brushStrokeMask(
                                    _mask,
                                    _w,
                                    _h,
                                    prev,
                                    norm,
                                    _brushPx,
                                    erase: _tool == _CutoutTool.eraseBrush,
                                  );
                                });
                                _rebuildPreview();
                              }
                            } else if (_tab == 1) {
                              final delta = Offset(
                                d.delta.dx / math.max(1, dispW),
                                d.delta.dy / math.max(1, dispH),
                              );
                              setState(() {
                                final nl = (_cropRect.left + delta.dx).clamp(
                                  0.0,
                                  1.0 - _cropRect.width,
                                );
                                final nt = (_cropRect.top + delta.dy).clamp(
                                  0.0,
                                  1.0 - _cropRect.height,
                                );
                                _cropRect = Rect.fromLTWH(
                                  nl,
                                  nt,
                                  _cropRect.width,
                                  _cropRect.height,
                                );
                              });
                            }
                          },
                          onPanEnd: (_) {
                            _lastBrushPt = null;
                            if (_tab == 0 &&
                                _tool == _CutoutTool.lasso &&
                                _lassoPts.length >= 3) {
                              setState(() {
                                _mask = StudioBitmapEngine.polygonSelectMask(
                                  _w,
                                  _h,
                                  _lassoPts,
                                  existingMask: _mask,
                                  add: !_wandSubtract,
                                );
                                _lassoPts = [];
                              });
                              _rebuildPreview();
                            }
                          },
                          child: CustomPaint(
                            size: Size(boxW, boxH),
                            painter: _StudioCanvasPainter(
                              image: _previewImg,
                              imageRect: Rect.fromLTWH(dx, dy, dispW, dispH),
                              lassoPoints: _lassoPts,
                              cropRect: _tab == 1 ? _cropRect : null,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 158,
                child: SingleChildScrollView(
                  child: _tab == 0
                      ? _buildCutoutControls()
                      : _tab == 1
                      ? _buildCropControls()
                      : _buildColorControls(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCutoutControls() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            _chip(
              'Tap Wand',
              active: _tool == _CutoutTool.wand,
              key: const ValueKey('cutout-tool-wand'),
              onTap: () => setState(() => _tool = _CutoutTool.wand),
            ),
            _chip(
              'Circle Lasso',
              active: _tool == _CutoutTool.lasso,
              key: const ValueKey('cutout-tool-lasso'),
              onTap: () => setState(() => _tool = _CutoutTool.lasso),
            ),
            _chip(
              'Keep Brush',
              active: _tool == _CutoutTool.keepBrush,
              color: const Color(0xFF22C55E),
              onTap: () => setState(() => _tool = _CutoutTool.keepBrush),
            ),
            _chip(
              'Erase Brush',
              active: _tool == _CutoutTool.eraseBrush,
              color: const Color(0xFFEF4444),
              onTap: () => setState(() => _tool = _CutoutTool.eraseBrush),
            ),
            _chip(
              _wandSubtract ? 'Mode: Subtract' : 'Mode: Add',
              active: _wandSubtract,
              color: const Color(0xFFF59E0B),
              onTap: () => setState(() => _wandSubtract = !_wandSubtract),
            ),
            _chip(
              'Auto Subject',
              color: const Color(0xFFA855F7),
              onTap: _runAutoSubjectMask,
            ),
            _chip(
              'Extract Design',
              color: const Color(0xFF06B6D4),
              key: const ValueKey('cutout-extract-design'),
              onTap: _extractDesignTransparentPng,
            ),
            _chip(
              'Sticker Rim',
              color: const Color(0xFFEAB308),
              onTap: _applyStickerOutline,
            ),
            _chip(
              _saveToVault ? '✓ Vault' : 'Vault',
              active: _saveToVault,
              color: const Color(0xFF10B981),
              onTap: () => setState(() => _saveToVault = !_saveToVault),
            ),
            _chip(
              _saveToGallery ? '✓ Gallery' : 'Gallery',
              active: _saveToGallery,
              color: const Color(0xFF3B82F6),
              onTap: () => setState(() => _saveToGallery = !_saveToGallery),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 5,
          children: [
            _chip(
              'Keep Selection (Remove BG)',
              active: true,
              color: const Color(0xFF22C55E),
              key: const ValueKey('cutout-keep-selection'),
              onTap: () => _applyMaskAction(keepSelected: true),
            ),
            _chip(
              'Delete Selection (Keep BG)',
              active: true,
              color: const Color(0xFFF43F5E),
              key: const ValueKey('cutout-delete-selection'),
              onTap: () => _applyMaskAction(keepSelected: false),
            ),
            _chip(
              'Invert Mask',
              color: const Color(0xFF38BDF8),
              onTap: _invertMask,
            ),
            _chip(
              'Clear Mask',
              color: const Color(0xFF64748B),
              onTap: () {
                setState(() => _mask = Uint8List(_w * _h));
                _rebuildPreview();
              },
            ),
          ],
        ),
        _smallSlider(
          'Tolerance',
          _tolerance,
          10,
          150,
          (v) => setState(() => _tolerance = v),
          labelText: _tolerance.round().toString(),
        ),
        _smallSlider(
          'Brush Size',
          _brushPx,
          4,
          64,
          (v) => setState(() => _brushPx = v),
          labelText: '${_brushPx.round()}px',
        ),
        _smallSlider(
          'Feather',
          _featherPx.toDouble(),
          0,
          3,
          (v) => setState(() => _featherPx = v.round()),
          labelText: '${_featherPx}px',
        ),
      ],
    );
  }

  Widget _buildCropControls() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            _chip(
              'Free',
              active: _aspectRatio == null,
              onTap: () => _setAspectCrop(null),
            ),
            _chip(
              '1:1 Square',
              active: _aspectRatio == 1.0,
              onTap: () => _setAspectCrop(1.0),
            ),
            _chip(
              '4:3',
              active: _aspectRatio == 4 / 3,
              onTap: () => _setAspectCrop(4 / 3),
            ),
            _chip(
              '3:4 Card',
              active: _aspectRatio == 3 / 4,
              onTap: () => _setAspectCrop(3 / 4),
            ),
            _chip(
              '16:9 Banner',
              active: _aspectRatio == 16 / 9,
              onTap: () => _setAspectCrop(16 / 9),
            ),
            _chip(
              'Apply Crop',
              active: true,
              color: const Color(0xFF22C55E),
              onTap: _applyCropNow,
            ),
            _chip(
              'Auto Trim Alpha',
              color: const Color(0xFFA855F7),
              onTap: _autoTrimAlpha,
            ),
          ],
        ),
        const SizedBox(height: 6),
        _smallSlider('Crop Scale', _cropRect.width.clamp(0.2, 1.0), 0.2, 1.0, (
          v,
        ) {
          setState(() {
            final w = v;
            final h = _aspectRatio != null
                ? (w / _aspectRatio! * (_w / math.max(1, _h))).clamp(0.2, 1.0)
                : _cropRect.height;
            _cropRect = Rect.fromLTWH(
              ((1.0 - w) / 2).clamp(0.0, 1.0 - w),
              ((1.0 - h) / 2).clamp(0.0, 1.0 - h),
              w,
              h,
            );
          });
        }, labelText: '${(_cropRect.width * 100).round()}%'),
        const SizedBox(height: 4),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            _chip(
              '0.5x',
              onTap: () => _resizeToLongEdge((math.max(_w, _h) * 0.5).round()),
            ),
            _chip('1024px', onTap: () => _resizeToLongEdge(1024)),
            _chip(
              '2x Upscale',
              color: const Color(0xFF0EA5E9),
              onTap: () => _resizeToLongEdge(math.max(_w, _h) * 2),
            ),
            _chip(
              '2048px HD',
              color: const Color(0xFF22C55E),
              onTap: () => _resizeToLongEdge(2048),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildColorControls() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            _chip(
              'Original',
              onTap: () {
                setState(() {
                  _brightness = 0.0;
                  _contrast = 1.0;
                  _saturation = 1.0;
                  _hueDeg = 0.0;
                  _warmth = 0.0;
                  _sharpen = 0.0;
                });
                _rebuildPreview();
              },
            ),
            _chip(
              'Vivid',
              color: const Color(0xFFEC4899),
              onTap: () {
                setState(() {
                  _contrast = 1.18;
                  _saturation = 1.35;
                  _sharpen = 0.25;
                });
                _rebuildPreview();
              },
            ),
            _chip(
              'Warm Gold',
              color: const Color(0xFFF59E0B),
              onTap: () {
                setState(() {
                  _warmth = 0.28;
                  _saturation = 1.15;
                });
                _rebuildPreview();
              },
            ),
            _chip(
              'Cool Ice',
              color: const Color(0xFF38BDF8),
              onTap: () {
                setState(() {
                  _warmth = -0.28;
                  _contrast = 1.10;
                });
                _rebuildPreview();
              },
            ),
            _chip(
              'Crisp B&W',
              color: const Color(0xFF94A3B8),
              onTap: () {
                setState(() {
                  _saturation = 0.0;
                  _contrast = 1.24;
                });
                _rebuildPreview();
              },
            ),
          ],
        ),
        _smallSlider('Hue Shift', _hueDeg, -180, 180, (v) {
          setState(() => _hueDeg = v);
          _rebuildPreview();
        }, labelText: '${_hueDeg.round()}°'),
        _smallSlider('Saturation', _saturation, 0.0, 2.0, (v) {
          setState(() => _saturation = v);
          _rebuildPreview();
        }, labelText: '${(_saturation * 100).round()}%'),
        _smallSlider('Contrast', _contrast, 0.5, 1.8, (v) {
          setState(() => _contrast = v);
          _rebuildPreview();
        }, labelText: '${(_contrast * 100).round()}%'),
        _smallSlider('Brightness', _brightness, -0.4, 0.4, (v) {
          setState(() => _brightness = v);
          _rebuildPreview();
        }, labelText: '${(_brightness * 100).round()}%'),
        _smallSlider('Sharpen', _sharpen, 0.0, 1.2, (v) {
          setState(() => _sharpen = v);
          _rebuildPreview();
        }, labelText: _sharpen.toStringAsFixed(2)),
      ],
    );
  }

  Widget _smallSlider(
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged, {
    required String labelText,
  }) {
    return SizedBox(
      height: 24,
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 9.5),
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 9),
              ),
              child: Slider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                activeColor: const Color(0xFF38BDF8),
                inactiveColor: Colors.white24,
                onChanged: onChanged,
              ),
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(
              labelText,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Color(0xFF7DD3FC),
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StudioCanvasPainter extends CustomPainter {
  const _StudioCanvasPainter({
    required this.image,
    required this.imageRect,
    required this.lassoPoints,
    required this.cropRect,
  });

  final ui.Image? image;
  final Rect imageRect;
  final List<Offset> lassoPoints;
  final Rect? cropRect;

  @override
  void paint(Canvas canvas, Size size) {
    // Draw subtle transparency checkerboard inside imageRect.
    const cell = 10.0;
    canvas.save();
    canvas.clipRect(imageRect);
    final cLight = Paint()..color = const Color(0xFF28324A);
    final cDark = Paint()..color = const Color(0xFF1A2235);
    canvas.drawRect(imageRect, cDark);
    for (var y = imageRect.top; y < imageRect.bottom; y += cell * 2) {
      for (var x = imageRect.left; x < imageRect.right; x += cell * 2) {
        canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), cLight);
        canvas.drawRect(Rect.fromLTWH(x + cell, y + cell, cell, cell), cLight);
      }
    }
    if (image != null) {
      paintImage(
        canvas: canvas,
        rect: imageRect,
        image: image!,
        fit: BoxFit.fill,
        filterQuality: FilterQuality.medium,
      );
    }
    canvas.restore();

    if (lassoPoints.length >= 2) {
      final path = Path();
      for (var i = 0; i < lassoPoints.length; i++) {
        final pt = Offset(
          imageRect.left + lassoPoints[i].dx * imageRect.width,
          imageRect.top + lassoPoints[i].dy * imageRect.height,
        );
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF00F0FF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    if (cropRect != null) {
      final cr = Rect.fromLTWH(
        imageRect.left + cropRect!.left * imageRect.width,
        imageRect.top + cropRect!.top * imageRect.height,
        cropRect!.width * imageRect.width,
        cropRect!.height * imageRect.height,
      );
      canvas.drawRect(
        cr,
        Paint()
          ..color = const Color(0xFFA4FF00)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StudioCanvasPainter oldDelegate) =>
      oldDelegate.image != image ||
      oldDelegate.imageRect != imageRect ||
      oldDelegate.lassoPoints != lassoPoints ||
      oldDelegate.cropRect != cropRect;
}
