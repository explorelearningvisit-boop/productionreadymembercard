import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

/// Launches the official **`hm21/pro_image_editor`** suite (`14.36.0`) on top
/// of PhotoLab's current cutout bytes — adding full freehand paint, stickers,
/// text-on-image, blur, pixelate, filters, crop/rotate, and undo/redo.
class ProPhotoEditorBridge {
  static Future<Uint8List?> open(
    BuildContext context,
    Uint8List imageBytes, {
    String title = 'Pro Paint & FX',
  }) {
    return Navigator.of(context).push<Uint8List>(
      MaterialPageRoute<Uint8List>(
        fullscreenDialog: true,
        builder: (routeCtx) => Scaffold(
          backgroundColor: const Color(0xFF0B122B),
          body: SafeArea(
            child: ProImageEditor.memory(
              imageBytes,
              callbacks: ProImageEditorCallbacks(
                onImageEditingComplete: (Uint8List bytes) async {
                  if (routeCtx.mounted) Navigator.of(routeCtx).pop(bytes);
                },
                onCloseEditor: (EditorMode editorMode) {
                  if (editorMode == EditorMode.main && routeCtx.mounted) {
                    Navigator.of(routeCtx).pop(null);
                  }
                },
              ),
              configs: const ProImageEditorConfigs(),
            ),
          ),
        ),
      ),
    );
  }
}
