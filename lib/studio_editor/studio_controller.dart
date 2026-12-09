import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'studio_models.dart';

/// Global controller for the reusable Figma-style Visual Studio Editor:
/// tap-to-select, layer sheet, copy/paste styles, icon & asset swapping,
/// background graphics, clip/overflow & z-order control, canvas zoom,
/// Undo/Redo transactions, and persistent JSON spec export.
class LayoutDebugController extends ChangeNotifier {
  LayoutDebugController._() {
    loadPersisted();
    loadBundledAssets();
  }

  static final LayoutDebugController instance = LayoutDebugController._();
  static const MethodChannel _channel = MethodChannel('bad_gym/asset_picker');

  bool _enabled = false;
  bool _editMode = true;
  bool _showGrid = true;
  bool _showBounds = false;
  bool _showAllTags = false;
  bool _canvasZoomEnabled = false;
  bool _panelExpanded = false;
  bool _assetsTrayOpen = false;
  bool _shapesPanelOpen = false;
  final List<StudioShape> _shapes = [];
  bool _layersPanelOpen = false;
  String? _selectedId;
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

  final Map<String, ElementOverride> _overrides = {};
  final Map<String, Size> _measuredSizes = {};
  final Map<String, Rect> _measuredRects = {};
  final Map<String, int> _buildOrder = {};
  int _orderSeq = 0;
  final List<String> _registeredIds = [];
  final List<String> _uploadedImages = [];
  final List<String> _bundledAssets = [];
  final List<String> _undoHistory = [];
  final List<String> _redoHistory = [];
  bool _editTransactionOpen = false;
  DateTime? _lastUndoAt;
  final Map<int, List<String>> _pointerCandidates = {};
  final Map<int, Offset> _pointerPositions = {};
  Offset? _lastTapPosition;
  String? _lastTapTarget;

  bool get enabled => _enabled;
  bool get editMode => _enabled && _editMode;
  bool get showGrid => _showGrid;
  bool get showBounds => _showBounds;
  bool get showAllTags => _showAllTags;
  bool get canvasZoomEnabled => _enabled && _canvasZoomEnabled;
  bool get panelExpanded => _panelExpanded;
  bool get assetsTrayOpen => _enabled && _assetsTrayOpen;
  bool get layersPanelOpen => _enabled && _layersPanelOpen;
  bool get shapesPanelOpen => _enabled && _shapesPanelOpen;
  List<StudioShape> get shapes => List.unmodifiable(_shapes);
  String? get selectedId => _enabled ? _selectedId : null;
  Size? get selectedSize => _selectedSize;
  bool get canPasteStyle => _copiedStyle != null;
  List<String> get uploadedImages => List.unmodifiable(_uploadedImages);
  List<String> get bundledAssets => List.unmodifiable(_bundledAssets);
  List<String> get registeredIds => List.unmodifiable(_registeredIds);
  bool get canUndo => _undoHistory.isNotEmpty;
  bool get canRedo => _redoHistory.isNotEmpty;

  double get fontScale => _fontScale;
  double get borderWidthDelta => _borderWidthDelta;
  double get radiusDelta => _radiusDelta;
  double get graphicScale => _graphicScale;
  double get graphicOffsetX => _graphicOffsetX;
  double get graphicOffsetY => _graphicOffsetY;
  double get animSpeed => _animSpeed;
  double get topStripHeightDelta => _topStripHeightDelta;
  double get paymentHeightDelta => _paymentHeightDelta;
  double get kpiHeightDelta => _kpiHeightDelta;
  double get railWidthDelta => _railWidthDelta;

  Future<void> loadBundledAssets() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final images = manifest.listAssets().where((path) {
        final lower = path.toLowerCase();
        return lower.startsWith('assets/material_pack/inbox/pulsevault/') &&
            !lower
                .substring('assets/material_pack/inbox/pulsevault/'.length)
                .contains('/') &&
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

  void _recordUndo() {
    final now = DateTime.now();
    if (_editTransactionOpen) {
      _redoHistory.clear();
      _lastUndoAt = now;
      return;
    }
    if (_lastUndoAt != null &&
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
    _overrides.clear();
    final elements = decoded['elements'] as Map<String, dynamic>?;
    if (elements != null) {
      for (final entry in elements.entries) {
        if (entry.value is Map<String, dynamic>) {
          _overrides[entry.key] = ElementOverride.fromJson(
            entry.value as Map<String, dynamic>,
          );
        }
      }
    }
    _loadShapesFrom(decoded);
    savePersisted();
    notifyListeners();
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
  }

  void reportSize(String id, Size size) {
    registerElement(id);
    if (_measuredSizes[id] != size) {
      _measuredSizes[id] = size;
      if (_selectedId == id) _selectedSize = size;
    }
  }

  String effectiveText(String id, String fallback) {
    final custom = _overrides[id]?.textOverride;
    return (custom != null && custom.isNotEmpty) ? custom : fallback;
  }

  IconData effectiveIcon(String id, IconData fallback) {
    return _overrides[id]?.resolvedIcon ?? fallback;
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
    if (src.startsWith('/') || src.startsWith('file://')) {
      final path = src.replaceFirst('file://', '');
      return Image.file(
        File(path),
        key: key ?? ValueKey('file-$src'),
        fit: fit,
        alignment: alignment,
        width: width,
        height: height,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, __, ___) => backgroundSlot
            ? const SizedBox.shrink()
            : Image.asset(fallbackAsset, fit: fit, alignment: alignment),
      );
    }
    return Image.asset(
      src,
      key: key,
      fit: fit,
      alignment: alignment,
      width: width,
      height: height,
      filterQuality: FilterQuality.high,
    );
  }

  void toggleEnabled() {
    _enabled = !_enabled;
    if (!_enabled) {
      _panelExpanded = false;
      _assetsTrayOpen = false;
      _layersPanelOpen = false;
      _canvasZoomEnabled = false;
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

  void togglePanel() {
    _panelExpanded = !_panelExpanded;
    if (_panelExpanded) {
      _assetsTrayOpen = false;
      _layersPanelOpen = false;
      _shapesPanelOpen = false;
    }
    notifyListeners();
  }

  void toggleShapesPanel() {
    _shapesPanelOpen = !_shapesPanelOpen;
    if (_shapesPanelOpen) {
      _panelExpanded = false;
      _layersPanelOpen = false;
      _assetsTrayOpen = false;
    }
    notifyListeners();
  }

  void toggleAssetsTray() {
    _assetsTrayOpen = !_assetsTrayOpen;
    if (_assetsTrayOpen) {
      _panelExpanded = false;
      _layersPanelOpen = false;
      _shapesPanelOpen = false;
    }
    notifyListeners();
  }

  void toggleLayersPanel() {
    _layersPanelOpen = !_layersPanelOpen;
    if (_layersPanelOpen) {
      _panelExpanded = false;
      _assetsTrayOpen = false;
      _shapesPanelOpen = false;
    }
    notifyListeners();
  }

  void reportViewport(Size size) => _viewport = size;

  void selectElement(String? id, {bool openPanel = true}) {
    if (_selectedId == id &&
        (id == null || _panelExpanded) &&
        !_layersPanelOpen) {
      return;
    }
    _selectedId = id;
    _selectedSize = id == null ? null : _measuredSizes[id];
    if (id != null) {
      _layersPanelOpen = false;
      _shapesPanelOpen = false;
      if (!_assetsTrayOpen) {
        // Keep the lower half of the canvas visible: if the tap lands where
        // the inspector would sit, show only the selection ring and let the
        // owner open the inspector with the Tune pill when ready. A closed
        // request also closes an already-open inspector so it never covers
        // the element the owner just tapped in the lower canvas.
        _panelExpanded = openPanel;
      }
    }
    notifyListeners();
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
    final shellFree = candidates
        .where((id) => id != 'Workspace' && id != 'Rail')
        .toList();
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
    }
    _lastTapPosition = position;
    _lastTapTarget = target;
    if (_selectedId != target) {
      selectElement(
        target,
        openPanel: (position?.dy ?? 0) < _viewport.height * 0.52,
      );
    }
  }

  /// Front-most-first hit testing for the edit-mode barrier. A tap picks the
  /// whole component that owns the painted layer under the finger; repeating
  /// the tap on the same spot walks one layer inward (`card → label → value`).
  void selectAtPosition(Offset position) {
    final hits = <String>[
      for (final entry in _measuredRects.entries)
        if (entry.value.inflate(1.0).contains(position)) entry.key,
    ]..sort((a, b) => _orderOf(a).compareTo(_orderOf(b)));
    if (hits.isEmpty) {
      // Tapped truly empty canvas (no tagged rect under the finger): clear
      // the selection like Figma instead of keeping a stale ring alive.
      _deselect();
      return;
    }

    // The last hit is the layer painted on top (deepest / front-most). Collect
    // the chain of ancestors that fully contain it, outermost first.
    final chain = <String>[hits.last];
    for (var i = hits.length - 2; i >= 0; i--) {
      final candidate = hits[i];
      final outer = _measuredRects[candidate]!.inflate(1.5);
      final inner = _measuredRects[chain.first]!;
      if (outer.contains(inner.topLeft) && outer.contains(inner.bottomRight)) {
        chain.insert(0, candidate);
      }
    }

    final filtered = chain.where((id) => !overrideFor(id).hidden).toList();
    final editable = filtered
        .where(
          (id) => id != 'Workspace' && id != 'Rail' && !overrideFor(id).locked,
        )
        .toList();
    if (filtered.isEmpty) return;
    if (editable.isEmpty) {
      // Shell-only tap (Workspace/Rail background or a locked shell): clear
      // the selection instead of selecting the whole workspace, which used
      // to open the inspector over whatever the owner tapped next.
      _deselect();
      return;
    }
    final String target = editable.first;

    final Offset tap = position;
    final Offset? lastTap = _lastTapPosition;
    final sameSpot =
        _lastTapTarget == target &&
        lastTap != null &&
        (lastTap - tap).distance < 22;
    if (sameSpot && _selectedId != null && editable.length > 1) {
      final current = editable.indexWhere((id) => id == _selectedId);
      if (current >= 0) {
        if (current + 1 < editable.length) {
          _lastTapPosition = tap;
          selectElement(
            editable[current + 1],
            openPanel: tap.dy < _viewport.height * 0.52,
          );
        }
        // Already at the innermost layer: stay put instead of cycling back
        // out to the whole component.
        return;
      }
    }
    _lastTapPosition = tap;
    _lastTapTarget = target;
    if (_selectedId != target) {
      selectElement(target, openPanel: tap.dy < _viewport.height * 0.52);
    }
  }

  void _deselect() {
    _lastTapPosition = null;
    _lastTapTarget = null;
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
    if (id.startsWith('Shape:')) {
      final index = _shapes.indexWhere((s) => s.id == id);
      if (index >= 0) return (1 << 19) + index;
    }
    return _buildOrder[id] ?? (1 << 20);
  }

  // Canvas drag state for the edit-mode barrier: moving an already selected
  // component stays possible even though the barrier now owns every pointer.
  Size _viewport = const Size(360, 780);
  bool _canvasDragActive = false;
  int _resizeCornerX = 0;
  int _resizeCornerY = 0;
  Size _resizeBase = Size.zero;

  void beginCanvasDrag(Offset position) {
    _canvasDragActive = false;
    _resizeCornerX = 0;
    _resizeCornerY = 0;
    final id = _selectedId;
    if (id == null) return;
    final rect = _measuredRects[id];
    if (rect == null) return;

    const grab = 20.0;
    final nearLeft = (position.dx - rect.left).abs() < grab;
    final nearRight = (position.dx - rect.right).abs() < grab;
    final nearTop = (position.dy - rect.top).abs() < grab;
    final nearBottom = (position.dy - rect.bottom).abs() < grab;
    if ((nearLeft || nearRight) && (nearTop || nearBottom)) {
      _resizeCornerX = nearLeft ? -1 : 1;
      _resizeCornerY = nearTop ? -1 : 1;
      _resizeBase = _measuredSizes[id] ?? rect.size;
      if (_resizeBase.width <= 1 || _resizeBase.height <= 1) return;
      _canvasDragActive = true;
      beginEditTransaction();
      return;
    }
    if (!rect.inflate(4.0).contains(position)) return;
    _canvasDragActive = true;
    beginEditTransaction();
  }

  void canvasDragUpdate(Offset delta) {
    if (!_canvasDragActive) return;
    final id = _selectedId;
    if (id == null) return;
    final cur = overrideFor(id);
    if (cur.locked) return;
    if (_resizeCornerX != 0) {
      final current = overrideFor(id);
      updateElement(
        id,
        current.copyWith(
          widthScale:
              (current.widthScale +
                      delta.dx * _resizeCornerX / _resizeBase.width)
                  .clamp(0.6, 2.5),
          heightScale:
              (current.heightScale +
                      delta.dy * _resizeCornerY / _resizeBase.height)
                  .clamp(0.6, 2.5),
        ),
      );
      return;
    }
    updateElement(
      id,
      cur.copyWith(
        dx: (cur.dx + delta.dx).clamp(-220.0, 220.0),
        dy: (cur.dy + delta.dy).clamp(-320.0, 320.0),
      ),
    );
  }

  void endCanvasDrag() {
    _resizeCornerX = 0;
    _resizeCornerY = 0;
    if (!_canvasDragActive) return;
    _canvasDragActive = false;
    endEditTransaction();
  }

  /// Resolves the layer that actually renders editable copy for a component,
  /// so typing in the Text tab updates a visible value (e.g. `PayKPI:Val`)
  /// instead of an invisible container override.
  String textTargetFor(String id) {
    for (final suffix in const [':Val', ':Label', ':Title', ':Text']) {
      final candidate = '$id$suffix';
      if (_registeredIds.contains(candidate)) return candidate;
    }
    return id;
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
    notifyListeners();
  }

  void nudgeElement(String id, double deltaX, double deltaY) {
    final cur = overrideFor(id);
    if (cur.locked) return;
    updateElement(
      id,
      cur.copyWith(
        dx: (cur.dx + deltaX).clamp(-180.0, 180.0),
        dy: (cur.dy + deltaY).clamp(-260.0, 260.0),
      ),
    );
  }

  void copyStyle(String id) {
    _copiedStyle = overrideFor(id);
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
    final (w, h, fill, strokeW, text) = switch (kind) {
      StudioShapeKind.rect => (120.0, 64.0, 0xFF10B981, 0.0, ''),
      StudioShapeKind.triangle => (110.0, 90.0, 0xFF8B5CF6, 0.0, ''),
      StudioShapeKind.line => (160.0, 24.0, 0xFF10B981, 3.0, ''),
      StudioShapeKind.text => (170.0, 36.0, 0xFF0F172A, 0.0, 'Text'),
    };
    final shape = StudioShape(
      id: id,
      kind: kind,
      x: ((_viewport.width - w) / 2).clamp(8.0, 720.0),
      y: (_viewport.height * 0.35).clamp(60.0, 1400.0),
      width: w,
      height: h,
      fillValue: fill,
      strokeWidth: strokeW,
      text: text,
    );
    _shapes.add(shape);
    registerElement(id);
    if (kind != StudioShapeKind.line) registerElement('$id:Text');
    _shapesPanelOpen = false;
    savePersisted();
    notifyListeners();
    return shape;
  }

  void updateShape(StudioShape next) {
    final index = _shapes.indexWhere((s) => s.id == next.id);
    if (index < 0) return;
    _recordUndo();
    _shapes[index] = next;
    savePersisted();
    notifyListeners();
  }

  void deleteShape(String id) {
    final index = _shapes.indexWhere((s) => s.id == id);
    if (index < 0) return;
    _recordUndo();
    _shapes.removeAt(index);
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

  void applyImageToElement(String id, String sourcePath) {
    final cur = overrideFor(id);
    updateElement(id, cur.copyWith(imageSource: sourcePath, hidden: false));
  }

  void applyBgImageToElement(String id, String sourcePath) {
    final cur = overrideFor(id);
    updateElement(id, cur.copyWith(bgImageSource: sourcePath, hidden: false));
  }

  void removeImageFromElement(String id) {
    final cur = overrideFor(id);
    updateElement(id, cur.copyWith(imageSource: '', hidden: false));
  }

  void removeBgImageFromElement(String id) {
    final cur = overrideFor(id);
    updateElement(id, cur.copyWith(clearBgImageSource: true));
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
        _overrides.isNotEmpty ||
        _shapes.isNotEmpty;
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
    _overrides.clear();
    _shapes.clear();
    _selectedId = null;
    savePersisted();
    notifyListeners();
  }

  Future<String?> pickAndUploadImage({bool asBackground = false}) async {
    final targetId = _selectedId;
    try {
      final path = await _channel.invokeMethod<String>('pickImage');
      await refreshUploadedImages();
      if (path != null && path.isNotEmpty && targetId != null) {
        if (asBackground) {
          applyBgImageToElement(targetId, path);
        } else {
          applyImageToElement(targetId, path);
        }
      }
      return path;
    } catch (_) {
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
      await _channel.invokeMethod<void>('saveOverrides', {
        'json': exportJson(),
      });
    } catch (_) {}
  }

  Future<String?> saveSpecToDownloads() async {
    try {
      final spec = exportFullCodeSpecJson();
      final saved = await _channel.invokeMethod<String>('saveSpecToDownloads', {
        'fileName': 'BADGYM_STUDIO_SPEC.json',
        'json': spec,
      });
      return saved;
    } catch (_) {
      return null;
    }
  }

  void _loadShapesFrom(Map<String, dynamic> decoded) {
    _shapes.clear();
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
  }

  Future<void> loadPersisted() async {
    try {
      await refreshUploadedImages();
      final raw = await _channel.invokeMethod<String>('loadOverrides');
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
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
      final rawOv = decoded['elements'] as Map<String, dynamic>?;
      if (rawOv != null) {
        _overrides.clear();
        for (final entry in rawOv.entries) {
          if (entry.value is Map<String, dynamic>) {
            _overrides[entry.key] = ElementOverride.fromJson(
              entry.value as Map<String, dynamic>,
            );
          }
        }
      }
      _loadShapesFrom(decoded);
      notifyListeners();
    } catch (_) {}
  }

  String exportJson() {
    final elementsMap = <String, dynamic>{};
    for (final entry in _overrides.entries) {
      if (!entry.value.isDefault) {
        elementsMap[entry.key] = entry.value.toJson();
      }
    }
    return const JsonEncoder.withIndent('  ').convert({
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
      if (elementsMap.isNotEmpty) 'elements': elementsMap,
      if (_shapes.isNotEmpty)
        'shapes': [for (final shape in _shapes) shape.toJson()],
    });
  }

  /// Exports both overrides and every element's measured W×H dp spec for code sync.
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
    return const JsonEncoder.withIndent('  ').convert(base);
  }
}
