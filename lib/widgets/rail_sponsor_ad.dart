import 'dart:async';

import 'package:flutter/material.dart';

import '../data/dashboard_campaigns.dart';

/// Slow breathing gradient used behind the vertical navigation rail.
///
/// The rail used to read as one flat colour block. Two deep gradient mixes are
/// cross-faded every few seconds so the rail feels lit from inside without a
/// continuous repaint loop (and without breaking reduced-motion users).
class RailAurora extends StatefulWidget {
  const RailAurora({required this.colors, super.key});

  /// Two-stop module gradient; the aurora builds the deeper variants itself.
  final List<Color> colors;

  @override
  State<RailAurora> createState() => _RailAuroraState();
}

class _RailAuroraState extends State<RailAurora> {
  Timer? _timer;
  bool _warm = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted) return;
      setState(() => _warm = !_warm);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final top = widget.colors.first;
    final bottom = widget.colors.last;
    final mid = Color.lerp(top, bottom, 0.55)!;
    final sheen = _warm ? const Color(0x33FFFFFF) : const Color(0x12FFFFFF);

    return IgnorePointer(
      child: AnimatedContainer(
        duration: reduceMotion ? Duration.zero : const Duration(seconds: 5),
        curve: Curves.easeInOutSine,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: _warm ? Alignment.topLeft : Alignment.topRight,
            end: _warm ? Alignment.bottomRight : Alignment.bottomLeft,
            colors: [sheen, top, mid, bottom],
            stops: const [0.0, 0.22, 0.62, 1.0],
          ),
        ),
        child: Align(
          alignment: Alignment.topCenter,
          child: Container(
            height: 46,
            margin: const EdgeInsets.only(top: 6, left: 6, right: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: RadialGradient(
                center: const Alignment(0, -0.9),
                radius: 1.1,
                colors: [
                  Colors.white.withOpacity(_warm ? 0.24 : 0.10),
                  Colors.white.withOpacity(0.0),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact sponsored artwork slot pinned to the bottom of the rail.
///
/// A vertical rail is the highest dwell-time placement on the dashboard, so it
/// carries one paid creative at a time. Art rotates slowly, every tap opens the
/// advertiser sheet and the "AD" tag keeps the disclosure honest.
class RailSponsorAdTile extends StatefulWidget {
  const RailSponsorAdTile({
    required this.onTap,
    this.compact = false,
    super.key,
  });

  final ValueChanged<RailSponsorAd> onTap;
  final bool compact;

  @override
  State<RailSponsorAdTile> createState() => _RailSponsorAdTileState();
}

/// Creative currently shown in the rail placement.
@immutable
class RailSponsorAd {
  const RailSponsorAd({required this.campaign, required this.offerLabel});

  final DashboardCampaign campaign;

  /// Short label that still fits a 54–60dp wide rail tile.
  final String offerLabel;
}

const List<_RailAdSlide> _railAds = [
  _RailAdSlide(
    campaign: DashboardCampaigns.hydration7up,
    offerLabel: '35% OFF',
    glow: Color(0xFF16A34A),
  ),
  _RailAdSlide(
    campaign: DashboardCampaigns.creatineWorkout,
    offerLabel: '15% OFF',
    glow: Color(0xFF7C3AED),
  ),
  _RailAdSlide(
    campaign: DashboardCampaigns.iceCreamTreat,
    offerLabel: '25% OFF',
    glow: Color(0xFFDB2777),
  ),
  _RailAdSlide(
    campaign: DashboardCampaigns.bottomGroceryPreview,
    offerLabel: '10 MIN',
    glow: Color(0xFF9333EA),
  ),
];

class _RailAdSlide {
  const _RailAdSlide({
    required this.campaign,
    required this.offerLabel,
    required this.glow,
  });

  final DashboardCampaign campaign;
  final String offerLabel;
  final Color glow;
}

class _RailSponsorAdTileState extends State<RailSponsorAdTile> {
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 7), (_) {
      if (!mounted) return;
      setState(() => _index = (_index + 1) % _railAds.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final slide = _railAds[_index];
    return Semantics(
      button: true,
      label:
          'Advertisement. ${slide.campaign.brand}, '
          '${slide.campaign.offer}. Tap to view.',
      child: InkWell(
        key: const ValueKey('rail-sponsor-ad'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => widget.onTap(
          RailSponsorAd(campaign: slide.campaign, offerLabel: slide.offerLabel),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFD7E1EC), width: 1),
            boxShadow: [
              BoxShadow(
                color: slide.glow.withOpacity(0.45),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              // Owner b154: dark tile -> pearl glass pastel tint.
              colors: [
                const Color(0xFFFFFFFF),
                Color.lerp(Colors.white, slide.glow, 0.16)!,
                const Color(0xFFF1F5F9),
              ],
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: -3,
                  right: -3,
                  top: -4,
                  bottom: 12,
                  child: AnimatedSwitcher(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 420),
                    switchInCurve: Curves.easeOutCubic,
                    child: Image.asset(
                      slide.campaign.asset,
                      key: ValueKey('rail-ad-${slide.campaign.id}'),
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                ),
                Positioned(
                  top: 2,
                  left: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.86),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: const Color(0xFFD7E1EC),
                        width: 0.6,
                      ),
                    ),
                    child: const Text(
                      'AD',
                      style: TextStyle(
                        color: Color(0xFF475569),
                        fontSize: 5.6,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    color: Colors.white.withOpacity(0.82),
                    child: Text(
                      slide.offerLabel,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: const TextStyle(
                        color: Color(0xFF16233A),
                        fontSize: 6.4,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
