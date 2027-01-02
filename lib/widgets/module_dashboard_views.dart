import 'package:flutter/material.dart';

import '../data/dashboard_navigation.dart';
import '../data/sample_member.dart';
import '../studio_editor/studio_editor.dart';
import '../theme/dashboard_glass_surface.dart';
import '../theme/member_theme.dart';
import 'ad_motion.dart';
import 'member_charts.dart';
import 'gym_store_discovery.dart';
import 'module_intelligence_widgets.dart';
import '../studio_editor/features/member_intelligence/clinical_pearl_panels.dart';
import 'perspective_tilt.dart';
import 'spring_motion.dart';

/// Reference-led content for the member intelligence destinations.
/// Illustrative data is marked as preview; verified history requires a service.
class ModuleDashboardView extends StatefulWidget {
  const ModuleDashboardView({
    required this.module,
    required this.sectionIndex,
    required this.compact,
    required this.palette,
    required this.member,
    this.onSelectSection,
    this.onViewPlan,
    super.key,
  });

  final DashboardModule module;
  final int sectionIndex;
  final bool compact;
  final MemberPlanPalette palette;
  final MemberSample member;
  final ValueChanged<int>? onSelectSection;

  /// Opens the member pass sheet from the storefront's floating plan pill.
  final VoidCallback? onViewPlan;

  @override
  State<ModuleDashboardView> createState() => _ModuleDashboardViewState();
}

enum _PreviewRange { week, month, quarter, year }

class _ModuleDashboardViewState extends State<ModuleDashboardView> {
  _PreviewRange _range = _PreviewRange.month;
  DateTime _calendarMonth = DateTime(2026, 10);
  int? _selectedCalendarDay = 16;

  bool get compact => widget.compact;
  MemberPlanPalette get palette => widget.palette;
  MemberSample get member => widget.member;
  double get gap => compact ? 1 : 4;

  /// Stable, readable studio layer id for every module-view building block so
  /// the visual editor can select, text-edit and re-skin workspace content.
  String _sid(String kind, String name) {
    final slug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final module = widget.module.name;
    return '${module.substring(0, 3)}${widget.sectionIndex}:$kind-$slug';
  }

  Widget _studioWrap(String id, Widget child, {double radius = 12}) =>
      DebugBoundsTag(
        label: id,
        radius: radius,
        isGraphic: true,
        color: const Color(0xFF7C3AED),
        child: child,
      );

  @override
  Widget build(BuildContext context) => switch (widget.module) {
    DashboardModule.attendance => _attendance(),
    DashboardModule.workout => _workout(),
    DashboardModule.payment => _payment(),
    DashboardModule.body => _body(),
  };

  Widget _attendance() => switch (widget.sectionIndex) {
    0 => _scrollPage([
      ClinicalAttendanceMonthStrip(compact: compact),
      _pairStats(
        'Attendance rate',
        member.attendance,
        'Attendance data',
        'Sample only',
        MemberTheme.green,
        palette.accent,
        badgeA: '${member.attendanceTrend} · this month',
        badgeColorA: const Color(0xFF159B52),
      ),
      _assetFeature(
        'Protinex',
        'Attendance offer preview',
        'PRODUCT PREVIEW · DEMO',
        '28_protinex_tub.webp',
        MemberTheme.mint,
      ),
      _donutBreakdown(
        'Attendance distribution',
        'Illustrative monthly counts · not a live record',
        const [23, 2, 2, 4],
        const [
          MemberTheme.green,
          MemberTheme.amber,
          MemberTheme.rose,
          MemberTheme.purple,
        ],
        const [
          ['Present', '23'],
          ['Late', '2'],
          ['Absent', '2'],
          ['Holiday', '4'],
        ],
        expand: false,
      ),
      _note(
        'Attendance overview',
        'Connect the attendance service to replace this preview with dated visits',
        Icons.event_available_rounded,
      ),
    ]),
    1 => _scrollPage([
      ClinicalActivityChart(
        compact: compact,
        showSummary: true,
        onViewAttendance: () => widget.onSelectSection?.call(0),
        onViewWorkoutTrend: () => widget.onSelectSection?.call(4),
      ),
      ClinicalMemberActivityStrip(compact: compact),
      _donutBreakdown(
        'Attendance distribution',
        'Present · late · absent · holiday · Demo',
        const [23, 2, 2, 4],
        const [
          MemberTheme.green,
          MemberTheme.amber,
          MemberTheme.rose,
          MemberTheme.purple,
        ],
        const [
          ['Present', '23'],
          ['Late', '2'],
          ['Absent', '2'],
          ['Holiday', '4'],
        ],
        expand: false,
      ),
      _assetFeature(
        'GLAMOUR STUDIO',
        'Member Salon & Grooming · Up to 30% OFF',
        'MEMBER PERK PREVIEW',
        'beauty_grooming_partner_cutout.png',
        const Color(0xFFF7DDE4),
      ),
      _note(
        'WEEKLY ACTIVITY',
        'Visit consistency · illustrative sample',
        Icons.show_chart_rounded,
      ),
    ]),
    2 => _scrollPage([
      ClinicalAttendanceMonthStrip(compact: compact),
      SizedBox(height: compact ? 235 : 275, child: _calendar()),
    ]),
    3 => _page([
      _pairStats(
        'Attendance rate',
        member.attendance,
        'Verified visits',
        'Not synced',
        MemberTheme.green,
        palette.accent,
      ),
      _historyCard(
        'Gym check-in',
        'No dated check-in records have been returned by the attendance service',
        Icons.history_rounded,
      ),
      _note(
        'History is waiting for sync',
        'A visit appears here only after the gym server confirms it',
        Icons.verified_user_outlined,
      ),
    ]),
    4 => _scrollPage([
      AttendanceTrendSection(
        compact: compact,
        accent: palette.accent,
        rangeFilter: _periodFilter(),
        values: _rangeValues(const [
          97,
          86,
          78,
          72,
          58,
          87,
          70,
          94,
          88,
          80,
          81,
          81,
        ]),
        labels: _rangeLabels(),
      ),
    ]),
    5 => _scrollPage([
      _goal(
        'Monthly attendance',
        '25 / 31 Days · Target 90%',
        0.81,
        MemberTheme.green,
      ),
      _goal(
        'Attendance consistency',
        '5-day active streak • Best 14 days',
        0.74,
        palette.accent,
      ),
      _goal(
        'Weekly routine',
        '5 sessions / week schedule',
        0.80,
        MemberTheme.amber,
      ),
      MotivationCoachBanner(
        headline: 'Great Attendance! Stay Consistent',
        subtitle: 'Just 3 more check-ins to beat your 14-day best streak',
        icon: Icons.event_available_rounded,
        accent: const Color(0xFFF59E0B),
        compact: compact,
      ),
    ]),
    _ => const SizedBox.shrink(),
  };

  Widget _calendar() {
    const weekdayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final firstWeekday =
        DateTime(_calendarMonth.year, _calendarMonth.month, 1).weekday - 1;
    final daysInMonth = DateTime(
      _calendarMonth.year,
      _calendarMonth.month + 1,
      0,
    ).day;
    final cellCount = ((firstWeekday + daysInMonth + 6) ~/ 7) * 7;
    final monthName = _monthName(_calendarMonth.month);
    final selectedStatus = _selectedCalendarDay == null
        ? 'No date selected'
        : _calendarStatus(_selectedCalendarDay!);
    final surface = DashboardSurfacePalette.resolve();

    return Column(
      children: [
        Row(
          children: [
            IconButton(
              key: const ValueKey('calendar-prev'),
              tooltip: 'Previous month',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              onPressed: () => setState(() {
                _calendarMonth = DateTime(
                  _calendarMonth.year,
                  _calendarMonth.month - 1,
                );
                _selectedCalendarDay = null;
              }),
              icon: const Icon(Icons.chevron_left_rounded, size: 20),
              color: palette.accent,
            ),
            Expanded(
              child: Text(
                '$monthName ${_calendarMonth.year}',
                key: const ValueKey('calendar-month-label'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: surface.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            IconButton(
              key: const ValueKey('calendar-next'),
              tooltip: 'Next month',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              onPressed: () => setState(() {
                _calendarMonth = DateTime(
                  _calendarMonth.year,
                  _calendarMonth.month + 1,
                );
                _selectedCalendarDay = null;
              }),
              icon: const Icon(Icons.chevron_right_rounded, size: 20),
              color: palette.accent,
            ),
          ],
        ),
        SizedBox(height: gap),
        Row(
          children: [
            for (final label in weekdayLabels)
              Expanded(
                child: Center(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: surface.muted,
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: gap),
        Expanded(
          child: Column(
            children: [
              for (var row = 0; row < cellCount ~/ 7; row++)
                Expanded(
                  child: Row(
                    children: [
                      for (var col = 0; col < 7; col++)
                        Expanded(
                          child: _calendarCell(
                            row * 7 + col - firstWeekday + 1,
                            daysInMonth,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: compact ? 3 : 5),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 5,
          runSpacing: 2,
          children: [
            _legend(MemberTheme.green, 'Present'),
            _legend(MemberTheme.amber, 'Late'),
            _legend(MemberTheme.rose, 'Absent'),
            _legend(MemberTheme.purple, 'Holiday'),
            _legend(const Color(0xFF8A8D93), 'Off'),
          ],
        ),
        SizedBox(height: compact ? 3 : 5),
        _note(
          'Calendar preview · $selectedStatus',
          'Sample status colours only; no live attendance dates are stored',
          Icons.calendar_month_rounded,
        ),
      ],
    );
  }

  Widget _calendarCell(int day, int daysInMonth) {
    if (day < 1 || day > daysInMonth) return const SizedBox.expand();
    final date = DateTime(_calendarMonth.year, _calendarMonth.month, day);
    final isOff = date.weekday == DateTime.sunday;
    final status = _calendarStatus(day);
    final surface = DashboardSurfacePalette.resolve();
    final tint = isOff
        ? (surface.isDarkSurface
              ? Colors.white.withValues(alpha: 0.10)
              : const Color(0xFFE8ECF3))
        : _calendarColor(status, dark: surface.isDarkSurface);
    final selected = day == _selectedCalendarDay;

    return Semantics(
      button: true,
      selected: selected,
      label: 'Day $day, $status, sample preview',
      child: InkWell(
        onTap: () => setState(() => _selectedCalendarDay = day),
        borderRadius: BorderRadius.circular(7),
        child: Container(
          margin: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            color: tint,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: selected ? palette.accent : surface.borderColor,
              width: selected ? 1.8 : 0.8,
            ),
          ),
          child: Center(
            child: Text(
              '$day',
              style: TextStyle(
                color: surface.ink,
                fontSize: compact ? 9 : 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _calendarStatus(int day) {
    final date = DateTime(_calendarMonth.year, _calendarMonth.month, day);
    if (date.weekday == DateTime.sunday) return 'Off';
    if (day == 3 || day == 17 || day == 24) return 'Absent';
    if (day == 7 || day == 21) return 'Late';
    if (day == 10 || day == 25) return 'Holiday';
    return 'Present';
  }

  Color _calendarColor(String status, {bool dark = false}) {
    if (dark) {
      return switch (status) {
        'Present' => const Color(0xFF10B981).withValues(alpha: 0.28),
        'Late' => const Color(0xFFF59E0B).withValues(alpha: 0.28),
        'Absent' => const Color(0xFFF43F5E).withValues(alpha: 0.28),
        'Holiday' => const Color(0xFF8B5CF6).withValues(alpha: 0.28),
        _ => Colors.white.withValues(alpha: 0.10),
      };
    }
    return switch (status) {
      'Present' => const Color(0xFFDFF5E9),
      'Late' => const Color(0xFFFCEFD3),
      'Absent' => const Color(0xFFFBD9E7),
      'Holiday' => const Color(0xFFE4E2F7),
      _ => const Color(0xFFE8ECF3),
    };
  }

  String _monthName(int month) => const [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ][month - 1];

  Widget _workout() => switch (widget.sectionIndex) {
    0 => _scrollPage([
      WorkoutOverviewSection(
        compact: compact,
        member: member,
        palette: palette,
        onOpenLog: () => widget.onSelectSection?.call(2),
        onOpenTrend: () => widget.onSelectSection?.call(3),
      ),
      ClinicalActivityChart(
        compact: compact,
        onViewAttendance: () => widget.onSelectSection?.call(1),
        onViewWorkoutTrend: () => widget.onSelectSection?.call(3),
      ),
      ClinicalMemberActivityStrip(compact: compact),
    ]),
    1 => _scrollPage([WorkoutInsightsBreakdown(compact: compact)]),
    2 => _scrollPage([
      WorkoutDailyMinutesSection(
        compact: compact,
        onViewCalendar: () => widget.onSelectSection?.call(3),
      ),
      _assetFeature(
        'Creatine',
        'Workout recovery offer preview',
        'PRODUCT PREVIEW · DEMO',
        'creatine_black_tub_cutout.png',
        MemberTheme.lavender,
      ),
    ]),
    3 => _scrollPage([
      WorkoutMonthlyPatternSection(
        compact: compact,
        rangeFilter: _periodFilter(),
      ),
    ]),
    4 => _scrollPage([
      _pairStats(
        'Sleep',
        'Not connected',
        'Hydration',
        'Not connected',
        const Color(0xFF6C5BA7),
        const Color(0xFF278FC2),
      ),
      _assetFeature(
        'Recovery products',
        '7UP Chill & Litchi hydration partner perks',
        'HYDRATION PREVIEW · DEMO',
        'hydration_7up_camel_cutout.png',
        MemberTheme.mint,
      ),
      _assetFeature(
        'Morton Litchi Drink',
        'Vitamin A & C recovery · Flat 25% OFF',
        'RECOVERY DRINK · DEMO',
        'litchi_drink_camel_cutout.png',
        MemberTheme.lavender,
      ),
      _goal(
        'Sleep routine',
        'Connect a wearable or recovery log',
        0,
        const Color(0xFF6C5BA7),
      ),
      _note(
        'Recovery data unavailable',
        'Sleep, mobility and hydration values are not inferred',
        Icons.spa_rounded,
      ),
    ]),
    5 => _scrollPage([
      _goal(
        'Weekly sessions',
        '5 / 6 sessions · On Track',
        0.83,
        palette.accent,
      ),
      _goal(
        'Workout consistency',
        '30 / 30 Active Days (100%)',
        1.0,
        MemberTheme.green,
      ),
      _goal(
        'Recovery routine',
        'Stable phase 20 min/day deload',
        0.65,
        MemberTheme.amber,
      ),
      _assetFeature(
        'BAD GYM Pro Squad',
        'Group & personal coaching · Flat 20% OFF',
        'SQUAD PASS PREVIEW',
        'gym_athletes_squad_cutout.png',
        MemberTheme.lavender,
      ),
    ]),
    _ => const SizedBox.shrink(),
  };

  Widget _payment() => switch (widget.sectionIndex) {
    0 => _scrollPage([
      ClinicalPaymentSummaryCard(
        compact: compact,
        onViewReceipt: () => widget.onSelectSection?.call(4),
        onCollectMoney: () => widget.onSelectSection?.call(3),
      ),
      PaymentOverviewSection(
        compact: compact,
        member: member,
        palette: palette,
        onOpenTrend: () => widget.onSelectSection?.call(1),
        onOpenInvoices: () => widget.onSelectSection?.call(3),
        onOpenHistory: () => widget.onSelectSection?.call(4),
        onOpenMethods: () => widget.onSelectSection?.call(5),
      ),
    ]),
    1 => _scrollPage([
      PaymentTrendSection(compact: compact, rangeFilter: _periodFilter()),
    ]),
    2 => _page([
      _pairStats(
        'Payment due',
        member.paymentDue,
        'Auto-Pay',
        'ON • Active',
        MemberTheme.rose,
        MemberTheme.green,
      ),
      _donutBreakdown(
        'Payment behaviour',
        'On time · early · late · illustrative only',
        const [64, 22, 14],
        const [MemberTheme.green, Color(0xFF3298D4), MemberTheme.amber],
        const [
          ['On time', '64%'],
          ['Early', '22%'],
          ['Late', '14%'],
        ],
      ),
      _note(
        'Payment reliability',
        'Auto-Pay enabled on Gold Plan (6 Months) · Billing sync preview',
        Icons.insights_rounded,
      ),
    ]),
    3 => _scrollPage([
      _pairStats(
        'Outstanding membership amount',
        member.paymentDue,
        'Due on',
        '16 Oct 2026',
        MemberTheme.rose,
        palette.accent,
      ),
      _goal(
        'Membership period used',
        '${member.membershipDays} / ${member.membershipTotalDays} days (${member.daysRemaining} Days Left)',
        member.membershipProgress.clamp(0.0, 1.0).toDouble(),
        const Color(0xFF0B9F4B),
      ),
      _assetFeature(
        'SBI Card Offer',
        'Pay due via SBI Card & save 5% OFF',
        'PAYMENT PARTNER · DEMO',
        'sbi_card_glow_cutout.png',
        MemberTheme.sky,
      ),
      _note(
        'Invoice #INV-BG215-10 · Pending',
        'Base Plan + GST breakdown syncs once billing service connects',
        Icons.request_quote_rounded,
      ),
    ]),
    4 => _scrollPage([
      _pairStats(
        'Total Paid',
        '₹6,000',
        'Last Payment',
        '₹800 • 01 Oct',
        MemberTheme.green,
        palette.accent,
      ),
      PaymentHistoryLedgerSection(compact: compact),
      _note(
        'Transaction timeline',
        'Sample ledger preview · Connect billing service for official receipts',
        Icons.verified_user_outlined,
      ),
    ]),
    5 => _scrollPage([
      _assetFeature(
        'SBI Card • 5% OFF',
        'Preferred partner card setup',
        'Payment-card artwork · Demo only',
        'sbi_card_glow_cutout.png',
        MemberTheme.sky,
      ),
      _pairStats(
        'UPI Auto-Pay',
        'ON • Active',
        'Backup Card',
        'SBI •••• 4215',
        const Color(0xFF0B9F4B),
        const Color(0xFF328BC0),
      ),
      _note(
        'Payment security',
        'No card credentials or UPI PINs are stored in this app preview',
        Icons.security_rounded,
      ),
    ]),
    6 => MemberRewardsPreview(compact: compact, palette: palette),
    _ => const SizedBox.shrink(),
  };

  Widget _body() => switch (widget.sectionIndex) {
    0 => _scrollPage([
      BodyOverviewSection(
        compact: compact,
        member: member,
        onViewPlan: () => widget.onSelectSection?.call(5),
      ),
    ]),
    1 => _scrollPage([
      const VitalsGaugeStrip(),
      BodyInsightsAiSection(compact: compact),
      _assetFeature(
        'Blueberry Yogurt 24g',
        'Protein nutrition shake · Buy 2 Get 1',
        'NUTRITION PERK · DEMO',
        'protein_yogurt_bottle_cutout.png',
        MemberTheme.sky,
      ),
    ]),
    2 => _scrollPage([BodyCompositionSection(compact: compact)]),
    3 => _scrollPage([BodyMuscleFocusSection(compact: compact)]),
    4 => GymStoreDiscovery(
      compact: compact,
      palette: palette,
      onViewPlan: widget.onViewPlan,
    ),
    5 => _scrollPage([
      _goal(
        'Weight target (66.0 kg)',
        '73% Fat Loss Progress · On Track',
        0.73,
        palette.accent,
      ),
      _goal(
        'Muscle build milestone',
        '57.2 kg / 59.0 kg target',
        0.48,
        MemberTheme.green,
      ),
      _goal(
        'Endurance target',
        'Target date: 07 Nov 2026',
        0.62,
        MemberTheme.amber,
      ),
      _assetFeature(
        'Berry Treat · Rewards',
        'Cheat-day Blackberry Frozen Bar',
        'Up to 25% OFF · Member perk',
        'berry_frozen_treat_cutout.png',
        MemberTheme.lavender,
      ),
    ]),
    6 => _scrollPage([BodyStrengthSection(compact: compact)]),
    7 => _scrollPage([BodyFitnessAssessmentSection(compact: compact)]),
    _ => const SizedBox.shrink(),
  };

  List<double> _rangeValues(List<double> source) {
    final count = switch (_range) {
      _PreviewRange.week => 7,
      _PreviewRange.month => 8,
      _PreviewRange.quarter => 10,
      _PreviewRange.year => 12,
    };
    if (count == source.length) return source;
    return List<double>.generate(
      count,
      (index) => source[(index * source.length / count).floor()],
    );
  }

  List<String> _rangeLabels() => switch (_range) {
    _PreviewRange.week => const ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
    _PreviewRange.month => const ['1', '5', '9', '13', '17', '21', '25', '30'],
    _PreviewRange.quarter => const [
      'W1',
      'W2',
      'W3',
      'W4',
      'W5',
      'W6',
      'W7',
      'W8',
      'W9',
      'W10',
    ],
    _PreviewRange.year => const [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ],
  };

  String _rangeKey(_PreviewRange range) => switch (range) {
    _PreviewRange.week => '7D',
    _PreviewRange.month => '30D',
    _PreviewRange.quarter => '90D',
    _PreviewRange.year => '12M',
  };

  Widget _periodFilter() {
    final surface = DashboardSurfacePalette.resolve();
    return _studioWrap(
      _sid('filter', 'range'),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < _PreviewRange.values.length; i++) ...[
            if (i > 0) SizedBox(width: compact ? 1 : 2),
            ChoiceChip(
              key: ValueKey(_rangeKey(_PreviewRange.values[i])),
              label: Text(_rangeKey(_PreviewRange.values[i])),
              selected: _range == _PreviewRange.values[i],
              onSelected: (_) =>
                  setState(() => _range = _PreviewRange.values[i]),
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              labelPadding: EdgeInsets.symmetric(horizontal: compact ? 2 : 4),
              padding: EdgeInsets.symmetric(horizontal: compact ? 1 : 2),
              side: BorderSide(
                color: _range == _PreviewRange.values[i]
                    ? palette.accent.withOpacity(0.55)
                    : surface.borderColor,
              ),
              backgroundColor: surface.subtleFill,
              selectedColor: surface.isDarkSurface
                  ? palette.accent.withValues(alpha: 0.25)
                  : const Color(0xFFE8F6EA),
              labelStyle: TextStyle(
                color: _range == _PreviewRange.values[i]
                    ? (surface.isDarkSurface ? Colors.white : palette.accent)
                    : surface.muted,
                fontSize: compact ? 7 : 8,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
      radius: 8,
    );
  }

  Widget _pairStats(
    String labelA,
    String valueA,
    String labelB,
    String valueB,
    Color colorA,
    Color colorB, {
    String? badgeA,
    Color badgeColorA = MemberTheme.emerald,
  }) => SizedBox(
    height: compact ? 48 : 62,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: _metric(
            labelA,
            valueA,
            Icons.insights_rounded,
            colorA,
            badge: badgeA,
            badgeColor: badgeColorA,
          ),
        ),
        SizedBox(width: gap),
        Expanded(
          child: _metric(labelB, valueB, Icons.track_changes_rounded, colorB),
        ),
      ],
    ),
  );

  Widget _metric(
    String label,
    String value,
    IconData icon,
    Color tint, {
    String? badge,
    Color badgeColor = MemberTheme.emerald,
  }) => GlassMetricCard(
    label: label,
    value: value,
    icon: icon,
    tint: tint,
    compact: compact,
    caption: 'Demo / preview',
    badge: badge,
    badgeColor: badgeColor,
    studioId: _sid('stat', label),
  );

  Widget _donutBreakdown(
    String title,
    String subtitle,
    List<double> values,
    List<Color> colors,
    List<List<String>> labels, {
    bool expand = true,
  }) {
    final frame = GlassChartFrame(
      studioId: _sid('chart', title),
      title: title,
      subtitle: subtitle,
      child: Row(
        children: [
          SizedBox(
            width: compact ? 82 : 98,
            child: GlassDonutChart(
              values: values,
              colors: colors,
              centerValue: 'Demo',
              centerLabel: 'sample',
            ),
          ),
          SizedBox(width: gap),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < labels.length; i++)
                  _legendValue(colors[i], labels[i][0], labels[i][1]),
              ],
            ),
          ),
        ],
      ),
    );
    return expand
        ? Expanded(child: frame)
        : SizedBox(height: compact ? 142 : 164, child: frame);
  }

  Widget _historyCard(String title, String message, IconData icon) {
    final surface = DashboardSurfacePalette.resolve();
    return Expanded(
      child: GlassChartFrame(
        studioId: _sid('history', title),
        title: title,
        subtitle: 'Verified records only',
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: LayoutBuilder(
            builder: (context, constraints) => Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: constraints.maxWidth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        color: palette.accent,
                        size: compact ? 20 : 26,
                      ),
                      SizedBox(height: compact ? 2 : 4),
                      Text(
                        'No records synced',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: surface.ink,
                          fontSize: compact ? 9 : 10.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        message,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: surface.muted,
                          fontSize: 7.5,
                          height: 1.1,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _goal(String label, String subtitle, double value, Color tint) {
    final dbg = LayoutDebugController.instance;
    final surface = DashboardSurfacePalette.resolve();
    final id = _sid('goal', label);
    final labelOv = dbg.overrideFor('$id:Label');
    final subOv = dbg.overrideFor('$id:Sub');
    dbg.registerElement('$id:Label');
    dbg.registerElement('$id:Sub');
    return _studioWrap(
      id,
      Container(
        padding: EdgeInsets.symmetric(horizontal: 9, vertical: compact ? 3 : 6),
        decoration: BoxDecoration(
          gradient: surface.subCardGradient(tint: tint, tintStrength: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: surface.borderColor, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: tint.withOpacity(0.12),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    dbg.effectiveText('$id:Label', label),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: labelOv.textColorValue != null
                          ? Color(labelOv.textColorValue!)
                          : surface.ink,
                      fontSize: 10.5 + labelOv.fontSizeDelta,
                      fontWeight: labelOv.resolvedFontWeight ?? FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: tint.withOpacity(
                      surface.isDarkSurface ? 0.24 : 0.15,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    value > 0 ? '${(value * 100).round()}%' : 'Not set',
                    style: TextStyle(
                      color: surface.isDarkSurface
                          ? Color.lerp(tint, Colors.white, 0.42)!
                          : tint,
                      fontSize: 8.8,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: value.clamp(0.0, 1.0),
                minHeight: compact ? 5 : 6.5,
                backgroundColor: surface.hairline,
                valueColor: AlwaysStoppedAnimation<Color>(tint),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              dbg.effectiveText('$id:Sub', subtitle),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: subOv.textColorValue != null
                    ? Color(subOv.textColorValue!)
                    : surface.muted,
                fontSize: 8 + subOv.fontSizeDelta,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _assetFeature(
    String title,
    String subtitle,
    String caption,
    String file,
    Color tint, {
    bool hero = false,
  }) {
    final assetFile = file;
    final dbg = LayoutDebugController.instance;
    final surface = DashboardSurfacePalette.resolve();
    final id = _sid('feat', title);
    final titleOv = dbg.overrideFor('$id:Title');
    final subOv = dbg.overrideFor('$id:Sub');
    final capOv = dbg.overrideFor('$id:Cap');
    dbg.registerElement('$id:Title');
    dbg.registerElement('$id:Sub');
    dbg.registerElement('$id:Cap');
    return _studioWrap(
      id,
      PerspectiveTilt(
        maxTiltRadians: 0.032,
        hoverDepth: 2,
        pressedDepth: 4,
        child: Container(
          key: ValueKey('campaign-feature-$assetFile'),
          width: double.infinity,
          height: hero ? (compact ? 82 : 112) : (compact ? 48 : 64),
          padding: EdgeInsets.symmetric(horizontal: hero ? 10 : 9, vertical: 4),
          decoration: BoxDecoration(
            gradient: surface.isDarkSurface
                ? surface.subCardGradient(
                    tint: hero ? const Color(0xFF10B981) : tint,
                    tintStrength: hero ? 0.22 : 0.16,
                  )
                : (hero
                      ? const LinearGradient(
                          colors: [
                            Color(0xFFFFFFFF),
                            Color(0xFFF0FAF4),
                            Color(0xFFDDF4E6),
                          ],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        )
                      : LinearGradient(
                          colors: [
                            const Color(0xFFF3F6FA),
                            const Color(0xFFFFFFFF),
                            Color.lerp(const Color(0xFFFFFFFF), tint, 0.24)!,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: surface.isDarkSurface
                  ? (hero ? const Color(0xFF34D399) : surface.borderColor)
                  : (hero ? const Color(0xFF22C55E) : const Color(0xFFD4DEE9)),
              width: hero ? 1.2 : 1.35,
            ),
            boxShadow: [
              BoxShadow(
                color: (hero ? const Color(0xFF0C831F) : palette.accent)
                    .withOpacity(hero ? 0.24 : 0.14),
                blurRadius: 9,
                offset: const Offset(0, 3),
              ),
              const BoxShadow(
                color: Color(0x26FFFFFF),
                blurRadius: 1.5,
                offset: Offset(0, -0.5),
              ),
            ],
          ),
          child: Row(
            children: [
              GroundShadowWrapper(
                shadowColor: palette.accent,
                intensity: 0.22,
                backlightColor: palette.accent.withOpacity(0.35),
                child: ArtworkEntrance(
                  motion: 2,
                  child: dbg.buildResolvedImage(
                    id,
                    'assets/material_pack/inbox/PulseVault/$assetFile',
                    width: hero ? (compact ? 84 : 112) : (compact ? 48 : 64),
                    height: hero ? (compact ? 68 : 102) : (compact ? 40 : 54),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dbg.effectiveText('$id:Title', title),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: titleOv.textColorValue != null
                              ? Color(titleOv.textColorValue!)
                              : surface.ink,
                          fontSize:
                              (hero ? (compact ? 11.5 : 13.5) : 10.8) +
                              titleOv.fontSizeDelta,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        dbg.effectiveText('$id:Sub', subtitle),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: subOv.textColorValue != null
                              ? Color(subOv.textColorValue!)
                              : surface.isDarkSurface
                              ? surface.muted
                              : hero
                              ? const Color(0xFF4B6B5C)
                              : MemberTheme.muted,
                          fontSize: 8.4 + subOv.fontSizeDelta,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        dbg.effectiveText('$id:Cap', caption),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: capOv.textColorValue != null
                              ? Color(capOv.textColorValue!)
                              : surface.isDarkSurface
                              ? const Color(0xFF6EE7B7)
                              : hero
                              ? const Color(0xFF0F8A4A)
                              : palette.accent.withOpacity(0.82),
                          fontSize: 7.5 + capOv.fontSizeDelta,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1BB85C), Color(0xFF0A823C)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.18),
                    width: 0.9,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x280A823C),
                      blurRadius: 4,
                      offset: Offset(0, 1.5),
                    ),
                  ],
                ),
                child: const Text(
                  'DEMO',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 7.5,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _note(String title, String description, IconData icon) {
    final dbg = LayoutDebugController.instance;
    final surface = DashboardSurfacePalette.resolve();
    final id = _sid('note', title);
    final titleOv = dbg.overrideFor('$id:Title');
    final descOv = dbg.overrideFor('$id:Sub');
    dbg.registerElement('$id:Title');
    dbg.registerElement('$id:Sub');
    return _studioWrap(
      id,
      Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 9, vertical: compact ? 3 : 7),
        decoration: BoxDecoration(
          gradient: surface.subCardGradient(),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: surface.borderColor, width: 1.2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x140FA958),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: compact ? 22 : 26,
              height: compact ? 22 : 26,
              decoration: BoxDecoration(
                color: MemberTheme.emerald.withOpacity(
                  surface.isDarkSurface ? 0.24 : 0.14,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: surface.isDarkSurface
                    ? const Color(0xFF4ADE80)
                    : MemberTheme.emerald,
                size: compact ? 13.5 : 15.5,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dbg.effectiveText('$id:Title', title),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: titleOv.textColorValue != null
                          ? Color(titleOv.textColorValue!)
                          : surface.ink,
                      fontSize: 9.4 + titleOv.fontSizeDelta,
                      fontWeight: titleOv.resolvedFontWeight ?? FontWeight.w800,
                    ),
                  ),
                  Text(
                    dbg.effectiveText('$id:Sub', description),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: descOv.textColorValue != null
                          ? Color(descOv.textColorValue!)
                          : surface.muted,
                      fontSize: 7.8 + descOv.fontSizeDelta,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legend(Color color, String label) {
    final surface = DashboardSurfacePalette.resolve();
    return Padding(
      padding: const EdgeInsets.only(left: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              color: surface.muted,
              fontSize: 7,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendValue(Color color, String label, String value) {
    final surface = DashboardSurfacePalette.resolve();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: surface.ink,
                fontSize: 8,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: surface.muted,
              fontSize: 8,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _scrollPage(List<Widget> children) => SingleChildScrollView(
    physics: const BouncingScrollPhysics(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(height: gap + 2),
          children[i],
        ],
      ],
    ),
  );

  Widget _page(List<Widget> children) => LayoutBuilder(
    builder: (context, constraints) {
      final hasFlexibleChild = children.any((child) => child is Flexible);
      final page = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: hasFlexibleChild ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: hasFlexibleChild
            ? MainAxisAlignment.spaceBetween
            : MainAxisAlignment.start,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: gap),
            children[i],
          ],
        ],
      );
      if (hasFlexibleChild) {
        const minFlexPageH = 290.0;
        if (constraints.maxHeight.isFinite &&
            constraints.maxHeight < minFlexPageH) {
          final scale = (constraints.maxHeight / minFlexPageH).clamp(0.4, 1.0);
          return FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: constraints.maxWidth / scale,
              height: minFlexPageH,
              child: page,
            ),
          );
        }
        return page;
      }
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topCenter,
        child: SizedBox(width: constraints.maxWidth, child: page),
      );
    },
  );
}
