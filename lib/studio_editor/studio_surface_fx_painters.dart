import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Human-readable labels for the 10 surface pattern overlay presets
/// (index `0` = `'None'`, indices `1..10` = active surface textures).
const List<String> kSurfacePattern10Names = <String>[
  'None',
  'Fluted Glass',
  'Hex Neon',
  'Voronoi Web',
  'Water Drops',
  'Ice Cubes',
  'Confetti',
  'Stepped Bars',
  'Satin Wave',
  'Frost Grain',
  'Plush Bezel',
];

/// Full catalog of all 14 surface pattern overlay presets plus `'None'`
/// (indices `0..14`, extending [kSurfacePattern10Names] with `11..14`).
const List<String> kSurfacePatternAllNames = <String>[
  ...kSurfacePattern10Names,
  'Marble Veins',
  'Crumpled Paper',
  'Pulse Rings',
  'Split Stripes',
];

/// Exact 18 section divider names matching Image #33 (1-based IDs `1..18`,
/// mapped via `kSectionDivider18Names[dividerIndex - 1]`).
const List<String> kSectionDivider18Names = <String>[
  'Waves',
  'Fan Opacity',
  'Triangle',
  'Tilt Opacity',
  'Drops',
  'Curve',
  'Waves Brush',
  'Pyramids',
  'Tilt',
  'Split',
  'Triangle Asym',
  'Waves Pattern',
  'Book',
  'Clouds',
  'Zigzag',
  'Mountains',
  'Curve Asym',
  'Split Inverted',
];

/// Deterministic fast 2D hash returning `[0.0, 1.0)`.
double _hash01(int x, int y, int salt) {
  int n = x * 374761393 + y * 668265263 + salt * 1442695041;
  n = (n ^ (n >> 13)) * 1274126177;
  n = n ^ (n >> 16);
  return (n & 0x7fffffff) / 2147483647.0;
}

/// Deterministic fast 1D hash returning `[0.0, 1.0)`.
double _hash1d01(int i, int salt) {
  int n = i * 747796405 + salt * 2891336453;
  n = ((n >> ((n >> 28) + 4)) ^ n) * 277803737;
  n = (n >> 22) ^ n;
  return (n & 0x7fffffff) / 2147483647.0;
}

/// High-craft procedural surface texture & glass overlay painter supporting
/// 14 distinct surface finishes (`patternType` `1..14`, `0` = none).
class StudioPatternOverlayPainter extends CustomPainter {
  const StudioPatternOverlayPainter({
    this.patternType = 0,
    this.patternScale = 1.0,
    this.intensity = 0.75,
    this.accentColor,
    this.tintTop,
    this.tintBot,
    this.borderRadius,
  });

  /// Pattern index `0..14` corresponding to [kSurfacePatternAllNames]
  /// (`0..10` match [kSurfacePattern10Names]).
  final int patternType;

  /// Controls stripe, cell, droplet, or grain spacing & scale (`0.4..2.5`).
  final double patternScale;

  /// Overall pattern opacity/strength (`0.0..1.0`).
  final double intensity;

  /// Optional primary neon/surface accent tint.
  final Color? accentColor;

  /// Optional top refraction/gradient tint.
  final Color? tintTop;

  /// Optional bottom refraction/gradient tint.
  final Color? tintBot;

  /// Optional clip radius so patterns stay cleanly inside rounded surfaces.
  final BorderRadius? borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty ||
        !size.width.isFinite ||
        !size.height.isFinite ||
        size.width <= 0.5 ||
        size.height <= 0.5) {
      return;
    }

    final int type = patternType.clamp(0, 14);
    final double rawInt = intensity.isNaN ? 0.0 : intensity;
    final double effIntensity = rawInt.clamp(0.0, 1.0);
    if (type == 0 || effIntensity <= 0.001) return;

    final double rawScale = patternScale.isNaN ? 1.0 : patternScale;
    final double effScale = rawScale.clamp(0.4, 2.5);
    final Color accent = accentColor ?? const Color(0xFF00E5FF);
    final Color topTint = tintTop ?? accent;
    final Color botTint = tintBot ?? accent;
    final Rect bounds = Offset.zero & size;

    canvas.save();
    if (borderRadius != null) {
      canvas.clipRRect(borderRadius!.toRRect(bounds));
    } else {
      canvas.clipRect(bounds);
    }

    switch (type) {
      case 1:
        _paintFlutedGlass(
          canvas,
          size,
          bounds,
          effScale,
          effIntensity,
          accent,
          topTint,
          botTint,
        );
      case 2:
        _paintHexNeon(
          canvas,
          size,
          effScale,
          effIntensity,
          accent,
          topTint,
          botTint,
        );
      case 3:
        _paintVoronoiWeb(
          canvas,
          size,
          effScale,
          effIntensity,
          accent,
          topTint,
          botTint,
        );
      case 4:
        _paintWaterDroplets(
          canvas,
          size,
          effScale,
          effIntensity,
          accent,
          topTint,
        );
      case 5:
        _paintIceCubes(
          canvas,
          size,
          effScale,
          effIntensity,
          accent,
          topTint,
          botTint,
        );
      case 6:
        _paintConfettiSparks(canvas, size, effScale, effIntensity, accent);
      case 7:
        _paintSteppedBars(
          canvas,
          size,
          effScale,
          effIntensity,
          accent,
          topTint,
          botTint,
        );
      case 8:
        _paintSatinWave(
          canvas,
          size,
          bounds,
          effScale,
          effIntensity,
          accent,
          topTint,
        );
      case 9:
        _paintFrostGrain(canvas, size, effScale, effIntensity, topTint);
      case 10:
        _paintPlushBezel(
          canvas,
          size,
          bounds,
          effScale,
          effIntensity,
          accent,
          topTint,
          botTint,
        );
      case 11:
        _paintMarbleVeins(
          canvas,
          size,
          bounds,
          effScale,
          effIntensity,
          accent,
          topTint,
          botTint,
        );
      case 12:
        _paintCrumpledPaper(
          canvas,
          size,
          bounds,
          effScale,
          effIntensity,
          accent,
          topTint,
          botTint,
        );
      case 13:
        _paintPulseRings(
          canvas,
          size,
          bounds,
          effScale,
          effIntensity,
          accent,
          topTint,
          botTint,
        );
      case 14:
        _paintSplitStripes(
          canvas,
          size,
          bounds,
          effScale,
          effIntensity,
          accent,
          topTint,
          botTint,
        );
    }

    canvas.restore();
  }

  void _paintFlutedGlass(
    Canvas canvas,
    Size size,
    Rect bounds,
    double scale,
    double alpha,
    Color accent,
    Color topTint,
    Color botTint,
  ) {
    final double barW = (14.0 * scale).clamp(6.0, 36.0);

    // Repeating horizontal glass refraction profile rendered in a single pass.
    final Paint reedPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(barW, 0),
        <Color>[
          Colors.white.withValues(alpha: 0.34 * alpha),
          topTint.withValues(alpha: 0.14 * alpha),
          Colors.white.withValues(alpha: 0.03 * alpha),
          botTint.withValues(alpha: 0.08 * alpha),
          Colors.black.withValues(alpha: 0.16 * alpha),
          Colors.black.withValues(alpha: 0.28 * alpha),
          Colors.white.withValues(alpha: 0.20 * alpha),
        ],
        <double>[0.0, 0.12, 0.45, 0.72, 0.88, 0.96, 1.0],
        TileMode.repeated,
      );
    canvas.drawRect(bounds, reedPaint);

    // Crisp vertical specular left-edge highlights + seam hairlines.
    final Path specPath = Path();
    final Path seamPath = Path();
    for (double x = 0.0; x < size.width + barW; x += barW) {
      specPath
        ..moveTo(x + 0.65, 0)
        ..lineTo(x + 0.65, size.height);
      seamPath
        ..moveTo(x + barW - 0.5, 0)
        ..lineTo(x + barW - 0.5, size.height);
    }

    canvas.drawPath(
      specPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = Colors.white.withValues(alpha: 0.28 * alpha),
    );
    canvas.drawPath(
      seamPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.black.withValues(alpha: 0.22 * alpha),
    );

    // Subtle vertical light falloff to simulate overhead room reflection.
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Colors.white.withValues(alpha: 0.12 * alpha),
            Colors.transparent,
            accent.withValues(alpha: 0.08 * alpha),
          ],
          stops: const <double>[0.0, 0.45, 1.0],
        ).createShader(bounds),
    );
  }

  void _paintHexNeon(
    Canvas canvas,
    Size size,
    double scale,
    double alpha,
    Color accent,
    Color topTint,
    Color botTint,
  ) {
    final double hexR = (18.0 * scale).clamp(9.0, 44.0);
    final double dx = math.sqrt(3.0) * hexR;
    final double dy = 1.5 * hexR;

    final int cols = (size.width / dx).ceil() + 3;
    final int rows = (size.height / dy).ceil() + 3;

    final Path gridPath = Path();
    final Path topLeftBevel = Path();
    final Path botRightBevel = Path();

    final double innerR = (hexR - 2.2).clamp(4.0, hexR);
    final List<Offset> outerPts = List<Offset>.filled(6, Offset.zero);
    final List<Offset> innerPts = List<Offset>.filled(6, Offset.zero);

    for (int r = -1; r < rows; r++) {
      final double cy = r * dy;
      final double xOffset = r.isOdd ? dx * 0.5 : 0.0;
      for (int c = -1; c < cols; c++) {
        final double cx = c * dx + xOffset;
        for (int k = 0; k < 6; k++) {
          final double ang = (math.pi / 3.0) * k - (math.pi / 6.0);
          final double cosA = math.cos(ang);
          final double sinA = math.sin(ang);
          outerPts[k] = Offset(cx + hexR * cosA, cy + hexR * sinA);
          innerPts[k] = Offset(cx + innerR * cosA, cy + innerR * sinA);
        }

        gridPath
          ..moveTo(outerPts[0].dx, outerPts[0].dy)
          ..lineTo(outerPts[1].dx, outerPts[1].dy)
          ..lineTo(outerPts[2].dx, outerPts[2].dy)
          ..lineTo(outerPts[3].dx, outerPts[3].dy)
          ..lineTo(outerPts[4].dx, outerPts[4].dy)
          ..lineTo(outerPts[5].dx, outerPts[5].dy)
          ..close();

        // Pointy-top vertices: 3 (bottom-left), 4 (top-left), 5 (top), 0 (top-right).
        topLeftBevel
          ..moveTo(innerPts[3].dx, innerPts[3].dy)
          ..lineTo(innerPts[4].dx, innerPts[4].dy)
          ..lineTo(innerPts[5].dx, innerPts[5].dy)
          ..lineTo(innerPts[0].dx, innerPts[0].dy);

        // Opposite 3 edges: 0 -> 1 -> 2 -> 3.
        botRightBevel
          ..moveTo(innerPts[0].dx, innerPts[0].dy)
          ..lineTo(innerPts[1].dx, innerPts[1].dy)
          ..lineTo(innerPts[2].dx, innerPts[2].dy)
          ..lineTo(innerPts[3].dx, innerPts[3].dy);
      }
    }

    // Subtle 3D raised hex tile top-to-bottom sheen.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            topTint.withValues(alpha: 0.10 * alpha),
            botTint.withValues(alpha: 0.04 * alpha),
            Colors.black.withValues(alpha: 0.14 * alpha),
          ],
        ).createShader(Offset.zero & size),
    );

    // Outer neon glow seam.
    canvas.drawPath(
      gridPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (2.6 * scale).clamp(1.6, 4.5)
        ..strokeJoin = StrokeJoin.round
        ..color = accent.withValues(alpha: 0.36 * alpha)
        ..maskFilter = ui.MaskFilter.blur(
          ui.BlurStyle.normal,
          (2.8 * scale).clamp(1.5, 5.0),
        ),
    );

    // Crisp neon core seam.
    canvas.drawPath(
      gridPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..strokeJoin = StrokeJoin.round
        ..color = accent.withValues(alpha: 0.68 * alpha),
    );

    // Raised 3D top-left highlight bevel + bottom-right shadow bevel.
    canvas.drawPath(
      topLeftBevel,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white.withValues(alpha: 0.28 * alpha),
    );
    canvas.drawPath(
      botRightBevel,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.black.withValues(alpha: 0.34 * alpha),
    );
  }

  void _paintVoronoiWeb(
    Canvas canvas,
    Size size,
    double scale,
    double alpha,
    Color accent,
    Color topTint,
    Color botTint,
  ) {
    final double cellStep = (26.0 * scale).clamp(14.0, 56.0);
    final int cols = (size.width / cellStep).ceil() + 2;
    final int rows = (size.height / cellStep).ceil() + 2;

    // Precompute deterministic jittered seed points.
    final int gridW = cols + 2;
    final int gridH = rows + 2;
    final List<Offset> seeds = List<Offset>.filled(gridW * gridH, Offset.zero);
    for (int gy = 0; gy < gridH; gy++) {
      for (int gx = 0; gx < gridW; gx++) {
        final int ix = gx - 1;
        final int iy = gy - 1;
        final double jx = 0.18 + 0.64 * _hash01(ix, iy, 11);
        final double jy = 0.18 + 0.64 * _hash01(ix, iy, 23);
        seeds[gy * gridW + gx] = Offset(
          (ix + jx) * cellStep,
          (iy + jy) * cellStep,
        );
      }
    }

    final Path allStruts = Path();
    const double insetRatio = 0.11;
    final double strutWidth = (3.4 * scale).clamp(2.0, 7.2);

    for (int gy = 1; gy < gridH - 1; gy++) {
      for (int gx = 1; gx < gridW - 1; gx++) {
        final Offset p = seeds[gy * gridW + gx];
        if (p.dx < -cellStep ||
            p.dy < -cellStep ||
            p.dx > size.width + cellStep ||
            p.dy > size.height + cellStep) {
          continue;
        }

        // Start with bounding square around p and clip against 5x5 neighbors.
        List<Offset> poly = <Offset>[
          Offset(p.dx - cellStep * 1.4, p.dy - cellStep * 1.4),
          Offset(p.dx + cellStep * 1.4, p.dy - cellStep * 1.4),
          Offset(p.dx + cellStep * 1.4, p.dy + cellStep * 1.4),
          Offset(p.dx - cellStep * 1.4, p.dy + cellStep * 1.4),
        ];

        for (int ny = -1; ny <= 1; ny++) {
          for (int nx = -1; nx <= 1; nx++) {
            if (nx == 0 && ny == 0) continue;
            final Offset q = seeds[(gy + ny) * gridW + (gx + nx)];
            poly = _clipHalfPlane(poly, p, q);
            if (poly.length < 3) break;
          }
          if (poly.length < 3) break;
        }
        if (poly.length < 3) continue;

        // Compute centroid and build smooth organic rounded cell path.
        double cx = 0.0;
        double cy = 0.0;
        for (final Offset v in poly) {
          cx += v.dx;
          cy += v.dy;
        }
        cx /= poly.length;
        cy /= poly.length;
        final Offset centroid = Offset(cx, cy);

        final List<Offset> insetVerts = <Offset>[
          for (final Offset v in poly) Offset.lerp(v, centroid, insetRatio)!,
        ];
        final Path cellPath = _roundedPolygonPath(insetVerts);

        // Estimate radial radius for glossy glowing cell shading.
        double maxR = 4.0;
        for (final Offset v in insetVerts) {
          final double d = (v - centroid).distance;
          if (d > maxR) maxR = d;
        }
        final Rect cellBounds = Rect.fromCircle(center: centroid, radius: maxR);
        final Offset lightCenter =
            centroid + Offset(-maxR * 0.22, -maxR * 0.22);

        canvas.drawPath(
          cellPath,
          Paint()
            ..shader = ui.Gradient.radial(
              lightCenter,
              maxR * 1.05,
              <Color>[
                Colors.white.withValues(alpha: 0.28 * alpha),
                topTint.withValues(alpha: 0.42 * alpha),
                accent.withValues(alpha: 0.26 * alpha),
                botTint.withValues(alpha: 0.12 * alpha),
              ],
              const <double>[0.0, 0.28, 0.68, 1.0],
            ),
        );

        // Subtle glossy rim inside each luminous cell.
        canvas.drawPath(
          cellPath,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                Colors.white.withValues(alpha: 0.34 * alpha),
                Colors.transparent,
              ],
            ).createShader(cellBounds),
        );

        allStruts.addPath(cellPath, Offset.zero);
      }
    }

    // Thick dark organic structural webbing between cells.
    canvas.drawPath(
      allStruts,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strutWidth
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF070A0F).withValues(alpha: 0.86 * alpha),
    );
  }

  /// Clips convex polygon [poly] to the half-plane closer to [p] than [q].
  static List<Offset> _clipHalfPlane(List<Offset> poly, Offset p, Offset q) {
    final Offset mid = Offset((p.dx + q.dx) * 0.5, (p.dy + q.dy) * 0.5);
    final double nx = p.dx - q.dx;
    final double ny = p.dy - q.dy;

    bool inside(Offset v) => (v.dx - mid.dx) * nx + (v.dy - mid.dy) * ny >= 0.0;

    final List<Offset> out = <Offset>[];
    for (int i = 0; i < poly.length; i++) {
      final Offset a = poly[i];
      final Offset b = poly[(i + 1) % poly.length];
      final bool aIn = inside(a);
      final bool bIn = inside(b);

      if (aIn && bIn) {
        out.add(b);
      } else if (aIn && !bIn) {
        out.add(_intersectSegmentHalfPlane(a, b, mid, nx, ny));
      } else if (!aIn && bIn) {
        out.add(_intersectSegmentHalfPlane(a, b, mid, nx, ny));
        out.add(b);
      }
    }
    return out;
  }

  static Offset _intersectSegmentHalfPlane(
    Offset a,
    Offset b,
    Offset mid,
    double nx,
    double ny,
  ) {
    final double da = (a.dx - mid.dx) * nx + (a.dy - mid.dy) * ny;
    final double db = (b.dx - mid.dx) * nx + (b.dy - mid.dy) * ny;
    final double denom = da - db;
    if (denom.abs() < 1e-6) return a;
    final double t = (da / denom).clamp(0.0, 1.0);
    return Offset(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t);
  }

  static Path _roundedPolygonPath(List<Offset> pts) {
    final Path path = Path();
    final int n = pts.length;
    if (n < 3) return path;

    final Offset startMid = Offset(
      (pts[n - 1].dx + pts[0].dx) * 0.5,
      (pts[n - 1].dy + pts[0].dy) * 0.5,
    );
    path.moveTo(startMid.dx, startMid.dy);
    for (int i = 0; i < n; i++) {
      final Offset cur = pts[i];
      final Offset next = pts[(i + 1) % n];
      final Offset mid = Offset(
        (cur.dx + next.dx) * 0.5,
        (cur.dy + next.dy) * 0.5,
      );
      path.quadraticBezierTo(cur.dx, cur.dy, mid.dx, mid.dy);
    }
    path.close();
    return path;
  }

  void _paintWaterDroplets(
    Canvas canvas,
    Size size,
    double scale,
    double alpha,
    Color accent,
    Color topTint,
  ) {
    final double step = (24.0 * scale).clamp(13.0, 48.0);
    final int cols = (size.width / step).ceil() + 1;
    final int rows = (size.height / step).ceil() + 1;

    final Paint shadowPaint = Paint()..style = PaintingStyle.fill;
    final Paint bodyPaint = Paint()..style = PaintingStyle.fill;
    final Paint causticPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final Paint rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.75;
    final Paint glintPaint = Paint()..style = PaintingStyle.fill;

    for (int gy = 0; gy < rows; gy++) {
      for (int gx = 0; gx < cols; gx++) {
        // Skip ~22% of grid cells for organic condensation clustering.
        final double presence = _hash01(gx, gy, 31);
        if (presence < 0.22) continue;

        final double jx = 0.16 + 0.68 * _hash01(gx, gy, 37);
        final double jy = 0.16 + 0.68 * _hash01(gx, gy, 41);
        final double cx = (gx + jx) * step;
        final double cy = (gy + jy) * step;
        final double sizeRoll = _hash01(gx, gy, 47);

        // Varied radii 2.5..9.5 * scale.
        final double r = (2.5 + math.pow(sizeRoll, 1.55) * 7.0) * scale;
        if (cx + r * 1.6 < 0 ||
            cy + r * 1.6 < 0 ||
            cx - r * 1.6 > size.width ||
            cy - r * 1.6 > size.height) {
          continue;
        }

        final Offset center = Offset(cx, cy);
        // Subtle natural asymmetry for heavier beads.
        final double aspect = sizeRoll > 0.72 ? 1.12 : 1.0;
        final Rect dropRect = Rect.fromCenter(
          center: center,
          width: r * 2.0,
          height: r * 2.0 * aspect,
        );

        // 1. Offset dark crescent drop shadow (bottom-right) via radial
        // gradient instead of per-droplet MaskFilter.blur for 60/120fps GPUs.
        final Rect shadowRect = dropRect
            .shift(Offset(r * 0.24, r * 0.34))
            .inflate(r * 0.18);
        final Color shadowPeak = alpha >= 0.999
            ? const Color(0x6B000000)
            : const Color(0x6B000000).withValues(alpha: 0.42 * alpha);
        shadowPaint.shader = RadialGradient(
          colors: <Color>[shadowPeak, Colors.transparent],
        ).createShader(shadowRect);
        canvas.drawOval(shadowRect, shadowPaint);

        // 2. Inverted lens refraction gradient (darker top-left meniscus ->
        // bright refracted lower-right interior).
        bodyPaint.shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Colors.black.withValues(alpha: 0.36 * alpha),
            topTint.withValues(alpha: 0.14 * alpha),
            Colors.white.withValues(alpha: 0.30 * alpha),
            accent.withValues(alpha: 0.36 * alpha),
          ],
          stops: const <double>[0.0, 0.42, 0.78, 1.0],
        ).createShader(dropRect);
        canvas.drawOval(dropRect, bodyPaint);

        // Crisp subtle meniscus outline.
        rimPaint.color = Colors.white.withValues(alpha: 0.22 * alpha);
        canvas.drawOval(dropRect, rimPaint);

        // 3. Bottom-right caustic bright crescent arc.
        if (r >= 3.0) {
          final Rect causticRect = dropRect.deflate(r * 0.22);
          causticPaint
            ..strokeWidth = (r * 0.22).clamp(0.8, 2.2)
            ..color = Colors.white.withValues(alpha: 0.62 * alpha);
          canvas.drawArc(
            causticRect,
            math.pi * 0.12,
            math.pi * 0.46,
            false,
            causticPaint,
          );
        }

        // 4. Crisp top-left white specular glint dot.
        final Offset glintPos = center + Offset(-r * 0.35, -r * 0.34 * aspect);
        glintPaint.color = Colors.white.withValues(alpha: 0.92 * alpha);
        canvas.drawCircle(glintPos, (r * 0.21).clamp(0.75, 2.3), glintPaint);

        if (r >= 5.2) {
          glintPaint.color = Colors.white.withValues(alpha: 0.55 * alpha);
          canvas.drawCircle(
            center + Offset(-r * 0.14, -r * 0.52 * aspect),
            (r * 0.09).clamp(0.45, 1.0),
            glintPaint,
          );
        }
      }
    }
  }

  void _paintIceCubes(
    Canvas canvas,
    Size size,
    double scale,
    double alpha,
    Color accent,
    Color topTint,
    Color botTint,
  ) {
    final double cubeStep = (30.0 * scale).clamp(16.0, 66.0);
    final int cols = (size.width / cubeStep).ceil() + 2;
    final int rows = (size.height / cubeStep).ceil() + 2;

    final Paint facePaint = Paint()..style = PaintingStyle.fill;
    final Paint edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.05
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    for (int gy = -1; gy < rows; gy++) {
      for (int gx = -1; gx < cols; gx++) {
        final double jx = (_hash01(gx, gy, 53) - 0.5) * 0.28;
        final double jy = (_hash01(gx, gy, 59) - 0.5) * 0.28;
        final double cx = (gx + 0.5 + jx) * cubeStep;
        final double cy = (gy + 0.5 + jy) * cubeStep;

        // Smooth diagonal crystal visibility modulation across canvas.
        final double u = (cx / size.width).clamp(0.0, 1.0);
        final double v = (cy / size.height).clamp(0.0, 1.0);
        final double diagFade = (0.42 + 0.58 * (1.0 - (u * 0.55 + v * 0.45)))
            .clamp(0.25, 1.0);
        final double cellAlpha =
            alpha * diagFade * (0.55 + 0.45 * _hash01(gx, gy, 61));

        final double s = cubeStep * (0.44 + 0.14 * _hash01(gx, gy, 67));
        final double tilt = (_hash01(gx, gy, 71) - 0.5) * 0.55;

        canvas.save();
        canvas.translate(cx, cy);
        canvas.rotate(tilt);

        // Isometric faceted crystal block vertices.
        final Offset top = Offset(0, -s);
        final Offset topRight = Offset(s * 0.88, -s * 0.42);
        final Offset rightBot = Offset(s * 0.88, s * 0.48);
        final Offset bottom = Offset(0, s);
        final Offset leftBot = Offset(-s * 0.88, s * 0.48);
        final Offset topLeft = Offset(-s * 0.88, -s * 0.42);
        final Offset center = Offset(0, s * 0.06);

        // Top facet (brightest ice/white reflection).
        final Path topFace = Path()
          ..moveTo(top.dx, top.dy)
          ..lineTo(topRight.dx, topRight.dy)
          ..lineTo(center.dx, center.dy)
          ..lineTo(topLeft.dx, topLeft.dy)
          ..close();
        facePaint.color = Colors.white.withValues(alpha: 0.24 * cellAlpha);
        canvas.drawPath(topFace, facePaint);

        // Left facet (cool cyan/ice tint).
        final Path leftFace = Path()
          ..moveTo(topLeft.dx, topLeft.dy)
          ..lineTo(center.dx, center.dy)
          ..lineTo(bottom.dx, bottom.dy)
          ..lineTo(leftBot.dx, leftBot.dy)
          ..close();
        facePaint.color = topTint.withValues(alpha: 0.18 * cellAlpha);
        canvas.drawPath(leftFace, facePaint);

        // Right facet (deeper cool crystalline shadow).
        final Path rightFace = Path()
          ..moveTo(center.dx, center.dy)
          ..lineTo(topRight.dx, topRight.dy)
          ..lineTo(rightBot.dx, rightBot.dy)
          ..lineTo(bottom.dx, bottom.dy)
          ..close();
        facePaint.color = botTint.withValues(alpha: 0.12 * cellAlpha);
        canvas.drawPath(rightFace, facePaint);

        // Crisp white specular edge catches along top and front ridge.
        final Path catchEdges = Path()
          ..moveTo(leftBot.dx, leftBot.dy)
          ..lineTo(topLeft.dx, topLeft.dy)
          ..lineTo(top.dx, top.dy)
          ..lineTo(topRight.dx, topRight.dy)
          ..moveTo(topLeft.dx, topLeft.dy)
          ..lineTo(center.dx, center.dy)
          ..lineTo(topRight.dx, topRight.dy)
          ..moveTo(center.dx, center.dy)
          ..lineTo(bottom.dx, bottom.dy);

        edgePaint.color = Colors.white.withValues(alpha: 0.44 * cellAlpha);
        canvas.drawPath(catchEdges, edgePaint);

        // Outer ice crystal rim.
        final Path rim = Path()
          ..moveTo(topRight.dx, topRight.dy)
          ..lineTo(rightBot.dx, rightBot.dy)
          ..lineTo(bottom.dx, bottom.dy)
          ..lineTo(leftBot.dx, leftBot.dy);
        edgePaint.color = accent.withValues(alpha: 0.22 * cellAlpha);
        canvas.drawPath(rim, edgePaint);

        canvas.restore();
      }
    }
  }

  void _paintConfettiSparks(
    Canvas canvas,
    Size size,
    double scale,
    double alpha,
    Color accent,
  ) {
    final List<Color> palette = <Color>[
      accent,
      const Color(0xFF00E5FF),
      const Color(0xFFFF4D8D),
      const Color(0xFFFFD166),
      const Color(0xFFA855F7),
      Colors.white,
    ];

    // Soft ambient radial corner glows near opposite diagonal corners.
    final double glowR = math.min(size.width, size.height) * 0.55;
    canvas.drawCircle(
      Offset(size.width * 0.08, size.height * 0.10),
      glowR,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(size.width * 0.08, size.height * 0.10),
          glowR,
          <Color>[accent.withValues(alpha: 0.20 * alpha), Colors.transparent],
        ),
    );
    canvas.drawCircle(
      Offset(size.width * 0.92, size.height * 0.90),
      glowR,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(size.width * 0.92, size.height * 0.90),
          glowR,
          <Color>[
            const Color(0xFFFF4D8D).withValues(alpha: 0.18 * alpha),
            Colors.transparent,
          ],
        ),
    );

    final int count = ((size.width * size.height) / (2600.0 / scale))
        .round()
        .clamp(28, 120);
    final Paint fillPaint = Paint()..style = PaintingStyle.fill;
    final Paint sparkPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < count; i++) {
      final int cluster = i % 5;
      double nx;
      double ny;
      if (cluster < 2) {
        // Top-left corner burst.
        final double dist = math.pow(_hash1d01(i, 101), 1.85).toDouble();
        final double ang = _hash1d01(i, 103) * math.pi * 0.62;
        nx = 0.04 + dist * 0.58 * math.cos(ang);
        ny = 0.05 + dist * 0.65 * math.sin(ang);
      } else if (cluster < 4) {
        // Bottom-right corner burst.
        final double dist = math.pow(_hash1d01(i, 107), 1.85).toDouble();
        final double ang = _hash1d01(i, 109) * math.pi * 0.62;
        nx = 0.96 - dist * 0.58 * math.cos(ang);
        ny = 0.95 - dist * 0.65 * math.sin(ang);
      } else {
        // Sparse mid-canvas drift particles.
        nx = _hash1d01(i, 113);
        ny = _hash1d01(i, 127);
      }

      final Offset pos = Offset(nx * size.width, ny * size.height);
      final Color col = palette[(i * 7 + (nx * 10).round()) % palette.length];
      final double pAlpha = (0.45 + 0.50 * _hash1d01(i, 131)) * alpha;
      final int kind = i % 3;

      if (kind == 0) {
        // Sharp rotated triangle shard.
        final double r = (3.4 + 4.2 * _hash1d01(i, 137)) * scale;
        final double rot = _hash1d01(i, 139) * math.pi * 2.0;
        final Path tri = Path();
        for (int v = 0; v < 3; v++) {
          final double a =
              rot + v * (math.pi * 2.0 / 3.0) + (v == 1 ? 0.25 : 0);
          final double vr = v == 0 ? r * 1.25 : r * 0.78;
          final double px = pos.dx + math.cos(a) * vr;
          final double py = pos.dy + math.sin(a) * vr;
          if (v == 0) {
            tri.moveTo(px, py);
          } else {
            tri.lineTo(px, py);
          }
        }
        tri.close();
        fillPaint.color = col.withValues(alpha: pAlpha);
        canvas.drawPath(tri, fillPaint);
      } else if (kind == 1) {
        // Glowing micro-dot spark.
        final double r = (1.3 + 2.0 * _hash1d01(i, 149)) * scale;
        fillPaint.color = col.withValues(alpha: 0.25 * pAlpha);
        canvas.drawCircle(pos, r * 2.0, fillPaint);
        fillPaint.color = col.withValues(alpha: pAlpha);
        canvas.drawCircle(pos, r, fillPaint);
      } else {
        //Crisp spark dash.
        final double len = (4.5 + 5.5 * _hash1d01(i, 151)) * scale;
        final double ang = _hash1d01(i, 157) * math.pi;
        final Offset d = Offset(
          math.cos(ang) * len * 0.5,
          math.sin(ang) * len * 0.5,
        );
        sparkPaint
          ..strokeWidth = (1.3 * scale).clamp(0.9, 2.5)
          ..color = col.withValues(alpha: pAlpha);
        canvas.drawLine(pos - d, pos + d, sparkPaint);
      }
    }
  }

  void _paintSteppedBars(
    Canvas canvas,
    Size size,
    double scale,
    double alpha,
    Color accent,
    Color topTint,
    Color botTint,
  ) {
    final double barW = (14.0 * scale).clamp(7.0, 34.0);
    final double stepH = (18.0 * scale).clamp(9.0, 42.0);
    final int cols = (size.width / barW).ceil() + 1;
    final int rows = (size.height / stepH).ceil() + 1;

    final Paint cellPaint = Paint()..style = PaintingStyle.fill;
    final Paint groovePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;

    for (int c = 0; c < cols; c++) {
      final double x = c * barW;
      final bool isHighlightCol = c.isEven;
      final double colPhase = _hash1d01(c, 163);

      for (int r = 0; r < rows; r++) {
        final double y = r * stepH;
        final double ny = (y / size.height).clamp(0.0, 1.0);
        final double stepVal = _hash01(c, r, 167);
        final Rect rect = Rect.fromLTWH(
          x + 0.5,
          y + 0.5,
          barW - 1.0,
          stepH - 1.0,
        );

        if (isHighlightCol) {
          final double bandAlpha =
              (0.18 + 0.42 * (1.0 - ny) + 0.22 * stepVal) * alpha;
          final Color stepColor = Color.lerp(
            topTint,
            accent,
            (ny * 0.65 + colPhase * 0.35).clamp(0.0, 1.0),
          )!;
          cellPaint.color = stepColor.withValues(
            alpha: bandAlpha.clamp(0.0, 0.75),
          );
          canvas.drawRect(rect, cellPaint);

          // Crisp top louver edge catch.
          groovePaint.color = Colors.white.withValues(alpha: 0.28 * alpha);
          canvas.drawLine(rect.topLeft, rect.topRight, groovePaint);
        } else {
          final double darkAlpha = (0.20 + 0.24 * ny + 0.14 * stepVal) * alpha;
          cellPaint.color = Color.lerp(
            const Color(0xFF0A0D12),
            botTint,
            0.16,
          )!.withValues(alpha: darkAlpha.clamp(0.0, 0.65));
          canvas.drawRect(rect, cellPaint);

          groovePaint.color = Colors.black.withValues(alpha: 0.34 * alpha);
          canvas.drawLine(rect.bottomLeft, rect.bottomRight, groovePaint);
        }
      }
    }
  }

  void _paintSatinWave(
    Canvas canvas,
    Size size,
    Rect bounds,
    double scale,
    double alpha,
    Color accent,
    Color topTint,
  ) {
    final double w = size.width;
    final double h = size.height;
    final double spread = (1.0 / scale).clamp(0.45, 1.75);

    // Soft primary satin shadow trough + luminous fold ribbon.
    final Path wave1 = Path()
      ..moveTo(-w * 0.1, h * 0.78)
      ..cubicTo(
        w * 0.22,
        h * (0.35 - 0.12 * (spread - 1.0)),
        w * 0.56,
        h * (0.85 + 0.08 * (spread - 1.0)),
        w * 1.1,
        h * 0.18,
      )
      ..lineTo(w * 1.1, h * 0.54)
      ..cubicTo(w * 0.60, h * 1.08, w * 0.24, h * 0.58, -w * 0.1, h * 0.98)
      ..close();

    canvas.drawPath(
      wave1,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Colors.black.withValues(alpha: 0.22 * alpha),
            Colors.white.withValues(alpha: 0.30 * alpha),
            topTint.withValues(alpha: 0.22 * alpha),
            Colors.black.withValues(alpha: 0.18 * alpha),
          ],
          stops: const <double>[0.0, 0.38, 0.62, 1.0],
        ).createShader(bounds),
    );

    // Crisp specular silk ridge highlight along wave 1.
    final Path ridge1 = Path()
      ..moveTo(-w * 0.08, h * 0.84)
      ..cubicTo(w * 0.23, h * 0.44, w * 0.57, h * 0.92, w * 1.08, h * 0.28);
    canvas.drawPath(
      ridge1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (14.0 * scale).clamp(6.0, 28.0)
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.22 * alpha)
        ..maskFilter = ui.MaskFilter.blur(
          ui.BlurStyle.normal,
          (8.0 * scale).clamp(4.0, 16.0),
        ),
    );

    // Secondary counter-flowing silk fold.
    final Path ridge2 = Path()
      ..moveTo(-w * 0.08, h * 0.34)
      ..cubicTo(w * 0.32, h * 0.04, w * 0.66, h * 0.54, w * 1.08, h * 0.06);
    canvas.drawPath(
      ridge2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (18.0 * scale).clamp(8.0, 34.0)
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: <Color>[
            Colors.white.withValues(alpha: 0.24 * alpha),
            accent.withValues(alpha: 0.16 * alpha),
            Colors.white.withValues(alpha: 0.18 * alpha),
          ],
        ).createShader(bounds)
        ..maskFilter = ui.MaskFilter.blur(
          ui.BlurStyle.normal,
          (10.0 * scale).clamp(4.0, 18.0),
        ),
    );
  }

  void _paintFrostGrain(
    Canvas canvas,
    Size size,
    double scale,
    double alpha,
    Color topTint,
  ) {
    final double spacing = (5.5 * scale).clamp(3.0, 12.0);
    final int cols = (size.width / spacing).ceil();
    final int rows = (size.height / spacing).ceil();
    // Cap total points for consistent 120 FPS even on large surfaces.
    const int maxSamples = 2200;
    final int totalCells = cols * rows;
    final int stride = totalCells > maxSamples
        ? (totalCells / maxSamples).ceil()
        : 1;

    final List<Offset> brightPts = <Offset>[];
    final List<Offset> darkPts = <Offset>[];
    final List<Offset> pebblePts = <Offset>[];

    int idx = 0;
    for (int gy = 0; gy < rows; gy++) {
      for (int gx = 0; gx < cols; gx++) {
        idx++;
        if (stride > 1 && (idx % stride) != 0) continue;

        final double rx = _hash01(gx, gy, 173);
        final double ry = _hash01(gx, gy, 179);
        final double kind = _hash01(gx, gy, 181);
        final Offset pt = Offset((gx + rx) * spacing, (gy + ry) * spacing);

        if (kind < 0.48) {
          brightPts.add(pt);
        } else if (kind < 0.88) {
          darkPts.add(pt);
        } else {
          pebblePts.add(pt);
        }
      }
    }

    if (brightPts.isNotEmpty) {
      canvas.drawPoints(
        ui.PointMode.points,
        brightPts,
        Paint()
          ..strokeWidth = (1.35 * scale).clamp(0.85, 2.8)
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.22 * alpha),
      );
    }
    if (darkPts.isNotEmpty) {
      canvas.drawPoints(
        ui.PointMode.points,
        darkPts,
        Paint()
          ..strokeWidth = (1.35 * scale).clamp(0.85, 2.8)
          ..strokeCap = StrokeCap.round
          ..color = Colors.black.withValues(alpha: 0.20 * alpha),
      );
    }
    if (pebblePts.isNotEmpty) {
      canvas.drawPoints(
        ui.PointMode.points,
        pebblePts,
        Paint()
          ..strokeWidth = (2.8 * scale).clamp(1.6, 5.2)
          ..strokeCap = StrokeCap.round
          ..color = topTint.withValues(alpha: 0.14 * alpha),
      );
    }
  }

  void _paintPlushBezel(
    Canvas canvas,
    Size size,
    Rect bounds,
    double scale,
    double alpha,
    Color accent,
    Color topTint,
    Color botTint,
  ) {
    final Offset center = bounds.center;
    final double radius = bounds.longestSide * 0.62;

    // Soft radial velvet base nap glow.
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = ui.Gradient.radial(
          center,
          radius,
          <Color>[
            topTint.withValues(alpha: 0.20 * alpha),
            accent.withValues(alpha: 0.12 * alpha),
            botTint.withValues(alpha: 0.06 * alpha),
            Colors.black.withValues(alpha: 0.18 * alpha),
          ],
          const <double>[0.0, 0.42, 0.78, 1.0],
        ),
    );

    // Soft radial velvet-fur shimmer wisps.
    final int wispCount = (44 * scale).round().clamp(24, 72);
    final Paint wispPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < wispCount; i++) {
      final double ang =
          (i / wispCount) * math.pi * 2.0 + (_hash1d01(i, 191) - 0.5) * 0.12;
      final double innerF = 0.18 + 0.34 * _hash1d01(i, 193);
      final double outerF = innerF + 0.22 + 0.26 * _hash1d01(i, 197);
      final double r0 = radius * innerF;
      final double r1 = radius * outerF;
      final double swirl = (_hash1d01(i, 199) - 0.5) * 0.16;

      final Offset p0 = center + Offset(math.cos(ang) * r0, math.sin(ang) * r0);
      final Offset ctrl =
          center +
          Offset(
            math.cos(ang + swirl) * ((r0 + r1) * 0.5),
            math.sin(ang + swirl) * ((r0 + r1) * 0.5),
          );
      final Offset p1 =
          center +
          Offset(
            math.cos(ang + swirl * 1.4) * r1,
            math.sin(ang + swirl * 1.4) * r1,
          );

      final Path wisp = Path()
        ..moveTo(p0.dx, p0.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, p1.dx, p1.dy);
      wispPaint
        ..strokeWidth = (1.6 * scale).clamp(0.9, 3.2)
        ..color = (i.isEven ? Colors.white : topTint).withValues(
          alpha: (0.08 + 0.08 * _hash1d01(i, 211)) * alpha,
        );
      canvas.drawPath(wisp, wispPaint);
    }

    // Crisp transparent crystal inner double-rim bezel.
    final BorderRadius baseBr = borderRadius ?? BorderRadius.circular(18.0);
    final RRect outerRRect = baseBr.toRRect(bounds).deflate(1.5);
    final double gap = (5.0 * scale).clamp(3.0, 9.5);
    final RRect innerRRect = outerRRect.deflate(gap);

    // Outer crystal rim stroke.
    canvas.drawRRect(
      outerRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Colors.white.withValues(alpha: 0.72 * alpha),
            accent.withValues(alpha: 0.35 * alpha),
            Colors.white.withValues(alpha: 0.28 * alpha),
          ],
        ).createShader(bounds),
    );

    // Inner crystal rim stroke + subtle recess shadow.
    canvas.drawRRect(
      innerRRect.shift(const Offset(0.5, 0.8)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.black.withValues(alpha: 0.28 * alpha),
    );
    canvas.drawRRect(
      innerRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Colors.white.withValues(alpha: 0.56 * alpha),
            Colors.white.withValues(alpha: 0.14 * alpha),
            topTint.withValues(alpha: 0.42 * alpha),
          ],
        ).createShader(bounds),
    );
  }

  void _paintMarbleVeins(
    Canvas canvas,
    Size size,
    Rect bounds,
    double scale,
    double alpha,
    Color accent,
    Color topTint,
    Color botTint,
  ) {
    final double w = size.width;
    final double h = size.height;
    final double minDim = math.min(w, h);
    final Color deepMineral = Color.lerp(
      const Color(0xFF06080D),
      botTint,
      0.24,
    )!;

    // 1. Soft mineral cloud wash gradient using topTint, accent, and botTint.
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            topTint.withValues(alpha: 0.16 * alpha),
            accent.withValues(alpha: 0.08 * alpha),
            botTint.withValues(alpha: 0.18 * alpha),
            deepMineral.withValues(alpha: 0.20 * alpha),
          ],
          stops: const <double>[0.0, 0.34, 0.70, 1.0],
        ).createShader(bounds),
    );

    // Layered mineral cloud pockets via radial gradients (no MaskFilter.blur).
    final List<({Offset center, double radius, Color color, double opacity})>
    clouds = <({Offset center, double radius, Color color, double opacity})>[
      (
        center: Offset(w * 0.22, h * 0.26),
        radius: bounds.longestSide * 0.52,
        color: topTint,
        opacity: 0.20,
      ),
      (
        center: Offset(w * 0.76, h * 0.32),
        radius: bounds.longestSide * 0.46,
        color: deepMineral,
        opacity: 0.22,
      ),
      (
        center: Offset(w * 0.52, h * 0.74),
        radius: bounds.longestSide * 0.50,
        color: accent,
        opacity: 0.16,
      ),
      (
        center: Offset(w * 0.14, h * 0.86),
        radius: bounds.longestSide * 0.42,
        color: botTint,
        opacity: 0.18,
      ),
    ];
    for (final cloud in clouds) {
      canvas.drawCircle(
        cloud.center,
        cloud.radius,
        Paint()
          ..shader = ui.Gradient.radial(cloud.center, cloud.radius, <Color>[
            cloud.color.withValues(alpha: cloud.opacity * alpha),
            Colors.transparent,
          ]),
      );
    }

    // 2. Sweeping sinusoidal multi-frequency veined fracture curves.
    final int veinCount = (4.5 / scale.clamp(0.65, 1.6)).round().clamp(3, 7);
    final Path fissurePath = Path();
    final Path accentVeinPath = Path();
    final Path highlightVeinPath = Path();
    final Path branchVeinPath = Path();

    const int steps = 42;
    final double ampScale = minDim * (0.11 / scale.clamp(0.65, 1.75));
    final double freqScale = (1.0 / scale).clamp(0.6, 1.7);

    for (int v = 0; v < veinCount; v++) {
      final double yStart =
          (v / veinCount) * 1.15 - 0.08 + (_hash1d01(v, 223) - 0.5) * 0.14;
      final double yEnd = yStart - 0.32 + (_hash1d01(v, 227) - 0.5) * 0.48;
      final Offset pStart = Offset(-w * 0.08, h * yStart);
      final Offset pEnd = Offset(w * 1.08, h * yEnd);

      final double dx = pEnd.dx - pStart.dx;
      final double dy = pEnd.dy - pStart.dy;
      final double len = math.sqrt(dx * dx + dy * dy).clamp(1.0, 10000.0);
      final double nx = -dy / len;
      final double ny = dx / len;

      final double ph1 = _hash1d01(v, 229) * math.pi * 2.0;
      final double ph2 = _hash1d01(v, 233) * math.pi * 2.0;
      final double ph3 = _hash1d01(v, 239) * math.pi * 2.0;
      final double f1 = (3.4 + 2.2 * _hash1d01(v, 241)) * freqScale;
      final double f2 = (8.5 + 4.0 * _hash1d01(v, 251)) * freqScale;
      final double f3 = (17.0 + 6.5 * _hash1d01(v, 257)) * freqScale;

      Offset evalVeinPoint(double t) {
        final double wave =
            ampScale * 0.65 * math.sin(t * f1 + ph1) +
            ampScale * 0.28 * math.sin(t * f2 + ph2) +
            ampScale * 0.12 * math.cos(t * f3 + ph3);
        return Offset(
          pStart.dx + dx * t + nx * wave,
          pStart.dy + dy * t + ny * wave,
        );
      }

      for (int s = 0; s <= steps; s++) {
        final double t = s / steps;
        final Offset pt = evalVeinPoint(t);
        if (s == 0) {
          fissurePath.moveTo(pt.dx + 0.9, pt.dy + 1.2);
          accentVeinPath.moveTo(pt.dx, pt.dy);
          highlightVeinPath.moveTo(pt.dx - 0.65, pt.dy - 0.75);
        } else {
          fissurePath.lineTo(pt.dx + 0.9, pt.dy + 1.2);
          accentVeinPath.lineTo(pt.dx, pt.dy);
          highlightVeinPath.lineTo(pt.dx - 0.65, pt.dy - 0.75);
        }
      }

      // Fork two crisp tributary fractures per primary vein.
      for (int b = 0; b < 2; b++) {
        final double tFork = 0.24 + 0.44 * _hash1d01(v * 3 + b, 263);
        final Offset root = evalVeinPoint(tFork);
        final double branchAng =
            math.atan2(dy, dx) +
            (b.isEven ? 1.0 : -1.0) * (0.42 + 0.35 * _hash1d01(v + b, 269));
        final double branchLen = minDim * (0.28 + 0.20 * _hash1d01(v, 271));
        final double bNx = -math.sin(branchAng);
        final double bNy = math.cos(branchAng);
        final double bPh = _hash1d01(v * 5 + b, 277) * math.pi * 2.0;

        for (int k = 0; k <= 14; k++) {
          final double bt = k / 14.0;
          final double bw =
              ampScale *
              0.24 *
              bt *
              (math.sin(bt * 7.5 * freqScale + bPh) +
                  0.45 * math.cos(bt * 15.0 * freqScale));
          final double bx =
              root.dx + math.cos(branchAng) * branchLen * bt + bNx * bw;
          final double by =
              root.dy + math.sin(branchAng) * branchLen * bt + bNy * bw;
          if (k == 0) {
            branchVeinPath.moveTo(bx, by);
            highlightVeinPath.moveTo(bx - 0.5, by - 0.5);
          } else {
            branchVeinPath.lineTo(bx, by);
            highlightVeinPath.lineTo(bx - 0.5, by - 0.5);
          }
        }
      }
    }

    // Dark mineral fissure bed.
    canvas.drawPath(
      fissurePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (2.8 * scale).clamp(1.4, 5.2)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = deepMineral.withValues(alpha: 0.44 * alpha),
    );

    // Soft translucent accent mineral bleed around the fracture.
    canvas.drawPath(
      accentVeinPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (4.6 * scale).clamp(2.4, 8.2)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = accent.withValues(alpha: 0.16 * alpha),
    );

    // Primary bright accent vein + tributary cracks.
    canvas.drawPath(
      accentVeinPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1.65 * scale).clamp(0.9, 3.2)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Color.lerp(
          accent,
          topTint,
          0.25,
        )!.withValues(alpha: 0.56 * alpha),
    );
    canvas.drawPath(
      branchVeinPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1.05 * scale).clamp(0.6, 2.0)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = accent.withValues(alpha: 0.36 * alpha),
    );

    // Fine crisp pearl quartz highlight vein along the upper fracture lip.
    canvas.drawPath(
      highlightVeinPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (0.85 * scale).clamp(0.55, 1.55)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Color.lerp(
          Colors.white,
          topTint,
          0.22,
        )!.withValues(alpha: 0.66 * alpha),
    );

    // 3. Subtle crystalline mineral specks (quartz + mica flecks).
    final int speckCount = (72 / scale.clamp(0.6, 1.8)).round().clamp(34, 110);
    final List<Offset> quartzPts = <Offset>[];
    final List<Offset> micaPts = <Offset>[];
    for (int i = 0; i < speckCount; i++) {
      final Offset pt = Offset(_hash1d01(i, 281) * w, _hash1d01(i, 283) * h);
      if (i % 3 == 0) {
        micaPts.add(pt);
      } else {
        quartzPts.add(pt);
      }
    }
    if (quartzPts.isNotEmpty) {
      canvas.drawPoints(
        ui.PointMode.points,
        quartzPts,
        Paint()
          ..strokeWidth = (1.5 * scale).clamp(0.9, 2.8)
          ..strokeCap = StrokeCap.round
          ..color = Color.lerp(
            Colors.white,
            topTint,
            0.35,
          )!.withValues(alpha: 0.34 * alpha),
      );
    }
    if (micaPts.isNotEmpty) {
      canvas.drawPoints(
        ui.PointMode.points,
        micaPts,
        Paint()
          ..strokeWidth = (1.8 * scale).clamp(1.0, 3.2)
          ..strokeCap = StrokeCap.round
          ..color = deepMineral.withValues(alpha: 0.30 * alpha),
      );
    }
  }

  void _paintCrumpledPaper(
    Canvas canvas,
    Size size,
    Rect bounds,
    double scale,
    double alpha,
    Color accent,
    Color topTint,
    Color botTint,
  ) {
    final double cellStep = (34.0 * scale).clamp(16.0, 72.0);
    final int cols = (size.width / cellStep).ceil() + 2;
    final int rows = (size.height / cellStep).ceil() + 2;
    final int gw = cols + 1;
    final int gh = rows + 1;

    final List<Offset> pts = List<Offset>.filled(gw * gh, Offset.zero);
    final List<double> heights = List<double>.filled(gw * gh, 0.0);

    for (int iy = 0; iy < gh; iy++) {
      final int gy = iy - 1;
      for (int ix = 0; ix < gw; ix++) {
        final int gx = ix - 1;
        final double jx = (_hash01(gx, gy, 301) - 0.5) * 0.64 * cellStep;
        final double jy = (_hash01(gx, gy, 307) - 0.5) * 0.64 * cellStep;
        pts[iy * gw + ix] = Offset(gx * cellStep + jx, gy * cellStep + jy);
        heights[iy * gw + ix] = (_hash01(gx, gy, 311) - 0.5) * 1.15 * cellStep;
      }
    }

    // Normalized top-left directional light vector.
    const double lx = -0.58;
    const double ly = -0.58;
    const double lz = 0.571664;

    double facetLightDot(int i0, int i1, int i2) {
      final Offset p0 = pts[i0];
      final Offset p1 = pts[i1];
      final Offset p2 = pts[i2];
      final double ax = p1.dx - p0.dx;
      final double ay = p1.dy - p0.dy;
      final double az = heights[i1] - heights[i0];
      final double bx = p2.dx - p0.dx;
      final double by = p2.dy - p0.dy;
      final double bz = heights[i2] - heights[i0];
      double nx = ay * bz - az * by;
      double ny = az * bx - ax * bz;
      double nz = ax * by - ay * bx;
      if (nz < 0.0) {
        nx = -nx;
        ny = -ny;
        nz = -nz;
      }
      final double len = math.sqrt(nx * nx + ny * ny + nz * nz);
      if (len < 1e-6) return lz;
      return ((nx * lx + ny * ly + nz * lz) / len).clamp(-1.0, 1.0);
    }

    final Paint facetPaint = Paint()..style = PaintingStyle.fill;
    final Path tri = Path();
    final Path highlightRidges = Path();
    final Path shadowCreases = Path();
    final Color darkCreaseTone = Color.lerp(
      const Color(0xFF06080C),
      botTint,
      0.22,
    )!;
    final Color midToneBase = Color.lerp(topTint, accent, 0.48)!;

    void drawFacet(int i0, int i1, int i2, double dot) {
      final Offset p0 = pts[i0];
      final Offset p1 = pts[i1];
      final Offset p2 = pts[i2];
      final double diff = (dot - 0.50).clamp(-0.65, 0.55);
      if (diff >= 0.0) {
        final double t = (diff / 0.55).clamp(0.0, 1.0);
        final Color col = Color.lerp(
          midToneBase,
          Colors.white,
          0.22 + 0.65 * t,
        )!;
        facetPaint.color = col.withValues(
          alpha: ((0.14 + 0.42 * t) * alpha).clamp(0.0, 0.72),
        );
      } else {
        final double t = (-diff / 0.65).clamp(0.0, 1.0);
        final Color col = Color.lerp(botTint, darkCreaseTone, 0.25 + 0.65 * t)!;
        facetPaint.color = col.withValues(
          alpha: ((0.10 + 0.44 * t) * alpha).clamp(0.0, 0.72),
        );
      }
      tri
        ..reset()
        ..moveTo(p0.dx, p0.dy)
        ..lineTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..close();
      canvas.drawPath(tri, facetPaint);
    }

    void classifyEdge(int ia, int ib, double avgDot) {
      final Offset a = pts[ia];
      final Offset b = pts[ib];
      final double avgZ = (heights[ia] + heights[ib]) * 0.5;
      if (avgZ > 0.0 || avgDot > 0.56) {
        highlightRidges
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy);
      } else {
        shadowCreases
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy);
      }
    }

    for (int iy = 0; iy < gh - 1; iy++) {
      for (int ix = 0; ix < gw - 1; ix++) {
        final int i00 = iy * gw + ix;
        final int i10 = iy * gw + (ix + 1);
        final int i11 = (iy + 1) * gw + (ix + 1);
        final int i01 = (iy + 1) * gw + ix;
        final bool splitA = _hash01(ix - 1, iy - 1, 313) >= 0.5;

        if (splitA) {
          final double dotA = facetLightDot(i00, i10, i11);
          final double dotB = facetLightDot(i00, i11, i01);
          drawFacet(i00, i10, i11, dotA);
          drawFacet(i00, i11, i01, dotB);
          classifyEdge(i00, i11, (dotA + dotB) * 0.5);
          classifyEdge(i00, i10, dotA);
          classifyEdge(i00, i01, dotB);
        } else {
          final double dotA = facetLightDot(i00, i10, i01);
          final double dotB = facetLightDot(i10, i11, i01);
          drawFacet(i00, i10, i01, dotA);
          drawFacet(i10, i11, i01, dotB);
          classifyEdge(i10, i01, (dotA + dotB) * 0.5);
          classifyEdge(i00, i10, dotA);
          classifyEdge(i00, i01, dotA);
        }
      }
    }

    // Crisp folded shadow creases & sunlit ridge lines.
    canvas.drawPath(
      shadowCreases,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (0.9 * scale).clamp(0.6, 1.6)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = darkCreaseTone.withValues(alpha: 0.24 * alpha),
    );
    canvas.drawPath(
      highlightRidges,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1.15 * scale).clamp(0.75, 2.0)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Color.lerp(
          Colors.white,
          topTint,
          0.32,
        )!.withValues(alpha: 0.44 * alpha),
    );
  }

  void _paintPulseRings(
    Canvas canvas,
    Size size,
    Rect bounds,
    double scale,
    double alpha,
    Color accent,
    Color topTint,
    Color botTint,
  ) {
    final double w = size.width;
    final double h = size.height;
    final double ringStep = (22.0 * scale).clamp(11.0, 44.0);

    // Soft ambient radial depth wash behind wave rings.
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            topTint.withValues(alpha: 0.14 * alpha),
            accent.withValues(alpha: 0.08 * alpha),
            botTint.withValues(alpha: 0.16 * alpha),
          ],
        ).createShader(bounds),
    );

    void drawRingCluster(Offset center, double maxR, int seedSalt) {
      final int count = (maxR / ringStep).ceil().clamp(3, 14);
      final double bandW = (ringStep * 0.46).clamp(4.0, 20.0);

      // Luminous spherical center pearl.
      final double coreR = (ringStep * 0.72).clamp(8.0, 32.0);
      canvas.drawCircle(
        center,
        coreR,
        Paint()
          ..shader = ui.Gradient.radial(
            center + Offset(-coreR * 0.22, -coreR * 0.22),
            coreR,
            <Color>[
              Colors.white.withValues(alpha: 0.36 * alpha),
              topTint.withValues(alpha: 0.26 * alpha),
              accent.withValues(alpha: 0.14 * alpha),
              Colors.transparent,
            ],
            const <double>[0.0, 0.34, 0.72, 1.0],
          ),
      );

      final Paint bandPaint = Paint()..style = PaintingStyle.stroke;
      final Paint innerRimPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1.15 * scale).clamp(0.75, 2.0);
      final Paint outerRimPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (0.85 * scale).clamp(0.6, 1.5);
      final Paint arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      for (int i = 0; i < count; i++) {
        final double r = (i + 0.9) * ringStep;
        final double falloff = (1.0 - (i / (count + 1.0)) * 0.54).clamp(
          0.25,
          1.0,
        );
        final Rect ringRect = Rect.fromCircle(center: center, radius: r);

        // Soft translucent spherical glass ring gradient band.
        bandPaint
          ..strokeWidth = bandW
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Colors.white.withValues(alpha: 0.18 * alpha * falloff),
              topTint.withValues(alpha: 0.20 * alpha * falloff),
              accent.withValues(alpha: 0.12 * alpha * falloff),
              botTint.withValues(alpha: 0.14 * alpha * falloff),
              Colors.black.withValues(alpha: 0.12 * alpha * falloff),
            ],
            stops: const <double>[0.0, 0.28, 0.56, 0.82, 1.0],
          ).createShader(ringRect);
        canvas.drawCircle(center, r, bandPaint);

        // Subtle inner specular rim highlight.
        final double innerR = (r - bandW * 0.26).clamp(2.0, r);
        innerRimPaint.shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Colors.white.withValues(alpha: 0.48 * alpha * falloff),
            topTint.withValues(alpha: 0.16 * alpha * falloff),
            Colors.transparent,
            accent.withValues(alpha: 0.22 * alpha * falloff),
          ],
          stops: const <double>[0.0, 0.35, 0.68, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: innerR));
        canvas.drawCircle(center, innerR, innerRimPaint);

        // Subtle crisp outer meniscus edge.
        final double outerR = r + bandW * 0.28;
        outerRimPaint.color = topTint.withValues(alpha: 0.16 * alpha * falloff);
        canvas.drawCircle(center, outerR, outerRimPaint);

        // Layered sweeping wave highlight arc.
        final double startAng =
            _hash1d01(i, seedSalt) * math.pi * 2.0 - math.pi * 0.35;
        final double sweepAng =
            math.pi * (0.34 + 0.32 * _hash1d01(i, seedSalt + 7));
        arcPaint
          ..strokeWidth = (1.6 * scale).clamp(1.0, 2.8)
          ..color = Color.lerp(
            Colors.white,
            accent,
            i.isEven ? 0.25 : 0.65,
          )!.withValues(alpha: 0.44 * alpha * falloff);
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: innerR),
          startAng,
          sweepAng,
          false,
          arcPaint,
        );
      }
    }

    // Primary wave focal hub + secondary balanced counter-pulse.
    drawRingCluster(Offset(w * 0.74, h * 0.30), bounds.longestSide * 0.88, 331);
    drawRingCluster(Offset(w * 0.18, h * 0.84), bounds.longestSide * 0.46, 347);
  }

  void _paintSplitStripes(
    Canvas canvas,
    Size size,
    Rect bounds,
    double scale,
    double alpha,
    Color accent,
    Color topTint,
    Color botTint,
  ) {
    // 28-degree architectural diagonal split angle.
    const double angleRad = -28.0 * math.pi / 180.0;
    final double stripeW = (38.0 * scale).clamp(18.0, 82.0);
    final double diag =
        math.sqrt(size.width * size.width + size.height * size.height) * 0.72 +
        stripeW;
    final int halfCount = math.min((diag / stripeW).ceil() + 1, 28);

    final double stepShadowH = (4.8 * scale).clamp(2.2, 8.5);
    final Color deepShadowTone = Color.lerp(
      const Color(0xFF05070B),
      botTint,
      0.18,
    )!;

    canvas.save();
    canvas.translate(bounds.center.dx, bounds.center.dy);
    canvas.rotate(angleRad);

    final Paint planePaint = Paint()..style = PaintingStyle.fill;
    final Paint stepShadowPaint = Paint()..style = PaintingStyle.fill;
    final Paint bevelLinePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (1.6 * scale).clamp(1.0, 3.0)
      ..color = Colors.black.withValues(alpha: 0.42 * alpha);
    final Paint seamPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (1.25 * scale).clamp(0.85, 2.2);
    final Paint accentHairlinePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (0.8 * scale).clamp(0.55, 1.4)
      ..color = accent.withValues(alpha: 0.24 * alpha);

    for (int idx = -halfCount; idx <= halfCount; idx++) {
      final double y0 = idx * stripeW;
      final double y1 = y0 + stripeW;
      final Rect planeRect = Rect.fromLTRB(-diag, y0, diag, y1);
      final int tier = idx.abs() % 3;

      // Stepped architectural split plane fill.
      final List<Color> planeColors = switch (tier) {
        0 => <Color>[
          topTint.withValues(alpha: 0.24 * alpha),
          accent.withValues(alpha: 0.14 * alpha),
          botTint.withValues(alpha: 0.08 * alpha),
        ],
        1 => <Color>[
          accent.withValues(alpha: 0.16 * alpha),
          botTint.withValues(alpha: 0.12 * alpha),
          deepShadowTone.withValues(alpha: 0.22 * alpha),
        ],
        _ => <Color>[
          Colors.white.withValues(alpha: 0.14 * alpha),
          topTint.withValues(alpha: 0.10 * alpha),
          deepShadowTone.withValues(alpha: 0.18 * alpha),
        ],
      };

      planePaint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: planeColors,
        stops: const <double>[0.0, 0.52, 1.0],
      ).createShader(planeRect);
      canvas.drawRect(planeRect, planePaint);

      // Soft step drop shadow cast onto the top edge of this split plane.
      final Rect shadowBand = Rect.fromLTRB(-diag, y0, diag, y0 + stepShadowH);
      stepShadowPaint.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          Colors.black.withValues(alpha: 0.28 * alpha),
          Colors.transparent,
        ],
      ).createShader(shadowBand);
      canvas.drawRect(shadowBand, stepShadowPaint);

      // Crisp beveled shadow step line along the lower step edge.
      canvas.drawLine(
        Offset(-diag, y0 - 0.5),
        Offset(diag, y0 - 0.5),
        bevelLinePaint,
      );

      // Crisp white highlight seam along the lit architectural catch-edge.
      seamPaint.shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: <Color>[
          Colors.white.withValues(alpha: 0.26 * alpha),
          Colors.white.withValues(alpha: 0.64 * alpha),
          topTint.withValues(alpha: 0.42 * alpha),
          Colors.white.withValues(alpha: 0.58 * alpha),
          Colors.white.withValues(alpha: 0.22 * alpha),
        ],
        stops: const <double>[0.0, 0.28, 0.52, 0.78, 1.0],
      ).createShader(Rect.fromLTRB(-diag, y0, diag, y0 + 2.0));
      canvas.drawLine(
        Offset(-diag, y0 + 0.9),
        Offset(diag, y0 + 0.9),
        seamPaint,
      );

      // Subtle inset architectural pinstripe on alternating planes.
      if (idx.isEven) {
        final double pinY = y0 + stripeW * 0.24;
        canvas.drawLine(
          Offset(-diag, pinY),
          Offset(diag, pinY),
          accentHairlinePaint,
        );
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant StudioPatternOverlayPainter oldDelegate) {
    return oldDelegate.patternType != patternType ||
        oldDelegate.patternScale != patternScale ||
        oldDelegate.intensity != intensity ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.tintTop != tintTop ||
        oldDelegate.tintBot != tintBot ||
        oldDelegate.borderRadius != borderRadius;
  }
}

/// Renders non-destructive surface lighting & edge effects over a rounded rect:
/// true clipped inset shadow, 3D bevel & emboss, diagonal curved glass sheen,
/// outer bloom glow, and sweeping 4-color RGB neon rim stroke.
class StudioGraphicFxPainter extends CustomPainter {
  const StudioGraphicFxPainter({
    this.borderRadius = BorderRadius.zero,
    this.innerShadowBlur = 0.0,
    this.innerShadowOffsetX = 0.0,
    this.innerShadowOffsetY = 0.0,
    this.innerShadowColor = const Color(0x66000000),
    this.bevelIntensity = 0.0,
    this.glassDiagonalSheen = 0.0,
    this.outerGlowBlur = 0.0,
    this.outerGlowColor = const Color(0x8000E5FF),
    this.rainbowEdgeGlow = 0.0,
    this.drawInner = true,
    this.drawOuter = true,
  });

  final BorderRadius borderRadius;
  final double innerShadowBlur;
  final double innerShadowOffsetX;
  final double innerShadowOffsetY;
  final Color innerShadowColor;
  final double bevelIntensity;
  final double glassDiagonalSheen;
  final double outerGlowBlur;
  final Color outerGlowColor;
  final double rainbowEdgeGlow;

  /// Controls whether inner-clipped effects (`innerShadowBlur`,
  /// `glassDiagonalSheen`, `bevelIntensity`) are painted.
  final bool drawInner;

  /// Controls whether outer/rim effects (`outerGlowBlur`, `rainbowEdgeGlow`)
  /// extending past the card rim are painted.
  final bool drawOuter;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || size.width <= 0.5 || size.height <= 0.5) return;
    if (!drawInner && !drawOuter) return;

    final Rect rect = Offset.zero & size;
    final RRect rrect = borderRadius.toRRect(rect);

    // 1. Outer Glow (painted outside the RRect before clipping).
    if (drawOuter) {
      final double effOuterBlur = outerGlowBlur.clamp(0.0, 48.0);
      if (effOuterBlur > 0.01 && outerGlowColor.a > 0.001) {
        canvas.drawRRect(
          rrect,
          Paint()
            ..color = outerGlowColor
            ..maskFilter = ui.MaskFilter.blur(
              ui.BlurStyle.outer,
              effOuterBlur * 0.6,
            ),
        );
      }
    }

    if (drawInner) {
      final double effInnerBlur = innerShadowBlur.clamp(0.0, 48.0);
      final double effOffX = innerShadowOffsetX.clamp(-32.0, 32.0);
      final double effOffY = innerShadowOffsetY.clamp(-32.0, 32.0);
      final bool hasInnerShadow =
          (effInnerBlur > 0.01 ||
              effOffX.abs() > 0.01 ||
              effOffY.abs() > 0.01) &&
          innerShadowColor.a > 0.001;
      final double effSheen = glassDiagonalSheen.clamp(0.0, 1.0);
      final bool hasSheen = effSheen > 0.005;
      final double effBevel = bevelIntensity.clamp(0.0, 1.0);
      final bool hasBevel = effBevel > 0.005;

      if (hasInnerShadow || hasSheen || hasBevel) {
        canvas.save();
        canvas.clipRRect(rrect);

        // 2. True Inset Shadow clipped to BorderRadius via even-odd cutout.
        if (hasInnerShadow) {
          final double pad =
              effInnerBlur * 2.5 + effOffX.abs() + effOffY.abs() + 24.0;
          final Path insetPath = Path()
            ..fillType = PathFillType.evenOdd
            ..addRect(rect.inflate(pad))
            ..addRRect(rrect.shift(Offset(effOffX, effOffY)));

          canvas.drawPath(
            insetPath,
            Paint()
              ..color = innerShadowColor
              ..maskFilter = ui.MaskFilter.blur(
                ui.BlurStyle.normal,
                math.max(0.5, effInnerBlur * 0.55),
              ),
          );
        }

        // 3. Diagonal Glossy Curved Glass Window Sheen.
        if (hasSheen) {
          final double w = size.width;
          final double h = size.height;
          final Path sheenPath = Path()
            ..moveTo(0, 0)
            ..lineTo(w * 0.80, 0)
            ..cubicTo(w * 0.56, h * 0.30, w * 0.28, h * 0.44, 0, h * 0.72)
            ..close();

          canvas.drawPath(
            sheenPath,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  Colors.white.withValues(alpha: 0.28 * effSheen),
                  Colors.white.withValues(alpha: 0.10 * effSheen),
                  Colors.white.withValues(alpha: 0.02 * effSheen),
                ],
                stops: const <double>[0.0, 0.58, 1.0],
              ).createShader(rect),
          );

          // Subtle sharp reflection ribbon along the curved glass edge.
          final Path ribbonPath = Path()
            ..moveTo(w * 0.84, 0)
            ..cubicTo(w * 0.60, h * 0.32, w * 0.30, h * 0.47, 0, h * 0.76)
            ..lineTo(0, h * 0.82)
            ..cubicTo(w * 0.34, h * 0.52, w * 0.64, h * 0.36, w * 0.90, 0)
            ..close();

          canvas.drawPath(
            ribbonPath,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: <Color>[
                  Colors.white.withValues(alpha: 0.16 * effSheen),
                  Colors.white.withValues(alpha: 0.06 * effSheen),
                ],
              ).createShader(rect),
          );
        }

        // 4. 3D Bevel & Emboss (top-left bright rim + inner highlight + bottom-right chamfer).
        if (hasBevel) {
          final RRect rimRect = rrect.deflate(0.75);
          final RRect innerRimRect = rrect.deflate(2.2);

          // Top-left bright rim.
          canvas.drawRRect(
            rimRect,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6
              ..shader = LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  Colors.white.withValues(alpha: 0.68 * effBevel),
                  Colors.white.withValues(alpha: 0.16 * effBevel),
                  Colors.transparent,
                ],
                stops: const <double>[0.0, 0.42, 0.72],
              ).createShader(rect),
          );

          // Inner soft specular catch.
          canvas.drawRRect(
            innerRimRect,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.0
              ..shader = LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.center,
                colors: <Color>[
                  Colors.white.withValues(alpha: 0.28 * effBevel),
                  Colors.transparent,
                ],
              ).createShader(rect),
          );

          // Bottom-right dark chamfer.
          canvas.drawRRect(
            rimRect,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.8
              ..shader = LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.24 * effBevel),
                  Colors.black.withValues(alpha: 0.54 * effBevel),
                ],
                stops: const <double>[0.28, 0.65, 1.0],
              ).createShader(rect),
          );
        }

        canvas.restore();
      }
    }

    // 5. Sweeping 4-Color RGB Neon Rim Stroke (Image #25), unclipped so outer
    // bloom extends cleanly past the card rim.
    if (drawOuter) {
      final double effRainbow = rainbowEdgeGlow.clamp(0.0, 1.0);
      if (effRainbow > 0.005) {
        final RRect neonRect = rrect.deflate(1.0);
        final List<Color> spectrum = <Color>[
          const Color(0xFF00F0FF).withValues(alpha: effRainbow),
          const Color(0xFF7B61FF).withValues(alpha: effRainbow),
          const Color(0xFFFF2E93).withValues(alpha: effRainbow),
          const Color(0xFF00FF88).withValues(alpha: effRainbow),
          const Color(0xFF00F0FF).withValues(alpha: effRainbow),
        ];
        final Shader sweepShader = SweepGradient(
          colors: spectrum,
          stops: const <double>[0.0, 0.25, 0.50, 0.75, 1.0],
        ).createShader(rect);

        // Soft neon bloom along perimeter.
        canvas.drawRRect(
          neonRect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = (4.5 * effRainbow).clamp(2.0, 6.5)
            ..shader = sweepShader
            ..maskFilter = ui.MaskFilter.blur(
              ui.BlurStyle.normal,
              (4.0 * effRainbow).clamp(1.2, 5.5),
            ),
        );

        // Crisp inner RGB tube core.
        canvas.drawRRect(
          neonRect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.65
            ..shader = sweepShader,
        );

        // Subtle white-hot specular catch at top-left.
        canvas.drawRRect(
          neonRect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.75
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.center,
              colors: <Color>[
                Colors.white.withValues(alpha: 0.45 * effRainbow),
                Colors.transparent,
              ],
            ).createShader(rect),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant StudioGraphicFxPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.innerShadowBlur != innerShadowBlur ||
        oldDelegate.innerShadowOffsetX != innerShadowOffsetX ||
        oldDelegate.innerShadowOffsetY != innerShadowOffsetY ||
        oldDelegate.innerShadowColor != innerShadowColor ||
        oldDelegate.bevelIntensity != bevelIntensity ||
        oldDelegate.glassDiagonalSheen != glassDiagonalSheen ||
        oldDelegate.outerGlowBlur != outerGlowBlur ||
        oldDelegate.outerGlowColor != outerGlowColor ||
        oldDelegate.rainbowEdgeGlow != rainbowEdgeGlow ||
        oldDelegate.drawInner != drawInner ||
        oldDelegate.drawOuter != drawOuter;
  }
}

/// Single subpath layer produced by [StudioDividerPathBuilder.buildLayers]
/// for multi-opacity section dividers (`Fan Opacity`, `Tilt Opacity`,
/// `Waves Brush`, `Mountains`, `Clouds`).
class StudioDividerLayer {
  const StudioDividerLayer({required this.path, this.opacity = 1.0});

  final Path path;
  final double opacity;
}

/// Geometry builder for all 18 section divider styles (`1..18`, matching
/// [kSectionDivider18Names]), supporting both bottom (`edge = 0`) and top
/// (`edge = 1`) placement as well as container edge clipping.
class StudioDividerPathBuilder {
  const StudioDividerPathBuilder._();

  /// Returns the human-readable divider name for 1-based [dividerIndex] (`1..18`).
  static String labelForIndex(int dividerIndex) {
    final int idx = dividerIndex.clamp(1, kSectionDivider18Names.length) - 1;
    return kSectionDivider18Names[idx];
  }

  /// Builds the primary divider band [Path] anchored flush against `edge`
  /// (`0 = bottom`, `1 = top`) within [size].
  static Path buildPath({
    required int dividerIndex,
    required Size size,
    double bandHeight = 48.0,
    int edge = 0,
    bool flipX = false,
  }) {
    final List<StudioDividerLayer> layers = buildLayers(
      dividerIndex: dividerIndex,
      size: size,
      bandHeight: bandHeight,
      edge: edge,
      flipX: flipX,
    );
    if (layers.isEmpty) return Path();
    return layers.last.path;
  }

  /// Builds one or more ordered [StudioDividerLayer]s (back-to-front) for
  /// `dividerIndex` (`1..18`). Multi-layer dividers (`Fan Opacity`,
  /// `Tilt Opacity`, `Waves Brush`, `Clouds`, `Mountains`) emit 3 layers with
  /// stepped opacities; single-contour dividers emit 1 layer at `opacity: 1.0`.
  static List<StudioDividerLayer> buildLayers({
    required int dividerIndex,
    required Size size,
    double bandHeight = 48.0,
    int edge = 0,
    bool flipX = false,
  }) {
    if (dividerIndex <= 0 || size.isEmpty || size.width <= 0.5) {
      return const <StudioDividerLayer>[];
    }
    final double bh = bandHeight.clamp(0.0, size.height);
    if (bh <= 0.5) return const <StudioDividerLayer>[];

    final int idx = dividerIndex.clamp(1, 18);
    final int effEdge = edge == 1 ? 1 : 0;

    return _buildDividerGeometry(
      idx: idx,
      size: size,
      bh: bh,
      edge: effEdge,
      flipX: flipX,
      asClipBody: false,
    );
  }

  /// Builds a container-body clip [Path] whose edge at `edge` (`0 = bottom`,
  /// `1 = top`) is carved along the primary divider contour while keeping the
  /// full interior body of [size].
  static Path buildClipPath({
    required int dividerIndex,
    required Size size,
    double bandHeight = 48.0,
    int edge = 0,
    bool flipX = false,
  }) {
    if (size.isEmpty || size.width <= 0.5 || size.height <= 0.5) {
      return Path();
    }
    final double bh = bandHeight.clamp(0.0, size.height);
    if (dividerIndex <= 0 || bh <= 0.5) {
      return Path()..addRect(Offset.zero & size);
    }

    final int idx = dividerIndex.clamp(1, 18);
    final int effEdge = edge == 1 ? 1 : 0;

    final List<StudioDividerLayer> layers = _buildDividerGeometry(
      idx: idx,
      size: size,
      bh: bh,
      edge: effEdge,
      flipX: flipX,
      asClipBody: true,
    );
    if (layers.isEmpty) return Path()..addRect(Offset.zero & size);
    return layers.last.path;
  }

  static List<StudioDividerLayer> _buildDividerGeometry({
    required int idx,
    required Size size,
    required double bh,
    required int edge,
    required bool flipX,
    required bool asClipBody,
  }) {
    final double w = size.width;
    final double h = size.height;

    double xAt(double u) => flipX ? w * (1.0 - u) : w * u;
    double yAt(double t) => edge == 0 ? h - bh * t : bh * t;
    final double anchorY = asClipBody ? (edge == 0 ? 0.0 : h) : yAt(0.0);

    Path wrapContour(void Function(Path p) traceContour, double startT) {
      final Path p = Path()
        ..moveTo(xAt(0.0), anchorY)
        ..lineTo(xAt(0.0), yAt(startT));
      traceContour(p);
      p
        ..lineTo(xAt(1.0), anchorY)
        ..close();
      return p;
    }

    switch (idx) {
      case 1: // Waves
        return <StudioDividerLayer>[
          StudioDividerLayer(
            path: wrapContour((Path p) {
              p.cubicTo(
                xAt(0.24),
                yAt(1.02),
                xAt(0.52),
                yAt(0.04),
                xAt(0.76),
                yAt(0.48),
              );
              p.cubicTo(
                xAt(0.88),
                yAt(0.70),
                xAt(0.95),
                yAt(0.74),
                xAt(1.0),
                yAt(0.62),
              );
            }, 0.34),
          ),
        ];

      case 2: // Fan Opacity (multi-layer)
        final Path back = wrapContour((Path p) {
          p.cubicTo(
            xAt(0.26),
            yAt(1.08),
            xAt(0.62),
            yAt(0.88),
            xAt(1.0),
            yAt(0.18),
          );
        }, 0.14);
        final Path mid = wrapContour((Path p) {
          p.cubicTo(
            xAt(0.34),
            yAt(0.82),
            xAt(0.72),
            yAt(0.76),
            xAt(1.0),
            yAt(0.12),
          );
        }, 0.34);
        final Path front = wrapContour((Path p) {
          p.cubicTo(
            xAt(0.30),
            yAt(0.66),
            xAt(0.66),
            yAt(0.62),
            xAt(1.0),
            yAt(0.26),
          );
        }, 0.22);
        return <StudioDividerLayer>[
          StudioDividerLayer(path: back, opacity: 0.26),
          StudioDividerLayer(path: mid, opacity: 0.52),
          StudioDividerLayer(path: front, opacity: 1.0),
        ];

      case 3: // Triangle
        return <StudioDividerLayer>[
          StudioDividerLayer(
            path: wrapContour((Path p) {
              p
                ..lineTo(xAt(0.5), yAt(1.0))
                ..lineTo(xAt(1.0), yAt(0.0));
            }, 0.0),
          ),
        ];

      case 4: // Tilt Opacity (multi-layer)
        final Path back = wrapContour((Path p) {
          p.lineTo(xAt(1.0), yAt(0.20));
        }, 1.0);
        final Path mid = wrapContour((Path p) {
          p.lineTo(xAt(1.0), yAt(0.08));
        }, 0.72);
        final Path front = wrapContour((Path p) {
          p.lineTo(xAt(1.0), yAt(0.0));
        }, 0.44);
        return <StudioDividerLayer>[
          StudioDividerLayer(path: back, opacity: 0.25),
          StudioDividerLayer(path: mid, opacity: 0.50),
          StudioDividerLayer(path: front, opacity: 1.0),
        ];

      case 5: // Drops
        return <StudioDividerLayer>[
          StudioDividerLayer(
            path: wrapContour((Path p) {
              const List<double> heights = <double>[
                0.78,
                0.46,
                0.96,
                0.62,
                0.86,
                0.52,
              ];
              final int drops = heights.length;
              final double segW = 1.0 / drops;
              for (int i = 0; i < drops; i++) {
                final double u0 = i * segW;
                final double u1 = (i + 1) * segW;
                final double uMid = (u0 + u1) * 0.5;
                final double amp = heights[i];
                p.cubicTo(
                  xAt(u0 + segW * 0.24),
                  yAt(0.14),
                  xAt(uMid - segW * 0.22),
                  yAt(amp),
                  xAt(uMid),
                  yAt(amp),
                );
                p.cubicTo(
                  xAt(uMid + segW * 0.22),
                  yAt(amp),
                  xAt(u1 - segW * 0.24),
                  yAt(0.14),
                  xAt(u1),
                  yAt(0.14),
                );
              }
            }, 0.14),
          ),
        ];

      case 6: // Curve
        return <StudioDividerLayer>[
          StudioDividerLayer(
            path: wrapContour((Path p) {
              p.quadraticBezierTo(xAt(0.5), yAt(2.0), xAt(1.0), yAt(0.0));
            }, 0.0),
          ),
        ];

      case 7: // Waves Brush (multi-layer)
        Path brushLayer(List<Offset> pts) {
          return wrapContour((Path p) {
            for (int i = 1; i < pts.length; i++) {
              final Offset prev = pts[i - 1];
              final Offset curr = pts[i];
              final double midU = (prev.dx + curr.dx) * 0.5;
              p.quadraticBezierTo(
                xAt(prev.dx),
                yAt(prev.dy),
                xAt(midU),
                yAt((prev.dy + curr.dy) * 0.5),
              );
            }
            p.lineTo(xAt(pts.last.dx), yAt(pts.last.dy));
          }, pts.first.dy);
        }

        const List<Offset> bBack = <Offset>[
          Offset(0.00, 0.48),
          Offset(0.12, 0.94),
          Offset(0.24, 0.56),
          Offset(0.38, 0.98),
          Offset(0.52, 0.42),
          Offset(0.68, 0.88),
          Offset(0.84, 0.44),
          Offset(1.00, 0.72),
        ];
        const List<Offset> bMid = <Offset>[
          Offset(0.00, 0.34),
          Offset(0.16, 0.74),
          Offset(0.30, 0.38),
          Offset(0.46, 0.82),
          Offset(0.60, 0.28),
          Offset(0.76, 0.68),
          Offset(0.90, 0.28),
          Offset(1.00, 0.52),
        ];
        const List<Offset> bFront = <Offset>[
          Offset(0.00, 0.22),
          Offset(0.14, 0.52),
          Offset(0.28, 0.24),
          Offset(0.44, 0.58),
          Offset(0.58, 0.16),
          Offset(0.74, 0.46),
          Offset(0.88, 0.18),
          Offset(1.00, 0.34),
        ];

        return <StudioDividerLayer>[
          StudioDividerLayer(path: brushLayer(bBack), opacity: 0.28),
          StudioDividerLayer(path: brushLayer(bMid), opacity: 0.54),
          StudioDividerLayer(path: brushLayer(bFront), opacity: 1.0),
        ];

      case 8: // Pyramids
        final int count = (w / (bh * 1.15)).round().clamp(4, 14);
        final double stepU = 1.0 / count;
        return <StudioDividerLayer>[
          StudioDividerLayer(
            path: wrapContour((Path p) {
              for (int i = 0; i < count; i++) {
                final double uMid = (i + 0.5) * stepU;
                final double uEnd = (i + 1) * stepU;
                p
                  ..lineTo(xAt(uMid), yAt(1.0))
                  ..lineTo(xAt(uEnd), yAt(0.0));
              }
            }, 0.0),
          ),
        ];

      case 9: // Tilt
        return <StudioDividerLayer>[
          StudioDividerLayer(
            path: wrapContour((Path p) {
              p.lineTo(xAt(1.0), yAt(0.0));
            }, 0.96),
          ),
        ];

      case 10: // Split
        return <StudioDividerLayer>[
          StudioDividerLayer(
            path: wrapContour((Path p) {
              p
                ..quadraticBezierTo(xAt(0.32), yAt(0.08), xAt(0.5), yAt(0.0))
                ..quadraticBezierTo(xAt(0.68), yAt(0.08), xAt(1.0), yAt(1.0));
            }, 1.0),
          ),
        ];

      case 11: // Triangle Asym
        return <StudioDividerLayer>[
          StudioDividerLayer(
            path: wrapContour((Path p) {
              p
                ..lineTo(xAt(0.28), yAt(1.0))
                ..lineTo(xAt(1.0), yAt(0.0));
            }, 0.0),
          ),
        ];

      case 12: // Waves Pattern
        const int cycles = 4;
        const double segU = 1.0 / cycles;
        return <StudioDividerLayer>[
          StudioDividerLayer(
            path: wrapContour((Path p) {
              for (int i = 0; i < cycles; i++) {
                final double u0 = i * segU;
                final double uMid = u0 + segU * 0.5;
                final double u1 = u0 + segU;
                p.cubicTo(
                  xAt(u0 + segU * 0.18),
                  yAt(0.95),
                  xAt(uMid - segU * 0.18),
                  yAt(0.95),
                  xAt(uMid),
                  yAt(0.52),
                );
                p.cubicTo(
                  xAt(uMid + segU * 0.18),
                  yAt(0.10),
                  xAt(u1 - segU * 0.18),
                  yAt(0.10),
                  xAt(u1),
                  yAt(0.52),
                );
              }
            }, 0.52),
          ),
        ];

      case 13: // Book
        return <StudioDividerLayer>[
          StudioDividerLayer(
            path: wrapContour((Path p) {
              p.cubicTo(
                xAt(0.16),
                yAt(1.05),
                xAt(0.38),
                yAt(0.96),
                xAt(0.50),
                yAt(0.20),
              );
              p.cubicTo(
                xAt(0.62),
                yAt(0.96),
                xAt(0.84),
                yAt(1.05),
                xAt(1.00),
                yAt(0.16),
              );
            }, 0.16),
          ),
        ];

      case 14: // Clouds (multi-layer)
        Path cloudLayer(List<double> crests) {
          final int n = crests.length;
          final double segU = 1.0 / n;
          return wrapContour((Path p) {
            for (int i = 0; i < n; i++) {
              final double u0 = i * segU;
              final double u1 = (i + 1) * segU;
              final double peak = crests[i];
              p.cubicTo(
                xAt(u0 + segU * 0.15),
                yAt(peak * 1.12),
                xAt(u1 - segU * 0.15),
                yAt(peak * 1.12),
                xAt(u1),
                yAt(0.16),
              );
            }
          }, 0.16);
        }

        return <StudioDividerLayer>[
          StudioDividerLayer(
            path: cloudLayer(const <double>[
              0.62,
              0.88,
              0.72,
              0.96,
              0.68,
              0.84,
              0.58,
            ]),
            opacity: 0.28,
          ),
          StudioDividerLayer(
            path: cloudLayer(const <double>[
              0.48,
              0.72,
              0.86,
              0.62,
              0.78,
              0.54,
            ]),
            opacity: 0.54,
          ),
          StudioDividerLayer(
            path: cloudLayer(const <double>[
              0.36,
              0.56,
              0.44,
              0.64,
              0.48,
              0.58,
              0.34,
            ]),
            opacity: 1.0,
          ),
        ];

      case 15: // Zigzag
        final int teeth = (w / (bh * 0.62)).round().clamp(10, 28);
        final double stepU = 1.0 / teeth;
        return <StudioDividerLayer>[
          StudioDividerLayer(
            path: wrapContour((Path p) {
              for (int i = 0; i < teeth; i++) {
                final double uMid = (i + 0.5) * stepU;
                final double uEnd = (i + 1) * stepU;
                p
                  ..lineTo(xAt(uMid), yAt(0.95))
                  ..lineTo(xAt(uEnd), yAt(0.08));
              }
            }, 0.08),
          ),
        ];

      case 16: // Mountains (multi-layer)
        Path ridge(List<Offset> pts) {
          return wrapContour((Path p) {
            for (int i = 1; i < pts.length; i++) {
              p.lineTo(xAt(pts[i].dx), yAt(pts[i].dy));
            }
          }, pts.first.dy);
        }

        const List<Offset> mBack = <Offset>[
          Offset(0.00, 0.28),
          Offset(0.14, 0.84),
          Offset(0.28, 0.46),
          Offset(0.46, 1.00),
          Offset(0.62, 0.50),
          Offset(0.78, 0.92),
          Offset(0.90, 0.48),
          Offset(1.00, 0.66),
        ];
        const List<Offset> mMid = <Offset>[
          Offset(0.00, 0.18),
          Offset(0.18, 0.64),
          Offset(0.32, 0.34),
          Offset(0.52, 0.78),
          Offset(0.68, 0.36),
          Offset(0.84, 0.72),
          Offset(1.00, 0.30),
        ];
        const List<Offset> mFront = <Offset>[
          Offset(0.00, 0.10),
          Offset(0.12, 0.42),
          Offset(0.24, 0.22),
          Offset(0.40, 0.54),
          Offset(0.58, 0.24),
          Offset(0.74, 0.50),
          Offset(0.88, 0.20),
          Offset(1.00, 0.36),
        ];

        return <StudioDividerLayer>[
          StudioDividerLayer(path: ridge(mBack), opacity: 0.26),
          StudioDividerLayer(path: ridge(mMid), opacity: 0.54),
          StudioDividerLayer(path: ridge(mFront), opacity: 1.0),
        ];

      case 17: // Curve Asym
        return <StudioDividerLayer>[
          StudioDividerLayer(
            path: wrapContour((Path p) {
              p.cubicTo(
                xAt(0.14),
                yAt(1.08),
                xAt(0.42),
                yAt(1.02),
                xAt(1.0),
                yAt(0.0),
              );
            }, 0.0),
          ),
        ];

      case 18: // Split Inverted
        return <StudioDividerLayer>[
          StudioDividerLayer(
            path: wrapContour((Path p) {
              p
                ..quadraticBezierTo(xAt(0.32), yAt(0.92), xAt(0.5), yAt(1.0))
                ..quadraticBezierTo(xAt(0.68), yAt(0.92), xAt(1.0), yAt(0.0));
            }, 0.0),
          ),
        ];

      default:
        return const <StudioDividerLayer>[];
    }
  }
}

/// Paints any of the 18 Image #33 section dividers (including multi-opacity
/// layers for `Fan Opacity`, `Tilt Opacity`, `Waves Brush`, `Clouds`, and
/// `Mountains`) anchored on the top or bottom edge of its canvas.
class StudioSectionDividerPainter extends CustomPainter {
  const StudioSectionDividerPainter({
    this.dividerIndex = 1,
    this.edge = 0,
    this.bandHeight = 48.0,
    this.color = const Color(0xFF0F141B),
    this.secondaryColor,
    this.flipX = false,
    this.strokeGlowColor,
    this.strokeWidth = 0.0,
  });

  /// 1-based divider ID (`1..18`), `0` draws nothing.
  final int dividerIndex;

  /// `0` = bottom edge, `1` = top edge.
  final int edge;

  /// Vertical height of the divider band in logical pixels.
  final double bandHeight;

  /// Primary fill color for the divider shape.
  final Color color;

  /// Optional gradient blend target color across the band height.
  final Color? secondaryColor;

  /// Mirrors the divider horizontally.
  final bool flipX;

  /// Optional neon/crisp rim stroke color along the divider edge.
  final Color? strokeGlowColor;

  /// Optional rim stroke width (requires [strokeGlowColor]).
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (dividerIndex <= 0 || size.isEmpty) return;

    final double bh = bandHeight.clamp(0.0, size.height);
    if (bh <= 0.5) return;

    final List<StudioDividerLayer> layers =
        StudioDividerPathBuilder.buildLayers(
          dividerIndex: dividerIndex,
          size: size,
          bandHeight: bh,
          edge: edge,
          flipX: flipX,
        );
    if (layers.isEmpty) return;

    final Rect bandRect = edge == 1
        ? Rect.fromLTWH(0, 0, size.width, bh)
        : Rect.fromLTWH(0, size.height - bh, size.width, bh);

    for (final StudioDividerLayer layer in layers) {
      final Paint fillPaint = Paint()..style = PaintingStyle.fill;
      final Color layerColor = color.withValues(
        alpha: (color.a * layer.opacity).clamp(0.0, 1.0),
      );
      if (secondaryColor != null) {
        final Color layerSec = secondaryColor!.withValues(
          alpha: (secondaryColor!.a * layer.opacity).clamp(0.0, 1.0),
        );
        fillPaint.shader = LinearGradient(
          begin: edge == 1 ? Alignment.topCenter : Alignment.bottomCenter,
          end: edge == 1 ? Alignment.bottomCenter : Alignment.topCenter,
          colors: <Color>[layerColor, layerSec],
        ).createShader(bandRect);
      } else {
        fillPaint.color = layerColor;
      }
      canvas.drawPath(layer.path, fillPaint);
    }

    if (strokeGlowColor != null && strokeWidth > 0.05) {
      final double sw = strokeWidth.clamp(0.5, 8.0);
      canvas.drawPath(
        layers.last.path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = sw
          ..strokeJoin = StrokeJoin.round
          ..color = strokeGlowColor!,
      );
    }
  }

  @override
  bool shouldRepaint(covariant StudioSectionDividerPainter oldDelegate) {
    return oldDelegate.dividerIndex != dividerIndex ||
        oldDelegate.edge != edge ||
        oldDelegate.bandHeight != bandHeight ||
        oldDelegate.color != color ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.flipX != flipX ||
        oldDelegate.strokeGlowColor != strokeGlowColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Clips a child widget's top (`edge = 1`) or bottom (`edge = 0`) boundary
/// using any of the 18 [StudioDividerPathBuilder] section divider profiles.
class StudioDividerClipper extends CustomClipper<Path> {
  const StudioDividerClipper({
    this.dividerIndex = 1,
    this.edge = 0,
    this.bandHeight = 48.0,
    this.flipX = false,
  });

  /// 1-based divider ID (`1..18`).
  final int dividerIndex;

  /// `0` = bottom edge clipped, `1` = top edge clipped.
  final int edge;

  /// Vertical height of the carved divider contour.
  final double bandHeight;

  /// Mirrors the divider contour horizontally.
  final bool flipX;

  @override
  Path getClip(Size size) {
    return StudioDividerPathBuilder.buildClipPath(
      dividerIndex: dividerIndex,
      size: size,
      bandHeight: bandHeight,
      edge: edge,
      flipX: flipX,
    );
  }

  @override
  bool shouldReclip(covariant StudioDividerClipper oldClipper) {
    return oldClipper.dividerIndex != dividerIndex ||
        oldClipper.edge != edge ||
        oldClipper.bandHeight != bandHeight ||
        oldClipper.flipX != flipX;
  }
}
