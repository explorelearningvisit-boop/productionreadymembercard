import 'package:flutter/foundation.dart';

import '../../studio_controller.dart';
import '../memory/preference_memory_models.dart';
import '../memory/preference_memory_store.dart';

/// Exact 7-layer Reference Tracing & Reconstruction architecture (Part 5).
enum ReferenceLayerKind {
  originalReference,
  geometryGuide,
  layoutReconstruction,
  vectorShape,
  typography,
  materialGradient,
  finalDesign,
}

extension ReferenceLayerKindMeta on ReferenceLayerKind {
  int get orderNumber => index + 1;

  String get title => switch (this) {
    ReferenceLayerKind.originalReference => '1. Original Reference Layer',
    ReferenceLayerKind.geometryGuide => '2. Geometry Guide Layer',
    ReferenceLayerKind.layoutReconstruction => '3. Layout Reconstruction Layer',
    ReferenceLayerKind.vectorShape => '4. Vector Shape Layer',
    ReferenceLayerKind.typography => '5. Typography Layer',
    ReferenceLayerKind.materialGradient => '6. Material & Gradient Layer',
    ReferenceLayerKind.finalDesign => '7. Final Design Layer',
  };
}

class TraceLayerState {
  TraceLayerState({
    required this.kind,
    this.visible = true,
    this.locked = false,
    this.opacity = 1.0,
    List<String>? elementIds,
  }) : elementIds = elementIds ?? <String>[];

  final ReferenceLayerKind kind;
  bool visible;
  bool locked;
  double opacity;
  final List<String> elementIds;

  TraceLayerState copy() => TraceLayerState(
    kind: kind,
    visible: visible,
    locked: locked,
    opacity: opacity,
    elementIds: List<String>.from(elementIds),
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'order': kind.orderNumber,
    'kind': kind.name,
    'title': kind.title,
    'visible': visible,
    'locked': locked,
    'opacity': double.parse(opacity.toStringAsFixed(2)),
    'elementIds': elementIds,
  };
}

/// Manages 7 tracing/reconstruction layers, default 35% reference opacity,
/// aspect ratio lock, exact reference dimensions, alignment guides, undo/restore,
/// and the mandatory keep-until-approved lock.
class ReferenceLayerStack extends ChangeNotifier {
  ReferenceLayerStack._() {
    _initLayers();
  }
  static final ReferenceLayerStack instance = ReferenceLayerStack._();

  static const double defaultReferenceOpacity = 0.35;

  final Map<ReferenceLayerKind, TraceLayerState> _layers =
      <ReferenceLayerKind, TraceLayerState>{};
  final List<Map<ReferenceLayerKind, TraceLayerState>> _undoStack =
      <Map<ReferenceLayerKind, TraceLayerState>>[];

  String? _refImagePath;
  double _refWidth = 360.0;
  double _refHeight = 760.0;
  bool _aspectRatioLocked = true;
  bool _alignmentGuidesVisible = true;
  bool _gridOverlayVisible = true;
  bool _differenceCompareActive = false;
  bool _verificationPassed = false;
  bool _approvedByOwner = false;
  Map<String, dynamic>? _lastVerificationReport;

  void _initLayers() {
    _layers.clear();
    for (final k in ReferenceLayerKind.values) {
      _layers[k] = TraceLayerState(
        kind: k,
        visible: true,
        locked: k == ReferenceLayerKind.originalReference,
        opacity: k == ReferenceLayerKind.originalReference
            ? defaultReferenceOpacity
            : 1.0,
      );
    }
  }

  String? get refImagePath => _refImagePath;
  double get refWidth => _refWidth;
  double get refHeight => _refHeight;
  double get aspectRatio => _refHeight <= 0 ? 1.0 : _refWidth / _refHeight;
  bool get aspectRatioLocked => _aspectRatioLocked;
  bool get alignmentGuidesVisible => _alignmentGuidesVisible;
  bool get gridOverlayVisible => _gridOverlayVisible;
  bool get differenceCompareActive => _differenceCompareActive;
  bool get verificationPassed => _verificationPassed;
  bool get approvedByOwner => _approvedByOwner;
  Map<String, dynamic>? get lastVerificationReport => _lastVerificationReport;

  List<TraceLayerState> get layers => [
    for (final k in ReferenceLayerKind.values) _layers[k]!,
  ];

  TraceLayerState layer(ReferenceLayerKind kind) => _layers[kind]!;

  void resetForTest() {
    _undoStack.clear();
    _refImagePath = null;
    _refWidth = 360.0;
    _refHeight = 760.0;
    _aspectRatioLocked = true;
    _alignmentGuidesVisible = true;
    _gridOverlayVisible = true;
    _differenceCompareActive = false;
    _verificationPassed = false;
    _approvedByOwner = false;
    _lastVerificationReport = null;
    _initLayers();
    notifyListeners();
  }

  void _pushUndo() {
    _undoStack.add({
      for (final entry in _layers.entries) entry.key: entry.value.copy(),
    });
    if (_undoStack.length > 20) _undoStack.removeAt(0);
  }

  bool undoLayerState() {
    if (_undoStack.isEmpty) return false;
    final prev = _undoStack.removeLast();
    _layers
      ..clear()
      ..addAll(prev);
    notifyListeners();
    return true;
  }

  /// Attaches an authorized reference image at locked 35% default opacity.
  void attachReference(
    String path, {
    double width = 360.0,
    double height = 760.0,
    LayoutDebugController? ctrl,
  }) {
    _pushUndo();
    _refImagePath = path.trim();
    _refWidth = width.clamp(64.0, 4096.0);
    _refHeight = height.clamp(64.0, 4096.0);
    _aspectRatioLocked = true;
    _verificationPassed = false;
    _approvedByOwner = false;
    _layers[ReferenceLayerKind.originalReference]!
      ..visible = true
      ..locked = true
      ..opacity = defaultReferenceOpacity;
    if (ctrl != null) {
      ctrl.setTraceRefImage(_refImagePath);
      ctrl.setTraceRefOpacity(defaultReferenceOpacity);
      ctrl.setTraceRefVisible(true);
    }
    notifyListeners();
  }

  void replaceReference(
    String newPath, {
    double? width,
    double? height,
    LayoutDebugController? ctrl,
  }) {
    attachReference(
      newPath,
      width: width ?? _refWidth,
      height: height ?? _refHeight,
      ctrl: ctrl,
    );
  }

  void setAspectRatioLocked(bool locked) {
    _aspectRatioLocked = locked;
    notifyListeners();
  }

  void resizeReference({double? newWidth, double? newHeight}) {
    _pushUndo();
    final ratio = aspectRatio;
    if (newWidth != null && newWidth > 32) {
      _refWidth = newWidth;
      if (_aspectRatioLocked && ratio > 0.01) {
        _refHeight = _refWidth / ratio;
      }
    } else if (newHeight != null && newHeight > 32) {
      _refHeight = newHeight;
      if (_aspectRatioLocked && ratio > 0.01) {
        _refWidth = _refHeight * ratio;
      }
    }
    notifyListeners();
  }

  void setLayerOpacity(
    ReferenceLayerKind kind,
    double opacity, {
    LayoutDebugController? ctrl,
  }) {
    _pushUndo();
    final clamped = opacity.clamp(0.05, 1.0);
    _layers[kind]!.opacity = clamped;
    if (kind == ReferenceLayerKind.originalReference && ctrl != null) {
      ctrl.setTraceRefOpacity(clamped.clamp(0.05, 0.95));
    }
    notifyListeners();
  }

  void setLayerVisible(
    ReferenceLayerKind kind,
    bool visible, {
    LayoutDebugController? ctrl,
  }) {
    _pushUndo();
    _layers[kind]!.visible = visible;
    if (kind == ReferenceLayerKind.originalReference && ctrl != null) {
      ctrl.setTraceRefVisible(visible);
    }
    notifyListeners();
  }

  void setLayerLocked(ReferenceLayerKind kind, bool locked) {
    _pushUndo();
    _layers[kind]!.locked = locked;
    notifyListeners();
  }

  void setOverlayToggles({
    bool? alignmentGuides,
    bool? gridOverlay,
    bool? differenceCompare,
  }) {
    if (alignmentGuides != null) _alignmentGuidesVisible = alignmentGuides;
    if (gridOverlay != null) _gridOverlayVisible = gridOverlay;
    if (differenceCompare != null) _differenceCompareActive = differenceCompare;
    notifyListeners();
  }

  void registerLayerElement(ReferenceLayerKind kind, String id) {
    final list = _layers[kind]!.elementIds;
    if (!list.contains(id)) {
      list.add(id);
      notifyListeners();
    }
  }

  void setVerificationReport(Map<String, dynamic> report) {
    _lastVerificationReport = report;
    _verificationPassed = report['passed'] == true;
    notifyListeners();
  }

  /// Owner explicit approval unlocks the reference layer and persists reusable memory.
  ({bool ok, String reason}) approveReconstruction({String? skillName}) {
    if (!_verificationPassed) {
      return (
        ok: false,
        reason: 'Cannot approve until structural/geometry verification passes',
      );
    }
    _approvedByOwner = true;
    _layers[ReferenceLayerKind.originalReference]!.locked = false;
    PreferenceMemoryStore.instance.recordPreference(
      category: DesignPreferenceCategory.successfulImpl,
      prefKey: skillName ?? 'reference_reconstruction',
      valueSummary:
          'Approved 7-layer reconstruction (${_refWidth.round()}x${_refHeight.round()})',
      evidenceRef: _refImagePath ?? 'studio_reference',
      source: 'reference_reconstruct',
      confidence: 0.94,
      approved: true,
    );
    notifyListeners();
    return (ok: true, reason: 'Reconstruction approved; reference unlocked');
  }

  /// Refuses deletion of original reference until verification + approval pass.
  ({bool ok, String reason}) removeOriginalReference({
    LayoutDebugController? ctrl,
  }) {
    if (!_approvedByOwner || !_verificationPassed) {
      return (
        ok: false,
        reason:
            'Keep original reference until reconstruction verifies and owner approves',
      );
    }
    _pushUndo();
    _refImagePath = null;
    _layers[ReferenceLayerKind.originalReference]!
      ..visible = false
      ..elementIds.clear();
    ctrl?.clearTraceRef();
    notifyListeners();
    return (ok: true, reason: 'Original reference removed cleanly');
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'refImagePath': _refImagePath,
    'refWidth': _refWidth,
    'refHeight': _refHeight,
    'aspectRatioLocked': _aspectRatioLocked,
    'alignmentGuidesVisible': _alignmentGuidesVisible,
    'gridOverlayVisible': _gridOverlayVisible,
    'differenceCompareActive': _differenceCompareActive,
    'verificationPassed': _verificationPassed,
    'approvedByOwner': _approvedByOwner,
    'layers': layers.map((l) => l.toJson()).toList(growable: false),
    if (_lastVerificationReport != null)
      'verificationReport': _lastVerificationReport,
  };
}
