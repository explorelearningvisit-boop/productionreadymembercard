import 'package:flutter/material.dart';

import '../data/dashboard_campaigns.dart';
import '../data/sample_member.dart';
import '../theme/member_theme.dart';
import 'spring_motion.dart';

enum DashboardMainTab { dashboard, workout, scan, progress, profile }

/// Double-bevel champagne-gold metallic outer container with overlapping
/// top-right Updates pill (without top-center MEMBER PASS label).
class GoldMemberPassFrame extends StatelessWidget {
  const GoldMemberPassFrame({
    required this.updatesCount,
    required this.updatesLabel,
    required this.onTapUpdates,
    required this.child,
    this.compact = false,
    super.key,
  });

  final int updatesCount;
  final String updatesLabel;
  final VoidCallback onTapUpdates;
  final Widget child;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final topOverlapClearance = compact ? 9.0 : 12.0;
    return Padding(
      padding: EdgeInsets.only(top: topOverlapClearance),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            key: const ValueKey('gold-member-pass-frame'),
            padding: const EdgeInsets.all(2.4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFFFF4AE),
                  Color(0xFFF3BF2A),
                  Color(0xFFD5920A),
                  Color(0xFFFFE472),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(23),
              border: Border.all(color: const Color(0xFFFFF9D6), width: 1.0),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x280C763E),
                  blurRadius: 12,
                  spreadRadius: 0.4,
                  offset: Offset(0, 4),
                ),
                BoxShadow(
                  color: Color(0x55E5B122),
                  blurRadius: 6,
                  offset: Offset(0, 1.5),
                ),
              ],
            ),
            child: Container(
              padding: EdgeInsets.fromLTRB(
                compact ? 6 : 8,
                compact ? 7 : 9,
                compact ? 6 : 8,
                compact ? 6 : 8,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFFBFDF9),
                    Color(0xFFF7FBF4),
                    Color(0xFFECF8F1),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(20.5),
                border: Border.all(color: const Color(0xFFFFFFFF), width: 1.4),
              ),
              child: child,
            ),
          ),
          Positioned(
            top: -(compact ? 9.5 : 11.5),
            right: compact ? 8 : 12,
            child: _UpdatesBadgePill(
              count: updatesCount,
              label: updatesLabel,
              compact: compact,
              onTap: onTapUpdates,
            ),
          ),
        ],
      ),
    );
  }
}

class _UpdatesBadgePill extends StatelessWidget {
  const _UpdatesBadgePill({
    required this.count,
    required this.label,
    required this.compact,
    required this.onTap,
  });

  final int count;
  final String label;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label: $count unread notifications',
      child: SpringTapCard(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            key: const ValueKey('dashboard-notifications-button'),
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 8 : 10,
                vertical: compact ? 3 : 4.5,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFFFFF), Color(0xFFEEF7F2)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE6C86E), width: 1.1),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x280D2B1B),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(
                        Icons.notifications_none_rounded,
                        color: MemberTheme.ink,
                        size: compact ? 15 : 17,
                      ),
                      if (count > 0)
                        Positioned(
                          right: -4,
                          top: -4,
                          child: Container(
                            constraints: BoxConstraints(
                              minWidth: compact ? 13 : 15,
                              minHeight: compact ? 13 : 15,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2.5,
                            ),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEB1C34),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 1.0,
                              ),
                            ),
                            child: Text(
                              '$count',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: compact ? 7.2 : 8.2,
                                height: 1,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(width: compact ? 5 : 6),
                  Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: MemberTheme.ink,
                      fontSize: compact ? 9.8 : 11.2,
                      height: 1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Top split Check-out / Freeze strip rendered over the clean glossy shell
/// with dynamic native ECG line, icons, pills, and editable labels.
class SplitActivityFreezeStrip extends StatelessWidget {
  const SplitActivityFreezeStrip({
    required this.activityTitle,
    required this.activityTime,
    required this.streakText,
    required this.freezeTitle,
    required this.freezeSubtitle,
    required this.freezeDateRange,
    required this.freezeDaysLeft,
    required this.onTapActivity,
    required this.onTapFreeze,
    this.isCheckOut = true,
    this.isUrgentAlert = false,
    this.compact = false,
    super.key,
  });

  final String activityTitle;
  final String activityTime;
  final String streakText;
  final String freezeTitle;
  final String freezeSubtitle;
  final String freezeDateRange;
  final String freezeDaysLeft;
  final VoidCallback onTapActivity;
  final VoidCallback onTapFreeze;
  final bool isCheckOut;
  final bool isUrgentAlert;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final circleSize = (h * 0.56).clamp(28.0, 42.0);
        return Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.asset(
                'assets/material_pack/inbox/PulseVault/emerald_split_activity_shell.png',
                fit: BoxFit.fill,
                filterQuality: FilterQuality.high,
              ),
            ),
            // Glowing ECG waveform along bottom of left emerald wing
            Positioned(
              left: w * 0.14,
              bottom: h * 0.08,
              width: w * 0.28,
              height: h * 0.30,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _EcgGlowPainter(
                    glowColor: isUrgentAlert
                        ? const Color(0xFFFF6E6E)
                        : const Color(0xFF42FF82),
                  ),
                ),
              ),
            ),
            // Left interactive Check-in / Check-out side
            Positioned(
              left: 0,
              top: 0,
              width: w * 0.485,
              height: h,
              child: SpringTapCard(
                onTap: onTapActivity,
                borderRadius: BorderRadius.circular(18),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    key: const ValueKey('intelligence-event-card'),
                    borderRadius: BorderRadius.circular(18),
                    onTap: onTapActivity,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        compact ? 7 : 9,
                        compact ? 4 : 5,
                        compact ? 10 : 14,
                        compact ? 4 : 5,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: circleSize,
                            height: circleSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0x2200FF66),
                              border: Border.all(
                                color: isUrgentAlert
                                    ? const Color(0xFFFF8888)
                                    : const Color(0xFF72FF9C),
                                width: 1.8,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      (isUrgentAlert
                                              ? const Color(0xFFFF4D4D)
                                              : const Color(0xFF1EFF6C))
                                          .withOpacity(0.55),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: Icon(
                              isUrgentAlert
                                  ? Icons.health_and_safety_rounded
                                  : isCheckOut
                                  ? Icons.logout_rounded
                                  : Icons.directions_run_rounded,
                              color: Colors.white,
                              size: circleSize * 0.56,
                            ),
                          ),
                          SizedBox(width: compact ? 5 : 7),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          activityTitle,
                                          maxLines: 1,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: compact ? 12.0 : 13.8,
                                            height: 1.0,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: -0.2,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 3),
                                    Container(
                                      width: compact ? 15 : 18,
                                      height: compact ? 15 : 18,
                                      decoration: BoxDecoration(
                                        color: isUrgentAlert
                                            ? const Color(0xFFEF4444)
                                            : isCheckOut
                                            ? const Color(0xFF16A34A)
                                            : const Color(0xFF22E054),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 1.2,
                                        ),
                                      ),
                                      child: Icon(
                                        isUrgentAlert
                                            ? Icons.priority_high_rounded
                                            : isCheckOut
                                            ? Icons.north_east_rounded
                                            : Icons.check_rounded,
                                        color: Colors.white,
                                        size: compact ? 10 : 12,
                                      ),
                                    ),
                                  ],
                                ),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    activityTime,
                                    maxLines: 1,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.94),
                                      fontSize: compact ? 7.6 : 8.6,
                                      height: 1.15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                SizedBox(height: compact ? 2 : 3),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: compact ? 5 : 6.5,
                                      vertical: compact ? 1.2 : 1.8,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFFFFF8D0),
                                          Color(0xFFFFEA8A),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.8),
                                        width: 0.7,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.local_fire_department_rounded,
                                          color: const Color(0xFFEA580C),
                                          size: compact ? 9.5 : 11,
                                        ),
                                        const SizedBox(width: 2.5),
                                        Text(
                                          streakText,
                                          maxLines: 1,
                                          style: TextStyle(
                                            color: const Color(0xFF231600),
                                            fontSize: compact ? 7.2 : 8.2,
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
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Right interactive Freeze / Context side
            Positioned(
              left: w * 0.475,
              top: 0,
              right: 0,
              height: h,
              child: SpringTapCard(
                onTap: onTapFreeze,
                borderRadius: BorderRadius.circular(18),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    key: const ValueKey('intelligence-context-card'),
                    borderRadius: BorderRadius.circular(18),
                    onTap: onTapFreeze,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        compact ? 11 : 14,
                        compact ? 4 : 5,
                        compact ? 7 : 9,
                        compact ? 4 : 5,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 6,
                            child: Row(
                              children: [
                                Icon(
                                  isUrgentAlert
                                      ? Icons.warning_amber_rounded
                                      : Icons.ac_unit_rounded,
                                  color: isUrgentAlert
                                      ? const Color(0xFFDC2626)
                                      : const Color(0xFF0A66EA),
                                  size: compact ? 20 : 24,
                                ),
                                SizedBox(width: compact ? 4 : 6),
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          freezeTitle,
                                          maxLines: 1,
                                          style: TextStyle(
                                            color: const Color(0xFF063D24),
                                            fontSize: compact ? 10.8 : 12.2,
                                            height: 1.0,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: -0.2,
                                          ),
                                        ),
                                        Text(
                                          freezeSubtitle,
                                          maxLines: 1,
                                          style: TextStyle(
                                            color: const Color(0xFF1F2B47),
                                            fontSize: compact ? 7.0 : 8.0,
                                            height: 1.15,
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
                          Expanded(
                            flex: 4,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.calendar_today_rounded,
                                  color: MemberTheme.ink,
                                  size: compact ? 9 : 10.5,
                                ),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      freezeDateRange,
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: MemberTheme.ink,
                                        fontSize: compact ? 7.2 : 8.2,
                                        height: 1,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 3),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: compact ? 5 : 6.5,
                                    vertical: compact ? 2 : 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF8C25FC),
                                        Color(0xFF5E0ACC),
                                      ],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x284D06AA),
                                        blurRadius: 3,
                                        offset: Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      freezeDaysLeft,
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: compact ? 6.8 : 7.8,
                                        height: 1,
                                        fontWeight: FontWeight.w900,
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
  }
}

class _EcgGlowPainter extends CustomPainter {
  const _EcgGlowPainter({required this.glowColor});

  final Color glowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final mid = h * 0.72;
    final path = Path()
      ..moveTo(0, mid)
      ..lineTo(w * 0.25, mid)
      ..lineTo(w * 0.34, h * 0.50)
      ..lineTo(w * 0.42, h * 0.88)
      ..lineTo(w * 0.54, h * 0.14)
      ..lineTo(w * 0.65, h * 0.92)
      ..lineTo(w * 0.75, h * 0.46)
      ..lineTo(w * 0.84, mid)
      ..lineTo(w, mid);

    final glowPaint = Paint()
      ..color = glowColor.withOpacity(0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
    canvas.drawPath(path, glowPaint);

    final corePaint = Paint()
      ..color = const Color(0xFFE8FFF0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, corePaint);
  }

  @override
  bool shouldRepaint(covariant _EcgGlowPainter oldDelegate) =>
      oldDelegate.glowColor != glowColor;
}

/// Member portrait (with subtle 3D top pop-out), metadata, dynamic plan/status
/// pills, and tilted hanging metallic pass tag with vector barcode.
class MemberIdentityCard extends StatelessWidget {
  const MemberIdentityCard({
    required this.member,
    required this.palette,
    required this.onTapProfile,
    required this.onTapPassTag,
    this.compact = false,
    super.key,
  });

  final MemberSample member;
  final MemberPlanPalette palette;
  final VoidCallback onTapProfile;
  final VoidCallback onTapPassTag;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final portraitSize = compact ? 70.0 : 82.0;
    final isActive = member.isActive;
    final statusGradient = isActive
        ? const [Color(0xFF1CC660), Color(0xFF067B33)]
        : const [Color(0xFFF04452), Color(0xFFB81424)];
    final statusIcon = isActive ? Icons.check_rounded : Icons.close_rounded;

    return Row(
      key: const ValueKey('member-profile-button'),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: SpringTapCard(
            onTap: onTapProfile,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: onTapProfile,
              borderRadius: BorderRadius.circular(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: portraitSize,
                    height: portraitSize,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x3812A852),
                                  blurRadius: 8,
                                  offset: Offset(0, 2.5),
                                ),
                              ],
                            ),
                            child: Image.asset(
                              'assets/material_pack/inbox/PulseVault/portrait_gold_sunburst_frame.png',
                              key: const ValueKey(
                                'member-gold-photo-backplate',
                              ),
                              fit: BoxFit.fill,
                              filterQuality: FilterQuality.high,
                            ),
                          ),
                        ),
                        // Hero portrait clipped cleanly at bottom rim while letting hair peek slightly above
                        Positioned(
                          left: 3,
                          right: 3,
                          bottom: 3,
                          top: -5,
                          child: ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(13),
                            ),
                            child: Image.asset(
                              'assets/material_pack/inbox/PulseVault/ashwani_hero_cutout.png',
                              fit: BoxFit.contain,
                              alignment: Alignment.bottomCenter,
                              filterQuality: FilterQuality.high,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: compact ? 7 : 9),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              member.name,
                              maxLines: 1,
                              style: TextStyle(
                                color: MemberTheme.ink,
                                fontSize: compact ? 15.0 : 17.5,
                                height: 1.04,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.35,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: compact ? 1.5 : 2.5),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.badge_outlined,
                                size: compact ? 10 : 11.5,
                                color: const Color(0xFF1F293D),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                member.memberId,
                                maxLines: 1,
                                style: TextStyle(
                                  color: const Color(0xFF1E293B),
                                  fontSize: compact ? 9.5 : 10.8,
                                  height: 1,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: compact ? 2 : 3),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.person_rounded,
                                size: compact ? 10.5 : 12,
                                color: const Color(0xFF1F293D),
                              ),
                              const SizedBox(width: 3),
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
                              const SizedBox(width: 7),
                              Container(
                                width: 1,
                                height: 11,
                                color: const Color(0xFFB9C6BE),
                              ),
                              const SizedBox(width: 7),
                              Icon(
                                Icons.male_rounded,
                                size: compact ? 10.5 : 12,
                                color: const Color(0xFF1F293D),
                              ),
                              const SizedBox(width: 2.5),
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
                        SizedBox(height: compact ? 3.5 : 5),
                        Row(
                          children: [
                            Expanded(
                              flex: 11,
                              child: _DynamicPill(
                                key: const ValueKey('member-plan-pill'),
                                label: member.plan,
                                gradient: palette.planBadgeGradient,
                                textColor: palette.planBadgeText,
                                isCrown: true,
                                compact: compact,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              flex: 9,
                              child: _DynamicPill(
                                key: const ValueKey('member-status-pill'),
                                label: member.status,
                                gradient: statusGradient,
                                textColor: Colors.white,
                                icon: statusIcon,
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
        ),
        SizedBox(width: compact ? 4 : 6),
        HangingPassTag(
          title: member.passTagTitle,
          palette: palette,
          compact: compact,
          onTap: onTapPassTag,
        ),
      ],
    );
  }
}

class _DynamicPill extends StatelessWidget {
  const _DynamicPill({
    required this.label,
    required this.gradient,
    required this.textColor,
    this.isCrown = false,
    this.icon,
    this.compact = false,
    super.key,
  });

  final String label;
  final List<Color> gradient;
  final Color textColor;
  final bool isCrown;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: compact ? 22 : 25,
      padding: EdgeInsets.symmetric(horizontal: compact ? 5 : 7),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradient,
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.85), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: gradient.last.withOpacity(0.32),
            blurRadius: 4,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isCrown) ...[
                CustomPaint(
                  size: Size(compact ? 11 : 13, compact ? 9 : 10.5),
                  painter: _VectorCrownPainter(color: textColor),
                ),
                const SizedBox(width: 4),
              ] else if (icon != null) ...[
                Icon(icon, color: textColor, size: compact ? 11.5 : 13),
                const SizedBox(width: 3),
              ],
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: textColor,
                  fontSize: compact ? 9.8 : 11.2,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hanging metallic pass keychain tag on the right side of MemberIdentityCard.
/// Dynamically matches the active plan palette (Silver/Gold/Spark/Diamond)
/// and displays editable label + crisp vector barcode.
class HangingPassTag extends StatelessWidget {
  const HangingPassTag({
    required this.title,
    required this.palette,
    required this.onTap,
    this.compact = false,
    super.key,
  });

  final String title;
  final MemberPlanPalette palette;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tagW = compact ? 48.0 : 56.0;
    final tagH = compact ? 64.0 : 74.0;
    final ringGrad = palette.planBadgeGradient;
    final inkColor = palette.planBadgeText;

    return Semantics(
      button: true,
      label: 'Open ${title.replaceAll('\n', ' ')} barcode preview',
      child: SpringTapCard(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: GestureDetector(
          key: const ValueKey('hanging-pass-tag'),
          onTap: onTap,
          child: Transform.rotate(
            angle: -0.10,
            child: SizedBox(
              width: tagW,
              height: tagH + 10,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.bottomCenter,
                children: [
                  Container(
                    width: tagW,
                    height: tagH,
                    padding: const EdgeInsets.fromLTRB(4, 11, 4, 5),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: ringGrad,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.9),
                        width: 1.1,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x36000000),
                          blurRadius: 5,
                          offset: Offset(1, 2.5),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Eyelet hole
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF6FBF8),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: inkColor.withOpacity(0.45),
                              width: 0.9,
                            ),
                          ),
                        ),
                        CustomPaint(
                          size: Size(compact ? 11 : 13, compact ? 8 : 9.5),
                          painter: _VectorCrownPainter(color: inkColor),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: TextStyle(
                              color: inkColor,
                              fontSize: compact ? 7.8 : 8.8,
                              height: 0.96,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: double.infinity,
                          height: compact ? 11 : 13,
                          child: CustomPaint(
                            painter: _VectorBarcodePainter(color: inkColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Top metallic split-ring passing through eyelet
                  Positioned(
                    top: 0,
                    child: CustomPaint(
                      size: const Size(14, 18),
                      painter: _SplitRingPainter(
                        highlight: Colors.white,
                        shadow: ringGrad.last,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SplitRingPainter extends CustomPainter {
  const _SplitRingPainter({required this.highlight, required this.shadow});
  final Color highlight;
  final Color shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(2, 1, size.width - 4, size.height - 2);
    final pShadow = Paint()
      ..color = shadow
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;
    final pLight = Paint()
      ..color = highlight
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawOval(rect, pShadow);
    canvas.drawOval(rect.deflate(0.4), pLight);
  }

  @override
  bool shouldRepaint(covariant _SplitRingPainter old) =>
      old.highlight != highlight || old.shadow != shadow;
}

class _VectorBarcodePainter extends CustomPainter {
  const _VectorBarcodePainter({required this.color});
  final Color color;

  static const _widths = [
    1.5,
    0.8,
    2.0,
    0.8,
    1.2,
    1.8,
    0.8,
    1.5,
    0.8,
    2.1,
    0.9,
    1.4,
    0.8,
    1.8,
    1.0,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final totalUnits =
        _widths.fold<double>(0, (a, b) => a + b) + (_widths.length - 1) * 0.95;
    final unit = size.width / totalUnits;
    var x = 0.0;
    for (final w in _widths) {
      final bw = w * unit;
      canvas.drawRect(Rect.fromLTWH(x, 0, bw, size.height), paint);
      x += bw + 0.95 * unit;
    }
  }

  @override
  bool shouldRepaint(covariant _VectorBarcodePainter old) => old.color != color;
}

class _VectorCrownPainter extends CustomPainter {
  const _VectorCrownPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..color = color;
    final path = Path()
      ..moveTo(w * 0.10, h * 0.86)
      ..lineTo(0, h * 0.24)
      ..lineTo(w * 0.28, h * 0.52)
      ..lineTo(w * 0.50, h * 0.08)
      ..lineTo(w * 0.72, h * 0.52)
      ..lineTo(w, h * 0.24)
      ..lineTo(w * 0.90, h * 0.86)
      ..close();
    canvas.drawPath(path, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.87, w * 0.84, h * 0.13),
        const Radius.circular(1.5),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _VectorCrownPainter old) => old.color != color;
}

/// Crimson-to-orange glossy Payment Due + MuscleBlaze shaker banner with
/// 3D shaker pop-out and 100% native editable Flutter typography.
class PaymentShakerPromoBanner extends StatelessWidget {
  const PaymentShakerPromoBanner({
    required this.member,
    required this.onTapPayment,
    required this.onTapPromo,
    this.compact = false,
    super.key,
  });

  final MemberSample member;
  final VoidCallback onTapPayment;
  final VoidCallback onTapPromo;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final dueValue = double.tryParse(
      member.paymentDue.replaceAll(RegExp(r'[^0-9.]'), ''),
    );
    final paymentIsDue = dueValue == null || dueValue > 0;
    final amountText = paymentIsDue ? '${member.paymentDue} Due' : 'Paid';
    final statusLabel = paymentIsDue
        ? member.paymentDueLabel
        : 'Payment Status';

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        // The shaker cap sits slightly above the red border in the source art
        // (about 16% of image height). Using Positioned with negative top lets
        // the shaker emerge 3D above the card rim cleanly.
        final popOut = h * 0.14;
        return Stack(
          key: const ValueKey('payment-creatine-row'),
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              top: -popOut,
              child: Image.asset(
                'assets/material_pack/inbox/PulseVault/payment_due_shaker_banner_shell.png',
                fit: BoxFit.fill,
                filterQuality: FilterQuality.high,
              ),
            ),
            // Left Payment Due action zone
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: w * 0.50,
              child: SpringTapCard(
                onTap: onTapPayment,
                borderRadius: BorderRadius.circular(16),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    key: const ValueKey('payment-due-action'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: onTapPayment,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        compact ? 8 : 10,
                        compact ? 4 : 5,
                        compact ? 4 : 6,
                        compact ? 4 : 5,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: compact ? 34 : 40,
                            height: compact ? 34 : 40,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(11),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x30000000),
                                  blurRadius: 4,
                                  offset: Offset(0, 1.5),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.account_balance_wallet_rounded,
                              color: paymentIsDue
                                  ? const Color(0xFFDA1232)
                                  : MemberTheme.emerald,
                              size: compact ? 20 : 24,
                            ),
                          ),
                          SizedBox(width: compact ? 6 : 8),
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
                                        statusLabel,
                                        maxLines: 1,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: compact ? 8.8 : 9.8,
                                          height: 1,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      if (paymentIsDue) ...[
                                        const SizedBox(width: 4),
                                        Icon(
                                          Icons.warning_rounded,
                                          color: const Color(0xFFFFD83B),
                                          size: compact ? 10 : 12,
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 1.5),
                                  Text(
                                    amountText,
                                    maxLines: 1,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: compact ? 16.0 : 18.8,
                                      height: 0.98,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                  const SizedBox(height: 1.5),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.calendar_today_rounded,
                                        color: Colors.white.withOpacity(0.92),
                                        size: compact ? 8.2 : 9.4,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        '${member.daysRemaining} Days Left',
                                        maxLines: 1,
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.95),
                                          fontSize: compact ? 8.0 : 9.0,
                                          height: 1,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            width: compact ? 18 : 22,
                            height: compact ? 18 : 22,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.chevron_right_rounded,
                              color: const Color(0xFFC80C2C),
                              size: compact ? 14 : 17,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Vertical center separator
            Positioned(
              left: w * 0.505,
              top: h * 0.18,
              bottom: h * 0.18,
              child: Container(width: 1, color: Colors.white.withOpacity(0.55)),
            ),
            // Right Promo Copy zone (safely left of the MuscleBlaze shaker)
            Positioned(
              left: w * 0.515,
              top: 0,
              bottom: 0,
              width: w * 0.26,
              child: SpringTapCard(
                onTap: onTapPromo,
                borderRadius: BorderRadius.circular(14),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const ValueKey('payment-shaker-offer'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: onTapPromo,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                member.paymentOfferLead,
                                maxLines: 1,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: compact ? 8.2 : 9.2,
                                  height: 1,
                                  fontWeight: FontWeight.w800,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              const SizedBox(height: 2.5),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: compact ? 6 : 8,
                                  vertical: compact ? 2 : 2.5,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFFFEE52),
                                      Color(0xFFFFD000),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x35000000),
                                      blurRadius: 3,
                                      offset: Offset(0, 1),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  member.paymentOfferHighlight,
                                  maxLines: 1,
                                  style: TextStyle(
                                    color: const Color(0xFF141108),
                                    fontSize: compact ? 11.5 : 13.5,
                                    height: 1,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2.5),
                              Text(
                                member.paymentOfferTail,
                                maxLines: 1,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: compact ? 7.8 : 8.8,
                                  height: 1,
                                  fontWeight: FontWeight.w800,
                                  fontStyle: FontStyle.italic,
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
          ],
        );
      },
    );
  }
}

/// Membership progress card with dynamic fraction, Days Left pill, computed %,
/// and smooth animated 3D glossy emerald progress bar.
class MembershipProgressCard extends StatelessWidget {
  const MembershipProgressCard({
    required this.member,
    required this.palette,
    this.compact = false,
    super.key,
  });

  final MemberSample member;
  final MemberPlanPalette palette;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final pct = (member.membershipProgress * 100).round();

    return Container(
      key: const ValueKey('membership-progress'),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFF1F8F4)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD5E9DE), width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140E7A3E),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: compact ? 18 : 21,
                height: compact ? 18 : 21,
                decoration: const BoxDecoration(
                  color: Color(0xFF151922),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: CustomPaint(
                  size: Size(compact ? 10 : 12, compact ? 8 : 9.5),
                  painter: const _VectorCrownPainter(color: Color(0xFFFFD84D)),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Membership ${member.membershipDays} / ${member.membershipTotalDays} Days',
                    maxLines: 1,
                    style: TextStyle(
                      color: MemberTheme.ink,
                      fontSize: compact ? 11.0 : 12.6,
                      height: 1,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 6 : 8,
                  vertical: compact ? 1.8 : 2.5,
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
                        fontSize: compact ? 8.0 : 9.0,
                        height: 1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: compact ? 5 : 7),
              Container(
                width: 1,
                height: compact ? 11 : 13,
                color: const Color(0xFFB4C3BA),
              ),
              SizedBox(width: compact ? 5 : 7),
              Text(
                '$pct%',
                style: TextStyle(
                  color: MemberTheme.ink,
                  fontSize: compact ? 12.5 : 14.2,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 3 : 4.5),
          Container(
            height: compact ? 7.5 : 9.0,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFE1EAE5),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFC7D8CF), width: 0.7),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: member.membershipProgress),
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 360),
                curve: Curves.easeOutCubic,
                builder: (context, progress, child) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress.clamp(0.0, 1.0).toDouble(),
                  child: child,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF47F57A),
                        palette.progressGradient.first,
                        palette.progressGradient.last,
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFF036A24),
                      width: 0.8,
                    ),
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

/// Wide bottom MuscleBlaze Whey Protein banner carousel with native editable
/// copy, yellow discount circle, CTA pill, and interactive pagination dots.
class WheyCarouselPromoBanner extends StatefulWidget {
  const WheyCarouselPromoBanner({
    required this.slides,
    required this.onTapSlide,
    this.compact = false,
    super.key,
  });

  final List<BottomPromoSlide> slides;
  final ValueChanged<BottomPromoSlide> onTapSlide;
  final bool compact;

  @override
  State<WheyCarouselPromoBanner> createState() =>
      _WheyCarouselPromoBannerState();
}

class _WheyCarouselPromoBannerState extends State<WheyCarouselPromoBanner> {
  int _index = 0;

  void _selectSlide(int next) {
    final bounded = next % widget.slides.length;
    if (bounded != _index) {
      setState(() => _index = bounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide = widget.slides[_index];
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Expanded(
          child: GestureDetector(
            onHorizontalDragEnd: (details) {
              final v = details.primaryVelocity ?? 0;
              if (v < -120) {
                _selectSlide(_index + 1);
              } else if (v > 120) {
                _selectSlide(
                  (_index - 1 + widget.slides.length) % widget.slides.length,
                );
              }
            },
            child: SpringTapCard(
              onTap: () => widget.onTapSlide(slide),
              borderRadius: BorderRadius.circular(18),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  key: const ValueKey('whey-offer-preview'),
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => widget.onTapSlide(slide),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final w = box.maxWidth;
                      final h = box.maxHeight;
                      return AnimatedSwitcher(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 200),
                        child: Stack(
                          key: ValueKey('promo-slide-${slide.id}'),
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              slide.backgroundAsset,
                              fit: BoxFit.fill,
                              filterQuality: FilterQuality.high,
                            ),
                            // Left Brand + Headline + Features
                            Positioned(
                              left: w * 0.04,
                              top: h * 0.10,
                              bottom: h * 0.10,
                              width: w * 0.43,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      slide.brand,
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: widget.compact ? 8.2 : 9.6,
                                        height: 1.0,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      slide.title,
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: const Color(0xFFFFDE3B),
                                        fontSize: widget.compact ? 14.5 : 17.0,
                                        height: 1.0,
                                        fontWeight: FontWeight.w900,
                                        fontStyle: FontStyle.italic,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 3.5),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withOpacity(0.28),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: const Color(0x66FFE259),
                                          width: 0.7,
                                        ),
                                      ),
                                      child: Text(
                                        slide.features.join('  |  '),
                                        maxLines: 1,
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.95),
                                          fontSize: widget.compact ? 6.8 : 7.6,
                                          height: 1,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            // Yellow Circle Badge text (centered inside baked yellow circle)
                            Positioned(
                              left: w * 0.725,
                              width: w * 0.145,
                              top: h * 0.12,
                              height: h * 0.62,
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        slide.badgeTop,
                                        style: const TextStyle(
                                          color: Color(0xFF141108),
                                          fontSize: 7.2,
                                          height: 0.95,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      Text(
                                        slide.badgeValue,
                                        style: const TextStyle(
                                          color: Color(0xFF141108),
                                          fontSize: 15.0,
                                          height: 0.92,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      Text(
                                        slide.badgeBottom,
                                        style: const TextStyle(
                                          color: Color(0xFF141108),
                                          fontSize: 7.6,
                                          height: 0.95,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            // Bottom-right white CTA pill text (to the left of baked >)
                            Positioned(
                              left: w * 0.79,
                              width: w * 0.14,
                              bottom: h * 0.08,
                              height: h * 0.27,
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    slide.ctaLabel,
                                    maxLines: 1,
                                    style: const TextStyle(
                                      color: Color(0xFF10151C),
                                      fontSize: 9.2,
                                      height: 1,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.slides.length; i++)
              GestureDetector(
                onTap: () => _selectSlide(i),
                child: AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  width: _index == i ? 12 : 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: _index == i
                        ? const Color(0xFF0C8E3E)
                        : const Color(0xFFAEC8BA),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Glossy pearl-white 5-item bottom navigation capsule with animated emerald active pill.
class GlassBottomNavBar extends StatelessWidget {
  const GlassBottomNavBar({
    required this.activeTab,
    required this.onSelectTab,
    this.compact = false,
    super.key,
  });

  final DashboardMainTab activeTab;
  final ValueChanged<DashboardMainTab> onSelectTab;
  final bool compact;

  static const _items =
      <({DashboardMainTab tab, String label, IconData icon, String keyName})>[
        (
          tab: DashboardMainTab.dashboard,
          label: 'Dashboard',
          icon: Icons.home_rounded,
          keyName: 'nav-tab-dashboard',
        ),
        (
          tab: DashboardMainTab.workout,
          label: 'Workout',
          icon: Icons.fitness_center_rounded,
          keyName: 'nav-tab-workout',
        ),
        (
          tab: DashboardMainTab.scan,
          label: 'Scan',
          icon: Icons.qr_code_scanner_rounded,
          keyName: 'nav-tab-scan',
        ),
        (
          tab: DashboardMainTab.progress,
          label: 'Progress',
          icon: Icons.bar_chart_rounded,
          keyName: 'nav-tab-progress',
        ),
        (
          tab: DashboardMainTab.profile,
          label: 'Profile',
          icon: Icons.person_rounded,
          keyName: 'nav-tab-profile',
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final navHeight = compact ? 48.0 : 54.0;

    return Container(
      key: const ValueKey('bottom-nav-bar'),
      height: navHeight,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFEAF7F0)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFFFFFFFF), width: 1.4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x260A6E36),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          for (final item in _items)
            Expanded(
              flex: activeTab == item.tab ? 13 : 10,
              child: Semantics(
                button: true,
                selected: activeTab == item.tab,
                label: item.label,
                child: InkWell(
                  key: ValueKey(item.keyName),
                  borderRadius: BorderRadius.circular(26),
                  onTap: () => onSelectTab(item.tab),
                  child: AnimatedContainer(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: activeTab == item.tab
                        ? BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFF17D45E),
                                Color(0xFF0A8A3C),
                                Color(0xFF045622),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(
                              color: const Color(0xFFA7F7C2),
                              width: 1.0,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x3806682B),
                                blurRadius: 5,
                                offset: Offset(0, 2),
                              ),
                            ],
                          )
                        : null,
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              item.icon,
                              color: activeTab == item.tab
                                  ? Colors.white
                                  : const Color(0xFF232C3B),
                              size: compact ? 18 : 21,
                            ),
                            const SizedBox(height: 1.5),
                            Text(
                              item.label,
                              maxLines: 1,
                              style: TextStyle(
                                color: activeTab == item.tab
                                    ? Colors.white
                                    : const Color(0xFF1E2634),
                                fontSize: compact ? 8.6 : 9.6,
                                height: 1,
                                fontWeight: activeTab == item.tab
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
    );
  }
}
