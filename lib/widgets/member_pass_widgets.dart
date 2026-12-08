import 'package:flutter/material.dart';

import '../data/dashboard_campaigns.dart';
import '../data/sample_member.dart';
import '../theme/member_theme.dart';
import 'ad_motion.dart';
import 'spring_motion.dart';

/// Double-bevel champagne-gold metallic outer container matching the Member Pass
/// card architecture. Optionally renders a top-right pill when [showTopUpdatesPill]
/// is true. The centered Member Pass header borrows the approved pass hierarchy
/// without repeating the identity, notification count, or sponsor artwork.
class GoldMemberPassFrame extends StatelessWidget {
  const GoldMemberPassFrame({
    required this.child,
    this.updatesCount = 0,
    this.updatesLabel = 'Updates',
    this.onTapUpdates,
    this.showTopUpdatesPill = false,
    this.showTopMemberPassPill = false,
    this.onTapMemberPass,
    this.compact = false,
    super.key,
  });

  final int updatesCount;
  final String updatesLabel;
  final VoidCallback? onTapUpdates;
  final bool showTopUpdatesPill;
  final bool showTopMemberPassPill;
  final VoidCallback? onTapMemberPass;
  final Widget child;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final topOverlapClearance = showTopUpdatesPill
        ? (compact ? 7.0 : 8.5)
        : 0.0;
    return Padding(
      padding: EdgeInsets.only(top: topOverlapClearance),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            key: const ValueKey('gold-member-pass-frame'),
            padding: EdgeInsets.fromLTRB(
              compact ? 6.0 : 7.5,
              compact ? 5.5 : 7.0,
              compact ? 6.0 : 7.5,
              compact ? 5.0 : 6.5,
            ),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF17211A),
                  Color(0xFF101711),
                  Color(0xFF0A0F0B),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(21),
              border: Border.all(
                color: const Color(0xFFC6FF32).withOpacity(0.35),
                width: 1.2,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xB3000000),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
                BoxShadow(
                  color: Color(0x1AC6FF32),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: child,
          ),
          if (showTopUpdatesPill && onTapUpdates != null)
            Positioned(
              top: -(compact ? 7.0 : 8.5),
              right: compact ? 8 : 11,
              child: UpdatesBellBadge(
                count: updatesCount,
                label: updatesLabel,
                compact: compact,
                showLabel: true,
                onTap: onTapUpdates!,
              ),
            ),
          if (showTopMemberPassPill)
            Positioned(
              top: -(compact ? 7.0 : 10.0),
              left: 0,
              right: 0,
              child: Center(
                child: _MemberPassHeaderPill(
                  compact: compact,
                  onTap: onTapMemberPass,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MemberPassHeaderPill extends StatelessWidget {
  const _MemberPassHeaderPill({required this.compact, this.onTap});

  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      key: const ValueKey('member-pass-header-pill'),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 16,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF3A4), Color(0xFFFFD52E), Color(0xFFFFB900)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE0A600), width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x332B2100),
            blurRadius: 4,
            offset: Offset(0, 1.5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.workspace_premium_rounded,
            color: const Color(0xFF3A2900),
            size: compact ? 14 : 17,
          ),
          SizedBox(width: compact ? 4 : 5),
          Text(
            'MEMBER PASS',
            style: TextStyle(
              color: const Color(0xFF241A00),
              fontSize: compact ? 9.5 : 11.5,
              height: 1,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return pill;
    return Semantics(
      button: true,
      label: 'Member pass',
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: pill,
      ),
    );
  }
}

class UpdatesBellBadge extends StatelessWidget {
  const UpdatesBellBadge({
    required this.count,
    required this.label,
    required this.compact,
    required this.onTap,
    this.showLabel = false,
    this.passEyelet = false,
    super.key,
  });

  final int count;
  final String label;
  final bool compact;
  final bool showLabel;
  final bool passEyelet;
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
              padding: showLabel
                  ? EdgeInsets.symmetric(
                      horizontal: compact ? 8 : 10,
                      vertical: compact ? 3 : 4.5,
                    )
                  : EdgeInsets.all(
                      passEyelet
                          ? 5.0
                          : compact
                          ? 6.0
                          : 7.0,
                    ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1B251C), Color(0xFF101711)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                shape: showLabel ? BoxShape.rectangle : BoxShape.circle,
                borderRadius: showLabel ? BorderRadius.circular(20) : null,
                border: Border.all(color: const Color(0xFF2F4030), width: 1.1),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x220D2B1B),
                    blurRadius: 5,
                    offset: Offset(0, 1.5),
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
                        size: passEyelet
                            ? 15.5
                            : compact
                            ? 15.5
                            : 17.5,
                      ),
                      if (count > 0)
                        Positioned(
                          right: -5,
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
                                fontSize: compact ? 7.4 : 8.4,
                                height: 1,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (showLabel) ...[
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
    this.useCompositeActivityShell = false,
    this.updatesCount = 0,
    this.updatesLabel = 'Updates',
    this.onTapUpdates,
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
  final bool useCompositeActivityShell;
  final int updatesCount;
  final String updatesLabel;
  final VoidCallback? onTapUpdates;

  @override
  Widget build(BuildContext context) {
    if (!isUrgentAlert) {
      // Routine state: two tall art cards with the supplied cut-outs breaking
      // out of the card frame. The old wide shells letterboxed inside a square
      // slot, which is what read as empty space around the artwork.
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _ActionArtTile(
              onTap: onTapActivity,
              tapKey: const ValueKey('intelligence-event-card'),
              artKey: const ValueKey('checkin-art-shell'),
              asset: 'assets/material_pack/inbox/PulseVault/fitness_athlete_female_3d_cutout.png',
              gradient: const [
                Color(0xFF17C062),
                Color(0xFF0A8F3D),
                Color(0xFF04421F),
              ],
              borderColor: const Color(0xFFACF8C6),
              glow: const Color(0xFF0A8A3C),
              title: activityTitle.toUpperCase(),
              subtitle: activityTime,
              statusIcon: isCheckOut
                  ? Icons.north_east_rounded
                  : Icons.check_rounded,
              timeKey: const ValueKey('checkin-activity-time'),
              compact: compact,
            ),
          ),
          SizedBox(width: compact ? 4 : 6),
          Expanded(
            child: _ActionArtTile(
              onTap: onTapFreeze,
              tapKey: const ValueKey('intelligence-context-card'),
              artKey: const ValueKey('freeze-art-shell'),
              asset: 'assets/material_pack/inbox/PulseVault/berry_ice_pop_campaign.png',
              gradient: const [
                Color(0xFF2F5AA8),
                Color(0xFF2A2168),
                Color(0xFF120C2E),
              ],
              borderColor: const Color(0xFF7CC8FF),
              glow: const Color(0xFF2F4FD0),
              title: freezeTitle,
              subtitle: freezeSubtitle,
              badge: freezeDaysLeft,
              compact: compact,
            ),
          ),
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final h = constraints.maxHeight;
        final circleSize = (h * 0.58).clamp(24.0, 36.0);
        final radius = BorderRadius.circular(compact ? 14 : 17);
        // The owner-supplied biometric and ice shells replace the native
        // gradient only in the routine state. Alerts keep the semantic red
        // surfaces and their native icons/ECG so urgency stays unambiguous.
        final useArtShell = !isUrgentAlert;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Keep both supplied shell compositions on the same visual grid.
            // Their artwork has different native ratios, so equal columns give
            // the fingerprint and ice treatments the same breathing room.
            Expanded(
              flex: 1,
              child: SpringTapCard(
                onTap: onTapActivity,
                borderRadius: radius,
                child: Material(
                  color: Colors.transparent,
                  borderRadius: radius,
                  child: InkWell(
                    key: const ValueKey('intelligence-event-card'),
                    borderRadius: radius,
                    onTap: onTapActivity,
                    child: LayoutBuilder(
                      builder: (context, cardBox) {
                        final cw = cardBox.maxWidth;
                        final ch = cardBox.maxHeight;
                        return Container(
                          clipBehavior: useArtShell
                              ? Clip.none
                              : Clip.antiAlias,
                          decoration: useArtShell
                              ? null
                              : BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: isUrgentAlert
                                        ? const [
                                            Color(0xFFEF4444),
                                            Color(0xFFB91C1C),
                                            Color(0xFF7F1D1D),
                                          ]
                                        : const [
                                            Color(0xFF28E06A),
                                            Color(0xFF0A8F3D),
                                            Color(0xFF034E20),
                                          ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: radius,
                                  border: Border.all(
                                    color: isUrgentAlert
                                        ? const Color(0xFFFFB4B4)
                                        : const Color(0xFFA7F7C3),
                                    width: 1.3,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          (isUrgentAlert
                                                  ? const Color(0xFFDC2626)
                                                  : const Color(0xFF0A8A3C))
                                              .withOpacity(0.28),
                                      blurRadius: 7,
                                      offset: const Offset(0, 2.5),
                                    ),
                                  ],
                                ),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              if (useArtShell)
                                Positioned(
                                  left: -2,
                                  right: -2,
                                  top: -5,
                                  bottom: -2,
                                  child: IgnorePointer(
                                    child: Image.asset(
                                      'assets/material_pack/inbox/PulseVault/checkin_emerald_biometric_clean.png',
                                      key: const ValueKey('checkin-art-shell'),
                                      fit: BoxFit.contain,
                                      alignment: Alignment.center,
                                      filterQuality: FilterQuality.high,
                                    ),
                                  ),
                                ),
                              if (!useArtShell) ...[
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  height: h * 0.15,
                                  child: IgnorePointer(
                                    child: SizedBox(
                                      key: const ValueKey('checkin-ecg-trace'),
                                      width: double.infinity,
                                      child: CustomPaint(
                                        painter: _EcgGlowPainter(
                                          glowColor: isUrgentAlert
                                              ? const Color(0xFFFFA8A8)
                                              : const Color(0xFF9CF3B7),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: -2,
                                  bottom: 0,
                                  top: 2,
                                  width: h * 0.85,
                                  child: IgnorePointer(
                                    child: Image.asset(
                                      'assets/material_pack/inbox/PulseVault/ashwani_hero_cutout.png',
                                      fit: BoxFit.contain,
                                      alignment: Alignment.bottomRight,
                                      filterQuality: FilterQuality.high,
                                    ),
                                  ),
                                ),
                              ],
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  useArtShell ? cw * 0.275 : (compact ? 6 : 8),
                                  useArtShell ? ch * 0.13 : (compact ? 3 : 3.5),
                                  useArtShell
                                      ? cw * 0.295
                                      : (h * 0.72).clamp(24.0, 38.0),
                                  useArtShell ? ch * 0.30 : (compact ? 3 : 3.5),
                                ),
                                child: Row(
                                  children: [
                                    if (!useArtShell) ...[
                                      Container(
                                        width: circleSize,
                                        height: circleSize,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: const Color(0x2800FF66),
                                          border: Border.all(
                                            color: isUrgentAlert
                                                ? const Color(0xFFFF8888)
                                                : const Color(0xFF72FF9C),
                                            width: 1.6,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color:
                                                  (isUrgentAlert
                                                          ? const Color(
                                                              0xFFFF4D4D,
                                                            )
                                                          : const Color(
                                                              0xFF1EFF6C,
                                                            ))
                                                      .withOpacity(0.55),
                                              blurRadius: 7,
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          isUrgentAlert
                                              ? Icons.health_and_safety_rounded
                                              : isCheckOut
                                              ? Icons.logout_rounded
                                              : Icons.fingerprint_rounded,
                                          color: Colors.white,
                                          size: circleSize * 0.60,
                                        ),
                                      ),
                                      SizedBox(width: compact ? 4.5 : 6),
                                    ],
                                    Expanded(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              activityTitle.toUpperCase(),
                                              maxLines: 1,
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: compact ? 12.5 : 16.0,
                                                height: 1.0,
                                                fontWeight: FontWeight.w800,
                                                shadows: useArtShell
                                                    ? const [
                                                        Shadow(
                                                          color: Color(
                                                            0x6600220C,
                                                          ),
                                                          blurRadius: 2,
                                                          offset: Offset(0, 1),
                                                        ),
                                                      ]
                                                    : null,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Container(
                                                  width: compact ? 10 : 13,
                                                  height: compact ? 10 : 13,
                                                  decoration: BoxDecoration(
                                                    color: isUrgentAlert
                                                        ? const Color(
                                                            0xFFEF4444,
                                                          )
                                                        : const Color(
                                                            0xFF22E054,
                                                          ),
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      color: Colors.white,
                                                      width: 0.9,
                                                    ),
                                                  ),
                                                  child: Icon(
                                                    isUrgentAlert
                                                        ? Icons
                                                              .priority_high_rounded
                                                        : isCheckOut
                                                        ? Icons
                                                              .north_east_rounded
                                                        : Icons.check_rounded,
                                                    color: Colors.white,
                                                    size: compact ? 7 : 8.5,
                                                  ),
                                                ),
                                                const SizedBox(width: 3),
                                                Text(
                                                  activityTime,
                                                  key: const ValueKey(
                                                    'checkin-activity-time',
                                                  ),
                                                  maxLines: 1,
                                                  style: TextStyle(
                                                    color: Colors.white
                                                        .withOpacity(0.95),
                                                    fontSize: compact
                                                        ? 8.4
                                                        : 10.2,
                                                    height: 1.05,
                                                    fontWeight: FontWeight.w700,
                                                    shadows: useArtShell
                                                        ? const [
                                                            Shadow(
                                                              color: Color(
                                                                0x6600220C,
                                                              ),
                                                              blurRadius: 2,
                                                              offset: Offset(
                                                                0,
                                                                1,
                                                              ),
                                                            ),
                                                          ]
                                                        : null,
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
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: compact ? 4 : 6),
            // Right Freeze Ice-Pearl Card
            Expanded(
              flex: 1,
              child: SpringTapCard(
                onTap: onTapFreeze,
                borderRadius: radius,
                child: Material(
                  color: Colors.transparent,
                  borderRadius: radius,
                  child: InkWell(
                    key: const ValueKey('intelligence-context-card'),
                    borderRadius: radius,
                    onTap: onTapFreeze,
                    child: LayoutBuilder(
                      builder: (context, freezeBox) {
                        final fw = freezeBox.maxWidth;
                        final fh = freezeBox.maxHeight;
                        return Container(
                          clipBehavior: useArtShell
                              ? Clip.none
                              : Clip.antiAlias,
                          decoration: useArtShell
                              ? null
                              : BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: isUrgentAlert
                                        ? const [
                                            Color(0xFFFFF5F5),
                                            Color(0xFFFEE2E2),
                                            Color(0xFFFECACA),
                                          ]
                                        : const [
                                            Color(0xFFF7FBFF),
                                            Color(0xFFE6F3FF),
                                            Color(0xFFC4E4FF),
                                          ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: radius,
                                  border: Border.all(
                                    color: isUrgentAlert
                                        ? const Color(0xFFFCA5A5)
                                        : Colors.white.withOpacity(0.95),
                                    width: 1.3,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          (isUrgentAlert
                                                  ? const Color(0xFFDC2626)
                                                  : const Color(0xFF0E68E6))
                                              .withOpacity(0.18),
                                      blurRadius: 7,
                                      offset: const Offset(0, 2.5),
                                    ),
                                  ],
                                ),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              if (useArtShell)
                                Positioned(
                                  left: -2,
                                  right: -2,
                                  top: -5,
                                  bottom: -2,
                                  child: IgnorePointer(
                                    child: Image.asset(
                                      'assets/material_pack/inbox/PulseVault/freeze_ice_mountain_clean.png',
                                      key: const ValueKey('freeze-art-shell'),
                                      fit: BoxFit.contain,
                                      alignment: Alignment.center,
                                      filterQuality: FilterQuality.high,
                                    ),
                                  ),
                                ),
                              if (!useArtShell)
                                Positioned(
                                  right: 2,
                                  top: 2,
                                  bottom: 2,
                                  width: h * 0.72,
                                  child: IgnorePointer(
                                    child: Image.asset(
                                      'assets/material_pack/inbox/PulseVault/04_purple_shaker.webp',
                                      fit: BoxFit.contain,
                                      alignment: Alignment.bottomRight,
                                      filterQuality: FilterQuality.high,
                                    ),
                                  ),
                                ),
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  useArtShell ? fw * 0.275 : (compact ? 6 : 8),
                                  useArtShell ? fh * 0.12 : (compact ? 3 : 4),
                                  useArtShell
                                      ? fw * 0.31
                                      : (h * 0.62).clamp(20.0, 34.0),
                                  useArtShell ? fh * 0.12 : (compact ? 3 : 4),
                                ),
                                child: Row(
                                  children: [
                                    if (!useArtShell) ...[
                                      Icon(
                                        isUrgentAlert
                                            ? Icons.warning_amber_rounded
                                            : Icons.ac_unit_rounded,
                                        color: isUrgentAlert
                                            ? const Color(0xFFDC2626)
                                            : const Color(0xFF0A66EA),
                                        size: compact ? 20 : 25,
                                      ),
                                      SizedBox(width: compact ? 4 : 5.5),
                                    ],
                                    Expanded(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              freezeTitle,
                                              maxLines: 1,
                                              style: TextStyle(
                                                color: useArtShell
                                                    ? Colors.white
                                                    : isUrgentAlert
                                                    ? const Color(0xFF991B1B)
                                                    : const Color(0xFF0F2948),
                                                fontSize: compact ? 11.2 : 13.0,
                                                height: 1.0,
                                                fontWeight: FontWeight.w700,
                                                shadows: useArtShell
                                                    ? const [
                                                        Shadow(
                                                          color: Color(
                                                            0x66021A44,
                                                          ),
                                                          blurRadius: 2,
                                                          offset: Offset(0, 1),
                                                        ),
                                                      ]
                                                    : null,
                                              ),
                                            ),
                                            const SizedBox(height: 1),
                                            Text(
                                              freezeSubtitle,
                                              maxLines: 1,
                                              style: TextStyle(
                                                color: useArtShell
                                                    ? const Color(0xF2FFFFFF)
                                                    : const Color(0xFF1F2B47),
                                                fontSize: compact ? 7.2 : 8.2,
                                                height: 1.1,
                                                fontWeight: FontWeight.w700,
                                                shadows: useArtShell
                                                    ? const [
                                                        Shadow(
                                                          color: Color(
                                                            0x66021A44,
                                                          ),
                                                          blurRadius: 2,
                                                          offset: Offset(0, 1),
                                                        ),
                                                      ]
                                                    : null,
                                              ),
                                            ),
                                            const SizedBox(height: 2.5),
                                            Container(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: compact ? 5 : 7,
                                                vertical: compact ? 1.5 : 2.0,
                                              ),
                                              decoration: BoxDecoration(
                                                gradient: const LinearGradient(
                                                  colors: [
                                                    Color(0xFFEF233C),
                                                    Color(0xFFC20A22),
                                                  ],
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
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
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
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
          ],
        );
      },
    );
  }
}

/// Tall routine action card: deep module gradient, real 3D cut-out hero that
/// spills past the card edge, and native Flutter copy on a clear left rail.
class _ActionArtTile extends StatelessWidget {
  const _ActionArtTile({
    required this.onTap,
    required this.tapKey,
    required this.artKey,
    required this.asset,
    required this.gradient,
    required this.borderColor,
    required this.glow,
    required this.title,
    this.subtitle,
    this.badge,
    this.statusIcon,
    this.timeKey,
    this.compact = false,
  });

  final VoidCallback onTap;
  final Key tapKey;
  final Key artKey;
  final String asset;
  final List<Color> gradient;
  final Color borderColor;
  final Color glow;
  final String title;
  final String? subtitle;
  final String? badge;
  final IconData? statusIcon;
  final Key? timeKey;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(compact ? 15 : 18);
    const shadow = [
      Shadow(color: Color(0x77031109), blurRadius: 3, offset: Offset(0, 1)),
    ];
    return SpringTapCard(
      onTap: onTap,
      borderRadius: radius,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          key: tapKey,
          borderRadius: radius,
          onTap: onTap,
          child: LayoutBuilder(
            builder: (context, box) {
              final cw = box.maxWidth;
              final ch = box.maxHeight;
              return Container(
                clipBehavior: Clip.none,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: gradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: radius,
                  border: Border.all(color: borderColor, width: 1.4),
                  boxShadow: [
                    BoxShadow(
                      color: glow.withOpacity(0.34),
                      blurRadius: 10,
                      offset: const Offset(0, 3.5),
                    ),
                  ],
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: radius,
                          gradient: RadialGradient(
                            center: const Alignment(0.34, -0.42),
                            radius: 0.95,
                            colors: [
                              Colors.white.withOpacity(0.20),
                              Colors.white.withOpacity(0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Soft light pool behind the hero so the cut-out reads as
                    // a lit product rather than a photo pasted on a panel.
                    Positioned(
                      right: -cw * 0.16,
                      top: ch * 0.06,
                      bottom: -ch * 0.22,
                      width: cw * 0.66,
                      child: const IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [Color(0x59FFFFFF), Color(0x00FFFFFF)],
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Hero art lives in its own right-hand zone. It only
                    // bleeds a few dp past the edge, so the card frame never
                    // crops the head or the base of the product.
                    Positioned(
                      right: -cw * 0.045,
                      top: -ch * 0.05,
                      bottom: -ch * 0.03,
                      width: cw * 0.5,
                      child: IgnorePointer(
                        child: Image.asset(
                          asset,
                          key: artKey,
                          fit: BoxFit.contain,
                          alignment: Alignment.centerRight,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: radius,
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              stops: const [0.0, 0.5, 1.0],
                              colors: [
                                Colors.black.withOpacity(0.30),
                                Colors.black.withOpacity(0.02),
                                Colors.black.withOpacity(0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          compact ? 7 : 9,
                          compact ? 6 : 8,
                          cw * 0.45,
                          compact ? 5 : 7,
                        ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: compact ? 12.8 : 15.5,
                                    height: 1.0,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.2,
                                    shadows: shadow,
                                  ),
                                ),
                                if (subtitle != null) ...[
                                  SizedBox(height: compact ? 3 : 4),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (statusIcon != null) ...[
                                        Container(
                                          width: compact ? 10 : 12,
                                          height: compact ? 10 : 12,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF22E054),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            statusIcon,
                                            color: Colors.white,
                                            size: compact ? 7 : 8,
                                          ),
                                        ),
                                        const SizedBox(width: 3),
                                      ],
                                      Text(
                                        subtitle!,
                                        key: timeKey,
                                        maxLines: 1,
                                        softWrap: false,
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.95),
                                          fontSize: compact ? 8.6 : 9.8,
                                          height: 1.0,
                                          fontWeight: FontWeight.w700,
                                          shadows: shadow,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                if (badge != null) ...[
                                  SizedBox(height: compact ? 4 : 5),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: compact ? 5 : 7,
                                      vertical: compact ? 2 : 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFFEF233C),
                                          Color(0xFFB30A20),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x4D3A0008),
                                          blurRadius: 4,
                                          offset: Offset(0, 1.5),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      badge!,
                                      maxLines: 1,
                                      softWrap: false,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: compact ? 7.2 : 8.0,
                                        height: 1,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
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
    final mid = h * 0.62;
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
      ..color = glowColor.withOpacity(0.30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, glowPaint);

    final corePaint = Paint()
      ..color = const Color(0xFFDBFFE5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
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
    this.onTapUpdates,
    this.compact = false,
    this.activityTitle,
    this.activityTime,
    this.streakText,
    this.freezeTitle,
    this.freezeSubtitle,
    this.freezeDateRange,
    this.freezeDaysLeft,
    this.isCheckOut = true,
    this.isUrgentAlert = false,
    this.useCompositeActivityShell = false,
    this.onTapActivity,
    this.onTapFreeze,
    super.key,
  });

  final MemberSample member;
  final MemberPlanPalette palette;
  final VoidCallback onTapProfile;
  final VoidCallback onTapPassTag;
  final VoidCallback? onTapUpdates;
  final bool compact;
  final String? activityTitle;
  final String? activityTime;
  final String? streakText;
  final String? freezeTitle;
  final String? freezeSubtitle;
  final String? freezeDateRange;
  final String? freezeDaysLeft;
  final bool isCheckOut;
  final bool isUrgentAlert;
  final bool useCompositeActivityShell;
  final VoidCallback? onTapActivity;
  final VoidCallback? onTapFreeze;

  @override
  Widget build(BuildContext context) {
    final isActive = member.isActive;
    final statusGradient = isActive
        ? const [Color(0xFF1CC660), Color(0xFF067B33)]
        : const [Color(0xFFF04452), Color(0xFFB81424)];
    final statusIcon = isActive ? Icons.check_rounded : Icons.close_rounded;
    final crownColor = palette.planName == 'Spark'
        ? const Color(0xFFFFE152)
        : palette.planBadgeText;
    final hasActivityFreeze = activityTitle != null && freezeTitle != null;

    return LayoutBuilder(
      builder: (context, cardBox) {
        final h = cardBox.maxHeight.isFinite
            ? cardBox.maxHeight
            : (compact
                  ? (hasActivityFreeze ? 120.0 : 72.0)
                  : (hasActivityFreeze ? 150.0 : 92.0));
        // Reserve explicit minimums for the identity controls and both action
        // cards. The slightly shorter identity share gives the supplied
        // Check-in/Freeze shells more of the integrated card height.
        final stripGap = compact ? 4.0 : 5.0;
        const identityMin = 58.0;
        final stripMin = compact ? 24.0 : 28.0;
        var identityHeight = h;
        var stripHeight = 0.0;
        if (hasActivityFreeze) {
          final maxIdentity = h - stripGap - stripMin;
          // Match target 360dp proportions: ~56dp top action capsules above
          // ~76dp member identity row with crisp 68dp portrait and pass tag.
          identityHeight = h * 0.56;
          if (identityHeight < identityMin) identityHeight = identityMin;
          if (identityHeight > maxIdentity) identityHeight = maxIdentity;
          if (identityHeight < 0) identityHeight = 0;
          stripHeight = (h - identityHeight - stripGap).clamp(0.0, h);
        }
        final portraitSize = (identityHeight * 0.96).clamp(44.0, 72.0);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Check-in/Freeze sits first inside the same bordered member card,
            // matching the owner reference hierarchy while keeping one card.
            if (hasActivityFreeze) ...[
              SizedBox(
                height: stripHeight,
                child: SplitActivityFreezeStrip(
                  compact: compact,
                  activityTitle: activityTitle!,
                  activityTime: activityTime!,
                  streakText: streakText!,
                  freezeTitle: freezeTitle!,
                  freezeSubtitle: freezeSubtitle!,
                  freezeDateRange: freezeDateRange!,
                  freezeDaysLeft: freezeDaysLeft!,
                  isCheckOut: isCheckOut,
                  isUrgentAlert: isUrgentAlert,
                  useCompositeActivityShell: useCompositeActivityShell,
                  updatesCount: member.updatesCount,
                  updatesLabel: member.updatesLabel,
                  onTapUpdates: onTapUpdates,
                  onTapActivity: onTapActivity ?? () {},
                  onTapFreeze: onTapFreeze ?? () {},
                ),
              ),
              SizedBox(height: stripGap),
            ],
            // Identity section with portrait, name, pills, and pass tag
            SizedBox(
              height: identityHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: SpringTapCard(
                      onTap: onTapProfile,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        key: const ValueKey('member-profile-button'),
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
                                            color: Color(0x1A12251B),
                                            blurRadius: 4,
                                            offset: Offset(0, 1.5),
                                          ),
                                        ],
                                      ),
                                      child: Image.asset(
                                        'assets/material_pack/inbox/PulseVault/portrait_gold_plate_v2.png',
                                        key: const ValueKey(
                                          'member-gold-photo-backplate',
                                        ),
                                        fit: BoxFit.contain,
                                        filterQuality: FilterQuality.high,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 3.0,
                                    right: 3.0,
                                    bottom: 3.0,
                                    top: -4,
                                    child: ClipRRect(
                                      borderRadius: const BorderRadius.vertical(
                                        bottom: Radius.circular(13.5),
                                      ),
                                      child: Transform.translate(
                                        offset: const Offset(0, 2.0),
                                        child: Image.asset(
                                          'assets/material_pack/inbox/PulseVault/ashwani_hero_cutout.png',
                                          fit: BoxFit.contain,
                                          alignment: Alignment.bottomCenter,
                                          filterQuality: FilterQuality.high,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: compact ? 6 : 8),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Expanded(
                                        child: LayoutBuilder(
                                          builder: (context, infoBox) {
                                            return FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: SizedBox(
                                                width: infoBox.maxWidth,
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    FittedBox(
                                                      fit: BoxFit.scaleDown,
                                                      alignment:
                                                          Alignment.centerLeft,
                                                      child: Text(
                                                        member.name,
                                                        maxLines: 1,
                                                        style: TextStyle(
                                                          color:
                                                              MemberTheme.ink,
                                                          fontSize: compact
                                                              ? 15.5
                                                              : 18.0,
                                                          height: 1.04,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                        ),
                                                      ),
                                                    ),
                                                    SizedBox(
                                                      height: compact
                                                          ? 1.0
                                                          : 2.0,
                                                    ),
                                                    FittedBox(
                                                      fit: BoxFit.scaleDown,
                                                      alignment:
                                                          Alignment.centerLeft,
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Icon(
                                                            Icons
                                                                .badge_outlined,
                                                            size: compact
                                                                ? 9.5
                                                                : 11,
                                                            color: MemberTheme
                                                                .muted,
                                                          ),
                                                          const SizedBox(
                                                            width: 3,
                                                          ),
                                                          Text(
                                                            member.memberBadge,
                                                            maxLines: 1,
                                                            style: TextStyle(
                                                              color: MemberTheme
                                                                  .muted,
                                                              fontSize: compact
                                                                  ? 9.8
                                                                  : 11.0,
                                                              height: 1,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            width: 5,
                                                          ),
                                                          Container(
                                                            width: 1,
                                                            height: 9,
                                                            color: const Color(
                                                              0xFF3A4A3D,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            width: 5,
                                                          ),
                                                          Icon(
                                                            Icons
                                                                .person_rounded,
                                                            size: compact
                                                                ? 9.5
                                                                : 11,
                                                            color: MemberTheme
                                                                .muted,
                                                          ),
                                                          const SizedBox(
                                                            width: 2,
                                                          ),
                                                          Text(
                                                            member.age,
                                                            maxLines: 1,
                                                            style: TextStyle(
                                                              color: MemberTheme
                                                                  .ink,
                                                              fontSize: compact
                                                                  ? 9.8
                                                                  : 11.0,
                                                              height: 1,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            width: 5,
                                                          ),
                                                          Icon(
                                                            Icons.male_rounded,
                                                            size: compact
                                                                ? 9.5
                                                                : 11,
                                                            color: MemberTheme
                                                                .muted,
                                                          ),
                                                          const SizedBox(
                                                            width: 2,
                                                          ),
                                                          Text(
                                                            member.gender,
                                                            maxLines: 1,
                                                            style: TextStyle(
                                                              color: MemberTheme
                                                                  .ink,
                                                              fontSize: compact
                                                                  ? 9.8
                                                                  : 11.0,
                                                              height: 1,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                            ),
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
                                      if (onTapUpdates != null &&
                                          !useCompositeActivityShell) ...[
                                        const SizedBox(width: 4),
                                        UpdatesBellBadge(
                                          count: member.updatesCount,
                                          label: member.updatesLabel,
                                          compact: compact,
                                          passEyelet: true,
                                          showLabel: false,
                                          onTap: onTapUpdates!,
                                        ),
                                      ],
                                    ],
                                  ),
                                  SizedBox(height: compact ? 3 : 4.5),
                                  Row(
                                    children: [
                                      Expanded(
                                        flex: 11,
                                        child: _DynamicPill(
                                          key: const ValueKey(
                                            'member-plan-pill',
                                          ),
                                          label: member.plan,
                                          gradient: palette.planBadgeGradient,
                                          textColor: palette.planBadgeText,
                                          crownColor: crownColor,
                                          isCrown: true,
                                          trailingIcon:
                                              Icons.keyboard_arrow_down_rounded,
                                          compact: compact,
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Expanded(
                                        flex: 8,
                                        child: _DynamicPill(
                                          key: const ValueKey(
                                            'member-status-pill',
                                          ),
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
                    maxHeight: identityHeight,
                    onTap: onTapPassTag,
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

class _DynamicPill extends StatelessWidget {
  const _DynamicPill({
    required this.label,
    required this.gradient,
    required this.textColor,
    this.crownColor,
    this.isCrown = false,
    this.icon,
    this.trailingIcon,
    this.compact = false,
    super.key,
  });

  final String label;
  final List<Color> gradient;
  final Color textColor;
  final Color? crownColor;
  final bool isCrown;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: compact ? 20 : 24,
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
                  size: Size(compact ? 11.5 : 13.5, compact ? 9 : 11),
                  painter: _VectorCrownPainter(color: crownColor ?? textColor),
                ),
                const SizedBox(width: 4),
              ] else if (icon != null) ...[
                Icon(icon, color: textColor, size: compact ? 12 : 13.5),
                const SizedBox(width: 3),
              ],
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: textColor,
                  fontSize: compact ? 10.2 : 11.6,
                  height: 1,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 2),
                Icon(trailingIcon, color: textColor, size: compact ? 13 : 15),
              ],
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
    this.maxHeight,
    super.key,
  });

  final String title;
  final MemberPlanPalette palette;
  final VoidCallback onTap;
  final bool compact;
  final double? maxHeight;

  @override
  Widget build(BuildContext context) {
    final tagH = (maxHeight ?? (compact ? 56.0 : 70.0)).clamp(48.0, 72.0);
    final useEmeraldShell =
        palette.planName == 'Spark' || title.toUpperCase().contains('SPARK');
    final tagW = (tagH * (useEmeraldShell ? 0.72 : 0.75)).clamp(36.0, 56.0);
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
          child: useEmeraldShell
              ? SizedBox(
                  width: tagW,
                  height: tagH,
                  child: LayoutBuilder(
                    builder: (context, tagBox) {
                      final tw = tagBox.maxWidth;
                      final th = tagBox.maxHeight;
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            'assets/material_pack/inbox/PulseVault/spark_emerald_pass_tag_shell.png',
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                          ),
                          Positioned(
                            top: th * 0.43,
                            bottom: th * 0.25,
                            left: tw * 0.14,
                            right: tw * 0.14,
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  title,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: const TextStyle(
                                    color: Color(0xFFFFFDF0),
                                    fontSize: 9.8,
                                    height: 0.96,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.15,
                                    shadows: [
                                      Shadow(
                                        color: Color(0x88022E14),
                                        blurRadius: 2,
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
                  ),
                )
              : Transform.rotate(
                  angle: -0.075,
                  child: SizedBox(
                    width: tagW,
                    height: tagH + 6,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.bottomCenter,
                      children: [
                        Container(
                          width: tagW,
                          height: tagH,
                          padding: const EdgeInsets.fromLTRB(3.5, 9, 3.5, 4),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: ringGrad,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.white,
                              width: 1.15,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x480E1E2E),
                                blurRadius: 6,
                                offset: Offset(1, 2.5),
                              ),
                            ],
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                              width: (tagW - 9).clamp(24.0, 44.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  // Eyelet hole
                                  Container(
                                    width: 6.5,
                                    height: 6.5,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF6FBF8),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: inkColor.withOpacity(0.45),
                                        width: 0.9,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  CustomPaint(
                                    size: Size(
                                      compact ? 11 : 13,
                                      compact ? 8 : 9.5,
                                    ),
                                    painter: _VectorCrownPainter(
                                      color: inkColor,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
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
                                  const SizedBox(height: 3),
                                  SizedBox(
                                    width: double.infinity,
                                    height: compact ? 10 : 12,
                                    child: CustomPaint(
                                      painter: _VectorBarcodePainter(
                                        color: inkColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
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
        final h = constraints.maxHeight;
        final radius = BorderRadius.circular(compact ? 14 : 17);
        return Container(
          key: const ValueKey('payment-creatine-row'),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: const Color(0xFF2A3A2D), width: 1.2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x99000000),
                blurRadius: 9,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              // Left Payment Due crimson action zone
              Expanded(
                flex: 44,
                child: SpringTapCard(
                  onTap: onTapPayment,
                  borderRadius: BorderRadius.horizontal(
                    left: Radius.circular(compact ? 14 : 17),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: const ValueKey('payment-due-action'),
                      onTap: onTapPayment,
                      child: Container(
                        height: h,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFFFF3652),
                              Color(0xFFE0102E),
                              Color(0xFFB5081E),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        padding: EdgeInsets.fromLTRB(
                          compact ? 6 : 8,
                          compact ? 3 : 4,
                          compact ? 4 : 6,
                          compact ? 3 : 4,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: compact ? 30 : 36,
                              height: compact ? 30 : 36,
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
                                    ? const Color(0xFFDA1232)
                                    : MemberTheme.emerald,
                                size: compact ? 18 : 22,
                              ),
                            ),
                            SizedBox(width: compact ? 5 : 7),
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
                                            fontSize: compact ? 8.2 : 9.2,
                                            height: 1,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        if (paymentIsDue) ...[
                                          const SizedBox(width: 3),
                                          Icon(
                                            Icons.warning_rounded,
                                            color: const Color(0xFFFFD83B),
                                            size: compact ? 9.5 : 11,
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
                                        fontSize: compact ? 18.0 : 21.5,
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
                                          size: compact ? 8.0 : 9.0,
                                        ),
                                        const SizedBox(width: 2.5),
                                        Text(
                                          '${member.daysRemaining} Days Left',
                                          maxLines: 1,
                                          style: TextStyle(
                                            color: Colors.white.withOpacity(
                                              0.95,
                                            ),
                                            fontSize: compact ? 7.8 : 8.8,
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
                            const SizedBox(width: 3),
                            Container(
                              width: compact ? 17 : 20,
                              height: compact ? 17 : 20,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.chevron_right_rounded,
                                color: const Color(0xFFC80C2C),
                                size: compact ? 13 : 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                width: 1,
                height: h,
                color: const Color(0xFFC6FF32).withOpacity(0.28),
              ),
              // Right Digital Payment UPI Cashback emerald offer zone
              Expanded(
                flex: 56,
                child: SpringTapCard(
                  onTap: onTapPromo,
                  borderRadius: BorderRadius.horizontal(
                    right: Radius.circular(compact ? 14 : 17),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: const ValueKey('payment-shaker-offer'),
                      onTap: onTapPromo,
                      child: Container(
                        height: h,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFF17360F),
                              Color(0xFF102A0C),
                              Color(0xFF071307),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        padding: EdgeInsets.fromLTRB(
                          compact ? 6 : 8,
                          compact ? 2.5 : 3.5,
                          compact ? 4 : 5,
                          compact ? 2 : 3,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 54,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      member.paymentOfferLead,
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: compact ? 8.8 : 10.0,
                                        height: 1.0,
                                        fontWeight: FontWeight.w800,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                    const SizedBox(height: 1.5),
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: compact ? 5 : 6.5,
                                        vertical: compact ? 1.5 : 2.0,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFFFFEA47),
                                            Color(0xFFFFC814),
                                          ],
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                        ),
                                        borderRadius: BorderRadius.circular(5),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0x33000000),
                                            blurRadius: 2.5,
                                            offset: Offset(0, 1),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        member.paymentOfferHighlight,
                                        maxLines: 1,
                                        style: TextStyle(
                                          color: const Color(0xFF10151C),
                                          fontSize: compact ? 10.8 : 12.6,
                                          height: 1.0,
                                          fontWeight: FontWeight.w900,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 1.5),
                                    Text(
                                      'on Digital Payment',
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.95),
                                        fontSize: compact ? 7.6 : 8.6,
                                        height: 1.0,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            Expanded(
                              flex: 46,
                              child: Stack(
                                fit: StackFit.expand,
                                clipBehavior: Clip.none,
                                children: [
                                  Positioned(
                                    top: -2,
                                    bottom: h * 0.30,
                                    left: -2,
                                    right: -4,
                                    child: IgnorePointer(
                                      child: Image.asset(
                                        'assets/material_pack/inbox/PulseVault/upi_phone_coins_cutout.png',
                                        fit: BoxFit.contain,
                                        alignment: Alignment.centerRight,
                                        filterQuality: FilterQuality.high,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: 0,
                                    bottom: 1,
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: compact ? 5.5 : 7,
                                        vertical: compact ? 1.8 : 2.2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(10),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0x38000000),
                                            blurRadius: 3,
                                            offset: Offset(0, 1),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            member.paymentOfferTail,
                                            maxLines: 1,
                                            style: TextStyle(
                                              color: const Color(0xFF0A1E12),
                                              fontSize: compact ? 7.6 : 8.6,
                                              height: 1,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          const SizedBox(width: 1),
                                          Icon(
                                            Icons.chevron_right_rounded,
                                            color: const Color(0xFF0A1E12),
                                            size: compact ? 9.5 : 11,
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
            ],
          ),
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
        horizontal: compact ? 7 : 9,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF141D15), Color(0xFF0C120D)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2A3A2D), width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 7,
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
                color: const Color(0xFF3A4A3D),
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
          SizedBox(height: compact ? 2 : 3),
          Container(
            height: compact ? 7.5 : 8.5,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFF1C271D),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF33452F), width: 0.7),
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
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFFE6FF8A),
                        Color(0xFFC6FF32),
                        Color(0xFF7BD40A),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.horizontal(
                      left: Radius.circular(20),
                      right: Radius.circular(20),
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
    final radius = BorderRadius.circular(widget.compact ? 14 : 17);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          key: const ValueKey('promo-carousel-dots'),
          height: widget.compact ? 8.5 : 10.5,
          child: Row(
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
                    width: _index == i ? 14 : 5.0,
                    height: 5.0,
                    decoration: BoxDecoration(
                      color: _index == i
                          ? MemberTheme.neon
                          : Colors.white.withOpacity(0.24),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 2.5),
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
              borderRadius: radius,
              child: Material(
                color: Colors.transparent,
                borderRadius: radius,
                child: InkWell(
                  key: const ValueKey('whey-offer-preview'),
                  borderRadius: radius,
                  onTap: () => widget.onTapSlide(slide),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final w = box.maxWidth;
                      final h = box.maxHeight;
                      return AnimatedSwitcher(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        child: Container(
                          key: ValueKey('promo-slide-${slide.id}'),
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFF18240F),
                                Color(0xFF0D1608),
                                Color(0xFF070C06),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: radius,
                            border: Border.all(
                              color: MemberTheme.neon.withOpacity(0.36),
                              width: 1.1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.55),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              // One lime light source keeps the black glass
                              // from reading as a flat rectangle.
                              Positioned(
                                left: -w * 0.22,
                                top: -h * 1.2,
                                width: w * 0.8,
                                height: h * 2.6,
                                child: IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: RadialGradient(
                                        colors: [
                                          MemberTheme.neon.withOpacity(0.18),
                                          MemberTheme.neon.withOpacity(0.0),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // Hero product sits between the copy and the
                              // offer column, so nothing is ever printed on
                              // top of the artwork.
                              Positioned(
                                left: w * 0.38,
                                right: w * 0.30,
                                top: -h * 0.16,
                                bottom: -h * 0.12,
                                child: IgnorePointer(
                                  child: ArtworkEntrance(
                                    motion: 2,
                                    child: Image.asset(
                                      slide.campaign.thumbAsset ??
                                          slide.campaign.asset,
                                      fit: BoxFit.contain,
                                      alignment: Alignment.center,
                                      filterQuality: FilterQuality.high,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                        stops: const [0.0, 0.34, 0.58, 1.0],
                                        colors: [
                                          const Color(0xFF10190A)
                                              .withOpacity(0.97),
                                          const Color(0xFF10190A)
                                              .withOpacity(0.72),
                                          const Color(0xFF10190A)
                                              .withOpacity(0.0),
                                          const Color(0xFF10190A)
                                              .withOpacity(0.0),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    flex: 40,
                                    child: Padding(
                                      padding: EdgeInsets.fromLTRB(
                                        widget.compact ? 8 : 10,
                                        widget.compact ? 5 : 6,
                                        2,
                                        widget.compact ? 5 : 6,
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              slide.brand,
                                              maxLines: 1,
                                              style: TextStyle(
                                                color: Colors.white70,
                                                fontSize: widget.compact
                                                    ? 7.4
                                                    : 8.4,
                                                height: 1,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.4,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            for (final line
                                                in slide.id ==
                                                        'mb-performance-30'
                                                    ? const [
                                                        'PERFORMANCE',
                                                        'SERIES',
                                                      ]
                                                    : [slide.title])
                                              Text(
                                                line,
                                                maxLines: 1,
                                                style: TextStyle(
                                                  color: MemberTheme.neon,
                                                  fontSize: widget.compact
                                                      ? 14.0
                                                      : 16.0,
                                                  height: 0.98,
                                                  fontWeight: FontWeight.w900,
                                                  fontStyle: FontStyle.italic,
                                                  letterSpacing: -0.3,
                                                ),
                                              ),
                                            const SizedBox(height: 2.5),
                                            Text(
                                              slide.features.join(' • '),
                                              maxLines: 1,
                                              style: TextStyle(
                                                color: Colors.white.withOpacity(
                                                  0.72,
                                                ),
                                                fontSize: widget.compact
                                                    ? 6.8
                                                    : 7.6,
                                                height: 1,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const Spacer(flex: 30),
                                  Expanded(
                                    flex: 30,
                                    child: Padding(
                                      padding: EdgeInsets.fromLTRB(
                                        2,
                                        widget.compact ? 4 : 5,
                                        widget.compact ? 6 : 8,
                                        widget.compact ? 4 : 5,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Flexible(
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                gradient: const LinearGradient(
                                                  colors: [
                                                    Color(0xFFFFF468),
                                                    Color(0xFFFFD816),
                                                    Color(0xFFFFB200),
                                                  ],
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(9),
                                                border: Border.all(
                                                  color: const Color(
                                                    0xFFFFFBC8,
                                                  ),
                                                  width: 0.9,
                                                ),
                                                boxShadow: const [
                                                  BoxShadow(
                                                    color: Color(0x66000000),
                                                    blurRadius: 5,
                                                    offset: Offset(0, 1.5),
                                                  ),
                                                ],
                                              ),
                                              child: FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                      slide.badgeTop,
                                                      style: const TextStyle(
                                                        color: Color(
                                                          0xFF141108,
                                                        ),
                                                        fontSize: 7.0,
                                                        height: 0.95,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                      ),
                                                    ),
                                                    Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .end,
                                                      children: [
                                                        Text(
                                                          slide.badgeValue,
                                                          style:
                                                              const TextStyle(
                                                                color: Color(
                                                                  0xFF141108,
                                                                ),
                                                                fontSize: 16.0,
                                                                height: 0.92,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w900,
                                                              ),
                                                        ),
                                                        const SizedBox(
                                                          width: 1,
                                                        ),
                                                        Text(
                                                          slide.badgeBottom,
                                                          style:
                                                              const TextStyle(
                                                                color: Color(
                                                                  0xFF141108,
                                                                ),
                                                                fontSize: 7.0,
                                                                height: 1.0,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w900,
                                                              ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 2.5),
                                          Container(
                                            height: (h * 0.26).clamp(
                                              14.0,
                                              19.0,
                                            ),
                                            padding: EdgeInsets.symmetric(
                                              horizontal: widget.compact
                                                  ? 6
                                                  : 8,
                                            ),
                                            decoration: BoxDecoration(
                                              color: MemberTheme.neon,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              boxShadow: const [
                                                BoxShadow(
                                                  color: Color(0x40000000),
                                                  blurRadius: 3.5,
                                                  offset: Offset(0, 1.2),
                                                ),
                                              ],
                                            ),
                                            child: Center(
                                              child: FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                      slide.ctaLabel,
                                                      maxLines: 1,
                                                      style: TextStyle(
                                                        color: const Color(
                                                          0xFF0B1207,
                                                        ),
                                                        fontSize: widget.compact
                                                            ? 8.2
                                                            : 9.2,
                                                        height: 1,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 1.5),
                                                    Icon(
                                                      Icons
                                                          .chevron_right_rounded,
                                                      color: const Color(
                                                        0xFF0B1207,
                                                      ),
                                                      size: widget.compact
                                                          ? 10.5
                                                          : 12.5,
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
                                ],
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
      ],
    );
  }
}
