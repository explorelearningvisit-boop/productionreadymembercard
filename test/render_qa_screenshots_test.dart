import 'dart:io';
import 'dart:ui' as ui;

import 'package:bad_gym_member_intelligence/main.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_controller.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadBundleFont(String family, List<String> assets) async {
  final loader = FontLoader(family);
  for (final path in assets) {
    loader.addFont(rootBundle.load(path));
  }
  await loader.load();
}

Future<void> _loadMaterialIcons() async {
  final flutterRoot =
      Platform.environment['FLUTTER_ROOT'] ?? '/root/tools/adev-bin';
  final candidates = [
    '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '/opt/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ];
  for (final path in candidates) {
    final f = File(path);
    if (f.existsSync()) {
      final bytes = await f.readAsBytes();
      final loader = FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
      return;
    }
  }
}

Future<void> _captureBoundaryPng(
  WidgetTester tester,
  GlobalKey key,
  String outPath,
) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 2.0);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  if (byteData == null) {
    throw StateError('Failed to encode PNG for $outPath');
  }
  final file = File(outPath);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(byteData.buffer.asUint8List(), flush: true);
}

void main() {
  final shouldWrite = Platform.environment['BADGYM_CAPTURE_QA'] == '1';

  testWidgets(
    'render Neon Leather Cyber + Studio Toolbar QA frames cleanly without overflow',
    (tester) async {
      await _loadBundleFont('PlusJakartaSans', [
        'assets/fonts/PlusJakartaSans-Regular.ttf',
        'assets/fonts/PlusJakartaSans-Medium.ttf',
        'assets/fonts/PlusJakartaSans-SemiBold.ttf',
        'assets/fonts/PlusJakartaSans-Bold.ttf',
        'assets/fonts/PlusJakartaSans-ExtraBold.ttf',
      ]);
      await tester.runAsync(_loadMaterialIcons);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      final neon = kAllBuiltinDesignThemes.firstWhere(
        (t) => t.name == 'Neon Leather Cyber',
      );
      ctrl.applyDesignTheme(neon);

      final captureKey = GlobalKey();
      for (final spec in const [
        (
          name: 'dashboard_360x780',
          size: Size(360, 780),
          openStudio: false,
          collapse: false,
        ),
        (
          name: 'dashboard_collapsed_360x780',
          size: Size(360, 780),
          openStudio: false,
          collapse: true,
        ),
        (
          name: 'dashboard_320x640',
          size: Size(320, 640),
          openStudio: false,
          collapse: false,
        ),
        (
          name: 'studio_open_360x780',
          size: Size(360, 780),
          openStudio: true,
          collapse: false,
        ),
      ]) {
        tester.view.physicalSize = spec.size;
        tester.view.devicePixelRatio = 1.0;
        if (spec.openStudio && !ctrl.enabled) {
          ctrl.toggleEnabled();
          ctrl.selectElement('CheckIn', openPanel: true);
        } else if (!spec.openStudio && ctrl.enabled) {
          ctrl.toggleEnabled();
        }
        await tester.pumpWidget(
          RepaintBoundary(key: captureKey, child: const BadGymApp()),
        );
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 160));
        });
        await tester.pump(const Duration(milliseconds: 160));
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 120));
        });
        await tester.pump(const Duration(milliseconds: 120));
        if (spec.collapse) {
          final btn = find.byIcon(Icons.keyboard_arrow_up_rounded);
          if (btn.evaluate().isNotEmpty) {
            await tester.tap(btn.first);
            await tester.pump(const Duration(milliseconds: 180));
          }
        }
        expect(tester.takeException(), isNull);
        if (shouldWrite) {
          await tester.runAsync(() async {
            await _captureBoundaryPng(
              tester,
              captureKey,
              'build/qa_screenshots/${spec.name}.png',
            );
          });
        }
      }

      // Also capture Frosted Crystal Obsidian (with collapsed & expanded modes) for pixel inspection.
      if (ctrl.enabled) ctrl.toggleEnabled();
      final frost = kAllBuiltinDesignThemes.firstWhere(
        (t) => t.name == 'Frosted Crystal Obsidian',
      );
      ctrl.applyDesignTheme(frost);
      ctrl.setPanelOpacity(0.36);
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(
        RepaintBoundary(key: captureKey, child: const BadGymApp()),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 160));
      });
      await tester.pump(const Duration(milliseconds: 160));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 120));
      });
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
      if (shouldWrite) {
        await tester.runAsync(() async {
          await _captureBoundaryPng(
            tester,
            captureKey,
            'build/qa_screenshots/frosted_glass_360x780.png',
          );
        });
      }

      ctrl.resetAll();
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    },
  );
}
