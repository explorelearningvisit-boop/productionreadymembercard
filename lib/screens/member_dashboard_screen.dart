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
          value: SystemUiOverlayStyle(
            statusBarColor: palette.frameGradient.first,
            statusBarIconBrightness: Brightness.light,
            systemNavigationBarColor: palette.frameGradient.last,
            systemNavigationBarIconBrightness: Brightness.light,
            systemNavigationBarDividerColor: palette.frameRim,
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
                              color: Color(0x44FFE066),
                              blurRadius: 8,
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
                                compact ? 3 : 5,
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
                color: Colors.white.withOpacity(0.75),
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
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 3),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: palette.railGradient,
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0x99DFC4FF), width: 1.1),
            boxShadow: const [
              BoxShadow(
                color: Color(0x280A0218),
                blurRadius: 5,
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
                    label:
                        '${DashboardNavigation.moduleLabels[_activeModule]} ${items[i].label}',
                    child: InkWell(
                      key: ValueKey(
                        DashboardNavigation.keyFor(_activeModule, i),
                      ),
                      borderRadius: BorderRadius.circular(12),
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
                          margin: const EdgeInsets.symmetric(vertical: 1.5),
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: _selectedSubmenu == i
                                ? palette.railSelected
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: _selectedSubmenu == i
                                ? const [
                                    BoxShadow(
                                      color: Color(0x2A090216),
                                      blurRadius: 4,
                                      offset: Offset(0, 1.5),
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
                                      ? palette.accent
                                      : Colors.white,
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
                                          ? MemberTheme.ink
                                          : Colors.white,
                                      fontSize: labelSize,
                                      height: 1.05,
                                      fontWeight: _selectedSubmenu == i
                                          ? FontWeight.w800
                                          : FontWeight.w700,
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
    final topActionsHeight = (40.0 + 9.0 * compactProgress)
        .clamp(40.0, 49.0)
        .toDouble();
    final identityHeight = (62.0 + 16.0 * compactProgress)
        .clamp(62.0, 78.0)
        .toDouble();
    final offerHeight = (44.0 + 9.0 * compactProgress)
        .clamp(44.0, 53.0)
        .toDouble();
    final progressHeight = (30.0 + 6.0 * compactProgress)
        .clamp(30.0, 36.0)
        .toDouble();
    final metricsHeight = 78.0 + 52.0 * compactProgress;
    final sectionGap = 2.0 + 2.5 * compactProgress;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: topActionsHeight,
          child: _topActions(compact: compact),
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
        final eventTitle = event?.title ?? 'CHECK-IN';
        final isCheckIn =
            activeVisit != null ||
            eventTitle.toLowerCase().contains('check-in') ||
            eventTitle.toLowerCase().contains('check in');
        final eventTime = event == null
            ? '07:12 AM'
            : formatActivityTime(event.occurredAt);
        final contextTitle = event?.contextTitle ?? 'FREEZE';
        final contextDetail = event?.contextDetail ?? 'Stay Cool · Pause ...';
        final targetTab = urgent ? 2 : 0;
        final palette = MemberPlanPalette.forPlan(widget.member.plan);

        return Row(
          children: [
            Expanded(
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(15),
                child: InkWell(
                  key: const ValueKey('intelligence-event-card'),
                  borderRadius: BorderRadius.circular(15),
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
                  child: Container(
                    padding: EdgeInsets.fromLTRB(compact ? 5 : 7, 2, 3, 2),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: palette.checkInGradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: const Color(0xFFE7B8FF),
                        width: 1.2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x2C180234),
                          blurRadius: 5,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: compact ? 26 : 32,
                          height: compact ? 26 : 32,
                          decoration: BoxDecoration(
                            gradient: urgent
                                ? null
                                : const LinearGradient(
                                    colors: [
                                      Color(0xFF28F468),
                                      Color(0xFF04A633),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                            color: urgent ? priorityColor(priority) : null,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withOpacity(0.9),
                              width: 1.2,
                            ),
                          ),
                          child: Icon(
                            urgent
                                ? Icons.priority_high_rounded
                                : (isCheckIn
                                      ? Icons.check_rounded
                                      : Icons.done_all_rounded),
                            color: Colors.white,
                            size: compact ? 16 : 19,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  isCheckIn && !urgent
                                      ? 'CHECK-IN'
                                      : eventTitle.toUpperCase(),
                                  maxLines: 1,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: compact ? 10.5 : 12.2,
                                    height: 1.05,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  eventTime,
                                  maxLines: 1,
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.95),
                                    fontSize: compact ? 9.5 : 11,
                                    height: 1.05,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 2),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            'assets/material_pack/inbox/PulseVault/01_member_bodybuilder.webp',
                            width: compact ? 28 : 34,
                            height: compact ? 34 : 42,
                            fit: BoxFit.contain,
                            alignment: Alignment.bottomCenter,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(15),
                child: InkWell(
                  key: const ValueKey('intelligence-context-card'),
                  borderRadius: BorderRadius.circular(15),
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
                  child: Container(
                    padding: EdgeInsets.fromLTRB(compact ? 5 : 7, 2, 3, 2),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFFFFFFF),
                          Color(0xFFEDF2FF),
                          Color(0xFFDDE5FA),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: const Color(0xFFD8C6FF),
                        width: 1.2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x22100426),
                          blurRadius: 4,
                          offset: Offset(0, 1.5),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(
                          urgent
                              ? Icons.assignment_late_outlined
                              : Icons.ac_unit_rounded,
                          color: urgent
                              ? priorityColor(priority)
                              : const Color(0xFF2248E6),
                          size: compact ? 20 : 24,
                        ),
                        const SizedBox(width: 4),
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
                                  urgent ? contextTitle : 'FREEZE',
                                  maxLines: 1,
                                  style: TextStyle(
                                    color: const Color(0xFF220E4D),
                                    fontSize: compact ? 10.5 : 12.2,
                                    height: 1.0,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  urgent
                                      ? contextDetail
                                      : 'Stay Cool · Pause ...',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: const Color(0xFF4D3F6D),
                                    fontSize: compact ? 7.2 : 8.0,
                                    height: 1.05,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFFE50E2A),
                                        Color(0xFFB30218),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    urgent ? 'VIEW ALERT' : 'UP TO 20% OFF',
                                    maxLines: 1,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: compact ? 6.5 : 7.3,
                                      height: 1,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        Image.asset(
                          'assets/material_pack/inbox/PulseVault/04_purple_shaker.webp',
                          width: compact ? 22 : 27,
                          height: compact ? 32 : 40,
                          fit: BoxFit.contain,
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
  }

  Widget _memberIdentity({
    required bool compact,
    required double compactProgress,
  }) {
    final member = widget.member;
    final palette = MemberPlanPalette.forPlan(widget.member.plan);
    final portrait = 52.0 + 22.0 * compactProgress;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: const ValueKey('member-profile-button'),
        borderRadius: BorderRadius.circular(18),
        onTap: () => _showMemberProfile(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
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
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(
                    color: const Color(0xFFFFE268),
                    width: 2.2,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x44FFE066),
                      blurRadius: 6,
                      offset: Offset(0, 1),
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
                        color: Colors.white,
                        fontSize: compact ? 16.5 : 20.5,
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
                            size: compact ? 10 : 11.5,
                            color: const Color(0xFFE8D8FF),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            member.memberId,
                            maxLines: 1,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: compact ? 10 : 11.5,
                              height: 1,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            '|',
                            style: TextStyle(
                              color: Color(0x99E8D8FF),
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.person_rounded,
                            size: compact ? 11 : 12.5,
                            color: const Color(0xFFE8D8FF),
                          ),
                          const SizedBox(width: 2),
                          Text(
                            member.age,
                            maxLines: 1,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: compact ? 10 : 11.5,
                              height: 1,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            '|',
                            style: TextStyle(
                              color: Color(0x99E8D8FF),
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.male_rounded,
                            size: compact ? 11.5 : 13,
                            color: const Color(0xFFE8D8FF),
                          ),
                          const SizedBox(width: 2),
                          Text(
                            member.gender,
                            maxLines: 1,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: compact ? 10 : 11.5,
                              height: 1,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: compact ? 3 : 4),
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
                            gradient: const [
                              Color(0xFF28F468),
                              Color(0xFF04A633),
                            ],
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
        ),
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
    final paymentValue = paymentIsDue ? '${member.paymentDue} Due' : 'Paid';
    final paymentGradient = paymentIsDue
        ? const [Color(0xFFDF1820), Color(0xFFC20208), Color(0xFF9B0105)]
        : const [Color(0xFF1BB858), Color(0xFF0A8E40)];
    final paymentBorder = paymentIsDue
        ? const Color(0xFFFFB4BC)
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
            radius: 15,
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
                        blurRadius: 3,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_rounded,
                    color: paymentIsDue
                        ? const Color(0xFFC8060D)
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
                                fontSize: compact ? 8.2 : 9.2,
                                height: 1,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.2,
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
                              color: Colors.white.withOpacity(0.92),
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
              colors: [Color(0xFF53039B), Color(0xFF870CD1), Color(0xFFB31DB9)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderColor: const Color(0xFFE5B8FF),
            radius: 15,
            onTap: () => CampaignPreviewSheet.show(
              context,
              DashboardCampaigns.wheyTop,
              accent: palette.accent,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 4 : 6,
              vertical: compact ? 2 : 3,
            ),
            child: Row(
              children: [
                ArtworkEntrance(
                  motion: 1,
                  child: Image.asset(
                    DashboardCampaigns.wheyTop.asset,
                    width: compact ? 34 : 42,
                    height: compact ? 32 : 42,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(width: 4),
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
                          DashboardCampaigns.wheyTop.brand,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: const Color(0xFFFFE54F),
                            fontSize: compact ? 9.5 : 11,
                            height: 1,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          DashboardCampaigns.wheyTop.headline,
                          maxLines: 1,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: compact ? 12 : 14.2,
                            height: 1,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 3),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 6 : 8,
                    vertical: compact ? 4 : 5,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF52B98), Color(0xFFD21478)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.75),
                      width: 0.9,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        DashboardCampaigns.wheyTop.cta,
                        maxLines: 1,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: compact ? 7.8 : 8.8,
                          height: 1,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white,
                        size: compact ? 10 : 11,
                      ),
                    ],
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
      key: const ValueKey('membership-progress'),
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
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
                      color: Colors.white,
                      fontSize: compact ? 11.5 : 13.5,
                      height: 1,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 6 : 8,
                    vertical: compact ? 1.5 : 2.5,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE01428), Color(0xFFA80616)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFFFA5B2),
                      width: 0.8,
                    ),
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
                          fontSize: compact ? 8.2 : 9.5,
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
                    color: Colors.white,
                    fontSize: compact ? 14 : 16.5,
                    height: 1,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            SizedBox(height: compact ? 2 : 3.5),
            Container(
              height: compact ? 7.5 : 10,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0x55E5D2FF),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withOpacity(0.75),
                  width: 0.9,
                ),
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
                  headerIcon: Icons.calendar_month_rounded,
                  headerIconColor: const Color(0xFF188C2C),
                  compact: compact,
                  value: member.attendance,
                  trend: '+6%',
                  trendColor: const Color(0xFF0A8C24),
                  valueColor: const Color(0xFF148421),
                  note: 'Protein',
                  color: MemberTheme.mint,
                  gradientColors: const [
                    Color(0xFFFDF07B),
                    Color(0xFFFFFCEB),
                    Color(0xFFE9F8EC),
                  ],
                  asset: 'assets/material_pack/inbox/PulseVault/01_member_bodybuilder.webp',
                  cardAsset: 'assets/material_pack/inbox/PulseVault/kpi_whey_glass_card.png',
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
                  headerIconColor: const Color(0xFF6A22B8),
                  compact: compact,
                  value: member.workout,
                  trend: '↑ +12%',
                  trendColor: const Color(0xFF0A8C24),
                  trendPillColor: const Color(0xFFD8F7E3),
                  valueColor: const Color(0xFF4D118E),
                  note: 'Creatine',
                  color: MemberTheme.lavender,
                  gradientColors: const [
                    Color(0xFFF6E7FF),
                    Color(0xFFFFFFFF),
                    Color(0xFFF4E1FF),
                  ],
                  asset: 'assets/material_pack/inbox/PulseVault/07_creatine_monohydrate_tub_cutout.png',
                  cardAsset: 'assets/material_pack/inbox/PulseVault/kpi_workout_glass_card.png',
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
                  headerIconColor: const Color(0xFF136FD6),
                  compact: compact,
                  value: paymentIsDue ? '${member.paymentDue} Due' : 'Paid',
                  note: 'SBI',
                  trend: paymentIsDue ? 'SBI • 5% OFF' : 'Paid',
                  trendColor: paymentIsDue
                      ? const Color(0xFF1055B8)
                      : MemberTheme.green,
                  trendPillColor: const Color(0xFFD6E9FA),
                  valueColor: paymentIsDue
                      ? const Color(0xFFE01822)
                      : MemberTheme.green,
                  color: MemberTheme.sky,
                  gradientColors: const [
                    Color(0xFFD9F3FC),
                    Color(0xFFFFFFFF),
                    Color(0xFFD9ECFA),
                  ],
                  asset: 'assets/material_pack/inbox/PulseVault/29_sbi_payment_card_graphic.webp',
                  cardAsset: 'assets/material_pack/inbox/PulseVault/kpi_payment_pos_glass_card.png',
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
                  headerIconColor: const Color(0xFF0B8432),
                  compact: compact,
                  value: member.bodyWeight,
                  trend: '↓ -0.8 kg',
                  trendColor: const Color(0xFF0A8C24),
                  trendPillColor: const Color(0xFFD4F4DC),
                  valueColor: const Color(0xFF0A6A28),
                  note: 'Fat Loss',
                  color: MemberTheme.mint,
                  gradientColors: const [
                    Color(0xFFD4FCE0),
                    Color(0xFFF7FFF9),
                    Color(0xFFCCF6D7),
                  ],
                  asset: 'assets/material_pack/inbox/PulseVault/04_fat_loss_support_tub_cutout.png',
                  cardAsset: 'assets/material_pack/inbox/PulseVault/kpi_body_glass_card.png',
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
