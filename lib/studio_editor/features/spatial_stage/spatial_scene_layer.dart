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
    if (enabled) {
      if (_nodes.isEmpty) {
        populateSemanticHierarchy();
      }
      if (_cameraYaw == 0.0 && _cameraPitch == 0.0) {
        _cameraYaw = 0.06;
        _cameraPitch = -0.04;
      }
    } else {
      _cameraYaw = 0.0;
      _cameraPitch = 0.0;
      _cameraZoom = 1.0;
    }
    notifyListeners();
  }

  /// Populates default Z-elevation depth layers so containers, KPI tiles, and
  /// 3D cutout art separate visibly on the 2.5D axis while keeping 2D editing intact.
  void populateSemanticHierarchy([Iterable<String> extraIds = const []]) {
    const defaults = <String, ({double z, String group})>{
      'PassFrame': (z: 8.0, group: 'shell'),
      'CheckIn': (z: 14.0, group: 'routine'),
      'Freeze': (z: 14.0, group: 'routine'),
      'Profile': (z: 18.0, group: 'identity'),
      'Payment': (z: 18.0, group: 'commerce'),
      'Membership': (z: 20.0, group: 'progress'),
      'Attend': (z: 24.0, group: 'kpi'),
      'Workout': (z: 24.0, group: 'kpi'),
      'PayKPI': (z: 24.0, group: 'kpi'),
      'Body': (z: 24.0, group: 'kpi'),
      'Attend:Art': (z: 40.0, group: 'art_3d'),
      'Workout:Art': (z: 40.0, group: 'art_3d'),
      'PayKPI:Art': (z: 40.0, group: 'art_3d'),
      'Hero:Art': (z: 42.0, group: 'art_3d'),
    };
    for (final entry in defaults.entries) {
      final n = _nodes.putIfAbsent(
        entry.key,
        () => SpatialLayerNode(id: entry.key),
      );
      if (n.zDepth == 0.0) {
        n.zDepth = entry.value.z;
        n.groupId = entry.value.group;
      }
    }
    for (final id in extraIds) {
      if (_nodes.containsKey(id)) continue;
      final isArt = id.contains(':Art') || id.contains('Art');
      _nodes[id] = SpatialLayerNode(
        id: id,
        zDepth: isArt ? 38.0 : 16.0,
        groupId: isArt ? 'art_3d' : 'layer',
      );
    }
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

  void focusObject(String? id, {Rect? bounds, Size? viewport}) {
    _focusedId = id;
    if (id != null && bounds != null && viewport != null && !viewport.isEmpty) {
      final nx = ((bounds.center.dx / viewport.width) - 0.5).clamp(-0.5, 0.5);
      final ny = ((bounds.center.dy / viewport.height) - 0.5).clamp(-0.5, 0.5);
      _cameraYaw = (-nx * 0.14).clamp(-0.22, 0.22);
      _cameraPitch = (ny * 0.12).clamp(-0.18, 0.18);
    }
    notifyListeners();
  }

  /// GPU-friendly Flutter [Matrix4] transform honoring `reducedMotion`.
  Matrix4 buildMatrixFor(String id, {bool reducedMotion = false}) {
    if (!_spatialMode || reducedMotion) return Matrix4.identity();
    final n = _nodes[id];
    final z = n?.zDepth ?? 0.0;
    final sc = (n?.scale ?? 1.0) * (1.0 + z * 0.0008).clamp(0.92, 1.12);
    final m = Matrix4.identity()
      ..setEntry(3, 2, 0.0011)
      ..rotateX(_cameraPitch + (n?.tiltX ?? 0.0))
      ..rotateY(_cameraYaw + (n?.tiltY ?? 0.0))
      ..translateByDouble(0.0, 0.0, z, 1.0)
      ..scaleByDouble(sc, sc, 1.0, 1.0);
    return m;
  }

  /// Per-element parallax depth transform keeping outer hit boxes accurate.
  Matrix4 buildElementParallax(String id, {bool reducedMotion = false}) {
    if (!_spatialMode || reducedMotion) return Matrix4.identity();
    final n = _nodes[id];
    final z = n?.zDepth ?? 0.0;
    if (z.abs() < 0.5 && (_focusedId != id)) return Matrix4.identity();
    final lift = (_focusedId == id ? 14.0 : 0.0) + z;
    final dx = _cameraYaw * lift * 0.55;
    final dy = -_cameraPitch * lift * 0.55;
    final sc = (1.0 + lift * 0.0006).clamp(0.96, 1.06);
    return Matrix4.identity()
      ..translateByDouble(dx, dy, 0.0, 1.0)
      ..scaleByDouble(sc, sc, 1.0, 1.0);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'spatialMode': _spatialMode,
    'cameraYaw': double.parse(_cameraYaw.toStringAsFixed(3)),
    'cameraPitch': double.parse(_cameraPitch.toStringAsFixed(3)),
    'cameraZoom': double.parse(_cameraZoom.toStringAsFixed(2)),
    'focusedId': _focusedId,
    'nodes': _nodes.values.map((n) => n.toJson()).toList(growable: false),
  };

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
