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
        border: Border.all(color: borderColor.withOpacity(0.92), width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1E0B0418),
            blurRadius: 5,
            offset: Offset(0, 2),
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
    this.cardAsset,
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
  final String value;
  final String note;
  final Color color;
  final List<Color>? gradientColors;
  final IconData? headerIcon;
  final Color? headerIconColor;
  final String asset;
  final String? cardAsset;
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
        [Color.lerp(color, Colors.white, 0.35)!, Colors.white, color];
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
            padding: cardAsset == null
                ? EdgeInsets.fromLTRB(4, compact ? 2 : 5, 4, 2)
                : EdgeInsets.zero,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: colors,
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: radius,
              border: Border.all(
                color: selected ? Colors.white : Colors.white.withOpacity(0.88),
                width: selected ? 1.8 : 1.1,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x220D0520),
                  blurRadius: 4,
                  offset: Offset(0, 1.5),
                ),
              ],
            ),
            child: cardAsset == null
                ? _standardBody(reduceMotion)
                : _cardBody(),
          ),
        ),
      ),
    );
  }

  Widget _standardBody(bool reduceMotion) {
    return Column(
      children: [
        _headerRow(),
        SizedBox(height: compact ? 1 : 2),
        _fit(value, compact ? 16.5 : 20.5, valueColor),
        if (!inlineTrend && trend != null) ...[
          SizedBox(height: compact ? 1 : 2),
          _trendPill(),
        ],
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 1),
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
                  alignment: Alignment.bottomCenter,
                  filterQuality: FilterQuality.high,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 1),
        CampaignFooterLabel(campaign: campaign, compact: compact),
      ],
    );
  }

  Widget _cardBody() {
    return Stack(
      fit: StackFit.expand,
      children: [
        ArtworkEntrance(
          key: ValueKey('artwork-$label'),
          motion: label == 'Attendance'
              ? 0
              : label == 'Workout'
              ? 1
              : label == 'Payment'
              ? 2
              : 3,
          child: Image.asset(
            cardAsset!,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.high,
          ),
        ),
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withOpacity(0.22),
                  Colors.white.withOpacity(0),
                ],
                stops: const [0, 0.5],
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(3, compact ? 3 : 5, 3, 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _headerRow(),
              SizedBox(height: compact ? 1 : 2),
              _fit(value, compact ? 16.5 : 20.5, valueColor),
              if (!inlineTrend && trend != null) ...[
                SizedBox(height: compact ? 1 : 2),
                _trendPill(),
              ],
            ],
          ),
        ),
        Positioned(
          left: 6,
          right: 6,
          bottom: compact ? 2 : 3,
          child: CampaignFooterLabel(
            campaign: campaign,
            compact: compact,
            bare: true,
          ),
        ),
      ],
    );
  }

  Widget _headerRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (headerIcon != null) ...[
          Icon(
            headerIcon,
            color: headerIconColor ?? valueColor,
            size: compact ? 10 : 12,
          ),
          const SizedBox(width: 2),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: MemberTheme.ink,
              fontSize: compact ? 9.5 : 10.5,
              height: 1,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (inlineTrend && trend != null) ...[
          const SizedBox(width: 2),
          Text(
            trend!,
            maxLines: 1,
            style: TextStyle(
              color: trendColor ?? MemberTheme.green,
              fontSize: compact ? 8.5 : 9.5,
              height: 1,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ],
    );
  }

  Widget _trendPill() {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 4 : 6,
        vertical: compact ? 1 : 1.5,
      ),
      decoration: BoxDecoration(
        color:
            trendPillColor ??
            (trendColor ?? MemberTheme.green).withOpacity(0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          trend!,
          maxLines: 1,
          style: TextStyle(
            color: trendColor ?? MemberTheme.green,
            fontSize: compact ? 7.8 : 8.8,
            height: 1,
            fontWeight: FontWeight.w900,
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
  const WeekdayLabel(this.label, {this.compact = false, super.key});
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            color: MemberTheme.muted,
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
