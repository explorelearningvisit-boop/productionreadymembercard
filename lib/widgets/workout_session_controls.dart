import 'package:flutter/material.dart';

import '../data/gym_activity.dart';
import '../data/gym_activity_store.dart';
import '../data/sample_member.dart';
import '../theme/member_theme.dart';

class WorkoutSessionControls extends StatelessWidget {
  const WorkoutSessionControls({required this.member, super.key});

  final MemberSample member;

  @override
  Widget build(BuildContext context) {
    final store = GymActivityStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final visit = store.currentVisitFor(member.memberId);
        final session = store.activeWorkoutFor(member.memberId);
        final canStart = visit != null && session == null;
        final isActive = session?.status == WorkoutSessionStatus.active;
        final isPaused = session?.status == WorkoutSessionStatus.paused;

        return Container(
          key: const ValueKey('workout-session-controls'),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFCFDFF), Color(0xFFEAF1FE)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.white.withOpacity(0.95), width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1E3D6AD6),
                blurRadius: 9,
                offset: Offset(0, 3),
              ),
              BoxShadow(
                color: Color(0xAAFFFFFF),
                blurRadius: 1.5,
                offset: Offset(0, -0.6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: MemberTheme.lavender,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.fitness_center_rounded,
                      color: MemberTheme.holiday,
                      size: 17,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Workout session',
                          style: TextStyle(
                            color: MemberTheme.ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Separate from gym check-in',
                          style: TextStyle(
                            color: MemberTheme.muted,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _statusTag(
                    session == null
                        ? (visit == null ? 'NO ACTIVE VISIT' : 'READY')
                        : isPaused
                            ? 'PAUSED'
                            : isActive
                                ? 'IN PROGRESS'
                                : 'NOT ACTIVE',
                    session == null
                        ? (visit == null
                            ? MemberTheme.amber
                            : MemberTheme.emerald)
                        : isPaused
                            ? MemberTheme.amber
                            : MemberTheme.emerald,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (visit == null) ...[
                const Text(
                  'Check in to a gym visit before starting a workout. A visit can exist without any workout session.',
                  style: TextStyle(
                    color: MemberTheme.muted,
                    fontSize: 10,
                  ),
                ),
              ] else if (session == null) ...[
                Text(
                  'Current visit · ${visit.id} · Exit not recorded',
                  style: const TextStyle(
                    color: MemberTheme.muted,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 7),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const ValueKey('start-workout-action'),
                    onPressed: canStart
                        ? () => store.startWorkout(
                              memberId: member.memberId,
                              memberName: member.name,
                              title: 'Self workout · General session',
                            )
                        : null,
                    icon: const Icon(Icons.play_arrow_rounded, size: 17),
                    label: const Text('Start workout'),
                    style: FilledButton.styleFrom(
                      backgroundColor: MemberTheme.emeraldDeep,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ] else ...[
                Text(
                  '${session.title} · Started ${formatActivityTime(session.startedAt)}',
                  style: const TextStyle(
                    color: MemberTheme.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (isActive)
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const ValueKey('pause-workout-action'),
                          onPressed: () => store.pauseWorkout(
                            memberId: member.memberId,
                            memberName: member.name,
                          ),
                          icon: const Icon(Icons.pause_rounded, size: 16),
                          label: const Text('Pause'),
                        ),
                      ),
                    if (isPaused)
                      Expanded(
                        child: FilledButton.tonalIcon(
                          key: const ValueKey('resume-workout-action'),
                          onPressed: () => store.resumeWorkout(
                            memberId: member.memberId,
                            memberName: member.name,
                          ),
                          icon: const Icon(Icons.play_arrow_rounded, size: 16),
                          label: const Text('Resume'),
                          style: FilledButton.styleFrom(
                            backgroundColor: MemberTheme.mint,
                            foregroundColor: MemberTheme.emeraldDeep,
                          ),
                        ),
                      ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: FilledButton.icon(
                        key: const ValueKey('end-workout-action'),
                        onPressed: () => store.endWorkout(
                          memberId: member.memberId,
                          memberName: member.name,
                        ),
                        icon: const Icon(Icons.stop_rounded, size: 16),
                        label: const Text('End workout'),
                        style: FilledButton.styleFrom(
                          backgroundColor: MemberTheme.emeraldDeep,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Ending a workout does not check the member out of the gym.',
                  style: TextStyle(
                    color: MemberTheme.muted,
                    fontSize: 9,
                  ),
                ),
              ],
              const SizedBox(height: 5),
              const Text(
                'Local demo controls · changes are not synced to a server',
                style: TextStyle(
                  color: MemberTheme.mutedSoft,
                  fontSize: 8,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _statusTag(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 8,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}
