import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/dashboard_campaigns.dart';
import '../data/dashboard_navigation.dart';
import '../data/gym_activity.dart';
import '../data/gym_activity_store.dart';
import '../data/sample_member.dart';
import '../theme/member_theme.dart';
import '../widgets/attendance_panel.dart';
import '../widgets/dashboard_primitives.dart';
import '../widgets/member_pass_widgets.dart';
import '../widgets/module_dashboard_views.dart';
import '../widgets/perspective_tilt.dart';
import '../widgets/sponsored_campaign.dart';
import '../widgets/spring_motion.dart';
import '../widgets/workout_session_controls.dart';
import 'activity_center_screen.dart';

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
  late MemberSample _member;
  DashboardMainTab _mainTab = DashboardMainTab.dashboard;
  DashboardModule _activeModule = DashboardModule.attendance;
  int _selectedSubmenu = 0;
  int _workoutSubmenu = 0;
  bool _showcaseMode = false;
  int _activityRotationIndex = 0;
  Timer? _activityTimer;
  bool _reduceMotion = false;
  AppLifecycleState _appLifecycleState = AppLifecycleState.resumed;
  late final AnimationController _moduleProgress;

  @override
  void initState() {
    super.initState();
    _member = widget.member;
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
    if (oldWidget.member != widget.member) {
      _member = widget.member;
    }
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

  void _openModuleInProgress(DashboardModule module) {
    setState(() {
      _activeModule = module;
      _selectedSubmenu = 0;
      _showcaseMode = false;
      _mainTab = DashboardMainTab.progress;
    });
    _restartModuleCycle();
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

  void _updateMember(MemberSample updated) {
    setState(() => _member = updated);
  }

  @override
  Widget build(BuildContext context) {
    final palette = MemberPlanPalette.forPlan(_member.plan);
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
            systemNavigationBarColor: Color(0xFFE9FAF0),
            systemNavigationBarIconBrightness: Brightness.dark,
            systemNavigationBarDividerColor: Color(0xFFD0ECDD),
          ),
          child: Scaffold(
            backgroundColor: const Color(0xFFDFF9EB),
            body: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFFCFF7E2),
                    Color(0xFFECFDF4),
                    Color(0xFFF6FFFA),
                    Color(0xFFE5FAEE),
                  ],
                  stops: [0.0, 0.25, 0.65, 1.0],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: SafeArea(
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final compact = bounds.maxHeight <= 650;
                    final heightProgress = ((bounds.maxHeight - 560.0) / 220.0)
                        .clamp(0.0, 1.0);
                    final reduceMotion = MediaQuery.disableAnimationsOf(
                      context,
                    );
                    final railWidth = bounds.maxWidth < 340
                        ? 50.0
                        : bounds.maxWidth < 380
                        ? 54.0
                        : 56.0;

                    final horizPad = bounds.maxWidth < 340 ? 5.0 : 7.0;

                    return Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          key: const ValueKey('dashboard-shell'),
                          children: [
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  horizPad,
                                  compact ? 2 : 4,
                                  horizPad,
                                  0,
                                ),
                                child: AnimatedSwitcher(
                                  duration: reduceMotion
                                      ? Duration.zero
                                      : const Duration(milliseconds: 200),
                                  switchInCurve: Curves.easeOutCubic,
                                  switchOutCurve: Curves.easeInCubic,
                                  child: switch (_mainTab) {
                                    DashboardMainTab.dashboard =>
                                      _buildDashboardHome(
                                        compact: compact,
                                        heightProgress: heightProgress,
                                        palette: palette,
                                      ),
                                    DashboardMainTab.workout =>
                                      _buildWorkoutTab(
                                        compact: compact,
                                        palette: palette,
                                      ),
                                    DashboardMainTab.scan => _buildScanTab(
                                      compact: compact,
                                      palette: palette,
                                    ),
                                    DashboardMainTab.progress =>
                                      _buildProgressTab(
                                        compact: compact,
                                        railWidth: railWidth,
                                        palette: palette,
                                      ),
                                    DashboardMainTab.profile =>
                                      _buildProfileTab(
                                        compact: compact,
                                        palette: palette,
                                      ),
                                  },
                                ),
                              ),
                            ),
                            SizedBox(height: compact ? 3 : 5),
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                3,
                                0,
                                3,
                                compact ? 3 : 5,
                              ),
                              child: GlassBottomNavBar(
                                activeTab: _mainTab,
                                compact: compact,
                                onSelectTab: (tab) {
                                  if (_mainTab != tab) {
                                    setState(() => _mainTab = tab);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardHome({
    required bool compact,
    required double heightProgress,
    required MemberPlanPalette palette,
  }) {
    final store = GymActivityStore.instance;
    return AnimatedBuilder(
      key: const ValueKey('tab-view-dashboard'),
      animation: store,
      builder: (context, _) {
        final priorityEvent = store.activePriorityIncident == null
            ? null
            : store.featuredEventForMember(
                _member.memberId,
                rotationIndex: _activityRotationIndex,
              );
        final priority = priorityEvent?.priority ?? ActivityPriority.normal;
        final urgent =
            priority == ActivityPriority.critical ||
            priority == ActivityPriority.high;
        final activeVisit = store.currentVisitFor(_member.memberId);
        final visitCheckIn =
            activeVisit != null && activeVisit.events.isNotEmpty
            ? activeVisit.events.first
            : null;
        final event = priorityEvent ?? visitCheckIn;
        final isCheckOut = urgent
            ? false
            : _member.activityLabel.toLowerCase().contains('out');
        final activityTitle = urgent
            ? priorityEvent!.title
            : _member.activityLabel;
        final activityTime = urgent && event != null
            ? formatActivityTime(event.occurredAt)
            : _member.activityTime;
        final freezeTitle = urgent
            ? priorityEvent!.contextTitle
            : _member.freezeTitle;
        final freezeDateRange = urgent
            ? priorityEvent!.contextDetail
            : _member.freezeDateRange;
        final freezeDaysLeft = urgent ? 'VIEW ALERT' : _member.freezeDaysLeft;

        return LayoutBuilder(
          builder: (context, homeBox) {
            final availW = homeBox.maxWidth;
            final availH = homeBox.maxHeight;
            final tallProgress = ((availH - 500.0) / 230.0).clamp(0.0, 1.0);
            final stripH = (53.0 + 23.0 * tallProgress).clamp(53.0, 76.0);
            final profileH = (73.0 + 29.0 * tallProgress).clamp(73.0, 102.0);
            final paymentH = (57.0 + 24.0 * tallProgress).clamp(57.0, 81.0);
            final innerGap = 4.5 + 5.0 * tallProgress;
            final sectionGap = 4.5 + 5.5 * tallProgress;
            final bottomBannerH = (62.0 + 26.0 * tallProgress).clamp(
              62.0,
              88.0,
            );
            final cardW = ((availW - 13.5) / 4).clamp(64.0, 104.0);
            final desiredKpiH = (cardW * 2.06).clamp(132.0, 194.0);

            return Column(
              key: const ValueKey('dashboard-top'),
              children: [
                GoldMemberPassFrame(
                  compact: compact,
                  updatesCount: _member.updatesCount,
                  updatesLabel: _member.updatesLabel,
                  onTapUpdates: () => _showNotificationsSheet(context, palette),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        key: const ValueKey('top-chrome'),
                        height: stripH,
                        child: SplitActivityFreezeStrip(
                          compact: compact,
                          activityTitle: activityTitle,
                          activityTime: activityTime,
                          streakText: _member.streakText,
                          freezeTitle: freezeTitle,
                          freezeSubtitle: _member.freezeSubtitle,
                          freezeDateRange: freezeDateRange,
                          freezeDaysLeft: freezeDaysLeft,
                          isCheckOut: isCheckOut,
                          isUrgentAlert: urgent,
                          onTapActivity: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ActivityCenterScreen(
                                  member: _member,
                                  initialTabIndex: urgent ? 2 : 0,
                                ),
                              ),
                            );
                          },
                          onTapFreeze: () {
                            if (urgent) {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ActivityCenterScreen(
                                    member: _member,
                                    initialTabIndex: 2,
                                  ),
                                ),
                              );
                            } else {
                              _showFreezeDetails(context);
                            }
                          },
                        ),
                      ),
                      SizedBox(height: innerGap),
                      SizedBox(
                        height: profileH,
                        child: MemberIdentityCard(
                          compact: compact,
                          member: _member,
                          palette: palette,
                          onTapProfile: () => _showMemberProfile(context),
                          onTapPassTag: () =>
                              _showMemberPassSheet(context, palette),
                        ),
                      ),
                      SizedBox(height: innerGap),
                      SizedBox(
                        height: paymentH,
                        child: PaymentShakerPromoBanner(
                          compact: compact,
                          member: _member,
                          onTapPayment: () =>
                              _openModuleInProgress(DashboardModule.payment),
                          onTapPromo: () => CampaignPreviewSheet.show(
                            context,
                            DashboardCampaigns.shakerRenewalPromo,
                            accent: palette.accent,
                          ),
                        ),
                      ),
                      SizedBox(height: innerGap),
                      MembershipProgressCard(
                        compact: compact,
                        member: _member,
                        palette: palette,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: sectionGap),
                Expanded(
                  child: Align(
                    alignment: Alignment.center,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: desiredKpiH),
                      child: _buildKpiRow(compact: compact, palette: palette),
                    ),
                  ),
                ),
                SizedBox(height: sectionGap),
                SizedBox(
                  height: bottomBannerH,
                  child: WheyCarouselPromoBanner(
                    compact: compact,
                    slides: DashboardCampaigns.bottomPromoSlides,
                    onTapSlide: (slide) => CampaignPreviewSheet.show(
                      context,
                      slide.campaign,
                      accent: palette.accent,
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

  Widget _buildKpiRow({
    required bool compact,
    required MemberPlanPalette palette,
  }) {
    final paymentIsDue =
        (double.tryParse(
              _member.paymentDue.replaceAll(RegExp(r'[^0-9.]'), ''),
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
                  value: _member.attendance,
                  trend: _member.attendanceTrend,
                  inlineTrend: true,
                  trendColor: const Color(0xFF0A662E),
                  trendPillColor: const Color(0xFFD5F9E2),
                  valueColor: const Color(0xFF066E2D),
                  note: 'Protein',
                  color: MemberTheme.mint,
                  gradientColors: const [Color(0xFFFFFFFF), Color(0xFFDDFCE8)],
                  asset: DashboardCampaigns.protinexAttendance.asset,
                  campaign: DashboardCampaigns.protinexAttendance,
                  selectionColor: palette.accent,
                  selected: false,
                  onTap: () =>
                      _openModuleInProgress(DashboardModule.attendance),
                ),
              ),
              const SizedBox(width: 4.5),
              Expanded(
                child: DashboardMetricTile(
                  key: const ValueKey('metric-workout'),
                  label: 'Workout',
                  displayLabel: 'WORKOUT',
                  headerIcon: Icons.fitness_center_rounded,
                  headerIconColor: const Color(0xFF560AC4),
                  compact: compact,
                  value: _member.workout,
                  trend: _member.workoutTrend,
                  inlineTrend: true,
                  trendColor: const Color(0xFF096E2A),
                  trendPillColor: const Color(0xFFD5F9E2),
                  valueColor: const Color(0xFF430AA3),
                  note: 'Creatine',
                  color: MemberTheme.lavender,
                  gradientColors: const [Color(0xFFFCF9FF), Color(0xFFEAD9FF)],
                  asset: DashboardCampaigns.creatineWorkout.asset,
                  campaign: DashboardCampaigns.creatineWorkout,
                  selectionColor: palette.accent,
                  selected: false,
                  onTap: () => _openModuleInProgress(DashboardModule.workout),
                ),
              ),
              const SizedBox(width: 4.5),
              Expanded(
                child: DashboardMetricTile(
                  key: const ValueKey('metric-payment'),
                  label: 'Payment',
                  displayLabel: 'PAYMENT',
                  headerIcon: Icons.account_balance_wallet_rounded,
                  headerIconColor: const Color(0xFF0E68E6),
                  compact: compact,
                  value: paymentIsDue ? '${_member.paymentDue} Due' : 'Paid',
                  note: 'UPI',
                  valueColor: paymentIsDue
                      ? const Color(0xFFDC162C)
                      : MemberTheme.green,
                  color: MemberTheme.sky,
                  gradientColors: const [Color(0xFFF6FBFF), Color(0xFFCDE9FF)],
                  asset: DashboardCampaigns.sbiPayment.asset,
                  campaign: DashboardCampaigns.sbiPayment,
                  selectionColor: palette.accent,
                  selected: false,
                  onTap: () => _openModuleInProgress(DashboardModule.payment),
                ),
              ),
              const SizedBox(width: 4.5),
              Expanded(
                child: DashboardMetricTile(
                  key: const ValueKey('metric-body'),
                  label: 'Body',
                  displayLabel: 'BODY',
                  headerIcon: Icons.monitor_weight_rounded,
                  headerIconColor: const Color(0xFF086A28),
                  compact: compact,
                  value: _member.bodyWeight,
                  trend: _member.bodyTrend,
                  inlineTrend: true,
                  trendColor: const Color(0xFF086A28),
                  trendPillColor: const Color(0xFFD5F9E2),
                  valueColor: const Color(0xFF086A28),
                  note: 'Fat Loss',
                  color: MemberTheme.mint,
                  gradientColors: const [Color(0xFFF7FFF9), Color(0xFFCBF8DA)],
                  asset: DashboardCampaigns.fatLossBody.asset,
                  campaign: DashboardCampaigns.fatLossBody,
                  selectionColor: palette.accent,
                  selected: false,
                  onTap: () => _openModuleInProgress(DashboardModule.body),
                ),
              ),
            ],
          ),
        ),
        if (widget.autoRotateModules) ...[
          const SizedBox(height: 3),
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

  Widget _buildWorkoutTab({
    required bool compact,
    required MemberPlanPalette palette,
  }) {
    final items = DashboardNavigation.itemsFor(DashboardModule.workout);
    return Column(
      key: const ValueKey('tab-view-workout'),
      children: [
        _SubTabHeader(
          title: 'Workout Intelligence',
          subtitle: '${_member.name} · ${_member.workout}',
          icon: Icons.fitness_center_rounded,
          accent: const Color(0xFF560AC4),
          onBack: () => setState(() => _mainTab = DashboardMainTab.dashboard),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 32,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (context, i) {
              final selected = _workoutSubmenu == i;
              return ChoiceChip(
                label: Text(items[i].label),
                selected: selected,
                onSelected: (_) => setState(() => _workoutSubmenu = i),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        WorkoutSessionControls(member: _member),
        const SizedBox(height: 6),
        Expanded(
          child: ModuleDashboardView(
            module: DashboardModule.workout,
            sectionIndex: _workoutSubmenu,
            compact: compact,
            palette: palette,
            member: _member,
          ),
        ),
      ],
    );
  }

  Widget _buildScanTab({
    required bool compact,
    required MemberPlanPalette palette,
  }) {
    final store = GymActivityStore.instance;
    return AnimatedBuilder(
      key: const ValueKey('tab-view-scan'),
      animation: store,
      builder: (context, _) {
        final activeVisit = store.currentVisitFor(_member.memberId);
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SubTabHeader(
                title: 'Gym Gate Pass & Scan',
                subtitle: _member.memberId,
                icon: Icons.qr_code_scanner_rounded,
                accent: palette.accent,
                onBack: () =>
                    setState(() => _mainTab = DashboardMainTab.dashboard),
              ),
              const SizedBox(height: 10),
              GlassSpecularSurface(
                padding: const EdgeInsets.all(16),
                colors: const [Color(0xFFFFFFFF), Color(0xFFE8FAF0)],
                borderColor: Colors.white,
                shadowColor: const Color(0xFF0A8A3C),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: palette.planBadgeGradient,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.qr_code_2_rounded,
                            color: palette.planBadgeText,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _member.name,
                                style: const TextStyle(
                                  color: MemberTheme.ink,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                '${_member.plan} · ${_member.status}',
                                style: TextStyle(
                                  color: _member.isActive
                                      ? MemberTheme.emeraldDeep
                                      : const Color(0xFFB81424),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFCDE9DA)),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.qr_code_2_rounded,
                            size: 132,
                            color: MemberTheme.ink,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _member.memberId,
                            style: const TextStyle(
                              color: MemberTheme.muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: 180,
                            height: 28,
                            child: CustomPaint(
                              painter: _ScanBarcodePainter(
                                color: MemberTheme.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            key: const ValueKey('scan-toggle-visit-btn'),
                            style: FilledButton.styleFrom(
                              backgroundColor: activeVisit == null
                                  ? MemberTheme.emerald
                                  : const Color(0xFFDC162C),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: () {
                              if (activeVisit == null) {
                                store.startVisit(
                                  memberId: _member.memberId,
                                  memberName: _member.name,
                                  source: 'QR Gate Scan Demo',
                                );
                                _updateMember(
                                  _member.copyWith(
                                    activityLabel: 'Check-in',
                                    activityTime: 'Just now',
                                    status: 'Active',
                                  ),
                                );
                              } else {
                                store.checkOutMember(
                                  memberId: _member.memberId,
                                  memberName: _member.name,
                                  source: 'QR Gate Scan Demo',
                                );
                                _updateMember(
                                  _member.copyWith(
                                    activityLabel: 'Check-out',
                                    activityTime: 'Just now',
                                  ),
                                );
                              }
                            },
                            icon: Icon(
                              activeVisit == null
                                  ? Icons.login_rounded
                                  : Icons.logout_rounded,
                            ),
                            label: Text(
                              activeVisit == null
                                  ? 'Demo Gate Check-in'
                                  : 'Demo Gate Check-out',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: const ValueKey('open-activity-center-btn'),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ActivityCenterScreen(member: _member),
                            ),
                          );
                        },
                        icon: const Icon(Icons.timeline_rounded),
                        label: const Text('Open Full Activity Center'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProgressTab({
    required bool compact,
    required double railWidth,
    required MemberPlanPalette palette,
  }) {
    return Column(
      key: const ValueKey('tab-view-progress'),
      children: [
        _SubTabHeader(
          title: 'Analytics & Progress',
          subtitle: 'Attendance · Workout · Payment · Body',
          icon: Icons.bar_chart_rounded,
          accent: palette.accent,
          onBack: () => setState(() => _mainTab = DashboardMainTab.dashboard),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final module in DashboardNavigation.modules)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: InkWell(
                    key: ValueKey('metric-${module.name}-menu'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _selectModule(module),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: _activeModule == module
                            ? palette.accent
                            : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _activeModule == module
                              ? palette.accent
                              : const Color(0xFFD0E7DA),
                        ),
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            DashboardNavigation.moduleLabels[module]!,
                            style: TextStyle(
                              color: _activeModule == module
                                  ? Colors.white
                                  : MemberTheme.ink,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(child: _expandedWorkspace(railWidth: railWidth)),
      ],
    );
  }

  Widget _buildProfileTab({
    required bool compact,
    required MemberPlanPalette palette,
  }) {
    final plans = ['Silver Plan', 'Gold Plan', 'Spark Plan', 'Diamond Plan'];
    return SingleChildScrollView(
      key: const ValueKey('tab-view-profile'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SubTabHeader(
            title: 'Member Profile & Live Editor',
            subtitle: 'Test dynamic programmatic updates',
            icon: Icons.person_rounded,
            accent: palette.accent,
            onBack: () => setState(() => _mainTab = DashboardMainTab.dashboard),
          ),
          const SizedBox(height: 8),
          GlassSpecularSurface(
            padding: const EdgeInsets.all(14),
            colors: const [Color(0xFFFFFFFF), Color(0xFFEAF9F1)],
            borderColor: Colors.white,
            shadowColor: const Color(0xFF0A8A3C),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _member.name,
                  style: const TextStyle(
                    color: MemberTheme.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  '${_member.memberId} · ${_member.age} · ${_member.gender}',
                  style: const TextStyle(
                    color: MemberTheme.muted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Switch Plan Tier',
                  style: TextStyle(
                    color: MemberTheme.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final p in plans)
                      ChoiceChip(
                        key: ValueKey('profile-plan-$p'),
                        label: Text(p),
                        selected: _member.plan == p,
                        onSelected: (_) {
                          final short = p.split(' ').first.toUpperCase();
                          _updateMember(
                            _member.copyWith(
                              plan: p,
                              passTagTitle: '$short\nPASS',
                            ),
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SwitchListTile(
                        key: const ValueKey('profile-active-switch'),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(
                          'Status: ${_member.status}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        value: _member.isActive,
                        onChanged: (val) => _updateMember(
                          _member.copyWith(status: val ? 'Active' : 'Inactive'),
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: SwitchListTile(
                        key: const ValueKey('profile-checkin-switch'),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(
                          'Activity: ${_member.activityLabel}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        value: _member.activityLabel.toLowerCase().contains(
                          'in',
                        ),
                        onChanged: (isIn) => _updateMember(
                          _member.copyWith(
                            activityLabel: isIn ? 'Check-in' : 'Check-out',
                            activityTime: isIn
                                ? 'Today, 6:50 AM'
                                : 'Today, 7:45 PM',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Membership Days: ${_member.membershipDays} / ${_member.membershipTotalDays} (${(_member.membershipProgress * 100).round()}%)',
                  style: const TextStyle(
                    color: MemberTheme.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Slider(
                  key: const ValueKey('profile-days-slider'),
                  value: _member.membershipDays.toDouble(),
                  min: 0,
                  max: _member.membershipTotalDays.toDouble(),
                  divisions: _member.membershipTotalDays,
                  onChanged: (v) {
                    final days = v.round();
                    _updateMember(
                      _member.copyWith(
                        membershipDays: days,
                        daysRemaining: (_member.membershipTotalDays - days)
                            .clamp(0, 365),
                      ),
                    );
                  },
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showFreezeDetails(context),
                        icon: const Icon(Icons.ac_unit_rounded, size: 17),
                        label: const Text('Freeze Preview'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => setState(
                          () => _mainTab = DashboardMainTab.dashboard,
                        ),
                        icon: const Icon(Icons.visibility_rounded, size: 17),
                        label: const Text('View Dashboard'),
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

  Widget _expandedWorkspace({required double railWidth}) => LayoutBuilder(
    builder: (context, contentBounds) {
      final contentHeight = contentBounds.maxHeight;
      if (_showcaseMode) {
        return SizedBox(
          height: contentHeight,
          child: _ShowcaseBannersWorkspace(
            compact: contentHeight < 290,
            palette: MemberPlanPalette.forPlan(_member.plan),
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
                    : const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: AttendancePanel(
                  key: ValueKey(
                    'detail-${_activeModule.name}-$_selectedSubmenu',
                  ),
                  module: _activeModule,
                  sectionIndex: _selectedSubmenu,
                  member: _member,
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
    final palette = MemberPlanPalette.forPlan(_member.plan);
    final items = DashboardNavigation.itemsFor(_activeModule);
    return LayoutBuilder(
      builder: (context, constraints) {
        final reduceMotion =
            MediaQuery.maybeOf(context)?.disableAnimations ?? false;
        final totalH = constraints.maxHeight;
        final compactRail = totalH < 300;
        final navH = (totalH - 12).clamp(120.0, 460.0);
        final itemHeight = navH / items.length;
        final tightRail = itemHeight < 36;
        final iconSize = tightRail
            ? (itemHeight * 0.34).clamp(10.0, 14.0)
            : (itemHeight * 0.36).clamp(17.0, 21.0);
        final labelSize = tightRail
            ? (itemHeight * 0.22).clamp(7.5, 9.0)
            : (itemHeight * 0.21).clamp(9.5, 11.5);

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
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 3),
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
                        onTap: () => _selectSubmenu(i),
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
                            borderRadius: BorderRadius.circular(11),
                            border: _selectedSubmenu == i
                                ? Border.all(
                                    color: const Color(0xFF94ECBA),
                                    width: 1.2,
                                  )
                                : null,
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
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
                                  if (!compactRail) const SizedBox(height: 1.5),
                                  Text(
                                    items[i].label,
                                    maxLines: 1,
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
          ),
        );
      },
    );
  }

  void _showNotificationsSheet(
    BuildContext context,
    MemberPlanPalette palette,
  ) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        key: const ValueKey('notifications-preview-sheet'),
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
                Icon(Icons.notifications_active_rounded, color: palette.accent),
                const SizedBox(width: 8),
                Text(
                  '${_member.updatesLabel} (${_member.updatesCount})',
                  style: const TextStyle(
                    color: MemberTheme.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Payment reminder: ${_member.paymentDue} due in ${_member.daysRemaining} days.',
              style: const TextStyle(color: MemberTheme.ink, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              '${_member.freezeTitle}: ${_member.freezeDateRange} (${_member.freezeDaysLeft}).',
              style: const TextStyle(color: MemberTheme.muted, fontSize: 12),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: palette.accent,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFreezeDetails(BuildContext context) {
    final palette = MemberPlanPalette.forPlan(_member.plan);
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
                    _member.freezeTitle,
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
    final palette = MemberPlanPalette.forPlan(_member.plan);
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
              _member.name,
              style: const TextStyle(
                color: MemberTheme.ink,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${_member.memberId} · ${_member.age} · ${_member.gender}',
              style: const TextStyle(color: MemberTheme.muted, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              '${_member.plan} · ${_member.status}',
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

  void _showMemberPassSheet(BuildContext context, MemberPlanPalette palette) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        key: const ValueKey('member-pass-sheet'),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: palette.panelEdge),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _member.passTagTitle.replaceAll('\n', ' '),
              style: const TextStyle(
                color: MemberTheme.ink,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${_member.name} · ${_member.memberId}',
              style: const TextStyle(color: MemberTheme.muted, fontSize: 12),
            ),
            const SizedBox(height: 12),
            const Icon(
              Icons.qr_code_2_rounded,
              size: 120,
              color: MemberTheme.ink,
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: 200,
              height: 30,
              child: CustomPaint(
                painter: _ScanBarcodePainter(color: MemberTheme.ink),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubTabHeader extends StatelessWidget {
  const _SubTabHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onBack,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD2E9DC)),
      ),
      child: Row(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onBack,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: accent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.arrow_back_rounded, color: accent, size: 18),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: MemberTheme.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: MemberTheme.muted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Icon(icon, color: accent, size: 20),
        ],
      ),
    );
  }
}

class _ScanBarcodePainter extends CustomPainter {
  const _ScanBarcodePainter({required this.color});
  final Color color;

  static const _bars = [
    2.0,
    1.0,
    3.0,
    1.0,
    1.5,
    2.5,
    1.0,
    2.0,
    1.0,
    3.0,
    1.2,
    2.0,
    1.0,
    2.5,
    1.5,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    final total = _bars.fold<double>(0, (a, b) => a + b) + (_bars.length - 1);
    final u = size.width / total;
    var x = 0.0;
    for (final b in _bars) {
      final w = b * u;
      canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), p);
      x += w + u;
    }
  }

  @override
  bool shouldRepaint(covariant _ScanBarcodePainter old) => old.color != color;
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
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Text(
                                'BAD GYM',
                                style: TextStyle(
                                  color: Color(0xFF0E1B30),
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              Text(
                                'INTELLIGENCE',
                                style: TextStyle(
                                  color: Color(0xFF17263D),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              SizedBox(height: 6),
                              Text(
                                'Track • Train • Pay • Transform',
                                style: TextStyle(
                                  color: Color(0xFF10243E),
                                  fontSize: 9.2,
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
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/material_pack/inbox/PulseVault/exclusive_offers_purple_banner_bg.png',
                      fit: BoxFit.fill,
                      filterQuality: FilterQuality.high,
                    ),
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${offer.brand} · ${offer.headline}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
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
                        child: IconButton(
                          onPressed: _nextOffer,
                          icon: const Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
