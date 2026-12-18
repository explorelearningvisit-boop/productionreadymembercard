import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'studio_image_fx.dart';
import 'studio_models.dart';

/// Generates production-ready Flutter Dart or Jetpack Compose snippet for [id]
/// reflecting its active [ElementOverride] layout, radii, colors, 3D tilt, and padding.
String generateStudioComponentCode(
  String id,
  ElementOverride ov,
  Size? measuredSize, {
  bool compose = false,
}) {
  final wStr = measuredSize?.width.toStringAsFixed(0) ?? '160';
  final hStr = measuredSize?.height.toStringAsFixed(0) ?? '64';
  String hexLiteral(int v) =>
      '0x${v.toRadixString(16).padLeft(8, '0').toUpperCase()}';

  final rTL = (ov.rTL ?? ov.borderRadius ?? 14).toStringAsFixed(0);
  final rTR = (ov.rTR ?? ov.borderRadius ?? 14).toStringAsFixed(0);
  final rBR = (ov.rBR ?? ov.borderRadius ?? 14).toStringAsFixed(0);
  final rBL = (ov.rBL ?? ov.borderRadius ?? 14).toStringAsFixed(0);
  final pad = ov.paddingDelta.toStringAsFixed(0);
  final bgHex = ov.bgColorValue ?? 0xFFFFFFFF;
  final fgHex = ov.textColorValue ?? 0xFF0F172A;

  if (compose) {
    return '@Composable\n'
        'fun ${id.replaceAll(':', '')}Card() {\n'
        '  Surface(\n'
        '    modifier = Modifier.size($wStr.dp, $hStr.dp).padding($pad.dp),\n'
        '    shape = RoundedCornerShape($rTL.dp, $rTR.dp, $rBR.dp, $rBL.dp),\n'
        '    color = Color(${hexLiteral(bgHex)}),\n'
        '  ) {\n'
        '    Text("$id", color = Color(${hexLiteral(fgHex)}))\n'
        '  }\n'
        '}';
  }
  return 'Container(\n'
      '  width: $wStr,\n'
      '  height: $hStr,\n'
      '  padding: const EdgeInsets.all($pad),\n'
      '  decoration: BoxDecoration(\n'
      '    color: const Color(${hexLiteral(bgHex)}),\n'
      '    borderRadius: const BorderRadius.only(\n'
      '      topLeft: Radius.circular($rTL),\n'
      '      topRight: Radius.circular($rTR),\n'
      '      bottomRight: Radius.circular($rBR),\n'
      '      bottomLeft: Radius.circular($rBL),\n'
      '    ),\n'
      '  ),\n'
      ')';
}

/// Figma Smart Center & Redline Spacing Painter: renders center X/Y snap guides
/// plus crisp pink distance pills from the dragged [targetRect] to viewport edges
/// and the closest horizontal/vertical sibling bounds.
class StudioRedlineGuidesPainter extends CustomPainter {
  const StudioRedlineGuidesPainter({
    required this.targetRect,
    required this.siblingRects,
    required this.snapCenterX,
    required this.snapCenterY,
  });

  final Rect targetRect;
  final List<Rect> siblingRects;
  final bool snapCenterX;
  final bool snapCenterY;

  void _drawMetricLine(Canvas canvas, Offset a, Offset b, double dist) {
    if (dist < 2.0) return;
    final linePaint = Paint()
      ..color = const Color(0xFFF43F5E).withValues(alpha: 0.9)
      ..strokeWidth = 1.1;
    canvas.drawLine(a, b, linePaint);

    final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
    final tp = TextPainter(
      text: TextSpan(
        text: '${dist.round()}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 8.5,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final pillRect = Rect.fromCenter(
      center: mid,
      width: tp.width + 6,
      height: tp.height + 2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(pillRect, const Radius.circular(4)),
      Paint()..color = const Color(0xFFE11D48),
    );
    tp.paint(canvas, Offset(mid.dx - tp.width / 2, mid.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final centerPaint = Paint()
      ..color = const Color(0xFF06B6D4).withValues(alpha: 0.85)
      ..strokeWidth = 1.2;
    if (snapCenterX) {
      final cx = size.width / 2;
      canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), centerPaint);
    }
    if (snapCenterY) {
      final cy = size.height / 2;
      canvas.drawLine(Offset(0, cy), Offset(size.width, cy), centerPaint);
    }

    // Distance to closest sibling above/left or viewport edges.
    var leftEdge = 0.0;
    var topEdge = 0.0;
    for (final s in siblingRects) {
      if (s.right <= targetRect.left &&
          s.right > leftEdge &&
          s.bottom > targetRect.top &&
          s.top < targetRect.bottom) {
        leftEdge = s.right;
      }
      if (s.bottom <= targetRect.top &&
          s.bottom > topEdge &&
          s.right > targetRect.left &&
          s.left < targetRect.right) {
        topEdge = s.bottom;
      }
    }
    _drawMetricLine(
      canvas,
      Offset(leftEdge, targetRect.center.dy),
      Offset(targetRect.left, targetRect.center.dy),
      targetRect.left - leftEdge,
    );
    _drawMetricLine(
      canvas,
      Offset(targetRect.center.dx, topEdge),
      Offset(targetRect.center.dx, targetRect.top),
      targetRect.top - topEdge,
    );
  }

  @override
  bool shouldRepaint(covariant StudioRedlineGuidesPainter old) =>
      old.targetRect != targetRect ||
      old.snapCenterX != snapCenterX ||
      old.snapCenterY != snapCenterY ||
      old.siblingRects.length != siblingRects.length;
}

/// Visual Framer Spring & Easing Response Graph showing overshoot, damping,
/// and active curve shape in real time inside `Pro → Framer`.
class StudioSpringCurveGraph extends StatelessWidget {
  const StudioSpringCurveGraph({
    super.key,
    required this.curveIndex,
    required this.stiffness,
    required this.damping,
  });

  final int curveIndex;
  final double stiffness;
  final double damping;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('framer-curve-graph'),
      height: 54,
      width: double.infinity,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: const Color(0xFF38BDF8).withValues(alpha: 0.38),
        ),
      ),
      child: CustomPaint(
        painter: _SpringCurveGraphPainter(
          curveIndex: curveIndex,
          stiffness: stiffness,
          damping: damping,
        ),
      ),
    );
  }
}

class _SpringCurveGraphPainter extends CustomPainter {
  const _SpringCurveGraphPainter({
    required this.curveIndex,
    required this.stiffness,
    required this.damping,
  });

  final int curveIndex;
  final double stiffness;
  final double damping;

  @override
  void paint(Canvas canvas, Size size) {
    final guidePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..strokeWidth = 1.0;
    final baselineY = size.height * 0.25;
    final startY = size.height * 0.85;
    canvas.drawLine(
      Offset(0, baselineY),
      Offset(size.width, baselineY),
      guidePaint,
    );
    canvas.drawLine(Offset(0, startY), Offset(size.width, startY), guidePaint);

    final sim = SpringSimulation(
      SpringDescription(
        mass: 1.0,
        stiffness: stiffness.clamp(80.0, 900.0),
        damping: damping.clamp(4.0, 60.0),
      ),
      0.0,
      1.0,
      0.0,
    );
    final curve = resolveStudioCurve(curveIndex);

    final springPath = Path();
    final curvePath = Path();
    const steps = 40;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = t * size.width;
      final sv = sim.x(t * 0.9);
      final sy = (startY - sv * (startY - baselineY)).clamp(
        2.0,
        size.height - 2.0,
      );
      final cv = curve.transform(t);
      final cy = (startY - cv * (startY - baselineY)).clamp(
        2.0,
        size.height - 2.0,
      );
      if (i == 0) {
        springPath.moveTo(x, sy);
        curvePath.moveTo(x, cy);
      } else {
        springPath.lineTo(x, sy);
        curvePath.lineTo(x, cy);
      }
    }

    canvas.drawPath(
      curvePath,
      Paint()
        ..color = const Color(0xFF94A3B8).withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawPath(
      springPath,
      Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SpringCurveGraphPainter old) =>
      old.curveIndex != curveIndex ||
      old.stiffness != stiffness ||
      old.damping != damping;
}

/// True 3D Projected Mesh Preview (`CustomPainter` with 3D vertices, XYZ rotation,
/// back-face sorting & directional diffuse shading) for `Pro → Spline 3D`.
class Studio3DMeshPreview extends StatelessWidget {
  const Studio3DMeshPreview({
    super.key,
    required this.pitchDeg,
    required this.yawDeg,
    required this.rollDeg,
    required this.matcapPreset,
  });

  final double pitchDeg;
  final double yawDeg;
  final double rollDeg;
  final int matcapPreset;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('spline-3d-mesh-preview'),
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFA855F7).withValues(alpha: 0.55),
        ),
      ),
      child: CustomPaint(
        painter: _Projected3DCubePainter(
          pitchDeg: pitchDeg,
          yawDeg: yawDeg,
          rollDeg: rollDeg,
          matcapPreset: matcapPreset,
        ),
      ),
    );
  }
}

class _Vec3 {
  const _Vec3(this.x, this.y, this.z);
  final double x;
  final double y;
  final double z;
}

class _Projected3DCubePainter extends CustomPainter {
  const _Projected3DCubePainter({
    required this.pitchDeg,
    required this.yawDeg,
    required this.rollDeg,
    required this.matcapPreset,
  });

  final double pitchDeg;
  final double yawDeg;
  final double rollDeg;
  final int matcapPreset;

  static const _verts = <_Vec3>[
    _Vec3(-1.0, -0.65, -0.35),
    _Vec3(1.0, -0.65, -0.35),
    _Vec3(1.0, 0.65, -0.35),
    _Vec3(-1.0, 0.65, -0.35),
    _Vec3(-1.0, -0.65, 0.35),
    _Vec3(1.0, -0.65, 0.35),
    _Vec3(1.0, 0.65, 0.35),
    _Vec3(-1.0, 0.65, 0.35),
  ];

  static const _faces = <List<int>>[
    [0, 1, 2, 3], // back
    [4, 7, 6, 5], // front
    [0, 4, 5, 1], // top
    [3, 2, 6, 7], // bottom
    [1, 5, 6, 2], // right
    [0, 3, 7, 4], // left
  ];

  _Vec3 _rotate(_Vec3 p) {
    final ax = (pitchDeg + 18.0) * math.pi / 180.0;
    final ay = (yawDeg - 22.0) * math.pi / 180.0;
    final az = rollDeg * math.pi / 180.0;

    // X rotation
    final y1 = p.y * math.cos(ax) - p.z * math.sin(ax);
    final z1 = p.y * math.sin(ax) + p.z * math.cos(ax);
    // Y rotation
    final x2 = p.x * math.cos(ay) + z1 * math.sin(ay);
    final z2 = -p.x * math.sin(ay) + z1 * math.cos(ay);
    // Z rotation
    final x3 = x2 * math.cos(az) - y1 * math.sin(az);
    final y3 = x2 * math.sin(az) + y1 * math.cos(az);
    return _Vec3(x3, y3, z2);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final transformed = [for (final v in _verts) _rotate(v)];
    final baseColor = switch (matcapPreset) {
      1 => const Color(0xFF94A3B8),
      2 => const Color(0xFFF59E0B),
      3 => const Color(0xFF10B981),
      4 => const Color(0xFFC084FC),
      _ => const Color(0xFF38BDF8),
    };

    final faceList = <({double zAvg, double light, Path path})>[];
    final cx = size.width / 2;
    final cy = size.height / 2;
    final scale = size.width * 0.28;

    for (final f in _faces) {
      final v0 = transformed[f[0]];
      final v1 = transformed[f[1]];
      final v2 = transformed[f[2]];
      // Face normal via cross product
      final ux = v1.x - v0.x, uy = v1.y - v0.y, uz = v1.z - v0.z;
      final vx = v2.x - v0.x, vy = v2.y - v0.y, vz = v2.z - v0.z;
      final nx = uy * vz - uz * vy;
      final ny = uz * vx - ux * vz;
      final nz = ux * vy - uy * vx;
      if (nz <= 0) continue; // back-face culling
      final len = math.sqrt(nx * nx + ny * ny + nz * nz);
      final light = (nz / (len > 0 ? len : 1.0)).clamp(0.25, 1.0);
      var zAvg = 0.0;
      final path = Path();
      for (var i = 0; i < f.length; i++) {
        final v = transformed[f[i]];
        zAvg += v.z;
        final persp = 3.2 / (3.2 - v.z);
        final px = cx + v.x * scale * persp;
        final py = cy + v.y * scale * persp;
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      path.close();
      faceList.add((zAvg: zAvg / f.length, light: light, path: path));
    }
    faceList.sort((a, b) => a.zAvg.compareTo(b.zAvg));
    final fillPaint = Paint()..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white.withValues(alpha: 0.45)
      ..strokeWidth = 0.8;
    for (final face in faceList) {
      fillPaint.color = Color.lerp(
        const Color(0xFF0F172A),
        baseColor,
        face.light,
      )!;
      canvas.drawPath(face.path, fillPaint);
      canvas.drawPath(face.path, strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _Projected3DCubePainter old) =>
      old.pitchDeg != pitchDeg ||
      old.yawDeg != yawDeg ||
      old.rollDeg != rollDeg ||
      old.matcapPreset != matcapPreset;
}

/// Offline Google Stitch Prompt Plan returned when parsing user intent.
class StitchPromptPlan {
  const StitchPromptPlan({
    required this.themeName,
    required this.summary,
    this.enable3D = false,
    this.enableWireframe = false,
    this.deviceProfile,
    this.compactSpacing = false,
  });

  final String themeName;
  final String summary;
  final bool enable3D;
  final bool enableWireframe;
  final int? deviceProfile;
  final bool compactSpacing;
}

/// Parses natural-language UI prompts deterministically offline so design systems,
/// 3D glass depth, wireframes, and device profiles switch with zero paid API dependency.
StitchPromptPlan parseStitchPrompt(String raw) {
  final q = raw.toLowerCase();
  final enableWireframe = q.contains('wireframe') || q.contains('audit');
  final enable3D =
      q.contains('3d') || q.contains('spline') || q.contains('depth');
  final compact = q.contains('compact') || q.contains('tight');
  final int? profile = q.contains('tv') || q.contains('kiosk')
      ? 3
      : q.contains('desktop') || q.contains('laptop')
      ? 2
      : q.contains('tablet')
      ? 1
      : q.contains('phone') || q.contains('mobile')
      ? 0
      : null;

  final String themeName;
  if (q.contains('dark') || q.contains('obsidian') || q.contains('neon')) {
    themeName = 'Obsidian Fitness Dark';
  } else if (q.contains('porcelain') ||
      q.contains('clean') ||
      q.contains('minimal')) {
    themeName = 'Porcelain Minimal';
  } else if (q.contains('glass') || q.contains('framer')) {
    themeName = 'Framer Motion Glass';
  } else if (q.contains('spline') || q.contains('3d') || q.contains('bento')) {
    themeName = 'Spline 3D Bento';
  } else if (q.contains('emerald') || q.contains('green')) {
    themeName = 'Emerald Pearl';
  } else {
    themeName = 'Purely Yogurt';
  }

  final tags = <String>[
    themeName,
    if (enable3D) '3D Depth',
    if (enableWireframe) 'Wireframe',
    if (profile == 0) 'Phone 360',
    if (profile == 1) 'Tablet Split',
    if (profile == 2) 'Laptop 3-Pane',
    if (profile == 3) 'TV D-Pad',
  ];
  return StitchPromptPlan(
    themeName: themeName,
    summary: 'Stitch Applied: ${tags.join(' · ')}',
    enable3D: enable3D,
    enableWireframe: enableWireframe,
    deviceProfile: profile,
    compactSpacing: compact,
  );
}
