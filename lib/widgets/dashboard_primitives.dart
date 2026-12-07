import 'package:flutter/material.dart';

import '../theme/member_theme.dart';
import '../data/dashboard_campaigns.dart';
import 'ad_motion.dart';
import 'sponsored_campaign.dart';
import 'perspective_tilt.dart';
import 'spring_motion.dart';

class DashboardPanel extends StatelessWidget {
  const DashboardPanel({
    required this.child,
    this.color = MemberTheme.glass,
    this.gradient,
    this.borderColor = MemberTheme.glassEdge,
    this.borderWidth = 1.4,
    this.glowColor,
    this.radius = 14,
    this.padding = EdgeInsets.zero,
    this.onTap,
    this.perspective = false,
    super.key,
  });

  final Widget child;
  final Color color;
  final Gradient? gradient;
  final Color borderColor;
  final double borderWidth;
  final Color? glowColor;
  final double radius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool perspective;

  @override
  Widget build(BuildContext context) {
    final shadowTint = glowColor ?? const Color(0xFF4C7BE8);
    final panel = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? color : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor.withOpacity(0.95),
          width: borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: shadowTint.withOpacity(glowColor == null ? 0.16 : 0.34),
            blurRadius: glowColor == null ? 8 : 10,
            spreadRadius: glowColor == null ? 0 : 0.4,
            offset: const Offset(0, 2.5),
          ),
          const BoxShadow(
            color: Color(0x26FFFFFF),
            blurRadius: 1.5,
            offset: Offset(0, -0.5),
          ),
        ],
      ),
      child: child,
    );
    final content = onTap == null
        ? panel
        : SpringTapCard(
            onTap: onTap,
            borderRadius: BorderRadius.circular(radius),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(radius),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(radius),
                mouseCursor: SystemMouseCursors.click,
                hoverColor: Colors.white.withOpacity(0.10),
                focusColor: Colors.white.withOpacity(0.14),
                child: panel,
              ),
            ),
          );
    if (!perspective) return content;
    return PerspectiveTilt(maxTiltRadians: 0.042, child: content);
  }
}

class DashboardMetricTile extends StatelessWidget {
  const DashboardMetricTile({
    required this.label,
    required this.value,
    required this.note,
    required this.color,
    required this.campaign,
    required this.asset,
    this.displayLabel,
    this.gradientColors,
    this.headerIcon,
    this.headerIconColor,
    this.trend,
    this.trendColor,
    this.inlineTrend = false,
    this.trendPillColor,
    this.valueColor = MemberTheme.ink,
    this.compact = false,
    this.selected = false,
    this.selectionColor = MemberTheme.purple,
    this.onTap,
    super.key,
  });

  final String label;
  final String? displayLabel;
  final String value;
  final String note;
  final Color color;
  final List<Color>? gradientColors;
  final IconData? headerIcon;
  final Color? headerIconColor;
  final String asset;
  final DashboardCampaign campaign;
  final String? trend;
  final Color? trendColor;
  final bool inlineTrend;
  final Color? trendPillColor;
  final Color valueColor;
  final bool compact;
  final bool selected;
  final Color selectionColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final radius = BorderRadius.circular(14);
    final colors =
        gradientColors ??
        [
          Color.lerp(color, Colors.black, 0.55)!,
          Color.lerp(color, Colors.black, 0.84)!,
        ];
    final activeGlowColor = label == 'Payment'
        ? const Color(0xFF1967D2)
        : label == 'Workout'
        ? const Color(0xFF6B21D6)
        : valueColor;
    final metricMotion = label == 'Attendance'
        ? 0
        : label == 'Workout'
        ? 1
        : label == 'Payment'
        ? 2
        : 3;

    Widget buildHeaderRow() => Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (headerIcon != null) ...[
          Icon(
            headerIcon,
            color: headerIconColor ?? valueColor,
            size: compact ? 11.5 : 13.5,
          ),
          const SizedBox(width: 2.5),
        ],
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              displayLabel ?? label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                color: MemberTheme.ink,
                fontSize: compact ? 9.6 : 11.2,
                height: 1,
                fontWeight: label == 'Payment'
                    ? FontWeight.w800
                    : FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );

    Widget buildTrendBadge({required bool isInline}) => Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 4.8 : 6.0,
        vertical: compact ? 1.5 : 2.0,
      ),
      decoration: BoxDecoration(
        color:
            trendPillColor ??
            (trendColor ?? MemberTheme.green).withOpacity(0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: (trendColor ?? MemberTheme.green).withOpacity(0.28),
          width: 0.7,
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          trend!,
          maxLines: 1,
          style: TextStyle(
            color: trendColor ?? MemberTheme.green,
            fontSize: compact ? 7.6 : (isInline ? 8.6 : 8.6),
            height: 1,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );

    return SpringTapCard(
      onTap: onTap,
      borderRadius: radius,
      child: PerspectiveTilt(
        key: ValueKey('perspective-metric-${label.toLowerCase()}'),
        maxTiltRadians: 0.055,
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            key: ValueKey('metric-${label.toLowerCase()}-menu'),
            onTap: onTap,
            borderRadius: radius,
            mouseCursor: SystemMouseCursors.click,
            hoverColor: Colors.white.withOpacity(0.06),
            focusColor: Colors.white.withOpacity(0.10),
            child: LayoutBuilder(
              builder: (context, tileBox) {
                final w = tileBox.maxWidth;
                final h = tileBox.maxHeight;
                final base = colors.first;
                return Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: colors,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: radius,
                    border: Border.all(
                      color: selected
                          ? activeGlowColor.withOpacity(0.85)
                          : const Color(0xFF25321F),
                      width: selected ? 1.6 : 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.55),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                      if (selected)
                        BoxShadow(
                          color: activeGlowColor.withOpacity(0.20),
                          blurRadius: 12,
                          spreadRadius: 0.5,
                        ),
                    ],
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // The product cut-out gets its own right-hand zone and
                      // bleeds past the tile edge. A scrim then fades it into
                      // the glass before it can ever reach the value type.
                      Positioned(
                        right: -w * 0.13,
                        bottom: -h * 0.08,
                        width: w * 0.9,
                        height: h * 0.74,
                        child: IgnorePointer(
                          child: Opacity(
                            opacity: selected ? 1.0 : 0.9,
                            child: ArtworkEntrance(
                              key: ValueKey('artwork-$label'),
                              motion: metricMotion,
                              child: Image.asset(
                                asset,
                                fit: BoxFit.contain,
                                alignment: Alignment.bottomRight,
                                filterQuality: FilterQuality.high,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: radius,
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                stops: const [0.0, 0.54, 1.0],
                                colors: [
                                  base.withOpacity(0.97),
                                  base.withOpacity(0.62),
                                  base.withOpacity(0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (selected)
                        Positioned(
                          top: 0,
                          left: 14,
                          right: 14,
                          child: Container(
                            height: 2.0,
                            decoration: BoxDecoration(
                              color: activeGlowColor,
                              borderRadius: BorderRadius.circular(99),
                              boxShadow: [
                                BoxShadow(
                                  color: activeGlowColor.withOpacity(0.55),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                        ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          compact ? 5.5 : 6.5,
                          compact ? 4.5 : 5.5,
                          compact ? 4 : 5,
                          compact ? 4 : 5,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            buildHeaderRow(),
                            SizedBox(height: compact ? 1.5 : 2.5),
                            _fit(
                              value,
                              label == 'Payment'
                                  ? compact
                                        ? 18.0
                                        : 22.5
                                  : compact
                                  ? 17.0
                                  : 21.5,
                              valueColor,
                            ),
                            const Spacer(),
                            if (trend != null)
                              Center(child: buildTrendBadge(isInline: true)),
                            SizedBox(height: compact ? 1.5 : 2.5),
                            CampaignFooterLabel(
                              campaign: campaign,
                              compact: compact,
                              onDark: true,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _fit(String text, double size, Color color) {
    return SizedBox(
      width: double.infinity,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          maxLines: 1,
          style: TextStyle(
            color: color,
            fontSize: size,
            height: 1,
            fontWeight: label == 'Payment' ? FontWeight.w900 : FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class AttendanceLegend extends StatelessWidget {
  const AttendanceLegend({
    required this.color,
    required this.label,
    required this.count,
    required this.percent,
    this.compact = false,
    super.key,
  });

  final Color color;
  final String label;
  final String count;
  final String percent;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final value = (double.tryParse(percent.replaceAll('%', '')) ?? 0) / 100;
    return SizedBox(
      height: compact ? 15 : 18,
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: color.withOpacity(0.45), blurRadius: 2),
              ],
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 44,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: MemberTheme.ink,
                fontSize: compact ? 10 : 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(
            width: 17,
            child: Text(
              count,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: MemberTheme.ink,
                fontSize: compact ? 10 : 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: value.clamp(0.0, 1.0).toDouble(),
                minHeight: compact ? 6 : 7.5,
                backgroundColor: color.withOpacity(0.18),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 26,
            child: Text(
              percent,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: MemberTheme.ink,
                fontSize: compact ? 9.5 : 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class WeekdayLabel extends StatelessWidget {
  const WeekdayLabel(
    this.label, {
    this.compact = false,
    this.textColor,
    super.key,
  });
  final String label;
  final bool compact;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            color: textColor ?? MemberTheme.muted,
            fontSize: compact ? 9.5 : 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class AttendanceDayCell extends StatelessWidget {
  const AttendanceDayCell(
    this.day, {
    this.color = MemberTheme.mint,
    this.textColor,
    this.selected = false,
    this.off = false,
    this.selectedColor = MemberTheme.purple,
    this.height = 25,
    this.compact = false,
    super.key,
  });

  final String day;
  final Color color;
  final Color? textColor;
  final bool selected;
  final bool off;
  final Color selectedColor;
  final double height;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (day.isEmpty) {
      return Expanded(child: SizedBox(height: height));
    }
    return Expanded(
      child: Container(
        height: height,
        margin: const EdgeInsets.symmetric(horizontal: 1.5, vertical: 1),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
          border: selected
              ? Border.all(color: selectedColor, width: 1.8)
              : Border.all(color: Colors.white.withOpacity(0.65), width: 0.7),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                day,
                style: TextStyle(
                  color: textColor ?? MemberTheme.ink,
                  fontSize: compact ? 11.5 : 12.5,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (off)
                Text(
                  'OFF',
                  style: TextStyle(
                    color: MemberTheme.muted,
                    fontSize: compact ? 7 : 8,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
