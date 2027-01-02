import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../app_edition.dart';
import '../services/fleet_sync_service.dart';
import '../data/sample_member.dart';
import '../data/dashboard_navigation.dart';
import '../data/dashboard_campaigns.dart';
import '../studio_editor/studio_controller.dart';
import '../theme/dashboard_glass_surface.dart';
import '../theme/member_theme.dart';
import 'dashboard_primitives.dart';
import 'module_dashboard_views.dart';
import 'sponsored_campaign.dart';
import 'ad_motion.dart';
import 'spring_motion.dart';

class AttendancePanel extends StatelessWidget {
  const AttendancePanel({
    required this.module,
    required this.sectionIndex,
    required this.member,
    this.onToggleShowcase,
    this.onSelectSection,
    this.onViewPlan,
    super.key,
  });

  final DashboardModule module;
  final int sectionIndex;
  final MemberSample member;
  final VoidCallback? onToggleShowcase;
  final ValueChanged<int>? onSelectSection;

  /// Opens the member pass sheet from the storefront's floating plan pill.
  final VoidCallback? onViewPlan;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final palette = MemberPlanTheme.of(context);
        const fullHeight = 370.0;
        // Keep the compact content canvas close to its intrinsic row budget.
        // A smaller scale-down threshold protects text size on short phones;
        // the dashboard header also reserves more height for this workspace.
        const compactHeight = 260.0;
        final availableHeight = constraints.maxHeight;
        if (availableHeight < compactHeight) {
          final scale = (availableHeight / compactHeight).clamp(0.01, 1.0);
          return FittedBox(
            key: const ValueKey('attendance-panel'),
            fit: BoxFit.scaleDown,
            alignment: Alignment.topCenter,
            child: SizedBox(
              // Compensate for FittedBox's uniform scale so the panel still
              // fills the rail's available content width on short screens.
              width: constraints.maxWidth / scale,
              height: compactHeight,
              child: _panel(
                context,
                compact: true,
                palette: palette,
                module: module,
                sectionIndex: sectionIndex,
                member: member,
              ),
            ),
          );
        }
        // The six-slot rail leaves a narrow detail surface on phones. Choose the
        // compact mini-stat composition from real panel width as well as height.
        final compact =
            availableHeight < fullHeight || constraints.maxWidth < 290;
        return SizedBox(
          key: const ValueKey('attendance-panel'),
          width: constraints.maxWidth,
          height: availableHeight,
          child: _panel(
            context,
            compact: compact,
            palette: palette,
            module: module,
            sectionIndex: sectionIndex,
            member: member,
          ),
        );
      },
    );
  }

  Widget _panel(
    BuildContext context, {
    bool compact = false,
    required MemberPlanPalette palette,
    required DashboardModule module,
    required int sectionIndex,
    required MemberSample member,
  }) {
    if (module != DashboardModule.attendance || sectionIndex != 0) {
      return _alternatePanel(
        context: context,
        module: module,
        sectionIndex: sectionIndex,
        compact: compact,
        palette: palette,
        member: member,
      );
    }
    final headerHeight = compact ? 20.0 : 28.0;
    final bannerHeight = compact ? 26.0 : 38.0;
    final chartHeight = compact ? 60.0 : 74.0;
    final ringSize = compact ? 54.0 : 68.0;
    final miniStatHeight = compact ? 21.0 : 28.0;
    final recoveryHeight = compact ? 25.0 : 33.0;
    final calendarTitleHeight = compact ? 27.0 : 34.0;
    final cellHeight = compact ? 16.5 : 24.0;
    final surface = DashboardSurfacePalette.resolve();
    final panelRadius = BorderRadius.circular(18);
    final offCellFill = surface.isDarkSurface
        ? Colors.white.withValues(alpha: 0.10)
        : const Color(0xFFE8ECF3);
    final offCellText = surface.isDarkSurface
        ? const Color(0xFFCBD5E1)
        : const Color(0xFF788195);
    final dayPresentFill = surface.isDarkSurface
        ? const Color(0xFF10B981).withValues(alpha: 0.24)
        : const Color(0xFFDFF5E9);
    final dayPresentInk = surface.isDarkSurface
        ? const Color(0xFF6EE7B7)
        : const Color(0xFF14804A);
    final dayAbsentFill = surface.isDarkSurface
        ? const Color(0xFFF43F5E).withValues(alpha: 0.24)
        : const Color(0xFFFBD9E7);
    final dayAbsentInk = surface.isDarkSurface
        ? const Color(0xFFFDA4AF)
        : const Color(0xFFC22A4A);
    final dayLateFill = surface.isDarkSurface
        ? const Color(0xFFF59E0B).withValues(alpha: 0.24)
        : const Color(0xFFFCEFD3);
    final dayLateInk = surface.isDarkSurface
        ? const Color(0xFFFCD34D)
        : const Color(0xFF9A6B12);

    return surface.wrapPanelFrost(
      borderRadius: panelRadius,
      Container(
        padding: EdgeInsets.fromLTRB(6, compact ? 4 : 6, 6, compact ? 3 : 5),
        decoration: BoxDecoration(
          gradient: surface.panelGradient(),
          borderRadius: panelRadius,
          border: Border.all(color: surface.borderColor, width: 1.1),
          boxShadow: MemberTheme.neuSoftShadows,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _header(
              context: context,
              compact: compact,
              height: headerHeight,
              palette: palette,
              surface: surface,
            ),
            _blinkitPartnerBanner(
              context: context,
              compact: compact,
              height: bannerHeight,
              palette: palette,
            ),
            SizedBox(
              height: chartHeight,
              child: Row(
                children: [
                  SizedBox(
                    width: compact ? 64 : 76,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: ringSize,
                          height: ringSize,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0, end: 1),
                            duration:
                                MediaQuery.maybeOf(
                                      context,
                                    )?.disableAnimations ==
                                    true
                                ? Duration.zero
                                : const Duration(milliseconds: 360),
                            curve: Curves.easeOutCubic,
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      member.attendance,
                                      style: TextStyle(
                                        color: surface.ink,
                                        fontSize: compact ? 16 : 19,
                                        height: 1,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    Text(
                                      '25/31',
                                      style: TextStyle(
                                        color: surface.muted,
                                        fontSize: compact ? 9.5 : 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            builder: (context, progress, child) => CustomPaint(
                              painter: _AttendanceRingPainter(
                                progress: progress,
                                trackColor: surface.hairline,
                              ),
                              child: child,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: compact ? 2 : 5),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        AttendanceLegend(
                          compact: compact,
                          color: const Color(0xFF10C84B),
                          label: 'Present',
                          count: '23',
                          percent: '74%',
                        ),
                        AttendanceLegend(
                          compact: compact,
                          color: const Color(0xFFE5243B),
                          label: 'Absent',
                          count: '2',
                          percent: '6%',
                        ),
                        AttendanceLegend(
                          compact: compact,
                          color: const Color(0xFF7F1EDB),
                          label: 'Holiday',
                          count: '4',
                          percent: '13%',
                        ),
                        AttendanceLegend(
                          compact: compact,
                          color: const Color(0xFFF6B018),
                          label: 'Late',
                          count: '2',
                          percent: '6%',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: miniStatHeight,
              child: Row(
                children: [
                  Expanded(
                    child: _CompactStatChip(
                      icon: Icons.local_fire_department_rounded,
                      iconColor: const Color(0xFFEE3B24),
                      value: '5d',
                      subtitle: 'Current Streak',
                      valueColor: surface.ink,
                      compact: compact,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: compact ? 16 : 22,
                    color: surface.hairline,
                  ),
                  Expanded(
                    child: _CompactStatChip(
                      icon: Icons.emoji_events_rounded,
                      iconColor: MemberTheme.purple,
                      value: '14d',
                      subtitle: 'Best Streak',
                      valueColor: surface.ink,
                      compact: compact,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: compact ? 16 : 22,
                    color: surface.hairline,
                  ),
                  Expanded(
                    child: _CompactStatChip(
                      icon: Icons.trending_up_rounded,
                      iconColor: const Color(0xFF4ADE80),
                      value: '+6%',
                      subtitle: 'vs Last Month',
                      valueColor: const Color(0xFF4ADE80),
                      compact: compact,
                    ),
                  ),
                ],
              ),
            ),
            _recoveryComboBanner(
              context: context,
              compact: compact,
              height: recoveryHeight,
              palette: palette,
            ),
            _calendarTitle(
              context: context,
              compact: compact,
              height: calendarTitleHeight,
              palette: palette,
              surface: surface,
            ),
            Row(
              children: [
                WeekdayLabel('Mon', compact: compact),
                WeekdayLabel('Tue', compact: compact),
                WeekdayLabel(
                  'Wed',
                  compact: compact,
                  textColor: surface.isDarkSurface
                      ? const Color(0xFF7DD3FC)
                      : const Color(0xFF2F6BD8),
                ),
                WeekdayLabel('Thu', compact: compact),
                WeekdayLabel('Fri', compact: compact),
                WeekdayLabel('Sat', compact: compact),
                WeekdayLabel('Sun', compact: compact),
              ],
            ),
            Row(
              children: [
                AttendanceDayCell(
                  '13',
                  color: dayPresentFill,
                  textColor: dayPresentInk,
                  height: cellHeight,
                  compact: compact,
                  key: const ValueKey('attendance-day-13'),
                ),
                AttendanceDayCell(
                  '14',
                  color: dayPresentFill,
                  textColor: dayPresentInk,
                  height: cellHeight,
                  compact: compact,
                ),
                AttendanceDayCell(
                  '15',
                  color: dayPresentFill,
                  textColor: dayPresentInk,
                  height: cellHeight,
                  compact: compact,
                ),
                AttendanceDayCell(
                  '16',
                  color: dayPresentFill,
                  textColor: dayPresentInk,
                  selected: true,
                  selectedColor: const Color(0xFF00C853),
                  height: cellHeight,
                  compact: compact,
                ),
                AttendanceDayCell(
                  '17',
                  color: dayAbsentFill,
                  textColor: dayAbsentInk,
                  height: cellHeight,
                  compact: compact,
                ),
                AttendanceDayCell(
                  '18',
                  color: offCellFill,
                  textColor: offCellText,
                  off: true,
                  height: cellHeight,
                  compact: compact,
                ),
                AttendanceDayCell(
                  '19',
                  color: dayPresentFill,
                  textColor: dayPresentInk,
                  height: cellHeight,
                  compact: compact,
                ),
              ],
            ),
            Row(
              children: [
                AttendanceDayCell(
                  '20',
                  color: dayPresentFill,
                  textColor: dayPresentInk,
                  height: cellHeight,
                  compact: compact,
                ),
                AttendanceDayCell(
                  '21',
                  color: dayLateFill,
                  textColor: dayLateInk,
                  height: cellHeight,
                  compact: compact,
                ),
                AttendanceDayCell(
                  '22',
                  color: dayPresentFill,
                  textColor: dayPresentInk,
                  height: cellHeight,
                  compact: compact,
                ),
                AttendanceDayCell(
                  '23',
                  color: dayAbsentFill,
                  textColor: dayAbsentInk,
                  height: cellHeight,
                  compact: compact,
                ),
                AttendanceDayCell(
                  '24',
                  color: dayPresentFill,
                  textColor: dayPresentInk,
                  height: cellHeight,
                  compact: compact,
                ),
                AttendanceDayCell(
                  '25',
                  color: offCellFill,
                  textColor: offCellText,
                  off: true,
                  height: cellHeight,
                  compact: compact,
                ),
                AttendanceDayCell('', height: cellHeight, compact: compact),
              ],
            ),
            Text(
              'Sample data • API connection required for live records',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: surface.muted,
                fontSize: compact ? 7.2 : 8.2,
                height: 1,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _blinkitPartnerBanner({
    required BuildContext context,
    required bool compact,
    required double height,
    required MemberPlanPalette palette,
  }) {
    return _SwipeablePromoBanner(
      key: ValueKey('campaign-banner-${DashboardCampaigns.berryCampaign.id}'),
      height: height,
      compact: compact,
      palette: palette,
      campaigns: const [
        DashboardCampaigns.blinkitAttendancePerk,
        DashboardCampaigns.berryCampaign,
        DashboardCampaigns.hydration7up,
        DashboardCampaigns.exclusiveMuscleblazeOffer,
        DashboardCampaigns.gymSquad,
        DashboardCampaigns.proteinYogurt,
      ],
    );
  }

  Widget _recoveryComboBanner({
    required BuildContext context,
    required bool compact,
    required double height,
    required MemberPlanPalette palette,
  }) {
    return _SwipeablePromoBanner(
      key: ValueKey('campaign-banner-${DashboardCampaigns.wheyRecovery.id}'),
      height: height,
      compact: compact,
      palette: palette,
      campaigns: const [
        DashboardCampaigns.wheyRecovery,
        DashboardCampaigns.beautyGrooming,
        DashboardCampaigns.gymIntelligenceShowcase,
        DashboardCampaigns.litchiDrink,
        DashboardCampaigns.proteinYogurt,
        DashboardCampaigns.iceCreamTreat,
      ],
    );
  }

  Widget _alternatePanel({
    required BuildContext context,
    required DashboardModule module,
    required int sectionIndex,
    required bool compact,
    required MemberPlanPalette palette,
    required MemberSample member,
  }) {
    final items = DashboardNavigation.itemsFor(module);
    final safeIndex = sectionIndex.clamp(0, items.length - 1).toInt();
    final item = items[safeIndex];

    final dbg = LayoutDebugController.instance;
    final theme = dbg.effectiveDesignTheme;
    final isFrosted = theme.isGlassSurface;
    final isDarkGlass = theme.isDarkPassCard && isFrosted;
    final cardAlpha = isFrosted
        ? (0.16 + dbg.panelOpacity * 0.68).clamp(0.14, 0.86)
        : 0.94;
    final cardGradient = isFrosted
        ? LinearGradient(
            colors: [
              Color(theme.cardSurfaceTop).withValues(alpha: cardAlpha),
              Color(
                theme.cardSurfaceBottom,
              ).withValues(alpha: (cardAlpha * 0.84).clamp(0.12, 0.84)),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
        : isDarkGlass
        ? LinearGradient(
            colors: [
              Color(theme.cardSurfaceTop).withValues(alpha: 0.78),
              Color(theme.cardSurfaceBottom).withValues(alpha: 0.72),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
        : const LinearGradient(
            colors: [Color(0xFFFFF9F0), Color(0xFFFFFFFF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );
    final headingColor = (isFrosted && theme.isDarkPassCard) || isDarkGlass
        ? const Color(0xFFF8FAFC)
        : MemberTheme.ink;
    final panelRadius = BorderRadius.circular(18);

    final panelCard = Container(
      key: ValueKey('member-detail-${module.name}-$sectionIndex'),
      padding: EdgeInsets.fromLTRB(8.5, compact ? 5 : 7, 8.5, compact ? 5 : 7),
      decoration: BoxDecoration(
        gradient: cardGradient,
        borderRadius: panelRadius,
        border: Border.all(
          color: (isFrosted || isDarkGlass)
              ? Color(theme.cardBorder).withValues(alpha: 0.65)
              : const Color(0xFFE9D7FF),
          width: 1.4,
        ),
        boxShadow: MemberTheme.neuSoftShadows,
      ),
      child: Column(
        children: [
          SizedBox(
            height: compact ? 25 : 30,
            child: Row(
              children: [
                Container(
                  width: compact ? 24 : 28,
                  height: compact ? 24 : 28,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF19B658), Color(0xFF077D36)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withOpacity(0.18),
                      width: 1.0,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x24077D36),
                        blurRadius: 3,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Icon(
                    item.icon,
                    color: Colors.white,
                    size: compact ? 13.5 : 15.5,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: headingColor,
                      fontSize: compact ? 13.8 : 16.0,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.25,
                    ),
                  ),
                ),
                if (onToggleShowcase != null) ...[
                  InkWell(
                    key: const ValueKey('details-workspace-toggle'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: onToggleShowcase,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF15C084), Color(0xFF07754E)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withOpacity(0.18),
                          width: 1,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33053B24),
                            blurRadius: 8,
                            offset: Offset(2, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.keyboard_arrow_up_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                  ),
                ] else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFE8F6EA), Color(0xFFF7FBF7)],
                      ),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: palette.accent.withOpacity(0.32),
                      ),
                    ),
                    child: Text(
                      'Demo',
                      style: TextStyle(
                        color: palette.accent,
                        fontSize: compact ? 10.2 : 11.4,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: compact ? 4 : 6),
          Expanded(
            child: AnimatedSwitcher(
              duration: MediaQuery.maybeOf(context)?.disableAnimations == true
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.015, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: KeyedSubtree(
                key: ValueKey('${module.name}-$sectionIndex'),
                child: _sectionContent(
                  module: module,
                  sectionIndex: sectionIndex,
                  compact: compact,
                  palette: palette,
                  member: member,
                  onViewPlan: onViewPlan,
                ),
              ),
            ),
          ),
          if (!LayoutDebugController.instance.uiAuraPearlMode ||
              LayoutDebugController.instance.enabled) ...[
            SizedBox(height: compact ? 2 : 4),
            Padding(
              padding: EdgeInsets.only(right: kIsUserEdition ? 12 : 172),
              child: AnimatedBuilder(
                animation: FleetSyncService.instance,
                builder: (context, _) {
                  final fleet = FleetSyncService.instance;
                  final connected =
                      !FleetSyncService.isFlutterTestEnv &&
                      (fleet.sseConnected || fleet.receiveCount > 0);
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: connected || kIsUserEdition
                              ? const Color(0xFF00B96B)
                              : const Color(0xFFF59E0B),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          !FleetSyncService.isFlutterTestEnv &&
                                  fleet.sseConnected
                              ? 'Live member data • #${fleet.channelId}'
                              : !FleetSyncService.isFlutterTestEnv &&
                                    fleet.receiveCount > 0
                              ? 'Live member data • Synced (${fleet.receiveCount})'
                              : kIsUserEdition
                              ? 'Live member data • Verified pass'
                              : 'Live member data • Live sync not connected',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color:
                                (isFrosted && theme.isDarkPassCard) ||
                                    isDarkGlass
                                ? const Color(0xFFCBD5E1)
                                : const Color(0xFF655C76),
                            fontSize: compact ? 10.0 : 11.0,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
    if (!isFrosted) return panelCard;
    return ClipRRect(
      borderRadius: panelRadius,
      clipBehavior: Clip.antiAlias,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: 5.0 + dbg.panelOpacity * 15.0,
          sigmaY: 5.0 + dbg.panelOpacity * 15.0,
        ),
        child: panelCard,
      ),
    );
  }

  Widget _sectionContent({
    required DashboardModule module,
    required int sectionIndex,
    required bool compact,
    required MemberPlanPalette palette,
    required MemberSample member,
    VoidCallback? onViewPlan,
  }) => ModuleDashboardView(
    module: module,
    sectionIndex: sectionIndex,
    compact: compact,
    palette: palette,
    member: member,
    onSelectSection: onSelectSection,
    onViewPlan: onViewPlan,
  );
  Widget _header({
    required BuildContext context,
    required bool compact,
    required double height,
    required MemberPlanPalette palette,
    required DashboardSurfacePalette surface,
  }) {
    return SizedBox(
      height: height,
      child: Row(
        children: [
          Icon(
            Icons.bar_chart_rounded,
            color: surface.isDarkSurface
                ? const Color(0xFF4ADE80)
                : const Color(0xFF14804A),
            size: compact ? 17 : 20,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              'Attendance Analytics',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: surface.ink,
                fontSize: compact ? 12 : 13.5,
                height: 1,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Notifications are a demo preview.'),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Icon(
                Icons.notifications_rounded,
                color: surface.ink,
                size: compact ? 15 : 17,
              ),
            ),
          ),
          const SizedBox(width: 4),
          if (onToggleShowcase != null) ...[
            InkWell(
              key: const ValueKey('showcase-mode-toggle'),
              borderRadius: BorderRadius.circular(10),
              onTap: onToggleShowcase,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5.5,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF14A852), Color(0xFF077333)],
                  ),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  'Offers',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: compact ? 7.8 : 8.8,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Sample data • API connection required for live records.',
                ),
              ),
            ),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 6 : 8,
                vertical: compact ? 2 : 3,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFFBD9E7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFFF3B55).withOpacity(0.45),
                  width: 1.0,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: compact ? 5 : 6,
                    height: compact ? 5 : 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE53446),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    'LIVE',
                    style: TextStyle(
                      color: const Color(0xFFFF6B6B),
                      fontSize: compact ? 7.5 : 8.5,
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
    );
  }

  Widget _calendarTitle({
    required BuildContext context,
    required bool compact,
    required double height,
    required MemberPlanPalette palette,
    required DashboardSurfacePalette surface,
  }) {
    return SizedBox(
      height: height,
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'October attendance',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: surface.ink,
                    fontSize: compact ? 11.5 : 13.5,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  '23 present  •  2 late  •  2 absent  •  4 holiday',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: surface.muted,
                    fontSize: compact ? 7.6 : 8.5,
                    height: 1.05,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            key: const ValueKey('campaign-banner-training-gear'),
            borderRadius: BorderRadius.circular(16),
            onTap: () => CampaignPreviewSheet.show(
              context,
              DashboardCampaigns.trainingGear,
              accent: palette.accent,
            ),
            child: Container(
              height: height - 2,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                gradient: surface.isDarkSurface
                    ? LinearGradient(
                        colors: [
                          const Color(0xFF065F46).withValues(alpha: 0.72),
                          const Color(0xFF047857).withValues(alpha: 0.56),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : const LinearGradient(
                        colors: [Color(0xFFEAFBF0), Color(0xFFCFF4DD)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: surface.isDarkSurface
                      ? const Color(0xFF34D399)
                      : const Color(0xFF7AD999),
                  width: 0.9,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.fitness_center_rounded,
                    color: surface.isDarkSurface
                        ? const Color(0xFF6EE7B7)
                        : const Color(0xFF0F7A3D),
                    size: compact ? 14 : 17,
                  ),
                  const SizedBox(width: 5),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Train More',
                        maxLines: 1,
                        style: TextStyle(
                          color: surface.isDarkSurface
                              ? Colors.white
                              : const Color(0xFF0B5E30),
                          fontSize: compact ? 8.2 : 9.2,
                          height: 1,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Get 15% OFF',
                        maxLines: 1,
                        style: TextStyle(
                          color: surface.isDarkSurface
                              ? const Color(0xFFFDE047)
                              : const Color(0xFFB45309),
                          fontSize: compact ? 7.2 : 8.0,
                          height: 1.05,
                          fontWeight: FontWeight.w800,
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
    );
  }
}

class _CompactStatChip extends StatelessWidget {
  const _CompactStatChip({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.subtitle,
    required this.valueColor,
    required this.compact,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String subtitle;
  final Color valueColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final surface = DashboardSurfacePalette.resolve();
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: iconColor, size: compact ? 11 : 13),
              const SizedBox(width: 2),
              Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  color: valueColor,
                  fontSize: compact ? 10 : 11.5,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 1),
          Text(
            subtitle,
            maxLines: 1,
            style: TextStyle(
              color: surface.muted,
              fontSize: compact ? 6.8 : 7.8,
              height: 1,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _AmazonSmilePainter extends CustomPainter {
  const _AmazonSmilePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFF9900)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(1, 1)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height + 1.5,
        size.width - 2,
        1.5,
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _AmazonSmilePainter oldDelegate) => false;
}

class _AttendanceRingPainter extends CustomPainter {
  const _AttendanceRingPainter({
    this.progress = 1,
    this.trackColor = const Color(0xFFE1E5ED),
  });

  final double progress;
  final Color trackColor;

  static const _segments = <(double, Color)>[
    (23, Color(0xFF13CA69)),
    (2, Color(0xFFE52B52)),
    (4, Color(0xFF8A35D5)),
    (2, Color(0xFFFFB21C)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width < 64 ? 8.0 : 9.5;
    final rect =
        Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, track);

    var start = -math.pi / 2;
    const gap = 0.035;
    for (final segment in _segments) {
      final sweep = math.pi * 2 * segment.$1 / 31;
      final visibleSweep = sweep * progress.clamp(0.0, 1.0);
      final visibleGap = gap * progress.clamp(0.0, 1.0);
      final paint = Paint()
        ..color = segment.$2
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        rect,
        start + visibleGap / 2,
        math.max(0.0, visibleSweep - visibleGap),
        false,
        paint,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _AttendanceRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _SwipeablePromoBanner extends StatefulWidget {
  const _SwipeablePromoBanner({
    required this.height,
    required this.compact,
    required this.palette,
    required this.campaigns,
    super.key,
  });

  final double height;
  final bool compact;
  final MemberPlanPalette palette;
  final List<DashboardCampaign> campaigns;

  @override
  State<_SwipeablePromoBanner> createState() => _SwipeablePromoBannerState();
}

class _SwipeablePromoBannerState extends State<_SwipeablePromoBanner> {
  int _index = 0;

  void _cycle(int delta) {
    setState(() {
      _index = (_index + delta) % widget.campaigns.length;
      if (_index < 0) _index += widget.campaigns.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final campaign = widget.campaigns[_index];
    return SizedBox(
      height: widget.height,
      child: GestureDetector(
        onHorizontalDragEnd: (details) {
          final vx = details.primaryVelocity ?? 0;
          if (vx < -120) _cycle(1);
          if (vx > 120) _cycle(-1);
        },
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: () => CampaignPreviewSheet.show(
              context,
              campaign,
              accent: widget.palette.accent,
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: KeyedSubtree(
                key: ValueKey(campaign.id),
                child: _styledPartnerCard(campaign),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _styledPartnerCard(DashboardCampaign campaign) {
    final isAmazon = campaign.id == DashboardCampaigns.berryCampaign.id;
    final badgeSize = (widget.height - 4).clamp(20.0, 42.0);
    final surface = DashboardSurfacePalette.resolve();
    return Container(
      padding: const EdgeInsets.only(right: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            campaign.surface,
            campaign.accent,
            campaign.surface.withOpacity(surface.isDarkSurface ? 0.42 : 0.55),
            surface.isDarkSurface
                ? Colors.white.withValues(alpha: 0.12)
                : campaign.surface.withOpacity(0.11),
          ],
          stops: const [0.0, 0.28, 0.37, 1.0],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: surface.isDarkSurface
              ? campaign.accent.withValues(alpha: 0.55)
              : campaign.surface.withOpacity(0.38),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: campaign.surface.withOpacity(0.14),
            blurRadius: 4,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Container(
            width: widget.compact ? 56 : 68,
            height: widget.height,
            padding: const EdgeInsets.only(left: 6, right: 4),
            alignment: Alignment.center,
            child: campaign.badgeAsset != null
                ? Container(
                    key: ValueKey('campaign-brand-badge-${campaign.id}'),
                    width: badgeSize,
                    height: badgeSize,
                    padding: const EdgeInsets.all(1.5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(7),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x26000000),
                          blurRadius: 2,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Image.asset(
                      campaign.badgeAsset!,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  )
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: isAmazon
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'amazon',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: widget.compact ? 9.5 : 11,
                                  height: 1,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 1),
                              CustomPaint(
                                size: Size(widget.compact ? 26 : 32, 4),
                                painter: const _AmazonSmilePainter(),
                              ),
                            ],
                          )
                        : Text(
                            campaign.brand,
                            maxLines: 1,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: widget.compact ? 8.8 : 10,
                              height: 1,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                  ),
          ),
          const SizedBox(width: 2),
          SizedBox(
            width: widget.compact ? 38 : 48,
            height: widget.height - 2,
            child: GroundShadowWrapper(
              shadowColor: campaign.surface,
              intensity: 0.20,
              child: ArtworkEntrance(
                motion: 1,
                child: Image.asset(
                  campaign.thumbAsset ?? campaign.asset,
                  width: widget.compact ? 38 : 48,
                  height: widget.height - 4,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  campaign.headline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: surface.ink,
                    fontSize: widget.compact ? 9.5 : 10.6,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  campaign.offer,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: surface.isDarkSurface
                        ? Color.lerp(campaign.accent, Colors.white, 0.45)!
                        : campaign.accent,
                    fontSize: widget.compact ? 8.5 : 9.4,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _cycle(1),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: surface.isDarkSurface
                          ? Colors.white.withValues(alpha: 0.14)
                          : campaign.surface.withOpacity(0.14),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: surface.isDarkSurface
                            ? Colors.white.withValues(alpha: 0.28)
                            : campaign.surface.withOpacity(0.28),
                        width: 0.8,
                      ),
                    ),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: surface.ink,
                      size: widget.compact ? 13 : 16,
                    ),
                  ),
                ),
                if (widget.campaigns.length > 1) ...[
                  const SizedBox(height: 1.5),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < widget.campaigns.length; i++)
                        Container(
                          width: i == _index ? 7 : 3,
                          height: 2.5,
                          margin: const EdgeInsets.symmetric(horizontal: 0.8),
                          decoration: BoxDecoration(
                            color: i == _index
                                ? campaign.accent
                                : campaign.surface.withOpacity(0.32),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
