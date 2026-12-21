import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Detected disconnected foreground subject region from [StudioBitmapEngine.detectSubjectRegions].
class StudioSubjectRegion {
  const StudioSubjectRegion({
    required this.id,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
    required this.pixelCount,
    required this.mask,
  });

  final int id;
  final int left;
  final int top;
  final int right;
  final int bottom;
  final int pixelCount;
  final Uint8List mask;

  int get width => math.max(1, right - left + 1);
  int get height => math.max(1, bottom - top + 1);

  Rect normalizedRect(int imgW, int imgH) => Rect.fromLTRB(
    (left / math.max(1, imgW)).clamp(0.0, 1.0),
    (top / math.max(1, imgH)).clamp(0.0, 1.0),
    ((right + 1) / math.max(1, imgW)).clamp(0.0, 1.0),
    ((bottom + 1) / math.max(1, imgH)).clamp(0.0, 1.0),
  );
}

/// Programmatic multi-stop gradient & dominant color palette extracted from any image.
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

/// Pure-Dart RGBA8888 pixel engine powering fast typed-buffer Tap Magic Wand,
/// Global Color Match, Freehand Lasso, Keep/Erase/Restore Brushes, Morphological
/// Edge Shrink/Expand, Auto Subject / Design Extract, Multi-Subject Split,
/// Smart Gradient Palette Extraction, Eyedropper, Full-Res Alpha Upsample,
/// Auto-Trim Alpha, Upscale, and Color Grading.
class StudioBitmapEngine {
  StudioBitmapEngine._();

  /// Fast BFS flood-fill selection starting at ([seedX], [seedY]) within RGB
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
    final total = w * h;
    final mask = existingMask != null && existingMask.length == total
        ? Uint8List.fromList(existingMask)
        : Uint8List(total);
    if (w <= 0 || h <= 0 || rgba.length < total * 4) return mask;
    final sx = seedX.clamp(0, w - 1);
    final sy = seedY.clamp(0, h - 1);
    final startIdx = sy * w + sx;
    final si = startIdx * 4;
    final sr = rgba[si].toDouble();
    final sg = rgba[si + 1].toDouble();
    final sb = rgba[si + 2].toDouble();
    final sa = rgba[si + 3];
    final tolSq = tolerance * tolerance;

    final visited = Uint8List(total);
    final queue = Int32List(total);
    var head = 0;
    var tail = 0;
    queue[tail++] = startIdx;
    visited[startIdx] = 1;
    final fillVal = add ? 255 : 0;

    bool matches(int pxIdx) {
      final i = pxIdx * 4;
      if (sa < 12) return rgba[i + 3] < 20;
      if (rgba[i + 3] < 12) return false;
      final dr = rgba[i] - sr;
      final dg = rgba[i + 1] - sg;
      final db = rgba[i + 2] - sb;
      return (dr * dr + dg * dg + db * db) <= tolSq;
    }

    while (head < tail) {
      final idx = queue[head++];
      mask[idx] = fillVal;
      final x = idx % w;
      final y = idx ~/ w;
      if (x > 0) {
        final n = idx - 1;
        if (visited[n] == 0 && matches(n)) {
          visited[n] = 1;
          queue[tail++] = n;
        }
      }
      if (x + 1 < w) {
        final n = idx + 1;
        if (visited[n] == 0 && matches(n)) {
          visited[n] = 1;
          queue[tail++] = n;
        }
      }
      if (y > 0) {
        final n = idx - w;
        if (visited[n] == 0 && matches(n)) {
          visited[n] = 1;
          queue[tail++] = n;
        }
      }
      if (y + 1 < h) {
        final n = idx + w;
        if (visited[n] == 0 && matches(n)) {
          visited[n] = 1;
          queue[tail++] = n;
        }
      }
    }
    return mask;
  }

  /// Selects ALL pixels matching the sampled color at ([seedX], [seedY]) across
  /// the entire image (ideal for white gaps inside logos/handles).
  static Uint8List selectSimilarColorMask(
    Uint8List rgba,
    int w,
    int h,
    int seedX,
    int seedY, {
    double tolerance = 44.0,
    Uint8List? existingMask,
    bool add = true,
  }) {
    final total = w * h;
    final mask = existingMask != null && existingMask.length == total
        ? Uint8List.fromList(existingMask)
        : Uint8List(total);
    if (w <= 0 || h <= 0 || rgba.length < total * 4) return mask;
    final sx = seedX.clamp(0, w - 1);
    final sy = seedY.clamp(0, h - 1);
    final si = (sy * w + sx) * 4;
    final sr = rgba[si].toDouble();
    final sg = rgba[si + 1].toDouble();
    final sb = rgba[si + 2].toDouble();
    final sa = rgba[si + 3];
    final tolSq = tolerance * tolerance;
    final fillVal = add ? 255 : 0;

    for (var i = 0; i < total; i++) {
      final p = i * 4;
      if (sa < 12) {
        if (rgba[p + 3] < 20) mask[i] = fillVal;
        continue;
      }
      if (rgba[p + 3] < 12) continue;
      final dr = rgba[p] - sr;
      final dg = rgba[p + 1] - sg;
      final db = rgba[p + 2] - sb;
      if ((dr * dr + dg * dg + db * db) <= tolSq) {
        mask[i] = fillVal;
      }
    }
    return mask;
  }

  /// Erodes (`dilate = false`, removes white fringes) or dilates (`dilate = true`)
  /// the selection mask by [radiusPx] pixels.
  static Uint8List morphMask(
    Uint8List mask,
    int w,
    int h, {
    required bool dilate,
    int radiusPx = 1,
  }) {
    final total = w * h;
    if (w <= 0 || h <= 0 || mask.length != total) return mask;
    final out = Uint8List.fromList(mask);
    final r = radiusPx.clamp(1, 3);
    for (var y = r; y < h - r; y++) {
      final row = y * w;
      for (var x = r; x < w - r; x++) {
        final idx = row + x;
        final cur = mask[idx] >= 128;
        if (dilate && cur) continue;
        if (!dilate && !cur) continue;
        var hit = false;
        for (var dy = -r; dy <= r && !hit; dy++) {
          final nRow = (y + dy) * w;
          for (var dx = -r; dx <= r; dx++) {
            final nSel = mask[nRow + x + dx] >= 128;
            if (dilate ? nSel : !nSel) {
              hit = true;
              break;
            }
          }
        }
        if (hit) {
          out[idx] = dilate ? 255 : 0;
        }
      }
    }
    return out;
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

  /// Paints or erases a smooth capsule stroke between two normalized points
  /// onto a selection mask.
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

  /// Paints transparency (`erase = true`) OR restores original pixels from
  /// [baseRgba] (`erase = false`) directly along a normalized brush path.
  static Uint8List directPixelBrushStroke(
    Uint8List rgba,
    Uint8List baseRgba,
    int w,
    int h,
    List<Offset> normPts,
    double radiusPx, {
    required bool erase,
  }) {
    final out = Uint8List.fromList(rgba);
    if (w <= 0 || h <= 0 || normPts.isEmpty) return out;
    final r = radiusPx.clamp(1.5, math.max(w, h) * 0.25);
    final rSq = r * r;
    for (var s = 0; s < normPts.length; s++) {
      final p0 = normPts[s];
      final p1 = s + 1 < normPts.length ? normPts[s + 1] : p0;
      final x0 = p0.dx.clamp(0.0, 1.0) * (w - 1);
      final y0 = p0.dy.clamp(0.0, 1.0) * (h - 1);
      final x1 = p1.dx.clamp(0.0, 1.0) * (w - 1);
      final y1 = p1.dy.clamp(0.0, 1.0) * (h - 1);
      final dx = x1 - x0;
      final dy = y1 - y0;
      final lenSq = dx * dx + dy * dy;
      final minX = (math.min(x0, x1) - r).floor().clamp(0, w - 1);
      final maxX = (math.max(x0, x1) + r).ceil().clamp(0, w - 1);
      final minY = (math.min(y0, y1) - r).floor().clamp(0, h - 1);
      final maxY = (math.max(y0, y1) + r).ceil().clamp(0, h - 1);
      for (var y = minY; y <= maxY; y++) {
        final row = y * w;
        for (var x = minX; x <= maxX; x++) {
          var t = lenSq > 0.0001
              ? ((x - x0) * dx + (y - y0) * dy) / lenSq
              : 0.0;
          t = t.clamp(0.0, 1.0);
          final px = x0 + t * dx;
          final py = y0 + t * dy;
          if ((x - px) * (x - px) + (y - py) * (y - py) <= rSq) {
            final idx = (row + x) * 4;
            if (erase) {
              out[idx + 3] = 0;
            } else if (idx + 3 < baseRgba.length) {
              out[idx] = baseRgba[idx];
              out[idx + 1] = baseRgba[idx + 1];
              out[idx + 2] = baseRgba[idx + 2];
              out[idx + 3] = baseRgba[idx + 3];
            }
          }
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
    final total = w * h;
    final mask = Uint8List(total);
    if (w <= 0 || h <= 0 || rgba.length < total * 4) return mask;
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
    final isBgVisited = Uint8List(total);
    final queue = Int32List(total);
    var head = 0;
    var tail = 0;

    void trySeed(int x, int y) {
      final idx = y * w + x;
      if (isBgVisited[idx] != 0) return;
      final i = idx * 4;
      final dr = rgba[i] - cr;
      final dg = rgba[i + 1] - cg;
      final db = rgba[i + 2] - cb;
      if (rgba[i + 3] < 20 || (dr * dr + dg * dg + db * db) <= tolSq) {
        isBgVisited[idx] = 1;
        queue[tail++] = idx;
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
    while (head < tail) {
      final idx = queue[head++];
      final x = idx % w;
      final y = idx ~/ w;
      if (x > 0) trySeed(x - 1, y);
      if (x + 1 < w) trySeed(x + 1, y);
      if (y > 0) trySeed(x, y - 1);
      if (y + 1 < h) trySeed(x, y + 1);
    }
    for (var i = 0; i < total; i++) {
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
    final total = w * h;
    final out = Uint8List.fromList(rgba);
    if (w <= 0 || h <= 0 || rgba.length < total * 4 || mask.length != total) {
      return out;
    }
    final alphaMask = Uint8List(total);
    for (var i = 0; i < total; i++) {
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

    for (var i = 0; i < total; i++) {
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
    final padX = math.max(1, (w * 0.015).round());
    final padY = math.max(1, (h * 0.015).round());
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

      if (warmth.abs() > 0.005) {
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

  /// Samples exact ARGB color at clamped pixel coordinates ([x], [y]) for live Eyedropper.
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

  /// Projects a lower-resolution working alpha channel bilinearly onto a
  /// cropped region of the full native-resolution [masterRgba] buffer so RGB
  /// pixels stay 100% crisp and un-degraded on transparent PNG export.
  static ({Uint8List rgba, int width, int height}) upsampleAlphaOntoMaster({
    required Uint8List masterRgba,
    required int masterW,
    required int masterH,
    required Uint8List workAlpha,
    required int workW,
    required int workH,
    Rect cropNorm = const Rect.fromLTWH(0, 0, 1, 1),
  }) {
    final cl = (cropNorm.left.clamp(0.0, 0.99) * masterW).floor();
    final ct = (cropNorm.top.clamp(0.0, 0.99) * masterH).floor();
    final cr = (cropNorm.right.clamp(0.01, 1.0) * masterW).ceil().clamp(
      cl + 1,
      masterW,
    );
    final cb = (cropNorm.bottom.clamp(0.01, 1.0) * masterH).ceil().clamp(
      ct + 1,
      masterH,
    );
    final outW = math.max(1, cr - cl);
    final outH = math.max(1, cb - ct);
    final out = Uint8List(outW * outH * 4);
    for (var y = 0; y < outH; y++) {
      final srcY = ct + y;
      final fy = workH <= 1 ? 0.0 : (y / math.max(1, outH - 1)) * (workH - 1);
      final y0 = fy.floor().clamp(0, workH - 1);
      final y1 = math.min(workH - 1, y0 + 1);
      final wy = fy - y0;
      for (var x = 0; x < outW; x++) {
        final srcX = cl + x;
        final fx = workW <= 1 ? 0.0 : (x / math.max(1, outW - 1)) * (workW - 1);
        final x0 = fx.floor().clamp(0, workW - 1);
        final x1 = math.min(workW - 1, x0 + 1);
        final wx = fx - x0;
        final a00 = workAlpha[y0 * workW + x0];
        final a10 = workAlpha[y0 * workW + x1];
        final a01 = workAlpha[y1 * workW + x0];
        final a11 = workAlpha[y1 * workW + x1];
        final aTop = a00 + (a10 - a00) * wx;
        final aBot = a01 + (a11 - a01) * wx;
        final alpha = (aTop + (aBot - aTop) * wy).round().clamp(0, 255);
        final mi = (srcY * masterW + srcX) * 4;
        final oi = (y * outW + x) * 4;
        out[oi] = masterRgba[mi];
        out[oi + 1] = masterRgba[mi + 1];
        out[oi + 2] = masterRgba[mi + 2];
        out[oi + 3] = ((masterRgba[mi + 3] * alpha) / 255).round().clamp(
          0,
          255,
        );
      }
    }
    return (rgba: out, width: outW, height: outH);
  }

  /// Detects multiple disconnected foreground subjects via iterative 4-neighbor
  /// connected-component labeling. If the image is nearly opaque (>94%), strips
  /// the border background automatically first so subjects on solid/Pinterest
  /// backdrops split cleanly into individual selectable/exportable PNG regions.
  static List<StudioSubjectRegion> detectSubjectRegions(
    Uint8List rgba,
    int w,
    int h, {
    int minPixels = 60,
    int alphaThreshold = 24,
    bool autoStripBorderBg = true,
    double tolerance = 56.0,
    int maxRegions = 12,
  }) {
    final total = w * h;
    if (w <= 0 || h <= 0 || rgba.length < total * 4) return const [];
    var opaqueCount = 0;
    for (var i = 0; i < total; i++) {
      if (rgba[i * 4 + 3] > 235) opaqueCount++;
    }
    final Uint8List fg;
    if (autoStripBorderBg && opaqueCount > total * 0.94) {
      fg = autoSubjectMaskFromBorders(rgba, w, h, tolerance: tolerance);
    } else {
      fg = Uint8List(total);
      for (var i = 0; i < total; i++) {
        fg[i] = rgba[i * 4 + 3] >= alphaThreshold ? 255 : 0;
      }
    }

    final visited = Uint8List(total);
    final queue = Int32List(total);
    final found =
        <({int l, int t, int r, int b, int count, List<int> pixels})>[];
    final effectiveMin = math.max(12, minPixels);

    for (var start = 0; start < total; start++) {
      if (visited[start] != 0 || fg[start] < 128) continue;
      var head = 0;
      var tail = 0;
      queue[tail++] = start;
      visited[start] = 1;
      var minX = start % w;
      var maxX = minX;
      var minY = start ~/ w;
      var maxY = minY;
      final pixels = <int>[];
      while (head < tail) {
        final cur = queue[head++];
        pixels.add(cur);
        final x = cur % w;
        final y = cur ~/ w;
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
        if (x > 0) {
          final n = cur - 1;
          if (visited[n] == 0 && fg[n] >= 128) {
            visited[n] = 1;
            queue[tail++] = n;
          }
        }
        if (x + 1 < w) {
          final n = cur + 1;
          if (visited[n] == 0 && fg[n] >= 128) {
            visited[n] = 1;
            queue[tail++] = n;
          }
        }
        if (y > 0) {
          final n = cur - w;
          if (visited[n] == 0 && fg[n] >= 128) {
            visited[n] = 1;
            queue[tail++] = n;
          }
        }
        if (y + 1 < h) {
          final n = cur + w;
          if (visited[n] == 0 && fg[n] >= 128) {
            visited[n] = 1;
            queue[tail++] = n;
          }
        }
      }
      if (pixels.length >= effectiveMin) {
        found.add((
          l: minX,
          t: minY,
          r: maxX,
          b: maxY,
          count: pixels.length,
          pixels: pixels,
        ));
      }
    }

    found.sort((a, b) => b.count.compareTo(a.count));
    final top = found.take(maxRegions).toList()
      ..sort((a, b) => a.l.compareTo(b.l));
    final regions = <StudioSubjectRegion>[];
    for (var idx = 0; idx < top.length; idx++) {
      final item = top[idx];
      final mask = Uint8List(total);
      for (final px in item.pixels) {
        mask[px] = 255;
      }
      regions.add(
        StudioSubjectRegion(
          id: idx + 1,
          left: item.l,
          top: item.t,
          right: item.r,
          bottom: item.b,
          pixelCount: item.count,
          mask: mask,
        ),
      );
    }
    return regions;
  }

  /// Extracts a single detected [region] into a tightly trimmed transparent RGBA buffer.
  static ({Uint8List rgba, int width, int height}) extractRegionRgba(
    Uint8List rgba,
    int w,
    int h,
    StudioSubjectRegion region, {
    int featherPx = 1,
    int padPx = 2,
  }) {
    final cut = applyMaskCutout(
      rgba,
      w,
      h,
      region.mask,
      keepSelected: true,
      featherPx: featherPx,
    );
    final l = ((region.left - padPx) / math.max(1, w)).clamp(0.0, 1.0);
    final t = ((region.top - padPx) / math.max(1, h)).clamp(0.0, 1.0);
    final r = ((region.right + 1 + padPx) / math.max(1, w)).clamp(0.0, 1.0);
    final b = ((region.bottom + 1 + padPx) / math.max(1, h)).clamp(0.0, 1.0);
    return cropRgba(cut, w, h, Rect.fromLTRB(l, t, r, b));
  }

  /// Extracts clean programmatic top/mid/bottom/side/corner gradient stops and
  /// dominant color swatches directly from RGBA pixels (ignores transparent px).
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
      final stepX = math.max(1, (x1 - x0) ~/ 24);
      final stepY = math.max(1, (y1 - y0) ~/ 24);
      var rs = 0;
      var gs = 0;
      var bs = 0;
      var count = 0;
      for (var y = y0; y < y1; y += stepY) {
        for (var x = x0; x < x1; x += stepX) {
          final i = (y * w + x) * 4;
          if (rgba[i + 3] < 32) continue;
          rs += rgba[i];
          gs += rgba[i + 1];
          bs += rgba[i + 2];
          count++;
        }
      }
      if (count == 0) return fallback;
      return 0xFF000000 |
          ((rs ~/ count) << 16) |
          ((gs ~/ count) << 8) |
          (bs ~/ count);
    }

    final topColor = avgBox(0.0, 0.0, 1.0, 0.24, 0xFF1E1B4B);
    final midColor = avgBox(0.0, 0.38, 1.0, 0.62, 0xFF312E81);
    final bottomColor = avgBox(0.0, 0.76, 1.0, 1.0, 0xFF0F172A);
    final leftColor = avgBox(0.0, 0.2, 0.22, 0.8, topColor);
    final rightColor = avgBox(0.78, 0.2, 1.0, 0.8, bottomColor);
    final corners = [
      avgBox(0.0, 0.0, 0.18, 0.18, topColor),
      avgBox(0.82, 0.0, 1.0, 0.18, topColor),
      avgBox(0.0, 0.82, 0.18, 1.0, bottomColor),
      avgBox(0.82, 0.82, 1.0, 1.0, bottomColor),
    ];

    // Coarse quantized dominant swatches (excluding near-identical tones).
    final bins = <int, int>{};
    final total = w * h;
    final stride = math.max(1, total ~/ 4096);
    for (var px = 0; px < total; px += stride) {
      final i = px * 4;
      if (i + 3 >= rgba.length || rgba[i + 3] < 48) continue;
      final qr = (rgba[i] ~/ 24) * 24 + 12;
      final qg = (rgba[i + 1] ~/ 24) * 24 + 12;
      final qb = (rgba[i + 2] ~/ 24) * 24 + 12;
      final key =
          0xFF000000 |
          (qr.clamp(0, 255) << 16) |
          (qg.clamp(0, 255) << 8) |
          qb.clamp(0, 255);
      bins[key] = (bins[key] ?? 0) + 1;
    }
    final ranked = bins.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final swatches = <int>[];
    bool farFromExisting(int c) {
      final r = (c >> 16) & 0xFF;
      final g = (c >> 8) & 0xFF;
      final b = c & 0xFF;
      for (final s in swatches) {
        final dr = r - ((s >> 16) & 0xFF);
        final dg = g - ((s >> 8) & 0xFF);
        final db = b - (s & 0xFF);
        if (dr * dr + dg * dg + db * db < 38 * 38) return false;
      }
      return true;
    }

    for (final entry in ranked) {
      if (farFromExisting(entry.key)) {
        swatches.add(entry.key);
        if (swatches.length >= 6) break;
      }
    }
    if (swatches.isEmpty) {
      swatches.addAll([topColor, midColor, bottomColor]);
    }

    return ExtractedGradientPalette(
      topColor: topColor,
      midColor: midColor,
      bottomColor: bottomColor,
      leftColor: leftColor,
      rightColor: rightColor,
      corners: corners,
      stops: [topColor, midColor, bottomColor],
      swatches: swatches,
    );
  }
}

enum _CutoutTool {
  wand,
  colorMatch,
  lasso,
  keepBrush,
  eraseAlpha,
  restoreBrush,
  eyedropper,
  pan,
}

/// Full precision Photo & Cutout Studio with responsive <=768px working buffer,
/// **lossless full-native-resolution PNG export**, multi-subject split & batch
/// export, live pixel Eyedropper, Smart Multi-Stop Gradient Extractor,
/// GPU-drawn live strokes, 1x–6x Zoom + Pan, Restore/Erase Alpha brushes,
/// Edge Shrink/Expand, Auto-Trim PNG, frosted glass chrome, and dual Vault +
/// Gallery save.
class StudioImageCutoutAndEditSheet extends StatefulWidget {
  const StudioImageCutoutAndEditSheet({
    required this.initialRgba,
    required this.initialWidth,
    required this.initialHeight,
    required this.title,
    required this.onSavePng,
    this.onSaveWithDestinations,
    this.onBatchSavePngs,
    this.onApplyGradient,
    this.onPickColor,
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
    bool applyToTarget,
  })?
  onSaveWithDestinations;
  final Future<void> Function(
    List<({Uint8List png, int width, int height})> items, {
    required bool saveToVault,
    required bool saveToGallery,
  })?
  onBatchSavePngs;
  final void Function(int topColor, int bottomColor, List<int> stops)?
  onApplyGradient;
  final ValueChanged<int>? onPickColor;

  @override
  State<StudioImageCutoutAndEditSheet> createState() =>
      _StudioImageCutoutAndEditSheetState();
}

class _StudioImageCutoutAndEditSheetState
    extends State<StudioImageCutoutAndEditSheet> {
  // Full native-resolution master buffer preserved untouched for lossless PNG export.
  late final Uint8List _masterRgba;
  late final int _masterW;
  late final int _masterH;
  Rect _masterCropNorm = const Rect.fromLTWH(0, 0, 1, 1);
  bool _explicitResize = false;
  bool _usedPixelColorMutation = false;

  late Uint8List _rgba;
  late Uint8List _cleanBaseRgba;
  late int _w;
  late int _h;
  late Uint8List _mask;
  final List<
    ({
      Uint8List rgba,
      Uint8List base,
      int w,
      int h,
      Uint8List mask,
      Rect masterCrop,
      bool explicitResize,
      bool pixelMutation,
    })
  >
  _undo = [];
  final List<
    ({
      Uint8List rgba,
      Uint8List base,
      int w,
      int h,
      Uint8List mask,
      Rect masterCrop,
      bool explicitResize,
      bool pixelMutation,
    })
  >
  _redo = [];

  ui.Image? _previewImg;
  int _tab = 0; // 0 = Cutout, 1 = Crop & Size, 2 = Color & FX
  bool _saving = false;
  bool _saveToVault = true;
  bool _saveToGallery = true;
  bool _autoTrimOnSave = true;
  double _glassAlpha = 0.84;

  // Multi-subject detection state
  List<StudioSubjectRegion> _detectedSubjects = const [];
  final Set<int> _disabledSubjectIds = <int>{};

  // Eyedropper & Smart Gradient Extraction state
  int? _pickedColorArgb;
  ExtractedGradientPalette? _extractedPalette;

  // Interactive Zoom & Pan
  double _viewScale = 1.0;
  Offset _viewOffset = Offset.zero;

  // Cutout tool parameters
  _CutoutTool _tool = _CutoutTool.wand;
  double _tolerance = 48;
  double _brushPx = 18;
  int _featherPx = 1;
  bool _wandSubtract = false;
  List<Offset> _livePts = [];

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
    _masterRgba = Uint8List.fromList(widget.initialRgba);
    _masterW = widget.initialWidth;
    _masterH = widget.initialHeight;
    final longEdge = math.max(widget.initialWidth, widget.initialHeight);
    if (longEdge > 768) {
      final scale = 768.0 / longEdge;
      final nw = (widget.initialWidth * scale).round().clamp(32, 768);
      final nh = (widget.initialHeight * scale).round().clamp(32, 768);
      _rgba = StudioBitmapEngine.resizeRgbaBilinear(
        widget.initialRgba,
        widget.initialWidth,
        widget.initialHeight,
        nw,
        nh,
      );
      _w = nw;
      _h = nh;
    } else {
      _rgba = Uint8List.fromList(widget.initialRgba);
      _w = widget.initialWidth;
      _h = widget.initialHeight;
    }
    _cleanBaseRgba = Uint8List.fromList(_rgba);
    _mask = Uint8List(_w * _h);
    _rebuildPreview();
  }

  Rect _composeSubCrop(Rect parent, Rect child) => Rect.fromLTWH(
    parent.left + parent.width * child.left,
    parent.top + parent.height * child.top,
    parent.width * child.width,
    parent.height * child.height,
  );

  void _cycleGlassAlpha() {
    setState(() {
      if (_glassAlpha > 0.72) {
        _glassAlpha = 0.56;
      } else if (_glassAlpha > 0.48) {
        _glassAlpha = 0.36;
      } else {
        _glassAlpha = 0.84;
      }
    });
  }

  void _pushUndo() {
    if (_undo.length > 18) _undo.removeAt(0);
    _undo.add((
      rgba: Uint8List.fromList(_rgba),
      base: Uint8List.fromList(_cleanBaseRgba),
      w: _w,
      h: _h,
      mask: Uint8List.fromList(_mask),
      masterCrop: _masterCropNorm,
      explicitResize: _explicitResize,
      pixelMutation: _usedPixelColorMutation,
    ));
    _redo.clear();
  }

  void _popUndo() {
    if (_undo.isEmpty) return;
    _redo.add((
      rgba: Uint8List.fromList(_rgba),
      base: Uint8List.fromList(_cleanBaseRgba),
      w: _w,
      h: _h,
      mask: Uint8List.fromList(_mask),
      masterCrop: _masterCropNorm,
      explicitResize: _explicitResize,
      pixelMutation: _usedPixelColorMutation,
    ));
    final prev = _undo.removeLast();
    setState(() {
      _rgba = prev.rgba;
      _cleanBaseRgba = prev.base;
      _w = prev.w;
      _h = prev.h;
      _mask = prev.mask;
      _masterCropNorm = prev.masterCrop;
      _explicitResize = prev.explicitResize;
      _usedPixelColorMutation = prev.pixelMutation;
      _detectedSubjects = const [];
      _disabledSubjectIds.clear();
      _cropRect = const Rect.fromLTWH(0, 0, 1, 1);
    });
    _rebuildPreview();
  }

  void _popRedo() {
    if (_redo.isEmpty) return;
    _undo.add((
      rgba: Uint8List.fromList(_rgba),
      base: Uint8List.fromList(_cleanBaseRgba),
      w: _w,
      h: _h,
      mask: Uint8List.fromList(_mask),
      masterCrop: _masterCropNorm,
      explicitResize: _explicitResize,
      pixelMutation: _usedPixelColorMutation,
    ));
    final next = _redo.removeLast();
    setState(() {
      _rgba = next.rgba;
      _cleanBaseRgba = next.base;
      _w = next.w;
      _h = next.h;
      _mask = next.mask;
      _masterCropNorm = next.masterCrop;
      _explicitResize = next.explicitResize;
      _usedPixelColorMutation = next.pixelMutation;
      _detectedSubjects = const [];
      _disabledSubjectIds.clear();
      _cropRect = const Rect.fromLTWH(0, 0, 1, 1);
    });
    _rebuildPreview();
  }

  Uint8List _currentGradedRgba(Uint8List src) {
    final hasGrading =
        _brightness.abs() > 0.005 ||
        (_contrast - 1.0).abs() > 0.005 ||
        (_saturation - 1.0).abs() > 0.005 ||
        _hueDeg.abs() > 0.5 ||
        _warmth.abs() > 0.005 ||
        _sharpen > 0.01;
    if (!hasGrading) return src;
    return StudioBitmapEngine.adjustImageColorsRgba(
      src,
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
    final graded = _currentGradedRgba(_rgba);
    final overlayRgba = Uint8List.fromList(graded);
    if (_tab == 0) {
      for (var i = 0; i < _w * _h; i++) {
        if (_mask[i] >= 128) {
          final p = i * 4;
          overlayRgba[p] = ((overlayRgba[p] * 0.55) + 12).round().clamp(0, 255);
          overlayRgba[p + 1] = ((overlayRgba[p + 1] * 0.55) + 102)
              .round()
              .clamp(0, 255);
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

  void _applyMaskAction({required bool keepSelected, bool trimAfter = false}) {
    final hasAny = _mask.any((v) => v >= 128);
    if (!hasAny) return;
    _pushUndo();
    var nextRgba = StudioBitmapEngine.applyMaskCutout(
      _rgba,
      _w,
      _h,
      _mask,
      keepSelected: keepSelected,
      featherPx: _featherPx,
    );
    var nextW = _w;
    var nextH = _h;
    var nextBase = _cleanBaseRgba;
    var nextCrop = _masterCropNorm;
    if (trimAfter) {
      final rect = StudioBitmapEngine.computeAutoTrimRect(
        nextRgba,
        nextW,
        nextH,
      );
      nextCrop = _composeSubCrop(_masterCropNorm, rect);
      final cropped = StudioBitmapEngine.cropRgba(nextRgba, nextW, nextH, rect);
      final croppedBase = StudioBitmapEngine.cropRgba(
        nextBase,
        nextW,
        nextH,
        rect,
      );
      nextRgba = cropped.rgba;
      nextBase = croppedBase.rgba;
      nextW = cropped.width;
      nextH = cropped.height;
    }
    setState(() {
      _rgba = nextRgba;
      _cleanBaseRgba = nextBase;
      _w = nextW;
      _h = nextH;
      _masterCropNorm = nextCrop;
      _detectedSubjects = const [];
      _disabledSubjectIds.clear();
      _mask = Uint8List(_w * _h);
      _cropRect = const Rect.fromLTWH(0, 0, 1, 1);
      if (trimAfter) {
        _viewScale = 1.0;
        _viewOffset = Offset.zero;
      }
    });
    _rebuildPreview();
  }

  void _morphSelectionMask({required bool dilate}) {
    if (!_mask.any((v) => v >= 128)) return;
    _pushUndo();
    setState(() {
      _mask = StudioBitmapEngine.morphMask(_mask, _w, _h, dilate: dilate);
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
        tolerance: _tolerance + 14,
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
      tolerance: _tolerance + 14,
      featherPx: _featherPx,
    );
    final maskTrim = StudioBitmapEngine.computeAutoTrimRect(
      StudioBitmapEngine.applyMaskCutout(
        _rgba,
        _w,
        _h,
        StudioBitmapEngine.autoSubjectMaskFromBorders(
          _rgba,
          _w,
          _h,
          tolerance: _tolerance + 14,
        ),
        keepSelected: true,
        featherPx: _featherPx,
      ),
      _w,
      _h,
    );
    final croppedBase = StudioBitmapEngine.cropRgba(
      _cleanBaseRgba,
      _w,
      _h,
      maskTrim,
    );
    setState(() {
      _rgba = res.rgba;
      _cleanBaseRgba = croppedBase.rgba;
      _w = res.width;
      _h = res.height;
      _masterCropNorm = _composeSubCrop(_masterCropNorm, maskTrim);
      _detectedSubjects = const [];
      _disabledSubjectIds.clear();
      _mask = Uint8List(_w * _h);
      _cropRect = const Rect.fromLTWH(0, 0, 1, 1);
      _viewScale = 1.0;
      _viewOffset = Offset.zero;
    });
    _rebuildPreview();
  }

  void _applyStickerOutline() {
    _pushUndo();
    setState(() {
      _usedPixelColorMutation = true;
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
    final baseRes = StudioBitmapEngine.cropRgba(
      _cleanBaseRgba,
      _w,
      _h,
      _cropRect,
    );
    setState(() {
      _rgba = res.rgba;
      _cleanBaseRgba = baseRes.rgba;
      _w = res.width;
      _h = res.height;
      _masterCropNorm = _composeSubCrop(_masterCropNorm, _cropRect);
      _detectedSubjects = const [];
      _disabledSubjectIds.clear();
      _mask = Uint8List(_w * _h);
      _cropRect = const Rect.fromLTWH(0, 0, 1, 1);
      _viewScale = 1.0;
      _viewOffset = Offset.zero;
    });
    _rebuildPreview();
  }

  void _autoTrimAlpha() {
    _pushUndo();
    final rect = StudioBitmapEngine.computeAutoTrimRect(_rgba, _w, _h);
    final res = StudioBitmapEngine.cropRgba(_rgba, _w, _h, rect);
    final baseRes = StudioBitmapEngine.cropRgba(_cleanBaseRgba, _w, _h, rect);
    setState(() {
      _rgba = res.rgba;
      _cleanBaseRgba = baseRes.rgba;
      _w = res.width;
      _h = res.height;
      _masterCropNorm = _composeSubCrop(_masterCropNorm, rect);
      _detectedSubjects = const [];
      _disabledSubjectIds.clear();
      _mask = Uint8List(_w * _h);
      _cropRect = const Rect.fromLTWH(0, 0, 1, 1);
      _viewScale = 1.0;
      _viewOffset = Offset.zero;
    });
    _rebuildPreview();
  }

  void _resizeToLongEdge(int targetLongEdge) {
    final curLong = math.max(_w, _h);
    if (curLong <= 0) return;
    final clampedLong = targetLongEdge.clamp(128, 2400);
    final scale = clampedLong / curLong;
    final nw = (_w * scale).round().clamp(32, 2400);
    final nh = (_h * scale).round().clamp(32, 2400);
    if (nw == _w && nh == _h) return;
    _pushUndo();
    setState(() {
      _explicitResize = true;
      _rgba = StudioBitmapEngine.resizeRgbaBilinear(
        _rgba,
        _w,
        _h,
        nw,
        nh,
        sharpenAmount: scale > 1.05 ? 0.35 : 0.0,
      );
      _cleanBaseRgba = StudioBitmapEngine.resizeRgbaBilinear(
        _cleanBaseRgba,
        _w,
        _h,
        nw,
        nh,
      );
      _w = nw;
      _h = nh;
      _detectedSubjects = const [];
      _disabledSubjectIds.clear();
      _mask = Uint8List(_w * _h);
    });
    _rebuildPreview();
  }

  void _runSplitSubjects() {
    final minPx = math.max(24, (_w * _h * 0.004).round());
    final regions = StudioBitmapEngine.detectSubjectRegions(
      _rgba,
      _w,
      _h,
      minPixels: minPx,
      autoStripBorderBg: true,
      tolerance: _tolerance + 10,
    );
    setState(() {
      _detectedSubjects = regions;
      _disabledSubjectIds.clear();
    });
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              regions.isEmpty
                  ? 'No separate subjects found — Tolerance adjust karein.'
                  : '${regions.length} subjects mile! Chip tap karke keep/remove karein.',
            ),
            duration: const Duration(milliseconds: 1800),
          ),
        );
    }
  }

  void _applyCheckedSubjectsMask() {
    final kept = _detectedSubjects
        .where((s) => !_disabledSubjectIds.contains(s.id))
        .toList();
    if (kept.isEmpty) return;
    _pushUndo();
    final combined = Uint8List(_w * _h);
    for (final s in kept) {
      for (var i = 0; i < combined.length; i++) {
        if (s.mask[i] >= 128) combined[i] = 255;
      }
    }
    setState(() => _mask = combined);
    _applyMaskAction(keepSelected: true, trimAfter: _autoTrimOnSave);
  }

  Future<void> _batchExportSubjects() async {
    final kept = _detectedSubjects
        .where((s) => !_disabledSubjectIds.contains(s.id))
        .toList();
    if (kept.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      final batch = <({Uint8List png, int width, int height})>[];
      for (final region in kept) {
        final ext = _buildFullResExportForRgba(
          StudioBitmapEngine.applyMaskCutout(
            _rgba,
            _w,
            _h,
            region.mask,
            keepSelected: true,
            featherPx: _featherPx,
          ),
          _w,
          _h,
          cropRectOverride: region.normalizedRect(_w, _h),
        );
        final png = await StudioBitmapEngine.rgbaToPngBytes(
          ext.rgba,
          ext.width,
          ext.height,
        );
        if (png != null) {
          batch.add((png: png, width: ext.width, height: ext.height));
        }
      }
      if (batch.isNotEmpty) {
        if (widget.onBatchSavePngs != null) {
          await widget.onBatchSavePngs!(
            batch,
            saveToVault: _saveToVault,
            saveToGallery: _saveToGallery,
          );
        } else {
          for (final item in batch) {
            await widget.onSavePng(item.png, item.width, item.height);
          }
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                '${batch.length} full-res transparent PNG subjects Asset Pack me save ho gaye!',
              ),
              duration: const Duration(milliseconds: 2200),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _runExtractGradientPalette() {
    final pal = StudioBitmapEngine.extractGradientPalette(_rgba, _w, _h);
    setState(() => _extractedPalette = pal);
  }

  ({Uint8List rgba, int width, int height}) _buildFullResExportForRgba(
    Uint8List workingRgba,
    int workW,
    int workH, {
    Rect? cropRectOverride,
  }) {
    final trimRect =
        cropRectOverride ??
        (_autoTrimOnSave
            ? StudioBitmapEngine.computeAutoTrimRect(workingRgba, workW, workH)
            : const Rect.fromLTWH(0, 0, 1, 1));
    final trimmedWork = (trimRect == const Rect.fromLTWH(0, 0, 1, 1))
        ? (rgba: workingRgba, width: workW, height: workH)
        : StudioBitmapEngine.cropRgba(workingRgba, workW, workH, trimRect);

    Uint8List outRgba = trimmedWork.rgba;
    int outW = trimmedWork.width;
    int outH = trimmedWork.height;

    final canUseMaster =
        !_explicitResize &&
        !_usedPixelColorMutation &&
        (_masterW > workW || _masterH > workH);
    if (canUseMaster) {
      final workAlpha = Uint8List(outW * outH);
      for (var i = 0; i < outW * outH; i++) {
        workAlpha[i] = outRgba[i * 4 + 3];
      }
      final fullCrop = _composeSubCrop(_masterCropNorm, trimRect);
      final hiRes = StudioBitmapEngine.upsampleAlphaOntoMaster(
        masterRgba: _masterRgba,
        masterW: _masterW,
        masterH: _masterH,
        workAlpha: workAlpha,
        workW: outW,
        workH: outH,
        cropNorm: fullCrop,
      );
      outRgba = hiRes.rgba;
      outW = hiRes.width;
      outH = hiRes.height;
    }

    final hasGrading =
        _brightness.abs() > 0.005 ||
        (_contrast - 1.0).abs() > 0.005 ||
        (_saturation - 1.0).abs() > 0.005 ||
        _hueDeg.abs() > 0.5 ||
        _warmth.abs() > 0.005 ||
        _sharpen > 0.01;
    if (hasGrading) {
      outRgba = StudioBitmapEngine.adjustImageColorsRgba(
        outRgba,
        outW,
        outH,
        brightness: _brightness,
        contrast: _contrast,
        saturation: _saturation,
        hueDeg: _hueDeg,
        warmth: _warmth,
        sharpen: _sharpen,
      );
    }
    return (rgba: outRgba, width: outW, height: outH);
  }

  Future<void> _saveAndFinish({required bool applyToTarget}) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      var workRgba = _rgba;
      if (_mask.any((v) => v >= 128)) {
        workRgba = StudioBitmapEngine.applyMaskCutout(
          workRgba,
          _w,
          _h,
          _mask,
          keepSelected: true,
          featherPx: _featherPx,
        );
      }
      final exported = _buildFullResExportForRgba(workRgba, _w, _h);
      final png = await StudioBitmapEngine.rgbaToPngBytes(
        exported.rgba,
        exported.width,
        exported.height,
      );
      if (png != null) {
        if (widget.onSaveWithDestinations != null) {
          await widget.onSaveWithDestinations!(
            png,
            exported.width,
            exported.height,
            saveToVault: _saveToVault,
            saveToGallery: _saveToGallery,
            applyToTarget: applyToTarget,
          );
        } else {
          await widget.onSavePng(png, exported.width, exported.height);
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

  void _setZoom(double nextScale, Size boxSize) {
    final clamped = nextScale.clamp(1.0, 6.0);
    setState(() {
      if (clamped <= 1.01) {
        _viewScale = 1.0;
        _viewOffset = Offset.zero;
      } else {
        final factor = clamped / _viewScale;
        _viewScale = clamped;
        final maxX = boxSize.width * (_viewScale - 1) * 0.55;
        final maxY = boxSize.height * (_viewScale - 1) * 0.55;
        _viewOffset = Offset(
          (_viewOffset.dx * factor).clamp(-maxX, maxX),
          (_viewOffset.dy * factor).clamp(-maxY, maxY),
        );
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
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4.5),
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
            fontSize: 9.8,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    final hasSelection = _mask.any((v) => v >= 128);
    final exportW =
        (!_explicitResize && !_usedPixelColorMutation && _masterW > _w)
        ? (_masterCropNorm.width * _masterW).round()
        : _w;
    final exportH =
        (!_explicitResize && !_usedPixelColorMutation && _masterH > _h)
        ? (_masterCropNorm.height * _masterH).round()
        : _h;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      backgroundColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            width: double.maxFinite,
            height: (screenH * 0.89).clamp(470.0, 770.0),
            decoration: BoxDecoration(
              color: const Color(0xFF090D16).withValues(alpha: _glassAlpha),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFF38BDF8).withValues(alpha: 0.55),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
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
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Export HD: ${exportW}×$exportH px · ${_viewScale.toStringAsFixed(1)}x${hasSelection ? ' · Mask' : ''}',
                              style: const TextStyle(
                                color: Color(0xFF7DD3FC),
                                fontSize: 8.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Opacity(
                        opacity: _undo.isEmpty ? 0.35 : 1.0,
                        child: _chip(
                          '↶',
                          key: const ValueKey('image-studio-undo-btn'),
                          color: const Color(0xFFF59E0B),
                          onTap: _popUndo,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Opacity(
                        opacity: _redo.isEmpty ? 0.35 : 1.0,
                        child: _chip(
                          '↷',
                          key: const ValueKey('image-studio-redo-btn'),
                          color: const Color(0xFF38BDF8),
                          onTap: _popRedo,
                        ),
                      ),
                      const SizedBox(width: 3),
                      _chip(
                        '${(_glassAlpha * 100).round()}%',
                        key: const ValueKey('image-studio-glass-btn'),
                        color: const Color(0xFF94A3B8),
                        onTap: _cycleGlassAlpha,
                      ),
                      const SizedBox(width: 3),
                      _chip(
                        _saving ? '...' : 'Save PNG',
                        active: true,
                        color: const Color(0xFF0EA5E9),
                        key: const ValueKey('image-studio-save-cutout-btn'),
                        onTap: () => _saveAndFinish(applyToTarget: false),
                      ),
                      const SizedBox(width: 3),
                      _chip(
                        _saving ? '...' : 'Apply',
                        active: true,
                        color: const Color(0xFF22C55E),
                        key: const ValueKey('image-studio-save-btn'),
                        onTap: () => _saveAndFinish(applyToTarget: true),
                      ),
                      const SizedBox(width: 3),
                      InkWell(
                        key: const ValueKey('image-studio-close-btn'),
                        onTap: () => Navigator.of(context).pop(false),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444)
                                .withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: const Color(0xFFF87171)
                                  .withValues(alpha: 0.7),
                            ),
                          ),
                          child: const Icon(
                            Icons.close,
                            size: 15,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _chip(
                          '‹',
                          key: const ValueKey('image-studio-tab-prev'),
                          onTap: () {
                            setState(() => _tab = (_tab - 1 + 3) % 3);
                            _rebuildPreview();
                          },
                        ),
                        const SizedBox(width: 3),
                        _chip(
                          '›',
                          key: const ValueKey('image-studio-tab-next'),
                          onTap: () {
                            setState(() => _tab = (_tab + 1) % 3);
                            _rebuildPreview();
                          },
                        ),
                        const SizedBox(width: 5),
                        _chip(
                          '1. Cutout / BG',
                          active: _tab == 0,
                          key: const ValueKey('image-studio-tab-cutout'),
                          onTap: () {
                            setState(() => _tab = 0);
                            _rebuildPreview();
                          },
                        ),
                        const SizedBox(width: 5),
                        _chip(
                          '2. Crop & Size',
                          active: _tab == 1,
                          key: const ValueKey('image-studio-tab-crop'),
                          onTap: () {
                            setState(() => _tab = 1);
                            _rebuildPreview();
                          },
                        ),
                        const SizedBox(width: 5),
                        _chip(
                          '3. Color & FX',
                          active: _tab == 2,
                          key: const ValueKey('image-studio-tab-color'),
                          onTap: () {
                            setState(() => _tab = 2);
                            _rebuildPreview();
                          },
                        ),
                        const SizedBox(width: 8),
                        _chip(
                          'Zoom -',
                          onTap: () =>
                              _setZoom(_viewScale - 0.6, const Size(320, 320)),
                        ),
                        const SizedBox(width: 4),
                        _chip(
                          'Zoom +',
                          color: const Color(0xFF22C55E),
                          onTap: () =>
                              _setZoom(_viewScale + 0.7, const Size(320, 320)),
                        ),
                        if (_viewScale > 1.05) ...[
                          const SizedBox(width: 4),
                          _chip(
                            '1x',
                            color: const Color(0xFFF59E0B),
                            onTap: () => _setZoom(1.0, const Size(320, 320)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 5),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        color: const Color(0xFF141B2D),
                        child: LayoutBuilder(
                          builder: (context, box) {
                            final boxW = box.maxWidth;
                            final boxH = box.maxHeight;
                            final fitScale = math.min(
                              boxW / math.max(1, _w),
                              boxH / math.max(1, _h),
                            );
                            final baseDispW = _w * fitScale;
                            final baseDispH = _h * fitScale;
                            final dispW = baseDispW * _viewScale;
                            final dispH = baseDispH * _viewScale;
                            final dx = (boxW - dispW) / 2 + _viewOffset.dx;
                            final dy = (boxH - dispH) / 2 + _viewOffset.dy;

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
                                if (_tab != 0) return;
                                final norm = toNorm(d.localPosition);
                                if (_tool == _CutoutTool.eyedropper) {
                                  final c = StudioBitmapEngine.samplePixelArgb(
                                    _rgba,
                                    _w,
                                    _h,
                                    (norm.dx * _w).floor(),
                                    (norm.dy * _h).floor(),
                                  );
                                  setState(() => _pickedColorArgb = c);
                                  widget.onPickColor?.call(c);
                                  return;
                                }
                                if (_tool == _CutoutTool.wand) {
                                  _pushUndo();
                                  setState(() {
                                    _mask =
                                        StudioBitmapEngine.floodFillSelectMask(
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
                                } else if (_tool == _CutoutTool.colorMatch) {
                                  _pushUndo();
                                  setState(() {
                                    _mask =
                                        StudioBitmapEngine.selectSimilarColorMask(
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
                                }
                              },
                              onPanStart: (d) {
                                final norm = toNorm(d.localPosition);
                                if (_tab == 0 && _tool != _CutoutTool.pan) {
                                  _pushUndo();
                                  setState(() => _livePts = [norm]);
                                }
                              },
                              onPanUpdate: (d) {
                                if (_tool == _CutoutTool.pan) {
                                  final maxX =
                                      boxW * (_viewScale - 1) * 0.55 + 40;
                                  final maxY =
                                      boxH * (_viewScale - 1) * 0.55 + 40;
                                  setState(() {
                                    _viewOffset = Offset(
                                      (_viewOffset.dx + d.delta.dx).clamp(
                                        -maxX,
                                        maxX,
                                      ),
                                      (_viewOffset.dy + d.delta.dy).clamp(
                                        -maxY,
                                        maxY,
                                      ),
                                    );
                                  });
                                  return;
                                }
                                final norm = toNorm(d.localPosition);
                                if (_tab == 0) {
                                  setState(
                                    () => _livePts = [..._livePts, norm],
                                  );
                                } else if (_tab == 1) {
                                  final delta = Offset(
                                    d.delta.dx / math.max(1, dispW),
                                    d.delta.dy / math.max(1, dispH),
                                  );
                                  setState(() {
                                    final nl = (_cropRect.left + delta.dx)
                                        .clamp(0.0, 1.0 - _cropRect.width);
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
                                if (_tab != 0 || _livePts.isEmpty) return;
                                final pts = List<Offset>.from(_livePts);
                                if (_tool == _CutoutTool.lasso &&
                                    pts.length >= 3) {
                                  setState(() {
                                    _mask =
                                        StudioBitmapEngine.polygonSelectMask(
                                          _w,
                                          _h,
                                          pts,
                                          existingMask: _mask,
                                          add: !_wandSubtract,
                                        );
                                    _livePts = [];
                                  });
                                  _rebuildPreview();
                                } else if (_tool == _CutoutTool.keepBrush) {
                                  var nextMask = _mask;
                                  for (var i = 0; i < pts.length; i++) {
                                    final prev = i > 0 ? pts[i - 1] : pts[i];
                                    nextMask =
                                        StudioBitmapEngine.brushStrokeMask(
                                          nextMask,
                                          _w,
                                          _h,
                                          prev,
                                          pts[i],
                                          _brushPx / _viewScale,
                                          erase: _wandSubtract,
                                        );
                                  }
                                  setState(() {
                                    _mask = nextMask;
                                    _livePts = [];
                                  });
                                  _rebuildPreview();
                                } else if (_tool == _CutoutTool.eraseAlpha ||
                                    _tool == _CutoutTool.restoreBrush) {
                                  setState(() {
                                    _rgba =
                                        StudioBitmapEngine.directPixelBrushStroke(
                                          _rgba,
                                          _cleanBaseRgba,
                                          _w,
                                          _h,
                                          pts,
                                          _brushPx / _viewScale,
                                          erase:
                                              _tool == _CutoutTool.eraseAlpha,
                                        );
                                    _livePts = [];
                                  });
                                  _rebuildPreview();
                                } else {
                                  setState(() => _livePts = []);
                                }
                              },
                              child: CustomPaint(
                                size: Size(boxW, boxH),
                                painter: _StudioCanvasPainter(
                                  image: _previewImg,
                                  imageRect: Rect.fromLTWH(
                                    dx,
                                    dy,
                                    dispW,
                                    dispH,
                                  ),
                                  lassoPoints: _livePts,
                                  strokeColor:
                                      _tool == _CutoutTool.eraseAlpha ||
                                          _wandSubtract
                                      ? const Color(0xFFF43F5E)
                                      : _tool == _CutoutTool.restoreBrush
                                      ? const Color(0xFF22C55E)
                                      : const Color(0xFF00F0FF),
                                  strokeWidth: _tool == _CutoutTool.lasso
                                      ? 2.2
                                      : (_brushPx * 0.45).clamp(2.5, 14.0),
                                  cropRect: _tab == 1 ? _cropRect : null,
                                  subjectRects: _tab == 0
                                      ? [
                                          for (final s in _detectedSubjects)
                                            (
                                              id: s.id,
                                              rect: s.normalizedRect(_w, _h),
                                              kept: !_disabledSubjectIds
                                                  .contains(s.id),
                                            ),
                                        ]
                                      : const [],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  SizedBox(
                    height: 178,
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
              'Color Match',
              active: _tool == _CutoutTool.colorMatch,
              color: const Color(0xFF8B5CF6),
              onTap: () => setState(() => _tool = _CutoutTool.colorMatch),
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
              'Erase Alpha',
              active: _tool == _CutoutTool.eraseAlpha,
              color: const Color(0xFFEF4444),
              key: const ValueKey('cutout-tool-erase-alpha'),
              onTap: () => setState(() => _tool = _CutoutTool.eraseAlpha),
            ),
            _chip(
              'Restore',
              active: _tool == _CutoutTool.restoreBrush,
              color: const Color(0xFF10B981),
              key: const ValueKey('cutout-tool-restore'),
              onTap: () => setState(() => _tool = _CutoutTool.restoreBrush),
            ),
            _chip(
              'Pipette',
              active: _tool == _CutoutTool.eyedropper,
              color: const Color(0xFFEC4899),
              key: const ValueKey('cutout-tool-eyedropper'),
              onTap: () => setState(() => _tool = _CutoutTool.eyedropper),
            ),
            _chip(
              '🖐 Pan',
              active: _tool == _CutoutTool.pan,
              color: const Color(0xFFF59E0B),
              onTap: () => setState(() => _tool = _CutoutTool.pan),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            _chip(
              _wandSubtract ? '- Subtract' : '+ Add',
              active: _wandSubtract,
              color: _wandSubtract
                  ? const Color(0xFFF43F5E)
                  : const Color(0xFF22C55E),
              onTap: () => setState(() => _wandSubtract = !_wandSubtract),
            ),
            _chip(
              'Auto Subject',
              color: const Color(0xFFA855F7),
              onTap: _runAutoSubjectMask,
            ),
            _chip(
              'Split Subjects',
              active: _detectedSubjects.isNotEmpty,
              color: const Color(0xFF14B8A6),
              key: const ValueKey('cutout-split-subjects-btn'),
              onTap: _runSplitSubjects,
            ),
            _chip(
              'Extract BG Grad',
              active: _extractedPalette != null,
              color: const Color(0xFFEC4899),
              key: const ValueKey('cutout-extract-gradient-btn'),
              onTap: _runExtractGradientPalette,
            ),
            _chip(
              'Extract Design',
              color: const Color(0xFF06B6D4),
              key: const ValueKey('cutout-extract-design'),
              onTap: _extractDesignTransparentPng,
            ),
            _chip(
              'Edge -1px',
              color: const Color(0xFFF59E0B),
              onTap: () => _morphSelectionMask(dilate: false),
            ),
            _chip(
              'Edge +1px',
              color: const Color(0xFF38BDF8),
              onTap: () => _morphSelectionMask(dilate: true),
            ),
            _chip(
              'Sticker Rim',
              color: const Color(0xFFEAB308),
              onTap: _applyStickerOutline,
            ),
          ],
        ),
        if (_pickedColorArgb != null) ...[
          const SizedBox(height: 5),
          Row(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: Color(_pickedColorArgb!),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: Colors.white),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Picked ${ExtractedGradientPalette.hexOf(_pickedColorArgb!)}',
                style: const TextStyle(
                  color: Color(0xFFF9A8D4),
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
        if (_extractedPalette != null) ...[
          const SizedBox(height: 5),
          Container(
            height: 18,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white30),
              gradient: LinearGradient(
                colors: [for (final s in _extractedPalette!.stops) Color(s)],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final sw in _extractedPalette!.swatches)
                InkWell(
                  onTap: () {
                    setState(() => _pickedColorArgb = sw);
                    widget.onPickColor?.call(sw);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Color(sw),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: Colors.white54),
                    ),
                    child: Text(
                      ExtractedGradientPalette.hexOf(sw),
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        color: Color(sw).computeLuminance() > 0.5
                            ? Colors.black
                            : Colors.white,
                      ),
                    ),
                  ),
                ),
              if (widget.onApplyGradient != null)
                _chip(
                  'Apply BG Gradient',
                  active: true,
                  color: const Color(0xFF22C55E),
                  key: const ValueKey('cutout-apply-gradient-btn'),
                  onTap: () {
                    final p = _extractedPalette!;
                    widget.onApplyGradient!(p.topColor, p.bottomColor, p.stops);
                  },
                ),
            ],
          ),
        ],
        if (_detectedSubjects.isNotEmpty) ...[
          const SizedBox(height: 5),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final s in _detectedSubjects)
                _chip(
                  '${_disabledSubjectIds.contains(s.id) ? "✕" : "✓"} S${s.id}',
                  active: !_disabledSubjectIds.contains(s.id),
                  color: _disabledSubjectIds.contains(s.id)
                      ? const Color(0xFFF43F5E)
                      : const Color(0xFF14B8A6),
                  onTap: () => setState(() {
                    if (!_disabledSubjectIds.remove(s.id)) {
                      _disabledSubjectIds.add(s.id);
                    }
                  }),
                ),
              _chip(
                'Keep Checked',
                active: true,
                color: const Color(0xFF22C55E),
                onTap: _applyCheckedSubjectsMask,
              ),
              _chip(
                _saving ? '...' : 'Export All → Pack',
                active: true,
                color: const Color(0xFF0EA5E9),
                key: const ValueKey('cutout-batch-export-btn'),
                onTap: _batchExportSubjects,
              ),
            ],
          ),
        ],
        const SizedBox(height: 5),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            _chip(
              'Keep Selection (Cutout)',
              active: true,
              color: const Color(0xFF22C55E),
              key: const ValueKey('cutout-keep-selection'),
              onTap: () => _applyMaskAction(
                keepSelected: true,
                trimAfter: _autoTrimOnSave,
              ),
            ),
            _chip(
              'Delete Selection',
              active: true,
              color: const Color(0xFFF43F5E),
              key: const ValueKey('cutout-delete-selection'),
              onTap: () => _applyMaskAction(keepSelected: false),
            ),
            _chip('Invert', color: const Color(0xFF38BDF8), onTap: _invertMask),
            _chip(
              'Clear Mask',
              color: const Color(0xFF64748B),
              onTap: () {
                setState(() => _mask = Uint8List(_w * _h));
                _rebuildPreview();
              },
            ),
            _chip(
              _autoTrimOnSave ? '✓ Trim PNG' : 'Trim PNG',
              active: _autoTrimOnSave,
              color: const Color(0xFF8B5CF6),
              onTap: () => setState(() => _autoTrimOnSave = !_autoTrimOnSave),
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
        _smallSlider(
          'Tolerance',
          _tolerance,
          8,
          140,
          (v) => setState(() => _tolerance = v),
          labelText: _tolerance.round().toString(),
        ),
        _smallSlider(
          'Brush Size',
          _brushPx,
          3,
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
              'Vivid Pop',
              color: const Color(0xFF22C55E),
              onTap: () {
                setState(() {
                  _brightness = 0.04;
                  _contrast = 1.22;
                  _saturation = 1.32;
                  _sharpen = 0.3;
                });
                _rebuildPreview();
              },
            ),
            _chip(
              'Gold Warm',
              color: const Color(0xFFF59E0B),
              onTap: () {
                setState(() {
                  _brightness = 0.03;
                  _contrast = 1.12;
                  _saturation = 1.18;
                  _warmth = 0.35;
                });
                _rebuildPreview();
              },
            ),
            _chip(
              'Cool Chrome',
              color: const Color(0xFF38BDF8),
              onTap: () {
                setState(() {
                  _contrast = 1.16;
                  _saturation = 0.92;
                  _warmth = -0.35;
                });
                _rebuildPreview();
              },
            ),
          ],
        ),
        const SizedBox(height: 4),
        _smallSlider('Bright', _brightness, -0.4, 0.4, (v) {
          setState(() => _brightness = v);
          _rebuildPreview();
        }, labelText: '${(_brightness * 100).round()}%'),
        _smallSlider('Contrast', _contrast, 0.5, 1.8, (v) {
          setState(() => _contrast = v);
          _rebuildPreview();
        }, labelText: '${_contrast.toStringAsFixed(2)}x'),
        _smallSlider('Saturate', _saturation, 0.0, 2.0, (v) {
          setState(() => _saturation = v);
          _rebuildPreview();
        }, labelText: '${_saturation.toStringAsFixed(2)}x'),
        _smallSlider('Hue Shift', _hueDeg, -180, 180, (v) {
          setState(() => _hueDeg = v);
          _rebuildPreview();
        }, labelText: '${_hueDeg.round()}°'),
        _smallSlider('Warmth', _warmth, -1.0, 1.0, (v) {
          setState(() => _warmth = v);
          _rebuildPreview();
        }, labelText: _warmth.toStringAsFixed(2)),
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
    required this.strokeColor,
    required this.strokeWidth,
    required this.cropRect,
    this.subjectRects = const [],
  });

  final ui.Image? image;
  final Rect imageRect;
  final List<Offset> lassoPoints;
  final Color strokeColor;
  final double strokeWidth;
  final Rect? cropRect;
  final List<({int id, Rect rect, bool kept})> subjectRects;

  @override
  void paint(Canvas canvas, Size size) {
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
          ..color = strokeColor
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = strokeWidth,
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

    for (final s in subjectRects) {
      final sr = Rect.fromLTRB(
        imageRect.left + s.rect.left * imageRect.width,
        imageRect.top + s.rect.top * imageRect.height,
        imageRect.left + s.rect.right * imageRect.width,
        imageRect.top + s.rect.bottom * imageRect.height,
      );
      final c = s.kept ? const Color(0xFF14B8A6) : const Color(0xFFF43F5E);
      canvas.drawRect(
        sr,
        Paint()
          ..color = c.withValues(alpha: s.kept ? 0.14 : 0.22)
          ..style = PaintingStyle.fill,
      );
      canvas.drawRect(
        sr,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StudioCanvasPainter oldDelegate) =>
      oldDelegate.image != image ||
      oldDelegate.imageRect != imageRect ||
      oldDelegate.lassoPoints != lassoPoints ||
      oldDelegate.strokeColor != strokeColor ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.cropRect != cropRect ||
      oldDelegate.subjectRects != subjectRects;
}
