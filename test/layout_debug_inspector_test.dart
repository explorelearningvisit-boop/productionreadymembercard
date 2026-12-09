import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/main.dart';
import 'package:bad_gym_member_intelligence/widgets/layout_debug_inspector.dart';

void main() {
  tearDown(() {
    final ctrl = LayoutDebugController.instance;
    if (ctrl.enabled) ctrl.toggleEnabled();
    ctrl.resetAll();
  });

  testWidgets(
    'Figma debug mode toggles bounds, grid, and live tuner without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();

      // Verify PaymentShakerPromoBanner renders only one promo cutout (no duplicate).
      expect(
        find.byKey(
          const ValueKey(
            'pop-assets/material_pack/inbox/PulseVault/upi_phone_coins_cutout.png',
          ),
        ),
        findsOneWidget,
      );

      expect(find.text('DBG'), findsOneWidget);
      expect(find.text('Grid:ON'), findsNothing);

      await tester.tap(find.text('DBG'));
      await tester.pump();
      await tester.pump();

      expect(find.text('DBG:ON'), findsOneWidget);
      expect(find.text('Grid'), findsOneWidget);
      expect(find.text('Box'), findsOneWidget);
      expect(find.text('Layers'), findsOneWidget);
      expect(find.text('Tune'), findsOneWidget);

      // Enable all tags temporarily so every element tag renders & measures.
      await tester.tap(find.text('Tags:Sel'));
      await tester.pump();
      expect(find.text('Tags:All'), findsOneWidget);

      // Component size tags should be visible.
      expect(find.textContaining('CheckIn '), findsOneWidget);
      expect(find.textContaining('Freeze '), findsOneWidget);
      expect(find.textContaining('Pay+Promo '), findsOneWidget);
      expect(find.textContaining('Progress '), findsOneWidget);
      expect(find.textContaining('Attend '), findsOneWidget);
      expect(find.textContaining('Workout:Val '), findsOneWidget);
      expect(find.textContaining('PayKPI:Val '), findsOneWidget);
      expect(find.textContaining('PlanPill '), findsOneWidget);
      expect(find.textContaining('StatusPill '), findsOneWidget);
      expect(find.textContaining('PerfAd '), findsOneWidget);
      expect(find.textContaining('Rail '), findsOneWidget);
      expect(find.textContaining('RailAd '), findsOneWidget);
      expect(find.textContaining('Workspace '), findsOneWidget);

      // Open live tuner panel and adjust values via controller.
      await tester.tap(find.text('Tune'));
      await tester.pump();
      expect(find.text('Live Layout Tuner'), findsOneWidget);

      // Select StatusPill and rename Active -> Inactive + Copy/Paste Style between Workout:Val and PayKPI:Val.
      LayoutDebugController.instance.selectElement('StatusPill');
      await tester.pump();
      expect(find.text('Box/BG'), findsOneWidget);
      expect(find.text('Icon'), findsOneWidget);
      LayoutDebugController.instance.updateElement(
        'StatusPill',
        const ElementOverride(
          textOverride: 'Inactive',
          iconName: 'close',
          bgColorValue: 0xFFEF4444,
        ),
      );
      await tester.pump();
      expect(find.text('Inactive'), findsOneWidget);

      LayoutDebugController.instance.updateElement(
        'Workout:Val',
        const ElementOverride(fontSizeDelta: 3.0, textColorValue: 0xFF8B5CF6),
      );
      LayoutDebugController.instance.copyStyle('Workout:Val');
      LayoutDebugController.instance.pasteStyle('PayKPI:Val');
      await tester.pump();
      expect(
        LayoutDebugController.instance.overrideFor('PayKPI:Val').textColorValue,
        0xFF8B5CF6,
      );

      // Layers panel opens and lists registered layers.
      await tester.tap(find.text('Layers'));
      await tester.pump();
      expect(find.textContaining('All Layers ('), findsOneWidget);

      // Select an element in studio mode and edit text, image, animation, and position.
      LayoutDebugController.instance.selectElement('Info');
      await tester.pump();
      expect(find.text('Move/Size'), findsOneWidget);
      expect(find.text('Text'), findsOneWidget);
      expect(find.text('Box/BG'), findsOneWidget);
      expect(find.text('Img/Anim'), findsOneWidget);

      LayoutDebugController.instance.updateElement(
        'Info',
        const ElementOverride(
          dx: 8.0,
          dy: -4.0,
          scale: 1.08,
          textOverride: 'Ashwani Pro',
          animType: DebugAnimType.pulse,
          animSpeed: 1.5,
        ),
      );
      await tester.pump();
      expect(find.text('Ashwani Pro'), findsOneWidget);

      // Test asset swap & removal on PromoGfx.
      LayoutDebugController.instance.applyImageToElement(
        'PromoGfx',
        'assets/material_pack/inbox/PulseVault/04_purple_shaker.webp',
      );
      await tester.pump();
      expect(
        find.byKey(
          const ValueKey(
            'pop-assets/material_pack/inbox/PulseVault/upi_phone_coins_cutout.png',
          ),
        ),
        findsOneWidget,
      );
      LayoutDebugController.instance.removeImageFromElement('PromoGfx');
      await tester.pump();

      // Open Assets tray.
      await tester.tap(find.text('Assets'));
      await tester.pump();
      expect(find.text('Upload PNG/ZIP'), findsOneWidget);

      LayoutDebugController.instance.update(
        fontScale: 1.15,
        borderWidthDelta: 1.0,
        radiusDelta: 4.0,
        graphicScale: 1.25,
        graphicOffsetX: 6.0,
        graphicOffsetY: -6.0,
        animSpeed: 2.0,
        topStripHeightDelta: 12.0,
        railWidthDelta: 8.0,
      );
      await tester.pump();
      await tester.pump();

      // Toggle off restores normal clean UI (with no debug chrome).
      await tester.tap(find.text('DBG:ON'));
      await tester.pump();
      expect(find.text('DBG'), findsOneWidget);
      expect(find.text('Live Layout Tuner'), findsNothing);
      expect(find.text('Upload PNG/ZIP'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('repeat tap cycles out of the innermost layer and drag moves the '
      'measured rect exactly once (b38)', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const BadGymApp());
    await tester.pump();
    final ctrl = LayoutDebugController.instance;
    await tester.tap(find.text('DBG'));
    await tester.pump();
    await tester.pump();

    final rect = ctrl.rectFor('PayKPI');
    expect(rect, isNotNull, reason: 'PayKPI must be measured on screen');
    final center = rect!.center;

    // First tap selects the whole component.
    ctrl.selectAtPosition(center);
    final first = ctrl.selectedId;
    expect(first, isNotNull);
    expect(first, startsWith('PayKPI'));

    // Repeating the same spot drills inward, then must cycle back out to
    // the component instead of staying trapped on the innermost layer.
    var cycledBack = false;
    for (var i = 0; i < 6; i++) {
      ctrl.selectAtPosition(center);
      if (ctrl.selectedId == first) {
        cycledBack = true;
        break;
      }
      expect(ctrl.selectedId, isNotNull);
    }
    expect(
      cycledBack,
      isTrue,
      reason: 'repeat tap at innermost layer must return to $first',
    );

    // Drag regression: the measured rect must follow the finger delta
    // once (the old mirroring double-counted dx/dy and stranded taps on
    // a ghost rect). Tolerance absorbs the 6dp centre snap guide.
    ctrl.selectElement(first);
    await tester.pump();
    final before = ctrl.rectFor(first!)!;
    ctrl.beginCanvasDrag(before.center);
    ctrl.canvasDragUpdate(const Offset(24, 16));
    ctrl.canvasDragUpdate(const Offset(6, 4));
    ctrl.endCanvasDrag();
    await tester.pump();
    await tester.pump();
    final after = ctrl.rectFor(first)!;
    expect(after.center.dx - before.center.dx, closeTo(30, 6));
    expect(after.center.dy - before.center.dy, closeTo(20, 6));
    expect(ctrl.overrideFor(first).dx, closeTo(30, 6));
    expect(tester.takeException(), isNull);
  });

  test('shape duplicate/z-order and effect fields round-trip (b38)', () {
    final ctrl = LayoutDebugController.instance;
    final shape = ctrl.addShape(StudioShapeKind.ellipse);
    final copy = ctrl.duplicateShape(shape.id);
    expect(copy, isNotNull);
    expect(copy!.id, isNot(equals(shape.id)));
    expect(ctrl.shapes.length, 2);

    // Later shapes paint on top; sending the copy backward swaps the stack.
    ctrl.moveShapeInStack(copy.id, forward: false);
    expect(ctrl.shapes.first.id, copy.id);

    const ov = ElementOverride(
      rotationDeg: 15,
      shadowBlur: 8,
      shadowColorValue: 0xFF000000,
      pressScale: 0.94,
      zLayer: 1,
    );
    final restored = ElementOverride.fromJson(ov.toJson());
    expect(restored.rotationDeg, 15);
    expect(restored.shadowBlur, 8);
    expect(restored.shadowColorValue, 0xFF000000);
    expect(restored.pressScale, 0.94);
    expect(restored.zLayer, 1);
    expect(restored.isDefault, isFalse);
    ctrl.resetAll();
  });

  test('asset folders: sanitize, derive, upload target, blur (b39)', () {
    // Folder names can never escape the library root.
    expect(LayoutDebugController.sanitizeAssetFolder('../Evil'), '_Evil');
    expect(
      LayoutDebugController.sanitizeAssetFolder('My Posters!'),
      'My_Posters_',
    );
    expect(LayoutDebugController.sanitizeAssetFolder('...'), '');
    expect(LayoutDebugController.sanitizeAssetFolder(''), '');

    // Folder key = first segment below uploaded_assets/.
    expect(
      LayoutDebugController.folderOfUploaded('/x/files/uploaded_assets/a.png'),
      '',
    );
    expect(
      LayoutDebugController.folderOfUploaded(
        '/x/files/uploaded_assets/Posters/a.png',
      ),
      'Posters',
    );
    expect(LayoutDebugController.folderOfUploaded('/assets/pic.png'), '');

    // Default view is All; uploads land in Root (folder '').
    final ctrl = LayoutDebugController.instance;
    expect(ctrl.showingAllAssetFolders, isTrue);
    expect(ctrl.uploadTargetFolder, '');
    ctrl.selectAssetFolder('Posters');
    expect(ctrl.uploadTargetFolder, 'Posters');
    expect(ctrl.showingAllAssetFolders, isFalse);
    ctrl.selectAssetFolder(LayoutDebugController.allAssetFoldersKey);

    // Repeat-grid tiles the original + 5 copies for 3 rows x 2 cols.
    final shape = ctrl.addShape(StudioShapeKind.rect);
    final before = ctrl.shapes.length;
    final made = ctrl.repeatShapeGrid(shape.id, rows: 3, cols: 2);
    expect(made.length, 5);
    expect(ctrl.shapes.length, before + 5);
    expect(made.map((s) => s.id).toSet().length, 5);

    // Blur round-trips through JSON and counts as a real override.
    const ov = ElementOverride(blur: 6);
    final restored = ElementOverride.fromJson(ov.toJson());
    expect(restored.blur, 6);
    expect(restored.isDefault, isFalse);
    ctrl.resetAll();
  });
}
