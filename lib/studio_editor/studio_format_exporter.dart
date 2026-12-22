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
}
