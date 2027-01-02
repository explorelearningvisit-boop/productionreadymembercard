import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../studio_widgets.dart';

const _ink = Color(0xFF14223A);
const _muted = Color(0xFF64748B);
const _mint = Color(0xFF10B981);
const _blue = Color(0xFF2563EB);
const _purple = Color(0xFF7C3AED);
const _coral = Color(0xFFEF4444);

/// Reference-led 4-card body stats strip. Values are demo previews until a
/// connected body composition service returns verified measurements.
class ClinicalBodyStatsStrip extends StatelessWidget {
  const ClinicalBodyStatsStrip({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    const cards = <(String, String, String, Color, List<double>)>[
      (
        'Weight',
        '69.5 kg',
        '↓ 2.5 kg · vs last month',
        _mint,
        [4, 5, 3, 4, 2, 3, 1],
      ),
      (
        'Muscle',
        '57.2 kg',
        '↑ 1.4 kg · Improving',
        _purple,
        [1, 2, 2, 3, 2, 4, 5],
      ),
      ('Body Fat', '17.6%', '↓ 1.2% · Leaner', _coral, [5, 4, 5, 3, 3, 2, 1]),
      ('BMI', '22.8', 'Normal · Healthy', _blue, [2, 3, 2, 4, 3, 4, 3]),
    ];
    return Row(
      children: [
        for (var i = 0; i < cards.length; i++) ...[
          if (i > 0) SizedBox(width: compact ? 3 : 5),
          Expanded(
            child: _BodyStatCard(data: cards[i], compact: compact),
          ),
        ],
      ],
    );
  }
}

class _BodyStatCard extends StatelessWidget {
  const _BodyStatCard({required this.data, required this.compact});
  final (String, String, String, Color, List<double>) data;
  final bool compact;
  @override
  Widget build(BuildContext context) => DebugBoundsTag(
    label: 'Body:Clinical:${data.$1}',
    isGraphic: true,
    child: Container(
      padding: EdgeInsets.fromLTRB(
        compact ? 5 : 8,
        compact ? 5 : 7,
        compact ? 5 : 8,
        compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: data.$4.withValues(alpha: 0.24), width: 1.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            data.$1,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _muted,
              fontSize: compact ? 8 : 9,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            alignment: Alignment.centerLeft,
            child: Text(
              data.$2,
              style: TextStyle(
                color: _ink,
                fontSize: compact ? 12 : 15,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
          ),
          SizedBox(height: compact ? 3 : 5),
          SizedBox(
            height: compact ? 16 : 22,
            width: double.infinity,
            child: CustomPaint(painter: _SparkPainter(data.$5, data.$4)),
          ),
          Text(
            data.$3,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: data.$4,
              fontSize: compact ? 6.5 : 7.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    ),
  );
}

class _SparkPainter extends CustomPainter {
  const _SparkPainter(this.values, this.color);
  final List<double> values;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || size.isEmpty) return;
    final min = values.reduce(math.min), max = values.reduce(math.max);
    final span = math.max(0.01, max - min);
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final point = Offset(
        size.width * i / (values.length - 1),
        size.height - 2 - ((values[i] - min) / span) * (size.height - 5),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SparkPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}

/// 30-day training plot and status ticks shown within the existing Workout
/// destination. All values are explicitly a sample preview.
class ClinicalActivityChart extends StatelessWidget {
  const ClinicalActivityChart({
    super.key,
    this.compact = false,
    this.showSummary = true,
    this.onViewAttendance,
    this.onViewWorkoutTrend,
  });
  final bool compact;
  final bool showSummary;
  final VoidCallback? onViewAttendance;
  final VoidCallback? onViewWorkoutTrend;
  static const _minutes = <int>[
    18,
    24,
    31,
    42,
    28,
    36,
    20,
    33,
    52,
    41,
    27,
    19,
    22,
    35,
    30,
    12,
    18,
    24,
    32,
    44,
    37,
    26,
    30,
    39,
    48,
    34,
    28,
    42,
    36,
    45,
  ];
  static const _status = <String>[
    '✓',
    '✓',
    '✓',
    '✕',
    '✓',
    '✓',
    '−',
    '★',
    '✓',
    '✓',
    '✓',
    '✓',
    '✓',
    '✕',
    '−',
    '✓',
    '✓',
    '✓',
    '✓',
    '✓',
    '✓',
    '✓',
    '✓',
    '✕',
    '✓',
    '✓',
    '✓',
    '✓',
    '✕',
    '✓',
  ];
  @override
  Widget build(BuildContext context) => DebugBoundsTag(
    label: 'Workout:Clinical:30DayActivity',
    isGraphic: true,
    child: Container(
      padding: EdgeInsets.all(compact ? 7 : 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .82),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFBDEFE8), width: 1.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bar_chart_rounded, color: _blue, size: 18),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Gym Activity · October 2026',
                  style: TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w900,
                    fontSize: compact ? 11 : 13,
                  ),
                ),
              ),
              _pill('DEMO', const Color(0xFFEFF6FF), _blue),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: compact ? 82 : 112,
            child: CustomPaint(
              painter: _ActivityPainter(_minutes),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              for (final status in _status)
                Expanded(
                  child: Center(
                    child: Container(
                      width: compact ? 11 : 15,
                      height: compact ? 11 : 15,
                      decoration: BoxDecoration(
                        color: _statusColor(status),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        status,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 7 : 9,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          Wrap(
            spacing: compact ? 5 : 9,
            runSpacing: 3,
            children: const [
              _Legend('✓', 'Present', _mint),
              _Legend('▮', 'Workout minutes', _blue),
              _Legend('✕', 'Absent', _coral),
              _Legend('★', 'Holiday', Color(0xFFF59E0B)),
              _Legend('−', 'Closed', Color(0xFF94A3B8)),
            ],
          ),
          if (showSummary) ...[
            SizedBox(height: compact ? 7 : 9),
            Row(
              children: [
                Expanded(
                  child: _summary('Attendance', '24/31 · 77%', _mint, compact),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _summary(
                    'Avg. Workout',
                    '48 min · +12%',
                    _blue,
                    compact,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _summary('Calories', '8,960 · +18%', _coral, compact),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _summary('Active Days', '22 Days', _purple, compact),
                ),
              ],
            ),
            SizedBox(height: compact ? 6 : 8),
            Row(
              children: [
                Expanded(
                  child: _action(
                    'View Attendance',
                    _mint,
                    onTap: onViewAttendance,
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: _action(
                    'View Workout Trend',
                    _purple,
                    onTap: onViewWorkoutTrend,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
  static Widget _summary(
    String label,
    String value,
    Color color,
    bool compact,
  ) => Container(
    padding: EdgeInsets.all(compact ? 4 : 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .07),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: _muted, fontSize: compact ? 6.5 : 7.5),
        ),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontSize: compact ? 7 : 8.5,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );
  static Widget _action(String text, Color color, {VoidCallback? onTap}) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: color.withValues(alpha: .26)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 13, color: color),
            ],
          ),
        ),
      );
}

class _ActivityPainter extends CustomPainter {
  const _ActivityPainter(this.values);
  final List<int> values;
  @override
  void paint(Canvas canvas, Size size) {
    final bottom = size.height - 13;
    const top = 17.0;
    final step = size.width / values.length;
    final barW = math.max(2.0, step * .62);
    final avgY = bottom - (28 / 60) * (bottom - top);
    final dash = Paint()
      ..color = const Color(0xFF2563EB)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 6) {
      canvas.drawLine(
        Offset(x, avgY),
        Offset(math.min(size.width, x + 3), avgY),
        dash,
      );
    }
    for (var i = 0; i < values.length; i++) {
      final h = (values[i] / 60) * (bottom - top);
      final rect = Rect.fromLTWH(
        i * step + (step - barW) / 2,
        bottom - h,
        barW,
        h,
      );
      final colors = [
        const Color(0xFF2563EB),
        const Color(0xFF06B6D4),
        const Color(0xFF10B981),
      ];
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: colors,
          ).createShader(rect),
      );
    }
    _bubble(canvas, Offset(9 * step, top + 2), '52m', _blue);
    _bubble(canvas, Offset(15 * step, bottom - 8), '12m', _coral);
    final tp = TextPainter(
      text: const TextSpan(
        text: '0m       30m       60m',
        style: TextStyle(color: _muted, fontSize: 7),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(0, bottom + 3));
  }

  void _bubble(Canvas canvas, Offset anchor, String text, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 7,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(anchor.dx, anchor.dy, tp.width + 8, tp.height + 4),
      const Radius.circular(6),
    );
    canvas.drawRRect(r, Paint()..color = color);
    tp.paint(canvas, Offset(anchor.dx + 4, anchor.dy + 2));
  }

  @override
  bool shouldRepaint(covariant _ActivityPainter oldDelegate) =>
      oldDelegate.values != values;
}

class _Legend extends StatelessWidget {
  const _Legend(this.symbol, this.label, this.color);
  final String symbol, label;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        symbol,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
      const SizedBox(width: 2),
      Text(
        label,
        style: const TextStyle(
          color: _muted,
          fontSize: 7,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}

/// Compact reference-style payment month status bars for the existing History tab.
class ClinicalPaymentHistoryBars extends StatelessWidget {
  const ClinicalPaymentHistoryBars({super.key, this.compact = false});
  final bool compact;
  static const _months = [
    'Nov',
    'Dec',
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
  ];
  static const _states = [
    _mint,
    _mint,
    Color(0xFFF59E0B),
    _mint,
    _coral,
    _mint,
    Color(0xFFF59E0B),
    _mint,
    _mint,
    _coral,
    _mint,
    Color(0xFF94A3B8),
  ];
  @override
  Widget build(BuildContext context) => DebugBoundsTag(
    label: 'Payment:Clinical:12MonthHistory',
    isGraphic: true,
    child: Container(
      padding: EdgeInsets.all(compact ? 7 : 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .86),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBDEFE8), width: 1.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Payment History · 12 months · Sample preview',
            style: TextStyle(
              color: _ink,
              fontSize: compact ? 10 : 12,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < _months.length; i++)
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        '₹600',
                        style: TextStyle(
                          color: _muted,
                          fontSize: compact ? 6 : 7,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        height: compact ? 22 : 30,
                        width: compact ? 11 : 15,
                        decoration: BoxDecoration(
                          color: _states[i].withValues(alpha: .88),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _months[i],
                        style: TextStyle(
                          color: _ink,
                          fontSize: compact ? 6 : 7,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          const Wrap(
            spacing: 9,
            runSpacing: 3,
            children: [
              _Legend('●', 'On time', _mint),
              _Legend('●', 'Late', Color(0xFFF59E0B)),
              _Legend('●', 'Failed', _coral),
              _Legend('●', 'Pending', Color(0xFF94A3B8)),
            ],
          ),
        ],
      ),
    ),
  );
}

class ClinicalPaymentSummaryCard extends StatelessWidget {
  const ClinicalPaymentSummaryCard({
    super.key,
    this.compact = false,
    this.onViewReceipt,
    this.onCollectMoney,
  });
  final bool compact;
  final VoidCallback? onViewReceipt;
  final VoidCallback? onCollectMoney;
  @override
  Widget build(BuildContext context) => DebugBoundsTag(
    label: 'Payment:Clinical:PlanSummary',
    isGraphic: true,
    child: Container(
      padding: EdgeInsets.all(compact ? 7 : 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .88),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBDEFE8), width: 1.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_rounded,
                color: _mint,
                size: 18,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Payment & Plan · Sample preview',
                  style: TextStyle(
                    color: _ink,
                    fontSize: compact ? 10 : 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              _pill(
                'GOLD PLAN',
                const Color(0xFFFFF5CC),
                const Color(0xFF8A5B00),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: _paymentValue(
                  'Paid · On Time',
                  '₹2,800',
                  '01 Sep 2026',
                  _mint,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: _paymentValue(
                  'Next Due',
                  '30 Sep 2026',
                  '25 Days Left',
                  _blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _payAction(
                  'View Receipt',
                  Icons.receipt_long_rounded,
                  _blue,
                  onTap: onViewReceipt,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: _payAction(
                  'Collect Money',
                  Icons.currency_rupee_rounded,
                  _mint,
                  onTap: onCollectMoney,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _paymentValue(
    String title,
    String value,
    String detail,
    Color color,
  ) => Container(
    padding: const EdgeInsets.all(6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .06),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _muted,
            fontSize: 7,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(detail, style: const TextStyle(color: _muted, fontSize: 7)),
      ],
    ),
  );

  Widget _payAction(
    String label,
    IconData icon,
    Color color, {
    VoidCallback? onTap,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(9),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: .24)),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 3),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: color,
                fontSize: 8,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The reference's today activity and member context cards, using demo copy.
class ClinicalMemberActivityStrip extends StatelessWidget {
  const ClinicalMemberActivityStrip({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context) => DebugBoundsTag(
    label: 'Activity:Clinical:TodayStreakNotes',
    isGraphic: true,
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _item(Icons.login_rounded, 'Check-in', '06:10 AM', _mint),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _item(
                Icons.fitness_center_rounded,
                'Workout',
                '62 min',
                _purple,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _item(
                Icons.logout_rounded,
                'Check-out',
                '07:42 AM',
                _coral,
              ),
            ),
          ],
        ),
        SizedBox(height: compact ? 4 : 6),
        Row(
          children: [
            Expanded(
              child: _item(
                Icons.local_fire_department_rounded,
                'Streak',
                '12 Days · best 28',
                Color(0xFFF59E0B),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              flex: 2,
              child: _item(
                Icons.notes_rounded,
                'Member Notes',
                'Sample preview · focus on protein',
                _blue,
              ),
            ),
          ],
        ),
      ],
    ),
  );
  Widget _item(IconData icon, String title, String text, Color color) =>
      Container(
        padding: EdgeInsets.all(compact ? 6 : 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .86),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: .22)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: compact ? 14 : 17),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 7,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _ink,
                      fontSize: compact ? 7 : 8,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

Widget _pill(String text, Color bg, Color fg) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
  child: Text(
    text,
    style: TextStyle(color: fg, fontSize: 6, fontWeight: FontWeight.w900),
  ),
);
Color _statusColor(String status) => switch (status) {
  '✓' => _mint,
  '✕' => _coral,
  '★' => const Color(0xFFF59E0B),
  _ => const Color(0xFF94A3B8),
};

class ClinicalAttendanceMonthStrip extends StatelessWidget {
  const ClinicalAttendanceMonthStrip({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final statuses = List<int>.generate(
      31,
      (i) => i % 13 == 3
          ? 1
          : i % 11 == 7
          ? 2
          : i % 17 == 6
          ? 3
          : 0,
    );
    const colors = [_mint, _coral, Color(0xFFF59E0B), Color(0xFF94A3B8)];
    return DebugBoundsTag(
      label: 'Attendance:Clinical:31DayStrip',
      isGraphic: true,
      child: Container(
        padding: EdgeInsets.all(compact ? 7 : 9),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .84),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFBDEFE8), width: 1.1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Attendance · October 2026',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                _pill(
                  '77% THIS MONTH',
                  const Color(0xFFE8FBF3),
                  const Color(0xFF087F5B),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                for (var i = 0; i < 31; i++)
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          '${i + 1}',
                          style: TextStyle(
                            color: _muted,
                            fontSize: compact ? 5.5 : 6.5,
                          ),
                        ),
                        SizedBox(height: 3),
                        Container(
                          height: compact ? 17 : 22,
                          width: compact ? 7 : 9,
                          decoration: BoxDecoration(
                            color: colors[statuses[i]],
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            const Wrap(
              spacing: 8,
              children: [
                _Legend('●', 'Present 24', _mint),
                _Legend('●', 'Absent 3', _coral),
                _Legend('●', 'Late 2', Color(0xFFF59E0B)),
                _Legend('●', 'Off 2', Color(0xFF94A3B8)),
              ],
            ),
            const SizedBox(height: 3),
            const Text(
              'Demo attendance preview',
              style: TextStyle(color: _muted, fontSize: 7),
            ),
          ],
        ),
      ),
    );
  }
}
