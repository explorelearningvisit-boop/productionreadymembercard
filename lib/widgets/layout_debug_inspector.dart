import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Animation preset available per element in the visual debug studio.
enum DebugAnimType { none, pulse, floatY, slideX, popScale, fade }

/// Per-element live visual overrides (position, scale, text, border, image, anim).
class ElementOverride {
  const ElementOverride({
    this.dx = 0.0,
    this.dy = 0.0,
    this.scale = 1.0,
    this.widthScale = 1.0,
    this.heightScale = 1.0,
    this.fontSizeDelta = 0.0,
    this.fontWeightLevel,
    this.textOverride,
    this.textColorValue,
    this.borderColorValue,
    this.bgColorValue,
    this.borderWidth,
    this.borderRadius,
    this.opacity = 1.0,
    this.hidden = false,
    this.imageSource,
    this.animType = DebugAnimType.none,
    this.animSpeed = 1.0,
  });

  final double dx;
  final double dy;
  final double scale;
  final double widthScale;
  final double heightScale;
  final double fontSizeDelta;
  final int? fontWeightLevel; // 0: w400, 1: w600, 2: w700, 3: w900
  final String? textOverride;
  final int? textColorValue;
  final int? borderColorValue;
  final int? bgColorValue;
  final double? borderWidth;
  final double? borderRadius;
  final double opacity;
  final bool hidden;
  final String? imageSource; // asset path, file path, or '' (removed)
  final DebugAnimType animType;
  final double animSpeed;

  bool get isDefault =>
      dx == 0.0 &&
      dy == 0.0 &&
      scale == 1.0 &&
      widthScale == 1.0 &&
      heightScale == 1.0 &&
      fontSizeDelta == 0.0 &&
      fontWeightLevel == null &&
      textOverride == null &&
      textColorValue == null &&
      borderColorValue == null &&
      bgColorValue == null &&
      borderWidth == null &&
      borderRadius == null &&
      opacity == 1.0 &&
      !hidden &&
      imageSource == null &&
      animType == DebugAnimType.none &&
      animSpeed == 1.0;

  FontWeight? get resolvedFontWeight {
    switch (fontWeightLevel) {
      case 0:
        return FontWeight.w400;
      case 1:
        return FontWeight.w600;
      case 2:
        return FontWeight.w700;
      case 3:
        return FontWeight.w900;
      default:
        return null;
    }
  }

  ElementOverride copyWith({
    double? dx,
    double? dy,
    double? scale,
    double? widthScale,
    double? heightScale,
    double? fontSizeDelta,
    int? fontWeightLevel,
    bool clearFontWeight = false,
    String? textOverride,
    bool clearTextOverride = false,
    int? textColorValue,
    bool clearTextColor = false,
    int? borderColorValue,
    bool clearBorderColor = false,
    int? bgColorValue,
    bool clearBgColor = false,
    double? borderWidth,
    bool clearBorderWidth = false,
    double? borderRadius,
    bool clearBorderRadius = false,
    double? opacity,
    bool? hidden,
    String? imageSource,
    bool clearImageSource = false,
    DebugAnimType? animType,
    double? animSpeed,
  }) {
    return ElementOverride(
      dx: dx ?? this.dx,
      dy: dy ?? this.dy,
      scale: scale ?? this.scale,
      widthScale: widthScale ?? this.widthScale,
      heightScale: heightScale ?? this.heightScale,
      fontSizeDelta: fontSizeDelta ?? this.fontSizeDelta,
      fontWeightLevel: clearFontWeight
          ? null
          : (fontWeightLevel ?? this.fontWeightLevel),
      textOverride: clearTextOverride
          ? null
          : (textOverride ?? this.textOverride),
      textColorValue: clearTextColor
          ? null
          : (textColorValue ?? this.textColorValue),
      borderColorValue: clearBorderColor
          ? null
          : (borderColorValue ?? this.borderColorValue),
      bgColorValue: clearBgColor ? null : (bgColorValue ?? this.bgColorValue),
      borderWidth: clearBorderWidth ? null : (borderWidth ?? this.borderWidth),
      borderRadius: clearBorderRadius
          ? null
          : (borderRadius ?? this.borderRadius),
      opacity: opacity ?? this.opacity,
      hidden: hidden ?? this.hidden,
      imageSource: clearImageSource ? null : (imageSource ?? this.imageSource),
      animType: animType ?? this.animType,
      animSpeed: animSpeed ?? this.animSpeed,
    );
  }

  Map<String, dynamic> toJson() => {
    if (dx != 0) 'dx': double.parse(dx.toStringAsFixed(1)),
    if (dy != 0) 'dy': double.parse(dy.toStringAsFixed(1)),
    if (scale != 1.0) 'scale': double.parse(scale.toStringAsFixed(2)),
    if (widthScale != 1.0)
      'widthScale': double.parse(widthScale.toStringAsFixed(2)),
    if (heightScale != 1.0)
      'heightScale': double.parse(heightScale.toStringAsFixed(2)),
    if (fontSizeDelta != 0)
      'fontSizeDelta': double.parse(fontSizeDelta.toStringAsFixed(1)),
    if (fontWeightLevel != null) 'fontWeightLevel': fontWeightLevel,
    if (textOverride != null) 'textOverride': textOverride,
    if (textColorValue != null) 'textColorValue': textColorValue,
    if (borderColorValue != null) 'borderColorValue': borderColorValue,
    if (bgColorValue != null) 'bgColorValue': bgColorValue,
    if (borderWidth != null)
      'borderWidth': double.parse(borderWidth!.toStringAsFixed(1)),
    if (borderRadius != null)
      'borderRadius': double.parse(borderRadius!.toStringAsFixed(1)),
    if (opacity != 1.0) 'opacity': double.parse(opacity.toStringAsFixed(2)),
    if (hidden) 'hidden': true,
    if (imageSource != null) 'imageSource': imageSource,
    if (animType != DebugAnimType.none) 'animType': animType.name,
    if (animSpeed != 1.0)
      'animSpeed': double.parse(animSpeed.toStringAsFixed(2)),
  };

  factory ElementOverride.fromJson(Map<String, dynamic> json) {
    final animName = json['animType'] as String?;
    return ElementOverride(
      dx: (json['dx'] as num?)?.toDouble() ?? 0.0,
      dy: (json['dy'] as num?)?.toDouble() ?? 0.0,
      scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
      widthScale: (json['widthScale'] as num?)?.toDouble() ?? 1.0,
      heightScale: (json['heightScale'] as num?)?.toDouble() ?? 1.0,
      fontSizeDelta: (json['fontSizeDelta'] as num?)?.toDouble() ?? 0.0,
      fontWeightLevel: json['fontWeightLevel'] as int?,
      textOverride: json['textOverride'] as String?,
      textColorValue: json['textColorValue'] as int?,
      borderColorValue: json['borderColorValue'] as int?,
      bgColorValue: json['bgColorValue'] as int?,
      borderWidth: (json['borderWidth'] as num?)?.toDouble(),
      borderRadius: (json['borderRadius'] as num?)?.toDouble(),
      opacity: (json['opacity'] as num?)?.toDouble() ?? 1.0,
      hidden: (json['hidden'] as bool?) ?? false,
      imageSource: json['imageSource'] as String?,
      animType: DebugAnimType.values.firstWhere(
        (e) => e.name == animName,
        orElse: () => DebugAnimType.none,
      ),
      animSpeed: (json['animSpeed'] as num?)?.toDouble() ?? 1.0,
    );
  }
}

/// Curated PulseVault transparent cutouts & shells available in the Studio tray.
const kBundledStudioAssets = <String>[
  'assets/material_pack/inbox/PulseVault/upi_phone_coins_cutout.png',
  'assets/material_pack/inbox/PulseVault/01_whey_protein_tub_cutout.png',
  'assets/material_pack/inbox/PulseVault/07_creatine_monohydrate_tub_cutout.png',
  'assets/material_pack/inbox/PulseVault/04_fat_loss_support_tub_cutout.png',
  'assets/material_pack/inbox/PulseVault/04_purple_shaker.webp',
  'assets/material_pack/inbox/PulseVault/ashwani_hero_cutout.png',
  'assets/material_pack/inbox/PulseVault/whey_chocolate_tub_cutout.png',
  'assets/material_pack/inbox/PulseVault/mb_creatine_tub_cutout.png',
  'assets/material_pack/inbox/PulseVault/dumbbell_3d_cutout.png',
  'assets/material_pack/inbox/PulseVault/11_sbi_payment_card_cutout.png',
  'assets/material_pack/inbox/PulseVault/oziva_fat_loss_cutout_v2.png',
  'assets/material_pack/inbox/PulseVault/06_whey_recovery_tub_cutout.png',
  'assets/material_pack/inbox/PulseVault/berry_frozen_treat_cutout.png',
  'assets/material_pack/inbox/PulseVault/protein_yogurt_bottle_cutout.png',
  'assets/material_pack/inbox/PulseVault/zomato_healthy_meal_bowl_cutout.png',
  'assets/material_pack/inbox/PulseVault/hydration_7up_camel_cutout.png',
  'assets/material_pack/inbox/PulseVault/litchi_drink_camel_cutout.png',
  'assets/material_pack/inbox/PulseVault/beauty_grooming_partner_cutout.png',
  'assets/material_pack/inbox/PulseVault/amazon_parcel_box_cutout.png',
  'assets/material_pack/inbox/PulseVault/flipkart_tech_bundle_cutout.png',
  'assets/material_pack/inbox/PulseVault/brown_eggs_carton_cutout.png',
  'assets/material_pack/inbox/PulseVault/fitness_athlete_female_3d_cutout.png',
  'assets/material_pack/inbox/PulseVault/checkin_3d_popout_hero.png',
  'assets/material_pack/inbox/PulseVault/spark_emerald_pass_tag_shell.png',
  'assets/material_pack/inbox/PulseVault/checkin_emerald_biometric_clean.png',
  'assets/material_pack/inbox/PulseVault/freeze_ice_mountain_clean.png',
];

/// Global controller for the Figma-style visual layout inspector, live tuner,
/// tap-to-select studio, drag-and-drop asset manager, and persistence.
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
  bool _showBounds = true;
  bool _panelExpanded = false;
  bool _assetsTrayOpen = false;
  String? _selectedId;
  Size? _selectedSize;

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
  final List<String> _uploadedImages = [];
  final List<String> _bundledAssets = [];
  final List<String> _undoHistory = [];
  final List<String> _redoHistory = [];
  bool _editTransactionOpen = false;
  DateTime? _lastUndoAt;
  final Set<int> _selectionPointers = {};

  bool get enabled => _enabled;
  bool get editMode => _enabled && _editMode;
  bool get showGrid => _showGrid;
  bool get showBounds => _showBounds;
  bool get panelExpanded => _panelExpanded;
  bool get assetsTrayOpen => _enabled && _assetsTrayOpen;
  String? get selectedId => _enabled ? _selectedId : null;
  Size? get selectedSize => _selectedSize;
  List<String> get uploadedImages => List.unmodifiable(_uploadedImages);
  List<String> get bundledAssets => List.unmodifiable(_bundledAssets);
  bool get canUndo => _undoHistory.isNotEmpty;
  bool get canRedo => _redoHistory.isNotEmpty;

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
        (decoded['topStripHeightDelta'] as num?)?.toDouble() ?? 0.0;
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
    savePersisted();
    notifyListeners();
  }

  // Keep user's live visual customizations active even when DBG overlay is hidden
  // so they can preview the clean screen; Reset All restores defaults.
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

  ElementOverride overrideFor(String id) =>
      _overrides[id] ?? const ElementOverride();

  Size? sizeFor(String id) => _measuredSizes[id];

  void reportSize(String id, Size size) {
    if (_measuredSizes[id] != size) {
      _measuredSizes[id] = size;
      if (_selectedId == id) _selectedSize = size;
    }
  }

  String effectiveText(String id, String fallback) {
    final custom = _overrides[id]?.textOverride;
    return (custom != null && custom.isNotEmpty) ? custom : fallback;
  }

  String? effectiveImage(String id, String? fallback) {
    final ov = _overrides[id];
    if (ov == null) return fallback;
    if (ov.hidden || ov.imageSource == '') return null;
    return ov.imageSource ?? fallback;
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
  }) {
    final src = effectiveImage(id, fallbackAsset);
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
        errorBuilder: (_, __, ___) =>
            Image.asset(fallbackAsset, fit: fit, alignment: alignment),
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

  void togglePanel() {
    _panelExpanded = !_panelExpanded;
    if (_panelExpanded) _assetsTrayOpen = false;
    notifyListeners();
  }

  void toggleAssetsTray() {
    _assetsTrayOpen = !_assetsTrayOpen;
    if (_assetsTrayOpen) _panelExpanded = false;
    notifyListeners();
  }

  void selectElement(String? id) {
    if (_selectedId == id && (id == null || _panelExpanded)) return;
    _selectedId = id;
    _selectedSize = id == null ? null : _measuredSizes[id];
    if (id != null && !_assetsTrayOpen) {
      _panelExpanded = true;
    }
    notifyListeners();
  }

  void selectHitElement(int pointer, String id) {
    if (_selectionPointers.add(pointer)) selectElement(id);
  }

  void finishSelectionPointer(int pointer) =>
      _selectionPointers.remove(pointer);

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
    updateElement(
      id,
      cur.copyWith(
        dx: (cur.dx + deltaX).clamp(-180.0, 180.0),
        dy: (cur.dy + deltaY).clamp(-260.0, 260.0),
      ),
    );
  }

  void applyImageToElement(String id, String sourcePath) {
    final cur = overrideFor(id);
    updateElement(id, cur.copyWith(imageSource: sourcePath, hidden: false));
  }

  void removeImageFromElement(String id) {
    final cur = overrideFor(id);
    updateElement(id, cur.copyWith(imageSource: '', hidden: false));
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
    if (topStripHeightDelta != null) _topStripHeightDelta = topStripHeightDelta;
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
        _overrides.isNotEmpty;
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
    _selectedId = null;
    savePersisted();
    notifyListeners();
  }

  Future<String?> pickAndUploadImage() async {
    final targetId = _selectedId;
    try {
      final path = await _channel.invokeMethod<String>('pickImage');
      if (path != null && path.isNotEmpty) {
        if (!_uploadedImages.contains(path)) {
          _uploadedImages.insert(0, path);
        }
        if (targetId != null) {
          applyImageToElement(targetId, path);
        }
        notifyListeners();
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
          (decoded['topStripHeightDelta'] as num?)?.toDouble() ?? 0.0;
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
    });
  }
}

/// Interactive wrapper for any dashboard component, image, border, or text.
/// Supports Figma measurement tags, tap-to-select, finger drag-and-drop move,
/// drag-and-drop asset swapping, per-element animations, and live styling.
class DebugBoundsTag extends StatefulWidget {
  const DebugBoundsTag({
    super.key,
    required this.label,
    required this.child,
    this.radius,
    this.borderWidth,
    this.fontSize,
    this.isGraphic = false,
    this.bottomTag = false,
    this.defaultText,
    this.color = const Color(0xFFEF4444),
  });

  final String label;
  final Widget child;
  final double? radius;
  final double? borderWidth;
  final double? fontSize;
  final bool isGraphic;
  final bool bottomTag;
  final String? defaultText;
  final Color color;

  @override
  State<DebugBoundsTag> createState() => _DebugBoundsTagState();
}

class _DebugBoundsTagState extends State<DebugBoundsTag> {
  final GlobalKey _key = GlobalKey();
  Size? _size;
  double _gestureStartScale = 1.0;

  void _measure() {
    if (!mounted) return;
    final ctx = _key.currentContext;
    if (ctx == null) return;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      final newSize = box.size;
      LayoutDebugController.instance.reportSize(widget.label, newSize);
      if (_size != newSize) {
        setState(() => _size = newSize);
      }
    }
  }

  Widget _applyElementTransforms(
    Widget child,
    ElementOverride ov, {
    required bool studioEnabled,
  }) {
    if (ov.hidden && !studioEnabled) {
      return const SizedBox.shrink();
    }
    Widget out = child;
    if (ov.animType != DebugAnimType.none) {
      out = _StudioAnimWrapper(
        animType: ov.animType,
        speed: ov.animSpeed,
        child: out,
      );
    }
    if (ov.bgColorValue != null ||
        ov.borderColorValue != null ||
        ov.borderWidth != null ||
        ov.borderRadius != null) {
      out = Container(
        decoration: BoxDecoration(
          color: ov.bgColorValue != null
              ? Color(ov.bgColorValue!).withValues(alpha: 0.28)
              : null,
          borderRadius: ov.borderRadius != null
              ? BorderRadius.circular(ov.borderRadius!)
              : null,
          border: (ov.borderColorValue != null || ov.borderWidth != null)
              ? Border.all(
                  color: ov.borderColorValue != null
                      ? Color(ov.borderColorValue!)
                      : widget.color,
                  width: ov.borderWidth ?? 1.5,
                )
              : null,
        ),
        child: out,
      );
    }
    if (ov.widthScale != 1.0 || ov.heightScale != 1.0 || ov.scale != 1.0) {
      out = Transform.scale(
        scaleX: ov.scale * ov.widthScale,
        scaleY: ov.scale * ov.heightScale,
        child: out,
      );
    }
    if (ov.dx != 0.0 || ov.dy != 0.0) {
      out = Transform.translate(offset: Offset(ov.dx, ov.dy), child: out);
    }
    final visibleOpacity = ov.hidden ? 0.18 : ov.opacity;
    if (visibleOpacity < 0.99) {
      out = Opacity(opacity: visibleOpacity.clamp(0.05, 1.0), child: out);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = LayoutDebugController.instance;
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final ov = ctrl.overrideFor(widget.label);
        final transformed = _applyElementTransforms(
          KeyedSubtree(key: _key, child: widget.child),
          ov,
          studioEnabled: ctrl.enabled,
        );

        if (!ctrl.enabled) {
          return transformed;
        }

        WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
        final isSelected = ctrl.selectedId == widget.label;
        final isEdit = ctrl.editMode;

        Widget interactive = DragTarget<String>(
          onWillAcceptWithDetails: (_) => true,
          onAcceptWithDetails: (details) {
            ctrl.applyImageToElement(widget.label, details.data);
            ctrl.selectElement(widget.label);
          },
          builder: (context, candidateData, _) {
            final isHoveringDrop = candidateData.isNotEmpty;
            final borderColor = isHoveringDrop
                ? const Color(0xFF22C55E)
                : ov.hidden
                ? const Color(0xFFF59E0B)
                : isSelected
                ? const Color(0xFF06B6D4)
                : widget.color.withValues(alpha: 0.78);

            final sizeText = _size == null
                ? '...'
                : '${_size!.width.toStringAsFixed(0)}×${_size!.height.toStringAsFixed(0)}';
            final extra = <String>[
              if (ov.dx != 0 || ov.dy != 0)
                '(${ov.dx.toStringAsFixed(0)},${ov.dy.toStringAsFixed(0)})',
              if (ov.borderWidth != null || widget.borderWidth != null)
                'B${(ov.borderWidth ?? (widget.borderWidth! + ctrl.borderWidthDelta)).clamp(0, 8).toStringAsFixed(1)}',
              if (ov.borderRadius != null || widget.radius != null)
                'R${(ov.borderRadius ?? (widget.radius! + ctrl.radiusDelta)).clamp(0, 40).toStringAsFixed(0)}',
              if (widget.fontSize != null)
                'F${((widget.fontSize! + ov.fontSizeDelta) * ctrl.fontScale).toStringAsFixed(1)}',
              if (widget.isGraphic)
                'G${(ctrl.graphicScale * ov.scale).toStringAsFixed(2)}x',
            ].join(' ');
            final tag = extra.isEmpty
                ? '${widget.label} $sizeText'
                : '${widget.label} $sizeText $extra';

            return Stack(
              clipBehavior: Clip.none,
              children: [
                transformed,
                if (ctrl.showBounds || isSelected || isHoveringDrop)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          color: isHoveringDrop
                              ? const Color(0xFF22C55E).withValues(alpha: 0.18)
                              : isSelected
                              ? const Color(0xFF06B6D4).withValues(alpha: 0.08)
                              : null,
                          border: Border.all(
                            color: borderColor,
                            width: isSelected || isHoveringDrop ? 1.8 : 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (ctrl.showBounds || isSelected)
                  Positioned(
                    top: widget.bottomTag ? null : 0,
                    bottom: widget.bottomTag ? 0 : null,
                    left: 0,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3.5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF0891B2)
                              : widget.color.withValues(alpha: 0.90),
                          borderRadius: BorderRadius.only(
                            bottomRight: widget.bottomTag
                                ? Radius.zero
                                : const Radius.circular(4),
                            topRight: widget.bottomTag
                                ? const Radius.circular(4)
                                : Radius.zero,
                          ),
                        ),
                        child: Text(
                          ov.hidden
                              ? 'Hidden · $tag'
                              : isSelected
                              ? '★ $tag'
                              : tag,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 7.5,
                            fontWeight: FontWeight.w700,
                            height: 1.05,
                            letterSpacing: 0.05,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (isSelected && isEdit) ...[
                  _resizeHandle(
                    ctrl,
                    Alignment.topLeft,
                    horizontalSign: -1,
                    verticalSign: -1,
                  ),
                  _resizeHandle(
                    ctrl,
                    Alignment.topRight,
                    horizontalSign: 1,
                    verticalSign: -1,
                  ),
                  _resizeHandle(
                    ctrl,
                    Alignment.bottomLeft,
                    horizontalSign: -1,
                    verticalSign: 1,
                  ),
                  _resizeHandle(
                    ctrl,
                    Alignment.bottomRight,
                    horizontalSign: 1,
                    verticalSign: 1,
                  ),
                ],
              ],
            );
          },
        );

        if (isEdit) {
          interactive = GestureDetector(
            behavior: HitTestBehavior.translucent,
            onScaleStart: (_) {
              if (ctrl.selectedId != widget.label) return;
              ctrl.beginEditTransaction();
              final current = ctrl.overrideFor(widget.label);
              _gestureStartScale = current.scale;
            },
            onScaleUpdate: (details) {
              if (ctrl.selectedId != widget.label) return;
              final current = ctrl.overrideFor(widget.label);
              ctrl.updateElement(
                widget.label,
                current.copyWith(
                  dx: (current.dx + details.focalPointDelta.dx).clamp(
                    -180.0,
                    180.0,
                  ),
                  dy: (current.dy + details.focalPointDelta.dy).clamp(
                    -260.0,
                    260.0,
                  ),
                  scale: (_gestureStartScale * details.scale).clamp(0.25, 3.0),
                ),
              );
            },
            onScaleEnd: (_) => ctrl.endEditTransaction(),
            child: interactive,
          );
        }

        return Listener(
          behavior: HitTestBehavior.deferToChild,
          onPointerDown: isEdit
              ? (event) => ctrl.selectHitElement(event.pointer, widget.label)
              : null,
          onPointerUp: (event) => ctrl.finishSelectionPointer(event.pointer),
          onPointerCancel: (event) =>
              ctrl.finishSelectionPointer(event.pointer),
          child: interactive,
        );
      },
    );
  }

  Widget _resizeHandle(
    LayoutDebugController ctrl,
    Alignment alignment, {
    required int horizontalSign,
    required int verticalSign,
  }) {
    final size = _size ?? ctrl.sizeFor(widget.label) ?? const Size(1, 1);
    return Positioned(
      top: alignment.y < 0 ? -14 : null,
      bottom: alignment.y > 0 ? -14 : null,
      left: alignment.x < 0 ? -14 : null,
      right: alignment.x > 0 ? -14 : null,
      child: _StudioResizeHandle(
        onStart: ctrl.beginEditTransaction,
        onEnd: ctrl.endEditTransaction,
        onUpdate: (delta) {
          final current = ctrl.overrideFor(widget.label);
          ctrl.updateElement(
            widget.label,
            current.copyWith(
              widthScale:
                  (current.widthScale + delta.dx * horizontalSign / size.width)
                      .clamp(0.25, 3.0),
              heightScale:
                  (current.heightScale + delta.dy * verticalSign / size.height)
                      .clamp(0.25, 3.0),
              dx: (current.dx + delta.dx / 2).clamp(-180.0, 180.0),
              dy: (current.dy + delta.dy / 2).clamp(-260.0, 260.0),
            ),
          );
        },
      ),
    );
  }
}

class _StudioResizeHandle extends StatelessWidget {
  const _StudioResizeHandle({
    required this.onStart,
    required this.onEnd,
    required this.onUpdate,
  });

  final VoidCallback onStart;
  final VoidCallback onEnd;
  final ValueChanged<Offset> onUpdate;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onPanStart: (_) => onStart(),
    onPanUpdate: (details) => onUpdate(details.delta),
    onPanEnd: (_) => onEnd(),
    onPanCancel: onEnd,
    child: SizedBox(
      width: 28,
      height: 28,
      child: Center(
        child: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: const Color(0xFF84CC16),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
          ),
        ),
      ),
    ),
  );
}

class _StudioAnimWrapper extends StatefulWidget {
  const _StudioAnimWrapper({
    required this.animType,
    required this.speed,
    required this.child,
  });

  final DebugAnimType animType;
  final double speed;
  final Widget child;

  @override
  State<_StudioAnimWrapper> createState() => _StudioAnimWrapperState();
}

class _StudioAnimWrapperState extends State<_StudioAnimWrapper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _durationForSpeed(widget.speed),
    )..repeat(reverse: true);
  }

  Duration _durationForSpeed(double speed) =>
      Duration(milliseconds: (1200 / speed).round().clamp(250, 4000));

  @override
  void didUpdateWidget(covariant _StudioAnimWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.speed != widget.speed) {
      _controller.duration = _durationForSpeed(widget.speed);
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final v = Curves.easeInOut.transform(_controller.value);
        switch (widget.animType) {
          case DebugAnimType.none:
            return child!;
          case DebugAnimType.pulse:
            return Transform.scale(scale: 0.94 + 0.12 * v, child: child);
          case DebugAnimType.floatY:
            return Transform.translate(
              offset: Offset(0, -6.0 + 12.0 * v),
              child: child,
            );
          case DebugAnimType.slideX:
            return Transform.translate(
              offset: Offset(-8.0 + 16.0 * v, 0),
              child: child,
            );
          case DebugAnimType.popScale:
            return Transform.scale(
              scale: 0.85 + 0.25 * math.sin(v * math.pi),
              child: child,
            );
          case DebugAnimType.fade:
            return Opacity(opacity: 0.45 + 0.55 * v, child: child);
        }
      },
    );
  }
}

/// Paints Figma-style faded vertical column bands, horizontal row bands,
/// 16dp horizontal & vertical grid lines, and center alignment crosshairs.
class FigmaGridOverlay extends StatelessWidget {
  const FigmaGridOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = LayoutDebugController.instance;
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        if (!ctrl.enabled || !ctrl.showGrid) {
          return const SizedBox.shrink();
        }
        return const IgnorePointer(
          child: CustomPaint(
            painter: _FigmaGridPainter(),
            child: SizedBox.expand(),
          ),
        );
      },
    );
  }
}

class _FigmaGridPainter extends CustomPainter {
  const _FigmaGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const margin = 12.0;
    const gutter = 8.0;
    const cols = 4;
    final usableWidth = (size.width - margin * 2 - gutter * (cols - 1)).clamp(
      0.0,
      double.infinity,
    );
    final colWidth = usableWidth / cols;
    final colBandPaint = Paint()
      ..color = const Color(0xFFEF4444).withValues(alpha: 0.065)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < cols; i++) {
      final left = margin + i * (colWidth + gutter);
      canvas.drawRect(
        Rect.fromLTWH(left, 0, colWidth, size.height),
        colBandPaint,
      );
    }

    final rowBandPaint = Paint()
      ..color = const Color(0xFF0EA5E9).withValues(alpha: 0.045)
      ..style = PaintingStyle.fill;
    const rowHeight = 24.0;
    for (double y = 0, idx = 0; y < size.height; y += rowHeight, idx += 1) {
      if (idx.toInt().isEven) {
        canvas.drawRect(
          Rect.fromLTWH(0, y, size.width, rowHeight),
          rowBandPaint,
        );
      }
    }

    final linePaint = Paint()
      ..color = const Color(0xFF3B82F6).withValues(alpha: 0.18)
      ..strokeWidth = 0.6;
    final majorLinePaint = Paint()
      ..color = const Color(0xFF2563EB).withValues(alpha: 0.28)
      ..strokeWidth = 0.85;
    const step = 16.0;
    for (double x = 0; x <= size.width; x += step) {
      final isMajor = (x % 64.0) == 0;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        isMajor ? majorLinePaint : linePaint,
      );
    }
    for (double y = 0; y <= size.height; y += step) {
      final isMajor = (y % 64.0) == 0;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        isMajor ? majorLinePaint : linePaint,
      );
    }

    final centerPaint = Paint()
      ..color = const Color(0xFF10B981).withValues(alpha: 0.45)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(size.width / 2, 0),
      Offset(size.width / 2, size.height),
      centerPaint,
    );
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      centerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Floating compact toggle pill + contextual element studio + asset drawer.
class DebugInspectorOverlay extends StatelessWidget {
  const DebugInspectorOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = LayoutDebugController.instance;
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        return Stack(
          fit: StackFit.expand,
          children: [
            const FigmaGridOverlay(),
            if (ctrl.assetsTrayOpen)
              Positioned(
                left: 8,
                right: 8,
                bottom: 42,
                child: _AssetDrawerPanel(ctrl: ctrl),
              ),
            if (ctrl.enabled && ctrl.panelExpanded)
              Positioned(
                left: 8,
                right: 8,
                bottom: 42,
                child: _StudioInspectorPanel(ctrl: ctrl),
              ),
            Positioned(
              left: 8,
              right: 6,
              bottom: 4,
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (ctrl.enabled) ...[
                        _MiniPill(
                          label: ctrl.editMode ? 'Edit' : 'Tap',
                          active: ctrl.editMode,
                          onTap: ctrl.toggleEditMode,
                        ),
                        const SizedBox(width: 4),
                        _MiniPill(
                          label: ctrl.showGrid ? 'Grid:ON' : 'Grid:OFF',
                          active: ctrl.showGrid,
                          onTap: ctrl.toggleGrid,
                        ),
                        const SizedBox(width: 4),
                        _MiniPill(
                          label: ctrl.showBounds ? 'Box:ON' : 'Box:OFF',
                          active: ctrl.showBounds,
                          onTap: ctrl.toggleBounds,
                        ),
                        const SizedBox(width: 4),
                        _MiniPill(
                          label: 'Assets',
                          active: ctrl.assetsTrayOpen,
                          onTap: ctrl.toggleAssetsTray,
                        ),
                        const SizedBox(width: 4),
                        _MiniPill(
                          label: ctrl.panelExpanded ? 'Hide' : 'Tune',
                          active: ctrl.panelExpanded,
                          onTap: ctrl.togglePanel,
                        ),
                        const SizedBox(width: 4),
                      ],
                      _MiniPill(
                        label: ctrl.enabled ? 'DBG:ON' : 'DBG',
                        active: ctrl.enabled,
                        onTap: ctrl.toggleEnabled,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: active ? 9 : 7,
            vertical: active ? 5 : 3.5,
          ),
          decoration: BoxDecoration(
            color: active
                ? const Color(0xFF0F172A).withValues(alpha: 0.92)
                : const Color(0xFF0F172A).withValues(alpha: 0.36),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active ? const Color(0xFF22C55E) : Colors.white54,
              width: 0.9,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: active ? 9.5 : 8.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _AssetDrawerPanel extends StatefulWidget {
  const _AssetDrawerPanel({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<_AssetDrawerPanel> createState() => _AssetDrawerPanelState();
}

class _AssetDrawerPanelState extends State<_AssetDrawerPanel> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDeleteUpload(String path) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove uploaded asset?'),
        content: const Text('This deletes the image copy stored by BAD GYM.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (approved == true) await widget.ctrl.deleteUploadedImage(path);
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final selected = ctrl.selectedId;
    final allAssets = <String>[...ctrl.uploadedImages, ...ctrl.bundledAssets];
    final filteredAssets = allAssets
        .where((path) => path.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    final maxGridHeight = MediaQuery.sizeOf(context).height * 0.34;
    final gridHeight = maxGridHeight.clamp(150.0, 280.0).toDouble();

    return Material(
      color: const Color(0xFF0F172A).withValues(alpha: 0.96),
      borderRadius: BorderRadius.circular(14),
      elevation: 10,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF334155)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    selected == null
                        ? 'Choose a dashboard image first'
                        : 'Asset pack · $selected',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Undo',
                  onPressed: ctrl.canUndo ? ctrl.undo : null,
                  icon: const Icon(Icons.undo_rounded, size: 19),
                  color: Colors.white70,
                  disabledColor: Colors.white24,
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                ),
                IconButton(
                  tooltip: 'Redo',
                  onPressed: ctrl.canRedo ? ctrl.redo : null,
                  icon: const Icon(Icons.redo_rounded, size: 19),
                  color: Colors.white70,
                  disabledColor: Colors.white24,
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                ),
                TextButton.icon(
                  onPressed: ctrl.pickAndUploadImage,
                  icon: const Icon(Icons.upload_file_rounded, size: 15),
                  label: const Text(
                    'Upload PNG',
                    style: TextStyle(fontSize: 9),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF84CC16),
                    minimumSize: const Size(0, 30),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
                TextButton.icon(
                  onPressed: selected == null
                      ? null
                      : () => ctrl.removeImageFromElement(selected),
                  icon: const Icon(Icons.hide_image_outlined, size: 15),
                  label: const Text('Remove', style: TextStyle(fontSize: 9)),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFF87171),
                    disabledForegroundColor: Colors.white24,
                    minimumSize: const Size(0, 30),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 34,
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value.trim()),
                style: const TextStyle(color: Colors.white, fontSize: 11),
                decoration: InputDecoration(
                  hintText: 'Search ${allAssets.length} assets',
                  hintStyle: const TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    size: 16,
                    color: Colors.white60,
                  ),
                  prefixIconConstraints: const BoxConstraints(minWidth: 30),
                  contentPadding: const EdgeInsets.symmetric(vertical: 4),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.07),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            if (selected != null) ...[
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    final current = ctrl.overrideFor(selected);
                    ctrl.updateElement(
                      selected,
                      current.copyWith(hidden: !current.hidden),
                    );
                  },
                  icon: Icon(
                    ctrl.overrideFor(selected).hidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 15,
                  ),
                  label: Text(
                    ctrl.overrideFor(selected).hidden
                        ? 'Show item'
                        : 'Hide item',
                    style: const TextStyle(fontSize: 10),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white70,
                    minimumSize: const Size(0, 28),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 6),
            SizedBox(
              height: gridHeight,
              child: filteredAssets.isEmpty
                  ? Center(
                      child: Text(
                        allAssets.isEmpty
                            ? 'Loading assets…'
                            : 'No matching assets',
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 11,
                        ),
                      ),
                    )
                  : GridView.builder(
                      key: const ValueKey('studio-asset-grid'),
                      padding: const EdgeInsets.only(bottom: 2),
                      itemCount: filteredAssets.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 6,
                            crossAxisSpacing: 6,
                            childAspectRatio: 1.08,
                          ),
                      itemBuilder: (context, index) {
                        final src = filteredAssets[index];
                        final isFile =
                            src.startsWith('/') || src.startsWith('file://');
                        final selectedSource = selected == null
                            ? null
                            : ctrl.overrideFor(selected).imageSource;
                        final isApplied = selectedSource == src;
                        final thumb = isFile
                            ? Image.file(
                                File(src.replaceFirst('file://', '')),
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.broken_image_outlined,
                                  color: Colors.white54,
                                  size: 20,
                                ),
                              )
                            : Image.asset(
                                src,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.broken_image_outlined,
                                  color: Colors.white54,
                                  size: 20,
                                ),
                              );
                        return Draggable<String>(
                          data: src,
                          feedback: Material(
                            color: Colors.transparent,
                            child: SizedBox(
                              width: 64,
                              height: 64,
                              child: thumb,
                            ),
                          ),
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: InkWell(
                                  onTap: selected == null
                                      ? null
                                      : () => ctrl.applyImageToElement(
                                          selected,
                                          src,
                                        ),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.08,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: isApplied
                                            ? const Color(0xFF84CC16)
                                            : Colors.white24,
                                        width: isApplied ? 1.5 : 0.8,
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Expanded(child: thumb),
                                        Text(
                                          src.split('/').last,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 7.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              if (isFile)
                                Positioned(
                                  top: 0,
                                  right: 0,
                                  child: Material(
                                    color: const Color(0xFF7F1D1D),
                                    shape: const CircleBorder(),
                                    child: InkWell(
                                      customBorder: const CircleBorder(),
                                      onTap: () => _confirmDeleteUpload(src),
                                      child: const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: Icon(
                                          Icons.close_rounded,
                                          size: 15,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudioInspectorPanel extends StatefulWidget {
  const _StudioInspectorPanel({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<_StudioInspectorPanel> createState() => _StudioInspectorPanelState();
}

class _StudioInspectorPanelState extends State<_StudioInspectorPanel> {
  int _tabIndex = 0; // 0: Global / Move, 1: Text, 2: Box, 3: Img/Anim
  final TextEditingController _textController = TextEditingController();
  final FocusNode _textFocusNode = FocusNode();
  String? _syncedId;

  @override
  void dispose() {
    _textController.dispose();
    _textFocusNode.dispose();
    super.dispose();
  }

  void _syncTextController(String? id) {
    final desired = id == null
        ? ''
        : (widget.ctrl.overrideFor(id).textOverride ?? '');
    if (id != _syncedId ||
        (!_textFocusNode.hasFocus && _textController.text != desired)) {
      _syncedId = id;
      _textController.text = desired;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final selectedId = ctrl.selectedId;
    _syncTextController(selectedId);
    final ov = selectedId == null
        ? const ElementOverride()
        : ctrl.overrideFor(selectedId);
    final size = selectedId == null ? null : ctrl.sizeFor(selectedId);
    final title = selectedId == null
        ? 'Live Layout Tuner'
        : '$selectedId ${size != null ? '${size.width.toStringAsFixed(0)}×${size.height.toStringAsFixed(0)}' : ''}';

    return Material(
      color: const Color(0xFF0F172A).withValues(alpha: 0.96),
      borderRadius: BorderRadius.circular(14),
      elevation: 10,
      child: Container(
        constraints: const BoxConstraints(maxHeight: 280),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selectedId != null
                ? const Color(0xFF06B6D4)
                : const Color(0xFF334155),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (selectedId != null)
                  TextButton(
                    onPressed: () => ctrl.selectElement(null),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      minimumSize: const Size(0, 22),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Global', style: TextStyle(fontSize: 10)),
                  ),
                TextButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: ctrl.exportJson()));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Studio values copied to clipboard'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF38BDF8),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: const Size(0, 24),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('Copy', style: TextStyle(fontSize: 11)),
                ),
                TextButton(
                  onPressed: selectedId != null
                      ? () => ctrl.resetElement(selectedId)
                      : ctrl.resetAll,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFF87171),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: const Size(0, 24),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(
                    selectedId != null ? 'Reset El' : 'Reset',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: ctrl.canUndo ? ctrl.undo : null,
                  icon: const Icon(Icons.undo_rounded, size: 14),
                  label: const Text('Undo', style: TextStyle(fontSize: 9)),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white70,
                    disabledForegroundColor: Colors.white24,
                    minimumSize: const Size(0, 24),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
                TextButton.icon(
                  onPressed: ctrl.canRedo ? ctrl.redo : null,
                  icon: const Icon(Icons.redo_rounded, size: 14),
                  label: const Text('Redo', style: TextStyle(fontSize: 9)),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white70,
                    disabledForegroundColor: Colors.white24,
                    minimumSize: const Size(0, 24),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
            if (selectedId != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  for (final (index, label) in [
                    (0, 'Move/Size'),
                    (1, 'Text'),
                    (2, 'Border'),
                    (3, 'Img/Anim'),
                  ]) ...[
                    if (index > 0) const SizedBox(width: 4),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _TabChip(
                          label: label,
                          active: _tabIndex == index,
                          onTap: () => setState(() => _tabIndex = index),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
            ],
            Flexible(
              child: SingleChildScrollView(
                child: selectedId == null
                    ? _buildGlobalSliders(ctrl)
                    : _buildElementInspector(ctrl, selectedId, ov),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildElementInspector(
    LayoutDebugController ctrl,
    String id,
    ElementOverride ov,
  ) {
    switch (_tabIndex) {
      case 1: // Text tab
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 30,
              child: TextField(
                controller: _textController,
                focusNode: _textFocusNode,
                onChanged: (val) => ctrl.updateElement(
                  id,
                  ov.copyWith(
                    textOverride: val.isEmpty ? null : val,
                    clearTextOverride: val.isEmpty,
                  ),
                ),
                style: const TextStyle(color: Colors.white, fontSize: 11),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Rename / Edit label text...',
                  hintStyle: const TextStyle(
                    color: Colors.white38,
                    fontSize: 10.5,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  filled: true,
                  fillColor: Colors.white10,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.white24),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  _textController.clear();
                  ctrl.updateElement(id, ov.copyWith(clearTextOverride: true));
                },
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white70,
                  minimumSize: const Size(0, 24),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Clear text override',
                  style: TextStyle(fontSize: 9),
                ),
              ),
            ),
            const SizedBox(height: 2),
            _SliderRow(
              label: 'Font Δ',
              valueText: '${ov.fontSizeDelta.toStringAsFixed(1)}dp',
              value: ov.fontSizeDelta,
              min: -6,
              max: 14,
              onChanged: (v) =>
                  ctrl.updateElement(id, ov.copyWith(fontSizeDelta: v)),
            ),
            Row(
              children: [
                const Text(
                  'Weight ',
                  style: TextStyle(color: Colors.white70, fontSize: 10),
                ),
                for (final entry in const [
                  (0, 'Reg'),
                  (1, 'Semi'),
                  (2, 'Bold'),
                  (3, 'Black'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: _TabChip(
                      label: entry.$2,
                      active: ov.fontWeightLevel == entry.$1,
                      onTap: () => ctrl.updateElement(
                        id,
                        ov.copyWith(fontWeightLevel: entry.$1),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            _ColorSwatchRow(
              label: 'Txt Clr',
              selected: ov.textColorValue,
              onSelect: (c) => ctrl.updateElement(
                id,
                c == null
                    ? ov.copyWith(clearTextColor: true)
                    : ov.copyWith(textColorValue: c),
              ),
            ),
          ],
        );
      case 2: // Border & BG tab
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SliderRow(
              label: 'Border',
              valueText: '${(ov.borderWidth ?? 1.2).toStringAsFixed(1)}dp',
              value: ov.borderWidth ?? 1.2,
              min: 0.0,
              max: 6.0,
              onChanged: (v) =>
                  ctrl.updateElement(id, ov.copyWith(borderWidth: v)),
            ),
            _SliderRow(
              label: 'Radius',
              valueText: '${(ov.borderRadius ?? 14.0).toStringAsFixed(0)}dp',
              value: ov.borderRadius ?? 14.0,
              min: 0.0,
              max: 36.0,
              onChanged: (v) =>
                  ctrl.updateElement(id, ov.copyWith(borderRadius: v)),
            ),
            _SliderRow(
              label: 'Opacity',
              valueText: ov.opacity.toStringAsFixed(2),
              value: ov.opacity,
              min: 0.1,
              max: 1.0,
              onChanged: (v) => ctrl.updateElement(id, ov.copyWith(opacity: v)),
            ),
            _ColorSwatchRow(
              label: 'Border',
              selected: ov.borderColorValue,
              onSelect: (c) => ctrl.updateElement(
                id,
                c == null
                    ? ov.copyWith(clearBorderColor: true)
                    : ov.copyWith(borderColorValue: c),
              ),
            ),
            const SizedBox(height: 4),
            _ColorSwatchRow(
              label: 'BG Tint',
              selected: ov.bgColorValue,
              onSelect: (c) => ctrl.updateElement(
                id,
                c == null
                    ? ov.copyWith(clearBgColor: true)
                    : ov.copyWith(bgColorValue: c),
              ),
            ),
          ],
        );
      case 3: // Image & Animation tab
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _ActionChip(
                  label: 'Upload PNG',
                  color: const Color(0xFF22C55E),
                  onTap: ctrl.pickAndUploadImage,
                ),
                _ActionChip(
                  label: 'Asset Pack',
                  color: const Color(0xFF38BDF8),
                  onTap: ctrl.toggleAssetsTray,
                ),
                _ActionChip(
                  label: ov.hidden ? 'Show Element' : 'Hide Element',
                  color: const Color(0xFFF59E0B),
                  onTap: () =>
                      ctrl.updateElement(id, ov.copyWith(hidden: !ov.hidden)),
                ),
                _ActionChip(
                  label: 'Remove Img',
                  color: const Color(0xFFF87171),
                  onTap: () => ctrl.removeImageFromElement(id),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final anim in DebugAnimType.values)
                  _TabChip(
                    label: anim.name,
                    active: ov.animType == anim,
                    onTap: () =>
                        ctrl.updateElement(id, ov.copyWith(animType: anim)),
                  ),
              ],
            ),
            _SliderRow(
              label: 'Anim Spd',
              valueText: '${ov.animSpeed.toStringAsFixed(2)}x',
              value: ov.animSpeed,
              min: 0.25,
              max: 3.0,
              onChanged: (v) =>
                  ctrl.updateElement(id, ov.copyWith(animSpeed: v)),
            ),
          ],
        );
      case 0: // Move / Size tab
      default:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SliderRow(
              label: 'Move X',
              valueText: '${ov.dx.toStringAsFixed(0)}dp',
              value: ov.dx,
              min: -80,
              max: 80,
              onChanged: (v) => ctrl.updateElement(id, ov.copyWith(dx: v)),
            ),
            _SliderRow(
              label: 'Move Y',
              valueText: '${ov.dy.toStringAsFixed(0)}dp',
              value: ov.dy,
              min: -80,
              max: 80,
              onChanged: (v) => ctrl.updateElement(id, ov.copyWith(dy: v)),
            ),
            _SliderRow(
              label: 'Scale',
              valueText: '${ov.scale.toStringAsFixed(2)}x',
              value: ov.scale,
              min: 0.5,
              max: 1.8,
              onChanged: (v) => ctrl.updateElement(id, ov.copyWith(scale: v)),
            ),
            _SliderRow(
              label: 'Width ×',
              valueText: '${ov.widthScale.toStringAsFixed(2)}x',
              value: ov.widthScale,
              min: 0.5,
              max: 1.8,
              onChanged: (v) =>
                  ctrl.updateElement(id, ov.copyWith(widthScale: v)),
            ),
            _SliderRow(
              label: 'Height ×',
              valueText: '${ov.heightScale.toStringAsFixed(2)}x',
              value: ov.heightScale,
              min: 0.5,
              max: 1.8,
              onChanged: (v) =>
                  ctrl.updateElement(id, ov.copyWith(heightScale: v)),
            ),
          ],
        );
    }
  }

  Widget _buildGlobalSliders(LayoutDebugController ctrl) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SliderRow(
          label: 'Font',
          valueText: '${ctrl.fontScale.toStringAsFixed(2)}x',
          value: ctrl.fontScale,
          min: 0.75,
          max: 1.40,
          onChanged: (v) => ctrl.update(fontScale: v),
        ),
        _SliderRow(
          label: 'Border',
          valueText: '${ctrl.borderWidthDelta.toStringAsFixed(1)}dp',
          value: ctrl.borderWidthDelta,
          min: -1.0,
          max: 3.0,
          onChanged: (v) => ctrl.update(borderWidthDelta: v),
        ),
        _SliderRow(
          label: 'Radius',
          valueText: '${ctrl.radiusDelta.toStringAsFixed(0)}dp',
          value: ctrl.radiusDelta,
          min: -8,
          max: 12,
          onChanged: (v) => ctrl.update(radiusDelta: v),
        ),
        _SliderRow(
          label: 'Strip H',
          valueText: '${ctrl.topStripHeightDelta.toStringAsFixed(0)}dp',
          value: ctrl.topStripHeightDelta,
          min: -10,
          max: 28,
          onChanged: (v) => ctrl.update(topStripHeightDelta: v),
        ),
        _SliderRow(
          label: 'Pay H',
          valueText: '${ctrl.paymentHeightDelta.toStringAsFixed(0)}dp',
          value: ctrl.paymentHeightDelta,
          min: -8,
          max: 20,
          onChanged: (v) => ctrl.update(paymentHeightDelta: v),
        ),
        _SliderRow(
          label: 'KPI H',
          valueText: '${ctrl.kpiHeightDelta.toStringAsFixed(0)}dp',
          value: ctrl.kpiHeightDelta,
          min: -12,
          max: 24,
          onChanged: (v) => ctrl.update(kpiHeightDelta: v),
        ),
        _SliderRow(
          label: 'Rail W',
          valueText: '${ctrl.railWidthDelta.toStringAsFixed(0)}dp',
          value: ctrl.railWidthDelta,
          min: -12,
          max: 24,
          onChanged: (v) => ctrl.update(railWidthDelta: v),
        ),
        _SliderRow(
          label: 'Gfx Size',
          valueText: '${ctrl.graphicScale.toStringAsFixed(2)}x',
          value: ctrl.graphicScale,
          min: 0.70,
          max: 1.60,
          onChanged: (v) => ctrl.update(graphicScale: v),
        ),
        _SliderRow(
          label: 'Gfx X',
          valueText: '${ctrl.graphicOffsetX.toStringAsFixed(0)}dp',
          value: ctrl.graphicOffsetX,
          min: -24,
          max: 24,
          onChanged: (v) => ctrl.update(graphicOffsetX: v),
        ),
        _SliderRow(
          label: 'Gfx Y',
          valueText: '${ctrl.graphicOffsetY.toStringAsFixed(0)}dp',
          value: ctrl.graphicOffsetY,
          min: -24,
          max: 24,
          onChanged: (v) => ctrl.update(graphicOffsetY: v),
        ),
        _SliderRow(
          label: 'Anim',
          valueText: '${ctrl.animSpeed.toStringAsFixed(2)}x',
          value: ctrl.animSpeed,
          min: 0.25,
          max: 3.00,
          onChanged: (v) => ctrl.update(animSpeed: v),
        ),
      ],
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF06B6D4) : Colors.white10,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.black : Colors.white70,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.20),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _ColorSwatchRow extends StatelessWidget {
  const _ColorSwatchRow({
    required this.label,
    required this.selected,
    required this.onSelect,
  });

  final String label;
  final int? selected;
  final ValueChanged<int?> onSelect;

  static const _swatches = <int>[
    0xFF0F172A,
    0xFFFFFFFF,
    0xFF10B981,
    0xFF3B82F6,
    0xFF8B5CF6,
    0xFFF59E0B,
    0xFFEF4444,
    0xFF06B6D4,
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 46,
          child: Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 10),
          ),
        ),
        InkWell(
          onTap: () => onSelect(null),
          child: Container(
            width: 18,
            height: 18,
            margin: const EdgeInsets.only(right: 4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected == null ? const Color(0xFF06B6D4) : Colors.grey,
                width: 1.5,
              ),
            ),
            child: const Icon(Icons.close, size: 11, color: Colors.white70),
          ),
        ),
        for (final val in _swatches)
          InkWell(
            onTap: () => onSelect(val),
            child: Container(
              width: 18,
              height: 18,
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                color: Color(val),
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected == val
                      ? const Color(0xFF22C55E)
                      : Colors.white30,
                  width: selected == val ? 2 : 1,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 22,
      child: Row(
        children: [
          SizedBox(
            width: 50,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 10),
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2,
                thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: 5.5,
                ),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 9),
              ),
              child: Slider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                activeColor: const Color(0xFF22C55E),
                inactiveColor: Colors.white24,
                onChanged: onChanged,
              ),
            ),
          ),
          SizedBox(
            width: 44,
            child: Text(
              valueText,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Color(0xFF38BDF8),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
