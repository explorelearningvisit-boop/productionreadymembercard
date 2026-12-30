import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../../mlkit_subject_segmenter.dart';
import '../../studio_ai_copilot.dart';
import '../../studio_controller.dart';
import '../../studio_models.dart';
import '../canva_shell/canva_theme.dart';
import '../reference_tracing/reference_layer_stack.dart';

/// Real-time **Pinterest -> AI Multi-Subject Asset Pack & Design Reconstructor**.
///
/// Connects logged-in Pinterest browsing/saving -> local pin inbox scan & picker ->
/// on-device Google ML Kit multi-subject cutout extraction + Termux AntiGem
/// background bridge (`http://127.0.0.1:8765/pinterest-extract`) ->
/// live translucent Superimpose / Split-Wipe checker directly over the dashboard
/// canvas -> 3 theme/glass/border variations ready for 1-tap layer customization.
class PinterestAiExtractorSheet extends StatefulWidget {
  const PinterestAiExtractorSheet({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<PinterestAiExtractorSheet> createState() =>
      _PinterestAiExtractorSheetState();
}

class _PinterestAiExtractorSheetState extends State<PinterestAiExtractorSheet> {
  static const _assetChannel = MethodChannel('bad_gym/asset_picker');

  final TextEditingController _promptCtrl = TextEditingController(
    text:
        'Extract subjects PNG, match gradient/borders & generate missing body',
  );
  final TextEditingController _urlCtrl = TextEditingController();

  List<String> _recentPins = <String>[];
  String? _activePinPath;
  bool _extracting = false;
  double _progress = 0.0;
  String _status = 'Pick or scan a saved Pinterest pin to reconstruct UI';
  bool _generateMissingBody = true;
  final bool _useBackgroundAi = true;
  Map<String, dynamic>? _dnaResult;
  bool _designReady = false;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _activePinPath = widget.ctrl.traceRefImage;
    _scanInboxLocal();
  }

  @override
  void dispose() {
    _disposed = true;
    _promptCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanInboxLocal() async {
    final dirs = <String>[
      '/sdcard/Pictures/Pinterest',
      '/sdcard/Pictures/BADGYM_Studio',
      '/sdcard/Download/BADGYM_ASSETS_INBOX/drop_here',
      '/sdcard/Download/BADGYM_ASSETS_INBOX/shared_vault',
      '/sdcard/Download',
    ];
    final found = <(int, String)>[];
    final exts = {'.png', '.jpg', '.jpeg', '.webp'};
    for (final d in dirs) {
      try {
        final dir = Directory(d);
        if (!await dir.exists()) continue;
        await for (final entity in dir.list(followLinks: false)) {
          if (entity is! File) continue;
          final lower = entity.path.toLowerCase();
          if (!exts.any(lower.endsWith)) continue;
          final stat = await entity.stat();
          found.add((stat.modified.millisecondsSinceEpoch, entity.path));
        }
      } catch (_) {}
    }
    found.sort((a, b) => b.$1.compareTo(a.$1));
    final list = found.map((e) => e.$2).take(16).toList();
    // Also include uploaded images from Studio Vault
    for (final u in widget.ctrl.uploadedImages) {
      if (!list.contains(u)) list.add(u);
    }
    if (!mounted) return;
    setState(() {
      _recentPins = list.take(18).toList();
      if ((_activePinPath == null || _activePinPath!.isEmpty) &&
          _recentPins.isNotEmpty) {
        _activePinPath = _recentPins.first;
      }
    });
  }

  void _selectPin(String path) {
    setState(() {
      _activePinPath = path;
      _designReady = false;
      _status = 'Pin loaded -> Overlay or Extract PNG Asset Pack';
    });
    widget.ctrl.setTraceRefImage(path);
    widget.ctrl.setTraceRefVisible(true);
    ReferenceLayerStack.instance.attachReference(path, ctrl: widget.ctrl);
  }

  Future<void> _pickPinFromGallery() async {
    final picked = await widget.ctrl.pickAndUploadImage();
    if (picked != null && picked.isNotEmpty && mounted) {
      _selectPin(picked);
    }
  }

  Future<void> _runExtractionPipeline() async {
    final src = (_urlCtrl.text.trim().isNotEmpty)
        ? _urlCtrl.text.trim()
        : (_activePinPath ?? '');
    if (src.isEmpty) {
      setState(() => _status = 'Select a Pin from gallery/inbox or paste URL');
      return;
    }

    setState(() {
      _extracting = true;
      _designReady = false;
      _progress = 0.12;
      _status = 'Connecting AntiGem Background Bridge + ML Kit...';
    });

    final baseUrl = StudioAiCopilotEngine.instance.termuxBridgeUrl.replaceAll(
      RegExp(r'/+$'),
      '',
    );
    bool bridgeSucceeded = false;

    try {
      final isHttp = src.startsWith('http://') || src.startsWith('https://');
      final body = <String, dynamic>{
        'imagePath': isHttp ? '' : src,
        'imageUrl': isHttp ? src : '',
        'prompt': _promptCtrl.text.trim(),
        'generateMissingBody': _generateMissingBody,
        'cliTool': _useBackgroundAi ? 'auto' : 'local',
      };
      final res = await http
          .post(
            Uri.parse('$baseUrl/pinterest-extract'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 4));

      if (res.statusCode == 202 || res.statusCode == 200) {
        final decoded = jsonDecode(res.body) as Map<String, dynamic>;
        final jobId = decoded['jobId']?.toString() ?? '';
        if (jobId.isNotEmpty) {
          for (var i = 0; i < 45 && !_disposed; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 900));
            if (_disposed || !mounted) return;
            final poll = await http
                .get(Uri.parse('$baseUrl/job/$jobId'))
                .timeout(const Duration(seconds: 3));
            if (poll.statusCode != 200) continue;
            final jd = jsonDecode(poll.body) as Map<String, dynamic>;
            final st = jd['status']?.toString() ?? 'running';
            final msg = jd['message']?.toString() ?? 'Reconstructing...';
            final prog = (jd['progress'] as num?)?.toDouble() ?? 0.4;
            setState(() {
              _progress = prog.clamp(0.05, 1.0);
              _status = msg;
            });
            if (st == 'done') {
              final result = jd['result'];
              if (result is Map<String, dynamic>) {
                _dnaResult = result;
                final pack = (result['assetPack'] as List? ?? const [])
                    .map((e) => e.toString())
                    .toList();
                widget.ctrl.setPinterestExtractedAssets(pack);
                final refP = result['referencePath']?.toString();
                if (refP != null && refP.isNotEmpty) {
                  widget.ctrl.setTraceRefImage(refP);
                }
                bridgeSucceeded = true;
              }
              break;
            }
            if (st == 'error') break;
          }
        }
      }
    } catch (_) {
      // Offline / bridge not started -> seamlessly fall back to on-device ML Kit!
    }

    if (!bridgeSucceeded && !_disposed && mounted) {
      await _runOnDeviceMlKitFallback(src);
    }

    if (!_disposed && mounted) {
      setState(() {
        _extracting = false;
        _progress = 1.0;
        _designReady = true;
        if (_dnaResult == null) {
          _status = 'On-device extraction ready ✓';
        }
      });
    }
  }

  Future<void> _runOnDeviceMlKitFallback(String src) async {
    setState(() {
      _progress = 0.42;
      _status = 'Running on-device ML Kit multi-subject cutout + palette...';
    });
    try {
      Uint8List? bytes;
      if (src.startsWith('/')) {
        final f = File(src);
        if (await f.exists()) bytes = await f.readAsBytes();
      } else if (src.startsWith('assets/')) {
        final bd = await rootBundle.load(src);
        bytes = bd.buffer.asUint8List();
      }
      if (bytes == null) return;

      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final img = frame.image;
      final w = img.width;
      final h = img.height;
      final byteData = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      final rgba = byteData?.buffer.asUint8List();
      img.dispose();
      if (rgba == null) return;

      // Extract edge & vibrant colors on-device directly from pixels
      Color sampleAt(int x, int y) {
        final px = ((y.clamp(0, h - 1) * w) + x.clamp(0, w - 1)) * 4;
        return Color.fromARGB(255, rgba[px], rgba[px + 1], rgba[px + 2]);
      }

      final topC = sampleAt(w ~/ 2, (h * 0.08).round());
      final botC = sampleAt(w ~/ 2, (h * 0.92).round());
      var accentC = sampleAt(w ~/ 2, h ~/ 2);
      for (var y = 0; y < h; y += math.max(1, h ~/ 18)) {
        for (var x = 0; x < w; x += math.max(1, w ~/ 18)) {
          final c = sampleAt(x, y);
          final hsv = HSVColor.fromColor(c);
          final best = HSVColor.fromColor(accentC);
          if (hsv.saturation * hsv.value > best.saturation * best.value) {
            accentC = c;
          }
        }
      }

      final savedAssets = <String>[];
      final slices = await MlKitSubjectSegmenter.segmentMultipleSubjects(bytes);
      if (slices != null && slices.isNotEmpty) {
        var idx = 0;
        for (final sl in slices.take(3)) {
          idx++;
          final outRgba = Uint8List(sl.width * sl.height * 4);
          for (var sy = 0; sy < sl.height; sy++) {
            for (var sx = 0; sx < sl.width; sx++) {
              final srcX = sl.startX + sx;
              final srcY = sl.startY + sy;
              if (srcX < 0 || srcX >= w || srcY < 0 || srcY >= h) continue;
              final mAlpha = sl.mask[sy * sl.width + sx];
              final sIdx = (srcY * w + srcX) * 4;
              final dIdx = (sy * sl.width + sx) * 4;
              outRgba[dIdx] = rgba[sIdx];
              outRgba[dIdx + 1] = rgba[sIdx + 1];
              outRgba[dIdx + 2] = rgba[sIdx + 2];
              outRgba[dIdx + 3] = mAlpha;
            }
          }
          final pngBytes = await _encodeRgbaToPng(outRgba, sl.width, sl.height);
          if (pngBytes != null) {
            final saved = await _assetChannel.invokeMethod<String>(
              'saveProcessedImage',
              {
                'folder': 'shared_vault',
                'name':
                    'mlkit_pin_sub_${idx}_${DateTime.now().millisecondsSinceEpoch}.png',
                'bytes': pngBytes,
                'saveToVault': true,
                'saveToGallery': false,
              },
            );
            if (saved != null && saved.isNotEmpty) savedAssets.add(saved);
          }
        }
      }

      if (savedAssets.isEmpty && src.startsWith('/')) {
        savedAssets.add(src);
      }

      final isDark = topC.computeLuminance() < 0.42;
      _dnaResult = <String, dynamic>{
        'name': 'Pin Reconstructed',
        'canvasTop': topC.toARGB32(),
        'canvasBottom': botC.toARGB32(),
        'accentPrimary': accentC.toARGB32(),
        'accentSecondary': const Color(0xFF00C4CC).toARGB32(),
        'isDark': isDark,
        'cardSurfaceTop':
            (isDark ? const Color(0xE818223A) : const Color(0xEBFFFFFF))
                .toARGB32(),
        'cardSurfaceBottom':
            (isDark ? const Color(0xD80F172A) : const Color(0xDCF1F5F9))
                .toARGB32(),
        'cardBorder': accentC.withValues(alpha: 0.65).toARGB32(),
        'variations': const [
          {
            'id': 'exact',
            'label': 'Exact Pin Match',
            'glass': false,
            'radiusDelta': 2.0,
            'borderWidth': 1.4,
          },
          {
            'id': 'liquid_glass',
            'label': 'Liquid Glass FX',
            'glass': true,
            'radiusDelta': 6.0,
            'borderWidth': 1.2,
          },
          {
            'id': 'neon_gym',
            'label': 'High-Contrast Glow',
            'glass': true,
            'radiusDelta': 4.0,
            'borderWidth': 2.0,
          },
        ],
        'assetPack': savedAssets,
      };
      widget.ctrl.setPinterestExtractedAssets(savedAssets);
      setState(() {
        _status =
            'Your design is ready! (${savedAssets.length} PNG subjects + 3 variations)';
      });
    } catch (e) {
      setState(() => _status = 'Local extract note: $e');
    }
  }

  Future<Uint8List?> _encodeRgbaToPng(Uint8List rgba, int w, int h) async {
    final c = Completer<ui.Image>();
    ui.decodeImageFromPixels(rgba, w, h, ui.PixelFormat.rgba8888, c.complete);
    final img = await c.future;
    final bd = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    return bd?.buffer.asUint8List();
  }

  void _applyVariation(Map<String, dynamic> variation) {
    final dna = _dnaResult;
    if (dna == null) return;
    final ctrl = widget.ctrl;
    final useGlass = variation['glass'] == true;
    final radDelta = (variation['radiusDelta'] as num?)?.toDouble() ?? 2.0;
    final bw = (variation['borderWidth'] as num?)?.toDouble() ?? 1.4;
    final isDark = dna['isDark'] == true;
    final baseTheme = ctrl.effectiveDesignTheme;
    final applied = baseTheme.copyWith(
      name: '${dna['name']} · ${variation['label']}',
      canvasTop: (dna['canvasTop'] as num?)?.toInt(),
      canvasBottom: (dna['canvasBottom'] as num?)?.toInt(),
      accentPrimary: (dna['accentPrimary'] as num?)?.toInt(),
      accentSecondary: (dna['accentSecondary'] as num?)?.toInt(),
      cardSurfaceTop: (dna['cardSurfaceTop'] as num?)?.toInt(),
      cardSurfaceBottom: (dna['cardSurfaceBottom'] as num?)?.toInt(),
      cardBorder: (dna['cardBorder'] as num?)?.toInt(),
      isDarkKpiCard: isDark,
      isDarkPassCard: isDark,
      surfaceStyle: useGlass
          ? StudioSurfaceStyle.glass
          : StudioSurfaceStyle.auto,
      borderStyle: useGlass
          ? StudioBorderStyle.glassRim
          : StudioBorderStyle.solid,
      radiusDelta: radDelta,
      borderWidthDelta: bw - 1.2,
      isCustom: true,
    );
    ctrl.applyDesignTheme(applied);

    // Drop the primary extracted cutout layer automatically onto Hero:Art or as a movable PNG layer
    final assets = ctrl.pinterestExtractedAssets;
    if (assets.isNotEmpty) {
      final firstPng = assets.first;
      ctrl.applyImageToElement('Hero:Art', firstPng);
    }
    setState(() {
      _designReady = true;
      _status = 'Applied "${variation['label']}" — Tap canvas layers to tweak!';
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final assets = ctrl.pinterestExtractedAssets;
    final variations = (_dnaResult?['variations'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Row 1: Open Pinterest + Scan + Pick
        Row(
          children: [
            Expanded(
              child: CanvaDrawerPrimaryCta(
                key: const ValueKey('pinterest-open-app-btn'),
                label: 'Open Pinterest',
                icon: Icons.open_in_new_rounded,
                onTap: () => ctrl.openExternalUrl('https://www.pinterest.com'),
              ),
            ),
            const SizedBox(width: 6),
            CanvaMiniChip(
              key: const ValueKey('pinterest-scan-inbox-btn'),
              label: 'Scan Pins',
              onTap: _scanInboxLocal,
            ),
            const SizedBox(width: 4),
            CanvaMiniChip(
              key: const ValueKey('pinterest-pick-gallery-btn'),
              label: '+Pick',
              onTap: _pickPinFromGallery,
            ),
          ],
        ),
        const SizedBox(height: 6),

        // Row 2: Optional Pin Image URL + Prompt
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 30,
                child: TextField(
                  controller: _urlCtrl,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: CanvaStudioTokens.inkPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Paste Pin image URL or pick below...',
                    hintStyle: const TextStyle(
                      fontSize: 9.5,
                      color: CanvaStudioTokens.inkSecondary,
                    ),
                    filled: true,
                    fillColor: CanvaStudioTokens.surfaceSoft,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(
                        color: CanvaStudioTokens.borderSubtle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            CanvaMiniChip(
              label: _generateMissingBody ? 'GenFill: ON' : 'GenFill: OFF',
              active: _generateMissingBody,
              onTap: () =>
                  setState(() => _generateMissingBody = !_generateMissingBody),
            ),
          ],
        ),

        // Recent Saved Pins Horizontal Strip
        if (_recentPins.isNotEmpty) ...[
          const SizedBox(height: 6),
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _recentPins.length,
              separatorBuilder: (_, _) => const SizedBox(width: 5),
              itemBuilder: (_, idx) {
                final p = _recentPins[idx];
                final sel = p == _activePinPath;
                return GestureDetector(
                  onTap: () => _selectPin(p),
                  child: Container(
                    width: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: sel
                            ? CanvaStudioTokens.selectionViolet
                            : CanvaStudioTokens.borderSubtle,
                        width: sel ? 2.0 : 0.9,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(7),
                      child: p.startsWith('/')
                          ? Image.file(
                              File(p),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const Icon(Icons.image_outlined, size: 18),
                            )
                          : Image.asset(p, fit: BoxFit.cover),
                    ),
                  ),
                );
              },
            ),
          ),
        ],

        // Superimpose Checker Controls (Overlay + Split Compare)
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: CanvaStudioTokens.surfaceSoft,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: CanvaStudioTokens.borderSubtle,
              width: 0.8,
            ),
          ),
          child: Row(
            children: [
              CanvaMiniChip(
                key: const ValueKey('pinterest-overlay-toggle-btn'),
                label: ctrl.traceRefVisible ? 'Overlay: ON' : 'Overlay: OFF',
                active: ctrl.traceRefVisible,
                onTap: () => ctrl.setTraceRefVisible(!ctrl.traceRefVisible),
              ),
              const SizedBox(width: 4),
              CanvaMiniChip(
                key: const ValueKey('pinterest-split-compare-btn'),
                label: ctrl.pinterestSplitCompare ? 'Split ✓' : 'Split',
                active: ctrl.pinterestSplitCompare,
                onTap: ctrl.togglePinterestSplitCompare,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 2.5,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 6,
                    ),
                  ),
                  child: Slider(
                    value: ctrl.traceRefOpacity.clamp(0.05, 0.95),
                    min: 0.05,
                    max: 0.95,
                    activeColor: CanvaStudioTokens.headerViolet,
                    onChanged: ctrl.setTraceRefOpacity,
                  ),
                ),
              ),
              Text(
                '${(ctrl.traceRefOpacity * 100).round()}%',
                style: const TextStyle(
                  color: CanvaStudioTokens.inkPrimary,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 6),
        CanvaDrawerPrimaryCta(
          key: const ValueKey('pinterest-extract-run-btn'),
          label: _extracting
              ? 'Extracting Subjects & Building UI...'
              : 'Extract PNG Subjects + Build UI',
          icon: Icons.auto_fix_high_rounded,
          onTap: _extracting ? () {} : _runExtractionPipeline,
        ),

        if (_extracting || _designReady) ...[
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: _progress,
              minHeight: 5,
              backgroundColor: CanvaStudioTokens.surfaceMuted,
              valueColor: const AlwaysStoppedAnimation<Color>(
                CanvaStudioTokens.headerTeal,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            _status,
            key: const ValueKey('pinterest-status-text'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _designReady
                  ? const Color(0xFF059669)
                  : CanvaStudioTokens.inkPrimary,
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],

        if (variations.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 5,
            runSpacing: 4,
            children: [
              for (final v in variations)
                CanvaMiniChip(
                  label: 'Apply ${v['label']}',
                  onTap: () => _applyVariation(v),
                ),
            ],
          ),
        ],

        if (assets.isNotEmpty) ...[
          const SizedBox(height: 6),
          const Text(
            'Extracted Subject PNGs (Tap to drop onto Canvas)',
            style: TextStyle(
              color: CanvaStudioTokens.inkSecondary,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: assets.length,
              separatorBuilder: (_, _) => const SizedBox(width: 5),
              itemBuilder: (_, i) {
                final src = assets[i];
                return InkWell(
                  onTap: () {
                    final sel = ctrl.selectedId;
                    if (sel != null) {
                      ctrl.addImageLayer(sel, src, aboveContent: true);
                    } else {
                      final s = ctrl.addShape(StudioShapeKind.rect);
                      ctrl.applyImageToElement(s.id, src);
                    }
                  },
                  child: Container(
                    width: 44,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: CanvaStudioTokens.surfaceSoft,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: CanvaStudioTokens.headerTeal,
                        width: 1.0,
                      ),
                    ),
                    child: src.startsWith('/')
                        ? Image.file(
                            File(src),
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.broken_image_outlined,
                              size: 16,
                            ),
                          )
                        : Image.asset(src, fit: BoxFit.contain),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
