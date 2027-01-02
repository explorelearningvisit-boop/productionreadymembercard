import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/dashboard_campaigns.dart';
import '../data/sample_member.dart';
import '../theme/dashboard_glass_surface.dart';
import '../theme/member_theme.dart';
import 'member_charts.dart';
import 'sponsored_campaign.dart';

/// Shared motivational banner from the 4-screen reference quartet
/// (Attendance gold, Workout blue, Body purple).
class MotivationCoachBanner extends StatelessWidget {
  const MotivationCoachBanner({
    required this.headline,
    required this.subtitle,
    required this.icon,
    required this.accent,
    this.compact = false,
    super.key,
  });

  final String headline;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 6 : 8,
      ),
      decoration: BoxDecoration(
        gradient: surface.subCardGradient(tint: accent, tintStrength: 0.22),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: surface.isDarkSurface
              ? accent.withValues(alpha: 0.50)
              : accent.withValues(alpha: 0.32),
          width: 1.2,
        ),
        boxShadow: MemberTheme.neuSoftShadows,
      ),
      child: Row(
        children: [
          Container(
            width: compact ? 28 : 34,
            height: compact ? 28 : 34,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [accent, Color.lerp(accent, Colors.black, 0.22)!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.26),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: compact ? 16 : 19),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  headline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: surface.ink,
                    fontSize: compact ? 10.5 : 11.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: surface.muted,
                    fontSize: compact ? 8.2 : 9.0,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.emoji_events_rounded,
            color: accent,
            size: compact ? 16 : 18,
          ),
        ],
      ),
    );
  }
}

/// Reusable compact 2-row or wrap KPI chip tile for analytics panels.
class MiniAnalyticsTile extends StatelessWidget {
  const MiniAnalyticsTile({
    required this.label,
    required this.value,
    required this.tint,
    this.subtitle,
    this.icon,
    this.compact = false,
    super.key,
  });

  final String label;
  final String value;
  final String? subtitle;
  final IconData? icon;
  final Color tint;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    final effectiveInk = surface.isDarkSurface
        ? Color.lerp(tint, Colors.white, 0.35)!
        : tint;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 5 : 6,
      ),
      decoration: BoxDecoration(
        gradient: surface.subCardGradient(tint: tint, tintStrength: 0.14),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: surface.isDarkSurface
              ? tint.withValues(alpha: 0.36)
              : surface.borderColor,
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: compact ? 11 : 12.5, color: effectiveInk),
                const SizedBox(width: 3),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: surface.muted,
                    fontSize: compact ? 7.6 : 8.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 1.5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: surface.ink,
              fontSize: compact ? 10.5 : 11.8,
              fontWeight: FontWeight.w900,
              height: 1.05,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 1),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: effectiveInk,
                fontSize: compact ? 7.2 : 7.8,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Attendance 12-Month Trend (Image 1 Screen 1 — Golden Attendance Glow):
/// Best 97% (Jan), Average 81%, Min 58% (Mar), Tracked 8 / 12mo.
class AttendanceTrendSection extends StatelessWidget {
  const AttendanceTrendSection({
    required this.compact,
    required this.accent,
    required this.rangeFilter,
    required this.values,
    required this.labels,
    super.key,
  });

  final bool compact;
  final Color accent;
  final Widget rangeFilter;
  final List<double> values;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    const amber = Color(0xFFF59E0B);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassChartFrame(
          title: '12-Month Attendance',
          subtitle: 'Nov 2025 – Oct 2026 • Sample preview',
          trailing: rangeFilter,
          height: compact ? 158 : 184,
          child: Column(
            children: [
              Expanded(
                child: GlassLineChart(
                  series: [values],
                  colors: const [amber],
                  minY: 40,
                  maxY: 105,
                  referenceY: 81,
                  referenceLabel: 'Avg 81%',
                  referenceColor: const Color(0xFF16A34A),
                  lowThreshold: 62,
                  lowColor: const Color(0xFFEF4444),
                  peakIndex: 0,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  for (final label in labels)
                    Expanded(
                      child: Center(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          style: TextStyle(
                            color: surface.muted,
                            fontSize: 7.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Best',
                value: '97%',
                subtitle: 'Jan peak',
                icon: Icons.emoji_events_rounded,
                tint: const Color(0xFF16A34A),
                compact: compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Average',
                value: '81%',
                subtitle: 'Steady',
                icon: Icons.analytics_rounded,
                tint: amber,
                compact: compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Min',
                value: '58%',
                subtitle: 'Mar dip',
                icon: Icons.arrow_downward_rounded,
                tint: const Color(0xFFEF4444),
                compact: compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Tracked',
                value: '8 / 12mo',
                subtitle: 'Demo sync',
                icon: Icons.calendar_today_rounded,
                tint: accent,
                compact: compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        MotivationCoachBanner(
          headline: 'Great Attendance! Stay Consistent',
          subtitle: 'You are maintaining 81% attendance across 25 active days',
          icon: Icons.event_available_rounded,
          accent: amber,
          compact: compact,
        ),
      ],
    );
  }
}

/// Workout Overview (Images 1, 3, 4, 5 merged cleanly without repetition):
/// 5-KPI summary strip + Daily Workout Trend (Minutes | Trend | Pattern toggle)
/// + Pattern Insight strip + Keep Pushing coach banner.
class WorkoutOverviewSection extends StatefulWidget {
  const WorkoutOverviewSection({
    required this.compact,
    required this.member,
    required this.palette,
    this.onOpenTrend,
    this.onOpenLog,
    super.key,
  });

  final bool compact;
  final MemberSample member;
  final MemberPlanPalette palette;
  final VoidCallback? onOpenTrend;
  final VoidCallback? onOpenLog;

  @override
  State<WorkoutOverviewSection> createState() => _WorkoutOverviewSectionState();
}

class _WorkoutOverviewSectionState extends State<WorkoutOverviewSection> {
  int _viewMode = 0; // 0: Minutes, 1: Trend, 2: Pattern

  static const _dailySeries = <double>[
    28,
    32,
    26,
    34,
    18,
    36,
    52,
    40,
    38,
    32,
    28,
    20,
    20,
    20,
    12,
    20,
    24,
    28,
    32,
    44,
    36,
    30,
    32,
    36,
    34,
    38,
    40,
  ];

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    const green = Color(0xFF16A34A);
    const violet = Color(0xFF7C3AED);
    const red = Color(0xFFEF4444);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hero summary bar (retains 'vs last week' for widget tests)
        Row(
          children: [
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Avg / Session',
                value: '34 min',
                subtitle: '${widget.member.workoutTrend} · vs last week',
                icon: Icons.timer_rounded,
                tint: green,
                compact: widget.compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Best',
                value: '52 min',
                subtitle: '8 Oct peak',
                icon: Icons.emoji_events_rounded,
                tint: const Color(0xFFEAB308),
                compact: widget.compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Lowest',
                value: '12 min',
                subtitle: '16 Oct dip',
                icon: Icons.arrow_downward_rounded,
                tint: red,
                compact: widget.compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Total Workout',
                value: '17.2 hr',
                subtitle: 'Oct 2026',
                icon: Icons.bolt_rounded,
                tint: const Color(0xFF2563EB),
                compact: widget.compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Active Days',
                value: '30 / 30',
                subtitle: '100% Active',
                icon: Icons.check_circle_rounded,
                tint: green,
                compact: widget.compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        // Daily Workout Trend (1 - 30 Oct) with View Switcher
        Container(
          padding: EdgeInsets.all(widget.compact ? 7 : 9),
          decoration: BoxDecoration(
            gradient: surface.subCardGradient(),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: surface.borderColor, width: 1.2),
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
                          'Daily Workout Trend',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: surface.ink,
                            fontSize: widget.compact ? 11 : 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '1 – 30 Oct 2026 • Sample preview',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: surface.muted,
                            fontSize: 8.0,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _viewSwitchStrip(surface),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  _badgePill('High 52m', const Color(0xFF15803D), Colors.white),
                  _badgePill('Low 12m', red, Colors.white),
                  _badgePill(
                    'Stable (7d) ≈ 20m/day',
                    violet.withValues(
                      alpha: surface.isDarkSurface ? 0.35 : 0.14,
                    ),
                    surface.isDarkSurface ? const Color(0xFFDDD6FE) : violet,
                  ),
                  _badgePill(
                    'Avg 34m',
                    const Color(0xFFF59E0B).withValues(alpha: 0.22),
                    surface.isDarkSurface
                        ? const Color(0xFFFDE68A)
                        : const Color(0xFFB45309),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: widget.compact ? 105 : 126,
                child: _viewMode == 0
                    ? GlassLineChart(
                        series: const [_dailySeries],
                        colors: const [green],
                        minY: 0,
                        maxY: 62,
                        referenceY: 34,
                        referenceLabel: 'Avg 34m',
                        bandStartX: 11,
                        bandEndX: 17,
                        bandColor: violet,
                        lowThreshold: 18,
                        peakIndex: 6,
                      )
                    : _viewMode == 1
                    ? const GlassBarChart(
                        values: [
                          28,
                          32,
                          34,
                          18,
                          52,
                          40,
                          32,
                          20,
                          20,
                          12,
                          24,
                          44,
                          36,
                          40,
                        ],
                        color: Color(0xFF2563EB),
                        highlightIndex: 4,
                        maxY: 60,
                      )
                    : const GlassLineChart(
                        series: [
                          [36, 40, 12, 0, 24, 32, 44, 0, 28, 40],
                        ],
                        colors: [Color(0xFF2563EB)],
                        minY: 0,
                        maxY: 50,
                        peakIndex: 6,
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        // Pattern Insight Bar + Quick Links
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 7 : 9,
            vertical: widget.compact ? 5 : 7,
          ),
          decoration: BoxDecoration(
            gradient: surface.subCardGradient(tint: green, tintStrength: 0.14),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: surface.borderColor, width: 1.1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.lightbulb_rounded,
                    size: 14,
                    color: Color(0xFFEAB308),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Pattern Insight',
                      style: TextStyle(
                        color: surface.ink,
                        fontSize: 10.2,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  if (widget.onOpenLog != null)
                    InkWell(
                      onTap: widget.onOpenLog,
                      child: Text(
                        'Daily Log >',
                        style: TextStyle(
                          color: surface.accentInk,
                          fontSize: 9.0,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                '✓ Best: 8 Oct (52m)  •  Lowest: 16 Oct (12m)  •  Stable: 16–22 Oct (≈20m/day)',
                style: TextStyle(
                  color: surface.muted,
                  fontSize: 8.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        MotivationCoachBanner(
          headline: 'Keep Pushing! Your Effort is Paying Off',
          subtitle: '100% active consistency across 30 sessions this month',
          icon: Icons.fitness_center_rounded,
          accent: const Color(0xFF2563EB),
          compact: widget.compact,
        ),
      ],
    );
  }

  Widget _viewSwitchStrip(DashboardSurfacePalette surface) {
    const labels = ['Minutes', 'Trend', 'Pattern'];
    const keys = [
      'workout-view-minutes',
      'workout-view-trend',
      'workout-view-pattern',
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < labels.length; i++)
          Padding(
            padding: const EdgeInsets.only(left: 3),
            child: InkWell(
              key: ValueKey(keys[i]),
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _viewMode = i),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: _viewMode == i
                      ? const Color(0xFF16A34A)
                      : surface.subtleFill,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _viewMode == i
                        ? const Color(0xFF16A34A)
                        : surface.borderColor,
                  ),
                ),
                child: Text(
                  labels[i],
                  style: TextStyle(
                    color: _viewMode == i ? Colors.white : surface.muted,
                    fontSize: 8.0,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _badgePill(String text, Color bg, Color fg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: TextStyle(color: fg, fontSize: 7.8, fontWeight: FontWeight.w800),
    ),
  );
}

/// Workout Insights (Images 2 & 3): Activity & Endurance Donut (17.2 hr) +
/// 5 Trend Insight Metrics (Range, Stable Days, Improvement, Low Days, Consistency).
class WorkoutInsightsBreakdown extends StatelessWidget {
  const WorkoutInsightsBreakdown({required this.compact, super.key});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    const categories = <(String, String, double, Color)>[
      ('Strength', '8.4 hr (49%)', 49, Color(0xFF16A34A)),
      ('Cardio', '3.1 hr (18%)', 18, Color(0xFFF97316)),
      ('Running', '2.2 hr (13%)', 13, Color(0xFF06B6D4)),
      ('HIIT', '1.5 hr (9%)', 9, Color(0xFF8B5CF6)),
      ('Cycling', '1.0 hr (6%)', 6, Color(0xFFEC4899)),
      ('Other', '1.0 hr (6%)', 6, Color(0xFF64748B)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.all(compact ? 7 : 9),
          decoration: BoxDecoration(
            gradient: surface.subCardGradient(),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: surface.borderColor, width: 1.2),
            boxShadow: MemberTheme.neuSoftShadows,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Activity & Endurance',
                      style: TextStyle(
                        color: surface.ink,
                        fontSize: compact ? 11 : 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    'This Month',
                    style: TextStyle(
                      color: surface.muted,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: compact ? 105 : 120,
                child: Row(
                  children: [
                    SizedBox(
                      width: compact ? 88 : 102,
                      child: GlassDonutChart(
                        values: [for (final c in categories) c.$3],
                        colors: [for (final c in categories) c.$4],
                        centerValue: '17.2 hr',
                        centerLabel: 'Total Workout',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (final c in categories)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 1.5,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: c.$4,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      c.$1,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: surface.ink,
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    c.$2,
                                    style: TextStyle(
                                      color: surface.muted,
                                      fontSize: 8.2,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Range',
                value: '12m – 52m',
                tint: const Color(0xFF16A34A),
                icon: Icons.trending_up_rounded,
                compact: compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Stable Days',
                value: '7 Days',
                subtitle: '16 – 22 Oct',
                tint: const Color(0xFF7C3AED),
                icon: Icons.layers_rounded,
                compact: compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Improvement',
                value: '+20m',
                subtitle: '7 Oct → 8 Oct',
                tint: const Color(0xFF10B981),
                icon: Icons.north_east_rounded,
                compact: compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Low Days',
                value: '2 Days',
                subtitle: '6 & 16 Oct',
                tint: const Color(0xFFEF4444),
                icon: Icons.warning_amber_rounded,
                compact: compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Consistency',
                value: '100%',
                subtitle: '30 / 30 Days',
                tint: const Color(0xFF16A34A),
                icon: Icons.verified_rounded,
                compact: compact,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Interactive Daily Minutes Scroller (Images 4 & 5 — Workout Log tab).
class WorkoutDailyMinutesSection extends StatefulWidget {
  const WorkoutDailyMinutesSection({
    required this.compact,
    this.onViewCalendar,
    super.key,
  });

  final bool compact;
  final VoidCallback? onViewCalendar;

  @override
  State<WorkoutDailyMinutesSection> createState() =>
      _WorkoutDailyMinutesSectionState();
}

class _WorkoutDailyMinutesSectionState
    extends State<WorkoutDailyMinutesSection> {
  int _selectedDay = 8;

  static const _dayMinutes = <int, int>{
    1: 28,
    2: 32,
    3: 30,
    4: 26,
    5: 34,
    6: 18,
    7: 36,
    8: 52,
    9: 40,
    10: 38,
    11: 32,
    12: 28,
    13: 30,
    14: 34,
    15: 28,
    16: 12,
    17: 20,
    18: 22,
    19: 28,
    20: 24,
    21: 32,
    22: 44,
    23: 36,
    24: 30,
    25: 28,
    26: 36,
    27: 34,
    28: 38,
    29: 40,
    30: 40,
  };

  String _focusForDay(int day) {
    final m = _dayMinutes[day] ?? 30;
    if (m >= 48) return 'Peak Strength & Progressive Overload';
    if (m <= 18) return 'Light Mobility & Recovery Deload';
    if (day >= 16 && day <= 22) return 'Steady Conditioning Phase';
    return 'Hypertrophy & Core Split';
  }

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    final mins = _dayMinutes[_selectedDay] ?? 30;
    final isPeak = mins >= 50;
    final isLow = mins <= 18;
    final badgeColor = isPeak
        ? const Color(0xFF16A34A)
        : isLow
        ? const Color(0xFFEF4444)
        : const Color(0xFF2563EB);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.all(widget.compact ? 7 : 9),
          decoration: BoxDecoration(
            gradient: surface.subCardGradient(),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: surface.borderColor, width: 1.2),
            boxShadow: MemberTheme.neuSoftShadows,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Daily Minutes (Oct 2026)',
                      style: TextStyle(
                        color: surface.ink,
                        fontSize: widget.compact ? 11 : 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  if (widget.onViewCalendar != null)
                    InkWell(
                      key: const ValueKey('workout-view-full-calendar'),
                      onTap: widget.onViewCalendar,
                      child: Text(
                        'Monthly Pattern >',
                        style: TextStyle(
                          color: surface.accentInk,
                          fontSize: 8.6,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 54,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: 30,
                  separatorBuilder: (_, __) => const SizedBox(width: 4),
                  itemBuilder: (context, index) {
                    final day = index + 1;
                    final val = _dayMinutes[day] ?? 30;
                    final selected = day == _selectedDay;
                    final low = val <= 18;
                    final peak = day == 8;
                    return InkWell(
                      key: ValueKey('workout-day-chip-$day'),
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _selectedDay = day),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 40,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        decoration: BoxDecoration(
                          gradient: selected
                              ? LinearGradient(
                                  colors: [
                                    peak
                                        ? const Color(0xFF16A34A)
                                        : low
                                        ? const Color(0xFFEF4444)
                                        : const Color(0xFF2563EB),
                                    peak
                                        ? const Color(0xFF059669)
                                        : low
                                        ? const Color(0xFFDC2626)
                                        : const Color(0xFF1D4ED8),
                                  ],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                )
                              : null,
                          color: selected
                              ? null
                              : low
                              ? const Color(0xFFEF4444).withValues(
                                  alpha: surface.isDarkSurface ? 0.22 : 0.12,
                                )
                              : surface.subtleFill,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? Colors.white.withValues(alpha: 0.7)
                                : low
                                ? const Color(0xFFEF4444).withValues(alpha: 0.5)
                                : surface.borderColor,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (peak)
                                  Icon(
                                    Icons.workspace_premium_rounded,
                                    size: 9,
                                    color: selected
                                        ? const Color(0xFFFDE047)
                                        : const Color(0xFFEAB308),
                                  ),
                                Text(
                                  '$day',
                                  style: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : surface.ink,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 1),
                            Text(
                              '${val}m',
                              style: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : low
                                    ? const Color(0xFFDC2626)
                                    : surface.muted,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Container(
          key: const ValueKey('workout-selected-day-card'),
          padding: EdgeInsets.all(widget.compact ? 8 : 10),
          decoration: BoxDecoration(
            gradient: surface.subCardGradient(
              tint: badgeColor,
              tintStrength: 0.15,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: badgeColor.withValues(alpha: 0.45)),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$_selectedDay',
                      style: TextStyle(
                        color: badgeColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        height: 1,
                      ),
                    ),
                    Text(
                      'Oct',
                      style: TextStyle(
                        color: surface.muted,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$_selectedDay Oct Session • $mins min',
                      style: TextStyle(
                        color: surface.ink,
                        fontSize: 11.2,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      _focusForDay(_selectedDay),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: surface.muted,
                        fontSize: 8.6,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isPeak ? 'BEST' : (isLow ? 'LOW' : 'ACTIVE'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 7.8,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Monthly Pattern (Images 1, 4, 5 — Workout Trend tab):
/// Total 256.0 hr, Jan–Oct curve, Jul 44.0h crown, Apr & Aug '-' rest months,
/// active day pills 18d, 20d, 6d, -, 12d, 16d, 22d, -, 14d, 22d.
class WorkoutMonthlyPatternSection extends StatelessWidget {
  const WorkoutMonthlyPatternSection({
    required this.compact,
    required this.rangeFilter,
    super.key,
  });

  final bool compact;
  final Widget rangeFilter;

  static const _months = <(String, String, String, double)>[
    ('Jan', '36.0h', '18d', 36),
    ('Feb', '40.0h', '20d', 40),
    ('Mar', '12.0h', '6d', 12),
    ('Apr', '-', '-', 0),
    ('May', '24.0h', '12d', 24),
    ('Jun', '32.0h', '16d', 32),
    ('Jul', '44.0h', '22d', 44),
    ('Aug', '-', '-', 0),
    ('Sep', '28.0h', '14d', 28),
    ('Oct', '40.0h', '22d', 40),
  ];

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    const emerald = Color(0xFF16A34A);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassChartFrame(
          title: 'Monthly Pattern (This Year)',
          subtitle: 'Total: 256.0 hr • Sample preview',
          trailing: rangeFilter,
          height: compact ? 168 : 196,
          child: Column(
            children: [
              Expanded(
                child: GlassLineChart(
                  series: [
                    [for (final m in _months) m.$4],
                  ],
                  colors: const [emerald],
                  minY: 0,
                  maxY: 52,
                  peakIndex: 6,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  for (final m in _months)
                    Expanded(
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: m.$3 == '-'
                                  ? surface.subtleFill
                                  : emerald.withValues(
                                      alpha: surface.isDarkSurface
                                          ? 0.35
                                          : 0.88,
                                    ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              m.$3,
                              maxLines: 1,
                              style: TextStyle(
                                color: m.$3 == '-'
                                    ? surface.muted
                                    : Colors.white,
                                fontSize: 6.8,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            m.$1,
                            maxLines: 1,
                            style: TextStyle(
                              color: surface.muted,
                              fontSize: 7.0,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Peak Month',
                value: 'Jul • 44.0 hr',
                subtitle: '22 active days',
                icon: Icons.emoji_events_rounded,
                tint: const Color(0xFFEAB308),
                compact: compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Yearly Total',
                value: '256.0 hr',
                subtitle: '150 active days',
                icon: Icons.schedule_rounded,
                tint: emerald,
                compact: compact,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Payment Overview (Image 6 + Image 1 Screen 3):
/// Plan header + Plan History pill + Due Amount Hero Card + 4 Action Buttons
/// (View Due, Remind, Receipt, More) + 3 Summary Tiles + Sponsored Whey Banner.
class PaymentOverviewSection extends StatelessWidget {
  const PaymentOverviewSection({
    required this.compact,
    required this.member,
    required this.palette,
    this.onOpenTrend,
    this.onOpenInvoices,
    this.onOpenHistory,
    this.onOpenMethods,
    super.key,
  });

  final bool compact;
  final MemberSample member;
  final MemberPlanPalette palette;
  final VoidCallback? onOpenTrend;
  final VoidCallback? onOpenInvoices;
  final VoidCallback? onOpenHistory;
  final VoidCallback? onOpenMethods;

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    const emerald = Color(0xFF0B9F4B);
    const amber = Color(0xFFD97706);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Main Payment Card (Due Amount + Due on + 4 Action Buttons)
        Container(
          padding: EdgeInsets.all(compact ? 8 : 10),
          decoration: BoxDecoration(
            gradient: surface.subCardGradient(
              tint: emerald,
              tintStrength: 0.08,
            ),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: surface.borderColor, width: 1.2),
            boxShadow: MemberTheme.neuSoftShadows,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${member.plan} (6 Months)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: surface.ink,
                            fontSize: compact ? 11 : 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'Billing & Renewal Status',
                          style: TextStyle(
                            color: surface.muted,
                            fontSize: 8.2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    key: const ValueKey('payment-plan-history-btn'),
                    borderRadius: BorderRadius.circular(999),
                    onTap: onOpenHistory,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: surface.subtleFill,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: surface.borderColor),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.history_rounded,
                            size: 11,
                            color: surface.ink,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'Plan History >',
                            style: TextStyle(
                              color: surface.ink,
                              fontSize: 8.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Due Amount + Due Date split box
              Container(
                padding: EdgeInsets.all(compact ? 7 : 9),
                decoration: BoxDecoration(
                  color: surface.isDarkSurface
                      ? Colors.white.withValues(alpha: 0.06)
                      : Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: surface.borderColor),
                ),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/material_pack/inbox/PulseVault/11_sbi_payment_card_cutout.png',
                      width: compact ? 34 : 40,
                      height: compact ? 34 : 40,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Due Amount',
                            style: TextStyle(
                              color: surface.muted,
                              fontSize: 8.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            member.paymentDue,
                            style: TextStyle(
                              color: surface.ink,
                              fontSize: compact ? 15 : 17,
                              fontWeight: FontWeight.w900,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: amber.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '⏳ Pending',
                              style: TextStyle(
                                color: surface.isDarkSurface
                                    ? const Color(0xFFFCD34D)
                                    : amber,
                                fontSize: 7.8,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 44, color: surface.hairline),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_rounded,
                                size: 10,
                                color: emerald,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                'Due on',
                                style: TextStyle(
                                  color: surface.muted,
                                  fontSize: 8.0,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '16 Oct 2026',
                            style: TextStyle(
                              color: surface.ink,
                              fontSize: compact ? 10.5 : 11.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: emerald.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${member.daysRemaining} Days Left',
                              style: TextStyle(
                                color: surface.isDarkSurface
                                    ? const Color(0xFF6EE7B7)
                                    : emerald,
                                fontSize: 7.8,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // 4 Action Controls Row: View Due, Remind, Receipt, More
              Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: InkWell(
                      key: const ValueKey('payment-action-view-due'),
                      borderRadius: BorderRadius.circular(10),
                      onTap: onOpenInvoices,
                      child: Container(
                        height: 32,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF16A34A), Color(0xFF0B853E)],
                          ),
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: emerald.withValues(alpha: 0.25),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.credit_card_rounded,
                                size: 13,
                                color: Colors.white,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'View Due',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 3,
                    child: _actionChip(
                      key: const ValueKey('payment-action-remind'),
                      surface: surface,
                      icon: Icons.notifications_active_rounded,
                      label: 'Remind',
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Renewal reminder scheduled for 16 Oct 2026',
                              ),
                            ),
                          );
                      },
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 3,
                    child: _actionChip(
                      key: const ValueKey('payment-action-receipt'),
                      surface: surface,
                      icon: Icons.receipt_long_rounded,
                      label: 'Receipt',
                      onTap: () => _showReceiptModal(context, surface),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    flex: 2,
                    child: _actionChip(
                      key: const ValueKey('payment-action-more'),
                      surface: surface,
                      icon: Icons.more_vert_rounded,
                      label: 'More',
                      onTap: onOpenMethods,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        // 3 Summary KPI Cards: Total Paid, Unpaid Balance, Last Payment
        Row(
          children: [
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Total Paid',
                value: '₹6,000',
                subtitle: '6 settlements',
                icon: Icons.check_circle_rounded,
                tint: emerald,
                compact: compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Unpaid Balance',
                value: member.paymentDue,
                subtitle: 'Due 16 Oct',
                icon: Icons.account_balance_wallet_rounded,
                tint: const Color(0xFF0EA5E9),
                compact: compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Last Payment',
                value: '₹800',
                subtitle: '01 Oct 2026',
                icon: Icons.receipt_rounded,
                tint: const Color(0xFF8B5CF6),
                compact: compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        // Sponsored Bad Nutrition Labs Banner (from Image 1 Screen 3)
        InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: () => CampaignPreviewSheet.show(
            context,
            DashboardCampaigns.wheyTop,
            accent: const Color(0xFFF59E0B),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: surface.isDarkSurface
                    ? const [Color(0xFF451A03), Color(0xFF78350F)]
                    : const [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
              ),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.6),
              ),
            ),
            child: Row(
              children: [
                Image.asset(
                  'assets/material_pack/inbox/PulseVault/01_whey_protein_tub_cutout.png',
                  width: 34,
                  height: 34,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SPONSORED • 25% OFF',
                        style: TextStyle(
                          color: surface.isDarkSurface
                              ? const Color(0xFFFDE047)
                              : const Color(0xFFB45309),
                          fontSize: 7.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Bad Nutrition Labs — 100% Whey',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: surface.ink,
                          fontSize: 10.2,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '27g Isolate • BCAA • Code BADPUMP',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: surface.muted,
                          fontSize: 8.0,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: surface.ink, size: 18),
              ],
            ),
          ),
        ),
        if (onOpenTrend != null) ...[
          const SizedBox(height: 5),
          InkWell(
            onTap: onOpenTrend,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: surface.subtleFill,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: surface.borderColor),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.show_chart_rounded, size: 13, color: emerald),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      'Open Jan–Oct Payment Trend Wave >',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: surface.ink,
                        fontSize: 8.8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _actionChip({
    required Key key,
    required DashboardSurfacePalette surface,
    required IconData icon,
    required String label,
    VoidCallback? onTap,
  }) => InkWell(
    key: key,
    borderRadius: BorderRadius.circular(10),
    onTap: onTap,
    child: Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: surface.subtleFill,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: surface.borderColor),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 12, color: surface.ink),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: surface.ink,
                fontSize: 7.4,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  void _showReceiptModal(
    BuildContext context,
    DashboardSurfacePalette surface,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: surface.isDarkSurface
            ? const Color(0xFF0F172A)
            : Colors.white,
        title: Text(
          'Payment Receipt Preview',
          style: TextStyle(
            color: surface.ink,
            fontSize: 14,
            fontWeight: FontWeight.w900,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Member: ${member.name} (${member.memberBadge})',
              style: TextStyle(color: surface.ink, fontSize: 11.5),
            ),
            const SizedBox(height: 4),
            Text(
              'Last Payment: ₹800 on 01 Oct 2026 (UPI)',
              style: TextStyle(color: surface.muted, fontSize: 11),
            ),
            const SizedBox(height: 4),
            Text(
              'Plan: ${member.plan} • Pending Due: ${member.paymentDue}',
              style: TextStyle(color: surface.muted, fontSize: 11),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

/// Payment Trend Wave Section (Image 6 + Image 1 Screen 3 — Payment Trend tab).
class PaymentTrendSection extends StatelessWidget {
  const PaymentTrendSection({
    required this.compact,
    required this.rangeFilter,
    super.key,
  });

  final bool compact;
  final Widget rangeFilter;

  static const _months = <(String, String, double)>[
    ('Jan', '₹600', 600),
    ('Feb', '₹600', 600),
    ('Mar', '-', 0),
    ('Apr', '-', 0),
    ('May', '₹1.2k', 1200),
    ('Jun', '₹840', 840),
    ('Jul', '₹2.0k', 2000),
    ('Aug', '-', 0),
    ('Sep', '₹1.2k', 1200),
    ('Oct', '₹400', 400),
  ];

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    const emerald = Color(0xFF0B9F4B);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassChartFrame(
          title: 'Jan – Oct 2026 Wave',
          subtitle: 'Monthly settlements • Sample preview',
          trailing: rangeFilter,
          height: compact ? 168 : 196,
          child: Column(
            children: [
              Expanded(
                child: GlassLineChart(
                  series: [
                    [for (final m in _months) m.$3],
                  ],
                  colors: const [emerald],
                  minY: 0,
                  maxY: 2400,
                  peakIndex: 6,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  for (final m in _months)
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            m.$2,
                            maxLines: 1,
                            style: TextStyle(
                              color: m.$2 == '₹2.0k'
                                  ? const Color(0xFFD97706)
                                  : emerald,
                              fontSize: 6.8,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            m.$1,
                            maxLines: 1,
                            style: TextStyle(
                              color: surface.muted,
                              fontSize: 7.0,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Peak Month',
                value: 'Jul • ₹2,000',
                subtitle: 'Gold renewal',
                icon: Icons.emoji_events_rounded,
                tint: const Color(0xFFEAB308),
                compact: compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Avg Settlement',
                value: '₹977',
                subtitle: 'Across 7 paid months',
                icon: Icons.payments_rounded,
                tint: emerald,
                compact: compact,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Dated Payment History Ledger (Image 6 Plan History).
class PaymentHistoryLedgerSection extends StatelessWidget {
  const PaymentHistoryLedgerSection({required this.compact, super.key});

  final bool compact;

  static const _txs = <(String, String, String, String)>[
    ('01 Oct 2026', '₹800', 'UPI Auto-Pay', 'Settled'),
    ('01 Sep 2026', '₹1,200', 'SBI Card • 5% OFF', 'Settled'),
    ('01 Jul 2026', '₹2,000', 'Gold Plan Renewal', 'Settled'),
    ('01 May 2026', '₹1,200', 'UPI Transfer', 'Settled'),
    ('01 Feb 2026', '₹600', 'Monthly Top-up', 'Settled'),
  ];

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    const emerald = Color(0xFF0B9F4B);

    return Container(
      padding: EdgeInsets.all(compact ? 7 : 9),
      decoration: BoxDecoration(
        gradient: surface.subCardGradient(),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: surface.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Settlements (Sample Preview)',
            style: TextStyle(
              color: surface.ink,
              fontSize: compact ? 10.5 : 11.5,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < _txs.length; i++) ...[
            if (i > 0) Divider(height: 10, color: surface.hairline),
            Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: emerald.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 14,
                    color: emerald,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _txs[i].$3,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: surface.ink,
                          fontSize: 9.8,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        _txs[i].$1,
                        style: TextStyle(
                          color: surface.muted,
                          fontSize: 8.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _txs[i].$2,
                      style: TextStyle(
                        color: surface.ink,
                        fontSize: 10.2,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      _txs[i].$4,
                      style: const TextStyle(
                        color: emerald,
                        fontSize: 7.6,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Body Overview (Image 1 Screen 4 + Image 2):
/// 5 Vitals Strip + Transformation Journey (Fat Loss 73%, Muscle Build 48%,
/// Endurance 62%, Overall 61%) + Stay Focused banner.
class BodyOverviewSection extends StatelessWidget {
  const BodyOverviewSection({
    required this.compact,
    required this.member,
    this.onViewPlan,
    super.key,
  });

  final bool compact;
  final MemberSample member;
  final VoidCallback? onViewPlan;

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    const purple = Color(0xFF7C3AED);
    const green = Color(0xFF16A34A);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 5-Vitals Strip from Image 2
        Row(
          children: [
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Height',
                value: "5'9\"",
                tint: const Color(0xFF0EA5E9),
                compact: compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Weight',
                value: member.bodyWeight,
                subtitle: '${member.bodyTrend} vs last month',
                tint: green,
                compact: compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'BMI',
                value: '22.8',
                subtitle: 'Normal',
                tint: purple,
                compact: compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Body Fat',
                value: '17.6%',
                subtitle: '▼ 1.2% (6M)',
                icon: Icons.local_fire_department_rounded,
                tint: const Color(0xFFF97316),
                compact: compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Muscle',
                value: '57.2 kg',
                subtitle: '▲ 1.4 kg (6M)',
                icon: Icons.fitness_center_rounded,
                tint: green,
                compact: compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        // Transformation Journey Card (Image 1 Screen 4 + Image 2)
        Container(
          padding: EdgeInsets.all(compact ? 8 : 10),
          decoration: BoxDecoration(
            gradient: surface.subCardGradient(tint: purple, tintStrength: 0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: surface.borderColor, width: 1.2),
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
                          'Transformation Journey',
                          style: TextStyle(
                            color: surface.ink,
                            fontSize: compact ? 11 : 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'Goal: Fat Loss • Started 09 Oct → Target 07 Nov',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: surface.muted,
                            fontSize: 7.8,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onViewPlan != null)
                    InkWell(
                      onTap: onViewPlan,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: purple.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'View Plan >',
                          style: TextStyle(
                            color: surface.isDarkSurface
                                ? const Color(0xFFDDD6FE)
                                : purple,
                            fontSize: 8.0,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Expanded(
                    flex: 6,
                    child: Column(
                      children: [
                        _journeyBar('Fat Loss', 0.73, '73%', green, surface),
                        const SizedBox(height: 5),
                        _journeyBar(
                          'Muscle Build',
                          0.48,
                          '48%',
                          const Color(0xFF2563EB),
                          surface,
                        ),
                        const SizedBox(height: 5),
                        _journeyBar('Endurance', 0.62, '62%', purple, surface),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: compact ? 82 : 94,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: purple.withValues(
                        alpha: surface.isDarkSurface ? 0.24 : 0.10,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: purple.withValues(alpha: 0.35)),
                    ),
                    child: Column(
                      children: [
                        Image.asset(
                          'assets/material_pack/inbox/PulseVault/10_member_bodybuilder_cutout.png',
                          width: 34,
                          height: 34,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '61%',
                          style: TextStyle(
                            color: surface.ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            height: 1,
                          ),
                        ),
                        Text(
                          'Overall Progress',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: surface.muted,
                            fontSize: 7.0,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: green,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            '↑ +16% (30d)',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 6.8,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        MotivationCoachBanner(
          headline: "Stay Focused! You're Moving Closer to Your Goal",
          subtitle: '73% Fat Loss milestone achieved · On Track',
          icon: Icons.track_changes_rounded,
          accent: purple,
          compact: compact,
        ),
      ],
    );
  }

  Widget _journeyBar(
    String label,
    double value,
    String pct,
    Color color,
    DashboardSurfacePalette surface,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: surface.ink,
                fontSize: 8.6,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            pct,
            style: TextStyle(
              color: surface.isDarkSurface
                  ? Color.lerp(color, Colors.white, 0.35)!
                  : color,
              fontSize: 8.6,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
      const SizedBox(height: 2),
      ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(
          value: value,
          minHeight: 5.5,
          backgroundColor: surface.hairline,
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      ),
    ],
  );
}

/// Body Insights AI Panel + Key Progress (Image 1 Screen 4 + Image 2).
class BodyInsightsAiSection extends StatelessWidget {
  const BodyInsightsAiSection({required this.compact, super.key});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    const emerald = Color(0xFF059669);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Weight',
                value: '-2.5 kg',
                tint: const Color(0xFF2563EB),
                compact: compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Body Fat',
                value: '-1.2%',
                tint: const Color(0xFFEC4899),
                compact: compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Muscle',
                value: '+1.4 kg',
                tint: emerald,
                compact: compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'BMI',
                value: '22.8',
                subtitle: 'Normal',
                tint: const Color(0xFF7C3AED),
                compact: compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          padding: EdgeInsets.all(compact ? 8 : 10),
          decoration: BoxDecoration(
            gradient: surface.subCardGradient(
              tint: emerald,
              tintStrength: 0.14,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: emerald.withValues(alpha: 0.40)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF10B981), Color(0xFF059669)],
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 11,
                          color: Colors.white,
                        ),
                        SizedBox(width: 3),
                        Text(
                          'AI Insight',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '73% Plan Efficiency',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: surface.isDarkSurface
                            ? const Color(0xFF6EE7B7)
                            : emerald,
                        fontSize: 8.4,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              for (final line in const [
                '✓ Great progress! Weight -2.5 kg and body fat -1.2% in 6 months.',
                '✓ Back & Shoulders training volume is higher (28% & 18%).',
                '✓ Add 1–2 Leg sessions per week for better lower-body balance.',
                '✓ Current plan is 73% effective for your Fat Loss goal.',
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 2.5),
                  child: Text(
                    line,
                    style: TextStyle(
                      color: surface.ink,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Interactive Body Composition Card (Image 2 — Body Weight tab):
/// Metric chips (Weight, Muscle, Body Fat, Fat Mass, Lean Mass) +
/// Timeframe chips (7D, 30D, 90D, 6M, 1Y) + Goal curve + Key Changes.
class BodyCompositionSection extends StatefulWidget {
  const BodyCompositionSection({required this.compact, super.key});

  final bool compact;

  @override
  State<BodyCompositionSection> createState() => _BodyCompositionSectionState();
}

class _BodyCompositionSectionState extends State<BodyCompositionSection> {
  int _metricIdx = 0;
  int _rangeIdx = 3; // 6M default

  static const _metrics =
      <
        ({
          String label,
          String current,
          String goal,
          double goalY,
          double minY,
          double maxY,
          List<double> series,
          Color color,
        })
      >[
        (
          label: 'Weight',
          current: '69.5 kg',
          goal: 'Goal 66.0 kg',
          goalY: 66.0,
          minY: 64,
          maxY: 75,
          series: [72.0, 71.2, 70.6, 70.2, 69.8, 69.5],
          color: Color(0xFF16A34A),
        ),
        (
          label: 'Muscle',
          current: '57.2 kg',
          goal: 'Goal 59.0 kg',
          goalY: 59.0,
          minY: 54,
          maxY: 61,
          series: [55.8, 56.0, 56.3, 56.6, 56.9, 57.2],
          color: Color(0xFF2563EB),
        ),
        (
          label: 'Body Fat',
          current: '17.6%',
          goal: 'Goal 15.0%',
          goalY: 15.0,
          minY: 14,
          maxY: 20,
          series: [18.8, 18.5, 18.2, 18.0, 17.8, 17.6],
          color: Color(0xFFF97316),
        ),
        (
          label: 'Fat Mass',
          current: '12.2 kg',
          goal: 'Goal 10.0 kg',
          goalY: 10.0,
          minY: 9,
          maxY: 15,
          series: [13.5, 13.1, 12.8, 12.6, 12.4, 12.2],
          color: Color(0xFFEC4899),
        ),
        (
          label: 'Lean Mass',
          current: '57.3 kg',
          goal: 'Goal 58.5 kg',
          goalY: 58.5,
          minY: 55,
          maxY: 60,
          series: [55.9, 56.2, 56.5, 56.8, 57.0, 57.3],
          color: Color(0xFF7C3AED),
        ),
      ];

  static const _ranges = ['7D', '30D', '90D', '6M', '1Y'];

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    final active = _metrics[_metricIdx];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.all(widget.compact ? 7 : 9),
          decoration: BoxDecoration(
            gradient: surface.subCardGradient(),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: surface.borderColor, width: 1.2),
            boxShadow: MemberTheme.neuSoftShadows,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Body Composition • ${active.current}',
                      style: TextStyle(
                        color: surface.ink,
                        fontSize: widget.compact ? 11 : 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  for (var i = 0; i < _ranges.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(left: 2),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () => setState(() => _rangeIdx = i),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _rangeIdx == i
                                ? active.color
                                : surface.subtleFill,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _ranges[i],
                            style: TextStyle(
                              color: _rangeIdx == i
                                  ? Colors.white
                                  : surface.muted,
                              fontSize: 7.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (var i = 0; i < _metrics.length; i++)
                    InkWell(
                      key: ValueKey('body-comp-metric-${_metrics[i].label}'),
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => setState(() => _metricIdx = i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _metricIdx == i
                              ? _metrics[i].color
                              : surface.subtleFill,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _metricIdx == i
                                ? _metrics[i].color
                                : surface.borderColor,
                          ),
                        ),
                        child: Text(
                          _metrics[i].label,
                          style: TextStyle(
                            color: _metricIdx == i
                                ? Colors.white
                                : surface.muted,
                            fontSize: 8.0,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: widget.compact ? 100 : 118,
                child: GlassLineChart(
                  series: [active.series],
                  colors: [active.color],
                  minY: active.minY,
                  maxY: active.maxY,
                  referenceY: active.goalY,
                  referenceLabel: active.goal,
                  referenceColor: active.color,
                  peakIndex: active.series.length - 1,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  for (final m in const [
                    'May',
                    'Jun',
                    'Jul',
                    'Aug',
                    'Sep',
                    'Oct',
                  ])
                    Expanded(
                      child: Center(
                        child: Text(
                          m,
                          style: TextStyle(
                            color: surface.muted,
                            fontSize: 7.4,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        // Key Changes (6 Months)
        Container(
          padding: EdgeInsets.all(widget.compact ? 7 : 9),
          decoration: BoxDecoration(
            gradient: surface.subCardGradient(),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: surface.borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Key Changes (6 Months)',
                style: TextStyle(
                  color: surface.ink,
                  fontSize: 10.2,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              _changeRow(
                'Weight',
                '72.0 → 69.5 kg',
                '▼ 2.5 kg',
                const Color(0xFF16A34A),
                surface,
              ),
              _changeRow(
                'Muscle',
                '55.8 → 57.2 kg',
                '▲ 1.4 kg',
                const Color(0xFF16A34A),
                surface,
              ),
              _changeRow(
                'Body Fat',
                '18.8% → 17.6%',
                '▼ 1.2%',
                const Color(0xFF16A34A),
                surface,
              ),
              _changeRow(
                'Waist',
                '33.0" → 32.0"',
                '▼ 1.0"',
                const Color(0xFF16A34A),
                surface,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _changeRow(
    String label,
    String range,
    String delta,
    Color deltaColor,
    DashboardSurfacePalette surface,
  ) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: surface.ink,
              fontSize: 8.8,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          range,
          style: TextStyle(
            color: surface.muted,
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          delta,
          style: TextStyle(
            color: surface.isDarkSurface ? const Color(0xFF6EE7B7) : deltaColor,
            fontSize: 8.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );
}

/// Muscle Focus + Body Measurements (Image 2 — Body Measures tab).
class BodyMuscleFocusSection extends StatelessWidget {
  const BodyMuscleFocusSection({required this.compact, super.key});

  final bool compact;

  static const _muscles = <(String, double, String)>[
    ('Back', 0.28, '28% (12 sets)'),
    ('Chest', 0.22, '22% (10 sets)'),
    ('Shoulder', 0.18, '18% (8 sets)'),
    ('Legs', 0.17, '17% (8 sets)'),
    ('Arms', 0.15, '15% (6 sets)'),
    ('Core', 0.08, '8% (4 sets)'),
  ];

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    const green = Color(0xFF16A34A);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.all(compact ? 8 : 10),
          decoration: BoxDecoration(
            gradient: surface.subCardGradient(),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: surface.borderColor, width: 1.2),
            boxShadow: MemberTheme.neuSoftShadows,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Muscle Focus (Training Volume — This Week)',
                style: TextStyle(
                  color: surface.ink,
                  fontSize: compact ? 10.5 : 11.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Image.asset(
                    'assets/material_pack/inbox/PulseVault/body_torso_front_3d_cutout.png',
                    width: compact ? 52 : 64,
                    height: compact ? 92 : 110,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      children: [
                        for (final m in _muscles)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2.5),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 48,
                                  child: Text(
                                    m.$1,
                                    style: TextStyle(
                                      color: surface.ink,
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: LinearProgressIndicator(
                                      value: m.$2 * 2.8,
                                      minHeight: 5.5,
                                      backgroundColor: surface.hairline,
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                            green,
                                          ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  m.$3,
                                  style: TextStyle(
                                    color: surface.muted,
                                    fontSize: 7.6,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Waist',
                value: '32.0"',
                subtitle: '▼ 1.0" (6M)',
                tint: green,
                compact: compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Chest',
                value: '40.5"',
                subtitle: '▲ 0.8"',
                tint: const Color(0xFF2563EB),
                compact: compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Arms',
                value: '14.8"',
                subtitle: '▲ 0.4"',
                tint: const Color(0xFF7C3AED),
                compact: compact,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Interactive Strength Progress (Image 2 — Body Strength tab):
/// Filter chips (All, Chest, Back, Shoulder, Arms, Legs, Core) +
/// Featured lift + Strength Trend purple curve + 1RM/Volume stats.
class BodyStrengthSection extends StatefulWidget {
  const BodyStrengthSection({required this.compact, super.key});

  final bool compact;

  @override
  State<BodyStrengthSection> createState() => _BodyStrengthSectionState();
}

class _BodyStrengthSectionState extends State<BodyStrengthSection> {
  int _filterIdx = 0;

  static const _lifts =
      <
        ({
          String tag,
          String exercise,
          String load,
          String delta,
          String last,
          String best,
          String oneRm,
          String volume,
          String sessions,
          List<double> trend,
        })
      >[
        (
          tag: 'All',
          exercise: 'Bench Press',
          load: '80 kg × 8 reps',
          delta: '▲ +20 kg (33%)',
          last: '80 kg × 8',
          best: '80 kg × 8',
          oneRm: '~101 kg',
          volume: '1,920 kg',
          sessions: '4 Sessions',
          trend: [60, 62, 68, 72, 76, 80],
        ),
        (
          tag: 'Chest',
          exercise: 'Incline Dumbbell Press',
          load: '34 kg × 10 reps',
          delta: '▲ +8 kg (30%)',
          last: '34 kg × 10',
          best: '34 kg × 10',
          oneRm: '~45 kg (ea)',
          volume: '1,360 kg',
          sessions: '4 Sessions',
          trend: [26, 28, 30, 32, 32, 34],
        ),
        (
          tag: 'Back',
          exercise: 'Lat Pulldown',
          load: '70 kg × 10 reps',
          delta: '▲ +15 kg (27%)',
          last: '70 kg × 10',
          best: '72.5 kg × 8',
          oneRm: '~93 kg',
          volume: '2,100 kg',
          sessions: '5 Sessions',
          trend: [55, 58, 62, 65, 68, 70],
        ),
        (
          tag: 'Shoulder',
          exercise: 'Overhead Press',
          load: '50 kg × 8 reps',
          delta: '▲ +10 kg (25%)',
          last: '50 kg × 8',
          best: '52.5 kg × 6',
          oneRm: '~63 kg',
          volume: '1,200 kg',
          sessions: '4 Sessions',
          trend: [40, 42, 45, 47, 48, 50],
        ),
        (
          tag: 'Arms',
          exercise: 'Barbell Curl',
          load: '35 kg × 10 reps',
          delta: '▲ +7.5 kg (27%)',
          last: '35 kg × 10',
          best: '37.5 kg × 8',
          oneRm: '~46 kg',
          volume: '1,050 kg',
          sessions: '4 Sessions',
          trend: [27.5, 30, 30, 32.5, 35, 35],
        ),
        (
          tag: 'Legs',
          exercise: 'Barbell Back Squat',
          load: '110 kg × 6 reps',
          delta: '▲ +25 kg (29%)',
          last: '110 kg × 6',
          best: '115 kg × 5',
          oneRm: '~132 kg',
          volume: '2,640 kg',
          sessions: '3 Sessions',
          trend: [85, 90, 95, 100, 105, 110],
        ),
        (
          tag: 'Core',
          exercise: 'Cable Crunch',
          load: '45 kg × 15 reps',
          delta: '▲ +10 kg (28%)',
          last: '45 kg × 15',
          best: '45 kg × 15',
          oneRm: '~67 kg',
          volume: '2,025 kg',
          sessions: '4 Sessions',
          trend: [35, 37, 40, 42, 44, 45],
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    final lift = _lifts[_filterIdx];
    const purple = Color(0xFF7C3AED);
    const green = Color(0xFF16A34A);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (var i = 0; i < _lifts.length; i++)
              InkWell(
                key: ValueKey('strength-filter-${_lifts[i].tag}'),
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() => _filterIdx = i),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: _filterIdx == i ? green : surface.subtleFill,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _filterIdx == i ? green : surface.borderColor,
                    ),
                  ),
                  child: Text(
                    _lifts[i].tag,
                    style: TextStyle(
                      color: _filterIdx == i ? Colors.white : surface.muted,
                      fontSize: 8.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          padding: EdgeInsets.all(widget.compact ? 8 : 10),
          decoration: BoxDecoration(
            gradient: surface.subCardGradient(tint: purple, tintStrength: 0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: surface.borderColor, width: 1.2),
            boxShadow: MemberTheme.neuSoftShadows,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Image.asset(
                    'assets/material_pack/inbox/PulseVault/dumbbell_3d_cutout.png',
                    width: 34,
                    height: 34,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lift.exercise,
                          style: TextStyle(
                            color: surface.ink,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          lift.load,
                          style: TextStyle(
                            color: surface.ink,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: green,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      lift.delta,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 7.8,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: widget.compact ? 92 : 108,
                child: GlassLineChart(
                  series: [lift.trend],
                  colors: const [purple],
                  minY: (lift.trend.first - 10).clamp(0, 100).toDouble(),
                  maxY: lift.trend.last + 12,
                  peakIndex: lift.trend.length - 1,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  for (final m in const [
                    'May',
                    'Jun',
                    'Jul',
                    'Aug',
                    'Sep',
                    'Oct',
                  ])
                    Expanded(
                      child: Center(
                        child: Text(
                          m,
                          style: TextStyle(
                            color: surface.muted,
                            fontSize: 7.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Last / Best',
                value: lift.last,
                subtitle: 'PR: ${lift.best}',
                tint: purple,
                compact: widget.compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: '1RM (Est.)',
                value: lift.oneRm,
                subtitle: lift.sessions,
                tint: green,
                compact: widget.compact,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MiniAnalyticsTile(
                label: 'Volume',
                value: lift.volume,
                subtitle: 'This month',
                tint: const Color(0xFF2563EB),
                compact: widget.compact,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Fitness Assessment Performance Tests (Image 2 — Body Tests tab).
class BodyFitnessAssessmentSection extends StatelessWidget {
  const BodyFitnessAssessmentSection({required this.compact, super.key});

  final bool compact;

  static const _tests = <(String, String, String, IconData, Color)>[
    (
      'Push-up',
      '25 reps',
      '▲ +5',
      Icons.accessibility_new_rounded,
      Color(0xFF16A34A),
    ),
    (
      'Pull-up',
      '8 reps',
      '▲ +2',
      Icons.fitness_center_rounded,
      Color(0xFF0EA5E9),
    ),
    (
      '1 km Run',
      '6:50 min',
      '▼ -40 sec',
      Icons.directions_run_rounded,
      Color(0xFF10B981),
    ),
    ('Plank', '1:20 min', '▲ +20 sec', Icons.timer_rounded, Color(0xFF7C3AED)),
    ('BMR', '1,620 kcal', '▲ +45', Icons.favorite_rounded, Color(0xFFEF4444)),
    ('Waist', '32.0"', '▼ -1.0"', Icons.straighten_rounded, Color(0xFFF59E0B)),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var r = 0; r < 3; r++) ...[
          if (r > 0) const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: MiniAnalyticsTile(
                  label: _tests[r * 2].$1,
                  value: _tests[r * 2].$2,
                  subtitle: _tests[r * 2].$3,
                  icon: _tests[r * 2].$4,
                  tint: _tests[r * 2].$5,
                  compact: compact,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: MiniAnalyticsTile(
                  label: _tests[r * 2 + 1].$1,
                  value: _tests[r * 2 + 1].$2,
                  subtitle: _tests[r * 2 + 1].$3,
                  icon: _tests[r * 2 + 1].$4,
                  tint: _tests[r * 2 + 1].$5,
                  compact: compact,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 6),
        MotivationCoachBanner(
          headline: 'Conditioning Score: 82 / 100',
          subtitle: 'All 6 benchmark tests improved vs previous monthly cycle',
          icon: Icons.verified_rounded,
          accent: const Color(0xFF059669),
          compact: compact,
        ),
      ],
    );
  }
}
