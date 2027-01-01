import 'package:flutter/material.dart';

import '../data/dashboard_campaigns.dart';
import '../studio_editor/studio_editor.dart';
import '../theme/dashboard_glass_surface.dart';
import '../theme/member_theme.dart';
import 'ad_motion.dart';
import 'sponsored_campaign.dart';
import 'ui_ux_feature_widgets.dart';

/// Native Flutter adaptation of the supplied commerce references for the
/// member-facing gym store. All catalogue values remain local Demo previews.
class GymStoreDiscovery extends StatefulWidget {
  const GymStoreDiscovery({
    required this.compact,
    required this.palette,
    this.initialCategory = 'All',
    this.onViewPlan,
    super.key,
  });
  final bool compact;
  final MemberPlanPalette palette;
  final String initialCategory;

  /// Opens the member's plan/pass details from the floating "View plan" pill.
  final VoidCallback? onViewPlan;
  @override
  State<GymStoreDiscovery> createState() => _GymStoreDiscoveryState();
}

class _GymStoreDiscoveryState extends State<GymStoreDiscovery> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _category = 'All';
  final Set<String> _added = <String>{};
  bool _weekExpanded = false;
  bool _picksExpanded = false;

  static const _categories = <_StoreCategory>[
    _StoreCategory('all', 'All', Icons.grid_view_rounded),
    _StoreCategory('protein', 'Protein', Icons.local_drink_outlined),
    _StoreCategory('creatine', 'Creatine', Icons.science_outlined),
    _StoreCategory('pre-workout', 'Pre-Workout', Icons.bolt_rounded),
    _StoreCategory('accessories', 'Accessories', Icons.fitness_center_outlined),
    _StoreCategory('training-gear', 'Training', Icons.directions_run_rounded),
    _StoreCategory('recovery', 'Recovery', Icons.favorite_rounded),
  ];

  static const _campaigns = <DashboardCampaign>[
    DashboardCampaigns.wheyTop,
    DashboardCampaigns.creatineWorkout,
    DashboardCampaigns.gymSquad,
    DashboardCampaigns.protinexAttendance,
    DashboardCampaigns.fatLossBody,
    DashboardCampaigns.hydration7up,
    DashboardCampaigns.litchiDrink,
    DashboardCampaigns.proteinYogurt,
    DashboardCampaigns.beautyGrooming,
    DashboardCampaigns.iceCreamTreat,
    DashboardCampaigns.shakerAccessories,
    DashboardCampaigns.trainingGear,
    DashboardCampaigns.wheyRecovery,
  ];

  /// Curated "Current picks" row matching Image 5 (Whey Protein, Creatine, Squad PT).
  static const _currentPicks = <DashboardCampaign>[
    DashboardCampaigns.wheyTop,
    DashboardCampaigns.creatineWorkout,
    DashboardCampaigns.gymSquad,
    DashboardCampaigns.protinexAttendance,
    DashboardCampaigns.fatLossBody,
    DashboardCampaigns.sbiPayment,
    DashboardCampaigns.hydration7up,
  ];

  /// Editorial "Featured this week" strip (owner shopping-app concept): the
  /// physical-product offers with real discount copy. Independent of the
  /// category filter, the way a storefront's featured rail behaves.
  static const _weekPicks = <DashboardCampaign>[
    DashboardCampaigns.wheyTop,
    DashboardCampaigns.creatineWorkout,
    DashboardCampaigns.hydration7up,
    DashboardCampaigns.proteinYogurt,
    DashboardCampaigns.shakerAccessories,
    DashboardCampaigns.litchiDrink,
  ];

  /// Illustrative Demo-store prices so the offer cards can carry a real
  /// shopping price row. The storefront has no checkout (see the Demo bar)
  /// and no verified price exists in DashboardCampaigns — these are display
  /// only, never a claim about a real offer.
  static const _demoPrices = <String, String>{
    'muscleblaze-creatine-25': '₹1,499',
    'creatine-workout-15': '₹999',
    '7up-hydration-zone': '₹99',
    'protein-yogurt-shake': '₹129',
    'shaker-accessories': '₹499',
    'morton-litchi-drink': '₹79',
  };

  static const _demoOriginalPrices = <String, String>{
    'muscleblaze-creatine-25': '₹1,999',
    'creatine-workout-15': '₹1,177',
    '7up-hydration-zone': '₹120',
    'protein-yogurt-shake': '₹160',
    'shaker-accessories': '₹699',
    'morton-litchi-drink': '₹99',
  };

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
      case 'Pre-Workout':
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

  Widget _storeTag(
    String id,
    Widget child, {
    double radius = 12,
    bool isGraphic = false,
  }) => DebugBoundsTag(
    label: id,
    radius: radius,
    isGraphic: isGraphic,
    color: const Color(0xFF8B5CF6),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final campaigns = _visibleCampaigns;
    final featured = campaigns.isEmpty ? null : campaigns.first;
    // The default storefront shows the curated three-card picks strip; once a
    // category or search is active the strip follows the filtered catalogue.
    final picks = _category == 'All' && _query.trim().isEmpty && !_picksExpanded
        ? _currentPicks
        : campaigns;
    // "Featured this week" collapses to the first four cards; See all swaps
    // in the full strip without changing the section height.
    final week = _weekExpanded ? _weekPicks : _weekPicks.take(4).toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        // Threshold raised 225 -> 240 (b44): removing the performance
        // banner gave the workspace ~63dp more height, which pushed the
        // 320x640 layout just past the old threshold into the fixed-height
        // branch whose children sum to 234dp — a 3px RenderFlex overflow.
        // Below the tight threshold the compact scroll composition is used
        // instead; non-Aura themes reserve more height before switching
        // (330dp), while Aura keeps 245dp. At the 360x780 reference the store
        // is ~390dp tall, unaffected either way.
        final auraMode = LayoutDebugController.instance.uiAuraPearlMode;
        final tightThreshold = auraMode ? 245.0 : 330.0;
        final tightLayout =
            constraints.hasBoundedHeight &&
            (constraints.maxHeight < tightThreshold ||
                MediaQuery.textScalerOf(context).scale(1.0) > 1.02);
        final compact = widget.compact || tightLayout;
        final surface = DashboardSurfacePalette.resolve();
        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _storeTag(
              'Store:SearchBar',
              SizedBox(
                height: tightLayout
                    ? 22.0
                    : compact
                    ? 25.0
                    : 29.0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: surface.isDarkSurface
                        ? surface.subtleFill
                        : LayoutDebugController.instance.uiAuraPearlMode
                        ? const Color(0xFFF1F5F9)
                        : const Color(0xFFFFF4E3),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: surface.isDarkSurface
                          ? surface.borderColor
                          : LayoutDebugController.instance.uiAuraPearlMode
                          ? const Color(0xFFE2E8F0)
                          : const Color(0xFFE9D7FF),
                      width: 1.15,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x120F172A),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 8),
                      Icon(
                        Icons.search_rounded,
                        size: 16,
                        color: surface.muted,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextField(
                          key: const ValueKey('gym-store-search'),
                          controller: _searchController,
                          onChanged: (value) => setState(() => _query = value),
                          style: TextStyle(
                            color: surface.ink,
                            fontSize: compact ? 10.8 : 11.8,
                            height: 1,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: 'Search gym essentials',
                            hintStyle: TextStyle(
                              color: surface.muted,
                              fontSize: compact ? 10.5 : 11.5,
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
                          icon: Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: surface.ink,
                          ),
                        )
                      else
                        IconButton(
                          key: const ValueKey('gym-store-filter-search'),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 28,
                            height: 26,
                          ),
                          onPressed: () => _showCategorySheet(context),
                          icon: Icon(
                            LayoutDebugController.instance.uiAuraPearlMode
                                ? Icons.mic_none_rounded
                                : Icons.tune_rounded,
                            size: 14,
                            color: surface.isDarkSurface
                                ? surface.muted
                                : LayoutDebugController.instance.uiAuraPearlMode
                                ? MemberTheme.muted
                                : const Color(0xFF7028D9),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(
              height: tightLayout
                  ? 13.0
                  : compact
                  ? 16.0
                  : 19.0,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Shop by category',
                      style: TextStyle(
                        color: surface.ink,
                        fontSize: tightLayout ? 10.8 : 12.0,
                        height: 1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  _seeAllLink(
                    key: const ValueKey('gym-store-see-all-categories'),
                    onTap: () => _showCategorySheet(context),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: tightLayout
                  ? 32.0
                  : compact
                  ? 38.0
                  : 44.0,
              child: Builder(
                builder: (context) {
                  final visibleCats =
                      LayoutDebugController.instance.uiAuraPearlMode
                      ? _categories.skip(1).toList()
                      : _categories;
                  return Row(
                    children: [
                      for (var i = 0; i < visibleCats.length; i++)
                        Expanded(
                          child: _categoryTile(
                            visibleCats[i],
                            compact,
                            tight: tightLayout,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            if (featured != null)
              _featuredBanner(featured, compact, tight: tightLayout)
            else
              Container(
                height: tightLayout
                    ? 44.0
                    : compact
                    ? 48.0
                    : 56.0,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: surface.subtleFill,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: surface.borderColor),
                ),
                child: Text(
                  'No matching partner offers',
                  style: TextStyle(
                    color: surface.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (week.isNotEmpty) ...[
              SizedBox(
                height: tightLayout
                    ? 13.0
                    : compact
                    ? 16.0
                    : 19.0,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Featured this week',
                        style: TextStyle(
                          color: surface.ink,
                          fontSize: tightLayout ? 10.8 : 12.0,
                          height: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _seeAllLink(
                      key: const ValueKey('gym-store-see-all-week'),
                      onTap: () =>
                          setState(() => _weekExpanded = !_weekExpanded),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: tightLayout
                    ? 62.0
                    : compact
                    ? 70.0
                    : 80.0,
                child: LayoutBuilder(
                  builder: (context, wBox) {
                    final cardW = LayoutDebugController.instance.uiAuraPearlMode
                        ? ((wBox.maxWidth - 5.5) / 2.0).clamp(110.0, 180.0)
                        : null;
                    return ListView.separated(
                      key: const ValueKey('gym-store-week-carousel'),
                      scrollDirection: Axis.horizontal,
                      itemCount: week.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 5.5),
                      itemBuilder: (context, index) => _offerCard(
                        week[index],
                        compact,
                        tight: tightLayout,
                        widthOverride: cardW,
                      ),
                    );
                  },
                ),
              ),
            ],
            SizedBox(
              height: tightLayout
                  ? 13.0
                  : compact
                  ? 16.0
                  : 19.0,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Current picks',
                      style: TextStyle(
                        color: surface.ink,
                        fontSize: tightLayout ? 10.8 : 12.0,
                        height: 1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '${picks.length} previews',
                    style: TextStyle(
                      color: surface.muted,
                      fontSize: 9.2,
                      height: 1,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 5),
                  _seeAllLink(
                    key: const ValueKey('gym-store-see-all-picks'),
                    onTap: () =>
                        setState(() => _picksExpanded = !_picksExpanded),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: tightLayout
                  ? 50.0
                  : compact
                  ? 58.0
                  : 66.0,
              child: picks.isEmpty
                  ? Center(
                      child: Text(
                        'No matching Demo products',
                        style: TextStyle(color: surface.muted, fontSize: 10),
                      ),
                    )
                  : (LayoutDebugController.instance.uiAuraPearlMode &&
                        widget.onViewPlan != null &&
                        !_picksExpanded &&
                        _category == 'All' &&
                        _query.trim().isEmpty &&
                        picks.length >= 2)
                  ? Row(
                      children: [
                        Expanded(
                          flex: 38,
                          child: _productCard(
                            picks.first,
                            compact,
                            tight: tightLayout,
                            fillWidth: true,
                            showStars: true,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          flex: 28,
                          child: Center(child: _viewPlanPill()),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          flex: 34,
                          child: _productCard(
                            picks.last,
                            compact,
                            tight: tightLayout,
                            fillWidth: true,
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      key: const ValueKey('gym-store-product-carousel'),
                      scrollDirection: Axis.horizontal,
                      itemCount: picks.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 5.5),
                      itemBuilder: (context, index) => _productCard(
                        picks[index],
                        compact,
                        tight: tightLayout,
                      ),
                    ),
            ),
            SizedBox(
              height: tightLayout
                  ? 18.0
                  : compact
                  ? 21.0
                  : 25.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: surface.isDarkSurface
                      ? surface.subCardGradient(
                          tint: const Color(0xFF10B981),
                          tintStrength: 0.18,
                        )
                      : const LinearGradient(
                          colors: [Color(0xFFEAF9EF), Color(0xFFD6F3E1)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: surface.isDarkSurface
                        ? const Color(0xFF34D399).withValues(alpha: 0.55)
                        : const Color(0xFF7BD89E),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 7),
                    Icon(
                      Icons.local_offer_outlined,
                      color: surface.isDarkSurface
                          ? const Color(0xFF4ADE80)
                          : const Color(0xFF0F8A4A),
                      size: 12.5,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Demo previews · Checkout not connected',
                          maxLines: 1,
                          style: TextStyle(
                            color: surface.isDarkSurface
                                ? surface.ink
                                : const Color(0xFF134E2A),
                            fontSize: 8.8,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('gym-store-preview-offers'),
                      style: TextButton.styleFrom(
                        foregroundColor: surface.isDarkSurface
                            ? const Color(0xFF4ADE80)
                            : const Color(0xFF3F6B00),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: featured == null
                          ? null
                          : () => _preview(featured),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Preview',
                            style: TextStyle(
                              fontSize: 10.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(width: 1),
                          Icon(Icons.chevron_right_rounded, size: 13),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
        final inlineActive =
            LayoutDebugController.instance.uiAuraPearlMode &&
            widget.onViewPlan != null &&
            !_picksExpanded &&
            _category == 'All' &&
            _query.trim().isEmpty &&
            picks.length >= 2;
        if (widget.onViewPlan == null || inlineActive) {
          return constraints.hasBoundedHeight
              ? SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: content,
                  ),
                )
              : content;
        }
        if (!constraints.hasBoundedHeight) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              content,
              const SizedBox(height: 6),
              Center(child: _viewPlanPill()),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 4),
                child: content,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 2),
              child: Center(child: _viewPlanPill()),
            ),
          ],
        );
      },
    );
  }

  /// Shared "See all ›" affordance for the storefront section headers.
  Widget _seeAllLink({required Key key, required VoidCallback onTap}) {
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(6),
      onTap: onTap,
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'See all',
              style: TextStyle(
                color: MemberTheme.neon,
                fontSize: 9.4,
                height: 1,
                fontWeight: FontWeight.w800,
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 11,
              color: MemberTheme.neon,
            ),
          ],
        ),
      ),
    );
  }

  /// Floating plan pill anchored to the bottom of the storefront.
  Widget _viewPlanPill() {
    return _storeTag(
      'Store:ViewPlan',
      Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('gym-store-view-plan'),
          borderRadius: BorderRadius.circular(999),
          onTap: widget.onViewPlan,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2.5),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF00B96B), Color(0xFF17C76A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: const Color(0xFF86EFAC).withValues(alpha: 0.72),
                width: 1.0,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x3D00B96B),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.play_arrow_rounded,
                    size: 13,
                    color: Color(0xFFFFEA47),
                  ),
                  SizedBox(width: 3),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'View plan',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9.4,
                          height: 1.0,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 0.5),
                      Text(
                        'Get fitter. Live better.',
                        style: TextStyle(
                          color: Color(0xE6FFFFFF),
                          fontSize: 5.8,
                          height: 1.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      radius: 999,
    );
  }

  /// "See all" on the category header opens the full category grid.
  void _showCategorySheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        decoration: const BoxDecoration(
          color: MemberTheme.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'All categories',
              style: TextStyle(
                color: MemberTheme.ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final category in _categories)
                  Builder(
                    builder: (tileContext) {
                      final selected = _category == category.label;
                      return InkWell(
                        key: ValueKey('gym-store-sheet-${category.id}'),
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          setState(() => _category = category.label);
                          Navigator.of(sheetContext).pop();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? MemberTheme.neon
                                : MemberTheme.raised,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selected
                                  ? MemberTheme.neon
                                  : MemberTheme.glassEdge,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                category.icon,
                                size: 14,
                                color: selected
                                    ? Colors.white
                                    : MemberTheme.muted,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                category.label,
                                style: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : MemberTheme.ink,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _categoryTile(
    _StoreCategory category,
    bool compact, {
    bool tight = false,
  }) {
    final selected = _category == category.label;
    final surface = DashboardSurfacePalette.resolve();
    return _storeTag(
      'Store:Cat:${category.id}',
      Semantics(
        button: true,
        selected: selected,
        label: '${category.label} category',
        child: InkWell(
          key: ValueKey('gym-store-category-${category.id}'),
          borderRadius: BorderRadius.circular(9),
          onTap: () =>
              setState(() => _category = selected ? 'All' : category.label),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 1),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: tight
                        ? 20
                        : compact
                        ? 23
                        : 27,
                    height: tight
                        ? 20
                        : compact
                        ? 23
                        : 27,
                    decoration: BoxDecoration(
                      gradient: selected
                          ? const LinearGradient(
                              colors: [Color(0xFF18C954), Color(0xFF0A8F4A)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : null,
                      color: selected
                          ? null
                          : (surface.isDarkSurface
                                ? Colors.white.withValues(alpha: 0.12)
                                : const Color(0xFFF3FAF6)),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? const Color(0xFFFFFFFF)
                            : (surface.isDarkSurface
                                  ? Colors.white.withValues(alpha: 0.28)
                                  : const Color(0xFFBBF7D0)),
                      ),
                      boxShadow: selected
                          ? const [
                              BoxShadow(
                                color: Color(0x400A8F4A),
                                blurRadius: 4,
                                offset: Offset(0, 1.5),
                              ),
                            ]
                          : const [
                              BoxShadow(
                                color: Color(0x16086B35),
                                blurRadius: 3.5,
                                offset: Offset(1, 1.5),
                              ),
                              BoxShadow(
                                color: Color(0x2EFFFFFF),
                                blurRadius: 2.5,
                                offset: Offset(-1, -1),
                              ),
                            ],
                    ),
                    child: Icon(
                      category.icon,
                      size: tight
                          ? 12
                          : compact
                          ? 14
                          : 16,
                      color: selected
                          ? Colors.white
                          : surface.isDarkSurface
                          ? const Color(0xFF6EE7B7)
                          : LayoutDebugController.instance.uiAuraPearlMode
                          ? switch (category.id) {
                              'protein' => const Color(0xFF2563EB),
                              'creatine' => const Color(0xFF0284C7),
                              'pre-workout' => const Color(0xFF16A34A),
                              'accessories' => const Color(0xFF1E3A8A),
                              'training-gear' => const Color(0xFF15803D),
                              _ => const Color(0xFF16A34A),
                            }
                          : const Color(0xFF0E7C44),
                    ),
                  ),
                  const SizedBox(height: 1.5),
                  Text(
                    category.label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selected ? const Color(0xFF22C55E) : surface.ink,
                      fontSize: tight
                          ? 7.2
                          : compact
                          ? 7.7
                          : 8.3,
                      letterSpacing: -0.25,
                      height: 1,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(height: 1.5),
                    Container(
                      width: 16,
                      height: 2,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0C831F),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      radius: 9,
    );
  }

  Widget _featuredBanner(
    DashboardCampaign campaign,
    bool compact, {
    bool tight = false,
  }) {
    final isWheyHero = campaign.id == DashboardCampaigns.wheyTop.id;
    return _storeTag(
      'Store:HeroBanner',
      InkWell(
        key: const ValueKey('gym-store-featured-campaign'),
        borderRadius: BorderRadius.circular(13),
        onTap: () => _preview(campaign),
        child: Container(
          height: tight
              ? 52
              : compact
              ? 60
              : 70,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF7028D9), Color(0xFF853BEF), Color(0xFFA855F7)],
              stops: [0.0, 0.55, 1.0],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFE9D7FF).withValues(alpha: 0.72),
              width: 1.25,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x3328105B),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            margin: const EdgeInsets.only(right: 4),
                            decoration: const BoxDecoration(
                              color: Color(0xFFB8EF32),
                              shape: BoxShape.circle,
                            ),
                          ),
                          Text(
                            campaign.brand,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFE9D7FF),
                              fontSize: 10.0,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        isWheyHero ? 'WHEY PROTEIN' : campaign.offer,
                        maxLines: 1,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18.0,
                          height: 1.02,
                          fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        isWheyHero
                            ? '24g Protein | 5.5g BCAA | Low Sugar'
                            : campaign.headline,
                        style: const TextStyle(
                          color: Color(0xFFF3EAFE),
                          fontSize: 9.0,
                          height: 1.05,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              if (isWheyHero)
                _storeTag(
                  'Store:HeroImg',
                  LayoutDebugController.instance.buildResolvedImage(
                    'Store:HeroImg',
                    'assets/material_pack/inbox/PulseVault/01_whey_protein_tub_cutout.png',
                    width: tight
                        ? 90
                        : compact
                        ? 104
                        : 118,
                    height: tight
                        ? 46
                        : compact
                        ? 54
                        : 64,
                    fit: BoxFit.contain,
                  ),
                  radius: 8,
                  isGraphic: true,
                )
              else if (campaign.asset.isNotEmpty)
                _storeTag(
                  'Store:HeroImg',
                  LayoutDebugController.instance.buildResolvedImage(
                    'Store:HeroImg',
                    campaign.asset,
                    width: tight
                        ? 56
                        : compact
                        ? 64
                        : 76,
                    height: tight
                        ? 48
                        : compact
                        ? 54
                        : 62,
                    fit: BoxFit.contain,
                  ),
                  radius: 8,
                  isGraphic: true,
                )
              else
                Icon(
                  campaign.fallbackIcon ?? Icons.local_offer_outlined,
                  color: const Color(0xFF82B1FF),
                  size: tight ? 28 : 34,
                ),
              const SizedBox(width: 4),
              Container(
                width: tight ? 22 : 26,
                height: tight ? 22 : 26,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x28000000),
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF065E2A),
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
      radius: 13,
    );
  }

  /// Storefront cards keep the discount readable even when the campaign
  /// offer carries a product prefix such as "Creatine 15% OFF".
  String _cardOffer(DashboardCampaign campaign) {
    final match = RegExp(
      r'(?:Flat\s+)?\d+%\s*OFF',
      caseSensitive: false,
    ).firstMatch(campaign.offer);
    return (match?.group(0) ?? campaign.offer).toUpperCase();
  }

  Widget _productCard(
    DashboardCampaign campaign,
    bool compact, {
    bool tight = false,
    bool fillWidth = false,
    bool showStars = false,
  }) {
    final imgW = fillWidth ? (compact ? 24.0 : 28.0) : (compact ? 40.0 : 46.0);
    final surface = DashboardSurfacePalette.resolve();
    return _storeTag(
      'Store:Pick:${campaign.id}',
      InkWell(
        key: ValueKey('gym-store-product-${campaign.id}'),
        borderRadius: BorderRadius.circular(11),
        onTap: () => _preview(campaign),
        child: SizedBox(
          width: fillWidth
              ? double.infinity
              : (tight ? 98 : (compact ? 106 : 114)),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    gradient: surface.isDarkSurface
                        ? surface.subCardGradient(
                            tint: campaign.accent,
                            tintStrength: 0.16,
                          )
                        : LinearGradient(
                            colors: [
                              Color.lerp(Colors.white, campaign.accent, 0.14)!,
                              const Color(0xFFFFFFFF),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: campaign.accent.withValues(
                        alpha: surface.isDarkSurface ? 0.50 : 0.34,
                      ),
                      width: 1.1,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x160F172A),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: PurelySplashCurvePainter(
                              splashColor: campaign.accent.withValues(
                                alpha: surface.isDarkSurface ? 0.22 : 0.16,
                              ),
                              shadowColor: const Color(0x220F172A),
                              rightAnchored: false,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(imgW + 5, 4, 5, 4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                campaign.cardLabel,
                                maxLines: 1,
                                style: TextStyle(
                                  color: surface.ink,
                                  fontSize: 10.8,
                                  height: 1,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 1.5),
                              Text(
                                _cardOffer(campaign),
                                maxLines: 1,
                                style: TextStyle(
                                  color: surface.isDarkSurface
                                      ? const Color(0xFFFB7185)
                                      : MemberTheme.rose,
                                  fontSize: 10.0,
                                  height: 1,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 1.5),
                              if (showStars)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.star_rounded,
                                      color: Color(0xFFF59E0B),
                                      size: 9,
                                    ),
                                    const Icon(
                                      Icons.star_rounded,
                                      color: Color(0xFFF59E0B),
                                      size: 9,
                                    ),
                                    const Icon(
                                      Icons.star_rounded,
                                      color: Color(0xFFF59E0B),
                                      size: 9,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      '4.8 (2.5k)',
                                      style: TextStyle(
                                        color: surface.muted,
                                        fontSize: 7.4,
                                        height: 1,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                )
                              else
                                Text(
                                  'Demo',
                                  style: TextStyle(
                                    color: surface.muted,
                                    fontSize: 8.8,
                                    height: 1,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 2,
                top: 2,
                bottom: 2,
                width: imgW,
                child: IgnorePointer(
                  ignoring: !LayoutDebugController.instance.enabled,
                  child: _storeTag(
                    'Store:PickArt:${campaign.id}',
                    campaign.asset.isNotEmpty
                        ? LayoutDebugController.instance.buildResolvedImage(
                            'Store:PickArt:${campaign.id}',
                            campaign.asset,
                            fit: BoxFit.contain,
                            alignment: Alignment.bottomCenter,
                          )
                        : Icon(
                            campaign.fallbackIcon ??
                                Icons.fitness_center_rounded,
                            size: 26,
                            color: campaign.accent,
                          ),
                    radius: 8,
                    isGraphic: true,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Shopping-concept offer card: product art, name, real discount copy,
  /// Demo price and an Add affordance. Card tap opens the existing preview
  /// sheet; Add toggles the local Demo basket only (no checkout exists).
  Widget _offerCard(
    DashboardCampaign campaign,
    bool compact, {
    bool tight = false,
    double? widthOverride,
  }) {
    final imgW = compact ? 38.0 : 44.0;
    final added = _added.contains(campaign.id);
    final price = _demoPrices[campaign.id];
    final origPrice = _demoOriginalPrices[campaign.id];
    final surface = DashboardSurfacePalette.resolve();
    return _storeTag(
      'Store:Week:${campaign.id}',
      InkWell(
        key: ValueKey('gym-store-offer-${campaign.id}'),
        borderRadius: BorderRadius.circular(11),
        onTap: () => _preview(campaign),
        child: SizedBox(
          width: widthOverride ?? (tight ? 126 : (compact ? 134 : 142)),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    gradient: surface.isDarkSurface
                        ? surface.subCardGradient(
                            tint: campaign.accent,
                            tintStrength: 0.14,
                          )
                        : LinearGradient(
                            colors: [
                              Color.lerp(Colors.white, campaign.accent, 0.12)!,
                              const Color(0xFFFFFFFF),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: campaign.accent.withValues(
                        alpha: surface.isDarkSurface ? 0.50 : 0.34,
                      ),
                      width: 1.1,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x160F172A),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: PurelySplashCurvePainter(
                              splashColor: campaign.accent.withValues(
                                alpha: surface.isDarkSurface ? 0.22 : 0.14,
                              ),
                              shadowColor: const Color(0x220F172A),
                              rightAnchored: false,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(imgW + 5, 5, 5, 5),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              campaign.cardLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: surface.ink,
                                fontSize: 9.8,
                                height: 1,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2.5),
                            Text(
                              _cardOffer(campaign),
                              maxLines: 1,
                              style: TextStyle(
                                color: surface.isDarkSurface
                                    ? const Color(0xFFFB7185)
                                    : MemberTheme.rose,
                                fontSize: 9.0,
                                height: 1,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4.5),
                            Row(
                              children: [
                                if (price != null)
                                  // Scales down instead of overflowing the tight
                                  // card: the demo price row must never push the
                                  // Add affordance out of the hit area.
                                  Expanded(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Text(
                                            price,
                                            style: TextStyle(
                                              color: surface.isDarkSurface
                                                  ? const Color(0xFF4ADE80)
                                                  : const Color(0xFF008E50),
                                              fontSize: 11,
                                              height: 1,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          if (origPrice != null) ...[
                                            const SizedBox(width: 3),
                                            Text(
                                              origPrice,
                                              style: TextStyle(
                                                color: surface.isDarkSurface
                                                    ? surface.muted
                                                    : const Color(0xFF898397),
                                                fontSize: 8.6,
                                                height: 1,
                                                fontWeight: FontWeight.w600,
                                                decoration:
                                                    TextDecoration.lineThrough,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                if (price == null) const Spacer(),
                                _addButton(campaign, added),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 2,
                top: 2,
                bottom: 2,
                width: imgW,
                child: IgnorePointer(
                  ignoring: !LayoutDebugController.instance.enabled,
                  child: _storeTag(
                    'Store:WeekArt:${campaign.id}',
                    campaign.asset.isNotEmpty
                        ? LayoutDebugController.instance.buildResolvedImage(
                            'Store:WeekArt:${campaign.id}',
                            campaign.asset,
                            fit: BoxFit.contain,
                            alignment: Alignment.bottomCenter,
                          )
                        : Icon(
                            campaign.fallbackIcon ??
                                Icons.fitness_center_rounded,
                            size: 24,
                            color: campaign.accent,
                          ),
                    radius: 8,
                    isGraphic: true,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      radius: 12,
    );
  }

  Widget _addButton(DashboardCampaign campaign, bool added) {
    return InkWell(
      key: ValueKey('gym-store-add-${campaign.id}'),
      borderRadius: BorderRadius.circular(7),
      onTap: () => setState(() {
        if (!_added.remove(campaign.id)) _added.add(campaign.id);
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: added ? const Color(0xFFF5F4F0) : null,
          gradient: added
              ? null
              : const LinearGradient(
                  colors: [Color(0xFF00B96B), Color(0xFF17C76A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: added ? const Color(0xFFD6D3D1) : const Color(0xFF008E50),
            width: 0.7,
          ),
        ),
        child: Text(
          added ? 'Added' : 'Add',
          style: TextStyle(
            color: added ? MemberTheme.muted : Colors.white,
            fontSize: 8.8,
            height: 1,
            fontWeight: FontWeight.w900,
          ),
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
              // Owner b154: maroon rewards banner -> light rose glass.
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFFFF1F7),
                  Color(0xFFFDE2EE),
                  Color(0xFFF9D3E5),
                  Color(0xFFFFE9F3),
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
                  color: Color(0x59FFE3EF),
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
                      semanticLabel:
                          'Transparent member rewards artwork with BAD GYM athlete and gift box',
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
                            color: const Color(0xFF8A1C4E),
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
                          color: const Color(0xFFB0346F),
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
