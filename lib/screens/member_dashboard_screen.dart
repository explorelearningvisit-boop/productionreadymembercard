import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/sample_member.dart';
import '../data/gym_activity.dart';
import '../data/gym_activity_store.dart';
import 'activity_center_screen.dart';
import '../data/dashboard_navigation.dart';
import '../data/dashboard_campaigns.dart';
import '../theme/member_theme.dart';
import '../widgets/ad_motion.dart';
import '../widgets/attendance_panel.dart';
import '../widgets/dashboard_primitives.dart';
import '../widgets/gym_store_discovery.dart';
import '../widgets/sponsored_campaign.dart';
import '../widgets/perspective_tilt.dart';

class MemberDashboardScreen extends StatefulWidget {
  const MemberDashboardScreen({
    this.member = MemberSample.demo,
    this.autoRotateModules = false,
    super.key,
  });

  final MemberSample member;
  final bool autoRotateModules;

  @override
  State<MemberDashboardScreen> createState() => _MemberDashboardScreenState();
}

class _MemberDashboardScreenState extends State<MemberDashboardScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  bool _detailsExpanded = true;
  int _activityRotationIndex = 0;
  Timer? _activityTimer;
  bool _reduceMotion = false;
  AppLifecycleState _appLifecycleState = AppLifecycleState.resumed;
  DashboardModule _activeModule = DashboardModule.attendance;
  int _selectedSubmenu = 0;
  late final AnimationController _moduleProgress;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    GymActivityStore.instance.addListener(_handleActivityStoreChanged);
    _moduleProgress = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..addStatusListener(_handleModuleCycle);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _syncModuleCycle();
    _restartActivityRotation();
  }

  @override
  void didUpdateWidget(covariant MemberDashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.autoRotateModules != widget.autoRotateModules) {
      _syncModuleCycle();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appLifecycleState = state;
    _syncModuleCycle();
    _restartActivityRotation();
  }

  void _syncModuleCycle() {
    if (!mounted) return;
    final shouldRun = widget.autoRotateModules &&
        !_reduceMotion &&
        _appLifecycleState == AppLifecycleState.resumed;
    if (!shouldRun) {
      _moduleProgress.stop();
      if (_moduleProgress.value != 0) _moduleProgress.value = 0;
      return;
    }
    if (!_moduleProgress.isAnimating) _moduleProgress.forward(from: 0);
  }

  void _restartModuleCycle() {
    if (widget.autoRotateModules &&
        !_reduceMotion &&
        _appLifecycleState == AppLifecycleState.resumed) {
      _moduleProgress.forward(from: 0);
    }
  }

  void _handleModuleCycle(AnimationStatus status) {
    if (status != AnimationStatus.completed ||
        !mounted ||
        !widget.autoRotateModules ||
        _reduceMotion ||
        _appLifecycleState != AppLifecycleState.resumed) {
      return;
    }
    const modules = DashboardNavigation.modules;
    final currentIndex = modules.indexOf(_activeModule);
    setState(() {
      _activeModule = modules[(currentIndex + 1) % modules.length];
      _selectedSubmenu = 0;
    });
    _moduleProgress.forward(from: 0);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    GymActivityStore.instance.removeListener(_handleActivityStoreChanged);
    _activityTimer?.cancel();
    _moduleProgress.removeStatusListener(_handleModuleCycle);
    _moduleProgress.dispose();
    super.dispose();
  }

  void _handleActivityStoreChanged() {
    if (!mounted) return;
    setState(() => _activityRotationIndex = 0);
    _restartActivityRotation();
  }

  void _restartActivityRotation() {
    _activityTimer?.cancel();
    final store = GymActivityStore.instance;
    if (!mounted ||
        _reduceMotion ||
        _appLifecycleState != AppLifecycleState.resumed ||
        !store.normalRotationEnabled) {
      return;
    }
    _activityTimer = Timer.periodic(
      Duration(seconds: store.rotationSeconds),
      (_) {
        if (!mounted) return;
        setState(() => _activityRotationIndex++);
      },
    );
  }

  void _selectModule(DashboardModule module) {
    if (_activeModule != module || _selectedSubmenu != 0) {
      setState(() {
        _activeModule = module;
        _selectedSubmenu = 0;
      });
    }
    _restartModuleCycle();
  }

  void _selectSubmenu(int index) {
    if (_selectedSubmenu != index) {
      setState(() => _selectedSubmenu = index);
    }
    _restartModuleCycle();
  }

  void _toggleDetails() {
    setState(() => _detailsExpanded = !_detailsExpanded);
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final palette = MemberPlanPalette.forPlan(member.plan);

    final appTheme = Theme.of(context);
    final planTheme = appTheme.copyWith(
      colorScheme: appTheme.colorScheme.copyWith(
        primary: palette.accent,
        secondary: palette.railSelected,
      ),
    );

    return MemberPlanTheme(
      palette: palette,
      child: Theme(
        data: planTheme,
        child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: palette.frameGradient.first,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: palette.canvasGradient.last,
          systemNavigationBarIconBrightness: Brightness.dark,
          systemNavigationBarDividerColor: palette.panelEdge,
        ),
        child: Scaffold(
        // Keep the narrow area outside the rounded frame in the same deep
        // plan color. All gradients and highlights are clipped inside the rim.
        backgroundColor: palette.frameGradient.first,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, bounds) {
              // Treat the 700dp reference boundary as compact too: at exactly 700dp
              // the full typography exceeds the identity row and the sponsor
              // footer grows to 24dp, causing a real 11px RenderFlex overflow.
              final compact = bounds.maxHeight <= 700;
              final compactProgress =
                  ((bounds.maxHeight - 560.0) / 200.0).clamp(0.0, 1.0);
              final railWidth = bounds.maxWidth < 340
                  ? 50.0
                  : bounds.maxWidth < 380
                      ? 54.0
                      : 56.0;

              return Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Container(
                margin: const EdgeInsets.all(2),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: palette.frameGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: palette.frameRim, width: 2),
                  // No outward glow: the shell and its plan-colored canvas
                  // remain within the visible frame.
                ),
                key: const ValueKey('dashboard-shell'),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(19),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: palette.canvasGradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(
                      // Expanded fills the available viewport; OFF switches
                      // to natural height so the complete Emerald frame contracts.
                      mainAxisSize: _detailsExpanded
                          ? MainAxisSize.max
                          : MainAxisSize.min,
                      children: [
                        _dashboardTop(
                          compact: compact || !_detailsExpanded,
                          compactProgress: _detailsExpanded ? compactProgress : 0.0,
                        ),
                        const SizedBox(height: 2),
                        _detailsToggle(),
                        if (_detailsExpanded) ...[
                          const SizedBox(height: 2),
                          Expanded(
                            child: _expandedWorkspace(railWidth: railWidth),
                          ),
                          const SizedBox(height: 2),
                          _bottomSponsoredBanner(compact: compact),
                        ],
                      ],
                    ),
                  ),
                ),
                  ),
                ),
              );
            },
          ),
        ),
        ),
        ),
      ),
    );
  }


  Widget _detailsToggle() {
    final label = _detailsExpanded ? 'Hide detailed menu' : 'Show detailed menu';
    return SizedBox(
      key: const ValueKey('details-toggle'),
      height: 16,
      child: Center(
        child: Semantics(
          button: true,
          toggled: _detailsExpanded,
          label: label,
          child: InkWell(
            onTap: _toggleDetails,
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 54,
              height: 16,
              child: Icon(
                _detailsExpanded
                    ? Icons.keyboard_arrow_down_rounded
                    : Icons.keyboard_arrow_up_rounded,
                color: MemberTheme.emeraldDeep,
                size: 15,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _expandedWorkspace({required double railWidth}) => Padding(
                              padding: const EdgeInsets.fromLTRB(3, 0, 3, 2),
                              child: LayoutBuilder(
                                builder: (context, contentBounds) {
                                  final contentHeight = contentBounds.maxHeight;
                                  return SizedBox(
                                    height: contentHeight,
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        SizedBox(
                                          key: const ValueKey('navigation-rail'),
                                          width: railWidth,
                                          height: contentHeight,
                                          child: _navigationRail(),
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: AnimatedSwitcher(
                                            duration: MediaQuery.of(context)
                                                    .disableAnimations                                                ? Duration.zero
                                                : const Duration(milliseconds: 240),
                                            switchInCurve: Curves.easeOutCubic,
                                            switchOutCurve: Curves.easeInCubic,
                                            transitionBuilder: (child, animation) {
                                              final curved = CurvedAnimation(
                                                parent: animation,
                                                curve: Curves.easeOutCubic,
                                                reverseCurve: Curves.easeInCubic,
                                              );
                                              final position = Tween<Offset>(
                                                begin: const Offset(0, 0.02),
                                                end: Offset.zero,
                                              ).animate(curved);
                                              final scale = Tween<double>(
                                                begin: 0.985,
                                                end: 1,
                                              ).animate(curved);
                                              final rotation = Tween<double>(
                                                begin: 0.025,
                                                end: 0,
                                              ).animate(curved);
                                              return AnimatedBuilder(
                                                animation: curved,
                                                child: child,
                                                builder: (context, child) {
                                                  final perspective = Matrix4.identity()
                                                    ..setEntry(3, 2, 0.0012)
                                                    ..rotateY(rotation.value);
                                                  return FadeTransition(
                                                    opacity: animation,
                                                    child: SlideTransition(
                                                      position: position,
                                                      child: Transform(
                                                        alignment: Alignment.center,
                                                        transform: perspective,
                                                        child: ScaleTransition(
                                                          scale: scale,
                                                          child: child,
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                },
                                              );
                                            },
                                            child: AttendancePanel(
                                              key: ValueKey(
                                                'detail-${_activeModule.name}-$_selectedSubmenu',
                                              ),
                                              module: _activeModule,
                                              sectionIndex: _selectedSubmenu,
                                              member: widget.member,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            );

  Widget _bottomSponsoredBanner({required bool compact}) {
    final palette = MemberPlanPalette.forPlan(widget.member.plan);
    const campaign = DashboardCampaigns.bottomGroceryPreview;
    return Padding(
      padding: const EdgeInsets.fromLTRB(3, 0, 3, 2),
      child: SizedBox(
        key: const ValueKey('dashboard-bottom-sponsored-banner'),
        height: compact ? 28 : 34,
        width: double.infinity,
        child: DashboardPanel(
          perspective: true,
          gradient: const LinearGradient(
            colors: [
              Color(0xFFFAD7E6),
              Color(0xFFFFF8FB),
              Color(0xFFF8C6DC),
            ],
            stops: [0.0, 0.5, 1.0],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderColor: const Color(0xFFEFAAC6),
          radius: compact ? 12 : 14,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 6 : 8,
            vertical: compact ? 1 : 2,
          ),
          onTap: () => CampaignPreviewSheet.show(
            context,
            campaign,
            accent: palette.accent,
          ),
          child: Row(
            children: [
              ArtworkEntrance(
                motion: 2,
                child: Image.asset(
                  campaign.asset,
                  width: compact ? 42 : 56,
                  height: compact ? 24 : 30,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                ),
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
                      style: TextStyle(
                        color: MemberTheme.burgundy,
                        fontSize: compact ? 8.5 : 9.5,
                        height: 1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      campaign.headline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.accent,
                        fontSize: compact ? 10.5 : 12.5,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 6 : 8,
                  vertical: compact ? 2 : 4,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: palette.progressGradient,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  campaign.cta,
                  maxLines: 1,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: compact ? 7.5 : 8.5,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Container(
                width: compact ? 18 : 22,
                height: compact ? 18 : 22,
                decoration: BoxDecoration(
                  color: palette.accent,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white,
                  size: compact ? 13 : 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navigationRail() {
    final palette = MemberPlanPalette.forPlan(widget.member.plan);
    final items = DashboardNavigation.itemsFor(_activeModule);
    return LayoutBuilder(
      builder: (context, constraints) {
        final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
        final itemHeight = constraints.maxHeight / items.length;
        // Very short phones need a denser rail; keep every label visible rather
        // than letting the icon/label stack overflow its six equal slots.
        final tightRail = itemHeight < 39;
        final iconSize = tightRail
            ? (itemHeight * 0.30).clamp(10.0, 12.0)
            : (itemHeight * 0.32).clamp(20.0, 24.0);
        final labelSize = tightRail
            ? (itemHeight * 0.20).clamp(8.0, 9.0)
            : (itemHeight * 0.19).clamp(12.5, 14.5);
        final iconLabelGap = tightRail ? 0.0 : 2.0;
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 2),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: palette.railGradient,
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: palette.frameRim, width: 1.1),
            boxShadow: const [
              BoxShadow(
                color: Color(0x180E0906),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: _selectedSubmenu == i,
                    label: '${DashboardNavigation.moduleLabels[_activeModule]} ${items[i].label}',
                    child: InkWell(
                      key: ValueKey(
                        DashboardNavigation.keyFor(_activeModule, i),
                      ),
                      borderRadius: BorderRadius.circular(10),
                      mouseCursor: SystemMouseCursors.click,
                      hoverColor: Colors.white.withOpacity(0.12),
                      focusColor: Colors.white.withOpacity(0.16),
                      onTap: () => _selectSubmenu(i),
                      child: PerspectiveTilt(
                        key: ValueKey(
                          'perspective-${DashboardNavigation.keyFor(_activeModule, i)}',
                        ),
                        maxTiltRadians: 0.035,
                        hoverDepth: 2,
                        pressedDepth: 4,
                        child: AnimatedContainer(
                          duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(vertical: 1),
                        padding: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: _selectedSubmenu == i
                              ? palette.railSelected
                              : Colors.transparent,
                          gradient: _selectedSubmenu == i
                              ? const LinearGradient(
                                  colors: [Color(0xFFFFF4B7), Color(0xFFFDE34F)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                )
                              : null,
                          borderRadius: BorderRadius.circular(10),
                          border: _selectedSubmenu == i
                              ? Border.all(
                                  color: const Color(0xFFFFF9D8),
                                  width: 1,
                                )
                              : null,
                          boxShadow: _selectedSubmenu == i
                              ? const [
                                  BoxShadow(
                                    color: Color(0x260F0904),
                                    blurRadius: 3,
                                    offset: Offset(0, 1),
                                  ),
                                ]
                              : null,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                items[i].icon,
                                color: _selectedSubmenu == i
                                    ? MemberTheme.forestInk
                                    : const Color(0xFFFFF8E9),
                                size: iconSize,
                              ),
                              SizedBox(height: iconLabelGap),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  items[i].label,
                                  maxLines: 1,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: _selectedSubmenu == i
                                        ? MemberTheme.forestInk
                                        : const Color(0xFFFFF8E9),
                                    fontSize: labelSize,
                                    height: 1.05,
                                    fontWeight: FontWeight.w900,
                                  ),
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
            ],
          ),
        );
      },
    );
  }

    Widget _dashboardTop({
    required bool compact,
    required double compactProgress,
  }) {
    // One owner-approved shell replaces the former separate brand and event
    // rows. Only the decorative base is raster; all copy and controls are native.
    final identityHeight =
        (68.0 + 22.0 * compactProgress).clamp(68.0, 90.0).toDouble();
    final offerHeight =
        (28.0 + 14.0 * compactProgress).clamp(28.0, 42.0).toDouble();
    final progressHeight =
        (38.0 + 2.0 * compactProgress).clamp(38.0, 40.0).toDouble();
    final metricsHeight = 70.0 + 55.0 * compactProgress;
    final sectionGap = 2.0 * compactProgress;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: _topActions(compact: compact),
        ),
        SizedBox(height: sectionGap),
        SizedBox(
          height: identityHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: _memberIdentity(
              compact: compact,
              compactProgress: compactProgress,
            ),
          ),
        ),
        SizedBox(height: sectionGap),
        SizedBox(
          height: offerHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: _paymentAndOffer(compact: compact),
          ),
        ),
        SizedBox(height: sectionGap),
        SizedBox(
          height: progressHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: _membershipProgress(compact: compact),
          ),
        ),
        SizedBox(height: sectionGap),
        SizedBox(
          height: metricsHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: _metrics(compact: compact),
          ),
        ),
        SizedBox(height: sectionGap),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1),
          child: SizedBox(
            width: double.infinity,
            child: MemberRewardsBanner(
              compact: compact,
              key: const ValueKey('dashboard-member-rewards-banner'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _topActions({required bool compact}) {
    final store = GymActivityStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final priorityEvent = store.activePriorityIncident == null
            ? null
            : store.featuredEventForMember(
                widget.member.memberId,
                rotationIndex: _activityRotationIndex,
              );
        final activeVisit = store.currentVisitFor(widget.member.memberId);
        final visitCheckIn =
            activeVisit != null && activeVisit.events.isNotEmpty
                ? activeVisit.events.first
                : null;
        final event = priorityEvent ??
            visitCheckIn ??
            store.featuredEventForMember(
              widget.member.memberId,
              rotationIndex: _activityRotationIndex,
            );
        final priority = event?.priority ?? ActivityPriority.normal;
        final urgent = priority == ActivityPriority.critical ||
            priority == ActivityPriority.high;
        final eventTitle = event?.title ?? 'No new activity';
        final eventDetail = event == null
            ? 'Sample activity feed'
            : '${formatActivityTime(event.occurredAt)} · ${activityCategoryLabel(event.category)}';
        final contextTitle = event?.contextTitle ?? 'GYM STATUS';
        final contextDetail = event?.contextDetail ?? 'No priority event';
        final targetTab = urgent ? 2 : 0;
        final isCheckIn = activeVisit != null ||
            eventTitle.toLowerCase().contains('check-in') ||
            eventTitle.toLowerCase().contains('check in');
        final shellIconSize = (MediaQuery.sizeOf(context).width * 0.055)
            .clamp(18.0, 22.0)
            .toDouble();

        return AspectRatio(
          key: const ValueKey('gym-intelligence-top-shell'),
          aspectRatio: 2133 / 645,
          child: LayoutBuilder(
            builder: (context, bounds) {
              final width = bounds.maxWidth;
              final height = bounds.maxHeight;
              final brandSize = (width * 0.047).clamp(14.0, 17.5).toDouble();
              final subSize = (width * 0.026).clamp(8.5, 10.0).toDouble();
              final actionTitleSize =
                  (width * 0.035).clamp(11.5, 13.0).toDouble();
              final actionDetailSize =
                  (width * 0.024).clamp(8.0, 9.3).toDouble();

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: ExcludeSemantics(
                      child: Image.asset(
                        'assets/material_pack/inbox/PulseVault/gym_intelligence_top_activity_shell_blank.png',
                        fit: BoxFit.fill,
                        filterQuality: FilterQuality.high,
                        semanticLabel: 'BAD GYM header and activity shell background',
                      ),
                    ),
                  ),
                  // Branding and utility controls are native and accessible.
                  Positioned(
                    left: width * 0.068,
                    top: height * 0.11,
                    width: width * 0.066,
                    height: height * 0.31,
                    child: Semantics(
                      button: true,
                      label: 'Toggle dashboard details',
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          key: const ValueKey('dashboard-menu-button'),
                          onTap: _toggleDetails,
                          borderRadius: BorderRadius.circular(12),
                          child: Center(
                            child: Icon(
                              Icons.menu_rounded,
                              color: MemberTheme.burgundy,
                              size: (shellIconSize * 0.92).clamp(16.0, 20.0),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: width * 0.134,
                    top: height * 0.135,
                    width: width * 0.075,
                    height: height * 0.27,
                    child: Center(
                      child: Icon(
                        Icons.fitness_center_rounded,
                        color: MemberTheme.burgundyBright,
                        size: (width * 0.064).clamp(21.0, 26.0).toDouble(),
                      ),
                    ),
                  ),
                  Positioned(
                    left: width * 0.214,
                    top: height * 0.095,
                    width: width * 0.285,
                    height: height * 0.34,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                              TextSpan(
                                children: [
                                  const TextSpan(
                                    text: 'BAD ',
                                    style: TextStyle(color: MemberTheme.burgundy),
                                  ),
                                  TextSpan(
                                    text: 'GYM',
                                    style: TextStyle(
                                      color: MemberTheme.burgundyBright,
                                    ),
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: brandSize,
                                height: 0.98,
                                fontWeight: FontWeight.w800,
                                fontStyle: FontStyle.italic,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              'Gym Intelligence',
                              maxLines: 1,
                              style: TextStyle(
                                color: const Color(0xFF211116),
                                fontSize: subSize,
                                height: 1,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Container(
                              margin: const EdgeInsets.only(top: 2),
                              width: width * 0.13,
                              height: 1.5,
                              decoration: BoxDecoration(
                                color: MemberTheme.burgundyBright,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: width * 0.784,
                    top: height * 0.105,
                    width: width * 0.068,
                    height: height * 0.31,
                    child: Semantics(
                      button: true,
                      label: 'Notifications preview',
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          key: const ValueKey('dashboard-notifications-button'),
                          onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Notifications are a demo preview.'),
                            ),
                          ),
                          borderRadius: BorderRadius.circular(12),
                          child: Center(
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Icon(
                                  Icons.notifications_none_rounded,
                                  color: MemberTheme.burgundy,
                                  size: (shellIconSize * 0.92).clamp(16.0, 20.0),
                                ),
                                Positioned(
                                  right: -1,
                                  top: 0,
                                  child: Container(
                                    width: 6.5,
                                    height: 6.5,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFD9364E),
                                      shape: BoxShape.circle,
                                      border: Border.fromBorderSide(
                                        BorderSide(color: Colors.white, width: 0.7),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: width * 0.855,
                    top: height * 0.105,
                    width: width * 0.068,
                    height: height * 0.31,
                    child: Semantics(
                      button: true,
                      label: 'QR scanner preview',
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          key: const ValueKey('dashboard-qr-button'),
                          onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('QR scanner is a demo preview.'),
                            ),
                          ),
                          borderRadius: BorderRadius.circular(12),
                          child: Center(
                            child: Icon(
                              Icons.qr_code_scanner_rounded,
                              color: MemberTheme.burgundy,
                              size: (shellIconSize * 0.90).clamp(16.0, 19.5),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Left half: current visit/event or an elevated incident.
                  Positioned(
                    left: width * 0.042,
                    top: height * 0.575,
                    width: width * 0.088,
                    height: height * 0.34,
                    child: Center(
                      child: Icon(
                        urgent
                            ? Icons.priority_high_rounded
                            : (event?.icon ?? Icons.directions_run_rounded),
                        color: Colors.white,
                        size: (width * 0.068).clamp(21.0, 25.0).toDouble(),
                      ),
                    ),
                  ),
                  Positioned(
                    left: width * 0.138,
                    top: height * 0.545,
                    width: width * 0.248,
                    height: height * 0.205,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          eventTitle,
                          maxLines: 1,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: actionTitleSize,
                            height: 1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: width * 0.138,
                    top: height * 0.745,
                    width: width * 0.248,
                    height: height * 0.16,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          eventDetail,
                          maxLines: 1,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.96),
                            fontSize: actionDetailSize,
                            height: 1,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: width * 0.392,
                    top: height * 0.595,
                    width: width * 0.082,
                    height: height * 0.30,
                    child: Center(
                      child: Container(
                        width: (width * 0.072).clamp(24.0, 28.0).toDouble(),
                        height: (width * 0.072).clamp(24.0, 28.0).toDouble(),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3FFF8),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: urgent ? priorityColor(priority) : MemberTheme.emerald,
                            width: 1.2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x2230B879),
                              blurRadius: 4,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                        child: Icon(
                          urgent
                              ? Icons.warning_rounded
                              : (isCheckIn
                                  ? Icons.check_rounded
                                  : Icons.done_all_rounded),
                          color: urgent ? priorityColor(priority) : MemberTheme.emerald,
                          size: (width * 0.046).clamp(16.0, 18.5).toDouble(),
                        ),
                      ),
                    ),
                  ),

                  // Right half: Freeze preview by default; P0/P1 alerts use
                  // smart context without changing the card's geometry.
                  Positioned(
                    left: width * 0.506,
                    top: height * 0.565,
                    width: width * 0.088,
                    height: height * 0.36,
                    child: Center(
                      child: Icon(
                        urgent
                            ? Icons.assignment_late_outlined
                            : Icons.ac_unit_rounded,
                        color: urgent ? priorityColor(priority) : MemberTheme.iceInk,
                        size: (width * 0.080).clamp(25.0, 30.0).toDouble(),
                      ),
                    ),
                  ),
                  Positioned(
                    left: width * 0.602,
                    top: height * 0.545,
                    width: width * 0.312,
                    height: height * 0.20,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          urgent ? contextTitle : 'Freeze Plan',
                          maxLines: 1,
                          style: TextStyle(
                            color: MemberTheme.ink,
                            fontSize: (width * 0.039).clamp(12.0, 14.0).toDouble(),
                            height: 1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: width * 0.602,
                    top: height * 0.745,
                    width: width * 0.312,
                    height: height * 0.17,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          urgent ? contextDetail : 'Pause plan · Stay flexible',
                          maxLines: 1,
                          style: TextStyle(
                            color: MemberTheme.muted,
                            fontSize: (width * 0.025).clamp(8.2, 9.5).toDouble(),
                            height: 1,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: width * 0.028,
                    top: height * 0.61,
                    width: width * 0.045,
                    height: height * 0.23,
                    child: Center(
                      child: Icon(
                        Icons.chevron_right_rounded,
                        color: urgent ? priorityColor(priority) : MemberTheme.burgundy,
                        size: (width * 0.07).clamp(22.0, 26.0).toDouble(),
                      ),
                    ),
                  ),
                  Positioned(
                    left: width * 0.018,
                    top: height * 0.465,
                    width: width * 0.465,
                    height: height * 0.515,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: const ValueKey('intelligence-event-card'),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ActivityCenterScreen(
                                member: widget.member,
                                initialTabIndex: targetTab,
                              ),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(18),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                  Positioned(
                    left: width * 0.495,
                    top: height * 0.465,
                    width: width * 0.49,
                    height: height * 0.515,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: const ValueKey('intelligence-context-card'),
                        onTap: () {
                          if (urgent) {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ActivityCenterScreen(
                                  member: widget.member,
                                  initialTabIndex: 2,
                                ),
                              ),
                            );
                          } else {
                            _showFreezeDetails(context);
                          }
                        },
                        borderRadius: BorderRadius.circular(18),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),

                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _memberIdentity({
    required bool compact,
    required double compactProgress,
  }) {
    final member = widget.member;
    final palette = MemberPlanPalette.forPlan(widget.member.plan);
    final portrait = 52.0 + 26.0 * compactProgress;

    return DashboardPanel(
      perspective: true,
      color: palette.surface,
      borderColor: palette.panelEdge,
      radius: 19,
      padding: EdgeInsets.symmetric(
        vertical: compact ? 2 : 3,
        horizontal: 5,
      ),
      child: Row(
        children: [
          Container(
            width: portrait,
            height: portrait,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFBDF2C8),
                  Color(0xFF45C77F),
                  Color(0xFF08734B),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: palette.frameRim, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: palette.frameRim.withOpacity(0.28),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (member.plan.toLowerCase().contains('gold'))
                    Image.asset(
                      'assets/material_pack/inbox/PulseVault/10_gold_photo_backplate.webp',
                      key: const ValueKey('member-gold-photo-backplate'),
                      fit: BoxFit.cover,
                    )
                  else
                    ColoredBox(color: palette.accentSoft),
                  ArtworkEntrance(
                    motion: 0,
                    child: Image.asset(
                      'assets/material_pack/inbox/PulseVault/01_member_bodybuilder.webp',
                      fit: BoxFit.contain,
                      alignment: Alignment.bottomCenter,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: EdgeInsets.zero,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    member.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: const Color(0xFF080609),
                      fontSize: compact ? 18 : 22,
                      height: compact ? 1 : 1.02,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.35,
                    ),
                  ),
                  SizedBox(height: compact ? 0 : 3),
                  Row(
                    children: [
                      Icon(
                        Icons.badge_outlined,
                        size: compact ? 11 : 12,
                        color: palette.accent,
                      ),
                      SizedBox(width: compact ? 2 : 3),
                      Flexible(
                        child: Text(
                          member.memberId,
                          maxLines: 1,
                          style: TextStyle(
                            color: MemberTheme.ink,                            fontSize: compact ? 10 : 12,
                            height: 1,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      SizedBox(width: compact ? 4 : 7),
                      Container(
                        width: 1,
                        height: compact ? 10 : 12,
                        color: palette.panelEdge,
                      ),
                      SizedBox(width: compact ? 4 : 7),
                      Icon(
                        Icons.cake_outlined,
                        size: compact ? 11 : 12,                        color: palette.accent,
                      ),
                      SizedBox(width: compact ? 2 : 3),
                      Text(
                        member.age,
                        maxLines: 1,
                        style: TextStyle(
                          color: palette.accent,
                          fontSize: compact ? 9.5 : 11.5,
                          height: compact ? 1 : null,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: compact ? 4 : 7),
                      Container(
                        width: 1,
                        height: compact ? 10 : 12,
                        color: palette.panelEdge,
                      ),
                      SizedBox(width: compact ? 4 : 7),
                      Icon(
                        Icons.person_outline_rounded,
                        size: compact ? 11 : 13,
                        color: palette.accent,
                      ),
                      SizedBox(width: compact ? 1 : 2),
                      Flexible(
                        child: Text(
                          member.gender,
                          maxLines: 1,
                          style: TextStyle(
                            color: palette.accent,
                            fontSize: compact ? 9.5 : 11.5,
                            height: compact ? 1 : null,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: compact ? 0 : 2),
                  Row(
                    children: [
                      Expanded(
                        child: _statusPill(
                          member.plan,
                          palette.planBadgeGradient.first,
                          palette.planBadgeText,
                          icon: Icons.workspace_premium_rounded,
                          gradient: palette.planBadgeGradient,
                          backgroundAsset: null,
                          compact: compact,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: _statusPill(
                          'Active',
                          MemberTheme.green,
                          Colors.white,
                          icon: Icons.check_circle_rounded,
                          gradient: const [
                            Color(0xFF2BBE79),
                            Color(0xFF0D925D),
                          ],
                          backgroundAsset: null,
                          compact: compact,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: compact ? 1 : 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Icon(
                              Icons.workspace_premium_outlined,
                              size: compact ? 9 : 10,
                              color: palette.accent,
                            ),
                          ),
                          TextSpan(text: ' ${palette.planName} member perks'),
                          const TextSpan(
                            text: '  ·  ',
                            style: TextStyle(
                              color: MemberTheme.muted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Icon(
                              Icons.card_giftcard_rounded,
                              size: compact ? 9 : 10,
                              color: palette.accent,
                            ),
                          ),
                          const TextSpan(text: ' Member rewards'),
                          const TextSpan(
                            text: '  ·  ',
                            style: TextStyle(
                              color: MemberTheme.muted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Icon(
                              Icons.all_inclusive_rounded,
                              size: compact ? 9 : 10,
                              color: palette.accent,
                            ),
                          ),
                          const TextSpan(text: ' Same plan benefits'),
                        ],
                      ),
                      maxLines: 1,
                      style: TextStyle(
                        color: MemberTheme.ink,
                        fontSize: compact ? 8 : 9,
                        height: 1,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            key: const ValueKey('member-profile-button'),
            tooltip: 'Open member profile preview',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 26, height: 30),
            onPressed: () => _showMemberProfile(context),
            icon: Icon(Icons.chevron_right_rounded, color: palette.accent, size: 22),
          ),
        ],
      ),
    );
  }

    Widget _paymentAndOffer({required bool compact}) {
    final member = widget.member;
    final palette = MemberPlanPalette.forPlan(member.plan);
    final dueValue = double.tryParse(
      member.paymentDue.replaceAll(RegExp(r'[^0-9.]'), ''),
    );
    final paymentIsDue = dueValue == null || dueValue > 0;
    final paymentLabel = paymentIsDue ? 'PAYMENT DUE' : 'PAYMENT STATUS';
    final paymentValue = paymentIsDue ? member.paymentDue : 'Paid';
    final paymentColor = paymentIsDue ? MemberTheme.rose : MemberTheme.green;
    final paymentIcon = paymentIsDue
        ? Icons.error_rounded
        : Icons.check_circle_rounded;
    return Row(
      children: [
        Expanded(
          child: DashboardPanel(
            perspective: true,
            color: palette.surface,
            borderColor: palette.panelEdge,
            radius: 17,
            onTap: () => _selectModule(DashboardModule.payment),
            padding: EdgeInsets.symmetric(horizontal: 7, vertical: compact ? 1 : 4),
            child: Row(
              children: [
                Container(
                  width: compact ? 30 : 38,
                  height: compact ? 28 : 36,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF6569B), Color(0xFFC81E68)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: const Color(0xFFFFB2D2), width: 0.8),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33C81E68),
                        blurRadius: 4,
                        offset: Offset(0, 1.5),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_rounded,
                    color: Colors.white,
                    size: compact ? 18 : 22,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: SizedBox(
                          width: constraints.maxWidth,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                paymentLabel,
                                maxLines: 1,
                                style: TextStyle(
                                  color: MemberTheme.ink,
                                  fontSize: compact ? 11.5 : 12.5,
                                  height: 1,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.15,
                                ),
                              ),
                              SizedBox(height: compact ? 1 : 3),
                              Text(
                                paymentValue,
                                maxLines: 1,
                                style: TextStyle(
                                  color: paymentColor,
                                  fontSize: compact ? 18 : 22,
                                  height: 1,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.35,
                                ),
                              ),

                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  paymentIcon,
                  color: paymentIsDue
                      ? const Color(0xFFFFB629)
                      : MemberTheme.green,
                  size: 15,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 5),
        Expanded(
          child: DashboardPanel(
            key: const ValueKey('whey-offer-preview'),
            perspective: true,
            color: MemberTheme.surface,
            gradient: const LinearGradient(
              colors: [
                Color(0xFFFBE9F5),
                Color(0xFFB5419B),
                Color(0xFF6B227C),
              ],
              stops: [0.0, 0.44, 1.0],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderColor: MemberTheme.glassEdge,
            radius: 17,
            onTap: () => CampaignPreviewSheet.show(
              context,
              DashboardCampaigns.wheyTop,
              accent: palette.accent,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: 5,
              vertical: compact ? 2 : 4,
            ),
            child: Row(
              children: [
                ArtworkEntrance(
                  motion: 1,
                  child: Image.asset(
                    DashboardCampaigns.wheyTop.asset,
                    width: compact ? 38 : 54,
                    height: compact ? 34 : 50,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: SizedBox(
                          width: constraints.maxWidth,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DashboardCampaigns.wheyTop.brand,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: compact ? 9.5 : 10.5,
                                  height: 1,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: compact ? 1 : 2),
                              Text(
                                DashboardCampaigns.wheyTop.headline,
                                maxLines: 1,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: compact ? 14 : 18,
                                  height: 1,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: compact ? 1 : 3),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: compact ? 6 : 8,
                                  vertical: compact ? 0.5 : 2.5,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFFFFE56A), Color(0xFFFFBA22)],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      DashboardCampaigns.wheyTop.cta,
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: MemberTheme.ink,
                                        fontSize: compact ? 8 : 9,
                                        height: 1,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: MemberTheme.ink,
                                      size: compact ? 10 : 11,
                                    ),
                                  ],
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
        ),
      ],
    );
  }

  Widget _membershipProgress({required bool compact}) {
    final member = widget.member;
    final palette = MemberPlanPalette.forPlan(member.plan);
    return SizedBox(
      width: double.infinity,
      child: DashboardPanel(
        key: const ValueKey('membership-progress'),
        perspective: true,
        color: palette.accentSoft,
        borderColor: palette.panelEdge,
        radius: 15,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 13,
          vertical: compact ? 0 : 1,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => SizedBox(
            width: constraints.maxWidth,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Membership ${member.membershipDays} / ${member.membershipTotalDays} Days',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: MemberTheme.ink,
                          fontSize: compact ? 12.2 : 14.5,
                          height: 1,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 6 : 8,
                        vertical: compact ? 2 : 3,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE63857), Color(0xFFB91F43)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFFA5B2)),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x22D71939),
                            blurRadius: 3,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            color: Colors.white,
                            size: compact ? 9 : 10,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${member.daysRemaining} Days Left',
                            maxLines: 1,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: compact ? 9 : 10.5,
                              height: 1,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: compact ? 5 : 7),
                    Text(
                      '${(member.membershipProgress * 100).round()}%',
                      style: TextStyle(
                        color: palette.accent,
                        fontSize: compact ? 19 : 23,
                        height: 1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: compact ? 1 : 3),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: SizedBox(
                    height: compact ? 6 : 8.5,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        const ColoredBox(
                          color: Color(0xFFF3CEDD),
                        ),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                            begin: 0,
                            end: member.membershipProgress
                                .clamp(0.0, 1.0)
                                .toDouble(),
                          ),
                          duration: MediaQuery.maybeOf(context)?.disableAnimations == true
                              ? Duration.zero
                              : const Duration(milliseconds: 360),
                          curve: Curves.easeOutCubic,
                          builder: (context, progress, child) =>
                              FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: progress,
                            child: child,
                          ),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: palette.progressGradient,
                              ),
                            ),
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
      ),
    );
  }

  Widget _metrics({required bool compact}) {
    final member = widget.member;
    final palette = MemberPlanPalette.forPlan(member.plan);
    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
        Expanded(
          child: DashboardMetricTile(
            key: const ValueKey('metric-attendance'),
            label: 'Attendance',
            compact: compact,
            value: member.attendance,
            trend: '↑ +6%',
            trendColor: MemberTheme.green,
            valueColor: const Color(0xFF087E40),
            note: 'Protinex',
            color: MemberTheme.mint,
            asset: 'assets/material_pack/inbox/PulseVault/28_protinex_tub.webp',
            campaign: DashboardCampaigns.protinexAttendance,
            selectionColor: palette.accent,
            selected: _activeModule == DashboardModule.attendance,
            onTap: () => _selectModule(DashboardModule.attendance),
          ),
        ),
        const SizedBox(width: 3),
        Expanded(
          child: DashboardMetricTile(
            key: const ValueKey('metric-workout'),
            label: 'Workout',
            compact: compact,
            value: member.workout,
            trend: '↑ +12%',
            trendColor: MemberTheme.green,
            note: 'Creatine',
            color: MemberTheme.lavender,
            asset: 'assets/material_pack/inbox/PulseVault/06_creatine_tub.webp',
            campaign: DashboardCampaigns.creatineWorkout,
            selectionColor: palette.accent,
            selected: _activeModule == DashboardModule.workout,
            onTap: () => _selectModule(DashboardModule.workout),
          ),
        ),
        const SizedBox(width: 3),
        Expanded(
          child: DashboardMetricTile(
            key: const ValueKey('metric-payment'),
            label: 'Payment',
            compact: compact,
            value: member.paymentDue,
            note: 'SBI',
            trend: 'DUE',
            trendColor: MemberTheme.rose,
            valueColor: MemberTheme.rose,
            color: MemberTheme.sky,
            asset: 'assets/material_pack/inbox/PulseVault/29_sbi_payment_card_graphic.webp',
            campaign: DashboardCampaigns.sbiPayment,
            selectionColor: palette.accent,
            selected: _activeModule == DashboardModule.payment,
            onTap: () => _selectModule(DashboardModule.payment),
          ),
        ),
        const SizedBox(width: 3),
        Expanded(
          child: DashboardMetricTile(
            key: const ValueKey('metric-body'),
            label: 'Body',
            compact: compact,
            value: member.bodyWeight,
            trend: '↓ -0.8 kg',
            trendColor: MemberTheme.green,
            note: 'Fat Loss',
            color: MemberTheme.mint,
            asset: 'assets/material_pack/inbox/PulseVault/04_fat_loss_support_tub_cutout.png',
            campaign: DashboardCampaigns.fatLossBody,
            selectionColor: palette.accent,
            selected: _activeModule == DashboardModule.body,
            onTap: () => _selectModule(DashboardModule.body),
          ),
        ),
            ],
          ),
        ),
        if (widget.autoRotateModules) ...[
          const SizedBox(height: 2),
          AnimatedBuilder(
            animation: _moduleProgress,
            builder: (context, _) => ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                key: const ValueKey('module-cycle-progress'),
                value: _reduceMotion ? 0 : _moduleProgress.value,
                minHeight: 2,
                backgroundColor: MemberTheme.glassEdge.withOpacity(0.7),
                valueColor: const AlwaysStoppedAnimation<Color>(MemberTheme.emerald),
              ),
            ),
          ),
        ],
      ],
    );
  }

  
  void _showFreezeDetails(BuildContext context) {
    final palette = MemberPlanPalette.forPlan(widget.member.plan);
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: palette.panelEdge),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Image.asset(
                    key: const ValueKey('freeze-snowflake-artwork'),
                    'assets/material_pack/inbox/PulseVault/23_freeze_snowflake_graphic.webp',
                    width: 30,
                    height: 30,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Plan freeze',
                    style: TextStyle(
                      color: palette.accent,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Freeze request preview',
                style: TextStyle(
                  color: MemberTheme.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Demo preview only. No freeze request has been submitted and no membership dates have changed.',
                style: TextStyle(color: MemberTheme.muted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.accent,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: const Text('Close preview'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showMemberProfile(BuildContext context) {
    final member = widget.member;
    final palette = MemberPlanPalette.forPlan(member.plan);
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        key: const ValueKey('member-profile-preview'),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          border: Border.all(color: palette.panelEdge),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(member.name, style: const TextStyle(color: MemberTheme.ink, fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('${member.memberId} · ${member.age} · ${member.gender}', style: const TextStyle(color: MemberTheme.muted, fontSize: 13)),
            const SizedBox(height: 4),
            Text('${member.plan} · Active', style: TextStyle(color: palette.accent, fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const ValueKey('member-freeze-preview'),
                onPressed: () => _showFreezeDetails(sheetContext),
                icon: const Icon(Icons.ac_unit_rounded, size: 16),
                label: const Text('Preview plan freeze'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: MemberTheme.iceInk,
                  side: const BorderSide(color: MemberTheme.glassEdge),
                ),
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('Close profile'),
              ),
            ),
          ],
        ),      ),
    );
  }

  Widget _statusPill(
    String label,
    Color color,
    Color foreground, {
    IconData? icon,
    List<Color>? gradient,    String? backgroundAsset,
    bool compact = false,
  }) {
    return Container(
      height: compact ? 18 : 27,
      width: double.infinity,
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: 3, vertical: compact ? 1 : 3),
      decoration: BoxDecoration(
        gradient: backgroundAsset == null
            ? LinearGradient(
                colors: gradient ??
                    [Color.lerp(color, Colors.white, 0.22)!, color],
                begin: Alignment.topLeft,                end: Alignment.bottomRight,
              )
            : null,
        image: backgroundAsset == null
            ? null
            : DecorationImage(
                image: AssetImage(backgroundAsset),
                fit: BoxFit.fill,
              ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white.withOpacity(0.82), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x160C0905),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: foreground, size: compact ? 11 : 13),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: foreground,
                  fontSize: compact ? 11.5 : 12.5,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
