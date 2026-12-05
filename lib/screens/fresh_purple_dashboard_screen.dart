import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Fresh purple dashboard composition.
///
/// This screen deliberately does not reuse the previous dashboard widgets.
/// Every section owns its geometry and uses the supplied artwork in an
/// aspect-ratio container, so responsive widths cannot stretch the source art.
class FreshPurpleDashboardScreen extends StatelessWidget {
  const FreshPurpleDashboardScreen({super.key});

  static const _ink = Color(0xFF181126);
  static const _purple = Color(0xFF4D0A9B);
  static const _purpleDeep = Color(0xFF30056D);
  static const _surface = Color(0xFFF8F5FF);
  static const _green = Color(0xFF12B84E);
  static const _asset = 'assets/material_pack/inbox/PulseVault/';

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _purpleDeep,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: _purpleDeep,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _purpleDeep,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth.clamp(320.0, 420.0);
              return Center(
                child: SizedBox(
                  width: width,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _topActivity(),
                        const SizedBox(height: 8),
                        _memberHeader(),
                        const SizedBox(height: 8),
                        _paymentRow(),
                        const SizedBox(height: 8),
                        _membershipProgress(),
                        const SizedBox(height: 10),
                        _kpiRow(),
                        const SizedBox(height: 8),
                        _bottomWorkspace(),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _topActivity() {
    return AspectRatio(
      aspectRatio: 2172 / 724,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.asset(
          '${_asset}gym_intelligence_top_activity_shell_reference.png',
          fit: BoxFit.contain,
          alignment: Alignment.center,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }

  Widget _memberHeader() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFD83D), width: 2),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 84,
            height: 84,
            child: Image.asset(
              '${_asset}ashwani_hero_cutout.png',
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ashwani Kumar Singh',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'IN-UP-VNS-22110-BG-000348',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: _ink, fontSize: 11),
                ),
                Text(
                  '28 Yrs  ·  Male',
                  style: TextStyle(color: _ink, fontSize: 12),
                ),
                SizedBox(height: 6),
                Row(
                  children: [
                    _Badge(label: '♛  Gold Plan', color: Color(0xFFFFCB24)),
                    SizedBox(width: 5),
                    _Badge(label: '✓  Active', color: _green),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(
            width: 43,
            height: 62,
            child: Image.asset(
              '${_asset}spark_emerald_pass_tag_shell.png',
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentRow() {
    return AspectRatio(
      aspectRatio: 1200 / 277,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              '${_asset}payment_due_shaker_banner_shell.png',
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
            const Positioned(
              left: 54,
              top: 12,
              child: Text(
                '₹500 Due',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const Positioned(
              left: 55,
              bottom: 8,
              child: Text(
                '8 Days Left',
                style: TextStyle(color: Colors.white, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _membershipProgress() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD7E9E0)),
      ),
      child: Column(
        children: [
          const Row(
            children: [
              Text('♛', style: TextStyle(fontSize: 18)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Membership 22 / 30 Days',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '73%',
                style: TextStyle(
                  color: _ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: const LinearProgressIndicator(
              value: 22 / 30,
              minHeight: 9,
              backgroundColor: Color(0xFFDCEBE5),
              valueColor: AlwaysStoppedAnimation(_green),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kpiRow() {
    return Row(
      children: const [
        Expanded(
          child: _MetricCard(
            label: 'Attendance',
            value: '81%',
            trend: '+6%',
            asset: '${_asset}kpi_whey_glass_card.png',
            color: Color(0xFF0C8D42),
            footer: 'Protein 10% OFF',
          ),
        ),
        SizedBox(width: 5),
        Expanded(
          child: _MetricCard(
            label: 'Workout',
            value: '58 min',
            trend: '+12%',
            asset: '${_asset}kpi_creatine_glass_card.png',
            color: Color(0xFF54169D),
            footer: 'Creatine 15% OFF',
          ),
        ),
        SizedBox(width: 5),
        Expanded(
          child: _MetricCard(
            label: 'Payment',
            value: '₹500 Due',
            trend: 'SBI · 5% OFF',
            asset: '${_asset}kpi_payment_glass_card.png',
            color: Color(0xFFE21C32),
            footer: 'Get 5% OFF',
          ),
        ),
        SizedBox(width: 5),
        Expanded(
          child: _MetricCard(
            label: 'Body',
            value: '69.5 kg',
            trend: '-0.8 kg',
            asset: '${_asset}kpi_body_glass_card.png',
            color: Color(0xFF087B35),
            footer: 'Fat Loss 20% OFF',
          ),
        ),
      ],
    );
  }

  Widget _bottomWorkspace() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 58,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: _purple,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFBF8CFF), width: 1.5),
          ),
          child: const Column(
            children: [
              _RailItem(icon: '▣', label: 'Attend', selected: true),
              _RailItem(icon: '⌁', label: 'Insights'),
              _RailItem(icon: '▣', label: 'Cal'),
              _RailItem(icon: '◷', label: 'History'),
              _RailItem(icon: '⌁', label: 'Trend'),
              _RailItem(icon: '♛', label: 'Goals'),
            ],
          ),
        ),
        const SizedBox(width: 6),
        const Expanded(child: _AnalyticsPanel()),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: const TextStyle(
              color: Color(0xFF181126),
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.trend,
    required this.asset,
    required this.color,
    required this.footer,
  });

  final String label;
  final String value;
  final String trend;
  final String asset;
  final Color color;
  final String footer;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 166 / 244,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              asset,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(5, 7, 5, 5),
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(
                        color: FreshPurpleDashboardScreen._ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value,
                      maxLines: 1,
                      style: TextStyle(
                        color: color,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      trend,
                      maxLines: 1,
                      style: TextStyle(
                        color: color,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Spacer(),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      footer,
                      maxLines: 1,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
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
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.icon,
    required this.label,
    this.selected = false,
  });

  final String icon;
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
      decoration: BoxDecoration(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            icon,
            style: TextStyle(
              color: selected
                  ? FreshPurpleDashboardScreen._purple
                  : Colors.white,
              fontSize: 18,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: selected ? FreshPurpleDashboardScreen._ink : Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnalyticsPanel extends StatelessWidget {
  const _AnalyticsPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: FreshPurpleDashboardScreen._surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCC8F7), width: 1.5),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Attendance Analytics',
            style: TextStyle(
              color: FreshPurpleDashboardScreen._ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 8),
          _OfferRow(
            title: 'Healthy Snacks & Gym Essentials',
            subtitle: 'Member partner offer · Up to 30% OFF',
          ),
          SizedBox(height: 10),
          Text(
            '81%  ·  Present 23  ·  Absent 2  ·  Holiday 4  ·  Late 2',
            style: TextStyle(
              color: FreshPurpleDashboardScreen._ink,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 12),
          Text(
            'October attendance',
            style: TextStyle(
              color: FreshPurpleDashboardScreen._purpleDeep,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 5),
          Text(
            '13   14   15   16   17   18   19\\n20   21   22   23   24   25',
            style: TextStyle(
              color: FreshPurpleDashboardScreen._ink,
              fontSize: 14,
              height: 2,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Sample data · API connection required for live records',
            style: TextStyle(color: Color(0xFF706582), fontSize: 9),
          ),
        ],
      ),
    );
  }
}

class _OfferRow extends StatelessWidget {
  const _OfferRow({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE6D4F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: FreshPurpleDashboardScreen._ink,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: FreshPurpleDashboardScreen._purple,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }
}
