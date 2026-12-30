import 'package:flutter/material.dart';

/// Spatial Z-depth metadata & grouping record for a canvas element (Part 5).
class SpatialLayerNode {
  SpatialLayerNode({
    required this.id,
    this.zDepth = 0.0, // -40..+80dp virtual elevation
    this.tiltX = 0.0,
    this.tiltY = 0.0,
    this.scale = 1.0,
    this.groupId = 'root',
  });

  final String id;
  double zDepth;
  double tiltX;
  double tiltY;
  double scale;
  String groupId;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'zDepth': zDepth,
    'tiltX': tiltX,
    'tiltY': tiltY,
    'scale': scale,
    'groupId': groupId,
  };
}

/// Optional **2.5D Spatial Scene Controller** preserving conventional 2D editing
/// while giving AI agents and owners real X/Y/Z camera & layer depth controls.
class SpatialSceneController extends ChangeNotifier {
  SpatialSceneController._();
  static final SpatialSceneController instance = SpatialSceneController._();

  bool _spatialMode = false;
  double _cameraYaw = 0.0;
  double _cameraPitch = 0.0;
  double _cameraZoom = 1.0;
  String? _focusedId;
  final Map<String, SpatialLayerNode> _nodes = <String, SpatialLayerNode>{};

  bool get spatialMode => _spatialMode;
  double get cameraYaw => _cameraYaw;
  double get cameraPitch => _cameraPitch;
  double get cameraZoom => _cameraZoom;
  String? get focusedId => _focusedId;
  List<SpatialLayerNode> get nodes => _nodes.values.toList(growable: false);

  void setSpatialMode(bool enabled) {
    if (_spatialMode == enabled) return;
    _spatialMode = enabled;
    if (!enabled) {
      _cameraYaw = 0.0;
      _cameraPitch = 0.0;
      _cameraZoom = 1.0;
    }
    notifyListeners();
  }

  void setCamera({double? yaw, double? pitch, double? zoom}) {
    if (yaw != null) _cameraYaw = yaw.clamp(-0.35, 0.35);
    if (pitch != null) _cameraPitch = pitch.clamp(-0.28, 0.28);
    if (zoom != null) _cameraZoom = zoom.clamp(0.55, 1.85);
    notifyListeners();
  }

  SpatialLayerNode nodeFor(String id) =>
      _nodes.putIfAbsent(id, () => SpatialLayerNode(id: id));

  void setLayerDepth(String id, double zDepth, {String? groupId}) {
    final n = nodeFor(id);
    n.zDepth = zDepth.clamp(-40.0, 80.0);
    if (groupId != null) n.groupId = groupId;
    notifyListeners();
  }

  void focusObject(String? id) {
    _focusedId = id;
    notifyListeners();
  }

  /// GPU-friendly Flutter [Matrix4] transform honoring `reducedMotion`.
  Matrix4 buildMatrixFor(String id, {bool reducedMotion = false}) {
    if (!_spatialMode || reducedMotion) return Matrix4.identity();
    final n = _nodes[id];
    final z = n?.zDepth ?? 0.0;
    final sc = n?.scale ?? 1.0;
    final m = Matrix4.identity()
      ..setEntry(3, 2, 0.0011)
      ..rotateX(_cameraPitch + (n?.tiltX ?? 0.0))
      ..rotateY(_cameraYaw + (n?.tiltY ?? 0.0))
      ..translateByDouble(0.0, 0.0, z, 1.0)
      ..scaleByDouble(sc, sc, 1.0, 1.0);
    return m;
  }

  void reset() {
    _spatialMode = false;
    _cameraYaw = 0.0;
    _cameraPitch = 0.0;
    _cameraZoom = 1.0;
    _focusedId = null;
    _nodes.clear();
    notifyListeners();
  }
}
