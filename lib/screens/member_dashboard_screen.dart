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
          value: const SystemUiOverlayStyle(
            statusBarColor: Color(0xFF4F5BAF),
            statusBarIconBrightness: Brightness.light,
            systemNavigationBarColor: Color(0xFFE4E8F4),
            systemNavigationBarIconBrightness: Brightness.dark,
            systemNavigationBarDividerColor: Color(0xFFCFDDF7),
          ),
          child: Scaffold(
            backgroundColor: palette.frameGradient.first,
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final compact = bounds.maxHeight <= 700;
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
                                    compact: compact || !_detailsExpanded,
                                    compactProgress: _detailsExpanded
                                        ? compactProgress
                                        : 0.0,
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
    final topChromeHeight = (64.0 + 22.0 * compactProgress)
        .clamp(64.0, 86.0)
        .toDouble();
    final identityHeight = (58.0 + 20.0 * compactProgress)
        .clamp(58.0, 78.0)
        .toDouble();
    final offerHeight = (42.0 + 11.0 * compactProgress)
        .clamp(42.0, 53.0)
        .toDouble();
    final progressHeight = (28.0 + 8.0 * compactProgress)
        .clamp(28.0, 36.0)
        .toDouble();
    final metricsHeight = 76.0 + 50.0 * compactProgress;
    final sectionGap = 1.5 + 2.0 * compactProgress;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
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
                  'assets/material_pack/inbox/PulseVault/top_activity_shell_clean_cutout.png',
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.high,
                ),
                Positioned(
                  left: w * 0.062,
                  top: h * 0.025,
                  width: w * 0.50,
                  height: h * 0.40,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: const ValueKey('dashboard-menu-button'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: _toggleDetails,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.fitness_center_rounded,
                              color: const Color(0xFF4C11C8),
                              size: compact ? 21 : 25,
                            ),
                            const SizedBox(width: 5),
                            Container(
                              width: 1,
                              height: compact ? 17 : 20,
                              color: const Color(0xFFA9B7D8),
                            ),
                            const SizedBox(width: 6),
                            Column(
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
                                          color: Color(0xFF190A50),
                                        ),
                                      ),
                                      TextSpan(
                                        text: cfg.brandAccent,
                                        style: const TextStyle(
                                          color: Color(0xFFE0136C),
                                        ),
                                      ),
                                    ],
                                  ),
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: compact ? 13.8 : 16.5,
                                    height: 0.94,
                                    fontWeight: FontWeight.w900,
                                    fontStyle: FontStyle.italic,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                Text(
                                  cfg.brandSubtitle,
                                  maxLines: 1,
                                  style: TextStyle(
                                    color: const Color(0xFF1F1B3A),
                                    fontSize: compact ? 7.2 : 8.4,
                                    height: 1.05,
                                    fontWeight: FontWeight.w700,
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
                Positioned(
                  left: w * 0.80,
                  top: h * 0.04,
                  width: w * 0.16,
                  height: h * 0.36,
                  child: Center(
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
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                Icons.notifications_none_rounded,
                                color: const Color(0xFF181A38),
                                size: compact ? 16 : 20,
                              ),
                              Positioned(
                                right: 0,
                                top: 0,
                                child: Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEB1C34),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 0.8,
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
                  left: w * 0.025,
                  top: h * 0.455,
                  width: w * 0.43,
                  height: h * 0.45,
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
                        padding: EdgeInsets.fromLTRB(
                          compact ? 6 : 8,
                          1,
                          compact ? 6 : 9,
                          h * 0.08,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: compact ? 22 : 26,
                              height: compact ? 22 : 26,
                              decoration: BoxDecoration(
                                color: urgent
                                    ? priorityColor(priority)
                                    : const Color(0xFF5314BA),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.92),
                                  width: 1.4,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x44FFFFFF),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              child: Icon(
                                urgent
                                    ? Icons.priority_high_rounded
                                    : Icons.directions_run_rounded,
                                color: Colors.white,
                                size: compact ? 13 : 16,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Container(
                              width: 1,
                              height: compact ? 14 : 18,
                              color: Colors.white.withOpacity(0.42),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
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
                                        fontSize: compact ? 11 : 13,
                                        height: 1.02,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    Text(
                                      eventTime,
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.92),
                                        fontSize: compact ? 7.5 : 8.6,
                                        height: 1.08,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 3),
                            Container(
                              width: compact ? 16 : 20,
                              height: compact ? 16 : 20,
                              decoration: BoxDecoration(
                                color: urgent
                                    ? priorityColor(priority)
                                    : const Color(0xFF19C463),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.95),
                                  width: 1.2,
                                ),
                              ),
                              child: Icon(
                                urgent
                                    ? Icons.warning_rounded
                                    : (isDefaultActivity
                                          ? Icons.check_rounded
                                          : Icons.done_all_rounded),
                                color: Colors.white,
                                size: compact ? 10.5 : 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: w * 0.468,
                  top: h * 0.45,
                  width: w * 0.514,
                  height: h * 0.46,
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
                          compact ? 6 : 8,
                          1,
                          compact ? 6 : 9,
                          compact ? 2 : 3,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2.5),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.55),
                                shape: BoxShape.circle,
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x280A57C2),
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              child: Icon(
                                urgent
                                    ? Icons.assignment_late_outlined
                                    : Icons.ac_unit_rounded,
                                color: urgent
                                    ? priorityColor(priority)
                                    : const Color(0xFF0A57C2),
                                size: compact ? 15 : 18.5,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Container(
                              width: 1,
                              height: compact ? 17 : 21,
                              color: const Color(0xFF9EB4D8),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      urgent ? contextTitle : cfg.freezeTitle,
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: MemberTheme.ink,
                                        fontSize: compact ? 10.0 : 11.4,
                                        height: 1.0,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                    if (!urgent)
                                      Text(
                                        cfg.freezeSubtitle,
                                        maxLines: 1,
                                        style: TextStyle(
                                          color: const Color(0xFF283556),
                                          fontSize: compact ? 6.2 : 6.9,
                                          height: 1.15,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    const SizedBox(height: 1.5),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.calendar_today_rounded,
                                          size: compact ? 7.0 : 8.0,
                                          color: const Color(0xFF1B2A44),
                                        ),
                                        const SizedBox(width: 2.5),
                                        Text(
                                          urgent
                                              ? contextDetail
                                              : cfg.freezeDateRange,
                                          maxLines: 1,
                                          style: TextStyle(
                                            color: const Color(0xFF1B2A44),
                                            fontSize: compact ? 6.5 : 7.3,
                                            height: 1,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5.5,
                                            vertical: 1.8,
                                          ),
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              colors: [
                                                Color(0xFF4CA4FF),
                                                Color(0xFF1B6FE0),
                                              ],
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            boxShadow: const [
                                              BoxShadow(
                                                color: Color(0x301B6FE0),
                                                blurRadius: 3,
                                                offset: Offset(0, 1),
                                              ),
                                            ],
                                          ),
                                          child: Text(
                                            urgent
                                                ? 'VIEW ALERT'
                                                : cfg.freezeDaysLeft,
                                            maxLines: 1,
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: compact ? 6.0 : 6.8,
                                              height: 1,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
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
    final portrait = 50.0 + 22.0 * compactProgress;

    return DashboardPanel(
      key: const ValueKey('member-profile-button'),
      perspective: true,
      gradient: const LinearGradient(
        colors: [Color(0xFFFAFBFD), Color(0xFFE3ECFE)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      borderColor: const Color(0xFF9AC0FF),
      borderWidth: 1.7,
      glowColor: const Color(0xFF5C8DF0),
      radius: 18,
      onTap: () => _showMemberProfile(context),
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: compact ? 2 : 3),
      child: Row(
        children: [
          Container(
            width: portrait,
            height: portrait,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFEB75), Color(0xFFF6A815)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFFD84F), width: 2.2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x66FFC928),
                  blurRadius: 7,
                  spreadRadius: 0.4,
                  offset: Offset(0, 1.5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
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
                      'assets/material_pack/inbox/PulseVault/10_member_bodybuilder_cutout.png',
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
                    fontSize: compact ? 15.8 : 19.5,
                    height: 1.02,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: compact ? 1.5 : 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        size: compact ? 9.5 : 11,
                        color: const Color(0xFF1E2740),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        member.memberId,
                        maxLines: 1,
                        style: TextStyle(
                          color: MemberTheme.ink,
                          fontSize: compact ? 9.5 : 10.8,
                          height: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Text(
                        '|',
                        style: TextStyle(
                          color: Color(0xFF9AA7C4),
                          fontSize: 10.5,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(
                        Icons.person_rounded,
                        size: compact ? 10.5 : 12,
                        color: const Color(0xFF1E2740),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        member.age,
                        maxLines: 1,
                        style: TextStyle(
                          color: MemberTheme.ink,
                          fontSize: compact ? 9.5 : 10.8,
                          height: 1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Text(
                        '|',
                        style: TextStyle(
                          color: Color(0xFF9AA7C4),
                          fontSize: 10.5,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(
                        Icons.male_rounded,
                        size: compact ? 11 : 12.5,
                        color: const Color(0xFF1E2740),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        member.gender,
                        maxLines: 1,
                        style: TextStyle(
                          color: MemberTheme.ink,
                          fontSize: compact ? 9.5 : 10.8,
                          height: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: compact ? 2.5 : 4),
                Row(
                  children: [
                    Expanded(
                      child: _statusPill(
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
                      child: _statusPill(
                        'Active',
                        MemberTheme.green,
                        Colors.white,
                        icon: Icons.check_rounded,
                        gradient: const [Color(0xFF22CB68), Color(0xFF068C42)],
                        compact: compact,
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
      children: [
        Expanded(
          flex: 10,
          child: DashboardPanel(
            perspective: true,
            gradient: LinearGradient(
              colors: paymentGradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderColor: paymentBorder,
            borderWidth: 1.7,
            glowColor: paymentIsDue
                ? const Color(0xFFE61E4A)
                : const Color(0xFF0A8E40),
            radius: 17,
            onTap: () => _selectModule(DashboardModule.payment),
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
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x28000000),
                        blurRadius: 4,
                        offset: Offset(0, 1.5),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_rounded,
                    color: paymentIsDue
                        ? const Color(0xFFB41CC4)
                        : MemberTheme.green,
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
                                fontSize: compact ? 8.8 : 9.8,
                                height: 1,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              paymentIsDue
                                  ? Icons.warning_rounded
                                  : Icons.check_circle_rounded,
                              color: paymentIsDue
                                  ? const Color(0xFFFFD43B)
                                  : Colors.white,
                              size: compact ? 11 : 12.5,
                            ),
                          ],
                        ),
                        const SizedBox(height: 1),
                        Text(
                          paymentValue,
                          maxLines: 1,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: compact ? 15.5 : 18.5,
                            height: 1,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                          ),
                        ),
                        if (paymentIsDue)
                          Text(
                            '${member.daysRemaining} Days Left',
                            maxLines: 1,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.95),
                              fontSize: compact ? 8.2 : 9.4,
                              height: 1.05,
                              fontWeight: FontWeight.w700,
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
        const SizedBox(width: 6),
        Expanded(
          flex: 11,
          child: DashboardPanel(
            key: const ValueKey('whey-offer-preview'),
            perspective: true,
            gradient: const LinearGradient(
              colors: [Color(0xFF1A4772), Color(0xFF0E2B4A), Color(0xFF081B2E)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderColor: const Color(0xFF83CFFF),
            borderWidth: 1.6,
            glowColor: const Color(0xFF1458BA),
            radius: 17,
            onTap: () => CampaignPreviewSheet.show(
              context,
              DashboardCampaigns.wheyTop,
              accent: palette.accent,
            ),
            padding: EdgeInsets.fromLTRB(
              compact ? 6 : 8,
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
                            color: const Color(0xFFD6EEFF),
                            fontSize: compact ? 6.8 : 7.6,
                            height: 1,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Creatine Pro',
                          maxLines: 1,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: compact ? 11.8 : 13.6,
                            height: 0.96,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '250g Lab-Tested',
                          maxLines: 1,
                          style: TextStyle(
                            color: const Color(0xFFE6F0FA),
                            fontSize: compact ? 7.6 : 8.5,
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
                    shadowColor: Colors.black,
                    intensity: 0.35,
                    backlightColor: const Color(0xFF60BDFF),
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
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 4 : 5,
                        vertical: compact ? 2 : 2.5,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFEA52), Color(0xFFFFD000)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x36000000),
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
                                fontSize: compact ? 5.2 : 6.0,
                                height: 1,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              '30%',
                              style: TextStyle(
                                color: const Color(0xFF101318),
                                fontSize: compact ? 10 : 11.8,
                                height: 0.95,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              'OFF',
                              style: TextStyle(
                                color: const Color(0xFF101318),
                                fontSize: compact ? 6.0 : 7.0,
                                height: 0.95,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Container(
                      width: compact ? 13 : 15,
                      height: compact ? 13 : 15,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFF0E2944),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        color: const Color(0xFF0E2944),
                        size: compact ? 10 : 12,
                      ),
                    ),
                  ],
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
                  displayLabel: 'Attend.',
                  headerIcon: Icons.calendar_month_rounded,
                  headerIconColor: const Color(0xFF0A7A3A),
                  compact: compact,
                  value: member.attendance,
                  trend: '▲ +6%',
                  trendColor: const Color(0xFF0D5C28),
                  trendPillColor: const Color(0xFFCFF6DF),
                  valueColor: const Color(0xFF076B2B),
                  note: 'Protein',
                  color: MemberTheme.mint,
                  gradientColors: const [Color(0xFFFFFFFF), Color(0xFFC5F8D8)],
                  asset: 'assets/material_pack/inbox/PulseVault/10_member_bodybuilder_cutout.png',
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
                  headerIcon: Icons.fitness_center_rounded,
                  headerIconColor: const Color(0xFF4B06A8),
                  compact: compact,
                  value: member.workout,
                  trend: '▲ +12%',
                  trendColor: const Color(0xFF096E2A),
                  trendPillColor: const Color(0xFFC9F4D6),
                  valueColor: const Color(0xFF3B0B8C),
                  note: 'Creatine',
                  color: MemberTheme.lavender,
                  gradientColors: const [Color(0xFFFAF6FF), Color(0xFFE1CEFF)],
                  asset: 'assets/material_pack/inbox/PulseVault/creatine_black_tub_cutout.png',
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
                  headerIcon: Icons.account_balance_wallet_rounded,
                  headerIconColor: const Color(0xFF0B5AD0),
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
                  gradientColors: const [Color(0xFFF3FAFF), Color(0xFFC7E6FF)],
                  asset: 'assets/material_pack/inbox/PulseVault/sbi_card_glow_cutout.png',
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
                  gradientColors: const [Color(0xFFF5FFF8), Color(0xFFC4F5D5)],
                  asset: 'assets/material_pack/inbox/PulseVault/oziva_fat_loss_tub_cutout.png',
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
