import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../studio_editor/studio_editor.dart';
import '../theme/dashboard_glass_surface.dart';
import '../theme/member_theme.dart';

class GlassChartFrame extends StatelessWidget {
  const GlassChartFrame({
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
    this.height,
    this.studioId,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? trailing;
  final double? height;
  final String? studioId;

  @override
  Widget build(BuildContext context) {
    final dbg = LayoutDebugController.instance;
    final titleId = studioId == null ? null : '$studioId:Title';
    final subId = studioId == null ? null : '$studioId:Sub';
    final titleOv = titleId == null
        ? const ElementOverride()
        : dbg.overrideFor(titleId);
    final subOv = subId == null
        ? const ElementOverride()
        : dbg.overrideFor(subId);
    if (titleId != null) dbg.registerElement(titleId);
    if (subId != null) dbg.registerElement(subId);
    final surface = DashboardSurfacePalette.resolve();
    final frame = Container(
      height: height,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        gradient: surface.subCardGradient(),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: surface.borderColor, width: 1.4),
        boxShadow: MemberTheme.neuSoftShadows,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titleId == null
                          ? title
                          : dbg.effectiveText(titleId, title),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: titleOv.textColorValue != null
                            ? Color(titleOv.textColorValue!)
                            : surface.ink,
                        fontSize: 12 + titleOv.fontSizeDelta,
                        fontWeight:
                            titleOv.resolvedFontWeight ?? FontWeight.w800,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subId == null
                            ? subtitle!
                            : dbg.effectiveText(subId, subtitle!),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: subOv.textColorValue != null
                              ? Color(subOv.textColorValue!)
                              : surface.muted,
                          fontSize: 9 + subOv.fontSizeDelta,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 4),
          Expanded(child: child),
        ],
      ),
    );
    if (studioId == null) return frame;
    return DebugBoundsTag(
      label: studioId!,
      radius: 15,
      fontSize: 12,
      isGraphic: true,
      color: const Color(0xFF0EA5E9),
      child: frame,
    );
  }
}

class GlassMetricCard extends StatelessWidget {
  const GlassMetricCard({
    required this.label,
    required this.value,
    required this.icon,
    this.tint = MemberTheme.purple,
    this.caption,
    this.badge,
    this.badgeColor = MemberTheme.emerald,
    this.compact = false,
    this.studioId,
    super.key,
  });

  final String label;
  final String value;
  final String? caption;
  final String? badge;
  final Color badgeColor;
  final IconData icon;
  final Color tint;
  final bool compact;
  final String? studioId;

  @override
  Widget build(BuildContext context) {
    final dbg = LayoutDebugController.instance;
    final labelId = studioId == null ? null : '$studioId:Label';
    final valueId = studioId == null ? null : '$studioId:Val';
    final labelOv = labelId == null
        ? const ElementOverride()
        : dbg.overrideFor(labelId);
    final valueOv = valueId == null
        ? const ElementOverride()
        : dbg.overrideFor(valueId);
    if (labelId != null) dbg.registerElement(labelId);
    if (valueId != null) dbg.registerElement(valueId);
    final surface = DashboardSurfacePalette.resolve();
    final card = Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 2.5 : 4.0,
      ),
      decoration: BoxDecoration(
        gradient: surface.subCardGradient(tint: tint, tintStrength: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: surface.borderColor, width: 1.2),
        boxShadow: MemberTheme.neuSoftShadows,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Align(
          alignment: Alignment.centerLeft,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: constraints.maxWidth.isFinite ? constraints.maxWidth : 120,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Container(
                        width: compact ? 14 : 17,
                        height: compact ? 14 : 17,
                        decoration: BoxDecoration(
                          color: tint.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(5.5),
                          border: Border.all(
                            color: tint.withOpacity(0.28),
                            width: 0.8,
                          ),
                        ),
                        child: Icon(
                          icon,
                          size: compact ? 9.5 : 11,
                          color: tint,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          labelId == null
                              ? label
                              : dbg.effectiveText(labelId, label),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: labelOv.textColorValue != null
                                ? Color(labelOv.textColorValue!)
                                : surface.ink.withOpacity(0.84),
                            fontSize:
                                (compact ? 8.0 : 9.0) + labelOv.fontSizeDelta,
                            height: 1.05,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: compact ? 1.5 : 2.0),
                  Row(
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            valueId == null
                                ? value
                                : dbg.effectiveText(valueId, value),
                            style: TextStyle(
                              color: valueOv.textColorValue != null
                                  ? Color(valueOv.textColorValue!)
                                  : surface.ink,
                              fontSize:
                                  (compact ? 14.5 : 17.5) +
                                  valueOv.fontSizeDelta,
                              height: 1,
                              fontWeight:
                                  valueOv.resolvedFontWeight ?? FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 4),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: compact ? 5 : 6.5,
                                vertical: compact ? 1.5 : 2.0,
                              ),
                              decoration: BoxDecoration(
                                color: badgeColor,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                badge!,
                                maxLines: 1,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: compact ? 7.8 : 8.6,
                                  height: 1,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (caption != null && !compact) ...[
                    const SizedBox(height: 1.0),
                    Text(
                      caption!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: surface.muted,
                        fontSize: 7.6,
                        height: 1.05,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (studioId == null) return card;
    return DebugBoundsTag(
      label: studioId!,
      radius: 14,
      fontSize: compact ? 14.5 : 17.5,
      isGraphic: true,
      color: const Color(0xFF7C3AED),
      child: card,
    );
  }
}

class GlassLineChart extends StatelessWidget {
  const GlassLineChart({
    required this.series,
    required this.colors,
    this.minY = 0,
    this.maxY = 100,
    this.showGrid = true,
    this.referenceY,
    this.referenceLabel,
    this.referenceColor = const Color(0xFFF59E0B),
    this.bandStartX,
    this.bandEndX,
    this.bandColor = const Color(0xFF7C3AED),
    this.lowThreshold,
    this.lowColor = const Color(0xFFEF4444),
    this.peakIndex,
    this.peakColor = const Color(0xFFEAB308),
    super.key,
  });

  final List<List<double>> series;
  final List<Color> colors;
  final double minY;
  final double maxY;
  final bool showGrid;
  final double? referenceY;
  final String? referenceLabel;
  final Color referenceColor;
  final double? bandStartX;
  final double? bandEndX;
  final Color bandColor;
  final double? lowThreshold;
  final Color lowColor;
  final int? peakIndex;
  final Color peakColor;

  @override
  Widget build(BuildContext context) {
    final lines = <LineChartBarData>[
      for (var i = 0; i < series.length; i++)
        LineChartBarData(
          spots: [
            for (var x = 0; x < series[i].length; x++)
              FlSpot(x.toDouble(), series[i][x]),
          ],
          isCurved: true,
          curveSmoothness: 0.24,
          color: colors[i % colors.length],
          barWidth: 2.5,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, barData, index) {
              final isLow = lowThreshold != null && spot.y <= lowThreshold!;
              final isPeak = i == 0 && peakIndex != null && index == peakIndex;
              final stroke = isLow
                  ? lowColor
                  : isPeak
                  ? peakColor
                  : colors[i % colors.length];
              return FlDotCirclePainter(
                radius: isPeak ? 3.5 : (isLow ? 3.0 : 2.3),
                color: isLow ? lowColor : Colors.white,
                strokeWidth: isPeak ? 2.2 : 1.7,
                strokeColor: stroke,
              );
            },
          ),
          belowBarData: BarAreaData(
            show: i == 0,
            gradient: LinearGradient(
              colors: [
                colors[i % colors.length].withOpacity(0.28),
                colors[i % colors.length].withOpacity(0.02),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
    ];
    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        lineBarsData: lines,
        extraLinesData: referenceY != null
            ? ExtraLinesData(
                horizontalLines: [
                  HorizontalLine(
                    y: referenceY!,
                    color: referenceColor.withOpacity(0.85),
                    strokeWidth: 1.4,
                    dashArray: [5, 4],
                    label: referenceLabel != null
                        ? HorizontalLineLabel(
                            show: true,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 4, bottom: 2),
                            style: TextStyle(
                              color: referenceColor,
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                            ),
                            labelResolver: (_) => referenceLabel!,
                          )
                        : null,
                  ),
                ],
              )
            : null,
        rangeAnnotations: (bandStartX != null && bandEndX != null)
            ? RangeAnnotations(
                verticalRangeAnnotations: [
                  VerticalRangeAnnotation(
                    x1: bandStartX!,
                    x2: bandEndX!,
                    color: bandColor.withOpacity(0.11),
                  ),
                ],
              )
            : null,
        gridData: FlGridData(
          show: showGrid,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: MemberTheme.glassEdge.withOpacity(0.6),
            strokeWidth: 0.7,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(show: false),
        lineTouchData: LineTouchData(
          enabled: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (spots) => spots
                .map(
                  (spot) => LineTooltipItem(
                    spot.y.toStringAsFixed(0),
                    const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }
}

class GlassBarChart extends StatelessWidget {
  const GlassBarChart({
    required this.values,
    required this.color,
    this.highlightIndex,
    this.maxY,
    super.key,
  });

  final List<double> values;
  final Color color;
  final int? highlightIndex;
  final double? maxY;

  @override
  Widget build(BuildContext context) {
    final maximum =
        maxY ??
        (values.isEmpty ? 1 : values.reduce((a, b) => a > b ? a : b) * 1.2);
    return BarChart(
      BarChartData(
        minY: 0,
        maxY: maximum,
        barGroups: [
          for (var i = 0; i < values.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: values[i],
                  width: 13,
                  gradient: LinearGradient(
                    colors: [
                      i == highlightIndex ? MemberTheme.green : color,
                      (i == highlightIndex ? MemberTheme.green : color)
                          .withOpacity(0.55),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: maximum,
                    color: MemberTheme.glassEdge.withOpacity(0.28),
                  ),
                ),
              ],
            ),
        ],
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: MemberTheme.glassEdge.withOpacity(0.45),
            strokeWidth: 0.6,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(show: false),
        barTouchData: BarTouchData(enabled: true),
      ),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }
}

class GlassDonutChart extends StatelessWidget {
  const GlassDonutChart({
    required this.values,
    required this.colors,
    required this.centerLabel,
    required this.centerValue,
    super.key,
  });

  final List<double> values;
  final List<Color> colors;
  final String centerLabel;
  final String centerValue;

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    return Stack(
      alignment: Alignment.center,
      children: [
        PieChart(
          PieChartData(
            sections: [
              for (var i = 0; i < values.length; i++)
                PieChartSectionData(
                  value: values[i],
                  color: colors[i % colors.length],
                  radius: 12,
                  showTitle: false,
                ),
            ],
            sectionsSpace: 2,
            centerSpaceRadius: 24,
            startDegreeOffset: -90,
          ),
          duration: const Duration(milliseconds: 340),
          curve: Curves.easeOutCubic,
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              centerValue,
              style: TextStyle(
                color: surface.ink,
                fontSize: 14,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
            Text(
              centerLabel,
              style: TextStyle(
                color: surface.muted,
                fontSize: 7,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Owner b97: vitals circular gauges (Heart Rate / Calories / Water)
/// + Nutrition/Recovery info chips. Pastel Glass theme tokens only —
/// dashboard structure, graphics and geometry remain untouched.
class VitalsGaugeStrip extends StatelessWidget {
  const VitalsGaugeStrip({super.key});

  Widget _gauge({
    required DashboardSurfacePalette surface,
    required String gaugeKey,
    required double value,
    required Color color,
    required IconData icon,
    required String label,
    required String detail,
  }) {
    return Container(
      key: ValueKey(gaugeKey),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(
        gradient: surface.subCardGradient(tint: color, tintStrength: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: surface.borderColor),
        boxShadow: MemberTheme.neuSoftShadows,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 26,
            height: 26,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: value,
                  strokeWidth: 4.5,
                  backgroundColor: color.withOpacity(0.15),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
                Icon(icon, size: 11, color: color),
              ],
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: surface.muted,
                fontSize: 9,
                fontWeight: FontWeight.w700,
                height: 1,
              ),
            ),
          ),
          const SizedBox(height: 1),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              detail,
              maxLines: 1,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          maxLines: 1,
          style: TextStyle(
            color: fg,
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            height: 1,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: _gauge(
                surface: surface,
                gaugeKey: 'vitals-gauge-heart',
                value: 0.75,
                color: const Color(0xFFF04452),
                icon: Icons.favorite_rounded,
                label: 'Heart Rate',
                detail: '72 BPM',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _gauge(
                surface: surface,
                gaugeKey: 'vitals-gauge-calories',
                value: 0.75,
                color: const Color(0xFFF97316),
                icon: Icons.local_fire_department_rounded,
                label: 'Calories Burned',
                detail: '450/600 cal',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _gauge(
                surface: surface,
                gaugeKey: 'vitals-gauge-water',
                value: 0.75,
                color: const Color(0xFF3B82F6),
                icon: Icons.water_drop_rounded,
                label: 'Water Intake',
                detail: '6/8 glasses',
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: _chip(
                'Nutrition · 2400 cal',
                surface.isDarkSurface
                    ? const Color(0xFFF97316).withValues(alpha: 0.20)
                    : const Color(0xFFFFF1DE),
                surface.isDarkSurface
                    ? const Color(0xFFFDBA74)
                    : const Color(0xFFB45309),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _chip(
                'Recovery · Rest Day',
                surface.isDarkSurface
                    ? const Color(0xFF8B5CF6).withValues(alpha: 0.20)
                    : const Color(0xFFEFE9FB),
                surface.isDarkSurface
                    ? const Color(0xFFDDD6FE)
                    : const Color(0xFF6A5ACD),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
