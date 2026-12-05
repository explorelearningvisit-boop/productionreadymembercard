import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _pixelInk = Color(0xFF11151C);
const _pixelCanvas = Color(0xFFE8FFF6);
const _pixelSurface = Color(0xFFF9FFFC);
const _pixelGreen = Color(0xFF0AA842);
const _pixelGreenDeep = Color(0xFF06742E);
const _pixelPurple = Color(0xFF5B16B5);
const _pixelBlue = Color(0xFF0877D9);
const _pixelRed = Color(0xFFE01532);
const _pixelGold = Color(0xFFFFC923);
const _pixelAsset = 'assets/material_pack/inbox/PulseVault/';

/// Fresh composition for the owner-provided 900x2000 reference.
///
/// It intentionally does not import the legacy dashboard screen or its
/// layout primitives. Artwork stays in native aspect-ratio boxes and all
/// member copy remains native Flutter text so it can be updated later.
class FreshPixelDashboardScreen extends StatelessWidget {
  const FreshPixelDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _pixelGreenDeep,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: _pixelCanvas,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _pixelCanvas,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth.clamp(320.0, 420.0);
              return Center(
                child: SizedBox(
                  width: width,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(7, 4, 7, 8),
                    child: Column(
                      children: [
                        _activityShell(),
                        const SizedBox(height: 5),
                        _partnerStrip(),
                        const SizedBox(height: 5),
                        _memberCard(),
                        const SizedBox(height: 5),
                        _paymentBanner(),
                        const SizedBox(height: 5),
                        _membershipProgress(),
                        const SizedBox(height: 6),
                        _metrics(),
                        const SizedBox(height: 7),
                        _offerBanner(),
                        const SizedBox(height: 6),
                        _bottomNavigation(),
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

  Widget _activityShell() {
    return AspectRatio(
      aspectRatio: 817 / 247,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.asset(
          '${_pixelAsset}owner_green_activity_shell.png',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }

  Widget _partnerStrip() {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: _pixelSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD3EDE0)),
      ),
      child: const Row(
        children: [
          Text(
            'Powered by',
            style: TextStyle(
              color: _pixelInk,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(width: 5),
          Text(
            'blinkit',
            style: TextStyle(
              color: Color(0xFF101010),
              backgroundColor: Color(0xFFFFE400),
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          Spacer(),
          SizedBox(
            height: 20,
            child: VerticalDivider(color: _pixelInk, width: 18),
          ),
          Icon(Icons.shopping_bag_rounded, color: _pixelGreen, size: 17),
          SizedBox(width: 4),
          Text(
            'Healthy Nutrition in 10 Mins',
            style: TextStyle(
              color: _pixelInk,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: _pixelInk, size: 22),
        ],
      ),
    );
  }

  Widget _memberCard() {
    return Container(
      height: 104,
      padding: const EdgeInsets.fromLTRB(8, 6, 6, 6),
      decoration: BoxDecoration(
        color: _pixelSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _pixelGold, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x226B992F),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 92,
            height: double.infinity,
            padding: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF1E8A24),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _pixelGold, width: 2),
            ),
            child: Image.asset(
              '${_pixelAsset}ashwani_hero_cutout.png',
              fit: BoxFit.contain,
              alignment: Alignment.bottomCenter,
              filterQuality: FilterQuality.high,
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Ashwani Kumar Singh',
                    style: TextStyle(
                      color: _pixelInk,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Text(
                  '▣  IN-UP-VNS-22110-BG-000348',
                  style: TextStyle(
                    color: _pixelInk,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '●  28 Yrs   |   ♂ Male',
                  style: TextStyle(
                    color: _pixelInk,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 5),
                Row(
                  children: [
                    _SmallBadge(text: '♛  Gold Plan', color: _pixelGold),
                    SizedBox(width: 5),
                    _SmallBadge(
                      text: '✓  Active',
                      color: _pixelGreen,
                      foreground: Colors.white,
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(
            width: 50,
            height: 78,
            child: Image.asset(
              '${_pixelAsset}spark_emerald_pass_tag_shell.png',
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentBanner() {
    return AspectRatio(
      aspectRatio: 1200 / 277,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              '${_pixelAsset}payment_due_shaker_banner_shell.png',
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
            const Positioned(
              left: 50,
              top: 11,
              child: Text(
                'Payment Due  ⚠',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Positioned(
              left: 50,
              top: 28,
              child: Text(
                '₹500 Due',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const Positioned(
              left: 52,
              bottom: 8,
              child: Text(
                '▣  8 Days Left',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Positioned(
              left: 206,
              top: 11,
              child: Text(
                'Pay Now & Get',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Positioned(
              left: 210,
              top: 28,
              child: Text(
                '10% OFF',
                style: TextStyle(
                  color: Color(0xFF17110A),
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const Positioned(
              left: 216,
              bottom: 8,
              child: Text(
                'on Next Month',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _membershipProgress() {
    return Container(
      height: 49,
      padding: const EdgeInsets.fromLTRB(11, 6, 11, 7),
      decoration: BoxDecoration(
        color: _pixelSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD5E9E0)),
      ),
      child: Column(
        children: [
          const Row(
            children: [
              Text('♛', style: TextStyle(fontSize: 16)),
              SizedBox(width: 6),
              Text(
                'Membership 22 / 30 Days',
                style: TextStyle(
                  color: _pixelInk,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Spacer(),
              Text(
                '⚠ 8 Days Left',
                style: TextStyle(
                  color: _pixelRed,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(width: 8),
              Text(
                '73%',
                style: TextStyle(
                  color: _pixelInk,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: const LinearProgressIndicator(
              value: 22 / 30,
              minHeight: 7,
              backgroundColor: Color(0xFFDDEBE6),
              valueColor: AlwaysStoppedAnimation(_pixelGreen),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metrics() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Expanded(
          child: _Metric(
            label: 'Attendance',
            value: '81%',
            trend: '▲ +6%',
            asset: '${_pixelAsset}kpi_whey_glass_card.png',
            ink: _pixelGreenDeep,
            footer: 'GNC Hydration\nUp to 20% OFF',
          ),
        ),
        SizedBox(width: 4),
        Expanded(
          child: _Metric(
            label: 'Workout',
            value: '58 min',
            trend: '▲ +12%',
            asset: '${_pixelAsset}kpi_creatine_glass_card.png',
            ink: _pixelPurple,
            footer: 'Creatine Boost\nUp to 30% OFF',
          ),
        ),
        SizedBox(width: 4),
        Expanded(
          child: _Metric(
            label: 'Payment',
            value: '₹500 Due',
            trend: '',
            asset: '${_pixelAsset}kpi_payment_glass_card.png',
            ink: _pixelRed,
            footer: 'Any UPI Payment\nGet 10% Cashback',
          ),
        ),
        SizedBox(width: 4),
        Expanded(
          child: _Metric(
            label: 'Body',
            value: '69.5 kg',
            trend: '▼ -0.8 kg',
            asset: '${_pixelAsset}kpi_body_glass_card.png',
            ink: _pixelGreenDeep,
            footer: 'Manage Weight\nwith Oziva',
          ),
        ),
      ],
    );
  }

  Widget _offerBanner() {
    return AspectRatio(
      aspectRatio: 1080 / 278,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              '${_pixelAsset}whey_gold_emerald_banner_shell.png',
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
            const Positioned(
              left: 20,
              top: 11,
              child: Text(
                'MUSCLEBLAZE®',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Positioned(
              left: 20,
              top: 22,
              child: Text(
                'WHEY PROTEIN',
                style: TextStyle(
                  color: _pixelGold,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const Positioned(
              left: 20,
              bottom: 10,
              child: Text(
                'Build Muscle  |  Recover Faster  |  Stay Fit',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Positioned(
              right: 12,
              top: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _pixelGold,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Text(
                  'FLAT 25% OFF',
                  style: TextStyle(
                    color: _pixelInk,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 11,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'Shop Now  ›',
                  style: TextStyle(
                    color: _pixelInk,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomNavigation() {
    return Container(
      height: 63,
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
      decoration: BoxDecoration(
        color: _pixelSurface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFD4EAE1), width: 1.5),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _NavItem(icon: Icons.home_rounded, label: 'Dashboard', active: true),
          _NavItem(icon: Icons.fitness_center_rounded, label: 'Workout'),
          _NavItem(icon: Icons.center_focus_strong_rounded, label: 'Scan'),
          _NavItem(icon: Icons.bar_chart_rounded, label: 'Progress'),
          _NavItem(icon: Icons.person_rounded, label: 'Profile'),
        ],
      ),
    );
  }
}

class _SmallBadge extends StatelessWidget {
  const _SmallBadge({
    required this.text,
    required this.color,
    this.foreground = _pixelInk,
  });

  final String text;
  final Color color;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            maxLines: 1,
            style: TextStyle(
              color: foreground,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.trend,
    required this.asset,
    required this.ink,
    required this.footer,
  });

  final String label;
  final String value;
  final String trend;
  final String asset;
  final Color ink;
  final String footer;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 640 / 1000,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              asset,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 5, 4, 5),
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: const TextStyle(
                        color: _pixelInk,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 1),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value,
                      maxLines: 1,
                      style: TextStyle(
                        color: ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  if (trend.isNotEmpty)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        trend,
                        maxLines: 1,
                        style: TextStyle(
                          color: ink,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  const Spacer(),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      footer,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: TextStyle(
                        color: ink == _pixelPurple
                            ? Colors.white
                            : Colors.white,
                        fontSize: 7.5,
                        height: 1.05,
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
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: active ? Colors.white : _pixelInk, size: 23),
        Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : _pixelInk,
            fontSize: 8,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: active ? _pixelGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          boxShadow: active
              ? const [
                  BoxShadow(
                    color: Color(0x44078A35),
                    blurRadius: 5,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Center(child: content),
      ),
    );
  }
}
