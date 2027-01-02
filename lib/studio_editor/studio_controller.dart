import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';

import 'image_studio_editor.dart';
import 'features/orchestrator/ecosystem_event_bus.dart';
import 'pro_ecosystem_engines.dart';
import 'pro_studio_engines.dart';
import 'ref_51_catalog.dart';
import 'reference_ui_decoder.dart';
import 'shade_catalog.dart';
import 'studio_image_fx.dart';
import 'studio_menu_presets.dart';
import 'studio_models.dart';
import 'studio_widgets.dart' show DebugBoundsTag;

/// Global controller for the reusable Figma-style Visual Studio Editor:
/// tap-to-select, layer sheet, copy/paste styles, icon & asset swapping,
/// background graphics, clip/overflow & z-order control, canvas zoom,
/// Undo/Redo transactions, and persistent JSON spec export.
class LayoutDebugController extends ChangeNotifier {
  LayoutDebugController._() {
    if (_isFlutterTestEnv) {
      GoogleFonts.config.allowRuntimeFetching = false;
    }
    _liveSyncChannel.setMethodCallHandler(_handleNativeChannelCall);
    loadPersisted();
    loadBundledAssets();
  }

  static final bool _isFlutterTestEnv =
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  /// Optional auto-push hook wired by `FleetSyncService` in Studio Edition.
  void Function(String specJson)? onAutoPushSpec;

  Future<dynamic> _handleNativeChannelCall(MethodCall call) async {
    if (call.method == 'onLiveSyncSpec') {
      final raw = call.arguments as String?;
      if (raw != null && raw.trim().length > 2) {
        await refreshUploadedImages();
        importSpecJson(raw, restorePages: true);
        return true;
      }
    }
    return null;
  }

  /// Called when User Edition resumes to pull any newer live edits emitted by
  /// Studio directly over Android shared memory/MediaStore (zero GitHub rebuild).
  Future<bool> checkLiveSyncFromStudio() async {
    try {
      final updated =
          await _liveSyncChannel.invokeMethod<bool>('checkLiveSync') ?? false;
      if (updated) {
        await refreshUploadedImages();
      }
      return updated;
    } catch (_) {
      return false;
    }
  }

  /// Pushes the active Studio design AND embedded uploaded custom images
  /// immediately to User Edition on this phone + local Sync vault.
  Future<bool> publishLiveSyncToUser() async {
    try {
      await savePersisted();
      final payload = await exportLiveSyncPackageJson();
      final sent =
          await _liveSyncChannel.invokeMethod<bool>('publishLiveSync', {
            'json': payload,
          }) ??
          false;
      return sent;
    } catch (_) {
      return false;
    }
  }

  static final LayoutDebugController instance = LayoutDebugController._();

  /// Captures only the clean rendered Member Dashboard canvas (never Studio
  /// floating toolbars) for PNG / JPG / WebP / GIF / MP4 multi-format export.
  final GlobalKey studioCanvasRepaintKey = GlobalKey();

  /// Captures the ENTIRE visible Studio stage (Member Canvas + Canva Toolbars +
  /// DragBar + Omnibar + AI Manager HUD + Cursors) so AI can self-audit pixels
  /// without needing Shizuku or manual screenshots.
  final GlobalKey fullStageRepaintKey = GlobalKey();
  bool _exportTransparentCanvas = false;
  bool get exportTransparentCanvas => _exportTransparentCanvas;
  void setExportTransparentCanvas(bool transparent) {
    if (_exportTransparentCanvas == transparent) return;
    _exportTransparentCanvas = transparent;
    notifyListeners();
  }

  static const MethodChannel _channel = MethodChannel('bad_gym/asset_picker');
  static const MethodChannel _liveSyncChannel = MethodChannel(
    'bad_gym/live_sync',
  );

  bool _enabled = false;
  bool _editMode = true;
  bool _showGrid = true;
  bool _showBounds = false;
  bool _showAllTags = false;
  bool _canvasZoomEnabled = false;
  double _canvasZoomScale = 1.0;
  bool _quickTransformDockOpen = false;
  bool _motionPanelOpen = false;
  bool _menuPanelOpen = false;
  String? _activeMenuPresetId;
  String _menuIndicatorStyle = 'capsule';
  double _menuPillRadius = 12.0;
  int? _menuPillTop;
  int? _menuPillBottom;
  int? _menuPillBorder;
  int? _menuActiveText;
  bool _panelExpanded = false;
  bool _assetsTrayOpen = false;
  bool _shapesPanelOpen = false;
  bool _refKitsPanelOpen = false;
  int _selectedRefKitIndex = 0;
  int _refKitsInitialSection = 0;
  int _selectedBoard51Index = 0;
  final List<StudioShape> _shapes = [];
  final List<String> _boardSpawnedShapeIds = <String>[];
  bool _layersPanelOpen = false;
  bool _positionPanelOpen = false;
  bool _quickThemeTrayOpen = false;
  int _canvaRailIndex = -1;
  bool _canvaRailCollapsed = false;
  bool _canvaResizeOpen = false;
  bool _outOfFrameGhostPreview = true;
  double? _uploadProgress;
  String? _uploadStatusText;
  String? _selectedId;
  String? _selectedLayerId;
  bool _assetsAddAsLayer = false;
  bool _assetsNewLayerAbove = true;
  int? _requestedInspectorTab;
  bool _multiMode = false;
  final Set<String> _multiSelected = {};
  final List<StudioTokenSet> _customTokenSets = [];
  final List<StudioDesignTheme> _customDesignThemes = [];
  StudioDesignTheme? _liveThemeDraft;
  String _activeTokenSetName = kBuiltinTokenSets.first.name;
  double _nudgeStep = 1.0;
  int _penPointIndex = 0;
  bool _penDrawMode = false;

  /// Lasso drag-select trace (overlay-local points; [_lassoOrigin] maps
  /// them into global measured-rect space for the hit test).
  final List<Offset> _lassoPoints = [];
  Offset _lassoOrigin = Offset.zero;
  bool _lassoActive = false;
  bool _pagesPanelOpen = false;
  bool _featuresPanelOpen = false;
  bool _proToolsPanelOpen = false;
  bool _codePanelOpen = false;
  bool _aiPanelOpen = false;
  bool _pinterestPanelOpen = false;
  bool _focusedToolTrayOpen = false;
  bool _canvaDockOnly = false;
  bool _pinterestSplitCompare = false;
  final List<String> _pinterestExtractedAssets = [];
  bool _teamPanelOpen = false;
  bool _toolBarHidden = false;
  bool _toolBarPeek = false;
  bool _topBarMinimized = false;
  int _mutationSeq = 0;
  bool _snapToGrid = false;
  bool _keepAssetsDrawerOpen = true;
  bool _autoRetractChrome = true;
  bool _canvasSafeFit = false;
  final Map<String, ({String ownerBotId, int epoch, DateTime expiresAt})>
  _elementLeases = {};
  final Map<String, int> _elementLeaseEpochs = {};
  bool _wireframeMode = false;
  bool _simpleCreativeMode = false;
  int _studioDeviceProfile = 0; // 0=Phone, 1=Tablet, 2=Laptop, 3=TV D-Pad
  String _lastStitchSummary = '';
  final Map<String, String> _pages = {};
  String _activeVariableModeId = 'midnight';
  final List<ProCommentPin> _commentPins = [];
  final List<ProEventRule> _eventRules = [];
  final List<ProCmsItem> _customCmsItems = [];
  int _xdAutoAnimateMs = 320;
  bool _isolateBreakpointOverrides = false;

  String get activeVariableModeId => _activeVariableModeId;
  List<ProCommentPin> get commentPins => List.unmodifiable(_commentPins);
  List<ProEventRule> get eventRules => List.unmodifiable(_eventRules);
  List<ProCmsItem> get allCmsItems => List.unmodifiable([
    ...ProEcosystemCatalog.gymCmsItems,
    ..._customCmsItems,
  ]);
  int get xdAutoAnimateMs => _xdAutoAnimateMs;
  bool get isolateBreakpointOverrides => _isolateBreakpointOverrides;

  void addCustomCmsItem(ProCmsItem item) {
    _customCmsItems.add(item);
    notifyListeners();
  }

  /// Figma Variables Mode switcher: applies theme canvas, accent, radius &
  /// frost tokens atomically without wiping user layers.
  void applyProVariableMode(ProVariableMode mode) {
    _recordUndo();
    _activeVariableModeId = mode.id;
    _dashboardBgColor = mode.canvasTop;
    _dashboardBgGradient = mode.canvasBottom;
    _radiusDelta = mode.cardRadiusDelta;
    _panelOpacity = (mode.frostSigma / 24.0).clamp(0.18, 0.85);
    savePersisted();
    notifyListeners();
  }

  /// Figma True Boolean Path (`Path.combine`: union/diff/intersect/xor):
  /// computes exact geometric Skia path bounds and inserts an editable shape.
  StudioShape spawnBooleanVectorShape(
    int opIndex, {
    String targetId = 'CheckIn',
  }) {
    final op = ProBoolPathOps.operationFromIndex(opIndex);
    final combined = ProBoolPathOps.combineShapes(operation: op);
    final bounds = combined.getBounds();
    _recordUndo();
    final cleanTarget = targetId.replaceAll(':', '_');
    final shape = StudioShape(
      id: 'Shape:bool_${cleanTarget}_${opIndex}_${_shapes.length + 1}',
      kind: StudioShapeKind.rect,
      x: 42,
      y: 140,
      width: bounds.width.clamp(56.0, 180.0),
      height: bounds.height.clamp(48.0, 160.0),
      fillValue: Color(effectiveDesignTheme.accentPrimary).toARGB32(),
      fillGradientValue: Color(effectiveDesignTheme.accentSecondary).toARGB32(),
      cornerRadius: 18.0,
      boolOpIndex: opIndex.clamp(1, 4),
      zLayer: 1,
    );
    _shapes.add(shape);
    _selectedId = shape.id;
    savePersisted();
    notifyListeners();
    return shape;
  }

  /// Figma Spatial Comment Pins: add, resolve, or clear anchored review notes.
  void addCommentPin(String targetId, String message) {
    final msg = message.trim();
    if (msg.isEmpty) return;
    _commentPins.add(
      ProCommentPin(
        id: 'pin_${DateTime.now().millisecondsSinceEpoch}_${_commentPins.length + 1}',
        targetId: targetId,
        xFrac: 0.45 + ((_commentPins.length % 4) * 0.10),
        yFrac: 0.18 + ((_commentPins.length % 5) * 0.12),
        author: 'Owner Studio',
        message: msg,
      ),
    );
    savePersisted();
    notifyListeners();
  }

  void toggleCommentResolved(String pinId) {
    final idx = _commentPins.indexWhere((p) => p.id == pinId);
    if (idx < 0) return;
    _commentPins[idx] = _commentPins[idx].copyWith(
      resolved: !_commentPins[idx].resolved,
    );
    savePersisted();
    notifyListeners();
  }

  void clearResolvedComments() {
    _commentPins.removeWhere((p) => p.resolved);
    savePersisted();
    notifyListeners();
  }

  /// Framer CMS Live Binder: binds a typed CMS record onto the active card
  /// (`textOverride` + accent tint).
  void bindCmsItemToSelection(ProCmsItem item) {
    final target = _selectedId ?? 'CheckIn';
    final textId = textTargetFor(target);
    _recordUndo();
    _setOverrideDirect(
      textId,
      overrideFor(
        textId,
      ).copyWith(textOverride: item.title, textColorValue: item.accentArgb),
    );
    savePersisted();
    notifyListeners();
  }

  void toggleIsolateBreakpointOverrides() {
    _isolateBreakpointOverrides = !_isolateBreakpointOverrides;
    savePersisted();
    notifyListeners();
  }

  /// Spline State & Event Trigger Matrix: binds an interactive rule and
  /// triggers an immediate live visual response on the target element.
  void setProEventRule(String targetId, String trigger, String action) {
    _recordUndo();
    _eventRules.removeWhere(
      (r) => r.targetId == targetId && r.trigger == trigger,
    );
    _eventRules.add(
      ProEventRule(targetId: targetId, trigger: trigger, action: action),
    );
    final cur = overrideFor(targetId);
    switch (action) {
      case 'Flip3D':
        _setOverrideDirect(
          targetId,
          cur.copyWith(tiltYDeg: 18.0, depthZ: 14.0),
        );
      case 'Spin360':
        _setOverrideDirect(
          targetId,
          cur.copyWith(animType: DebugAnimType.floatY),
        );
      case 'PulseGlow':
        _setOverrideDirect(
          targetId,
          cur.copyWith(textFxStyle: 7, textGlow: true),
        );
      default:
        _setOverrideDirect(
          targetId,
          cur.copyWith(animType: DebugAnimType.springPop),
        );
    }
    savePersisted();
    notifyListeners();
  }

  void setXdAutoAnimateMs(int ms) {
    _xdAutoAnimateMs = ms.clamp(120, 1200);
    savePersisted();
    notifyListeners();
  }

  /// Floating panel chrome (owner b59): every studio panel (inspector +
  /// drawers) can be dragged anywhere on screen and resized from its
  /// corner grip, so editing never hides the component behind the panel.
  /// Geometry is editor chrome, not design state — not persisted.
  Offset _panelOffset = Offset.zero;
  Size? _panelSize;
  double _panelOpacity = 0.34;
  bool _panelMinimized = false;
  bool _panelMaximized = false;
  int _glassSkin = 0; // 0=Frost, 1=Clear, 2=Smoke
  bool _toolBarMinimized = false;
  bool _toolBarMaximized = false;
  Size? _toolBarSize;
  bool _showHudBanner = true;
  double _previewWidth = 0;

  // --- Reference Tracing Overlay ("Onion Skin"), Eyedropper & Smart BG Extract ---
  String? _traceRefImage;
  double _traceRefOpacity = 0.35;
  bool _traceRefVisible = true;
  bool _traceDrawMode = false;
  final List<Offset> _traceFreehandPoints = [];
  bool _eyedropperMode = false;
  int? _lastPickedColor;
  ExtractedGradientPalette? _extractedPalette;
  String? _cachedTraceRgbaSrc;
  ({Uint8List rgba, int width, int height})? _cachedTraceRgba;

  // --- Universal Floating Panel Back/Forward Switcher History ---
  String? _activeDrawerId;
  final List<String> _panelBackStack = [];
  final List<String> _panelForwardStack = [];

  /// Set by the host screen: invoked with a dashboard module name when a
  /// prototype-linked element is tapped in Tap (preview) mode.
  void Function(String module)? onPrototypeNavigate;
  Size? _selectedSize;
  ElementOverride? _copiedStyle;

  double _fontScale = 1.0;
  double _borderWidthDelta = 0.0;
  double _radiusDelta = 0.0;
  double _graphicScale = 1.0;
  double _graphicOffsetX = 0.0;
  double _graphicOffsetY = 0.0;
  double _animSpeed = 1.0;
  double _topStripHeightDelta = 0.0;
  double _paymentHeightDelta = 0.0;
  double _kpiHeightDelta = 0.0;
  double _railWidthDelta = 0.0;
  bool _showBottomPromoBanner = false;
  bool _uiCloudScallop = false;
  bool _uiBoundaryOverflow = true;
  bool _uiSquadBentoKpi = false;
  bool _uiDiagonalMarquee = false;
  bool _uiLimePillCta = false;
  bool _uiTwoToneHeaders = false;
  bool _uiRadialCallouts = false;
  bool _uiPurelyGlass = true;
  bool _uiAdvertiserStage = true;
  bool _uiPurelyFlavorCaps = false;
  bool _uiAuraPearlMode = true;
  bool _uiEmeraldProgressBar = false;
  bool _uiMintLeaves = false;

  /// Owner-set dashboard canvas (Global → Canvas): a solid colour and/or a
  /// full-bleed gallery image. null = the built-in Neon Iron ramp.
  int? _dashboardBgColor;
  int? _dashboardBgGradient;
  int? _dashboardFrameColor;
  String? _dashboardFontFamily;
  String? _activeDesignThemeName;
  String? _dashboardBgImage;
  // One-time migration marker for existing light dashboard specs.
  bool _darkDashboardMigrationDone = false;
  int _designMigrationVersion = 0;

  /// Owner b78: how the background image fills the screen
  /// (0 = cover, 1 = contain, 2 = stretch) and how strong the whole
  /// owner background layer paints over the Neon Iron ramp.
  int _dashboardBgFit = 0;
  double _dashboardBgOpacity = 1.0;
  int _canvasShaderPresetIndex = 0;
  double _canvasShaderOpacity = 0.36;

  // --- Editable Backdrop Waves & Canvas Veil Controls (b265) ---
  bool _backdropWavesVisible = true;
  double _backdropWaveOpacity = 1.0;
  double _backdropVeilOpacity = -1.0; // -1.0 = auto (0.0 over custom bgImg)
  double _backdropWaveHeight = -1.0; // -1.0 = theme default
  double _backdropCurveSwing = 999.0; // 999.0 = theme default

  // --- Movable Canvas Radial Spotlight Engine (stage lighting) ---
  bool _spotlightEnabled = false;
  double _spotlightX = 0.5;
  double _spotlightY = 0.36;
  double _spotlightRadius = 0.65;
  int _spotlightColor = 0xFFB8382A;
  double _spotlightOpacity = 0.52;

  final Map<String, ElementOverride> _overrides = {};

  /// Owner b92: user-packed parent map (Layers mein drag karke row ko
  /// dusre component ke andar pack karne se banta hai). Value '' =
  /// explicit unpack (built-in parent bhi hata deta hai).
  final Map<String, String> _userParents = {};
  Map<String, String> get userParents => Map.unmodifiable(_userParents);

  /// Built-in component hierarchy (widget parents).
  static const _builtinParents = <String, String>{
    'KPIStats:StageBg': 'KPIStats',
    'Attend': 'KPIStats',
    'Workout': 'KPIStats',
    'PayKPI': 'KPIStats',
    'Body': 'KPIStats',
    'CheckIn': 'TopActionRow',
    'Freeze': 'TopActionRow',
  };

  /// Parent component of [id]: user pack > built-in > `:Sub` prefix.
  String? componentParentOf(String id) {
    if (_userParents.containsKey(id)) {
      final v = _userParents[id]!;
      return v.isEmpty ? null : v;
    }
    final builtin = _builtinParents[id];
    if (builtin != null) return builtin;
    final cut = id.indexOf(':');
    if (cut > 0) return id.substring(0, cut);
    return null;
  }

  /// Direct children of [parentId]: registered layers + user-packed
  /// ids (pack kabhi kabhi layer register hone se pehle bhi ho sakta hai).
  List<String> componentChildrenOf(String parentId) {
    final out = <String>[];
    void consider(String e) {
      if (e != parentId &&
          !out.contains(e) &&
          componentParentOf(e) == parentId) {
        out.add(e);
      }
    }

    for (final e in _registeredIds) {
      consider(e);
    }
    for (final e in _userParents.keys) {
      consider(e);
    }
    return out;
  }

  /// Hierarchy depth (0 = top level), cycle-safe.
  int componentDepth(String id) {
    var depth = 0;
    var cur = id;
    final seen = <String>{id};
    while (true) {
      final parent = componentParentOf(cur);
      if (parent == null || seen.contains(parent) || depth >= 5) break;
      seen.add(parent);
      cur = parent;
      depth++;
    }
    return depth;
  }

  /// Owner b92: [childId] ko [parentId] ke andar pack karo (child banao).
  /// Pack ke baad dono ek component ki tarah saath move/resize hote hain.
  void packInto(String childId, String parentId) {
    if (childId == parentId || childId.isEmpty || parentId.isEmpty) return;
    // Cycle guard: parent ki chain mein child kahin ho to reject.
    String? cur = parentId;
    var guard = 0;
    while (cur != null && guard++ < 8) {
      if (cur == childId) return;
      cur = componentParentOf(cur);
    }
    _userParents[childId] = parentId;
    savePersisted();
    notifyListeners();
  }

  /// Owner b92: child ko parent se alag karo (component unpack).
  void unpackFromParent(String childId) {
    final parent = componentParentOf(childId);
    if (parent != null && parent.isNotEmpty) {
      _userParents[childId] = '';
      savePersisted();
      notifyListeners();
    }
  }

  final Map<String, Size> _measuredSizes = {};
  final Map<String, Rect> _measuredRects = {};
  final Map<String, Rect> _shellRects = {};
  final Map<String, Rect> _lockChipRects = {};

  Map<String, Rect> get shellRects => Map.unmodifiable(_shellRects);

  void reportShellRect(String id, Rect? rect) {
    if (rect == null || rect.isEmpty) {
      _shellRects.remove(id);
    } else {
      _shellRects[id] = rect;
    }
  }

  final Map<String, int> _buildOrder = {};
  int _orderSeq = 0;
  final List<String> _registeredIds = [];
  final List<String> _uploadedImages = [];
  final List<String> _knownAssetFolders = [];
  String _selectedAssetFolder = allAssetFoldersKey;

  /// Sentinel for "show every upload folder at once". The root folder is
  /// keyed '' (files directly under uploaded_assets/).
  static const String allAssetFoldersKey = '__all__';

  String get selectedAssetFolder => _selectedAssetFolder;
  bool get showingAllAssetFolders => _selectedAssetFolder == allAssetFoldersKey;

  /// Folder uploads actually land in ('' = root) for the native picker.
  String get uploadTargetFolder =>
      showingAllAssetFolders ? '' : _selectedAssetFolder;
  final List<String> _bundledAssets = [];
  final Set<String> _graphicIds = {};
  final List<String> _undoHistory = [];
  final List<String> _redoHistory = [];
  bool _editTransactionOpen = false;
  DateTime? _lastUndoAt;
  final Map<int, List<String>> _pointerCandidates = {};
  final Map<int, Offset> _pointerPositions = {};
  Offset? _lastTapPosition;
  String? _lastTapTarget;
  final List<String> _lastTapLayers = [];

  List<String> get lastTapLayers => List.unmodifiable(_lastTapLayers);

  bool get enabled => _enabled;
  bool get editMode => _enabled && _editMode;
  bool get showGrid => _showGrid;
  bool get showBounds => _showBounds;
  bool get showAllTags => _showAllTags;
  bool get canvasZoomEnabled => _enabled && _canvasZoomEnabled;
  double get canvasZoomScale => _canvasZoomScale;
  bool get quickTransformDockOpen => _enabled && _quickTransformDockOpen;
  bool get motionPanelOpen => _enabled && _motionPanelOpen;
  bool get menuPanelOpen => _enabled && _menuPanelOpen;
  String? get activeMenuPresetId => _activeMenuPresetId;
  String get menuIndicatorStyle => _menuIndicatorStyle;
  double get menuPillRadius => _menuPillRadius;
  int? get menuPillTop => _menuPillTop;
  int? get menuPillBottom => _menuPillBottom;
  int? get menuPillBorder => _menuPillBorder;
  int? get menuActiveText => _menuActiveText;
  bool get panelExpanded => _panelExpanded;
  bool get simpleCreativeMode => _simpleCreativeMode;

  void toggleSimpleCreativeMode() {
    _simpleCreativeMode = !_simpleCreativeMode;
    if (_simpleCreativeMode) {
      _proToolsPanelOpen = false;
      _codePanelOpen = false;
      _teamPanelOpen = false;
      _featuresPanelOpen = false;
      _pagesPanelOpen = false;
      _shapesPanelOpen = false;
    }
    savePersisted();
    notifyListeners();
  }

  bool get canvaDockOnly => _enabled && _canvaDockOnly;

  void toggleCanvaDockOnly() {
    if (!_enabled) _enabled = true;
    _canvaDockOnly = !_canvaDockOnly;
    if (_canvaDockOnly) {
      _panelExpanded = false;
    }
    notifyListeners();
  }

  bool get focusedToolTrayOpen => _enabled && _focusedToolTrayOpen;

  void toggleFocusedToolTray() {
    if (!_enabled) _enabled = true;
    _focusedToolTrayOpen = !_focusedToolTrayOpen;
    if (_focusedToolTrayOpen) {
      // Focused tray intentionally coexists with the Canva rail drawer (the
      // drawer shrinks above it), but must not stack over other panels.
      _closeOtherDrawers(keepHistory: true, keepCanvaRail: true);
      _focusedToolTrayOpen = true;
    }
    notifyListeners();
  }

  bool get assetsTrayOpen => _enabled && _assetsTrayOpen;
  bool get layersPanelOpen => _enabled && _layersPanelOpen;
  bool get positionPanelOpen => _enabled && _positionPanelOpen;
  int get canvaRailIndex => _enabled ? _canvaRailIndex : -1;
  bool get canvaRailCollapsed => _canvaRailCollapsed;
  bool get canvaResizeOpen => _enabled && _canvaResizeOpen;
  bool get outOfFrameGhostPreview => _outOfFrameGhostPreview;
  double? get uploadProgress => _uploadProgress;
  String? get uploadStatusText => _uploadStatusText;
  bool get shapesPanelOpen => _enabled && _shapesPanelOpen;
  bool get refKitsPanelOpen => _enabled && _refKitsPanelOpen;
  int get selectedRefKitIndex => _selectedRefKitIndex.clamp(0, 8);
  int get refKitsInitialSection => _refKitsInitialSection;
  int get selectedBoard51Index => _selectedBoard51Index;
  List<StudioShape> get shapes => List.unmodifiable(_shapes);
  List<String> get boardSpawnedShapeIds =>
      List.unmodifiable(_boardSpawnedShapeIds);
  String? get selectedId => _enabled ? _selectedId : null;
  String? get selectedLayerId => _selectedLayerId;
  bool get assetsAddAsLayer => _assetsAddAsLayer;
  bool get assetsNewLayerAbove => _assetsNewLayerAbove;
  bool get multiMode => _enabled && _multiMode;
  bool get pagesPanelOpen => _enabled && _pagesPanelOpen;
  List<String> get pageNames => _pages.keys.toList()..sort();
  double get previewWidth => _previewWidth;
  Offset get panelOffset => _panelOffset;
  Size? get panelSize => _panelSize;
  double get panelOpacity => _panelOpacity;
  bool get panelMinimized => _panelMinimized;
  bool get panelMaximized => _panelMaximized;
  int get glassSkin => _glassSkin;
  bool get toolBarMinimized => _toolBarMinimized;
  bool get toolBarMaximized => _toolBarMaximized;
  bool get toolBarPeek => _toolBarPeek;
  bool get topBarMinimized => _topBarMinimized;
  int get mutationSeq => _mutationSeq;
  Size? get toolBarSize => _toolBarSize;
  bool get showHudBanner => _showHudBanner;

  String? get traceRefImage => _traceRefImage;
  double get traceRefOpacity => _traceRefOpacity;
  bool get traceRefVisible => _traceRefVisible;
  bool get traceDrawMode => _traceDrawMode;
  List<Offset> get traceFreehandPoints =>
      List.unmodifiable(_traceFreehandPoints);
  bool get eyedropperMode => _eyedropperMode;
  int? get lastPickedColor => _lastPickedColor;
  ExtractedGradientPalette? get extractedPalette => _extractedPalette;
  bool get canNavigatePanelBack => _panelBackStack.isNotEmpty;
  bool get canNavigatePanelForward => _panelForwardStack.isNotEmpty;

  void _recordDrawerOpen(String drawerId) {
    if (_activeDrawerId != null && _activeDrawerId != drawerId) {
      _panelBackStack.add(_activeDrawerId!);
      if (_panelBackStack.length > 16) _panelBackStack.removeAt(0);
      _panelForwardStack.clear();
    }
    _activeDrawerId = drawerId;
  }

  void _openDrawerById(String drawerId, {bool recordHistory = false}) {
    _closeOtherDrawers(keepHistory: true);
    if (recordHistory) _recordDrawerOpen(drawerId);
    _activeDrawerId = drawerId;
    switch (drawerId) {
      case 'inspector':
        _panelExpanded = true;
      case 'assets':
        _assetsTrayOpen = true;
      case 'layers':
        _layersPanelOpen = true;
      case 'position':
        _positionPanelOpen = true;
      case 'motion':
        _motionPanelOpen = true;
      case 'shapes':
        _shapesPanelOpen = true;
      case 'menus':
        _menuPanelOpen = true;
      case 'pages':
        _pagesPanelOpen = true;
      case 'features':
        _featuresPanelOpen = true;
      case 'pro':
        _proToolsPanelOpen = true;
      case 'code':
        _codePanelOpen = true;
      case 'ai':
        _aiPanelOpen = true;
      case 'pinterest':
        _pinterestPanelOpen = true;
      case 'team':
        _teamPanelOpen = true;
      case 'themes':
        _quickThemeTrayOpen = true;
      case 'ref_kits':
        _refKitsPanelOpen = true;
    }
    notifyListeners();
  }

  void navigatePanelBack() {
    if (_panelBackStack.isEmpty) return;
    if (_activeDrawerId != null) {
      _panelForwardStack.add(_activeDrawerId!);
    }
    final prev = _panelBackStack.removeLast();
    _openDrawerById(prev);
  }

  void navigatePanelForward() {
    if (_panelForwardStack.isEmpty) return;
    if (_activeDrawerId != null) {
      _panelBackStack.add(_activeDrawerId!);
    }
    final next = _panelForwardStack.removeLast();
    _openDrawerById(next);
  }

  void setTraceRefImage(String? src) {
    if (_traceRefImage == src) return;
    _traceRefImage = src;
    _traceRefVisible = src != null && src.isNotEmpty;
    if (src != null && src.isNotEmpty) {
      EcosystemEventBus.instance.publish(
        EcosystemEventType.imageSelected,
        source: 'trace_ref',
        targetId: src,
        summary: 'Attached reference image',
      );
    }
    if (_cachedTraceRgbaSrc != src) {
      _cachedTraceRgbaSrc = null;
      _cachedTraceRgba = null;
    }
    notifyListeners();
  }

  void setTraceRefOpacity(double opacity) {
    final next = opacity.clamp(0.05, 0.95);
    if ((_traceRefOpacity - next).abs() < 0.005) return;
    _traceRefOpacity = next;
    notifyListeners();
  }

  void toggleTraceRefVisible() {
    _traceRefVisible = !_traceRefVisible;
    notifyListeners();
  }

  void setTraceRefVisible(bool visible) {
    if (_traceRefVisible == visible) return;
    _traceRefVisible = visible;
    notifyListeners();
  }

  void clearTraceRef() {
    _traceRefImage = null;
    _traceDrawMode = false;
    _traceFreehandPoints.clear();
    _cachedTraceRgbaSrc = null;
    _cachedTraceRgba = null;
    notifyListeners();
  }

  void toggleTraceDrawMode() {
    _traceDrawMode = !_traceDrawMode;
    if (_traceDrawMode) {
      _penDrawMode = false;
      _eyedropperMode = false;
    }
    notifyListeners();
  }

  void beginFreehandTrace(Offset globalPos) {
    _traceFreehandPoints
      ..clear()
      ..add(globalPos);
    notifyListeners();
  }

  void updateFreehandTrace(Offset globalPos) {
    if (_traceFreehandPoints.isEmpty ||
        (_traceFreehandPoints.last - globalPos).distance > 3.5) {
      _traceFreehandPoints.add(globalPos);
      notifyListeners();
    }
  }

  StudioShape? endFreehandTrace() {
    if (_traceFreehandPoints.length < 2) {
      _traceFreehandPoints.clear();
      notifyListeners();
      return null;
    }
    final pts = List<Offset>.from(_traceFreehandPoints);
    _traceFreehandPoints.clear();
    return addFreehandTraceShape(pts);
  }

  /// Converts traced canvas points into an editable smooth vector [StudioShapeKind.pen] layer.
  StudioShape addFreehandTraceShape(List<Offset> canvasPoints) {
    var minX = canvasPoints.first.dx;
    var maxX = minX;
    var minY = canvasPoints.first.dy;
    var maxY = minY;
    for (final p in canvasPoints) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
    const pad = 6.0;
    final boxX = (minX - pad).clamp(0.0, 2000.0);
    final boxY = (minY - pad).clamp(0.0, 2000.0);
    final w = math.max(24.0, (maxX - minX) + pad * 2);
    final h = math.max(24.0, (maxY - minY) + pad * 2);
    // Downsample up to 16 evenly spaced anchor points so Bezier handles stay clean.
    final step = math.max(1, (canvasPoints.length / 15).ceil());
    final sampled = <Offset>[];
    for (var i = 0; i < canvasPoints.length; i += step) {
      final p = canvasPoints[i];
      sampled.add(
        Offset(
          ((p.dx - boxX) / w).clamp(0.0, 1.0),
          ((p.dy - boxY) / h).clamp(0.0, 1.0),
        ),
      );
    }
    final last = canvasPoints.last;
    final lastNorm = Offset(
      ((last.dx - boxX) / w).clamp(0.0, 1.0),
      ((last.dy - boxY) / h).clamp(0.0, 1.0),
    );
    if (sampled.isEmpty || (sampled.last - lastNorm).distance > 0.02) {
      sampled.add(lastNorm);
    }
    final created = addShape(StudioShapeKind.pen);
    final color = _lastPickedColor ?? 0xFF38BDF8;
    final updated = created.copyWith(
      x: boxX,
      y: boxY,
      width: w,
      height: h,
      points: sampled.take(16).toList(),
      penClosed: false,
      penSmooth: true,
      fillValue: 0x00000000,
      strokeValue: color,
      strokeWidth: 2.8,
    );
    _selectedId = updated.id;
    updateShape(updated);
    return updated;
  }

  void toggleEyedropperMode() {
    _eyedropperMode = !_eyedropperMode;
    if (_eyedropperMode) {
      _traceDrawMode = false;
      _penDrawMode = false;
    }
    notifyListeners();
  }

  void setLastPickedColor(int argb, {bool applyToSelected = false}) {
    _lastPickedColor = argb;
    if (applyToSelected && _selectedId != null) {
      final id = _selectedId!;
      if (id == canvasBgId) {
        setDashboardBgColor(argb);
      } else {
        final s = shapeById(id);
        if (s != null) {
          updateShape(s.copyWith(fillValue: argb));
        } else {
          final ov = overrideFor(id);
          updateElement(id, ov.copyWith(bgColorValue: argb));
        }
      }
    }
    notifyListeners();
  }

  Future<int?> sampleColorAtCanvas(Offset globalPos) async {
    final src = _traceRefImage ?? _dashboardBgImage;
    if (src == null || src.isEmpty) return null;
    if (_cachedTraceRgbaSrc != src || _cachedTraceRgba == null) {
      final loaded = await loadImageSourceRgba(src);
      if (loaded == null) return null;
      _cachedTraceRgbaSrc = src;
      _cachedTraceRgba = loaded;
    }
    final buf = _cachedTraceRgba!;
    final vw = math.max(1.0, _viewport.width);
    final vh = math.max(1.0, _viewport.height);
    final px = ((globalPos.dx / vw) * buf.width).floor();
    final py = ((globalPos.dy / vh) * buf.height).floor();
    final argb = StudioBitmapEngine.samplePixelArgb(
      buf.rgba,
      buf.width,
      buf.height,
      px,
      py,
    );
    _lastPickedColor = argb;
    _eyedropperMode = false;
    notifyListeners();
    return argb;
  }

  void setExtractedPalette(ExtractedGradientPalette palette) {
    _extractedPalette = palette;
    if (palette.swatches.isNotEmpty) {
      _lastPickedColor = palette.swatches.first;
    }
    notifyListeners();
  }

  Future<ExtractedGradientPalette?> extractPaletteFromSource(
    String source,
  ) async {
    final decoded = await loadImageSourceRgba(source);
    if (decoded == null) return null;
    final palette = StudioBitmapEngine.extractGradientPalette(
      decoded.rgba,
      decoded.width,
      decoded.height,
    );
    setExtractedPalette(palette);
    return palette;
  }

  void applyGradientToCanvas(
    int topColor,
    int bottomColor, [
    List<int>? stops,
  ]) {
    _recordUndo();
    _dashboardBgColor = topColor;
    _dashboardBgGradient = bottomColor;
    if (stops != null && stops.length >= 2) {
      _extractedPalette = ExtractedGradientPalette(
        topColor: topColor,
        midColor: stops.length >= 3 ? stops[1] : topColor,
        bottomColor: bottomColor,
        leftColor: topColor,
        rightColor: bottomColor,
        corners: [topColor, topColor, bottomColor, bottomColor],
        stops: stops,
        swatches: _extractedPalette?.swatches ?? stops,
      );
    }
    savePersisted();
    notifyListeners();
  }

  void applyExtractedGradientToSelected() {
    final p = _extractedPalette;
    if (p == null) return;
    final id = _selectedId;
    if (id == null || id == canvasBgId) {
      applyGradientToCanvas(p.topColor, p.bottomColor, p.stops);
      return;
    }
    final shape = shapeById(id);
    if (shape != null) {
      updateShape(
        shape.copyWith(
          fillValue: p.topColor,
          fillMidValue: p.midColor,
          fillGradientValue: p.bottomColor,
        ),
      );
      return;
    }
    final ov = overrideFor(id);
    updateElement(
      id,
      ov.copyWith(bgColorValue: p.topColor, bgGradientValue: p.bottomColor),
    );
  }

  /// Drops an asset dragged from the Assets tray onto whatever editable
  /// component sits at [globalPos] (works even while edit-mode barrier is on).
  String dropAssetAtPosition(Offset globalPos, String sourcePath) {
    final resolved = _resolveChain(globalPos);
    if (resolved.editable.isEmpty) {
      setDashboardBgImagePath(sourcePath);
      return canvasBgId;
    }
    final target = resolved.editable.lastWhere(
      (id) => !id.endsWith(':Wave') && id != 'KPIStats',
      orElse: () => resolved.editable.first,
    );
    if (_assetsAddAsLayer) {
      addImageLayer(target, sourcePath, aboveContent: _assetsNewLayerAbove);
    } else if (isContainerTarget(target)) {
      applyBgImageToElement(target, sourcePath);
    } else {
      applyImageToElement(target, sourcePath);
    }
    selectElement(target, openPanel: !_keepAssetsDrawerOpen);
    return target;
  }

  void setPanelOpacity(double v) {
    final next = v.clamp(0.10, 0.92);
    if ((_panelOpacity - next).abs() < 0.005) return;
    _panelOpacity = next;
    savePersisted();
    notifyListeners();
  }

  void cyclePanelOpacity() {
    if (_panelOpacity > 0.55) {
      _panelOpacity = 0.14;
    } else if (_panelOpacity > 0.26) {
      _panelOpacity = 0.68;
    } else {
      _panelOpacity = 0.34;
    }
    savePersisted();
    notifyListeners();
  }

  void cycleGlassSkin() {
    _glassSkin = (_glassSkin + 1) % 3;
    notifyListeners();
  }

  void togglePanelMinimized() {
    _panelMinimized = !_panelMinimized;
    if (_panelMinimized) _panelMaximized = false;
    notifyListeners();
  }

  void togglePanelMaximized() {
    _panelMaximized = !_panelMaximized;
    if (_panelMaximized) _panelMinimized = false;
    notifyListeners();
  }

  void toggleToolBarMinimized() {
    _toolBarMinimized = !_toolBarMinimized;
    if (_toolBarMinimized) _toolBarMaximized = false;
    notifyListeners();
  }

  void toggleToolBarMaximized() {
    _toolBarMaximized = !_toolBarMaximized;
    if (_toolBarMaximized) _toolBarMinimized = false;
    notifyListeners();
  }

  void resizeToolBarBy(Offset delta) {
    final cur =
        _toolBarSize ?? Size((_viewport.width - 16).clamp(160.0, 760.0), 110.0);
    _toolBarSize = Size(
      (cur.width + delta.dx).clamp(104.0, 960.0),
      (cur.height + delta.dy).clamp(46.0, 520.0),
    );
    notifyListeners();
  }

  void resetToolBarGeometry() {
    _toolBarOffset = Offset.zero;
    _toolBarSize = null;
    _toolBarMaximized = false;
    _toolBarMinimized = false;
    notifyListeners();
  }

  double _studioScrollPreviewPx = 0.0;
  double get studioScrollPreviewPx => _studioScrollPreviewPx;

  void setStudioScrollPreviewPx(double px) {
    final clamped = px.clamp(0.0, 400.0);
    if ((clamped - _studioScrollPreviewPx).abs() < 0.1) return;
    _studioScrollPreviewPx = clamped;
    notifyListeners();
  }

  void toggleHudBanner() {
    _showHudBanner = !_showHudBanner;
    notifyListeners();
  }

  void closeActivePanel() {
    _closeOtherDrawers();
    _panelMinimized = false;
    _panelMaximized = false;
    notifyListeners();
  }

  void movePanelBy(Offset delta) {
    final maxDx = _viewport.width > 120 ? _viewport.width : 500.0;
    final maxDy = _viewport.height > 120 ? _viewport.height : 900.0;
    _panelOffset = Offset(
      (_panelOffset.dx + delta.dx).clamp(-maxDx, maxDx),
      (_panelOffset.dy + delta.dy).clamp(-maxDy, maxDy),
    );
    notifyListeners();
  }

  void resizePanelBy(Offset delta) {
    final cur =
        _panelSize ?? Size((_viewport.width - 16).clamp(240.0, 900.0), 325);
    _panelSize = Size(
      (cur.width + delta.dx).clamp(136.0, 1200.0),
      (cur.height + delta.dy).clamp(84.0, 1100.0),
    );
    notifyListeners();
  }

  void resetPanelGeometry() {
    if (_panelOffset == Offset.zero && _panelSize == null) return;
    _panelOffset = Offset.zero;
    _panelSize = null;
    notifyListeners();
  }

  void togglePagesPanel() {
    _pagesPanelOpen = !_pagesPanelOpen;
    if (_pagesPanelOpen) {
      // Single floating panel at a time (owner b61): drawers/inspector
      // share one shell position, so opening one closes the rest
      // instead of stacking overlapping panels.
      _closeOtherDrawers(keepHistory: true);
      _recordDrawerOpen('pages');
      _pagesPanelOpen = true;
    }
    notifyListeners();
  }

  /// Cycles the breakpoint preview width: auto -> 320 -> 360 -> 390 -> auto.
  void cyclePreviewWidth() {
    _previewWidth = switch (_previewWidth) {
      0 => 320,
      320 => 360,
      360 => 390,
      _ => 0,
    };
    notifyListeners();
  }

  /// Sets an explicit responsive viewport preview width (`0` = auto).
  void setPreviewWidth(double width) {
    final next = width <= 0 ? 0.0 : width.clamp(280.0, 1280.0);
    if ((_previewWidth - next).abs() < 0.5) return;
    _previewWidth = next;
    notifyListeners();
  }

  bool get wireframeMode => _wireframeMode;
  int get studioDeviceProfile => _studioDeviceProfile;
  String get lastStitchSummary => _lastStitchSummary;

  void toggleWireframeMode() {
    _wireframeMode = !_wireframeMode;
    savePersisted();
    notifyListeners();
  }

  double _widthForDeviceProfile(int profile) => switch (profile) {
    1 => 680.0,
    2 => 960.0,
    3 => 1280.0,
    _ => 0.0,
  };

  /// Switches Pro Studio responsive profile across Phone (`0`), Tablet Split (`1`),
  /// Laptop 3-Pane (`2`), and Android TV 10-Foot D-Pad (`3`).
  void setStudioDeviceProfile(int profile) {
    final clamped = profile.clamp(0, 3);
    _studioDeviceProfile = clamped;
    _previewWidth = _widthForDeviceProfile(clamped);
    savePersisted();
    notifyListeners();
  }

  /// Returns measured sibling bounding boxes (excluding container shells and [id])
  /// for Figma dynamic redline distance measurements.
  List<Rect> redlineSiblingRects(String id) {
    final out = <Rect>[];
    for (final entry in _measuredRects.entries) {
      if (entry.key == id ||
          entry.key == 'Workspace' ||
          entry.key == 'Rail' ||
          entry.key == 'PassFrame') {
        continue;
      }
      out.add(entry.value);
    }
    return out;
  }

  /// Generates clean Flutter Dart or Kotlin Jetpack Compose snippet for [id].
  String generateComponentCode(String id, {bool compose = false}) =>
      generateStudioComponentCode(
        id,
        overrideFor(id),
        sizeFor(id),
        compose: compose,
      );

  /// Adobe XD Repeat Grid generator: spawns an evenly spaced [cols] × [rows]
  /// grid of styled cards populated with labels from [itemsCsv].
  List<StudioShape> createRepeatGrid({
    int cols = 2,
    int rows = 2,
    double gap = 10.0,
    String itemsCsv = 'Cardio,Strength,HIIT,Yoga,Recovery,Mobility',
  }) {
    _recordUndo();
    final safeCols = cols.clamp(1, 3);
    final safeRows = rows.clamp(1, 3);
    final labels = itemsCsv
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    const cellW = 102.0;
    const cellH = 48.0;
    final totalW = safeCols * cellW + (safeCols - 1) * gap;
    final startX = ((_viewport.width - totalW) / 2).clamp(10.0, 420.0);
    final startY = (_viewport.height * 0.30).clamp(72.0, 620.0);
    const palette = [0xFF0EA5E9, 0xFF8B5CF6, 0xFF10B981, 0xFFF59E0B];

    final created = <StudioShape>[];
    var idx = 0;
    for (var r = 0; r < safeRows; r++) {
      for (var c = 0; c < safeCols; c++) {
        final id = 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect)}';
        final label = labels.isNotEmpty
            ? labels[idx % labels.length]
            : 'Item ${idx + 1}';
        final shape = StudioShape(
          id: id,
          kind: StudioShapeKind.rect,
          x: startX + c * (cellW + gap),
          y: startY + r * (cellH + gap),
          width: cellW,
          height: cellH,
          fillValue: palette[idx % palette.length],
          fillGradientValue: 0xFF0F172A,
          text: label,
          fontSize: 12.5,
          glass: true,
        );
        _shapes.add(shape);
        registerElement(id);
        created.add(shape);
        idx++;
      }
    }
    if (created.isNotEmpty) _selectedId = created.last.id;
    savePersisted();
    notifyListeners();
    return created;
  }

  /// Adobe XD Batch Data Binding: populates Repeat Grid shape cells with
  /// distinct domain labels from [itemsCsv] (creating a 2x2 grid if none exist).
  int bindRepeatGridBatchData(String itemsCsv) {
    final labels = itemsCsv
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (labels.isEmpty) return 0;
    final targets = _shapes
        .where((s) => s.kind == StudioShapeKind.rect)
        .toList();
    if (targets.isEmpty) {
      final spawned = createRepeatGrid(cols: 2, rows: 2, itemsCsv: itemsCsv);
      return spawned.length;
    }
    _recordUndo();
    var count = 0;
    for (var i = 0; i < targets.length; i++) {
      final shape = targets[i];
      final nextLabel = labels[i % labels.length];
      final idx = _shapes.indexWhere((s) => s.id == shape.id);
      if (idx >= 0) {
        _shapes[idx] = shape.copyWith(text: nextLabel);
        _setOverrideDirect(
          '${shape.id}:Text',
          overrideFor('${shape.id}:Text').copyWith(textOverride: nextLabel),
        );
        count++;
      }
    }
    savePersisted();
    notifyListeners();
    return count;
  }

  /// Google Stitch Multi-Section Composer: generates coordinated header +
  /// bento/analytics cards for multi-section layouts on canvas.
  int applyStitchMultiSection(String template) {
    _recordUndo(force: true);
    if (template == 'Clear Stitch') {
      _shapes.removeWhere((s) => s.text.startsWith('Stitch:'));
      _lastStitchSummary = 'Cleared Stitch generated sections';
      savePersisted();
      notifyListeners();
      return 0;
    }
    final spec = switch (template) {
      'Coaching Plans' => [
        ('Personal PT', '₹2,499/mo', 0xFF7C3AED),
        ('Strength Pro', '₹1,499/mo', 0xFF0EA5E9),
        ('Hypertrophy', '12 Weeks', 0xFF10B981),
      ],
      'Split Analytics' => [
        ('VO2 Max · 54', '+8% Week', 0xFF0284C7),
        ('PR Deadlift', '185 kg', 0xFFF59E0B),
        ('Recovery', '92% Ready', 0xFF22C55E),
      ],
      _ => [
        ('Hero Focus', 'Streak 22d', 0xFF8B5CF6),
        ('Macros', '165g Protein', 0xFF10B981),
        ('Coach Sync', 'Live 6:30 PM', 0xFF38BDF8),
      ],
    };
    final w = (_viewport.width - 32).clamp(240.0, 420.0);
    final cols = spec.length;
    final cellW = ((w - (cols - 1) * 8.0) / cols).clamp(76.0, 140.0);
    var created = 0;
    for (var i = 0; i < cols; i++) {
      final id = 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect)}';
      final item = spec[i];
      final shape = StudioShape(
        id: id,
        kind: StudioShapeKind.rect,
        x: 16.0 + i * (cellW + 8.0),
        y: 248.0,
        width: cellW,
        height: 54.0,
        fillValue: item.$3,
        fillGradientValue: 0xFF0F172A,
        text: 'Stitch: ${item.$1}\n${item.$2}',
        fontSize: 10.5,
        glass: true,
      );
      _shapes.add(shape);
      registerElement(id);
      registerElement('$id:Text');
      created++;
    }
    _lastStitchSummary = 'Stitch Multi-Section: $template ($created modules)';
    savePersisted();
    notifyListeners();
    return created;
  }

  /// Google Stitch offline Prompt-to-UI composer: translates user prompt
  /// keywords into coordinated themes, 3D depth, wireframe, and device profiles.
  StitchPromptPlan applyStitchPrompt(String prompt) {
    _recordUndo(force: true);
    final plan = parseStitchPrompt(prompt);
    final theme = kAllBuiltinDesignThemes.firstWhere(
      (t) => t.name == plan.themeName,
      orElse: () => kAllBuiltinDesignThemes.first,
    );
    applyDesignTheme(theme);
    _wireframeMode = plan.enableWireframe;
    if (plan.deviceProfile != null) {
      _studioDeviceProfile = plan.deviceProfile!;
      _previewWidth = _widthForDeviceProfile(plan.deviceProfile!);
    }
    if (plan.enable3D) {
      apply3DPreset(const [
        'AttendKPI',
        'WorkoutKPI',
        'PaymentKPI',
        'BodyKPI',
      ], '3D Card');
    }
    if (plan.compactSpacing) {
      _radiusDelta = -2.0;
    }
    _lastStitchSummary = plan.summary;
    savePersisted();
    notifyListeners();
    return plan;
  }

  /// Stage 4 Visual Prototype Flow Inspector: returns all components with active `tapModule` routes.
  List<MapEntry<String, String>> get prototypeFlows {
    final out = <MapEntry<String, String>>[];
    for (final entry in _overrides.entries) {
      final link = entry.value.tapModule;
      if (link != null && link.isNotEmpty) {
        out.add(MapEntry(entry.key, link));
      }
    }
    out.sort((a, b) => a.key.compareTo(b.key));
    return out;
  }

  /// Stage 4 1-Tap Master Component Peer Sync: propagates visual styling,
  /// corner radii, blends, motion curves, 3D tilt, and frost across sibling components.
  List<String> syncStyleToPeerGroup(String sourceId) {
    const kpiPeers = ['AttendKPI', 'WorkoutKPI', 'PaymentKPI', 'BodyKPI'];
    const stripPeers = ['CheckIn', 'Freeze'];
    List<String> peers;
    if (kpiPeers.contains(sourceId)) {
      peers = kpiPeers;
    } else if (stripPeers.contains(sourceId)) {
      peers = stripPeers;
    } else if (sourceId.contains(':')) {
      final colonIdx = sourceId.indexOf(':');
      final prefix = sourceId.substring(0, colonIdx);
      final suffix = sourceId.substring(colonIdx);
      if (kpiPeers.contains(prefix)) {
        peers = [for (final k in kpiPeers) '$k$suffix'];
      } else if (stripPeers.contains(prefix)) {
        peers = [for (final s in stripPeers) '$s$suffix'];
      } else {
        peers = [sourceId];
      }
    } else {
      peers = [sourceId];
    }
    final srcOv = overrideFor(sourceId);
    _recordUndo();
    for (final p in peers) {
      if (p == sourceId) continue;
      _setOverrideDirect(p, overrideFor(p).applyStyleFrom(srcOv));
    }
    savePersisted();
    notifyListeners();
    return peers;
  }

  /// Stage 4 WCAG 2.1 contrast check `(fg, bg)` & ratio for [id].
  double contrastRatioForElement(String id) {
    final ov = overrideFor(id);
    final theme = effectiveDesignTheme;
    final baseBg = Color(theme.cardSurfaceTop);
    final bg = ov.bgColorValue != null
        ? Color.alphaBlend(Color(ov.bgColorValue!), baseBg)
        : baseBg;
    final fg = ov.textColorValue != null
        ? Color(ov.textColorValue!)
        : (bg.computeLuminance() > 0.48
              ? const Color(0xFF0F172A)
              : Colors.white);
    return studioContrastRatio(fg, bg);
  }

  /// Automatically sets high-contrast foreground text (`#0F172A` or `#FFFFFF`) on [id].
  void autoFixWcagContrast(String id) {
    final ov = overrideFor(id);
    final theme = effectiveDesignTheme;
    final bg = ov.bgColorValue != null
        ? Color(ov.bgColorValue!)
        : Color(theme.cardSurfaceTop);
    final best = studioBestContrastInk(bg);
    updateElement(id, ov.copyWith(textColorValue: best.toARGB32()));
  }

  /// Fixes all low-contrast visible text elements on canvas in one undoable batch.
  int autoFixAllWcagContrast() {
    _recordUndo();
    var fixed = 0;
    final theme = effectiveDesignTheme;
    for (final id in registeredIds) {
      final ov = overrideFor(id);
      if (ov.hidden || targetKindFor(id) != 'text') continue;
      if (contrastRatioForElement(id) < 4.5) {
        final bg = ov.bgColorValue != null
            ? Color(ov.bgColorValue!)
            : Color(theme.cardSurfaceTop);
        final best = studioBestContrastInk(bg);
        _setOverrideDirect(id, ov.copyWith(textColorValue: best.toARGB32()));
        fixed++;
      }
    }
    if (fixed > 0) {
      savePersisted();
      notifyListeners();
    }
    return fixed;
  }

  /// Saves the current spec as a named page (branch).
  void savePage(String name) {
    final key = name.trim();
    if (key.isEmpty) return;
    _pages[key] = exportJson();
    savePersisted();
    notifyListeners();
  }

  /// Loads a saved page spec (current pages collection is kept).
  bool loadPage(String name) {
    final raw = _pages[name];
    if (raw == null) return false;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _applySpecMap(decoded, restorePages: false);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  void deletePage(String name) {
    if (_pages.remove(name) != null) {
      savePersisted();
      notifyListeners();
    }
  }

  /// Duplicates a saved checkpoint under a unique copy name.
  String? duplicatePage(String name) {
    final raw = _pages[name];
    if (raw == null) return null;
    var candidate = '$name copy';
    var n = 2;
    while (_pages.containsKey(candidate)) {
      candidate = '$name copy $n';
      n++;
    }
    _pages[candidate] = raw;
    savePersisted();
    notifyListeners();
    return candidate;
  }

  /// Computes a compact diff badge between the live workspace and [name].
  String diffPageSummary(String name) {
    final raw = _pages[name];
    if (raw == null) return '';
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final savedEls =
          (decoded['elements'] as Map<String, dynamic>?) ?? const {};
      final savedShapes = (decoded['shapes'] as List?)?.length ?? 0;
      var changed = 0;
      final allKeys = <String>{..._overrides.keys, ...savedEls.keys};
      for (final k in allKeys) {
        final curJson = jsonEncode(overrideFor(k).toJson());
        final oldJson = jsonEncode(savedEls[k] ?? const <String, dynamic>{});
        if (curJson != oldJson) changed++;
      }
      return '$changedΔ · $savedShapes sh';
    } catch (_) {
      return '';
    }
  }

  /// Imports a portable `DESIGN_IR` / `BADGYM_STUDIO_SPEC` JSON snapshot cleanly.
  /// Owner b180: design file (Markdown) import — extracts the fenced JSON
  /// block so the exported BADGYM_DESIGN_DECISIONS.md can be pasted back.
  bool importDesignDecisions(String raw) {
    final fence = raw.indexOf('```json');
    if (fence < 0) return importSpecJson(raw);
    final start = raw.indexOf('\n', fence);
    final end = start < 0 ? -1 : raw.indexOf('```', start);
    if (start < 0 || end < 0) return false;
    return importSpecJson(raw.substring(start + 1, end).trim());
  }

  bool importSpecJson(String rawJson, {bool restorePages = true}) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return false;
      final restoredJson = _restoreEmbeddedAssetsInMap(decoded);
      _recordUndo(force: true);
      _applySpecMap(restoredJson, restorePages: restorePages);
      savePersisted();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Packs active custom uploaded images (`<= 380 KB` each, up to `1.1 MB` total)
  /// as base64 inside `'embeddedAssets'` so live sync transfers uploaded
  /// backgrounds & cards automatically across devices without GitHub rebuilds.
  Future<String> exportLiveSyncPackageJson() async {
    final baseJson = exportJson();
    final map = jsonDecode(baseJson) as Map<String, dynamic>;
    final mappings = collectActiveAssetMappings();
    final embedded = <String, String>{};
    var totalBytes = 0;
    for (final item in mappings) {
      final src = item['srcPath'] ?? '';
      if (src.isEmpty) continue;
      try {
        final f = File(src);
        if (!await f.exists()) continue;
        final len = await f.length();
        if (len <= 0 || len > 390000 || totalBytes + len > 1150000) continue;
        final bytes = await f.readAsBytes();
        embedded[src] = base64Encode(bytes);
        totalBytes += bytes.length;
      } catch (_) {}
    }
    if (embedded.isNotEmpty) {
      map['embeddedAssets'] = embedded;
    }
    return jsonEncode(map);
  }

  Directory? _cachedFleetSyncDir;

  Future<void> warmFleetSyncDirectory() async {
    if (_cachedFleetSyncDir != null || _isFlutterTestEnv) return;
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/fleet_synced');
      if (!await dir.exists()) await dir.create(recursive: true);
      _cachedFleetSyncDir = dir;
    } catch (_) {}
  }

  Map<String, dynamic> _restoreEmbeddedAssetsInMap(
    Map<String, dynamic> decoded,
  ) {
    final rawEmb = decoded['embeddedAssets'];
    if (rawEmb is! Map || rawEmb.isEmpty) return decoded;
    final dir =
        _cachedFleetSyncDir ??
        Directory('${Directory.systemTemp.path}/badgym_fleet_synced');
    try {
      if (!dir.existsSync()) dir.createSync(recursive: true);
      var serialized = jsonEncode(decoded);
      for (final entry in rawEmb.entries) {
        final oldPath = entry.key.toString();
        final b64 = entry.value?.toString() ?? '';
        if (oldPath.isEmpty || b64.isEmpty) continue;
        final safeName = oldPath
            .split('/')
            .last
            .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
        if (safeName.isEmpty) continue;
        final outFile = File('${dir.path}/$safeName');
        final bytes = base64Decode(b64);
        if (!outFile.existsSync() || outFile.lengthSync() != bytes.length) {
          outFile.writeAsBytesSync(bytes, flush: true);
        }
        serialized = serialized.replaceAll(
          jsonEncode(oldPath),
          jsonEncode(outFile.path),
        );
        if (!_uploadedImages.contains(outFile.path)) {
          _uploadedImages.add(outFile.path);
        }
      }
      final next = jsonDecode(serialized) as Map<String, dynamic>;
      next.remove('embeddedAssets');
      return next;
    } catch (_) {
      return decoded;
    }
  }

  /// Starts a fresh page: resets all design edits but keeps saved pages.
  void newBlankPage() => resetAll();
  List<String> get multiSelectedIds =>
      List.unmodifiable(_multiSelected.toList());
  bool isMultiSelected(String id) => _multiSelected.contains(id);

  // --- Named design-token sets (b57) ---

  List<StudioTokenSet> get tokenSets =>
      List.unmodifiable([...kBuiltinTokenSets, ..._customTokenSets]);

  List<StudioTokenSet> get customTokenSets =>
      List.unmodifiable(_customTokenSets);

  String get activeTokenSetName => _activeTokenSetName;

  StudioTokenSet get activeTokenSet {
    for (final set in tokenSets) {
      if (set.name == _activeTokenSetName) return set;
    }
    return kBuiltinTokenSets.first;
  }

  bool get activeTokenSetIsCustom =>
      _customTokenSets.any((set) => set.name == _activeTokenSetName);

  /// The palette every studio colour picker offers right now.
  List<int> get activePalette => activeTokenSet.colors;

  void applyTokenSet(String name) {
    if (!tokenSets.any((set) => set.name == name)) return;
    if (_activeTokenSetName == name) return;
    _recordUndo();
    _activeTokenSetName = name;
    // Owner b75: one-tap theme — the canvas follows the palette
    // (first colour = canvas top, second = gradient bottom) so a
    // whole design language lands in one tap, then per-component
    // colours use the same palette swatches.
    final set = tokenSets.firstWhere((s) => s.name == name);
    if (set.colors.isNotEmpty) {
      _dashboardBgColor = set.colors.first;
      _dashboardBgGradient = set.colors.length > 1 ? set.colors[1] : null;
    }
    savePersisted();
    notifyListeners();
  }

  /// Snapshots the active palette under [name] as an editable custom set
  /// (overwrites a same-name custom set, never a built-in).
  bool saveTokenSet(String name) {
    final key = name.trim();
    if (key.isEmpty) return false;
    if (kBuiltinTokenSets.any((set) => set.name == key)) return false;
    final snapshot = StudioTokenSet(name: key, colors: [...activePalette]);
    final index = _customTokenSets.indexWhere((set) => set.name == key);
    if (index >= 0) {
      _customTokenSets[index] = snapshot;
    } else {
      _customTokenSets.add(snapshot);
    }
    _activeTokenSetName = key;
    savePersisted();
    notifyListeners();
    return true;
  }

  /// Recolours one slot of a custom set (the token editor row).
  void updateTokenSetColor(String name, int index, int color) {
    final i = _customTokenSets.indexWhere((set) => set.name == name);
    if (i < 0) return;
    final set = _customTokenSets[i];
    if (index < 0 || index >= set.colors.length) return;
    final colors = [...set.colors]..[index] = color;
    _customTokenSets[i] = set.copyWith(colors: colors);
    savePersisted();
    notifyListeners();
  }

  void deleteTokenSet(String name) {
    final i = _customTokenSets.indexWhere((set) => set.name == name);
    if (i < 0) return;
    _customTokenSets.removeAt(i);
    if (_activeTokenSetName == name) {
      _activeTokenSetName = kBuiltinTokenSets.first.name;
    }
    savePersisted();
    notifyListeners();
  }

  // --- Lasso drag-select (b57, Figma lasso) ---

  List<Offset> get lassoPoints => List.unmodifiable(_lassoPoints);
  bool get lassoActive => _lassoActive;

  void beginLassoDrag(Offset localPoint, Offset origin) {
    _lassoActive = true;
    _lassoOrigin = origin;
    _lassoPoints
      ..clear()
      ..add(localPoint);
    notifyListeners();
  }

  void updateLassoDrag(Offset localPoint) {
    if (!_lassoActive) return;
    if (_lassoPoints.isEmpty ||
        (_lassoPoints.last - localPoint).distance > 3.0) {
      _lassoPoints.add(localPoint);
      notifyListeners();
    }
  }

  void cancelLassoDrag() {
    if (!_lassoActive) return;
    _lassoActive = false;
    _lassoPoints.clear();
    notifyListeners();
  }

  /// Ray-casting point-in-polygon test (lasso hit test + tests).
  static bool pointInPolygon(Offset point, List<Offset> polygon) {
    if (polygon.length < 3) return false;
    var inside = false;
    for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final a = polygon[i];
      final b = polygon[j];
      final crosses =
          (a.dy > point.dy) != (b.dy > point.dy) &&
          point.dx < (b.dx - a.dx) * (point.dy - a.dy) / (b.dy - a.dy) + a.dx;
      if (crosses) inside = !inside;
    }
    return inside;
  }

  /// Finishes a lasso: multi-selects the outermost editable elements
  /// whose centres fall inside the traced polygon. Returns the count.
  /// A sub-3-point trace is a plain tap, so the toggle selection stays.
  int endLassoDrag() {
    if (!_lassoActive) return 0;
    _lassoActive = false;
    if (_lassoPoints.length < 3) {
      _lassoPoints.clear();
      notifyListeners();
      return 0;
    }
    final polygon = [for (final pt in _lassoPoints) pt + _lassoOrigin];
    _lassoPoints.clear();
    final candidates =
        <String>[
          for (final entry in _measuredRects.entries)
            if (entry.key != 'Workspace' &&
                entry.key != 'Rail' &&
                entry.key != 'KPIStats' &&
                entry.key != 'KPIStats:StageBg' &&
                entry.key != 'TopActionRow' &&
                // Owner b72 repair: backdrop layers (full-tile rects like
                // `:Wave`) must not participate — their rect equals the
                // tile's, which mutual-containment-dropped BOTH from the
                // outermost filter and zeroed the lasso.
                !entry.key.endsWith(':Wave') &&
                !overrideFor(entry.key).hidden &&
                !overrideFor(entry.key).locked &&
                pointInPolygon(entry.value.center, polygon))
              entry.key,
        ]..sort((a, b) {
          final za = overrideFor(a).zLayer.compareTo(overrideFor(b).zLayer);
          return za != 0 ? za : _orderOf(a).compareTo(_orderOf(b));
        });
    // Outermost only: drop anything fully contained in another candidate
    // (tiles keep their `:Value`/`:Trend` children out of the selection).
    // Owner b72 repair: equal-size rects (e.g. a full-tile `:Wave`
    // backdrop layer) mutually contain each other — without a
    // tie-break both were dropped and the lasso returned zero.
    // Keep the earlier-registered (outer) one on ties.
    final outer = candidates.where((id) {
      final rect = _measuredRects[id]!;
      return !candidates.any((other) {
        if (other == id) return false;
        final o = _measuredRects[other]!;
        final inflated = o.inflate(1.5 + o.shortestSide * 0.10);
        if (!(inflated.contains(rect.topLeft) &&
            inflated.contains(rect.bottomRight))) {
          return false;
        }
        final sameSize =
            (o.width - rect.width).abs() < 0.5 &&
            (o.height - rect.height).abs() < 0.5;
        return !sameSize || _orderOf(other) < _orderOf(id);
      });
    }).toList();
    _multiSelected
      ..clear()
      ..addAll(outer);
    notifyListeners();
    return outer.length;
  }

  // --- Pen vector editing (b57) ---

  int get penPointIndex => _penPointIndex;

  void selectPenPoint(int index) {
    _penPointIndex = index < 0 ? 0 : index;
    notifyListeners();
  }

  void updatePenPoint(String shapeId, int index, Offset point) {
    final shape = shapeById(shapeId);
    if (shape == null || index < 0 || index >= shape.points.length) return;
    final points = [...shape.points]
      ..[index] = Offset(point.dx.clamp(0.0, 1.0), point.dy.clamp(0.0, 1.0));
    updateShape(shape.copyWith(points: points));
  }

  /// Appends an anchor midway along the closing segment (or past the
  /// last anchor when open) and selects it. Capped at 12 anchors.
  void addPenPoint(String shapeId) {
    final shape = shapeById(shapeId);
    if (shape == null || shape.points.length >= 12) return;
    final pts = shape.points;
    final Offset next;
    if (pts.length < 2) {
      next = const Offset(0.5, 0.5);
    } else if (shape.penClosed) {
      next = (pts.last + pts.first) / 2;
    } else {
      next = pts.last + (pts.last - pts[pts.length - 2]) / 2;
    }
    final clamped = Offset(next.dx.clamp(0.0, 1.0), next.dy.clamp(0.0, 1.0));
    _penPointIndex = pts.length;
    updateShape(shape.copyWith(points: [...pts, clamped]));
  }

  void removePenPoint(String shapeId, int index) {
    final shape = shapeById(shapeId);
    if (shape == null || shape.points.length <= 3) return;
    if (index < 0 || index >= shape.points.length) return;
    final points = [...shape.points]..removeAt(index);
    if (_penPointIndex >= points.length) {
      _penPointIndex = points.length - 1;
    }
    updateShape(shape.copyWith(points: points));
  }

  void setPenClosed(String shapeId, bool closed) {
    final shape = shapeById(shapeId);
    if (shape == null) return;
    updateShape(shape.copyWith(penClosed: closed));
  }

  bool get penDrawMode => _penDrawMode;

  void setPenDrawMode(bool enabled) {
    if (_penDrawMode == enabled) return;
    _penDrawMode = enabled;
    notifyListeners();
  }

  void togglePenDrawMode() => setPenDrawMode(!_penDrawMode);

  void setPenSmooth(String shapeId, bool smooth) {
    final shape = shapeById(shapeId);
    if (shape == null) return;
    updateShape(shape.copyWith(penSmooth: smooth));
  }

  /// Drops a normalized anchor point directly where the user tapped on canvas.
  /// Auto-creates a [StudioShapeKind.pen] layer if none is currently selected.
  void addPenPointAtCanvas(Offset canvasPos) {
    StudioShape? penShape =
        (_selectedId != null &&
            shapeById(_selectedId!)?.kind == StudioShapeKind.pen)
        ? shapeById(_selectedId!)
        : null;
    if (penShape == null) {
      final w = (_viewport.width > 120 ? _viewport.width : 360.0) * 0.78;
      const h = 180.0;
      final boxX = (canvasPos.dx - w / 2).clamp(8.0, 220.0);
      final boxY = (canvasPos.dy - h / 2).clamp(40.0, 520.0);
      final created = addShape(StudioShapeKind.pen);
      _selectedId = created.id;
      penShape = created.copyWith(
        x: boxX,
        y: boxY,
        width: w,
        height: h,
        points: [
          Offset(
            ((canvasPos.dx - boxX) / w).clamp(0.05, 0.95),
            ((canvasPos.dy - boxY) / h).clamp(0.05, 0.95),
          ),
        ],
        penClosed: false,
        penSmooth: true,
        strokeWidth: 2.5,
      );
      _penPointIndex = 0;
      updateShape(penShape);
      return;
    }

    if (penShape.points.length >= 16) return;
    final normX = ((canvasPos.dx - penShape.x) / math.max(24.0, penShape.width))
        .clamp(0.0, 1.0);
    final normY =
        ((canvasPos.dy - penShape.y) / math.max(24.0, penShape.height)).clamp(
          0.0,
          1.0,
        );
    final nextPts = [...penShape.points, Offset(normX, normY)];
    _penPointIndex = nextPts.length - 1;
    updateShape(penShape.copyWith(points: nextPts));
  }

  // --- Nudge step (b57 on-screen pad sizes) ---

  double get nudgeStep => _nudgeStep;

  void setNudgeStep(double step) {
    _nudgeStep = step.clamp(1.0, 10.0);
    notifyListeners();
  }

  /// Nudge by direction signs, scaled by the pad step (1/5/10dp).
  /// With a multi selection active every ringed element moves together, so
  /// the arrows never silently shift just one of four menu items.
  void stepNudge(String id, double dxSign, double dySign) {
    final targets = _multiMode && _multiSelected.isNotEmpty
        ? _multiSelected.toList()
        : [id];
    for (final target in targets) {
      nudgeElement(target, dxSign * _nudgeStep, dySign * _nudgeStep);
    }
  }

  /// Owner b74: bottom tool bar is a packed, draggable container —
  /// offset persists for the session so the owner can park it out of
  /// the way of whatever component is being edited.
  Offset _toolBarOffset = Offset.zero;
  Offset get toolBarOffset => _toolBarOffset;
  bool get toolBarHidden => _toolBarHidden;
  bool get snapToGrid => _snapToGrid;
  bool get proToolsPanelOpen => _proToolsPanelOpen;
  bool get codePanelOpen => _enabled && _codePanelOpen;
  bool get aiPanelOpen => _enabled && _aiPanelOpen;
  bool get pinterestPanelOpen => _enabled && _pinterestPanelOpen;
  bool get pinterestSplitCompare => _pinterestSplitCompare;
  List<String> get pinterestExtractedAssets =>
      List.unmodifiable(_pinterestExtractedAssets);
  bool get teamPanelOpen => _enabled && _teamPanelOpen;
  bool get keepAssetsDrawerOpen => _keepAssetsDrawerOpen;

  Future<bool> openExternalUrl(String url) async {
    try {
      final ok = await _channel.invokeMethod<bool>('openUrl', {'url': url});
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  void togglePinterestPanel() {
    _pinterestPanelOpen = !_pinterestPanelOpen;
    if (_pinterestPanelOpen) {
      _closeOtherDrawers(keepHistory: true);
      _recordDrawerOpen('pinterest');
      _pinterestPanelOpen = true;
    }
    notifyListeners();
  }

  void togglePinterestSplitCompare() {
    _pinterestSplitCompare = !_pinterestSplitCompare;
    if (_pinterestSplitCompare) _traceRefVisible = true;
    notifyListeners();
  }

  void setPinterestExtractedAssets(List<String> assets) {
    _pinterestExtractedAssets
      ..clear()
      ..addAll(assets.where((e) => e.trim().isNotEmpty));
    notifyListeners();
  }

  void openAiPanel() {
    if (!_enabled) _enabled = true;
    _closeOtherDrawers();
    _aiPanelOpen = true;
    notifyListeners();
  }

  void toggleAiPanel() {
    _aiPanelOpen = !_aiPanelOpen;
    if (_aiPanelOpen) {
      _closeOtherDrawers(keepHistory: true);
      _recordDrawerOpen('ai');
      _aiPanelOpen = true;
    }
    notifyListeners();
  }

  void toggleTeamPanel() {
    _teamPanelOpen = !_teamPanelOpen;
    if (_teamPanelOpen) {
      _closeOtherDrawers(keepHistory: true);
      _recordDrawerOpen('team');
      _teamPanelOpen = true;
    }
    notifyListeners();
  }

  void toggleCodePanel() {
    _codePanelOpen = !_codePanelOpen;
    if (_codePanelOpen) {
      _closeOtherDrawers(keepHistory: true);
      _recordDrawerOpen('code');
      _codePanelOpen = true;
    }
    notifyListeners();
  }

  /// Restores every hidden element back onto the canvas in one tap.
  void showAllHiddenElements() {
    final toUnhide = <String>[
      for (final entry in _overrides.entries)
        if (entry.value.hidden) entry.key,
    ];
    if (toUnhide.isEmpty) return;
    _recordUndo();
    for (final id in toUnhide) {
      _setOverrideDirect(id, overrideFor(id).copyWith(hidden: false));
    }
    savePersisted();
    notifyListeners();
  }

  void moveToolBarBy(Offset delta) {
    final minDx = _viewport.width > 120 ? -(_viewport.width - 108.0) : -320.0;
    final maxDy = _viewport.height > 120 ? (_viewport.height - 76.0) : 700.0;
    _toolBarOffset = Offset(
      (_toolBarOffset.dx + delta.dx).clamp(minDx, 8.0),
      (_toolBarOffset.dy + delta.dy).clamp(0.0, maxDy),
    );
    notifyListeners();
  }

  void toggleToolBarHidden() {
    _toolBarHidden = !_toolBarHidden;
    notifyListeners();
  }

  void toggleToolBarPeek() {
    _toolBarPeek = !_toolBarPeek;
    notifyListeners();
  }

  void toggleTopBarMinimized() {
    _topBarMinimized = !_topBarMinimized;
    notifyListeners();
  }

  void toggleSnapToGrid() {
    _snapToGrid = !_snapToGrid;
    notifyListeners();
  }

  void setKeepAssetsDrawerOpen(bool value) {
    _keepAssetsDrawerOpen = value;
    notifyListeners();
  }

  /// Whether edge Studio chrome (top bar / side rail) auto-retracts after
  /// rapid canvas interactions.
  bool get autoRetractChrome => _autoRetractChrome;

  void setAutoRetractChrome(bool v) {
    if (_autoRetractChrome == v) return;
    _autoRetractChrome = v;
    notifyListeners();
  }

  /// Explicit Zero-Occlusion Safe-Fit artboard mode (reserves Studio top/right/bottom
  /// chrome clearance when toggled on, while keeping default 1:1 parity when off).
  bool get canvasSafeFit => _canvasSafeFit;

  void setCanvasSafeFit(bool v) {
    if (_canvasSafeFit == v) return;
    _canvasSafeFit = v;
    notifyListeners();
  }

  /// CRDT/Yjs-style per-element atomic lease acquisition.
  /// Expired leases are stolen atomically on lazy [DateTime.now] checks without
  /// spawning background timers.
  Map<String, dynamic> acquireElementLease(
    String elementId,
    String botId, {
    double ttlSec = 12.0,
  }) {
    final cleanId = elementId.trim();
    final cleanBot = botId.trim();
    if (cleanId.isEmpty || cleanBot.isEmpty) {
      return <String, dynamic>{
        'ok': false,
        'error': 'elementId and botId are required',
      };
    }
    final now = DateTime.now();
    _elementLeases.removeWhere((_, lease) => !lease.expiresAt.isAfter(now));
    final existing = _elementLeases[cleanId];
    if (existing != null && existing.ownerBotId != cleanBot) {
      return <String, dynamic>{
        'ok': false,
        'elementId': cleanId,
        'heldBy': existing.ownerBotId,
        'epoch': existing.epoch,
        'expiresAt': existing.expiresAt.toIso8601String(),
        'ttlRemainingMs': existing.expiresAt.difference(now).inMilliseconds,
      };
    }
    final safeTtl = (ttlSec.isNaN || ttlSec.isInfinite)
        ? 12.0
        : ttlSec.clamp(0.0, 3600.0).toDouble();
    final expiresAt = now.add(Duration(milliseconds: (safeTtl * 1000).round()));
    final nextEpoch =
        math.max(_elementLeaseEpochs[cleanId] ?? 0, existing?.epoch ?? 0) + 1;
    _elementLeaseEpochs[cleanId] = nextEpoch;
    _elementLeases[cleanId] = (
      ownerBotId: cleanBot,
      epoch: nextEpoch,
      expiresAt: expiresAt,
    );
    notifyListeners();
    return <String, dynamic>{
      'ok': true,
      'elementId': cleanId,
      'ownerBotId': cleanBot,
      'epoch': nextEpoch,
      'expiresAt': expiresAt.toIso8601String(),
      'ttlSec': safeTtl,
    };
  }

  /// Releases an active lease on [elementId] if held by [botId].
  bool releaseElementLease(String elementId, String botId) {
    final cleanId = elementId.trim();
    final cleanBot = botId.trim();
    final now = DateTime.now();
    final existing = _elementLeases[cleanId];
    if (existing == null) return false;
    if (!existing.expiresAt.isAfter(now)) {
      _elementLeases.remove(cleanId);
      notifyListeners();
      return false;
    }
    if (existing.ownerBotId != cleanBot) return false;
    _elementLeases.remove(cleanId);
    notifyListeners();
    return true;
  }

  /// Returns active (non-expired) per-element leases after lazy pruning.
  Map<String, dynamic> buildElementLeasesSnapshot() {
    final now = DateTime.now();
    _elementLeases.removeWhere((_, lease) => !lease.expiresAt.isAfter(now));
    final leases = <String, dynamic>{};
    for (final entry in _elementLeases.entries) {
      final lease = entry.value;
      leases[entry.key] = <String, dynamic>{
        'ownerBotId': lease.ownerBotId,
        'epoch': lease.epoch,
        'expiresAt': lease.expiresAt.toIso8601String(),
        'ttlRemainingMs': lease.expiresAt.difference(now).inMilliseconds,
      };
    }
    return <String, dynamic>{
      'ok': true,
      'count': leases.length,
      'leases': leases,
    };
  }

  void toggleProToolsPanel() {
    _proToolsPanelOpen = !_proToolsPanelOpen;
    if (_proToolsPanelOpen) {
      _closeOtherDrawers(keepHistory: true);
      _recordDrawerOpen('pro');
      _proToolsPanelOpen = true;
    }
    notifyListeners();
  }

  void setMultiMode(bool on) {
    _multiMode = on;
    if (!on) {
      _multiSelected.clear();
    } else if (_selectedId != null && _multiSelected.isEmpty) {
      _multiSelected.add(_selectedId!);
    }
    notifyListeners();
  }

  /// Owner b68: aspect-ratio lock for corner/slider resizing — when
  /// ON, resizing scales uniformly so the photo/component ratio never
  /// distorts (the "ratio bigad raha hai" report). Session-only
  /// studio preference, like grid/zoom toggles.
  bool _aspectLock = true;
  bool get aspectLock => _aspectLock;
  void setAspectLock(bool on) {
    if (_aspectLock == on) return;
    _aspectLock = on;
    notifyListeners();
  }

  void toggleMultiSelection(String id) {
    if (!_multiSelected.remove(id)) {
      _multiSelected.add(id);
      _selectedId = id;
      _selectedSize = _measuredSizes[id];
      _closeOtherDrawers(keepHistory: true);
      _panelMinimized = false;
      _panelExpanded = true;
      _requestedInspectorTab = switch (targetKindFor(id)) {
        'text' => 1,
        'box' => 2,
        'icon' => 3,
        'image' => 4,
        _ => 0,
      };
    } else if (_multiSelected.isNotEmpty) {
      _selectedId = _multiSelected.last;
      _selectedSize = _measuredSizes[_selectedId!];
    }
    notifyListeners();
  }

  /// Resolves logical sibling elements for 1-tap style cloning (e.g. copying
  /// Payment heading/button/card styling onto Attendance, Workout & Body).
  List<String> siblingGroupFor(String id) {
    if (id == 'CheckIn' || id == 'Freeze') return const ['CheckIn', 'Freeze'];
    if (id.startsWith('CheckIn:') || id.startsWith('Freeze:')) {
      final suffix = id.substring(id.indexOf(':'));
      return ['CheckIn$suffix', 'Freeze$suffix'];
    }
    const kpis = ['Attend', 'Workout', 'PayKPI', 'Body'];
    if (kpis.contains(id)) return kpis;
    for (final k in kpis) {
      if (id.startsWith('$k:')) {
        final suffix = id.substring(k.length);
        return [for (final other in kpis) '$other$suffix'];
      }
    }
    return _multiSelected.length > 1 ? _multiSelected.toList() : [id];
  }

  /// Clones the selected element's visual/text properties to all siblings in
  /// its group (or all currently multi-selected elements) & keeps them active.
  void syncStyleToSiblings(String sourceId) {
    final targets = _multiSelected.length > 1
        ? _multiSelected.toList()
        : siblingGroupFor(sourceId);
    if (targets.length < 2) return;
    final ref = overrideFor(sourceId);
    _recordUndo();
    for (final t in targets) {
      if (t == sourceId) continue;
      final cur = overrideFor(t);
      if (cur.locked) continue;
      _setOverrideDirect(
        t,
        cur.copyWith(
          fontFamily: ref.fontFamily,
          clearFontFamily: ref.fontFamily == null,
          fontSizeDelta: ref.fontSizeDelta,
          fontWeightLevel: ref.fontWeightLevel,
          letterSpacingDelta: ref.letterSpacingDelta,
          textColorValue: ref.textColorValue,
          clearTextColor: ref.textColorValue == null,
          textBgColorValue: ref.textBgColorValue,
          clearTextBgColor: ref.textBgColorValue == null,
          textUnderline: ref.textUnderline,
          textUpper: ref.textUpper,
          textGlow: ref.textGlow,
          bgColorValue: ref.bgColorValue,
          clearBgColor: ref.bgColorValue == null,
          bgGradientValue: ref.bgGradientValue,
          clearBgGradient: ref.bgGradientValue == null,
          borderColorValue: ref.borderColorValue,
          clearBorderColor: ref.borderColorValue == null,
          borderWidth: ref.borderWidth,
          borderRadius: ref.borderRadius,
          blur: ref.blur,
          frostBlur: ref.frostBlur,
          opacity: ref.opacity,
          paddingDelta: ref.paddingDelta,
          animType: ref.animType,
          animSpeed: ref.animSpeed,
        ),
      );
    }
    _multiMode = true;
    _multiSelected
      ..clear()
      ..addAll(targets);
    _selectedId = sourceId;
    _requestedInspectorTab = switch (targetKindFor(sourceId)) {
      'text' => 1,
      'box' => 2,
      'icon' => 3,
      'image' => 4,
      _ => 0,
    };
    _panelExpanded = true;
    savePersisted();
    notifyListeners();
  }

  /// Owner b66: long-press an element to add it to the multi-selection
  /// (CHECK-IN + FREEZE, or all four KPI tiles) so one panel change
  /// applies to every ringed element at once. Add-only: long-pressing
  /// an already-ringed element keeps it selected.
  /// Owner b69: an asset tapped with nothing selected waits here —
  /// the NEXT component tap receives it (the reported "image andar
  /// hi nahi raha" when Payment had no selection).
  String? _pendingAssetSrc;
  bool _pendingAssetAsBg = false;
  String? _pendingPlaceholderId;
  String? get pendingAssetSrc => _pendingAssetSrc;

  void queueAssetApply(String src, bool asBg, {String? placeholderId}) {
    _pendingAssetSrc = src;
    _pendingAssetAsBg = asBg;
    _pendingPlaceholderId = placeholderId;
    notifyListeners();
  }

  /// After a queued asset lands on its real target, the temporary
  /// centre-screen placeholder shape (inserted on tap so the tap is
  /// never a no-op — b61 contract) is removed to avoid duplicates.
  void _consumePendingPlaceholder() {
    final pid = _pendingPlaceholderId;
    _pendingPlaceholderId = null;
    if (pid != null) deleteShape(pid);
  }

  void clearPendingAsset() {
    if (_pendingAssetSrc == null) return;
    _pendingAssetSrc = null;
    notifyListeners();
  }

  void setDashboardBgImagePath(String path) {
    if (_dashboardBgImage == path) return;
    _recordUndo();
    _dashboardBgImage = path;
    savePersisted();
    notifyListeners();
  }

  void longPressAddAt(Offset position) {
    final resolved = _resolveChain(position);
    if (resolved.editable.isEmpty) return;
    final target = resolved.editable.first;
    if (!_multiMode) setMultiMode(true);
    if (!_multiSelected.contains(target)) {
      _multiSelected.add(target);
    }
    selectElement(target);
    notifyListeners();
  }

  void clearMultiSelection() {
    if (_multiSelected.isEmpty) return;
    _multiSelected.clear();
    notifyListeners();
  }

  /// Selects a whole semantic group at once in Multi mode (e.g., all 4 KPI
  /// cards or all 4 KPI value texts) so font/color/spacing tweaks land in 1 tap.
  void selectMultiGroup(List<String> ids, {bool openInspector = true}) {
    final cleaned = ids.where((e) => e.trim().isNotEmpty).toList();
    if (cleaned.isEmpty) return;
    _multiMode = true;
    _multiSelected
      ..clear()
      ..addAll(cleaned);
    if (openInspector) {
      _assetsTrayOpen = false;
      _quickThemeTrayOpen = false;
    }
    selectElement(cleaned.first, openPanel: openInspector);
  }

  /// Aligns every multi-selected element's centre to the centre of the
  /// selection bounding box (Figma align), moving only along [horizontal].
  void alignMultiToCenter({required bool horizontal}) {
    final rects = <String, Rect>{
      for (final id in _multiSelected)
        if (_measuredRects[id] != null) id: _measuredRects[id]!,
    };
    if (rects.length < 2) return;
    _recordUndo();
    var minX = 1e9, minY = 1e9, maxX = -1e9, maxY = -1e9;
    for (final r in rects.values) {
      if (r.left < minX) minX = r.left;
      if (r.top < minY) minY = r.top;
      if (r.right > maxX) maxX = r.right;
      if (r.bottom > maxY) maxY = r.bottom;
    }
    final cx = (minX + maxX) / 2;
    final cy = (minY + maxY) / 2;
    for (final entry in rects.entries) {
      final ov = overrideFor(entry.key);
      if (ov.locked) continue;
      if (horizontal) {
        _overrides[entry.key] = ov.copyWith(
          dx: (ov.dx + cx - entry.value.center.dx).clamp(-600.0, 600.0),
        );
      } else {
        _overrides[entry.key] = ov.copyWith(
          dy: (ov.dy + cy - entry.value.center.dy).clamp(-900.0, 900.0),
        );
      }
    }
    savePersisted();
    notifyListeners();
  }

  /// Spaces multi-selected centres evenly between the first and last
  /// element along [horizontal] (Figma distribute); ends stay fixed.
  void distributeMulti({required bool horizontal}) {
    final entries =
        _multiSelected
            .map((id) => (id, _measuredRects[id]))
            .where((e) => e.$2 != null)
            .toList()
          ..sort(
            (a, b) => horizontal
                ? a.$2!.center.dx.compareTo(b.$2!.center.dx)
                : a.$2!.center.dy.compareTo(b.$2!.center.dy),
          );
    if (entries.length < 3) return;
    _recordUndo();
    final first = horizontal
        ? entries.first.$2!.center.dx
        : entries.first.$2!.center.dy;
    final last = horizontal
        ? entries.last.$2!.center.dx
        : entries.last.$2!.center.dy;
    final step = (last - first) / (entries.length - 1);
    for (var i = 1; i < entries.length - 1; i++) {
      final (id, rect) = entries[i];
      final ov = overrideFor(id);
      if (ov.locked) continue;
      final target = first + step * i;
      if (horizontal) {
        _overrides[id] = ov.copyWith(
          dx: (ov.dx + target - rect!.center.dx).clamp(-600.0, 600.0),
        );
      } else {
        _overrides[id] = ov.copyWith(
          dy: (ov.dy + target - rect!.center.dy).clamp(-900.0, 900.0),
        );
      }
    }
    savePersisted();
    notifyListeners();
  }

  /// Spaces multi-selected elements with EQUAL EDGE GAPS along [horizontal]
  /// (Figma "space evenly"): the first and last elements stay fixed and
  /// every gap between neighbours becomes identical — unlike [distributeMulti]
  /// this keeps margins equal even when the items have different widths.
  void spaceMulti({required bool horizontal}) {
    final entries =
        _multiSelected
            .map((id) => (id, _measuredRects[id]))
            .where((e) => e.$2 != null)
            .toList()
          ..sort(
            (a, b) => horizontal
                ? a.$2!.left.compareTo(b.$2!.left)
                : a.$2!.top.compareTo(b.$2!.top),
          );
    if (entries.length < 3) return;
    _recordUndo();
    final firstEdge = horizontal
        ? entries.first.$2!.left
        : entries.first.$2!.top;
    final lastEdge = horizontal
        ? entries.last.$2!.right
        : entries.last.$2!.bottom;
    var used = 0.0;
    for (final e in entries) {
      used += horizontal ? e.$2!.width : e.$2!.height;
    }
    final gap = (lastEdge - firstEdge - used) / (entries.length - 1);
    var cursor = firstEdge;
    for (var i = 0; i < entries.length; i++) {
      final (id, rect) = entries[i];
      final ov = overrideFor(id);
      if (!ov.locked) {
        final target = i == 0 ? firstEdge : cursor;
        if (horizontal) {
          _overrides[id] = ov.copyWith(
            dx: (ov.dx + target - rect!.left).clamp(-600.0, 600.0),
          );
        } else {
          _overrides[id] = ov.copyWith(
            dy: (ov.dy + target - rect!.top).clamp(-900.0, 900.0),
          );
        }
      }
      cursor += (horizontal ? rect!.width : rect!.height) + gap;
    }
    savePersisted();
    notifyListeners();
  }

  /// Linearly changes the edge-to-edge gap between multi-selected neighbors
  /// along [horizontal] by [gapDelta] px, keeping the first element anchored.
  void applyLinearGapMulti({
    required double gapDelta,
    required bool horizontal,
  }) {
    final ids = _multiSelected.isNotEmpty
        ? _multiSelected.toList()
        : (_selectedId != null
              ? componentGroupPeers(_selectedId!)
              : <String>[]);
    if (_multiSelected.isEmpty &&
        _selectedId != null &&
        !ids.contains(_selectedId)) {
      ids.insert(0, _selectedId!);
    }
    final entries =
        ids
            .map((id) => (id, _measuredRects[id]))
            .where((e) => e.$2 != null)
            .toList()
          ..sort(
            (a, b) => horizontal
                ? a.$2!.left.compareTo(b.$2!.left)
                : a.$2!.top.compareTo(b.$2!.top),
          );
    if (entries.length < 2) return;
    _recordUndo();
    for (var i = 1; i < entries.length; i++) {
      final id = entries[i].$1;
      final ov = overrideFor(id);
      if (ov.locked) continue;
      final shift = gapDelta * i;
      _overrides[id] = horizontal
          ? ov.copyWith(dx: (ov.dx + shift).clamp(-600.0, 600.0))
          : ov.copyWith(dy: (ov.dy + shift).clamp(-900.0, 900.0));
    }
    savePersisted();
    notifyListeners();
  }

  /// Synchronizes font size, font family, text colour, or box width/height
  /// across multi-selected widgets using [selectedId] (or first item) as style
  /// reference so headings, labels, or CTA buttons match uniformly.
  void syncTypographyAndStyleMulti({
    bool syncFontSize = false,
    bool syncFontFamily = false,
    bool syncTextColor = false,
    bool syncBoxSize = false,
  }) {
    final ids = _multiSelected.isNotEmpty
        ? _multiSelected.toList()
        : (_selectedId != null ? <String>[_selectedId!] : <String>[]);
    if (ids.length < 2) return;
    final refId = (_selectedId != null && ids.contains(_selectedId))
        ? _selectedId!
        : ids.first;
    final refTextId = textTargetFor(refId);
    final refTextOv = overrideFor(refTextId);
    final refBoxOv = overrideFor(refId);
    _recordUndo();
    for (final rawId in ids) {
      if (rawId == refId) continue;
      if (syncFontSize || syncFontFamily || syncTextColor) {
        final tId = textTargetFor(rawId);
        var cur = overrideFor(tId);
        if (!cur.locked) {
          cur = cur.copyWith(
            fontSizeDelta: syncFontSize
                ? refTextOv.fontSizeDelta
                : cur.fontSizeDelta,
            fontFamily: syncFontFamily ? refTextOv.fontFamily : cur.fontFamily,
            clearFontFamily: syncFontFamily && refTextOv.fontFamily == null,
            textColorValue: syncTextColor
                ? refTextOv.textColorValue
                : cur.textColorValue,
            clearTextColor: syncTextColor && refTextOv.textColorValue == null,
          );
          _setOverrideDirect(tId, cur);
        }
      }
      if (syncBoxSize) {
        final curBox = overrideFor(rawId);
        if (!curBox.locked) {
          _setOverrideDirect(
            rawId,
            curBox.copyWith(
              widthScale: refBoxOv.widthScale,
              heightScale: refBoxOv.heightScale,
              scale: refBoxOv.scale,
            ),
          );
        }
      }
    }
    savePersisted();
    notifyListeners();
  }

  /// Wraps the current selection (`selectedId` / `multiSelected`) inside a
  /// draggable rectangular Parent Container (`Shape:rect*`) and attaches every
  /// member as its child so moving/scaling the Parent moves all children.
  StudioShape? createParentFrameFromSelection() {
    final members = <String>{
      if (_selectedId != null && _selectedId != canvasBgId) _selectedId!,
      ..._multiSelected,
    }.where((id) => _measuredRects.containsKey(id)).toList();
    if (members.isEmpty) return null;
    Rect? unionRect;
    for (final id in members) {
      final r = _measuredRects[id];
      if (r == null) continue;
      unionRect = unionRect == null ? r : unionRect.expandToInclude(r);
    }
    if (unionRect == null) return null;
    final box = unionRect.inflate(8.0);
    _recordUndo();
    final frameId = 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect)}';
    final frame = StudioShape(
      id: frameId,
      kind: StudioShapeKind.rect,
      x: (box.left).clamp(4.0, 900.0),
      y: (box.top).clamp(4.0, 1400.0),
      width: box.width.clamp(40.0, 900.0),
      height: box.height.clamp(30.0, 1200.0),
      fillValue: 0x1A38BDF8,
      strokeValue: 0xFF38BDF8,
      strokeWidth: 1.5,
      glass: true,
      text: '',
    );
    _shapes.insert(0, frame);
    _overrides[frameId] = const ElementOverride(zLayer: -1, borderRadius: 16.0);
    for (final m in members) {
      _userParents[m] = frameId;
    }
    _multiSelected.clear();
    _multiMode = false;
    _activeVariableModeId = 'midnight';
    _commentPins.clear();
    _eventRules.clear();
    _xdAutoAnimateMs = 320;
    _isolateBreakpointOverrides = false;
    selectElement(frameId);
    savePersisted();
    notifyListeners();
    return frame;
  }

  /// Inserts a customizable square/rounded Studio Box container. When
  /// [wrapTargetId] points to a dashboard element (`CheckIn`, `Freeze`, etc.),
  /// sizes the square cleanly around it and binds it inside as a child so
  /// moving or styling the container transforms both together.
  StudioShape createSquareBoxForTarget(String? wrapTargetId) {
    _recordUndo();
    final frameId = 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect)}';
    final validWrap =
        wrapTargetId != null &&
        wrapTargetId != canvasBgId &&
        wrapTargetId != frameId &&
        !wrapTargetId.startsWith('Shape:');
    final measured = validWrap ? _measuredRects[wrapTargetId] : null;
    final boxRect = measured != null
        ? measured.inflate(6.0)
        : const Rect.fromLTWH(90.0, 220.0, 148.0, 148.0);
    final side = measured != null ? boxRect.width.clamp(48.0, 900.0) : 148.0;
    final boxH = measured != null ? boxRect.height.clamp(36.0, 900.0) : side;
    final theme = effectiveDesignTheme;
    final frame = StudioShape(
      id: frameId,
      kind: StudioShapeKind.rect,
      x: boxRect.left.clamp(4.0, 880.0),
      y: boxRect.top.clamp(4.0, 1380.0),
      width: side,
      height: boxH,
      fillValue: theme.isDarkPassCard ? 0x33FFFFFF : 0x220EA5E9,
      strokeValue: theme.accentPrimary,
      strokeWidth: 1.6,
      glass: true,
      zLayer: -1,
      text: '',
    );
    _shapes.insert(0, frame);
    _overrides[frameId] = const ElementOverride(zLayer: -1, borderRadius: 16.0);
    if (validWrap) {
      _userParents[wrapTargetId] = frameId;
    }
    selectElement(frameId, openPanel: true);
    savePersisted();
    notifyListeners();
    return frame;
  }

  void deleteMultiSelection() {
    if (_multiSelected.isEmpty) return;
    _recordUndo();
    for (final id in _multiSelected.toList()) {
      if (id.startsWith('Shape:')) {
        _shapes.removeWhere((s) => s.id == id);
        _overrides.remove(id);
        _measuredRects.remove(id);
      } else {
        _overrides[id] = overrideFor(id).copyWith(hidden: true);
      }
    }
    _multiSelected.clear();
    savePersisted();
    notifyListeners();
  }

  Size? get selectedSize => _selectedSize;
  bool get canPasteStyle => _copiedStyle != null;
  List<String> get uploadedImages => List.unmodifiable(_uploadedImages);

  /// Folder keys ('' = root) derived from uploaded file paths plus any
  /// empty folders the native side reports. Sorted, unique.
  List<String> get assetFolders {
    final set = <String>{..._knownAssetFolders};
    for (final path in _uploadedImages) {
      set.add(folderOfUploaded(path));
    }
    return set.toList()..sort();
  }

  List<String> uploadedInFolder(String folder) => folder == allAssetFoldersKey
      ? List<String>.from(_uploadedImages)
      : _uploadedImages
            .where((path) => folderOfUploaded(path) == folder)
            .toList();

  /// Folder key for an uploaded path: the first segment below
  /// `uploaded_assets/` ('' when the file sits in the root).
  static String folderOfUploaded(String path) {
    const marker = 'uploaded_assets/';
    final idx = path.indexOf(marker);
    if (idx < 0) return '';
    final rest = path.substring(idx + marker.length);
    final slash = rest.indexOf('/');
    return slash < 0 ? '' : rest.substring(0, slash);
  }

  /// Safe one-level folder name ('' allowed = root). Strips path tricks.
  static String sanitizeAssetFolder(String raw) {
    var name = raw.trim().replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    while (name.startsWith('.')) {
      name = name.substring(1);
    }
    if (name.length > 32) name = name.substring(0, 32);
    if (name == '.' || name == '..') return '';
    return name;
  }

  void selectAssetFolder(String folder) {
    _selectedAssetFolder = folder;
    notifyListeners();
  }

  List<String> get bundledAssets => List.unmodifiable(_bundledAssets);

  void registerGraphic(String id) => _graphicIds.add(id);

  bool isGraphicId(String id) =>
      _graphicIds.contains(id) || _graphicIds.contains(id.split(':').first);

  /// Panel auto-open rule: ALWAYS open. The owner taps a component
  /// expecting its properties right in front of them ("direct open ho
  /// jaye"), including KPI tiles in the lower third the old 62% rule
  /// skipped. No test asserts a panel stays closed on select.
  bool shouldOpenPanelFor(Offset tap, String id) => !_canvaDockOnly;

  List<String> get registeredIds => List.unmodifiable(_registeredIds);
  bool get canUndo => _undoHistory.isNotEmpty;
  bool get canRedo => _redoHistory.isNotEmpty;
  int get undoCount => _undoHistory.length;
  int get redoCount => _redoHistory.length;

  double get fontScale => _fontScale;
  double get borderWidthDelta => _borderWidthDelta;
  double get radiusDelta => _radiusDelta;
  double get graphicScale => _graphicScale;
  double get graphicOffsetX => _graphicOffsetX;
  double get graphicOffsetY => _graphicOffsetY;
  double get animSpeed => _animSpeed;
  double get topStripHeightDelta => _topStripHeightDelta;
  bool get showBottomPromoBanner => _showBottomPromoBanner;

  void setShowBottomPromoBanner(bool on) {
    if (_showBottomPromoBanner == on) return;
    _recordUndo();
    _showBottomPromoBanner = on;
    savePersisted();
    notifyListeners();
  }

  void toggleBottomPromoBanner() =>
      setShowBottomPromoBanner(!_showBottomPromoBanner);
  double get paymentHeightDelta => _paymentHeightDelta;
  double get kpiHeightDelta => _kpiHeightDelta;
  double get railWidthDelta => _railWidthDelta;
  int? get dashboardBgColor => _dashboardBgColor;
  int? get dashboardBgGradient => _dashboardBgGradient;
  int? get dashboardFrameColor => _dashboardFrameColor;
  String? get dashboardFontFamily => _dashboardFontFamily;
  String? get activeDesignThemeName => _activeDesignThemeName;
  StudioThemeMotionPreset get activeThemeMotionPreset =>
      effectiveDesignTheme.motionPreset;
  String? get activeThemeForegroundAsset =>
      effectiveDesignTheme.foregroundAsset;
  bool get quickThemeTrayOpen => _quickThemeTrayOpen;
  bool get featuresPanelOpen => _featuresPanelOpen;

  // Owner b167: Assets Pack source tab (0 = Vault + PulseVault, 1 = Phone Gallery)
  // plus multi-tap Phone Gallery browser backed by protected external vault.
  int _assetsSourceTab = 0;
  bool _galleryPermitted = false;
  bool _galleryLoading = false;
  List<Map<String, dynamic>> _galleryAlbums = const [];
  List<Map<String, dynamic>> _galleryImages = const [];
  String _selectedGalleryAlbum = '__all__';
  final Set<String> _gallerySelectedIds = <String>{};
  final Map<String, Uint8List> _galleryThumbCache = <String, Uint8List>{};

  int get assetsSourceTab => _assetsSourceTab;
  bool get galleryPermitted => _galleryPermitted;
  bool get galleryLoading => _galleryLoading;
  List<Map<String, dynamic>> get galleryAlbums => _galleryAlbums;
  List<Map<String, dynamic>> get galleryImages => _galleryImages;
  String get selectedGalleryAlbum => _selectedGalleryAlbum;
  Set<String> get gallerySelectedIds => Set.unmodifiable(_gallerySelectedIds);
  bool get uiCloudScallop => _uiCloudScallop;
  bool get uiBoundaryOverflow => _uiBoundaryOverflow;
  bool get uiSquadBentoKpi => _uiSquadBentoKpi;
  bool get uiDiagonalMarquee => _uiDiagonalMarquee;
  bool get uiLimePillCta => _uiLimePillCta;
  bool get uiTwoToneHeaders => _uiTwoToneHeaders;
  bool get uiRadialCallouts => _uiRadialCallouts;
  bool get uiPurelyGlass => _uiPurelyGlass;
  bool get uiAdvertiserStage => _uiAdvertiserStage;
  bool get uiPurelyFlavorCaps => _uiPurelyFlavorCaps;
  bool get uiAuraPearlMode => _uiAuraPearlMode;
  bool get uiEmeraldProgressBar => _uiEmeraldProgressBar;
  bool get uiMintLeaves => _uiMintLeaves;

  void setUiMintLeaves(bool value) {
    _uiMintLeaves = value;
    notifyListeners();
  }

  bool get anyUiUxFeatureActive =>
      _uiCloudScallop ||
      _uiBoundaryOverflow ||
      _uiSquadBentoKpi ||
      _uiDiagonalMarquee ||
      _uiLimePillCta ||
      _uiTwoToneHeaders ||
      _uiRadialCallouts ||
      _uiPurelyGlass ||
      _uiAdvertiserStage ||
      _uiPurelyFlavorCaps ||
      _uiAuraPearlMode ||
      _uiEmeraldProgressBar;

  void setUiUxFeature(String key, bool value) {
    _recordUndo();
    switch (key) {
      case 'cloudScallop':
        _uiCloudScallop = value;
      case 'boundaryOverflow':
        _uiBoundaryOverflow = value;
      case 'squadBentoKpi':
        _uiSquadBentoKpi = value;
      case 'diagonalMarquee':
        _uiDiagonalMarquee = value;
      case 'limePillCta':
        _uiLimePillCta = value;
      case 'twoToneHeaders':
        _uiTwoToneHeaders = value;
      case 'radialCallouts':
        _uiRadialCallouts = value;
      case 'purelyGlass':
        _uiPurelyGlass = value;
      case 'advertiserStage':
        _uiAdvertiserStage = value;
      case 'purelyFlavorCaps':
        _uiPurelyFlavorCaps = value;
      case 'auraPearlMode':
        _uiAuraPearlMode = value;
      case 'emeraldBar':
        _uiEmeraldProgressBar = value;
    }
    savePersisted();
    notifyListeners();
  }

  void applyHappiLoopFullPreset() {
    final theme = kAllBuiltinDesignThemes.firstWhere(
      (t) => t.name == 'HappiLoop Squad',
      orElse: () => kAllBuiltinDesignThemes.first,
    );
    _recordUndo();
    _activeDesignThemeName = theme.name;
    if (tokenSets.any((s) => s.name == theme.tokenSetName)) {
      _activeTokenSetName = theme.tokenSetName;
    }
    _dashboardBgColor = theme.canvasTop;
    _dashboardBgGradient = theme.canvasBottom;
    _dashboardFrameColor = theme.frameColor;
    _dashboardFontFamily = theme.fontFamily;
    _radiusDelta = theme.radiusDelta;
    _borderWidthDelta = theme.borderWidthDelta;
    _canvasShaderPresetIndex = 0;
    _uiCloudScallop = true;
    _uiBoundaryOverflow = true;
    _uiSquadBentoKpi = true;
    _uiDiagonalMarquee = true;
    _uiLimePillCta = true;
    _uiTwoToneHeaders = true;
    _uiRadialCallouts = true;
    _uiAuraPearlMode = false;
    _uiEmeraldProgressBar = false;
    savePersisted();
    notifyListeners();
  }

  void applyAuraCleanPreset() {
    final theme = kAllBuiltinDesignThemes.firstWhere(
      (t) => t.name == 'Aura Pearl Glass',
      orElse: () => kAllBuiltinDesignThemes.first,
    );
    _recordUndo();
    _activeDesignThemeName = theme.name;
    if (tokenSets.any((s) => s.name == theme.tokenSetName)) {
      _activeTokenSetName = theme.tokenSetName;
    }
    _dashboardBgColor = theme.canvasTop;
    _dashboardBgGradient = theme.canvasBottom;
    _dashboardFrameColor = theme.frameColor;
    _dashboardFontFamily = theme.fontFamily;
    _radiusDelta = theme.radiusDelta;
    _borderWidthDelta = theme.borderWidthDelta;
    _canvasShaderPresetIndex = 0;
    _uiCloudScallop = false;
    _uiBoundaryOverflow = true;
    _uiSquadBentoKpi = false;
    _uiDiagonalMarquee = false;
    _uiLimePillCta = false;
    _uiTwoToneHeaders = false;
    _uiRadialCallouts = true;
    _uiPurelyGlass = true;
    _uiAdvertiserStage = true;
    _uiPurelyFlavorCaps = false;
    _uiAuraPearlMode = true;
    _uiEmeraldProgressBar = false;
    _uiMintLeaves = false;
    savePersisted();
    notifyListeners();
  }

  void applyPurelyStudioPreset() {
    final theme = kAllBuiltinDesignThemes.firstWhere(
      (t) => t.name == 'Purely Yogurt',
      orElse: () => kAllBuiltinDesignThemes.first,
    );
    _recordUndo();
    _activeDesignThemeName = theme.name;
    if (tokenSets.any((s) => s.name == theme.tokenSetName)) {
      _activeTokenSetName = theme.tokenSetName;
    }
    _dashboardBgColor = theme.canvasTop;
    _dashboardBgGradient = theme.canvasBottom;
    _dashboardFrameColor = theme.frameColor;
    _dashboardFontFamily = theme.fontFamily;
    _radiusDelta = theme.radiusDelta;
    _borderWidthDelta = theme.borderWidthDelta;
    _canvasShaderPresetIndex = 0;
    _uiCloudScallop = true;
    _uiBoundaryOverflow = true;
    _uiSquadBentoKpi = false;
    _uiDiagonalMarquee = false;
    _uiLimePillCta = false;
    _uiTwoToneHeaders = true;
    _uiRadialCallouts = true;
    _uiPurelyGlass = true;
    _uiAdvertiserStage = true;
    _uiPurelyFlavorCaps = true;
    _uiAuraPearlMode = false;
    _uiEmeraldProgressBar = false;
    savePersisted();
    notifyListeners();
  }

  void resetUiUxFeatures() {
    if (!anyUiUxFeatureActive) return;
    _recordUndo();
    _uiCloudScallop = false;
    _uiBoundaryOverflow = false;
    _uiSquadBentoKpi = false;
    _uiDiagonalMarquee = false;
    _uiLimePillCta = false;
    _uiTwoToneHeaders = false;
    _uiRadialCallouts = false;
    _uiPurelyGlass = false;
    _uiAdvertiserStage = false;
    _uiPurelyFlavorCaps = false;
    _uiAuraPearlMode = false;
    _uiEmeraldProgressBar = false;
    savePersisted();
    notifyListeners();
  }

  void toggleFeaturesPanel() {
    _featuresPanelOpen = !_featuresPanelOpen;
    if (_featuresPanelOpen) {
      _closeOtherDrawers(keepHistory: true);
      _recordDrawerOpen('features');
      _featuresPanelOpen = true;
    }
    notifyListeners();
  }

  /// Active visual language driving the entire dashboard canvas, pass card,
  /// KPI arches/pedestals, rail, and workspace — defaults to Açaí Berry Split
  /// on launch so the cloned poster design system renders immediately.
  List<StudioDesignTheme> get allDesignThemes =>
      List.unmodifiable([..._customDesignThemes, ...kAllBuiltinDesignThemes]);

  List<StudioDesignTheme> get customDesignThemes =>
      List.unmodifiable(_customDesignThemes);

  StudioDesignTheme get effectiveDesignTheme {
    if (_liveThemeDraft != null) return _liveThemeDraft!;
    final name = _activeDesignThemeName;
    if (name == null) return kAllBuiltinDesignThemes.first;
    return allDesignThemes.firstWhere(
      (t) => t.name == name,
      orElse: () => kAllBuiltinDesignThemes.first,
    );
  }

  /// Live-edits any property of the currently active theme (background colors,
  /// curve/stripe geometry, arch/neumorph/glass flags, fonts, radius/border)
  /// without mutating built-in presets until saved as a Custom Theme.
  void editActiveTheme(StudioDesignTheme Function(StudioDesignTheme) mutate) {
    _recordUndo();
    final base = effectiveDesignTheme;
    final next = mutate(base);
    _liveThemeDraft = next;
    _dashboardBgColor = next.canvasTop;
    _dashboardBgGradient = next.canvasBottom;
    _dashboardFrameColor = next.frameColor;
    _dashboardFontFamily = next.fontFamily;
    _radiusDelta = next.radiusDelta;
    _borderWidthDelta = next.borderWidthDelta;
    savePersisted();
    notifyListeners();
  }

  /// Saves the live-edited theme (or duplicates the active preset) as a
  /// persistent Custom Theme appearing at the top of the Themes toolbar.
  StudioDesignTheme saveCustomTheme({String? customName}) {
    _recordUndo();
    final base = effectiveDesignTheme;
    final rawName = (customName ?? '').trim();
    final targetName = rawName.isNotEmpty
        ? rawName
        : '${base.name.replaceFirst(RegExp(r' ★.*$'), '')} ★${_customDesignThemes.length + 1}';
    final saved = base.copyWith(
      name: targetName,
      subtitle: 'Custom · ${base.styleKind.name}',
      isCustom: true,
    );
    final idx = _customDesignThemes.indexWhere((t) => t.name == saved.name);
    if (idx >= 0) {
      _customDesignThemes[idx] = saved;
    } else {
      _customDesignThemes.insert(0, saved);
    }
    _activeDesignThemeName = saved.name;
    _liveThemeDraft = null;
    savePersisted();
    notifyListeners();
    return saved;
  }

  void deleteCustomTheme(String name) {
    final idx = _customDesignThemes.indexWhere((t) => t.name == name);
    if (idx < 0) return;
    _recordUndo();
    _customDesignThemes.removeAt(idx);
    if (_activeDesignThemeName == name) {
      _activeDesignThemeName = null;
      _liveThemeDraft = null;
    }
    savePersisted();
    notifyListeners();
  }

  void toggleQuickThemeTray() {
    _quickThemeTrayOpen = !_quickThemeTrayOpen;
    if (_quickThemeTrayOpen) {
      _closeOtherDrawers(keepQuickTheme: true, keepHistory: true);
      if (_enabled) _recordDrawerOpen('themes');
      _quickThemeTrayOpen = true;
    }
    notifyListeners();
  }

  void setDashboardFrameColor(int? color) {
    if (_dashboardFrameColor == color) return;
    _recordUndo();
    _dashboardFrameColor = color;
    savePersisted();
    notifyListeners();
  }

  void setDashboardFontFamily(String? fontFamily) {
    if (_dashboardFontFamily == fontFamily) return;
    _recordUndo();
    _dashboardFontFamily = fontFamily;
    savePersisted();
    notifyListeners();
  }

  /// Applies a full 1-tap reference visual language (canvas, poster geometry,
  /// Applies a dynamically decoded reference/Pinterest theme and stores it as
  /// the active live theme draft so it persists & syncs to User Edition.
  void applyDecodedReferenceTheme(
    StudioDesignTheme theme, {
    double? fontScale,
    double? radiusDelta,
  }) {
    applyDesignTheme(theme);
    _liveThemeDraft = theme;
    if (fontScale != null) {
      _fontScale = fontScale.clamp(0.75, 1.35);
    }
    if (radiusDelta != null) {
      _radiusDelta = radiusDelta.clamp(-6.0, 12.0);
    }
    savePersisted();
    notifyListeners();
  }

  /// Decodes any uploaded or Pinterest screenshot [imagePath] (adapting from
  /// [assumedSourceWidthDp], e.g., 420dp, down to the active viewport width),
  /// extracts palette + glass DNA, and applies it as a live editable theme.
  Future<DecodedReferenceDna?> decodeUploadedScreenshotToTheme(
    String imagePath, {
    double? assumedSourceWidthDp,
    bool preferGlass = true,
  }) async {
    try {
      final bytes = await File(imagePath).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 160);
      final frame = await codec.getNextFrame();
      final img = frame.image;
      final byteData = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (byteData == null) return null;
      final targetW = _viewport.width > 120 ? _viewport.width : 360.0;
      final dna = ReferenceUiDecoder.decodeRgbaToTheme(
        name: 'Decoded Ref UI',
        widthPx: img.width,
        heightPx: img.height,
        rgbaBytes: byteData.buffer.asUint8List(),
        targetWidthDp: targetW,
        assumedSourceWidthDp: assumedSourceWidthDp,
        preferGlass: preferGlass,
      );
      applyDecodedReferenceTheme(
        dna.theme,
        fontScale: dna.metrics.fontScale,
        radiusDelta: dna.metrics.radiusDelta,
      );
      return dna;
    } catch (_) {
      return null;
    }
  }

  /// frame, font, radius/border deltas, palette, pedestals, and rail/workspace
  /// look) across every card on the dashboard.
  void applyDesignTheme(StudioDesignTheme theme) {
    _recordUndo();
    _liveThemeDraft = null;
    if (_dashboardBgImage ==
            'assets/material_pack/inbox/PulseVault/shared_vault/prism_aura_wave_bg.png' &&
        theme.name != 'Prism Chrome Aura') {
      _dashboardBgImage = null;
      _backdropVeilOpacity = -1.0;
    }
    _activeDesignThemeName = theme.name;
    if (tokenSets.any((s) => s.name == theme.tokenSetName)) {
      _activeTokenSetName = theme.tokenSetName;
    }
    _dashboardBgColor = theme.canvasTop;
    _dashboardBgGradient = theme.canvasBottom;
    _dashboardFrameColor = theme.frameColor;
    _dashboardFontFamily = theme.fontFamily;
    _radiusDelta = theme.radiusDelta;
    _borderWidthDelta = theme.borderWidthDelta;
    _canvasShaderPresetIndex = 0;
    // The source reference is a library/preview asset. Applying a theme uses
    // its extracted visual language across the dashboard instead of stretching
    // the complete poster over the live UI. A verified transparent companion
    // is applied to the editable promotion art layer.
    if (theme.foregroundAsset != null) {
      final promo = overrideFor('PromoGfx');
      _setOverrideDirect(
        'PromoGfx',
        promo.copyWith(
          imageSource: theme.foregroundAsset,
          clearBgImageSource: true,
          hidden: false,
          locked: false,
          opacity: 1.0,
          imgOpacity: 1.0,
          cropTop: 0.0,
          cropBottom: 0.0,
          cropLeft: 0.0,
          cropRight: 0.0,
        ),
      );
    }

    // Feature-as-Theme routing: each theme carries its own clean UI/UX bundle
    // so changing themes transforms the full experience with zero visual clutter.
    if (theme.isGlassSurface && theme.name.toLowerCase().contains('frost')) {
      _uiCloudScallop = false;
      _uiBoundaryOverflow = true;
      _uiSquadBentoKpi = false;
      _uiDiagonalMarquee = false;
      _uiLimePillCta = false;
      _uiTwoToneHeaders = false;
      _uiRadialCallouts = false;
      _uiPurelyGlass = true;
      _uiAdvertiserStage = false;
      _uiPurelyFlavorCaps = false;
      _uiAuraPearlMode = true;
      _uiEmeraldProgressBar = false;
    } else if (theme.name == 'Training Floor Graphite') {
      _uiCloudScallop = false;
      _uiBoundaryOverflow = false;
      _uiSquadBentoKpi = false;
      _uiDiagonalMarquee = false;
      _uiLimePillCta = false;
      _uiTwoToneHeaders = false;
      _uiRadialCallouts = false;
      _uiPurelyGlass = false;
      _uiAdvertiserStage = false;
      _uiPurelyFlavorCaps = false;
      _uiAuraPearlMode = false;
      _uiEmeraldProgressBar = false;
    } else if (theme.name == 'Neon Leather Cyber' ||
        theme.name == 'Neon Iron' ||
        theme.name == 'Futuristic Ice Glass' ||
        theme.name == 'Cosmic Neon Glass' ||
        theme.name == 'Pearl Aurora Wave' ||
        theme.name == 'Neumorph Ice Blue') {
      _uiCloudScallop = false;
      _uiBoundaryOverflow = true;
      _uiSquadBentoKpi = false;
      _uiDiagonalMarquee = false;
      _uiLimePillCta = false;
      _uiTwoToneHeaders = false;
      _uiRadialCallouts = false;
      _uiPurelyGlass = true;
      _uiAdvertiserStage = true;
      _uiPurelyFlavorCaps = false;
      _uiAuraPearlMode = true;
      _uiEmeraldProgressBar = false;
    } else if (theme.name == 'Smoothie Arch Trio' ||
        theme.name == 'ICE POP Tri-Stripe') {
      _uiCloudScallop = false;
      _uiBoundaryOverflow = true;
      _uiSquadBentoKpi = false;
      _uiDiagonalMarquee = false;
      _uiLimePillCta = false;
      _uiTwoToneHeaders = false;
      _uiRadialCallouts = false;
      _uiPurelyGlass = false;
      _uiAdvertiserStage = false;
      _uiPurelyFlavorCaps = false;
      _uiAuraPearlMode = false;
      _uiEmeraldProgressBar = false;
    } else if (theme.name == 'Aura Pearl Glass') {
      _uiCloudScallop = false;
      _uiBoundaryOverflow = true;
      _uiSquadBentoKpi = false;
      _uiDiagonalMarquee = false;
      _uiLimePillCta = false;
      _uiTwoToneHeaders = false;
      _uiRadialCallouts = false;
      _uiPurelyGlass = true;
      _uiAdvertiserStage = true;
      _uiPurelyFlavorCaps = false;
      _uiAuraPearlMode = true;
      _uiEmeraldProgressBar = true;
    } else if (theme.name == 'Purely Yogurt') {
      _uiCloudScallop = true;
      _uiBoundaryOverflow = true;
      _uiSquadBentoKpi = false;
      _uiDiagonalMarquee = false;
      _uiLimePillCta = false;
      _uiTwoToneHeaders = true;
      _uiRadialCallouts = true;
      _uiPurelyGlass = true;
      _uiAdvertiserStage = true;
      _uiPurelyFlavorCaps = true;
      _uiAuraPearlMode = false;
      _uiEmeraldProgressBar = false;
    } else if (theme.name == 'HappiLoop Squad' ||
        theme.name == 'HappiLoop Cloud') {
      _uiCloudScallop = true;
      _uiBoundaryOverflow = true;
      _uiSquadBentoKpi = true;
      _uiDiagonalMarquee = false;
      _uiLimePillCta = true;
      _uiTwoToneHeaders = true;
      _uiRadialCallouts = true;
      _uiPurelyGlass = false;
      _uiAdvertiserStage = false;
      _uiPurelyFlavorCaps = false;
      _uiAuraPearlMode = false;
      _uiEmeraldProgressBar = false;
    } else if (theme.name == 'Spline 3D Bento') {
      _uiCloudScallop = false;
      _uiBoundaryOverflow = true;
      _uiSquadBentoKpi = false;
      _uiDiagonalMarquee = false;
      _uiLimePillCta = false;
      _uiTwoToneHeaders = false;
      _uiRadialCallouts = false;
      _uiPurelyGlass = true;
      _uiAdvertiserStage = false;
      _uiPurelyFlavorCaps = false;
      _uiAuraPearlMode = false;
      _uiEmeraldProgressBar = false;
    } else if (theme.name == 'Framer Motion Glass') {
      _uiCloudScallop = false;
      _uiBoundaryOverflow = false;
      _uiSquadBentoKpi = false;
      _uiDiagonalMarquee = false;
      _uiLimePillCta = false;
      _uiTwoToneHeaders = false;
      _uiRadialCallouts = false;
      _uiPurelyGlass = true;
      _uiAdvertiserStage = false;
      _uiPurelyFlavorCaps = false;
      _uiAuraPearlMode = false;
      _uiEmeraldProgressBar = false;
    } else if (theme.styleKind == PosterStyleKind.liquidGlassKit ||
        theme.styleKind == PosterStyleKind.frostedMosaicLime ||
        theme.styleKind == PosterStyleKind.leafVectorBanner ||
        theme.styleKind == PosterStyleKind.frostedMosaicCyan ||
        theme.styleKind == PosterStyleKind.recenterSoftDeck ||
        theme.styleKind == PosterStyleKind.waterDropGlass ||
        theme.styleKind == PosterStyleKind.velvetToneMirror) {
      _uiCloudScallop = false;
      _uiBoundaryOverflow = true;
      _uiSquadBentoKpi = false;
      _uiDiagonalMarquee = false;
      _uiLimePillCta = false;
      _uiTwoToneHeaders = false;
      _uiRadialCallouts = false;
      _uiPurelyGlass =
          theme.isGlassSurface ||
          theme.styleKind == PosterStyleKind.liquidGlassKit ||
          theme.styleKind == PosterStyleKind.waterDropGlass;
      _uiAdvertiserStage = false;
      _uiPurelyFlavorCaps = false;
      _uiAuraPearlMode = false;
      _uiEmeraldProgressBar =
          theme.styleKind == PosterStyleKind.recenterSoftDeck ||
          theme.styleKind == PosterStyleKind.frostedMosaicLime;
    } else {
      // Minimal, Porcelain, Obsidian, Emerald Pearl, Blinkit, Cobalt, & Shade Collections.
      _uiCloudScallop = false;
      _uiBoundaryOverflow = false;
      _uiSquadBentoKpi = false;
      _uiDiagonalMarquee = false;
      _uiLimePillCta = false;
      _uiTwoToneHeaders = false;
      _uiRadialCallouts = false;
      _uiPurelyGlass =
          theme.name == 'Porcelain Minimal' || theme.name == 'Emerald Pearl';
      _uiAdvertiserStage = false;
      _uiPurelyFlavorCaps = false;
      _uiAuraPearlMode = false;
      _uiEmeraldProgressBar = theme.name == 'Emerald Pearl';
    }
    // Clear stale manual color/tint overrides on theme-owned slots so the
    // selected theme's full palette applies cleanly across the whole dashboard,
    // while preserving uploaded images, custom copy, offsets, and clip settings.
    const themeSlotIds = <String>[
      'PassFrame',
      'TopActionRow',
      'CheckIn',
      'CheckIn:Title',
      'CheckIn:Time',
      'CheckIn:Sponsor',
      'Freeze',
      'Freeze:Title',
      'Freeze:Sub',
      'Freeze:Date',
      'Info',
      'Info:Name',
      'Info:Badge',
      'Info:Age',
      'Info:Gender',
      'Pay+Promo',
      'Pay+Promo:Label',
      'Pay+Promo:Val',
      'Pay+Promo:Sub',
      'Pay+Promo:OfferLead',
      'Pay+Promo:OfferVal',
      'Pay+Promo:OfferSub',
      'Pay+Promo:CTA',
      'Progress',
      'Progress:Bar',
      'Progress:Days',
      'Progress:Left',
      'Progress:Pct',
      'KPIStats',
      'Attend',
      'Attend:Label',
      'Attend:Val',
      'Workout',
      'Workout:Label',
      'Workout:Val',
      'PayKPI',
      'PayKPI:Label',
      'PayKPI:Val',
      'PayKPI:Due',
      'Body',
      'Body:Label',
      'Body:Val',
      'Rail',
      'Workspace',
    ];
    const mediaResetSlots = <String>{
      'PassFrame',
      'TopActionRow',
      'CheckIn',
      'Freeze',
      'Pay+Promo',
      'Workspace',
      'Rail',
    };
    for (final slotId in themeSlotIds) {
      final cur = _overrides[slotId];
      if (cur == null) continue;
      final clearMedia = !cur.locked && mediaResetSlots.contains(slotId);
      _setOverrideDirect(
        slotId,
        cur.copyWith(
          clearBgColor: true,
          clearBgGradient: true,
          clearBgGradientMid: true,
          clearBorderColor: true,
          clearShadowColor: true,
          clearSecondaryShadowColor: true,
          clearTextColor: true,
          clearTextGradient: true,
          clearFontFamily: true,
          clearCornerRadii: true,
          cornerFlares: false,
          mosaicTiles: false,
          leafGlassFrame: false,
          frostBlur: 0.0,
          bgWash: false,
          surfacePatternType: 0,
          clearPatternAccentColor: true,
          innerShadowBlur: 0.0,
          clearInnerShadowColor: true,
          outerGlowBlur: 0.0,
          clearOuterGlowColor: true,
          bevelIntensity: 0.0,
          glassDiagonalSheen: 0.0,
          rainbowEdgeGlow: 0.0,
          dividerShapeIndex: 0,
          clearDividerColor: true,
          clearBgImageSource: clearMedia,
          clearImageSource: clearMedia,
        ),
      );
    }
    if (theme.name == 'Crystal Suitcase Glass') {
      const bevelTile =
          'assets/material_pack/inbox/PulseVault/shared_vault/bevel_lavender_sky_tile.png';
      _dashboardBgImage = null;
      _backdropVeilOpacity = -1.0;
      _setOverrideDirect(
        'PassFrame',
        overrideFor('PassFrame').copyWith(
          bgColorValue: 0xD9E4F4FA,
          bgGradientValue: 0xB8C2DCE8,
          borderColorValue: 0xF5FFFFFF,
          borderWidth: 2.4,
          borderRadius: 24.0,
          bevelIntensity: 0.85,
          glassDiagonalSheen: 0.82,
          frostBlur: 12.0,
        ),
      );
      for (final cid in const ['CheckIn', 'Freeze', 'Pay+Promo', 'Progress']) {
        _setOverrideDirect(
          cid,
          overrideFor(cid).copyWith(
            bgColorValue: cid == 'Freeze' ? 0xD4BBE9FB : 0xD9E6F5FA,
            borderColorValue: 0xF0FFFFFF,
            borderWidth: 1.8,
            borderRadius: 20.0,
            bevelIntensity: 0.80,
            glassDiagonalSheen: 0.76,
            frostBlur: 10.0,
          ),
        );
      }
      for (final kid in const ['Attend', 'Workout', 'PayKPI', 'Body']) {
        _setOverrideDirect(
          kid,
          overrideFor(kid).copyWith(
            bgImageSource: bevelTile,
            bgColorValue: 0xCCE2F3FA,
            borderColorValue: 0xF2FFFFFF,
            borderWidth: 2.0,
            borderRadius: 20.0,
            bevelIntensity: 0.85,
            glassDiagonalSheen: 0.80,
            opacity: 0.96,
          ),
        );
      }
      for (final darkTxt in const [
        'CheckIn:Title',
        'CheckIn:Time',
        'Freeze:Title',
        'Freeze:Sub',
        'Freeze:Date',
        'Pay+Promo:Label',
        'Pay+Promo:Val',
        'Progress:Days',
        'Progress:Pct',
      ]) {
        _setOverrideDirect(
          darkTxt,
          overrideFor(darkTxt).copyWith(textColorValue: 0xFF0F172A),
        );
      }
      _setOverrideDirect(
        'Pay+Promo:Sub',
        overrideFor('Pay+Promo:Sub').copyWith(
          textColorValue: 0xFFFFFFFF,
          bgColorValue: 0xFF0F172A,
          opacity: 1.0,
        ),
      );
    } else if (theme.name == 'Smitton Electric Wire' ||
        theme.name == 'Prism Wire Fusion') {
      const cableProp =
          'assets/material_pack/inbox/PulseVault/shared_vault/smitton_cable_wrap_cutout.png';
      final isFusion = theme.name == 'Prism Wire Fusion';
      _dashboardBgImage = null;
      _backdropVeilOpacity = -1.0;
      _setOverrideDirect(
        'PassFrame',
        overrideFor('PassFrame').copyWith(
          bgColorValue: isFusion ? 0xE6EFF8FF : 0xFFFFFFFF,
          borderColorValue: isFusion ? 0xF5FFFFFF : 0xFFCBD5E1,
          borderWidth: isFusion ? 2.2 : 1.4,
          borderRadius: 22.0,
          bevelIntensity: isFusion ? 0.78 : 0.25,
          shadowBlur: 16.0,
        ),
      );
      _setOverrideDirect(
        'Pay+Promo',
        overrideFor('Pay+Promo').copyWith(
          bgColorValue: 0xFF0284C7,
          bgGradientValue: 0xFF0EA5E9,
          borderColorValue: 0xFFBAE6FD,
          borderWidth: 1.6,
          borderRadius: 20.0,
          shadowBlur: 16.0,
        ),
      );
      for (final whiteTxt in const [
        'Pay+Promo:Label',
        'Pay+Promo:Val',
        'Pay+Promo:Sub',
        'Pay+Promo:OfferLead',
      ]) {
        _setOverrideDirect(
          whiteTxt,
          overrideFor(whiteTxt).copyWith(
            textColorValue: 0xFFFFFFFF,
            bgColorValue: whiteTxt == 'Pay+Promo:Sub' ? 0xFF0F172A : null,
          ),
        );
      }
      _setOverrideDirect(
        'PromoGfx',
        overrideFor('PromoGfx').copyWith(
          imageSource: cableProp,
          clearBgImageSource: true,
          clipContent: false,
          shadowBlur: 14.0,
          scale: 0.94,
          dx: 6.0,
          dy: 4.0,
          opacity: 1.0,
        ),
      );
      _setOverrideDirect(
        'PayKPI',
        overrideFor('PayKPI').copyWith(
          bgColorValue: 0xFFF0F9FF,
          borderColorValue: 0xFF0284C7,
          borderWidth: 1.8,
          borderRadius: 20.0,
        ),
      );
      for (final k in const ['Attend', 'Workout', 'Body']) {
        _setOverrideDirect(
          k,
          overrideFor(k).copyWith(
            bgColorValue: isFusion ? 0xDDECF6FC : 0xFFFFFFFF,
            borderColorValue: isFusion ? 0xF0FFFFFF : 0xFFCBD5E1,
            borderWidth: isFusion ? 2.0 : 1.3,
            borderRadius: 18.0,
            bevelIntensity: isFusion ? 0.72 : 0.2,
          ),
        );
      }
    } else if (theme.name == 'Balance Boost Lime-Indigo' ||
        theme.name == 'Indigo Crystal Bento') {
      const jarProp =
          'assets/material_pack/inbox/PulseVault/shared_vault/balance_purple_jar_cutout.png';
      final isCrystalBento = theme.name == 'Indigo Crystal Bento';
      _dashboardBgImage = null;
      _backdropVeilOpacity = -1.0;
      _setOverrideDirect(
        'PassFrame',
        overrideFor('PassFrame').copyWith(
          bgColorValue: isCrystalBento ? 0xDE2B1867 : 0xFFF8F7FC,
          borderColorValue: isCrystalBento ? 0xB3BAE6FD : 0xFFDDF838,
          borderWidth: 2.0,
          borderRadius: 22.0,
          bevelIntensity: isCrystalBento ? 0.80 : 0.35,
          shadowBlur: 18.0,
          shadowColorValue: 0x552B1867,
        ),
      );
      for (final txtId in const [
        'Info:Name',
        'Info:Badge',
        'Info:Age',
        'Info:Gender',
        'Progress:Days',
        'Progress:Pct',
      ]) {
        _setOverrideDirect(
          txtId,
          overrideFor(
            txtId,
          ).copyWith(textColorValue: isCrystalBento ? 0xFFF8FAFC : 0xFF1E1046),
        );
      }
      _setOverrideDirect(
        'Pay+Promo',
        overrideFor('Pay+Promo').copyWith(
          bgColorValue: 0xFF3B1E8A,
          bgGradientValue: 0xFF5B21B6,
          borderColorValue: 0xFFDDF838,
          borderWidth: 1.6,
          borderRadius: 18.0,
          shadowBlur: 16.0,
        ),
      );
      for (final whiteTxt in const [
        'Pay+Promo:Label',
        'Pay+Promo:Val',
        'Pay+Promo:Sub',
        'Pay+Promo:OfferLead',
      ]) {
        _setOverrideDirect(
          whiteTxt,
          overrideFor(whiteTxt).copyWith(
            textColorValue: 0xFFFFFFFF,
            bgColorValue: whiteTxt == 'Pay+Promo:Sub' ? 0xFF1E1046 : null,
          ),
        );
      }
      _setOverrideDirect(
        'PromoGfx',
        overrideFor('PromoGfx').copyWith(
          imageSource: jarProp,
          clearBgImageSource: true,
          clipContent: false,
          shadowBlur: 16.0,
          shadowColorValue: 0x664C2A9B,
          opacity: 1.0,
        ),
      );
      for (final kid in const ['Attend', 'Workout', 'PayKPI', 'Body']) {
        final darkTile = isCrystalBento || kid == 'Attend' || kid == 'PayKPI';
        _setOverrideDirect(
          kid,
          overrideFor(kid).copyWith(
            bgColorValue: darkTile ? 0xEB3B1E8A : 0xFFF5F3FF,
            borderColorValue: darkTile ? 0xFFDDF838 : 0xFF4C2A9B,
            borderWidth: 1.8,
            borderRadius: 18.0,
            bevelIntensity: isCrystalBento ? 0.78 : 0.30,
            shadowBlur: 14.0,
            shadowColorValue: 0x4D4C2A9B,
          ),
        );
        final ink = darkTile ? 0xFFFFFFFF : 0xFF1E1046;
        final accentInk = darkTile ? 0xFFDDF838 : 0xFF3B1E8A;
        for (final sub in const [':Label', ':Val', ':Due', ':Offer']) {
          _setOverrideDirect(
            '$kid$sub',
            overrideFor(
              '$kid$sub',
            ).copyWith(textColorValue: sub == ':Offer' ? accentInk : ink),
          );
        }
      }
    } else if (theme.name == 'Ocean Capsule Liquid') {
      const oceanProp =
          'assets/material_pack/inbox/PulseVault/shared_vault/ocean_glass_capsule.png';
      _dashboardBgImage = null;
      _backdropVeilOpacity = -1.0;
      _setOverrideDirect(
        'PassFrame',
        overrideFor('PassFrame').copyWith(
          bgColorValue: 0xD9112B37,
          borderColorValue: 0xAA7DD3FC,
          borderWidth: 2.2,
          borderRadius: 26.0,
          bevelIntensity: 0.90,
          glassDiagonalSheen: 0.85,
        ),
      );
      _setOverrideDirect(
        'PromoGfx',
        overrideFor('PromoGfx').copyWith(
          imageSource: oceanProp,
          clearBgImageSource: true,
          clipContent: false,
          shadowBlur: 14.0,
          opacity: 1.0,
        ),
      );
    } else if (theme.name == 'Prism Chrome Aura') {
      const prismBg =
          'assets/material_pack/inbox/PulseVault/shared_vault/prism_aura_wave_bg.png';
      const prismPlate =
          'assets/material_pack/inbox/PulseVault/shared_vault/glossy_prism_plate.png';
      const bevelTile =
          'assets/material_pack/inbox/PulseVault/shared_vault/bevel_lavender_sky_tile.png';
      _dashboardBgImage = prismBg;
      _dashboardBgFit = 2;
      _dashboardBgOpacity = 1.0;
      _backdropVeilOpacity = 0.08;
      _backdropWaveOpacity = 0.0;
      _setOverrideDirect(
        'PassFrame',
        overrideFor('PassFrame').copyWith(
          bgImageSource: prismPlate,
          borderColorValue: 0xFFF472B6,
          borderWidth: 2.2,
          borderRadius: 24.0,
          opacity: 0.98,
          rainbowEdgeGlow: 0.65,
        ),
      );
      _setOverrideDirect(
        'KPIStats:StageBg',
        overrideFor(
          'KPIStats:StageBg',
        ).copyWith(bgImageSource: prismBg, opacity: 0.96),
      );
      _setOverrideDirect(
        'CheckIn',
        overrideFor('CheckIn').copyWith(
          bgColorValue: 0x6638BDF8,
          borderColorValue: 0xFFE0B0FF,
          borderWidth: 1.6,
          borderRadius: 20.0,
        ),
      );
      for (final cid in const ['CheckIn:Title', 'CheckIn:Time']) {
        _setOverrideDirect(
          cid,
          overrideFor(cid).copyWith(textColorValue: 0xFF0F172A),
        );
      }
      _setOverrideDirect(
        'Freeze',
        overrideFor('Freeze').copyWith(
          bgColorValue: 0x66C084FC,
          borderColorValue: 0xFF67E8F9,
          borderWidth: 1.6,
          borderRadius: 20.0,
        ),
      );
      for (final cid in const ['Freeze:Title', 'Freeze:Sub', 'Freeze:Date']) {
        _setOverrideDirect(
          cid,
          overrideFor(cid).copyWith(textColorValue: 0xFF0F172A),
        );
      }
      _setOverrideDirect(
        'Pay+Promo',
        overrideFor('Pay+Promo').copyWith(
          bgImageSource: prismPlate,
          borderColorValue: 0xFF38BDF8,
          borderWidth: 1.5,
          borderRadius: 18.0,
        ),
      );
      for (final pid in const ['Pay+Promo:Label', 'Pay+Promo:Val']) {
        _setOverrideDirect(
          pid,
          overrideFor(pid).copyWith(textColorValue: 0xFF0F172A),
        );
      }
      _setOverrideDirect(
        'Pay+Promo:Sub',
        overrideFor('Pay+Promo:Sub').copyWith(
          textColorValue: 0xFFFFFFFF,
          bgColorValue: 0xFF0F172A,
          opacity: 1.0,
        ),
      );
      _setOverrideDirect(
        'Progress',
        overrideFor('Progress').copyWith(
          bgColorValue: 0x4DC4B5FD,
          borderColorValue: 0xFF67E8F9,
          borderWidth: 1.4,
          borderRadius: 16.0,
        ),
      );
      for (final pg in const ['Progress:Days', 'Progress:Pct']) {
        _setOverrideDirect(
          pg,
          overrideFor(pg).copyWith(textColorValue: 0xFF0F172A),
        );
      }
      const kpiBorderCols = <String, int>{
        'Attend': 0xFFF472B6,
        'Workout': 0xFF38BDF8,
        'PayKPI': 0xFFF472B6,
        'Body': 0xFFA855F7,
      };
      for (final entry in kpiBorderCols.entries) {
        _setOverrideDirect(
          entry.key,
          overrideFor(entry.key).copyWith(
            bgImageSource: bevelTile,
            borderColorValue: entry.value,
            borderWidth: 1.8,
            borderRadius: 18.0,
            opacity: 0.96,
          ),
        );
      }
      _setOverrideDirect(
        'Portrait',
        overrideFor(
          'Portrait',
        ).copyWith(borderColorValue: 0xFFF472B6, borderWidth: 2.2),
      );
    }
    if (theme.isDarkPassCard) {
      final payOv = overrideFor('Pay+Promo');
      final hasStudioPayMedia =
          effectiveBgImage('Pay+Promo') != null ||
          effectiveImage('Pay+Promo', null) != null;
      final isDarkBuiltinBannerStyle =
          theme.styleKind == PosterStyleKind.cosmicNeonGlass ||
          theme.styleKind == PosterStyleKind.neonLeatherRibbon ||
          theme.styleKind == PosterStyleKind.neumorphIce ||
          theme.styleKind == PosterStyleKind.pearlAuroraWave ||
          theme.name == 'Purely Yogurt' ||
          theme.name == 'Aura Pearl Glass' ||
          theme.name == 'HappiLoop Squad' ||
          theme.styleKind == PosterStyleKind.emeraldPearl;
      final hasExplicitPayColor =
          payOv.bgColorValue != null || payOv.bgGradientValue != null;
      final explicitBgLum = hasExplicitPayColor
          ? ((Color(
                      payOv.bgColorValue ?? theme.accentPrimary,
                    ).computeLuminance() +
                    Color(
                      payOv.bgGradientValue ??
                          payOv.bgColorValue ??
                          theme.accentSecondary,
                    ).computeLuminance()) *
                0.5)
          : null;
      final themeAvgLum =
          (Color(theme.accentPrimary).computeLuminance() +
              Color(theme.accentSecondary).computeLuminance()) *
          0.5;
      final hasLightPayPlate =
          !hasStudioPayMedia &&
          (explicitBgLum != null
              ? explicitBgLum > 0.22
              : (!isDarkBuiltinBannerStyle && themeAvgLum > 0.22));
      if (!hasLightPayPlate) {
        for (final pid in const [
          'Pay+Promo:Label',
          'Pay+Promo:Val',
          'Pay+Promo:Sub',
          'Pay+Promo:OfferLead',
          // OfferVal sits on the bright yellow offer pill and must stay dark.
        ]) {
          final cur = overrideFor(pid);
          if (cur.textColorValue == null ||
              Color(cur.textColorValue!).computeLuminance() <= 0.55) {
            _setOverrideDirect(pid, cur.copyWith(textColorValue: 0xFFFFFFFF));
          }
        }
      }
    }
    final themeAnim = switch (theme.motionPreset) {
      StudioThemeMotionPreset.floatY => DebugAnimType.floatY,
      StudioThemeMotionPreset.glowPulse => DebugAnimType.glow,
      StudioThemeMotionPreset.parallaxSweep => DebugAnimType.slideX,
      StudioThemeMotionPreset.ribbonDrift => DebugAnimType.floatY,
      StudioThemeMotionPreset.productReveal => DebugAnimType.popScale,
      StudioThemeMotionPreset.arcGlow => DebugAnimType.glow,
      StudioThemeMotionPreset.none => DebugAnimType.none,
    };
    const artSlots = <String>[
      'Portrait:Art',
      'CheckIn:Art',
      'Freeze:Art',
      'Attend:Art',
      'Workout:Art',
      'PayKPI:Art',
      'Body:Art',
      'PromoGfx',
      'Info:Leaves',
      'FooterLeaves:L',
      'FooterLeaves:R',
    ];
    for (final slotId in artSlots) {
      final cur = _overrides[slotId];
      if (cur == null) continue;
      _setOverrideDirect(
        slotId,
        cur.copyWith(
          animType: themeAnim,
          bgAnimType: themeAnim,
          animSpeed: themeAnim == DebugAnimType.none ? 1.0 : 0.72,
          bgAnimSpeed: themeAnim == DebugAnimType.none ? 1.0 : 0.72,
        ),
      );
    }
    savePersisted();
    notifyListeners();
  }

  /// Spline 3D 1-tap perspective preset helper.
  void apply3DPreset(List<String> targets, String preset) {
    _recordUndo();
    for (final id in targets) {
      final cur = overrideFor(id);
      final next = switch (preset) {
        '3D Card' => cur.copyWith(
          tiltXDeg: 8.0,
          tiltYDeg: -10.0,
          shadowBlur: 18.0,
        ),
        'Iso Left' => cur.copyWith(
          tiltXDeg: 10.0,
          tiltYDeg: -18.0,
          shadowBlur: 20.0,
        ),
        'Iso Right' => cur.copyWith(
          tiltXDeg: 10.0,
          tiltYDeg: 18.0,
          shadowBlur: 20.0,
        ),
        'Hero Depth' => cur.copyWith(
          tiltXDeg: -6.0,
          tiltYDeg: 12.0,
          perspectiveDepth: 0.0024,
          shadowBlur: 24.0,
        ),
        _ => cur.copyWith(
          tiltXDeg: 0.0,
          tiltYDeg: 0.0,
          perspectiveDepth: 0.0016,
        ),
      };
      _setOverrideDirect(id, next);
    }
    savePersisted();
    notifyListeners();
  }

  /// Spline 3D Cloner tool: generates radial rings (`radial`) or structured
  /// geometric matrices (`grid`) of vector primitives on the canvas.
  List<StudioShape> cloneSplinePattern(String pattern) {
    _recordUndo();
    final created = <StudioShape>[];
    final cx = (_viewport.width / 2).clamp(120.0, 480.0);
    final cy = (_viewport.height * 0.42).clamp(140.0, 640.0);
    if (pattern == 'radial') {
      const count = 5;
      const radius = 58.0;
      const colors = [
        0xFF38BDF8,
        0xFFA855F7,
        0xFF10B981,
        0xFFF59E0B,
        0xFFF43F5E,
      ];
      for (var i = 0; i < count; i++) {
        final angle = -math.pi / 2 + i * 2 * math.pi / count;
        final id = 'Shape:star${_nextShapeSeq(StudioShapeKind.star)}';
        final shape = StudioShape(
          id: id,
          kind: StudioShapeKind.star,
          x: cx + radius * math.cos(angle) - 18,
          y: cy + radius * math.sin(angle) - 18,
          width: 36,
          height: 36,
          fillValue: colors[i % colors.length],
          fillGradientValue: 0xFFFFFFFF,
        );
        _shapes.add(shape);
        registerElement(id);
        created.add(shape);
      }
    } else {
      for (var r = 0; r < 2; r++) {
        for (var c = 0; c < 2; c++) {
          final id = 'Shape:ellipse${_nextShapeSeq(StudioShapeKind.ellipse)}';
          final shape = StudioShape(
            id: id,
            kind: StudioShapeKind.ellipse,
            x: cx - 44 + c * 48.0,
            y: cy - 44 + r * 48.0,
            width: 38,
            height: 38,
            fillValue: (r + c).isEven ? 0xFF0EA5E9 : 0xFF8B5CF6,
            glass: true,
          );
          _shapes.add(shape);
          registerElement(id);
          created.add(shape);
        }
      }
    }
    if (created.isNotEmpty) {
      _selectedId = created.last.id;
    }
    savePersisted();
    notifyListeners();
    return created;
  }

  /// Framer-style interactive motion + press feedback preset helper.
  void applyFramerMotionPreset(List<String> targets, String preset) {
    _recordUndo();
    for (final id in targets) {
      final cur = overrideFor(id);
      final next = switch (preset) {
        'Spring Pop' => cur.copyWith(
          animType: DebugAnimType.popScale,
          animSpeed: 1.25,
          pressScale: 0.92,
        ),
        'Float 3D' => cur.copyWith(
          animType: DebugAnimType.floatY,
          animSpeed: 1.0,
          pressScale: 0.95,
        ),
        'Breathe' => cur.copyWith(
          animType: DebugAnimType.breathe,
          animSpeed: 0.9,
          pressScale: 0.96,
        ),
        'Glow Pulse' => cur.copyWith(
          animType: DebugAnimType.glow,
          animSpeed: 1.1,
          pressScale: 0.94,
        ),
        'Appear Slide' => cur.copyWith(
          animType: DebugAnimType.slideUp,
          animSpeed: 1.35,
          motionCurveIndex: 2,
          animOnce: true,
        ),
        'Shimmer' => cur.copyWith(
          animType: DebugAnimType.shimmer,
          animSpeed: 1.15,
        ),
        _ => cur.copyWith(
          animType: DebugAnimType.none,
          animSpeed: 1.0,
          pressScale: 1.0,
          animOnce: false,
        ),
      };
      _setOverrideDirect(id, next);
    }
    savePersisted();
    notifyListeners();
  }

  /// Stage 4 Framer/Spline Scroll-3D Storytelling presets with Sticky Pause Range.
  void applyScrollStoryPreset(List<String> targets, String preset) {
    _recordUndo();
    for (final id in targets) {
      final cur = overrideFor(id);
      final next = switch (preset) {
        'Swim + Pause' => cur.copyWith(
          scrollStoryEnabled: true,
          scrollStartPx: 0.0,
          scrollEndPx: 260.0,
          scrollPauseStart: 0.35,
          scrollPauseEnd: 0.65,
          scrollEndDx: 28.0,
          scrollEndDy: 72.0,
          scrollEndScale: 0.88,
          scrollEndRotateY: 18.0,
          scrollEndRotateZ: 6.0,
          scrollEndOpacity: 0.95,
        ),
        '3D Orbit' => cur.copyWith(
          scrollStoryEnabled: true,
          scrollStartPx: 0.0,
          scrollEndPx: 240.0,
          scrollPauseStart: 0.30,
          scrollPauseEnd: 0.55,
          scrollEndDx: -18.0,
          scrollEndDy: 48.0,
          scrollEndScale: 1.12,
          scrollEndRotateY: -36.0,
          scrollEndRotateZ: -8.0,
          scrollEndOpacity: 1.0,
        ),
        'Sticky Dock' => cur.copyWith(
          scrollStoryEnabled: true,
          scrollStartPx: 20.0,
          scrollEndPx: 220.0,
          scrollPauseStart: 0.25,
          scrollPauseEnd: 0.75,
          scrollEndDx: 0.0,
          scrollEndDy: 96.0,
          scrollEndScale: 0.78,
          scrollEndRotateY: 0.0,
          scrollEndRotateZ: 0.0,
          scrollEndOpacity: 0.9,
        ),
        _ => cur.copyWith(
          scrollStoryEnabled: false,
          scrollStartPx: 0.0,
          scrollEndPx: 240.0,
          scrollPauseStart: 0.0,
          scrollPauseEnd: 0.0,
          scrollEndDx: 0.0,
          scrollEndDy: 0.0,
          scrollEndScale: 1.0,
          scrollEndRotateY: 0.0,
          scrollEndRotateZ: 0.0,
          scrollEndOpacity: 1.0,
        ),
      };
      _setOverrideDirect(id, next);
    }
    if (preset == 'Clear Story') {
      _studioScrollPreviewPx = 0.0;
    }
    savePersisted();
    notifyListeners();
  }

  /// Stage 4/5 Spline 3D Directional Light Azimuth & Extrude presets.
  void applyLightPreset(List<String> targets, String preset) {
    _recordUndo();
    for (final id in targets) {
      final cur = overrideFor(id);
      final next = switch (preset) {
        'Top-Left' => cur.copyWith(
          lightAzimuthDeg: 315.0,
          extrudeDepth: cur.extrudeDepth > 0.5 ? cur.extrudeDepth : 8.0,
          specularSheen: cur.specularSheen > 0.1 ? cur.specularSheen : 0.45,
        ),
        'Top-Right' => cur.copyWith(
          lightAzimuthDeg: 45.0,
          extrudeDepth: cur.extrudeDepth > 0.5 ? cur.extrudeDepth : 8.0,
          specularSheen: cur.specularSheen > 0.1 ? cur.specularSheen : 0.45,
        ),
        'Rim Back' => cur.copyWith(
          lightAzimuthDeg: 180.0,
          extrudeDepth: 12.0,
          fresnelRim: cur.fresnelRim > 0.1 ? cur.fresnelRim : 0.55,
        ),
        _ => cur.copyWith(lightAzimuthDeg: 315.0, extrudeDepth: 0.0),
      };
      _setOverrideDirect(id, next);
    }
    savePersisted();
    notifyListeners();
  }

  /// Framer Stagger Cascade Wave: applies staggered 0/90/180/270ms bouncy
  /// entrance across all 4 KPI cards (`Attend`, `Workout`, `PayKPI`, `Body`)
  /// plus legacy KPI alias keys for preset/test compatibility.
  void cascadeFramerKpiWave() {
    const kpiIds = ['Attend', 'Workout', 'PayKPI', 'Body'];
    const legacyKpiIds = ['AttendKPI', 'WorkoutKPI', 'PaymentKPI', 'BodyKPI'];
    _recordUndo();
    for (final list in const [kpiIds, legacyKpiIds]) {
      for (var i = 0; i < list.length; i++) {
        final id = list[i];
        _setOverrideDirect(
          id,
          overrideFor(id).copyWith(
            animType: DebugAnimType.slideUp,
            animSpeed: 1.3,
            motionCurveIndex: 2,
            animDelayMs: i * 90,
            animOnce: true,
            pressScale: 0.95,
          ),
        );
      }
    }
    savePersisted();
    notifyListeners();
  }

  /// Adobe XD / Figma 1-tap style token variant helper (Glass / Matte / Outline / Soft 3D).
  void applyQuickStyleVariant(List<String> targets, String variant) {
    _recordUndo();
    for (final id in targets) {
      final cur = overrideFor(id);
      final next = switch (variant) {
        'Glass' => cur.copyWith(
          bgColorValue: 0xCCFFFFFF,
          clearBgGradient: true,
          borderColorValue: 0x66FFFFFF,
          borderWidth: 1.0,
          borderRadius: 16.0,
          shadowBlur: 12.0,
          neumorph: false,
        ),
        'Matte Dark' => cur.copyWith(
          bgColorValue: 0xFF1E293B,
          bgGradientValue: 0xFF0F172A,
          borderColorValue: 0xFF334155,
          borderWidth: 1.0,
          borderRadius: 14.0,
          neumorph: false,
        ),
        'Outline' => cur.copyWith(
          clearBgColor: true,
          clearBgGradient: true,
          borderColorValue: 0xFF10B981,
          borderWidth: 1.5,
          borderRadius: 14.0,
          shadowBlur: 0.0,
          neumorph: false,
        ),
        _ => cur.copyWith(
          bgColorValue: 0xFFECF0F3,
          clearBgGradient: true,
          borderWidth: 0.0,
          borderRadius: 20.0,
          shadowBlur: 18.0,
          neumorph: true,
        ),
      };
      _setOverrideDirect(id, next);
    }
    savePersisted();
    notifyListeners();
  }

  /// Clears stale per-element overrides while keeping the active Design Theme.
  void resetElementOverridesKeepTheme() {
    _recordUndo();
    _overrides.clear();
    _shapes.clear();
    _selectedId = null;
    _multiSelected.clear();
    savePersisted();
    notifyListeners();
  }

  void resetDesignTheme() {
    if (_activeDesignThemeName == null &&
        _dashboardFrameColor == null &&
        _dashboardFontFamily == null &&
        _dashboardBgColor == null &&
        _dashboardBgGradient == null) {
      return;
    }
    _recordUndo();
    _activeDesignThemeName = null;
    _liveThemeDraft = null;
    _activeTokenSetName = kBuiltinTokenSets.first.name;
    _dashboardBgColor = null;
    _dashboardBgGradient = null;
    _dashboardFrameColor = null;
    _dashboardFontFamily = null;
    _radiusDelta = 0.0;
    _borderWidthDelta = 0.0;
    savePersisted();
    notifyListeners();
  }

  void _setOverrideDirect(String id, ElementOverride next) {
    if (next.isDefault) {
      _overrides.remove(id);
    } else {
      _overrides[id] = next;
    }
  }

  List<String> _themeChildTextIds(String targetId) {
    if (targetId == 'KPIStats') {
      return [
        for (final tile in const ['Attend', 'Workout', 'PayKPI', 'Body']) ...[
          '$tile:Label',
          '$tile:Val',
          '$tile:Due',
          '$tile:Offer',
          '$tile:Trend',
        ],
      ];
    }
    if (targetId == 'TopActionRow') {
      return const [
        'CheckIn:Title',
        'CheckIn:Time',
        'CheckIn:Sponsor',
        'Freeze:Title',
        'Freeze:Sub',
        'Freeze:Date',
        'Freeze:Days',
      ];
    }
    if (targetId == 'CheckIn') {
      return const [
        'CheckIn:Title',
        'CheckIn:Time',
        'CheckIn:Sponsor',
        'CheckIn:Icon',
        'CheckIn:Art',
        'CheckIn:Chevron',
      ];
    }
    if (targetId == 'Freeze') {
      return const ['Freeze:Title', 'Freeze:Sub', 'Freeze:Date', 'Freeze:Days'];
    }
    if (targetId == 'PassFrame') {
      return const [
        'CheckIn:Title',
        'CheckIn:Time',
        'CheckIn:Sponsor',
        'Freeze:Title',
        'Freeze:Sub',
        'Freeze:Date',
        'Freeze:Days',
        'StatusPill',
        'PlanPill',
        'Info:Name',
        'Info:Badge',
        'Info:Age',
        'Info:Gender',
        'Pay+Promo:Label',
        'Pay+Promo:Amt',
        'Pay+Promo:Sub',
        'Pay+Promo:OfferLead',
        'Pay+Promo:OfferVal',
        'Pay+Promo:OfferSub',
        'Pay+Promo:CTA',
        'Progress:Days',
        'Progress:Left',
        'Progress:Pct',
      ];
    }
    if (targetId == 'Attend' ||
        targetId == 'Workout' ||
        targetId == 'PayKPI' ||
        targetId == 'Body') {
      return [
        '$targetId:Label',
        '$targetId:Val',
        '$targetId:Due',
        '$targetId:Offer',
        '$targetId:Trend',
      ];
    }
    if (targetId == 'Portrait') {
      return const ['Portrait:Plate', 'Portrait:Art'];
    }
    if (targetId == 'Info') {
      return const ['Info:Name', 'Info:Badge', 'Info:Age', 'Info:Gender'];
    }
    return [
      for (final reg in _registeredIds)
        if (reg == targetId ||
            (reg.startsWith('$targetId:') &&
                !reg.endsWith(':Art') &&
                !reg.endsWith(':Wave') &&
                !reg.endsWith(':Gloss')))
          reg,
    ];
  }

  /// Applies a curated UI/UX [theme] to a single [targetId] (or component
  /// group like `KPIStats`, `TopActionRow`, `Info`, `Rail`, `PassFrame`,
  /// `Pay+Promo`, `Progress`, `Workspace`) using [mode]:
  /// `'all'`, `'bg'`, `'border'`, `'text'`, `'fx'`.
  void applyThemeToTarget(
    String targetId,
    StudioDesignTheme theme, {
    String mode = 'all',
  }) {
    _recordUndo();
    final applyAll = mode == 'all';
    final applyBg = applyAll || mode == 'bg';
    final applyBorder = applyAll || mode == 'border';
    final applyText = applyAll || mode == 'text';
    final applyFx = applyAll || mode == 'fx';

    ElementOverride patchBox(
      ElementOverride cur, {
      required int bgTop,
      int? bgBot,
      required int borderColor,
    }) {
      var next = cur;
      if (applyBg) {
        next = next.copyWith(
          bgColorValue: bgTop,
          bgGradientValue: bgBot,
          clearBgGradient: bgBot == null,
          bgStrength: 1.0,
        );
      }
      if (applyBorder) {
        next = next.copyWith(
          borderColorValue: borderColor,
          borderWidth: 1.5,
          borderRadius: (14.0 + theme.radiusDelta).clamp(6.0, 28.0),
        );
      }
      if (applyFx) {
        final isLeaf = theme.styleKind == PosterStyleKind.leafVectorBanner;
        final isMosaic =
            theme.styleKind == PosterStyleKind.frostedMosaicLime ||
            theme.styleKind == PosterStyleKind.frostedMosaicCyan;
        next = next.copyWith(
          neumorph: theme.useNeumorph,
          shadowBlur: theme.useNeumorph ? 10.0 : 12.0,
          shadowColorValue: theme.accentSecondary,
          secondaryShadowColorValue:
              theme.borderStyle == StudioBorderStyle.dualUnderGlow
              ? theme.accentPrimary
              : null,
          frostBlur: theme.surfaceStyle == StudioSurfaceStyle.glass
              ? 14.0
              : 0.0,
          cornerFlares:
              isLeaf || theme.styleKind == PosterStyleKind.waterDropGlass,
          leafGlassFrame: isLeaf,
          mosaicTiles: isMosaic,
          mosaicPaletteIndex:
              theme.styleKind == PosterStyleKind.frostedMosaicCyan
              ? 2
              : (theme.styleKind == PosterStyleKind.frostedMosaicLime ? 1 : 0),
          rTL: isLeaf ? 26.0 : null,
          rTR: isLeaf ? 2.0 : null,
          rBR: isLeaf ? 26.0 : null,
          rBL: isLeaf ? 2.0 : null,
        );
      }
      return next;
    }

    if (targetId == 'KPIStats') {
      const tiles = ['Attend', 'Workout', 'PayKPI', 'Body'];
      for (var i = 0; i < tiles.length; i++) {
        final tile = tiles[i];
        _setOverrideDirect(
          tile,
          patchBox(
            overrideFor(tile),
            bgTop: theme.kpiColors[i % theme.kpiColors.length],
            bgBot: theme.cardSurfaceBottom,
            borderColor: theme.cardBorder,
          ),
        );
      }
    } else if (targetId == 'TopActionRow') {
      _setOverrideDirect(
        'CheckIn',
        patchBox(
          overrideFor('CheckIn'),
          bgTop: theme.topLeftPillColors.first,
          bgBot: theme.topLeftPillColors.last,
          borderColor: theme.cardBorder,
        ),
      );
      _setOverrideDirect(
        'Freeze',
        patchBox(
          overrideFor('Freeze'),
          bgTop: theme.topRightPillColors.first,
          bgBot: theme.topRightPillColors.last,
          borderColor: theme.cardBorder,
        ),
      );
    } else if (targetId == 'Rail') {
      _setOverrideDirect(
        'Rail',
        patchBox(
          overrideFor('Rail'),
          bgTop: theme.railTop,
          bgBot: theme.railBottom,
          borderColor: theme.cardBorder,
        ),
      );
    } else if (targetId == 'Pay+Promo') {
      _setOverrideDirect(
        'Pay+Promo',
        patchBox(
          overrideFor('Pay+Promo'),
          bgTop: theme.accentPrimary,
          bgBot: theme.accentBadge,
          borderColor: theme.cardBorder,
        ),
      );
    } else {
      _setOverrideDirect(
        targetId,
        patchBox(
          overrideFor(targetId),
          bgTop: theme.cardSurfaceTop,
          bgBot: theme.cardSurfaceBottom,
          borderColor: theme.frameColor ?? theme.cardBorder,
        ),
      );
    }

    if (applyText) {
      final textInk = targetId == 'KPIStats'
          ? theme.kpiInk
          : targetId == 'Rail'
          ? theme.railText
          : theme.primaryInk;
      if (targetId == 'TopActionRow') {
        final leftMidLum =
            (Color(theme.topLeftPillColors.first).computeLuminance() +
                Color(theme.topLeftPillColors.last).computeLuminance()) *
            0.5;
        final leftInk = leftMidLum > 0.52 ? theme.primaryInk : 0xFFFFFFFF;
        for (final id in const ['CheckIn:Title', 'CheckIn:Time']) {
          _setOverrideDirect(
            id,
            overrideFor(id).copyWith(
              textColorValue: leftInk,
              fontFamily: theme.fontFamily,
              clearFontFamily: theme.fontFamily == null,
            ),
          );
        }
        final rightInk = theme.topRightPillDarkText ? 0xFF2B123F : 0xFFFFFFFF;
        for (final id in const ['Freeze:Title', 'Freeze:Sub', 'Freeze:Date']) {
          _setOverrideDirect(
            id,
            overrideFor(id).copyWith(
              textColorValue: rightInk,
              fontFamily: theme.fontFamily,
              clearFontFamily: theme.fontFamily == null,
            ),
          );
        }
      } else {
        for (final cid in _themeChildTextIds(targetId)) {
          _setOverrideDirect(
            cid,
            overrideFor(cid).copyWith(
              textColorValue: textInk,
              fontFamily: theme.fontFamily,
              clearFontFamily: theme.fontFamily == null,
            ),
          );
        }
        if (targetId == 'Rail') {
          _setOverrideDirect(
            'Rail',
            overrideFor('Rail').copyWith(
              textColorValue: theme.railText,
              fontFamily: theme.fontFamily,
              clearFontFamily: theme.fontFamily == null,
            ),
          );
        }
      }
    }
    savePersisted();
    notifyListeners();
  }

  void applyFontToTarget(String? targetId, String? fontFamily) {
    if (targetId == null) {
      setDashboardFontFamily(fontFamily);
      return;
    }
    _recordUndo();
    for (final id in <String>{targetId, ..._themeChildTextIds(targetId)}) {
      _setOverrideDirect(
        id,
        overrideFor(
          id,
        ).copyWith(fontFamily: fontFamily, clearFontFamily: fontFamily == null),
      );
    }
    savePersisted();
    notifyListeners();
  }

  /// Applies a single shade or 2-stop gradient across the global canvas or
  /// one or more selected targets (`Info`, `KPIStats`, `Rail`, `Pay+Promo`,
  /// `Progress`, `Progress:Bar`, etc.) respecting [mode] and [strength].
  void applyShadeColorToTargets(
    List<String?> targetIds,
    int colorValue, {
    int? gradientToValue,
    String mode = 'all',
    double strength = 1.0,
  }) {
    if (targetIds.isEmpty || targetIds.contains(null)) {
      applyShadeColorToTarget(
        null,
        colorValue,
        gradientToValue: gradientToValue,
        mode: mode,
        strength: strength,
      );
      if (targetIds.length <= 1) return;
    }
    _recordUndo();
    for (final tid in targetIds) {
      if (tid == null) continue;
      _applySingleTargetColor(
        tid,
        colorValue,
        gradientToValue: gradientToValue,
        mode: mode,
        strength: strength,
      );
    }
    savePersisted();
    notifyListeners();
  }

  /// Applies a single shade or 2-stop gradient across the global canvas or a
  /// specific target (`Info`, `KPIStats`, `Rail`, `Pay+Promo`, `Progress`, etc.)
  /// respecting [mode] (`all`, `bg`, `border`, `text`, `fx`).
  void applyShadeColorToTarget(
    String? targetId,
    int colorValue, {
    int? gradientToValue,
    String mode = 'all',
    double strength = 1.0,
  }) {
    _recordUndo();
    if (targetId == null) {
      if (mode == 'border') {
        _dashboardFrameColor = colorValue;
      } else {
        _dashboardBgColor = colorValue;
        _dashboardBgGradient =
            gradientToValue ??
            Color.lerp(Color(colorValue), Colors.black, 0.12)!.toARGB32();
        _dashboardBgOpacity = strength.clamp(0.2, 1.0);
      }
      savePersisted();
      notifyListeners();
      return;
    }
    _applySingleTargetColor(
      targetId,
      colorValue,
      gradientToValue: gradientToValue,
      mode: mode,
      strength: strength,
    );
    savePersisted();
    notifyListeners();
  }

  void _applySingleTargetColor(
    String targetId,
    int colorValue, {
    int? gradientToValue,
    String mode = 'all',
    double strength = 1.0,
  }) {
    final targets = switch (targetId) {
      'KPIStats' => const ['Attend', 'Workout', 'PayKPI', 'Body'],
      'TopActionRow' => const ['CheckIn', 'Freeze'],
      _ => [targetId],
    };
    final applyAll = mode == 'all';
    final applyBg = applyAll || mode == 'bg';
    final applyBorder = applyAll || mode == 'border';
    final applyText = mode == 'text';
    final applyFx = mode == 'fx';

    for (final tid in targets) {
      var ov = overrideFor(tid);
      if (applyBg) {
        ov = ov.copyWith(
          bgColorValue: colorValue,
          bgGradientValue: gradientToValue,
          clearBgGradient: gradientToValue == null,
          bgStrength: strength.clamp(0.05, 1.0),
        );
      }
      if (applyBorder) {
        ov = ov.copyWith(
          borderColorValue: colorValue,
          borderWidth: ov.borderWidth ?? 1.5,
        );
      }
      if (applyFx) {
        ov = ov.copyWith(shadowColorValue: colorValue, shadowBlur: 12.0);
      }
      if (applyText || (applyAll && tid == 'Rail')) {
        ov = ov.copyWith(textColorValue: colorValue);
      }
      _setOverrideDirect(tid, ov);
    }
    if (applyText) {
      for (final cid in _themeChildTextIds(targetId)) {
        _setOverrideDirect(
          cid,
          overrideFor(cid).copyWith(textColorValue: colorValue),
        );
      }
    }
  }

  /// Live intensity / border / glow manipulation for the active quick-theme
  /// selection without closing any control panel.
  void adjustTargetIntensity(
    List<String?> targetIds, {
    double? bgStrength,
    double? borderWidth,
    double? shadowBlur,
    double? borderRadius,
  }) {
    if (targetIds.isEmpty || targetIds.contains(null)) {
      if (bgStrength != null) _dashboardBgOpacity = bgStrength.clamp(0.2, 1.0);
      if (borderWidth != null) {
        _borderWidthDelta = (borderWidth - 1.4).clamp(-1.0, 3.6);
      }
      if (borderRadius != null) {
        _radiusDelta = (borderRadius - 14.0).clamp(-10.0, 14.0);
      }
      if (targetIds.length <= 1) {
        savePersisted();
        notifyListeners();
        return;
      }
    }
    for (final id in targetIds) {
      if (id == null) continue;
      final expanded = switch (id) {
        'KPIStats' => const ['Attend', 'Workout', 'PayKPI', 'Body'],
        'TopActionRow' => const ['CheckIn', 'Freeze'],
        _ => [id],
      };
      for (final tid in expanded) {
        final cur = overrideFor(tid);
        _setOverrideDirect(
          tid,
          cur.copyWith(
            bgStrength: bgStrength?.clamp(0.05, 1.0),
            borderWidth: borderWidth?.clamp(0.0, 5.0),
            shadowBlur: shadowBlur?.clamp(0.0, 28.0),
            borderRadius: borderRadius?.clamp(2.0, 32.0),
          ),
        );
      }
    }
    savePersisted();
    notifyListeners();
  }

  /// Syncs `clipContent` across both a card container (`Body`, `Attend`,
  /// `CheckIn`, `Freeze`) and its child `:Art` slot so uploaded or scaled art
  /// reliably stays inside the card rectangle when Clip Inside is chosen.
  void setSyncedClipContent(List<String> targets, bool clip) {
    _recordUndo();
    final expanded = <String>{...targets};
    var touchesKpi = false;
    for (final id in targets) {
      if (id.endsWith(':Art')) {
        final base = id.substring(0, id.length - 4);
        expanded.add(base);
        if (const ['Attend', 'Workout', 'PayKPI', 'Body'].contains(base)) {
          touchesKpi = true;
        }
      } else if (const [
        'Attend',
        'Workout',
        'PayKPI',
        'Body',
        'CheckIn',
        'Freeze',
        'Portrait',
      ].contains(id)) {
        expanded.add('$id:Art');
        if (const ['Attend', 'Workout', 'PayKPI', 'Body'].contains(id)) {
          touchesKpi = true;
        }
      }
    }
    if (!clip && touchesKpi) {
      expanded.add('KPIStats');
    }
    for (final id in expanded) {
      final cur = overrideFor(id);
      final nextLayers = cur.extraImages
          .map((l) => l.copyWith(clipInside: clip))
          .toList();
      _setOverrideDirect(
        id,
        cur.copyWith(
          clipContent: clip,
          clearClipEdges: true,
          bgInside: clip ? true : cur.bgInside,
          extraImages: nextLayers,
        ),
      );
    }
    savePersisted();
    notifyListeners();
  }

  /// Sets independent per-edge clip/overflow (`top`, `right`, `bottom`, `left`)
  /// across [targets] and paired `:Art` layers so artwork can overflow past
  /// only selected borders (e.g. Top + Left overflow, Bottom + Right clipped).
  void setPerEdgeClip(
    List<String> targets, {
    bool? top,
    bool? right,
    bool? bottom,
    bool? left,
  }) {
    _recordUndo();
    final expanded = <String>{...targets};
    for (final id in targets) {
      if (id.endsWith(':Art')) {
        expanded.add(id.substring(0, id.length - 4));
      } else if (const [
        'Attend',
        'Workout',
        'PayKPI',
        'Body',
        'CheckIn',
        'Freeze',
        'Portrait',
      ].contains(id)) {
        expanded.add('$id:Art');
      }
    }
    for (final id in expanded) {
      final cur = overrideFor(id);
      final base = cur.clipContent ?? true;
      final nTop = top ?? cur.clipTop ?? base;
      final nRight = right ?? cur.clipRight ?? base;
      final nBottom = bottom ?? cur.clipBottom ?? base;
      final nLeft = left ?? cur.clipLeft ?? base;
      final anyOverflow = !nTop || !nRight || !nBottom || !nLeft;
      final nextLayers = cur.extraImages
          .map((l) => l.copyWith(clipInside: !anyOverflow))
          .toList();
      _setOverrideDirect(
        id,
        cur.copyWith(
          clipContent: !anyOverflow,
          clipTop: nTop,
          clipRight: nRight,
          clipBottom: nBottom,
          clipLeft: nLeft,
          extraImages: nextLayers,
        ),
      );
    }
    savePersisted();
    notifyListeners();
  }

  /// Promotes graphic [targets] (and any child `:Art` / `+Layer` images) to
  /// sit in front (`zLayer: 1`, `aboveContent: true`) with overflow enabled, and
  /// unclips enclosing pass containers so cutouts (e.g., `PromoGfx` Camel or
  /// KPI art) can overlap borders cleanly in 1 tap.
  void promoteFrontOverflow(List<String> targets) {
    _recordUndo();
    final expanded = <String>{...targets};
    for (final id in targets) {
      if (id.endsWith(':Art')) {
        expanded.add(id.substring(0, id.length - 4));
      } else if (id == 'PromoGfx' || id == 'Pay+Promo') {
        expanded.addAll(const ['PromoGfx', 'Pay+Promo', 'PassFrame']);
      } else if (const [
        'Attend',
        'Workout',
        'PayKPI',
        'Body',
        'CheckIn',
        'Freeze',
        'Portrait',
      ].contains(id)) {
        expanded.add('$id:Art');
      }
    }
    for (final id in expanded) {
      final cur = overrideFor(id);
      final isShell = id == 'Pay+Promo' || id == 'PassFrame';
      final nextLayers = cur.extraImages
          .map((l) => l.copyWith(aboveContent: true, clipInside: false))
          .toList();
      _setOverrideDirect(
        id,
        cur.copyWith(
          zLayer: isShell ? cur.zLayer : 1,
          clipContent: false,
          extraImages: nextLayers,
        ),
      );
    }
    savePersisted();
    notifyListeners();
  }

  /// Pushes graphic [targets] (and `+Layer` images) behind content and clips
  /// them inside their host box bounds.
  void demoteBehindClip(List<String> targets) {
    _recordUndo();
    final expanded = <String>{...targets};
    for (final id in targets) {
      if (id.endsWith(':Art')) {
        expanded.add(id.substring(0, id.length - 4));
      }
    }
    for (final id in expanded) {
      final cur = overrideFor(id);
      final nextLayers = cur.extraImages
          .map((l) => l.copyWith(aboveContent: false, clipInside: true))
          .toList();
      _setOverrideDirect(
        id,
        cur.copyWith(
          zLayer: -1,
          clipContent: true,
          bgInside: true,
          extraImages: nextLayers,
        ),
      );
    }
    savePersisted();
    notifyListeners();
  }

  void resetTargetStyling(String targetId) {
    _recordUndo();
    final ids = <String>{
      targetId,
      ..._themeChildTextIds(targetId),
      if (targetId == 'KPIStats') ...const [
        'Attend',
        'Workout',
        'PayKPI',
        'Body',
      ],
      if (targetId == 'TopActionRow') ...const ['CheckIn', 'Freeze'],
    };
    for (final id in ids) {
      _overrides.remove(id);
    }
    savePersisted();
    notifyListeners();
  }

  void setZLayer(String id, int zLayer) {
    final cur = overrideFor(id);
    updateElement(id, cur.copyWith(zLayer: zLayer.clamp(-1, 1)));
  }

  /// Pseudo-element id for the tappable dashboard canvas background
  /// (owner b67): tapping truly empty canvas selects it so its
  /// colour/gradient/image properties open like any component.
  static const String canvasBgId = 'DashboardBg';
  String? get dashboardBgImage => _dashboardBgImage;
  int get dashboardBgFit => _dashboardBgFit;
  double get dashboardBgOpacity => _dashboardBgOpacity;
  int get canvasShaderPresetIndex => _canvasShaderPresetIndex;
  double get canvasShaderOpacity => _canvasShaderOpacity;
  bool get backdropWavesVisible => _backdropWavesVisible;
  double get backdropWaveOpacity => _backdropWaveOpacity;
  double get backdropVeilOpacity => _backdropVeilOpacity;
  double get backdropWaveHeight => _backdropWaveHeight;
  double get backdropCurveSwing => _backdropCurveSwing;
  bool get spotlightEnabled => _spotlightEnabled;
  double get spotlightX => _spotlightX;
  double get spotlightY => _spotlightY;
  double get spotlightRadius => _spotlightRadius;
  int get spotlightColor => _spotlightColor;
  double get spotlightOpacity => _spotlightOpacity;

  void setBackdropWavesVisible(bool visible) {
    if (_backdropWavesVisible == visible) return;
    _recordUndo();
    _backdropWavesVisible = visible;
    savePersisted();
    notifyListeners();
  }

  void toggleBackdropWavesVisible() =>
      setBackdropWavesVisible(!_backdropWavesVisible);

  void setBackdropWaveOpacity(double value) {
    final next = value.clamp(0.0, 1.0);
    if ((_backdropWaveOpacity - next).abs() < 0.005) return;
    _recordUndo();
    _backdropWaveOpacity = next;
    savePersisted();
    notifyListeners();
  }

  void setBackdropVeilOpacity(double value) {
    final next = value < 0 ? -1.0 : value.clamp(0.0, 0.95);
    if ((_backdropVeilOpacity - next).abs() < 0.005) return;
    _recordUndo();
    _backdropVeilOpacity = next;
    savePersisted();
    notifyListeners();
  }

  void setBackdropWaveHeight(double value) {
    final next = value < 0 ? -1.0 : value.clamp(0.02, 0.78);
    if ((_backdropWaveHeight - next).abs() < 0.005) return;
    _recordUndo();
    _backdropWaveHeight = next;
    savePersisted();
    notifyListeners();
  }

  void setBackdropCurveSwing(double value) {
    final next = value > 500 ? 999.0 : value.clamp(-0.6, 0.6);
    if ((_backdropCurveSwing - next).abs() < 0.005) return;
    _recordUndo();
    _backdropCurveSwing = next;
    savePersisted();
    notifyListeners();
  }

  /// Converts the static PosterBackdropPainter curves into individually
  /// selectable, draggable, resizable & deletable behind-canvas curve layers
  /// (`zLayer: -1`) and hides the hardcoded backdrop painter.
  List<StudioShape> convertBackdropWavesToEditableLayers() {
    _recordUndo();
    final t = effectiveDesignTheme;
    final w = (_viewport.width > 120 ? _viewport.width : 360.0);
    final h = (_viewport.height > 200 ? _viewport.height : 780.0);
    final topWave = StudioShape(
      id: 'Shape:backdrop_top_wave_${_shapes.length + 1}',
      kind: StudioShapeKind.wave,
      x: 0.0,
      y: 0.0,
      width: w,
      height: (h * 0.24).clamp(110.0, 220.0),
      fillValue: Color(t.accentPrimary).toARGB32(),
      fillGradientValue: Color(t.accentSecondary).toARGB32(),
      strokeValue: 0xFFFFFFFF,
      strokeWidth: 1.4,
      pointsCount: 4,
      waveAmplitude: 0.28,
      zLayer: -1,
      opacity: 0.42,
      rotationDeg: 180.0,
    );
    final botWave = StudioShape(
      id: 'Shape:backdrop_bot_wave_${_shapes.length + 2}',
      kind: StudioShapeKind.wave,
      x: 0.0,
      y: (h * 0.78).clamp(420.0, h - 100.0),
      width: w,
      height: (h * 0.22).clamp(110.0, 210.0),
      fillValue: Color(t.accentSecondary).toARGB32(),
      fillGradientValue: Color(t.accentPrimary).toARGB32(),
      strokeValue: 0xFFFFFFFF,
      strokeWidth: 1.4,
      pointsCount: 4,
      waveAmplitude: 0.26,
      zLayer: -1,
      opacity: 0.45,
    );
    _shapes.addAll([topWave, botWave]);
    registerElement(topWave.id);
    registerElement(botWave.id);
    _backdropWavesVisible = false;
    _selectedId = topWave.id;
    _panelExpanded = true;
    savePersisted();
    notifyListeners();
    return [topWave, botWave];
  }

  /// Dynamic glass surface alpha for dashboard cards, honoring per-element
  /// `glassOpacity` and `frostBlur` so Transparency & Frost sliders visibly
  /// reveal the wallpaper behind any card.
  double surfaceAlphaFor(String id, {double baseAlpha = 0.88}) {
    final ov = overrideFor(id);
    if (ov.bgStrength != null) {
      return (baseAlpha * ov.bgStrength!).clamp(0.0, 1.0);
    }
    if (ov.glassOpacity < 0.99) {
      return ov.glassOpacity.clamp(0.04, 0.96);
    }
    if (ov.frostBlur > 0.1) {
      return (baseAlpha * (1.0 - (ov.frostBlur / 26.0).clamp(0.0, 0.74))).clamp(
        0.08,
        0.94,
      );
    }
    return baseAlpha;
  }

  /// Resolves the dashboard-wide font family (including dynamic `gf:*` Google
  /// Fonts) cleanly for fallback `DefaultTextStyle` inheritance.
  TextStyle resolveDashboardTextStyle(TextStyle base) {
    final fam = _dashboardFontFamily;
    if (fam == null || fam.isEmpty) return base;
    if (fam.startsWith('gf:')) {
      final gfName = fam.substring(3).trim();
      if (gfName.isEmpty) return base;
      try {
        if (_isFlutterTestEnv) {
          GoogleFonts.config.allowRuntimeFetching = false;
          final ok = GoogleFonts.asMap().containsKey(gfName);
          return base.copyWith(fontFamily: ok ? gfName : base.fontFamily);
        }
        final gf = GoogleFonts.getFont(gfName, fontWeight: base.fontWeight);
        return base.copyWith(
          fontFamily: gf.fontFamily,
          fontFamilyFallback: gf.fontFamilyFallback,
        );
      } catch (_) {
        return base.copyWith(fontFamily: gfName);
      }
    }
    return base.copyWith(fontFamily: fam);
  }

  void setSpotlight({
    bool? enabled,
    double? x,
    double? y,
    double? radius,
    int? color,
    double? opacity,
  }) {
    if (enabled != null) _spotlightEnabled = enabled;
    if (x != null) _spotlightX = x.clamp(0.0, 1.0);
    if (y != null) _spotlightY = y.clamp(0.0, 1.0);
    if (radius != null) _spotlightRadius = radius.clamp(0.2, 1.4);
    if (color != null) _spotlightColor = color;
    if (opacity != null) _spotlightOpacity = opacity.clamp(0.05, 0.95);
    savePersisted();
    notifyListeners();
  }

  Future<void> loadBundledAssets() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final images = manifest.listAssets().where((path) {
        final lower = path.toLowerCase();
        const pulsePrefix = 'assets/material_pack/inbox/pulsevault/';
        final relative = lower.startsWith(pulsePrefix)
            ? lower.substring(pulsePrefix.length)
            : '';
        final isOwnerBatch = relative.startsWith('owner_reference_batch/');
        return lower.startsWith(pulsePrefix) &&
            (isOwnerBatch || !relative.contains('/')) &&
            (lower.endsWith('.png') ||
                lower.endsWith('.webp') ||
                lower.endsWith('.jpg') ||
                lower.endsWith('.jpeg') ||
                lower.endsWith('.gif'));
      }).toList()..sort();
      _bundledAssets
        ..clear()
        ..addAll(images);
      notifyListeners();
    } catch (_) {
      _bundledAssets
        ..clear()
        ..addAll(kBundledStudioAssets);
      notifyListeners();
    }
  }

  void _recordUndo({bool force = false}) {
    final now = DateTime.now();
    if (_editTransactionOpen) {
      _redoHistory.clear();
      _lastUndoAt = now;
      return;
    }
    if (!force &&
        _lastUndoAt != null &&
        now.difference(_lastUndoAt!) < const Duration(milliseconds: 500)) {
      _lastUndoAt = now;
      _redoHistory.clear();
      return;
    }
    final snapshot = exportJson();
    if (_undoHistory.isNotEmpty && _undoHistory.last == snapshot) return;
    _undoHistory.add(snapshot);
    _lastUndoAt = now;
    if (_undoHistory.length > 60) _undoHistory.removeAt(0);
    _redoHistory.clear();
  }

  void beginEditTransaction() {
    if (_editTransactionOpen) return;
    _undoHistory.add(exportJson());
    if (_undoHistory.length > 60) _undoHistory.removeAt(0);
    _redoHistory.clear();
    _lastUndoAt = DateTime.now();
    _editTransactionOpen = true;
  }

  void endEditTransaction() => _editTransactionOpen = false;

  void clearUndoThrottleForProbe() {
    _editTransactionOpen = false;
    _lastUndoAt = null;
  }

  void undo() {
    endEditTransaction();
    if (_undoHistory.isEmpty) return;
    _redoHistory.add(exportJson());
    _restoreSnapshot(_undoHistory.removeLast());
  }

  void redo() {
    endEditTransaction();
    if (_redoHistory.isEmpty) return;
    _undoHistory.add(exportJson());
    _restoreSnapshot(_redoHistory.removeLast());
  }

  void _restoreSnapshot(String snapshot) {
    _lastUndoAt = null;
    final decoded = jsonDecode(snapshot) as Map<String, dynamic>;
    _applySpecMap(decoded, restorePages: true);
    savePersisted();
    notifyListeners();
  }

  /// Applies a decoded spec map (globals + elements + shapes). Pages are
  /// only replaced when [restorePages] is set (load/undo), so loading a
  /// saved page never loses the other saved pages.
  void _applySpecMap(
    Map<String, dynamic> decoded, {
    required bool restorePages,
  }) {
    _fontScale = (decoded['fontScale'] as num?)?.toDouble() ?? 1.0;
    _borderWidthDelta =
        (decoded['borderWidthDelta'] as num?)?.toDouble() ?? 0.0;
    _radiusDelta = (decoded['radiusDelta'] as num?)?.toDouble() ?? 0.0;
    _graphicScale = (decoded['graphicScale'] as num?)?.toDouble() ?? 1.0;
    _graphicOffsetX = (decoded['graphicOffsetX'] as num?)?.toDouble() ?? 0.0;
    _graphicOffsetY = (decoded['graphicOffsetY'] as num?)?.toDouble() ?? 0.0;
    _animSpeed = (decoded['animSpeed'] as num?)?.toDouble() ?? 1.0;
    _topStripHeightDelta =
        ((decoded['topStripHeightDelta'] as num?)?.toDouble() ?? 0.0).clamp(
          0.0,
          40.0,
        );
    _paymentHeightDelta =
        (decoded['paymentHeightDelta'] as num?)?.toDouble() ?? 0.0;
    _kpiHeightDelta = (decoded['kpiHeightDelta'] as num?)?.toDouble() ?? 0.0;
    _railWidthDelta = (decoded['railWidthDelta'] as num?)?.toDouble() ?? 0.0;
    _showBottomPromoBanner =
        (decoded['showBottomPromoBanner'] as bool?) ?? false;
    _wireframeMode = (decoded['wireframeMode'] as bool?) ?? false;
    _simpleCreativeMode = (decoded['simpleMode'] as bool?) ?? false;
    _studioDeviceProfile =
        ((decoded['studioDeviceProfile'] as num?)?.toInt() ?? 0).clamp(0, 3);
    _previewWidth = _widthForDeviceProfile(_studioDeviceProfile);
    _uiCloudScallop = (decoded['uiCloudScallop'] as bool?) ?? false;
    _uiBoundaryOverflow = (decoded['uiBoundaryOverflow'] as bool?) ?? true;
    _uiSquadBentoKpi = (decoded['uiSquadBentoKpi'] as bool?) ?? false;
    _uiDiagonalMarquee = (decoded['uiDiagonalMarquee'] as bool?) ?? false;
    _uiLimePillCta = (decoded['uiLimePillCta'] as bool?) ?? false;
    _uiTwoToneHeaders = (decoded['uiTwoToneHeaders'] as bool?) ?? false;
    _uiRadialCallouts = (decoded['uiRadialCallouts'] as bool?) ?? false;
    _uiPurelyGlass = (decoded['uiPurelyGlass'] as bool?) ?? true;
    _uiAdvertiserStage = (decoded['uiAdvertiserStage'] as bool?) ?? true;
    _uiPurelyFlavorCaps = (decoded['uiPurelyFlavorCaps'] as bool?) ?? false;
    _uiAuraPearlMode = (decoded['uiAuraPearlMode'] as bool?) ?? true;
    _uiEmeraldProgressBar = (decoded['uiEmeraldProgressBar'] as bool?) ?? false;
    _uiMintLeaves = (decoded['uiMintLeaves'] as bool?) ?? false;
    _dashboardBgColor = (decoded['dashboardBgColor'] as num?)?.toInt();
    _dashboardBgGradient = (decoded['dashboardBgGradient'] as num?)?.toInt();
    _dashboardFrameColor = (decoded['dashboardFrameColor'] as num?)?.toInt();
    _dashboardFontFamily = decoded['dashboardFontFamily'] as String?;
    _activeDesignThemeName = decoded['activeDesignThemeName'] as String?;
    _darkDashboardMigrationDone =
        decoded['darkDashboardMigrationDone'] as bool? ?? false;
    _designMigrationVersion =
        (decoded['designMigrationVersion'] as num?)?.toInt() ?? 0;
    _dashboardBgImage = decoded['dashboardBgImage'] as String?;
    _dashboardBgFit = ((decoded['dashboardBgFit'] as num?)?.toInt() ?? 0).clamp(
      0,
      2,
    );
    _dashboardBgOpacity =
        ((decoded['dashboardBgOpacity'] as num?)?.toDouble() ?? 1.0).clamp(
          0.2,
          1.0,
        );
    _canvasShaderPresetIndex =
        ((decoded['canvasShaderPreset'] as num?)?.toInt() ?? 0).clamp(0, 10);
    _canvasShaderOpacity =
        ((decoded['canvasShaderOpacity'] as num?)?.toDouble() ?? 0.36).clamp(
          0.08,
          0.92,
        );
    _backdropWavesVisible = (decoded['backdropWavesVisible'] as bool?) ?? true;
    _backdropWaveOpacity =
        ((decoded['backdropWaveOpacity'] as num?)?.toDouble() ?? 1.0).clamp(
          0.0,
          1.0,
        );
    _backdropVeilOpacity =
        (decoded['backdropVeilOpacity'] as num?)?.toDouble() ?? -1.0;
    _backdropWaveHeight =
        (decoded['backdropWaveHeight'] as num?)?.toDouble() ?? -1.0;
    _backdropCurveSwing =
        (decoded['backdropCurveSwing'] as num?)?.toDouble() ?? 999.0;
    _activeMenuPresetId = decoded['activeMenuPresetId'] as String?;
    _menuIndicatorStyle =
        (decoded['menuIndicatorStyle'] as String?) ?? 'capsule';
    _menuPillRadius = ((decoded['menuPillRadius'] as num?)?.toDouble() ?? 12.0)
        .clamp(4.0, 28.0);
    _menuPillTop = (decoded['menuPillTop'] as num?)?.toInt();
    _menuPillBottom = (decoded['menuPillBottom'] as num?)?.toInt();
    _menuPillBorder = (decoded['menuPillBorder'] as num?)?.toInt();
    _menuActiveText = (decoded['menuActiveText'] as num?)?.toInt();
    _spotlightEnabled = decoded['spotOn'] as bool? ?? false;
    _spotlightX = ((decoded['spotX'] as num?)?.toDouble() ?? 0.5).clamp(
      0.0,
      1.0,
    );
    _spotlightY = ((decoded['spotY'] as num?)?.toDouble() ?? 0.36).clamp(
      0.0,
      1.0,
    );
    _spotlightRadius = ((decoded['spotR'] as num?)?.toDouble() ?? 0.65).clamp(
      0.2,
      1.4,
    );
    _spotlightColor = decoded['spotC'] as int? ?? 0xFFB8382A;
    _spotlightOpacity = ((decoded['spotOp'] as num?)?.toDouble() ?? 0.52).clamp(
      0.05,
      0.95,
    );
    _overrides.clear();
    final elements = decoded['elements'] as Map<String, dynamic>?;
    if (elements != null) {
      const protectedCoreIds = <String>{
        'Attend',
        'Workout',
        'PayKPI',
        'Body',
        'KPIStats',
        'CheckIn',
        'Freeze',
        'Profile',
        'Membership',
        'Pay+Promo',
      };
      for (final entry in elements.entries) {
        if (entry.value is Map<String, dynamic>) {
          var ov = ElementOverride.fromJson(
            entry.value as Map<String, dynamic>,
          );
          if (protectedCoreIds.contains(entry.key) &&
              (ov.blur > 2.0 || ov.opacity < 0.25)) {
            ov = ov.copyWith(
              blur: 0.0,
              frostBlur: ov.frostBlur > 0.1
                  ? ov.frostBlur
                  : ov.blur.clamp(4.0, 12.0),
              opacity: ov.opacity < 0.25 ? 1.0 : ov.opacity,
              hidden: false,
            );
          }
          _overrides[entry.key] = ov;
        }
      }
    }
    _userParents.clear();
    final rawParents = decoded['parents'] as Map<String, dynamic>?;
    if (rawParents != null) {
      for (final entry in rawParents.entries) {
        if (entry.value is String) {
          _userParents[entry.key] = entry.value as String;
        }
      }
    }
    _loadShapesFrom(decoded);
    _customTokenSets.clear();
    final rawTokens = decoded['tokenSets'] as List<dynamic>?;
    if (rawTokens != null) {
      for (final item in rawTokens) {
        if (item is Map<String, dynamic>) {
          final set = StudioTokenSet.fromJson(item);
          if (set.colors.isNotEmpty &&
              !kBuiltinTokenSets.any((b) => b.name == set.name)) {
            _customTokenSets.add(set);
          }
        }
      }
    }
    _customDesignThemes.clear();
    final rawCustomThemes = decoded['customThemes'] as List<dynamic>?;
    if (rawCustomThemes != null) {
      for (final item in rawCustomThemes) {
        if (item is Map<String, dynamic>) {
          _customDesignThemes.add(StudioDesignTheme.fromJson(item));
        }
      }
    }
    final rawDraft = decoded['liveThemeDraft'];
    _liveThemeDraft = rawDraft is Map<String, dynamic>
        ? StudioDesignTheme.fromJson(rawDraft)
        : null;
    final activeName = decoded['activeTokenSet'] as String?;
    _activeTokenSetName =
        (activeName != null && tokenSets.any((set) => set.name == activeName))
        ? activeName
        : kBuiltinTokenSets.first.name;
    if (restorePages) {
      final rawPages = decoded['pages'] as Map<String, dynamic>?;
      _pages.clear();
      if (rawPages != null) {
        for (final entry in rawPages.entries) {
          if (entry.value is String) _pages[entry.key] = entry.value as String;
        }
      }
    }
    final rawPro = decoded['proEcosystem'];
    if (rawPro is Map<String, dynamic>) {
      _activeVariableModeId =
          rawPro['variableModeId']?.toString() ?? 'midnight';
      _xdAutoAnimateMs = ((rawPro['xdAutoAnimateMs'] as num?)?.toInt() ?? 320)
          .clamp(120, 1200);
      _isolateBreakpointOverrides = rawPro['isolateBreakpoints'] == true;
      _commentPins.clear();
      if (rawPro['commentPins'] is List) {
        for (final item in rawPro['commentPins'] as List) {
          final parsed = ProCommentPin.fromJson(item);
          if (parsed != null) _commentPins.add(parsed);
        }
      }
      _eventRules.clear();
      if (rawPro['eventRules'] is List) {
        for (final item in rawPro['eventRules'] as List) {
          final parsed = ProEventRule.fromJson(item);
          if (parsed != null) _eventRules.add(parsed);
        }
      }
    }
  }

  ElementOverride overrideFor(String id) =>
      _overrides[id] ?? const ElementOverride();

  Size? sizeFor(String id) => _measuredSizes[id];

  void registerElement(String id) {
    if (!_registeredIds.contains(id)) {
      _registeredIds.add(id);
    }
    // Build order stands in for paint order: outer tags register before their
    // children and later siblings register after earlier ones, so ordering by
    // this counter reproduces the front-to-back stack used for hit testing.
    _buildOrder.putIfAbsent(id, () => _orderSeq++);
  }

  /// Every tag reports its global rect after layout. Together they let the
  /// edit-mode barrier resolve a tap without the dashboard's own buttons,
  /// scroll views or navigation ever seeing the pointer.
  Rect? rectFor(String id) => _measuredRects[id];

  void reportRect(String id, Rect rect) {
    registerElement(id);
    _measuredRects[id] = rect;
  }

  final Map<String, int> _rectOwners = {};

  /// Tags claim their label for as long as they are mounted, so a stale rect
  /// from a page that has been replaced can never steal a tap from the page
  /// currently on screen.
  void claimElement(String id) {
    _rectOwners[id] = (_rectOwners[id] ?? 0) + 1;
  }

  void releaseElement(String id) {
    final count = (_rectOwners[id] ?? 0) - 1;
    if (count > 0) {
      _rectOwners[id] = count;
      return;
    }
    _rectOwners.remove(id);
    _measuredRects.remove(id);
    _measuredSizes.remove(id);
    _lockChipRects.remove(id);
  }

  void reportLockChipRect(String id, Rect? rect) {
    if (rect == null) {
      _lockChipRects.remove(id);
    } else {
      _lockChipRects[id] = rect;
    }
  }

  void reportSize(String id, Size size) {
    registerElement(id);
    if (_measuredSizes[id] != size) {
      _measuredSizes[id] = size;
      if (_selectedId == id) _selectedSize = size;
    }
  }

  String effectiveText(String id, String fallback) {
    final ov = _overrides[id];
    final custom = ov?.textOverride;
    final raw = (custom != null && custom.isNotEmpty) ? custom : fallback;
    return (ov?.textUpper ?? false) ? raw.toUpperCase() : raw;
  }

  IconData effectiveIcon(String id, IconData fallback) {
    return _overrides[id]?.resolvedIcon ?? fallback;
  }

  /// Owner b71/b134: which BoxFit an art slot should use. Mode 0 (auto)
  /// uses `BoxFit.contain` so product cutouts never get top-cropped/clipped;
  /// modes 1/2/3 force cover/contain/fill explicitly.
  BoxFit artFitFor(String tagId) {
    final artMode = overrideFor('$tagId:Art').imgFitMode;
    final mode = artMode != 0 ? artMode : overrideFor(tagId).imgFitMode;
    if (mode == 1) return BoxFit.cover;
    if (mode == 2) return BoxFit.contain;
    if (mode == 3) return BoxFit.fill;
    return BoxFit.contain;
  }

  String? effectiveImage(String id, String? fallback) {
    final ov = _overrides[id];
    if (ov == null) return fallback;
    if (ov.hidden || ov.imageSource == '') return null;
    return ov.imageSource ?? fallback;
  }

  String? effectiveBgImage(String id) {
    final src = _overrides[id]?.bgImageSource;
    return (src != null && src.isNotEmpty) ? src : null;
  }

  /// Owner b84: a component's own background image can be Cover /
  /// Contain / Stretch, exactly like the global canvas image.
  BoxFit resolvedBgFit(String id) {
    switch (overrideFor(id).bgImageFit) {
      case 1:
        return BoxFit.contain;
      case 2:
        return BoxFit.fill;
      default:
        return BoxFit.cover;
    }
  }

  /// Renders either a bundled asset or a phone-uploaded local file image.
  Widget buildResolvedImage(
    String id,
    String fallbackAsset, {
    Key? key,
    BoxFit fit = BoxFit.contain,
    AlignmentGeometry alignment = Alignment.center,
    double? width,
    double? height,
    bool backgroundSlot = false,
  }) {
    final src = backgroundSlot
        ? effectiveBgImage(id)
        : effectiveImage(id, fallbackAsset);
    if (src == null || src.isEmpty) {
      return const SizedBox.shrink();
    }
    final image = buildStudioRawImage(
      source: src,
      fallbackAsset: fallbackAsset,
      key: key,
      fit: fit,
      alignment: alignment,
      width: width,
      height: height,
      shrinkOnError: backgroundSlot,
    );
    return backgroundSlot ? image : _withArtImageTransform(id, image);
  }

  /// Applies front/art image FX (zoom, shift, directional crop, flip, rotate,
  /// opacity, blur, feather fade, tint) on every rendered image slot.
  Widget _withArtImageTransform(String id, Widget image) {
    final ov = overrideFor(id);
    if (ov.imgScale == 1.0 &&
        ov.imgDx == 0.0 &&
        ov.imgDy == 0.0 &&
        !ov.imgFlipH &&
        !ov.imgFlipV &&
        ov.imgOpacity >= 0.999 &&
        ov.imgBlur <= 0.05 &&
        ov.imgRotationDeg.abs() <= 0.05 &&
        ov.imgFeatherFade <= 0.01 &&
        ov.imgTintColorValue == null &&
        ov.cropTop <= 0.001 &&
        ov.cropBottom <= 0.001 &&
        ov.cropLeft <= 0.001 &&
        ov.cropRight <= 0.001) {
      return image;
    }
    return applyStudioImageFx(
      child: image,
      scale: ov.imgScale,
      dx: ov.imgDx,
      dy: ov.imgDy,
      opacity: ov.imgOpacity,
      blur: ov.imgBlur,
      rotationDeg: ov.imgRotationDeg,
      flipH: ov.imgFlipH,
      flipV: ov.imgFlipV,
      cropTop: ov.cropTop,
      cropBottom: ov.cropBottom,
      cropLeft: ov.cropLeft,
      cropRight: ov.cropRight,
      tintColorValue: ov.imgTintColorValue,
      featherFade: ov.imgFeatherFade,
      brightness: ov.imgBrightness,
      contrast: ov.imgContrast,
      saturation: ov.imgSaturation,
      temperature: ov.imgTemperature,
      vignette: ov.imgVignette,
      invert: ov.imgInvert,
      filterPreset: ov.imgFilterPreset,
    );
  }

  /// Owner b101: components jo apni image khud render karte hain
  /// (product art slots, portrait, promo popouts). Baaki sab ke liye
  /// front slot generic layer se paint hota hai, taaki asset tap ka
  /// result hamesha dikhe — "kuch nahi hua" wala bug khatam.
  static const _selfRenderingImageIds = <String>{
    'Attend',
    'Workout',
    'PayKPI',
    'Body',
    'Portrait',
    'Portrait:Plate',
    'PerfAd',
    'PromoGfx',
    'Spark',
    'PassFrame',
    'TopActionRow',
    'CheckIn',
    'Freeze',
    'Pay+Promo',
  };

  static const _selfRenderingBgIds = <String>{
    'PassFrame',
    'TopActionRow',
    'Attend',
    'Workout',
    'PayKPI',
    'Body',
    'Pay+Promo',
    'CheckIn',
    'Freeze',
  };

  bool rendersOwnImage(String id) =>
      id.endsWith(':Art') || _selfRenderingImageIds.contains(id);

  bool rendersOwnBgImage(String id) =>
      id.endsWith(':Art') || _selfRenderingBgIds.contains(id);

  /// Classifies an element into `'image'`, `'text'`, `'icon'`, or `'box'`
  /// so tapping it automatically opens the matching editor controls.
  String targetKindFor(String id) {
    final ov = overrideFor(id);
    if (id.endsWith(':Art') ||
        id.endsWith(':Img') ||
        id.endsWith(':Wave') ||
        id.endsWith(':ShellBg') ||
        id == 'Store:HeroImg' ||
        id.contains(':PickArt:') ||
        id.contains(':WeekArt:') ||
        id.endsWith(':Leaves') ||
        id.startsWith('FooterLeaves:') ||
        id == 'Portrait' ||
        id == 'PromoGfx') {
      return 'image';
    }
    if (id.startsWith('Shape:')) {
      if (ov.extraImages.isNotEmpty ||
          (ov.imageSource != null && ov.imageSource!.isNotEmpty) ||
          (ov.bgImageSource != null && ov.bgImageSource!.isNotEmpty)) {
        return 'image';
      }
      final shape = shapeById(id);
      if (shape != null &&
          (shape.kind == StudioShapeKind.text || shape.text.isNotEmpty)) {
        return 'text';
      }
    }
    const textSuffixes = <String>{
      ':Title',
      ':Time',
      ':Sub',
      ':Date',
      ':Days',
      ':Name',
      ':Badge',
      ':Age',
      ':Gender',
      ':Label',
      ':Trend',
      ':Val',
      ':Due',
      ':Amt',
      ':Offer',
      ':OfferLead',
      ':OfferVal',
      ':OfferSub',
      ':Pct',
      ':Left',
      ':Text',
    };
    for (final s in textSuffixes) {
      if (id.endsWith(s)) return 'text';
    }
    if (id.endsWith(':Icon') ||
        id.endsWith(':Chevron') ||
        id == 'Pay+Promo:Wallet' ||
        id == 'Progress:Crown' ||
        id == 'BellBadge' ||
        id == 'UpdatesBell') {
      return 'icon';
    }
    if (ov.extraImages.isNotEmpty ||
        (ov.imageSource != null && ov.imageSource!.isNotEmpty) ||
        (ov.bgImageSource != null && ov.bgImageSource!.isNotEmpty)) {
      return 'image';
    }
    return 'box';
  }

  /// Generic FRONT image layer. Container/shell ke andar (child ke
  /// peeche) paint hota hai, isliye text readable rehta hai; fit/zoom/
  /// nudge/crop/blur/fade studio ke Img/Anim controls se aata hai.
  Widget buildImageLayer(String id, {double radius = 0.0}) {
    final ov = overrideFor(id);
    final src = ov.imageSource;
    if (src == null || src.isEmpty) return const SizedBox.shrink();
    final raw = buildResolvedImage(
      id,
      '',
      fit: studioImageFitForMode(ov.imgFitMode),
      alignment: Alignment.center,
    );
    final img = (id.endsWith(':Art') || id == 'Portrait' || id == 'PromoGfx')
        ? raw
        : applyStudioImageFx(
            child: raw,
            scale: ov.imgScale,
            dx: ov.imgDx,
            dy: ov.imgDy,
            opacity: (ov.imgOpacity * ov.bgOpacity).clamp(0.02, 1.0),
            blur: ov.imgBlur,
            rotationDeg: ov.imgRotationDeg,
            flipH: ov.imgFlipH,
            flipV: ov.imgFlipV,
            cropTop: ov.cropTop,
            cropBottom: ov.cropBottom,
            cropLeft: ov.cropLeft,
            cropRight: ov.cropRight,
            tintColorValue: ov.imgTintColorValue,
            featherFade: ov.imgFeatherFade,
            brightness: ov.imgBrightness,
            contrast: ov.imgContrast,
            saturation: ov.imgSaturation,
            temperature: ov.imgTemperature,
            vignette: ov.imgVignette,
            invert: ov.imgInvert,
            filterPreset: ov.imgFilterPreset,
          );
    final child = IgnorePointer(child: img);
    return Positioned.fill(
      child: (ov.clipContent ?? true) && radius > 0
          ? ClipRRect(borderRadius: BorderRadius.circular(radius), child: child)
          : child,
    );
  }

  /// Owner b101: on-screen lock chip ka single entry point.
  void toggleElementLock(String id) {
    final ov = overrideFor(id);
    updateElement(id, ov.copyWith(locked: !ov.locked));
  }

  /// Owner b86 + b139: shared background-image layer for EVERY component
  /// (including self-rendering shells like `CheckIn` & `Freeze`) — supports
  /// zoom, shift, fade/opacity, feather fade, real Gaussian blur, directional
  /// crop, flip, rotation, tint, clip/overflow, and loop/entrance animations.
  Widget buildBgLayer(String id, {double radius = 0.0}) {
    final ov = overrideFor(id);
    if (effectiveBgImage(id) == null) return const SizedBox.shrink();
    final raw = buildResolvedImage(
      id,
      '',
      fit: resolvedBgFit(id),
      backgroundSlot: true,
    );
    final img = applyStudioImageFx(
      child: raw,
      scale: ov.bgScale,
      dx: ov.bgDx,
      dy: ov.bgDy,
      opacity: ov.bgOpacity,
      blur: ov.bgBlur,
      rotationDeg: ov.bgRotationDeg,
      flipH: ov.bgFlipH,
      flipV: ov.bgFlipV,
      cropTop: ov.bgCropTop,
      cropBottom: ov.bgCropBottom,
      cropLeft: ov.bgCropLeft,
      cropRight: ov.bgCropRight,
      tintColorValue: ov.bgTintColorValue,
      featherFade: ov.bgFeatherFade,
      animType: ov.bgAnimType,
      animSpeed: ov.bgAnimSpeed,
      brightness: ov.imgBrightness,
      contrast: ov.imgContrast,
      saturation: ov.imgSaturation,
      temperature: ov.imgTemperature,
      vignette: ov.imgVignette,
      invert: ov.imgInvert,
      filterPreset: ov.imgFilterPreset,
    );
    final child = IgnorePointer(child: img);
    final selectableChild = DebugBoundsTag(
      label: '$id:ShellBg',
      isGraphic: true,
      color: const Color(0xFF0EA5E9),
      child: child,
    );
    if (ov.bgInside && radius > 0) {
      return Positioned.fill(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: selectableChild,
        ),
      );
    }
    return Positioned.fill(child: selectableChild);
  }

  /// Renders independent multi-image layers (`extraImages`) attached to [id],
  /// filtered by [aboveContent] (behind component text vs floating over content).
  List<Widget> buildExtraImageLayers(
    String id, {
    required bool aboveContent,
    double radius = 0.0,
  }) {
    final layers = overrideFor(id).extraImages;
    if (layers.isEmpty) return const [];
    final out = <Widget>[];
    for (final layer in layers) {
      if (layer.hidden ||
          layer.aboveContent != aboveContent ||
          layer.source.isEmpty) {
        continue;
      }
      final raw = buildStudioRawImage(
        source: layer.source,
        fit: studioImageFitForMode(layer.fitMode),
        alignment: Alignment.center,
        shrinkOnError: true,
      );
      final fx = applyStudioImageFx(
        child: raw,
        scale: layer.scale,
        dx: layer.dx,
        dy: layer.dy,
        opacity: layer.opacity,
        blur: layer.blur,
        rotationDeg: layer.rotationDeg,
        flipH: layer.flipH,
        flipV: layer.flipV,
        cropTop: layer.cropTop,
        cropBottom: layer.cropBottom,
        cropLeft: layer.cropLeft,
        cropRight: layer.cropRight,
        tintColorValue: layer.tintColorValue,
        featherFade: layer.featherFade,
        borderWidth: layer.borderWidth,
        borderColorValue: layer.borderColorValue,
        borderRadius: layer.borderRadius,
        animType: layer.animType,
        animSpeed: layer.animSpeed,
        pressScale: layer.pressScale,
        brightness: layer.brightness,
        contrast: layer.contrast,
        saturation: layer.saturation,
        temperature: layer.temperature,
        vignette: layer.vignette,
        invert: layer.invert,
        filterPreset: layer.filterPreset,
      );
      final interactive = layer.pressScale < 0.999
          ? fx
          : IgnorePointer(child: fx);
      out.add(
        Positioned.fill(
          key: ValueKey('studio-layer-$id-${layer.id}'),
          child: layer.clipInside && radius > 0
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: interactive,
                )
              : interactive,
        ),
      );
    }
    return out;
  }

  void toggleEnabled() {
    _enabled = !_enabled;
    if (!_enabled) {
      _panelExpanded = false;
      _assetsTrayOpen = false;
      _layersPanelOpen = false;
      _positionPanelOpen = false;
      _canvaRailIndex = -1;
      _canvaResizeOpen = false;
      _uploadProgress = null;
      _uploadStatusText = null;
      _proToolsPanelOpen = false;
      _motionPanelOpen = false;
      _quickTransformDockOpen = false;
      _toolBarHidden = false;
      _canvasZoomEnabled = false;
      _canvasZoomScale = 1.0;
      _closeOtherDrawers();
    }
    notifyListeners();
  }

  void toggleEditMode() {
    _editMode = !_editMode;
    notifyListeners();
  }

  void toggleGrid() {
    _showGrid = !_showGrid;
    notifyListeners();
  }

  void toggleBounds() {
    _showBounds = !_showBounds;
    notifyListeners();
  }

  void toggleShowAllTags() {
    _showAllTags = !_showAllTags;
    notifyListeners();
  }

  void toggleCanvasZoom() {
    _canvasZoomEnabled = !_canvasZoomEnabled;
    notifyListeners();
  }

  void _closeOtherDrawers({
    bool keepQuickTheme = false,
    bool keepHistory = false,
    bool keepCanvaRail = false,
  }) {
    _panelExpanded = false;
    _assetsTrayOpen = false;
    _layersPanelOpen = false;
    _positionPanelOpen = false;
    _canvaResizeOpen = false;
    _shapesPanelOpen = false;
    _refKitsPanelOpen = false;
    _pagesPanelOpen = false;
    _featuresPanelOpen = false;
    _proToolsPanelOpen = false;
    _codePanelOpen = false;
    _aiPanelOpen = false;
    _pinterestPanelOpen = false;
    _focusedToolTrayOpen = false;
    _teamPanelOpen = false;
    _motionPanelOpen = false;
    _menuPanelOpen = false;
    _panelMinimized = false;
    if (!keepQuickTheme) _quickThemeTrayOpen = false;
    if (!keepCanvaRail) _canvaRailIndex = -1;
    if (!keepHistory) _activeDrawerId = null;
  }

  /// Auto-dodges/collapses any open Studio drawer or floating inspector sheet
  /// so autonomous cursor edits to [targetId] stay clearly visible instead of
  /// being occluded behind chrome panels.
  String? dodgeObstructionsForTarget(String targetId) {
    final hadDrawer =
        _canvaRailIndex >= 0 ||
        _panelExpanded ||
        _assetsTrayOpen ||
        _layersPanelOpen ||
        _positionPanelOpen ||
        _focusedToolTrayOpen ||
        _teamPanelOpen ||
        _aiPanelOpen ||
        _pinterestPanelOpen ||
        _shapesPanelOpen ||
        _refKitsPanelOpen ||
        _pagesPanelOpen ||
        _featuresPanelOpen ||
        _proToolsPanelOpen ||
        _codePanelOpen ||
        _motionPanelOpen ||
        _menuPanelOpen ||
        _quickThemeTrayOpen ||
        _canvaResizeOpen;
    if (!hadDrawer) return null;
    final closedTab = _canvaRailIndex >= 0
        ? 'Canva drawer'
        : 'open Studio menu';
    _closeOtherDrawers();
    _canvaRailIndex = -1;
    notifyListeners();
    return 'Dodged $closedTab for $targetId';
  }

  void togglePanel() {
    _panelExpanded = !_panelExpanded;
    if (_panelExpanded) {
      _closeOtherDrawers(keepHistory: true);
      _recordDrawerOpen('inspector');
      _panelExpanded = true;
    }
    notifyListeners();
  }

  void toggleShapesPanel() {
    _shapesPanelOpen = !_shapesPanelOpen;
    if (_shapesPanelOpen) {
      _closeOtherDrawers(keepHistory: true);
      _recordDrawerOpen('shapes');
      _shapesPanelOpen = true;
    }
    notifyListeners();
  }

  void toggleRefKitsPanel() {
    _refKitsPanelOpen = !_refKitsPanelOpen;
    if (_refKitsPanelOpen) {
      _closeOtherDrawers(keepHistory: true);
      _recordDrawerOpen('ref_kits');
      _refKitsPanelOpen = true;
    }
    notifyListeners();
  }

  void selectRefKit(int index, {bool openDrawer = true, int? section}) {
    _selectedRefKitIndex = index.clamp(0, kOwnerRefKits9.length - 1);
    if (section != null) {
      _refKitsInitialSection = section.clamp(0, 4);
    }
    if (openDrawer) {
      _closeOtherDrawers(keepHistory: true);
      _recordDrawerOpen('ref_kits');
      _refKitsPanelOpen = true;
    }
    notifyListeners();
  }

  void open51BoardsStudio({int? boardIndex}) {
    if (boardIndex != null) {
      _selectedBoard51Index = boardIndex.clamp(
        0,
        kOwner51VisualBoards.length - 1,
      );
    }
    _refKitsInitialSection = 1;
    _closeOtherDrawers(keepHistory: true);
    _recordDrawerOpen('ref_kits');
    _refKitsPanelOpen = true;
    notifyListeners();
  }

  void selectBoard51(int index) {
    _selectedBoard51Index = index.clamp(0, kOwner51VisualBoards.length - 1);
    notifyListeners();
  }

  void toggleMotionPanel() {
    _motionPanelOpen = !_motionPanelOpen;
    if (_motionPanelOpen) {
      _closeOtherDrawers(keepHistory: true);
      _recordDrawerOpen('motion');
      _motionPanelOpen = true;
    }
    notifyListeners();
  }

  void toggleMenuPanel() {
    _menuPanelOpen = !_menuPanelOpen;
    if (_menuPanelOpen) {
      _closeOtherDrawers(keepHistory: true);
      _recordDrawerOpen('menus');
      _menuPanelOpen = true;
    }
    notifyListeners();
  }

  /// Applies a curated CodePen / Pinterest / Quick-Commerce [StudioMenuPreset]
  /// to the vertical Navigation Rail (`Rail`) and its active pill indicator.
  void applyMenuPreset(StudioMenuPreset preset) {
    _recordUndo();
    _activeMenuPresetId = preset.id;
    _menuIndicatorStyle = preset.indicatorStyle;
    _menuPillRadius = preset.pillRadius;
    _menuPillTop = preset.pillTop;
    _menuPillBottom = preset.pillBottom;
    _menuPillBorder = preset.pillBorder;
    _menuActiveText = preset.activeIconText;
    _railWidthDelta = (preset.railWidth - 62.0).clamp(-16.0, 26.0);
    final cur = overrideFor('Rail');
    _setOverrideDirect(
      'Rail',
      cur.copyWith(
        bgColorValue: preset.railTop,
        bgGradientValue: preset.railBottom,
        borderColorValue: preset.railBorder,
        borderWidth: preset.railBorderWidth,
        borderRadius: preset.railRadius,
        frostBlur: preset.frostSigma,
        textColorValue: preset.inactiveIconText,
      ),
    );
    savePersisted();
    notifyListeners();
  }

  void setMenuIndicatorStyle(String style) {
    if (_menuIndicatorStyle == style) return;
    _recordUndo();
    _menuIndicatorStyle = style;
    savePersisted();
    notifyListeners();
  }

  void setMenuPillRadius(double radius) {
    final next = radius.clamp(4.0, 28.0);
    if ((_menuPillRadius - next).abs() < 0.2) return;
    _menuPillRadius = next;
    savePersisted();
    notifyListeners();
  }

  void resetMenuPreset() {
    _recordUndo();
    _activeMenuPresetId = null;
    _menuIndicatorStyle = 'capsule';
    _menuPillRadius = 12.0;
    _menuPillTop = null;
    _menuPillBottom = null;
    _menuPillBorder = null;
    _menuActiveText = null;
    _railWidthDelta = 0.0;
    _overrides.remove('Rail');
    savePersisted();
    notifyListeners();
  }

  void toggleQuickTransformDock() {
    _quickTransformDockOpen = !_quickTransformDockOpen;
    notifyListeners();
  }

  void setCanvasZoomScale(double next) {
    final v = next.clamp(0.65, 3.2);
    if ((v - _canvasZoomScale).abs() < 0.005) return;
    _canvasZoomScale = v;
    _canvasZoomEnabled = (v - 1.0).abs() > 0.02 || _canvasZoomEnabled;
    notifyListeners();
  }

  void adjustQuickZoom(double delta) {
    final id = _selectedId;
    if (id != null && !id.startsWith('Shape:') && id != canvasBgId) {
      final ov = overrideFor(id);
      updateElement(
        id,
        ov.copyWith(scale: (ov.scale + delta).clamp(0.25, 4.0)),
      );
      return;
    }
    if (id != null && id.startsWith('Shape:')) {
      final s = shapeById(id);
      if (s != null) {
        final factor = (1.0 + delta).clamp(0.5, 2.0);
        updateShape(
          s.copyWith(
            width: (s.width * factor).clamp(24.0, 720.0),
            height: (s.height * factor).clamp(24.0, 720.0),
          ),
        );
        return;
      }
    }
    setCanvasZoomScale(_canvasZoomScale + delta);
  }

  void setQuickRotation(double deg) {
    final id = _selectedId;
    final clamped = deg.clamp(-180.0, 180.0);
    if (id == null) return;
    if (id.startsWith('Shape:')) {
      final s = shapeById(id);
      if (s != null) updateShape(s.copyWith(rotationDeg: clamped));
      return;
    }
    final ov = overrideFor(id);
    updateElement(id, ov.copyWith(rotationDeg: clamped));
  }

  void toggleQuickRotation() {
    final id = _selectedId;
    if (id == null) {
      toggleQuickTransformDock();
      return;
    }
    if (id.startsWith('Shape:')) {
      final s = shapeById(id);
      if (s != null) {
        updateShape(
          s.copyWith(rotationDeg: s.rotationDeg.abs() > 0.5 ? 0.0 : 12.0),
        );
      }
      return;
    }
    final ov = overrideFor(id);
    updateElement(
      id,
      ov.copyWith(rotationDeg: ov.rotationDeg.abs() > 0.5 ? 0.0 : 12.0),
    );
  }

  void setQuickBlur(double sigma) {
    final id = _selectedId;
    final clamped = sigma.clamp(0.0, 24.0);
    if (id == null) return;
    if (id.startsWith('Shape:')) {
      final s = shapeById(id);
      if (s != null) updateShape(s.copyWith(blurSigma: clamped));
      return;
    }
    final ov = overrideFor(id);
    updateElement(id, ov.copyWith(blur: clamped, frostBlur: clamped));
  }

  void toggleAssetsTray() {
    _assetsTrayOpen = !_assetsTrayOpen;
    if (_assetsTrayOpen) {
      _closeOtherDrawers(keepHistory: true);
      _recordDrawerOpen('assets');
      _assetsTrayOpen = true;
    }
    notifyListeners();
  }

  void setAssetsSourceTab(int tab) {
    final next = tab.clamp(0, 1);
    if (_assetsSourceTab == next && _assetsTrayOpen) return;
    _assetsSourceTab = next;
    if (next == 1 && _galleryAlbums.isEmpty && !_galleryLoading) {
      checkAndLoadGallery(requestPermission: false);
    }
    notifyListeners();
  }

  void openGalleryInAssetsTray() {
    _closeOtherDrawers();
    _assetsTrayOpen = true;
    _assetsSourceTab = 1;
    notifyListeners();
    if (!_galleryLoading) {
      checkAndLoadGallery(requestPermission: true);
    }
  }

  Future<bool> checkAndLoadGallery({bool requestPermission = false}) async {
    _galleryLoading = true;
    notifyListeners();
    try {
      var ok =
          await _channel.invokeMethod<bool>('checkGalleryPermission') ?? false;
      if (!ok && requestPermission) {
        ok =
            await _channel.invokeMethod<bool>('requestGalleryPermission') ??
            false;
      }
      _galleryPermitted = ok;
      if (!ok) {
        _galleryLoading = false;
        notifyListeners();
        return false;
      }
      final rawAlbums = await _channel.invokeListMethod<dynamic>(
        'listGalleryAlbums',
      );
      _galleryAlbums = (rawAlbums ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      await loadGalleryAlbum(_selectedGalleryAlbum);
      return true;
    } catch (_) {
      _galleryLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> loadGalleryAlbum(String albumId) async {
    _selectedGalleryAlbum = albumId;
    _galleryLoading = true;
    notifyListeners();
    try {
      final rawItems = await _channel.invokeListMethod<dynamic>(
        'listGalleryImages',
        {'albumId': albumId, 'limit': 120, 'offset': 0},
      );
      _galleryImages = (rawItems ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      _galleryImages = const [];
    } finally {
      _galleryLoading = false;
      notifyListeners();
    }
  }

  Future<Uint8List?> fetchGalleryThumbnail(String id) async {
    final cached = _galleryThumbCache[id];
    if (cached != null) return cached;
    try {
      final bytes = await _channel.invokeMethod<Uint8List>(
        'getGalleryThumbnail',
        {'id': id, 'size': 220},
      );
      if (bytes != null && bytes.isNotEmpty) {
        if (_galleryThumbCache.length > 240) {
          _galleryThumbCache.remove(_galleryThumbCache.keys.first);
        }
        _galleryThumbCache[id] = bytes;
      }
      return bytes;
    } catch (_) {
      return null;
    }
  }

  void toggleGalleryImageSelection(String id) {
    if (!_gallerySelectedIds.remove(id)) {
      _gallerySelectedIds.add(id);
    }
    notifyListeners();
  }

  void clearGallerySelection() {
    if (_gallerySelectedIds.isEmpty) return;
    _gallerySelectedIds.clear();
    notifyListeners();
  }

  /// Imports tapped gallery IDs into local assets AND permanent phone vault
  /// (`/sdcard/Download/BADGYM_ASSETS_INBOX/shared_vault/`).
  Future<List<String>> importGalleryIdsToVault(List<String> ids) async {
    if (ids.isEmpty) return const [];
    beginUploadProgress('Importing ${ids.length} to Vault...', initial: 0.30);
    try {
      final raw = await _channel.invokeListMethod<String>(
        'importGalleryImages',
        {
          'ids': ids,
          'folder': uploadTargetFolder.isEmpty ? 'gallery' : uploadTargetFolder,
        },
      );
      updateUploadProgress(0.85, 'Syncing Vault...');
      final paths = raw ?? const <String>[];
      _gallerySelectedIds.removeAll(ids);
      await refreshUploadedImages();
      finishUploadProgress('Imported ${paths.length} ✓');
      notifyListeners();
      return paths;
    } catch (_) {
      finishUploadProgress('Import Done');
      return const [];
    }
  }

  /// Selects a Canva right-rail category (`0..7`) or closes (`< 0` / same tab).
  void selectCanvaRailTab(int index) {
    final next = index < 0 || _canvaRailIndex == index ? -1 : index.clamp(0, 7);
    if (next >= 0) {
      _closeOtherDrawers(keepCanvaRail: true);
    }
    _canvaRailIndex = next;
    if (next == 3) {
      unawaited(refreshUploadedImages());
    }
    notifyListeners();
  }

  void toggleCanvaRailCollapsed() {
    _canvaRailCollapsed = !_canvaRailCollapsed;
    if (_canvaRailCollapsed) {
      _canvaRailIndex = -1;
    }
    notifyListeners();
  }

  void toggleCanvaResizeMenu() {
    _canvaResizeOpen = !_canvaResizeOpen;
    if (_canvaResizeOpen) {
      _closeOtherDrawers(keepHistory: true);
      _canvaResizeOpen = true;
    }
    notifyListeners();
  }

  void toggleOutOfFrameGhostPreview() {
    _outOfFrameGhostPreview = !_outOfFrameGhostPreview;
    notifyListeners();
  }

  void beginUploadProgress(String status, {double initial = 0.22}) {
    _uploadProgress = initial.clamp(0.05, 0.95);
    _uploadStatusText = status;
    notifyListeners();
  }

  void updateUploadProgress(double value, [String? status]) {
    _uploadProgress = value.clamp(0.0, 1.0);
    if (status != null) _uploadStatusText = status;
    notifyListeners();
  }

  void finishUploadProgress([String doneLabel = 'Uploaded ✓']) {
    _uploadProgress = 1.0;
    _uploadStatusText = doneLabel;
    notifyListeners();
  }

  void clearUploadProgress() {
    if (_uploadProgress == null && _uploadStatusText == null) return;
    _uploadProgress = null;
    _uploadStatusText = null;
    notifyListeners();
  }

  Future<List<String>> importSelectedGalleryImages() =>
      importGalleryIdsToVault(_gallerySelectedIds.toList());

  void toggleLayersPanel() {
    _layersPanelOpen = !_layersPanelOpen;
    if (_layersPanelOpen) {
      _closeOtherDrawers(keepHistory: true);
      _recordDrawerOpen('layers');
      _layersPanelOpen = true;
    }
    notifyListeners();
  }

  void togglePositionPanel() {
    _positionPanelOpen = !_positionPanelOpen;
    if (_positionPanelOpen) {
      _closeOtherDrawers(keepHistory: true);
      _recordDrawerOpen('position');
      _positionPanelOpen = true;
    }
    notifyListeners();
  }

  /// Expands the contextual Properties inspector for the current selection.
  void openInspectorForSelected({int? tab}) {
    final id = _selectedId;
    if (id == null) return;
    _closeOtherDrawers(keepHistory: true);
    _panelMinimized = false;
    _panelExpanded = true;
    _requestedInspectorTab =
        tab ??
        switch (targetKindFor(id)) {
          'text' => 1,
          'box' => 2,
          'icon' => 3,
          'image' => 4,
          _ => 0,
        };
    notifyListeners();
  }

  Size get viewportSize => _viewport;
  void reportViewport(Size size) => _viewport = size;

  void selectElement(String? id, {bool openPanel = true}) {
    final blockedByModalDrawer =
        _proToolsPanelOpen ||
        _featuresPanelOpen ||
        _quickThemeTrayOpen ||
        _layersPanelOpen ||
        _codePanelOpen ||
        _aiPanelOpen ||
        _teamPanelOpen;
    if (_selectedId == id &&
        (id == null || (_panelExpanded && !blockedByModalDrawer)) &&
        !_layersPanelOpen) {
      return;
    }
    if (_selectedId != id) {
      _selectedLayerId = null;
      _assetsAddAsLayer = false;
    }
    _selectedId = id;
    _selectedSize = id == null ? null : _measuredSizes[id];
    if (id != null) {
      EcosystemEventBus.instance.publish(
        EcosystemEventType.userInteraction,
        source: 'canvas_tap',
        targetId: id,
        summary: 'Selected $id',
      );
      _layersPanelOpen = false;
      _shapesPanelOpen = false;
      _pagesPanelOpen = false;
      if (openPanel && !_assetsTrayOpen && !_aiPanelOpen && !_teamPanelOpen) {
        _proToolsPanelOpen = false;
        _featuresPanelOpen = false;
        _quickThemeTrayOpen = false;
        _codePanelOpen = false;
        _panelMinimized = false;
        _panelExpanded = true;
        _requestedInspectorTab = switch (targetKindFor(id)) {
          'text' => 1,
          'box' => 2,
          'icon' => 3,
          'image' => 4,
          _ => 0,
        };
      }
    }
    notifyListeners();
  }

  /// Selects a specific image slot inside the selected element:
  /// `'__front__'`, `'__bg__'`, or an extra `StudioImageLayer.id`.
  void selectLayerId(String? layerId) {
    if (_selectedLayerId == layerId) return;
    _selectedLayerId = layerId;
    notifyListeners();
  }

  /// Resolves which image slot the Img FX editor should target for [id]:
  /// returns a `StudioImageLayer.id`, `'__bg__'`, or `'__front__'`.
  String resolveActiveImageSlot(String id) {
    final ov = overrideFor(id);
    if (_selectedLayerId != null) {
      if (_selectedLayerId == '__bg__' || _selectedLayerId == '__front__') {
        return _selectedLayerId!;
      }
      if (ov.extraImages.any((l) => l.id == _selectedLayerId)) {
        return _selectedLayerId!;
      }
    }
    if (ov.extraImages.isNotEmpty) return ov.extraImages.last.id;
    if ((ov.imageSource != null && ov.imageSource!.isNotEmpty) ||
        id.endsWith(':Art') ||
        id.endsWith(':Img') ||
        id == 'Store:HeroImg' ||
        id.contains(':PickArt:') ||
        id.contains(':WeekArt:') ||
        id == 'Portrait' ||
        id == 'PromoGfx') {
      return '__front__';
    }
    if (ov.bgImageSource != null && ov.bgImageSource!.isNotEmpty) {
      return '__bg__';
    }
    return isContainerTarget(id) ? '__bg__' : '__front__';
  }

  void setAssetAddLayerMode(bool enabled, {bool? aboveContent}) {
    _assetsAddAsLayer = enabled;
    if (aboveContent != null) _assetsNewLayerAbove = aboveContent;
    notifyListeners();
  }

  void openAssetsForNewLayer({bool aboveContent = true}) {
    _assetsAddAsLayer = true;
    _assetsNewLayerAbove = aboveContent;
    _closeOtherDrawers();
    _assetsTrayOpen = true;
    notifyListeners();
  }

  void requestInspectorTab(int tabIndex) {
    _requestedInspectorTab = tabIndex;
    _closeOtherDrawers();
    _panelExpanded = true;
    notifyListeners();
  }

  int? consumeRequestedTab() {
    final t = _requestedInspectorTab;
    _requestedInspectorTab = null;
    return t;
  }

  /// Collects every tagged element under a finger instead of letting the
  /// first (deepest) [Listener] win. The pointer-up pass then resolves the
  /// stack so a tap picks the whole component first and a second tap drills
  /// into its inner layers, never the element painted behind it.
  void selectHitElement(int pointer, String id, Offset position) {
    if (overrideFor(id).locked) return;
    final candidates = _pointerCandidates.putIfAbsent(
      pointer,
      () => <String>[],
    );
    if (!candidates.contains(id)) candidates.add(id);
    _pointerPositions[pointer] = position;
  }

  void finishSelectionPointer(int pointer) {
    final raw = _pointerCandidates.remove(pointer);
    final position = _pointerPositions.remove(pointer);
    if (raw == null || raw.isEmpty) return;

    // Candidate order is deepest → outermost for the painted (front) stack,
    // so the last usable entry is the whole component the owner expects.
    final candidates = raw.where((id) => !overrideFor(id).locked).toList();
    if (candidates.isEmpty) return;
    var shellFree = candidates
        .where(
          (id) => id != 'Workspace' && id != 'Rail' && id != 'TopActionRow',
        )
        .toList();
    final innerShellFree = shellFree
        .where(
          (id) =>
              id != 'PassFrame' &&
              id != 'PassFrame:Gloss' &&
              id != 'KPIStats:StageBg',
        )
        .toList();
    if (innerShellFree.isNotEmpty) {
      shellFree = innerShellFree;
    }
    if (shellFree.isEmpty) return;
    final ordered = shellFree;

    final target = ordered.last;
    final sameSpot =
        _lastTapTarget == target &&
        _lastTapPosition != null &&
        position != null &&
        (_lastTapPosition! - position).distance < 22;
    if (sameSpot && _selectedId == target && ordered.length > 1) {
      // Drill one level deeper on a repeated tap on the selected component.
      final current = ordered.indexOf(target);
      final next = current > 0 ? ordered[current - 1] : target;
      if (next != _selectedId) {
        _lastTapPosition = position;
        _lastTapTarget = next;
        selectElement(next);
        return;
      }
      // Already at the innermost layer: cycle back out to the whole
      // component so the previous (outer) selection stays reachable by
      // tapping the same spot again instead of being trapped inside.
      _lastTapPosition = position;
      _lastTapTarget = target;
      selectElement(target, openPanel: true);
      return;
    }
    _lastTapPosition = position;
    _lastTapTarget = target;
    if (_selectedId != target) {
      selectElement(target, openPanel: true);
    }
  }

  /// Front-most-first hit testing for the edit-mode barrier. A tap picks the
  /// whole component that owns the painted layer under the finger; repeating
  /// the tap on the same spot walks one layer inward (`card → label → value`).
  /// Resolves the editable ancestor chain at [position], outermost first.
  /// [allHidden] distinguishes "everything under the finger is hidden"
  /// (keep current selection) from a genuine empty/shell-only tap.
  ({
    List<String> editable,
    List<String> allAtPoint,
    bool allHidden,
    bool noHits,
  })
  _resolveChain(Offset position) {
    // Prefer exact measured bounds whenever anything is actually beneath
    // the finger. The expanded overflow bounds are only a fallback for a
    // photo that visibly paints outside its tagged slot. Mixing both sets
    // let a neighbouring enlarged `:Art` touch target steal a tap from the
    // image that was visibly touched (especially on narrow phone layouts).
    final exactHits = <String>[
      for (final entry in _measuredRects.entries)
        if (entry.key != 'KPIStats' && entry.value.contains(position))
          entry.key,
    ];
    final hits =
        (exactHits.isNotEmpty
              ? exactHits
              : <String>[
                  for (final entry in _measuredRects.entries)
                    // KPIStats is a group, not a canvas tap target.
                    if (entry.key != 'KPIStats')
                      // Keep a modest overflow fallback for scaled/cropped art.
                      if (entry.value
                          .inflate(
                            entry.key.endsWith(':Art')
                                ? (3.0 + entry.value.shortestSide * 0.25).clamp(
                                    3.0,
                                    30.0,
                                  )
                                : 3.0,
                          )
                          .contains(position))
                        entry.key,
                ])
          ..sort((a, b) {
            final za = overrideFor(a).zLayer.compareTo(overrideFor(b).zLayer);
            if (za != 0) return za;
            if (componentParentOf(a) == b) return 1;
            if (componentParentOf(b) == a) return -1;
            return _orderOf(a).compareTo(_orderOf(b));
          });
    if (hits.isEmpty) {
      return (
        editable: const [],
        allAtPoint: const [],
        allHidden: false,
        noHits: true,
      );
    }
    final frontToBack = [
      for (final id in hits.reversed)
        if (id != 'Workspace') id,
    ];
    final allAtPoint = frontToBack.isEmpty
        ? hits.reversed.toList()
        : frontToBack;
    // The last hit is the layer painted on top (deepest / front-most). Collect
    // the chain of ancestors that fully contain it, outermost first.
    final chain = <String>[hits.last];
    for (var i = hits.length - 2; i >= 0; i--) {
      final candidate = hits[i];
      // Proportional tolerance: scaled artwork (AnimatedScale 1.1x)
      // legitimately overflows its tile by up to ~10% and must still
      // chain to the tile instead of orphaning the hit (b60).
      final outerRect = _measuredRects[candidate]!;
      final outer = outerRect.inflate(1.5 + outerRect.shortestSide * 0.10);
      final inner = _measuredRects[chain.first]!;
      if (outer.contains(inner.topLeft) && outer.contains(inner.bottomRight)) {
        chain.insert(0, candidate);
      }
    }
    final filtered = chain.where((id) => !overrideFor(id).hidden).toList();
    var editable = filtered
        .where(
          (id) =>
              id != 'Workspace' &&
              id != 'Rail' &&
              id != 'TopActionRow' &&
              !overrideFor(id).locked,
        )
        .toList();
    // PassFrame & PassFrame:Gloss wrap CheckIn, Freeze, Info, Pay+Promo, etc.:
    // when a tap lands on one of those inner components, do not let the outer
    // frame shell hijack selection (tapping empty frame space still selects
    // PassFrame, and PassFrame stays reachable via `At tap` / Parent chip).
    final nonFrame = editable
        .where(
          (id) =>
              id != 'PassFrame' &&
              id != 'PassFrame:Gloss' &&
              id != 'KPIStats:StageBg',
        )
        .toList();
    if (nonFrame.isNotEmpty) {
      editable = nonFrame;
    }
    return (
      editable: editable,
      allAtPoint: allAtPoint,
      allHidden: filtered.isEmpty,
      noHits: false,
    );
  }

  /// Exposes the hit-test stack (`editable` & `allAtPoint`) at global [position]
  /// so autonomous AI agents can inspect the exact widget(s) under their cursor.
  ({List<String> editable, List<String> allAtPoint}) resolveHitChainAt(
    Offset position,
  ) {
    final res = _resolveChain(position);
    return (editable: res.editable, allAtPoint: res.allAtPoint);
  }

  /// Prototype link lookup for Tap (preview) mode: the first linked
  /// module along the hit chain (outermost wins), if any.
  String? prototypeTargetAt(Offset position) {
    final resolved = _resolveChain(position);
    for (final id in resolved.editable) {
      final link = overrideFor(id).tapModule;
      if (link != null && link.isNotEmpty) return link;
    }
    return null;
  }

  /// Legacy combined tap (tap-down select + clean-tap drill), kept for
  /// direct callers/tests. The barrier splits these across pointer
  /// down/up so a press that turns into a drag never drills first.
  void selectAtPosition(Offset position) {
    selectOnPointerDown(position);
    handleCleanTap(position);
  }

  bool _drillArmed = false;
  Timer? _longPressTimer;

  bool _setLastTapLayers(List<String> next) {
    if (_lastTapLayers.length == next.length) {
      var same = true;
      for (var i = 0; i < next.length; i++) {
        if (_lastTapLayers[i] != next[i]) {
          same = false;
          break;
        }
      }
      if (same) return false;
    }
    _lastTapLayers
      ..clear()
      ..addAll(next);
    return true;
  }

  /// Pointer-down half of a tap: select the outermost element under the
  /// finger (or keep the currently drilled-in selection when the finger
  /// lands on a spot whose chain already contains it, so dragging an
  /// inner element moves that element instead of resetting to the
  /// component). Sets [_drillArmed] when a clean tap-up at this spot
  /// should drill one layer deeper.
  void selectOnPointerDown(Offset position) {
    // Owner b135: tapping an element's on-canvas LOCK/UNLOCK chip toggles lock
    // directly without letting the barrier deselect or switch layers beneath it.
    if (_enabled && !_multiMode) {
      for (final entry in _lockChipRects.entries) {
        final id = entry.key;
        if ((id == _selectedId || overrideFor(id).locked) &&
            entry.value.inflate(2.0).contains(position)) {
          _drillArmed = false;
          _longPressTimer?.cancel();
          toggleElementLock(id);
          return;
        }
      }
    }
    final resolved = _resolveChain(position);
    if (resolved.noHits) {
      _setLastTapLayers(const []);
      // Owner b74: in multi-select, tapping empty canvas EXITS multi
      // mode (the owner was trapped — every tap toggled rings and no
      // properties ever opened, "select hi nahi ho raha").
      if (_multiMode) {
        setMultiMode(false);
        return;
      }
      // Owner b67: tapping truly empty canvas selects the background
      // itself (its colour/gradient/image panel), instead of just
      // deselecting into nothing.
      if (_enabled && !_multiMode) {
        final pending = _pendingAssetSrc;
        if (pending != null) {
          setDashboardBgImagePath(pending);
          _pendingAssetSrc = null;
          _consumePendingPlaceholder();
        }
        selectElement(canvasBgId);
      } else if (_multiMode) {
        setMultiMode(false);
      } else {
        _deselect();
      }
      return;
    }
    final layersChanged = _setLastTapLayers(resolved.allAtPoint);
    final editable = resolved.editable;
    if (resolved.allHidden) {
      if (layersChanged) notifyListeners();
      return;
    }
    if (editable.isEmpty) {
      // Owner b72: hits that filter down to nothing selectable
      // (Workspace shell, locked-only) still mean "empty canvas" to
      // the owner — select the background instead of deselecting
      // into nothing (the noHits branch above does the same).
      if (_enabled && !_multiMode) {
        final pending = _pendingAssetSrc;
        if (pending != null) {
          setDashboardBgImagePath(pending);
          _pendingAssetSrc = null;
          _consumePendingPlaceholder();
        }
        _longPressTimer?.cancel();
        selectElement(canvasBgId);
      } else {
        _deselect();
      }
      return;
    }
    // Tapping CheckIn or Freeze selects that pill directly on first tap so its
    // Box/BG surface & background image options open at once; a repeat tap at
    // the same spot drills into :Title / :Time / :Icon / :Art.
    var target = editable.first;
    final innermost = editable.last;
    if (editable.length > 1 &&
        (innermost.endsWith(':Chevron') ||
            innermost.endsWith(':Leaves') ||
            innermost.startsWith('FooterLeaves:'))) {
      target = innermost;
    } else if (editable.length > 1 &&
        (_multiMode || (target != 'CheckIn' && target != 'Freeze')) &&
        (innermost.endsWith(':Name') ||
            innermost.endsWith(':Title') ||
            innermost.endsWith(':Label') ||
            innermost.endsWith(':Trend') ||
            innermost.endsWith(':Due') ||
            innermost.endsWith(':Time') ||
            innermost.endsWith(':Date') ||
            innermost.endsWith(':Days') ||
            innermost.endsWith(':Age') ||
            innermost.endsWith(':Gender') ||
            innermost.endsWith(':Icon') ||
            innermost.endsWith(':Val') ||
            innermost.endsWith(':Pct') ||
            innermost.endsWith(':Offer') ||
            innermost.endsWith(':OfferLead') ||
            innermost.endsWith(':OfferVal') ||
            innermost.endsWith(':OfferSub') ||
            innermost.endsWith(':CTA') ||
            innermost.endsWith(':Badge') ||
            innermost.endsWith(':Left') ||
            innermost.endsWith(':Sub') ||
            innermost == 'Portrait:Art' ||
            innermost == 'Portrait:Plate' ||
            innermost == 'PromoGfx' ||
            innermost.startsWith('shape_'))) {
      target = innermost;
    }
    final pendingSrc = _pendingAssetSrc;
    if (pendingSrc != null && !_multiMode) {
      _pendingAssetSrc = null;
      if (target == canvasBgId) {
        // Owner b73: with the background itself selected, any asset
        // tap must land VISIBLY — the override imageSource on the
        // pseudo id paints nothing (screen reads the global), which
        // read as "type ho hi nahi raha".
        setDashboardBgImagePath(pendingSrc);
      } else if (_pendingAssetAsBg) {
        applyBgImageToElement(target, pendingSrc);
      } else {
        applyImageToElement(target, pendingSrc);
      }
      _consumePendingPlaceholder();
    }

    if (_multiMode) {
      _drillArmed = false;
      toggleMultiSelection(target);
      return;
    }

    final Offset tap = position;
    // Owner b98: selection Layers/panel se aayi ho (canvas tap se
    // nahi) to pehla canvas tap seedha sabse andar wale element par
    // jump karega — pehle aise tap par kuch hota hi nahi tha.
    final selectionFromCanvas =
        _selectedId != null && _lastTapTarget == _selectedId;
    final Offset? lastTap = _lastTapPosition;
    final sameSpot =
        _lastTapTarget == target &&
        lastTap != null &&
        (lastTap - tap).distance < 22;
    final alreadyInChain =
        _selectedId != null && editable.contains(_selectedId);
    _drillArmed = alreadyInChain && sameSpot && editable.length > 1;
    _lastTapPosition = tap;
    _lastTapTarget = target;
    if (!alreadyInChain) {
      selectElement(target, openPanel: shouldOpenPanelFor(tap, target));
    } else if (!selectionFromCanvas &&
        _selectedId != null &&
        _selectedId != innermost &&
        isContainerTarget(_selectedId!)) {
      selectElement(innermost, openPanel: shouldOpenPanelFor(tap, innermost));
    } else if (layersChanged) {
      notifyListeners();
    }
    // Owner b66: holding the press ~450ms (no drag) adds the pressed
    // element to the multi-selection. Controller-side timer because
    // this Flutter's GestureDetector.onLongPress signature rejects
    // plain lambdas; cancelled as soon as a drag or clean tap lands.
    _longPressTimer?.cancel();
    _longPressTimer = Timer(const Duration(milliseconds: 450), () {
      if (!_canvasDragActive && _selectedId == target) {
        longPressAddAt(tap);
      }
    });
  }

  /// Pointer-up half of a clean tap (no drag won the arena): drill one
  /// layer deeper from the armed selection, cycling back to the whole
  /// component at the innermost layer. No-op after drags.
  void handleCleanTap(Offset position) {
    _longPressTimer?.cancel();
    if (_multiMode || !_drillArmed) {
      _drillArmed = false;
      return;
    }
    _drillArmed = false;
    if (_selectedId == null) return;
    final resolved = _resolveChain(position);
    final editable = resolved.editable;
    if (editable.length <= 1) return;
    final current = editable.indexWhere((id) => id == _selectedId);
    if (current < 0) return;
    final tap = position;
    if (current + 1 < editable.length) {
      selectElement(
        editable[current + 1],
        openPanel: shouldOpenPanelFor(tap, editable[current + 1]),
      );
    } else {
      _lastTapTarget = editable.first;
      selectElement(
        editable.first,
        openPanel: shouldOpenPanelFor(tap, editable.first),
      );
    }
  }

  void _deselect() {
    _longPressTimer?.cancel();
    _drillArmed = false;
    _lastTapPosition = null;
    _lastTapTarget = null;
    _lastTapLayers.clear();
    if (_selectedId != null || _panelExpanded) {
      _selectedId = null;
      _selectedSize = null;
      _panelExpanded = false;
      notifyListeners();
    }
  }

  int _orderOf(String id) {
    // Shapes paint above the whole dashboard stack, and later shapes paint
    // above earlier ones. Rank them front-most regardless of when their ids
    // happened to register (persisted shapes load before the first frame).
    // zLayer nudges an element forward/back within its own stack band:
    // Front elements always beat Normal siblings, Back always loses.
    final z = overrideFor(id).zLayer * (1 << 18);
    if (id.startsWith('Shape:')) {
      final index = _shapes.indexWhere((s) => s.id == id);
      if (index >= 0) return (1 << 19) + index + z;
    }
    // Unknown ids (stale rects from a replaced page) rank at the very back
    // so they can never steal a tap from a real, registered element.
    return (_buildOrder[id] ?? -1000000) + z;
  }

  // Canvas drag state for the edit-mode barrier: moving an already selected
  // component stays possible even though the barrier now owns every pointer.
  Size _viewport = const Size(360, 780);
  bool _canvasDragActive = false;
  int _resizeCornerX = 0;
  int _resizeCornerY = 0;
  Size _resizeBase = Size.zero;
  String? _gestureTargetId;
  String? _gestureImageSlot;
  double _pinchStartScale = 1.0;

  bool get isCanvasDragging => _canvasDragActive;
  String? get draggingElementId => _gestureTargetId;

  /// Starts a barrier gesture (move / corner-resize) for whichever element
  /// the preceding tap-down just selected. The target is locked for the
  /// whole gesture so a mid-drag selection change can never redirect it.
  void beginCanvasGesture(Offset position) {
    _longPressTimer?.cancel();
    if (_multiMode) {
      // Multi mode owns the pointer for lasso drag-select (b57); the
      // barrier drives it via beginLassoDrag/updateLassoDrag instead.
      _canvasDragActive = false;
      _gestureTargetId = null;
      return;
    }
    _canvasDragActive = false;
    _gestureTargetId = null;
    _gestureImageSlot = null;
    _resizeCornerX = 0;
    _resizeCornerY = 0;
    final id = _selectedId;
    if (id == null) return;
    final rect = _measuredRects[id];
    if (rect == null) return;

    // When an image slot is explicitly active in the Image inspector, keep
    // the gesture target on that image instead of resizing/moving its host
    // component. This gives phone users a direct drag/pinch path for each
    // item in a multi-image stack.
    final selectedSlot = _selectedLayerId;
    final activeExtra = selectedSlot == null
        ? null
        : overrideFor(
            id,
          ).extraImages.where((layer) => layer.id == selectedSlot).firstOrNull;
    final validSlot =
        activeExtra != null ||
        selectedSlot == '__front__' ||
        selectedSlot == '__bg__';
    if (validSlot) {
      _gestureImageSlot = selectedSlot;
      _gestureTargetId = id;
      _pinchStartScale =
          activeExtra?.scale ??
          (selectedSlot == '__bg__'
              ? overrideFor(id).bgScale
              : overrideFor(id).imgScale);
      _canvasDragActive = true;
      beginEditTransaction();
      return;
    }

    final isCompactTextBox =
        rect.height < 28.0 || rect.width < 44.0 || isTextLeafId(id);
    // Small/text elements (e.g. Freeze:Date 78x10, Freeze:Sub) must slide cleanly
    // on drag instead of misreading the whole 10dp box as a corner/edge resize.
    if (!isCompactTextBox) {
      final grab = (rect.shortestSide * 0.28).clamp(8.0, 14.0);
      final nearLeft = (position.dx - rect.left).abs() < grab;
      final nearRight = (position.dx - rect.right).abs() < grab;
      final nearTop = (position.dy - rect.top).abs() < grab;
      final nearBottom = (position.dy - rect.bottom).abs() < grab;
      if ((nearLeft || nearRight) && (nearTop || nearBottom)) {
        _resizeCornerX = nearLeft ? -1 : 1;
        _resizeCornerY = nearTop ? -1 : 1;
        _resizeBase = _measuredSizes[id] ?? rect.size;
        if (_resizeBase.width <= 1 || _resizeBase.height <= 1) return;
        _gestureTargetId = id;
        _pinchStartScale = overrideFor(id).scale;
        _canvasDragActive = true;
        beginEditTransaction();
        return;
      }
      if ((nearLeft || nearRight) != (nearTop || nearBottom)) {
        _resizeCornerX = nearLeft && !nearRight ? -1 : (nearRight ? 1 : 0);
        _resizeCornerY = nearTop && !nearBottom ? -1 : (nearBottom ? 1 : 0);
        _resizeBase = _measuredSizes[id] ?? rect.size;
        if (_resizeBase.width <= 1 || _resizeBase.height <= 1) return;
        _gestureTargetId = id;
        _pinchStartScale = overrideFor(id).scale;
        _canvasDragActive = true;
        beginEditTransaction();
        return;
      }
    }
    if (!rect.inflate(4.0).contains(position)) return;
    _gestureTargetId = id;
    _pinchStartScale = overrideFor(id).scale;
    _canvasDragActive = true;
    beginEditTransaction();
  }

  /// Legacy entry point kept for callers/tests: one-finger move/resize.
  void beginCanvasDrag(Offset position) => beginCanvasGesture(position);

  void _applyGestureDelta(String id, Offset delta, {double? pinchScale}) {
    final cur = overrideFor(id);
    if (cur.locked) return;
    final imageSlot = _gestureImageSlot;
    if (imageSlot != null) {
      final extra = cur.extraImages.where((l) => l.id == imageSlot).firstOrNull;
      if (extra != null) {
        updateImageLayer(
          id,
          imageSlot,
          extra.copyWith(
            dx: pinchScale == null
                ? (extra.dx + delta.dx).clamp(-600.0, 600.0)
                : extra.dx,
            dy: pinchScale == null
                ? (extra.dy + delta.dy).clamp(-900.0, 900.0)
                : extra.dy,
            scale: pinchScale?.clamp(0.15, 5.0) ?? extra.scale,
          ),
        );
        return;
      }
      final moving = pinchScale == null;
      if (imageSlot == '__bg__') {
        updateElement(
          id,
          cur.copyWith(
            bgDx: moving
                ? (cur.bgDx + delta.dx).clamp(-600.0, 600.0)
                : cur.bgDx,
            bgDy: moving
                ? (cur.bgDy + delta.dy).clamp(-900.0, 900.0)
                : cur.bgDy,
            bgScale: pinchScale?.clamp(0.3, 12.0) ?? cur.bgScale,
          ),
        );
      } else {
        updateElement(
          id,
          cur.copyWith(
            imgDx: moving
                ? (cur.imgDx + delta.dx).clamp(-600.0, 600.0)
                : cur.imgDx,
            imgDy: moving
                ? (cur.imgDy + delta.dy).clamp(-900.0, 900.0)
                : cur.imgDy,
            imgScale: pinchScale?.clamp(0.3, 8.0) ?? cur.imgScale,
          ),
        );
      }
      return;
    }
    if ((_resizeCornerX != 0 || _resizeCornerY != 0) && pinchScale == null) {
      // _resizeBase.height is the CLIPPED box when Height × != 1, so
      // scale the delta by the current factor for a 1:1 drag feel with
      // the visible edge (identical to the old formula at Height × = 1).
      final newW =
          (cur.widthScale + delta.dx * _resizeCornerX / _resizeBase.width)
              .clamp(0.05, 100.0);
      final newH =
          (cur.heightScale +
                  delta.dy *
                      _resizeCornerY *
                      cur.heightScale /
                      _resizeBase.height)
              .clamp(0.05, 100.0);
      if (_aspectLock && _resizeCornerX != 0 && _resizeCornerY != 0) {
        // Uniform scale from the dominant axis — ratio can never break.
        // Owner b80: sirf corner par; edge drag single-axis rehta hai.
        final fW = delta.dx * _resizeCornerX / _resizeBase.width;
        final fH = delta.dy * _resizeCornerY / _resizeBase.height;
        final f = fW.abs() >= fH.abs() ? fW : fH;
        final nextScale = (cur.scale * (1 + f)).clamp(0.05, 100.0);
        updateElement(
          id,
          cur.copyWith(
            scale: nextScale,
            widthAnchor: _resizeCornerX > 0 ? -1 : 1,
            heightAnchorBottom: _resizeCornerY < 0,
          ),
        );
        _syncGroupDelta(
          id,
          dScale: nextScale - cur.scale,
          widthAnchor: _resizeCornerX > 0 ? -1 : 1,
          heightAnchorBottom: _resizeCornerY < 0,
        );
        return;
      }
      // Owner b84: THE root cause of "ek side se resize nahi hota,
      // pura ratio gira" — the opposite edge is pinned with
      // widthAnchor/heightAnchorBottom, so the paint scale ALREADY
      // moves the grabbed edge. The old code ALSO translated by
      // (newScale - oldScale) * naturalSize on top of that, so the
      // edge jumped twice and the card looked uniformly smaller.
      // Keep dx/dy untouched during a resize: only the pinned axis moves.
      final pinnedX = _resizeCornerX > 0
          ? -1
          : _resizeCornerX < 0
          ? 1
          : cur.widthAnchor;
      final pinnedBottom = _resizeCornerY != 0
          ? _resizeCornerY < 0
          : cur.heightAnchorBottom;
      updateElement(
        id,
        cur.copyWith(
          widthScale: newW,
          heightScale: newH,
          widthAnchor: pinnedX,
          heightAnchorBottom: pinnedBottom,
          dx: cur.dx,
          dy: cur.dy,
        ),
      );
      _syncGroupDelta(
        id,
        dWidth: newW - cur.widthScale,
        dHeight: newH - cur.heightScale,
        widthAnchor: pinnedX,
        heightAnchorBottom: pinnedBottom,
      );
      return;
    }
    var step = delta;
    if (pinchScale == null) {
      // Snap-guide: gently stick to the canvas centre lines (the green
      // cross the grid already draws) once within 6dp, like Figma.
      final rect = _measuredRects[id];
      if (rect != null) {
        final c = rect.center + delta;
        var adjX = delta.dx;
        var adjY = delta.dy;
        final offX = c.dx - _viewport.width / 2;
        final offY = c.dy - _viewport.height / 2;
        if (offX.abs() < 6) adjX -= offX;
        if (offY.abs() < 6) adjY -= offY;
        step = Offset(adjX, adjY);
      }
    }
    var newDx = (cur.dx + step.dx).clamp(-600.0, 600.0);
    var newDy = (cur.dy + step.dy).clamp(-900.0, 900.0);
    if (_snapToGrid && pinchScale == null) {
      newDx = (newDx / 8.0).round() * 8.0;
      newDy = (newDy / 8.0).round() * 8.0;
    }
    updateElement(
      id,
      cur.copyWith(
        // Generous override range: the old ±220/±320 dp floor froze
        // elements whose layout x sat near the left edge (they hard-stopped
        // exactly at the portrait card). Tests only use small deltas.
        dx: newDx,
        dy: newDy,
        scale: pinchScale ?? cur.scale,
      ),
    );
    // Owner b90: smart group — KPI row / check-in+freeze move as one
    // component even outside Multi mode.
    if (!_multiMode) {
      _syncGroupDelta(id, dDx: newDx - cur.dx, dDy: newDy - cur.dy);
    }
    // Owner b83: in Multi mode every ringed element moves together, so
    // the four KPI tiles (or any group) can be dragged as one unit.
    if (_multiMode &&
        _multiSelected.length > 1 &&
        _multiSelected.contains(id)) {
      for (final other in _multiSelected) {
        if (other == id) continue;
        final oov = overrideFor(other);
        if (oov.locked) continue;
        updateElement(
          other,
          oov.copyWith(
            dx: (oov.dx + step.dx).clamp(-600.0, 600.0),
            dy: (oov.dy + step.dy).clamp(-900.0, 900.0),
          ),
        );
      }
    }
  }

  /// Primitive-typed pinch/move update (avoids depending on the
  /// ScaleGestureDetails type in this layer).
  void canvasGestureUpdate(Offset focalDelta, double scale, int pointerCount) {
    if (!_canvasDragActive) return;
    final id = _gestureTargetId;
    if (id == null) return;
    final pinching = pointerCount > 1 || (scale - 1).abs() > 0.01;
    _applyGestureDelta(
      id,
      focalDelta,
      pinchScale: pinching
          ? (_pinchStartScale * scale).clamp(0.05, 100.0)
          : null,
    );
  }

  void canvasDragUpdate(Offset delta) {
    if (!_canvasDragActive) return;
    final id = _gestureTargetId;
    if (id == null) return;
    _applyGestureDelta(id, delta);
  }

  void endCanvasGesture() {
    if (_lassoActive) {
      endLassoDrag();
      return;
    }
    _resizeCornerX = 0;
    _resizeCornerY = 0;
    _gestureTargetId = null;
    _gestureImageSlot = null;
    if (!_canvasDragActive) return;
    _canvasDragActive = false;
    endEditTransaction();
  }

  /// Scales the explicitly selected image slot from a corner/edge handle.
  /// Returns false when the current selection is the host component itself.
  bool resizeSelectedImageSlotFromDrag(
    String id,
    Offset delta,
    Size size, {
    required int horizontalSign,
    required int verticalSign,
  }) {
    final slot = _selectedLayerId;
    if (slot == null || size.width <= 0 || size.height <= 0) return false;
    final ov = overrideFor(id);
    final fx = horizontalSign == 0
        ? 0.0
        : delta.dx * horizontalSign / size.width;
    final fy = verticalSign == 0 ? 0.0 : delta.dy * verticalSign / size.height;
    final factor = (1.0 + (fx.abs() >= fy.abs() ? fx : fy)).clamp(0.1, 8.0);
    final layer = ov.extraImages.where((l) => l.id == slot).firstOrNull;
    if (layer != null) {
      updateImageLayer(
        id,
        slot,
        layer.copyWith(scale: (layer.scale * factor).clamp(0.15, 5.0)),
      );
      return true;
    }
    if (slot == '__bg__') {
      updateElement(
        id,
        ov.copyWith(bgScale: (ov.bgScale * factor).clamp(0.3, 12.0)),
      );
      return true;
    }
    if (slot == '__front__') {
      updateElement(
        id,
        ov.copyWith(imgScale: (ov.imgScale * factor).clamp(0.3, 8.0)),
      );
      return true;
    }
    return false;
  }

  void endCanvasDrag() => endCanvasGesture();

  /// Figma "Align to centre" for the selected element. Uses the measured
  /// global rect, so it lands exactly where the owner sees the element.
  void alignToCenter(String id, {required bool horizontal}) {
    final rect = _measuredRects[id];
    if (rect == null) return;
    final cur = overrideFor(id);
    if (horizontal) {
      updateElement(
        id,
        cur.copyWith(
          dx: (cur.dx + _viewport.width / 2 - rect.center.dx).clamp(
            -600.0,
            600.0,
          ),
        ),
      );
    } else {
      updateElement(
        id,
        cur.copyWith(
          dy: (cur.dy + _viewport.height / 2 - rect.center.dy).clamp(
            -900.0,
            900.0,
          ),
        ),
      );
    }
  }

  /// Figma Smart Alignment across 6 anchors (`left`, `centerH`, `right`,
  /// `top`, `centerV`, `bottom`) inside the canvas viewport.
  void alignElementToCanvas(List<String> targets, String edge) {
    if (_viewport.width <= 0 || _viewport.height <= 0) return;
    _recordUndo();
    for (final id in targets) {
      final rect = _measuredRects[id];
      if (rect == null) continue;
      final cur = overrideFor(id);
      if (cur.locked) continue;
      const pad = 12.0;
      var nextDx = cur.dx;
      var nextDy = cur.dy;
      switch (edge) {
        case 'left':
          nextDx = (cur.dx + pad - rect.left).clamp(-600.0, 600.0);
        case 'centerH':
          nextDx = (cur.dx + _viewport.width / 2 - rect.center.dx).clamp(
            -600.0,
            600.0,
          );
        case 'right':
          nextDx = (cur.dx + (_viewport.width - pad) - rect.right).clamp(
            -600.0,
            600.0,
          );
        case 'top':
          nextDy = (cur.dy + pad - rect.top).clamp(-900.0, 900.0);
        case 'centerV':
          nextDy = (cur.dy + _viewport.height / 2 - rect.center.dy).clamp(
            -900.0,
            900.0,
          );
        case 'bottom':
          nextDy = (cur.dy + (_viewport.height - pad) - rect.bottom).clamp(
            -900.0,
            900.0,
          );
      }
      _setOverrideDirect(id, cur.copyWith(dx: nextDx, dy: nextDy));
    }
    savePersisted();
    notifyListeners();
  }

  /// Unlocks every locked element at once so no visual layer stays trapped.
  void unlockAllElements() {
    _recordUndo();
    for (final key in _overrides.keys.toList()) {
      final cur = _overrides[key]!;
      if (cur.locked) {
        _setOverrideDirect(key, cur.copyWith(locked: false));
      }
    }
    savePersisted();
    notifyListeners();
  }

  static bool isTextLeafId(String id) {
    for (final s in const [
      ':Title',
      ':Time',
      ':Sub',
      ':Date',
      ':Days',
      ':Name',
      ':Label',
      ':Val',
      ':Pct',
      ':Offer',
      ':OfferLead',
      ':OfferVal',
      ':OfferSub',
      ':CTA',
      ':Badge',
      ':Left',
      ':Text',
    ]) {
      if (id.endsWith(s)) return true;
    }
    return false;
  }

  /// Resolves the layer that actually renders editable copy for a component,
  /// so typing in the Text tab updates a visible value (e.g. `PayKPI:Val`)
  /// instead of an invisible container override.
  String textTargetFor(String id) {
    for (final suffix in const [
      ':Name',
      ':Val',
      ':Label',
      ':Title',
      ':Sub',
      ':Date',
      ':Days',
      ':Text',
    ]) {
      final candidate = '$id$suffix';
      if (_registeredIds.contains(candidate)) return candidate;
    }
    // Owner b66: tapping anywhere inside the gold frame first selects
    // PassFrame, so the Text tab must land on the visible top title
    // instead of the container (whose override no string reads —
    // the recurring "CHECK-IN won't edit" report).
    if (id == 'PassFrame' && _registeredIds.contains('CheckIn:Title')) {
      return 'CheckIn:Title';
    }
    return id;
  }

  /// Owner b90: smart component groups. Siblings that visually form one
  /// component move/resize together: the four KPI tiles, and the
  /// check-in/freeze pair that sits side by side inside the member card.
  static const _componentGroups = <List<String>>[
    ['Attend', 'Workout', 'PayKPI', 'Body'],
    ['CheckIn', 'Freeze'],
  ];

  /// Direct + transitive user-packed children inside [parentId] so moving or
  /// scaling a Parent moves every attached child cleanly.
  List<String> componentDescendantsOf(String parentId) {
    final result = <String>[];
    final visited = <String>{parentId};
    final queue = <String>[parentId];
    while (queue.isNotEmpty) {
      final cur = queue.removeAt(0);
      for (final entry in _userParents.entries) {
        if (entry.value == cur && !visited.contains(entry.key)) {
          visited.add(entry.key);
          result.add(entry.key);
          queue.add(entry.key);
        }
      }
    }
    return result;
  }

  /// Peer ids that belong to [id]'s smart group or Parent->Child container.
  List<String> componentGroupPeers(String id) {
    final peers = <String>{};
    for (final group in _componentGroups) {
      if (group.contains(id)) {
        peers.addAll(group.where((peer) => peer != id));
      }
    }
    // Move all children when a parent container is dragged/scaled.
    for (final desc in componentDescendantsOf(id)) {
      peers.add(desc);
    }
    // Owner b92: user-packed siblings (same parent) bhi saath move hote
    // hain — pack karne ke baad component kabhi alag nahi hota.
    final parent = _userParents[id];
    if (parent != null && parent.isNotEmpty) {
      for (final e in _registeredIds) {
        if (e != id && _userParents[e] == parent) peers.add(e);
      }
      for (final s in _shapes) {
        if (s.id != id && _userParents[s.id] == parent) peers.add(s.id);
      }
      if (_registeredIds.contains(parent) ||
          _shapes.any((s) => s.id == parent)) {
        peers.add(parent);
      }
    }
    return peers.toList(growable: false);
  }

  /// Mirrors a move/resize delta onto every peer of [id]'s group so the
  /// component can never drift apart (owner: "ek jagah move karo, sab
  /// ek taraf se move ho jaaye").
  void _syncGroupDelta(
    String id, {
    double dWidth = 0.0,
    double dHeight = 0.0,
    double dScale = 0.0,
    double dDx = 0.0,
    double dDy = 0.0,
    int? widthAnchor,
    bool? heightAnchorBottom,
  }) {
    if (dWidth == 0 && dHeight == 0 && dScale == 0 && dDx == 0 && dDy == 0) {
      return;
    }
    for (final peer in componentGroupPeers(id)) {
      final ov = overrideFor(peer);
      if (ov.locked) continue;
      updateElement(
        peer,
        ov.copyWith(
          widthScale: (ov.widthScale + dWidth).clamp(0.05, 100.0),
          heightScale: (ov.heightScale + dHeight).clamp(0.05, 100.0),
          scale: (ov.scale + dScale).clamp(0.05, 100.0),
          dx: (ov.dx + dDx).clamp(-600.0, 600.0),
          dy: (ov.dy + dDy).clamp(-900.0, 900.0),
          widthAnchor: widthAnchor ?? ov.widthAnchor,
          heightAnchorBottom: heightAnchorBottom ?? ov.heightAnchorBottom,
        ),
      );
    }
  }

  void updateElement(String id, ElementOverride next) {
    if (overrideFor(id).toJson().toString() == next.toJson().toString()) return;
    _recordUndo();
    if (next.isDefault) {
      _overrides.remove(id);
    } else {
      _overrides[id] = next;
    }
    savePersisted();
    EcosystemEventBus.instance.publish(
      EcosystemEventType.canvasMutation,
      source: 'studio_controller',
      targetId: id,
      summary: 'Updated $id',
    );
    notifyListeners();
  }

  void nudgeElement(String id, double deltaX, double deltaY) {
    final cur = overrideFor(id);
    if (cur.locked) return;
    updateElement(
      id,
      cur.copyWith(
        dx: (cur.dx + deltaX).clamp(-600.0, 600.0),
        dy: (cur.dy + deltaY).clamp(-900.0, 900.0),
      ),
    );
    _syncGroupDelta(id, dDx: deltaX, dDy: deltaY);
  }

  void copyStyle(String id) {
    _copiedStyle = overrideFor(id);
    notifyListeners();
  }

  void copyStyleOverride(ElementOverride style) {
    _copiedStyle = style;
    notifyListeners();
  }

  static const List<String> _dashboardCardFxTargets = <String>[
    'CheckIn',
    'Freeze',
    'Info',
    'Attend',
    'Workout',
    'PayKPI',
    'Body',
    'Pay+Promo',
    'Progress',
    'Rail',
  ];

  void _applyPatchToTargets(
    List<String> targets,
    ElementOverride Function(ElementOverride cur) patch, {
    bool syncChildText = false,
  }) {
    for (final t in targets) {
      final cur = overrideFor(t);
      final next = patch(cur);
      final shape = t.startsWith('Shape:') ? shapeById(t) : null;
      if (shape != null) {
        final shapeIdx = _shapes.indexWhere((s) => s.id == shape.id);
        if (shapeIdx >= 0) {
          _shapes[shapeIdx] = shape.copyWith(
            fillValue: next.bgColorValue ?? shape.fillValue,
            fillGradientValue: next.bgGradientValue,
            clearGradient: next.bgGradientValue == null,
            strokeValue: next.borderColorValue ?? shape.strokeValue,
            strokeWidth: next.borderWidth ?? shape.strokeWidth,
            cornerRadius: next.borderRadius ?? shape.cornerRadius,
            shadowBlur: next.shadowBlur > 0
                ? next.shadowBlur
                : shape.shadowBlur,
            shadowColorValue: next.shadowColorValue ?? shape.shadowColorValue,
            textColorValue: next.textColorValue,
          );
        }
        // Keep only non-box vector metadata on Shape overrides so DebugBoundsTag
        // never draws a rectangular slab behind curved vectors like Water Splash.
        _setOverrideDirect(
          t,
          next.copyWith(
            clearBgColor: true,
            clearBgGradient: true,
            clearBgGradientMid: true,
            clearBorderColor: true,
            clearBorderWidth: true,
            clearBorderRadius: true,
            clearCornerRadii: true,
            bgWash: false,
          ),
        );
        continue;
      }
      if (t == canvasBgId) {
        if (next.bgColorValue != null) {
          _dashboardBgColor = next.bgColorValue;
          _dashboardBgGradient = next.bgGradientValue ?? next.bgColorValue;
        }
        _setOverrideDirect(t, next);
        continue;
      }
      _setOverrideDirect(t, next);
      if (syncChildText && next.textColorValue != null) {
        final childText = textTargetFor(t);
        if (childText != t) {
          _setOverrideDirect(
            childText,
            overrideFor(childText).copyWith(
              textColorValue: next.textColorValue,
              clearTextGradient: true,
            ),
          );
        }
      }
    }
  }

  void applyRefStyleToSelection(
    ElementOverride Function(ElementOverride cur) patch, {
    bool syncChildText = false,
  }) {
    _recordUndo();
    final targets = multiMode && multiSelectedIds.isNotEmpty
        ? multiSelectedIds.toList()
        : <String>[selectedId ?? 'Attend'];
    _applyPatchToTargets(targets, patch, syncChildText: syncChildText);
    savePersisted();
    notifyListeners();
  }

  void applyEffectToAllDashboardCards(
    ElementOverride Function(ElementOverride cur) patch, {
    bool syncText = false,
  }) {
    _recordUndo();
    _applyPatchToTargets(
      _dashboardCardFxTargets,
      patch,
      syncChildText: syncText,
    );
    savePersisted();
    notifyListeners();
  }

  void _applyMenuStyleTokensFromBoard(OwnerBoard51Entry board) {
    _menuIndicatorStyle = board.menuStyle;
    _menuPillTop = board.theme.railPillTop;
    _menuPillBottom = board.theme.railPillBottom;
    _menuPillBorder = board.theme.cardBorder;
    _menuActiveText = board.theme.railActiveText;
  }

  void _applyMenuPresetForBoardInternal(OwnerBoard51Entry board) {
    final preset = kStudioMenuPresets.firstWhere(
      (p) => p.indicatorStyle == board.menuStyle,
      orElse: () => kStudioMenuPresets.first,
    );
    _activeMenuPresetId = preset.id;
    _menuIndicatorStyle = board.menuStyle;
    _menuPillRadius = preset.pillRadius;
    _railWidthDelta = (preset.railWidth - 62.0).clamp(-16.0, 26.0);
    final pillInk = Color(board.accentHex).computeLuminance() > 0.54
        ? 0xFF0F172A
        : 0xFFFFFFFF;
    _menuPillTop = board.accentHex;
    _menuPillBottom = board.theme.accentSecondary;
    _menuPillBorder = board.theme.cardBorder;
    _menuActiveText = pillInk;
    final railInk = Color(board.theme.railTop).computeLuminance() > 0.54
        ? 0xFF0F172A
        : 0xFFFFFFFF;
    final curRail = overrideFor('Rail');
    _setOverrideDirect(
      'Rail',
      curRail.copyWith(
        bgColorValue: board.theme.railTop,
        bgGradientValue: board.theme.railBottom,
        borderColorValue: board.theme.cardBorder,
        borderWidth: preset.railBorderWidth,
        borderRadius: preset.railRadius,
        frostBlur: math.max(preset.frostSigma, board.combinedFx.frostBlur),
        textColorValue: railInk,
        clearTextGradient: true,
      ),
    );
  }

  void applyMenuPresetStyleForBoard(OwnerBoard51Entry board) {
    _recordUndo();
    _applyMenuPresetForBoardInternal(board);
    savePersisted();
    notifyListeners();
  }

  void applyBoard51Action(
    OwnerBoard51Entry board, {
    required String scope,
    List<String>? targets,
  }) {
    _selectedBoard51Index = (board.index - 1).clamp(
      0,
      kOwner51VisualBoards.length - 1,
    );
    final fx = board.combinedFx;
    switch (scope) {
      case 'wholeApp':
        applyDesignTheme(board.theme);
        _selectedBoard51Index = (board.index - 1).clamp(
          0,
          kOwner51VisualBoards.length - 1,
        );
        _setOverrideDirect(
          canvasBgId,
          overrideFor(canvasBgId).copyWith(
            surfacePatternType: fx.surfacePatternType,
            patternScale: fx.patternScale,
            patternIntensity: fx.patternIntensity,
            patternAccentColorValue: fx.patternAccentColorValue,
            clearPatternAccentColor: fx.patternAccentColorValue == null,
            mosaicTiles: fx.mosaicTiles,
            mosaicTileW: fx.mosaicTileW,
            clearMosaicTileW: fx.mosaicTileW == null,
            mosaicTileH: fx.mosaicTileH,
            clearMosaicTileH: fx.mosaicTileH == null,
            mosaicGap: fx.mosaicGap,
            mosaicCornerRadius: fx.mosaicCornerRadius,
            mosaicGlow: fx.mosaicGlow,
            mosaicPaletteIndex: fx.mosaicPaletteIndex,
            dividerShapeIndex: fx.dividerShapeIndex,
            dividerEdge: fx.dividerEdge,
            dividerHeight: fx.dividerHeight,
            dividerColorValue: fx.dividerColorValue,
            clearDividerColor: fx.dividerColorValue == null,
            frostBlur: fx.frostBlur,
            glassOpacity: fx.glassOpacity,
            glassDiagonalSheen: fx.glassDiagonalSheen,
            specularSheen: fx.specularSheen,
          ),
        );
        const subtleTargets = <String>[
          'Info',
          'Attend',
          'Workout',
          'PayKPI',
          'Body',
          'Progress',
          'Pay+Promo',
          'CheckIn',
          'Freeze',
          'Rail',
        ];
        for (final id in subtleTargets) {
          _setOverrideDirect(
            id,
            overrideFor(id).copyWith(
              surfacePatternType: fx.surfacePatternType,
              patternScale: fx.patternScale,
              patternIntensity: (fx.patternIntensity * 0.52).clamp(0.22, 0.72),
              patternAccentColorValue: fx.patternAccentColorValue,
              clearPatternAccentColor: fx.patternAccentColorValue == null,
              borderRadius: fx.borderRadius,
              clearBorderRadius: fx.borderRadius == null,
              borderWidth: fx.borderWidth,
              clearBorderWidth: fx.borderWidth == null,
              frostBlur: (fx.frostBlur * 0.65).clamp(0.0, 16.0),
              glassOpacity: fx.glassOpacity,
              glassDiagonalSheen: (fx.glassDiagonalSheen * 0.65).clamp(
                0.0,
                0.65,
              ),
              specularSheen: (fx.specularSheen * 0.65).clamp(0.0, 0.70),
              bevelIntensity: (fx.bevelIntensity * 0.55).clamp(0.0, 0.60),
              outerGlowBlur: (fx.outerGlowBlur * 0.50).clamp(0.0, 14.0),
              outerGlowColorValue: fx.outerGlowColorValue,
              clearOuterGlowColor: fx.outerGlowColorValue == null,
              innerShadowBlur: (fx.innerShadowBlur * 0.50).clamp(0.0, 10.0),
              innerShadowColorValue: fx.innerShadowColorValue,
              clearInnerShadowColor: fx.innerShadowColorValue == null,
              rainbowEdgeGlow: (fx.rainbowEdgeGlow * 0.45).clamp(0.0, 0.55),
            ),
          );
        }
        _applyMenuStyleTokensFromBoard(board);
        savePersisted();
        notifyListeners();
      case 'menuStrip':
        _recordUndo();
        _applyMenuPresetForBoardInternal(board);
        final stripInk =
            Color(fx.bgColorValue ?? board.bgHex).computeLuminance() > 0.54
            ? 0xFF0F172A
            : 0xFFFFFFFF;
        for (final id in const ['CheckIn', 'Freeze', 'Rail']) {
          final cur = overrideFor(id);
          final styled = cur.applyStyleFrom(fx);
          if (id == 'Rail') {
            _setOverrideDirect(
              id,
              styled.copyWith(
                bgColorValue: cur.bgColorValue,
                bgGradientValue: cur.bgGradientValue,
                borderColorValue: cur.borderColorValue ?? fx.borderColorValue,
                borderWidth: cur.borderWidth ?? fx.borderWidth,
                borderRadius: cur.borderRadius ?? fx.borderRadius,
                frostBlur: math.max(cur.frostBlur, fx.frostBlur),
                textColorValue: cur.textColorValue,
                clearTextGradient: true,
              ),
            );
          } else {
            final nextText = fx.textColorValue ?? stripInk;
            _setOverrideDirect(
              id,
              styled.copyWith(
                textColorValue: nextText,
                clearTextGradient: true,
              ),
            );
            final childText = textTargetFor(id);
            if (childText != id) {
              _setOverrideDirect(
                childText,
                overrideFor(
                  childText,
                ).copyWith(textColorValue: nextText, clearTextGradient: true),
              );
            }
          }
        }
        savePersisted();
        notifyListeners();
      case 'allFxCards':
        final baseBg = fx.bgColorValue ?? board.bgHex;
        final autoTextColor = Color(baseBg).computeLuminance() > 0.54
            ? 0xFF0F172A
            : 0xFFFFFFFF;
        applyEffectToAllDashboardCards((cur) {
          final next = cur.applyStyleFrom(fx);
          if (fx.textColorValue != null) return next;
          if (cur.textColorValue != null) {
            return next.copyWith(
              textColorValue: cur.textColorValue,
              clearTextGradient: true,
            );
          }
          return next.copyWith(
            textColorValue: autoTextColor,
            clearTextGradient: true,
          );
        }, syncText: true);
      case 'canvasBg':
        _recordUndo();
        _dashboardBgColor = board.theme.canvasTop;
        _dashboardBgGradient = board.theme.canvasBottom;
        _setOverrideDirect(
          canvasBgId,
          overrideFor(canvasBgId).copyWith(
            surfacePatternType: fx.surfacePatternType,
            patternScale: fx.patternScale,
            patternIntensity: fx.patternIntensity,
            patternAccentColorValue: fx.patternAccentColorValue,
            clearPatternAccentColor: fx.patternAccentColorValue == null,
            mosaicTiles: fx.mosaicTiles,
            mosaicTileW: fx.mosaicTileW,
            clearMosaicTileW: fx.mosaicTileW == null,
            mosaicTileH: fx.mosaicTileH,
            clearMosaicTileH: fx.mosaicTileH == null,
            mosaicPaletteIndex: fx.mosaicPaletteIndex,
            dividerShapeIndex: fx.dividerShapeIndex,
            dividerEdge: fx.dividerEdge,
            dividerHeight: fx.dividerHeight,
            dividerColorValue: fx.dividerColorValue,
            clearDividerColor: fx.dividerColorValue == null,
          ),
        );
        savePersisted();
        notifyListeners();
      case 'hoverFx':
        _recordUndo();
        final resolvedTargets = (targets != null && targets.isNotEmpty)
            ? targets
            : <String>[selectedId ?? 'Attend'];
        _applyPatchToTargets(
          resolvedTargets,
          (cur) => cur.copyWith(
            hoverLift: 6.0,
            pressScale: 0.94,
            pressBgColorValue: board.accentHex,
            animType: DebugAnimType.floatY,
            animSpeed: 1.15,
            motionCurveIndex: 2,
            glassDiagonalSheen: 0.35,
            outerGlowBlur: 14.0,
            outerGlowColorValue: (board.accentHex & 0x00FFFFFF) | 0x88000000,
          ),
        );
        savePersisted();
        notifyListeners();
      case 'selected':
      default:
        if (targets != null && targets.isNotEmpty) {
          _recordUndo();
          _applyPatchToTargets(targets, (cur) => cur.applyStyleFrom(fx));
          savePersisted();
          notifyListeners();
        } else {
          applyRefStyleToSelection((cur) => cur.applyStyleFrom(fx));
        }
    }
  }

  List<String> _expandBoardTargets(List<String?> targets) {
    final out = <String>{};
    if (targets.isEmpty || targets.contains(null)) {
      out.add(canvasBgId);
      out.addAll(_dashboardCardFxTargets);
      for (final id in _boardSpawnedShapeIds) {
        if (shapeById(id) != null) out.add(id);
      }
    }
    for (final raw in targets) {
      if (raw == null) continue;
      if (raw == 'KPIStats') {
        out.addAll(const ['Attend', 'Workout', 'PayKPI', 'Body']);
      } else if (raw == 'TopActionRow') {
        out.addAll(const ['CheckIn', 'Freeze']);
      } else {
        out.add(raw);
      }
    }
    return out.toList();
  }

  void recolorWithPreset(
    List<String?> targets,
    BoardRecolorPreset preset, {
    bool tintBgFill = true,
  }) {
    _recordUndo();
    final expanded = _expandBoardTargets(targets);
    if (preset.primaryHex == 0x00000000) {
      final board =
          kOwner51VisualBoards[_selectedBoard51Index.clamp(
            0,
            kOwner51VisualBoards.length - 1,
          )];
      final boardFx = board.combinedFx;
      for (final tid in expanded) {
        final cur = overrideFor(tid);
        if (tid == canvasBgId) {
          _dashboardBgColor = board.theme.canvasTop;
          _dashboardBgGradient = board.theme.canvasBottom;
          _setOverrideDirect(
            canvasBgId,
            cur.copyWith(
              clearPatternAccentColor: true,
              clearBgColor: true,
              clearBgGradient: true,
              dividerColorValue: boardFx.dividerColorValue,
              clearDividerColor: boardFx.dividerColorValue == null,
            ),
          );
          continue;
        }
        if (tid.startsWith('Shape:')) {
          final spawnIdx = _boardSpawnedShapeIds.indexOf(tid);
          final spec = (spawnIdx >= 0 && spawnIdx < board.floatingShapes.length)
              ? board.floatingShapes[spawnIdx]
              : null;
          final shapeIdx = _shapes.indexWhere((s) => s.id == tid);
          if (shapeIdx >= 0 && spec != null) {
            _shapes[shapeIdx] = _shapes[shapeIdx].copyWith(
              fillValue: spec.fillHex,
              fillGradientValue: spec.gradHex,
              clearGradient: spec.gradHex == null,
              strokeValue: spec.strokeHex ?? 0xE6FFFFFF,
              shadowColorValue: spec.glow > 0
                  ? ((spec.fillHex & 0x00FFFFFF) | 0x88000000)
                  : 0x66000000,
            );
          }
          _setOverrideDirect(
            tid,
            cur.copyWith(
              clearPatternAccentColor: spec == null,
              patternAccentColorValue: spec?.gradHex ?? board.accentHex,
              outerGlowColorValue: spec != null && spec.glow > 0
                  ? ((spec.fillHex & 0x00FFFFFF) | 0x99000000)
                  : null,
              clearOuterGlowColor: spec == null || spec.glow <= 0,
              dividerColorValue:
                  spec != null && spec.kind == StudioShapeKind.dividerBand
                  ? spec.fillHex
                  : null,
              clearDividerColor:
                  spec == null || spec.kind != StudioShapeKind.dividerBand,
            ),
          );
          continue;
        }
        _setOverrideDirect(
          tid,
          cur.copyWith(
            clearPatternAccentColor: true,
            clearBgColor: true,
            clearBgGradient: true,
            clearBorderColor: true,
            clearOuterGlowColor: true,
            clearInnerShadowColor: true,
            clearTextColor: true,
            clearTextGradient: true,
            bgWash: false,
            dividerColorValue: boardFx.dividerColorValue,
            clearDividerColor: boardFx.dividerColorValue == null,
          ),
        );
        final childText = textTargetFor(tid);
        if (childText != tid) {
          _setOverrideDirect(
            childText,
            overrideFor(
              childText,
            ).copyWith(clearTextColor: true, clearTextGradient: true),
          );
        }
      }
      if (expanded.contains('Rail')) {
        _applyMenuStyleTokensFromBoard(board);
      }
      savePersisted();
      notifyListeners();
      return;
    }

    final contrastInk = Color(preset.primaryHex).computeLuminance() > 0.54
        ? 0xFF0F172A
        : 0xFFFFFFFF;
    final veinLightHex = Color.lerp(
      Color(preset.primaryHex),
      Colors.white,
      0.42,
    )!.toARGB32();
    final allowCardBgTint = tintBgFill && !targets.contains(null);

    for (final tid in expanded) {
      final cur = overrideFor(tid);
      if (tid == canvasBgId) {
        final hasCanvasBg = cur.bgColorValue != null;
        if (tintBgFill && hasCanvasBg) {
          _dashboardBgColor = preset.secondaryHex;
          _dashboardBgGradient = preset.primaryHex;
        }
        _setOverrideDirect(
          canvasBgId,
          cur.copyWith(
            patternAccentColorValue: preset.primaryHex,
            dividerColorValue: cur.dividerShapeIndex > 0
                ? preset.secondaryHex
                : cur.dividerColorValue,
            bgColorValue: (tintBgFill && hasCanvasBg)
                ? preset.secondaryHex
                : cur.bgColorValue,
            bgGradientValue: (tintBgFill && hasCanvasBg)
                ? preset.primaryHex
                : cur.bgGradientValue,
          ),
        );
        continue;
      }
      if (tid.startsWith('Shape:')) {
        final shapeIdx = _shapes.indexWhere((s) => s.id == tid);
        if (shapeIdx >= 0) {
          _shapes[shapeIdx] = _shapes[shapeIdx].copyWith(
            fillValue: preset.primaryHex,
            fillGradientValue: preset.secondaryHex,
            strokeValue: veinLightHex,
            shadowColorValue: preset.glowHex,
          );
        }
        _setOverrideDirect(
          tid,
          cur.copyWith(
            patternAccentColorValue: veinLightHex,
            outerGlowColorValue: preset.glowHex,
            dividerColorValue: preset.secondaryHex,
          ),
        );
        continue;
      }
      final shouldTintCardBg =
          tintBgFill &&
          (cur.bgColorValue != null ||
              cur.surfacePatternType > 0 ||
              allowCardBgTint);
      _setOverrideDirect(
        tid,
        cur.copyWith(
          patternAccentColorValue: veinLightHex,
          borderColorValue: veinLightHex,
          outerGlowColorValue: preset.glowHex,
          innerShadowColorValue:
              (preset.secondaryHex & 0x00FFFFFF) | 0x66000000,
          dividerColorValue: cur.dividerShapeIndex > 0
              ? preset.secondaryHex
              : cur.dividerColorValue,
          bgColorValue: shouldTintCardBg ? preset.primaryHex : cur.bgColorValue,
          bgGradientValue: shouldTintCardBg
              ? preset.secondaryHex
              : cur.bgGradientValue,
          bgStrength: shouldTintCardBg
              ? ((cur.bgStrength ?? 0.0) > 0.2 ? cur.bgStrength : 0.92)
              : cur.bgStrength,
          bgWash: shouldTintCardBg ? false : cur.bgWash,
          textColorValue: shouldTintCardBg ? contrastInk : cur.textColorValue,
          clearTextGradient: shouldTintCardBg,
        ),
      );
      if (shouldTintCardBg) {
        final childText = textTargetFor(tid);
        if (childText != tid) {
          _setOverrideDirect(
            childText,
            overrideFor(
              childText,
            ).copyWith(textColorValue: contrastInk, clearTextGradient: true),
          );
        }
      }
    }
    if (expanded.contains('Rail')) {
      _menuPillTop = preset.primaryHex;
      _menuPillBottom = preset.secondaryHex;
      _menuPillBorder = veinLightHex;
      _menuActiveText = contrastInk;
    }
    savePersisted();
    notifyListeners();
  }

  StudioShape _spawnBoardFloatingShapeInternal(
    OwnerBoard51Entry board,
    BoardFloatingShapeSpec spec, {
    int index = 0,
    bool selectAfter = true,
  }) {
    final id = 'Shape:${spec.kind.name}${_nextShapeSeq(spec.kind)}';
    final double x = ((_viewport.width * (0.12 + (index % 3) * 0.22)))
        .clamp(8.0, math.max<double>(16.0, _viewport.width - spec.width - 8.0))
        .toDouble();
    final double y = ((_viewport.height * (0.18 + (index % 4) * 0.14)))
        .clamp(
          54.0,
          math.max<double>(64.0, _viewport.height - spec.height - 80.0),
        )
        .toDouble();
    final shape = StudioShape(
      id: id,
      kind: spec.kind,
      x: x,
      y: y,
      width: spec.width,
      height: spec.height,
      fillValue: spec.fillHex,
      fillGradientValue: spec.gradHex,
      strokeValue: spec.strokeHex ?? 0xE6FFFFFF,
      strokeWidth: spec.strokeHex != null ? 1.5 : 0.0,
      rotationDeg: spec.rotDeg,
      zLayer: spec.zLayer,
      glass: spec.glass,
      cornerRadius: spec.cornerRadius,
      pointsCount: spec.pointsCount,
      shadowBlur: spec.glow > 0 ? 12.0 : 0.0,
      shadowColorValue: spec.glow > 0
          ? ((spec.fillHex & 0x00FFFFFF) | 0x88000000)
          : 0x66000000,
      blurSigma: spec.kind == StudioShapeKind.glowOrb ? 18.0 : 0.0,
      gradientType: spec.kind == StudioShapeKind.glowOrb ? 1 : 0,
    );
    _shapes.add(shape);
    _boardSpawnedShapeIds.add(id);
    registerElement(id);
    if (spec.kind != StudioShapeKind.line) registerElement('$id:Text');
    _setOverrideDirect(
      id,
      overrideFor(id).copyWith(
        surfacePatternType: spec.patternType,
        patternAccentColorValue: spec.gradHex ?? board.accentHex,
        patternIntensity: spec.patternType > 0 ? 0.85 : 0.75,
        frostBlur: spec.frost,
        bevelIntensity: spec.bevel,
        glassDiagonalSheen: spec.glass ? 0.42 : 0.0,
        outerGlowBlur: spec.glow > 0
            ? (spec.glow * 24.0).clamp(4.0, 32.0)
            : 0.0,
        outerGlowColorValue: spec.glow > 0
            ? ((spec.fillHex & 0x00FFFFFF) | 0x99000000)
            : null,
        clearOuterGlowColor: spec.glow <= 0,
        dividerShapeIndex: spec.kind == StudioShapeKind.dividerBand
            ? spec.pointsCount.clamp(1, 18)
            : 0,
        dividerColorValue: spec.kind == StudioShapeKind.dividerBand
            ? spec.fillHex
            : null,
        clearDividerColor: spec.kind != StudioShapeKind.dividerBand,
      ),
    );
    if (selectAfter) {
      _selectedId = id;
    }
    return shape;
  }

  StudioShape spawnBoardFloatingShape(
    OwnerBoard51Entry board,
    BoardFloatingShapeSpec spec, {
    int index = 0,
    bool selectAfter = true,
  }) {
    _recordUndo();
    final shape = _spawnBoardFloatingShapeInternal(
      board,
      spec,
      index: index,
      selectAfter: selectAfter,
    );
    savePersisted();
    notifyListeners();
    return shape;
  }

  List<StudioShape> spawnAllBoardFloatingShapes(OwnerBoard51Entry board) {
    if (board.floatingShapes.isEmpty) return const [];
    _recordUndo();
    final created = <StudioShape>[];
    for (var i = 0; i < board.floatingShapes.length; i++) {
      created.add(
        _spawnBoardFloatingShapeInternal(
          board,
          board.floatingShapes[i],
          index: i,
          selectAfter: i == board.floatingShapes.length - 1,
        ),
      );
    }
    savePersisted();
    notifyListeners();
    return created;
  }

  void clearBoardFloatingShapes() {
    if (_boardSpawnedShapeIds.isEmpty) return;
    _recordUndo();
    final removeSet = _boardSpawnedShapeIds.toSet();
    _shapes.removeWhere((s) => removeSet.contains(s.id));
    for (final id in removeSet) {
      _overrides.remove(id);
      _overrides.remove('$id:Text');
      _multiSelected.remove(id);
      if (_selectedId == id) {
        _selectedId = null;
        _selectedSize = null;
        _panelExpanded = false;
      }
    }
    _boardSpawnedShapeIds.clear();
    savePersisted();
    notifyListeners();
  }

  void clearSpecificEffect(List<String> targets, String effectKind) {
    if (effectKind == 'shapes') {
      final explicitShapes = targets
          .where((t) => t.startsWith('Shape:'))
          .toList();
      final toRemove = explicitShapes.isNotEmpty
          ? explicitShapes
          : List<String>.from(_boardSpawnedShapeIds);
      if (toRemove.isEmpty) return;
      _recordUndo();
      final removeSet = toRemove.toSet();
      _shapes.removeWhere((s) => removeSet.contains(s.id));
      _boardSpawnedShapeIds.removeWhere(removeSet.contains);
      for (final id in removeSet) {
        _overrides.remove(id);
        _overrides.remove('$id:Text');
        _multiSelected.remove(id);
        if (_selectedId == id) {
          _selectedId = null;
          _selectedSize = null;
          _panelExpanded = false;
        }
      }
      savePersisted();
      notifyListeners();
      return;
    }
    if (targets.isEmpty) return;
    _recordUndo();
    for (final t in targets) {
      final cur = overrideFor(t);
      final next = switch (effectKind) {
        'pattern' => cur.copyWith(
          surfacePatternType: 0,
          patternScale: 1.0,
          patternIntensity: 0.75,
          clearPatternAccentColor: true,
        ),
        'glass' => cur.copyWith(
          frostBlur: 0.0,
          glassOpacity: 0.14,
          glassDiagonalSheen: 0.0,
        ),
        'glow' => cur.copyWith(
          shadowBlur: 0.0,
          clearShadowColor: true,
          clearSecondaryShadowColor: true,
          outerGlowBlur: 0.0,
          clearOuterGlowColor: true,
          rainbowEdgeGlow: 0.0,
        ),
        'innerShadow' => cur.copyWith(
          innerShadowBlur: 0.0,
          clearInnerShadowColor: true,
        ),
        'bevel' => cur.copyWith(bevelIntensity: 0.0, neumorph: false),
        'divider' => cur.copyWith(
          dividerShapeIndex: 0,
          clearDividerColor: true,
        ),
        'mosaic' => cur.copyWith(
          mosaicTiles: false,
          clearMosaicTileW: true,
          clearMosaicTileH: true,
          mosaicPaletteIndex: 0,
        ),
        'flares' => cur.copyWith(cornerFlares: false),
        'leaf' => cur.copyWith(leafGlassFrame: false),
        'gradient' => cur.copyWith(
          clearBgGradient: true,
          clearBgGradientMid: true,
        ),
        'hover' => cur.copyWith(
          hoverLift: 0.0,
          pressScale: 1.0,
          clearPressBgColor: true,
          animType: DebugAnimType.none,
          animDelayMs: 0,
        ),
        'allFx' => cur.copyWith(
          surfacePatternType: 0,
          patternScale: 1.0,
          patternIntensity: 0.75,
          clearPatternAccentColor: true,
          frostBlur: 0.0,
          glassOpacity: 0.14,
          glassDiagonalSheen: 0.0,
          shadowBlur: 0.0,
          clearShadowColor: true,
          clearSecondaryShadowColor: true,
          outerGlowBlur: 0.0,
          clearOuterGlowColor: true,
          rainbowEdgeGlow: 0.0,
          innerShadowBlur: 0.0,
          clearInnerShadowColor: true,
          bevelIntensity: 0.0,
          neumorph: false,
          dividerShapeIndex: 0,
          clearDividerColor: true,
          mosaicTiles: false,
          clearMosaicTileW: true,
          clearMosaicTileH: true,
          mosaicPaletteIndex: 0,
          cornerFlares: false,
          leafGlassFrame: false,
          blur: 0.0,
          fxPreset: 0,
          hoverLift: 0.0,
          pressScale: 1.0,
          clearPressBgColor: true,
          animType: DebugAnimType.none,
        ),
        _ => cur,
      };
      if (t.startsWith('Shape:')) {
        final idx = _shapes.indexWhere((s) => s.id == t);
        if (idx >= 0) {
          final s = _shapes[idx];
          _shapes[idx] = switch (effectKind) {
            'glass' => s.copyWith(glass: false),
            'glow' => s.copyWith(shadowBlur: 0.0),
            'gradient' => s.copyWith(
              clearGradient: true,
              clearMidGradient: true,
            ),
            'allFx' => s.copyWith(
              glass: false,
              shadowBlur: 0.0,
              blurSigma: 0.0,
            ),
            _ => s,
          };
        }
        _setOverrideDirect(t, next);
        continue;
      }
      if (t == canvasBgId && effectKind == 'gradient') {
        _dashboardBgGradient = null;
      }
      _setOverrideDirect(t, next);
    }
    savePersisted();
    notifyListeners();
  }

  void addRefKitStyledCard(int kitIndex, {int variantIndex = 0}) {
    _recordUndo();
    late final StudioShape shape;
    switch (kitIndex) {
      case 1:
      case 3:
        final tile =
            kGreenMosaicTiles25[variantIndex.clamp(
              0,
              kGreenMosaicTiles25.length - 1,
            )];
        shape = addShape(StudioShapeKind.mosaicTile);
        updateShape(
          shape.copyWith(
            text: kitIndex == 3 ? 'Cyan Mosaic' : 'Frost Tile ${tile.label}',
            fillValue: kitIndex == 3 ? 0xFF6BE5FA : tile.centerHex,
            fillGradientValue: kitIndex == 3 ? 0xFF2DD99A : tile.brHex,
            strokeValue: 0xEEFFFFFF,
            strokeWidth: 1.4,
            cornerRadius: 14,
            glass: true,
            shadowBlur: 18,
            shadowColorValue: kitIndex == 3 ? 0x6618C6E8 : 0x663ED416,
          ),
        );
        _setOverrideDirect(
          shape.id,
          overrideFor(shape.id).copyWith(
            mosaicTiles: true,
            mosaicPaletteIndex: kitIndex == 3 ? 2 : 1,
            mosaicGap: 5.0,
            mosaicCornerRadius: 7.0,
            mosaicGlow: 0.85,
          ),
        );
      case 2:
        final v =
            kLeafBannerVariants6[variantIndex.clamp(
              0,
              kLeafBannerVariants6.length - 1,
            )];
        shape = addShape(StudioShapeKind.leafBanner);
        updateShape(
          shape.copyWith(
            text: 'VECTOR\n${v.name}',
            fillValue: v.topHex,
            fillGradientValue: v.botHex,
            strokeValue: 0xEEFFFFFF,
            strokeWidth: 1.5,
            glass: true,
            glossIntensity: 0.9,
            shadowBlur: 18,
            shadowColorValue: v.shadowHex,
          ),
        );
      case 5:
        shape = addShape(StudioShapeKind.waterSplash);
        updateShape(
          shape.copyWith(
            text: 'Water Splash',
            fillValue: 0xFF9CD9F8,
            fillGradientValue: 0xFF067EF6,
            strokeValue: 0xEEFFFFFF,
            strokeWidth: 1.5,
            glass: true,
            glossIntensity: 0.95,
            shadowBlur: 18,
            shadowColorValue: 0x77067EF6,
          ),
        );
      case 4:
        final card =
            kRecenterDeckCards[variantIndex.clamp(
              0,
              kRecenterDeckCards.length - 1,
            )];
        shape = addShape(StudioShapeKind.rect);
        updateShape(
          shape.copyWith(
            text: card.title,
            fillValue: card.stageTopHex,
            fillGradientValue: card.stageBotHex,
            strokeValue: card.frameHex,
            strokeWidth: 3.0,
            cornerRadius: 24,
            shadowBlur: 22,
            shadowColorValue: 0x44153820,
          ),
        );
      case 6:
      case 7:
      case 8:
        final isRed = kitIndex == 6;
        final cTop = isRed
            ? kRedTonePalette[variantIndex.clamp(0, kRedTonePalette.length - 1)]
                  .hex
            : kitIndex == 7
            ? kThirtyShadesOfBlue[variantIndex.clamp(
                    0,
                    kThirtyShadesOfBlue.length - 1,
                  )]
                  .hex
            : kBlueTonePalette[variantIndex.clamp(
                    0,
                    kBlueTonePalette.length - 1,
                  )]
                  .hex;
        final cBot = isRed
            ? 0xFF660000
            : (kitIndex == 7 ? 0xFF0B1B4D : 0xFF001F3F);
        shape = addShape(StudioShapeKind.pill);
        updateShape(
          shape.copyWith(
            text: isRed ? 'RED MIRROR' : 'BLUE MIRROR',
            width: 82,
            height: 156,
            fillValue: cTop,
            fillGradientValue: cBot,
            strokeValue: 0xFFFFFFFF,
            strokeWidth: 1.6,
            cornerRadius: 99,
            glass: true,
            shadowBlur: 18,
            shadowColorValue: (cTop & 0x00FFFFFF) | 0x77000000,
            reflectionOpacity: 0.55,
            reflectionHeight: 0.35,
          ),
        );
      default:
        final recipe =
            kLiquidGlassSurfaceRecipes[variantIndex.clamp(
              0,
              kLiquidGlassSurfaceRecipes.length - 1,
            )];
        shape = addShape(StudioShapeKind.rect);
        updateShape(
          shape.copyWith(
            text: recipe.label,
            fillValue: recipe.topColor,
            fillGradientValue: recipe.bottomColor,
            strokeValue: recipe.borderColor,
            strokeWidth: 1.5,
            glass: true,
            glossIntensity: 0.92,
            cornerRadius: 20,
            shadowBlur: 18,
            shadowColorValue: recipe.shadowColor,
          ),
        );
    }
    selectElement(shape.id);
    savePersisted();
    notifyListeners();
  }

  void pasteStyle(String id) {
    if (_copiedStyle == null) return;
    final cur = overrideFor(id);
    updateElement(id, cur.applyStyleFrom(_copiedStyle!));
  }

  StudioShape? shapeById(String id) {
    for (final shape in _shapes) {
      if (shape.id == id) return shape;
    }
    return null;
  }

  int _nextShapeSeq(StudioShapeKind kind) {
    final prefix = 'Shape:${kind.name}';
    var max = 0;
    for (final shape in _shapes) {
      if (!shape.id.startsWith(prefix)) continue;
      final n = int.tryParse(shape.id.substring(prefix.length)) ?? 0;
      if (n > max) max = n;
    }
    return max + 1;
  }

  /// Adds a free-form primitive near the canvas centre and returns it so the
  /// caller can select it. Move/resize afterwards flow through the normal
  /// ElementOverride on the shape id (drag + corner handles).
  StudioShape addShape(StudioShapeKind kind) {
    _recordUndo();
    final id = 'Shape:${kind.name}${_nextShapeSeq(kind)}';
    final (w, h, fill, grad, strokeW, text) = switch (kind) {
      StudioShapeKind.pen => (140.0, 120.0, 0xFF8B5CF6, null, 2.5, ''),
      StudioShapeKind.rect => (120.0, 64.0, 0xFF10B981, null, 0.0, ''),
      StudioShapeKind.triangle => (110.0, 90.0, 0xFF8B5CF6, null, 0.0, ''),
      StudioShapeKind.line => (160.0, 24.0, 0xFF10B981, null, 3.0, ''),
      StudioShapeKind.text => (180.0, 44.0, 0xFF0F172A, null, 0.0, 'DISPLAY'),
      StudioShapeKind.ellipse => (120.0, 80.0, 0xFF3B82F6, null, 0.0, ''),
      StudioShapeKind.star => (120.0, 110.0, 0xFFFACC15, null, 0.0, ''),
      StudioShapeKind.arrow => (170.0, 64.0, 0xFFF97316, null, 0.0, ''),
      StudioShapeKind.polygon => (130.0, 120.0, 0xFF06B6D4, null, 0.0, ''),
      StudioShapeKind.ribbon => (
        280.0,
        74.0,
        0xFFE11D48,
        0xFFF472B6,
        0.0,
        'RIBBON',
      ),
      StudioShapeKind.wave => (320.0, 56.0, 0xFFFEF08A, 0xFFFACC15, 0.0, ''),
      StudioShapeKind.flowerBlob => (
        140.0,
        140.0,
        0xFFF9A8D4,
        0xFFF472B6,
        0.0,
        '',
      ),
      StudioShapeKind.starburst => (
        118.0,
        118.0,
        0xFFFACC15,
        0xFFF97316,
        0.0,
        'NEW',
      ),
      StudioShapeKind.rayBurst => (180.0, 90.0, 0xFFFFFFFF, null, 3.5, ''),
      StudioShapeKind.pill => (
        148.0,
        42.0,
        0xFFEC4899,
        0xFF9333EA,
        0.0,
        'SHOP NOW',
      ),
      StudioShapeKind.glowOrb => (
        180.0,
        180.0,
        0x8838BDF8,
        0x0038BDF8,
        0.0,
        '',
      ),
      StudioShapeKind.archWindow => (
        112.0,
        210.0,
        0xFFFFFFFF,
        null,
        1.5,
        'ARCH',
      ),
      StudioShapeKind.sCurveSplit => (
        240.0,
        360.0,
        0xFF00B4FF,
        0xFFEC4899,
        2.0,
        '',
      ),
      StudioShapeKind.neumorphCard => (
        220.0,
        58.0,
        0xFFEAF1FA,
        null,
        0.0,
        'Soft Card',
      ),
      StudioShapeKind.capsulePortal => (
        92.0,
        248.0,
        0xFF0A144A,
        0xFF00A8FF,
        2.5,
        '',
      ),
      StudioShapeKind.neonBacklitCard => (
        136.0,
        186.0,
        0xFF222C34,
        0xFF1B2329,
        0.0,
        '',
      ),
      StudioShapeKind.goldRingBadge => (54.0, 54.0, 0x00000000, null, 1.5, '★'),
      StudioShapeKind.leafBanner => (
        160.0,
        92.0,
        0xFF21A6FF,
        0xFF006CE0,
        1.5,
        'BANNER',
      ),
      StudioShapeKind.waterSplash => (
        120.0,
        104.0,
        0xFF00D2FF,
        0xFF0061FF,
        1.5,
        '',
      ),
      StudioShapeKind.mosaicTile => (
        140.0,
        140.0,
        0xFF2DD99A,
        0xFF18C6E8,
        1.2,
        '',
      ),
      StudioShapeKind.dividerBand => (
        320.0,
        44.0,
        0xFF6366F1,
        0xFF38BDF8,
        0.0,
        '',
      ),
    };
    final shape = StudioShape(
      id: id,
      kind: kind,
      x: ((_viewport.width - w) / 2).clamp(8.0, 720.0),
      y: (_viewport.height * 0.35).clamp(60.0, 1400.0),
      width: w,
      height: h,
      fillValue: fill,
      fillGradientValue: grad,
      rotationDeg: kind == StudioShapeKind.ribbon ? -18.0 : 0.0,
      cornerRadius: kind == StudioShapeKind.pill ? 99.0 : 12.0,
      blurSigma: kind == StudioShapeKind.glowOrb ? 26.0 : 0.0,
      gradientType: kind == StudioShapeKind.glowOrb ? 1 : 0,
      pointsCount: kind == StudioShapeKind.dividerBand
          ? 1
          : kind == StudioShapeKind.starburst
          ? 16
          : kind == StudioShapeKind.flowerBlob
          ? 12
          : kind == StudioShapeKind.rayBurst
          ? 6
          : kind == StudioShapeKind.wave
          ? 7
          : 10,
      shadowBlur: kind == StudioShapeKind.pill ? 8.0 : 0.0,
      fontSize: kind == StudioShapeKind.text ? 20.0 : 13.0,
      fontWeightLevel:
          kind == StudioShapeKind.text || kind == StudioShapeKind.pill ? 3 : 2,
      strokeWidth: strokeW,
      text: text,
      points: kind == StudioShapeKind.pen
          ? const [
              Offset(0.5, 0.04),
              Offset(0.96, 0.36),
              Offset(0.8, 0.92),
              Offset(0.2, 0.92),
              Offset(0.04, 0.36),
            ]
          : const [],
    );
    _shapes.add(shape);
    registerElement(id);
    if (kind != StudioShapeKind.line) registerElement('$id:Text');
    _shapesPanelOpen = false;
    savePersisted();
    notifyListeners();
    return shape;
  }

  StudioShape addDividerShape(
    int dividerIndex, {
    int edge = 0,
    int? colorHex,
    int? gradHex,
  }) {
    final idx = dividerIndex.clamp(1, 18);
    final fill = colorHex ?? 0xFF6366F1;
    final grad = gradHex ?? 0xFF38BDF8;
    final shape = addShape(
      StudioShapeKind.dividerBand,
    ).copyWith(pointsCount: idx, fillValue: fill, fillGradientValue: grad);
    final shapeIndex = _shapes.indexWhere((s) => s.id == shape.id);
    if (shapeIndex >= 0) {
      _shapes[shapeIndex] = shape;
    }
    _setOverrideDirect(
      shape.id,
      overrideFor(shape.id).copyWith(
        dividerShapeIndex: idx,
        dividerEdge: edge.clamp(0, 1),
        dividerColorValue: fill,
      ),
    );
    selectElement(shape.id);
    savePersisted();
    notifyListeners();
    return shape;
  }

  /// Inserts a live editable SVG vector shape (from `path_editor` or SVG Hub)
  /// directly onto the dashboard canvas.
  StudioShape addVectorSvgShape(
    String svgMarkup, {
    double width = 160,
    double height = 120,
  }) {
    _recordUndo();
    final id = 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect)}';
    final shape = StudioShape(
      id: id,
      kind: StudioShapeKind.rect,
      x: ((_viewport.width - width) / 2).clamp(8.0, 720.0),
      y: (_viewport.height * 0.32).clamp(60.0, 1400.0),
      width: width,
      height: height,
      fillValue: 0x00000000,
      svgMarkup: svgMarkup,
    );
    _shapes.add(shape);
    registerElement(id);
    _shapesPanelOpen = false;
    _selectedId = id;
    savePersisted();
    notifyListeners();
    return shape;
  }

  /// Inserts a live Lottie JSON animation directly onto the dashboard canvas.
  StudioShape addLottieShape(
    String lottieJson, {
    double width = 130,
    double height = 130,
  }) {
    _recordUndo();
    final id = 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect)}';
    final shape = StudioShape(
      id: id,
      kind: StudioShapeKind.rect,
      x: ((_viewport.width - width) / 2).clamp(8.0, 720.0),
      y: (_viewport.height * 0.32).clamp(60.0, 1400.0),
      width: width,
      height: height,
      fillValue: 0x00000000,
      lottieJson: lottieJson,
    );
    _shapes.add(shape);
    registerElement(id);
    _shapesPanelOpen = false;
    _selectedId = id;
    savePersisted();
    notifyListeners();
    return shape;
  }

  /// Inserts a predefault 60fps procedural Motion Graphic directly onto the
  /// dashboard canvas (wave, grid, sparkles, neon rings, plasma, laser, etc.).
  StudioShape addMotionGraphicShape(
    String preset, {
    double width = 220,
    double height = 140,
    int zLayer = -1,
  }) {
    _recordUndo();
    final id = 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect)}';
    final shape = StudioShape(
      id: id,
      kind: StudioShapeKind.rect,
      x: ((_viewport.width - width) / 2).clamp(6.0, 720.0),
      y: (_viewport.height * 0.24).clamp(40.0, 1400.0),
      width: width,
      height: height,
      fillValue: 0x00000000,
      zLayer: zLayer,
      motionGraphicPreset: preset,
    );
    _shapes.add(shape);
    registerElement(id);
    _shapesPanelOpen = false;
    _selectedId = id;
    savePersisted();
    notifyListeners();
    return shape;
  }

  /// Inserts a predefault looping Motion Video backdrop/FX panel or local `.mp4`
  /// onto the dashboard canvas cleanly.
  StudioShape addMotionVideoShape(
    String preset, {
    String? videoPath,
    double width = 240,
    double height = 148,
    int zLayer = -1,
  }) {
    _recordUndo();
    final id = 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect)}';
    final shape = StudioShape(
      id: id,
      kind: StudioShapeKind.rect,
      x: ((_viewport.width - width) / 2).clamp(6.0, 720.0),
      y: (_viewport.height * 0.20).clamp(40.0, 1400.0),
      width: width,
      height: height,
      fillValue: 0x00000000,
      zLayer: zLayer,
      motionVideoPreset: preset,
      videoPath: videoPath,
    );
    _shapes.add(shape);
    registerElement(id);
    _shapesPanelOpen = false;
    _selectedId = id;
    savePersisted();
    notifyListeners();
    return shape;
  }

  Future<bool> pickAndAddMotionVideoShape() async {
    try {
      final picked = await _channel.invokeMethod<String>('pickImage', {
        'folder': 'clips',
      });
      if (picked == null || picked.isEmpty) return false;
      addMotionVideoShape('custom_clip', videoPath: picked, zLayer: -1);
      return true;
    } catch (_) {
      return false;
    }
  }

  void setCanvasShaderPreset(int index) {
    final next = index.clamp(0, 10);
    if (_canvasShaderPresetIndex == next) return;
    _recordUndo();
    _canvasShaderPresetIndex = next;
    savePersisted();
    notifyListeners();
  }

  void setCanvasShaderOpacity(double value) {
    final v = value.clamp(0.08, 0.92);
    if ((_canvasShaderOpacity - v).abs() < 0.001) return;
    _canvasShaderOpacity = v;
    savePersisted();
    notifyListeners();
  }

  void updateShape(StudioShape next) {
    final index = _shapes.indexWhere((s) => s.id == next.id);
    if (index < 0) return;
    _recordUndo();
    _shapes[index] = next;
    savePersisted();
    notifyListeners();
  }

  /// Figma Cmd+D for shapes: a copy offset by (+16,+16) becomes the new
  /// topmost shape and is selected immediately.
  StudioShape? duplicateShape(String id) {
    final index = _shapes.indexWhere((s) => s.id == id);
    if (index < 0) return null;
    _recordUndo();
    final src = _shapes[index];
    final copy = src.copyWith(
      id: 'Shape:${src.kind.name}${_nextShapeSeq(src.kind)}',
      x: (src.x + 16).clamp(0.0, 720.0),
      y: (src.y + 16).clamp(0.0, 1600.0),
    );
    _shapes.insert(index + 1, copy);
    registerElement(copy.id);
    if (copy.kind != StudioShapeKind.line) {
      registerElement('${copy.id}:Text');
    }
    final srcOv = _overrides[src.id];
    if (srcOv != null) _overrides[copy.id] = srcOv;
    _selectedId = copy.id;
    savePersisted();
    notifyListeners();
    return copy;
  }

  /// 1-tap Symmetry Mirror duplicate across the canvas X or Y center.
  StudioShape? mirrorShape(String id, {bool horizontal = true}) {
    final index = _shapes.indexWhere((s) => s.id == id);
    if (index < 0) return null;
    _recordUndo();
    final src = _shapes[index];
    final vw = _viewport.width > 120 ? _viewport.width : 360.0;
    final vh = _viewport.height > 240 ? _viewport.height : 780.0;
    final nx = horizontal ? (vw - src.x - src.width).clamp(0.0, vw) : src.x;
    final ny = horizontal ? src.y : (vh - src.y - src.height).clamp(0.0, vh);
    final copy = src.copyWith(
      id: 'Shape:${src.kind.name}${_nextShapeSeq(src.kind)}',
      x: nx,
      y: ny,
      rotationDeg: horizontal ? -src.rotationDeg : src.rotationDeg,
    );
    _shapes.insert(index + 1, copy);
    registerElement(copy.id);
    if (copy.kind != StudioShapeKind.line) {
      registerElement('${copy.id}:Text');
    }
    _selectedId = copy.id;
    savePersisted();
    notifyListeners();
    return copy;
  }

  /// Adds an outer or inset/inner shadow layer (up to 4) to [id].
  void addShadowToShape(String id, {bool inset = false}) {
    final s = shapeById(id);
    if (s == null || s.shadows.length >= 4) return;
    final defaultColor = inset
        ? 0x66FFFFFF
        : (s.shadows.isEmpty ? 0xAAFF5A00 : 0xAA00E5FF);
    final next = [
      ...s.shadows,
      StudioShadowLayer(
        dx: inset ? -4 : (s.shadows.isEmpty ? -4 : 4),
        dy: inset ? -4 : (s.shadows.isEmpty ? -8 : 10),
        blur: inset ? 10 : 20,
        color: defaultColor,
        inset: inset,
      ),
    ];
    updateShape(s.copyWith(shadows: next));
  }

  void updateShadowOnShape(String id, int index, StudioShadowLayer layer) {
    final s = shapeById(id);
    if (s == null || index < 0 || index >= s.shadows.length) return;
    final next = [...s.shadows]..[index] = layer;
    updateShape(s.copyWith(shadows: next));
  }

  void removeShadowOnShape(String id, int index) {
    final s = shapeById(id);
    if (s == null || index < 0 || index >= s.shadows.length) return;
    final next = [...s.shadows]..removeAt(index);
    updateShape(s.copyWith(shadows: next));
  }

  /// Adds a stop (up to 6) to the shape's dynamic multi-stop gradient list.
  void addGradientStopToShape(String id) {
    final s = shapeById(id);
    if (s == null || s.gradientStops.length >= 6) return;
    final base = s.gradientStops.isNotEmpty
        ? List<StudioGradientStop>.from(s.gradientStops)
        : <StudioGradientStop>[
            StudioGradientStop(color: s.fillValue, pos: 0.0),
            if (s.fillMidValue != null)
              StudioGradientStop(color: s.fillMidValue!, pos: 0.5),
            StudioGradientStop(
              color: s.fillGradientValue ?? 0xFF0EA5E9,
              pos: 1.0,
            ),
          ];
    if (base.length < 6) {
      base.add(const StudioGradientStop(color: 0xFFEC4899, pos: 0.65));
    }
    base.sort((a, b) => a.pos.compareTo(b.pos));
    updateShape(s.copyWith(gradientStops: base));
  }

  void updateGradientStopOnShape(
    String id,
    int index,
    StudioGradientStop stop,
  ) {
    final s = shapeById(id);
    if (s == null || index < 0 || index >= s.gradientStops.length) return;
    final next = [...s.gradientStops]..[index] = stop;
    next.sort((a, b) => a.pos.compareTo(b.pos));
    updateShape(s.copyWith(gradientStops: next));
  }

  void removeGradientStopOnShape(String id, int index) {
    final s = shapeById(id);
    if (s == null || index < 0 || index >= s.gradientStops.length) return;
    final next = [...s.gradientStops]..removeAt(index);
    updateShape(s.copyWith(gradientStops: next));
  }

  void applyMaskImageToShape(String id, String sourcePath) {
    final s = shapeById(id);
    if (s == null) return;
    updateShape(
      s.copyWith(
        maskImageSource: sourcePath,
        maskImageScale: 1.0,
        maskImageDx: 0.0,
        maskImageDy: 0.0,
        maskImageOpacity: 1.0,
      ),
    );
  }

  void clearMaskImageOnShape(String id) {
    final s = shapeById(id);
    if (s == null) return;
    updateShape(s.copyWith(clearMaskImage: true));
  }

  /// Bring forward / send backward within the shape stack (later shapes
  /// paint on top, front-most hit testing follows the same order).
  void moveShapeInStack(String id, {required bool forward}) {
    final index = _shapes.indexWhere((s) => s.id == id);
    if (index < 0) return;
    final target = forward ? index + 1 : index - 1;
    if (target < 0 || target >= _shapes.length) return;
    _recordUndo();
    final item = _shapes.removeAt(index);
    _shapes.insert(target, item);
    savePersisted();
    notifyListeners();
  }

  void setShapeZLayer(String id, int zLayer) {
    final s = shapeById(id);
    if (s == null) return;
    updateShape(s.copyWith(zLayer: zLayer.clamp(-1, 1)));
  }

  void toggleShapeLocked(String id) {
    final s = shapeById(id);
    if (s == null) return;
    updateShape(s.copyWith(locked: !s.locked));
  }

  void toggleShapeHidden(String id) {
    final s = shapeById(id);
    if (s == null) return;
    updateShape(s.copyWith(hidden: !s.hidden));
  }

  /// Drops a curated multi-layer editable Vector Poster Kit (matching our 5
  /// benchmark visual languages) composed strictly of native [StudioShape]
  /// layers so every color, angle, gradient, shadow & text remains editable.
  List<StudioShape> applyPosterKit(String kitId) {
    _recordUndo();
    final vw = (_viewport.width > 120 ? _viewport.width : 360.0);
    final specs = switch (kitId) {
      'revital_ribbons' => <StudioShape>[
        StudioShape(
          id: 'Shape:ribbon${_nextShapeSeq(StudioShapeKind.ribbon)}',
          kind: StudioShapeKind.ribbon,
          x: -24,
          y: 44,
          width: vw + 60,
          height: 82,
          fillValue: 0xFFC80000,
          fillGradientValue: 0xFF991B1B,
          gradientAngleDeg: 0,
          rotationDeg: -22,
          zLayer: -1,
          text: 'Noix de Palme',
          fontFamily: 'serif',
          fontSize: 18,
          shadowBlur: 10,
          shadowDy: 4,
        ),
        StudioShape(
          id: 'Shape:ribbon${_nextShapeSeq(StudioShapeKind.ribbon) + 1}',
          kind: StudioShapeKind.ribbon,
          x: -18,
          y: 128,
          width: vw + 60,
          height: 82,
          fillValue: 0xFFFFAAD0,
          fillGradientValue: 0xFFF472B6,
          gradientAngleDeg: 0,
          rotationDeg: -22,
          zLayer: -1,
          text: 'Fraise & Rose',
          fontFamily: 'serif',
          fontSize: 18,
          shadowBlur: 10,
          shadowDy: 4,
        ),
        StudioShape(
          id: 'Shape:ribbon${_nextShapeSeq(StudioShapeKind.ribbon) + 2}',
          kind: StudioShapeKind.ribbon,
          x: -12,
          y: 212,
          width: vw + 60,
          height: 82,
          fillValue: 0xFFDDA856,
          fillGradientValue: 0xFFCA8A04,
          gradientAngleDeg: 0,
          rotationDeg: -22,
          zLayer: -1,
          text: 'Beurre de Karite',
          fontFamily: 'serif',
          fontSize: 18,
          shadowBlur: 10,
          shadowDy: 4,
        ),
      ],
      'nivea_split' => <StudioShape>[
        StudioShape(
          id: 'Shape:glowOrb${_nextShapeSeq(StudioShapeKind.glowOrb)}',
          kind: StudioShapeKind.glowOrb,
          x: -30,
          y: 36,
          width: 220,
          height: 220,
          fillValue: 0x66F472B6,
          fillGradientValue: 0x00FCE1E8,
          gradientType: 1,
          blurSigma: 28,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:ribbon${_nextShapeSeq(StudioShapeKind.ribbon)}',
          kind: StudioShapeKind.ribbon,
          x: vw * 0.42,
          y: 54,
          width: vw * 0.78,
          height: 94,
          fillValue: 0xFFFB7185,
          fillGradientValue: 0xFFBE185D,
          rotationDeg: -36,
          zLayer: -1,
          shadowBlur: 14,
          shadowDx: 4,
          shadowDy: 8,
        ),
        StudioShape(
          id: 'Shape:pill${_nextShapeSeq(StudioShapeKind.pill)}',
          kind: StudioShapeKind.pill,
          x: 24,
          y: 120,
          width: 92,
          height: 34,
          fillValue: 0xFFEC4899,
          fillGradientValue: 0xFF9D174D,
          gradientAngleDeg: 0,
          cornerRadius: 12,
          text: 'NEW',
          fontSize: 14,
          fontWeightLevel: 3,
          shadowBlur: 8,
          shadowDy: 3,
          zLayer: 1,
        ),
      ],
      'poppi_scallop' => <StudioShape>[
        StudioShape(
          id: 'Shape:wave${_nextShapeSeq(StudioShapeKind.wave)}',
          kind: StudioShapeKind.wave,
          x: 0,
          y: 180,
          width: vw,
          height: 62,
          fillValue: 0xFFFFF000,
          fillGradientValue: 0xFFFACC15,
          pointsCount: 9,
          waveAmplitude: 0.28,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:flowerBlob${_nextShapeSeq(StudioShapeKind.flowerBlob)}',
          kind: StudioShapeKind.flowerBlob,
          x: vw * 0.56,
          y: 260,
          width: 124,
          height: 124,
          fillValue: 0xFFFFC0D3,
          fillGradientValue: 0xFFF43F5E,
          pointsCount: 12,
          zLayer: 0,
        ),
        StudioShape(
          id: 'Shape:starburst${_nextShapeSeq(StudioShapeKind.starburst)}',
          kind: StudioShapeKind.starburst,
          x: 24,
          y: 280,
          width: 96,
          height: 96,
          fillValue: 0xFF00EAD3,
          fillGradientValue: 0xFF0EA5E9,
          pointsCount: 16,
          text: '100%',
          fontSize: 13,
          fontWeightLevel: 3,
          zLayer: 1,
        ),
      ],
      'lightfit_horizon' => <StudioShape>[
        StudioShape(
          id: 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect)}',
          kind: StudioShapeKind.rect,
          x: 0,
          y: 340,
          width: vw,
          height: 360,
          fillValue: 0xFF7376E8,
          fillGradientValue: 0xFF4F46E5,
          gradientAngleDeg: 90,
          cornerRadius: 0,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:glowOrb${_nextShapeSeq(StudioShapeKind.glowOrb)}',
          kind: StudioShapeKind.glowOrb,
          x: (vw - 240) / 2,
          y: 72,
          width: 240,
          height: 160,
          fillValue: 0x66FFFFFF,
          fillGradientValue: 0x00B59EDB,
          gradientType: 1,
          blurSigma: 30,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:rayBurst${_nextShapeSeq(StudioShapeKind.rayBurst)}',
          kind: StudioShapeKind.rayBurst,
          x: 24,
          y: 78,
          width: vw - 48,
          height: 78,
          strokeValue: 0xFFFFFFFF,
          strokeWidth: 3.0,
          pointsCount: 6,
          zLayer: 0,
        ),
      ],
      'shaammeel_wave' => <StudioShape>[
        StudioShape(
          id: 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect)}',
          kind: StudioShapeKind.rect,
          x: 0,
          y: 0,
          width: vw,
          height: 360,
          fillValue: 0xFF243B4D,
          fillGradientValue: 0xFF162735,
          gradientAngleDeg: 135,
          cornerRadius: 0,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:sCurveSplit${_nextShapeSeq(StudioShapeKind.sCurveSplit)}',
          kind: StudioShapeKind.sCurveSplit,
          x: -28,
          y: -10,
          width: vw * 0.56,
          height: 370,
          fillValue: 0xFFFACC15,
          fillMidValue: 0xFFFDE047,
          fillGradientValue: 0xFFEAB308,
          shadowColorValue: 0x99000000,
          shadowBlur: 18,
          shadowDx: 8,
          shadowDy: 10,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:text${_nextShapeSeq(StudioShapeKind.text)}',
          kind: StudioShapeKind.text,
          x: 36,
          y: 132,
          width: vw - 72,
          height: 46,
          fillValue: 0x00000000,
          text: 'SHAAMMEEL',
          fontSize: 28,
          fontWeightLevel: 3,
          textColorValue: 0xFFFFFFFF,
          extrudeDepth: 2,
          zLayer: 1,
        ),
        StudioShape(
          id: 'Shape:pill${_nextShapeSeq(StudioShapeKind.pill)}',
          kind: StudioShapeKind.pill,
          x: vw * 0.24,
          y: 196,
          width: 88,
          height: 28,
          fillValue: 0xFFFACC15,
          text: 'EXPLORE',
          textColorValue: 0xFF162735,
          fontSize: 9.5,
          shadowBlur: 8,
          shadowDy: 4,
          zLayer: 1,
        ),
        StudioShape(
          id: 'Shape:pill${_nextShapeSeq(StudioShapeKind.pill) + 1}',
          kind: StudioShapeKind.pill,
          x: vw * 0.52,
          y: 196,
          width: 88,
          height: 28,
          fillValue: 0xFFFDE047,
          text: 'STUDIO',
          textColorValue: 0xFF162735,
          fontSize: 9.5,
          shadowBlur: 8,
          shadowDy: 4,
          zLayer: 1,
        ),
      ],
      'inside_neon_curve' => <StudioShape>[
        StudioShape(
          id: 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect)}',
          kind: StudioShapeKind.rect,
          x: 0,
          y: 0,
          width: vw,
          height: 420,
          fillValue: 0xFF030A2B,
          fillMidValue: 0xFF0A144A,
          fillGradientValue: 0xFF02061A,
          gradientAngleDeg: 135,
          cornerRadius: 0,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:sCurveSplit${_nextShapeSeq(StudioShapeKind.sCurveSplit)}',
          kind: StudioShapeKind.sCurveSplit,
          x: -24,
          y: 0,
          width: vw * 0.62,
          height: 420,
          fillValue: 0xFFE2E8F0,
          fillMidValue: 0xFFCBD5E1,
          fillGradientValue: 0xFF94A3B8,
          strokeValue: 0xFFEC4899,
          strokeWidth: 4.5,
          shadowColorValue: 0xCC00B4FF,
          shadowBlur: 20,
          shadowDx: 4,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:glowOrb${_nextShapeSeq(StudioShapeKind.glowOrb)}',
          kind: StudioShapeKind.glowOrb,
          x: vw * 0.34,
          y: 230,
          width: 190,
          height: 190,
          fillValue: 0xAAEC4899,
          fillGradientValue: 0x006D28D9,
          gradientType: 1,
          blurSigma: 28,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:text${_nextShapeSeq(StudioShapeKind.text)}',
          kind: StudioShapeKind.text,
          x: vw * 0.42,
          y: 120,
          width: 180,
          height: 42,
          fillValue: 0x00000000,
          text: 'I N S I D E',
          fontSize: 22,
          fontWeightLevel: 2,
          textColorValue: 0xFFFFFFFF,
          zLayer: 1,
        ),
      ],
      'neumorph_login' => <StudioShape>[
        StudioShape(
          id: 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect)}',
          kind: StudioShapeKind.rect,
          x: 0,
          y: 0,
          width: vw,
          height: 430,
          fillValue: 0xFFEAF1FA,
          fillGradientValue: 0xFFDCE7F5,
          gradientAngleDeg: 135,
          cornerRadius: 0,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:neumorphCard${_nextShapeSeq(StudioShapeKind.neumorphCard)}',
          kind: StudioShapeKind.neumorphCard,
          x: (vw - 88) / 2,
          y: 36,
          width: 88,
          height: 88,
          fillValue: 0xFFEAF1FA,
          cornerRadius: 26,
          text: '◆',
          textColorValue: 0xFF2563EB,
          fontSize: 32,
          shadowBlur: 16,
          shadowDx: 8,
          shadowDy: 8,
          zLayer: 0,
        ),
        StudioShape(
          id: 'Shape:text${_nextShapeSeq(StudioShapeKind.text)}',
          kind: StudioShapeKind.text,
          x: 24,
          y: 140,
          width: vw - 48,
          height: 36,
          fillValue: 0x00000000,
          text: 'Welcome Back',
          textColorValue: 0xFF0F172A,
          fontSize: 22,
          fontWeightLevel: 3,
          zLayer: 1,
        ),
        StudioShape(
          id: 'Shape:neumorphCard${_nextShapeSeq(StudioShapeKind.neumorphCard) + 1}',
          kind: StudioShapeKind.neumorphCard,
          x: 28,
          y: 190,
          width: vw - 56,
          height: 46,
          fillValue: 0xFFEAF1FA,
          cornerRadius: 23,
          text: 'Username or Email',
          textColorValue: 0xFF64748B,
          fontSize: 12,
          shadowBlur: 10,
          zLayer: 0,
        ),
        StudioShape(
          id: 'Shape:neumorphCard${_nextShapeSeq(StudioShapeKind.neumorphCard) + 2}',
          kind: StudioShapeKind.neumorphCard,
          x: 28,
          y: 248,
          width: vw - 56,
          height: 46,
          fillValue: 0xFFEAF1FA,
          cornerRadius: 23,
          text: 'Password ••••••',
          textColorValue: 0xFF64748B,
          fontSize: 12,
          shadowBlur: 10,
          zLayer: 0,
        ),
        StudioShape(
          id: 'Shape:pill${_nextShapeSeq(StudioShapeKind.pill)}',
          kind: StudioShapeKind.pill,
          x: 28,
          y: 316,
          width: vw - 56,
          height: 48,
          fillValue: 0xFF2563EB,
          fillMidValue: 0xFF3B82F6,
          fillGradientValue: 0xFF4F46E5,
          text: 'Login →',
          textColorValue: 0xFFFFFFFF,
          fontSize: 15,
          shadowColorValue: 0xAA2563EB,
          shadowBlur: 18,
          shadowDy: 8,
          zLayer: 1,
        ),
      ],
      'smoothie_arch_trio' => <StudioShape>[
        for (final col in const [
          (0, 0xFFF59E0B, 'Orange'),
          (1, 0xFF7D9B3D, 'Apple'),
          (2, 0xFFEF5577, 'Berry'),
        ]) ...[
          StudioShape(
            id: 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect) + col.$1}',
            kind: StudioShapeKind.rect,
            x: col.$1 * (vw / 3),
            y: 32,
            width: vw / 3 + 1,
            height: 290,
            fillValue: col.$2,
            cornerRadius: 0,
            zLayer: -1,
          ),
          StudioShape(
            id: 'Shape:archWindow${_nextShapeSeq(StudioShapeKind.archWindow) + col.$1}',
            kind: StudioShapeKind.archWindow,
            x: col.$1 * (vw / 3) + 8,
            y: 64,
            width: (vw / 3) - 16,
            height: 230,
            fillValue: 0xFFFFFFFF,
            strokeValue: col.$2,
            strokeWidth: 2.0,
            text: col.$3,
            textColorValue: col.$2,
            fontSize: 14,
            shadowBlur: 8,
            shadowDy: 4,
            zLayer: 0,
          ),
          StudioShape(
            id: 'Shape:wave${_nextShapeSeq(StudioShapeKind.wave) + col.$1}',
            kind: StudioShapeKind.wave,
            x: col.$1 * (vw / 3) + 8,
            y: 232,
            width: (vw / 3) - 16,
            height: 62,
            fillValue: col.$2,
            fillGradientValue: col.$2,
            pointsCount: 4,
            waveAmplitude: 0.24,
            zLayer: 0,
          ),
        ],
      ],
      'icepop_stripes' => <StudioShape>[
        for (final st in const [
          (0, 0xFF9D62A6),
          (1, 0xFF07A6AF),
          (2, 0xFFE6769E),
        ])
          StudioShape(
            id: 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect) + st.$1}',
            kind: StudioShapeKind.rect,
            x: st.$1 * (vw / 3),
            y: 24,
            width: vw / 3 + 1,
            height: 310,
            fillValue: st.$2,
            cornerRadius: 0,
            zLayer: -1,
          ),
        StudioShape(
          id: 'Shape:wave${_nextShapeSeq(StudioShapeKind.wave)}',
          kind: StudioShapeKind.wave,
          x: 0,
          y: 274,
          width: vw,
          height: 68,
          fillValue: 0xFFFDE047,
          fillGradientValue: 0xFFFACC15,
          pointsCount: 5,
          waveAmplitude: 0.26,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:text${_nextShapeSeq(StudioShapeKind.text)}',
          kind: StudioShapeKind.text,
          x: 24,
          y: 42,
          width: vw - 48,
          height: 62,
          fillValue: 0x00000000,
          text: 'ICE POP',
          textColorValue: 0xFFFDE047,
          fontSize: 42,
          fontWeightLevel: 3,
          textStrokeWidth: 3.5,
          textStrokeColorValue: 0xFFFFFFFF,
          extrudeDepth: 5.0,
          zLayer: 1,
        ),
        StudioShape(
          id: 'Shape:ribbon${_nextShapeSeq(StudioShapeKind.ribbon)}',
          kind: StudioShapeKind.ribbon,
          x: 28,
          y: 256,
          width: vw - 56,
          height: 38,
          fillValue: 0xFFE11D48,
          fillGradientValue: 0xFFBE123C,
          rotationDeg: -5,
          skewDeg: 14,
          text: 'FRESH FRUIT CHILL',
          textColorValue: 0xFFFFFFFF,
          fontSize: 13,
          shadowBlur: 10,
          shadowDy: 5,
          zLayer: 1,
        ),
      ],
      'volt_sphere_270' => <StudioShape>[
        StudioShape(
          id: 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect)}',
          kind: StudioShapeKind.rect,
          x: 0,
          y: 0,
          width: vw,
          height: 430,
          fillValue: 0xFF18C729,
          fillMidValue: 0xFF9BE800,
          fillGradientValue: 0xFFFEF500,
          gradientAngleDeg: 135,
          cornerRadius: 0,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:ellipse${_nextShapeSeq(StudioShapeKind.ellipse)}',
          kind: StudioShapeKind.ellipse,
          x: (vw - 196) / 2,
          y: 112,
          width: 196,
          height: 196,
          fillValue: 0xFFFEF500,
          fillMidValue: 0xFF9BE800,
          fillGradientValue: 0xFF18C729,
          gradientAngleDeg: 45,
          shadowColorValue: 0x440B3D12,
          shadowBlur: 22,
          shadowDx: -8,
          shadowDy: 12,
          zLayer: 0,
        ),
        StudioShape(
          id: 'Shape:goldRingBadge${_nextShapeSeq(StudioShapeKind.goldRingBadge)}',
          kind: StudioShapeKind.goldRingBadge,
          x: vw * 0.62,
          y: 256,
          width: 48,
          height: 48,
          fillValue: 0xFF84CC16,
          strokeValue: 0xFFFFFFFF,
          strokeWidth: 2.0,
          text: '270°',
          textColorValue: 0xFFFFFFFF,
          fontSize: 11,
          zLayer: 1,
        ),
        StudioShape(
          id: 'Shape:text${_nextShapeSeq(StudioShapeKind.text)}',
          kind: StudioShapeKind.text,
          x: vw * 0.62,
          y: 84,
          width: 110,
          height: 28,
          fillValue: 0x00000000,
          text: '#18C729',
          textColorValue: 0xFFFFFFFF,
          fontSize: 15,
          fontWeightLevel: 3,
          zLayer: 1,
        ),
        StudioShape(
          id: 'Shape:text${_nextShapeSeq(StudioShapeKind.text) + 1}',
          kind: StudioShapeKind.text,
          x: 24,
          y: 294,
          width: 110,
          height: 28,
          fillValue: 0x00000000,
          text: '#FEF500',
          textColorValue: 0xFFFFFFFF,
          fontSize: 15,
          fontWeightLevel: 3,
          zLayer: 1,
        ),
      ],
      'neon_backlit_slate' => <StudioShape>[
        StudioShape(
          id: 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect)}',
          kind: StudioShapeKind.rect,
          x: 0,
          y: 0,
          width: vw,
          height: 440,
          fillValue: 0xFF1B2329,
          fillGradientValue: 0xFF0F151A,
          gradientAngleDeg: 135,
          cornerRadius: 0,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:glowOrb${_nextShapeSeq(StudioShapeKind.glowOrb)}',
          kind: StudioShapeKind.glowOrb,
          x: 10,
          y: 220,
          width: 170,
          height: 150,
          fillValue: 0xAAE600D4,
          fillGradientValue: 0x001B2329,
          gradientType: 1,
          blurSigma: 28,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:neonBacklitCard${_nextShapeSeq(StudioShapeKind.neonBacklitCard)}',
          kind: StudioShapeKind.neonBacklitCard,
          x: 26,
          y: 44,
          width: vw * 0.42,
          height: 186,
          fillValue: 0xFF222C34,
          strokeValue: 0xFFFF5A00,
          extrudeColorValue: 0xFFA855F7,
          cornerRadius: 40,
          shadowBlur: 20,
          zLayer: 0,
        ),
        StudioShape(
          id: 'Shape:neonBacklitCard${_nextShapeSeq(StudioShapeKind.neonBacklitCard) + 1}',
          kind: StudioShapeKind.neonBacklitCard,
          x: vw * 0.50,
          y: 192,
          width: vw * 0.42,
          height: 198,
          fillValue: 0xFF222C34,
          strokeValue: 0xFFFFB800,
          extrudeColorValue: 0xFF00E5FF,
          cornerRadius: 40,
          shadowBlur: 20,
          zLayer: 0,
        ),
      ],
      'tri_portal_neon' => <StudioShape>[
        StudioShape(
          id: 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect)}',
          kind: StudioShapeKind.rect,
          x: 0,
          y: 0,
          width: vw,
          height: 440,
          fillValue: 0xFF03040A,
          fillGradientValue: 0xFF070A16,
          cornerRadius: 0,
          zLayer: -1,
        ),
        for (final p in const [
          (0, 0xFF1A0F4A, 0xFFEC4899, 0xFFA855F7),
          (1, 0xFF0077FF, 0xFF7DD3FC, 0xFF00A8FF),
          (2, 0xFF3A1C4C, 0xFFFF8800, 0xFFFF9E2C),
        ])
          StudioShape(
            id: 'Shape:capsulePortal${_nextShapeSeq(StudioShapeKind.capsulePortal) + p.$1}',
            kind: StudioShapeKind.capsulePortal,
            x: 24 + p.$1 * ((vw - 48) / 3) + 4,
            y: 54,
            width: ((vw - 48) / 3) - 10,
            height: 310,
            fillValue: p.$2,
            fillGradientValue: p.$3,
            strokeValue: p.$4,
            strokeWidth: 2.2,
            shadowColorValue: p.$4,
            shadowBlur: 18,
            zLayer: 0,
          ),
      ],
      'sparcli_emerald_glass' => <StudioShape>[
        StudioShape(
          id: 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect)}',
          kind: StudioShapeKind.rect,
          x: 0,
          y: 0,
          width: vw,
          height: 430,
          fillValue: 0xFFEAECEF,
          fillMidValue: 0xFFD4D8DF,
          fillGradientValue: 0xFFE3E6EC,
          cornerRadius: 0,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:ellipse${_nextShapeSeq(StudioShapeKind.ellipse)}',
          kind: StudioShapeKind.ellipse,
          x: vw * 0.56,
          y: -18,
          width: 170,
          height: 170,
          fillValue: 0xFF76C718,
          fillMidValue: 0xFF2E7D12,
          fillGradientValue: 0xFF1B5E08,
          gradientType: 1,
          shadowBlur: 18,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:ellipse${_nextShapeSeq(StudioShapeKind.ellipse) + 1}',
          kind: StudioShapeKind.ellipse,
          x: -24,
          y: 280,
          width: 220,
          height: 180,
          fillValue: 0xFF76C718,
          fillMidValue: 0xFF2E7D12,
          fillGradientValue: 0xFF0E3A04,
          gradientType: 1,
          shadowBlur: 18,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:text${_nextShapeSeq(StudioShapeKind.text)}',
          kind: StudioShapeKind.text,
          x: 20,
          y: 34,
          width: 210,
          height: 44,
          fillValue: 0x00000000,
          text: 'PLANT EXTRACT',
          textColorValue: 0xFF1E293B,
          fontSize: 22,
          fontFamily: 'serif',
          fontWeightLevel: 1,
          zLayer: 1,
        ),
        StudioShape(
          id: 'Shape:pill${_nextShapeSeq(StudioShapeKind.pill)}',
          kind: StudioShapeKind.pill,
          x: 20,
          y: 88,
          width: 132,
          height: 28,
          fillValue: 0x22FFFFFF,
          strokeValue: 0xFF1E293B,
          strokeWidth: 1.0,
          text: '100% Pure Formula',
          textColorValue: 0xFF1E293B,
          fontSize: 10,
          zLayer: 1,
        ),
      ],
      'velvet_burgundy_gold' => <StudioShape>[
        StudioShape(
          id: 'Shape:rect${_nextShapeSeq(StudioShapeKind.rect)}',
          kind: StudioShapeKind.rect,
          x: 0,
          y: 0,
          width: vw,
          height: 440,
          fillValue: 0xFF1A0306,
          fillMidValue: 0xFF680B18,
          fillGradientValue: 0xFF2A050A,
          gradientType: 1,
          cornerRadius: 0,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:glowOrb${_nextShapeSeq(StudioShapeKind.glowOrb)}',
          kind: StudioShapeKind.glowOrb,
          x: (vw - 240) / 2,
          y: 110,
          width: 240,
          height: 220,
          fillValue: 0x88B8382A,
          fillGradientValue: 0x001A0306,
          gradientType: 1,
          blurSigma: 32,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:text${_nextShapeSeq(StudioShapeKind.text)}',
          kind: StudioShapeKind.text,
          x: 24,
          y: 34,
          width: vw - 48,
          height: 44,
          fillValue: 0x00000000,
          text: 'LUXURY EDITION',
          textColorValue: 0xFFE8C688,
          fontFamily: 'serif',
          fontSize: 25,
          letterSpacing: 3.0,
          fontWeightLevel: 2,
          zLayer: 1,
        ),
        for (var i = 0; i < 3; i++) ...[
          StudioShape(
            id: 'Shape:goldRingBadge${_nextShapeSeq(StudioShapeKind.goldRingBadge) + i * 2}',
            kind: StudioShapeKind.goldRingBadge,
            x: 18,
            y: 118 + i * 76.0,
            width: 46,
            height: 46,
            strokeValue: 0xFFE8C688,
            strokeWidth: 1.3,
            text: const ['✦', '♛', '◈'][i],
            textColorValue: 0xFFE8C688,
            fontSize: 16,
            zLayer: 1,
          ),
          StudioShape(
            id: 'Shape:goldRingBadge${_nextShapeSeq(StudioShapeKind.goldRingBadge) + i * 2 + 1}',
            kind: StudioShapeKind.goldRingBadge,
            x: vw - 64,
            y: 118 + i * 76.0,
            width: 46,
            height: 46,
            strokeValue: 0xFFE8C688,
            strokeWidth: 1.3,
            text: const ['❖', '✧', '◇'][i],
            textColorValue: 0xFFE8C688,
            fontSize: 16,
            zLayer: 1,
          ),
        ],
      ],
      'amx_panels' || _ => <StudioShape>[
        StudioShape(
          id: 'Shape:ribbon${_nextShapeSeq(StudioShapeKind.ribbon)}',
          kind: StudioShapeKind.ribbon,
          x: -20,
          y: 64,
          width: vw * 0.62,
          height: 220,
          fillValue: 0xFFF9A8D4,
          fillGradientValue: 0xFF6EE7B7,
          rotationDeg: -20,
          strokeValue: 0xFFFFFFFF,
          strokeWidth: 2.5,
          skewDeg: 18,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:ribbon${_nextShapeSeq(StudioShapeKind.ribbon) + 1}',
          kind: StudioShapeKind.ribbon,
          x: vw * 0.36,
          y: 64,
          width: vw * 0.72,
          height: 220,
          fillValue: 0xFFFACC15,
          fillGradientValue: 0xFF2563EB,
          rotationDeg: -20,
          strokeValue: 0xFFFFFFFF,
          strokeWidth: 2.5,
          skewDeg: 18,
          zLayer: -1,
        ),
        StudioShape(
          id: 'Shape:text${_nextShapeSeq(StudioShapeKind.text)}',
          kind: StudioShapeKind.text,
          x: 24,
          y: 230,
          width: vw - 48,
          height: 64,
          fillValue: 0xFF0E7490,
          text: 'PRO SEASONS',
          fontSize: 32,
          fontWeightLevel: 3,
          letterSpacing: 1.5,
          textStrokeWidth: 4.5,
          textStrokeColorValue: 0xFFFFFFFF,
          extrudeDepth: 5.0,
          extrudeColorValue: 0xFF0F172A,
          zLayer: 1,
        ),
      ],
    };

    for (final s in specs) {
      _shapes.add(s);
      registerElement(s.id);
      if (s.kind != StudioShapeKind.line) registerElement('${s.id}:Text');
    }
    _shapesPanelOpen = false;
    if (specs.isNotEmpty) {
      selectElement(specs.last.id);
    } else {
      savePersisted();
      notifyListeners();
    }
    return specs;
  }

  /// Adobe XD repeat-grid for shapes: tiles copies of [id] into a
  /// rows×cols grid (the original is cell 0,0), stepping by the shape's
  /// own size + 12dp. Copies land right after the original in the stack.
  List<StudioShape> repeatShapeGrid(String id, {int rows = 3, int cols = 1}) {
    final index = _shapes.indexWhere((s) => s.id == id);
    if (index < 0) return const [];
    final r = rows.clamp(1, 6);
    final c = cols.clamp(1, 6);
    if (r * c <= 1) return const [];
    _recordUndo();
    final src = _shapes[index];
    final stepX = src.width + 12;
    final stepY = (src.height < 4 ? 12.0 : src.height) + 12;
    final created = <StudioShape>[];
    // Copies are built before any of them enter _shapes, so reserve the
    // id sequence locally — _nextShapeSeq alone would hand every copy
    // the same number.
    var nextSeq = _nextShapeSeq(src.kind);
    for (var row = 0; row < r; row++) {
      for (var col = 0; col < c; col++) {
        if (row == 0 && col == 0) continue;
        final copy = src.copyWith(
          id: 'Shape:${src.kind.name}${nextSeq++}',
          x: (src.x + col * stepX).clamp(0.0, 720.0),
          y: (src.y + row * stepY).clamp(0.0, 1600.0),
        );
        created.add(copy);
      }
    }
    for (var i = 0; i < created.length; i++) {
      final copy = created[i];
      _shapes.insert(index + 1 + i, copy);
      registerElement(copy.id);
      if (copy.kind != StudioShapeKind.line) {
        registerElement('${copy.id}:Text');
      }
      final srcOv = _overrides[src.id];
      if (srcOv != null) _overrides[copy.id] = srcOv;
    }
    if (created.isNotEmpty) _selectedId = created.last.id;
    savePersisted();
    notifyListeners();
    return created;
  }

  /// Deletes any selected element. Shapes are removed for real; dashboard
  /// elements are hidden (gone in the clean app, ghosted in edit mode so
  /// Undo / Layers eye can restore them).
  void deleteElement(String id) {
    if (id.startsWith('Shape:')) {
      deleteShape(id);
      return;
    }
    if (overrideFor(id).hidden) return;
    updateElement(id, overrideFor(id).copyWith(hidden: true));
  }

  /// Front = top hit-test priority everywhere + real paint raise for
  /// shapes (stack reorder). Dashboard tree paint order is fixed by the
  /// widget tree, so for those this controls which overlapping element
  /// a tap selects.
  void bringToFront(String id) {
    updateElement(id, overrideFor(id).copyWith(zLayer: 1));
    final index = _shapes.indexWhere((s) => s.id == id);
    if (index >= 0 && index != _shapes.length - 1) {
      _recordUndo();
      final item = _shapes.removeAt(index);
      _shapes.add(item);
      savePersisted();
      notifyListeners();
    }
  }

  void sendToBack(String id) {
    updateElement(id, overrideFor(id).copyWith(zLayer: -1));
    final index = _shapes.indexWhere((s) => s.id == id);
    if (index > 0) {
      _recordUndo();
      final item = _shapes.removeAt(index);
      _shapes.insert(0, item);
      savePersisted();
      notifyListeners();
    }
  }

  /// Canva Arrange -> Forward (+1) / Backward (-1) relative layer step.
  void stepLayerOrder(String id, int delta) {
    if (delta == 0) return;
    final index = _shapes.indexWhere((s) => s.id == id);
    if (index >= 0) {
      final targetIndex = (index + delta).clamp(0, _shapes.length - 1);
      if (targetIndex != index) {
        _recordUndo();
        final item = _shapes.removeAt(index);
        _shapes.insert(targetIndex, item);
        savePersisted();
        notifyListeners();
        return;
      }
    }
    final ov = overrideFor(id);
    final nextZ = (ov.zLayer + (delta > 0 ? 1 : -1)).clamp(-10, 10);
    if (nextZ != ov.zLayer) {
      updateElement(id, ov.copyWith(zLayer: nextZ));
    }
  }

  /// Canva Arrange -> Align to Page (top, middle, bottom, left, center, right).
  void alignElementToPage(String id, String edge) {
    final vp = _viewport;
    if (vp.width <= 0 || vp.height <= 0) return;
    final shape = shapeById(id);
    if (shape != null) {
      const pad = 12.0;
      double nx = shape.x;
      double ny = shape.y;
      switch (edge) {
        case 'left':
          nx = pad;
        case 'center':
          nx = (vp.width - shape.width) * 0.5;
        case 'right':
          nx = vp.width - shape.width - pad;
        case 'top':
          ny = pad;
        case 'middle':
          ny = (vp.height - shape.height) * 0.5;
        case 'bottom':
          ny = vp.height - shape.height - pad;
      }
      updateShape(shape.copyWith(x: nx, y: ny));
      return;
    }

    final rect = rectFor(id);
    final ov = overrideFor(id);
    if (rect == null || rect.isEmpty) return;
    const pad = 12.0;
    double ddx = 0.0;
    double ddy = 0.0;
    switch (edge) {
      case 'left':
        ddx = pad - rect.left;
      case 'center':
        ddx = (vp.width * 0.5) - rect.center.dx;
      case 'right':
        ddx = (vp.width - pad) - rect.right;
      case 'top':
        ddy = pad - rect.top;
      case 'middle':
        ddy = (vp.height * 0.5) - rect.center.dy;
      case 'bottom':
        ddy = (vp.height - pad) - rect.bottom;
    }
    if (ddx.abs() < 0.2 && ddy.abs() < 0.2) return;
    updateElement(
      id,
      ov.copyWith(
        locked: false,
        dx: (ov.dx + ddx).clamp(-600.0, 600.0),
        dy: (ov.dy + ddy).clamp(-900.0, 900.0),
      ),
    );
  }

  /// Canva Edit -> Adjust -> Auto-adjust tonal balance toggle.
  void autoAdjustImage(String id) {
    final ov = overrideFor(id);
    final alreadyApplied =
        (ov.imgContrast - 0.14).abs() < 0.03 &&
        (ov.imgSaturation - 0.18).abs() < 0.03 &&
        (ov.imgBrightness - 0.06).abs() < 0.03;
    updateElement(
      id,
      alreadyApplied
          ? ov.copyWith(
              imgBrightness: 0.0,
              imgContrast: 0.0,
              imgSaturation: 0.0,
              imgTemperature: 0.0,
            )
          : ov.copyWith(
              imgBrightness: 0.06,
              imgContrast: 0.14,
              imgSaturation: 0.18,
              imgTemperature: 0.04,
            ),
    );
  }

  /// Canva Corner Rounding 1-tap cycler (`0 -> 8 -> 16 -> 24 -> 0`).
  void cycleCornerRadius(String id) {
    final shape = shapeById(id);
    if (shape != null) {
      final cur = shape.cornerRadius.round();
      final next = switch (cur) {
        <= 2 => 8.0,
        <= 10 => 16.0,
        <= 20 => 24.0,
        _ => 0.0,
      };
      updateShape(shape.copyWith(cornerRadius: next));
      return;
    }
    final ov = overrideFor(id);
    final cur = (ov.borderRadius ?? 0.0).round();
    final next = switch (cur) {
      <= 2 => 8.0,
      <= 10 => 16.0,
      <= 20 => 24.0,
      _ => 0.0,
    };
    updateElement(id, ov.copyWith(borderRadius: next));
  }

  /// Canva Transparency 1-tap cycler (`100% -> 80% -> 55% -> 35% -> 100%`).
  void cycleOpacity(String id) {
    final shape = shapeById(id);
    if (shape != null) {
      final next = shape.opacity > 0.90
          ? 0.80
          : shape.opacity > 0.65
          ? 0.55
          : shape.opacity > 0.40
          ? 0.35
          : 1.0;
      updateShape(shape.copyWith(opacity: next));
      return;
    }
    final ov = overrideFor(id);
    final next = ov.opacity > 0.90
        ? 0.80
        : ov.opacity > 0.65
        ? 0.55
        : ov.opacity > 0.40
        ? 0.35
        : 1.0;
    updateElement(id, ov.copyWith(opacity: next));
  }

  /// Canva Text Effects 1-tap cycler (`None -> Shadow -> Lift -> ... -> Neon`).
  void cycleTextEffectPreset(String id) {
    final ov = overrideFor(id);
    final next = (ov.textFxStyle + 1) % 8;
    updateElement(id, ov.copyWith(textFxStyle: next, textGlow: next == 7));
  }

  void setShapeSquare(String id) {
    final shape = shapeById(id);
    if (shape == null) return;
    updateShape(shape.copyWith(height: shape.width));
  }

  /// One-tap preset components the owner can drop in after deleting
  /// something: a labelled Button, Badge, Card or Image placeholder.
  StudioShape? addPresetComponent(String preset) {
    final (kind, w, h, fill, stroke, strokeW, text) = switch (preset) {
      'badge' => (
        StudioShapeKind.ellipse,
        96.0,
        30.0,
        0xFFEF4444,
        0xFF0F172A,
        0.0,
        'NEW',
      ),
      'card' => (
        StudioShapeKind.rect,
        220.0,
        120.0,
        0xFFFFFFFF,
        0xFFCBD5E1,
        1.5,
        'Card',
      ),
      'image' => (
        StudioShapeKind.rect,
        200.0,
        140.0,
        0xFF334155,
        0xFF0F172A,
        0.0,
        'Image',
      ),
      'banner' => (
        StudioShapeKind.rect,
        260.0,
        64.0,
        0xFF064E24,
        0xFF0F172A,
        0.0,
        'Offer Banner',
      ),
      'pricetag' => (
        StudioShapeKind.ellipse,
        76.0,
        76.0,
        0xFFFACC15,
        0xFF0F172A,
        0.0,
        '%',
      ),
      'avatar' => (
        StudioShapeKind.ellipse,
        72.0,
        72.0,
        0xFF475569,
        0xFF0F172A,
        0.0,
        'Photo',
      ),
      _ => (
        StudioShapeKind.rect,
        180.0,
        44.0,
        0xFF2563EB,
        0xFF0F172A,
        0.0,
        'Button',
      ),
    };
    final base = addShape(kind);
    final index = _shapes.indexWhere((s) => s.id == base.id);
    if (index < 0) return base;
    final updated = base.copyWith(
      width: w,
      height: h,
      fillValue: fill,
      strokeValue: stroke,
      strokeWidth: strokeW,
      text: text,
    );
    _shapes[index] = updated;
    savePersisted();
    notifyListeners();
    selectElement(updated.id);
    return updated;
  }

  /// Figma Boolean Vector Operations (`1=Union`, `2=Subtract`, `3=Intersect`, `4=Exclude`).
  /// Combines the selected shape with its peer (or spawns an overlapping Rect+Ellipse
  /// boolean composite if fewer than 2 shapes are on canvas).
  StudioShape combineShapesBoolean(int opIndex) {
    final safeOp = opIndex.clamp(1, 4);
    if (_shapes.isEmpty) {
      addShape(StudioShapeKind.rect);
    }
    _recordUndo();
    var targetIdx = _selectedId != null
        ? _shapes.indexWhere((s) => s.id == _selectedId)
        : -1;
    if (targetIdx < 0) targetIdx = _shapes.length - 1;
    final primary = _shapes[targetIdx];
    final effectivePrimaryKind =
        (primary.kind == StudioShapeKind.line ||
            primary.kind == StudioShapeKind.arrow)
        ? StudioShapeKind.rect
        : primary.kind;
    var secKind = StudioShapeKind.ellipse;
    var secDx = 24.0;
    var secDy = 14.0;
    if (_shapes.length >= 2) {
      final peerIdx = targetIdx > 0 ? targetIdx - 1 : 1;
      final peer = _shapes[peerIdx];
      secKind =
          (peer.kind == StudioShapeKind.line ||
              peer.kind == StudioShapeKind.arrow)
          ? StudioShapeKind.ellipse
          : peer.kind;
      secDx = (peer.x - primary.x).clamp(
        -primary.width * 0.7,
        primary.width * 0.7,
      );
      secDy = (peer.y - primary.y).clamp(
        -primary.height * 0.7,
        primary.height * 0.7,
      );
      _shapes.removeAt(peerIdx);
      if (peerIdx < targetIdx) targetIdx--;
    }
    final combined = primary.copyWith(
      kind: effectivePrimaryKind,
      boolOpIndex: safeOp,
      boolSecondaryKind: secKind,
      boolOffsetX: secDx,
      boolOffsetY: secDy,
    );
    _shapes[targetIdx] = combined;
    _selectedId = combined.id;
    savePersisted();
    notifyListeners();
    return combined;
  }

  /// Generates clean Android / Flutter Figma Dev Mode specs for [id].
  String devSpecsCodeFor(String id) {
    final sz = sizeFor(id);
    final ov = overrideFor(id);
    final w = sz?.width.toStringAsFixed(0) ?? '--';
    final h = sz?.height.toStringAsFixed(0) ?? '--';
    String hex(int? v) => v == null
        ? 'auto'
        : '#${v.toRadixString(16).padLeft(8, '0').toUpperCase()}';
    final rDesc =
        (ov.rTL != null || ov.rTR != null || ov.rBR != null || ov.rBL != null)
        ? 'R(${ov.rTL?.toInt() ?? 0},${ov.rTR?.toInt() ?? 0},${ov.rBR?.toInt() ?? 0},${ov.rBL?.toInt() ?? 0})'
        : 'R(${ov.borderRadius?.toInt() ?? 12}dp)';
    return '$id · ${w}x${h}dp · $rDesc · Sq ${(ov.cornerSmoothing * 100).round()}% · Pad ${ov.paddingDelta.toInt()}dp · FG ${hex(ov.textColorValue)} · BG ${hex(ov.bgColorValue)}';
  }

  /// Flood-fill background removal on raw RGBA pixels: every border-connected
  /// pixel whose colour is within [tolerance] of the corner colour becomes
  /// transparent. Enclosed similar colours (a white shirt) survive.
  static Uint8List removeBackgroundFromRgba(
    Uint8List rgba,
    int w,
    int h, {
    double tolerance = 80,
  }) {
    final out = Uint8List.fromList(rgba);
    if (w <= 0 || h <= 0 || rgba.length < w * h * 4) return out;
    var sr = 0.0, sg = 0.0, sb = 0.0;
    var cnt = 0;
    for (final (cx, cy) in [(2, 2), (w - 3, 2), (2, h - 3), (w - 3, h - 3)]) {
      if (cx < 0 || cy < 0 || cx >= w || cy >= h) continue;
      final i = (cy * w + cx) * 4;
      sr += out[i];
      sg += out[i + 1];
      sb += out[i + 2];
      cnt++;
    }
    if (cnt == 0) return out;
    final cr = sr / cnt, cg = sg / cnt, cb = sb / cnt;
    bool isBg(int x, int y) {
      final i = (y * w + x) * 4;
      final dr = out[i] - cr, dg = out[i + 1] - cg, db = out[i + 2] - cb;
      return math.sqrt(dr * dr + dg * dg + db * db) < tolerance;
    }

    final visited = Uint8List(w * h);
    final stack = <int>[];
    void seed(int x, int y) {
      final idx = y * w + x;
      if (visited[idx] == 0 && isBg(x, y)) {
        visited[idx] = 1;
        stack.add(idx);
      }
    }

    for (var x = 0; x < w; x++) {
      seed(x, 0);
      seed(x, h - 1);
    }
    for (var y = 0; y < h; y++) {
      seed(0, y);
      seed(w - 1, y);
    }
    while (stack.isNotEmpty) {
      final idx = stack.removeLast();
      final x = idx % w;
      final y = idx ~/ w;
      out[idx * 4 + 3] = 0;
      if (x > 0) seed(x - 1, y);
      if (x < w - 1) seed(x + 1, y);
      if (y > 0) seed(x, y - 1);
      if (y < h - 1) seed(x, y + 1);
    }
    return out;
  }

  /// Contrast + saturation enhancement on raw RGBA pixels.
  static Uint8List enhanceRgba(Uint8List rgba) {
    final out = Uint8List.fromList(rgba);
    for (var i = 0; i + 3 < out.length; i += 4) {
      final r = out[i].toDouble();
      final g = out[i + 1].toDouble();
      final b = out[i + 2].toDouble();
      final gray = 0.299 * r + 0.587 * g + 0.114 * b;
      int adjust(double c) {
        final saturated = gray + (c - gray) * 1.15;
        final contrasted = (saturated - 128) * 1.22 + 128;
        return contrasted.round().clamp(0, 255);
      }

      out[i] = adjust(r);
      out[i + 1] = adjust(g);
      out[i + 2] = adjust(b);
    }
    return out;
  }

  Future<Uint8List?> _processImagePng(
    String filePath,
    Uint8List Function(Uint8List, int, int) transform,
  ) async {
    try {
      final bytes = await File(filePath).readAsBytes();
      final nativeCodec = await ui.instantiateImageCodec(bytes);
      final nativeFrame = await nativeCodec.getNextFrame();
      var img = nativeFrame.image;
      // Preserve full native quality up to 4096px; only bound extreme bitmaps.
      if (img.width > 4096 || img.height > 4096) {
        final boundedCodec = await ui.instantiateImageCodec(
          bytes,
          targetWidth: img.width >= img.height ? 4096 : null,
          targetHeight: img.height > img.width ? 4096 : null,
        );
        img = (await boundedCodec.getNextFrame()).image;
      }
      final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) return null;
      final clean = transform(data.buffer.asUint8List(), img.width, img.height);
      final completer = Completer<ui.Image>();
      ui.decodeImageFromPixels(
        clean,
        img.width,
        img.height,
        ui.PixelFormat.rgba8888,
        completer.complete,
      );
      final decoded = await completer.future;
      final png = await decoded.toByteData(format: ui.ImageByteFormat.png);
      return png?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<String?> _saveProcessedImage(
    String name,
    Uint8List bytes, {
    bool saveToVault = true,
    bool saveToGallery = true,
  }) async {
    try {
      return await _channel.invokeMethod<String>('saveProcessedImage', {
        'folder': 'edited',
        'name': name,
        'bytes': bytes,
        'saveToVault': saveToVault,
        'saveToGallery': saveToGallery,
      });
    } catch (_) {
      return null;
    }
  }

  /// Removes the background of an uploaded file and stores the result in
  /// the `edited` folder. Returns the new file path.
  Future<String?> removeBackgroundFromFile(String path) async {
    if (!path.startsWith('/')) return null;
    final png = await _processImagePng(path, removeBackgroundFromRgba);
    if (png == null) return null;
    final saved = await _saveProcessedImage(
      'nobg_${DateTime.now().millisecondsSinceEpoch}.png',
      png,
    );
    if (saved != null) await refreshUploadedImages();
    return saved;
  }

  /// Removes the background of the image applied to [id] and swaps the
  /// element to the transparent PNG (image slot or background slot).
  Future<String?> removeBackgroundFromElement(String id) async {
    final ov = overrideFor(id);
    final asBg = ov.bgImageSource != null && ov.bgImageSource!.isNotEmpty;
    final src = asBg ? ov.bgImageSource : ov.imageSource;
    if (src == null || !src.startsWith('/')) return null;
    final saved = await removeBackgroundFromFile(src);
    if (saved == null) return null;
    if (asBg) {
      applyBgImageToElement(id, saved);
    } else {
      applyImageToElement(id, saved);
    }
    return saved;
  }

  /// Decodes any local file path or bundled asset into full native-resolution
  /// raw RGBA8888 pixels (only capped at 4096px to protect device RAM).
  Future<({Uint8List rgba, int width, int height})?> loadImageSourceRgba(
    String source,
  ) async {
    try {
      final Uint8List bytes;
      if (source.startsWith('/') || source.startsWith('file://')) {
        bytes = await File(source.replaceFirst('file://', '')).readAsBytes();
      } else {
        final data = await rootBundle.load(source);
        bytes = data.buffer.asUint8List();
      }
      final nativeCodec = await ui.instantiateImageCodec(bytes);
      final nativeFrame = await nativeCodec.getNextFrame();
      var img = nativeFrame.image;
      if (img.width > 4096 || img.height > 4096) {
        final boundedCodec = await ui.instantiateImageCodec(
          bytes,
          targetWidth: img.width >= img.height ? 4096 : null,
          targetHeight: img.height > img.width ? 4096 : null,
        );
        img = (await boundedCodec.getNextFrame()).image;
      }
      final byteData = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (byteData == null) return null;
      return (
        rgba: byteData.buffer.asUint8List(),
        width: img.width,
        height: img.height,
      );
    } catch (_) {
      return null;
    }
  }

  /// Saves multiple subject cutout PNGs directly into the Asset Pack (`edited`),
  /// permanent phone Vault, and Gallery in a single batch refresh.
  Future<List<String>> saveBatchCutoutPngs(
    List<({Uint8List png, int width, int height})> items, {
    bool saveToVault = true,
    bool saveToGallery = true,
  }) async {
    final savedPaths = <String>[];
    final stamp = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < items.length; i++) {
      final saved = await _saveProcessedImage(
        'subject_${stamp}_${i + 1}.png',
        items[i].png,
        saveToVault: saveToVault,
        saveToGallery: saveToGallery,
      );
      if (saved != null) savedPaths.add(saved);
    }
    if (savedPaths.isNotEmpty) {
      _selectedAssetFolder = allAssetFoldersKey;
      await refreshUploadedImages();
      notifyListeners();
    }
    return savedPaths;
  }

  /// Persists PNG bytes produced by [StudioImageCutoutAndEditSheet] into the
  /// `edited` library folder (+ permanent phone Vault + Gallery PNG) and
  /// applies them to [applyToId] when specified.
  Future<String?> saveEditedPngBytes(
    Uint8List pngBytes, {
    String? applyToId,
    bool asBackground = false,
    bool saveToVault = true,
    bool saveToGallery = true,
    bool resetFolderToAll = true,
  }) async {
    beginUploadProgress('Saving cutout PNG...', initial: 0.35);
    final saved = await _saveProcessedImage(
      'cutout_${DateTime.now().millisecondsSinceEpoch}.png',
      pngBytes,
      saveToVault: saveToVault,
      saveToGallery: saveToGallery,
    );
    if (saved == null) {
      finishUploadProgress('Save skipped');
      return null;
    }
    updateUploadProgress(0.85, 'Syncing Vault...');
    if (resetFolderToAll) {
      _selectedAssetFolder = allAssetFoldersKey;
    }
    await refreshUploadedImages();
    finishUploadProgress('Saved to Vault ✓');
    if (applyToId != null && applyToId.isNotEmpty) {
      if (asBackground) {
        applyBgImageToElement(applyToId, saved);
      } else {
        applyImageToElement(applyToId, saved);
      }
    }
    return saved;
  }

  /// Enhances an uploaded file (contrast/saturation) into `edited`.
  Future<String?> enhanceImageFromFile(String path) async {
    if (!path.startsWith('/')) return null;
    final png = await _processImagePng(path, (rgba, w, h) => enhanceRgba(rgba));
    if (png == null) return null;
    final saved = await _saveProcessedImage(
      'enh_${DateTime.now().millisecondsSinceEpoch}.png',
      png,
    );
    if (saved != null) await refreshUploadedImages();
    return saved;
  }

  Future<String?> enhanceImageOnElement(String id) async {
    final ov = overrideFor(id);
    final asBg = ov.bgImageSource != null && ov.bgImageSource!.isNotEmpty;
    final src = asBg ? ov.bgImageSource : ov.imageSource;
    if (src == null || !src.startsWith('/')) return null;
    final saved = await enhanceImageFromFile(src);
    if (saved == null) return null;
    if (asBg) {
      applyBgImageToElement(id, saved);
    } else {
      applyImageToElement(id, saved);
    }
    return saved;
  }

  void deleteShape(String id) {
    final index = _shapes.indexWhere((s) => s.id == id);
    if (index < 0) return;
    _recordUndo();
    _shapes.removeAt(index);
    _boardSpawnedShapeIds.remove(id);
    _overrides.remove(id);
    _overrides.remove('$id:Text');
    if (_selectedId == id) {
      _selectedId = null;
      _selectedSize = null;
      _panelExpanded = false;
    }
    savePersisted();
    notifyListeners();
  }

  /// Owner b70: tile-level and Art-level image slots must agree —
  /// deleting the Art image left an '' sentinel that blocked every
  /// later asset tap on the tile ("delete ke baad image aa hi nahi
  /// raha"). Applying/removing on either level now syncs the other
  /// (only when the Art child is registered, so leaf elements and
  /// shape ids are untouched).
  void _syncArtImage(String id, String? imageSource, String? bgSource) {
    // CheckIn and Freeze use their own full-pill background image slot separate
    // from their optional right-side cutout (:Art), so setting a pill BG must
    // never duplicate that graphic inside CheckIn:Art / Freeze:Art.
    if (id == 'CheckIn' || id == 'Freeze') return;
    final artId = '$id:Art';
    if (!_registeredIds.contains(artId)) return;
    final artOv = overrideFor(artId);
    if (imageSource != null) {
      updateElement(
        artId,
        artOv.copyWith(
          imageSource: imageSource,
          // Owner b92: foreground replace par purana bg bhi saaf —
          // warna nayi image ke peeche purana background jhankta tha.
          clearBgImageSource: imageSource.isNotEmpty,
          hidden: false,
        ),
      );
    }
    if (bgSource != null) {
      updateElement(
        artId,
        overrideFor(artId).copyWith(bgImageSource: bgSource, hidden: false),
      );
    }
  }

  /// Owner b98: parent/container tags (TopActionRow, KPIStats,
  /// PassFrame, Pay+Promo...) khud picture render nahi karte — unpar
  /// foreground image lagane se kuch dikhta hi nahi tha ("image
  /// integrate nahi ho raha"). Aise targets par hamesha BACKGROUND
  /// lagega, jo DebugBoundsTag child ke peeche paint karta hai.
  static const _artRootIds = <String>{
    'Attend',
    'Workout',
    'PayKPI',
    'Body',
    'Portrait',
  };

  bool isContainerTarget(String id) {
    if (id.endsWith(':Art') || _artRootIds.contains(id)) return false;
    if (const <String>{
      'TopActionRow',
      'CheckIn',
      'Freeze',
      'KPIStats',
      'PassFrame',
      'Pay+Promo',
      'Progress',
      'Info',
      'Workspace',
      'Rail',
    }.contains(id)) {
      return true;
    }
    return componentChildrenOf(id).isNotEmpty;
  }

  void applyImageToElement(String id, String sourcePath) {
    if (isContainerTarget(id)) {
      applyBgImageToElement(id, sourcePath);
      return;
    }
    final cur = overrideFor(id);
    // Owner b92 + b144: REPLACE cleanly resets invisible occlusion (lock,
    // near-zero opacity, full crop) and forces the newly chosen image to show
    // visibly right away.
    final clearVerticalCrop = cur.cropTop + cur.cropBottom >= 0.85;
    final clearHorizontalCrop = cur.cropLeft + cur.cropRight >= 0.85;
    updateElement(
      id,
      cur.copyWith(
        imageSource: sourcePath,
        clearBgImageSource: true,
        hidden: false,
        locked: false,
        opacity: cur.opacity < 0.2 ? 1.0 : cur.opacity,
        imgOpacity: cur.imgOpacity < 0.2 ? 1.0 : cur.imgOpacity,
        cropTop: clearVerticalCrop ? 0.0 : cur.cropTop,
        cropBottom: clearVerticalCrop ? 0.0 : cur.cropBottom,
        cropLeft: clearHorizontalCrop ? 0.0 : cur.cropLeft,
        cropRight: clearHorizontalCrop ? 0.0 : cur.cropRight,
      ),
    );
    _selectedLayerId = '__front__';
    _requestedInspectorTab = 4;
    _syncArtImage(id, sourcePath, null);
  }

  void applyBgImageToElement(String id, String sourcePath) {
    // Owner b92: `:Art` layers khud picture hain — unpar "As BG" tap
    // karne se purani art ke peeche nayi image lag jati thi aur dono
    // dikhte the. Art par hamesha foreground REPLACE hoga.
    if (id.endsWith(':Art')) {
      applyImageToElement(id, sourcePath);
      return;
    }
    final cur = overrideFor(id);
    updateElement(id, cur.copyWith(bgImageSource: sourcePath, hidden: false));
    _selectedLayerId = '__bg__';
    _requestedInspectorTab = 4;
    _syncArtImage(id, null, sourcePath);
  }

  /// Appends an independent image layer inside [id] without removing existing
  /// background/foreground art, so components can host 2+ layered visuals
  /// (e.g., Freeze background + floating dumbbell/bottle cutouts above or behind text).
  StudioImageLayer addImageLayer(
    String id,
    String sourcePath, {
    bool aboveContent = true,
  }) {
    final cur = overrideFor(id);
    final seq = cur.extraImages.length + 1;
    final layer = StudioImageLayer(
      id: 'L${DateTime.now().microsecondsSinceEpoch}_$seq',
      source: sourcePath,
      aboveContent: aboveContent,
    );
    updateElement(
      id,
      cur.copyWith(extraImages: [...cur.extraImages, layer], hidden: false),
    );
    _selectedLayerId = layer.id;
    _requestedInspectorTab = 4; // Focus Img/Anim FX controls immediately
    notifyListeners();
    return layer;
  }

  void updateImageLayer(String id, String layerId, StudioImageLayer next) {
    final cur = overrideFor(id);
    final updated = [
      for (final l in cur.extraImages)
        if (l.id == layerId) next else l,
    ];
    updateElement(id, cur.copyWith(extraImages: updated));
  }

  void removeImageLayer(String id, String layerId) {
    final cur = overrideFor(id);
    final remaining = cur.extraImages.where((l) => l.id != layerId).toList();
    updateElement(id, cur.copyWith(extraImages: remaining));
    if (_selectedLayerId == layerId) {
      _selectedLayerId = remaining.isNotEmpty ? remaining.last.id : null;
      notifyListeners();
    }
  }

  void toggleImageLayerOrder(String id, String layerId) {
    final cur = overrideFor(id);
    final idx = cur.extraImages.indexWhere((l) => l.id == layerId);
    if (idx < 0) return;
    final layer = cur.extraImages[idx];
    updateImageLayer(
      id,
      layerId,
      layer.copyWith(aboveContent: !layer.aboveContent),
    );
  }

  void moveImageLayerIndex(String id, String layerId, int delta) {
    final cur = overrideFor(id);
    final idx = cur.extraImages.indexWhere((l) => l.id == layerId);
    if (idx < 0) return;
    final nextIdx = (idx + delta).clamp(0, cur.extraImages.length - 1);
    if (nextIdx == idx) return;
    final copy = [...cur.extraImages];
    final item = copy.removeAt(idx);
    copy.insert(nextIdx, item);
    updateElement(id, cur.copyWith(extraImages: copy));
  }

  void removeImageFromElement(String id) {
    final cur = overrideFor(id);
    updateElement(
      id,
      cur.copyWith(imageSource: '', clearBgImageSource: true, hidden: false),
    );
    _syncArtImage(id, '', '');
  }

  void removeBgImageFromElement(String id) {
    final cur = overrideFor(id);
    updateElement(id, cur.copyWith(clearBgImageSource: true));
    _syncArtImage(id, null, '');
  }

  /// Canvas-level background colour (Global → Canvas swatch row). null
  /// clears back to the built-in Neon Iron ramp.
  void setDashboardBgColor(int? color) {
    if (_dashboardBgColor == color) return;
    _recordUndo();
    _dashboardBgColor = color;
    savePersisted();
    notifyListeners();
  }

  /// Owner b66: paste any internet image URL and it lands in the
  /// uploads folder like a gallery pick (drag onto a component or tap
  /// to apply). Bytes go through the existing saveProcessedImage
  /// channel — no extra native code. Note: this fetches EXISTING
  /// images; on-device AI generation needs an API key/backend, so it
  /// is deliberately not faked here.
  Future<String?> importImageFromUrl(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !uri.hasScheme) return null;
    final client = HttpClient();
    try {
      client.userAgent = 'BADGYM-Studio';
      final request = await client.getUrl(uri);
      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );
      if (response.statusCode != 200) return null;
      final bytes = await response.fold<List<int>>(
        <int>[],
        (a, b) => a..addAll(b),
      );
      if (bytes.isEmpty) return null;
      var name = uri.pathSegments.isNotEmpty
          ? uri.pathSegments.last
          : 'web_image.png';
      if (!name.contains('.')) name = '$name.png';
      final path = await _channel.invokeMethod<String>('saveProcessedImage', {
        'folder': uploadTargetFolder,
        'name': name,
        'bytes': Uint8List.fromList(bytes),
      });
      await refreshUploadedImages();
      return path;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Second stop of the dashboard canvas gradient (top = bg colour).
  void setDashboardBgGradient(int? color) {
    if (_dashboardBgGradient == color) return;
    _recordUndo();
    _dashboardBgGradient = color;
    savePersisted();
    notifyListeners();
  }

  /// Owner b78: background image fit cycle (cover → contain → stretch).
  void setDashboardBgFit(int fit) {
    if (_dashboardBgFit == fit) return;
    _recordUndo();
    _dashboardBgFit = fit.clamp(0, 2);
    savePersisted();
    notifyListeners();
  }

  /// Owner b78: opacity of the owner background layer (0.2 – 1.0).
  void setDashboardBgOpacity(double value) {
    final v = value.clamp(0.2, 1.0);
    if ((_dashboardBgOpacity - v).abs() < 0.001) return;
    _dashboardBgOpacity = v;
    savePersisted();
    notifyListeners();
  }

  /// Owner b72: zips the whole uploads tree (minus trash) to
  /// Downloads for safekeeping/versioning (e.g. a PulseVault folder
  /// Bundles `DESIGN_IR.json` + all uploaded/edited assets into a single
  /// portable `badgym_workspace_backup.zip` in Downloads.
  Future<String?> exportAssetsBackup({bool includeSpec = true}) async {
    try {
      return await _channel.invokeMethod<String>('exportAssetsZip', {
        if (includeSpec) 'specJson': exportFullCodeSpecJson(),
      });
    } catch (_) {
      return null;
    }
  }

  /// Opens a saved `badgym_workspace_backup.zip`, extracts bundled assets back
  /// into local workspace storage, and restores `DESIGN_IR.json`.
  Future<bool> importWorkspaceBackup() async {
    try {
      final specJson = await _channel.invokeMethod<String>(
        'importWorkspaceZip',
      );
      await refreshUploadedImages();
      if (specJson != null && specJson.trim().isNotEmpty) {
        return importSpecJson(specJson, restorePages: true);
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Picks a gallery image and keeps it as the full-bleed dashboard
  /// background (no element selection needed).
  Future<void> pickDashboardBgImage() async {
    beginUploadProgress('Uploading background...', initial: 0.28);
    try {
      final path = await _channel.invokeMethod<String>('pickImage', {
        'folder': uploadTargetFolder,
      });
      await refreshUploadedImages();
      if (path != null && path.isNotEmpty) {
        _recordUndo();
        _dashboardBgImage = path;
        savePersisted();
        finishUploadProgress('Background Uploaded ✓');
        notifyListeners();
      } else {
        finishUploadProgress('Cancelled');
      }
    } catch (_) {
      finishUploadProgress('Upload done');
    }
  }

  void clearDashboardBgImage() {
    if (_dashboardBgImage == null) return;
    _recordUndo();
    _dashboardBgImage = null;
    savePersisted();
    notifyListeners();
  }

  /// Writes the owner's live tweaks to a Markdown design-decisions file
  /// (with the full studio spec JSON embedded) in Downloads. Finalize
  /// workflow: the agent reads this file, bakes the values into source as
  /// the final design, then deletes the file and runs [resetAll].
  Future<String?> saveDesignDecisionsFile() async {
    try {
      final spec = exportFullCodeSpecJson();
      final map = jsonDecode(spec) as Map<String, dynamic>;
      final md = StringBuffer()
        ..writeln('# BAD GYM - Design Decisions (owner live tweaks)')
        ..writeln()
        ..writeln('- Generated: ${DateTime.now().toIso8601String()}')
        ..writeln(
          '- Workflow: owner finalizes -> agent reads this file, bakes the '
          'values into source as the final design, then deletes this file '
          'and runs Reset All in the studio.',
        )
        ..writeln()
        ..writeln('## Global tweaks')
        ..writeln();
      String fmt(String key, Object? v) {
        if (v is int &&
            (key.toLowerCase().contains('color') ||
                key.toLowerCase().contains('bg'))) {
          return '#${v.toRadixString(16).padLeft(8, '0').toUpperCase()}';
        }
        return '$v';
      }

      for (final key in [
        'fontScale',
        'borderWidthDelta',
        'radiusDelta',
        'graphicScale',
        'graphicOffsetX',
        'graphicOffsetY',
        'animSpeed',
        'topStripHeightDelta',
        'paymentHeightDelta',
        'kpiHeightDelta',
        'railWidthDelta',
        'dashboardBgColor',
        'dashboardBgGradient',
        'dashboardBgImage',
        'dashboardBgFit',
        'dashboardBgOpacity',
      ]) {
        if (map.containsKey(key)) md.writeln('- $key: ${fmt(key, map[key])}');
      }
      final elements = map['elements'] as Map<String, dynamic>?;
      if (elements != null && elements.isNotEmpty) {
        md
          ..writeln()
          ..writeln('## Element overrides (${elements.length})')
          ..writeln();
        for (final entry in elements.entries) {
          md.writeln('- ${entry.key}: ${entry.value}');
        }
      }
      md
        ..writeln()
        ..writeln('## Full studio spec (JSON)')
        ..writeln()
        ..writeln('```json')
        ..writeln(spec)
        ..writeln('```');
      return await _channel.invokeMethod<String>('saveSpecToDownloads', {
        'fileName': 'BADGYM_DESIGN_DECISIONS.md',
        'json': md.toString(),
      });
    } catch (_) {
      return null;
    }
  }

  void resetElement(String id) {
    if (!_overrides.containsKey(id)) return;
    _recordUndo();
    _overrides.remove(id);
    savePersisted();
    notifyListeners();
  }

  void update({
    double? fontScale,
    double? borderWidthDelta,
    double? radiusDelta,
    double? graphicScale,
    double? graphicOffsetX,
    double? graphicOffsetY,
    double? animSpeed,
    double? topStripHeightDelta,
    double? paymentHeightDelta,
    double? kpiHeightDelta,
    double? railWidthDelta,
  }) {
    if (fontScale == null &&
        borderWidthDelta == null &&
        radiusDelta == null &&
        graphicScale == null &&
        graphicOffsetX == null &&
        graphicOffsetY == null &&
        animSpeed == null &&
        topStripHeightDelta == null &&
        paymentHeightDelta == null &&
        kpiHeightDelta == null &&
        railWidthDelta == null) {
      return;
    }
    _recordUndo();
    if (fontScale != null) _fontScale = fontScale;
    if (borderWidthDelta != null) _borderWidthDelta = borderWidthDelta;
    if (radiusDelta != null) _radiusDelta = radiusDelta;
    if (graphicScale != null) _graphicScale = graphicScale;
    if (graphicOffsetX != null) _graphicOffsetX = graphicOffsetX;
    if (graphicOffsetY != null) _graphicOffsetY = graphicOffsetY;
    if (animSpeed != null) _animSpeed = animSpeed;
    if (topStripHeightDelta != null) {
      // Positive values enlarge the Check-in/Freeze strip. Negative values
      // used to starve it and made the row silently shrink after a stray
      // slider drag, so the strip can only grow now.
      _topStripHeightDelta = topStripHeightDelta.clamp(0.0, 40.0);
    }
    if (paymentHeightDelta != null) _paymentHeightDelta = paymentHeightDelta;
    if (kpiHeightDelta != null) _kpiHeightDelta = kpiHeightDelta;
    if (railWidthDelta != null) _railWidthDelta = railWidthDelta;
    savePersisted();
    notifyListeners();
  }

  void resetAll() {
    final hasChanges =
        _fontScale != 1.0 ||
        _borderWidthDelta != 0.0 ||
        _radiusDelta != 0.0 ||
        _graphicScale != 1.0 ||
        _graphicOffsetX != 0.0 ||
        _graphicOffsetY != 0.0 ||
        _animSpeed != 1.0 ||
        _topStripHeightDelta != 0.0 ||
        _paymentHeightDelta != 0.0 ||
        _kpiHeightDelta != 0.0 ||
        _railWidthDelta != 0.0 ||
        _showBottomPromoBanner ||
        anyUiUxFeatureActive ||
        _dashboardBgColor != null ||
        _dashboardBgGradient != null ||
        _dashboardFrameColor != null ||
        _dashboardFontFamily != null ||
        _activeDesignThemeName != null ||
        _dashboardBgImage != null ||
        _dashboardBgFit != 0 ||
        _dashboardBgOpacity != 1.0 ||
        _overrides.isNotEmpty ||
        _userParents.isNotEmpty ||
        _shapes.isNotEmpty ||
        _boardSpawnedShapeIds.isNotEmpty;
    if (hasChanges) _recordUndo();
    _fontScale = 1.0;
    _borderWidthDelta = 0.0;
    _radiusDelta = 0.0;
    _graphicScale = 1.0;
    _graphicOffsetX = 0.0;
    _graphicOffsetY = 0.0;
    _animSpeed = 1.0;
    _topStripHeightDelta = 0.0;
    _paymentHeightDelta = 0.0;
    _kpiHeightDelta = 0.0;
    _railWidthDelta = 0.0;
    _activeMenuPresetId = null;
    _menuIndicatorStyle = 'capsule';
    _menuPillRadius = 12.0;
    _menuPillTop = null;
    _menuPillBottom = null;
    _menuPillBorder = null;
    _menuActiveText = null;
    _showBottomPromoBanner = false;
    _uiCloudScallop = false;
    _uiBoundaryOverflow = true;
    _uiSquadBentoKpi = false;
    _uiDiagonalMarquee = false;
    _uiLimePillCta = false;
    _uiTwoToneHeaders = false;
    _uiRadialCallouts = true;
    _uiPurelyGlass = true;
    _uiAdvertiserStage = true;
    _uiPurelyFlavorCaps = false;
    _uiAuraPearlMode = true;
    _uiEmeraldProgressBar = false;
    _uiMintLeaves = false;
    _dashboardBgColor = null;
    _dashboardBgGradient = null;
    _dashboardFrameColor = null;
    _dashboardFontFamily = null;
    _activeDesignThemeName = null;
    _liveThemeDraft = null;
    _dashboardBgImage = null;
    _dashboardBgFit = 0;
    _dashboardBgOpacity = 1.0;
    _canvasShaderPresetIndex = 0;
    _canvasShaderOpacity = 0.36;
    _backdropWavesVisible = true;
    _backdropWaveOpacity = 1.0;
    _backdropVeilOpacity = -1.0;
    _backdropWaveHeight = -1.0;
    _backdropCurveSwing = 999.0;
    _spotlightEnabled = false;
    _spotlightX = 0.5;
    _spotlightY = 0.36;
    _spotlightRadius = 0.65;
    _spotlightColor = 0xFFB8382A;
    _spotlightOpacity = 0.52;
    _overrides.clear();
    _userParents.clear();
    _shapes.clear();
    _boardSpawnedShapeIds.clear();
    _customTokenSets.clear();
    _panelOffset = Offset.zero;
    _panelSize = null;
    _previewWidth = 0;
    _wireframeMode = false;
    _simpleCreativeMode = false;
    _studioDeviceProfile = 0;
    _autoRetractChrome = true;
    _canvasSafeFit = false;
    _elementLeases.clear();
    _elementLeaseEpochs.clear();
    _lastStitchSummary = '';
    _activeTokenSetName = kBuiltinTokenSets.first.name;
    _nudgeStep = 1.0;
    _penPointIndex = 0;
    _penDrawMode = false;
    cancelLassoDrag();
    _multiSelected.clear();
    _multiMode = false;
    _activeVariableModeId = 'midnight';
    _commentPins.clear();
    _eventRules.clear();
    _xdAutoAnimateMs = 320;
    _isolateBreakpointOverrides = false;
    _pendingAssetSrc = null;
    _pendingPlaceholderId = null;
    _selectedId = null;
    _selectedBoard51Index = 0;
    _studioScrollPreviewPx = 0.0;
    _editMode = true;
    _lastTapPosition = null;
    _lastTapTarget = null;
    _lastTapLayers.clear();
    _quickThemeTrayOpen = false;
    _assetsSourceTab = 0;
    _panelOpacity = 0.34;
    _panelMinimized = false;
    _panelMaximized = false;
    _glassSkin = 0;
    _toolBarMinimized = false;
    _toolBarMaximized = false;
    _toolBarSize = null;
    _toolBarOffset = Offset.zero;
    _showHudBanner = true;
    _traceRefImage = null;
    _traceRefOpacity = 0.35;
    _traceRefVisible = true;
    _traceDrawMode = false;
    _traceFreehandPoints.clear();
    _eyedropperMode = false;
    _lastPickedColor = null;
    _extractedPalette = null;
    _cachedTraceRgbaSrc = null;
    _cachedTraceRgba = null;
    _panelBackStack.clear();
    _panelForwardStack.clear();
    _activeDrawerId = null;
    _closeOtherDrawers();
    savePersisted();
    notifyListeners();
  }

  Future<String?> pickAndUploadImage({bool asBackground = false}) async {
    final targetId = _selectedId;
    beginUploadProgress('Uploading asset...', initial: 0.25);
    try {
      final path = await _channel.invokeMethod<String>('pickImage', {
        'folder': uploadTargetFolder,
      });
      updateUploadProgress(0.80, 'Updating Asset Vault...');
      await refreshUploadedImages();
      if (path != null && path.isNotEmpty && targetId != null) {
        if (asBackground) {
          applyBgImageToElement(targetId, path);
        } else {
          applyImageToElement(targetId, path);
        }
      }
      finishUploadProgress(
        path != null && path.isNotEmpty ? 'Asset Uploaded ✓' : 'Cancelled',
      );
      return path;
    } catch (_) {
      finishUploadProgress('Upload error');
      return null;
    }
  }

  Future<void> refreshUploadedImages() async {
    try {
      final list = await _channel.invokeListMethod<String>(
        'listUploadedImages',
      );
      if (list != null) {
        _uploadedImages
          ..clear()
          ..addAll(list);
        notifyListeners();
      }
    } catch (_) {}
    try {
      final folders = await _channel.invokeListMethod<String>(
        'listAssetFolders',
      );
      if (folders != null) {
        _knownAssetFolders
          ..clear()
          ..addAll(folders.map(sanitizeAssetFolder).where((f) => f.isNotEmpty));
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Creates a project folder inside the upload library and selects it,
  /// so the next Upload PNG/ZIP lands straight inside it.
  Future<bool> createAssetFolder(String rawName) async {
    final name = sanitizeAssetFolder(rawName);
    if (name.isEmpty) return false;
    try {
      await _channel.invokeMethod<void>('createAssetFolder', {'name': name});
    } catch (_) {}
    if (!_knownAssetFolders.contains(name)) _knownAssetFolders.add(name);
    _selectedAssetFolder = name;
    notifyListeners();
    return true;
  }

  /// Moves an uploaded file into [folder] ('' = root) and rewires every
  /// element override that referenced the old path, so applied images
  /// never break when their file is reorganised.
  Future<String?> moveUploadedImageToFolder(String path, String folder) async {
    final dest = sanitizeAssetFolder(folder);
    try {
      final newPath = await _channel.invokeMethod<String>('moveUploadedImage', {
        'path': path,
        'folder': dest,
      });
      if (newPath == null || newPath.isEmpty) return null;
      final at = _uploadedImages.indexOf(path);
      if (at >= 0) _uploadedImages[at] = newPath;
      for (final entry in _overrides.entries.toList()) {
        final ov = entry.value;
        var next = ov;
        if (ov.imageSource == path) next = next.copyWith(imageSource: newPath);
        if (next.bgImageSource == path) {
          next = next.copyWith(bgImageSource: newPath);
        }
        if (!identical(next, ov)) _overrides[entry.key] = next;
      }
      savePersisted();
      notifyListeners();
      return newPath;
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteUploadedImage(String path) async {
    try {
      await _channel.invokeMethod<void>('deleteUploadedImage', {'path': path});
      _uploadedImages.remove(path);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> savePersisted() async {
    try {
      final spec = exportJson();
      await _channel.invokeMethod<void>('saveOverrides', {'json': spec});
      await _syncAiDesignMemory();
      _lastSavedAt = DateTime.now();
      onAutoPushSpec?.call(spec);
    } catch (_) {}
  }

  DateTime? _lastSavedAt;
  String? get lastSavedLabel {
    final t = _lastSavedAt;
    if (t == null) return null;
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return 'Saved $hh:$mm';
  }

  Future<String?> saveSpecToDownloads() async {
    try {
      await savePersisted();
      final spec = exportFullCodeSpecJson();
      final saved = await _channel.invokeMethod<String>('saveSpecToDownloads', {
        'fileName': 'BADGYM_STUDIO_SPEC.json',
        'json': spec,
      });
      await _syncAiDesignMemory(spec);
      if (saved != null) {
        _lastSavedAt = DateTime.now();
        notifyListeners();
      }
      return saved;
    } catch (_) {
      return null;
    }
  }

  Future<void> _syncAiDesignMemory([String? prebuiltSpec]) async {
    try {
      final spec = prebuiltSpec ?? exportFullCodeSpecJson();
      final changelog = buildAiDesignChangelog();
      final assets = collectActiveAssetMappings();
      await _channel.invokeMethod<String>('saveAiDesignMemory', {
        'specJson': spec,
        'changelog': changelog,
        'assets': assets,
      });
    } catch (_) {}
  }

  void _loadShapesFrom(Map<String, dynamic> decoded) {
    _shapes.clear();
    _boardSpawnedShapeIds.clear();
    final raw = decoded['shapes'] as List<dynamic>?;
    if (raw == null) return;
    for (final item in raw) {
      if (item is Map<String, dynamic>) {
        final shape = StudioShape.fromJson(item);
        _shapes.add(shape);
        registerElement(shape.id);
        if (shape.kind != StudioShapeKind.line) {
          registerElement('${shape.id}:Text');
        }
      }
    }
    final rawSpawned = decoded['boardSpawnedShapeIds'] as List<dynamic>?;
    if (rawSpawned != null) {
      for (final item in rawSpawned) {
        if (item is String && shapeById(item) != null) {
          _boardSpawnedShapeIds.add(item);
        }
      }
    }
  }

  Future<void> loadPersisted() async {
    try {
      await refreshUploadedImages();
      var raw = await _channel.invokeMethod<String>('loadOverrides');
      if (raw == null || raw.trim().length <= 2) {
        try {
          final bundled = await rootBundle.loadString(
            'assets/studio_default_design.json',
          );
          if (bundled.trim().length > 2) raw = bundled;
        } catch (_) {}
      }
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _applySpecMap(decoded, restorePages: true);
      final hasExplicitTheme =
          decoded['activeDesignThemeName'] != null ||
          decoded['dashboardBgColor'] != null ||
          decoded['elements'] != null;
      // Older legacy specs without an explicit theme may fall back to Neon
      // Leather Cyber, while saved specs (`hasExplicitTheme`) stay intact.
      final legacyLight = _activeDesignThemeName == 'Futuristic Ice Glass';
      final shouldApplyNewDefault =
          _designMigrationVersion < 2 &&
          !hasExplicitTheme &&
          (!_darkDashboardMigrationDone || legacyLight);
      if (shouldApplyNewDefault) {
        _applyDarkDashboardDefaults();
      } else if (_designMigrationVersion < 2) {
        // Preserve an explicitly chosen owner theme while recording that this
        // one-time default migration has been considered.
        _designMigrationVersion = 2;
        savePersisted();
      }
      // b149 migration: repair legacy unversioned phone specs that carried
      // washed-out CheckIn/Freeze overlays or trapped locked Portrait layers.
      if (decoded['specVersion'] == null) {
        for (final key in const [
          'CheckIn',
          'CheckIn:Title',
          'CheckIn:Time',
          'Freeze',
          'Freeze:Title',
          'Freeze:Sub',
          'Freeze:Date',
        ]) {
          _overrides.remove(key);
        }
        for (final key in const [
          'Portrait',
          'Portrait:Art',
          'Portrait:Plate',
        ]) {
          final pov = _overrides[key];
          if (pov != null &&
              (pov.locked || pov.hidden || pov.imageSource == '')) {
            _setOverrideDirect(
              key,
              pov.copyWith(
                locked: false,
                hidden: false,
                clearImageSource: pov.imageSource == '',
              ),
            );
          }
        }
        savePersisted();
      }
      notifyListeners();
    } catch (_) {
      // Asset/channel access must never leave a fresh phone on the pale
      // prototype canvas. The dark preset is the safe visual fallback.
      if (!_darkDashboardMigrationDone) {
        _applyDarkDashboardDefaults();
        notifyListeners();
      }
    }
  }

  void _applyDarkDashboardDefaults() {
    final dark = kAllBuiltinDesignThemes.firstWhere(
      (theme) => theme.name == 'Neon Leather Cyber',
    );
    _activeDesignThemeName = dark.name;
    _activeTokenSetName = dark.tokenSetName;
    _dashboardBgColor = dark.canvasTop;
    _dashboardBgGradient = dark.canvasBottom;
    _dashboardFrameColor = dark.frameColor;
    _dashboardFontFamily = dark.fontFamily;
    _radiusDelta = dark.radiusDelta;
    _borderWidthDelta = dark.borderWidthDelta;
    _uiAuraPearlMode = true;
    _uiPurelyGlass = true;
    _uiAdvertiserStage = true;
    _darkDashboardMigrationDone = true;
    _designMigrationVersion = 2;
    savePersisted();
  }

  String exportJson() {
    final elementsMap = <String, dynamic>{};
    for (final entry in _overrides.entries) {
      if (!entry.value.isDefault) {
        elementsMap[entry.key] = entry.value.toJson();
      }
    }
    return const JsonEncoder.withIndent('  ').convert({
      'specVersion': 2,
      'fontScale': double.parse(_fontScale.toStringAsFixed(2)),
      'borderWidthDelta': double.parse(_borderWidthDelta.toStringAsFixed(1)),
      'radiusDelta': double.parse(_radiusDelta.toStringAsFixed(1)),
      'graphicScale': double.parse(_graphicScale.toStringAsFixed(2)),
      'graphicOffsetX': double.parse(_graphicOffsetX.toStringAsFixed(1)),
      'graphicOffsetY': double.parse(_graphicOffsetY.toStringAsFixed(1)),
      'animSpeed': double.parse(_animSpeed.toStringAsFixed(2)),
      'topStripHeightDelta': double.parse(
        _topStripHeightDelta.toStringAsFixed(1),
      ),
      'paymentHeightDelta': double.parse(
        _paymentHeightDelta.toStringAsFixed(1),
      ),
      'kpiHeightDelta': double.parse(_kpiHeightDelta.toStringAsFixed(1)),
      'railWidthDelta': double.parse(_railWidthDelta.toStringAsFixed(1)),
      if (_showBottomPromoBanner)
        'showBottomPromoBanner': _showBottomPromoBanner,
      if (_wireframeMode) 'wireframeMode': true,
      if (_studioDeviceProfile != 0)
        'studioDeviceProfile': _studioDeviceProfile,
      'uiCloudScallop': _uiCloudScallop,
      'uiBoundaryOverflow': _uiBoundaryOverflow,
      if (_uiSquadBentoKpi) 'uiSquadBentoKpi': _uiSquadBentoKpi,
      if (_uiDiagonalMarquee) 'uiDiagonalMarquee': _uiDiagonalMarquee,
      if (_uiLimePillCta) 'uiLimePillCta': _uiLimePillCta,
      'uiTwoToneHeaders': _uiTwoToneHeaders,
      'uiRadialCallouts': _uiRadialCallouts,
      if (!_uiPurelyGlass) 'uiPurelyGlass': _uiPurelyGlass,
      if (!_uiAdvertiserStage) 'uiAdvertiserStage': _uiAdvertiserStage,
      if (_uiPurelyFlavorCaps) 'uiPurelyFlavorCaps': _uiPurelyFlavorCaps,
      if (!_uiAuraPearlMode) 'uiAuraPearlMode': _uiAuraPearlMode,
      if (_uiEmeraldProgressBar) 'uiEmeraldProgressBar': _uiEmeraldProgressBar,
      if (_uiMintLeaves) 'uiMintLeaves': _uiMintLeaves,
      if (_simpleCreativeMode) 'simpleMode': _simpleCreativeMode,
      if (_dashboardBgColor != null) 'dashboardBgColor': _dashboardBgColor,
      if (_dashboardBgGradient != null)
        'dashboardBgGradient': _dashboardBgGradient,
      if (_dashboardFrameColor != null)
        'dashboardFrameColor': _dashboardFrameColor,
      if (_dashboardFontFamily != null)
        'dashboardFontFamily': _dashboardFontFamily,
      if (_activeDesignThemeName != null)
        'activeDesignThemeName': _activeDesignThemeName,
      'darkDashboardMigrationDone': _darkDashboardMigrationDone,
      'designMigrationVersion': _designMigrationVersion,
      if (_dashboardBgImage != null) 'dashboardBgImage': _dashboardBgImage,
      if (_dashboardBgFit != 0) 'dashboardBgFit': _dashboardBgFit,
      if (_dashboardBgOpacity < 0.999)
        'dashboardBgOpacity': double.parse(
          _dashboardBgOpacity.toStringAsFixed(2),
        ),
      if (_canvasShaderPresetIndex != 0)
        'canvasShaderPreset': _canvasShaderPresetIndex,
      if ((_canvasShaderOpacity - 0.36).abs() >= 0.01)
        'canvasShaderOpacity': double.parse(
          _canvasShaderOpacity.toStringAsFixed(2),
        ),
      if (!_backdropWavesVisible) 'backdropWavesVisible': false,
      if ((_backdropWaveOpacity - 1.0).abs() >= 0.01)
        'backdropWaveOpacity': double.parse(
          _backdropWaveOpacity.toStringAsFixed(2),
        ),
      if (_backdropVeilOpacity >= 0.0)
        'backdropVeilOpacity': double.parse(
          _backdropVeilOpacity.toStringAsFixed(2),
        ),
      if (_backdropWaveHeight >= 0.0)
        'backdropWaveHeight': double.parse(
          _backdropWaveHeight.toStringAsFixed(2),
        ),
      if (_backdropCurveSwing < 500.0)
        'backdropCurveSwing': double.parse(
          _backdropCurveSwing.toStringAsFixed(2),
        ),
      if (_activeMenuPresetId != null)
        'activeMenuPresetId': _activeMenuPresetId,
      if (_menuIndicatorStyle != 'capsule')
        'menuIndicatorStyle': _menuIndicatorStyle,
      if ((_menuPillRadius - 12.0).abs() >= 0.1)
        'menuPillRadius': double.parse(_menuPillRadius.toStringAsFixed(1)),
      if (_menuPillTop != null) 'menuPillTop': _menuPillTop,
      if (_menuPillBottom != null) 'menuPillBottom': _menuPillBottom,
      if (_menuPillBorder != null) 'menuPillBorder': _menuPillBorder,
      if (_menuActiveText != null) 'menuActiveText': _menuActiveText,
      if (_spotlightEnabled) 'spotOn': true,
      if (_spotlightEnabled) ...{
        'spotX': double.parse(_spotlightX.toStringAsFixed(2)),
        'spotY': double.parse(_spotlightY.toStringAsFixed(2)),
        'spotR': double.parse(_spotlightRadius.toStringAsFixed(2)),
        'spotC': _spotlightColor,
        'spotOp': double.parse(_spotlightOpacity.toStringAsFixed(2)),
      },
      if (elementsMap.isNotEmpty) 'elements': elementsMap,
      if (_userParents.isNotEmpty)
        'parents': Map<String, dynamic>.from(_userParents),
      if (_shapes.isNotEmpty)
        'shapes': [for (final shape in _shapes) shape.toJson()],
      if (_boardSpawnedShapeIds.isNotEmpty)
        'boardSpawnedShapeIds': List<String>.from(_boardSpawnedShapeIds),
      if (_pages.isNotEmpty) 'pages': Map<String, dynamic>.from(_pages),
      if (_customTokenSets.isNotEmpty)
        'tokenSets': [for (final set in _customTokenSets) set.toJson()],
      if (_customDesignThemes.isNotEmpty)
        'customThemes': [for (final t in _customDesignThemes) t.toJson()],
      if (_liveThemeDraft != null) 'liveThemeDraft': _liveThemeDraft!.toJson(),
      if (_activeTokenSetName != kBuiltinTokenSets.first.name ||
          _customTokenSets.isNotEmpty)
        'activeTokenSet': _activeTokenSetName,
      if (_activeVariableModeId != 'midnight' ||
          _commentPins.isNotEmpty ||
          _eventRules.isNotEmpty ||
          _xdAutoAnimateMs != 320 ||
          _isolateBreakpointOverrides)
        'proEcosystem': {
          'variableModeId': _activeVariableModeId,
          'xdAutoAnimateMs': _xdAutoAnimateMs,
          'isolateBreakpoints': _isolateBreakpointOverrides,
          if (_commentPins.isNotEmpty)
            'commentPins': [for (final p in _commentPins) p.toJson()],
          if (_eventRules.isNotEmpty)
            'eventRules': [for (final r in _eventRules) r.toJson()],
        },
    });
  }

  /// Exports both overrides and every element's measured W×H dp spec for code sync.
  /// Returns the ordered Layer Stack for any tapped element (BG/Border, Plate/Wave,
  /// Foreground Art, Extra Image Layers, & Derived Text/Badge sub-components) so
  /// the Layer Inspector can show, select, solo, and toggle visibility per layer.
  List<({String id, String role, String detail, String? extraLayerId})>
  componentLayerStackFor(String id) {
    final root = id.contains(':') ? id.split(':').first : id;
    final out =
        <({String id, String role, String detail, String? extraLayerId})>[];
    final rootOv = overrideFor(root);
    final bgSummary = rootOv.bgImageSource != null
        ? 'Custom BG (${rootOv.bgScale.toStringAsFixed(1)}x)'
        : rootOv.bgColorValue != null
        ? 'Color/Gradient Fill'
        : 'Theme Fill & Border';
    out.add((id: root, role: 'BG', detail: bgSummary, extraLayerId: null));

    final children = componentChildrenOf(root)
      ..sort((a, b) {
        final aBg =
            a.endsWith(':Wave') ||
            a.endsWith(':ShellBg') ||
            a.endsWith(':Plate');
        final bBg =
            b.endsWith(':Wave') ||
            b.endsWith(':ShellBg') ||
            b.endsWith(':Plate');
        if (aBg != bBg) return aBg ? 1 : -1;
        return 0;
      });
    for (final c in children) {
      final cov = overrideFor(c);
      final role =
          c.endsWith(':Plate') || c.endsWith(':Wave') || c.endsWith(':ShellBg')
          ? 'Plate'
          : c.endsWith(':Art')
          ? 'Art'
          : (c.endsWith(':Sponsor') ||
                c.endsWith(':Badge') ||
                c.endsWith(':Chevron'))
          ? 'Badge'
          : 'Text';
      final detail = c.endsWith(':Wave')
          ? 'Wave Pattern Backdrop'
          : c.endsWith(':ShellBg')
          ? 'Card Shell Backdrop'
          : c.endsWith(':Plate')
          ? (cov.imageSource != null ? 'Custom Plate' : 'Back Aura Plate')
          : c.endsWith(':Art')
          ? (cov.imageSource != null
                ? 'Cutout ${cov.imgScale.toStringAsFixed(1)}x'
                : 'Default Graphic')
          : (cov.textOverride ?? 'Derived ${c.split(':').last}');
      out.add((id: c, role: role, detail: detail, extraLayerId: null));
    }
    for (final extra in rootOv.extraImages) {
      out.add((
        id: root,
        role: 'Extra',
        detail:
            '${extra.aboveContent ? 'Front' : 'Back'} ${extra.scale.toStringAsFixed(1)}x',
        extraLayerId: extra.id,
      ));
    }
    return out;
  }

  /// Isolates one child layer inside [rootId] by hiding sibling art/plate layers
  /// (tap again to restore visibility).
  void soloComponentChild(String rootId, String keepChildId) {
    _recordUndo();
    final root = rootId.contains(':') ? rootId.split(':').first : rootId;
    final stack = componentLayerStackFor(root);
    final siblings = stack
        .where((e) => e.extraLayerId == null && e.id != root)
        .map((e) => e.id)
        .toList();
    final othersAlreadyHidden = siblings
        .where((s) => s != keepChildId)
        .every((s) => overrideFor(s).hidden);
    for (final s in siblings) {
      if (s == keepChildId) {
        _setOverrideDirect(s, overrideFor(s).copyWith(hidden: false));
      } else {
        _setOverrideDirect(
          s,
          overrideFor(s).copyWith(hidden: !othersAlreadyHidden),
        );
      }
    }
    selectElement(keepChildId);
  }

  String exportFullCodeSpecJson() {
    final sizesMap = <String, dynamic>{};
    for (final entry in _measuredSizes.entries) {
      sizesMap[entry.key] = {
        'w': double.parse(entry.value.width.toStringAsFixed(1)),
        'h': double.parse(entry.value.height.toStringAsFixed(1)),
      };
    }
    final base = jsonDecode(exportJson()) as Map<String, dynamic>;
    base['measuredSizes'] = sizesMap;
    base['exportedAt'] = DateTime.now().toIso8601String();
    base['aiMemoryDir'] =
        '/sdcard/Download/BADGYM_ASSETS_INBOX/AI_DESIGN_MEMORY';
    return const JsonEncoder.withIndent('  ').convert(base);
  }

  /// Collects standalone copy instructions for every local/vault image path
  /// used in overrides so `AI_DESIGN_MEMORY/assets/` keeps permanent labeled
  /// image files matching each dashboard component (`CheckIn_BG_...`, etc.).
  List<Map<String, String>> collectActiveAssetMappings() {
    final out = <Map<String, String>>[];
    final seen = <String>{};
    void addPath(String elemId, String role, String? path) {
      if (path == null || path.isEmpty || !path.startsWith('/')) return;
      final safeId = elemId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final baseName = path
          .split('/')
          .last
          .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final destName = '${safeId}_${role}_$baseName';
      if (seen.add(destName)) {
        out.add({'srcPath': path, 'destName': destName});
      }
    }

    addPath('CanvasBg', 'BG', _dashboardBgImage);
    for (final entry in _overrides.entries) {
      final id = entry.key;
      final ov = entry.value;
      addPath(id, 'FG', ov.imageSource);
      addPath(id, 'BG', ov.bgImageSource);
      for (var i = 0; i < ov.extraImages.length; i++) {
        addPath(id, 'EX$i', ov.extraImages[i].source);
      }
    }
    return out;
  }

  /// Resolves per-element typography overrides (font family + fallback,
  /// weight, size delta, letter spacing, color, underline & outer glow)
  /// uniformly across every dashboard text surface.
  TextStyle resolveElementTextStyle(
    String id,
    TextStyle base, {
    bool applyFontFallback = true,
  }) {
    final ov = overrideFor(id);
    final resolvedColor = ov.textColorValue != null
        ? Color(ov.textColorValue!)
        : base.color;
    final resolvedSize = base.fontSize != null
        ? (base.fontSize! + ov.fontSizeDelta).clamp(5.5, 72.0)
        : null;
    final fxColor = resolvedColor ?? Color(effectiveDesignTheme.accentPrimary);
    final shadows = <Shadow>[...(base.shadows ?? const <Shadow>[])];

    switch (ov.textFxStyle) {
      case 1: // Canva Shadow
        shadows.add(
          Shadow(
            color: Colors.black.withValues(alpha: 0.72),
            offset: const Offset(1.8, 2.2),
            blurRadius: 3.5,
          ),
        );
      case 2: // Canva Lift
        shadows.add(
          Shadow(
            color: Colors.black.withValues(alpha: 0.65),
            offset: const Offset(0, 4.0),
            blurRadius: 12.0,
          ),
        );
      case 4: // Canva Splice
        shadows.add(
          Shadow(
            color: Color(
              effectiveDesignTheme.accentSecondary,
            ).withValues(alpha: 0.90),
            offset: const Offset(2.0, 2.0),
            blurRadius: 0.0,
          ),
        );
      case 5: // Canva Echo
        shadows.addAll([
          Shadow(
            color: fxColor.withValues(alpha: 0.48),
            offset: const Offset(2.4, 2.4),
            blurRadius: 0.0,
          ),
          Shadow(
            color: fxColor.withValues(alpha: 0.24),
            offset: const Offset(4.8, 4.8),
            blurRadius: 0.0,
          ),
        ]);
      case 6: // Canva Glitch
        shadows.addAll([
          Shadow(
            color: const Color(0xFF00F0FF).withValues(alpha: 0.92),
            offset: const Offset(-2.0, 0),
            blurRadius: 0.5,
          ),
          Shadow(
            color: const Color(0xFFFF0055).withValues(alpha: 0.92),
            offset: const Offset(2.0, 0),
            blurRadius: 0.5,
          ),
        ]);
      case 7: // Canva Neon
        shadows.addAll([
          Shadow(color: Colors.white.withValues(alpha: 0.85), blurRadius: 5),
          Shadow(color: fxColor.withValues(alpha: 0.92), blurRadius: 14),
          Shadow(color: fxColor.withValues(alpha: 0.58), blurRadius: 26),
        ]);
    }

    if (ov.textGlow) {
      shadows.addAll([
        Shadow(color: fxColor.withValues(alpha: 0.82), blurRadius: 9),
        Shadow(color: fxColor.withValues(alpha: 0.45), blurRadius: 18),
      ]);
    }

    String? resolvedFamily =
        ov.fontFamily ?? (applyFontFallback ? _dashboardFontFamily : null);
    List<String>? gfFallback;
    if (resolvedFamily != null && resolvedFamily.startsWith('gf:')) {
      final gfName = resolvedFamily.substring(3).trim();
      if (gfName.isNotEmpty) {
        try {
          if (_isFlutterTestEnv) {
            GoogleFonts.config.allowRuntimeFetching = false;
            resolvedFamily = GoogleFonts.asMap().containsKey(gfName)
                ? gfName
                : null;
          } else {
            final gf = GoogleFonts.getFont(
              gfName,
              fontWeight: ov.resolvedFontWeight ?? base.fontWeight,
            );
            resolvedFamily = gf.fontFamily;
            gfFallback = gf.fontFamilyFallback;
          }
        } catch (_) {
          resolvedFamily = gfName;
        }
      }
    }

    if (ov.textFxStyle == 3) {
      final strokePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = fxColor;
      return TextStyle(
        inherit: base.inherit,
        fontSize: resolvedSize ?? base.fontSize,
        fontFamily: resolvedFamily ?? base.fontFamily,
        fontFamilyFallback: gfFallback ?? base.fontFamilyFallback,
        fontWeight: ov.resolvedFontWeight ?? base.fontWeight,
        fontStyle: base.fontStyle,
        letterSpacing: (base.letterSpacing ?? 0.0) + ov.letterSpacingDelta,
        wordSpacing: base.wordSpacing,
        height: base.height,
        decoration: ov.textUnderline
            ? TextDecoration.underline
            : base.decoration,
        foreground: strokePaint,
        shadows: shadows.isEmpty ? null : shadows,
      );
    }

    return base.copyWith(
      color: resolvedColor,
      fontSize: resolvedSize,
      fontFamily: resolvedFamily,
      fontFamilyFallback: gfFallback,
      fontWeight: ov.resolvedFontWeight ?? base.fontWeight,
      letterSpacing: (base.letterSpacing ?? 0.0) + ov.letterSpacingDelta,
      decoration: ov.textUnderline ? TextDecoration.underline : base.decoration,
      shadows: shadows.isEmpty ? null : shadows,
    );
  }

  /// Wraps a dashboard text widget in a subtle rounded highlight pill when
  /// the user picked a custom `textBgColorValue` in Text Studio.
  Widget wrapElementTextBg(
    String id,
    Widget child, {
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      horizontal: 5,
      vertical: 1.5,
    ),
    double radius = 6,
  }) {
    final bg = overrideFor(id).textBgColorValue;
    if (bg == null) return child;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Color(bg).withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: child,
    );
  }

  /// Converts the active theme's backdrop stripes/waves into real selectable,
  /// draggable & resizable `StudioShape` layers behind the dashboard (`zLayer: -1`).
  List<StudioShape> convertThemeStripesToEditableShapes() {
    final t = effectiveDesignTheme;
    final stripes =
        t.stripeColors ??
        <int>[t.canvasTop, t.accentPrimary, t.accentSecondary];
    final created = <StudioShape>[];
    final colW = (_viewport.width / stripes.length.clamp(1, 4)).clamp(
      70.0,
      200.0,
    );
    _recordUndo();
    for (var i = 0; i < stripes.length && i < 4; i++) {
      final id = 'Shape:theme_stripe_${_shapes.length + 1}';
      final shape = StudioShape(
        id: id,
        kind: StudioShapeKind.rect,
        x: (i * colW).clamp(0.0, _viewport.width - 20),
        y: 0.0,
        width: colW,
        height: _viewport.height > 200 ? _viewport.height : 720.0,
        fillValue: stripes[i],
        cornerRadius: 0.0,
        zLayer: -1,
        opacity: 0.88,
      );
      _shapes.add(shape);
      created.add(shape);
    }
    if (created.isNotEmpty) {
      _selectedId = created.first.id;
      _panelExpanded = true;
    }
    savePersisted();
    notifyListeners();
    return created;
  }

  /// Builds a clean human + AI readable precision changelog of every edited
  /// theme parameter, surface/border/text mode, image placement, dimension,
  /// animation & vector shape so any future AI session continues cleanly.
  String buildAiDesignChangelog() {
    final t = effectiveDesignTheme;
    final b = StringBuffer()
      ..writeln('=== BAD GYM AI DESIGN MEMORY CHANGELOG ===')
      ..writeln('updated_at: ${DateTime.now().toIso8601String()}')
      ..writeln('mode: ${_simpleCreativeMode ? "Simple" : "Pro"}')
      ..writeln(
        'active_theme: ${t.name} (style=${t.styleKind.name}, tokenSet=${t.tokenSetName})',
      )
      ..writeln(
        'global_styles: box=${t.surfaceStyle.name} rim=${t.borderStyle.name} textFx=${t.textEffectMode.name}',
      )
      ..writeln(
        'curve_params: waveH=${t.waveHeightRatio.toStringAsFixed(2)} swing=${t.curveSwing.toStringAsFixed(2)} '
        'rimGlow=${t.rimGlowIntensity.toStringAsFixed(2)} gridOpacity=${t.gridOpacity.toStringAsFixed(2)} '
        'gloss=${t.glossSheenIntensity.toStringAsFixed(2)}',
      );
    if (_dashboardBgImage != null) {
      b.writeln('canvas_bg_image: $_dashboardBgImage');
    }
    b.writeln('edited_elements_count: ${_overrides.length}');
    for (final entry in _overrides.entries) {
      final id = entry.key;
      final ov = entry.value;
      final sz = _measuredSizes[id];
      final szStr = sz == null
          ? 'unmeasured'
          : '${sz.width.toStringAsFixed(1)}x${sz.height.toStringAsFixed(1)}dp';
      final parts = <String>[
        'size=$szStr',
        if (ov.dx != 0 || ov.dy != 0)
          'pos=(${ov.dx.toStringAsFixed(1)},${ov.dy.toStringAsFixed(1)})',
        if (ov.scale != 1.0) 'scale=${ov.scale.toStringAsFixed(2)}x',
        if (ov.widthScale != 1.0 || ov.heightScale != 1.0)
          'whScale=(${ov.widthScale.toStringAsFixed(2)},${ov.heightScale.toStringAsFixed(2)})',
        if (ov.rotationDeg != 0) 'rot=${ov.rotationDeg.toStringAsFixed(1)}deg',
        if (ov.zLayer != 0) 'zLayer=${ov.zLayer}',
        if (ov.clipContent != null) 'clip=${ov.clipContent}',
        if (ov.locked) 'LOCKED',
        if (ov.hidden) 'HIDDEN',
        if (ov.imageSource != null && ov.imageSource!.isNotEmpty)
          'fgImg=${ov.imageSource} (zoom=${ov.imgScale.toStringAsFixed(2)}x dx=${ov.imgDx.toStringAsFixed(0)} dy=${ov.imgDy.toStringAsFixed(0)} anim=${ov.animType.name})',
        if (ov.bgImageSource != null && ov.bgImageSource!.isNotEmpty)
          'bgImg=${ov.bgImageSource} (zoom=${ov.bgScale.toStringAsFixed(2)}x dx=${ov.bgDx.toStringAsFixed(0)} dy=${ov.bgDy.toStringAsFixed(0)} anim=${ov.bgAnimType.name})',
        if (ov.animType != DebugAnimType.none)
          'elemAnim=${ov.animType.name}@${ov.animSpeed.toStringAsFixed(1)}x',
        if (ov.textOverride != null) 'text="${ov.textOverride}"',
        if (ov.fontFamily != null) 'font=${ov.fontFamily}',
        if (ov.extraImages.isNotEmpty) 'extraLayers=${ov.extraImages.length}',
      ];
      b.writeln('- [$id] ${parts.join(" | ")}');
    }
    if (_shapes.isNotEmpty) {
      b.writeln('vector_shapes_count: ${_shapes.length}');
      for (final s in _shapes) {
        b.writeln(
          '- [shape:${s.id}] kind=${s.kind.name} w=${s.width.toStringAsFixed(0)} h=${s.height.toStringAsFixed(0)} at=(${s.x.toStringAsFixed(0)},${s.y.toStringAsFixed(0)})',
        );
      }
    }
    return b.toString();
  }

  @override
  void notifyListeners() {
    _mutationSeq++;
    super.notifyListeners();
  }
}
