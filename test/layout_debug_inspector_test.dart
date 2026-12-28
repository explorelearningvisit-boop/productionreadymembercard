import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/main.dart';
import 'package:bad_gym_member_intelligence/services/ai_alert_service.dart';
import 'package:bad_gym_member_intelligence/studio_editor/pro_studio_engines.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_onnx_ai_engine.dart';
import 'package:bad_gym_member_intelligence/theme/dashboard_glass_surface.dart';
import 'package:bad_gym_member_intelligence/widgets/ambient_motion.dart';
import 'package:bad_gym_member_intelligence/widgets/layout_debug_inspector.dart';
import 'package:bad_gym_member_intelligence/widgets/ui_ux_feature_widgets.dart';

void main() {
  tearDown(() {
    final ctrl = LayoutDebugController.instance;
    if (ctrl.enabled) ctrl.toggleEnabled();
    ctrl.resetAll();
  });

  test(
    'owner reference themes are one-to-one, serializable, and asset-backed',
    () {
      expect(kOwnerReferenceImageThemes, hasLength(55));
      expect(
        kOwnerReferenceImageThemes
            .map((theme) => theme.referenceAsset)
            .whereType<String>(),
        hasLength(55),
      );
      expect(
        kOwnerReferenceImageThemes.where(
          (theme) => theme.foregroundAsset != null,
        ),
        hasLength(9),
      );
      for (final theme in kOwnerReferenceImageThemes) {
        final restored = StudioDesignTheme.fromJson(theme.toJson());
        expect(restored.name, theme.name);
        expect(restored.referenceAsset, theme.referenceAsset);
        expect(restored.motionPreset, theme.motionPreset);
        expect(restored.assetKind, theme.assetKind);
      }
    },
  );

  test(
    'owner theme applies visual tokens and verified art without poster wallpaper',
    () {
      final ctrl = LayoutDebugController.instance;
      final theme = kOwnerReferenceImageThemes.firstWhere(
        (item) => item.foregroundAsset != null,
      );
      ctrl.applyDesignTheme(theme);
      expect(ctrl.activeDesignThemeName, theme.name);
      expect(ctrl.dashboardBgImage, isNull);
      expect(ctrl.activeThemeMotionPreset, isNot(StudioThemeMotionPreset.none));
      expect(ctrl.overrideFor('PromoGfx').imageSource, theme.foregroundAsset);
      ctrl.undo();
      expect(ctrl.dashboardBgImage, isNull);
    },
  );

  test('Training Floor Graphite uses a restrained, consistent palette', () {
    final ctrl = LayoutDebugController.instance;
    final theme = kAllBuiltinDesignThemes.firstWhere(
      (item) => item.name == 'Training Floor Graphite',
    );
    ctrl.applyDesignTheme(theme);
    expect(ctrl.activeDesignThemeName, theme.name);
    expect(theme.canvasTop, 0xFF151A1E);
    expect(theme.accentPrimary, 0xFFB7E445);
    expect(
      theme.kpiColors.every((value) => Color(value).computeLuminance() < 0.06),
      isTrue,
    );
    expect(theme.rimGlowIntensity, lessThan(0.2));
    expect(theme.textEffectMode, StudioTextEffectMode.flat);
    expect(StudioDesignTheme.fromJson(theme.toJson()).name, theme.name);
  });

  testWidgets('matte default workspace skips full-panel glass blur', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final ctrl = LayoutDebugController.instance;
    ctrl.resetAll();
    await tester.pumpWidget(const BadGymApp());
    await tester.pump();
    ctrl.applyDesignTheme(
      kAllBuiltinDesignThemes.firstWhere(
        (theme) => theme.surfaceStyle == StudioSurfaceStyle.glass,
      ),
    );
    await tester.pump();
    expect(
      find.byKey(const ValueKey('workspace-glass-backdrop')),
      findsOneWidget,
    );
    ctrl.applyDesignTheme(
      kAllBuiltinDesignThemes.firstWhere(
        (theme) => theme.name == 'Training Floor Graphite',
      ),
    );
    await tester.pump();
    expect(
      find.byKey(const ValueKey('workspace-glass-backdrop')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('every Studio motion preset renders and disposes cleanly', (
    tester,
  ) async {
    for (final preset in DebugAnimType.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: false),
            child: Center(
              child: StudioAnimWrapper(
                animType: preset,
                speed: 1,
                child: const SizedBox(
                  key: ValueKey('studio-motion-probe'),
                  width: 32,
                  height: 32,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 650));
      expect(
        find.byKey(const ValueKey('studio-motion-probe')),
        findsOneWidget,
        reason: 'Preset ${preset.name} must keep its child mounted',
      );
      expect(tester.takeException(), isNull, reason: preset.name);
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 20));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Figma debug mode toggles bounds, grid, and live tuner without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const BadGymApp());
    await tester.pump();

    // Owner b162: PromoGfx slide 0 starts with 3D shopping cart & parcels cutout.
    expect(
      find.byKey(
        const ValueKey(
          'pop-assets/material_pack/inbox/PulseVault/shopping_cart_parcels_3d_cutout.png',
        ),
      ),
      findsOneWidget,
    );

    expect(find.byKey(const ValueKey('studio-toggle-button')), findsOneWidget);
    expect(find.text('Grid:ON'), findsNothing);

    await tester.ensureVisible(
      find.byKey(const ValueKey('studio-toggle-button')),
    );
    await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const ValueKey('studio-toggle-button')), findsOneWidget);
    expect(find.text('Grid'), findsOneWidget);
    expect(find.text('Box'), findsOneWidget);
    expect(find.text('Layers'), findsOneWidget);
    expect(find.text('Tune'), findsOneWidget);

    // Enable all tags temporarily so every element tag renders & measures.
    await tester.ensureVisible(find.text('Tags:Sel'));
    await tester.tap(find.text('Tags:Sel'));
    await tester.pump();
    expect(find.text('Tags:All'), findsOneWidget);

    // Toolbar tap path must really enable/disable canvas zoom and cycle the
    // responsive viewport, not just render the corresponding pills.
    await tester.ensureVisible(find.text('Zoom'));
    await tester.tap(find.text('Zoom'));
    await tester.pump();
    expect(LayoutDebugController.instance.canvasZoomEnabled, isTrue);
    expect(find.text('Zoom:ON'), findsOneWidget);
    await tester.ensureVisible(find.text('Zoom:ON'));
    await tester.tap(find.text('Zoom:ON'));
    await tester.pump();
    expect(LayoutDebugController.instance.canvasZoomEnabled, isFalse);

    await tester.ensureVisible(find.text('W:Auto'));
    await tester.tap(find.text('W:Auto'));
    await tester.pump();
    expect(LayoutDebugController.instance.previewWidth, 320);
    expect(find.text('W:320'), findsOneWidget);
    await tester.ensureVisible(find.text('W:320'));
    await tester.tap(find.text('W:320'));
    await tester.pump();
    expect(LayoutDebugController.instance.previewWidth, 360);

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
    // Performance banner is OFF by default (shown only when toggled ON);
    // rail mini-ad stays gone.
    expect(find.textContaining('PerfAd '), findsNothing);
    LayoutDebugController.instance.setShowBottomPromoBanner(true);
    await tester.pump();
    expect(find.textContaining('PerfAd '), findsOneWidget);
    LayoutDebugController.instance.setShowBottomPromoBanner(false);
    await tester.pump();
    expect(find.textContaining('Rail '), findsOneWidget);
    expect(find.textContaining('RailAd '), findsNothing);
    expect(find.textContaining('Workspace '), findsOneWidget);

    // Open live tuner panel and adjust values via controller.
    await tester.ensureVisible(find.text('Tune'));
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
    await tester.ensureVisible(find.text('Layers'));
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
    // Owner b162: PromoGfx slide 0 starts with 3D shopping cart & parcels cutout.
    expect(
      find.byKey(
        const ValueKey(
          'pop-assets/material_pack/inbox/PulseVault/shopping_cart_parcels_3d_cutout.png',
        ),
      ),
      findsOneWidget,
    );
    LayoutDebugController.instance.removeImageFromElement('PromoGfx');
    await tester.pump();

    // Open Assets tray.
    await tester.ensureVisible(find.text('Assets'));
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
    await tester.ensureVisible(
      find.byKey(const ValueKey('studio-toggle-button')),
    );
    await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
    await tester.pump();
    expect(find.byKey(const ValueKey('studio-toggle-button')), findsOneWidget);
    expect(find.text('Live Layout Tuner'), findsNothing);
    expect(find.text('Upload PNG/ZIP'), findsNothing);
    expect(tester.takeException(), isNull);
  });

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
    await tester.ensureVisible(
      find.byKey(const ValueKey('studio-toggle-button')),
    );
    await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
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

  test('overlapping overflow hit areas do not steal an exact image tap', () {
    final ctrl = LayoutDebugController.instance;
    if (!ctrl.enabled) ctrl.toggleEnabled();
    ctrl.registerElement('PhotoA:Art');
    ctrl.registerElement('PhotoB:Art');
    ctrl.reportRect('PhotoA:Art', const Rect.fromLTRB(0, 0, 100, 100));
    ctrl.reportRect('PhotoB:Art', const Rect.fromLTRB(110, 0, 210, 100));

    // This point is inside PhotoA and within PhotoB's overflow allowance.
    // The exact image must win over a later-registered neighbour.
    ctrl.selectAtPosition(const Offset(95, 50));
    expect(ctrl.selectedId, 'PhotoA:Art');

    // These are synthetic bounds without mounted DebugBoundsTags, so release
    // them explicitly instead of leaving stale global hit-test entries.
    ctrl.releaseElement('PhotoA:Art');
    ctrl.releaseElement('PhotoB:Art');
    ctrl.resetAll();
  });

  test('active image layer drag and pinch change the image, not its host', () {
    final ctrl = LayoutDebugController.instance;
    ctrl.selectElement('PayKPI', openPanel: false);
    ctrl.reportRect('PayKPI', const Rect.fromLTRB(0, 0, 100, 100));
    final layer = ctrl.addImageLayer('PayKPI', 'assets/test.png');

    ctrl.beginCanvasGesture(const Offset(50, 50));
    ctrl.canvasGestureUpdate(const Offset(12, 7), 1.0, 1);
    ctrl.endCanvasGesture();
    var active = ctrl.overrideFor('PayKPI').extraImages.single;
    expect(active.dx, 12);
    expect(active.dy, 7);
    expect(ctrl.overrideFor('PayKPI').dx, 0);
    expect(ctrl.overrideFor('PayKPI').dy, 0);

    ctrl.beginCanvasGesture(const Offset(50, 50));
    ctrl.canvasGestureUpdate(Offset.zero, 1.5, 2);
    ctrl.endCanvasGesture();
    active = ctrl.overrideFor('PayKPI').extraImages.single;
    expect(active.scale, closeTo(1.5, 0.001));

    ctrl.selectLayerId(layer.id);
    expect(
      ctrl.resizeSelectedImageSlotFromDrag(
        'PayKPI',
        const Offset(20, 0),
        const Size(100, 100),
        horizontalSign: 1,
        verticalSign: 0,
      ),
      isTrue,
    );
    expect(
      ctrl.overrideFor('PayKPI').extraImages.single.scale,
      closeTo(1.8, 0.01),
    );
    ctrl.releaseElement('PayKPI');
    ctrl.resetAll();
  });

  test('b90 smart groups: KPI row and check-in/freeze move as one', () {
    final ctrl = LayoutDebugController.instance;
    expect(
      ctrl.componentGroupPeers('Attend'),
      containsAll(<String>['Workout', 'PayKPI', 'Body']),
    );
    expect(ctrl.componentGroupPeers('CheckIn'), <String>['Freeze']);
    expect(ctrl.componentGroupPeers('StatusPill'), isEmpty);

    ctrl.nudgeElement('Attend', 6, -4);
    for (final id in const ['Attend', 'Workout', 'PayKPI', 'Body']) {
      expect(ctrl.overrideFor(id).dx, 6, reason: '$id moved with the group');
      expect(ctrl.overrideFor(id).dy, -4);
    }
    expect(ctrl.overrideFor('CheckIn').dx, 0);

    ctrl.nudgeElement('Freeze', 0, 5);
    expect(ctrl.overrideFor('CheckIn').dy, 5);
    expect(ctrl.overrideFor('Attend').dy, -4);
    ctrl.resetAll();
  });

  test('b92 pack/unpack + art replace/remove (camel double-layer bug)', () {
    final ctrl = LayoutDebugController.instance;
    // Pack: child parent ke andar, hierarchy visible.
    ctrl.packInto('TempChild', 'TempParent');
    expect(ctrl.componentParentOf('TempChild'), 'TempParent');
    expect(ctrl.componentChildrenOf('TempParent'), contains('TempChild'));
    expect(ctrl.componentDepth('TempChild'), 1);
    // Cycle reject: parent ko apne child ke andar pack nahi kar sakte.
    ctrl.packInto('TempParent', 'TempChild');
    expect(ctrl.componentParentOf('TempParent'), isNull);
    // Built-in hierarchy bhi dikhta hai.
    expect(ctrl.componentParentOf('PayKPI'), 'KPIStats');
    expect(ctrl.componentParentOf('CheckIn'), 'TopActionRow');
    expect(ctrl.componentParentOf('PayKPI:Art'), 'PayKPI');
    // Unpack: child alag, parent link khatam.
    ctrl.unpackFromParent('TempChild');
    expect(ctrl.componentParentOf('TempChild'), isNull);

    // Art replace: As BG tap bhi :Art par foreground REPLACE karega,
    // purani image peeche nahi bachegi.
    ctrl.applyImageToElement('PayKPI:Art', 'assets/a.png');
    expect(ctrl.overrideFor('PayKPI:Art').imageSource, 'assets/a.png');
    ctrl.applyBgImageToElement('PayKPI:Art', 'assets/b.png');
    final afterBgTap = ctrl.overrideFor('PayKPI:Art');
    expect(afterBgTap.imageSource, 'assets/b.png');
    expect(afterBgTap.bgImageSource ?? '', isEmpty);
    // Remove: dono slots saaf, bundled camel fallback WAPAS nahi aata.
    ctrl.removeImageFromElement('PayKPI:Art');
    final afterRemove = ctrl.overrideFor('PayKPI:Art');
    expect(afterRemove.imageSource, '');
    expect(afterRemove.bgImageSource ?? '', isEmpty);
    expect(ctrl.effectiveImage('PayKPI:Art', 'assets/camel.png'), isNull);
    ctrl.resetAll();
    expect(ctrl.componentParentOf('TempChild'), isNull);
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

  test('delete/front-back/preset/square/crop/remove-bg core (b40)', () {
    final ctrl = LayoutDebugController.instance;

    // Delete: dashboard element hides (removed in clean app).
    ctrl.deleteElement('PayKPI');
    expect(ctrl.overrideFor('PayKPI').hidden, isTrue);
    ctrl.updateElement(
      'PayKPI',
      ctrl.overrideFor('PayKPI').copyWith(hidden: false),
    );
    expect(ctrl.overrideFor('PayKPI').hidden, isFalse);

    // Front/Back: zLayer + real shape paint reorder.
    final shape = ctrl.addShape(StudioShapeKind.rect);
    ctrl.sendToBack(shape.id);
    expect(ctrl.overrideFor(shape.id).zLayer, -1);
    expect(ctrl.shapes.first.id, shape.id);
    ctrl.bringToFront(shape.id);
    expect(ctrl.overrideFor(shape.id).zLayer, 1);
    expect(ctrl.shapes.last.id, shape.id);

    // Square ratio: height follows width.
    ctrl.setShapeSquare(shape.id);
    final squared = ctrl.shapeById(shape.id)!;
    expect(squared.height, squared.width);

    // Preset component adds a labelled shape the owner can keep editing.
    final button = ctrl.addPresetComponent('button');
    expect(button, isNotNull);
    expect(button!.text, 'Button');
    expect(ctrl.shapes.any((s) => s.id == button.id), isTrue);

    // Delete on a shape removes it for real.
    ctrl.deleteElement(button.id);
    expect(ctrl.shapes.any((s) => s.id == button.id), isFalse);

    // Crop fields round-trip.
    const ov = ElementOverride(imgScale: 2, imgDx: 10, imgDy: -5);
    final restored = ElementOverride.fromJson(ov.toJson());
    expect(restored.imgScale, 2);
    expect(restored.imgDx, 10);
    expect(restored.imgDy, -5);
    expect(restored.isDefault, isFalse);

    // Background removal: border-connected white goes transparent,
    // the enclosed red centre survives. 8x8 canvas so the corner colour
    // samples land on the white border, not on the centre (in a 4x4 the
    // samples ARE the centre, which averaged to red and removed nothing).
    final rgba = Uint8List(8 * 8 * 4);
    for (var i = 0; i < 64; i++) {
      rgba[i * 4] = 255;
      rgba[i * 4 + 1] = 255;
      rgba[i * 4 + 2] = 255;
      rgba[i * 4 + 3] = 255;
    }
    for (final idx in [27, 28, 35, 36]) {
      rgba[idx * 4] = 255;
      rgba[idx * 4 + 1] = 0;
      rgba[idx * 4 + 2] = 0;
    }
    final clean = LayoutDebugController.removeBackgroundFromRgba(rgba, 8, 8);
    expect(clean[3], 0, reason: 'corner pixel must become transparent');
    expect(clean[27 * 4 + 3], 255, reason: 'centre pixel must stay opaque');
    ctrl.resetAll();
  });

  test('star and arrow shapes add/duplicate/square (b43)', () {
    final ctrl = LayoutDebugController.instance;
    final star = ctrl.addShape(StudioShapeKind.star);
    expect(star.kind, StudioShapeKind.star);
    final arrow = ctrl.addShape(StudioShapeKind.arrow);
    expect(arrow.kind, StudioShapeKind.arrow);
    final copy = ctrl.duplicateShape(star.id);
    expect(copy, isNotNull);
    expect(copy!.kind, StudioShapeKind.star);
    ctrl.setShapeSquare(arrow.id);
    expect(ctrl.shapeById(arrow.id)!.height, ctrl.shapeById(arrow.id)!.width);
    ctrl.resetAll();
  });

  testWidgets('DBG toggle keeps top strip geometry identical (b40)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // Let entrance/size animations settle before measuring, both times,
    // so a mid-animation frame can never masquerade as a DBG shrink.
    Future<void> settle() async {
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 25));
      }
    }

    await tester.pumpWidget(const BadGymApp());
    await settle();
    final ctrl = LayoutDebugController.instance;
    if (ctrl.enabled) {
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await settle();
    }
    final shell = find.byKey(const ValueKey('checkin-art-shell'));
    expect(shell, findsOneWidget);
    final before = tester.getSize(shell);

    await tester.ensureVisible(
      find.byKey(const ValueKey('studio-toggle-button')),
    );
    await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
    await settle();
    expect(ctrl.enabled, isTrue);
    final after = tester.getSize(shell);
    expect(
      after.height,
      closeTo(before.height, 1),
      reason: 'enabling DBG must not shrink the top strip',
    );
    expect(after.width, closeTo(before.width, 1));
    expect(tester.takeException(), isNull);
  });

  test('gradient fill + polygon sides round-trip (b45)', () {
    const shape = StudioShape(
      id: 'Shape:polygon1',
      kind: StudioShapeKind.polygon,
      fillValue: 0xFF06B6D4,
      fillGradientValue: 0xFFA855F7,
      sides: 8,
    );
    final restored = StudioShape.fromJson(shape.toJson());
    expect(restored.fillGradientValue, 0xFFA855F7);
    expect(restored.sides, 8);
    // Sides clamp into the painter-safe range.
    final clamped = StudioShape.fromJson({...shape.toJson(), 'sides': 99});
    expect(clamped.sides, 12);
    final cleared = shape.copyWith(clearGradient: true);
    expect(cleared.fillGradientValue, isNull);
  });

  testWidgets('multi-select toggle, distribute, delete (b45)', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const BadGymApp());
    await tester.pump();
    final ctrl = LayoutDebugController.instance;
    if (!ctrl.enabled) {
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();
      await tester.pump();
    }

    final payCenter = ctrl.rectFor('PayKPI')!.center;
    final attendCenter = ctrl.rectFor('Attend')!.center;
    final bodyCenter = ctrl.rectFor('Body')!.center;

    ctrl.setMultiMode(true);
    ctrl.selectAtPosition(payCenter);
    expect(ctrl.multiSelectedIds, contains('PayKPI'));
    ctrl.selectAtPosition(attendCenter);
    ctrl.selectAtPosition(bodyCenter);
    expect(ctrl.multiSelectedIds.length, 3);

    // Re-tapping toggles membership off (and back on).
    ctrl.selectAtPosition(payCenter);
    expect(ctrl.multiSelectedIds, isNot(contains('PayKPI')));
    ctrl.selectAtPosition(payCenter);
    expect(ctrl.multiSelectedIds, contains('PayKPI'));

    // Distribute: middle centre lands midway between the ends.
    final left = ctrl.rectFor('Attend')!.center.dx;
    final right = ctrl.rectFor('Body')!.center.dx;
    ctrl.distributeMulti(horizontal: true);
    await tester.pump();
    await tester.pump();
    expect(ctrl.rectFor('PayKPI')!.center.dx, closeTo((left + right) / 2, 6));

    // Delete hides every selected dashboard element and clears the set.
    ctrl.deleteMultiSelection();
    expect(ctrl.overrideFor('PayKPI').hidden, isTrue);
    expect(ctrl.overrideFor('Attend').hidden, isTrue);
    expect(ctrl.multiSelectedIds, isEmpty);
    ctrl.setMultiMode(false);
    expect(tester.takeException(), isNull);
  });

  test('pages save/load/delete + preview width cycle (b46)', () {
    final ctrl = LayoutDebugController.instance;
    ctrl.updateElement('PayKPI', const ElementOverride(dx: 12));
    ctrl.savePage('Home Hero');
    expect(ctrl.pageNames, contains('Home Hero'));
    expect(ctrl.exportJson(), contains('Home Hero'));

    ctrl.updateElement('PayKPI', const ElementOverride(dx: 40));
    expect(ctrl.loadPage('Home Hero'), isTrue);
    expect(ctrl.overrideFor('PayKPI').dx, 12);

    ctrl.deletePage('Home Hero');
    expect(ctrl.pageNames, isNot(contains('Home Hero')));
    expect(ctrl.loadPage('Home Hero'), isFalse);

    expect(ctrl.previewWidth, 0);
    ctrl.cyclePreviewWidth();
    expect(ctrl.previewWidth, 320);
    ctrl.cyclePreviewWidth();
    expect(ctrl.previewWidth, 360);
    ctrl.cyclePreviewWidth();
    expect(ctrl.previewWidth, 390);
    ctrl.cyclePreviewWidth();
    expect(ctrl.previewWidth, 0);

    // Prototype model round-trip.
    const ov = ElementOverride(tapModule: 'payment');
    expect(ElementOverride.fromJson(ov.toJson()).tapModule, 'payment');
    expect(ov.copyWith(clearTapModule: true).tapModule, isNull);
    ctrl.resetAll();
  });

  testWidgets('prototype tap navigates in Tap mode (b46)', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const BadGymApp());
    await tester.pump();
    final ctrl = LayoutDebugController.instance;
    if (!ctrl.enabled) {
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();
      await tester.pump();
    }
    ctrl.updateElement('Body', const ElementOverride(tapModule: 'payment'));
    expect(ctrl.prototypeTargetAt(ctrl.rectFor('Body')!.center), 'payment');

    String? navigated;
    ctrl.onPrototypeNavigate = (module) => navigated = module;
    if (ctrl.editMode) ctrl.toggleEditMode();
    // Let the Tap-mode overlay (prototype Listener) build before tapping;
    // without a frame the tap would land on the pre-toggle edit barrier.
    await tester.pump();
    await tester.pump();
    await tester.tapAt(ctrl.rectFor('Body')!.center);
    await tester.pump();
    expect(navigated, 'payment');
    ctrl.onPrototypeNavigate = null;
    expect(tester.takeException(), isNull);
  });

  test('font family, nudge, enhance core, extra presets (b47)', () {
    final ctrl = LayoutDebugController.instance;

    const ov = ElementOverride(fontFamily: 'Roboto');
    expect(ElementOverride.fromJson(ov.toJson()).fontFamily, 'Roboto');
    expect(ov.copyWith(clearFontFamily: true).fontFamily, isNull);
    expect(ov.isDefault, isFalse);

    ctrl.nudgeElement('PayKPI', 1, 0);
    ctrl.nudgeElement('PayKPI', 1, 2);
    expect(ctrl.overrideFor('PayKPI').dx, 2);
    expect(ctrl.overrideFor('PayKPI').dy, 2);
    ctrl.nudgeElement('PayKPI', -1, 0);
    expect(ctrl.overrideFor('PayKPI').dx, 1);

    // Enhance: neutral gray is contrast-stretched around 128, pure
    // black/white stay clamped, alpha untouched.
    final px = LayoutDebugController.enhanceRgba(
      Uint8List.fromList([200, 200, 200, 255, 0, 0, 0, 128]),
    );
    expect(px[0], 216);
    expect(px[1], 216);
    expect(px[4], 0);
    expect(px[7], 128);

    for (final preset in ['banner', 'pricetag', 'avatar']) {
      final shape = ctrl.addPresetComponent(preset);
      expect(shape, isNotNull, reason: preset);
      expect(ctrl.shapeById(shape!.id), isNotNull);
    }
    ctrl.resetAll();
  });

  testWidgets('lasso, pen vector, glass, token sets, nudge step (b57)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const BadGymApp());
    await tester.pump();
    final ctrl = LayoutDebugController.instance;
    if (!ctrl.enabled) {
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();
      await tester.pump();
    }

    // Lasso: trace around the payment tile only.
    final pay = ctrl.rectFor('PayKPI')!;
    ctrl.setMultiMode(true);
    ctrl.beginLassoDrag(pay.topLeft - const Offset(6, 6), Offset.zero);
    ctrl.updateLassoDrag(Offset(pay.right + 6, pay.top - 6));
    ctrl.updateLassoDrag(Offset(pay.right + 6, pay.bottom + 6));
    ctrl.updateLassoDrag(Offset(pay.left - 6, pay.bottom + 6));
    final count = ctrl.endLassoDrag();
    expect(count, greaterThanOrEqualTo(1));
    expect(ctrl.multiSelectedIds, contains('PayKPI'));
    expect(ctrl.multiSelectedIds, isNot(contains('Attend')));
    ctrl.setMultiMode(false);

    // Polygon helper.
    const square = [Offset(0, 0), Offset(10, 0), Offset(10, 10), Offset(0, 10)];
    expect(
      LayoutDebugController.pointInPolygon(const Offset(5, 5), square),
      isTrue,
    );
    expect(
      LayoutDebugController.pointInPolygon(const Offset(15, 5), square),
      isFalse,
    );

    // Pen vector: default anchors, edit, add/remove, open path, JSON.
    final pen = ctrl.addShape(StudioShapeKind.pen);
    expect(pen.points.length, 5);
    ctrl.selectPenPoint(0);
    ctrl.updatePenPoint(pen.id, 0, const Offset(0.25, 0.3));
    expect(ctrl.shapeById(pen.id)!.points.first, const Offset(0.25, 0.3));
    ctrl.addPenPoint(pen.id);
    expect(ctrl.shapeById(pen.id)!.points.length, 6);
    ctrl.removePenPoint(pen.id, 0);
    expect(ctrl.shapeById(pen.id)!.points.length, 5);
    ctrl.setPenClosed(pen.id, false);
    expect(ctrl.shapeById(pen.id)!.penClosed, isFalse);
    final penRound = StudioShape.fromJson(ctrl.shapeById(pen.id)!.toJson());
    expect(penRound.points.length, 5);
    expect(penRound.penClosed, isFalse);

    // Glass fill round-trip.
    final rectShape = ctrl.addShape(StudioShapeKind.rect);
    ctrl.updateShape(rectShape.copyWith(glass: true));
    expect(
      StudioShape.fromJson(ctrl.shapeById(rectShape.id)!.toJson()).glass,
      isTrue,
    );
    await tester.pump();

    // Named token sets: apply, save snapshot, edit slot, delete.
    ctrl.applyTokenSet('Neon Iron');
    expect(ctrl.activePalette, contains(0xFFA3E635));
    expect(ctrl.saveTokenSet('Mine'), isTrue);
    expect(ctrl.activeTokenSetIsCustom, isTrue);
    expect(ctrl.exportJson(), contains('Mine'));
    ctrl.updateTokenSetColor('Mine', 0, 0xFF123456);
    expect(ctrl.activePalette.first, 0xFF123456);
    ctrl.deleteTokenSet('Mine');
    expect(ctrl.activeTokenSetName, 'Emerald Pearl');

    // Nudge pad step scales the arrow taps.
    final before = ctrl.overrideFor('Attend').dx;
    ctrl.setNudgeStep(5);
    ctrl.stepNudge('Attend', 1, 0);
    expect(ctrl.overrideFor('Attend').dx, before + 5);
    ctrl.setNudgeStep(1);

    ctrl.resetAll();
    expect(tester.takeException(), isNull);
  });

  testWidgets('floating panel drag + resize grips (b59)', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const BadGymApp());
    await tester.pump();
    final ctrl = LayoutDebugController.instance;
    ctrl.resetPanelGeometry();
    if (!ctrl.enabled) {
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();
      await tester.pump();
    }
    ctrl.selectElement('PayKPI');
    await tester.pump();

    final panel = find.byKey(const ValueKey('studio-inspector-panel'));
    expect(panel, findsOneWidget);
    expect(find.byKey(const ValueKey('panel-drag-handle')), findsOneWidget);
    expect(find.byKey(const ValueKey('panel-resize-handle')), findsOneWidget);

    final before = tester.getRect(panel);
    await tester.drag(
      find.byKey(const ValueKey('panel-drag-handle')),
      const Offset(-30, -140),
    );
    await tester.pump();
    final moved = tester.getRect(panel);
    // Pan recognizer slop eats the first ~18dp of the drag, so assert
    // the direction/magnitude band instead of the exact delta.
    expect(ctrl.panelOffset.dx, lessThan(-10));
    expect(ctrl.panelOffset.dy, lessThan(-60));
    expect(moved.top, lessThan(before.top - 60));
    expect(moved.left, greaterThanOrEqualTo(0));
    expect(moved.right, lessThanOrEqualTo(360));

    await tester.drag(
      find.byKey(const ValueKey('panel-resize-handle')),
      const Offset(-44, 70),
    );
    await tester.pump();
    expect(ctrl.panelSize, isNotNull);
    final resized = tester.getRect(panel);
    expect(resized.width, lessThan(moved.width - 20));
    expect(resized.height, greaterThan(moved.height + 30));

    ctrl.resetPanelGeometry();
    await tester.pump();
    expect(ctrl.panelOffset, Offset.zero);
    expect(ctrl.panelSize, isNull);
    final docked = tester.getRect(panel);
    expect(docked.width, closeTo(before.width, 2));

    ctrl.resetAll();
    // Flush the grips' double-tap recognizer timers (40ms countdown)
    // so no timer is pending when the tree is disposed.
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'down-select, clean-tap drill, inner drag, small move, art tag, zLayer, hide (b60)',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      await tester.pump();
      if (!ctrl.enabled) {
        await tester.ensureVisible(
          find.byKey(const ValueKey('studio-toggle-button')),
        );
        await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
        await tester.pump();
        await tester.pump();
      }
      ctrl.selectElement(null);
      await tester.pump();

      // Tile artwork is now directly selectable (owner b60).
      expect(ctrl.rectFor('Attend:Art'), isNotNull);

      // Pointer-down selects the whole component; a clean tap (up with no
      // drag) drills one layer in. A drag-start press must not drill.
      final payCenter = ctrl.rectFor('PayKPI')!.center;
      ctrl.selectOnPointerDown(payCenter);
      ctrl.handleCleanTap(payCenter);
      expect(ctrl.selectedId, 'PayKPI');
      // Second clean tap (down arms the drill, up fires it) drills in.
      ctrl.selectOnPointerDown(payCenter);
      ctrl.handleCleanTap(payCenter);
      final inner = ctrl.selectedId;
      expect(inner, isNot('PayKPI'));
      expect(inner, startsWith('PayKPI'));

      // Dragging after drilling moves the inner element only.
      final innerRect = ctrl.rectFor(inner!)!;
      ctrl.selectOnPointerDown(innerRect.center);
      expect(ctrl.selectedId, inner);
      ctrl.beginCanvasGesture(innerRect.center);
      ctrl.canvasDragUpdate(const Offset(16, 8));
      ctrl.endCanvasGesture();
      expect(ctrl.overrideFor(inner).dx, greaterThan(0));
      expect(ctrl.overrideFor('PayKPI').dx, 0);

      // Small elements (bell icon) move from their centre instead of
      // accidentally resizing via the corner grab zone.
      final bellRect = ctrl.rectFor('BellBadge');
      expect(bellRect, isNotNull);
      ctrl.selectElement('BellBadge');
      final bellDx = ctrl.overrideFor('BellBadge').dx;
      final bellW = ctrl.overrideFor('BellBadge').widthScale;
      ctrl.beginCanvasGesture(bellRect!.center);
      ctrl.canvasDragUpdate(const Offset(14, 6));
      ctrl.endCanvasGesture();
      expect(ctrl.overrideFor('BellBadge').dx, greaterThan(bellDx));
      expect(ctrl.overrideFor('BellBadge').widthScale, bellW);

      // Front/Back z-order values (tap priority + visual emphasis).
      ctrl.bringToFront('Attend');
      expect(ctrl.overrideFor('Attend').zLayer, 1);
      ctrl.sendToBack('Attend');
      expect(ctrl.overrideFor('Attend').zLayer, -1);
      ctrl.updateElement(
        'Attend',
        ctrl.overrideFor('Attend').copyWith(zLayer: 0),
      );

      // Hide removes the element in the clean app.
      ctrl.updateElement(
        'Attend',
        ctrl.overrideFor('Attend').copyWith(hidden: true),
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();
      await tester.pump();
      expect(find.text('81%'), findsNothing);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  test('panel exclusivity + art override chain (b61)', () {
    final ctrl = LayoutDebugController.instance;
    ctrl.resetAll();

    // Opening Pages closes Assets (no overlapping panels). State is
    // normalized first because the singleton leaks across tests.
    if (!ctrl.enabled) ctrl.toggleEnabled();
    if (!ctrl.assetsTrayOpen) ctrl.toggleAssetsTray();
    expect(ctrl.assetsTrayOpen, isTrue);
    if (!ctrl.pagesPanelOpen) ctrl.togglePagesPanel();
    expect(ctrl.pagesPanelOpen, isTrue);
    expect(ctrl.assetsTrayOpen, isFalse);
    ctrl.togglePagesPanel();

    // Selecting an element closes Pages too.
    ctrl.selectElement(null);
    ctrl.togglePagesPanel();
    ctrl.selectElement('PayKPI');
    expect(ctrl.pagesPanelOpen, isFalse);

    // Art-level image override wins over tile-level; tile-level wins
    // over the bundled fallback, so asset taps replace tile art.
    const camel = 'assets/material_pack/inbox/PulseVault/kpi_camel_tall.png';
    const whey =
        'assets/material_pack/inbox/PulseVault/01_whey_protein_tub_cutout.png';
    ctrl.applyImageToElement('PayKPI', camel);
    expect(
      ctrl.effectiveImage('PayKPI:Art', ctrl.effectiveImage('PayKPI', whey)),
      camel,
    );
    ctrl.applyImageToElement('PayKPI:Art', whey);
    expect(
      ctrl.effectiveImage('PayKPI:Art', ctrl.effectiveImage('PayKPI', camel)),
      whey,
    );
    ctrl.resetAll();
  });

  testWidgets('asset tap inserts when nothing selected + clip chips (b61)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const BadGymApp());
    await tester.pump();
    final ctrl = LayoutDebugController.instance;
    ctrl.resetAll();
    await tester.pump();
    if (!ctrl.enabled) {
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();
      await tester.pump();
    }

    // No selection: tapping an asset inserts it as a new image shape
    // instead of doing nothing (owner: deleted spot replacement).
    ctrl.selectElement(null);
    if (!ctrl.assetsTrayOpen) ctrl.toggleAssetsTray();
    await tester.pump();
    await tester.pump();
    // Tap the first built asset tile (grid is lazy; named tiles may be
    // below the fold depending on manifest ordering).
    final firstTile = find.descendant(
      of: find.byType(GridView),
      matching: find.byType(InkWell),
    );
    expect(firstTile, findsWidgets);
    await tester.tap(firstTile.first);
    await tester.pump();
    expect(ctrl.shapes, hasLength(1));
    expect(
      ctrl.overrideFor(ctrl.shapes.single.id).bgImageSource,
      allOf(isNotNull, contains('PulseVault')),
    );

    // Box/BG clip chips: Overflow <-> Clip Inside. Close the tray first
    // (selecting while it is open intentionally keeps the inspector shut).
    if (ctrl.assetsTrayOpen) ctrl.toggleAssetsTray();
    await tester.pump();
    ctrl.selectElement('PayKPI');
    await tester.pump();
    await tester.tap(find.text('Box/BG'));
    await tester.pump();
    await tester.ensureVisible(find.text('Clip Inside'));
    await tester.pump();
    await tester.tap(find.text('Clip Inside'));
    await tester.pump();
    expect(ctrl.overrideFor('PayKPI').clipContent, isTrue);
    await tester.ensureVisible(find.text('Overflow'));
    await tester.pump();
    await tester.tap(find.text('Overflow'));
    await tester.pump();
    expect(ctrl.overrideFor('PayKPI').clipContent, isFalse);

    ctrl.resetAll();
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.takeException(), isNull);
  });

  testWidgets('b131 reference visual language themes apply & reset cleanly', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final ctrl = LayoutDebugController.instance;
    ctrl.resetAll();
    await tester.pumpWidget(const BadGymApp());
    await tester.pump();

    // Launch opens cleanly with default Poster theme (effectiveDesignTheme).
    expect(ctrl.effectiveDesignTheme.name, kBuiltinDesignThemes.first.name);
    expect(find.byKey(const ValueKey('quick-theme-button')), findsOneWidget);

    // Quick Theme button opens the visual concept switcher even outside Studio mode.
    await tester.tap(find.byKey(const ValueKey('quick-theme-button')));
    await tester.pump();
    expect(find.text('Poster & Design Themes'), findsOneWidget);

    for (final theme in kBuiltinDesignThemes) {
      ctrl.applyDesignTheme(theme);
      await tester.pump();
      expect(ctrl.activeDesignThemeName, theme.name);
      expect(ctrl.effectiveDesignTheme.name, theme.name);
      expect(ctrl.dashboardBgColor, theme.canvasTop);
      expect(ctrl.dashboardBgGradient, theme.canvasBottom);
      expect(ctrl.dashboardFrameColor, theme.frameColor);
      expect(ctrl.dashboardFontFamily, theme.fontFamily);
      expect(tester.takeException(), isNull);
    }

    await tester.tap(find.byKey(const ValueKey('quick-theme-button')));
    await tester.pump();
    expect(find.text('Poster & Design Themes'), findsNothing);

    ctrl.resetDesignTheme();
    await tester.pump();
    expect(ctrl.activeDesignThemeName, isNull);
    expect(ctrl.dashboardFrameColor, isNull);
    expect(ctrl.dashboardFontFamily, isNull);
    ctrl.resetAll();
  });

  testWidgets(
    'b133 CheckIn/Freeze/PassFrame:Gloss selectable + At tap layers + moved summary',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();

      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();
      await tester.pump();

      // Default theme exposes CheckIn:Art, Freeze:Art, CheckIn:Icon, Freeze:Icon.
      expect(ctrl.rectFor('CheckIn:Art'), isNotNull);
      expect(ctrl.rectFor('Freeze:Art'), isNotNull);
      expect(ctrl.rectFor('CheckIn:Icon'), isNotNull);
      expect(ctrl.rectFor('Freeze:Icon'), isNotNull);
      // Applying Classic Emerald Pearl registers PassFrame:Gloss.
      final emeraldPreview = kBuiltinDesignThemes.firstWhere(
        (t) => t.styleKind == PosterStyleKind.emeraldPearl,
      );
      ctrl.applyDesignTheme(emeraldPreview);
      await tester.pump();
      expect(ctrl.rectFor('PassFrame:Gloss'), isNotNull);
      ctrl.resetDesignTheme();
      await tester.pump();

      // Tapping Freeze:Art center records all overlapping layers at that tap.
      final freezeArtPos = ctrl.rectFor('Freeze:Art')!.center;
      ctrl.selectOnPointerDown(freezeArtPos);
      ctrl.handleCleanTap(freezeArtPos);
      await tester.pump();

      expect(
        ctrl.lastTapLayers,
        containsAll(['Freeze:Art', 'Freeze', 'TopActionRow']),
      );
      expect(find.textContaining('At tap ('), findsOneWidget);

      // Switching directly to Freeze:Art from the At tap chip removes/restores it.
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('studio-at-tap-row')),
          matching: find.text('Freeze:Art'),
        ),
      );
      await tester.pump();
      expect(ctrl.selectedId, 'Freeze:Art');
      ctrl.removeImageFromElement('Freeze:Art');
      await tester.pump();
      expect(ctrl.effectiveImage('Freeze:Art', 'fallback'), isNull);

      // Moving a component updates _appliedSummary instead of claiming Baseline design.
      ctrl.selectElement('TopActionRow');
      ctrl.nudgeElement('TopActionRow', -22, -9);
      await tester.pump();
      expect(find.textContaining('Pos / Size'), findsOneWidget);
      expect(find.textContaining('dx -22'), findsOneWidget);
      expect(
        find.text(
          'Baseline design - is component par koi custom change nahi hai.',
        ),
        findsNothing,
      );

      // Non-pearl poster themes hide PassFrame:Gloss; Classic Emerald Pearl restores it.
      final acaiTheme = kBuiltinDesignThemes.firstWhere(
        (t) => t.styleKind == PosterStyleKind.acaiSplit,
      );
      ctrl.applyDesignTheme(acaiTheme);
      await tester.pump();
      expect(ctrl.rectFor('PassFrame:Gloss'), isNull);

      final emeraldTheme = kBuiltinDesignThemes.firstWhere(
        (t) => t.styleKind == PosterStyleKind.emeraldPearl,
      );
      ctrl.applyDesignTheme(emeraldTheme);
      await tester.pump();
      expect(ctrl.rectFor('PassFrame:Gloss'), isNotNull);
      ctrl.selectElement('PassFrame:Gloss');
      await tester.pump();
      expect(ctrl.selectedId, 'PassFrame:Gloss');

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b134 ECG removed, KPI clean BoxFit.contain, per-component theme & fonts work',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();

      // Check-in ECG zig-zag line removed.
      expect(find.byKey(const ValueKey('checkin-ecg-trace')), findsNothing);
      // KPI art uses BoxFit.contain by default (no top lid clipping).
      expect(ctrl.artFitFor('Attend'), BoxFit.contain);
      // Font catalog expanded with Google Font families (18 options incl. Default).
      expect(kStudioFontChoices.length, greaterThanOrEqualTo(16));
      expect(kBuiltinDesignThemes.length, greaterThanOrEqualTo(12));

      // Open Theme tray and apply Strawberry Arch to KPIStats Border + Info BG.
      await tester.tap(find.byKey(const ValueKey('quick-theme-button')));
      await tester.pump();
      expect(find.text('Poster & Design Themes'), findsOneWidget);

      await tester.tap(find.text('Ashwani Card'));
      await tester.pump();
      expect(find.text('BG Only'), findsOneWidget);
      await tester.tap(find.text('BG Only'));
      await tester.pump();
      final ruby = kBuiltinDesignThemes.firstWhere(
        (t) => t.name == 'Strawberry Arch',
      );
      final rubyFinder = find.byKey(ValueKey('quick-theme-${ruby.name}'));
      await tester.dragUntilVisible(
        rubyFinder,
        find.byKey(const ValueKey('quick-theme-list')),
        const Offset(-120, 0),
      );
      await tester.ensureVisible(rubyFinder);
      await tester.pumpAndSettle();
      await tester.tap(rubyFinder);
      await tester.pump();
      expect(ctrl.overrideFor('Info').bgColorValue, ruby.cardSurfaceTop);
      // Global theme stays default while Info took Strawberry Arch BG!
      expect(
        ctrl.effectiveDesignTheme.styleKind,
        kBuiltinDesignThemes.first.styleKind,
      );
      expect(ctrl.effectiveDesignTheme.name, kBuiltinDesignThemes.first.name);

      // Apply font per-component cleanly and reset target styling cleanly.
      ctrl.applyFontToTarget('KPIStats', 'Poppins');
      expect(ctrl.overrideFor('Attend:Val').fontFamily, 'Poppins');
      ctrl.applyThemeToTarget('KPIStats', ruby, mode: 'border');
      expect(ctrl.overrideFor('Attend').borderColorValue, ruby.cardBorder);
      ctrl.resetTargetStyling('KPIStats');
      expect(ctrl.overrideFor('Attend').borderColorValue, isNull);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b135 auto context tabs, no double BG render, canvas lock toggle & single Backup ZIP',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();

      expect(ctrl.rendersOwnBgImage('TopActionRow'), isTrue);
      expect(ctrl.rendersOwnBgImage('CheckIn'), isTrue);
      expect(ctrl.rendersOwnBgImage('Pay+Promo'), isTrue);
      expect(ctrl.targetKindFor('CheckIn:Art'), 'image');
      expect(ctrl.targetKindFor('Info:Name'), 'text');
      expect(ctrl.targetKindFor('CheckIn:Icon'), 'icon');
      expect(ctrl.targetKindFor('PlanPill'), 'box');

      if (!ctrl.enabled) {
        await tester.ensureVisible(
          find.byKey(const ValueKey('studio-toggle-button')),
        );
        await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
        await tester.pump();
      }
      if (!ctrl.editMode) ctrl.toggleEditMode();
      await tester.pump();

      // 1. Selecting an Image auto-opens Img/Anim with size/ratio + inline quick pack.
      ctrl.selectElement('Freeze:Art');
      await tester.pump();
      expect(find.text('Img Fit '), findsOneWidget);
      expect(find.text('Browse All'), findsOneWidget);
      expect(find.textContaining('Ratio '), findsOneWidget);

      // 2. Selecting Text auto-opens Text editor directly.
      ctrl.selectElement('Info:Name');
      await tester.pump();
      expect(find.text('Rename / Edit label text...'), findsOneWidget);

      // 3. Selecting Box/Button auto-opens Box/BG with Surface + Radius presets.
      ctrl.selectElement('PlanPill');
      await tester.pump();
      expect(find.text('Surface '), findsOneWidget);
      expect(find.text('Corner '), findsOneWidget);
      expect(find.text('Sharp 0'), findsOneWidget);

      // 4. Applying an image to CheckIn stays scoped to CheckIn cleanly.
      ctrl.applyBgImageToElement(
        'CheckIn',
        'assets/material_pack/inbox/PulseVault/checkin_emerald_biometric_clean.png',
      );
      await tester.pump();
      expect(ctrl.effectiveBgImage('CheckIn'), contains('checkin_emerald'));
      expect(ctrl.effectiveBgImage('TopActionRow'), isNull);

      // 5. Lock chip on canvas toggles lock <-> unlock without losing selection.
      ctrl.selectElement('PayKPI');
      await tester.pump();
      await tester.pump();
      expect(ctrl.overrideFor('PayKPI').locked, isFalse);
      final lockFinder = find.byKey(const ValueKey('canvas-lock-PayKPI'));
      expect(lockFinder, findsOneWidget);
      ctrl.selectOnPointerDown(tester.getCenter(lockFinder));
      await tester.pump();
      await tester.pump();
      expect(ctrl.selectedId, 'PayKPI');
      expect(ctrl.overrideFor('PayKPI').locked, isTrue);
      expect(
        find.descendant(of: lockFinder, matching: find.text('UNLOCK')),
        findsOneWidget,
      );
      ctrl.selectOnPointerDown(tester.getCenter(lockFinder));
      await tester.pump();
      expect(ctrl.overrideFor('PayKPI').locked, isFalse);

      // 6. Assets drawer has single Backup ZIP button (duplicate removed).
      await tester.ensureVisible(find.text('Assets'));
      await tester.tap(find.text('Assets'));
      await tester.pump();
      expect(find.text('Backup ZIP'), findsOneWidget);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b137 CheckIn and Freeze select individually, open Box/BG options, and clear solid green/blue fills',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();

      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();
      await tester.pump();

      // 1. Tapping CheckIn center selects CheckIn directly (not TopActionRow)
      //    and opens Box/BG with No Fill + Change BG Img options.
      final checkInPos = ctrl.rectFor('CheckIn')!.center;
      ctrl.selectOnPointerDown(checkInPos);
      ctrl.handleCleanTap(checkInPos);
      await tester.pump();
      await tester.pump();
      expect(ctrl.selectedId, 'CheckIn');
      expect(find.text('No Fill'), findsOneWidget);
      expect(find.text('Change BG Img'), findsOneWidget);

      // 2. Tapping No Fill removes CheckIn's default solid green gradient.
      await tester.tap(find.text('No Fill'));
      await tester.pump();
      expect(ctrl.overrideFor('CheckIn').bgColorValue, 0x00000000);
      final checkInShell = tester.widget<Container>(
        find.byKey(const ValueKey('checkin-art-shell')),
      );
      expect((checkInShell.decoration as BoxDecoration).gradient, isNull);

      // 3. Applying an image on CheckIn does not duplicate into CheckIn:Art
      //    and drops default theme fill when color is cleared.
      ctrl.updateElement('CheckIn', const ElementOverride(bgImageSource: null));
      ctrl.applyImageToElement(
        'CheckIn',
        'assets/material_pack/inbox/PulseVault/04_purple_shaker.webp',
      );
      await tester.pump();
      expect(ctrl.effectiveBgImage('CheckIn'), contains('04_purple_shaker'));
      expect(ctrl.overrideFor('CheckIn:Art').imageSource, isNull);
      expect(ctrl.overrideFor('CheckIn:Art').bgImageSource, isNull);
      final checkInWithImg = tester.widget<Container>(
        find.byKey(const ValueKey('checkin-art-shell')),
      );
      expect((checkInWithImg.decoration as BoxDecoration).gradient, isNull);

      // 4. Tapping Freeze center selects Freeze directly (not TopActionRow)
      //    and No Fill clears Freeze's solid blue gradient as well.
      final freezePos = ctrl.rectFor('Freeze')!.center;
      ctrl.selectOnPointerDown(freezePos);
      ctrl.handleCleanTap(freezePos);
      await tester.pump();
      await tester.pump();
      expect(ctrl.selectedId, 'Freeze');
      await tester.tap(find.text('No Fill'));
      await tester.pump();
      expect(ctrl.overrideFor('Freeze').bgColorValue, 0x00000000);
      final freezeShell = tester.widget<Container>(
        find.byKey(const ValueKey('freeze-art-shell')),
      );
      expect((freezeShell.decoration as BoxDecoration).gradient, isNull);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b139 CheckIn and Freeze BG images render live zoom/shift/blur/crop/fade FX and Box/BG quick Zoom buttons work',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();

      final ctrl = LayoutDebugController.instance;
      ctrl.selectElement('CheckIn', openPanel: true);
      ctrl.applyBgImageToElement(
        'CheckIn',
        'assets/material_pack/inbox/PulseVault/04_purple_shaker.webp',
      );
      await tester.pump();
      await tester.pump();

      // b141: applyBgImageToElement auto-opens Img/Anim so Zoom +/- is visible
      // right away; Box/BG retains the 'Img FX' shortcut.
      expect(find.text('Zoom +'), findsOneWidget);
      expect(find.text('Zoom -'), findsOneWidget);
      await tester.tap(find.text('Box/BG'));
      await tester.pump();
      expect(find.text('Img FX'), findsOneWidget);
      await tester.tap(find.text('Img FX'));
      await tester.pump();

      await tester.ensureVisible(find.text('Zoom +'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zoom +'));
      await tester.pump();
      expect(ctrl.overrideFor('CheckIn').bgScale, closeTo(1.15, 0.01));

      ctrl.updateElement(
        'CheckIn',
        ctrl
            .overrideFor('CheckIn')
            .copyWith(
              bgDx: 14.0,
              bgDy: -8.0,
              bgOpacity: 0.72,
              bgBlur: 4.5,
              bgCropLeft: 0.2,
              bgFeatherFade: 0.5,
              bgInside: false,
              bgFlipH: true,
            ),
      );
      await tester.pump();

      final shell = tester.widget<Container>(
        find.byKey(const ValueKey('checkin-art-shell')),
      );
      expect(shell.clipBehavior, Clip.none);
      expect(find.byType(ImageFiltered), findsWidgets);
      expect(
        find.byWidgetPredicate((w) => w is ClipRect && w.clipper != null),
        findsWidgets,
      );

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b139 multi-image layer stack per component adds, edits Above/Behind, swaps, deletes, and serializes cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();

      final ctrl = LayoutDebugController.instance;
      ctrl.selectElement('Freeze', openPanel: true);
      ctrl.applyBgImageToElement(
        'Freeze',
        'assets/material_pack/inbox/PulseVault/04_purple_shaker.webp',
      );
      final l1 = ctrl.addImageLayer(
        'Freeze',
        'assets/material_pack/inbox/PulseVault/dumbbell_3d_cutout.png',
        aboveContent: true,
      );
      final l2 = ctrl.addImageLayer(
        'Freeze',
        'assets/material_pack/inbox/PulseVault/01_whey_protein_tub_cutout.png',
        aboveContent: false,
      );
      await tester.pump();
      await tester.pump();

      expect(ctrl.overrideFor('Freeze').extraImages.length, 2);
      expect(ctrl.effectiveBgImage('Freeze'), contains('04_purple_shaker'));
      expect(
        find.byKey(ValueKey('studio-layer-Freeze-${l1.id}')),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey('studio-layer-Freeze-${l2.id}')),
        findsOneWidget,
      );
      expect(find.text('L1 ↑'), findsOneWidget);
      expect(find.text('L2 ↓'), findsOneWidget);

      // Update FX on Layer 1 without mutating Freeze's BG image.
      ctrl.updateImageLayer(
        'Freeze',
        l1.id,
        l1.copyWith(
          scale: 1.45,
          opacity: 0.85,
          blur: 2.0,
          cropRight: 0.15,
          featherFade: 0.4,
          animType: DebugAnimType.zoomIn,
        ),
      );
      ctrl.toggleImageLayerOrder('Freeze', l1.id);
      await tester.pump();

      final roundTripped = ElementOverride.fromJson(
        ctrl.overrideFor('Freeze').toJson(),
      );
      expect(roundTripped.extraImages.length, 2);
      expect(roundTripped.extraImages.first.aboveContent, isFalse);
      expect(roundTripped.extraImages.first.scale, closeTo(1.45, 0.01));
      expect(roundTripped.extraImages.first.blur, closeTo(2.0, 0.05));
      expect(roundTripped.extraImages.first.cropRight, closeTo(0.15, 0.01));
      expect(roundTripped.extraImages.first.animType, DebugAnimType.zoomIn);

      ctrl.removeImageLayer('Freeze', l1.id);
      await tester.pump();
      expect(ctrl.overrideFor('Freeze').extraImages.length, 1);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b140 deleted CheckIn icon leaves zero blur/ghost, Icon swap unhides cleanly, transparent panels, unified KPI font & Blinkit Emerald theme',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();

      // 1. Unified PlusJakartaSans font across 81%, 58 min, ₹500 Due, 69.5 kg.
      for (final val in const ['81%', '58 min', '₹500', '69.5 kg']) {
        final t = tester.widget<Text>(find.text(val).first);
        expect(t.style?.fontFamily, 'PlusJakartaSans');
      }

      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();

      final ctrl = LayoutDebugController.instance;
      ctrl.selectElement('CheckIn:Icon', openPanel: true);
      await tester.pump();

      // 2. Studio inspector panel renders at ~78% transparency (alpha <= 0.25).
      final panelMaterial = tester.widget<Material>(
        find.byKey(const ValueKey('studio-inspector-panel')),
      );
      expect(panelMaterial.color!.a, lessThanOrEqualTo(0.25));

      // 3. Removing CheckIn:Icon leaves zero 0.18 ghost opacity and collapses slot.
      await tester.tap(find.text('Remove Icon'));
      await tester.pump();
      expect(ctrl.overrideFor('CheckIn:Icon').hidden, isTrue);
      expect(
        find.byWidgetPredicate(
          (w) => w is Opacity && (w.opacity - 0.18).abs() < 0.02,
        ),
        findsNothing,
      );

      // 4. Selecting dumbbell icon unhides automatically so it is never ghosted.
      await tester.tap(find.byIcon(Icons.fitness_center_rounded).last);
      await tester.pump();
      expect(ctrl.overrideFor('CheckIn:Icon').hidden, isFalse);
      expect(ctrl.overrideFor('CheckIn:Icon').iconName, 'dumbbell');

      // 5. Blinkit Emerald poster theme applies cleanly without overflow.
      ctrl.applyDesignTheme(
        kBuiltinDesignThemes.firstWhere((t) => t.name == 'Blinkit Emerald'),
      );
      await tester.pump();
      expect(ctrl.effectiveDesignTheme.name, 'Blinkit Emerald');

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b141 auto-opens Img/Anim on BG image apply + KPI blended box + glass chrome',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // 1. Blended KPI data block + full-width advertiser divider + frosted glass.
      expect(find.byKey(const ValueKey('kpi-data-box-Attend')), findsOneWidget);
      expect(find.byKey(const ValueKey('kpi-divider-Attend')), findsOneWidget);
      expect(find.byType(BackdropFilter), findsWidgets);

      // 2. Applying BG image to CheckIn immediately opens Img/Anim FX panel.
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();

      final ctrl = LayoutDebugController.instance;
      ctrl.selectElement('CheckIn', openPanel: true);
      ctrl.applyBgImageToElement(
        'CheckIn',
        'assets/material_pack/inbox/PulseVault/04_purple_shaker.webp',
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Zoom +'), findsOneWidget);
      expect(find.text('Box W×'), findsOneWidget);
      expect(find.text('Box H×'), findsOneWidget);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b142 HappiLoop + Purely Yogurt themes & UI/UX Features drawer + JSON persist',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // 1. Open Quick Theme tray & confirm new themes + Features tab exist.
      await tester.tap(find.byKey(const ValueKey('quick-theme-button')));
      await tester.pump();

      expect(
        kBuiltinDesignThemes.any((t) => t.name == 'HappiLoop Squad'),
        isTrue,
      );
      expect(
        kBuiltinDesignThemes.any((t) => t.name == 'Purely Yogurt'),
        isTrue,
      );

      await tester.tap(find.byKey(const ValueKey('quick-theme-tab-features')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('feature-preset-happiloop')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('feature-preset-purely')),
        findsOneWidget,
      );

      // 2. Apply HappiLoop Full UX & verify live UI/UX widgets + persistence.
      await tester.tap(find.byKey(const ValueKey('feature-preset-happiloop')));
      await tester.pump();

      final ctrl = LayoutDebugController.instance;
      expect(ctrl.effectiveDesignTheme.name, 'HappiLoop Squad');
      expect(ctrl.uiCloudScallop, isTrue);
      expect(ctrl.uiDiagonalMarquee, isTrue);
      expect(ctrl.uiRadialCallouts, isTrue);
      expect(ctrl.uiLimePillCta, isTrue);
      expect(
        find.byKey(const ValueKey('uiux-diagonal-marquee')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('uiux-radial-callouts')),
        findsOneWidget,
      );

      final exported = ctrl.exportJson();
      expect(exported, contains('"uiCloudScallop": true'));
      expect(exported, contains('"uiDiagonalMarquee": true'));
      expect(exported, contains('"uiSquadBentoKpi": true'));
      expect(exported, contains('"uiLimePillCta": true'));

      ctrl.savePage('ux-test');
      ctrl.resetUiUxFeatures();
      expect(ctrl.uiCloudScallop, isFalse);
      ctrl.loadPage('ux-test');
      await tester.pump();
      expect(ctrl.uiCloudScallop, isTrue);
      expect(ctrl.uiDiagonalMarquee, isTrue);
      expect(ctrl.uiSquadBentoKpi, isTrue);
      expect(ctrl.uiLimePillCta, isTrue);

      // 3. Apply Purely Clean 3D preset.
      await tester.ensureVisible(
        find.byKey(const ValueKey('feature-preset-purely')),
      );
      await tester.tap(find.byKey(const ValueKey('feature-preset-purely')));
      await tester.pump();
      expect(ctrl.effectiveDesignTheme.name, 'Purely Yogurt');
      expect(ctrl.uiBoundaryOverflow, isTrue);
      expect(ctrl.uiDiagonalMarquee, isFalse);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b143 Purely splash + HappiLoop scalloped portrait halo, curved arrow & outward CTAs render across default dashboard',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      expect(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is ScallopedBadgePainter,
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is PurelySplashCurvePainter,
        ),
        findsWidgets,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is CurvedPointerArrowPainter,
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is PosterKpiArchPainter,
        ),
        findsNWidgets(4),
      );
      expect(find.byIcon(Icons.chevron_right_rounded), findsWidgets);
      expect(find.byIcon(Icons.bolt_rounded), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b144 HappiLoop Squad default, Attend:Art unlocks/renders 13_blinkit, pinned Quick Dock, Info:Name White text & soft KPI boxes',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      final ctrl = LayoutDebugController.instance;
      expect(ctrl.effectiveDesignTheme.name, 'Futuristic Ice Glass');

      // 1. Applying 13_blinkit to Attend:Art unlocks & renders it + opens pinned Img/Anim dock.
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();

      ctrl.updateElement(
        'Attend:Art',
        ctrl.overrideFor('Attend:Art').copyWith(locked: true, cropTop: 0.9),
      );
      ctrl.selectElement('Attend:Art', openPanel: true);
      ctrl.applyImageToElement(
        'Attend:Art',
        'assets/material_pack/inbox/PulseVault/13_blinkit_grocery_bag_cutout.png',
      );
      await tester.pump();
      await tester.pump();

      expect(ctrl.overrideFor('Attend:Art').locked, isFalse);
      expect(ctrl.overrideFor('Attend:Art').cropTop, 0.0);
      expect(
        find.byKey(
          const ValueKey(
            'asset-assets/material_pack/inbox/PulseVault/13_blinkit_grocery_bag_cutout.png',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('studio-pinned-image-quick-dock')),
        findsOneWidget,
      );
      await tester.tap(find.text('Q-Zoom+'));
      await tester.pump();
      expect(ctrl.overrideFor('Attend:Art').imgScale, closeTo(1.15, 0.01));

      // 2. Selecting Info:Name routes cleanly to Text tab + White quick pill works.
      ctrl.selectElement('Info:Name', openPanel: true);
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const ValueKey('text-quick-White')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('text-quick-White')));
      await tester.pump();
      expect(ctrl.overrideFor('Info:Name').textColorValue, 0xFFFFFFFF);

      // 3. All 4 soft-white neumorphic KPI boxes render cleanly.
      for (final tag in const ['Attend', 'Workout', 'PayKPI', 'Body']) {
        expect(find.byKey(ValueKey('kpi-data-box-$tag')), findsOneWidget);
      }

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b145 Freeze text drag moves dx/dy cleanly, Text Studio Pro quick dock & FX, Purely Yogurt default & KPI Advertiser Stage',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      final ctrl = LayoutDebugController.instance;
      expect(ctrl.effectiveDesignTheme.name, 'Futuristic Ice Glass');
      expect(
        find.byKey(const ValueKey('kpi-advertiser-stage')),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();

      // 1. Freeze:Sub, Freeze:Date, Freeze:Days move cleanly by dx/dy even on compact height.
      for (final textId in const ['Freeze:Sub', 'Freeze:Date', 'Freeze:Days']) {
        ctrl.selectElement(textId, openPanel: true);
        await tester.pump();
        await tester.pump();
        expect(
          find.byKey(const ValueKey('studio-pinned-text-quick-dock')),
          findsOneWidget,
        );
        final rect = ctrl.rectFor(textId);
        if (rect != null) {
          ctrl.beginCanvasGesture(rect.center);
          ctrl.canvasGestureUpdate(const Offset(12, 6), 1.0, 1);
          ctrl.endCanvasGesture();
          await tester.pump();
          expect(ctrl.overrideFor(textId).dx, closeTo(12.0, 0.5));
          expect(ctrl.overrideFor(textId).scale, 1.0);
        }
      }

      // 2. Quick Text Dock A+, Bold, Anim, Txt BG Yellow, UPPER & Glow work cleanly.
      ctrl.selectElement('Freeze:Date', openPanel: true);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('text-size-plus')));
      await tester.tap(find.byKey(const ValueKey('text-bold-toggle')));
      await tester.tap(find.byKey(const ValueKey('text-anim-cycle')));
      await tester.pump();

      final dateOv = ctrl.overrideFor('Freeze:Date');
      expect(dateOv.fontSizeDelta, closeTo(2.0, 0.01));
      expect(dateOv.fontWeightLevel, 3);
      expect(dateOv.animType, isNot(DebugAnimType.none));

      ctrl.updateElement(
        'Freeze:Days',
        ctrl
            .overrideFor('Freeze:Days')
            .copyWith(
              textBgColorValue: 0xFFFACC15,
              textGradientValue: 0xFFE11D38,
              textGlow: true,
              textUpper: true,
              letterSpacingDelta: 1.5,
            ),
      );
      await tester.pump();
      expect(ctrl.exportJson(), contains('"textBgColorValue":'));
      expect(ctrl.exportJson(), contains('"textGradientValue":'));
      expect(ctrl.exportJson(), contains('"textUpper": true'));

      // 3. Features Lab exposes Purely Glass, Ad Yellow Stage, Flavor Caps toggles.
      await tester.ensureVisible(find.text('Features'));
      await tester.tap(find.text('Features'));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('feature-toggle-purelyGlass')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('feature-toggle-advertiserStage')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('feature-toggle-purelyFlavorCaps')),
        findsOneWidget,
      );

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b146 Purely Yogurt x HappiLoop Squad full UI/UX fusion defaults render cleanly on 360x780',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      final ctrl = LayoutDebugController.instance;
      expect(ctrl.effectiveDesignTheme.name, 'Futuristic Ice Glass');
      expect(ctrl.effectiveDesignTheme.canvasTop, 0xFFEAF2FF);
      expect(ctrl.uiAuraPearlMode, isTrue);
      expect(ctrl.uiEmeraldProgressBar, isFalse);
      expect(ctrl.uiCloudScallop, isFalse);
      expect(ctrl.uiTwoToneHeaders, isFalse);
      expect(ctrl.uiPurelyFlavorCaps, isFalse);

      // Switching back to optional Purely Yogurt preset enables all legacy options cleanly.
      ctrl.applyPurelyStudioPreset();
      await tester.pump();
      expect(ctrl.effectiveDesignTheme.name, 'Purely Yogurt');
      expect(ctrl.effectiveDesignTheme.canvasTop, 0xFF28105B);
      expect(ctrl.uiCloudScallop, isTrue);
      expect(ctrl.uiTwoToneHeaders, isTrue);
      expect(ctrl.uiRadialCallouts, isTrue);
      expect(ctrl.uiPurelyGlass, isTrue);
      expect(ctrl.uiAdvertiserStage, isTrue);
      expect(ctrl.uiPurelyFlavorCaps, isTrue);
      expect(ctrl.uiDiagonalMarquee, isFalse);

      expect(find.byType(PurelyLeafSprout), findsWidgets);
      expect(
        find.byKey(const ValueKey('uiux-radial-callouts')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b147 Feature-as-Theme presets + Spline 3D tilt, Framer motion & XD variants render cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      final ctrl = LayoutDebugController.instance;

      // 1. All 4 new Unslop / Pro Tool themes switch cleanly with matching UX flags.
      for (final name in const [
        'Porcelain Minimal',
        'Obsidian Fitness Dark',
        'Spline 3D Bento',
        'Framer Motion Glass',
      ]) {
        final theme = kBuiltinDesignThemes.firstWhere((t) => t.name == name);
        ctrl.applyDesignTheme(theme);
        await tester.pump();
        expect(ctrl.effectiveDesignTheme.name, name);
        expect(tester.takeException(), isNull);
      }
      ctrl.applyDesignTheme(
        kBuiltinDesignThemes.firstWhere((t) => t.name == 'Porcelain Minimal'),
      );
      await tester.pump();
      expect(ctrl.uiCloudScallop, isFalse);
      expect(ctrl.uiAdvertiserStage, isFalse);
      expect(ctrl.uiPurelyFlavorCaps, isFalse);

      // 2. Spline 3D, Framer Motion, and Adobe XD style variants mutate & serialize cleanly.
      ctrl.selectElement('CheckIn', openPanel: true);
      await tester.pump();
      ctrl.apply3DPreset(['CheckIn'], '3D Card');
      ctrl.applyFramerMotionPreset(['CheckIn'], 'Spring Pop');
      ctrl.applyQuickStyleVariant(['CheckIn'], 'Glass');
      await tester.pump();

      final ov = ctrl.overrideFor('CheckIn');
      expect(ov.tiltXDeg, closeTo(8.0, 0.01));
      expect(ov.tiltYDeg, closeTo(-10.0, 0.01));
      expect(ov.animType, DebugAnimType.popScale);
      expect(ov.pressScale, closeTo(0.92, 0.01));
      expect(ctrl.exportJson(), contains('"tiltXDeg": 8.0'));

      // 3. Low bgStrength on CheckIn/Freeze never crashes contrast logic.
      ctrl.updateElement(
        'CheckIn',
        ctrl.overrideFor('CheckIn').copyWith(bgStrength: 0.1),
      );
      await tester.pump();
      ctrl.resetElementOverridesKeepTheme();
      expect(ctrl.overrideFor('CheckIn').isDefault, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b148 Portrait:Art frontmost selection, Unlock banner, HideBar/Drag, Pin Assets & Pro Tools (Figma/Framer/Spline/XD)',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      final ctrl = LayoutDebugController.instance;
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();

      // 1. Portrait frontmost graphic (`Portrait:Art`) selects cleanly on tap above plate/card.
      final artRect = ctrl.rectFor('Portrait:Art');
      expect(artRect, isNotNull);
      ctrl.selectAtPosition(artRect!.center);
      await tester.pump();
      expect(ctrl.selectedId, 'Portrait:Art');

      // 2. Locked element exposes prominent Unlock banner & unlocks cleanly.
      ctrl.toggleElementLock('Portrait:Art');
      ctrl.requestInspectorTab(0);
      await tester.pump();
      expect(
        find.byKey(const ValueKey('header-unlock-banner')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('header-unlock-banner')));
      await tester.pump();
      expect(ctrl.overrideFor('Portrait:Art').locked, isFalse);

      // 3. Figma Align & Snap 8px grid work cleanly.
      ctrl.toggleSnapToGrid();
      expect(ctrl.snapToGrid, isTrue);
      ctrl.alignElementToCanvas(['Portrait:Art'], 'centerH');
      await tester.pump();

      // 4. Pro Studio (Figma, Framer, Spline 3D, Adobe XD) opens and switches suites cleanly.
      ctrl.toggleProToolsPanel();
      await tester.pump();
      expect(find.byKey(const ValueKey('pro-tools-panel')), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byKey(ValueKey('pro-suite-tab-$i')));
        await tester.pump();
      }
      ctrl.toggleProToolsPanel();
      await tester.pump();

      // 5. Toolbar HideBar / Show Tools toggle works cleanly.
      ctrl.toggleToolBarHidden();
      await tester.pump();
      expect(
        find.byKey(const ValueKey('restore-toolbar-button')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('restore-toolbar-button')));
      await tester.pump();
      expect(ctrl.toolBarHidden, isFalse);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b149 Portrait/Plate/Art apply live Img/Anim FX (dx/dy/scale/blur/fade), header unlock banner shows on all tabs & specVersion=2',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      final ctrl = LayoutDebugController.instance;
      expect(ctrl.exportJson(), contains('"specVersion": 2'));

      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();

      // 1. Portrait image FX (scale, dx, dy, blur, featherFade, opacity) wrap cleanly.
      ctrl.selectElement('Portrait', openPanel: true);
      ctrl.requestInspectorTab(4);
      ctrl.updateElement(
        'Portrait',
        ctrl
            .overrideFor('Portrait')
            .copyWith(
              imgScale: 1.25,
              imgDx: 14.0,
              imgDy: -22.0,
              imgOpacity: 0.85,
              imgFeatherFade: 0.5,
              imgBlur: 2.5,
            ),
      );
      await tester.pump();
      expect(find.byType(ImageFiltered), findsWidgets);
      expect(find.byType(ShaderMask), findsWidgets);

      // 2. Portrait:Plate also applies live image FX.
      ctrl.updateElement(
        'Portrait:Plate',
        ctrl.overrideFor('Portrait:Plate').copyWith(imgDx: 8.0, imgDy: -6.0),
      );
      await tester.pump();

      // 3. Locked Portrait exposes header unlock banner even while on Img/Anim tab.
      ctrl.toggleElementLock('Portrait');
      await tester.pump();
      expect(
        find.byKey(const ValueKey('header-unlock-banner')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('header-unlock-banner')));
      await tester.pump();
      expect(ctrl.overrideFor('Portrait').locked, isFalse);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b150 Stage 1 Figma Pro tools: per-corner radius (rTL..rBL), live paddingDelta, BlendMode compositor & JSON serialize',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      final ctrl = LayoutDebugController.instance;
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();

      ctrl.selectElement('CheckIn', openPanel: false);
      ctrl.toggleProToolsPanel();
      await tester.pump();
      expect(find.byKey(const ValueKey('pro-tools-panel')), findsOneWidget);

      final leafFinder = find.byKey(const ValueKey('figma-corner-leaf'));
      await tester.ensureVisible(leafFinder);
      await tester.pump();
      await tester.tap(leafFinder);
      final blendFinder = find.byKey(const ValueKey('figma-blend-3'));
      await tester.ensureVisible(blendFinder);
      await tester.pump();
      await tester.tap(blendFinder);
      ctrl.updateElement(
        'CheckIn',
        ctrl.overrideFor('CheckIn').copyWith(paddingDelta: 6.0),
      );
      await tester.pump();

      final ov = ctrl.overrideFor('CheckIn');
      expect(ov.rTL, 24.0);
      expect(ov.rTR, 4.0);
      expect(ov.rBR, 24.0);
      expect(ov.rBL, 4.0);
      expect(ov.blendModeIndex, 3);
      expect(ov.paddingDelta, closeTo(6.0, 0.01));
      expect(find.byType(ColorFiltered), findsWidgets);

      final exported = ctrl.exportJson();
      expect(exported, contains('"rTL": 24.0'));
      expect(exported, contains('"blendModeIndex": 3'));
      expect(exported, contains('"paddingDelta": 6.0'));

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b151 Stage 2 Framer Pro tools: motionCurveIndex, hoverLift, animDelayMs stagger & JSON serialize',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      final ctrl = LayoutDebugController.instance;
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();

      ctrl.selectElement('CheckIn', openPanel: false);
      ctrl.toggleProToolsPanel();
      await tester.pump();

      final framerTab = find.byKey(const ValueKey('pro-suite-tab-1'));
      await tester.ensureVisible(framerTab);
      await tester.tap(framerTab);
      await tester.pump();

      final curveFinder = find.byKey(const ValueKey('framer-curve-4'));
      await tester.ensureVisible(curveFinder);
      await tester.pump();
      await tester.tap(curveFinder);

      final delayFinder = find.byKey(const ValueKey('framer-delay-240'));
      await tester.ensureVisible(delayFinder);
      await tester.pump();
      await tester.tap(delayFinder);

      ctrl.applyFramerMotionPreset(const ['CheckIn'], 'Spring Pop');
      ctrl.updateElement(
        'CheckIn',
        ctrl.overrideFor('CheckIn').copyWith(hoverLift: 6.0),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final ov = ctrl.overrideFor('CheckIn');
      expect(ov.motionCurveIndex, 4);
      expect(ov.animDelayMs, 240);
      expect(ov.hoverLift, closeTo(6.0, 0.01));
      expect(find.byType(MouseRegion), findsWidgets);

      final exported = ctrl.exportJson();
      expect(exported, contains('"motionCurveIndex": 4'));
      expect(exported, contains('"animDelayMs": 240'));
      expect(exported, contains('"hoverLift": 6.0'));

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b152 Stage 3 Spline 3D Pro tools: 2D gimbal orbit, depthZ, frostBlur, specularSheen & JSON serialize',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      final ctrl = LayoutDebugController.instance;
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();

      ctrl.selectElement('CheckIn', openPanel: false);
      ctrl.toggleProToolsPanel();
      await tester.pump();

      final splineTab = find.byKey(const ValueKey('pro-suite-tab-2'));
      await tester.ensureVisible(splineTab);
      await tester.tap(splineTab);
      await tester.pump();

      final gimbalFinder = find.byKey(const ValueKey('spline-gimbal-pad'));
      await tester.ensureVisible(gimbalFinder);
      await tester.pump();
      await tester.drag(gimbalFinder, const Offset(18, -14));
      await tester.pump();

      ctrl.updateElement(
        'CheckIn',
        ctrl
            .overrideFor('CheckIn')
            .copyWith(
              depthZ: 45.0,
              specularSheen: 0.75,
              frostBlur: 10.0,
              glassOpacity: 0.37,
            ),
      );
      await tester.pump();

      final ov = ctrl.overrideFor('CheckIn');
      expect(ov.tiltXDeg, greaterThan(0.0));
      expect(ov.tiltYDeg, greaterThan(0.0));
      expect(ov.depthZ, closeTo(45.0, 0.01));
      expect(ov.specularSheen, closeTo(0.75, 0.01));
      expect(ov.frostBlur, closeTo(10.0, 0.01));
      expect(ov.glassOpacity, closeTo(0.37, 0.01));
      expect(find.byType(BackdropFilter), findsWidgets);

      final exported = ctrl.exportJson();
      expect(exported, contains('"depthZ": 45.0'));
      expect(exported, contains('"specularSheen": 0.75'));
      expect(exported, contains('"frostBlur": 10.0'));
      final decoded = ElementOverride.fromJson(
        jsonDecode(exported)['elements']['CheckIn'] as Map<String, dynamic>,
      );
      expect(decoded.glassOpacity, closeTo(0.37, 0.01));

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b153 Stage 4 Adobe XD Pro tools: Sync Peers, WCAG Contrast Guard, Prototype Flow Map, Viewport 680 & UI polish',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      final ctrl = LayoutDebugController.instance;
      expect(ctrl.effectiveDesignTheme.kpiColors.toSet().length, 4);

      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();

      ctrl.selectElement('AttendKPI', openPanel: false);
      ctrl.updateElement(
        'AttendKPI',
        ctrl
            .overrideFor('AttendKPI')
            .copyWith(
              borderRadius: 22.0,
              frostBlur: 8.0,
              bgColorValue: 0xFFFFFFFF,
              textColorValue: 0xFFE2E8F0,
              tapModule: 'attendance',
            ),
      );
      ctrl.toggleProToolsPanel();
      await tester.pump();

      final xdTab = find.byKey(const ValueKey('pro-suite-tab-3'));
      await tester.ensureVisible(xdTab);
      await tester.tap(xdTab);
      await tester.pump();

      expect(ctrl.contrastRatioForElement('AttendKPI'), lessThan(4.5));
      expect(find.textContaining('Low !'), findsOneWidget);

      final fixFinder = find.byKey(const ValueKey('xd-wcag-fix'));
      await tester.ensureVisible(fixFinder);
      await tester.pump();
      await tester.tap(fixFinder);
      await tester.pump();
      expect(
        ctrl.contrastRatioForElement('AttendKPI'),
        greaterThanOrEqualTo(4.5),
      );
      expect(find.textContaining('AA ✓'), findsOneWidget);

      final syncFinder = find.byKey(const ValueKey('xd-sync-peers'));
      await tester.ensureVisible(syncFinder);
      await tester.pump();
      await tester.tap(syncFinder);
      await tester.pump();
      expect(ctrl.overrideFor('WorkoutKPI').borderRadius, 22.0);
      expect(ctrl.overrideFor('BodyKPI').frostBlur, closeTo(8.0, 0.01));

      expect(find.text('AttendKPI → attendance'), findsOneWidget);

      final vp680Finder = find.byKey(const ValueKey('xd-vp-680'));
      await tester.ensureVisible(vp680Finder);
      await tester.pump();
      await tester.tap(vp680Finder);
      await tester.pump();
      expect(ctrl.previewWidth, closeTo(680.0, 0.5));

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b157 Step 1/5 Deep Figma Engine: Squircle cornerSmoothing, Vector Mask, Boolean Ops (Path.combine), Dev Specs & JSON',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      final ctrl = LayoutDebugController.instance;
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();

      ctrl.selectElement('CheckIn', openPanel: false);
      ctrl.updateElement(
        'CheckIn',
        ctrl.overrideFor('CheckIn').copyWith(cornerSmoothing: 0.8),
      );
      ctrl.toggleProToolsPanel();
      await tester.pump();

      final maskFinder = find.byKey(const ValueKey('figma-mask-4'));
      await tester.ensureVisible(maskFinder);
      await tester.pump();
      await tester.tap(maskFinder);
      await tester.pump();
      expect(ctrl.overrideFor('CheckIn').shapeMaskIndex, 4);

      expect(find.byKey(const ValueKey('figma-dev-specs')), findsOneWidget);
      expect(find.textContaining('Dev Specs: CheckIn'), findsOneWidget);

      final boolFinder = find.byKey(const ValueKey('figma-bool-2'));
      await tester.ensureVisible(boolFinder);
      await tester.pump();
      await tester.tap(boolFinder);
      await tester.pump();
      expect(ctrl.shapes.isNotEmpty, isTrue);
      expect(ctrl.shapes.last.boolOpIndex, 2);

      final exported = ctrl.exportJson();
      expect(exported, contains('"cornerSmoothing": 0.8'));
      expect(exported, contains('"shapeMaskIndex": 4'));
      expect(exported, contains('"boolOpIndex": 2'));

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b157 Step 2/5 Deep Framer Engine: StudioSpringDragWrapper, Stiffness/Damping, ScrollParallax, PressTint & JSON',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      final ctrl = LayoutDebugController.instance;
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();

      ctrl.selectElement('CheckIn', openPanel: false);
      ctrl.toggleProToolsPanel();
      await tester.pump();

      final framerTab = find.byKey(const ValueKey('pro-suite-tab-1'));
      await tester.ensureVisible(framerTab);
      await tester.tap(framerTab);
      await tester.pump();

      final dragToggle = find.byKey(
        const ValueKey('framer-spring-drag-toggle'),
      );
      await tester.ensureVisible(dragToggle);
      await tester.pump();
      await tester.tap(dragToggle);

      final onceToggle = find.byKey(const ValueKey('framer-anim-once-toggle'));
      await tester.ensureVisible(onceToggle);
      await tester.pump();
      await tester.tap(onceToggle);

      final variantToggle = find.byKey(const ValueKey('framer-variant-toggle'));
      await tester.ensureVisible(variantToggle);
      await tester.pump();
      await tester.tap(variantToggle);

      final kpiWaveFinder = find.byKey(const ValueKey('framer-kpi-wave'));
      await tester.ensureVisible(kpiWaveFinder);
      await tester.pump();
      await tester.tap(kpiWaveFinder);

      final tintFinder = find.byKey(const ValueKey('framer-press-tint-sky'));
      await tester.ensureVisible(tintFinder);
      await tester.pump();
      await tester.tap(tintFinder);

      ctrl.updateElement(
        'CheckIn',
        ctrl
            .overrideFor('CheckIn')
            .copyWith(
              springStiffness: 420.0,
              springDamping: 16.0,
              scrollParallax: 0.4,
            ),
      );
      await tester.pump();

      final ov = ctrl.overrideFor('CheckIn');
      expect(ov.springDragEnabled, isTrue);
      expect(ov.animOnce, isTrue);
      expect(ov.variantToggleEnabled, isTrue);
      expect(ov.pressBgColorValue, 0xFF38BDF8);
      expect(ov.springStiffness, closeTo(420.0, 0.1));
      expect(ov.scrollParallax, closeTo(0.4, 0.01));
      expect(ctrl.overrideFor('AttendKPI').animDelayMs, 0);
      expect(ctrl.overrideFor('BodyKPI').animDelayMs, 270);

      // Switch to Preview mode and verify StudioSpringDragWrapper & StudioScrollParallaxWrapper mount cleanly.
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();
      expect(find.byType(StudioSpringDragWrapper), findsOneWidget);
      expect(find.byType(StudioScrollParallaxWrapper), findsOneWidget);

      final exported = ctrl.exportJson();
      expect(exported, contains('"springDragEnabled": true'));
      expect(exported, contains('"animOnce": true'));
      expect(exported, contains('"variantToggleEnabled": true'));
      expect(exported, contains('"springStiffness": 420'));
      expect(exported, contains('"scrollParallax": 0.4'));

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b157 Step 3/5 Deep Spline 3D Engine: MatCap shaders, Fresnel rim, Look-At 3D pointer tilt, Radial Cloner & JSON',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      final ctrl = LayoutDebugController.instance;
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();

      ctrl.selectElement('CheckIn', openPanel: false);
      ctrl.toggleProToolsPanel();
      await tester.pump();

      final splineTab = find.byKey(const ValueKey('pro-suite-tab-2'));
      await tester.ensureVisible(splineTab);
      await tester.tap(splineTab);
      await tester.pump();

      final holoFinder = find.byKey(const ValueKey('spline-matcap-4'));
      await tester.ensureVisible(holoFinder);
      await tester.pump();
      await tester.tap(holoFinder);

      final followFinder = find.byKey(const ValueKey('spline-follow-3d'));
      await tester.ensureVisible(followFinder);
      await tester.pump();
      await tester.tap(followFinder);

      final clonerFinder = find.byKey(const ValueKey('spline-cloner-radial'));
      await tester.ensureVisible(clonerFinder);
      await tester.pump();
      await tester.tap(clonerFinder);

      ctrl.updateElement(
        'CheckIn',
        ctrl.overrideFor('CheckIn').copyWith(fresnelRim: 0.75),
      );
      await tester.pump();

      final ov = ctrl.overrideFor('CheckIn');
      expect(ov.matcapPreset, 4);
      expect(ov.followCursor3D, isTrue);
      expect(ov.fresnelRim, closeTo(0.75, 0.01));
      expect(ctrl.shapes.length, greaterThanOrEqualTo(5));

      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();
      expect(find.byType(StudioLookAt3DWrapper), findsOneWidget);

      final exported = ctrl.exportJson();
      expect(exported, contains('"matcapPreset": 4'));
      expect(exported, contains('"followCursor3D": true'));
      expect(exported, contains('"fresnelRim": 0.75'));

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b157 Steps 1/2/3/4/5 Pro Engines: Figma Codegen, Framer Graph, Spline Mesh, XD Repeat Grid & Stitch/TV',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      final ctrl = LayoutDebugController.instance;
      await tester.ensureVisible(
        find.byKey(const ValueKey('studio-toggle-button')),
      );
      await tester.tap(find.byKey(const ValueKey('studio-toggle-button')));
      await tester.pump();

      ctrl.selectElement('CheckIn', openPanel: false);
      ctrl.toggleProToolsPanel();
      await tester.pump();

      // Step 1: Figma Dev Specs codegen
      final codeModeFinder = find.byKey(const ValueKey('figma-codegen-mode'));
      await tester.ensureVisible(codeModeFinder);
      await tester.pump();
      await tester.tap(codeModeFinder);
      await tester.pump();
      expect(ctrl.generateComponentCode('CheckIn'), contains('Container('));
      expect(
        ctrl.generateComponentCode('CheckIn', compose: true),
        contains('@Composable'),
      );

      // Step 2: Framer curve graph
      final framerTab = find.byKey(const ValueKey('pro-suite-tab-1'));
      await tester.ensureVisible(framerTab);
      await tester.tap(framerTab);
      await tester.pump();
      expect(find.byType(StudioSpringCurveGraph), findsOneWidget);

      // Step 3: Spline 3D single mesh preview
      final splineTab = find.byKey(const ValueKey('pro-suite-tab-2'));
      await tester.ensureVisible(splineTab);
      await tester.tap(splineTab);
      await tester.pump();
      expect(
        find.byKey(const ValueKey('spline-3d-mesh-preview')),
        findsOneWidget,
      );
      expect(find.byType(Studio3DMeshPreview), findsOneWidget);

      // Step 4: Adobe XD Repeat Grid 2x2
      final xdTab = find.byKey(const ValueKey('pro-suite-tab-3'));
      await tester.ensureVisible(xdTab);
      await tester.tap(xdTab);
      await tester.pump();
      final repeatFinder = find.byKey(const ValueKey('xd-repeat-2x2'));
      await tester.ensureVisible(repeatFinder);
      await tester.pump();
      await tester.tap(repeatFinder);
      await tester.pump();
      expect(ctrl.shapes.length, greaterThanOrEqualTo(4));

      // Step 5: Stitch Offline Prompt, Wireframe Audit & 4-Platform Device Profile (TV 1280)
      final stitchTab = find.byKey(const ValueKey('pro-suite-tab-4'));
      await tester.ensureVisible(stitchTab);
      await tester.tap(stitchTab);
      await tester.pump();

      final presetFinder = find.byKey(const ValueKey('stitch-preset-Neon 3D'));
      await tester.ensureVisible(presetFinder);
      await tester.pump();
      await tester.tap(presetFinder);
      await tester.pump();
      expect(ctrl.effectiveDesignTheme.name, 'Obsidian Fitness Dark');

      final wireframeFinder = find.byKey(
        const ValueKey('stitch-wireframe-toggle'),
      );
      await tester.ensureVisible(wireframeFinder);
      await tester.pump();
      await tester.tap(wireframeFinder);
      await tester.pump();
      expect(ctrl.wireframeMode, isTrue);

      final tvFinder = find.byKey(const ValueKey('stitch-device-3'));
      await tester.ensureVisible(tvFinder);
      await tester.pump();
      await tester.tap(tvFinder);
      await tester.pump();
      expect(ctrl.studioDeviceProfile, 3);
      expect(ctrl.previewWidth, closeTo(1280.0, 0.1));

      // Verify Stitch prompt round-trip back to Phone 360 & Undo restoration.
      ctrl.applyStitchPrompt('Porcelain mobile minimal');
      await tester.pump();
      expect(ctrl.studioDeviceProfile, 0);
      expect(ctrl.previewWidth, 0.0);
      expect(ctrl.effectiveDesignTheme.name, 'Porcelain Minimal');

      ctrl.undo();
      await tester.pump();
      expect(ctrl.studioDeviceProfile, 3);
      expect(ctrl.effectiveDesignTheme.name, 'Obsidian Fitness Dark');

      // Verify Figma Boolean Op on open line stroke + Studio Tap-mode Physics & Look-At.
      ctrl.addShape(StudioShapeKind.line);
      final combined = ctrl.combineShapesBoolean(2);
      expect(combined.kind, StudioShapeKind.rect);
      expect(combined.boolOpIndex, 2);

      ctrl.updateElement(
        'CheckIn',
        ctrl
            .overrideFor('CheckIn')
            .copyWith(
              cornerSmoothing: 0.6,
              rTL: 24,
              rTR: 4,
              rBR: 24,
              rBL: 4,
              springDragEnabled: true,
              followCursor3D: true,
            ),
      );
      ctrl.toggleEditMode();
      await tester.pump();
      expect(ctrl.editMode, isFalse);
      expect(find.byType(StudioSpringDragWrapper), findsOneWidget);
      expect(find.byType(StudioLookAt3DWrapper), findsOneWidget);
      ctrl.toggleEditMode();
      await tester.pump();

      final exported = ctrl.exportJson();
      expect(exported, contains('"wireframeMode": true'));
      expect(exported, contains('"studioDeviceProfile": 3'));

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(ctrl.wireframeMode, isFalse);
      expect(ctrl.studioDeviceProfile, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b164 10 shade families (260 shades + 30 gradients + 10 themes) wire into Theme tray & Studio color picker',
    (tester) async {
      // 1. Catalog completeness: 10 families, exact 260 numbered shades & 30 gradients.
      expect(kStudioShadeFamilies.length, 10);
      final totalShades = kStudioShadeFamilies.fold<int>(
        0,
        (sum, fam) => sum + fam.shades.length,
      );
      final totalGradients = kStudioShadeFamilies.fold<int>(
        0,
        (sum, fam) => sum + fam.gradients.length,
      );
      expect(totalShades, 260);
      expect(totalGradients, 30);

      final emerald = findStudioShade(0xFF046A38);
      expect(emerald, isNotNull);
      expect(emerald!.familyTitle, 'Green');
      expect(emerald.shade.fullLabel, '02 Emerald Green · #046A38');

      // All 10 new Shade Collection Themes & Token Sets exist in built-ins.
      for (final t in kShadeCollectionThemes) {
        expect(kBuiltinDesignThemes.any((b) => b.name == t.name), isTrue);
        expect(kBuiltinTokenSets.any((s) => s.name == t.tokenSetName), isTrue);
      }

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // 2. Open Theme tray and apply one of the 10 new shade themes + custom shade/gradient.
      await tester.tap(find.text('Theme').first);
      await tester.pump();

      final goldTheme = kShadeCollectionThemes.firstWhere(
        (t) => t.name == 'Gold Silk 10',
      );
      ctrl.applyDesignTheme(goldTheme);
      await tester.pump();
      expect(ctrl.effectiveDesignTheme.name, 'Gold Silk 10');
      expect(ctrl.activeTokenSet.name, '10 Shades Gold');

      // Open 260 Shades picker from Theme tray, select Neon -> Cyber Purple (#A600FF).
      await tester.ensureVisible(
        find.byKey(const ValueKey('quick-theme-260-shades')),
      );
      await tester.tap(find.byKey(const ValueKey('quick-theme-260-shades')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('shade-family-neon')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('shade-family-neon')));
      await tester.pump();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('shade-neon-12')),
        120.0,
        scrollable: find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(Scrollable),
            )
            .last,
      );
      await tester.ensureVisible(find.byKey(const ValueKey('shade-neon-12')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('shade-neon-12')));
      await tester.pump();
      expect(ctrl.dashboardBgColor, 0xFFA600FF);
      // Dialog stays open live for consecutive shade auditioning until Done.
      expect(find.byKey(const ValueKey('picker-done-btn')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('picker-done-btn')));
      await tester.pumpAndSettle();

      // Verify Progress:Bar, Rail & KPIStats accept shades + gradients directly.
      ctrl.applyShadeColorToTarget(
        'Progress:Bar',
        0xFFFF0099,
        gradientToValue: 0xFFFF6A00,
        mode: 'bg',
      );
      await tester.pump();
      expect(ctrl.overrideFor('Progress:Bar').bgColorValue, 0xFFFF0099);
      expect(ctrl.overrideFor('Progress:Bar').bgGradientValue, 0xFFFF6A00);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b165 live non-closing multi-target Tune FX, strict synced Clip Inside, and Cutout/Crop/Color Photo Studio',
    (tester) async {
      // 1. Pure-Dart StudioBitmapEngine verification (Tap Wand, Lasso, Brush,
      // Keep vs Delete Selection, AutoTrim, Crop, Resize, Hue/Sat/Contrast).
      const w = 12;
      const h = 12;
      final rgba = Uint8List(w * h * 4);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final i = (y * w + x) * 4;
          final isSubject = x >= 4 && x <= 7 && y >= 4 && y <= 7;
          rgba[i] = isSubject ? 220 : 20;
          rgba[i + 1] = isSubject ? 40 : 120;
          rgba[i + 2] = isSubject ? 60 : 230;
          rgba[i + 3] = 255;
        }
      }

      // Tap Wand inside subject -> keeps subject, removes blue background.
      final wandMask = StudioBitmapEngine.floodFillSelectMask(
        rgba,
        w,
        h,
        5,
        5,
        tolerance: 30,
      );
      expect(wandMask[5 * w + 5], 255);
      expect(wandMask[0], 0);

      final keepSubj = StudioBitmapEngine.applyMaskCutout(
        rgba,
        w,
        h,
        wandMask,
        keepSelected: true,
        featherPx: 0,
      );
      expect(keepSubj[(5 * w + 5) * 4 + 3], 255);
      expect(keepSubj[3], 0);

      // Delete Selection (Keep BG / Invert): removes subject, keeps background.
      final deleteSubj = StudioBitmapEngine.applyMaskCutout(
        rgba,
        w,
        h,
        wandMask,
        keepSelected: false,
        featherPx: 0,
      );
      expect(deleteSubj[(5 * w + 5) * 4 + 3], 0);
      expect(deleteSubj[3], 255);

      // Circle Lasso polygon selection around center square.
      final lassoMask = StudioBitmapEngine.polygonSelectMask(w, h, const [
        Offset(0.25, 0.25),
        Offset(0.75, 0.25),
        Offset(0.75, 0.75),
        Offset(0.25, 0.75),
      ]);
      expect(lassoMask[5 * w + 5], 255);
      expect(lassoMask[0], 0);

      // Keep/Erase brush strokes + crop + resize + color grading.
      final brushed = StudioBitmapEngine.brushStrokeMask(
        Uint8List(w * h),
        w,
        h,
        const Offset(0.1, 0.1),
        const Offset(0.5, 0.5),
        2.0,
        erase: false,
      );
      expect(brushed[1 * w + 1], 255);

      final trimRect = StudioBitmapEngine.computeAutoTrimRect(keepSubj, w, h);
      final cropped = StudioBitmapEngine.cropRgba(keepSubj, w, h, trimRect);
      expect(cropped.width, lessThan(w));
      final upscaled = StudioBitmapEngine.resizeRgbaBilinear(
        cropped.rgba,
        cropped.width,
        cropped.height,
        24,
        24,
        sharpenAmount: 0.35,
      );
      expect(upscaled.length, 24 * 24 * 4);

      final recolored = StudioBitmapEngine.adjustImageColorsRgba(
        rgba,
        w,
        h,
        hueDeg: 90,
        saturation: 1.4,
        contrast: 1.15,
      );
      expect(recolored[(5 * w + 5) * 4], isNot(rgba[(5 * w + 5) * 4]));

      // 2. Multi-target + Tune FX + Candy Pop clean theme switch + Synced Clip Inside.
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // Apply stale tint on Body, then switch to Candy Pop 30 -> stale tint clears cleanly.
      ctrl.applyShadeColorToTargets(const ['Body', 'CheckIn'], 0xFF013220);
      final candyTheme = kShadeCollectionThemes.firstWhere(
        (t) => t.name == 'Candy Pop 30',
      );
      ctrl.applyDesignTheme(candyTheme);
      await tester.pump();
      expect(ctrl.overrideFor('Body').bgColorValue, isNull);
      expect(ctrl.overrideFor('CheckIn').bgColorValue, isNull);

      // Multi-target color & intensity adjustment + Synced Clip Inside on Body.
      ctrl.applyShadeColorToTargets(
        const ['Attend', 'Body'],
        0xFFE74694,
        gradientToValue: 0xFF7A4BA4,
        strength: 0.72,
      );
      expect(ctrl.overrideFor('Attend').bgStrength, closeTo(0.72, 0.01));
      expect(ctrl.overrideFor('Body').bgColorValue, 0xFFE74694);

      ctrl.setSyncedClipContent(const ['Body:Art'], true);
      expect(ctrl.overrideFor('Body').clipContent, isTrue);
      expect(ctrl.overrideFor('Body:Art').clipContent, isTrue);

      // 3. Open Theme tray + Multi + Tune FX UI toggles cleanly.
      await tester.tap(find.text('Theme').first);
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const ValueKey('quick-theme-tune-fx')),
      );
      await tester.tap(find.byKey(const ValueKey('quick-theme-tune-fx')));
      await tester.pump();
      expect(find.text('Intensity'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('quick-theme-multi-toggle')),
      );
      await tester.tap(find.byKey(const ValueKey('quick-theme-multi-toggle')));
      await tester.pump();
      expect(find.text('Multi ✓'), findsOneWidget);

      // 4. Open interactive Cutout/Crop/Color Photo Studio widget sheet across all tabs.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StudioImageCutoutAndEditSheet(
              initialRgba: rgba,
              initialWidth: w,
              initialHeight: h,
              title: 'Body:Art',
              onSavePng: (_, __, ___) async {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('image-studio-canvas')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('image-studio-tab-crop')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('image-studio-tab-color')));
      await tester.pump();

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b166: PromoGfx Front+Ovfl unclips pass shells, corner leaves selectable, Multi-Groups + panel Undo/Redo + Assets 2-row Grid',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      ctrl.setUiMintLeaves(true);
      if (!ctrl.enabled) ctrl.toggleEnabled();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // 1. Leaves under bell & footer corners are now registered editable tags.
      expect(
        ctrl.registeredIds,
        containsAll([
          'Info:Leaves',
          'FooterLeaves:L',
          'FooterLeaves:R',
          'PromoGfx',
        ]),
      );

      // 2. Promoting PromoGfx to Front+Ovfl unclips PromoGfx, Pay+Promo, PassFrame, and sets zLayer=1.
      ctrl.addImageLayer(
        'PromoGfx',
        'assets/material_pack/inbox/PulseVault/01_member_bodybuilder.webp',
        aboveContent: false,
      );
      ctrl.promoteFrontOverflow(const ['PromoGfx']);
      await tester.pump();
      expect(ctrl.overrideFor('PromoGfx').zLayer, 1);
      expect(ctrl.overrideFor('PromoGfx').clipContent, isFalse);
      expect(ctrl.overrideFor('Pay+Promo').clipContent, isFalse);
      expect(ctrl.overrideFor('PassFrame').clipContent, isFalse);
      expect(
        ctrl.overrideFor('PromoGfx').extraImages.first.aboveContent,
        isTrue,
      );
      expect(
        ctrl.overrideFor('PromoGfx').extraImages.first.clipInside,
        isFalse,
      );

      // 3. Inline Undo/Redo inside open Assets drawer + 2-Row Grid / 1-Row toggle.
      await tester.ensureVisible(find.text('Assets'));
      await tester.tap(find.text('Assets'));
      await tester.pump();
      expect(find.byKey(const ValueKey('header-undo-assets')), findsOneWidget);
      expect(find.byKey(const ValueKey('header-redo-assets')), findsOneWidget);
      expect(find.byKey(const ValueKey('assets-grid-toggle')), findsOneWidget);
      expect(find.text('2-Row Grid'), findsOneWidget);
      final grid = find.byKey(const PageStorageKey('asset-drawer-grid'));
      expect(grid, findsOneWidget);
      final gridScroll = tester.state<ScrollableState>(
        find.descendant(of: grid, matching: find.byType(Scrollable)),
      );
      expect(gridScroll.position.axisDirection, AxisDirection.down);
      expect(gridScroll.position.maxScrollExtent, greaterThan(0));
      await tester.drag(grid, const Offset(0, -180));
      await tester.pump();
      expect(gridScroll.position.pixels, greaterThan(0));

      await tester.tap(find.byKey(const ValueKey('assets-grid-toggle')));
      await tester.pump();
      expect(find.text('1-Row'), findsOneWidget);
      final row = find.byKey(const PageStorageKey('asset-drawer-row'));
      expect(row, findsOneWidget);
      final rowScroll = tester.state<ScrollableState>(
        find.descendant(of: row, matching: find.byType(Scrollable)),
      );
      expect(rowScroll.position.axisDirection, AxisDirection.right);
      expect(rowScroll.position.maxScrollExtent, greaterThan(0));
      await tester.drag(row, const Offset(-180, 0));
      await tester.pump();
      expect(rowScroll.position.pixels, greaterThan(0));

      // Tap inline Undo inside Assets drawer without closing it.
      await tester.tap(find.byKey(const ValueKey('header-undo-assets')));
      await tester.pump();
      expect(ctrl.overrideFor('PromoGfx').zLayer, 0);
      await tester.tap(find.byKey(const ValueKey('header-redo-assets')));
      await tester.pump();
      expect(ctrl.overrideFor('PromoGfx').zLayer, 1);

      // Canvas background is an explicit target; choosing an asset applies it
      // immediately instead of inserting a placeholder or waiting for a later
      // component tap.
      await tester.tap(find.byKey(const ValueKey('assets-target-canvas-bg')));
      await tester.pump();
      final canvasAsset = ctrl.bundledAssets.first;
      ctrl.setDashboardBgImagePath(canvasAsset);
      expect(ctrl.dashboardBgImage, canvasAsset);

      // Free Layer inserts an independently movable image shape that can be
      // ordered behind or above the dashboard's other layers.
      await tester.tap(find.byKey(const ValueKey('assets-target-free-layer')));
      await tester.pump();
      final freeLayer = ctrl.addPresetComponent('image')!;
      ctrl.applyBgImageToElement(freeLayer.id, canvasAsset);
      final freeLayerId = freeLayer.id;
      expect(ctrl.shapeById(freeLayerId), isNotNull);
      expect(ctrl.overrideFor(freeLayerId).bgImageSource, canvasAsset);
      ctrl.bringToFront(freeLayerId);
      expect(ctrl.overrideFor(freeLayerId).zLayer, 1);
      ctrl.sendToBack(freeLayerId);
      expect(ctrl.overrideFor(freeLayerId).zLayer, -1);

      // 4. Smart 1-tap Multi-Group chip selects all 4 KPI Values at once.
      if (ctrl.assetsTrayOpen) ctrl.toggleAssetsTray();
      ctrl.selectElement('Attend:Val');
      ctrl.requestInspectorTab(1);
      await tester.pump();
      expect(
        find.byKey(const ValueKey('header-undo-inspector')),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('4 KPI Values'));
      await tester.tap(find.text('4 KPI Values'));
      await tester.pump();
      expect(ctrl.multiMode, isTrue);
      expect(
        ctrl.multiSelectedIds,
        containsAll(['Attend:Val', 'Workout:Val', 'PayKPI:Val', 'Body:Val']),
      );

      // 5. Theme tray also exposes inline Undo/Redo.
      ctrl.toggleQuickThemeTray();
      await tester.pump();
      expect(find.byKey(const ValueKey('header-undo-theme')), findsOneWidget);
      expect(find.byKey(const ValueKey('header-redo-theme')), findsOneWidget);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b167: Toolbar Gallery + PhotoLab, Gallery Vault multi-select, Extract Design transparent PNG & Dual Vault/Gallery save',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      const channel = MethodChannel('bad_gym/asset_picker');
      var savedVault = false;
      var savedGallery = false;
      final importedIds = <String>[];

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            switch (call.method) {
              case 'checkGalleryPermission':
              case 'requestGalleryPermission':
                return true;
              case 'listGalleryAlbums':
                return [
                  {'id': '__all__', 'name': 'All Gallery', 'count': 2},
                  {'id': 'cam', 'name': 'Camera', 'count': 2},
                ];
              case 'listGalleryImages':
                return [
                  {
                    'id': '101',
                    'name': 'shaker_cut.jpg',
                    'width': 800,
                    'height': 800,
                    'bucket': 'Camera',
                    'modifiedMs': 1700000000000,
                    'sizeBytes': 42000,
                  },
                  {
                    'id': '102',
                    'name': 'logo_badge.png',
                    'width': 512,
                    'height': 512,
                    'bucket': 'Camera',
                    'modifiedMs': 1700000001000,
                    'sizeBytes': 31000,
                  },
                ];
              case 'getGalleryThumbnail':
                return null;
              case 'importGalleryImages':
                final ids = (call.arguments['ids'] as List).cast<String>();
                importedIds.addAll(ids);
                return ids.map((id) => '/mock/vault/$id.png').toList();
              case 'listUploadedImages':
                return importedIds.map((id) => '/mock/vault/$id.png').toList();
              case 'listAssetFolders':
                return ['gallery', 'edited', 'vault'];
              case 'saveProcessedImage':
                savedVault = call.arguments['saveToVault'] == true;
                savedGallery = call.arguments['saveToGallery'] == true;
                return '/mock/vault/edited_design.png';
              default:
                return null;
            }
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // 1. Toolbar displays Gallery and PhotoLab buttons.
      expect(find.byKey(const ValueKey('toolbar-gallery-btn')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('toolbar-photolab-btn')),
        findsOneWidget,
      );

      // 2. Opening Gallery in Assets drawer lists albums + photos, multi-taps 2 photos & imports to Vault.
      await tester.ensureVisible(
        find.byKey(const ValueKey('toolbar-gallery-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('toolbar-gallery-btn')));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 30));
      }
      expect(find.byKey(const ValueKey('gallery-vault-grid')), findsOneWidget);
      expect(find.text('Camera (2)'), findsOneWidget);

      ctrl.toggleGalleryImageSelection('101');
      ctrl.toggleGalleryImageSelection('102');
      await tester.pump();
      expect(find.text('Add 2 to Vault + Assets'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('gallery-add-selected-btn')));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 30));
      }
      expect(importedIds, containsAll(['101', '102']));
      expect(ctrl.assetsSourceTab, 0);

      // 3. Extract Design Cutout + Trim + Sticker Rim + Vault/Gallery dual save.
      const w = 16;
      const h = 16;
      final rgba = Uint8List(w * h * 4);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final i = (y * w + x) * 4;
          final inside = x >= 4 && x <= 11 && y >= 4 && y <= 11;
          rgba[i] = inside ? 230 : 250;
          rgba[i + 1] = inside ? 40 : 250;
          rgba[i + 2] = inside ? 60 : 250;
          rgba[i + 3] = 255;
        }
      }
      final extracted = StudioBitmapEngine.extractDesignCutoutAndTrim(
        rgba,
        w,
        h,
      );
      expect(extracted.width, lessThan(w));
      final rimmed = StudioBitmapEngine.applyStickerOutlineRim(
        extracted.rgba,
        extracted.width,
        extracted.height,
      );
      expect(rimmed.length, extracted.width * extracted.height * 4);

      await ctrl.saveEditedPngBytes(
        Uint8List.fromList([137, 80, 78, 71]),
        saveToVault: true,
        saveToGallery: true,
      );
      expect(savedVault, isTrue);
      expect(savedGallery, isTrue);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StudioImageCutoutAndEditSheet(
              initialRgba: rgba,
              initialWidth: w,
              initialHeight: h,
              title: 'Gallery Cutout',
              onSavePng: (_, __, ___) async {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('cutout-extract-design')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('cutout-extract-design')));
      await tester.pump();

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b168: Floating shape layers stay pinned at exact coordinates when Editing/Studio turns OFF + Precision ColorMatch/Morph/EraseAlpha/Restore & Save Cutout Auto-Trim',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // 1. Add floating image/shape layer and verify it remains rendered at the EXACT
      // same position after turning Studio OFF (never vanishes or drops down).
      final shape = ctrl.addPresetComponent('badge');
      expect(shape, isNotNull);
      await tester.pump();
      final editPos = tester.getTopLeft(find.text(shape!.text));
      ctrl.toggleEnabled();
      await tester.pump();
      expect(ctrl.enabled, isFalse);
      expect(find.text(shape.text), findsOneWidget);
      final viewPos = tester.getTopLeft(find.text(shape.text));
      expect(viewPos, equals(editPos));

      // 2. Unit verify Precision Bitmap tools: ColorMatch, Morph (-1/+1), Direct EraseAlpha + Restore.
      const w = 16;
      const h = 16;
      final rgba = Uint8List(w * h * 4);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final i = (y * w + x) * 4;
          final inside = x >= 4 && x <= 11 && y >= 4 && y <= 11;
          rgba[i] = inside ? 220 : 250;
          rgba[i + 1] = inside ? 30 : 250;
          rgba[i + 2] = inside ? 50 : 250;
          rgba[i + 3] = 255;
        }
      }
      final base = Uint8List.fromList(rgba);
      final cm = StudioBitmapEngine.selectSimilarColorMask(rgba, w, h, 8, 8);
      expect(cm[8 * w + 8], 255);
      expect(cm[0], 0);
      final eroded = StudioBitmapEngine.morphMask(cm, w, h, dilate: false);
      expect(eroded[4 * w + 4], 0);
      final erased = StudioBitmapEngine.directPixelBrushStroke(
        rgba,
        base,
        w,
        h,
        const [Offset(0.5, 0.5)],
        3.0,
        erase: true,
      );
      expect(erased[(8 * w + 8) * 4 + 3], 0);
      final restored = StudioBitmapEngine.directPixelBrushStroke(
        erased,
        base,
        w,
        h,
        const [Offset(0.5, 0.5)],
        3.0,
        erase: false,
      );
      expect(restored[(8 * w + 8) * 4 + 3], 255);

      // 3. Auto-commit + Auto-Trim on Save Cutout PNG (does not overwrite widget).
      var savedW = 0;
      var savedH = 0;
      var appliedFlag = true;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StudioImageCutoutAndEditSheet(
              initialRgba: rgba,
              initialWidth: w,
              initialHeight: h,
              title: 'Attend:Art',
              onSavePng: (_, __, ___) async {},
              onSaveWithDestinations:
                  (
                    _,
                    outW,
                    outH, {
                    required saveToVault,
                    required saveToGallery,
                    bool applyToTarget = true,
                  }) async {
                    savedW = outW;
                    savedH = outH;
                    appliedFlag = applyToTarget;
                  },
            ),
          ),
        ),
      );
      await tester.pump();
      // Select inside box with Tap Wand, then hit Save PNG without Apply.
      final canvasBox = tester.getRect(
        find.byKey(const ValueKey('image-studio-canvas')),
      );
      await tester.tapAt(canvasBox.center);
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey('image-studio-save-cutout-btn')),
      );
      for (var i = 0; i < 6 && appliedFlag; i++) {
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
      }
      await tester.pump();
      expect(appliedFlag, isFalse);
      expect(savedW, lessThan(w));
      expect(savedH, lessThan(h));

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b169: Universal glass/close/minimize/drag panels, Pro->Context auto-route on tap, Info:Leaves & Chevrons selectable, Attend:Art Clip Inside vs Overflow, Parent->Child & Linear Gap/Batch Sync',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      ctrl.setUiMintLeaves(true);
      if (!ctrl.enabled) ctrl.toggleEnabled();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // 1. CheckIn:Chevron, Freeze:Chevron & Info:Leaves are registered and
      // selectable by direct tap (no longer blocked under Row/InkWell).
      expect(
        ctrl.registeredIds,
        containsAll(['CheckIn:Chevron', 'Freeze:Chevron', 'Info:Leaves']),
      );
      final leavesPos = ctrl.rectFor('Info:Leaves')!.center;
      ctrl.selectOnPointerDown(leavesPos);
      ctrl.handleCleanTap(leavesPos);
      await tester.pump();
      expect(ctrl.selectedId, 'Info:Leaves');
      ctrl.deleteElement('Info:Leaves');
      await tester.pump();
      expect(ctrl.overrideFor('Info:Leaves').hidden, isTrue);

      // 2. Opening Pro Studio adds unified Glass, Minimize, Close & Drag header;
      // selecting an image widget auto-closes Pro Studio & opens Image quick controls.
      ctrl.toggleProToolsPanel();
      await tester.pump();
      expect(ctrl.proToolsPanelOpen, isTrue);
      expect(find.byKey(const ValueKey('panel-glass-btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('panel-minimize-btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('panel-close-btn')), findsOneWidget);

      final startOp = ctrl.panelOpacity;
      await tester.tap(find.byKey(const ValueKey('panel-glass-btn')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('panel-glass-opacity-slider')),
        findsOneWidget,
      );
      expect(ctrl.panelOpacity, startOp);
      await tester.tap(find.text('14%').last);
      await tester.pump();
      expect(ctrl.panelOpacity, closeTo(0.14, 0.01));
      await tester.tap(find.byKey(const ValueKey('panel-glass-done')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('panel-minimize-btn')));
      await tester.pump();
      expect(ctrl.panelMinimized, isTrue);
      await tester.tap(find.byKey(const ValueKey('panel-minimize-btn')));
      await tester.pump();
      expect(ctrl.panelMinimized, isFalse);

      ctrl.selectElement('Attend:Art', openPanel: true);
      await tester.pump();
      expect(ctrl.proToolsPanelOpen, isFalse);
      expect(ctrl.panelExpanded, isTrue);
      expect(
        find.byKey(const ValueKey('studio-pinned-image-quick-dock')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('img-quick-clip-inside')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('img-quick-overflow')), findsOneWidget);

      // Closing via unified X closes the inspector cleanly.
      await tester.tap(find.byKey(const ValueKey('panel-close-btn')));
      await tester.pump();
      expect(ctrl.panelExpanded, isFalse);

      // 3. Strict Clip Inside vs Overflow synced on Attend / Attend:Art.
      ctrl.applyImageToElement(
        'Attend:Art',
        'assets/material_pack/inbox/PulseVault/13_blinkit_green_orb_3d.png',
      );
      ctrl.setSyncedClipContent(const ['Attend:Art'], true);
      await tester.pump();
      expect(ctrl.overrideFor('Attend:Art').clipContent, isTrue);
      expect(ctrl.overrideFor('Attend').clipContent, isTrue);
      ctrl.setSyncedClipContent(const ['Attend:Art'], false);
      await tester.pump();
      expect(ctrl.overrideFor('Attend:Art').clipContent, isFalse);

      // 4. Parent -> Child Frame Creation moves children when Parent moves,
      // plus Linear Gap spacing & Batch Typography Sync.
      ctrl.selectElement(null);
      ctrl.setMultiMode(true);
      ctrl.toggleMultiSelection('Attend');
      ctrl.toggleMultiSelection('Workout');
      ctrl.applyLinearGapMulti(gapDelta: 6.0, horizontal: true);
      expect(ctrl.overrideFor('Workout').dx, closeTo(6.0, 0.1));

      ctrl.syncTypographyAndStyleMulti(syncFontSize: true, syncTextColor: true);
      final frame = ctrl.createParentFrameFromSelection();
      expect(frame, isNotNull);
      expect(
        ctrl.componentDescendantsOf(frame!.id),
        containsAll(['Attend', 'Workout']),
      );
      final beforeWorkoutDx = ctrl.overrideFor('Workout').dx;
      ctrl.nudgeElement(frame.id, 10.0, 4.0);
      expect(
        ctrl.overrideFor('Workout').dx,
        closeTo(beforeWorkoutDx + 10.0, 0.1),
      );
      expect(ctrl.overrideFor('Attend').dy, closeTo(4.0, 0.1));

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b170 Stage 1: Crystal-Glass Resizable Drag Bar, Maximize/Skin/HUD dp+sp Ribbon, Strict Auto-Clip on Workout/Assets & Clip Inside toggle',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // 1. Crystal-Glass Drag Bar chrome with Skin/Minimize/Maximize/Close & Resize handle.
      expect(
        find.byKey(const ValueKey('studio-toolbar-glass')),
        findsOneWidget,
      );
      final toolbarRail = tester.widget<SingleChildScrollView>(
        find.byKey(const ValueKey('studio-toolbar-control-rail')),
      );
      expect(toolbarRail.scrollDirection, Axis.horizontal);
      final railScrollable = tester.state<ScrollableState>(
        find.descendant(
          of: find.byKey(const ValueKey('studio-toolbar-control-rail')),
          matching: find.byType(Scrollable),
        ),
      );
      expect(railScrollable.position.maxScrollExtent, greaterThan(0));
      await tester.drag(
        find.byKey(const ValueKey('studio-toolbar-control-rail')),
        const Offset(-620, 0),
      );
      await tester.pump();
      expect(railScrollable.position.pixels, greaterThan(0));
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('toolbar-skin-btn')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('toolbar-minimize-btn')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('toolbar-maximize-btn')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('toolbar-resize-handle')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('toolbar-skin-btn')));
      await tester.pump();
      expect(ctrl.glassSkin, 1);

      await tester.tap(find.byKey(const ValueKey('toolbar-maximize-btn')));
      await tester.pump();
      expect(ctrl.toolBarMaximized, isTrue);
      await tester.tap(find.byKey(const ValueKey('toolbar-maximize-btn')));
      await tester.pump();
      expect(ctrl.toolBarMaximized, isFalse);

      ctrl.resizeToolBarBy(const Offset(24, 30));
      expect(ctrl.toolBarSize, isNotNull);

      // 2. Live Telemetry HUD shows dp coordinates, WxH dp, Δ move, sp font & Clip:IN toggle.
      ctrl.selectElement('Workout:Art', openPanel: true);
      await tester.pump();
      final inspectorRect = tester.getRect(
        find.byKey(const ValueKey('studio-inspector-panel')),
      );
      expect(inspectorRect.right, closeTo(384, 1));
      expect(inspectorRect.left, greaterThan(0));
      ctrl.applyImageToElement(
        'Workout:Art',
        'assets/material_pack/inbox/PulseVault/13_blinkit_green_orb_3d.png',
      );
      ctrl.nudgeElement('Workout:Art', 8, -4);
      await tester.pump();
      expect(
        find.byKey(const ValueKey('studio-telemetry-hud')),
        findsOneWidget,
      );
      expect(find.textContaining('Δ(+8,-4)dp'), findsOneWidget);
      expect(find.byKey(const ValueKey('hud-clip-toggle')), findsOneWidget);
      expect(find.text('Clip:IN'), findsOneWidget);

      // 3. Tapping HUD Clip:IN toggles strict synced Overflow <-> Clip Inside on Workout + Workout:Art.
      await tester.tap(find.byKey(const ValueKey('hud-clip-toggle')));
      await tester.pump();
      expect(ctrl.overrideFor('Workout:Art').clipContent, isFalse);
      expect(ctrl.overrideFor('Workout').clipContent, isFalse);
      expect(find.text('Ovfl:ON'), findsOneWidget);

      // 4. Assets drawer exposes visible Clip Inside / Overflow pills directly in 360dp width.
      ctrl.toggleAssetsTray();
      await tester.pump();
      expect(
        find.byKey(const ValueKey('assets-clip-inside-btn')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('assets-overflow-btn')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('assets-clip-inside-btn')));
      await tester.pump();
      expect(ctrl.overrideFor('Workout:Art').clipContent, isTrue);

      // 5. Panel Maximize button expands and restores floating drawers cleanly.
      await tester.tap(find.byKey(const ValueKey('panel-maximize-btn')));
      await tester.pump();
      expect(ctrl.panelMaximized, isTrue);
      await tester.tap(find.byKey(const ValueKey('panel-maximize-btn')));
      await tester.pump();
      expect(ctrl.panelMaximized, isFalse);

      ctrl.resetToolBarGeometry();
      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b171 Stage 2+3: Multi-stop Angle/Radial Gradient, Per-Side Auto-Layout Padding, Searchable/Filterable Layers & Live Flutter/Compose/XML Codegen Drawer',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // 1. Multi-stop Gradient + Angle + Radial/Sweep + Per-side Padding round-trip.
      ctrl.updateElement(
        'Workout',
        const ElementOverride(
          bgColorValue: 0xFF3B82F6,
          bgGradientMidValue: 0xFF8B5CF6,
          bgGradientValue: 0xFFEC4899,
          bgGradientAngleDeg: 135.0,
          bgGradientType: 1,
          padTop: 6.0,
          padRight: 8.0,
          padBottom: 4.0,
          padLeft: 8.0,
          layoutSizing: 2,
          bgWash: true,
          bgStrength: 0.9,
        ),
      );
      await tester.pump();
      final decoded = ElementOverride.fromJson(
        ctrl.overrideFor('Workout').toJson(),
      );
      expect(decoded.bgGradientMidValue, 0xFF8B5CF6);
      expect(decoded.bgGradientAngleDeg, 135.0);
      expect(decoded.bgGradientType, 1);
      expect(decoded.padTop, 6.0);
      expect(decoded.padLeft, 8.0);
      expect(decoded.layoutSizing, 2);

      // 2. Layers Search + Hidden/Locked filter + Show All / Unlock All.
      ctrl.deleteElement('Attend');
      await tester.pump();
      expect(ctrl.overrideFor('Attend').hidden, isTrue);
      ctrl.toggleLayersPanel();
      await tester.pump();
      expect(find.byKey(const ValueKey('layers-search-input')), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('layers-search-input')),
        'workout',
      );
      await tester.pump();
      expect(find.textContaining('Workout'), findsWidgets);

      await tester.tap(find.byKey(const ValueKey('layers-show-all-btn')));
      await tester.pump();
      expect(ctrl.overrideFor('Attend').hidden, isFalse);

      // 3. Open Live Dual Codegen Studio drawer via toolbar button & switch Flutter / Compose / XML.
      ctrl.selectElement('Workout', openPanel: false);
      await tester.ensureVisible(
        find.byKey(const ValueKey('toolbar-code-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('toolbar-code-btn')));
      await tester.pump();
      expect(find.byKey(const ValueKey('code-preview-panel')), findsOneWidget);
      expect(
        StudioCodegenEngine.emitFlutterDart(ctrl, targetId: 'Workout'),
        contains('RadialGradient'),
      );
      await tester.tap(find.byKey(const ValueKey('codegen-tab-1')));
      await tester.pump();
      expect(find.textContaining('@Composable'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('codegen-tab-2')));
      await tester.pump();
      expect(find.textContaining('<resources>'), findsOneWidget);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b172 Stage 4: Scroll-3D Storytelling Sticky Pause math, live Timeline Scrub, 3D Extrude + Light Azimuth & JSON',
    (tester) async {
      // 1. Verify deterministic Sticky Pause math holds cleanly at 0.5 across 35%..65%.
      expect(
        computeScrollStoryProgress(
          0,
          startPx: 0,
          endPx: 200,
          pauseStart: 0.35,
          pauseEnd: 0.65,
        ),
        closeTo(0.0, 0.001),
      );
      expect(
        computeScrollStoryProgress(
          80, // 40% (inside 35%..65% sticky pause zone)
          startPx: 0,
          endPx: 200,
          pauseStart: 0.35,
          pauseEnd: 0.65,
        ),
        closeTo(0.5, 0.001),
      );
      expect(
        computeScrollStoryProgress(
          120, // 60% (still held inside 35%..65% sticky pause zone)
          startPx: 0,
          endPx: 200,
          pauseStart: 0.35,
          pauseEnd: 0.65,
        ),
        closeTo(0.5, 0.001),
      );
      expect(
        computeScrollStoryProgress(
          200,
          startPx: 0,
          endPx: 200,
          pauseStart: 0.35,
          pauseEnd: 0.65,
        ),
        closeTo(1.0, 0.001),
      );

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // 2. Open Pro -> Framer -> activate Swim + Pause Storyline & Scrub timeline live.
      ctrl.selectElement('CheckIn', openPanel: false);
      ctrl.toggleProToolsPanel();
      await tester.pump();
      final framerTab = find.byKey(const ValueKey('pro-suite-tab-1'));
      await tester.ensureVisible(framerTab);
      await tester.tap(framerTab);
      await tester.pump();

      final swimBtn = find.byKey(const ValueKey('framer-story-swim'));
      await tester.ensureVisible(swimBtn);
      await tester.tap(swimBtn);
      await tester.pump();

      final ov = ctrl.overrideFor('CheckIn');
      expect(ov.scrollStoryEnabled, isTrue);
      expect(ov.scrollPauseStart, closeTo(0.35, 0.01));
      expect(ov.scrollPauseEnd, closeTo(0.65, 0.01));
      expect(ov.scrollEndDy, closeTo(72.0, 0.1));
      expect(find.byType(StudioScrollStoryWrapper), findsOneWidget);

      ctrl.setStudioScrollPreviewPx(130.0); // midpoint of 0..260dp
      await tester.pump();
      expect(ctrl.studioScrollPreviewPx, closeTo(130.0, 0.1));
      expect(
        StudioCodegenEngine.emitFlutterDart(ctrl, targetId: 'CheckIn'),
        contains('Scroll-3D Story'),
      );

      // 3. Switch to Pro -> Spline 3D -> apply Top-Left directional light & extrude.
      final splineTab = find.byKey(const ValueKey('pro-suite-tab-2'));
      await tester.ensureVisible(splineTab);
      await tester.tap(splineTab);
      await tester.pump();
      final lightBtn = find.byKey(const ValueKey('spline-light-tl'));
      await tester.ensureVisible(lightBtn);
      await tester.tap(lightBtn);
      await tester.pump();
      expect(ctrl.overrideFor('CheckIn').extrudeDepth, closeTo(8.0, 0.1));
      expect(ctrl.overrideFor('CheckIn').lightAzimuthDeg, closeTo(315.0, 0.1));

      // 4. Verify JSON serialization preserves all Scroll-3D & Light/Extrude fields.
      final exported = ctrl.exportJson();
      expect(exported, contains('"scrollStoryEnabled": true'));
      expect(exported, contains('"scrollPauseStart": 0.35'));
      expect(exported, contains('"extrudeDepth": 8'));
      final roundTrip = ElementOverride.fromJson(
        ctrl.overrideFor('CheckIn').toJson(),
      );
      expect(roundTrip.scrollStoryEnabled, isTrue);
      expect(roundTrip.scrollPauseStart, closeTo(0.35, 0.01));
      expect(roundTrip.extrudeDepth, closeTo(8.0, 0.1));
      expect(roundTrip.lightAzimuthDeg, closeTo(315.0, 0.1));
      ctrl.resetAll();
      expect(ctrl.studioScrollPreviewPx, 0.0);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b173 Stage 6+7: XD Batch Data Binding, Live WCAG Canvas Linter, Google Stitch Multi-Section & StudioBridge AI JSON-RPC',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // 1. Canvas Linter detects intentional low-contrast text & Auto-Fix All repairs it.
      ctrl.updateElement(
        'CheckIn:Title',
        const ElementOverride(
          bgColorValue: 0xFF1E293B,
          textColorValue: 0xFF334155,
        ),
      );
      await tester.pump();
      final preLint = StudioLintEngine.audit(ctrl);
      expect(preLint.contrastWarnings, greaterThanOrEqualTo(1));

      // 2. Pro -> Adobe XD -> Repeat Grid 2x2 + Batch Bind Gym Data + Auto-Fix All AA.
      ctrl.selectElement('CheckIn:Title', openPanel: false);
      ctrl.toggleProToolsPanel();
      await tester.pump();
      final xdTab = find.byKey(const ValueKey('pro-suite-tab-3'));
      await tester.ensureVisible(xdTab);
      await tester.pump();
      await tester.tap(xdTab);
      await tester.pump();

      expect(find.byKey(const ValueKey('xd-canvas-lint-box')), findsOneWidget);
      final fixAllBtn = find.byKey(const ValueKey('xd-lint-autofix-all'));
      expect(fixAllBtn, findsOneWidget, reason: 'missing xd-lint-autofix-all');
      await tester.ensureVisible(fixAllBtn);
      await tester.pump();
      await tester.tap(fixAllBtn);
      await tester.pump();
      final postLint = StudioLintEngine.audit(ctrl);
      expect(postLint.contrastWarnings, 0);

      final gridBtn = find.byKey(const ValueKey('xd-repeat-2x2'));
      expect(gridBtn, findsOneWidget, reason: 'missing xd-repeat-2x2');
      await tester.ensureVisible(gridBtn);
      await tester.pump();
      await tester.tap(gridBtn);
      await tester.pump();
      final bindBtn = find.byKey(const ValueKey('xd-bind-gym'));
      expect(bindBtn, findsOneWidget, reason: 'missing xd-bind-gym');
      await tester.ensureVisible(bindBtn);
      await tester.pump();
      await tester.tap(bindBtn);
      await tester.pump();
      expect(ctrl.shapes.length, greaterThanOrEqualTo(4));
      expect(ctrl.shapes.any((s) => s.text == 'HIIT 45m'), isTrue);

      // 3. Pro -> Google Stitch -> Multi-Section Coaching Plans & Codegen AI Bridge tab.
      final stitchTab = find.byKey(const ValueKey('pro-suite-tab-4'));
      expect(stitchTab, findsOneWidget, reason: 'missing pro-suite-tab-4');
      await tester.ensureVisible(stitchTab);
      await tester.pump();
      await tester.tap(stitchTab);
      await tester.pump();
      final multiBtn = find.byKey(const ValueKey('stitch-multi-coaching'));
      expect(multiBtn, findsOneWidget, reason: 'missing stitch-multi-coaching');
      await tester.ensureVisible(multiBtn);
      await tester.pump();
      await tester.tap(multiBtn);
      await tester.pump();
      expect(ctrl.lastStitchSummary, contains('Coaching Plans'));

      // 4. StudioBridge Telemetry, LayoutTree, Atomic Patch & Codegen AI Bridge tab.
      final patchRes = StudioBridgeEngine.applyPatch(ctrl, const [
        {'op': 'setText', 'targetId': 'Workout:Title', 'text': 'STRENGTH'},
        {'op': 'setClip', 'targetId': 'Workout:Art', 'clipContent': true},
      ]);
      expect(patchRes['appliedCount'], 2);
      expect(ctrl.overrideFor('Workout:Title').textOverride, 'STRENGTH');

      await tester.ensureVisible(
        find.byKey(const ValueKey('toolbar-code-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('toolbar-code-btn')));
      await tester.pump();
      final bridgeTab = find.byKey(const ValueKey('codegen-tab-3'));
      await tester.ensureVisible(bridgeTab);
      await tester.tap(bridgeTab);
      await tester.pump();
      expect(find.textContaining('badgym.studio_bridge/v1'), findsOneWidget);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b174 Stage 8: Checkpoint Duplicate + Diff Summary, Portable Spec Import/Export & Workspace Backup/Restore ZIP Drawer',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // 1. Save checkpoint, mutate layout, inspect diff summary & duplicate.
      ctrl.updateElement('PayKPI', const ElementOverride(dx: 14.0));
      ctrl.savePage('Release A');
      ctrl.updateElement('PayKPI', const ElementOverride(dx: 38.0));
      expect(ctrl.diffPageSummary('Release A'), contains('1Δ'));
      final dupName = ctrl.duplicatePage('Release A');
      expect(dupName, 'Release A copy');
      expect(ctrl.pageNames, containsAll(['Release A', 'Release A copy']));

      // 2. Portable DESIGN_IR importSpecJson restores full workspace state after reset.
      final exportedSpec = ctrl.exportFullCodeSpecJson();
      ctrl.resetAll();
      expect(ctrl.overrideFor('PayKPI').dx, 0.0);
      expect(ctrl.importSpecJson(exportedSpec), isTrue);
      expect(ctrl.overrideFor('PayKPI').dx, closeTo(38.0, 0.1));

      // 3. Open Pages & Checkpoints drawer and verify Backup/Restore ZIP & Dup actions render cleanly.
      ctrl.togglePagesPanel();
      await tester.pump();
      expect(
        find.byKey(const ValueKey('pages-backup-zip-btn')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('pages-restore-zip-btn')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('page-dup-0')), findsOneWidget);

      ctrl.deletePage('Release A');
      ctrl.deletePage('Release A copy');
      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b177 AI Copilot Toolbar Drawer, Scoped Micro-Context, Multi-Model Switcher & Minimized Progress Pill',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final engine = StudioAiCopilotEngine.instance;
      engine.resetForTest();
      final collab = StudioCollabEngine.instance;
      collab.resetForTest();
      addTearDown(engine.resetForTest);
      addTearDown(collab.resetForTest);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // 1. Select a component & confirm Scoped Micro-Context cuts payload tokens significantly.
      ctrl.selectElement('Workout', openPanel: false);
      final scoped = StudioBridgeEngine.exportScopedElementContext(
        ctrl,
        prompt: 'Make glass 18dp radius',
      );
      expect((scoped['target'] as Map)['id'], 'Workout');
      final tokenStats = scoped['tokenStats'] as Map<String, dynamic>;
      expect((tokenStats['savedPercent'] as int) > 0, isTrue);

      // 2. Open AI Copilot Drawer from toolbar pill & verify tapping element keeps AI Copilot open.
      await tester.ensureVisible(
        find.byKey(const ValueKey('toolbar-ai-copilot-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('toolbar-ai-copilot-btn')));
      await tester.pump();
      expect(ctrl.aiPanelOpen, isTrue);
      expect(
        find.byKey(const ValueKey('ai-copilot-drawer-state')),
        findsOneWidget,
      );

      ctrl.selectElement('CheckIn', openPanel: true);
      await tester.pump();
      expect(ctrl.aiPanelOpen, isTrue);
      expect(ctrl.selectedId, 'CheckIn');

      // 3. Switch models & run a live scoped command cleanly without external API keys.
      await tester.tap(
        find.byKey(const ValueKey('ai-model-chip-claudeSonnet')),
      );
      await tester.pump();
      expect(engine.selectedModel, StudioAiModelId.claudeSonnet);

      await tester.enterText(
        find.byKey(const ValueKey('ai-copilot-prompt-field')),
        'Make glass emerald 20dp radius and pulse',
      );
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const ValueKey('ai-copilot-run-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('ai-copilot-run-btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      expect(engine.history.length, 1);
      expect(engine.history.first.opsCount >= 2, isTrue);
      expect(ctrl.overrideFor('CheckIn').frostBlur, closeTo(12.0, 0.1));
      expect(ctrl.overrideFor('CheckIn').animType, DebugAnimType.pulse);

      // 4. Close drawer & confirm Minimized Floating Progress Pill renders + re-opens AI Copilot on tap.
      ctrl.closeActivePanel();
      await tester.pump();
      expect(
        find.byKey(const ValueKey('ai-floating-progress-pill')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('ai-floating-progress-pill')));
      await tester.pump();
      expect(ctrl.aiPanelOpen, isTrue);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b178 Dashboard Quick AI/Voice Pills, Live AI Cursor Lock, Remote Speaking Peer & Canva-Style Audit Approve/Revert',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final engine = StudioAiCopilotEngine.instance;
      engine.resetForTest();
      final collab = StudioCollabEngine.instance;
      collab.resetForTest();
      addTearDown(engine.resetForTest);
      addTearDown(collab.resetForTest);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      expect(ctrl.enabled, isFalse);

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // 1. Even with Studio disabled, Quick AI & Voice pills are immediately visible on dashboard.
      expect(find.byKey(const ValueKey('quick-ai-button')), findsOneWidget);
      expect(find.byKey(const ValueKey('quick-voice-button')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('quick-ai-button')));
      await tester.pump();
      expect(ctrl.enabled, isTrue);
      expect(ctrl.aiPanelOpen, isTrue);
      expect(find.byKey(const ValueKey('ai-voice-mic-btn')), findsOneWidget);

      // 2. Animated AI Cursor locks canvas while running multi-op plan & releases cleanly.
      collab.animateCursorSteps = true;
      ctrl.selectElement('CheckIn', openPanel: false);
      final futureOps = collab.executeAnimatedCursorOps(ctrl, const [
        {
          'op': 'setStyle',
          'targetId': 'CheckIn',
          'borderRadius': 22.0,
          'blurSigma': 10.0,
        },
        {'op': 'setMotion', 'targetId': 'CheckIn', 'animType': 'pulse'},
      ], prompt: 'Glass CheckIn pulse');

      await tester.pump();
      expect(collab.aiLocked, isTrue);
      expect(
        find.byKey(const ValueKey('ai-canvas-lock-banner')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('ai-live-cursor-overlay')),
        findsOneWidget,
      );

      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 120));
      final applied = await futureOps;
      await tester.pump();

      expect(applied, 2);
      expect(collab.aiLocked, isFalse);
      expect(collab.auditLog.length, 1);
      expect(ctrl.overrideFor('CheckIn').borderRadius, closeTo(22.0, 0.1));

      // 3. Simulate remote teammate speaking voice command live over sync room.
      collab.simulateRemoteEventForTest(ctrl, {
        'type': 'presence',
        'peer': {
          'peerId': 'peer_remote_1',
          'name': 'Designer 2',
          'colorValue': 0xFFFACC15,
          'cursorX': 120.0,
          'cursorY': 180.0,
          'status': 'speaking',
        },
      });
      await tester.pump();
      expect(
        find.byKey(const ValueKey('peer-cursor-peer_remote_1')),
        findsOneWidget,
      );

      // 4. Open Team Collab & Final Decide drawer, approve and reject+revert.
      await tester.tap(find.byKey(const ValueKey('ai-open-team-btn')));
      await tester.pump();
      expect(find.byKey(const ValueKey('team-collab-drawer')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const ValueKey('collab-revert-0')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('collab-revert-0')));
      await tester.pump();

      expect(collab.auditLog.first.decision, 'rejected');
      expect(ctrl.overrideFor('CheckIn').borderRadius, isNull);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b179 Gemini 3.8 Flash/3.1 Pro, Conversational Empty Ops, Hidden-Bar AI/Voice & Termux CLI Bar',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final engine = StudioAiCopilotEngine.instance;
      engine.resetForTest();
      final collab = StudioCollabEngine.instance;
      collab.resetForTest();
      addTearDown(engine.resetForTest);
      addTearDown(collab.resetForTest);

      // 1. Current Gemini model IDs replace deprecated 2.5 models.
      expect(StudioAiModelId.geminiFlash.defaultModel, 'gemini-3.8-flash');
      expect(StudioAiModelId.geminiPro.defaultModel, 'gemini-3.1-pro-preview');

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      ctrl.toggleEnabled();
      ctrl.selectElement('Workout', openPanel: false);

      // 2. Conversational greeting produces 0 ops without applying bogus canvas edits.
      final greetingTurn = await engine.runCommand(
        ctrl,
        'hello are you working',
        forceLocalHeuristic: true,
      );
      expect(greetingTurn.opsCount, 0);
      expect(ctrl.overrideFor('Workout').borderRadius, isNull);
      expect(collab.auditLog, isEmpty);

      // 3. Visual command still produces patch ops cleanly.
      final styleTurn = await engine.runCommand(
        ctrl,
        'glass 18dp',
        forceLocalHeuristic: true,
      );
      expect(styleTurn.opsCount, greaterThan(0));
      expect(ctrl.overrideFor('Workout').borderRadius, closeTo(18.0, 0.1));

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // 4. Hidden toolbar still keeps AI & Voice chips visible alongside Show Tools.
      ctrl.toggleToolBarHidden();
      await tester.pump();
      expect(
        find.byKey(const ValueKey('restore-toolbar-button')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('hiddenbar-ai-button')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('hiddenbar-voice-button')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('hiddenbar-ai-button')));
      await tester.pump();
      expect(ctrl.aiPanelOpen, isTrue);

      // 5. Termux Bridge model reveals CLI tool chips (Auto/Claude/OpenCode/Codex) + Scan & Push.
      final termuxChip = find.byKey(
        const ValueKey('ai-model-chip-termuxBridge'),
      );
      await tester.ensureVisible(termuxChip);
      await tester.pump();
      await tester.tap(termuxChip);
      await tester.pump();
      expect(find.byKey(const ValueKey('ai-termux-cli-bar')), findsOneWidget);
      expect(find.byKey(const ValueKey('ai-cli-chip-claude')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('ai-cli-chip-opencode')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('ai-cli-chip-codex')), findsOneWidget);
      expect(find.byKey(const ValueKey('ai-code-push-btn')), findsOneWidget);

      final claudeChip = find.byKey(const ValueKey('ai-cli-chip-claude'));
      await tester.ensureVisible(claudeChip);
      await tester.pump();
      await tester.tap(claudeChip);
      await tester.pump();
      expect(engine.selectedCliTool, 'claude');

      engine.resetForTest();
      expect(engine.selectedCliTool, 'auto');

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b182 AntiGem Gemini 4 Hydrogen/Helium, Thinking Capacity, Turbo, Full Access, Live Models & Build APK Controls',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final engine = StudioAiCopilotEngine.instance;
      engine.resetForTest();
      final collab = StudioCollabEngine.instance;
      collab.resetForTest();
      addTearDown(engine.resetForTest);
      addTearDown(collab.resetForTest);

      expect(
        StudioAiModelId.geminiHydrogen.defaultModel,
        'google/gemini-4-hydrogen',
      );
      expect(StudioAiModelId.geminiHelium.defaultModel, 'google/gemini-helium');
      expect(engine.selectedModel, StudioAiModelId.geminiHydrogen);
      expect(engine.thinkingEffort, 'high');
      expect(engine.fullAccess, isTrue);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      ctrl.toggleEnabled();

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      await tester.ensureVisible(
        find.byKey(const ValueKey('toolbar-ai-copilot-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('toolbar-ai-copilot-btn')));
      await tester.pump();

      expect(find.byKey(const ValueKey('ai-termux-cli-bar')), findsOneWidget);
      expect(find.byKey(const ValueKey('ai-capacity-bar')), findsOneWidget);
      expect(find.byKey(const ValueKey('ai-live-models-bar')), findsOneWidget);
      expect(find.byKey(const ValueKey('ai-regen-art-btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('ai-build-apk-btn')), findsOneWidget);

      final xhighChip = find.byKey(const ValueKey('ai-effort-xhigh'));
      await tester.ensureVisible(xhighChip);
      await tester.pump();
      await tester.tap(xhighChip);
      await tester.pump();
      expect(engine.thinkingEffort, 'xhigh');

      final turboChip = find.byKey(const ValueKey('ai-turbo-toggle'));
      await tester.ensureVisible(turboChip);
      await tester.pump();
      await tester.tap(turboChip);
      await tester.pump();
      expect(engine.turboMode, isTrue);

      final accessChip = find.byKey(const ValueKey('ai-full-access-toggle'));
      await tester.ensureVisible(accessChip);
      await tester.pump();
      await tester.tap(accessChip);
      await tester.pump();
      expect(engine.fullAccess, isFalse);

      final heliumLive = find.byKey(
        const ValueKey('ai-live-model-google/gemini-helium'),
      );
      await tester.ensureVisible(heliumLive);
      await tester.pump();
      await tester.tap(heliumLive);
      await tester.pump();
      expect(engine.selectedLiveModelId, 'google/gemini-helium');
      expect(engine.selectedModel, StudioAiModelId.geminiHelium);

      engine.resetForTest();
      expect(engine.thinkingEffort, 'high');
      expect(engine.turboMode, isFalse);
      expect(engine.fullAccess, isTrue);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b183 Auto-Correct + CheckIn Source Context + Send UI + Rated Models + Figma Bezier Pen Draw Mode',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final engine = StudioAiCopilotEngine.instance;
      engine.resetForTest();
      final collab = StudioCollabEngine.instance;
      collab.resetForTest();
      addTearDown(engine.resetForTest);
      addTearDown(collab.resetForTest);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      ctrl.toggleEnabled();

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // 1. Typo auto-correction + dashboard CheckIn source/data awareness
      final auto = StudioBridgeEngine.autoCorrectCommand(
        ctrl,
        'frige boder redius 20dp',
      );
      expect(auto.$1, contains('freeze border radius'));
      expect(auto.$2, 'Freeze');

      ctrl.selectElement('CheckIn', openPanel: false);
      final scoped = StudioBridgeEngine.exportScopedElementContext(
        ctrl,
        prompt: 'glasy blar',
      );
      final dashCtx = scoped['dashboardContext'] as Map<String, dynamic>;
      expect(dashCtx['activeElement'], 'CheckIn');
      expect(dashCtx['source'].toString(), contains('member_dashboard_screen'));
      expect(dashCtx['data'].toString(), contains('CHECK-IN'));

      // 2. Open AI Copilot Drawer: confirm Send button, Auto-Send toggle & rated chip ★9.9 render cleanly
      await tester.ensureVisible(
        find.byKey(const ValueKey('toolbar-ai-copilot-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('toolbar-ai-copilot-btn')));
      await tester.pump();
      expect(find.byKey(const ValueKey('ai-copilot-run-btn')), findsOneWidget);
      expect(find.textContaining('Send ➤'), findsOneWidget);
      expect(find.byKey(const ValueKey('ai-auto-send-toggle')), findsOneWidget);
      expect(find.textContaining('★9.9'), findsAtLeastNWidgets(1));

      await tester.ensureVisible(
        find.byKey(const ValueKey('ai-auto-send-toggle')),
      );
      await tester.tap(find.byKey(const ValueKey('ai-auto-send-toggle')));
      await tester.pump();
      expect(engine.autoSendVoice, isFalse);

      // 3. Figma Bezier Pen Tool: draw mode creates smooth curved shape + shadow & toggles curve/sharp
      ctrl.setPenDrawMode(true);
      expect(ctrl.penDrawMode, isTrue);
      ctrl.addPenPointAtCanvas(const Offset(80, 180));
      ctrl.addPenPointAtCanvas(const Offset(180, 140));
      ctrl.addPenPointAtCanvas(const Offset(240, 220));
      await tester.pump();

      final penShape = ctrl.shapes.firstWhere(
        (s) => s.kind == StudioShapeKind.pen,
      );
      expect(penShape.points.length, 3);
      expect(penShape.penSmooth, isTrue);

      ctrl.setPenSmooth(penShape.id, false);
      ctrl.updateShape(ctrl.shapeById(penShape.id)!.copyWith(shadowBlur: 12.0));
      await tester.pump();
      final updatedPen = ctrl.shapeById(penShape.id)!;
      expect(updatedPen.penSmooth, isFalse);
      expect(updatedPen.shadowBlur, closeTo(12.0, 0.1));

      // JSON round-trip preserves penSmooth & shadowBlur cleanly
      final rt = StudioShape.fromJson(updatedPen.toJson());
      expect(rt.penSmooth, isFalse);
      expect(rt.shadowBlur, closeTo(12.0, 0.1));

      ctrl.resetAll();
      expect(ctrl.penDrawMode, isFalse);
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b184 AI Copilot concurrent dispatch, asset bg ops, 2.5s voice dedup, live AI mouse & Think:Ultra',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      ctrl.toggleEnabled();
      final engine = StudioAiCopilotEngine.instance..resetForTest();
      final collab = StudioCollabEngine.instance..resetForTest();
      addTearDown(() {
        engine.resetForTest();
        collab.resetForTest();
        ctrl.resetAll();
      });

      // 1. Conversational guard must NOT swallow graphic/asset/spring prompts
      expect(
        StudioBridgeEngine.isConversationalPrompt(
          'kya tum dekh sakte ho mere asset pack se graphics background integrate karo',
        ),
        isFalse,
      );

      // 2. Contextual heuristic patch emits setBgImage for selected CheckIn target
      ctrl.selectElement('CheckIn', openPanel: false);
      final bgOps = StudioBridgeEngine.buildLocalHeuristicPatch(
        ctrl,
        'integrate asset background graphics',
      );
      expect(bgOps.any((o) => o['op'] == 'setBgImage'), isTrue);
      StudioBridgeEngine.applyPatch(ctrl, bgOps);
      expect(
        ctrl.overrideFor('CheckIn').bgImageSource,
        'assets/material_pack/inbox/PulseVault/14_lavender_glass_cta_background.png',
      );

      // 3. Spring motion op + 2.5s identical prompt deduplication guard
      await engine.runCommand(ctrl, 'glass 18dp', forceLocalHeuristic: true);
      await engine.runCommand(ctrl, 'glass 18dp', forceLocalHeuristic: true);
      expect(engine.history.length, 1);

      await engine.runCommand(ctrl, 'spring bounce', forceLocalHeuristic: true);
      expect(ctrl.overrideFor('CheckIn').springDragEnabled, isTrue);
      expect(engine.activeJobCount, 0);

      // 4. Render BadGymApp in Edit + AI tab & verify AI Mouse pin + Think:Ultra + Notification chip
      collab.resetForTest();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      await tester.ensureVisible(
        find.byKey(const ValueKey('toolbar-ai-copilot-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('toolbar-ai-copilot-btn')));
      await tester.pump();

      expect(find.byKey(const ValueKey('ai-mouse-toggle')), findsOneWidget);
      expect(find.byKey(const ValueKey('ai-notif-perm-chip')), findsOneWidget);
      expect(find.byKey(const ValueKey('ai-effort-max')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const ValueKey('ai-mouse-toggle')));
      await tester.tap(find.byKey(const ValueKey('ai-mouse-toggle')));
      await tester.pump(const Duration(milliseconds: 120));
      expect(collab.aiCursorVisible, isTrue);
      expect(
        find.byKey(const ValueKey('ai-live-cursor-overlay')),
        findsOneWidget,
      );

      await tester.ensureVisible(find.byKey(const ValueKey('ai-effort-max')));
      await tester.tap(find.byKey(const ValueKey('ai-effort-max')));
      await tester.pump(const Duration(milliseconds: 120));
      expect(engine.thinkingEffort, 'max');

      engine.resetForTest();
      expect(engine.activeJobCount, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b185 clean dashboard (no leaves), Attend blur sanitize, v3 layer context, always-visible AI controls & multiline diagnostic',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      final engine = StudioAiCopilotEngine.instance..resetForTest();
      final collab = StudioCollabEngine.instance..resetForTest();
      addTearDown(() {
        engine.resetForTest();
        collab.resetForTest();
        ctrl.resetAll();
      });

      // 1. Default clean dashboard hides mint leaves below bell & footer corners
      expect(ctrl.uiMintLeaves, isFalse);

      // 2. Persisted extreme blur on Attendance is sanitized cleanly so 81% never blanks out
      final imported = ctrl.importSpecJson(
        '{"elements":{"Attend":{"blur":24.0,"opacity":0.05,"hidden":true}}}',
      );
      expect(imported, isTrue);
      expect(ctrl.overrideFor('Attend').blur, 0.0);
      expect(ctrl.overrideFor('Attend').frostBlur, greaterThan(0.0));
      expect(ctrl.overrideFor('Attend').hidden, isFalse);
      expect(ctrl.overrideFor('Attend').opacity, 1.0);

      // 3. Diagnostic prompt detection & v3 layerStack + geometry context
      const diagPrompt =
          'kya problem dikh raha hai abhi main kya khola hun kaun sa interface';
      expect(StudioBridgeEngine.isDiagnosticPrompt(diagPrompt), isTrue);
      expect(StudioBridgeEngine.isConversationalPrompt(diagPrompt), isFalse);

      ctrl.toggleEnabled();
      ctrl.selectElement('CheckIn', openPanel: false);
      final scoped = StudioBridgeEngine.exportScopedElementContext(
        ctrl,
        prompt: diagPrompt,
      );
      expect(scoped['protocol'], 'badgym.scoped_copilot/v3');
      expect((scoped['target'] as Map)['layerStack'], isA<List>());
      expect((scoped['target'] as Map)['geometry'], isA<Map>());
      expect((scoped['dashboardContext'] as Map)['dashboardTree'], isA<List>());

      final report = StudioBridgeEngine.buildDiagnosticReport(ctrl, diagPrompt);
      expect(report, contains('Target: CheckIn'));
      expect(report, contains('Layers:'));

      // 4. Render BadGymApp, verify Info:Leaves absent by default, open AI tab,
      //    select Gemini Flash & confirm AI Mouse / Think:Ultra / Mic Status stay visible
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      expect(ctrl.rectFor('Info:Leaves'), isNull);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName.contains(
                'corner_leaves_3d_cutout.png',
              ),
        ),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('metric-attendance')), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('toolbar-ai-copilot-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('toolbar-ai-copilot-btn')));
      await tester.pump();

      await tester.ensureVisible(
        find.byKey(const ValueKey('ai-model-chip-geminiFlash')),
      );
      await tester.tap(find.byKey(const ValueKey('ai-model-chip-geminiFlash')));
      await tester.pump();

      expect(find.byKey(const ValueKey('ai-termux-cli-bar')), findsOneWidget);
      expect(find.byKey(const ValueKey('ai-mouse-toggle')), findsOneWidget);
      expect(find.byKey(const ValueKey('ai-effort-max')), findsOneWidget);
      expect(find.byKey(const ValueKey('ai-mic-status-bar')), findsOneWidget);
      expect(find.textContaining('MIC OFF'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('ai-copilot-prompt-field')),
        diagPrompt,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('ai-copilot-run-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('ai-copilot-run-btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      expect(engine.history.length, 1);
      expect(engine.history.first.summary, contains('CheckIn'));
      expect(find.byKey(const ValueKey('ai-live-work-log')), findsOneWidget);

      engine.resetForTest();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b186 Pro Vector Composer: 7 poster primitives, 3-stop gradients, 3D extruded text, zLayer back/front & all 5 poster kits',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      addTearDown(ctrl.resetAll);

      // 1. JSON round-trip preserves all Figma/Framer/Spline vector fields
      const complex = StudioShape(
        id: 'Shape:ribbon99',
        kind: StudioShapeKind.ribbon,
        x: 12,
        y: 48,
        width: 300,
        height: 82,
        fillValue: 0xFFC80000,
        fillMidValue: 0xFFF472B6,
        fillGradientValue: 0xFFDDA856,
        gradientType: 1,
        gradientAngleDeg: -24,
        rotationDeg: -24,
        cornerRadius: 18,
        opacity: 0.92,
        blurSigma: 4,
        zLayer: -1,
        skewDeg: 18,
        pointsCount: 16,
        shadowDx: 4,
        shadowDy: 8,
        shadowBlur: 12,
        text: 'PRO SERIF',
        fontFamily: 'serif',
        textStrokeWidth: 3.5,
        extrudeDepth: 5.0,
        animType: DebugAnimType.floatY,
      );
      final rt = StudioShape.fromJson(complex.toJson());
      expect(rt.kind, StudioShapeKind.ribbon);
      expect(rt.rotationDeg, closeTo(-24, 0.1));
      expect(rt.fillMidValue, 0xFFF472B6);
      expect(rt.gradientType, 1);
      expect(rt.zLayer, -1);
      expect(rt.textStrokeWidth, closeTo(3.5, 0.1));
      expect(rt.extrudeDepth, closeTo(5.0, 0.1));
      expect(rt.fontFamily, 'serif');
      expect(rt.animType, DebugAnimType.floatY);

      // 2. Render BadGymApp, test Shapes drawer + Poster Kits + Back/Front Z-layers
      ctrl.toggleEnabled();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      for (final kit in const [
        'revital_ribbons',
        'nivea_split',
        'poppi_scallop',
        'lightfit_horizon',
        'amx_panels',
      ]) {
        final created = ctrl.applyPosterKit(kit);
        expect(created, isNotEmpty);
      }
      await tester.pump();
      expect(
        find.byKey(const ValueKey('back-shape-Shape:ribbon1')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('canvas-shapes-layer')), findsOneWidget);

      // 3. Open Shapes drawer & verify new vector buttons + Poster Kit chips exist
      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      await tester.pump();
      await tester.ensureVisible(find.text('Shapes'));
      await tester.ensureVisible(find.text('Shapes'));
      await tester.tap(find.text('Shapes'));
      await tester.pump();

      expect(find.byKey(const ValueKey('add-shape-ribbon')), findsOneWidget);
      expect(find.byKey(const ValueKey('add-shape-wave')), findsOneWidget);
      expect(find.byKey(const ValueKey('add-shape-starburst')), findsOneWidget);
      expect(find.byKey(const ValueKey('add-shape-glowOrb')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('poster-kit-amx_panels')),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey('poster-kit-amx_panels')),
      );
      await tester.tap(find.byKey(const ValueKey('poster-kit-amx_panels')));
      await tester.pump();

      // Selected shape is 3D Text -> switch to Move/Size tab (auto-routed to Text tab)
      expect(ctrl.selectedId, startsWith('Shape:text'));
      await tester.ensureVisible(find.text('Move/Size'));
      await tester.tap(find.text('Move/Size'));
      await tester.pump();
      expect(find.byKey(const ValueKey('shape-dup-btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('shape-z--1')), findsOneWidget);
      expect(find.byKey(const ValueKey('shape-z-1')), findsOneWidget);

      final patchRes = StudioBridgeEngine.applyPatch(ctrl, [
        {
          'op': 'addShape',
          'kind': 'starburst',
          'text': 'NEW',
          'rotationDeg': 12.0,
          'extrudeDepth': 3.0,
          'zLayer': 1,
        },
      ]);
      expect(patchRes['appliedCount'], 1);
      expect(
        ctrl.shapes.any(
          (s) => s.kind == StudioShapeKind.starburst && s.rotationDeg == 12.0,
        ),
        isTrue,
      );

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b187 AntiGem Local label (no hardcoded gmail), lightweight health, pinned header & Question alert Approve button',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final engine = StudioAiCopilotEngine.instance..resetForTest();
      final alerts = AiAlertService.instance..resetForTest();
      final ctrl = LayoutDebugController.instance..resetAll();
      addTearDown(() {
        engine.resetForTest();
        alerts.resetForTest();
        ctrl.resetAll();
      });

      expect(engine.accountLabel, 'AntiGem Local');

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // Open Updates notification drawer & tap Test Question -> Approve / OK ✓
      await tester.tap(
        find.byKey(const ValueKey('dashboard-notifications-button')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      await tester.ensureVisible(
        find.byKey(const ValueKey('ai-test-question-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('ai-test-question-btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(alerts.alerts.length, 1);
      expect(alerts.alerts.first.isQuestion, isTrue);
      await tester.ensureVisible(find.text('Approve / OK ✓'));
      await tester.tap(find.text('Approve / OK ✓'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(alerts.unreadCount, 0);

      // Verify AI Copilot drawer renders cleanly with pinned header & no overflow
      ctrl.toggleEnabled();
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const ValueKey('toolbar-ai-copilot-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('toolbar-ai-copilot-btn')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('ai-copilot-prompt-field')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('ai-voice-mic-btn')), findsOneWidget);

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b188 full-res alpha upsample, multi-subject split, gradient extract, onion-skin trace, panel back/fwd/undo & PayKPI overflow/drag-drop',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ctrl = LayoutDebugController.instance..resetAll();
      addTearDown(ctrl.resetAll);

      // 1. Full-resolution alpha upsampling keeps 100% native RGB & dimensions
      const mw = 80;
      const mh = 60;
      final master = Uint8List(mw * mh * 4);
      for (var y = 0; y < mh; y++) {
        for (var x = 0; x < mw; x++) {
          final i = (y * mw + x) * 4;
          master[i] = (x * 3).clamp(0, 255);
          master[i + 1] = (y * 4).clamp(0, 255);
          master[i + 2] = 180;
          master[i + 3] = 255;
        }
      }
      const ww = 20;
      const wh = 15;
      final workAlpha = Uint8List(ww * wh);
      for (var y = 0; y < wh; y++) {
        for (var x = 0; x < ww; x++) {
          workAlpha[y * ww + x] = (x >= 5 && x < 15) ? 255 : 0;
        }
      }
      final hiRes = StudioBitmapEngine.upsampleAlphaOntoMaster(
        masterRgba: master,
        masterW: mw,
        masterH: mh,
        workAlpha: workAlpha,
        workW: ww,
        workH: wh,
      );
      expect(hiRes.width, mw);
      expect(hiRes.height, mh);
      // Center RGB pixel exact match, left edge transparent
      const cIdx = (30 * mw + 40) * 4;
      expect(hiRes.rgba[cIdx], 120);
      expect(hiRes.rgba[cIdx + 1], 120);
      expect(hiRes.rgba[cIdx + 3], 255);
      expect(hiRes.rgba[(30 * mw + 2) * 4 + 3], 0);

      // 2. Multi-subject split detects 2 separate opaque foreground subjects
      const sw = 60;
      const sh = 40;
      final multi = Uint8List(sw * sh * 4);
      for (var y = 0; y < sh; y++) {
        for (var x = 0; x < sw; x++) {
          final i = (y * sw + x) * 4;
          final inLeft = x >= 6 && x <= 18 && y >= 8 && y <= 30;
          final inRight = x >= 38 && x <= 52 && y >= 8 && y <= 30;
          multi[i] = inLeft ? 240 : (inRight ? 30 : 12);
          multi[i + 1] = inLeft ? 60 : (inRight ? 220 : 14);
          multi[i + 2] = inLeft ? 50 : (inRight ? 90 : 20);
          multi[i + 3] = 255;
        }
      }
      final regions = StudioBitmapEngine.detectSubjectRegions(
        multi,
        sw,
        sh,
        minPixels: 30,
        autoStripBorderBg: true,
        tolerance: 36,
      );
      expect(regions.length, 2);
      final r1 = StudioBitmapEngine.extractRegionRgba(
        multi,
        sw,
        sh,
        regions.first,
      );
      expect(r1.width, greaterThanOrEqualTo(10));
      expect(r1.height, greaterThanOrEqualTo(18));

      // 3. Smart gradient palette extractor & exact pixel Eyedropper
      final gradBuf = Uint8List(40 * 40 * 4);
      for (var y = 0; y < 40; y++) {
        final r = (250 - y * 6).clamp(0, 255);
        final b = (y * 6).clamp(0, 255);
        for (var x = 0; x < 40; x++) {
          final i = (y * 40 + x) * 4;
          gradBuf[i] = r;
          gradBuf[i + 1] = 80;
          gradBuf[i + 2] = b;
          gradBuf[i + 3] = 255;
        }
      }
      final pal = StudioBitmapEngine.extractGradientPalette(gradBuf, 40, 40);
      expect(pal.stops.length, 3);
      expect(((pal.topColor >> 16) & 0xFF), greaterThan(200));
      expect((pal.bottomColor & 0xFF), greaterThan(180));
      final sample = StudioBitmapEngine.samplePixelArgb(gradBuf, 40, 40, 5, 0);
      expect(((sample >> 16) & 0xFF), 250);

      // 4. Overflow unclips PayKPI + PayKPI:Art + KPIStats parent row
      ctrl.setSyncedClipContent(const ['PayKPI'], false);
      expect(ctrl.overrideFor('PayKPI').clipContent, isFalse);
      expect(ctrl.overrideFor('PayKPI:Art').clipContent, isFalse);
      expect(ctrl.overrideFor('KPIStats').clipContent, isFalse);

      // 5. Image targetKind routing & edit-mode dropAsset fallback
      expect(ctrl.targetKindFor('PayKPI:Art'), 'image');
      final dropTarget = ctrl.dropAssetAtPosition(
        const Offset(2, 2),
        'assets/material_pack/inbox/PulseVault/dumbbell_3d_cutout.png',
      );
      expect(dropTarget, LayoutDebugController.canvasBgId);

      // 6. UI verification: Onion-skin trace overlay, panel back/fwd/undo/close, freehand vector trace
      ctrl.toggleEnabled();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      ctrl.toggleAssetsTray();
      await tester.pump();
      ctrl.toggleShapesPanel();
      await tester.pump();

      expect(find.byKey(const ValueKey('panel-back-btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('panel-forward-btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('panel-undo-btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('panel-redo-btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('panel-close-btn')), findsOneWidget);
      expect(ctrl.canNavigatePanelBack, isTrue);

      await tester.tap(find.byKey(const ValueKey('panel-back-btn')));
      await tester.pump();
      expect(ctrl.assetsTrayOpen, isTrue);
      expect(ctrl.canNavigatePanelForward, isTrue);

      await tester.tap(find.byKey(const ValueKey('panel-forward-btn')));
      await tester.pump();
      expect(ctrl.shapesPanelOpen, isTrue);

      // Trace overlay & freehand curve -> editable Pen shape
      ctrl.setTraceRefImage(
        'assets/material_pack/inbox/PulseVault/dumbbell_3d_cutout.png',
      );
      ctrl.setTraceRefOpacity(0.45);
      await tester.pump();
      expect(
        find.byKey(const ValueKey('canvas-trace-ref-overlay')),
        findsOneWidget,
      );
      ctrl.toggleTraceRefVisible();
      await tester.pump();
      expect(
        find.byKey(const ValueKey('canvas-trace-ref-overlay')),
        findsNothing,
      );
      ctrl.clearTraceRef();
      final tracedShape = ctrl.addFreehandTraceShape(const [
        Offset(20, 120),
        Offset(90, 80),
        Offset(170, 110),
        Offset(240, 60),
      ]);
      expect(tracedShape.kind, StudioShapeKind.pen);
      expect(tracedShape.points.length, greaterThanOrEqualTo(3));

      // 1-tap Edit Art shortcut opens PayKPI:Art Img/Anim properties directly
      ctrl.selectElement('PayKPI', openPanel: true);
      await tester.pump();
      expect(find.byKey(const ValueKey('panel-edit-art-btn')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('panel-edit-art-btn')));
      await tester.pump();
      expect(ctrl.selectedId, 'PayKPI:Art');

      // Re-open Shapes panel & verify compact 320dp header renders cleanly
      ctrl.toggleShapesPanel();
      tester.view.physicalSize = const Size(320, 640);
      await tester.pump();
      expect(find.byKey(const ValueKey('panel-close-btn')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b189 16-subject contour split, drop shadow/backdrop, brush strength, thumb cursor, Image-2..6 poster kits & PhotoLab Checklist',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ctrl = LayoutDebugController.instance..resetAll();
      addTearDown(ctrl.resetAll);

      // 1. 4x4 grid of 16 disconnected subjects on white backdrop -> all 16 detected (not capped at 12!)
      const sw = 120;
      const sh = 120;
      final sheet = Uint8List(sw * sh * 4);
      for (var i = 0; i < sw * sh * 4; i += 4) {
        sheet[i] = 250;
        sheet[i + 1] = 250;
        sheet[i + 2] = 250;
        sheet[i + 3] = 255;
      }
      for (var r = 0; r < 4; r++) {
        for (var c = 0; c < 4; c++) {
          final x0 = 6 + c * 28;
          final y0 = 6 + r * 28;
          for (var y = y0; y < y0 + 18; y++) {
            for (var x = x0; x < x0 + 18; x++) {
              final i = (y * sw + x) * 4;
              sheet[i] = 24;
              sheet[i + 1] = 148;
              sheet[i + 2] = 96;
              sheet[i + 3] = 255;
            }
          }
        }
      }
      final regions = StudioBitmapEngine.detectSubjectRegions(
        sheet,
        sw,
        sh,
        minPixels: 40,
        autoStripBorderBg: true,
        tolerance: 36,
      );
      expect(regions.length, 16);
      expect(regions.first.contourPoints, isNotEmpty);

      // 2. Partial-strength brush erase softens alpha instead of binary 0
      final halfBrush = StudioBitmapEngine.directPixelBrushStroke(
        sheet,
        sheet,
        sw,
        sh,
        const [Offset(0.12, 0.12), Offset(0.13, 0.13)],
        6.0,
        erase: true,
        strength: 0.5,
      );
      const hitIdx = (15 * sw + 15) * 4 + 3;
      expect(halfBrush[hitIdx], lessThan(255));
      expect(halfBrush[hitIdx], greaterThan(0));

      // 3. Drop shadow + gradient backdrop composites cleanly over transparent cutout
      final cut = Uint8List(32 * 32 * 4);
      for (var y = 8; y < 22; y++) {
        for (var x = 8; x < 22; x++) {
          final i = (y * 32 + x) * 4;
          cut[i] = 255;
          cut[i + 1] = 120;
          cut[i + 2] = 40;
          cut[i + 3] = 255;
        }
      }
      final shadowed = StudioBitmapEngine.applyDropShadowAndBackdrop(
        cut,
        32,
        32,
        shadowEnabled: true,
        shadowDx: 4,
        shadowDy: 4,
        shadowBlur: 3,
        shadowOpacity: 0.6,
        bgColorTop: 0xFF243B4D,
        bgColorBottom: 0xFF030A2B,
      );
      expect(shadowed[3], 255); // corner filled by backdrop
      expect(shadowed[(24 * 32 + 24) * 4 + 3], 255);

      // 4. All 3 new primitives & 5 new reference poster kits apply cleanly
      ctrl.toggleEnabled();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));

      for (final kind in const [
        StudioShapeKind.archWindow,
        StudioShapeKind.sCurveSplit,
        StudioShapeKind.neumorphCard,
      ]) {
        final s = ctrl.addShape(kind);
        expect(StudioShape.fromJson(s.toJson()).kind, kind);
      }
      for (final kit in const [
        'shaammeel_wave',
        'inside_neon_curve',
        'neumorph_login',
        'smoothie_arch_trio',
        'icepop_stripes',
      ]) {
        final created = ctrl.applyPosterKit(kit);
        expect(created, isNotEmpty);
      }
      await tester.pump();

      ctrl.toggleShapesPanel();
      await tester.pump();
      expect(
        find.byKey(const ValueKey('add-shape-archWindow')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('add-shape-sCurveSplit')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('add-shape-neumorphCard')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('poster-kit-shaammeel_wave')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('poster-kit-inside_neon_curve')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('poster-kit-neumorph_login')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('poster-kit-smoothie_arch_trio')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('poster-kit-icepop_stripes')),
        findsOneWidget,
      );

      // 5. PhotoLab renders Tab 4 BG & Shadow, +Img swap, Split Subjects -> Checklist modal
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StudioImageCutoutAndEditSheet(
              initialRgba: sheet,
              initialWidth: sw,
              initialHeight: sh,
              title: '16-bottles.png',
              onSavePng: (_, __, ___) async {},
              onPickAnotherImage: (_) async => null,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('image-studio-load-btn')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('image-studio-tab-bg')), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('cutout-split-subjects-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('cutout-split-subjects-btn')));
      await tester.pump();
      expect(find.text('Save(16)'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('image-studio-save-cutout-btn')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        find.byKey(const ValueKey('subject-checklist-export-btn')),
        findsOneWidget,
      );
      expect(find.textContaining('Export Subjects (16/16)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b190 5 reference visual themes, 3 neon/ring primitives, 5 poster kits & MCP applyKit bridge op',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ctrl = LayoutDebugController.instance..resetAll();
      addTearDown(ctrl.resetAll);

      // 1. All 5 uploaded visual themes exist in kBuiltinDesignThemes and apply cleanly
      for (final name in const [
        'Volt 270° Sphere',
        'Neon Backlit Slate',
        'Tri-Portal Neon',
        'Sparcli Emerald Glass',
        'Velvet Burgundy Gold',
      ]) {
        final found = kBuiltinDesignThemes.firstWhere((t) => t.name == name);
        ctrl.applyDesignTheme(found);
        expect(ctrl.effectiveDesignTheme.name, name);
      }

      // 2. New primitives round-trip JSON cleanly
      for (final kind in const [
        StudioShapeKind.capsulePortal,
        StudioShapeKind.neonBacklitCard,
        StudioShapeKind.goldRingBadge,
      ]) {
        final s = ctrl.addShape(kind);
        expect(StudioShape.fromJson(s.toJson()).kind, kind);
      }

      // 3. All 5 new 1-tap poster kits + MCP/Bridge applyKit op work cleanly
      ctrl.toggleEnabled();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));

      for (final kit in const [
        'volt_sphere_270',
        'neon_backlit_slate',
        'tri_portal_neon',
        'sparcli_emerald_glass',
        'velvet_burgundy_gold',
      ]) {
        final created = ctrl.applyPosterKit(kit);
        expect(created, isNotEmpty);
      }
      final res = StudioBridgeEngine.applyPatch(ctrl, [
        {'op': 'applyKit', 'kitId': 'tri_portal_neon'},
      ]);
      expect(res['appliedCount'], 1);

      ctrl.toggleShapesPanel();
      await tester.pump();
      expect(
        find.byKey(const ValueKey('add-shape-capsulePortal')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('add-shape-neonBacklitCard')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('add-shape-goldRingBadge')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('poster-kit-velvet_burgundy_gold')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b191 All-in-One Studio Engines: multi-stop gradient + angle dial, multi-shadow outer/inner, gradient rim stroke, universal shape clip mask, gloss/reflection, metallic text, curated icons, mirror X/Y, canvas spotlight & MCP ops',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final ctrl = LayoutDebugController.instance..resetAll();
      addTearDown(ctrl.resetAll);

      // 1. Full JSON round-trip for every new reusable engine field
      const proShape = StudioShape(
        id: 'Shape:portalPro',
        kind: StudioShapeKind.capsulePortal,
        x: 20,
        y: 90,
        width: 110,
        height: 240,
        gradientStops: [
          StudioGradientStop(color: 0xFF18C729, pos: 0.0),
          StudioGradientStop(color: 0xFF9BE800, pos: 0.48),
          StudioGradientStop(color: 0xFFFEF500, pos: 1.0),
        ],
        gradientAngleDeg: 270,
        shadows: [
          StudioShadowLayer(
            dx: -4,
            dy: -8,
            blur: 20,
            color: 0xAAFF5A00,
            inset: false,
          ),
          StudioShadowLayer(
            dx: 2,
            dy: 2,
            blur: 10,
            color: 0x66FFFFFF,
            inset: true,
          ),
        ],
        strokeValue: 0xFF00E5FF,
        strokeGradientValue: 0xFFEC4899,
        strokeGlowBlur: 12,
        strokeWidth: 2.5,
        maskImageSource:
            'assets/material_pack/inbox/PulseVault/dumbbell_3d_cutout.png',
        maskImageScale: 1.4,
        maskImageDx: 6,
        maskImageDy: -4,
        maskImageOpacity: 0.9,
        glossIntensity: 0.7,
        reflectionOpacity: 0.4,
        reflectionHeight: 0.35,
        text: 'PRO GOLD',
        textGradientStart: 0xFFF6D99F,
        textGradientMid: 0xFFC89B5B,
        textGradientEnd: 0xFF8F6331,
        textAllCaps: true,
        textItalic: true,
        textShadowBlur: 8,
        iconId: 'crown',
      );
      final rt = StudioShape.fromJson(proShape.toJson());
      expect(rt.gradientStops.length, 3);
      expect(rt.gradientAngleDeg, 270);
      expect(rt.shadows.length, 2);
      expect(rt.shadows.last.inset, isTrue);
      expect(rt.strokeGradientValue, 0xFFEC4899);
      expect(rt.strokeGlowBlur, 12);
      expect(rt.maskImageScale, closeTo(1.4, 0.01));
      expect(rt.glossIntensity, closeTo(0.7, 0.01));
      expect(rt.reflectionOpacity, closeTo(0.4, 0.01));
      expect(rt.textGradientStart, 0xFFF6D99F);
      expect(rt.textAllCaps, isTrue);
      expect(rt.iconId, 'crown');
      expect(studioCuratedIconById('crown'), isNotNull);

      // 2. Controller mutations: shadows, gradient stops, mirror X/Y, spotlight & mask
      final created = ctrl.addShape(StudioShapeKind.capsulePortal);
      ctrl.addGradientStopToShape(created.id);
      expect(
        ctrl.shapeById(created.id)!.gradientStops.length,
        greaterThanOrEqualTo(3),
      );
      ctrl.addShadowToShape(created.id, inset: false);
      ctrl.addShadowToShape(created.id, inset: true);
      expect(ctrl.shapeById(created.id)!.shadows.length, 2);
      ctrl.removeShadowOnShape(created.id, 0);
      expect(ctrl.shapeById(created.id)!.shadows.length, 1);

      final mirrored = ctrl.mirrorShape(created.id, horizontal: true);
      expect(mirrored, isNotNull);
      ctrl.applyMaskImageToShape(
        created.id,
        'assets/material_pack/inbox/PulseVault/dumbbell_3d_cutout.png',
      );
      expect(ctrl.shapeById(created.id)!.maskImageSource, isNotNull);

      // 3. MCP Bridge ops drive all new engines cleanly
      final patch = StudioBridgeEngine.applyPatch(ctrl, [
        {
          'op': 'setSpotlight',
          'enabled': true,
          'x': 0.5,
          'y': 0.4,
          'radius': 0.8,
          'color': '#B8382A',
          'opacity': 0.6,
        },
        {'op': 'mirrorShape', 'target': created.id, 'horizontal': false},
        {
          'op': 'setShapeShadows',
          'target': created.id,
          'shadows': [
            {'dx': 0, 'dy': 6, 'b': 18, 'c': 0xAA00E5FF},
          ],
        },
        {
          'op': 'setShapeGradient',
          'target': created.id,
          'angleDeg': 270,
          'stops': [
            {'c': 0xFF18C729, 'p': 0.0},
            {'c': 0xFFFEF500, 'p': 1.0},
          ],
        },
      ]);
      expect(patch['appliedCount'], 4);
      expect(ctrl.spotlightEnabled, isTrue);

      // 4. Render UI with Spotlight, Dial, Multi-Shadow & Icon Picker at 320dp
      ctrl.toggleEnabled();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      expect(
        find.byKey(const ValueKey('canvas-radial-spotlight')),
        findsOneWidget,
      );

      ctrl.selectElement(created.id, openPanel: true);
      await tester.pump();
      await tester.ensureVisible(find.text('Move/Size'));
      await tester.tap(find.text('Move/Size'));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('shape-gradient-angle-dial')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('shape-mirror-x-btn')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('shape-add-outer-shadow-btn')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('shape-add-inner-shadow-btn')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('shape-icon-crown')), findsOneWidget);

      tester.view.physicalSize = const Size(320, 640);
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b192 Neumorph Ice Blue default, Smoothie Arch Trio & ICE POP Tri-Stripe themes, clean backdrop without AuroraBackdrop',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();

      // 1. All 3 flagship futuristic themes exist right at top.
      expect(kBuiltinDesignThemes[0].name, 'Futuristic Ice Glass');
      expect(kBuiltinDesignThemes[0].styleKind, PosterStyleKind.neumorphIce);
      expect(kBuiltinDesignThemes[1].name, 'Cosmic Neon Glass');
      expect(
        kBuiltinDesignThemes[1].styleKind,
        PosterStyleKind.cosmicNeonGlass,
      );
      expect(kBuiltinDesignThemes[2].name, 'Pearl Aurora Wave');
      expect(
        kBuiltinDesignThemes[2].styleKind,
        PosterStyleKind.pearlAuroraWave,
      );
      for (final tokenName in const [
        'Neumorph Ice',
        'Smoothie Arch',
        'ICE POP Tri-Stripe',
      ]) {
        expect(kBuiltinTokenSets.any((s) => s.name == tokenName), isTrue);
      }

      // 2. Default dashboard renders Futuristic Ice Glass without old AuroraBackdrop.
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      expect(ctrl.effectiveDesignTheme.name, 'Futuristic Ice Glass');
      expect(find.byType(AuroraBackdrop), findsNothing);
      expect(find.byKey(const ValueKey('dashboard-shell')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 3. Switch cleanly through Cosmic Neon Glass & Pearl Aurora Wave at 320dp.
      tester.view.physicalSize = const Size(320, 700);
      ctrl.applyDesignTheme(kBuiltinDesignThemes[1]);
      await tester.pump();
      expect(ctrl.effectiveDesignTheme.name, 'Cosmic Neon Glass');
      expect(tester.takeException(), isNull);

      ctrl.applyDesignTheme(kBuiltinDesignThemes[2]);
      await tester.pump();
      expect(ctrl.effectiveDesignTheme.name, 'Pearl Aurora Wave');
      expect(tester.takeException(), isNull);

      // 4. Studio Glass Chrome Frost skin resolves cleanly with luminous rim.
      final frost = StudioGlassSpec.resolve(0, 0.85);
      expect(frost.label, 'Frost');
      expect(frost.blurSigma, greaterThanOrEqualTo(8.0));

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b193 Live Theme Editor + Custom Themes persistence & ML Kit AI PhotoLab defringe fallback',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();

      // 1. Live-edit active theme geometry, stripe/wave colors & flags + save custom
      ctrl.applyDesignTheme(
        kBuiltinDesignThemes.firstWhere((t) => t.name == 'ICE POP Tri-Stripe'),
      );
      ctrl.editActiveTheme(
        (cur) => cur.copyWith(
          stripeColors: const [0xFF0EA5E9, 0xFF8B5CF6, 0xFFF43F5E],
          bottomWaveColor: 0xFF4ADE80,
          waveHeightRatio: 0.28,
          radiusDelta: 6.0,
          usePosterArch: true,
        ),
      );
      expect(ctrl.effectiveDesignTheme.bottomWaveColor, 0xFF4ADE80);
      expect(ctrl.effectiveDesignTheme.waveHeightRatio, closeTo(0.28, 0.001));
      final saved = ctrl.saveCustomTheme(customName: 'Owner Neon Wave');
      expect(saved.isCustom, isTrue);
      expect(
        ctrl.allDesignThemes.any((t) => t.name == 'Owner Neon Wave'),
        isTrue,
      );

      // 2. JSON round-trip preserves customThemes cleanly
      final exported = ctrl.exportJson();
      expect(exported, contains('Owner Neon Wave'));
      ctrl.deleteCustomTheme('Owner Neon Wave');
      expect(
        ctrl.allDesignThemes.any((t) => t.name == 'Owner Neon Wave'),
        isFalse,
      );
      ctrl.importSpecJson(exported);
      expect(
        ctrl.allDesignThemes.any((t) => t.name == 'Owner Neon Wave'),
        isTrue,
      );

      // 3. Edit Theme tab renders inside Quick Theme tray cleanly at 320dp
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      ctrl.toggleEnabled();
      ctrl.toggleQuickThemeTray();
      await tester.pump();
      expect(
        find.byKey(const ValueKey('quick-theme-edit-toggle')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('quick-theme-edit-toggle')));
      await tester.pump();
      expect(find.byKey(const ValueKey('theme-editor-panel')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('theme-editor-save-custom')),
        findsOneWidget,
      );
      tester.view.physicalSize = const Size(320, 700);
      await tester.pump();
      expect(tester.takeException(), isNull);

      // 4. ML Kit defringe removes colored edge halo on semi-transparent border pixels
      final buf = Uint8List.fromList([
        // (0,0) opaque green interior pixel
        20, 220, 80, 255,
        // (1,0) semi-transparent white-halo fringe pixel
        255, 255, 255, 128,
      ]);
      final clean = MlKitSubjectSegmenter.defringeCutoutEdges(
        buf,
        2,
        1,
        radius: 1,
      );
      expect(clean[4], lessThan(100)); // red pulled down from 255 toward 20
      expect(clean[5], greaterThan(200)); // green preserved near 220

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b194 Complete Futuristic Glassmorphism dashboard transformation: glowing circular portrait, Check-in violet veil, 4-KPI color identity across 320/360/390dp',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      final theme = ctrl.effectiveDesignTheme;
      expect(theme.name, 'Futuristic Ice Glass');
      expect(theme.canvasTop, 0xFFEAF2FF);
      expect(theme.topLeftPillColors.first, 0xFF6366F1);
      expect(theme.topLeftPillColors.last, 0xFF7C3AED);
      expect(theme.kpiColors.length, 4);
      expect(theme.kpiColors.toSet().length, 4); // 4 distinct identities
      expect(
        find.byKey(const ValueKey('member-portrait-glow-ring')),
        findsOneWidget,
      );
      expect(find.byType(AuroraBackdrop), findsNothing);

      // Verify clean responsive layout at 320dp and 390dp
      for (final sz in const [Size(320, 700), Size(390, 844)]) {
        tester.view.physicalSize = sz;
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'b195 Images 2/3/4 themes (Futuristic Ice Glass, Cosmic Neon Glass, Pearl Aurora Wave), Check-In guard & Clean Art button',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      // Stale TopActionRow override must NOT break futuristic Check-In glass
      ctrl.applyImageToElement(
        'TopActionRow',
        'assets/material_pack/inbox/PulseVault/14_lavender_glass_cta_background.png',
      );
      await tester.pump();

      for (final name in const [
        'Futuristic Ice Glass',
        'Cosmic Neon Glass',
        'Pearl Aurora Wave',
      ]) {
        final t = kBuiltinDesignThemes.firstWhere((e) => e.name == name);
        ctrl.applyDesignTheme(t);
        await tester.pump();
        expect(ctrl.effectiveDesignTheme.name, name);
        expect(
          find.byKey(const ValueKey('member-portrait-glow-ring')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }

      // Edit Theme tray exposes Clean Art chip & 4 KPI color swatches
      ctrl.toggleEnabled();
      ctrl.toggleQuickThemeTray();
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('quick-theme-edit-toggle')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('quick-theme-clean-art')),
        findsOneWidget,
      );
      expect(find.text('KPI 1'), findsOneWidget);
      expect(find.text('KPI 4'), findsOneWidget);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b196 Phase 1 Dual Mode (Simple Canva vs Pro Dev) + PhotoLab Checkerboard, Show Mask, BG Replace & WebP/JPG exporter',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();

      // 1. Dual Mode switch hides developer pills in Simple mode & persists cleanly
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      ctrl.toggleEnabled();
      await tester.pump();
      expect(ctrl.simpleCreativeMode, isFalse);
      expect(
        find.byKey(const ValueKey('toolbar-dual-mode-btn')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('toolbar-code-btn')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('toolbar-dual-mode-btn')));
      await tester.pump();
      expect(ctrl.simpleCreativeMode, isTrue);
      expect(find.byKey(const ValueKey('toolbar-code-btn')), findsNothing);
      expect(
        find.byKey(const ValueKey('toolbar-photolab-btn')),
        findsOneWidget,
      );
      expect(ctrl.exportJson(), contains('"simpleMode": true'));

      // Restore Pro mode
      await tester.tap(find.byKey(const ValueKey('toolbar-dual-mode-btn')));
      await tester.pump();
      expect(ctrl.simpleCreativeMode, isFalse);
      expect(find.byKey(const ValueKey('toolbar-code-btn')), findsOneWidget);

      // 2. PhotoLab working modes: Show Mask, Checkerboard, BG Replace, Format cycle
      final px = Uint8List.fromList(List.filled(4 * 4 * 4, 255));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StudioImageCutoutAndEditSheet(
              initialRgba: px,
              initialWidth: 4,
              initialHeight: 4,
              title: 'sample.png',
              onSavePng: (_, __, ___) async {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('cutout-show-mask-toggle')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('cutout-checker-toggle')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('cutout-bg-replace-btn')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('cutout-export-format-chip')),
        findsOneWidget,
      );
      expect(find.text('Fmt: PNG'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('cutout-export-format-chip')),
      );
      await tester.tap(find.byKey(const ValueKey('cutout-export-format-chip')));
      await tester.pump();
      expect(find.text('Fmt: WebP'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('cutout-export-format-chip')));
      await tester.pump();
      expect(find.text('Fmt: JPG'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('cutout-checker-toggle')),
      );
      await tester.tap(find.byKey(const ValueKey('cutout-checker-toggle')));
      await tester.pump();
      expect(find.text('Check: Light'), findsOneWidget);

      // 3. Format encoder: mock null -> PNG fallback, mock WebP bytes -> WebP
      const fmtChannel = MethodChannel('bad_gym/mlkit_segment');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      addTearDown(() => messenger.setMockMethodCallHandler(fmtChannel, null));
      final dummyPng = Uint8List.fromList([137, 80, 78, 71]);
      messenger.setMockMethodCallHandler(fmtChannel, (_) async => null);
      final fallback = await StudioFormatExporter.encode(
        dummyPng,
        StudioExportFormat.webp,
      );
      expect(fallback.bytes, dummyPng);
      expect(fallback.actualFormat, StudioExportFormat.png);

      final fakeWebp = Uint8List.fromList([82, 73, 70, 70]);
      messenger.setMockMethodCallHandler(fmtChannel, (_) async => fakeWebp);
      final encodedWebp = await StudioFormatExporter.encode(
        dummyPng,
        StudioExportFormat.webp,
      );
      expect(encodedWebp.bytes, fakeWebp);
      expect(encodedWebp.actualFormat, StudioExportFormat.webp);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b197 Ecosystem Hub: Penpot/DTCG/Stitch token bridge, Rive .riv tab, WebView slots & Pro Image Editor hook',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();

      // 1. W3C DTCG / penpot-export round-trip
      final base = kBuiltinDesignThemes.first;
      final exported = PenpotTokenBridge.exportToDtcgJson(base);
      expect(exported, contains(r'$schema'));
      final reimported = PenpotTokenBridge.importFromJson(
        exported,
        baseTheme: base,
      );
      expect(reimported.canvasTop, base.canvasTop);
      expect(reimported.accentPrimary, base.accentPrimary);
      expect(reimported.accentSecondary, base.accentSecondary);
      expect(reimported.isCustom, isTrue);

      // 2. Google Stitch JSON designTokens import
      const stitchJson = '''
      {
        "project": "Badminton Glass",
        "designTokens": {
          "primary": "#245BEB",
          "secondary": "#743CDE",
          "surface": "#EDF3FF",
          "radius": 20,
          "fontFamily": "Poppins"
        }
      }
      ''';
      final stitchTheme = PenpotTokenBridge.importFromJson(
        stitchJson,
        baseTheme: base,
      );
      expect(stitchTheme.name, 'Badminton Glass');
      expect(stitchTheme.accentPrimary, 0xFF245BEB);
      expect(stitchTheme.accentSecondary, 0xFF743CDE);
      expect(stitchTheme.cardSurfaceTop, 0xFFEDF3FF);
      expect(stitchTheme.fontFamily, 'Poppins');

      // 3. Hub opens cleanly via Drag Bar -> all 5 tabs render + Apply As Theme
      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      ctrl.toggleEnabled();
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const ValueKey('toolbar-ecosystem-hub-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('toolbar-ecosystem-hub-btn')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('ecosystem-hub-dialog')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('hub-tokens-import-btn')));
      await tester.pump();
      expect(ctrl.effectiveDesignTheme.isCustom, isTrue);

      for (final tabKey in const [
        'hub-tab-mesh',
        'hub-tab-svg',
        'hub-tab-icons',
        'hub-tab-motion',
        'hub-tab-lottie',
        'hub-tab-device',
      ]) {
        await tester.ensureVisible(find.byKey(ValueKey(tabKey)));
        await tester.tap(find.byKey(ValueKey(tabKey)));
        await tester.pump();
        expect(tester.takeException(), isNull);
      }

      // Close hub & verify PhotoLab exposes Pro FX (hm21/pro_image_editor)
      await tester.tap(find.byKey(const ValueKey('hub-close-btn')));
      await tester.pumpAndSettle();

      final px = Uint8List.fromList(List.filled(4 * 4 * 4, 255));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StudioImageCutoutAndEditSheet(
              initialRgba: px,
              initialWidth: 4,
              initialHeight: 4,
              title: 'profx.png',
              onSavePng: (_, __, ___) async {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.byKey(const ValueKey('cutout-open-pro-editor-btn')),
        findsOneWidget,
      );

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b198 Full Design & Motion Ecosystem: flutter_svg, lottie, flutter_animate, mesh_gradient, lucide_icons_flutter & AI/MCP directory',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();

      await tester.pumpWidget(const BadGymApp());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));
      ctrl.toggleEnabled();
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const ValueKey('toolbar-ecosystem-hub-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('toolbar-ecosystem-hub-btn')));
      await tester.pumpAndSettle();

      // 1. SVG Vector Studio renders built-in presets cleanly
      await tester.ensureVisible(find.byKey(const ValueKey('hub-tab-svg')));
      await tester.tap(find.byKey(const ValueKey('hub-tab-svg')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('svg-live-preview-box')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('svg-preset-1')));
      await tester.pump();
      expect(tester.takeException(), isNull);

      // 2. Lottie Studio renders built-in offline Lottie JSON animation
      await tester.ensureVisible(find.byKey(const ValueKey('hub-tab-lottie')));
      await tester.tap(find.byKey(const ValueKey('hub-tab-lottie')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('lottie-live-preview-box')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // 3. Framer Motion Playground (flutter_animate) switches presets cleanly
      await tester.ensureVisible(find.byKey(const ValueKey('hub-tab-motion')));
      await tester.tap(find.byKey(const ValueKey('hub-tab-motion')));
      await tester.pump();
      expect(find.byKey(const ValueKey('motion-live-stage')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('motion-preset-1')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);

      // 4. Mesh GPU Shader Studio pushes 4 colors directly to active theme
      await tester.ensureVisible(find.byKey(const ValueKey('hub-tab-mesh')));
      await tester.tap(find.byKey(const ValueKey('hub-tab-mesh')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('mesh-live-preview-box')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('mesh-palette-1')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('mesh-apply-theme-btn')));
      await tester.pump();
      expect(ctrl.effectiveDesignTheme.canvasTop, 0xFF0A142D);

      // 5. Lucide Vector Icons searchable grid
      await tester.ensureVisible(find.byKey(const ValueKey('hub-tab-icons')));
      await tester.tap(find.byKey(const ValueKey('hub-tab-icons')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('lucide-icon-sparkles')),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const ValueKey('lucide-search-input')),
        'crown',
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('lucide-icon-crown')), findsOneWidget);
      expect(find.byKey(const ValueKey('lucide-icon-sparkles')), findsNothing);

      // 6. Device responsive preview renders cleanly at 320dp
      tester.view.physicalSize = const Size(320, 700);
      await tester.ensureVisible(find.byKey(const ValueKey('hub-tab-device')));
      await tester.tap(find.byKey(const ValueKey('hub-tab-device')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('device-preview-stage')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('hub-close-btn')));
      await tester.pumpAndSettle();
      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b199 Frosted Glass Hub: minimize/restore, resize, opacity, hidden code toggles & device preview',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const BadGymApp());
      await tester.pump(const Duration(milliseconds: 300));
      final ctrl = LayoutDebugController.instance;
      ctrl.toggleEnabled();
      await tester.pump();

      await tester.ensureVisible(
        find.byKey(const ValueKey('toolbar-ecosystem-hub-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('toolbar-ecosystem-hub-btn')));
      await tester.pumpAndSettle();

      // Raw JSON code field is hidden by default for non-technical simplicity
      expect(find.byKey(const ValueKey('hub-tokens-editor')), findsNothing);
      await tester.tap(
        find.byKey(const ValueKey('hub-tokens-toggle-code-btn')),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('hub-tokens-editor')), findsOneWidget);

      // Opacity slider & resize cycle work cleanly
      expect(find.byKey(const ValueKey('hub-opacity-slider')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('hub-resize-btn')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('hub-resize-btn')));
      await tester.pump();

      // Minimize pill collapses hub & restores cleanly
      await tester.tap(find.byKey(const ValueKey('hub-minimize-btn')));
      await tester.pump();
      expect(find.byKey(const ValueKey('hub-restore-pill')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('hub-restore-pill')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('ecosystem-hub-dialog')),
        findsOneWidget,
      );

      // SVG code hidden by default, 10 built-in presets available
      await tester.ensureVisible(find.byKey(const ValueKey('hub-tab-svg')));
      await tester.tap(find.byKey(const ValueKey('hub-tab-svg')));
      await tester.pump();
      expect(find.byKey(const ValueKey('svg-code-input')), findsNothing);
      await tester.ensureVisible(find.byKey(const ValueKey('svg-preset-5')));
      await tester.tap(find.byKey(const ValueKey('svg-preset-5')));
      await tester.pump();

      // Lottie offline presets work without URL box open
      await tester.ensureVisible(find.byKey(const ValueKey('hub-tab-lottie')));
      await tester.tap(find.byKey(const ValueKey('hub-tab-lottie')));
      await tester.pump();
      expect(find.byKey(const ValueKey('lottie-url-input')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('lottie-preset-1')));
      await tester.pump();

      // Multi-device responsive preview tab
      await tester.ensureVisible(find.byKey(const ValueKey('hub-tab-device')));
      await tester.tap(find.byKey(const ValueKey('hub-tab-device')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('device-preview-stage')),
        findsOneWidget,
      );
      await tester.ensureVisible(find.byKey(const ValueKey('device-preset-3')));
      await tester.tap(find.byKey(const ValueKey('device-preset-3')));
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('hub-close-btn')));
      await tester.pumpAndSettle();

      // b200: Verify Zoom & sizing are no longer hard-capped at 4.0x
      ctrl.updateElement(
        'CheckIn:Art',
        ctrl.overrideFor('CheckIn:Art').copyWith(scale: 12.5, imgScale: 16.0),
      );
      expect(ctrl.overrideFor('CheckIn:Art').scale, 12.5);
      expect(ctrl.overrideFor('CheckIn:Art').imgScale, 16.0);
      await tester.pump();
      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b201: 4 new reference visual themes, live surface/border/textfx modes, curve/grid sliders & trimVisibleRegion',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const channel = MethodChannel('bad_gym/mlkit_segment');
      String? invokedMethod;
      Map<dynamic, dynamic>? invokedArgs;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        invokedMethod = call.method;
        invokedArgs = call.arguments as Map<dynamic, dynamic>?;
        if (call.method == 'trimVisibleRegion') {
          return <String, dynamic>{
            'path': '/tmp/trimmed_visible.webp',
            'width': 360,
            'height': 142,
            'bytesLen': 8192,
          };
        }
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );

      await tester.pumpWidget(const BadGymApp());
      await tester.pump(const Duration(milliseconds: 300));
      final ctrl = LayoutDebugController.instance;

      // Verify all 4 new reference visual themes apply cleanly
      for (final themeName in const [
        'Cyber Rim S-Curve',
        'Twin Gloss Skew Plates',
        'Eco Lime Helix Grid',
        'Matte Slate UnderGlow',
      ]) {
        final found = kBuiltinDesignThemes.firstWhere(
          (t) => t.name == themeName,
        );
        ctrl.applyDesignTheme(found);
        await tester.pump();
        expect(ctrl.effectiveDesignTheme.name, themeName);
        expect(tester.takeException(), isNull);
      }

      // Verify global switchable Surface / Border / TextFx / Curve / Grid controls
      ctrl.toggleEnabled();
      await tester.pump();
      ctrl.toggleQuickThemeTray();
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('quick-theme-edit-toggle')));
      await tester.pump();

      await tester.ensureVisible(
        find.byKey(const ValueKey('theme-surface-glass')),
      );
      await tester.tap(find.byKey(const ValueKey('theme-surface-glass')));
      await tester.pump();
      expect(ctrl.effectiveDesignTheme.surfaceStyle, StudioSurfaceStyle.glass);

      await tester.ensureVisible(
        find.byKey(const ValueKey('theme-border-dualUnderGlow')),
      );
      await tester.tap(
        find.byKey(const ValueKey('theme-border-dualUnderGlow')),
      );
      await tester.pump();
      expect(
        ctrl.effectiveDesignTheme.borderStyle,
        StudioBorderStyle.dualUnderGlow,
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey('theme-textfx-neumorphEmboss')),
      );
      await tester.tap(
        find.byKey(const ValueKey('theme-textfx-neumorphEmboss')),
      );
      await tester.pump();
      expect(
        ctrl.effectiveDesignTheme.textEffectMode,
        StudioTextEffectMode.neumorphEmboss,
      );

      ctrl.editActiveTheme(
        (cur) => cur.copyWith(
          waveHeightRatio: 0.48,
          curveSwing: 0.25,
          rimGlowIntensity: 1.3,
          gridOpacity: 0.40,
          glossSheenIntensity: 0.80,
        ),
      );
      await tester.pump();
      expect(ctrl.effectiveDesignTheme.waveHeightRatio, 0.48);
      expect(ctrl.effectiveDesignTheme.gridOpacity, 0.40);

      // Verify visible-only cropper contract
      final res = await StudioFormatExporter.trimVisibleRegion(
        filePath: '/tmp/huge_banner.png',
        cropLeft: 0.15,
        cropTop: 0.20,
        cropWidth: 0.40,
        cropHeight: 0.35,
        maxDim: 540,
      );
      expect(invokedMethod, 'trimVisibleRegion');
      expect(invokedArgs?['maxDim'], 540);
      expect(res?.width, 360);
      expect(res?.height, 142);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b202 AI Design Memory: buildAiDesignChangelog & collectActiveAssetMappings persist across uninstalls',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const studioChannel = MethodChannel('bad_gym/asset_picker');
      String? memSpecJson;
      String? memChangelog;
      List<dynamic>? memAssets;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        studioChannel,
        (call) async {
          if (call.method == 'saveAiDesignMemory') {
            final args = call.arguments as Map<dynamic, dynamic>;
            memSpecJson = args['specJson'] as String?;
            memChangelog = args['changelog'] as String?;
            memAssets = args['assets'] as List<dynamic>?;
            return '/sdcard/Download/BADGYM_ASSETS_INBOX/AI_DESIGN_MEMORY';
          }
          if (call.method == 'saveSpecToDownloads') {
            return '/sdcard/Download/BADGYM_STUDIO_SPEC.json';
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          studioChannel,
          null,
        ),
      );

      await tester.pumpWidget(const BadGymApp());
      await tester.pump(const Duration(milliseconds: 300));
      final ctrl = LayoutDebugController.instance;

      ctrl.applyBgImageToElement(
        'CheckIn',
        '/sdcard/Download/BADGYM_ASSETS_INBOX/shared_vault/demo_bg.png',
      );
      ctrl.updateElement(
        'CheckIn',
        ctrl
            .overrideFor('CheckIn')
            .copyWith(bgScale: 2.5, bgDx: 14.0, bgDy: -8.0),
      );
      ctrl.applyImageToElement(
        'Freeze:Art',
        '/sdcard/Download/BADGYM_ASSETS_INBOX/shared_vault/ice_cube.webp',
      );
      await ctrl.saveSpecToDownloads();

      final mappings = ctrl.collectActiveAssetMappings();
      expect(
        mappings.any((m) => m['destName'] == 'CheckIn_BG_demo_bg.png'),
        isTrue,
      );
      expect(
        mappings.any((m) => m['destName'] == 'Freeze_Art_FG_ice_cube.webp'),
        isTrue,
      );
      expect(memSpecJson, isNotNull);
      expect(memChangelog, contains('BAD GYM AI DESIGN MEMORY CHANGELOG'));
      expect(memChangelog, contains('[CheckIn]'));
      expect(memChangelog, contains('bgImg='));
      expect(memChangelog, contains('[Freeze:Art]'));
      expect(memChangelog, contains('fgImg='));
      expect(memAssets?.length, greaterThanOrEqualTo(2));

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b203: Interactive Component Layer Tree, CheckIn:Sponsor selection, Portrait resize, Clip toggle & 20 Pro Animations',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const BadGymApp());
      await tester.pump(const Duration(milliseconds: 300));
      final ctrl = LayoutDebugController.instance;
      ctrl.toggleEnabled();
      await tester.pump();

      // 1. CheckIn:Sponsor ("Powered by blinkit") is selectable & editable
      expect(
        find.byKey(const ValueKey('checkin-blinkit-badge')),
        findsOneWidget,
      );
      ctrl.selectElement('CheckIn:Sponsor');
      ctrl.updateElement(
        'CheckIn:Sponsor',
        ctrl
            .overrideFor('CheckIn:Sponsor')
            .copyWith(textOverride: 'Partner Studio', bgColorValue: 0xFF38BDF8),
      );
      await tester.pump();
      expect(find.text('Partner Studio'), findsOneWidget);

      // 2. Portrait grows smoothly with widthScale/heightScale & exposes Layer Tree
      ctrl.selectElement('Portrait');
      ctrl.updateElement(
        'Portrait',
        ctrl
            .overrideFor('Portrait')
            .copyWith(widthScale: 1.25, heightScale: 1.25, borderWidth: 4.0),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('frequent-quick-bar')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('quick-layer-tree-toggle')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('component-layer-tree')),
        findsOneWidget,
      );

      // 3. Eye visibility toggle hides Portrait:Art while keeping Portrait:Plate visible
      await tester.ensureVisible(
        find.byKey(const ValueKey('layer-eye-Portrait:Art')),
      );
      await tester.tap(find.byKey(const ValueKey('layer-eye-Portrait:Art')));
      await tester.pump();
      expect(ctrl.overrideFor('Portrait:Art').hidden, isTrue);
      expect(ctrl.overrideFor('Portrait:Plate').hidden, isFalse);

      // 4. Clip/Overflow toggle preserves scale cleanly
      ctrl.selectElement('PayKPI:Art');
      ctrl.updateElement(
        'PayKPI:Art',
        ctrl.overrideFor('PayKPI:Art').copyWith(imgScale: 2.2),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('quick-clip-toggle-btn')));
      await tester.pump();
      expect(ctrl.overrideFor('PayKPI:Art').imgScale, 2.2);

      // 5. All new Figma/Framer/Adobe XD animations render without errors
      for (final anim in const [
        DebugAnimType.springPop,
        DebugAnimType.elasticBounce,
        DebugAnimType.flip3d,
        DebugAnimType.glitchJitter,
        DebugAnimType.neonFlicker,
        DebugAnimType.kenBurns,
      ]) {
        ctrl.updateElement(
          'Attend:Art',
          ctrl.overrideFor('Attend:Art').copyWith(animType: anim, zLayer: -1),
        );
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull);
      }

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'b204 unit: EdgeTAM interactive segmenter & LaMa inpaint kernels',
    () async {
      const w = 24;
      const h = 24;
      final rgba = Uint8List(w * h * 4);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final i = (y * w + x) * 4;
          final inside = x >= 6 && x <= 17 && y >= 6 && y <= 17;
          rgba[i] = inside ? 40 : 230;
          rgba[i + 1] = inside ? 190 : 230;
          rgba[i + 2] = inside ? 90 : 230;
          rgba[i + 3] = 255;
        }
      }
      final seg = EdgeTamInteractiveSegmenter();
      final segRes = await seg.segment(
        rgba: rgba,
        width: w,
        height: h,
        imageCacheKey: 'test_box',
        points: const [SegmentPromptPoint(point: Offset(12, 12), label: 1)],
        boundingBox: const Rect.fromLTRB(4, 4, 20, 20),
      );
      expect(segRes.mask[12 * w + 12], 255);
      await seg.dispose();

      final lama = LaMaInpaintEngine();
      final inpRes = await lama.runInpaint(
        rgba: rgba,
        width: w,
        height: h,
        maskStrokes: const InpaintMaskStrokes([
          InpaintStroke([Offset(10, 10), Offset(14, 14)], 4.0),
        ]),
      );
      expect(inpRes.rgba.length, rgba.length);
      await lama.dispose();
    },
  );

  testWidgets(
    'b204: GitHub OSS Suite UI (NativeCutout, EdgeTAM, LaMa, PathEditor, Glass/Neumorphic/Shaders, Rive, Timeline)',
    (tester) async {
      const w = 24;
      const h = 24;
      final rgba = Uint8List(w * h * 4);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final i = (y * w + x) * 4;
          rgba[i] = 40;
          rgba[i + 1] = 190;
          rgba[i + 2] = 90;
          rgba[i + 3] = 255;
        }
      }

      // 1. Widget-verify Offline Studio Hub new GitHub-backed tabs
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ExternalEcosystemHubSheet(ctrl: ctrl)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      for (final tabKey in const [
        ValueKey('hub-tab-pen-vector'),
        ValueKey('hub-tab-glass-fx'),
        ValueKey('hub-tab-rive'),
        ValueKey('hub-tab-timeline'),
        ValueKey('hub-tab-ai-models'),
        ValueKey('hub-tab-svg'),
      ]) {
        final f = find.byKey(tabKey);
        await tester.ensureVisible(f);
        await tester.tap(f);
        await tester.pump(const Duration(milliseconds: 60));
        expect(tester.takeException(), isNull);
      }

      // Verify FullSVG SMIL toggle inside SVG Vector tab
      final svgToggle = find.byKey(const ValueKey('svg-engine-toggle-btn'));
      expect(svgToggle, findsOneWidget);
      await tester.tap(svgToggle);
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);

      // 2. Widget-verify PhotoLab Priority 1 tools (NativeCutout, AI Point, AI Box, Inpaint Erase)
      await tester.pumpWidget(
        MaterialApp(
          home: StudioImageCutoutAndEditSheet(
            initialRgba: rgba,
            initialWidth: w,
            initialHeight: h,
            title: 'b204_test',
            onSavePng: (_, __, ___) async {},
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        find.byKey(const ValueKey('cutout-tool-ai-point')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('cutout-tool-ai-box')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('cutout-tool-inpaint-erase')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('cutout-native-cutout-btn')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b228: Shaders, Glass, Neumorphic, PathEditor SVGs & Lottie wire live onto Dashboard Canvas & Cards',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      await tester.pumpWidget(const BadGymApp());
      await tester.pump(const Duration(milliseconds: 60));

      // 1. Insert vector SVG (from PathEditor/SVG Hub) & Lottie layer onto Dashboard
      final svgShape = ctrl.addVectorSvgShape(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 120"><circle cx="60" cy="60" r="40" fill="#38BDF8"/></svg>',
      );
      expect(ctrl.shapes.any((s) => s.id == svgShape.id), isTrue);
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.takeException(), isNull);

      // 2. Apply GlassSurface (1), AnimatedGradientBorder (2), Neumorphic (3) & Ripple (6) onto CheckIn card
      for (final fx in const [1, 2, 3, 4, 5, 6]) {
        ctrl.updateElement(
          'CheckIn',
          ctrl.overrideFor('CheckIn').copyWith(fxPreset: fx),
        );
        await tester.pump(const Duration(milliseconds: 40));
        expect(tester.takeException(), isNull);
      }

      // 3. Apply live GPU Canvas Shader presets & verify reduced-motion fallback
      ctrl.setCanvasShaderPreset(2); // Aurora GPU
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        find.byKey(const ValueKey('canvas-gpu-shader-aurora')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Verify export/import round-trip preserves canvasShaderPreset, fxPreset & svgMarkup
      final jsonStr = ctrl.exportJson();
      final parsed = jsonDecode(jsonStr) as Map<String, dynamic>;
      expect(parsed['canvasShaderPreset'], 2);
      expect(((parsed['elements'] as Map)['CheckIn'] as Map)['fxPreset'], 6);
      expect(jsonStr, contains('svgMarkup'));

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 80));
      expect(ctrl.canvasShaderPresetIndex, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Neon Leather Cyber default renders cleanly across 320/360/390dp and round-trips',
    (tester) async {
      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      final neonTheme = kAllBuiltinDesignThemes.firstWhere(
        (t) => t.name == 'Neon Leather Cyber',
      );
      ctrl.applyDesignTheme(neonTheme);
      expect(ctrl.effectiveDesignTheme.name, 'Neon Leather Cyber');
      expect(
        StudioDesignTheme.fromJson(ctrl.effectiveDesignTheme.toJson()).name,
        'Neon Leather Cyber',
      );
      for (final size in const [
        Size(320, 640),
        Size(360, 780),
        Size(390, 844),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(const BadGymApp());
        await tester.pump(const Duration(milliseconds: 40));
        expect(
          find.byKey(const ValueKey('gold-member-pass-frame')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('payment-creatine-row')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('membership-progress')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('unified-footer-dock')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }
      ctrl.resetAll();
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    },
  );

  testWidgets(
    'b248 Frosted Glass themes, per-edge clip, underline, SquareBox & theme CheckIn/Freeze switching',
    (tester) async {
      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;

      // 1. Unlocked stale CheckIn/Freeze backgrounds clear automatically on theme switch.
      ctrl.applyBgImageToElement(
        'CheckIn',
        'assets/material_pack/inbox/PulseVault/14_lavender_glass_cta_background.png',
      );
      ctrl.applyBgImageToElement(
        'Freeze',
        'assets/material_pack/inbox/PulseVault/emerald_split_activity_shell.png',
      );
      final frostTheme = kAllBuiltinDesignThemes.firstWhere(
        (t) => t.name == 'Frosted Crystal Obsidian',
      );
      ctrl.applyDesignTheme(frostTheme);
      expect(ctrl.effectiveDesignTheme.name, 'Frosted Crystal Obsidian');
      expect(ctrl.overrideFor('CheckIn').bgImageSource, isNull);
      expect(ctrl.overrideFor('Freeze').bgImageSource, isNull);

      // 2. Per-edge Clip / Overflow & Underline persist & round-trip cleanly.
      ctrl.setPerEdgeClip(
        const ['CheckIn'],
        top: false,
        right: true,
        bottom: true,
        left: false,
      );
      final clipOv = ctrl.overrideFor('CheckIn');
      expect(clipOv.hasPerEdgeClip, isTrue);
      expect(clipOv.effectiveEdgeClip(true, 'top'), isFalse);
      expect(clipOv.effectiveEdgeClip(true, 'bottom'), isTrue);
      expect(clipOv.effectiveEdgeClip(true, 'left'), isFalse);
      expect(clipOv.effectiveEdgeClip(true, 'right'), isTrue);

      ctrl.updateElement(
        'Freeze:Title',
        ctrl.overrideFor('Freeze:Title').copyWith(textUnderline: true),
      );
      final ulRoundTrip = ElementOverride.fromJson(
        ctrl.overrideFor('Freeze:Title').toJson(),
      );
      expect(ulRoundTrip.textUnderline, isTrue);

      // 3. Render Frosted Glass theme + Studio +Box wrap + live Glass % adjustment.
      ctrl.setPanelOpacity(0.42);
      await tester.pumpWidget(const BadGymApp());
      await tester.pump(const Duration(milliseconds: 80));

      ctrl.toggleEnabled();
      ctrl.selectElement('CheckIn', openPanel: true);
      await tester.pump();
      final squareBox = ctrl.createSquareBoxForTarget('CheckIn');
      expect(squareBox.kind, StudioShapeKind.rect);
      expect(ctrl.componentParentOf('CheckIn'), squareBox.id);

      // Verify all 3 Frosted Glass themes render without layout exceptions.
      for (final name in const [
        'Frosted Crystal Obsidian',
        'Icy Smoke Frosted Glass',
        'Aurora Tinted Frost',
      ]) {
        final t = kAllBuiltinDesignThemes.firstWhere((e) => e.name == name);
        ctrl.applyDesignTheme(t);
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          find.byKey(const ValueKey('gold-member-pass-frame')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }

      ctrl.resetAll();
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    },
  );

  testWidgets(
    'b249 Full Frosted Glass inner surfaces, Aurora Frost dock/contrast, Properties wrap & Framer Hub wiring',
    (tester) async {
      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;

      // 1. All 3 Frosted Glass themes use the non-overlapping unified bottom dock
      // and resolve consistent surface palette tokens.
      for (final name in const [
        'Frosted Crystal Obsidian',
        'Icy Smoke Frosted Glass',
        'Aurora Tinted Frost',
      ]) {
        final t = kAllBuiltinDesignThemes.firstWhere((e) => e.name == name);
        ctrl.applyDesignTheme(t);
        expect(ctrl.uiAuraPearlMode, isTrue, reason: '$name uses footer dock');
        final pal = DashboardSurfacePalette.resolve();
        expect(pal.isFrosted, isTrue, reason: '$name resolves frosted surface');
        expect(pal.isDarkSurface, t.isDarkPassCard);
      }

      // 2. Render Neon Leather Cyber + Properties inspector on 360dp with Wrap quick bar
      final neon = kAllBuiltinDesignThemes.firstWhere(
        (e) => e.name == 'Neon Leather Cyber',
      );
      ctrl.applyDesignTheme(neon);
      await tester.pumpWidget(const BadGymApp());
      await tester.pump(const Duration(milliseconds: 80));

      ctrl.toggleEnabled();
      ctrl.selectElement('CheckIn', openPanel: true);
      await tester.pump();
      expect(find.byKey(const ValueKey('frequent-quick-bar')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 3. StudioFramerMotionPlayground applies live motion preset to selected element
      ctrl.selectElement('CheckIn');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 340,
              height: 360,
              child: StudioFramerMotionPlayground(ctrl: ctrl),
            ),
          ),
        ),
      );
      await tester.pump();
      final applyBtn = find.byKey(const ValueKey('motion-apply-canvas-btn'));
      expect(applyBtn, findsOneWidget);
      await tester.tap(applyBtn);
      await tester.pump(const Duration(milliseconds: 700));
      expect(ctrl.overrideFor('CheckIn').animType, isNot(DebugAnimType.none));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 700));

      ctrl.resetAll();
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    },
  );

  testWidgets('b271 Background Eraser Pro: Auto Color, Magic Brush, Smooth 0-5 & Hub', (
    tester,
  ) async {
    // 1. Pure-Dart pixel checks: Auto Color flood, Global erase, Magic Brush, Smooth 0-5
    const w = 16;
    const h = 16;
    final img = Uint8List(w * h * 4);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y * w + x) * 4;
        final inBox = x >= 4 && x <= 11 && y >= 4 && y <= 11;
        final inHole = x >= 7 && x <= 8 && y >= 7 && y <= 8;
        if (inBox && !inHole) {
          img[i] = 20;
          img[i + 1] = 40;
          img[i + 2] = 190;
          img[i + 3] = 255;
        } else {
          img[i] = 250;
          img[i + 1] = 250;
          img[i + 2] = 250;
          img[i + 3] = 255;
        }
      }
    }

    // Connected Auto Color removes outer white while keeping enclosed hole intact.
    final floodErased = StudioBitmapEngine.instantEraseFloodRgba(
      img,
      w,
      h,
      1,
      1,
      tolerance: 36,
      softEdge: false,
    );
    expect(floodErased[0 * 4 + 3], 0);
    expect(floodErased[(5 * w + 5) * 4 + 3], 255);
    expect(floodErased[(7 * w + 7) * 4 + 3], 255);

    // Global Auto Color erases enclosed hole too while preserving blue ring.
    final globalErased = StudioBitmapEngine.instantEraseSimilarColorRgba(
      floodErased,
      w,
      h,
      7,
      7,
      tolerance: 36,
    );
    expect(globalErased[(7 * w + 7) * 4 + 3], 0);
    expect(globalErased[(5 * w + 5) * 4 + 3], 255);

    // Magic Brush erases white border without cutting into blue subject.
    final magicErased = StudioBitmapEngine.magicEdgeBrushStroke(
      img,
      w,
      h,
      const [Offset(0.12, 0.5), Offset(0.32, 0.5)],
      4.0,
      tolerance: 38,
    );
    expect(magicErased[(8 * w + 2) * 4 + 3], 0);
    expect(magicErased[(8 * w + 5) * 4 + 3], 255);

    // Smooth 0-5 produces clean anti-aliased edge alpha without touching interior.
    final smoothed = StudioBitmapEngine.smoothAlphaEdgesRgba(
      globalErased,
      w,
      h,
      3,
    );
    expect(smoothed[(5 * w + 5) * 4 + 3], greaterThan(200));

    // 2. UI widget check: Auto Color, Magic Brush, Hold Compare, Smooth 0..5, 5-BG cycle
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() async => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StudioImageCutoutAndEditSheet(
            initialRgba: img,
            initialWidth: w,
            initialHeight: h,
            title: 'eraser_test.png',
            onSavePng: (_, __, ___) async {},
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 80));

    expect(
      find.byKey(const ValueKey('cutout-tool-auto-color')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('cutout-tool-auto-global')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('cutout-tool-magic-brush')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('cutout-compare-hold-btn')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('cutout-smooth-edge-3')), findsOneWidget);
    expect(find.byKey(const ValueKey('cutout-help-guide-btn')), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey('cutout-tool-magic-brush')),
    );
    await tester.tap(find.byKey(const ValueKey('cutout-tool-magic-brush')));
    await tester.pump();
    await tester.ensureVisible(
      find.byKey(const ValueKey('cutout-smooth-edge-3')),
    );
    await tester.tap(find.byKey(const ValueKey('cutout-smooth-edge-3')));
    await tester.pump(const Duration(milliseconds: 60));

    // Cycle 5 backdrops cleanly
    await tester.tap(find.byKey(const ValueKey('cutout-checker-toggle')));
    await tester.pump();
    expect(find.text('Check: Light'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cutout-checker-toggle')));
    await tester.pump();
    expect(find.text('BG: White'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cutout-checker-toggle')));
    await tester.pump();
    expect(find.text('BG: Black'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cutout-checker-toggle')));
    await tester.pump();
    expect(find.text('BG: Green'), findsOneWidget);

    // 3. Background Eraser Hub opens from Assets Tray cleanly
    final ctrl = LayoutDebugController.instance;
    ctrl.resetAll();
    if (!ctrl.enabled) ctrl.toggleEnabled();
    await tester.pumpWidget(const BadGymApp());
    await tester.pump(const Duration(milliseconds: 120));
    await tester.ensureVisible(
      find.byKey(const ValueKey('toolbar-gallery-btn')),
    );
    ctrl.setAssetsSourceTab(0);
    if (!ctrl.assetsTrayOpen) ctrl.toggleAssetsTray();
    await tester.pump(const Duration(milliseconds: 80));

    final hubBtn = find.byKey(const ValueKey('assets-bg-eraser-hub-btn'));
    expect(hubBtn, findsOneWidget);
    await tester.ensureVisible(hubBtn);
    await tester.tap(hubBtn);
    await tester.pump(const Duration(milliseconds: 120));

    expect(find.byKey(const ValueKey('bg-eraser-hub-dialog')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('bg-eraser-hub-photo-picker')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('bg-eraser-hub-transparency-album')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('bg-eraser-hub-files')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('bg-eraser-hub-close')));
    await tester.pump(const Duration(milliseconds: 120));
    ctrl.resetAll();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'b272 Ref Visuals Fix: Square Mosaic W/H/Remove, Leaf Glass Sleeve, WaterSplash no-box, KPI Wave & User FrontShapes',
    (tester) async {
      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();

      // 1. ElementOverride mosaic dimensions & leafGlassFrame JSON + applyStyleFrom
      const srcOv = ElementOverride(
        bgColorValue: 0xFF3FA629,
        bgGradientMidValue: 0xFF3ED416,
        bgGradientValue: 0xFFCFEA15,
        mosaicTiles: true,
        mosaicTileW: 42.0,
        mosaicTileH: 36.0,
        mosaicGap: 6.0,
        mosaicCornerRadius: 10.0,
        mosaicGlow: 0.9,
        mosaicPaletteIndex: 2,
        leafGlassFrame: true,
        cornerFlares: true,
      );
      final roundTrip = ElementOverride.fromJson(srcOv.toJson());
      expect(roundTrip.mosaicTileW, 42.0);
      expect(roundTrip.mosaicTileH, 36.0);
      expect(roundTrip.mosaicGap, 6.0);
      expect(roundTrip.mosaicCornerRadius, 10.0);
      expect(roundTrip.mosaicGlow, 0.9);
      expect(roundTrip.mosaicPaletteIndex, 2);
      expect(roundTrip.leafGlassFrame, isTrue);

      final pasted = const ElementOverride().applyStyleFrom(srcOv);
      expect(pasted.bgGradientMidValue, 0xFF3ED416);
      expect(pasted.mosaicTileW, 42.0);
      expect(pasted.mosaicPaletteIndex, 2);
      expect(pasted.leafGlassFrame, isTrue);

      // 2. Water Splash no rectangular override box behind curved shape
      ctrl.addRefKitStyledCard(5);
      final splashId = ctrl.selectedId!;
      expect(splashId, startsWith('Shape:waterSplash'));
      ctrl.applyRefStyleToSelection(
        (cur) => cur.copyWith(bgColorValue: 0xFF990000),
      );
      expect(ctrl.shapeById(splashId)?.fillValue, 0xFF990000);
      expect(ctrl.overrideFor(splashId).bgColorValue, isNull);

      // 3. +Box spawns at zLayer == -1 so it layers behind wrapped target
      final box = ctrl.createSquareBoxForTarget('CheckIn');
      expect(box.zLayer, -1);

      // 4. UI check on 360x780 viewport: Ref Visuals Studio Mosaic, Leaf, Cyan & Motion
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      ctrl.selectElement('Body', openPanel: false);
      ctrl.selectRefKit(1, openDrawer: true); // 2. Green Mosaic
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('mosaic-lock-square-toggle')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('ref-kit-remove-pattern-btn')),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('mosaic-palette-2')),
      );
      await tester.tap(find.byKey(const ValueKey('mosaic-palette-2')));
      await tester.pumpAndSettle();
      expect(ctrl.overrideFor('Body').mosaicTiles, isTrue);
      expect(ctrl.overrideFor('Body').mosaicPaletteIndex, 2);

      // Remove Pattern cleanly resets mosaic
      await tester.ensureVisible(
        find.byKey(const ValueKey('ref-kit-remove-pattern-btn')),
      );
      await tester.tap(
        find.byKey(const ValueKey('ref-kit-remove-pattern-btn')),
      );
      await tester.pumpAndSettle();
      expect(ctrl.overrideFor('Body').mosaicTiles, isFalse);

      // 5. Leaf Banners apply outer frosted glass frame & remember selected variant
      ctrl.selectRefKit(2, openDrawer: true);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('leaf-variant-2')));
      await tester.tap(find.byKey(const ValueKey('leaf-variant-2')));
      await tester.pumpAndSettle();
      expect(ctrl.overrideFor('Body').leafGlassFrame, isTrue);
      expect(ctrl.overrideFor('Body').cornerFlares, isTrue);
      expect(ctrl.overrideFor('Body').rTL, 26.0);
      expect(ctrl.overrideFor('Body').rTR, 2.0);

      await tester.ensureVisible(
        find.byKey(const ValueKey('ref-leaf-add-selected-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('ref-leaf-add-selected-btn')));
      await tester.pumpAndSettle();
      expect(ctrl.selectedId, startsWith('Shape:leafBanner'));

      // 6. Cyan Pattern (Ref Kit #4) applies cyan mosaic + glow
      ctrl.selectElement('Attend', openPanel: false);
      ctrl.selectRefKit(3, openDrawer: true);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('cyan-pattern-Cyan Glow')),
      );
      await tester.tap(find.byKey(const ValueKey('cyan-pattern-Cyan Glow')));
      await tester.pumpAndSettle();
      expect(ctrl.overrideFor('Attend').mosaicTiles, isTrue);
      expect(ctrl.overrideFor('Attend').mosaicPaletteIndex, 2);

      // 7. KPI Wave targets real KPI IDs ['Attend', 'Workout', 'PayKPI', 'Body']
      await tester.ensureVisible(
        find.byKey(const ValueKey('ref-motion-kpi-wave-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('ref-motion-kpi-wave-btn')));
      await tester.pump(const Duration(milliseconds: 120));
      for (final k in const ['Attend', 'Workout', 'PayKPI', 'Body']) {
        expect(ctrl.overrideFor(k).animType, DebugAnimType.slideUp);
      }

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 220));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b273 51 Reference Boards, 10 Graphic FX, 10 Surface Patterns, 18 Dividers & Granular Apply/Hover/Delete',
    (tester) async {
      // 1. All 51 boards + named luxury palettes + recipes + divider names intact
      expect(kOwner51VisualBoards, hasLength(51));
      expect(kOwner51VisualThemes, hasLength(51));
      expect(kGradientHexLuxury5, hasLength(5));
      expect(kIceCube10BlueShades, hasLength(10));
      expect(kChrome10AbstractShades, hasLength(10));
      expect(kFuturisticBlue10Shades, hasLength(10));
      expect(kFigmaEffects6Recipes, hasLength(6));
      expect(kGraphicEffects10Recipes, hasLength(10));
      expect(kSurfacePattern10Names, hasLength(11));
      expect(kSectionDivider18Names, hasLength(18));
      for (var i = 0; i < 51; i++) {
        final b = kOwner51VisualBoards[i];
        expect(b.index, i + 1);
        expect(b.assetPath, startsWith('assets/studio_reference_themes/b51_'));
        expect(b.subEffects, isNotEmpty);
        expect(
          kAllBuiltinDesignThemes.any((t) => t.name == b.theme.name),
          isTrue,
        );
      }

      // 2. ElementOverride new FX fields round-trip JSON, isDefault & applyStyleFrom
      expect(const ElementOverride().isDefault, isTrue);
      const fxOv = ElementOverride(
        surfacePatternType: 3,
        patternScale: 1.45,
        patternIntensity: 0.88,
        patternAccentColorValue: 0xFF22D3EE,
        innerShadowBlur: 16.0,
        innerShadowColorValue: 0x660F172A,
        innerShadowOffsetY: 8.0,
        outerGlowBlur: 22.0,
        outerGlowColorValue: 0x8838BDF8,
        bevelIntensity: 0.72,
        glassDiagonalSheen: 0.64,
        rainbowEdgeGlow: 0.85,
        dividerShapeIndex: 16,
        dividerEdge: 1,
        dividerHeight: 28.0,
        dividerColorValue: 0xFF6366F1,
      );
      expect(fxOv.isDefault, isFalse);
      final roundTrip = ElementOverride.fromJson(fxOv.toJson());
      expect(roundTrip.surfacePatternType, 3);
      expect(roundTrip.patternScale, closeTo(1.45, 0.001));
      expect(roundTrip.patternIntensity, closeTo(0.88, 0.001));
      expect(roundTrip.patternAccentColorValue, 0xFF22D3EE);
      expect(roundTrip.innerShadowBlur, closeTo(16.0, 0.01));
      expect(roundTrip.outerGlowBlur, closeTo(22.0, 0.01));
      expect(roundTrip.bevelIntensity, closeTo(0.72, 0.01));
      expect(roundTrip.glassDiagonalSheen, closeTo(0.64, 0.01));
      expect(roundTrip.rainbowEdgeGlow, closeTo(0.85, 0.01));
      expect(roundTrip.dividerShapeIndex, 16);
      expect(roundTrip.dividerEdge, 1);
      expect(roundTrip.dividerHeight, closeTo(28.0, 0.01));
      expect(roundTrip.dividerColorValue, 0xFF6366F1);

      final copied = const ElementOverride().applyStyleFrom(fxOv);
      expect(copied.surfacePatternType, 3);
      expect(copied.rainbowEdgeGlow, closeTo(0.85, 0.01));
      expect(copied.dividerShapeIndex, 16);

      // 3. Controller 51-Board scopes (wholeApp, allFxCards, canvasBg, hoverFx) + granular clear
      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      ctrl.selectElement('Attend', openPanel: false);

      final voronoiBoard = kOwner51VisualBoards[13]; // #14 Voronoi
      expect(voronoiBoard.combinedFx.patternAccentColorValue, 0xFF22D3EE);
      ctrl.applyBoard51Action(voronoiBoard, scope: 'canvasBg');
      expect(
        ctrl.overrideFor(LayoutDebugController.canvasBgId).surfacePatternType,
        voronoiBoard.combinedFx.surfacePatternType,
      );

      ctrl.applyBoard51Action(
        kOwner51VisualBoards[24], // #25 RGB Neon Capsules
        scope: 'allFxCards',
      );
      expect(ctrl.overrideFor('Attend').rainbowEdgeGlow, greaterThan(0.5));
      expect(ctrl.overrideFor('PayKPI').rainbowEdgeGlow, greaterThan(0.5));

      ctrl.applyBoard51Action(
        kOwner51VisualBoards[29], // #30 Graphic FX 1.0
        scope: 'hoverFx',
        targets: const ['Attend'],
      );
      expect(ctrl.overrideFor('Attend').hoverLift, closeTo(6.0, 0.01));
      expect(ctrl.overrideFor('Attend').animType, DebugAnimType.floatY);

      ctrl.clearSpecificEffect(const ['Attend'], 'hover');
      expect(ctrl.overrideFor('Attend').hoverLift, 0.0);
      expect(ctrl.overrideFor('Attend').animType, DebugAnimType.none);

      ctrl.clearSpecificEffect(const ['Attend'], 'allFx');
      expect(ctrl.overrideFor('Attend').rainbowEdgeGlow, 0.0);
      expect(ctrl.overrideFor('Attend').surfacePatternType, 0);
      expect(ctrl.overrideFor('Attend').dividerShapeIndex, 0);

      // Divider shape insertion
      final divShape = ctrl.addDividerShape(5); // Drops
      expect(divShape.kind, StudioShapeKind.dividerBand);
      expect(divShape.pointsCount, 5);

      // 4. Studio UI: Ref Kits 51 Boards, Graphic FX, 18 Dividers, Palettes + User Edition parity
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      ctrl.selectElement('Workout', openPanel: false);
      ctrl.selectRefKit(0, openDrawer: true);
      await tester.pumpAndSettle();

      // Switch to 51 Boards tab -> filter Neon & 3D Depth -> scroll to board #25 -> Apply Sel
      await tester.tap(find.byKey(const ValueKey('ref-tab-51-boards')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('ref-51-cat-Neon & 3D Depth')),
      );
      await tester.tap(
        find.byKey(const ValueKey('ref-51-cat-Neon & 3D Depth')),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('ref-51-board-25')),
        140.0,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey('ref-51-boards-list')),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('ref-51-board-25')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('ref-51-apply-sel-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('ref-51-apply-sel-btn')));
      await tester.pumpAndSettle();
      expect(ctrl.overrideFor('Workout').rainbowEdgeGlow, greaterThan(0.5));

      // Switch to 10 FX & Figma tab -> apply Graphic Effect 09 Satin Wave
      await tester.ensureVisible(
        find.byKey(const ValueKey('ref-tab-graphic-fx')),
      );
      await tester.tap(find.byKey(const ValueKey('ref-tab-graphic-fx')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('graphic-fx-recipe-09')),
      );
      await tester.tap(find.byKey(const ValueKey('graphic-fx-recipe-09')));
      await tester.pumpAndSettle();
      expect(ctrl.overrideFor('Workout').surfacePatternType, 8);

      // Switch to 18 Dividers tab -> tap Divider #14 Clouds -> + Add Canvas Divider
      await tester.ensureVisible(
        find.byKey(const ValueKey('ref-tab-dividers-18')),
      );
      await tester.tap(find.byKey(const ValueKey('ref-tab-dividers-18')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('divider-18-tile-14')),
      );
      await tester.tap(find.byKey(const ValueKey('divider-18-tile-14')));
      await tester.pumpAndSettle();
      expect(ctrl.overrideFor('Workout').dividerShapeIndex, 14);

      // User Edition renders active pattern/frost/glow/divider + dividerBand cleanly
      await tester.pumpWidget(const BadGymApp(userEdition: true));
      await tester.pump(const Duration(milliseconds: 160));
      expect(tester.takeException(), isNull);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 160));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'b274 Deep 51-Board Inline Studio, Patterns 11..14, Live Recolor, Floating Shapes & User Parity',
    (tester) async {
      // 1. Patterns 11..14 & Recolor Presets + full 51-Board visual stories
      expect(kSurfacePattern10Names, hasLength(11));
      expect(kSurfacePatternAllNames, hasLength(15));
      expect(kSurfacePatternAllNames.sublist(11), const [
        'Marble Veins',
        'Crumpled Paper',
        'Pulse Rings',
        'Split Stripes',
      ]);
      expect(kBoardRecolorPresets10, hasLength(10));
      const allowedMenuStyles = <String>{
        'capsule',
        'glowRim',
        'leftBar',
        'notch',
        'floatingDot',
      };
      for (final b in kOwner51VisualBoards) {
        expect(b.visualStory.trim(), isNotEmpty);
        expect(allowedMenuStyles, contains(b.menuStyle));
        expect(b.floatingShapes.length, greaterThanOrEqualTo(3));
        expect(b.subEffects.length, greaterThanOrEqualTo(5));
      }

      // 2. Controller: Marble Veins (#21), Spawn Shapes, Recolor Purple -> Original, MenuStrip
      final ctrl = LayoutDebugController.instance;
      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();

      final board21 = kOwner51VisualBoards[20]; // #21 Citrus & Jelly Marble
      ctrl.applyBoard51Action(board21, scope: 'wholeApp');
      expect(
        ctrl.overrideFor(LayoutDebugController.canvasBgId).surfacePatternType,
        11,
      );
      expect(ctrl.selectedBoard51Index, 20);
      expect(ctrl.menuIndicatorStyle, board21.menuStyle);

      final spawned = ctrl.spawnAllBoardFloatingShapes(board21);
      expect(spawned.length, greaterThanOrEqualTo(3));
      expect(ctrl.boardSpawnedShapeIds.length, spawned.length);
      expect(ctrl.overrideFor(spawned.first.id).surfacePatternType, 11);

      final purple = kBoardRecolorPresets10[1]; // Vibrant Purple
      ctrl.recolorWithPreset(const <String?>[null], purple);
      expect(ctrl.shapeById(spawned.first.id)?.fillValue, purple.primaryHex);
      expect(
        ctrl.overrideFor(spawned.first.id).outerGlowColorValue,
        purple.glowHex,
      );

      ctrl.recolorWithPreset(const <String?>[
        null,
      ], BoardRecolorPreset.original);
      expect(
        ctrl.shapeById(spawned.first.id)?.fillValue,
        board21.floatingShapes.first.fillHex,
      );

      ctrl.clearBoardFloatingShapes();
      expect(ctrl.boardSpawnedShapeIds, isEmpty);

      final board05 = kOwner51VisualBoards[4]; // #05 Isometric Confetti
      ctrl.applyBoard51Action(board05, scope: 'menuStrip');
      expect(ctrl.menuIndicatorStyle, board05.menuStyle);

      // 3. Studio UI: QuickThemeTray inline 51-Board Studio on 360x780 & 320x568 + User Parity
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      ctrl.resetAll();
      if (!ctrl.enabled) ctrl.toggleEnabled();
      ctrl.toggleQuickThemeTray();
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('quick-theme-cat-51 Boards')),
      );
      await tester.tap(find.byKey(const ValueKey('quick-theme-cat-51 Boards')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(ValueKey('quick-theme-${board05.theme.name}')),
        120.0,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey('quick-theme-list')),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(
        find.byKey(ValueKey('quick-theme-${board05.theme.name}')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('quick-board-studio-card')),
        findsOneWidget,
      );
      expect(
        find.textContaining(board05.visualStory.substring(0, 16)),
        findsOneWidget,
      );

      final bodyScrollable = find.descendant(
        of: find.byKey(const ValueKey('quick-theme-body-scroll')),
        matching: find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        ),
      );

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('quick-board-subfx-0')),
        120.0,
        scrollable: bodyScrollable,
      );
      await tester.tap(find.byKey(const ValueKey('quick-board-subfx-0')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('quick-board-spawn-all-btn')),
        120.0,
        scrollable: bodyScrollable,
      );
      await tester.tap(find.byKey(const ValueKey('quick-board-spawn-all-btn')));
      await tester.pumpAndSettle();
      expect(ctrl.shapes.length, greaterThanOrEqualTo(4));

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('quick-board-recolor-1')),
        120.0,
        scrollable: bodyScrollable,
      );
      await tester.tap(find.byKey(const ValueKey('quick-board-recolor-1')));
      await tester.pumpAndSettle();
      expect(
        ctrl.shapeById(ctrl.boardSpawnedShapeIds.first)?.fillValue,
        purple.primaryHex,
      );
      expect(tester.takeException(), isNull);

      // Verify zero overflow on narrow 320x568 viewport
      tester.view.physicalSize = const Size(320, 568);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // User Edition renders spawned FX shape + Marble Veins + Split Stripes cleanly
      tester.view.physicalSize = const Size(360, 780);
      ctrl.applyBoard51Action(kOwner51VisualBoards[49], scope: 'canvasBg');
      await tester.pumpWidget(const BadGymApp(userEdition: true));
      await tester.pump(const Duration(milliseconds: 160));
      expect(tester.takeException(), isNull);

      ctrl.resetAll();
      await tester.pump(const Duration(milliseconds: 160));
      expect(tester.takeException(), isNull);
    },
  );
}
