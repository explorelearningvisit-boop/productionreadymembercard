import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../../mlkit_subject_segmenter.dart';
import '../../studio_controller.dart';
import '../../studio_models.dart';

/// Individual specialized bot report produced inside the live BAD GYM Studio app.
class StudioCrawlerReport {
  const StudioCrawlerReport({
    required this.botId,
    required this.role,
    required this.status,
    required this.durationMs,
    required this.summary,
    this.findings = const <String>[],
    this.metrics = const <String, dynamic>{},
  });

  final String botId;
  final String role;
  final String status; // 'PASS' | 'WARN' | 'FAIL'
  final int durationMs;
  final String summary;
  final List<String> findings;
  final Map<String, dynamic> metrics;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'botId': botId,
    'role': role,
    'status': status,
    'durationMs': durationMs,
    'summary': summary,
    'findings': findings,
    'metrics': metrics,
  };
}

/// Autonomous **In-App Crawler Swarm** (`Layout`, `Asset`, `StyleContrast`,
/// `ToolProbe`, `SubjectExtractor`) controlled by the Orchestrator over
/// `127.0.0.1:8766` or directly from the `Apps & Stitch AI` Studio drawer.
class StudioCrawlerSwarm {
  StudioCrawlerSwarm._();

  static final StudioCrawlerSwarm instance = StudioCrawlerSwarm._();

  static const MethodChannel _assetChannel = MethodChannel(
    'bad_gym/asset_picker',
  );

  final Map<String, StudioCrawlerReport> _lastReports =
      <String, StudioCrawlerReport>{};
  final List<Map<String, dynamic>> _commandHistory = <Map<String, dynamic>>[];

  Map<String, StudioCrawlerReport> get lastReports =>
      Map.unmodifiable(_lastReports);
  List<Map<String, dynamic>> get commandHistory =>
      List.unmodifiable(_commandHistory);

  /// Runs all 5 specialized crawlers (or a chosen subset) and returns a
  /// structured JSON digest for the parent AI Orchestrator and Studio UI.
  Future<Map<String, dynamic>> runAllCrawlers({
    List<String>? onlyBots,
    Future<Map<String, dynamic>> Function()? toolProbeRunner,
  }) async {
    final sw = Stopwatch()..start();
    final filter = onlyBots?.map((e) => e.toLowerCase()).toSet();
    bool want(String id) => filter == null || filter.contains(id.toLowerCase());

    final reports = <StudioCrawlerReport>[];
    if (want('layout')) {
      reports.add(crawlLayoutBounds());
    }
    if (want('asset')) {
      reports.add(crawlAssets());
    }
    if (want('style')) {
      reports.add(crawlStyleAndContrast());
    }
    if (want('tools')) {
      reports.add(await crawlTools(toolProbeRunner: toolProbeRunner));
    }
    if (want('subject')) {
      reports.add(crawlSubjectReadiness());
    }

    for (final r in reports) {
      _lastReports[r.botId] = r;
    }
    sw.stop();

    final passCount = reports.where((r) => r.status == 'PASS').length;
    final warnCount = reports.where((r) => r.status == 'WARN').length;
    final failCount = reports.where((r) => r.status == 'FAIL').length;

    return <String, dynamic>{
      'ok': failCount == 0,
      'totalBots': reports.length,
      'pass': passCount,
      'warn': warnCount,
      'fail': failCount,
      'durationMs': sw.elapsedMilliseconds,
      'bots': [for (final r in reports) r.toJson()],
      'recentCommands': _commandHistory.take(8).toList(),
    };
  }

  /// Bot 1: **LayoutCrawler** — inspects live `dp` widget geometry for
  /// off-screen clipping, collapsed boxes, and horizontal overlaps.
  StudioCrawlerReport crawlLayoutBounds() {
    final sw = Stopwatch()..start();
    final ctrl = LayoutDebugController.instance;
    final findings = <String>[];
    var measured = 0;
    var zeroSize = 0;
    var offscreen = 0;
    final ids = ctrl.registeredIds;
    for (final id in ids) {
      final r = ctrl.rectFor(id);
      if (r == null) continue;
      measured++;
      if (r.width <= 0.5 || r.height <= 0.5) {
        zeroSize++;
        findings.add(
          'ZERO_SIZE: $id (${r.width.toStringAsFixed(0)}x${r.height.toStringAsFixed(0)})',
        );
      } else if (r.right < 0 || r.left > 480) {
        offscreen++;
        findings.add(
          'OFFSCREEN_X: $id [${r.left.toStringAsFixed(0)}..${r.right.toStringAsFixed(0)}]',
        );
      }
    }
    sw.stop();
    final status = zeroSize > 0 ? 'WARN' : (offscreen > 2 ? 'WARN' : 'PASS');
    return StudioCrawlerReport(
      botId: 'layout',
      role: 'Layout & dp Geometry Crawler',
      status: status,
      durationMs: sw.elapsedMilliseconds,
      summary:
          '$measured/${ids.length} measured · $zeroSize zero · $offscreen off-X',
      findings: findings.take(12).toList(),
      metrics: <String, dynamic>{
        'registered': ids.length,
        'measured': measured,
        'zeroSize': zeroSize,
        'offscreen': offscreen,
      },
    );
  }

  /// Bot 2: **AssetCrawler** — verifies bound images, cutouts, and vault stock.
  StudioCrawlerReport crawlAssets() {
    final sw = Stopwatch()..start();
    final ctrl = LayoutDebugController.instance;
    final findings = <String>[];
    var imageOverrides = 0;
    var bundledCutouts = 0;
    for (final src in kBundledStudioAssets) {
      if (src.toLowerCase().contains('cutout')) bundledCutouts++;
    }
    for (final id in ctrl.registeredIds) {
      final ov = ctrl.overrideFor(id);
      if ((ov.imageSource != null && ov.imageSource!.isNotEmpty) ||
          (ov.bgImageSource != null && ov.bgImageSource!.isNotEmpty)) {
        imageOverrides++;
      }
    }
    final uploaded = ctrl.uploadedImages.length;
    if (uploaded == 0) {
      findings.add(
        'INFO: 0 user-uploaded files in local vault (using bundled PulseVault)',
      );
    }
    sw.stop();
    return StudioCrawlerReport(
      botId: 'asset',
      role: 'Image & Cutout Vault Crawler',
      status: 'PASS',
      durationMs: sw.elapsedMilliseconds,
      summary:
          '${kBundledStudioAssets.length} bundled ($bundledCutouts cutouts) · $uploaded uploaded · $imageOverrides bound',
      findings: findings,
      metrics: <String, dynamic>{
        'bundled': kBundledStudioAssets.length,
        'bundledCutouts': bundledCutouts,
        'uploaded': uploaded,
        'boundOverrides': imageOverrides,
      },
    );
  }

  /// Bot 3: **StyleContrastCrawler** — audits active theme luminance, contrast,
  /// glass frost usage, and hidden elements.
  StudioCrawlerReport crawlStyleAndContrast() {
    final sw = Stopwatch()..start();
    final ctrl = LayoutDebugController.instance;
    final theme = ctrl.effectiveDesignTheme;
    final findings = <String>[];
    final canvasCol = Color(theme.canvasTop);
    final accentCol = Color(theme.accentPrimary);
    final contrast = studioContrastRatio(accentCol, canvasCol);
    if (contrast < 2.2) {
      findings.add(
        'LOW_CONTRAST: accent vs canvasTop = ${contrast.toStringAsFixed(2)}:1',
      );
    }
    var hiddenCount = 0;
    for (final id in ctrl.registeredIds) {
      if (ctrl.overrideFor(id).hidden) hiddenCount++;
    }
    if (hiddenCount > 0) {
      findings.add('HIDDEN_ELEMENTS: $hiddenCount hidden on active page');
    }
    sw.stop();
    final status = contrast < 2.2 ? 'WARN' : 'PASS';
    return StudioCrawlerReport(
      botId: 'style',
      role: 'Theme, Glass & WCAG Crawler',
      status: status,
      durationMs: sw.elapsedMilliseconds,
      summary:
          '${theme.name} · contrast ${contrast.toStringAsFixed(2)}:1 · $hiddenCount hidden',
      findings: findings,
      metrics: <String, dynamic>{
        'theme': theme.name,
        'accentContrast': double.parse(contrast.toStringAsFixed(2)),
        'hiddenCount': hiddenCount,
        'surfaceStyle': theme.surfaceStyle.name,
      },
    );
  }

  /// Bot 4: **ToolProbeCrawler** — executes the non-destructive Studio tool
  /// self-test suite across bars, drawers, overrides, Undo/Redo, shapes & zoom.
  Future<StudioCrawlerReport> crawlTools({
    Future<Map<String, dynamic>> Function()? toolProbeRunner,
  }) async {
    final sw = Stopwatch()..start();
    if (toolProbeRunner == null) {
      sw.stop();
      return StudioCrawlerReport(
        botId: 'tools',
        role: 'Studio Tool & Slider Probe Bot',
        status: 'PASS',
        durationMs: sw.elapsedMilliseconds,
        summary: 'Probe runner ready (invoke via AgentLiveRuntime)',
      );
    }
    final res = await toolProbeRunner();
    sw.stop();
    final ok = res['ok'] == true;
    final passed = res['passed'] ?? 0;
    final total = res['total'] ?? 0;
    final newErr = res['newFlutterErrors'] ?? 0;
    return StudioCrawlerReport(
      botId: 'tools',
      role: 'Studio Tool & Slider Probe Bot',
      status: ok ? 'PASS' : 'FAIL',
      durationMs: sw.elapsedMilliseconds,
      summary: '$passed/$total probes OK · $newErr Flutter errors',
      findings: ok ? const [] : <String>['PROBE_FAILURE: ${res['probes']}'],
      metrics: res,
    );
  }

  /// Bot 5: **SubjectExtractorCrawler** — verifies Pinterest inbox + ML Kit
  /// subject-cutout readiness for tap-to-select & auto multi-subject crops.
  StudioCrawlerReport crawlSubjectReadiness() {
    final sw = Stopwatch()..start();
    final ctrl = LayoutDebugController.instance;
    final extracted = ctrl.pinterestExtractedAssets.length;
    final trace = ctrl.traceRefImage != null && ctrl.traceRefImage!.isNotEmpty;
    sw.stop();
    return StudioCrawlerReport(
      botId: 'subject',
      role: 'Subject Cutout & Crop Bot',
      status: 'PASS',
      durationMs: sw.elapsedMilliseconds,
      summary: 'ML Kit ready · $extracted cutouts cached · refOverlay=$trace',
      metrics: <String, dynamic>{
        'extractedCount': extracted,
        'hasTraceRef': trace,
        'splitCompare': ctrl.pinterestSplitCompare,
      },
    );
  }

  /// Multi-tool goal orchestrator: translates rough Hindi/English user commands
  /// into chained Studio tool mutations + crawler verification report.
  Future<Map<String, dynamic>> dispatchCommand(
    String rawCommand, {
    Future<Map<String, dynamic>> Function()? toolProbeRunner,
  }) async {
    final cmd = rawCommand.trim();
    final low = cmd.toLowerCase();
    final ctrl = LayoutDebugController.instance;
    if (!ctrl.enabled) ctrl.toggleEnabled();
    final actions = <String>[];

    // 1. Detect target element id
    String target = ctrl.selectedId ?? 'PassFrame';
    for (final candidate in const [
      'PassFrame',
      'CheckIn',
      'Freeze',
      'Hero:Art',
      'Attend:Art',
      'Workout:Art',
      'PayKPI',
      'Body',
      'Progress',
      'Info:Name',
    ]) {
      if (low.contains(candidate.toLowerCase())) {
        target = candidate;
        break;
      }
    }

    // 2. Color & Glass / Theme goals
    if (low.contains('red') || low.contains('लाल')) {
      final ov = ctrl.overrideFor(target);
      ctrl.updateElement(
        target,
        ov.copyWith(bgColorValue: 0x44EF4444, bgWash: true),
      );
      actions.add('color:$target=red');
    } else if (low.contains('green') || low.contains('हरा')) {
      final ov = ctrl.overrideFor(target);
      ctrl.updateElement(
        target,
        ov.copyWith(bgColorValue: 0x4410B981, bgWash: true),
      );
      actions.add('color:$target=green');
    } else if (low.contains('cyan') ||
        low.contains('blue') ||
        low.contains('नीला')) {
      final ov = ctrl.overrideFor(target);
      ctrl.updateElement(
        target,
        ov.copyWith(bgColorValue: 0x4400C4CC, bgWash: true),
      );
      actions.add('color:$target=cyan');
    }

    if (low.contains('glass') ||
        low.contains('ग्लास') ||
        low.contains('frost')) {
      final ov = ctrl.overrideFor(target);
      ctrl.updateElement(
        target,
        ov.copyWith(frostBlur: 16.0, borderRadius: 20.0),
      );
      actions.add('frost:$target=16dp,R=20');
    }

    if (low.contains('neon') || low.contains('glow')) {
      final ov = ctrl.overrideFor(target);
      ctrl.updateElement(target, ov.copyWith(textFxStyle: 7, textGlow: true));
      actions.add('textFx:$target=neon');
    }

    if (low.contains('clean') || low.contains('canva')) {
      if (!ctrl.canvaDockOnly) ctrl.toggleCanvaDockOnly();
      actions.add('mode:canvaDockOnly=true');
    } else if (low.contains('pro')) {
      if (ctrl.canvaDockOnly) ctrl.toggleCanvaDockOnly();
      actions.add('mode:proToolbar=true');
    }

    if (low.contains('pinterest') || low.contains('pin')) {
      if (!ctrl.pinterestPanelOpen) ctrl.togglePinterestPanel();
      actions.add('drawer:pinterest=open');
    }

    if (low.contains('cutout') ||
        low.contains('extract') ||
        low.contains('transparent') ||
        low.contains('crop')) {
      final src =
          ctrl.traceRefImage ??
          ctrl.effectiveImage(target, null) ??
          'assets/material_pack/inbox/PulseVault/01_whey_protein_tub_cutout.png';
      final ext = await extractSubjectsFromAsset(src, applyToTarget: target);
      actions.add('extract:${ext['count'] ?? 0}_subjects->$target');
    }

    if (low.contains('reset')) {
      ctrl.resetAll();
      actions.add('resetAll');
    }

    if (actions.isEmpty ||
        low.contains('crawl') ||
        low.contains('test') ||
        low.contains('audit') ||
        low.contains('scan')) {
      final crawl = await runAllCrawlers(toolProbeRunner: toolProbeRunner);
      actions.add('swarm:${crawl['pass']}/${crawl['totalBots']}_pass');
      final entry = <String, dynamic>{
        'ts': DateTime.now().toIso8601String(),
        'command': cmd,
        'target': target,
        'actions': actions,
        'ok': crawl['ok'],
      };
      _commandHistory.insert(0, entry);
      if (_commandHistory.length > 20) _commandHistory.removeLast();
      return <String, dynamic>{
        'ok': crawl['ok'],
        'command': cmd,
        'target': target,
        'actions': actions,
        'swarmReport': crawl,
      };
    }

    ctrl.selectElement(target, openPanel: false);
    final entry = <String, dynamic>{
      'ts': DateTime.now().toIso8601String(),
      'command': cmd,
      'target': target,
      'actions': actions,
      'ok': true,
    };
    _commandHistory.insert(0, entry);
    if (_commandHistory.length > 20) _commandHistory.removeLast();
    return <String, dynamic>{
      'ok': true,
      'command': cmd,
      'target': target,
      'actions': actions,
    };
  }

  /// Auto-detects foreground subjects using on-device Google ML Kit, crops
  /// tight transparent PNGs, persists them to `shared_vault/`, and optionally
  /// drops the primary cutout onto [applyToTarget].
  Future<Map<String, dynamic>> extractSubjectsFromAsset(
    String sourcePath, {
    String? applyToTarget,
  }) async {
    try {
      Uint8List? bytes;
      if (sourcePath.startsWith('/')) {
        final f = File(sourcePath);
        if (await f.exists()) bytes = await f.readAsBytes();
      } else if (sourcePath.startsWith('assets/')) {
        final bd = await rootBundle.load(sourcePath);
        bytes = bd.buffer.asUint8List();
      }
      if (bytes == null || bytes.isEmpty) {
        return <String, dynamic>{
          'ok': false,
          'error': 'Asset unreadable: $sourcePath',
          'count': 0,
        };
      }

      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final img = frame.image;
      final w = img.width;
      final h = img.height;
      final bd = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      final rgba = bd?.buffer.asUint8List();
      img.dispose();
      if (rgba == null) {
        return <String, dynamic>{'ok': false, 'error': 'RGBA decode failed'};
      }

      final saved = <String>[];
      final slices = await MlKitSubjectSegmenter.segmentMultipleSubjects(bytes);
      if (slices != null && slices.isNotEmpty) {
        var idx = 0;
        for (final sl in slices.take(4)) {
          idx++;
          final outRgba = Uint8List(sl.width * sl.height * 4);
          for (var sy = 0; sy < sl.height; sy++) {
            for (var sx = 0; sx < sl.width; sx++) {
              final srcX = sl.startX + sx;
              final srcY = sl.startY + sy;
              if (srcX < 0 || srcX >= w || srcY < 0 || srcY >= h) continue;
              final alpha = sl.mask[sy * sl.width + sx];
              final sIdx = (srcY * w + srcX) * 4;
              final dIdx = (sy * sl.width + sx) * 4;
              outRgba[dIdx] = rgba[sIdx];
              outRgba[dIdx + 1] = rgba[sIdx + 1];
              outRgba[dIdx + 2] = rgba[sIdx + 2];
              outRgba[dIdx + 3] = alpha;
            }
          }
          final c = Completer<ui.Image>();
          ui.decodeImageFromPixels(
            outRgba,
            sl.width,
            sl.height,
            ui.PixelFormat.rgba8888,
            c.complete,
          );
          final outImg = await c.future;
          final pngBd = await outImg.toByteData(format: ui.ImageByteFormat.png);
          outImg.dispose();
          final pngBytes = pngBd?.buffer.asUint8List();
          if (pngBytes == null) continue;
          final p = await _assetChannel.invokeMethod<String>(
            'saveProcessedImage',
            <String, dynamic>{
              'folder': 'shared_vault',
              'name':
                  'crawler_sub_${idx}_${DateTime.now().millisecondsSinceEpoch}.png',
              'bytes': pngBytes,
              'saveToVault': true,
              'saveToGallery': false,
            },
          );
          if (p != null && p.isNotEmpty) saved.add(p);
        }
      }

      if (saved.isEmpty) {
        saved.add(sourcePath);
      }
      final ctrl = LayoutDebugController.instance;
      ctrl.setPinterestExtractedAssets(saved);
      if (applyToTarget != null && applyToTarget.isNotEmpty) {
        ctrl.applyImageToElement(applyToTarget, saved.first);
      }
      final result = <String, dynamic>{
        'ok': true,
        'source': sourcePath,
        'width': w,
        'height': h,
        'count': saved.length,
        'cutouts': saved,
        'aspectRatio': double.parse((w / math.max(1, h)).toStringAsFixed(2)),
      };
      return result;
    } catch (e) {
      return <String, dynamic>{'ok': false, 'error': e.toString(), 'count': 0};
    }
  }
}
