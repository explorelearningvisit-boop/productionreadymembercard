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
import '../widgets/sponsored_campaign.dart';
import '../widgets/perspective_tilt.dart';
import '../widgets/spring_motion.dart';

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
  bool _showcaseMode = false;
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
    final shouldRun =
        widget.autoRotateModules &&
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
    _activityTimer = Timer.periodic(Duration(seconds: store.rotationSeconds), (
      _,
    ) {
      if (!mounted) return;
      setState(() => _activityRotationIndex++);
    });
  }

  void _selectModule(DashboardModule module) {
    if (_activeModule != module || _selectedSubmenu != 0 || _showcaseMode) {
      setState(() {
        _activeModule = module;
        _selectedSubmenu = 0;
        _showcaseMode = false;
      });
    }
    _restartModuleCycle();
  }

  void _selectSubmenu(int index) {
    if (_selectedSubmenu != index || _showcaseMode) {
      setState(() {
        _selectedSubmenu = index;
        _showcaseMode = false;
      });
    }
    _restartModuleCycle();
  }

  void _toggleShowcaseMode() {
    setState(() => _showcaseMode = !_showcaseMode);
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
          value: const SystemUiOverlayStyle(
            statusBarColor: MemberTheme.emeraldDeep,
            statusBarIconBrightness: Brightness.light,
            systemNavigationBarColor: Color(0xFFEFFFF7),
            systemNavigationBarIconBrightness: Brightness.dark,
            systemNavigationBarDividerColor: Color(0xFFD5EADF),
          ),
          child: Scaffold(
            backgroundColor: palette.frameGradient.first,
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final compact = bounds.maxHeight <= 640;
                  final compactProgress = ((bounds.maxHeight - 560.0) / 200.0)
                      .clamp(0.0, 1.0);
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
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: palette.frameGradient,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(25),
                          border: Border.all(
                            color: palette.frameRim,
                            width: 2.2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x336C89D8),
                              blurRadius: 10,
                              spreadRadius: 0.5,
                            ),
                          ],
                        ),
                        key: const ValueKey('dashboard-shell'),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(21),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: palette.canvasGradient,
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                5,
                                compact ? 2 : 4,
                                5,
                                4,
                              ),
                              child: Column(
                                mainAxisSize: _detailsExpanded
                                    ? MainAxisSize.max
                                    : MainAxisSize.min,
                                children: [
                                  _dashboardTop(
                                    // Collapsing hides only the detail workspace.
                                    // The member header and KPI cards keep their
                                    // exact geometry so the summary never squashes.
                                    compact: compact,
                                    compactProgress: compactProgress,
                                  ),
                                  _detailsToggle(),
                                  if (_detailsExpanded)
                                    Expanded(
                                      child: _expandedWorkspace(
                                        railWidth: railWidth,
                                      ),
                                    ),
                                ],
                              ),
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
    final label = _detailsExpanded
        ? 'Hide detailed menu'
        : 'Show detailed menu';
    return SizedBox(
      key: const ValueKey('details-toggle'),
      height: 11,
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
              height: 11,
              child: Icon(
                _detailsExpanded
                    ? Icons.keyboard_arrow_down_rounded
                    : Icons.keyboard_arrow_up_rounded,
                color: MemberTheme.forestInk.withOpacity(0.7),
                size: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _expandedWorkspace({required double railWidth}) => LayoutBuilder(
    builder: (context, contentBounds) {
      final contentHeight = contentBounds.maxHeight;
      if (_showcaseMode) {
        return SizedBox(
          height: contentHeight,
          child: _ShowcaseBannersWorkspace(
            compact: contentHeight < 290,
            palette: MemberPlanPalette.forPlan(widget.member.plan),
            onBackToAnalytics: _toggleShowcaseMode,
          ),
        );
      }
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
            const SizedBox(width: 5),
            Expanded(
              child: AnimatedSwitcher(
                duration: MediaQuery.of(context).disableAnimations
                    ? Duration.zero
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
                            child: ScaleTransition(scale: scale, child: child),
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
                  onToggleShowcase: _toggleShowcaseMode,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _navigationRail() {
    final palette = MemberPlanPalette.forPlan(widget.member.plan);
    final items = DashboardNavigation.itemsFor(_activeModule);
    return LayoutBuilder(
      builder: (context, constraints) {
        final reduceMotion =
            MediaQuery.maybeOf(context)?.disableAnimations ?? false;
        final totalH = constraints.maxHeight;
        final compactRail = totalH < 300;
        final topPartnerH = compactRail ? 30.0 : 40.0;
        final bottomPartnerH = compactRail ? 34.0 : 46.0;
        final navH = (totalH - topPartnerH - bottomPartnerH - 4).clamp(
          120.0,
          400.0,
        );
        final itemHeight = navH / items.length;
        final tightRail = itemHeight < 36;
        final iconSize = tightRail
            ? (itemHeight * 0.34).clamp(10.0, 14.0)
            : (itemHeight * 0.36).clamp(17.0, 21.0);
        final labelSize = tightRail
            ? (itemHeight * 0.22).clamp(7.5, 9.0)
            : (itemHeight * 0.21).clamp(9.5, 11.5);
        final iconLabelGap = tightRail ? 0.0 : 1.5;

        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: palette.railGradient,
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: Colors.white.withOpacity(0.95),
              width: 1.6,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x3608783A),
                blurRadius: 8,
                offset: Offset(0, 2.5),
              ),
            ],
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(3.0, 3.0, 3.0, 1.5),
                child: SizedBox(
                  height: topPartnerH,
                  width: double.infinity,
                  child: Column(
                    children: [
                      Expanded(
                        flex: 6,
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFFFF275),
                                Color(0xFFFFDE22),
                                Color(0xFFF6C800),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(13),
                              bottom: Radius.circular(7),
                            ),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.9),
                              width: 1.0,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x2A000000),
                                blurRadius: 3.5,
                                offset: Offset(0, 1.2),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  const TextSpan(
                                    text: 'blink',
                                    style: TextStyle(color: Color(0xFF14110A)),
                                  ),
                                  const TextSpan(
                                    text: 'it',
                                    style: TextStyle(color: Color(0xFF0A853E)),
                                  ),
                                ],
                              ),
                              style: TextStyle(
                                fontSize: compactRail ? 10.8 : 13.0,
                                height: 1,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.4,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 1.5),
                      Expanded(
                        flex: 4,
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Powered by\nblinkit',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.95),
                                fontSize: compactRail ? 5.8 : 6.8,
                                height: 1.02,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 6),
                height: 0.7,
                color: Colors.white.withOpacity(0.20),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 2,
                    horizontal: 3,
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: _selectedSubmenu == i,
                            label:
                                '${DashboardNavigation.moduleLabels[_activeModule]} ${items[i].label}',
                            child: InkWell(
                              key: ValueKey(
                                DashboardNavigation.keyFor(_activeModule, i),
                              ),
                              borderRadius: BorderRadius.circular(11),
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
                                  duration: reduceMotion
                                      ? Duration.zero
                                      : const Duration(milliseconds: 180),
                                  curve: Curves.easeOutCubic,
                                  margin: const EdgeInsets.symmetric(
                                    vertical: 1,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _selectedSubmenu == i
                                        ? palette.railSelected
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(11),
                                    border: _selectedSubmenu == i
                                        ? Border.all(
                                            color: const Color(0xFF94ECBA),
                                            width: 1.2,
                                          )
                                        : null,
                                    boxShadow: _selectedSubmenu == i
                                        ? const [
                                            BoxShadow(
                                              color: Color(0x32052E16),
                                              blurRadius: 4,
                                              offset: Offset(0, 1.5),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Stack(
                                    children: [
                                      if (_selectedSubmenu == i)
                                        Positioned(
                                          left: 1,
                                          top: 6,
                                          bottom: 6,
                                          child: Container(
                                            width: 2.5,
                                            decoration: BoxDecoration(
                                              color: palette.accent,
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                            ),
                                          ),
                                        ),
                                      Center(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.center,
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              AnimatedScale(
                                                scale: _selectedSubmenu == i
                                                    ? 1.12
                                                    : 1.0,
                                                duration: reduceMotion
                                                    ? Duration.zero
                                                    : const Duration(
                                                        milliseconds: 180,
                                                      ),
                                                curve: Curves.easeOutCubic,
                                                child: Icon(
                                                  items[i].icon,
                                                  color: _selectedSubmenu == i
                                                      ? palette.accent
                                                      : Colors.white,
                                                  size: iconSize,
                                                ),
                                              ),
                                              SizedBox(height: iconLabelGap),
                                              Text(
                                                items[i].label,
                                                maxLines: 1,
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  color: _selectedSubmenu == i
                                                      ? MemberTheme.ink
                                                      : Colors.white,
                                                  fontSize: labelSize,
                                                  height: 1.05,
                                                  fontWeight:
                                                      _selectedSubmenu == i
                                                      ? FontWeight.w800
                                                      : FontWeight.w700,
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
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(2.5, 1.5, 2.5, 2.5),
                child: Semantics(
                  button: true,
                  label: 'zomato Swiggy Food & Recovery Partner Perks',
                  child: SpringTapCard(
                    onTap: () => _showPartnerPerksSheet(context),
                    borderRadius: BorderRadius.circular(13),
                    child: PerspectiveTilt(
                      maxTiltRadians: 0.04,
                      hoverDepth: 2,
                      pressedDepth: 4,
                      child: InkWell(
                        key: const ValueKey('partner-perks-button'),
                        borderRadius: BorderRadius.circular(13),
                        onTap: () => _showPartnerPerksSheet(context),
                        child: Container(
                          height: bottomPartnerH + 4,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFFFF07C),
                                Color(0xFFF6C622),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.95),
                              width: 1.3,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x38FFCF32),
                                blurRadius: 5,
                                offset: Offset(0, 1.5),
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            'assets/material_pack/inbox/PulseVault/zomato_swiggy_partner_badge_cutout.png',
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.high,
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
    // Match the owner-approved taller Pearl dashboard. These values respond
    // to viewport height only; the expand/collapse toggle never changes them.
    final topChromeHeight = (78.0 + 20.0 * compactProgress)
        .clamp(78.0, 98.0)
        .toDouble();
    final identityHeight = (84.0 + 12.0 * compactProgress)
        .clamp(84.0, 96.0)
        .toDouble();
    final offerHeight = (56.0 + 18.0 * compactProgress)
        .clamp(56.0, 74.0)
        .toDouble();
    final progressHeight = (38.0 + 8.0 * compactProgress)
        .clamp(38.0, 46.0)
        .toDouble();
    final metricsHeight = 142.0 + 32.0 * compactProgress;
    final sectionGap = 4.0 + 2.0 * compactProgress;

    return Column(
      key: const ValueKey('dashboard-top'),
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          key: const ValueKey('top-chrome'),
          height: topChromeHeight,
          child: _topCombinedHeaderChrome(compact: compact),
        ),
        SizedBox(height: sectionGap),
        SizedBox(
          height: identityHeight,
          child: _memberIdentity(
            compact: compact,
            compactProgress: compactProgress,
          ),
        ),
        SizedBox(height: sectionGap),
        SizedBox(
          height: offerHeight,
          child: _paymentAndOffer(compact: compact),
        ),
        SizedBox(height: sectionGap),
        SizedBox(
          height: progressHeight,
          child: _membershipProgress(compact: compact),
        ),
        SizedBox(height: sectionGap),
        SizedBox(
          height: metricsHeight,
          child: _metrics(compact: compact),
        ),
      ],
    );
  }

  Widget _topCombinedHeaderChrome({required bool compact}) {
    final store = GymActivityStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        const cfg = DashboardHeaderConfig.defaultConfig;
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
        final event =
            priorityEvent ??
            visitCheckIn ??
            store.featuredEventForMember(
              widget.member.memberId,
              rotationIndex: _activityRotationIndex,
            );
        final priority = event?.priority ?? ActivityPriority.normal;
        final urgent =
            priority == ActivityPriority.critical ||
            priority == ActivityPriority.high;
        final eventTitle = event?.title ?? cfg.activityLabel;
        final isDefaultActivity =
            !urgent &&
            (activeVisit == null ||
                eventTitle.toLowerCase().contains('check-in') ||
                eventTitle.toLowerCase().contains('check in'));
        final eventTime = cfg.activityTime;
        final contextTitle = event?.contextTitle ?? cfg.freezeTitle;
        final contextDetail = event?.contextDetail ?? cfg.freezeDateRange;
        final targetTab = urgent ? 2 : 0;

        return LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            final h = box.maxHeight;
            return Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/material_pack/inbox/PulseVault/top_emerald_activity_shell.png',
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.high,
                ),
                Positioned(
                  left: w * 0.055,
                  top: h * 0.04,
                  width: w * 0.72,
                  height: h * 0.37,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: const ValueKey('dashboard-menu-button'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: _toggleDetails,
                      child: Padding(
                        padding: EdgeInsets.only(left: w * 0.132),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: cfg.brandPrimary,
                                      style: const TextStyle(
                                        color: Color(0xFF0E1B30),
                                      ),
                                    ),
                                    TextSpan(
                                      text: cfg.brandAccent,
                                      style: const TextStyle(
                                        color: Color(0xFF06B848),
                                      ),
                                    ),
                                  ],
                                ),
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: compact ? 15.0 : 18.0,
                                  height: 0.94,
                                  fontWeight: FontWeight.w900,
                                  fontStyle: FontStyle.italic,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              Text(
                                cfg.brandSubtitle,
                                maxLines: 1,
                                style: TextStyle(
                                  color: const Color(0xFF1A2540),
                                  fontSize: compact ? 7.6 : 8.8,
                                  height: 1.05,
                                  fontWeight: FontWeight.w700,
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
                  left: w * 0.83,
                  top: h * 0.03,
                  width: w * 0.16,
                  height: h * 0.38,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: const ValueKey('dashboard-notifications-button'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Notifications are a demo preview.'),
                        ),
                      ),
                      child: Align(
                        alignment: const Alignment(0.45, -0.45),
                        child: Container(
                          width: compact ? 13 : 15,
                          height: compact ? 13 : 15,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEB1C34),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.0),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x40EB1C34),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: Text(
                            '3',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: compact ? 7.5 : 8.5,
                              height: 1,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: w * 0.02,
                  top: h * 0.43,
                  width: w * 0.43,
                  height: h * 0.49,
                  child: SpringTapCard(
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
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        key: const ValueKey('intelligence-event-card'),
                        borderRadius: BorderRadius.circular(18),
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
                        child: Padding(
                          padding: EdgeInsets.only(
                            left: w * 0.125,
                            right: w * 0.125,
                            bottom: h * 0.08,
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    isDefaultActivity
                                        ? cfg.activityLabel
                                        : eventTitle,
                                    maxLines: 1,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: compact ? 11.5 : 13.5,
                                      height: 1.0,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  Text(
                                    eventTime,
                                    maxLines: 1,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.95),
                                      fontSize: compact ? 7.6 : 8.6,
                                      height: 1.1,
                                      fontWeight: FontWeight.w700,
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
                ),
                Positioned(
                  left: w * 0.46,
                  top: h * 0.43,
                  width: w * 0.525,
                  height: h * 0.50,
                  child: SpringTapCard(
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
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        key: const ValueKey('intelligence-context-card'),
                        borderRadius: BorderRadius.circular(18),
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
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            w * 0.10,
                            h * 0.025,
                            w * 0.015,
                            h * 0.03,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 6,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        urgent ? contextTitle : cfg.freezeTitle,
                                        maxLines: 1,
                                        style: TextStyle(
                                          color: const Color(0xFF0A4D2A),
                                          fontSize: compact ? 10.6 : 12.2,
                                          height: 1.0,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                      if (!urgent)
                                        Text(
                                          cfg.freezeSubtitle,
                                          maxLines: 1,
                                          style: TextStyle(
                                            color: const Color(0xFF1F2B47),
                                            fontSize: compact ? 6.6 : 7.4,
                                            height: 1.15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 4,
                                child: Row(
                                  children: [
                                    SizedBox(width: w * 0.048),
                                    Expanded(
                                      flex: 56,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          urgent
                                              ? contextDetail
                                              : cfg.freezeDateRange,
                                          maxLines: 1,
                                          style: TextStyle(
                                            color: const Color(0xFF17223B),
                                            fontSize: compact ? 6.6 : 7.4,
                                            height: 1,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 44,
                                      child: Center(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            urgent
                                                ? 'VIEW ALERT'
                                                : cfg.freezeDaysLeft,
                                            maxLines: 1,
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: compact ? 6.4 : 7.2,
                                              height: 1,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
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
                  ),
                ),
              ],
            );
          },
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
    final portrait = 60.0 + 20.0 * compactProgress;

    final isGoldPlan = member.plan.toLowerCase().contains('gold');
    return DashboardPanel(
      key: const ValueKey('member-profile-button'),
      perspective: true,
      gradient: const LinearGradient(
        colors: [Color(0xFFFCFEFD), Color(0xFFE7F9F0)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      borderColor: const Color(0xFFFFFFFF),
      borderWidth: 1.6,
      glowColor: const Color(0xFF12B85B),
      radius: 18,
      onTap: () => _showMemberProfile(context),
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: compact ? 2 : 2.2),
      child: Row(
        children: [
          Container(
            width: portrait,
            height: portrait,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x4810B956),
                  blurRadius: 8,
                  spreadRadius: 0.4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (isGoldPlan)
                    Image.asset(
                      'assets/material_pack/inbox/PulseVault/10_gold_photo_backplate.webp',
                      key: const ValueKey('member-gold-photo-backplate'),
                      fit: BoxFit.cover,
                    )
                  else
                    ColoredBox(color: palette.accentSoft),
                  if (isGoldPlan)
                    ArtworkEntrance(
                      motion: 0,
                      child: Image.asset(
                        'assets/material_pack/inbox/PulseVault/hero_green_starburst_portrait.png',
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.high,
                      ),
                    )
                  else
                    ArtworkEntrance(
                      motion: 0,
                      child: Image.asset(
                        'assets/material_pack/inbox/PulseVault/ashwani_hero_cutout.png',
                        fit: BoxFit.contain,
                        alignment: Alignment.bottomCenter,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: MemberTheme.ink,
                    fontSize: compact ? 15.8 : 19.2,
                    height: 1.02,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: compact ? 1.5 : 2),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: compact ? 9.5 : 11,
                            color: const Color(0xFF1E2740),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            member.memberId,
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              color: MemberTheme.ink,
                              fontSize: compact ? 9.5 : 11.5,
                              height: 1,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: compact ? 2 : 2.5),
                    Row(
                      children: [
                        Icon(
                          Icons.person_rounded,
                          size: compact ? 10.5 : 12,
                          color: const Color(0xFF1E2740),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          member.age,
                          maxLines: 1,
                          style: TextStyle(
                            color: MemberTheme.ink,
                            fontSize: compact ? 9.5 : 11.2,
                            height: 1,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Container(
                          width: 1,
                          height: 12,
                          color: const Color(0xFFB9C8C0),
                        ),
                        const SizedBox(width: 9),
                        Icon(
                          Icons.male_rounded,
                          size: compact ? 11 : 12.5,
                          color: const Color(0xFF1E2740),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          member.gender,
                          maxLines: 1,
                          style: TextStyle(
                            color: MemberTheme.ink,
                            fontSize: compact ? 9.5 : 11.2,
                            height: 1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: compact ? 2.5 : 3),
                Row(
                  children: [
                    Expanded(
                      flex: 12,
                      child: isGoldPlan
                          ? SizedBox(
                              height: compact ? 24 : 30,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.asset(
                                    'assets/material_pack/inbox/PulseVault/gold_laurel_badge_shell.png',
                                    fit: BoxFit.fill,
                                    filterQuality: FilterQuality.high,
                                  ),
                                  Positioned.fill(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        left: compact ? 22 : 28,
                                        right: compact ? 10 : 14,
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              member.plan,
                                              maxLines: 1,
                                              style: TextStyle(
                                                color: const Color(0xFF2B1800),
                                                fontSize: compact ? 9.5 : 11.2,
                                                height: 0.96,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                            Text(
                                              '• Shining Member •',
                                              maxLines: 1,
                                              style: TextStyle(
                                                color: const Color(0xFF4A2B00),
                                                fontSize: compact ? 5.8 : 6.6,
                                                height: 1.0,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : _statusPill(
                              member.plan,
                              palette.planBadgeGradient.first,
                              palette.planBadgeText,
                              icon: Icons.workspace_premium_rounded,
                              gradient: palette.planBadgeGradient,
                              compact: compact,
                            ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 10,
                      child: SizedBox(
                        height: compact ? 24 : 30,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              'assets/material_pack/inbox/PulseVault/green_active_pill_shell.png',
                              fit: BoxFit.fill,
                              filterQuality: FilterQuality.high,
                            ),
                            Positioned.fill(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  left: compact ? 16 : 22,
                                  right: compact ? 6 : 8,
                                ),
                                child: Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'Active',
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: compact ? 11.2 : 12.6,
                                        height: 1,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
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
              ],
            ),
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
    final paymentLabel = paymentIsDue ? 'Payment Due' : 'PAYMENT STATUS';
    final paymentValue = paymentIsDue ? '${member.paymentDue} Due' : 'Paid';
    final paymentGradient = paymentIsDue
        ? const [Color(0xFFFF5A77), Color(0xFFE61E4A), Color(0xFFC40B38)]
        : const [Color(0xFF1BB858), Color(0xFF0A8E40)];
    final paymentBorder = paymentIsDue
        ? const Color(0xFFFFC2CE)
        : const Color(0xFFA7F5C1);

    return Row(
      key: const ValueKey('payment-creatine-row'),
      children: [
        Expanded(
          flex: 10,
          child: SpringTapCard(
            onTap: () => _selectModule(DashboardModule.payment),
            borderRadius: BorderRadius.circular(17),
            child: PerspectiveTilt(
              maxTiltRadians: 0.04,
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(17),
                child: InkWell(
                  onTap: () => _selectModule(DashboardModule.payment),
                  borderRadius: BorderRadius.circular(17),
                  child: paymentIsDue
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              'assets/material_pack/inbox/PulseVault/pink_payment_due_shell.png',
                              fit: BoxFit.fill,
                              filterQuality: FilterQuality.high,
                            ),
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                compact ? 36 : 44,
                                2,
                                compact ? 18 : 22,
                                2,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          paymentLabel,
                                          maxLines: 1,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: compact ? 8.6 : 9.6,
                                            height: 1,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(
                                          Icons.warning_rounded,
                                          color: const Color(0xFFFFD43B),
                                          size: compact ? 10.5 : 12,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      paymentValue,
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: compact ? 15.5 : 18.2,
                                        height: 1,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    Text(
                                      '${member.daysRemaining} Days Left',
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.95),
                                        fontSize: compact ? 8.0 : 9.0,
                                        height: 1.05,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        )
                      : DashboardPanel(
                          gradient: LinearGradient(
                            colors: paymentGradient,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderColor: paymentBorder,
                          borderWidth: 1.7,
                          glowColor: const Color(0xFF0A8E40),
                          radius: 17,
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 6 : 8,
                            vertical: compact ? 2 : 3,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: compact ? 28 : 34,
                                height: compact ? 28 : 34,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  Icons.account_balance_wallet_rounded,
                                  color: MemberTheme.green,
                                  size: compact ? 17 : 21,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        paymentLabel,
                                        maxLines: 1,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: compact ? 8.8 : 9.8,
                                          height: 1,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        paymentValue,
                                        maxLines: 1,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: compact ? 15.5 : 18.5,
                                          height: 1,
                                          fontWeight: FontWeight.w900,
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
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          flex: 11,
          child: _CreatineHeroOfferCard(
            key: const ValueKey('whey-offer-preview'),
            compact: compact,
            palette: palette,
          ),
        ),
      ],
    );
  }

  Widget _membershipProgress({required bool compact}) {
    final member = widget.member;
    final palette = MemberPlanPalette.forPlan(member.plan);
    return SizedBox(
      key: const ValueKey('membership-progress'),
      width: double.infinity,
      child: DashboardPanel(
        perspective: true,
        gradient: const LinearGradient(
          colors: [Color(0xFFF6F9FF), Color(0xFFE0EBFE)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderColor: const Color(0xFFA9C5FA),
        borderWidth: 1.5,
        glowColor: const Color(0xFF5B8DEE),
        radius: 15,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 11,
          vertical: compact ? 1.0 : 2.0,
        ),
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
                      fontSize: compact ? 11 : 12.5,
                      height: 1,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 6 : 8,
                    vertical: compact ? 1.5 : 2.0,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE61D35), Color(0xFFC20A22)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.warning_rounded,
                        color: Colors.white,
                        size: compact ? 9 : 10,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${member.daysRemaining} Days Left',
                        maxLines: 1,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 8 : 9,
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
                    color: MemberTheme.ink,
                    fontSize: compact ? 13 : 14.5,
                    height: 1,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            SizedBox(height: compact ? 1.5 : 2.0),
            Container(
              height: compact ? 6.0 : 7.5,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFD8E4F6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: 0,
                    end: member.membershipProgress.clamp(0.0, 1.0).toDouble(),
                  ),
                  duration:
                      MediaQuery.maybeOf(context)?.disableAnimations == true
                      ? Duration.zero
                      : const Duration(milliseconds: 360),
                  curve: Curves.easeOutCubic,
                  builder: (context, progress, child) => FractionallySizedBox(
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
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metrics({required bool compact}) {
    final member = widget.member;
    final palette = MemberPlanPalette.forPlan(member.plan);
    final paymentIsDue =
        (double.tryParse(
              member.paymentDue.replaceAll(RegExp(r'[^0-9.]'), ''),
            ) ??
            1) >
        0;
    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: DashboardMetricTile(
                  key: const ValueKey('metric-attendance'),
                  label: 'Attendance',
                  displayLabel: 'ATTENDANCE',
                  headerIcon: Icons.calendar_month_rounded,
                  headerIconColor: const Color(0xFF0A8A3E),
                  compact: compact,
                  value: member.attendance,
                  trend: '▲ +6%',
                  trendColor: const Color(0xFF0A662E),
                  trendPillColor: const Color(0xFFD2F8E1),
                  valueColor: const Color(0xFF066E2D),
                  note: 'Protein',
                  color: MemberTheme.mint,
                  gradientColors: const [Color(0xFFFFFFFF), Color(0xFFC5F8D8)],
                  asset: DashboardCampaigns.protinexAttendance.asset,
                  campaign: DashboardCampaigns.protinexAttendance,
                  selectionColor: palette.accent,
                  selected: _activeModule == DashboardModule.attendance,
                  onTap: () => _selectModule(DashboardModule.attendance),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: DashboardMetricTile(
                  key: const ValueKey('metric-workout'),
                  label: 'Workout',
                  displayLabel: 'WORKOUT',
                  headerIcon: Icons.fitness_center_rounded,
                  headerIconColor: const Color(0xFF560AC4),
                  compact: compact,
                  value: member.workout,
                  trend: '▲ +12%',
                  trendColor: const Color(0xFF096E2A),
                  trendPillColor: const Color(0xFFC9F4D6),
                  valueColor: const Color(0xFF430AA3),
                  note: 'Creatine',
                  color: MemberTheme.lavender,
                  gradientColors: const [Color(0xFFFCF9FF), Color(0xFFE6D5FF)],
                  asset: DashboardCampaigns.creatineWorkout.asset,
                  campaign: DashboardCampaigns.creatineWorkout,
                  selectionColor: palette.accent,
                  selected: _activeModule == DashboardModule.workout,
                  onTap: () => _selectModule(DashboardModule.workout),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: DashboardMetricTile(
                  key: const ValueKey('metric-payment'),
                  label: 'Payment',
                  displayLabel: 'PAYMENT',
                  headerIcon: Icons.account_balance_wallet_rounded,
                  headerIconColor: const Color(0xFF0E68E6),
                  compact: compact,
                  value: paymentIsDue ? '${member.paymentDue} Due' : 'Paid',
                  note: 'SBI',
                  trend: paymentIsDue ? 'SBI • 5% OFF' : 'Paid',
                  trendColor: paymentIsDue
                      ? const Color(0xFF104E9E)
                      : MemberTheme.green,
                  trendPillColor: const Color(0xFFD6E8FA),
                  valueColor: paymentIsDue
                      ? const Color(0xFFDC162C)
                      : MemberTheme.green,
                  color: MemberTheme.sky,
                  gradientColors: const [Color(0xFFF6FBFF), Color(0xFFC9E8FF)],
                  asset: DashboardCampaigns.sbiPayment.asset,
                  campaign: DashboardCampaigns.sbiPayment,
                  selectionColor: palette.accent,
                  selected: _activeModule == DashboardModule.payment,
                  onTap: () => _selectModule(DashboardModule.payment),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: DashboardMetricTile(
                  key: const ValueKey('metric-body'),
                  label: 'Body',
                  displayLabel: 'BODY',
                  headerIcon: Icons.monitor_weight_rounded,
                  headerIconColor: const Color(0xFF086A28),
                  compact: compact,
                  value: member.bodyWeight,
                  trend: '▼ -0.8 kg',
                  trendColor: const Color(0xFF086A28),
                  trendPillColor: const Color(0xFFCEF4D8),
                  valueColor: const Color(0xFF086A28),
                  note: 'Fat Loss',
                  color: MemberTheme.mint,
                  gradientColors: const [Color(0xFFF6FFF9), Color(0xFFC6F6D7)],
                  asset: DashboardCampaigns.fatLossBody.asset,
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
                valueColor: const AlwaysStoppedAnimation<Color>(
                  MemberTheme.emerald,
                ),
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
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: BoxDecoration(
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
            Text(
              member.name,
              style: const TextStyle(
                color: MemberTheme.ink,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${member.memberId} · ${member.age} · ${member.gender}',
              style: const TextStyle(color: MemberTheme.muted, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              '${member.plan} · Active',
              style: TextStyle(
                color: palette.accent,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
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
        ),
      ),
    );
  }

  Widget _statusPill(
    String label,
    Color color,
    Color foreground, {
    IconData? icon,
    List<Color>? gradient,
    String? backgroundAsset,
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
                colors:
                    gradient ?? [Color.lerp(color, Colors.white, 0.22)!, color],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        image: backgroundAsset == null
            ? null
            : DecorationImage(
                image: AssetImage(backgroundAsset),
                fit: BoxFit.fill,
              ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white.withOpacity(0.92), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.28),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
          const BoxShadow(
            color: Color(0x66FFFFFF),
            blurRadius: 1,
            offset: Offset(0, -0.5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label.toLowerCase().contains('gold')) ...[
            CustomPaint(
              size: Size(compact ? 11 : 13.5, compact ? 9 : 11),
              painter: _CrownIconPainter(color: foreground),
            ),
            const SizedBox(width: 4),
          ] else if (icon != null) ...[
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

  void _showPartnerPerksSheet(BuildContext context) {
    final palette = MemberPlanPalette.forPlan(widget.member.plan);
    const featuredPerks = <DashboardCampaign>[
      DashboardCampaigns.hydration7up,
      DashboardCampaigns.litchiDrink,
      DashboardCampaigns.proteinYogurt,
      DashboardCampaigns.beautyGrooming,
      DashboardCampaigns.iceCreamTreat,
      DashboardCampaigns.gymSquad,
      DashboardCampaigns.wheyRecovery,
      DashboardCampaigns.berryCampaign,
    ];
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        key: const ValueKey('partner-perks-sheet'),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        decoration: BoxDecoration(
          color: MemberTheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: palette.panelEdge),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.local_offer_rounded,
                  color: palette.accent,
                  size: 19,
                ),
                const SizedBox(width: 7),
                const Expanded(
                  child: Text(
                    'Partner Perks & Recovery Rewards',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: MemberTheme.ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 152,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: featuredPerks.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final campaign = featuredPerks[index];
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      CampaignPreviewSheet.show(
                        context,
                        campaign,
                        accent: palette.accent,
                      );
                    },
                    child: Container(
                      width: 120,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            campaign.surface.withOpacity(0.14),
                            Colors.white,
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: campaign.surface.withOpacity(0.32),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            campaign.brand,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: campaign.surface,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Image.asset(
                                campaign.asset,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          Text(
                            campaign.headline,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: MemberTheme.ink,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: campaign.surface,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              campaign.offer,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                              ),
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
    );
  }
}

class _CrownIconPainter extends CustomPainter {
  const _CrownIconPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(w * 0.1, h * 0.88)
      ..lineTo(0, h * 0.25)
      ..lineTo(w * 0.28, h * 0.52)
      ..lineTo(w * 0.50, h * 0.08)
      ..lineTo(w * 0.72, h * 0.52)
      ..lineTo(w, h * 0.25)
      ..lineTo(w * 0.9, h * 0.88)
      ..close();
    canvas.drawPath(path, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.88, w * 0.84, h * 0.14),
        const Radius.circular(1.5),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CrownIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _CreatineHeroOfferCard extends StatefulWidget {
  const _CreatineHeroOfferCard({
    required this.compact,
    required this.palette,
    super.key,
  });

  final bool compact;
  final MemberPlanPalette palette;

  @override
  State<_CreatineHeroOfferCard> createState() => _CreatineHeroOfferCardState();
}

class _CreatineHeroOfferCardState extends State<_CreatineHeroOfferCard> {
  bool _darkShell = false;

  void _flipStyle() => setState(() => _darkShell = !_darkShell);

  @override
  Widget build(BuildContext context) {
    final compact = widget.compact;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return SpringTapCard(
      onTap: () => CampaignPreviewSheet.show(
        context,
        DashboardCampaigns.wheyTop,
        accent: widget.palette.accent,
      ),
      borderRadius: BorderRadius.circular(17),
      child: PerspectiveTilt(
        maxTiltRadians: 0.042,
        child: GestureDetector(
          onHorizontalDragEnd: (details) {
            if ((details.primaryVelocity ?? 0).abs() > 100) _flipStyle();
          },
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(17),
            child: InkWell(
              borderRadius: BorderRadius.circular(17),
              onTap: () => CampaignPreviewSheet.show(
                context,
                DashboardCampaigns.wheyTop,
                accent: widget.palette.accent,
              ),
              child: AnimatedSwitcher(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                child: _darkShell
                    ? _darkEmeraldCard(compact)
                    : _lightMintWaveCard(compact),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _lightMintWaveCard(bool compact) {
    return Container(
      key: const ValueKey('creatine-light-mint'),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFCFFFD), Color(0xFFEAFDF3)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.white.withOpacity(0.95), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x220E8B42),
            blurRadius: 8,
            offset: Offset(0, 2.5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: const _EmeraldWavePainter(),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            compact ? 7 : 9,
            compact ? 2 : 3,
            compact ? 4 : 5,
            compact ? 2 : 3,
          ),
          child: Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DashboardCampaigns.wheyTop.brand,
                        maxLines: 1,
                        style: TextStyle(
                          color: const Color(0xFF0A4D2A),
                          fontSize: compact ? 6.6 : 7.4,
                          height: 1,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'Creatine Pro',
                        maxLines: 1,
                        style: TextStyle(
                          color: const Color(0xFF0E1B30),
                          fontSize: compact ? 11.4 : 13.0,
                          height: 0.96,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '250g Lab-Tested',
                        maxLines: 1,
                        style: TextStyle(
                          color: const Color(0xFF334155),
                          fontSize: compact ? 7.2 : 8.2,
                          height: 1.05,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 2),
              SizedBox(
                width: compact ? 36 : 44,
                height: compact ? 34 : 42,
                child: GroundShadowWrapper(
                  shadowColor: const Color(0xFF085C28),
                  intensity: 0.25,
                  child: ArtworkEntrance(
                    motion: 1,
                    child: Image.asset(
                      DashboardCampaigns.wheyTop.asset,
                      width: compact ? 36 : 44,
                      height: compact ? 34 : 42,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 2),
              GestureDetector(
                onTap: _flipStyle,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 4.5 : 5.5,
                    vertical: compact ? 2 : 2.5,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFEC58), Color(0xFFFFD000)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x28000000),
                        blurRadius: 3,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'UP TO',
                          style: TextStyle(
                            color: const Color(0xFF101318),
                            fontSize: compact ? 5.2 : 5.8,
                            height: 1,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '30%',
                          style: TextStyle(
                            color: const Color(0xFF101318),
                            fontSize: compact ? 9.8 : 11.2,
                            height: 0.95,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'OFF',
                          style: TextStyle(
                            color: const Color(0xFF101318),
                            fontSize: compact ? 5.8 : 6.6,
                            height: 0.95,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _darkEmeraldCard(bool compact) {
    return Stack(
      key: const ValueKey('creatine-dark-emerald'),
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/material_pack/inbox/PulseVault/emerald_creatine_offer_shell.png',
          fit: BoxFit.fill,
          filterQuality: FilterQuality.high,
        ),
        Opacity(
          opacity: 0,
          child: Image.asset(
            DashboardCampaigns.wheyTop.asset,
            width: 1,
            height: 1,
          ),
        ),
        Positioned(
          left: 8,
          top: 3,
          bottom: 3,
          right: 76,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DashboardCampaigns.wheyTop.brand,
                  maxLines: 1,
                  style: TextStyle(
                    color: const Color(0xFFB7FFCB),
                    fontSize: compact ? 6.6 : 7.4,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Creatine Pro',
                  maxLines: 1,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: compact ? 11.4 : 13.0,
                    height: 0.96,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  '250g Lab-Tested',
                  maxLines: 1,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.92),
                    fontSize: compact ? 7.2 : 8.2,
                    height: 1.05,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          right: 11,
          top: 6,
          bottom: 14,
          width: compact ? 28 : 34,
          child: GestureDetector(
            onTap: _flipStyle,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Text(
                    'UP TO',
                    style: TextStyle(
                      color: Color(0xFF101318),
                      fontSize: 5.8,
                      height: 1,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    '30%',
                    style: TextStyle(
                      color: Color(0xFF101318),
                      fontSize: 11.0,
                      height: 0.95,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    'OFF',
                    style: TextStyle(
                      color: Color(0xFF101318),
                      fontSize: 6.4,
                      height: 0.95,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmeraldWavePainter extends CustomPainter {
  const _EmeraldWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0x6640E87C), Color(0xCC0FB64D)],
        begin: Alignment.centerLeft,
        end: Alignment.bottomRight,
      ).createShader(Offset.zero & size);
    final path = Path()
      ..moveTo(size.width * 0.25, size.height)
      ..quadraticBezierTo(
        size.width * 0.56,
        size.height * 0.56,
        size.width,
        size.height * 0.68,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _EmeraldWavePainter oldDelegate) => false;
}

class _ShowcaseBannersWorkspace extends StatefulWidget {
  const _ShowcaseBannersWorkspace({
    required this.compact,
    required this.palette,
    required this.onBackToAnalytics,
  });

  final bool compact;
  final MemberPlanPalette palette;
  final VoidCallback onBackToAnalytics;

  @override
  State<_ShowcaseBannersWorkspace> createState() =>
      _ShowcaseBannersWorkspaceState();
}

class _ShowcaseBannersWorkspaceState extends State<_ShowcaseBannersWorkspace> {
  int _offerIndex = 0;

  static const _exclusiveSlides = <DashboardCampaign>[
    DashboardCampaigns.exclusiveMuscleblazeOffer,
    DashboardCampaigns.hydration7up,
    DashboardCampaigns.litchiDrink,
    DashboardCampaigns.beautyGrooming,
    DashboardCampaigns.proteinYogurt,
    DashboardCampaigns.wheyRecovery,
    DashboardCampaigns.berryCampaign,
  ];

  void _nextOffer() {
    setState(() => _offerIndex = (_offerIndex + 1) % _exclusiveSlides.length);
  }

  @override
  Widget build(BuildContext context) {
    final offer = _exclusiveSlides[_offerIndex];
    final isPrimaryCreatine = _offerIndex == 0;
    return GlassSpecularSurface(
      key: const ValueKey('showcase-banners-workspace'),
      colors: const [Color(0xFFFAFFFD), Color(0xFFE4FAEE)],
      borderColor: Colors.white,
      shadowColor: const Color(0xFF0E8B42),
      radius: 18,
      padding: EdgeInsets.all(widget.compact ? 6 : 8),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                color: Color(0xFF0A8541),
                size: 16,
              ),
              const SizedBox(width: 5),
              const Expanded(
                child: Text(
                  'BAD GYM Showcase & Member Perks',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: MemberTheme.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              InkWell(
                key: const ValueKey('back-to-analytics-button'),
                borderRadius: BorderRadius.circular(12),
                onTap: widget.onBackToAnalytics,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF14A852), Color(0xFF077333)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Analytics & Rail',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: widget.compact ? 5 : 8),
          Expanded(
            flex: 5,
            child: SpringTapCard(
              onTap: () => CampaignPreviewSheet.show(
                context,
                DashboardCampaigns.gymIntelligenceShowcase,
                accent: widget.palette.accent,
              ),
              child: PerspectiveTilt(
                maxTiltRadians: 0.032,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/material_pack/inbox/PulseVault/bad_gym_intelligence_banner_bg.png',
                      fit: BoxFit.fill,
                      filterQuality: FilterQuality.high,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: 0.56,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text.rich(
                                  const TextSpan(
                                    children: [
                                      TextSpan(
                                        text: 'BAD ',
                                        style: TextStyle(
                                          color: Color(0xFF0E1B30),
                                        ),
                                      ),
                                      TextSpan(
                                        text: 'GYM',
                                        style: TextStyle(
                                          color: Color(0xFF15A83E),
                                        ),
                                      ),
                                    ],
                                  ),
                                  style: const TextStyle(
                                    fontSize: 22,
                                    height: 0.95,
                                    fontWeight: FontWeight.w900,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                                const Text(
                                  'INTELLIGENCE',
                                  style: TextStyle(
                                    color: Color(0xFF17263D),
                                    fontSize: 14,
                                    height: 1.05,
                                    fontWeight: FontWeight.w900,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.92),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFB7EAD0),
                                    ),
                                  ),
                                  child: const Text(
                                    'Track • Train • Pay • Transform',
                                    style: TextStyle(
                                      color: Color(0xFF10243E),
                                      fontSize: 9.2,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(height: widget.compact ? 5 : 8),
          Expanded(
            flex: 5,
            child: GestureDetector(
              onHorizontalDragEnd: (details) {
                if ((details.primaryVelocity ?? 0).abs() > 100) _nextOffer();
              },
              child: SpringTapCard(
                onTap: () => CampaignPreviewSheet.show(
                  context,
                  offer,
                  accent: widget.palette.accent,
                ),
                child: PerspectiveTilt(
                  maxTiltRadians: 0.032,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final bw = box.maxWidth;
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            'assets/material_pack/inbox/PulseVault/exclusive_offers_purple_banner_bg.png',
                            fit: BoxFit.fill,
                            filterQuality: FilterQuality.high,
                          ),
                          if (!isPrimaryCreatine)
                            Positioned(
                              left: bw * 0.45,
                              top: 10,
                              bottom: 10,
                              width: bw * 0.19,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.22),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                padding: const EdgeInsets.all(4),
                                child: Image.asset(
                                  offer.asset,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          Positioned(
                            left: bw * 0.052,
                            top: 8,
                            width: bw * 0.38,
                            bottom: 8,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'EXCLUSIVE GYM OFFERS',
                                      style: TextStyle(
                                        color: Color(0xFF0D2607),
                                        fontSize: 8.6,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    offer.brand,
                                    style: const TextStyle(
                                      color: Color(0xFFE6EEFF),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    offer.headline,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15.0,
                                      height: 1.0,
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                              ],
                            ),
                          ),
                          Positioned(
                            right: bw * 0.13,
                            top: 14,
                            bottom: 14,
                            width: bw * 0.21,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                offer.offer,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Color(0xFF101318),
                                  fontSize: 13.5,
                                  height: 1.0,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 6,
                            top: 0,
                            bottom: 0,
                            child: Center(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: _nextOffer,
                                child: const Padding(
                                  padding: EdgeInsets.all(6),
                                  child: Icon(
                                    Icons.chevron_right_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
