import 'dart:typed_data';

import 'package:flutter/services.dart';

/// Individual subject mask returned by on-device Google ML Kit Subject
/// Segmentation (`play-services-mlkit-subject-segmentation`).
class MlKitSubjectSlice {
  const MlKitSubjectSlice({
    required this.startX,
    required this.startY,
    required this.width,
    required this.height,
    required this.mask,
  });

  final int startX;
  final int startY;
  final int width;
  final int height;
  final Uint8List mask;
}

/// Wrapper for the native `bad_gym/mlkit_segment` MethodChannel backed by
/// Google Play Services ML Kit Subject Segmentation (~200 KB APK overhead).
/// Gracefully returns `null` when unavailable (e.g., headless tests or devices
/// still downloading the Play Services model), letting PhotoLab fall back to
/// its pure-Dart multi-seed CV engine seamlessly.
class MlKitSubjectSegmenter {
  static const MethodChannel _channel = MethodChannel('bad_gym/mlkit_segment');

  static String? lastError;

  static Future<Uint8List?> segmentForeground(
    Uint8List pngOrJpgBytes, {
    required int targetWidth,
    required int targetHeight,
  }) async {
    lastError = null;
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'segmentForeground',
        {'bytes': pngOrJpgBytes},
      );
      if (res == null) return null;
      final w = (res['width'] as num?)?.toInt() ?? 0;
      final h = (res['height'] as num?)?.toInt() ?? 0;
      final raw = res['mask'];
      if (raw is! Uint8List || w <= 0 || h <= 0) return null;
      if (w == targetWidth && h == targetHeight) {
        return Uint8List.fromList(raw);
      }
      return _resampleGrayMask(raw, w, h, targetWidth, targetHeight);
    } on MissingPluginException {
      lastError = 'ML Kit native plugin unavailable (using Smart CV fallback)';
      return null;
    } on PlatformException catch (e) {
      lastError = e.message ?? e.code;
      return null;
    } catch (e) {
      lastError = e.toString();
      return null;
    }
  }

  static Future<List<MlKitSubjectSlice>?> segmentMultipleSubjects(
    Uint8List pngOrJpgBytes,
  ) async {
    lastError = null;
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'segmentMultipleSubjects',
        {'bytes': pngOrJpgBytes},
      );
      if (res == null) return null;
      final rawList = res['subjects'];
      if (rawList is! List) return null;
      final out = <MlKitSubjectSlice>[];
      for (final item in rawList) {
        if (item is! Map) continue;
        final mask = item['mask'];
        if (mask is! Uint8List) continue;
        final sx = (item['startX'] as num?)?.toInt() ?? 0;
        final sy = (item['startY'] as num?)?.toInt() ?? 0;
        final sw = (item['width'] as num?)?.toInt() ?? 0;
        final sh = (item['height'] as num?)?.toInt() ?? 0;
        if (sw <= 0 || sh <= 0 || mask.length < sw * sh) continue;
        out.add(
          MlKitSubjectSlice(
            startX: sx,
            startY: sy,
            width: sw,
            height: sh,
            mask: Uint8List.fromList(mask),
          ),
        );
      }
      return out;
    } on MissingPluginException {
      lastError = 'ML Kit native plugin unavailable (using Smart CV fallback)';
      return null;
    } on PlatformException catch (e) {
      lastError = e.message ?? e.code;
      return null;
    } catch (e) {
      lastError = e.toString();
      return null;
    }
  }

  /// Color-decontamination edge defringe: removes white or colored background
  /// halo fringes around semi-transparent hair/bottle edges by pulling RGB from
  /// the nearest opaque interior foreground pixel.
  static Uint8List defringeCutoutEdges(
    Uint8List rgba,
    int w,
    int h, {
    int radius = 3,
  }) {
    final total = w * h;
    if (w <= 0 || h <= 0 || rgba.length < total * 4) return rgba;
    final out = Uint8List.fromList(rgba);
    final r = radius.clamp(1, 5);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final idx = (y * w + x) * 4;
        final a = rgba[idx + 3];
        if (a == 0 || a >= 238) continue;
        var sumR = 0;
        var sumG = 0;
        var sumB = 0;
        var sumW = 0;
        for (var dy = -r; dy <= r; dy++) {
          final ny = y + dy;
          if (ny < 0 || ny >= h) continue;
          for (var dx = -r; dx <= r; dx++) {
            final nx = x + dx;
            if (nx < 0 || nx >= w) continue;
            final nIdx = (ny * w + nx) * 4;
            final na = rgba[nIdx + 3];
            if (na < 240) continue;
            final wt = (r + 1) - (dx.abs() > dy.abs() ? dx.abs() : dy.abs());
            sumR += rgba[nIdx] * wt;
            sumG += rgba[nIdx + 1] * wt;
            sumB += rgba[nIdx + 2] * wt;
            sumW += wt;
          }
        }
        if (sumW > 0) {
          out[idx] = (sumR / sumW).round().clamp(0, 255);
          out[idx + 1] = (sumG / sumW).round().clamp(0, 255);
          out[idx + 2] = (sumB / sumW).round().clamp(0, 255);
        }
      }
    }
    return out;
  }

  /// Bilinear mask resample when native bitmap dimensions differ from editor buffer.
  static Uint8List _resampleGrayMask(
    Uint8List src,
    int sw,
    int sh,
    int dw,
    int dh,
  ) {
    final dst = Uint8List(dw * dh);
    for (var y = 0; y < dh; y++) {
      final sy = ((y / dh) * sh).floor().clamp(0, sh - 1);
      final sRow = sy * sw;
      final dRow = y * dw;
      for (var x = 0; x < dw; x++) {
        final sx = ((x / dw) * sw).floor().clamp(0, sw - 1);
        dst[dRow + x] = src[sRow + sx];
      }
    }
    return dst;
  }
}
