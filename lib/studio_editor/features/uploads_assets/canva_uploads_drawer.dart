import 'dart:io';

import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import '../../studio_models.dart';
import '../canva_shell/canva_theme.dart';

/// Deduplicates identical uploaded vault entries (e.g. `vault_1798625829630...`
/// vs `1798625829630_3c6c...` sharing the same timestamp/file size).
List<String> deduplicateUploadPaths(List<String> raw) {
  final seenKeys = <String>{};
  final seenSizes = <int>{};
  final out = <String>[];
  final tsRe = RegExp(r'(\d{12,14})');
  for (final p in raw) {
    final name = p.split('/').last.replaceFirst(RegExp(r'^vault_'), '');
    final m = tsRe.firstMatch(name);
    final tsKey = m != null ? 'ts:${m.group(1)}' : 'name:$name';
    if (seenKeys.contains(tsKey)) continue;
    if (p.startsWith('/')) {
      try {
        final f = File(p);
        if (f.existsSync()) {
          final sz = f.lengthSync();
          if (sz <= 128) continue;
          if (sz > 1024 && seenSizes.contains(sz)) {
            continue;
          }
          seenSizes.add(sz);
        } else if (f.parent.existsSync()) {
          continue;
        }
      } catch (_) {}
    }
    seenKeys.add(tsKey);
    out.add(p);
  }
  return out;
}

/// Canva-style Uploads Category Drawer featuring purple Upload CTA, animated
/// progress bar, Gallery/PhotoLab links, and a scrollable 2-column asset grid.
class CanvaUploadsDrawer extends StatelessWidget {
  const CanvaUploadsDrawer({
    super.key,
    required this.ctrl,
    required this.onOpenPhotoLab,
  });

  final LayoutDebugController ctrl;
  final VoidCallback onOpenPhotoLab;

  @override
  Widget build(BuildContext context) {
    final up = ctrl.uploadProgress;
    final status = ctrl.uploadStatusText;
    final thumbs = deduplicateUploadPaths(<String>[
      ...ctrl.uploadedImages,
      ...kBundledStudioAssets,
    ]).take(16).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CanvaDrawerPrimaryCta(
          key: const ValueKey('canva-drawer-upload-btn'),
          label: 'Upload files',
          icon: Icons.cloud_upload_rounded,
          onTap: () => ctrl.pickAndUploadImage(),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: CanvaMiniChip(
                label: 'Gallery Vault',
                onTap: ctrl.openGalleryInAssetsTray,
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: CanvaMiniChip(label: 'PhotoLab', onTap: onOpenPhotoLab),
            ),
          ],
        ),
        if (up != null) ...[
          const SizedBox(height: 8),
          Container(
            key: const ValueKey('canva-upload-progress-card'),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: CanvaStudioTokens.surfaceSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: CanvaStudioTokens.headerTeal),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.upload_rounded,
                      size: 13,
                      color: CanvaStudioTokens.headerViolet,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        status ?? 'Uploading...',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: CanvaStudioTokens.inkPrimary,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${(up * 100).round()}%',
                      style: const TextStyle(
                        color: CanvaStudioTokens.headerViolet,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: ctrl.clearUploadProgress,
                      child: const Icon(
                        Icons.close_rounded,
                        size: 12,
                        color: CanvaStudioTokens.inkSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: up,
                    minHeight: 5,
                    backgroundColor: CanvaStudioTokens.surfaceMuted,
                    color: CanvaStudioTokens.headerViolet,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                'Assets (${thumbs.length})',
                style: const TextStyle(
                  color: CanvaStudioTokens.inkSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            CanvaMiniChip(
              label: 'Full Pack',
              onTap: () {
                ctrl.setAssetsSourceTab(0);
                ctrl.toggleAssetsTray();
              },
            ),
          ],
        ),
        const SizedBox(height: 6),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: thumbs.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 1.0,
          ),
          itemBuilder: (context, i) {
            final src = thumbs[i];
            final name = src.split('/').last;
            return InkWell(
              onTap: () {
                final sel = ctrl.selectedId;
                if (sel != null) {
                  ctrl.applyImageToElement(sel, src);
                } else {
                  ctrl.queueAssetApply(src, false);
                }
              },
              borderRadius: BorderRadius.circular(9),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: CanvaStudioTokens.borderLight),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: src.startsWith('/')
                            ? Image.file(
                                File(src),
                                cacheWidth: 160,
                                gaplessPlayback: true,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => const Center(
                                  child: Icon(
                                    Icons.image_outlined,
                                    color: CanvaStudioTokens.inkSecondary,
                                  ),
                                ),
                              )
                            : Image.asset(
                                src,
                                cacheWidth: 160,
                                gaplessPlayback: true,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => const Center(
                                  child: Icon(
                                    Icons.image_outlined,
                                    color: CanvaStudioTokens.inkSecondary,
                                  ),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CanvaStudioTokens.inkSecondary,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
