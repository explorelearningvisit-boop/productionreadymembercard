import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../studio_editor/studio_editor.dart';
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
    final frame = Container(
      height: height,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF151E16), Color(0xFF0C130D)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withOpacity(0.18), width: 1.4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
          BoxShadow(
            color: Color(0x1AC6FF32),
            blurRadius: 1.5,
            offset: Offset(0, -0.8),
          ),
        ],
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
                            : MemberTheme.ink,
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
                              : MemberTheme.muted,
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
    final card = Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 2.5 : 4.0,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF151E16),
            Color.lerp(const Color(0xFF101811), tint, 0.10)!,
            Color.lerp(const Color(0xFF0E1610), tint, 0.18)!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.10), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 8,
            offset: const Offset(0, 2.5),
          ),
          const BoxShadow(
            color: Color(0xAAFFFFFF),
            blurRadius: 1.5,
            offset: Offset(0, -0.5),
          ),
        ],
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
                                : MemberTheme.ink.withOpacity(0.78),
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
                                  : MemberTheme.ink,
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
                      style: const TextStyle(
                        color: MemberTheme.muted,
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
    super.key,
  });

  final List<List<double>> series;
  final List<Color> colors;
  final double minY;
  final double maxY;
  final bool showGrid;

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
          curveSmoothness: 0.22,
          color: colors[i % colors.length],
          barWidth: 2.5,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            getDotPainter: (spot, percent, barData, index) =>
                FlDotCirclePainter(
                  radius: 2.5,
                  color: Colors.white,
                  strokeWidth: 1.8,
                  strokeColor: colors[i % colors.length],
                ),
          ),
          belowBarData: BarAreaData(
            show: i == 0,
            gradient: LinearGradient(
              colors: [
                colors[i % colors.length].withOpacity(0.26),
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
              style: const TextStyle(
                color: MemberTheme.ink,
                fontSize: 14,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
            Text(
              centerLabel,
              style: const TextStyle(
                color: MemberTheme.muted,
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
