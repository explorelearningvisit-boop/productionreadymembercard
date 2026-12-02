import 'package:flutter/material.dart';

import '../data/dashboard_campaigns.dart';
import '../theme/member_theme.dart';
import 'ad_motion.dart';
import 'sponsored_campaign.dart';

/// Native Flutter adaptation of the supplied commerce references for the
/// member-facing gym store. All catalogue values remain local Demo previews.
class GymStoreDiscovery extends StatefulWidget {
  const GymStoreDiscovery({
    required this.compact,
    required this.palette,
    this.initialCategory = 'All',
    super.key,
  });
  final bool compact;
  final MemberPlanPalette palette;
  final String initialCategory;
  @override
  State<GymStoreDiscovery> createState() => _GymStoreDiscoveryState();
}

class _GymStoreDiscoveryState extends State<GymStoreDiscovery> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _category = 'All';

  static const _categories = <_StoreCategory>[
    _StoreCategory('all', 'All', Icons.grid_view_rounded),
    _StoreCategory('protein', 'Protein', Icons.local_drink_outlined),
    _StoreCategory('creatine', 'Creatine', Icons.fitness_center_rounded),
    _StoreCategory('pre-workout', 'Drinks', Icons.bolt_rounded),
    _StoreCategory(
      'accessories',
      'Accessories',
      Icons.sports_gymnastics_rounded,
    ),
    _StoreCategory(
      'training-gear',
      'Training',
      Icons.sports_martial_arts_rounded,
    ),
    _StoreCategory('recovery', 'Recovery', Icons.spa_outlined),
  ];

  static const _campaigns = <DashboardCampaign>[
    DashboardCampaigns.wheyTop,
    DashboardCampaigns.creatineWorkout,
    DashboardCampaigns.protinexAttendance,
    DashboardCampaigns.fatLossBody,
    DashboardCampaigns.hydration7up,
    DashboardCampaigns.litchiDrink,
    DashboardCampaigns.proteinYogurt,
    DashboardCampaigns.beautyGrooming,
    DashboardCampaigns.iceCreamTreat,
    DashboardCampaigns.gymSquad,
    DashboardCampaigns.shakerAccessories,
    DashboardCampaigns.trainingGear,
    DashboardCampaigns.wheyRecovery,
  ];

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<DashboardCampaign> get _visibleCampaigns {
    Iterable<DashboardCampaign> result = _campaigns;
    switch (_category) {
      case 'Protein':
        result = result.where(
          (item) =>
              item.id == DashboardCampaigns.wheyTop.id ||
              item.id == DashboardCampaigns.protinexAttendance.id ||
              item.id == DashboardCampaigns.proteinYogurt.id,
        );
      case 'Creatine':
        result = result.where(
          (item) => item.id == DashboardCampaigns.creatineWorkout.id,
        );
      case 'Drinks':
        result = result.where(
          (item) =>
              item.id == DashboardCampaigns.hydration7up.id ||
              item.id == DashboardCampaigns.litchiDrink.id ||
              item.id == DashboardCampaigns.proteinYogurt.id,
        );
      case 'Accessories':
        result = result.where(
          (item) =>
              item.id == DashboardCampaigns.shakerAccessories.id ||
              item.id == DashboardCampaigns.beautyGrooming.id,
        );
      case 'Training':
        result = result.where(
          (item) =>
              item.id == DashboardCampaigns.trainingGear.id ||
              item.id == DashboardCampaigns.gymSquad.id,
        );
      case 'Recovery':
        result = result.where(
          (item) =>
              item.id == DashboardCampaigns.wheyRecovery.id ||
              item.id == DashboardCampaigns.iceCreamTreat.id ||
              item.id == DashboardCampaigns.litchiDrink.id,
        );
      case 'All':
        break;
    }
    final query = _query.trim().toLowerCase();
    if (query.isNotEmpty) {
      result = result.where(
        (item) =>
            item.brand.toLowerCase().contains(query) ||
            item.headline.toLowerCase().contains(query) ||
            item.offer.toLowerCase().contains(query),
      );
    }
    return result.toList(growable: false);
  }

  Future<void> _preview(DashboardCampaign campaign) =>
      CampaignPreviewSheet.show(
        context,
        campaign,
        accent: widget.palette.accent,
      );

  @override
  Widget build(BuildContext context) {
    final campaigns = _visibleCampaigns;
    final featured = campaigns.isEmpty ? null : campaigns.first;
    return LayoutBuilder(
      builder: (context, constraints) {
        final tightLayout =
            constraints.hasBoundedHeight && constraints.maxHeight < 230;
        final compact = widget.compact || tightLayout;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SizedBox(
              height: tightLayout
                  ? 24.0
                  : compact
                  ? 27.0
                  : 31.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: MemberTheme.raised,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: MemberTheme.glassEdge),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 7),
                    const Icon(
                      Icons.search_rounded,
                      size: 15,
                      color: MemberTheme.muted,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: TextField(
                        key: const ValueKey('gym-store-search'),
                        controller: _searchController,
                        onChanged: (value) => setState(() => _query = value),
                        style: const TextStyle(
                          color: MemberTheme.ink,
                          fontSize: 10,
                          height: 1,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: 'Search gym essentials',
                          hintStyle: TextStyle(
                            color: MemberTheme.muted,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                    if (_query.isNotEmpty)
                      IconButton(
                        key: const ValueKey('gym-store-clear-search'),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 28,
                          height: 26,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded, size: 14),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(
              height: tightLayout
                  ? 13.0
                  : compact
                  ? 15.0
                  : 18.0,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Shop by category',
                  style: TextStyle(
                    color: MemberTheme.ink,
                    fontSize: tightLayout ? 10 : 11,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: tightLayout
                  ? 36.0
                  : compact
                  ? 40.0
                  : 46.0,
              child: Row(
                children: [
                  for (var i = 0; i < _categories.length; i++)
                    Expanded(
                      child: _categoryTile(
                        _categories[i],
                        compact,
                        tight: tightLayout,
                      ),
                    ),
                ],
              ),
            ),
            if (featured != null)
              _featuredBanner(featured, compact, tight: tightLayout)
            else
              Container(
                height: tightLayout
                    ? 43.0
                    : compact
                    ? 47.0
                    : 55.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: MemberTheme.raised,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: MemberTheme.glassEdge),
                ),
                child: const Text(
                  'No matching partner offers',
                  style: TextStyle(
                    color: MemberTheme.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            SizedBox(
              height: tightLayout
                  ? 13.0
                  : compact
                  ? 15.0
                  : 18.0,
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Current picks',
                      style: TextStyle(
                        color: MemberTheme.ink,
                        fontSize: 11,
                        height: 1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${campaigns.length} previews',
                    style: const TextStyle(
                      color: MemberTheme.muted,
                      fontSize: 8,
                      height: 1,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: tightLayout
                  ? 48.0
                  : compact
                  ? 52.0
                  : 60.0,
              child: campaigns.isEmpty
                  ? const Center(
                      child: Text(
                        'No matching Demo products',
                        style: TextStyle(color: MemberTheme.muted, fontSize: 9),
                      ),
                    )
                  : ListView.separated(
                      key: const ValueKey('gym-store-product-carousel'),
                      scrollDirection: Axis.horizontal,
                      itemCount: campaigns.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 5),
                      itemBuilder: (context, index) =>
                          _productCard(campaigns[index], compact),
                    ),
            ),
            SizedBox(
              height: tightLayout
                  ? 20.0
                  : compact
                  ? 23.0
                  : 27.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: MemberTheme.forestInk,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 7),
                    const Icon(
                      Icons.local_offer_outlined,
                      color: Colors.white,
                      size: 12,
                    ),
                    const SizedBox(width: 5),
                    const Expanded(
                      child: Text(
                        'Demo previews · Checkout not connected',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('gym-store-preview-offers'),
                      style: TextButton.styleFrom(
                        foregroundColor: MemberTheme.gold,
                        padding: const EdgeInsets.symmetric(horizontal: 7),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: featured == null
                          ? null
                          : () => _preview(featured),
                      child: const Text(
                        'Preview',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _categoryTile(
    _StoreCategory category,
    bool compact, {
    bool tight = false,
  }) {
    final selected = _category == category.label;
    return Semantics(
      button: true,
      selected: selected,
      label: '${category.label} category',
      child: InkWell(
        key: ValueKey('gym-store-category-${category.id}'),
        borderRadius: BorderRadius.circular(9),
        onTap: () =>
            setState(() => _category = selected ? 'All' : category.label),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 2),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: tight
                    ? 21
                    : compact
                    ? 25
                    : 29,
                height: tight
                    ? 21
                    : compact
                    ? 25
                    : 29,
                decoration: BoxDecoration(
                  color: selected ? MemberTheme.mint : MemberTheme.raised,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? MemberTheme.emerald
                        : MemberTheme.glassEdge,
                  ),
                ),
                child: Icon(
                  category.icon,
                  size: tight
                      ? 12
                      : compact
                      ? 14
                      : 16,
                  color: MemberTheme.emeraldDeep,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                category.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? MemberTheme.emeraldDeep : MemberTheme.muted,
                  fontSize: tight
                      ? 7
                      : compact
                      ? 8
                      : 9,
                  height: 1,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _featuredBanner(
    DashboardCampaign campaign,
    bool compact, {
    bool tight = false,
  }) {
    return InkWell(
      key: const ValueKey('gym-store-featured-campaign'),
      borderRadius: BorderRadius.circular(11),
      onTap: () => _preview(campaign),
      child: Container(
        height: tight
            ? 43
            : compact
            ? 47
            : 55,
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: MemberTheme.emeraldDeep,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: MemberTheme.emerald),
        ),
        child: Row(
          children: [
            if (campaign.asset.isNotEmpty)
              Image.asset(
                campaign.asset,
                width: tight
                    ? 32
                    : compact
                    ? 39
                    : 47,
                height: tight
                    ? 32
                    : compact
                    ? 39
                    : 47,
                fit: BoxFit.contain,
              )
            else
              Icon(
                campaign.fallbackIcon ?? Icons.local_offer_outlined,
                color: MemberTheme.gold,
                size: tight ? 24 : 28,
              ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    campaign.brand,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: MemberTheme.gold,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    campaign.offer,
                    maxLines: 1,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      height: 1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Text(
                    'Partner offer · Demo',
                    style: TextStyle(
                      color: Color(0xFFDCEDE4),
                      fontSize: 7,
                      height: 1,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: Colors.white,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _productCard(DashboardCampaign campaign, bool compact) {
    return InkWell(
      key: ValueKey('gym-store-product-${campaign.id}'),
      borderRadius: BorderRadius.circular(9),
      onTap: () => _preview(campaign),
      child: Container(
        width: compact ? 112 : 124,
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
        decoration: BoxDecoration(
          color: MemberTheme.surface,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: MemberTheme.glassEdge),
        ),
        child: Row(
          children: [
            if (campaign.asset.isNotEmpty)
              Image.asset(
                campaign.asset,
                width: compact ? 29 : 34,
                height: compact ? 40 : 46,
                fit: BoxFit.contain,
              )
            else
              Icon(
                campaign.fallbackIcon ?? Icons.fitness_center_rounded,
                size: 24,
                color: campaign.accent,
              ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    campaign.brand,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: MemberTheme.ink,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    campaign.offer,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: campaign.accent,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Text(
                    'Demo',
                    style: TextStyle(color: MemberTheme.muted, fontSize: 8),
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

void showMemberRewardsPreview(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => Container(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
      decoration: const BoxDecoration(
        color: MemberTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(
                Icons.card_giftcard_rounded,
                color: MemberTheme.burgundyBright,
                size: 20,
              ),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Member rewards preview',
                  style: TextStyle(
                    color: MemberTheme.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Rewards are not connected. The 250 Points figure is baked into the supplied sample artwork; no points balance, eligibility or redemption service is active.',
            style: TextStyle(
              color: MemberTheme.muted,
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () => Navigator.of(sheetContext).pop(),
            child: const Text('Close preview'),
          ),
        ],
      ),
    ),
  );
}

class MemberRewardsBanner extends StatelessWidget {
  const MemberRewardsBanner({required this.compact, super.key});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(compact ? 11 : 13);
    return AspectRatio(
      aspectRatio: compact ? 5.4 : 5.5,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => showMemberRewardsPreview(context),
          child: Ink(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFF797C1),
                  Color(0xFFFFEDF5),
                  Color(0xFFFFF7FB),
                  Color(0xFFF68BB9),
                ],
                stops: [0.0, 0.28, 0.72, 1.0],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: radius,
              border: Border.all(color: const Color(0xFFEFAAC6), width: 1.0),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1E9E1750),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
                BoxShadow(
                  color: Color(0xCCFFFFFF),
                  blurRadius: 1,
                  offset: Offset(0, -1),
                ),
              ],
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const Positioned.fill(
                  child: CustomPaint(painter: _MemberRewardsWavePainter()),
                ),
                Positioned.fill(
                  child: ArtworkEntrance(
                    motion: 1,
                    child: Image.asset(
                      'assets/material_pack/inbox/PulseVault/member_rewards_foreground_art.png',
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                      semanticLabel: 'Transparent member rewards artwork with BAD GYM athlete and gift box',
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 52 : 58,
                    vertical: 2,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Member Rewards',
                          maxLines: 1,
                          style: TextStyle(
                            color: const Color(0xFF9C174F),
                            fontSize: compact ? 16 : 19,
                            height: 1,
                            fontWeight: FontWeight.w800,
                            fontStyle: FontStyle.italic,
                            letterSpacing: -0.55,
                          ),
                        ),
                      ),
                      SizedBox(height: compact ? 1 : 2),
                      Text(
                        'Train · Earn · Redeem',
                        maxLines: 1,
                        style: TextStyle(
                          color: const Color(0xFF381B2B),
                          fontSize: compact ? 8 : 9.5,
                          height: 1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: compact ? 2 : 3),
                      Container(
                        height: compact ? 17 : 19,
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 9 : 12,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFE87A), Color(0xFFF5C83D)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE5B62F)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x24A56A10),
                              blurRadius: 3,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.workspace_premium_rounded,
                              color: const Color(0xFF8E4A12),
                              size: compact ? 11 : 13,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '250 Points',
                              style: TextStyle(
                                color: const Color(0xFF8E4A12),
                                fontSize: compact ? 9 : 10,
                                height: 1,
                                fontWeight: FontWeight.w900,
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
        ),
      ),
    );
  }
}

class _MemberRewardsWavePainter extends CustomPainter {
  const _MemberRewardsWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final silkBand = Path()
      ..moveTo(0, size.height * 0.56)
      ..cubicTo(
        size.width * 0.18,
        size.height * 0.12,
        size.width * 0.42,
        size.height * 0.96,
        size.width * 0.68,
        size.height * 0.34,
      )
      ..cubicTo(
        size.width * 0.82,
        size.height * 0.04,
        size.width * 0.92,
        size.height * 0.55,
        size.width,
        size.height * 0.25,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      silkBand,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x55EA4C92), Color(0x28FFBFD9), Color(0x5CE9448C)],
        ).createShader(Offset.zero & size),
    );

    final topRibbon = Path()
      ..moveTo(0, size.height * 0.26)
      ..cubicTo(
        size.width * 0.22,
        size.height * 0.72,
        size.width * 0.52,
        size.height * 0.02,
        size.width,
        size.height * 0.58,
      );
    canvas.drawPath(
      topRibbon,
      Paint()
        ..color = const Color(0x4DE03783)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    final lowerGlow = Path()
      ..moveTo(0, size.height * 0.84)
      ..cubicTo(
        size.width * 0.30,
        size.height * 0.36,
        size.width * 0.66,
        size.height * 0.94,
        size.width,
        size.height * 0.48,
      );
    canvas.drawPath(
      lowerGlow,
      Paint()
        ..color = const Color(0x66FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    final sparklePaint = Paint()..color = const Color(0xFFFFD84D);
    for (final pt in <Offset>[
      Offset(size.width * 0.28, size.height * 0.26),
      Offset(size.width * 0.72, size.height * 0.24),
      Offset(size.width * 0.76, size.height * 0.68),
      Offset(size.width * 0.31, size.height * 0.76),
    ]) {
      canvas.drawCircle(pt, 1.8, sparklePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MemberRewardsWavePainter oldDelegate) => false;
}

class MemberRewardsPreview extends StatelessWidget {
  const MemberRewardsPreview({
    required this.compact,
    required this.palette,
    super.key,
  });
  final bool compact;
  final MemberPlanPalette palette;

  void _showPreview(BuildContext context) => showMemberRewardsPreview(context);

  @override
  Widget build(BuildContext context) {
    const milestones = <(String, IconData)>[
      ('Visits', Icons.event_available_rounded),
      ('Training', Icons.fitness_center_rounded),
      ('Renewal', Icons.workspace_premium_rounded),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        // On very short detail panels, keep a one-line interactive summary.
        // The full banner remains in the main dashboard above the analytics.
        if (constraints.maxHeight < 120) {
          return Row(
            children: [
              Expanded(
                child: InkWell(
                  key: const ValueKey('member-rewards-banner'),
                  onTap: () => _showPreview(context),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.card_giftcard_rounded,
                          color: MemberTheme.burgundyBright,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Text(
                                'Member rewards',
                                maxLines: 1,
                                style: TextStyle(
                                  color: MemberTheme.ink,
                                  fontSize: 10,
                                  height: 1,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Train · Earn · Redeem',
                                maxLines: 1,
                                style: TextStyle(
                                  color: MemberTheme.muted,
                                  fontSize: 7.5,
                                  height: 1,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              TextButton(
                key: const ValueKey('member-rewards-preview'),
                onPressed: () => _showPreview(context),
                style: TextButton.styleFrom(
                  foregroundColor: MemberTheme.emeraldDeep,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Preview',
                  style: TextStyle(fontSize: 8, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.card_giftcard_rounded,
                  color: MemberTheme.burgundyBright,
                  size: 15,
                ),
                SizedBox(width: 5),
                Text(
                  'Member rewards',
                  style: TextStyle(
                    color: MemberTheme.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            MemberRewardsBanner(
              compact: compact,
              key: const ValueKey('member-rewards-banner'),
            ),
            SizedBox(
              height: compact ? 16 : 20,
              child: const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Reward milestones',
                  style: TextStyle(
                    color: MemberTheme.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: compact ? 55 : 66,
              child: Row(
                children: [
                  for (var i = 0; i < milestones.length; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: MemberTheme.raised,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: MemberTheme.glassEdge),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              milestones[i].$2,
                              color: palette.accent,
                              size: 17,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              milestones[i].$1,
                              maxLines: 1,
                              style: const TextStyle(
                                color: MemberTheme.ink,
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Text(
                              'Not linked',
                              maxLines: 1,
                              style: TextStyle(
                                color: MemberTheme.muted,
                                fontSize: 7,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              height: compact ? 31 : 38,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: MemberTheme.mint,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: MemberTheme.glassEdge),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Points and cashback are not connected',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: MemberTheme.ink,
                        fontSize: 8,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  TextButton(
                    key: const ValueKey('member-rewards-preview'),
                    onPressed: () => _showPreview(context),
                    style: TextButton.styleFrom(
                      foregroundColor: MemberTheme.emeraldDeep,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Preview',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StoreCategory {
  const _StoreCategory(this.id, this.label, this.icon);
  final String id;
  final String label;
  final IconData icon;
}
