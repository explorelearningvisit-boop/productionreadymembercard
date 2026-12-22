import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

import 'owner_asset_library.dart';

/// Launches the official **`hm21/pro_image_editor`** (`14.36.0`) suite on top
/// of PhotoLab's current cutout bytes — configuring dark Neon-Glass UI, full
/// freehand paint, stickers (pre-populated with user PulseVault cutouts),
/// text-on-image, tone tune, blur/pixelate, filters, crop/rotate & undo/redo.
class ProPhotoEditorBridge {
  static Future<Uint8List?> open(
    BuildContext context,
    Uint8List imageBytes, {
    String title = 'Pro Paint & FX',
  }) {
    final vaultStickers = <String>[
      for (final item in kOwnerAssetLibrary.take(24)) item.asset,
    ];

    return Navigator.of(context).push<Uint8List>(
      MaterialPageRoute<Uint8List>(
        fullscreenDialog: true,
        builder: (routeCtx) => Scaffold(
          backgroundColor: const Color(0xFF070C1E),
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
              configs: ProImageEditorConfigs(
                theme: ThemeData.dark(useMaterial3: true).copyWith(
                  scaffoldBackgroundColor: const Color(0xFF070C1E),
                  colorScheme: const ColorScheme.dark(
                    primary: Color(0xFF38BDF8),
                    secondary: Color(0xFF22C55E),
                    surface: Color(0xFF0F172A),
                  ),
                ),
                stickerEditor: StickerEditorConfigs(
                  initWidth: 110,
                  builder: (setLayer, scrollController) {
                    return Container(
                      height: 260,
                      color: const Color(0xFF0F172A),
                      child: GridView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.all(10),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                            ),
                        itemCount: vaultStickers.length,
                        itemBuilder: (_, idx) {
                          final asset = vaultStickers[idx];
                          return InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => setLayer(
                              WidgetLayer(
                                widget: Image.asset(asset, fit: BoxFit.contain),
                              ),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white10,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.white24),
                              ),
                              padding: const EdgeInsets.all(6),
                              child: Image.asset(asset, fit: BoxFit.contain),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
