import 'package:flutter/material.dart';

import '../theme/member_theme.dart';
import '../data/dashboard_campaigns.dart';
import 'ad_motion.dart';
import 'sponsored_campaign.dart';
import 'perspective_tilt.dart';


class DashboardPanel extends StatelessWidget {
  const DashboardPanel({
    required this.child,
    this.color = MemberTheme.glass,
    this.gradient,
    this.borderColor = MemberTheme.glassEdge,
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
  final double radius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool perspective;

  @override
  Widget build(BuildContext context) {
    final panel = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? color : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor.withOpacity(0.9), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120F0B07),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
          BoxShadow(
            color: Color(0xBFFFFFFF),
            blurRadius: 1,
            offset: Offset(0, -1),
          ),
        ],
      ),
      child: child,
    );
    final content = onTap == null
        ? panel
        : Material(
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
          );
    if (!perspective) return content;
    return PerspectiveTilt(
      maxTiltRadians: 0.042,
      child: content,
    );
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
    this.trend,
    this.trendColor,
    this.valueColor = MemberTheme.ink,
    this.compact = false,
    this.selected = false,
    this.selectionColor = MemberTheme.emerald,
    this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final String note;
  final Color color;
  final String asset;
  final DashboardCampaign campaign;
  final String? trend;
  final Color? trendColor;
  final Color valueColor;
  final bool compact;
  final bool selected;
  final Color selectionColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final radius = BorderRadius.circular(14);
    return PerspectiveTilt(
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
          hoverColor: Colors.white.withOpacity(0.10),
          focusColor: Colors.white.withOpacity(0.14),
          child: AnimatedContainer(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            clipBehavior: Clip.antiAlias,
            padding: EdgeInsets.fromLTRB(4, compact ? 3 : 4, 4, 3),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color.lerp(color, Colors.white, 0.26)!, color],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: radius,
              border: Border.all(
                color: selected ? selectionColor : Colors.white,
                width: selected ? 1.8 : 1.1,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x160D0905),
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
                BoxShadow(
                  color: Color(0xBFFFFFFF),
                  blurRadius: 1,
                  offset: Offset(0, -1),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _fit(
                        label,
                        compact ? 9.5 : 10.8,
                        MemberTheme.ink,
                      ),
                    ),
                    if (trend != null) ...[
                      const SizedBox(width: 1),
                      Flexible(
                        child: _fit(
                          trend!,
                          compact ? 8 : 9,
                          trendColor ?? MemberTheme.green,
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: compact ? 1 : 2),
                _fit(value, compact ? 19.5 : 22.5, valueColor),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: AnimatedScale(
                      scale: selected ? 1.045 : 1,
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: ArtworkEntrance(
                        key: ValueKey('artwork-$label'),
                        motion: label == 'Attendance'
                            ? 0
                            : label == 'Workout'
                                ? 1
                                : label == 'Payment'
                                    ? 2
                                    : 3,
                        child: Image.asset(
                          asset,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                CampaignFooterLabel(
                  campaign: campaign,
                  compact: compact,
                ),
              ],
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
            fontWeight: FontWeight.w900,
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
      height: compact ? 15 : 20,
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 45,
            child: Text(label, maxLines: 1, style: TextStyle(
              color: MemberTheme.ink, fontSize: compact ? 10.5 : 11.5, fontWeight: FontWeight.w600,
            )),
          ),
          SizedBox(
            width: 19,
            child: Text(count, textAlign: TextAlign.end, style: TextStyle(
              color: MemberTheme.ink, fontSize: compact ? 10.5 : 11.5, fontWeight: FontWeight.w600,
            )),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: value.clamp(0.0, 1.0).toDouble(),
                minHeight: compact ? 6 : 8,
                backgroundColor: MemberTheme.raised,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 26,
            child: Text(percent, textAlign: TextAlign.end, style: TextStyle(
              color: MemberTheme.ink, fontSize: compact ? 10 : 11, fontWeight: FontWeight.w900,
            )),
          ),
        ],
      ),
    );
  }
}

class WeekdayLabel extends StatelessWidget {
  const WeekdayLabel(this.label, {this.compact = false, super.key});
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(label, style: TextStyle(
          color: MemberTheme.muted, fontSize: compact ? 10.5 : 11.5, fontWeight: FontWeight.w900,
        )),
      ),
    );
  }
}

class AttendanceDayCell extends StatelessWidget {
  const AttendanceDayCell(
    this.day, {
    this.color = MemberTheme.mint,
    this.selected = false,
    this.off = false,
    this.selectedColor = MemberTheme.emerald,
    this.height = 25,
    this.compact = false,
    super.key,
  });

  final String day;
  final Color color;
  final bool selected;
  final bool off;
  final Color selectedColor;
  final double height;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: height,
        margin: const EdgeInsets.symmetric(horizontal: 1.5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
          border: selected
              ? Border.all(color: selectedColor, width: 1.7)
              : Border.all(color: const Color(0xFFD7D0C6), width: 0.7),
          boxShadow: const [
            BoxShadow(
              color: Color(0x120D0905),
              blurRadius: 2,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                day,
                style: TextStyle(
                  color: MemberTheme.ink,
                  fontSize: compact ? 12 : 13,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (off)
                Text('OFF', style: TextStyle(
                  color: MemberTheme.muted, fontSize: compact ? 7.5 : 8.5, fontWeight: FontWeight.w600,
                )),
            ],
          ),
        ),
      ),
    );
  }
}