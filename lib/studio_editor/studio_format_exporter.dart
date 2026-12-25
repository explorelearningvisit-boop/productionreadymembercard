import 'package:flutter/services.dart';

/// Export formats supported by PhotoLab's zero-bloat native Android encoder
/// (`Bitmap.compress` on `bad_gym/mlkit_segment`).
enum StudioExportFormat { png, webp, jpg }

extension StudioExportFormatInfo on StudioExportFormat {
  String get label => switch (this) {
    StudioExportFormat.png => 'PNG',
    StudioExportFormat.webp => 'WebP',
    StudioExportFormat.jpg => 'JPG',
  };

  String get extension => switch (this) {
    StudioExportFormat.png => 'png',
    StudioExportFormat.webp => 'webp',
    StudioExportFormat.jpg => 'jpg',
  };

  StudioExportFormat get next => switch (this) {
    StudioExportFormat.png => StudioExportFormat.webp,
    StudioExportFormat.webp => StudioExportFormat.jpg,
    StudioExportFormat.jpg => StudioExportFormat.png,
  };
}

/// Converts PNG bytes to WebP or JPG natively on Android without adding heavy
/// Dart image-codec dependencies. Falls back safely to the original PNG bytes
/// on headless test runners or unsupported platforms.
class StudioFormatExporter {
  static const MethodChannel _channel = MethodChannel('bad_gym/mlkit_segment');

  static Future<({Uint8List bytes, StudioExportFormat actualFormat})> encode(
    Uint8List pngBytes,
    StudioExportFormat format, {
    int quality = 90,
  }) async {
    if (format == StudioExportFormat.png) {
      return (bytes: pngBytes, actualFormat: StudioExportFormat.png);
    }
    try {
      final encoded = await _channel.invokeMethod<Uint8List>('encodeImage', {
        'bytes': pngBytes,
        'format': format.extension,
        'quality': quality.clamp(40, 100),
      });
      if (encoded != null && encoded.isNotEmpty) {
        return (bytes: encoded, actualFormat: format);
      }
    } on MissingPluginException {
      // Headless / desktop test runner fallback.
    } on PlatformException {
      // Keep original PNG safely if encoder reports an error.
    } catch (_) {}
    return (bytes: pngBytes, actualFormat: StudioExportFormat.png);
  }

  /// Crops a large image strictly to its visible sub-rectangle inside a
  /// dashboard card (eliminating hidden offscreen pixels & heavy file bloat).
  static Future<({String path, int width, int height, int bytesLen})?>
  trimVisibleRegion({
    String? filePath,
    Uint8List? bytes,
    double cropLeft = 0.0,
    double cropTop = 0.0,
    double cropWidth = 1.0,
    double cropHeight = 1.0,
    int maxDim = 720,
  }) async {
    try {
      final res = await _channel
          .invokeMapMethod<String, dynamic>('trimVisibleRegion', {
            if (filePath != null) 'filePath': filePath,
            if (bytes != null) 'bytes': bytes,
            'cropLeft': cropLeft.clamp(0.0, 0.98),
            'cropTop': cropTop.clamp(0.0, 0.98),
            'cropWidth': cropWidth.clamp(0.02, 1.0),
            'cropHeight': cropHeight.clamp(0.02, 1.0),
            'maxDim': maxDim.clamp(120, 2048),
          });
      if (res != null && res['path'] is String) {
        return (
          path: res['path'] as String,
          width: (res['width'] as num?)?.toInt() ?? 0,
          height: (res['height'] as num?)?.toInt() ?? 0,
          bytesLen: (res['bytesLen'] as num?)?.toInt() ?? 0,
        );
      }
    } on MissingPluginException {
      // Headless / desktop test runner fallback.
    } on PlatformException {
      // Ignore gracefully and return null.
    } catch (_) {}
    return null;
  }
}
