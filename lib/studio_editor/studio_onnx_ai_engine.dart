import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_litert/flutter_litert.dart' as litert;
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';
import 'package:http/http.dart' as http;
import 'package:native_cutout/native_cutout.dart';
import 'package:path_provider/path_provider.dart';

/// Persistent local model slots managed by BAD GYM Studio so multi-hundred-MB
/// neural models (`LaMa` ~208 MB, `EdgeTAM` SAM2 ONNX, `LiteRT` `.tflite`)
/// stay out of Git/APK bloat, survive APK updates inside
/// `/sdcard/Download/BADGYM_ASSETS_INBOX/models/`, and can be downloaded or
/// dropped into Phone Storage at any time.
class StudioAiModelSpec {
  const StudioAiModelSpec({
    required this.id,
    required this.title,
    required this.fileName,
    required this.defaultUrl,
    required this.approxSizeLabel,
    required this.runtimeKind,
    required this.license,
  });

  final String id;
  final String title;
  final String fileName;
  final String defaultUrl;
  final String approxSizeLabel;
  final String runtimeKind;
  final String license;
}

const List<StudioAiModelSpec> kStudioAiModels = <StudioAiModelSpec>[
  StudioAiModelSpec(
    id: 'lama_inpaint',
    title: 'LaMa Object & Watermark Inpaint (ONNX FP32)',
    fileName: 'lama_fp32.onnx',
    defaultUrl:
        'https://huggingface.co/Carve/LaMa-ONNX/resolve/main/lama_fp32.onnx',
    approxSizeLabel: '~208 MB',
    runtimeKind: 'ONNX Runtime',
    license: 'MIT / Apache-2.0',
  ),
  StudioAiModelSpec(
    id: 'edgetam_encoder',
    title: 'EdgeTAM SAM2 Vision Encoder (ONNX)',
    fileName: 'edgetam_encoder.onnx',
    defaultUrl:
        'https://huggingface.co/IoT-gamer/EdgeTAM-ONNX/resolve/main/edgetam_encoder.onnx',
    approxSizeLabel: '~28 MB',
    runtimeKind: 'ONNX Runtime',
    license: 'Apache-2.0 / MIT',
  ),
  StudioAiModelSpec(
    id: 'edgetam_decoder',
    title: 'EdgeTAM SAM2 Prompt Decoder (ONNX)',
    fileName: 'edgetam_decoder.onnx',
    defaultUrl:
        'https://huggingface.co/IoT-gamer/EdgeTAM-ONNX/resolve/main/edgetam_decoder.onnx',
    approxSizeLabel: '~16 MB',
    runtimeKind: 'ONNX Runtime',
    license: 'Apache-2.0 / MIT',
  ),
  StudioAiModelSpec(
    id: 'litert_enhance',
    title: 'LiteRT Enhancer / Super-Res (.tflite)',
    fileName: 'litert_enhance.tflite',
    defaultUrl: '',
    approxSizeLabel: 'Custom .tflite',
    runtimeKind: 'Google LiteRT',
    license: 'Apache-2.0',
  ),
];

/// Manages local discovery, streaming HTTP download, verification, and deletion
/// for ONNX & LiteRT models in both `/sdcard/Download/BADGYM_ASSETS_INBOX/models/`
/// and the app's private documents folder.
class StudioLocalModelManager {
  StudioLocalModelManager._();

  static const String sharedVaultModelsDir =
      '/sdcard/Download/BADGYM_ASSETS_INBOX/models';

  static Future<Directory> _preferredModelsDir() async {
    try {
      final vaultDir = Directory(sharedVaultModelsDir);
      if (await vaultDir.exists()) return vaultDir;
      await vaultDir.create(recursive: true);
      if (await vaultDir.exists()) return vaultDir;
    } catch (_) {}
    final docs = await getApplicationDocumentsDirectory();
    final fallback = Directory('${docs.path}/studio_models');
    if (!await fallback.exists()) {
      await fallback.create(recursive: true);
    }
    return fallback;
  }

  /// Resolves an installed local path for [fileName] if non-empty.
  static Future<File?> findInstalledModel(String fileName) async {
    final candidates = <String>[
      '$sharedVaultModelsDir/$fileName',
      '/sdcard/Download/BADGYM_ASSETS_INBOX/$fileName',
    ];
    try {
      final docs = await getApplicationDocumentsDirectory();
      candidates.add('${docs.path}/studio_models/$fileName');
      candidates.add('${docs.path}/$fileName');
    } catch (_) {}
    for (final p in candidates) {
      try {
        final f = File(p);
        if (await f.exists() && await f.length() > 1024) {
          return f;
        }
      } catch (_) {}
    }
    return null;
  }

  static Future<Map<String, ({File? file, int bytes})>> scanAll() async {
    final out = <String, ({File? file, int bytes})>{};
    for (final spec in kStudioAiModels) {
      final f = await findInstalledModel(spec.fileName);
      var bytes = 0;
      if (f != null) {
        try {
          bytes = await f.length();
        } catch (_) {}
      }
      out[spec.id] = (file: f, bytes: bytes);
    }
    return out;
  }

  static Future<File> downloadModel(
    StudioAiModelSpec spec, {
    String? customUrl,
    void Function(int receivedBytes, int totalBytes)? onProgress,
  }) async {
    final url = (customUrl != null && customUrl.trim().isNotEmpty)
        ? customUrl.trim()
        : spec.defaultUrl;
    if (url.isEmpty) {
      throw StateError('No download URL provided for ${spec.fileName}.');
    }
    final dir = await _preferredModelsDir();
    final tmpFile = File('${dir.path}/${spec.fileName}.part');
    final finalFile = File('${dir.path}/${spec.fileName}');

    final client = http.Client();
    IOSink? sink;
    try {
      final req = http.Request('GET', Uri.parse(url));
      final res = await client.send(req);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException(
          'HTTP ${res.statusCode} downloading ${spec.fileName}',
        );
      }
      final total = res.contentLength ?? 0;
      var received = 0;
      sink = tmpFile.openWrite();
      await for (final chunk in res.stream) {
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(received, total);
      }
      await sink.flush();
      await sink.close();
      sink = null;
      if (await finalFile.exists()) {
        await finalFile.delete();
      }
      return await tmpFile.rename(finalFile.path);
    } catch (_) {
      await sink?.close();
      if (await tmpFile.exists()) {
        await tmpFile.delete();
      }
      rethrow;
    } finally {
      client.close();
    }
  }

  static Future<void> deleteModel(StudioAiModelSpec spec) async {
    final f = await findInstalledModel(spec.fileName);
    if (f != null && await f.exists()) {
      await f.delete();
    }
  }

  /// Probes a `.tflite` model with `google-ai-edge/flutter_litert`.
  static Future<String> probeLiteRtModel(File modelFile) async {
    try {
      final interpreter = litert.Interpreter.fromFile(modelFile);
      final inputs = interpreter.getInputTensors();
      final outputs = interpreter.getOutputTensors();
      final summary =
          'LiteRT v${litert.Interpreter.version}: in=${inputs.map((t) => t.shape).toList()} out=${outputs.map((t) => t.shape).toList()}';
      interpreter.close();
      return summary;
    } catch (e) {
      return 'LiteRT check failed: $e';
    }
  }
}

/// Wrapper for **`xcc3641/flutter_native_cutout`** (`native_cutout: ^0.5.0`, MIT)
/// using Android Google ML Kit Subject Segmentation & iOS Apple Vision.
class NativeCutoutBridge {
  NativeCutoutBridge._();

  static String? lastError;

  static Future<bool> isAvailable() async {
    try {
      return await NativeCutout.isModelAvailable();
    } catch (_) {
      return false;
    }
  }

  static Future<bool> ensureDownloaded() async {
    try {
      if (await NativeCutout.isModelAvailable()) return true;
      return await NativeCutout.downloadModel();
    } on MissingPluginException {
      lastError = 'NativeCutout plugin unavailable in test shell';
      return false;
    } catch (e) {
      lastError = e.toString();
      return false;
    }
  }

  static Future<Uint8List?> removeBackgroundPng(
    Uint8List sourcePngBytes, {
    bool cropToSubject = false,
  }) async {
    lastError = null;
    File? tempInput;
    try {
      final dir = await getTemporaryDirectory();
      tempInput = File(
        '${dir.path}/badgym_nc_${DateTime.now().microsecondsSinceEpoch}.png',
      );
      await tempInput.writeAsBytes(sourcePngBytes, flush: true);
      final ready = await ensureDownloaded();
      if (!ready && lastError != null) return null;
      final res = await NativeCutout.removeBackground(
        tempInput.path,
        options: CutoutOptions(
          cropToSubject: cropToSubject,
          writeToCache: false,
        ),
      );
      switch (res) {
        case CutoutBytesSuccess(:final pngBytes):
          return pngBytes;
        case CutoutFileSuccess(:final path):
          final f = File(path);
          if (await f.exists()) return await f.readAsBytes();
          return null;
        case CutoutFailure(:final message):
          lastError = message;
          return null;
      }
    } on MissingPluginException {
      lastError = 'NativeCutout plugin unavailable';
      return null;
    } catch (e) {
      lastError = e.toString();
      return null;
    } finally {
      try {
        if (tempInput != null && await tempInput.exists()) {
          await tempInput.delete();
        }
      } catch (_) {}
    }
  }
}

/// Prompt point for EdgeTAM (`label == 1` include, `label == 0` exclude).
@immutable
class SegmentPromptPoint {
  const SegmentPromptPoint({required this.point, required this.label});

  final Offset point; // In image pixel coordinates
  final int label;
}

/// Adapted from `IoT-gamer/flutter_segment_anything_app` (MIT) onto
/// unified `flutter_onnxruntime: ^1.10.0`.
///
/// Uses real on-device `edgetam_encoder.onnx` + `edgetam_decoder.onnx` when
/// available in [StudioLocalModelManager], and seamlessly falls back to a
/// pure-Dart interactive seed + exclusion + box region extractor when offline
/// or before ONNX weights are downloaded.
class EdgeTamInteractiveSegmenter {
  static const int modelInputSize = 1024;
  static const List<double> _mean = [0.485, 0.456, 0.406];
  static const List<double> _std = [0.229, 0.224, 0.225];

  OrtSession? _encoder;
  OrtSession? _decoder;
  OrtValue? _imageEmbed;
  OrtValue? _highRes0;
  OrtValue? _highRes1;
  OrtValue? _emptyMask;
  OrtValue? _noMaskFlag;

  String? _encodedKey;
  bool get hasOnnxModels => _encoder != null && _decoder != null;

  Future<bool> initIfModelsExist() async {
    if (hasOnnxModels) return true;
    final encFile = await StudioLocalModelManager.findInstalledModel(
      'edgetam_encoder.onnx',
    );
    final decFile = await StudioLocalModelManager.findInstalledModel(
      'edgetam_decoder.onnx',
    );
    if (encFile == null || decFile == null) return false;
    try {
      final ort = OnnxRuntime();
      final opts = OrtSessionOptions(
        intraOpNumThreads: 2,
        providers: const [OrtProvider.XNNPACK, OrtProvider.CPU],
      );
      _encoder = await ort.createSession(encFile.path, options: opts);
      _decoder = await ort.createSession(decFile.path, options: opts);
      _emptyMask = await OrtValue.fromList(
        Float32List(1 * 1 * 256 * 256),
        const [1, 1, 256, 256],
      );
      _noMaskFlag = await OrtValue.fromList(Float32List.fromList([0.0]), const [
        1,
      ]);
      return true;
    } catch (_) {
      await dispose();
      return false;
    }
  }

  Future<void> _clearImageCache() async {
    await _imageEmbed?.dispose();
    await _highRes0?.dispose();
    await _highRes1?.dispose();
    _imageEmbed = null;
    _highRes0 = null;
    _highRes1 = null;
    _encodedKey = null;
  }

  Future<bool> ensureEncoded(
    Uint8List rgba,
    int width,
    int height,
    String imageCacheKey,
  ) async {
    if (!await initIfModelsExist()) return false;
    if (_encodedKey == imageCacheKey && _imageEmbed != null) return true;
    await _clearImageCache();

    final tensorList = await Isolate.run(
      () => _preprocessEdgeTam1024(rgba, width, height),
    );
    final imgVal = await OrtValue.fromList(tensorList, const [
      1,
      3,
      modelInputSize,
      modelInputSize,
    ]);
    try {
      final outs = await _encoder!.run({'image': imgVal});
      _imageEmbed = outs['image_embed'];
      _highRes0 = outs['high_res_feats_0'];
      _highRes1 = outs['high_res_feats_1'];
      _encodedKey = imageCacheKey;
      return _imageEmbed != null;
    } finally {
      await imgVal.dispose();
    }
  }

  /// Predicts a binary `0/255` alpha mask of length `width * height`.
  /// Uses ONNX EdgeTAM when installed, otherwise runs an instant interactive
  /// Smart-CV regional segmentation driven by the exact user points & box.
  Future<({Uint8List mask, bool usedOnnx})> segment({
    required Uint8List rgba,
    required int width,
    required int height,
    required String imageCacheKey,
    required List<SegmentPromptPoint> points,
    Rect? boundingBox,
    int tolerance = 34,
    bool fillHoles = true,
    bool removeIslands = true,
  }) async {
    if (points.isEmpty && boundingBox == null) {
      return (mask: Uint8List(width * height), usedOnnx: false);
    }

    if (await ensureEncoded(rgba, width, height, imageCacheKey)) {
      try {
        final coords = <double>[];
        final labels = <double>[];
        for (final p in points) {
          coords.add(p.point.dx * (modelInputSize / width));
          coords.add(p.point.dy * (modelInputSize / height));
          labels.add(p.label.toDouble());
        }
        if (boundingBox != null) {
          coords.addAll([
            boundingBox.left * (modelInputSize / width),
            boundingBox.top * (modelInputSize / height),
            boundingBox.right * (modelInputSize / width),
            boundingBox.bottom * (modelInputSize / height),
          ]);
          labels.addAll([2.0, 3.0]);
        }
        final n = labels.length;
        final coordVal = await OrtValue.fromList(Float32List.fromList(coords), [
          1,
          n,
          2,
        ]);
        final labelVal = await OrtValue.fromList(Float32List.fromList(labels), [
          1,
          n,
        ]);
        try {
          final outs = await _decoder!.run({
            'image_embed': _imageEmbed!,
            'high_res_feats_0': _highRes0!,
            'high_res_feats_1': _highRes1!,
            'point_coords': coordVal,
            'point_labels': labelVal,
            'mask_input': _emptyMask!,
            'has_mask_input': _noMaskFlag!,
          });
          final maskKey = outs.keys.firstWhere(
            (k) => k.contains('mask'),
            orElse: () => outs.keys.first,
          );
          final iouKey = outs.keys.firstWhere(
            (k) => k.contains('iou'),
            orElse: () => outs.keys.last,
          );
          final lowResRaw = await outs[maskKey]!.asFlattenedList();
          final iouRaw = await outs[iouKey]!.asFlattenedList();
          for (final o in outs.values) {
            await o.dispose();
          }

          final lowRes = [for (final v in lowResRaw) (v as num).toDouble()];
          final ious = [for (final v in iouRaw) (v as num).toDouble()];
          var bestIdx = 0;
          for (var i = 1; i < ious.length; i++) {
            if (ious[i] > ious[bestIdx]) bestIdx = i;
          }
          final mask = await Isolate.run(
            () => _postprocessLowResMask(
              lowRes,
              bestIdx,
              width,
              height,
              fillHoles: fillHoles,
              removeIslands: removeIslands,
            ),
          );
          return (mask: mask, usedOnnx: true);
        } finally {
          await coordVal.dispose();
          await labelVal.dispose();
        }
      } catch (_) {}
    }

    // Instant Smart-CV fallback driven by exact tap points & bounding box
    final cvMask = await Isolate.run(
      () => _smartInteractiveCvFallback(
        rgba,
        width,
        height,
        points: [
          for (final p in points)
            (x: p.point.dx, y: p.point.dy, label: p.label),
        ],
        boxL: boundingBox?.left,
        boxT: boundingBox?.top,
        boxR: boundingBox?.right,
        boxB: boundingBox?.bottom,
        tolerance: tolerance,
        fillHoles: fillHoles,
        removeIslands: removeIslands,
      ),
    );
    return (mask: cvMask, usedOnnx: false);
  }

  Future<void> dispose() async {
    await _clearImageCache();
    await _emptyMask?.dispose();
    await _noMaskFlag?.dispose();
    await _encoder?.close();
    await _decoder?.close();
    _emptyMask = null;
    _noMaskFlag = null;
    _encoder = null;
    _decoder = null;
  }

  static Float32List _preprocessEdgeTam1024(Uint8List rgba, int sw, int sh) {
    final resized = _resizeBilinear(
      rgba,
      sw,
      sh,
      modelInputSize,
      modelInputSize,
      4,
    );
    const n = modelInputSize * modelInputSize;
    final out = Float32List(3 * n);
    for (var i = 0; i < n; i++) {
      final o = i * 4;
      out[i] = ((resized[o] / 255.0) - _mean[0]) / _std[0];
      out[n + i] = ((resized[o + 1] / 255.0) - _mean[1]) / _std[1];
      out[2 * n + i] = ((resized[o + 2] / 255.0) - _mean[2]) / _std[2];
    }
    return out;
  }

  static Uint8List _postprocessLowResMask(
    List<double> lowRes,
    int sliceIdx,
    int outW,
    int outH, {
    required bool fillHoles,
    required bool removeIslands,
  }) {
    const s = 256;
    const plane = s * s;
    final offset = sliceIdx * plane;
    final slice = Uint8List(plane);
    for (var i = 0; i < plane; i++) {
      final v = (offset + i < lowRes.length) ? lowRes[offset + i] : -10.0;
      slice[i] = v > 0.0 ? 255 : 0;
    }
    var upsampled = _resizeBilinear(slice, s, s, outW, outH, 1);
    for (var i = 0; i < upsampled.length; i++) {
      upsampled[i] = upsampled[i] >= 128 ? 255 : 0;
    }
    if (fillHoles) {
      upsampled = _morphFillHoles(upsampled, outW, outH);
    }
    if (removeIslands) {
      upsampled = _morphRemoveSmallIslands(upsampled, outW, outH);
    }
    return upsampled;
  }
}

/// Stroke vector model adapted from `Laurtiv27/ondevice-inpaint-app-flutter`
/// (MIT) for brush-guided object & watermark erasure.
@immutable
class InpaintStroke {
  const InpaintStroke(this.points, this.brushDiameter);

  final List<Offset> points;
  final double brushDiameter;
}

class InpaintMaskStrokes {
  const InpaintMaskStrokes(this.strokes);

  final List<InpaintStroke> strokes;

  bool get isEmpty => strokes.every((s) => s.points.isEmpty);

  List<int>? boundsInt(int imgW, int imgH) {
    var lo = double.infinity;
    var to = double.infinity;
    var ro = -double.infinity;
    var bo = -double.infinity;
    for (final s in strokes) {
      final r = s.brushDiameter / 2.0;
      for (final p in s.points) {
        if (p.dx - r < lo) lo = p.dx - r;
        if (p.dy - r < to) to = p.dy - r;
        if (p.dx + r > ro) ro = p.dx + r;
        if (p.dy + r > bo) bo = p.dy + r;
      }
    }
    if (lo == double.infinity) return null;
    final minX = math.max(0, lo.floor());
    final minY = math.max(0, to.floor());
    final maxX = math.min(imgW - 1, ro.ceil());
    final maxY = math.min(imgH - 1, bo.ceil());
    if (maxX < minX || maxY < minY) return null;
    return [minX, minY, maxX, maxY];
  }

  Uint8List rasterize(int ox, int oy, int w, int h) {
    final m = Uint8List(w * h);
    for (final s in strokes) {
      final pts = s.points;
      if (pts.isEmpty) continue;
      final r = s.brushDiameter / 2.0;
      if (pts.length == 1) {
        final p = pts[0];
        _stampSegment(m, w, h, p.dx - ox, p.dy - oy, p.dx - ox, p.dy - oy, r);
        continue;
      }
      for (var i = 1; i < pts.length; i++) {
        final a = pts[i - 1];
        final b = pts[i];
        _stampSegment(m, w, h, a.dx - ox, a.dy - oy, b.dx - ox, b.dy - oy, r);
      }
    }
    return m;
  }

  static void _stampSegment(
    Uint8List m,
    int w,
    int h,
    double x0,
    double y0,
    double x1,
    double y1,
    double r,
  ) {
    final r2 = r * r;
    final lo = math.max(0, (math.min(x0, x1) - r).floor());
    final hi = math.min(w - 1, (math.max(x0, x1) + r).ceil());
    final to = math.max(0, (math.min(y0, y1) - r).floor());
    final bo = math.min(h - 1, (math.max(y0, y1) + r).ceil());
    if (lo > hi || to > bo) return;

    final dx = x1 - x0;
    final dy = y1 - y0;
    final len2 = dx * dx + dy * dy;

    for (var y = to; y <= bo; y++) {
      final py = y + 0.5 - y0;
      final row = y * w;
      for (var x = lo; x <= hi; x++) {
        final px = x + 0.5 - x0;
        var t = len2 > 0 ? (px * dx + py * dy) / len2 : 0.0;
        t = t.clamp(0.0, 1.0);
        final ex = px - t * dx;
        final ey = py - t * dy;
        if (ex * ex + ey * ey <= r2) m[row + x] = 255;
      }
    }
  }
}

/// On-device **LaMa** Object Removal & Watermark Eraser engine adapted from
/// `Laurtiv27/ondevice-inpaint-app-flutter` (MIT) onto unified
/// `flutter_onnxruntime: ^1.10.0`.
///
/// Runs the real `lama_fp32.onnx` model (`S ∈ {256, 384, 512}`, `+200px` ROI
/// crop, `5×5` boxBlur feather blend) when installed in
/// [StudioLocalModelManager], or uses a multi-ring contextual patch-diffusion
/// fallback so Erase Brush always delivers clean results immediately offline.
class LaMaInpaintEngine {
  static const List<int> inputSizes = <int>[512, 384, 256];
  static const int pad = 200;

  OrtSession? _session;
  int modelInputSize = 384;

  bool get isOnnxReady => _session != null;

  int cycleQuality() {
    final idx = inputSizes.indexOf(modelInputSize);
    modelInputSize = inputSizes[(idx + 1) % inputSizes.length];
    return modelInputSize;
  }

  Future<bool> initIfModelExists() async {
    if (_session != null) return true;
    final f = await StudioLocalModelManager.findInstalledModel(
      'lama_fp32.onnx',
    );
    if (f == null) return false;
    try {
      final ort = OnnxRuntime();
      _session = await ort.createSession(
        f.path,
        options: OrtSessionOptions(
          intraOpNumThreads: 1,
          providers: const [OrtProvider.XNNPACK, OrtProvider.CPU],
        ),
      );
      return true;
    } catch (_) {
      _session = null;
      return false;
    }
  }

  Future<({Uint8List rgba, bool usedOnnx})> runInpaint({
    required Uint8List rgba,
    required int width,
    required int height,
    required InpaintMaskStrokes maskStrokes,
  }) async {
    final bb = maskStrokes.boundsInt(width, height);
    if (bb == null) return (rgba: rgba, usedOnnx: false);

    final x1 = math.max(0, bb[0] - pad);
    final y1 = math.max(0, bb[1] - pad);
    final x2 = math.min(width, bb[2] + 1 + pad);
    final y2 = math.min(height, bb[3] + 1 + pad);
    final cropW = x2 - x1;
    final cropH = y2 - y1;
    final cropRgba = Uint8List(cropW * cropH * 4);
    final rowBytes = cropW * 4;
    for (var y = 0; y < cropH; y++) {
      final src = ((y + y1) * width + x1) * 4;
      cropRgba.setRange(y * rowBytes, (y + 1) * rowBytes, rgba, src);
    }

    if (await initIfModelExists()) {
      final s = modelInputSize;
      try {
        final pre = await Isolate.run(
          () => _lamaPreprocess(
            cropRgba,
            cropW,
            cropH,
            maskStrokes.rasterize(x1, y1, cropW, cropH),
            s,
          ),
        );
        final imgVal = await OrtValue.fromList(pre.imgF, [1, 3, s, s]);
        final mskVal = await OrtValue.fromList(pre.maskF, [1, 1, s, s]);
        try {
          final outs = await _session!.run({'image': imgVal, 'mask': mskVal});
          final outVal = outs.values.first;
          final rawOut = await outVal.asFlattenedList();
          for (final o in outs.values) {
            await o.dispose();
          }
          final outF = Float32List.fromList([
            for (final v in rawOut) (v as num).toDouble(),
          ]);
          final blended = await Isolate.run(
            () =>
                _lamaPostprocess(outF, s, cropRgba, pre.maskCrop, cropW, cropH),
          );
          final resultPx = Uint8List.fromList(rgba);
          for (var y = 0; y < cropH; y++) {
            final dst = ((y + y1) * width + x1) * 4;
            resultPx.setRange(dst, dst + rowBytes, blended, y * rowBytes);
          }
          return (rgba: resultPx, usedOnnx: true);
        } finally {
          await imgVal.dispose();
          await mskVal.dispose();
        }
      } catch (_) {}
    }

    // Offline multi-ring contextual patch-diffusion fallback
    final maskFull = maskStrokes.rasterize(0, 0, width, height);
    final patched = await Isolate.run(
      () => _contextualPatchInpaint(rgba, maskFull, width, height),
    );
    return (rgba: patched, usedOnnx: false);
  }

  Future<void> dispose() async {
    await _session?.close();
    _session = null;
  }

  static ({Float32List imgF, Float32List maskF, Uint8List maskCrop})
  _lamaPreprocess(
    Uint8List cropRgba,
    int cropW,
    int cropH,
    Uint8List maskCrop,
    int s,
  ) {
    final imgS = _resizeBilinear(cropRgba, cropW, cropH, s, s, 4);
    final mskS = _resizeBilinear(maskCrop, cropW, cropH, s, s, 1);
    final n = s * s;
    final imgF = Float32List(3 * n);
    final maskF = Float32List(n);
    for (var i = 0; i < n; i++) {
      final o = i * 4;
      imgF[i] = imgS[o] / 255.0;
      imgF[n + i] = imgS[o + 1] / 255.0;
      imgF[2 * n + i] = imgS[o + 2] / 255.0;
      maskF[i] = mskS[i] > 10 ? 1.0 : 0.0;
    }
    return (imgF: imgF, maskF: maskF, maskCrop: maskCrop);
  }

  static Uint8List _lamaPostprocess(
    Float32List outF,
    int s,
    Uint8List cropRgba,
    Uint8List maskCrop,
    int cropW,
    int cropH,
  ) {
    final n = s * s;
    final out8 = Uint8List(n * 4);
    for (var i = 0; i < n; i++) {
      final o = i * 4;
      out8[o] = outF[i].round().clamp(0, 255);
      out8[o + 1] = outF[n + i].round().clamp(0, 255);
      out8[o + 2] = outF[2 * n + i].round().clamp(0, 255);
      out8[o + 3] = 255;
    }
    final outFull = _resizeBilinear(out8, s, s, cropW, cropH, 4);
    final smooth = _boxBlur5(maskCrop, cropW, cropH);
    final count = cropW * cropH;
    final blend = Uint8List(count * 4);
    for (var i = 0; i < count; i++) {
      final a = smooth[i];
      final ia = 1.0 - a;
      final o = i * 4;
      blend[o] = (outFull[o] * a + cropRgba[o] * ia).round().clamp(0, 255);
      blend[o + 1] = (outFull[o + 1] * a + cropRgba[o + 1] * ia).round().clamp(
        0,
        255,
      );
      blend[o + 2] = (outFull[o + 2] * a + cropRgba[o + 2] * ia).round().clamp(
        0,
        255,
      );
      blend[o + 3] = cropRgba[o + 3];
    }
    return blend;
  }
}

// ---------------------------------------------------------------------------
// Shared Pure-Dart Isolate Signal & Morphology Kernels
// ---------------------------------------------------------------------------

Uint8List _resizeBilinear(
  Uint8List src,
  int sw,
  int sh,
  int dw,
  int dh,
  int ch,
) {
  if (sw == dw && sh == dh) return Uint8List.fromList(src);
  final dst = Uint8List(dw * dh * ch);
  final sx = sw / dw;
  final sy = sh / dh;
  final ix0 = Int32List(dw);
  final ix1 = Int32List(dw);
  final fx = Float32List(dw);
  for (var x = 0; x < dw; x++) {
    var p = (x + 0.5) * sx - 0.5;
    if (p < 0) p = 0;
    final a = math.min(sw - 1, p.floor());
    final b = math.min(sw - 1, a + 1);
    ix0[x] = a * ch;
    ix1[x] = b * ch;
    fx[x] = p - a;
  }
  final srcRow = sw * ch;
  final dstRow = dw * ch;
  for (var y = 0; y < dh; y++) {
    var p = (y + 0.5) * sy - 0.5;
    if (p < 0) p = 0;
    final a = math.min(sh - 1, p.floor());
    final b = math.min(sh - 1, a + 1);
    final wy = p - a;
    final r0 = a * srcRow;
    final r1 = b * srcRow;
    final dr = y * dstRow;
    for (var x = 0; x < dw; x++) {
      final wx = fx[x];
      final o0 = ix0[x];
      final o1 = ix1[x];
      final od = dr + x * ch;
      for (var c = 0; c < ch; c++) {
        final p00 = src[r0 + o0 + c].toDouble();
        final p01 = src[r0 + o1 + c].toDouble();
        final p10 = src[r1 + o0 + c].toDouble();
        final p11 = src[r1 + o1 + c].toDouble();
        final top = p00 + (p01 - p00) * wx;
        final bot = p10 + (p11 - p10) * wx;
        dst[od + c] = (top + (bot - top) * wy).round().clamp(0, 255);
      }
    }
  }
  return dst;
}

Float32List _boxBlur5(Uint8List mask, int w, int h) {
  const r = 2;
  const area = 25.0;
  final rowSum = Int32List(w * h);
  final prefW = Int32List(w + 1);
  for (var y = 0; y < h; y++) {
    final base = y * w;
    var acc = 0;
    for (var x = 0; x < w; x++) {
      acc += mask[base + x];
      prefW[x + 1] = acc;
    }
    for (var x = 0; x < w; x++) {
      final a = math.max(0, x - r);
      final b = math.min(w - 1, x + r);
      rowSum[base + x] = prefW[b + 1] - prefW[a];
    }
  }
  final out = Float32List(w * h);
  final prefH = Int32List(h + 1);
  for (var x = 0; x < w; x++) {
    var acc = 0;
    for (var y = 0; y < h; y++) {
      acc += rowSum[y * w + x];
      prefH[y + 1] = acc;
    }
    for (var y = 0; y < h; y++) {
      final a = math.max(0, y - r);
      final b = math.min(h - 1, y + r);
      out[y * w + x] = (prefH[b + 1] - prefH[a]) / area / 255.0;
    }
  }
  return out;
}

Uint8List _morphFillHoles(Uint8List mask, int w, int h) {
  // Flood-fill background from border pixels of inverted mask
  final total = w * h;
  final visited = Uint8List(total);
  final queue = Int32List(total);
  var head = 0;
  var tail = 0;
  void push(int idx) {
    if (visited[idx] == 0 && mask[idx] == 0) {
      visited[idx] = 1;
      queue[tail++] = idx;
    }
  }

  for (var x = 0; x < w; x++) {
    push(x);
    push((h - 1) * w + x);
  }
  for (var y = 0; y < h; y++) {
    push(y * w);
    push(y * w + w - 1);
  }
  while (head < tail) {
    final idx = queue[head++];
    final x = idx % w;
    final y = idx ~/ w;
    if (x > 0) push(idx - 1);
    if (x + 1 < w) push(idx + 1);
    if (y > 0) push(idx - w);
    if (y + 1 < h) push(idx + w);
  }
  final out = Uint8List(total);
  for (var i = 0; i < total; i++) {
    out[i] = visited[i] == 1 ? 0 : 255;
  }
  return out;
}

Uint8List _morphRemoveSmallIslands(Uint8List mask, int w, int h) {
  final total = w * h;
  final labels = Int32List(total);
  final counts = <int>[0];
  final queue = Int32List(total);
  var nextLabel = 1;
  for (var i = 0; i < total; i++) {
    if (mask[i] < 128 || labels[i] != 0) continue;
    var head = 0;
    var tail = 0;
    labels[i] = nextLabel;
    queue[tail++] = i;
    while (head < tail) {
      final cur = queue[head++];
      final x = cur % w;
      final y = cur ~/ w;
      void tryN(int n) {
        if (mask[n] >= 128 && labels[n] == 0) {
          labels[n] = nextLabel;
          queue[tail++] = n;
        }
      }

      if (x > 0) tryN(cur - 1);
      if (x + 1 < w) tryN(cur + 1);
      if (y > 0) tryN(cur - w);
      if (y + 1 < h) tryN(cur + w);
    }
    counts.add(tail);
    nextLabel++;
  }
  if (counts.length <= 1) return mask;
  var maxArea = 0;
  for (var c = 1; c < counts.length; c++) {
    if (counts[c] > maxArea) maxArea = counts[c];
  }
  final threshold = math.max(24, (maxArea * 0.08).round());
  final out = Uint8List(total);
  for (var i = 0; i < total; i++) {
    final l = labels[i];
    if (l > 0 && counts[l] >= threshold) out[i] = 255;
  }
  return out;
}

Uint8List _smartInteractiveCvFallback(
  Uint8List rgba,
  int w,
  int h, {
  required List<({double x, double y, int label})> points,
  double? boxL,
  double? boxT,
  double? boxR,
  double? boxB,
  required int tolerance,
  required bool fillHoles,
  required bool removeIslands,
}) {
  final total = w * h;
  final mask = Uint8List(total);
  final visited = Uint8List(total);
  final queue = Int32List(total);
  final hasBox = boxL != null && boxT != null && boxR != null && boxB != null;
  final minX = hasBox ? boxL.floor().clamp(0, w - 1) : 0;
  final minY = hasBox ? boxT.floor().clamp(0, h - 1) : 0;
  final maxX = hasBox ? boxR.ceil().clamp(0, w - 1) : w - 1;
  final maxY = hasBox ? boxB.ceil().clamp(0, h - 1) : h - 1;

  final includePts = points.where((p) => p.label == 1).toList();
  final excludePts = points.where((p) => p.label == 0).toList();
  if (includePts.isEmpty && hasBox) {
    includePts.add((x: (minX + maxX) / 2.0, y: (minY + maxY) / 2.0, label: 1));
  }

  final tolSq = (tolerance * 2.2) * (tolerance * 2.2);
  for (final seed in includePts) {
    final sx = seed.x.round().clamp(minX, maxX);
    final sy = seed.y.round().clamp(minY, maxY);
    final sIdx = sy * w + sx;
    final sr = rgba[sIdx * 4];
    final sg = rgba[sIdx * 4 + 1];
    final sb = rgba[sIdx * 4 + 2];
    var head = 0;
    var tail = 0;
    if (visited[sIdx] == 0 && rgba[sIdx * 4 + 3] > 8) {
      visited[sIdx] = 1;
      queue[tail++] = sIdx;
    }
    while (head < tail) {
      final idx = queue[head++];
      mask[idx] = 255;
      final x = idx % w;
      final y = idx ~/ w;
      void tryN(int nx, int ny) {
        if (nx < minX || nx > maxX || ny < minY || ny > maxY) return;
        final nIdx = ny * w + nx;
        if (visited[nIdx] != 0 || rgba[nIdx * 4 + 3] <= 8) return;
        final dr = rgba[nIdx * 4] - sr;
        final dg = rgba[nIdx * 4 + 1] - sg;
        final db = rgba[nIdx * 4 + 2] - sb;
        if (dr * dr + dg * dg + db * db <= tolSq) {
          visited[nIdx] = 1;
          queue[tail++] = nIdx;
        }
      }

      tryN(x - 1, y);
      tryN(x + 1, y);
      tryN(x, y - 1);
      tryN(x, y + 1);
    }
  }

  // Subtract local color regions around negative exclude taps
  for (final ex in excludePts) {
    final exX = ex.x.round().clamp(0, w - 1);
    final exY = ex.y.round().clamp(0, h - 1);
    final eIdx = exY * w + exX;
    final er = rgba[eIdx * 4];
    final eg = rgba[eIdx * 4 + 1];
    final eb = rgba[eIdx * 4 + 2];
    final rad = math.max(8, (math.min(w, h) * 0.08).round());
    for (var y = math.max(0, exY - rad); y <= math.min(h - 1, exY + rad); y++) {
      for (
        var x = math.max(0, exX - rad);
        x <= math.min(w - 1, exX + rad);
        x++
      ) {
        final idx = y * w + x;
        if (mask[idx] == 0) continue;
        final dr = rgba[idx * 4] - er;
        final dg = rgba[idx * 4 + 1] - eg;
        final db = rgba[idx * 4 + 2] - eb;
        if (dr * dr + dg * dg + db * db <= tolSq * 0.65) {
          mask[idx] = 0;
        }
      }
    }
  }

  var res = mask;
  if (fillHoles) res = _morphFillHoles(res, w, h);
  if (removeIslands) res = _morphRemoveSmallIslands(res, w, h);
  return res;
}

/// Instant multi-ring inward texture diffusion fallback when `lama_fp32.onnx`
/// has not yet been downloaded. Preserves surrounding gradients & textures
/// cleanly without tearing.
Uint8List _contextualPatchInpaint(
  Uint8List rgba,
  Uint8List mask,
  int w,
  int h,
) {
  final out = Uint8List.fromList(rgba);
  final total = w * h;
  final remaining = Uint8List(total);
  for (var i = 0; i < total; i++) {
    if (mask[i] >= 64) remaining[i] = 1;
  }

  // Onion-peel inward passes from boundary to center of masked regions
  const maxPasses = 48;
  for (var pass = 0; pass < maxPasses; pass++) {
    final boundary = <int>[];
    for (var y = 0; y < h; y++) {
      final row = y * w;
      for (var x = 0; x < w; x++) {
        final idx = row + x;
        if (remaining[idx] == 0) continue;
        final hasKnownNeighbor =
            (x > 0 && remaining[idx - 1] == 0) ||
            (x + 1 < w && remaining[idx + 1] == 0) ||
            (y > 0 && remaining[idx - w] == 0) ||
            (y + 1 < h && remaining[idx + w] == 0);
        if (hasKnownNeighbor) boundary.add(idx);
      }
    }
    if (boundary.isEmpty) break;
    for (final idx in boundary) {
      final x = idx % w;
      final y = idx ~/ w;
      var sumR = 0.0;
      var sumG = 0.0;
      var sumB = 0.0;
      var sumW = 0.0;
      for (var dy = -2; dy <= 2; dy++) {
        final ny = y + dy;
        if (ny < 0 || ny >= h) continue;
        for (var dx = -2; dx <= 2; dx++) {
          final nx = x + dx;
          if (nx < 0 || nx >= w) continue;
          final nIdx = ny * w + nx;
          if (remaining[nIdx] != 0) continue;
          final wt = 1.0 / (dx * dx + dy * dy + 0.5);
          sumR += out[nIdx * 4] * wt;
          sumG += out[nIdx * 4 + 1] * wt;
          sumB += out[nIdx * 4 + 2] * wt;
          sumW += wt;
        }
      }
      if (sumW > 0) {
        out[idx * 4] = (sumR / sumW).round().clamp(0, 255);
        out[idx * 4 + 1] = (sumG / sumW).round().clamp(0, 255);
        out[idx * 4 + 2] = (sumB / sumW).round().clamp(0, 255);
      }
    }
    for (final idx in boundary) {
      remaining[idx] = 0;
    }
  }
  return out;
}
