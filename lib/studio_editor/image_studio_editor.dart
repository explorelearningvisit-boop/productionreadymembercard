import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'mlkit_subject_segmenter.dart';
import 'pro_photo_editor_bridge.dart';
import 'studio_format_exporter.dart';
import 'studio_onnx_ai_engine.dart';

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
    this.contourPoints = const [],
    this.centerNorm = const Offset(0.5, 0.5),
  });

  final int id;
  final int left;
  final int top;
  final int right;
  final int bottom;
  final int pixelCount;
  final Uint8List mask;
  final List<Offset> contourPoints;
  final Offset centerNorm;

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

  /// 1-Tap Connected Auto Color Background Eraser: flood-fills from
  /// ([seedX], [seedY]) directly into alpha = 0 for matching pixels, with an
  /// optional 1px soft transition on frontier pixels to prevent jagged stairs.
  static Uint8List instantEraseFloodRgba(
    Uint8List rgba,
    int w,
    int h,
    int seedX,
    int seedY, {
    double tolerance = 48.0,
    bool softEdge = true,
  }) {
    final total = w * h;
    final out = Uint8List.fromList(rgba);
    if (w <= 0 || h <= 0 || out.length < total * 4) return out;
    final sx = seedX.clamp(0, w - 1);
    final sy = seedY.clamp(0, h - 1);
    final startIdx = sy * w + sx;
    final si = startIdx * 4;
    if (out[si + 3] < 12) return out;
    final sr = out[si].toDouble();
    final sg = out[si + 1].toDouble();
    final sb = out[si + 2].toDouble();
    final tolSq = tolerance * tolerance;
    final softTolSq = (tolerance * 1.28) * (tolerance * 1.28);

    final visited = Uint8List(total);
    final queue = Int32List(total);
    var head = 0;
    var tail = 0;
    queue[tail++] = startIdx;
    visited[startIdx] = 1;

    double colorDistSq(int pxIdx) {
      final i = pxIdx * 4;
      if (out[i + 3] < 12) return 0.0;
      final dr = out[i] - sr;
      final dg = out[i + 1] - sg;
      final db = out[i + 2] - sb;
      return dr * dr + dg * dg + db * db;
    }

    while (head < tail) {
      final idx = queue[head++];
      final p = idx * 4;
      out[p + 3] = 0;
      final x = idx % w;
      final y = idx ~/ w;
      void tryNeighbor(int n) {
        if (visited[n] != 0) return;
        final dSq = colorDistSq(n);
        if (dSq <= tolSq) {
          visited[n] = 1;
          queue[tail++] = n;
        } else if (softEdge && dSq <= softTolSq) {
          visited[n] = 2;
          final span = math.max(1.0, softTolSq - tolSq);
          final ratio = ((dSq - tolSq) / span).clamp(0.0, 1.0);
          final np = n * 4;
          out[np + 3] = (out[np + 3] * ratio * 0.85).round().clamp(0, 255);
        }
      }

      if (x > 0) tryNeighbor(idx - 1);
      if (x + 1 < w) tryNeighbor(idx + 1);
      if (y > 0) tryNeighbor(idx - w);
      if (y + 1 < h) tryNeighbor(idx + w);
    }
    return out;
  }

  /// 1-Tap Global Auto Color Background Eraser: removes all pixels matching
  /// ([seedX], [seedY]) across the entire image (ideal for enclosed cutouts).
  static Uint8List instantEraseSimilarColorRgba(
    Uint8List rgba,
    int w,
    int h,
    int seedX,
    int seedY, {
    double tolerance = 44.0,
  }) {
    final total = w * h;
    final out = Uint8List.fromList(rgba);
    if (w <= 0 || h <= 0 || out.length < total * 4) return out;
    final sx = seedX.clamp(0, w - 1);
    final sy = seedY.clamp(0, h - 1);
    final si = (sy * w + sx) * 4;
    if (out[si + 3] < 12) return out;
    final sr = out[si].toDouble();
    final sg = out[si + 1].toDouble();
    final sb = out[si + 2].toDouble();
    final tolSq = tolerance * tolerance;
    final softTolSq = (tolerance * 1.22) * (tolerance * 1.22);
    final span = math.max(1.0, softTolSq - tolSq);

    for (var i = 0; i < total; i++) {
      final p = i * 4;
      final a = out[p + 3];
      if (a < 12) continue;
      final dr = out[p] - sr;
      final dg = out[p + 1] - sg;
      final db = out[p + 2] - sb;
      final dSq = dr * dr + dg * dg + db * db;
      if (dSq <= tolSq) {
        out[p + 3] = 0;
      } else if (dSq <= softTolSq) {
        final ratio = ((dSq - tolSq) / span).clamp(0.0, 1.0);
        out[p + 3] = (a * ratio * 0.85).round().clamp(0, 255);
      }
    }
    return out;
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
    double strength = 1.0,
  }) {
    final out = Uint8List.fromList(rgba);
    if (w <= 0 || h <= 0 || normPts.isEmpty) return out;
    final r = radiusPx.clamp(1.5, math.max(w, h) * 0.25);
    final rSq = r * r;
    final sClamp = strength.clamp(0.1, 1.0);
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
          final distSq = (x - px) * (x - px) + (y - py) * (y - py);
          if (distSq <= rSq) {
            final idx = (row + x) * 4;
            final edgeFade = sClamp < 0.99
                ? (1.0 - (math.sqrt(distSq) / r) * 0.45).clamp(0.25, 1.0) *
                      sClamp
                : 1.0;
            if (erase) {
              out[idx + 3] = (out[idx + 3] * (1.0 - edgeFade)).round().clamp(
                0,
                255,
              );
            } else if (idx + 3 < baseRgba.length) {
              out[idx] = (out[idx] + (baseRgba[idx] - out[idx]) * edgeFade)
                  .round()
                  .clamp(0, 255);
              out[idx + 1] =
                  (out[idx + 1] + (baseRgba[idx + 1] - out[idx + 1]) * edgeFade)
                      .round()
                      .clamp(0, 255);
              out[idx + 2] =
                  (out[idx + 2] + (baseRgba[idx + 2] - out[idx + 2]) * edgeFade)
                      .round()
                      .clamp(0, 255);
              out[idx + 3] =
                  (out[idx + 3] + (baseRgba[idx + 3] - out[idx + 3]) * edgeFade)
                      .round()
                      .clamp(0, 255);
            }
          }
        }
      }
    }
    return out;
  }

  /// Edge-aware Magic Brush: anchors onto the color under the cursor tip at each
  /// stroke point and erases only matching-color pixels within [tolerance] inside
  /// the brush radius, preserving crisp subject outlines.
  static Uint8List magicEdgeBrushStroke(
    Uint8List rgba,
    int w,
    int h,
    List<Offset> normPts,
    double radiusPx, {
    double tolerance = 44.0,
    double strength = 1.0,
  }) {
    final out = Uint8List.fromList(rgba);
    if (w <= 0 || h <= 0 || normPts.isEmpty || out.length < w * h * 4) {
      return out;
    }
    final r = radiusPx.clamp(2.0, math.max(w, h) * 0.25);
    final rSq = r * r;
    final tolSq = tolerance * tolerance;
    final softTolSq = (tolerance * 1.25) * (tolerance * 1.25);
    final tolSpan = math.max(1.0, softTolSq - tolSq);
    final sClamp = strength.clamp(0.15, 1.0);

    // Latch first opaque color under cursor tip so stray edge crossings don't
    // erase foreground skin/product colors when moving along a silhouette.
    var hasAnchor = false;
    var anchorR = 0.0;
    var anchorG = 0.0;
    var anchorB = 0.0;

    for (var s = 0; s < normPts.length; s++) {
      final p0 = normPts[s];
      final p1 = s + 1 < normPts.length ? normPts[s + 1] : p0;
      final samplePt = !hasAnchor ? p0 : p1;
      final cx = (samplePt.dx.clamp(0.0, 1.0) * (w - 1)).round().clamp(
        0,
        w - 1,
      );
      final cy = (samplePt.dy.clamp(0.0, 1.0) * (h - 1)).round().clamp(
        0,
        h - 1,
      );
      final ci = (cy * w + cx) * 4;
      if (out[ci + 3] >= 18) {
        final cr = out[ci].toDouble();
        final cg = out[ci + 1].toDouble();
        final cb = out[ci + 2].toDouble();
        if (!hasAnchor) {
          hasAnchor = true;
          anchorR = cr;
          anchorG = cg;
          anchorB = cb;
        } else {
          final dr = cr - anchorR;
          final dg = cg - anchorG;
          final db = cb - anchorB;
          // Allow smooth drift across gradient backgrounds within tolerance.
          if ((dr * dr + dg * dg + db * db) <= tolSq * 1.35) {
            anchorR = anchorR * 0.65 + cr * 0.35;
            anchorG = anchorG * 0.65 + cg * 0.35;
            anchorB = anchorB * 0.65 + cb * 0.35;
          }
        }
      }
      if (!hasAnchor) continue;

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
          final distSq = (x - px) * (x - px) + (y - py) * (y - py);
          if (distSq > rSq) continue;

          final idx = (row + x) * 4;
          final a = out[idx + 3];
          if (a < 8) continue;

          final dr = out[idx] - anchorR;
          final dg = out[idx + 1] - anchorG;
          final db = out[idx + 2] - anchorB;
          final cSq = dr * dr + dg * dg + db * db;
          if (cSq > softTolSq) continue;

          final colorMatch = cSq <= tolSq
              ? 1.0
              : (1.0 - ((cSq - tolSq) / tolSpan)).clamp(0.0, 1.0);
          final distNorm = (math.sqrt(distSq) / r).clamp(0.0, 1.0);
          final radial = (sClamp >= 0.99 && distNorm <= 0.72)
              ? 1.0
              : (1.0 - ((distNorm - 0.72).clamp(0.0, 0.28) / 0.28) * 0.45)
                    .clamp(0.45, 1.0);
          final eraseAmt = (colorMatch * radial * sClamp).clamp(0.0, 1.0);
          out[idx + 3] = (a * (1.0 - eraseAmt)).round().clamp(0, 255);
        }
      }
    }
    return out;
  }

  /// Multi-level (`0..5`) anti-aliased edge smoothing & subtle halo trim for
  /// finished transparent PNG cutouts. Interior solid pixels stay untouched.
  static Uint8List smoothAlphaEdgesRgba(
    Uint8List rgba,
    int w,
    int h,
    int level,
  ) {
    final lv = level.clamp(0, 5);
    if (lv == 0 || w < 4 || h < 4 || rgba.length < w * h * 4) return rgba;
    final out = Uint8List.fromList(rgba);
    final total = w * h;
    var curAlpha = Uint8List(total);
    for (var i = 0; i < total; i++) {
      curAlpha[i] = out[i * 4 + 3];
    }
    final radius = lv >= 4 ? 2 : 1;
    final passes = lv <= 2 ? 1 : 2;
    for (var pass = 0; pass < passes; pass++) {
      final next = Uint8List.fromList(curAlpha);
      for (var y = radius; y < h - radius; y++) {
        final row = y * w;
        for (var x = radius; x < w - radius; x++) {
          final idx = row + x;
          final c = curAlpha[idx];
          // Skip pixels deep inside solid foreground or empty background.
          if ((c == 255 &&
                  curAlpha[idx - 1] == 255 &&
                  curAlpha[idx + 1] == 255 &&
                  curAlpha[idx - w] == 255 &&
                  curAlpha[idx + w] == 255) ||
              (c == 0 &&
                  curAlpha[idx - 1] == 0 &&
                  curAlpha[idx + 1] == 0 &&
                  curAlpha[idx - w] == 0 &&
                  curAlpha[idx + w] == 0)) {
            continue;
          }
          var sum = 0;
          var cnt = 0;
          for (var dy = -radius; dy <= radius; dy++) {
            final nRow = (y + dy) * w;
            for (var dx = -radius; dx <= radius; dx++) {
              final wt = (dx == 0 && dy == 0) ? 2 : 1;
              sum += curAlpha[nRow + x + dx] * wt;
              cnt += wt;
            }
          }
          var avg = sum / cnt;
          // Gentle edge choke on higher smooth levels removes white halos.
          if (lv >= 2 && c < 250) {
            avg = math.max(0.0, avg - (lv * 6.5));
          }
          next[idx] = avg.round().clamp(0, 255);
        }
      }
      curAlpha = next;
    }
    for (var i = 0; i < total; i++) {
      out[i * 4 + 3] = curAlpha[i];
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
  /// backdrops split cleanly into individual silhouette-outlined PNG regions
  /// with exact centroid badges (up to [maxRegions] = 36).
  static List<StudioSubjectRegion> detectSubjectRegions(
    Uint8List rgba,
    int w,
    int h, {
    int minPixels = 60,
    int alphaThreshold = 24,
    bool autoStripBorderBg = true,
    double tolerance = 56.0,
    int maxRegions = 36,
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
        <
          ({
            int l,
            int t,
            int r,
            int b,
            int count,
            List<int> pixels,
            int sumX,
            int sumY,
          })
        >[];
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
      var sumX = 0;
      var sumY = 0;
      final pixels = <int>[];
      while (head < tail) {
        final cur = queue[head++];
        pixels.add(cur);
        final x = cur % w;
        final y = cur ~/ w;
        sumX += x;
        sumY += y;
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
          sumX: sumX,
          sumY: sumY,
        ));
      }
    }

    // Sort top-to-bottom in row bands, then left-to-right so #1, #2, #3 read naturally.
    found.sort((a, b) => b.count.compareTo(a.count));
    final bandH = math.max(16, h ~/ 6);
    final top = found.take(maxRegions).toList()
      ..sort((a, b) {
        final ay = (a.sumY ~/ a.count) ~/ bandH;
        final by = (b.sumY ~/ b.count) ~/ bandH;
        if (ay != by) return ay.compareTo(by);
        return (a.sumX ~/ a.count).compareTo(b.sumX ~/ b.count);
      });
    final regions = <StudioSubjectRegion>[];
    for (var idx = 0; idx < top.length; idx++) {
      final item = top[idx];
      final mask = Uint8List(total);
      for (final px in item.pixels) {
        mask[px] = 255;
      }
      // Sample silhouette boundary pixels cleanly for non-overlapping contour display.
      final contour = <Offset>[];
      final step = math.max(1, (item.pixels.length / 420).ceil());
      for (var k = 0; k < item.pixels.length; k += step) {
        final px = item.pixels[k];
        final x = px % w;
        final y = px ~/ w;
        final isEdge =
            x == 0 ||
            x == w - 1 ||
            y == 0 ||
            y == h - 1 ||
            mask[px - 1] == 0 ||
            mask[px + 1] == 0 ||
            mask[px - w] == 0 ||
            mask[px + w] == 0;
        if (isEdge) {
          contour.add(Offset(x / math.max(1, w), y / math.max(1, h)));
        }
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
          contourPoints: contour,
          centerNorm: Offset(
            (item.sumX / item.count) / math.max(1, w),
            (item.sumY / item.count) / math.max(1, h),
          ),
        ),
      );
    }
    return regions;
  }

  /// Composites an optional solid/gradient backdrop and soft offset drop shadow
  /// behind a transparent RGBA cutout (pure Dart, lossless).
  static Uint8List applyDropShadowAndBackdrop(
    Uint8List rgba,
    int w,
    int h, {
    bool shadowEnabled = false,
    int shadowColor = 0xFF000000,
    double shadowDx = 6,
    double shadowDy = 10,
    double shadowBlur = 8,
    double shadowOpacity = 0.45,
    int? bgColorTop,
    int? bgColorBottom,
  }) {
    final total = w * h;
    if (w <= 0 || h <= 0 || rgba.length < total * 4) return rgba;
    final hasBg = bgColorTop != null;
    if (!shadowEnabled && !hasBg) return rgba;

    Uint8List? shadowAlpha;
    if (shadowEnabled && shadowOpacity > 0.01) {
      final raw = Uint8List(total);
      final idxDx = shadowDx.round();
      final idxDy = shadowDy.round();
      for (var y = 0; y < h; y++) {
        final sy = y - idxDy;
        if (sy < 0 || sy >= h) continue;
        for (var x = 0; x < w; x++) {
          final sx = x - idxDx;
          if (sx < 0 || sx >= w) continue;
          raw[y * w + x] = rgba[(sy * w + sx) * 4 + 3];
        }
      }
      final r = shadowBlur.round().clamp(0, 12);
      if (r > 0) {
        final horiz = Uint8List(total);
        for (var y = 0; y < h; y++) {
          final row = y * w;
          for (var x = 0; x < w; x++) {
            var sum = 0;
            var cnt = 0;
            final x0 = math.max(0, x - r);
            final x1 = math.min(w - 1, x + r);
            for (var k = x0; k <= x1; k++) {
              sum += raw[row + k];
              cnt++;
            }
            horiz[row + x] = sum ~/ cnt;
          }
        }
        shadowAlpha = Uint8List(total);
        for (var y = 0; y < h; y++) {
          final y0 = math.max(0, y - r);
          final y1 = math.min(h - 1, y + r);
          for (var x = 0; x < w; x++) {
            var sum = 0;
            var cnt = 0;
            for (var k = y0; k <= y1; k++) {
              sum += horiz[k * w + x];
              cnt++;
            }
            shadowAlpha[y * w + x] = ((sum / cnt) * shadowOpacity)
                .round()
                .clamp(0, 255);
          }
        }
      } else {
        shadowAlpha = Uint8List(total);
        for (var i = 0; i < total; i++) {
          shadowAlpha[i] = (raw[i] * shadowOpacity).round().clamp(0, 255);
        }
      }
    }

    final sr = (shadowColor >> 16) & 0xFF;
    final sg = (shadowColor >> 8) & 0xFF;
    final sb = shadowColor & 0xFF;
    final tr = hasBg ? ((bgColorTop >> 16) & 0xFF) : 0;
    final tg = hasBg ? ((bgColorTop >> 8) & 0xFF) : 0;
    final tb = hasBg ? (bgColorTop & 0xFF) : 0;
    final bCol = bgColorBottom ?? bgColorTop ?? 0;
    final br = (bCol >> 16) & 0xFF;
    final bg = (bCol >> 8) & 0xFF;
    final bb = bCol & 0xFF;

    final out = Uint8List(total * 4);
    for (var y = 0; y < h; y++) {
      final t = h <= 1 ? 0.0 : y / (h - 1);
      final dr = (tr + (br - tr) * t).round().clamp(0, 255);
      final dg = (tg + (bg - tg) * t).round().clamp(0, 255);
      final db = (tb + (bb - tb) * t).round().clamp(0, 255);
      for (var x = 0; x < w; x++) {
        final px = y * w + x;
        final i = px * 4;
        var outR = hasBg ? dr.toDouble() : 0.0;
        var outG = hasBg ? dg.toDouble() : 0.0;
        var outB = hasBg ? db.toDouble() : 0.0;
        var outA = hasBg ? 1.0 : 0.0;

        if (shadowAlpha != null && shadowAlpha[px] > 0) {
          final sa = shadowAlpha[px] / 255.0;
          final nA = sa + outA * (1 - sa);
          if (nA > 0) {
            outR = (sr * sa + outR * outA * (1 - sa)) / nA;
            outG = (sg * sa + outG * outA * (1 - sa)) / nA;
            outB = (sb * sa + outB * outA * (1 - sa)) / nA;
          }
          outA = nA;
        }

        final fa = rgba[i + 3] / 255.0;
        if (fa > 0) {
          final nA = fa + outA * (1 - fa);
          outR = (rgba[i] * fa + outR * outA * (1 - fa)) / nA;
          outG = (rgba[i + 1] * fa + outG * outA * (1 - fa)) / nA;
          outB = (rgba[i + 2] * fa + outB * outA * (1 - fa)) / nA;
          outA = nA;
        }
        out[i] = outR.round().clamp(0, 255);
        out[i + 1] = outG.round().clamp(0, 255);
        out[i + 2] = outB.round().clamp(0, 255);
        out[i + 3] = (outA * 255).round().clamp(0, 255);
      }
    }
    return out;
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
  autoColor,
  autoGlobalColor,
  magicBrush,
  wand,
  colorMatch,
  lasso,
  keepBrush,
  eraseAlpha,
  restoreBrush,
  aiPoint,
  aiBox,
  inpaintErase,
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
    this.onPickAnotherImage,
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
  final Future<({Uint8List rgba, int width, int height, String title})?>
  Function(BuildContext dialogContext)?
  onPickAnotherImage;

  @override
  State<StudioImageCutoutAndEditSheet> createState() =>
      _StudioImageCutoutAndEditSheetState();
}

class _StudioImageCutoutAndEditSheetState
    extends State<StudioImageCutoutAndEditSheet> {
  // Full native-resolution master buffer preserved untouched for lossless PNG export.
  late Uint8List _masterRgba;
  late int _masterW;
  late int _masterH;
  late String _currentTitle;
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
  int _tab = 0; // 0 = Cutout, 1 = Crop & Size, 2 = Color & FX, 3 = BG & Shadow
  bool _saving = false;
  bool _saveToVault = true;
  bool _saveToGallery = true;
  bool _autoTrimOnSave = true;
  double _glassAlpha = 0.62;
  int _exportUpscale = 1; // 1 = Orig, 2 = 2x HD, 4 = 4x Ultra

  // Floating thumb-offset virtual cursor ("mouse pointer") state
  Offset? _pointerLocal;
  Offset? _pointerDownLocal;
  bool _isDragging = false;
  Offset _lastPanLocal = Offset.zero;
  double _cursorOffsetDp = 52.0;
  Color _cursorColor = const Color(0xFF00F0FF);
  double _brushStrength = 1.0;

  // Tab 4: Backdrop & Shadow state
  int _bgMode = 0; // 0 = transparent, 1 = solid, 2 = gradient
  int _bgColorTop = 0xFF1E293B;
  int _bgColorBottom = 0xFF312E81;
  bool _shadowEnabled = false;
  final int _shadowColor = 0xFF000000;
  double _shadowDx = 6;
  double _shadowDy = 10;
  double _shadowBlur = 8;
  double _shadowOpacity = 0.45;

  // Multi-subject detection state
  List<StudioSubjectRegion> _detectedSubjects = const [];
  final Set<int> _disabledSubjectIds = <int>{};
  bool _aiBusy = false;
  String? _aiStatus;
  bool _showMaskOverlay = true;
  int _checkerMode = 0; // 0 = Dark Check, 1 = Light Check, 2 = Solid White
  StudioExportFormat _exportFormat = StudioExportFormat.png;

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
  int _smoothLevel = 0;
  bool _comparingOriginal = false;
  bool _wandSubtract = false;
  List<Offset> _livePts = [];
  final Map<int, Offset> _activePointers = {};
  double? _pinchStartDist;
  double _pinchStartScale = 1.0;
  Offset _pinchStartMid = Offset.zero;
  Offset _pinchStartViewOffset = Offset.zero;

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
  double _vignette = 0.0;
  double _grain = 0.0;
  bool _useGpuShader = false;
  ui.FragmentProgram? _photoShaderProgram;

  // Priority 1 AI Engines (NativeCutout + EdgeTAM ONNX + LaMa Inpaint ONNX)
  final EdgeTamInteractiveSegmenter _edgeTam = EdgeTamInteractiveSegmenter();
  final LaMaInpaintEngine _lama = LaMaInpaintEngine();
  List<SegmentPromptPoint> _aiPoints = [];
  bool _aiPointExcludeMode = false;
  Rect? _aiBoxNorm;
  bool _aiFillHoles = true;
  bool _aiRemoveIslands = true;
  List<InpaintStroke> _inpaintStrokes = [];

  @override
  void initState() {
    super.initState();
    _initPhotoShader();
    _loadMasterImage(
      widget.initialRgba,
      widget.initialWidth,
      widget.initialHeight,
      widget.title,
      isInit: true,
    );
  }

  Future<void> _initPhotoShader() async {
    try {
      final prog = await ui.FragmentProgram.fromAsset(
        'shaders/studio_photo_grade.frag',
      );
      if (mounted) setState(() => _photoShaderProgram = prog);
    } catch (_) {}
  }

  @override
  void dispose() {
    _edgeTam.dispose();
    _lama.dispose();
    _previewImg?.dispose();
    super.dispose();
  }

  void _loadMasterImage(
    Uint8List rgba,
    int width,
    int height,
    String title, {
    bool isInit = false,
  }) {
    _masterRgba = Uint8List.fromList(rgba);
    _masterW = width;
    _masterH = height;
    _currentTitle = title;
    _masterCropNorm = const Rect.fromLTWH(0, 0, 1, 1);
    _explicitResize = false;
    _usedPixelColorMutation = false;
    final longEdge = math.max(width, height);
    if (longEdge > 768) {
      final scale = 768.0 / longEdge;
      final nw = (width * scale).round().clamp(32, 768);
      final nh = (height * scale).round().clamp(32, 768);
      _rgba = StudioBitmapEngine.resizeRgbaBilinear(
        rgba,
        width,
        height,
        nw,
        nh,
      );
      _w = nw;
      _h = nh;
    } else {
      _rgba = Uint8List.fromList(rgba);
      _w = width;
      _h = height;
    }
    _cleanBaseRgba = Uint8List.fromList(_rgba);
    _mask = Uint8List(_w * _h);
    _detectedSubjects = const [];
    _disabledSubjectIds.clear();
    _extractedPalette = null;
    _undo.clear();
    _redo.clear();
    _cropRect = const Rect.fromLTWH(0, 0, 1, 1);
    _viewScale = 1.0;
    _viewOffset = Offset.zero;
    if (!isInit && mounted) setState(() {});
    _rebuildPreview();
  }

  Future<void> _pickAnotherImageFromStudio() async {
    final cb = widget.onPickAnotherImage;
    if (cb == null) return;
    final next = await cb(context);
    if (next == null || !mounted) return;
    _loadMasterImage(next.rgba, next.width, next.height, next.title);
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
    final baseSrc = _comparingOriginal ? _cleanBaseRgba : _rgba;
    final smoothed = (!_comparingOriginal && _smoothLevel > 0)
        ? StudioBitmapEngine.smoothAlphaEdgesRgba(baseSrc, _w, _h, _smoothLevel)
        : baseSrc;
    final graded = _currentGradedRgba(smoothed);
    final overlayRgba = Uint8List.fromList(graded);
    if (!_comparingOriginal && _tab == 0 && _showMaskOverlay) {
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

  /// On-device Google ML Kit AI foreground background removal (~200 KB Play
  /// Services model) with automatic fallback to Smart CV border-model matting
  /// + edge color decontamination.
  Future<void> _runAiRemoveBackground() async {
    if (_aiBusy) return;
    setState(() {
      _aiBusy = true;
      _aiStatus = 'Running ML Kit AI...';
    });
    try {
      final png = await StudioBitmapEngine.rgbaToPngBytes(_rgba, _w, _h);
      Uint8List? aiMask;
      if (png != null) {
        aiMask = await MlKitSubjectSegmenter.segmentForeground(
          png,
          targetWidth: _w,
          targetHeight: _h,
        );
      }
      if (!mounted) return;
      _pushUndo();
      if (aiMask != null && aiMask.length == _w * _h) {
        final binary = Uint8List.fromList([
          for (final v in aiMask) v >= 120 ? 255 : 0,
        ]);
        setState(() {
          _mask = binary;
          _aiStatus = '✓ ML Kit AI foreground mask ready';
        });
      } else {
        setState(() {
          _mask = StudioBitmapEngine.autoSubjectMaskFromBorders(
            _rgba,
            _w,
            _h,
            tolerance: _tolerance + 14,
          );
          _aiStatus =
              'Smart CV fallback (${MlKitSubjectSegmenter.lastError ?? 'offline'})';
        });
      }
      _rebuildPreview();
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  /// On-device Google ML Kit Multi-Subject Segmentation: isolates individual
  /// people, bottles, pets & objects with per-subject masks and `#1..#N` chips.
  Future<void> _runAiSplitSubjects() async {
    if (_aiBusy) return;
    setState(() {
      _aiBusy = true;
      _aiStatus = 'Detecting AI subjects...';
    });
    try {
      final png = await StudioBitmapEngine.rgbaToPngBytes(_rgba, _w, _h);
      final slices = png != null
          ? await MlKitSubjectSegmenter.segmentMultipleSubjects(png)
          : null;
      if (!mounted) return;
      if (slices != null && slices.isNotEmpty) {
        final regions = <StudioSubjectRegion>[];
        var nextId = 1;
        for (final s in slices) {
          final fullMask = Uint8List(_w * _h);
          var count = 0;
          var sumX = 0.0;
          var sumY = 0.0;
          for (var sy = 0; sy < s.height; sy++) {
            final dy = s.startY + sy;
            if (dy < 0 || dy >= _h) continue;
            for (var sx = 0; sx < s.width; sx++) {
              final dx = s.startX + sx;
              if (dx < 0 || dx >= _w) continue;
              final mv = s.mask[sy * s.width + sx];
              if (mv >= 120) {
                fullMask[dy * _w + dx] = 255;
                count++;
                sumX += dx;
                sumY += dy;
              }
            }
          }
          if (count < 24) continue;
          final cx = (sumX / count) / _w;
          final cy = (sumY / count) / _h;
          regions.add(
            StudioSubjectRegion(
              id: nextId++,
              left: s.startX.clamp(0, _w - 1),
              top: s.startY.clamp(0, _h - 1),
              right: (s.startX + s.width - 1).clamp(0, _w - 1),
              bottom: (s.startY + s.height - 1).clamp(0, _h - 1),
              pixelCount: count,
              mask: fullMask,
              centerNorm: Offset(cx.clamp(0.05, 0.95), cy.clamp(0.05, 0.95)),
            ),
          );
        }
        if (regions.isNotEmpty) {
          setState(() {
            _detectedSubjects = regions;
            _disabledSubjectIds.clear();
            _aiStatus = '✓ ML Kit AI: ${regions.length} subjects detected';
          });
          return;
        }
      }
      _runSplitSubjects();
      setState(() {
        _aiStatus =
            'Smart CV contour split (${MlKitSubjectSegmenter.lastError ?? '0 AI slices'})';
      });
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  /// Launches `hm21/pro_image_editor` (`14.36.0`) on top of the current
  /// cutout buffer for full freehand paint, stickers, text-on-image, blur,
  /// pixelate & filters, then imports the edited bytes back into PhotoLab.
  Future<void> _openProImageEditor() async {
    if (_aiBusy) return;
    setState(() {
      _aiBusy = true;
      _aiStatus = 'Opening Pro Image Editor...';
    });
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
      final png = await StudioBitmapEngine.rgbaToPngBytes(workRgba, _w, _h);
      if (png == null || !mounted) return;
      final editedBytes = await ProPhotoEditorBridge.open(context, png);
      if (editedBytes == null || !mounted) return;
      final codec = await ui.instantiateImageCodec(editedBytes);
      final frame = await codec.getNextFrame();
      final img = frame.image;
      final rawData = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (rawData == null || !mounted) return;
      _pushUndo();
      _loadMasterImage(
        rawData.buffer.asUint8List(),
        img.width,
        img.height,
        '$_currentTitle (Pro FX)',
      );
      setState(() => _aiStatus = '✓ Pro Image Editor changes applied');
    } catch (e) {
      if (mounted) setState(() => _aiStatus = 'Pro Editor error: $e');
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  /// **`xcc3641/flutter_native_cutout`** (`native_cutout: ^0.5.0`) single-tap
  /// subject cutout using Android Google ML Kit / iOS Apple Vision.
  Future<void> _runNativeCutoutRemoveBg() async {
    if (_aiBusy) return;
    setState(() {
      _aiBusy = true;
      _aiStatus = 'Running NativeCutout plugin...';
    });
    try {
      final png = await StudioBitmapEngine.rgbaToPngBytes(_rgba, _w, _h);
      if (png == null || !mounted) return;
      final outPng = await NativeCutoutBridge.removeBackgroundPng(png);
      if (outPng == null || !mounted) {
        setState(
          () => _aiStatus =
              NativeCutoutBridge.lastError ??
              'NativeCutout fallback -> AI Remove BG',
        );
        return;
      }
      final codec = await ui.instantiateImageCodec(outPng);
      final frame = await codec.getNextFrame();
      final raw = await frame.image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (raw == null || !mounted) return;
      _pushUndo();
      final next = StudioBitmapEngine.resizeRgbaBilinear(
        raw.buffer.asUint8List(),
        frame.image.width,
        frame.image.height,
        _w,
        _h,
      );
      setState(() {
        _rgba = next;
        _cleanBaseRgba = Uint8List.fromList(next);
        _mask = Uint8List.fromList([
          for (var i = 0; i < _w * _h; i++) next[i * 4 + 3] >= 120 ? 255 : 0,
        ]);
        _aiStatus = '✓ NativeCutout subject PNG ready';
      });
      _rebuildPreview();
    } catch (e) {
      if (mounted) setState(() => _aiStatus = 'NativeCutout error: $e');
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  /// **`IoT-gamer/flutter_segment_anything_app`** EdgeTAM ONNX (or offline
  /// interactive Smart-CV fallback) using positive/negative tap points & box.
  Future<void> _runEdgeTamInteractiveSegment() async {
    if (_aiBusy) return;
    if (_aiPoints.isEmpty && _aiBoxNorm == null) {
      setState(
        () => _aiStatus =
            'Tap subject with AI Point or drag box with AI Box first',
      );
      return;
    }
    setState(() {
      _aiBusy = true;
      _aiStatus = _edgeTam.hasOnnxModels
          ? 'Running EdgeTAM ONNX...'
          : 'Running Interactive Point/Box Segment...';
    });
    try {
      Rect? pxBox;
      if (_aiBoxNorm != null) {
        pxBox = Rect.fromLTRB(
          _aiBoxNorm!.left * _w,
          _aiBoxNorm!.top * _h,
          _aiBoxNorm!.right * _w,
          _aiBoxNorm!.bottom * _h,
        );
      }
      final res = await _edgeTam.segment(
        rgba: _rgba,
        width: _w,
        height: _h,
        imageCacheKey: '$_currentTitle:$_w:$_h',
        points: _aiPoints,
        boundingBox: pxBox,
        tolerance: _tolerance.round(),
        fillHoles: _aiFillHoles,
        removeIslands: _aiRemoveIslands,
      );
      if (!mounted) return;
      _pushUndo();
      setState(() {
        _mask = res.mask;
        _aiStatus = res.usedOnnx
            ? '✓ EdgeTAM ONNX mask ready'
            : '✓ Interactive Segment ready (Smart CV fallback)';
      });
      _rebuildPreview();
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  /// **`Laurtiv27/ondevice-inpaint-app-flutter`** LaMa ONNX object/watermark
  /// removal (or offline multi-ring patch diffusion fallback).
  Future<void> _runLaMaInpaintRepair() async {
    if (_aiBusy) return;
    if (_inpaintStrokes.isEmpty) {
      setState(() => _aiStatus = 'Paint over object/text with Inpaint Eraser');
      return;
    }
    setState(() {
      _aiBusy = true;
      _aiStatus = _lama.isOnnxReady
          ? 'Running LaMa ${_lama.modelInputSize}px ONNX...'
          : 'Running AI Patch Inpaint...';
    });
    try {
      final res = await _lama.runInpaint(
        rgba: _rgba,
        width: _w,
        height: _h,
        maskStrokes: InpaintMaskStrokes(_inpaintStrokes),
      );
      if (!mounted) return;
      _pushUndo();
      setState(() {
        _rgba = res.rgba;
        _cleanBaseRgba = Uint8List.fromList(res.rgba);
        _usedPixelColorMutation = true;
        _inpaintStrokes = [];
        _aiStatus = res.usedOnnx
            ? '✓ LaMa ONNX object erased cleanly'
            : '✓ Object patched (add lama_fp32.onnx for neural LaMa)';
      });
      _rebuildPreview();
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  /// Removes white or colored background fringe halos around semi-transparent
  /// cutout edges by pulling RGB from nearest opaque interior pixels.
  void _runDefringeEdges() {
    _pushUndo();
    setState(() {
      _cleanBaseRgba = MlKitSubjectSegmenter.defringeCutoutEdges(
        _cleanBaseRgba,
        _w,
        _h,
        radius: 3,
      );
      _rgba = MlKitSubjectSegmenter.defringeCutoutEdges(
        _rgba,
        _w,
        _h,
        radius: 3,
      );
      _aiStatus = '✓ Edge halos defringed';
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
    final minPx = math.max(20, (_w * _h * 0.0022).round());
    final regions = StudioBitmapEngine.detectSubjectRegions(
      _rgba,
      _w,
      _h,
      minPixels: minPx,
      autoStripBorderBg: true,
      tolerance: _tolerance + 8,
      maxRegions: 36,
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
                  ? 'Alag subjects nahi mile — Tolerance slider adjust karein.'
                  : '${regions.length} subjects contour + #number ke saath mile! Direct image par tap karke select/unselect karein.',
            ),
            duration: const Duration(milliseconds: 2200),
          ),
        );
    }
  }

  bool _toggleSubjectAtNorm(Offset norm) {
    if (_detectedSubjects.isEmpty) return false;
    final px = (norm.dx * _w).floor().clamp(0, _w - 1);
    final py = (norm.dy * _h).floor().clamp(0, _h - 1);
    final idx = py * _w + px;
    for (final s in _detectedSubjects) {
      final hitMask = idx < s.mask.length && s.mask[idx] >= 128;
      final hitBadge = (s.centerNorm - norm).distance < 0.055;
      if (hitMask || hitBadge) {
        setState(() {
          if (!_disabledSubjectIds.remove(s.id)) {
            _disabledSubjectIds.add(s.id);
          }
        });
        return true;
      }
    }
    return false;
  }

  Future<void> _showSubjectExportChecklist() async {
    if (_detectedSubjects.isEmpty) return;
    final selectedIds = <int>{
      for (final s in _detectedSubjects)
        if (!_disabledSubjectIds.contains(s.id)) s.id,
    };
    var scaleFactor = _exportUpscale;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => StatefulBuilder(
        builder: (dlgCtx, setDlg) {
          final sx = _masterW / math.max(1, _w);
          final sy = _masterH / math.max(1, _h);
          return Dialog(
            backgroundColor: Colors.transparent,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  constraints: const BoxConstraints(maxHeight: 520),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF1E324E).withValues(alpha: 0.86),
                        const Color(0xFF1F1B4D).withValues(alpha: 0.84),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFF7DD3FC).withValues(alpha: 0.65),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Export Subjects (${selectedIds.length}/${_detectedSubjects.length})',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () => Navigator.of(dlgCtx).pop(false),
                            child: const Icon(
                              Icons.close,
                              size: 18,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 5,
                        runSpacing: 4,
                        children: [
                          _chip(
                            'All',
                            onTap: () => setDlg(
                              () => selectedIds.addAll(
                                _detectedSubjects.map((e) => e.id),
                              ),
                            ),
                          ),
                          _chip(
                            'None',
                            color: const Color(0xFFF43F5E),
                            onTap: () => setDlg(selectedIds.clear),
                          ),
                          for (final sc in const [
                            (1, '1x Orig'),
                            (2, '2x HD'),
                            (4, '4x Ultra'),
                          ])
                            _chip(
                              sc.$2,
                              active: scaleFactor == sc.$1,
                              color: const Color(0xFF22C55E),
                              onTap: () => setDlg(() => scaleFactor = sc.$1),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Flexible(
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: _detectedSubjects.length,
                          itemBuilder: (_, idx) {
                            final s = _detectedSubjects[idx];
                            final checked = selectedIds.contains(s.id);
                            final ow = (s.width * sx * scaleFactor)
                                .round()
                                .clamp(1, 3200);
                            final oh = (s.height * sy * scaleFactor)
                                .round()
                                .clamp(1, 3200);
                            return CheckboxListTile(
                              dense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              value: checked,
                              activeColor: const Color(0xFF14B8A6),
                              title: Text(
                                '#${s.id} Subject · $ow × $oh px PNG',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                'Orig ratio ${(s.width / math.max(1, s.height)).toStringAsFixed(2)} · Gallery + Pack',
                                style: const TextStyle(
                                  color: Color(0xFFBAE6FD),
                                  fontSize: 9,
                                ),
                              ),
                              onChanged: (v) => setDlg(() {
                                if (v == true) {
                                  selectedIds.add(s.id);
                                } else {
                                  selectedIds.remove(s.id);
                                }
                              }),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          key: const ValueKey('subject-checklist-export-btn'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF14B8A6),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: selectedIds.isEmpty
                              ? null
                              : () {
                                  _disabledSubjectIds
                                    ..clear()
                                    ..addAll(
                                      _detectedSubjects
                                          .where(
                                            (s) => !selectedIds.contains(s.id),
                                          )
                                          .map((s) => s.id),
                                    );
                                  _exportUpscale = scaleFactor;
                                  Navigator.of(dlgCtx).pop(true);
                                },
                          child: Text(
                            'Export ${selectedIds.length} HD PNG (${scaleFactor}x) → Gallery',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
    if (confirmed == true) {
      await _batchExportSubjects(upscaleFactor: scaleFactor);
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

  Future<void> _batchExportSubjects({int upscaleFactor = 1}) async {
    final kept = _detectedSubjects
        .where((s) => !_disabledSubjectIds.contains(s.id))
        .toList();
    if (kept.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      final batch = <({Uint8List png, int width, int height})>[];
      for (final region in kept) {
        var ext = _buildFullResExportForRgba(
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
        if (upscaleFactor > 1) {
          final targetW = (ext.width * upscaleFactor).clamp(1, 2400);
          final targetH = (ext.height * upscaleFactor).clamp(1, 2400);
          final up = StudioBitmapEngine.resizeRgbaBilinear(
            ext.rgba,
            ext.width,
            ext.height,
            targetW,
            targetH,
            sharpenAmount: 0.38,
          );
          ext = (rgba: up, width: targetW, height: targetH);
        }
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
                '${batch.length} HD transparent PNG subjects (${upscaleFactor}x) Gallery + Asset Pack me save ho gaye!',
              ),
              duration: const Duration(milliseconds: 2400),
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
    if (_smoothLevel > 0) {
      outRgba = StudioBitmapEngine.smoothAlphaEdgesRgba(
        outRgba,
        outW,
        outH,
        _smoothLevel,
      );
    }
    if (_shadowEnabled || _bgMode > 0) {
      outRgba = StudioBitmapEngine.applyDropShadowAndBackdrop(
        outRgba,
        outW,
        outH,
        shadowEnabled: _shadowEnabled,
        shadowColor: _shadowColor,
        shadowDx: _shadowDx,
        shadowDy: _shadowDy,
        shadowBlur: _shadowBlur,
        shadowOpacity: _shadowOpacity,
        bgColorTop: _bgMode > 0 ? _bgColorTop : null,
        bgColorBottom: _bgMode == 2 ? _bgColorBottom : null,
      );
    }
    return (rgba: outRgba, width: outW, height: outH);
  }

  Future<void> _saveAndFinish({required bool applyToTarget}) async {
    if (_saving) return;
    if (!applyToTarget && _detectedSubjects.length > 1) {
      await _showSubjectExportChecklist();
      return;
    }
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
        final outEncoded = await StudioFormatExporter.encode(
          png,
          _exportFormat,
          quality: 90,
        );
        if (widget.onSaveWithDestinations != null) {
          await widget.onSaveWithDestinations!(
            outEncoded.bytes,
            exported.width,
            exported.height,
            saveToVault: _saveToVault,
            saveToGallery: _saveToGallery,
            applyToTarget: applyToTarget,
          );
        } else {
          await widget.onSavePng(
            outEncoded.bytes,
            exported.width,
            exported.height,
          );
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
          filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            width: double.maxFinite,
            height: (screenH * 0.90).clamp(480.0, 790.0),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF1E3554).withValues(alpha: _glassAlpha),
                  const Color(0xFF282058).withValues(alpha: _glassAlpha * 0.90),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFBAE6FD).withValues(alpha: 0.72),
                width: 1.2,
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
                              'Photo Studio · $_currentTitle',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.2,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'HD: $exportW×$exportH px · ${_viewScale.toStringAsFixed(1)}x${hasSelection ? ' · Mask' : ''}',
                              style: const TextStyle(
                                color: Color(0xFFBAE6FD),
                                fontSize: 8.6,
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
                        _saving
                            ? '...'
                            : (_detectedSubjects.length > 1
                                  ? 'Save(${_detectedSubjects.length - _disabledSubjectIds.length})'
                                  : 'Save'),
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
                            color: const Color(
                              0xFFEF4444,
                            ).withValues(alpha: 0.34),
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: const Color(
                                0xFFFCA5A5,
                              ).withValues(alpha: 0.8),
                            ),
                          ),
                          child: const Icon(
                            Icons.close,
                            size: 14,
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
                        if (widget.onPickAnotherImage != null) ...[
                          _chip(
                            '+ Img',
                            color: const Color(0xFF8B5CF6),
                            key: const ValueKey('image-studio-load-btn'),
                            onTap: _pickAnotherImageFromStudio,
                          ),
                          const SizedBox(width: 4),
                        ],
                        _chip(
                          '‹',
                          key: const ValueKey('image-studio-tab-prev'),
                          onTap: () {
                            setState(() => _tab = (_tab - 1 + 4) % 4);
                            _rebuildPreview();
                          },
                        ),
                        const SizedBox(width: 3),
                        _chip(
                          '›',
                          key: const ValueKey('image-studio-tab-next'),
                          onTap: () {
                            setState(() => _tab = (_tab + 1) % 4);
                            _rebuildPreview();
                          },
                        ),
                        const SizedBox(width: 5),
                        _chip(
                          '1. Cutout',
                          active: _tab == 0,
                          key: const ValueKey('image-studio-tab-cutout'),
                          onTap: () {
                            setState(() => _tab = 0);
                            _rebuildPreview();
                          },
                        ),
                        const SizedBox(width: 4),
                        _chip(
                          '2. Crop',
                          active: _tab == 1,
                          key: const ValueKey('image-studio-tab-crop'),
                          onTap: () {
                            setState(() => _tab = 1);
                            _rebuildPreview();
                          },
                        ),
                        const SizedBox(width: 4),
                        _chip(
                          '3. Color',
                          active: _tab == 2,
                          key: const ValueKey('image-studio-tab-color'),
                          onTap: () {
                            setState(() => _tab = 2);
                            _rebuildPreview();
                          },
                        ),
                        const SizedBox(width: 4),
                        _chip(
                          '4. BG & Shadow',
                          active: _tab == 3,
                          color: const Color(0xFFA855F7),
                          key: const ValueKey('image-studio-tab-bg'),
                          onTap: () {
                            setState(() => _tab = 3);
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

                            Offset cursorTip(Offset touch) =>
                                (_tab == 0 && _tool != _CutoutTool.pan)
                                ? Offset(
                                    touch.dx,
                                    (touch.dy - _cursorOffsetDp).clamp(
                                      0.0,
                                      boxH,
                                    ),
                                  )
                                : touch;

                            void applyTapTool(Offset tipLocal) {
                              final norm = toNorm(tipLocal);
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
                              if (_detectedSubjects.isNotEmpty &&
                                  _toggleSubjectAtNorm(norm)) {
                                return;
                              }
                              if (_tool == _CutoutTool.aiPoint) {
                                final pt = Offset(norm.dx * _w, norm.dy * _h);
                                setState(() {
                                  _aiPoints = [
                                    ..._aiPoints,
                                    SegmentPromptPoint(
                                      point: pt,
                                      label: _aiPointExcludeMode ? 0 : 1,
                                    ),
                                  ];
                                });
                                _runEdgeTamInteractiveSegment();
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
                              } else if (_tool == _CutoutTool.autoColor) {
                                _pushUndo();
                                setState(() {
                                  _rgba =
                                      StudioBitmapEngine.instantEraseFloodRgba(
                                        _rgba,
                                        _w,
                                        _h,
                                        (norm.dx * _w).floor(),
                                        (norm.dy * _h).floor(),
                                        tolerance: _tolerance,
                                        softEdge: true,
                                      );
                                  _aiStatus =
                                      'Auto Color erased (Sim ${_tolerance.round()})';
                                });
                                _rebuildPreview();
                              } else if (_tool == _CutoutTool.autoGlobalColor) {
                                _pushUndo();
                                setState(() {
                                  _rgba =
                                      StudioBitmapEngine.instantEraseSimilarColorRgba(
                                        _rgba,
                                        _w,
                                        _h,
                                        (norm.dx * _w).floor(),
                                        (norm.dy * _h).floor(),
                                        tolerance: _tolerance,
                                      );
                                  _aiStatus =
                                      'Global Color erased (Sim ${_tolerance.round()})';
                                });
                                _rebuildPreview();
                              }
                            }

                            return Listener(
                              key: const ValueKey('image-studio-canvas'),
                              behavior: HitTestBehavior.opaque,
                              onPointerDown: (e) {
                                _activePointers[e.pointer] = e.localPosition;
                                if (_activePointers.length == 2) {
                                  final pts = _activePointers.values.toList();
                                  _pinchStartDist = (pts[0] - pts[1]).distance
                                      .clamp(1.0, 4000.0);
                                  _pinchStartScale = _viewScale;
                                  _pinchStartMid = (pts[0] + pts[1]) / 2;
                                  _pinchStartViewOffset = _viewOffset;
                                  setState(() {
                                    _pointerLocal = null;
                                    _livePts = [];
                                  });
                                  return;
                                }
                                _pinchStartDist = null;
                                _pointerDownLocal = e.localPosition;
                                _lastPanLocal = e.localPosition;
                                _isDragging = false;
                                final tip = cursorTip(e.localPosition);
                                final norm = toNorm(tip);
                                setState(() {
                                  _pointerLocal = e.localPosition;
                                  if (_tab == 0 &&
                                      _tool == _CutoutTool.eyedropper) {
                                    _pickedColorArgb =
                                        StudioBitmapEngine.samplePixelArgb(
                                          _rgba,
                                          _w,
                                          _h,
                                          (norm.dx * _w).floor(),
                                          (norm.dy * _h).floor(),
                                        );
                                  } else if (_tab == 0 &&
                                      (_tool == _CutoutTool.lasso ||
                                          _tool == _CutoutTool.keepBrush ||
                                          _tool == _CutoutTool.magicBrush ||
                                          _tool == _CutoutTool.eraseAlpha ||
                                          _tool == _CutoutTool.restoreBrush ||
                                          _tool == _CutoutTool.inpaintErase ||
                                          _tool == _CutoutTool.aiBox)) {
                                    _pushUndo();
                                    _livePts = [norm];
                                    if (_tool == _CutoutTool.aiBox) {
                                      _aiBoxNorm = Rect.fromPoints(norm, norm);
                                    }
                                  }
                                });
                              },
                              onPointerMove: (e) {
                                _activePointers[e.pointer] = e.localPosition;
                                if (_activePointers.length >= 2 &&
                                    _pinchStartDist != null) {
                                  final pts = _activePointers.values.toList();
                                  final dist = (pts[0] - pts[1]).distance;
                                  final mid = (pts[0] + pts[1]) / 2;
                                  final nextScale =
                                      (_pinchStartScale *
                                              (dist / _pinchStartDist!))
                                          .clamp(1.0, 8.0);
                                  final maxX =
                                      boxW * (nextScale - 1) * 0.55 + 40;
                                  final maxY =
                                      boxH * (nextScale - 1) * 0.55 + 40;
                                  final midDelta = mid - _pinchStartMid;
                                  setState(() {
                                    _viewScale = nextScale;
                                    _viewOffset = nextScale <= 1.02
                                        ? Offset.zero
                                        : Offset(
                                            (_pinchStartViewOffset.dx +
                                                    midDelta.dx)
                                                .clamp(-maxX, maxX),
                                            (_pinchStartViewOffset.dy +
                                                    midDelta.dy)
                                                .clamp(-maxY, maxY),
                                          );
                                  });
                                  return;
                                }
                                final delta = e.localPosition - _lastPanLocal;
                                _lastPanLocal = e.localPosition;
                                final dist = (_pointerDownLocal == null)
                                    ? 0.0
                                    : (e.localPosition - _pointerDownLocal!)
                                          .distance;
                                if (dist >= 6.0) _isDragging = true;

                                if (_tool == _CutoutTool.pan) {
                                  final maxX =
                                      boxW * (_viewScale - 1) * 0.55 + 40;
                                  final maxY =
                                      boxH * (_viewScale - 1) * 0.55 + 40;
                                  setState(() {
                                    _viewOffset = Offset(
                                      (_viewOffset.dx + delta.dx).clamp(
                                        -maxX,
                                        maxX,
                                      ),
                                      (_viewOffset.dy + delta.dy).clamp(
                                        -maxY,
                                        maxY,
                                      ),
                                    );
                                    _pointerLocal = e.localPosition;
                                  });
                                  return;
                                }

                                final tip = cursorTip(e.localPosition);
                                final norm = toNorm(tip);
                                if (_tab == 0 && _showMaskOverlay) {
                                  if (_tool == _CutoutTool.eyedropper) {
                                    final c =
                                        StudioBitmapEngine.samplePixelArgb(
                                          _rgba,
                                          _w,
                                          _h,
                                          (norm.dx * _w).floor(),
                                          (norm.dy * _h).floor(),
                                        );
                                    setState(() {
                                      _pointerLocal = e.localPosition;
                                      _pickedColorArgb = c;
                                    });
                                  } else if (_tool == _CutoutTool.lasso ||
                                      _tool == _CutoutTool.keepBrush ||
                                      _tool == _CutoutTool.magicBrush ||
                                      _tool == _CutoutTool.eraseAlpha ||
                                      _tool == _CutoutTool.restoreBrush ||
                                      _tool == _CutoutTool.inpaintErase) {
                                    setState(() {
                                      _pointerLocal = e.localPosition;
                                      _livePts = [..._livePts, norm];
                                    });
                                  } else if (_tool == _CutoutTool.aiBox &&
                                      _livePts.isNotEmpty) {
                                    final anchor = _livePts.first;
                                    setState(() {
                                      _pointerLocal = e.localPosition;
                                      _aiBoxNorm = Rect.fromLTWH(
                                        math.min(anchor.dx, norm.dx),
                                        math.min(anchor.dy, norm.dy),
                                        (anchor.dx - norm.dx).abs(),
                                        (anchor.dy - norm.dy).abs(),
                                      );
                                    });
                                  } else {
                                    setState(
                                      () => _pointerLocal = e.localPosition,
                                    );
                                  }
                                } else if (_tab == 1) {
                                  final nd = Offset(
                                    delta.dx / math.max(1, dispW),
                                    delta.dy / math.max(1, dispH),
                                  );
                                  setState(() {
                                    _pointerLocal = e.localPosition;
                                    final nl = (_cropRect.left + nd.dx).clamp(
                                      0.0,
                                      1.0 - _cropRect.width,
                                    );
                                    final nt = (_cropRect.top + nd.dy).clamp(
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
                              onPointerUp: (e) {
                                _activePointers.remove(e.pointer);
                                if (_pinchStartDist != null) {
                                  if (_activePointers.isEmpty) {
                                    _pinchStartDist = null;
                                  }
                                  return;
                                }
                                final tip = cursorTip(e.localPosition);
                                final wasTap = !_isDragging;
                                final pts = List<Offset>.from(_livePts);
                                setState(() {
                                  _pointerLocal = null;
                                  _pointerDownLocal = null;
                                  _isDragging = false;
                                  _livePts = [];
                                });
                                if (_tab != 0) return;

                                final isTapOnlyTool =
                                    _tool == _CutoutTool.wand ||
                                    _tool == _CutoutTool.colorMatch ||
                                    _tool == _CutoutTool.autoColor ||
                                    _tool == _CutoutTool.autoGlobalColor ||
                                    _tool == _CutoutTool.aiPoint ||
                                    _tool == _CutoutTool.eyedropper;
                                if (isTapOnlyTool ||
                                    (wasTap &&
                                        _tool != _CutoutTool.magicBrush &&
                                        _tool != _CutoutTool.eraseAlpha &&
                                        _tool != _CutoutTool.restoreBrush &&
                                        _tool != _CutoutTool.keepBrush)) {
                                  applyTapTool(tip);
                                  return;
                                }
                                final strokePts = pts.isNotEmpty
                                    ? pts
                                    : <Offset>[toNorm(tip)];

                                if (_tool == _CutoutTool.aiBox) {
                                  if (_aiBoxNorm != null &&
                                      _aiBoxNorm!.width > 0.02 &&
                                      _aiBoxNorm!.height > 0.02) {
                                    _runEdgeTamInteractiveSegment();
                                  }
                                } else if (_tool == _CutoutTool.inpaintErase) {
                                  final pxPts = [
                                    for (final p in strokePts)
                                      Offset(p.dx * _w, p.dy * _h),
                                  ];
                                  setState(() {
                                    _inpaintStrokes = [
                                      ..._inpaintStrokes,
                                      InpaintStroke(
                                        pxPts,
                                        (_brushPx / _viewScale).clamp(
                                          4.0,
                                          96.0,
                                        ),
                                      ),
                                    ];
                                    _aiStatus =
                                        '${_inpaintStrokes.length} mask stroke(s) — tap Run Inpaint';
                                  });
                                } else if (_tool == _CutoutTool.lasso &&
                                    strokePts.length >= 3) {
                                  setState(() {
                                    _mask =
                                        StudioBitmapEngine.polygonSelectMask(
                                          _w,
                                          _h,
                                          strokePts,
                                          existingMask: _mask,
                                          add: !_wandSubtract,
                                        );
                                  });
                                  _rebuildPreview();
                                } else if (_tool == _CutoutTool.keepBrush) {
                                  var nextMask = _mask;
                                  for (var i = 0; i < strokePts.length; i++) {
                                    final prev = i > 0
                                        ? strokePts[i - 1]
                                        : strokePts[i];
                                    nextMask =
                                        StudioBitmapEngine.brushStrokeMask(
                                          nextMask,
                                          _w,
                                          _h,
                                          prev,
                                          strokePts[i],
                                          _brushPx / _viewScale,
                                          erase: _wandSubtract,
                                        );
                                  }
                                  setState(() => _mask = nextMask);
                                  _rebuildPreview();
                                } else if (_tool == _CutoutTool.magicBrush) {
                                  setState(() {
                                    _rgba =
                                        StudioBitmapEngine.magicEdgeBrushStroke(
                                          _rgba,
                                          _w,
                                          _h,
                                          strokePts,
                                          _brushPx / _viewScale,
                                          tolerance: _tolerance,
                                          strength: _brushStrength,
                                        );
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
                                          strokePts,
                                          _brushPx / _viewScale,
                                          erase:
                                              _tool == _CutoutTool.eraseAlpha,
                                          strength: _brushStrength,
                                        );
                                  });
                                  _rebuildPreview();
                                }
                              },
                              onPointerCancel: (e) {
                                _activePointers.remove(e.pointer);
                                if (_activePointers.isEmpty) {
                                  _pinchStartDist = null;
                                }
                                setState(() {
                                  _pointerLocal = null;
                                  _pointerDownLocal = null;
                                  _isDragging = false;
                                  _livePts = [];
                                });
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
                                  closeLasso: _tool == _CutoutTool.lasso,
                                  strokeColor:
                                      _tool == _CutoutTool.eraseAlpha ||
                                          _wandSubtract
                                      ? const Color(0xFFF43F5E)
                                      : _tool == _CutoutTool.restoreBrush
                                      ? const Color(0xFF22C55E)
                                      : _cursorColor,
                                  strokeWidth: _tool == _CutoutTool.lasso
                                      ? 2.2
                                      : (_brushPx * 0.45).clamp(2.5, 14.0),
                                  cropRect: _tab == 1 ? _cropRect : null,
                                  subjects: _tab == 0
                                      ? [
                                          for (final s in _detectedSubjects)
                                            (
                                              id: s.id,
                                              contour: s.contourPoints,
                                              center: s.centerNorm,
                                              kept: !_disabledSubjectIds
                                                  .contains(s.id),
                                            ),
                                        ]
                                      : const [],
                                  thumbPoint: _pointerLocal,
                                  cursorTip: _pointerLocal == null
                                      ? null
                                      : cursorTip(_pointerLocal!),
                                  cursorRadiusPx:
                                      (_tool == _CutoutTool.keepBrush ||
                                          _tool == _CutoutTool.magicBrush ||
                                          _tool == _CutoutTool.eraseAlpha ||
                                          _tool == _CutoutTool.restoreBrush ||
                                          _tool == _CutoutTool.inpaintErase)
                                      ? (_brushPx * 0.42 * _viewScale).clamp(
                                          6.0,
                                          34.0,
                                        )
                                      : 10.0,
                                  cursorColor: _cursorColor,
                                  loupeColor: _tool == _CutoutTool.eyedropper
                                      ? _pickedColorArgb
                                      : null,
                                  previewBgTop: _bgMode > 0
                                      ? Color(_bgColorTop)
                                      : null,
                                  previewBgBottom: _bgMode == 2
                                      ? Color(_bgColorBottom)
                                      : null,
                                  checkerMode: _checkerMode,
                                  aiPointsNorm: _tab == 0
                                      ? [
                                          for (final p in _aiPoints)
                                            (
                                              norm: Offset(
                                                p.point.dx / math.max(1, _w),
                                                p.point.dy / math.max(1, _h),
                                              ),
                                              label: p.label,
                                            ),
                                        ]
                                      : const [],
                                  aiBoxNorm: _tab == 0 ? _aiBoxNorm : null,
                                  inpaintStrokesNorm: _tab == 0
                                      ? [
                                          for (final st in _inpaintStrokes)
                                            [
                                              for (final p in st.points)
                                                Offset(
                                                  p.dx / math.max(1, _w),
                                                  p.dy / math.max(1, _h),
                                                ),
                                            ],
                                        ]
                                      : const [],
                                  gpuShader: _useGpuShader
                                      ? _photoShaderProgram
                                      : null,
                                  gpuExposure: _brightness,
                                  gpuContrast: _contrast,
                                  gpuSaturation: _saturation,
                                  gpuTemperature: _warmth,
                                  gpuVignette: _vignette,
                                  gpuGrain: _grain,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  SizedBox(
                    height: 26,
                    key: const ValueKey('image-studio-canvas-hud'),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _chip(
                            _checkerMode == 0
                                ? 'Check: Dark'
                                : _checkerMode == 1
                                ? 'Check: Light'
                                : _checkerMode == 2
                                ? 'BG: White'
                                : _checkerMode == 3
                                ? 'BG: Black'
                                : 'BG: Green',
                            active: _checkerMode != 0,
                            color: const Color(0xFF64748B),
                            key: const ValueKey('cutout-checker-toggle'),
                            onTap: () => setState(
                              () => _checkerMode = (_checkerMode + 1) % 5,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Listener(
                            key: const ValueKey('cutout-compare-hold-btn'),
                            onPointerDown: (_) {
                              setState(() => _comparingOriginal = true);
                              _rebuildPreview();
                            },
                            onPointerUp: (_) {
                              setState(() => _comparingOriginal = false);
                              _rebuildPreview();
                            },
                            onPointerCancel: (_) {
                              setState(() => _comparingOriginal = false);
                              _rebuildPreview();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 4.5,
                              ),
                              decoration: BoxDecoration(
                                color: _comparingOriginal
                                    ? const Color(
                                        0xFF22C55E,
                                      ).withValues(alpha: 0.34)
                                    : Colors.white.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _comparingOriginal
                                      ? const Color(0xFF22C55E)
                                      : Colors.white24,
                                ),
                              ),
                              child: Text(
                                _comparingOriginal
                                    ? 'Original ON'
                                    : 'Hold Compare',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.8,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.white12),
                            ),
                            child: Text(
                              'Undo:${_undo.length} · Redo:${_redo.length}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 9.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          _chip(
                            '? Guide',
                            color: const Color(0xFF38BDF8),
                            key: const ValueKey('cutout-help-guide-btn'),
                            onTap: _showEraserHowToDialog,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  SizedBox(
                    height: 186,
                    child: SingleChildScrollView(
                      child: _tab == 0
                          ? _buildCutoutControls()
                          : _tab == 1
                          ? _buildCropControls()
                          : _tab == 2
                          ? _buildColorControls()
                          : _buildBackdropShadowControls(),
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

  Future<void> _showEraserHowToDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xF0111827),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF7DD3FC)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Background Eraser · Quick Guide',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.of(ctx).pop(),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white70,
                        size: 18,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  '• Auto Color: Tap background once to erase connected matching shades instantly.\n'
                  '• Auto Global: Tap enclosed gaps (O, A, handles) to clear that color everywhere.\n'
                  '• Magic Brush: Drag along hair/edges — removes only target shade inside circle while protecting subject edges.\n'
                  '• Manual Erase & Repair: Clean fine spots or restore accidentally erased areas with live Undo/Redo.\n'
                  '• Cursor Gap (0–80dp): Moves the glowing crosshair above your thumb so fingers never cover the edge.\n'
                  '• Pinch with 2 fingers to Zoom (1x–8x) & Pan anytime. Hold Compare to inspect Original.\n'
                  '• Smooth Edge (0–5): Removes jagged pixels & white halos cleanly before Save/Apply.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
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
              'Auto Color',
              active: _tool == _CutoutTool.autoColor,
              color: const Color(0xFF10B981),
              key: const ValueKey('cutout-tool-auto-color'),
              onTap: () => setState(() => _tool = _CutoutTool.autoColor),
            ),
            _chip(
              'Auto Global',
              active: _tool == _CutoutTool.autoGlobalColor,
              color: const Color(0xFF14B8A6),
              key: const ValueKey('cutout-tool-auto-global'),
              onTap: () => setState(() => _tool = _CutoutTool.autoGlobalColor),
            ),
            _chip(
              'Magic Brush',
              active: _tool == _CutoutTool.magicBrush,
              color: const Color(0xFF06B6D4),
              key: const ValueKey('cutout-tool-magic-brush'),
              onTap: () => setState(() => _tool = _CutoutTool.magicBrush),
            ),
            _chip(
              'Manual Erase',
              active: _tool == _CutoutTool.eraseAlpha,
              color: const Color(0xFFEF4444),
              key: const ValueKey('cutout-tool-erase-alpha'),
              onTap: () => setState(() => _tool = _CutoutTool.eraseAlpha),
            ),
            _chip(
              'Repair',
              active: _tool == _CutoutTool.restoreBrush,
              color: const Color(0xFF22C55E),
              key: const ValueKey('cutout-tool-restore'),
              onTap: () => setState(() => _tool = _CutoutTool.restoreBrush),
            ),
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
              'AI Point',
              active: _tool == _CutoutTool.aiPoint,
              color: const Color(0xFF7C3AED),
              key: const ValueKey('cutout-tool-ai-point'),
              onTap: () => setState(() => _tool = _CutoutTool.aiPoint),
            ),
            _chip(
              'AI Box',
              active: _tool == _CutoutTool.aiBox,
              color: const Color(0xFF0EA5E9),
              key: const ValueKey('cutout-tool-ai-box'),
              onTap: () => setState(() => _tool = _CutoutTool.aiBox),
            ),
            _chip(
              'Inpaint Erase',
              active: _tool == _CutoutTool.inpaintErase,
              color: const Color(0xFFF59E0B),
              key: const ValueKey('cutout-tool-inpaint-erase'),
              onTap: () => setState(() => _tool = _CutoutTool.inpaintErase),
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
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _chip(
                _aiBusy ? 'AI Working...' : '✨ AI Remove BG',
                active: !_aiBusy,
                color: const Color(0xFF8B5CF6),
                key: const ValueKey('cutout-ai-remove-bg-btn'),
                onTap: _runAiRemoveBackground,
              ),
              const SizedBox(width: 5),
              _chip(
                'NativeCutout',
                active: !_aiBusy,
                color: const Color(0xFF0EA5E9),
                key: const ValueKey('cutout-native-cutout-btn'),
                onTap: _runNativeCutoutRemoveBg,
              ),
              const SizedBox(width: 5),
              _chip(
                '✨ AI Subjects',
                active: _detectedSubjects.isNotEmpty,
                color: const Color(0xFF06B6D4),
                key: const ValueKey('cutout-ai-split-subjects-btn'),
                onTap: _runAiSplitSubjects,
              ),
              const SizedBox(width: 5),
              _chip(
                'Defringe',
                color: const Color(0xFF10B981),
                key: const ValueKey('cutout-defringe-btn'),
                onTap: _runDefringeEdges,
              ),
              const SizedBox(width: 5),
              _chip(
                _showMaskOverlay ? 'Mask ON' : 'Mask OFF',
                active: _showMaskOverlay,
                color: const Color(0xFF0EA5E9),
                key: const ValueKey('cutout-show-mask-toggle'),
                onTap: () {
                  setState(() => _showMaskOverlay = !_showMaskOverlay);
                  _rebuildPreview();
                },
              ),
              const SizedBox(width: 5),
              _chip(
                'BG Replace',
                color: const Color(0xFFF59E0B),
                key: const ValueKey('cutout-bg-replace-btn'),
                onTap: () => setState(() => _tab = 3),
              ),
              const SizedBox(width: 5),
              _chip(
                'Fmt: ${_exportFormat.label}',
                active: _exportFormat != StudioExportFormat.png,
                color: const Color(0xFFEC4899),
                key: const ValueKey('cutout-export-format-chip'),
                onTap: () => setState(() => _exportFormat = _exportFormat.next),
              ),
              const SizedBox(width: 5),
              _chip(
                'Pro FX',
                color: const Color(0xFF6366F1),
                key: const ValueKey('cutout-open-pro-editor-btn'),
                onTap: _openProImageEditor,
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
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
        if (_tool == _CutoutTool.aiPoint || _tool == _CutoutTool.aiBox) ...[
          const SizedBox(height: 4),
          Wrap(
            spacing: 5,
            runSpacing: 4,
            children: [
              _chip(
                _aiPointExcludeMode ? '- Exclude Pt' : '+ Include Pt',
                active: true,
                color: _aiPointExcludeMode
                    ? const Color(0xFFEF4444)
                    : const Color(0xFF22C55E),
                onTap: () =>
                    setState(() => _aiPointExcludeMode = !_aiPointExcludeMode),
              ),
              _chip(
                _aiFillHoles ? 'Fill Holes ✓' : 'Fill Holes',
                active: _aiFillHoles,
                onTap: () => setState(() => _aiFillHoles = !_aiFillHoles),
              ),
              _chip(
                _aiRemoveIslands ? 'De-island ✓' : 'De-island',
                active: _aiRemoveIslands,
                onTap: () =>
                    setState(() => _aiRemoveIslands = !_aiRemoveIslands),
              ),
              _chip(
                'Segment (${_aiPoints.length})',
                key: const ValueKey('cutout-edgetam-run-btn'),
                active: true,
                color: const Color(0xFF7C3AED),
                onTap: _runEdgeTamInteractiveSegment,
              ),
              _chip(
                'Clear AI',
                color: const Color(0xFF64748B),
                onTap: () => setState(() {
                  _aiPoints = [];
                  _aiBoxNorm = null;
                }),
              ),
            ],
          ),
        ],
        if (_tool == _CutoutTool.inpaintErase ||
            _inpaintStrokes.isNotEmpty) ...[
          const SizedBox(height: 4),
          Wrap(
            spacing: 5,
            runSpacing: 4,
            children: [
              _chip(
                'Run Inpaint (${_inpaintStrokes.length})',
                key: const ValueKey('cutout-lama-inpaint-run-btn'),
                active: _inpaintStrokes.isNotEmpty,
                color: const Color(0xFFF59E0B),
                onTap: _runLaMaInpaintRepair,
              ),
              _chip(
                'LaMa ${_lama.modelInputSize}px',
                color: const Color(0xFF6366F1),
                onTap: () => setState(() => _lama.cycleQuality()),
              ),
              _chip(
                'Clear Erase',
                color: const Color(0xFF64748B),
                onTap: () => setState(() => _inpaintStrokes = []),
              ),
            ],
          ),
        ],
        if (_aiStatus != null) ...[
          const SizedBox(height: 4),
          Text(
            _aiStatus!,
            key: const ValueKey('cutout-ai-status-text'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF7DD3FC),
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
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
                _saving ? '...' : 'Checklist Export',
                active: true,
                color: const Color(0xFF0EA5E9),
                key: const ValueKey('cutout-batch-export-btn'),
                onTap: _showSubjectExportChecklist,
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
          80,
          (v) => setState(() => _brushPx = v),
          labelText: '${_brushPx.round()}px',
        ),
        _smallSlider(
          'Intensity',
          _brushStrength,
          0.1,
          1.0,
          (v) => setState(() => _brushStrength = v),
          labelText: '${(_brushStrength * 100).round()}%',
        ),
        _smallSlider(
          'Cursor Gap',
          _cursorOffsetDp,
          0,
          80,
          (v) => setState(() => _cursorOffsetDp = v),
          labelText: '${_cursorOffsetDp.round()}dp',
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Row(
            children: [
              const SizedBox(
                width: 64,
                child: Text(
                  'Pointer',
                  style: TextStyle(color: Colors.white70, fontSize: 9.5),
                ),
              ),
              for (final c in const [
                Color(0xFF00F0FF),
                Color(0xFF22C55E),
                Color(0xFFF43F5E),
                Color(0xFFFACC15),
                Colors.white,
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: InkWell(
                    onTap: () => setState(() => _cursorColor = c),
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _cursorColor == c
                              ? Colors.white
                              : Colors.white30,
                          width: _cursorColor == c ? 2.2 : 1.0,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 4, top: 2),
          child: Row(
            children: [
              const SizedBox(
                width: 64,
                child: Text(
                  'Smooth',
                  style: TextStyle(
                    color: Color(0xFF7DD3FC),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              for (var lv = 0; lv <= 5; lv++)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: _chip(
                    '$lv',
                    active: _smoothLevel == lv,
                    color: const Color(0xFF06B6D4),
                    key: ValueKey('cutout-smooth-edge-$lv'),
                    onTap: () {
                      setState(() => _smoothLevel = lv);
                      _rebuildPreview();
                    },
                  ),
                ),
            ],
          ),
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

  Widget _buildBackdropShadowControls() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            _chip(
              'Transparent',
              active: _bgMode == 0,
              onTap: () => setState(() => _bgMode = 0),
            ),
            _chip(
              'Solid BG',
              active: _bgMode == 1,
              color: const Color(0xFF0EA5E9),
              onTap: () => setState(() => _bgMode = 1),
            ),
            _chip(
              'Gradient BG',
              active: _bgMode == 2,
              color: const Color(0xFFA855F7),
              onTap: () => setState(() => _bgMode = 2),
            ),
            _chip(
              _shadowEnabled ? '✓ Drop Shadow' : 'Drop Shadow',
              active: _shadowEnabled,
              color: const Color(0xFF22C55E),
              key: const ValueKey('bg-shadow-toggle-btn'),
              onTap: () => setState(() => _shadowEnabled = !_shadowEnabled),
            ),
            if (_extractedPalette != null)
              _chip(
                'Use Extracted',
                color: const Color(0xFFEC4899),
                onTap: () => setState(() {
                  _bgMode = 2;
                  _bgColorTop = _extractedPalette!.topColor;
                  _bgColorBottom = _extractedPalette!.bottomColor;
                }),
              ),
          ],
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 5,
          runSpacing: 4,
          children: [
            for (final c in const [
              0xFF243B4D,
              0xFFFACC15,
              0xFF030A2B,
              0xFFEC4899,
              0xFFEAF1FA,
              0xFF2563EB,
              0xFF0D9488,
              0xFFFFFFFF,
            ])
              InkWell(
                onTap: () => setState(() {
                  if (_bgMode == 0) _bgMode = 1;
                  _bgColorTop = c;
                }),
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: Color(c),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: _bgColorTop == c ? Colors.white : Colors.white30,
                      width: _bgColorTop == c ? 2 : 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        _smallSlider(
          'Shadow DX',
          _shadowDx,
          -24,
          24,
          (v) => setState(() => _shadowDx = v),
          labelText: '${_shadowDx.round()}px',
        ),
        _smallSlider(
          'Shadow DY',
          _shadowDy,
          -24,
          24,
          (v) => setState(() => _shadowDy = v),
          labelText: '${_shadowDy.round()}px',
        ),
        _smallSlider(
          'Blur',
          _shadowBlur,
          0,
          12,
          (v) => setState(() => _shadowBlur = v),
          labelText: '${_shadowBlur.round()}px',
        ),
        _smallSlider(
          'Opacity',
          _shadowOpacity,
          0.0,
          1.0,
          (v) => setState(() => _shadowOpacity = v),
          labelText: '${(_shadowOpacity * 100).round()}%',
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
            _chip(
              _useGpuShader ? 'GLSL GPU ✓' : 'GLSL GPU',
              key: const ValueKey('color-glsl-shader-toggle'),
              active: _useGpuShader,
              color: const Color(0xFF8B5CF6),
              onTap: () => setState(() => _useGpuShader = !_useGpuShader),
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
        _smallSlider('Vignette', _vignette, 0.0, 1.0, (v) {
          setState(() {
            _vignette = v;
            if (v > 0) _useGpuShader = true;
          });
        }, labelText: '${(_vignette * 100).round()}%'),
        _smallSlider('Film Grain', _grain, 0.0, 0.25, (v) {
          setState(() {
            _grain = v;
            if (v > 0) _useGpuShader = true;
          });
        }, labelText: '${(_grain * 400).round()}%'),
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
    this.closeLasso = false,
    this.subjects = const [],
    this.thumbPoint,
    this.cursorTip,
    this.cursorRadiusPx = 12,
    this.cursorColor = const Color(0xFF00F0FF),
    this.loupeColor,
    this.previewBgTop,
    this.previewBgBottom,
    this.checkerMode = 0,
    this.aiPointsNorm = const [],
    this.aiBoxNorm,
    this.inpaintStrokesNorm = const [],
    this.gpuShader,
    this.gpuExposure = 0.0,
    this.gpuContrast = 1.0,
    this.gpuSaturation = 1.0,
    this.gpuTemperature = 0.0,
    this.gpuVignette = 0.0,
    this.gpuGrain = 0.0,
  });

  final ui.Image? image;
  final Rect imageRect;
  final List<Offset> lassoPoints;
  final bool closeLasso;
  final Color strokeColor;
  final double strokeWidth;
  final Rect? cropRect;
  final List<({int id, List<Offset> contour, Offset center, bool kept})>
  subjects;
  final Offset? thumbPoint;
  final Offset? cursorTip;
  final double cursorRadiusPx;
  final Color cursorColor;
  final int? loupeColor;
  final Color? previewBgTop;
  final Color? previewBgBottom;
  final int checkerMode;
  final List<({Offset norm, int label})> aiPointsNorm;
  final Rect? aiBoxNorm;
  final List<List<Offset>> inpaintStrokesNorm;
  final ui.FragmentProgram? gpuShader;
  final double gpuExposure;
  final double gpuContrast;
  final double gpuSaturation;
  final double gpuTemperature;
  final double gpuVignette;
  final double gpuGrain;

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 10.0;
    canvas.save();
    canvas.clipRect(imageRect);
    if (previewBgTop != null) {
      canvas.drawRect(
        imageRect,
        Paint()
          ..shader = LinearGradient(
            colors: [previewBgTop!, previewBgBottom ?? previewBgTop!],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(imageRect),
      );
    } else if (checkerMode == 2) {
      canvas.drawRect(imageRect, Paint()..color = Colors.white);
    } else if (checkerMode == 3) {
      canvas.drawRect(imageRect, Paint()..color = const Color(0xFF090D16));
    } else if (checkerMode == 4) {
      canvas.drawRect(imageRect, Paint()..color = const Color(0xFF059669));
    } else {
      final cLight = Paint()
        ..color = checkerMode == 1
            ? const Color(0xFFFFFFFF)
            : const Color(0xFF334155);
      final cDark = Paint()
        ..color = checkerMode == 1
            ? const Color(0xFFDCE3EC)
            : const Color(0xFF1E293B);
      canvas.drawRect(imageRect, cDark);
      for (var y = imageRect.top; y < imageRect.bottom; y += cell * 2) {
        for (var x = imageRect.left; x < imageRect.right; x += cell * 2) {
          canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), cLight);
          canvas.drawRect(
            Rect.fromLTWH(x + cell, y + cell, cell, cell),
            cLight,
          );
        }
      }
    }
    if (image != null) {
      if (gpuShader != null) {
        final shader = gpuShader!.fragmentShader()
          ..setFloat(0, math.max(1.0, imageRect.width))
          ..setFloat(1, math.max(1.0, imageRect.height))
          ..setFloat(2, gpuExposure)
          ..setFloat(3, gpuContrast)
          ..setFloat(4, gpuSaturation)
          ..setFloat(5, gpuTemperature)
          ..setFloat(6, gpuVignette)
          ..setFloat(7, gpuGrain)
          ..setImageSampler(0, image!);
        canvas.save();
        canvas.translate(imageRect.left, imageRect.top);
        canvas.drawRect(Offset.zero & imageRect.size, Paint()..shader = shader);
        canvas.restore();
      } else {
        paintImage(
          canvas: canvas,
          rect: imageRect,
          image: image!,
          fit: BoxFit.fill,
          filterQuality: FilterQuality.medium,
        );
      }
    }
    canvas.restore();

    if (aiBoxNorm != null) {
      final bx = Rect.fromLTWH(
        imageRect.left + aiBoxNorm!.left * imageRect.width,
        imageRect.top + aiBoxNorm!.top * imageRect.height,
        aiBoxNorm!.width * imageRect.width,
        aiBoxNorm!.height * imageRect.height,
      );
      canvas.drawRect(
        bx,
        Paint()
          ..color = const Color(0xFF38BDF8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    for (final pt in aiPointsNorm) {
      final pos = Offset(
        imageRect.left + pt.norm.dx * imageRect.width,
        imageRect.top + pt.norm.dy * imageRect.height,
      );
      final c = pt.label == 1
          ? const Color(0xFF22C55E)
          : const Color(0xFFEF4444);
      canvas.drawCircle(pos, 5.5, Paint()..color = c);
      canvas.drawCircle(
        pos,
        5.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    if (inpaintStrokesNorm.isNotEmpty) {
      final inpPaint = Paint()
        ..color = const Color(0x99F59E0B)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 12.0;
      for (final st in inpaintStrokesNorm) {
        if (st.isEmpty) continue;
        final path = Path();
        for (var i = 0; i < st.length; i++) {
          final p = Offset(
            imageRect.left + st[i].dx * imageRect.width,
            imageRect.top + st[i].dy * imageRect.height,
          );
          if (i == 0) {
            path.moveTo(p.dx, p.dy);
          } else {
            path.lineTo(p.dx, p.dy);
          }
        }
        canvas.drawPath(path, inpPaint);
      }
    }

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
      if (closeLasso && lassoPoints.length >= 3) path.close();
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

    // Draw non-overlapping pixel silhouette contours + crisp numbered badges (#1, #2, ...)
    for (final s in subjects) {
      final c = s.kept ? const Color(0xFF14B8A6) : const Color(0xFFF43F5E);
      final dotPaint = Paint()..color = c;
      for (final p in s.contour) {
        final pt = Offset(
          imageRect.left + p.dx * imageRect.width,
          imageRect.top + p.dy * imageRect.height,
        );
        canvas.drawCircle(pt, 1.35, dotPaint);
      }
      final badgePos = Offset(
        imageRect.left + s.center.dx * imageRect.width,
        imageRect.top + s.center.dy * imageRect.height,
      );
      canvas.drawCircle(
        badgePos,
        9.5,
        Paint()..color = c.withValues(alpha: 0.92),
      );
      canvas.drawCircle(
        badgePos,
        9.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '${s.id}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9.0,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(badgePos.dx - tp.width / 2, badgePos.dy - tp.height / 2),
      );
    }

    // Floating thumb-offset virtual cursor ("mouse pointer") + optional Pipette loupe
    if (cursorTip != null && thumbPoint != null) {
      if ((thumbPoint! - cursorTip!).distance > 3) {
        canvas.drawLine(
          thumbPoint!,
          cursorTip!,
          Paint()
            ..color = cursorColor.withValues(alpha: 0.72)
            ..strokeWidth = 1.4,
        );
        // Red thumb anchor dot clearly indicates finger placement below tip.
        canvas.drawCircle(
          thumbPoint!,
          5.0,
          Paint()..color = const Color(0xFFEF4444),
        );
        canvas.drawCircle(
          thumbPoint!,
          5.0,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }
      canvas.drawCircle(
        cursorTip!,
        cursorRadiusPx,
        Paint()
          ..color = cursorColor.withValues(alpha: 0.14)
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        cursorTip!,
        cursorRadiusPx,
        Paint()
          ..color = cursorColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      // Precision target crosshair inside reticle
      const arm = 5.0;
      final crossPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.92)
        ..strokeWidth = 1.3;
      canvas.drawLine(
        Offset(cursorTip!.dx - arm, cursorTip!.dy),
        Offset(cursorTip!.dx + arm, cursorTip!.dy),
        crossPaint,
      );
      canvas.drawLine(
        Offset(cursorTip!.dx, cursorTip!.dy - arm),
        Offset(cursorTip!.dx, cursorTip!.dy + arm),
        crossPaint,
      );
      canvas.drawCircle(
        cursorTip!,
        2.0,
        Paint()..color = const Color(0xFFEF4444),
      );
      if (loupeColor != null) {
        final loupe = Offset(cursorTip!.dx + 28, cursorTip!.dy - 24);
        canvas.drawCircle(loupe, 15, Paint()..color = Color(loupeColor!));
        canvas.drawCircle(
          loupe,
          15,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        final hex = ExtractedGradientPalette.hexOf(loupeColor!);
        final tp = TextPainter(
          text: TextSpan(
            text: hex,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              shadows: [Shadow(color: Colors.black, blurRadius: 3)],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(loupe.dx - tp.width / 2, loupe.dy + 17));
      }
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
      oldDelegate.subjects != subjects ||
      oldDelegate.thumbPoint != thumbPoint ||
      oldDelegate.cursorTip != cursorTip ||
      oldDelegate.cursorRadiusPx != cursorRadiusPx ||
      oldDelegate.cursorColor != cursorColor ||
      oldDelegate.loupeColor != loupeColor ||
      oldDelegate.checkerMode != checkerMode ||
      oldDelegate.previewBgTop != previewBgTop ||
      oldDelegate.previewBgBottom != previewBgBottom ||
      oldDelegate.aiPointsNorm != aiPointsNorm ||
      oldDelegate.aiBoxNorm != aiBoxNorm ||
      oldDelegate.inpaintStrokesNorm != inpaintStrokesNorm ||
      oldDelegate.gpuShader != gpuShader ||
      oldDelegate.gpuExposure != gpuExposure ||
      oldDelegate.gpuContrast != gpuContrast ||
      oldDelegate.gpuSaturation != gpuSaturation ||
      oldDelegate.gpuTemperature != gpuTemperature ||
      oldDelegate.gpuVignette != gpuVignette ||
      oldDelegate.gpuGrain != gpuGrain;
}
