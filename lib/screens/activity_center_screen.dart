import 'package:flutter/material.dart';

import '../data/gym_activity.dart';
import '../data/gym_activity_store.dart';
import '../data/sample_member.dart';
import '../theme/member_theme.dart';
import '../widgets/workout_session_controls.dart';

class ActivityCenterScreen extends StatefulWidget {
  const ActivityCenterScreen({
    required this.member,
    this.initialTabIndex = 0,
    super.key,
  });

  final MemberSample member;
  final int initialTabIndex;

  @override
  State<ActivityCenterScreen> createState() => _ActivityCenterScreenState();
}

class _ActivityCenterScreenState extends State<ActivityCenterScreen>
    with SingleTickerProviderStateMixin {
  final GymActivityStore _store = GymActivityStore.instance;
  late final TabController _tabs;
  String _timelineFilter = 'All';

  @override
  void initState() {
    super.initState();
    final initial = widget.initialTabIndex.clamp(0, 3).toInt();
    _tabs = TabController(length: 4, vsync: this, initialIndex: initial);
    _store.addListener(_handleStoreChanged);
  }

  @override
  void dispose() {
    _store.removeListener(_handleStoreChanged);
    _tabs.dispose();
    super.dispose();
  }

  void _handleStoreChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MemberTheme.canvas,
      appBar: AppBar(
        backgroundColor: MemberTheme.surface,
        foregroundColor: MemberTheme.ink,
        elevation: 0,
        titleSpacing: 16,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Activity Center',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            Text(
              'Member journey · Gym operations',
              style: TextStyle(
                fontSize: 10,
                color: MemberTheme.muted,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            alignment: Alignment.center,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: MemberTheme.raised,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: MemberTheme.glassEdge),
              ),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                child: Text(
                  'DEMO',
                  style: TextStyle(
                    color: MemberTheme.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: MemberTheme.emeraldDeep,
          unselectedLabelColor: MemberTheme.muted,
          indicatorColor: MemberTheme.emerald,
          indicatorWeight: 2.5,
          labelStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
          tabs: const [
            Tab(text: 'Member Journey'),
            Tab(text: 'Gym Timeline'),
            Tab(text: 'Incidents'),
            Tab(text: 'Admin'),
          ],
        ),
      ),
      body: Column(
        children: [
          _demoNotice(),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _memberJourney(),
                _gymTimeline(),
                _incidentPanel(),
                _adminPanel(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _demoNotice() => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        color: MemberTheme.raised,
        child: const Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 13,
              color: MemberTheme.muted,
            ),
            SizedBox(width: 6),
            Expanded(
              child: Text(
                'Sample activity data · Live API is not connected',
                style: TextStyle(
                  color: MemberTheme.muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _memberJourney() {
    if (!_store.memberTimelineEnabled) {
      return _pageMessage(
        Icons.visibility_off_outlined,
        'Member timeline is hidden',
        'An administrator has hidden this view in the local demo settings.',
      );
    }

    final visits = _store.memberVisitsFor(widget.member.memberId);
    final sessions = visits.fold<int>(
      0,
      (total, visit) => total + visit.sessions.length,
    );
    final workoutMinutes = visits.fold<int>(0, (total, visit) {
      return total + visit.sessions.fold<int>(0, (sum, session) {
        return sum + (session.duration?.inMinutes ?? 0);
      });
    });

    if (visits.isEmpty) {
      return ListView(
        key: const ValueKey('activity-member-journey-list'),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: [
          _memberHeader(),
          const SizedBox(height: 10),
          _visitActionCard(),
          const SizedBox(height: 10),
          WorkoutSessionControls(member: widget.member),
          const SizedBox(height: 10),
          _emptyState(
            Icons.history_rounded,
            'No visit history yet',
            'A visit starts only when a check-in is recorded. A workout is optional.',
          ),
        ],
      );
    }

    return ListView(
      key: const ValueKey('activity-member-journey-list'),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      children: [
        _memberHeader(),
        const SizedBox(height: 10),
        _visitActionCard(),
        const SizedBox(height: 10),
        WorkoutSessionControls(member: widget.member),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _summaryMetric(
                visits.length.toString(),
                'Visits',
                Icons.door_front_door_rounded,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _summaryMetric(
                sessions.toString(),
                'Sessions',
                Icons.fitness_center_rounded,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _summaryMetric(
                '${workoutMinutes}m',
                'Workout',
                Icons.timer_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _sectionTitle('Visit history', 'Each visit has its own record'),
        const SizedBox(height: 8),
        for (var index = 0; index < visits.length; index++) ...[
          _visitCard(visits[index], index),
          const SizedBox(height: 10),
        ],
        _sectionTitle('Tracking rules', 'What the system never assumes'),
        const SizedBox(height: 8),
        _ruleTile(
          Icons.fitness_center_rounded,
          'Check-in does not start a workout',
          'A visit can contain zero, one or multiple workout sessions.',
        ),
        _ruleTile(
          Icons.logout_rounded,
          'No exit signal means no confirmed checkout',
          'Inactivity, payment or workout completion never creates a false exit time.',
        ),
        _ruleTile(
          Icons.link_rounded,
          'Other members stay separate',
          'Ankit Sharma’s payment appears in the Gym Timeline, not Ashwani’s member journey.',
        ),
      ],
    );
  }

  Widget _memberHeader() => _surface(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: MemberTheme.mint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.person_rounded,
                color: MemberTheme.emeraldDeep,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.member.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: MemberTheme.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${widget.member.memberId} · ${widget.member.plan}',
                    style: const TextStyle(
                      color: MemberTheme.muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const Text(
              '29 NOV',
              style: TextStyle(
                color: MemberTheme.muted,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );

  Widget _summaryMetric(String value, String label, IconData icon) => _surface(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 5),
        child: Column(
          children: [
            Icon(icon, color: MemberTheme.emerald, size: 16),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                color: MemberTheme.ink,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              label,
              style: const TextStyle(color: MemberTheme.muted, fontSize: 9),
            ),
          ],
        ),
      );

  Widget _visitActionCard() {
    final visit = _store.currentVisitFor(widget.member.memberId);
    final session = _store.activeWorkoutFor(widget.member.memberId);
    return _surface(
      key: const ValueKey('current-visit-actions'),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.door_front_door_rounded,
                color: MemberTheme.emerald,
                size: 18,
              ),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'Gym visit status',
                  style: TextStyle(
                    color: MemberTheme.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _statusTag(
                visit == null ? 'NO ACTIVE VISIT' : 'EXIT NOT RECORDED',
                visit == null ? MemberTheme.muted : MemberTheme.amber,
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            visit == null
                ? 'No open visit is recorded for this member.'
                : 'Visit ${visit.id} · Started ${formatActivityTime(visit.startedAt)}',
            style: const TextStyle(
              color: MemberTheme.muted,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 8),
          if (visit == null)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const ValueKey('member-checkin-action'),
                onPressed: () {
                  final created = _store.startVisit(
                    memberId: widget.member.memberId,
                    memberName: widget.member.name,
                  );
                  if (created) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Demo visit check-in recorded'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.login_rounded, size: 16),
                label: const Text('Record demo check-in'),
              ),
            )
          else ...[
            if (session != null)
              _softNotice(
                'Workout session is active',
                'Checking out now will mark this session as interrupted, not completed.',
                icon: Icons.pause_circle_outline_rounded,
              ),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const ValueKey('member-checkout-action'),
                onPressed: () {
                  final completed = _store.checkOutMember(
                    memberId: widget.member.memberId,
                    memberName: widget.member.name,
                  );
                  if (completed) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Demo visit check-out recorded'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.logout_rounded, size: 16),
                label: const Text('Record demo check-out'),
              ),
            ),
          ],
          const SizedBox(height: 4),
          const Text(
            'A visit does not create a workout automatically. No exit is inferred from inactivity.',
            style: TextStyle(
              color: MemberTheme.mutedSoft,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  Widget _visitCard(MemberVisitRecord visit, int index) {
    final exitConfirmed = visit.exitConfirmed && visit.endedAt != null;
    return _surface(
      key: ValueKey('visit-${visit.id}'),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Visit #${index + 1} · ${formatActivityTime(visit.startedAt)}',
                  style: const TextStyle(
                    color: MemberTheme.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _statusTag(
                exitConfirmed ? 'Completed' : 'Exit not recorded',
                exitConfirmed ? MemberTheme.emerald : MemberTheme.amber,
              ),
            ],
          ),
          const SizedBox(height: 9),
          _timelineLine(
            Icons.login_rounded,
            'Check-in',
            '${formatActivityTime(visit.startedAt)} · ${visit.entrySource}',
            MemberTheme.emerald,
          ),
          for (final session in visit.sessions) ...[
            const SizedBox(height: 7),
            _sessionCard(session),
          ],
          for (final event in visit.events.where(
            (event) => event.category == ActivityCategory.finance,
          )) ...[
            const SizedBox(height: 7),
            _timelineLine(
              Icons.account_balance_wallet_rounded,
              event.title,
              '${formatActivityTime(event.occurredAt)} · ${event.contextDetail}',
              MemberTheme.skyInk,
            ),
          ],
          for (final event in visit.events.where(
            (event) => event.title == 'Check-out',
          )) ...[
            const SizedBox(height: 7),
            _timelineLine(
              Icons.logout_rounded,
              'Check-out',
              '${formatActivityTime(event.occurredAt)} · ${visit.exitSource ?? 'Exit recorded'}',
              MemberTheme.emerald,
            ),
          ],
          if (!exitConfirmed) ...[
            const SizedBox(height: 8),
            _softNotice(
              'Exit time is unknown',
              'No verified exit event is recorded. The app will not infer checkout from inactivity or workout end.',
              icon: Icons.help_outline_rounded,
            ),
          ],
          if (visit.sessions.isEmpty) ...[
            const SizedBox(height: 8),
            _softNotice(
              'No workout session recorded',
              'The member visit is valid even when no workout is started.',
              icon: Icons.fitness_center_rounded,
            ),
          ],
          const SizedBox(height: 7),
          Text(
            'Visit ID · ${visit.id}',
            style: const TextStyle(
              color: MemberTheme.mutedSoft,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sessionCard(WorkoutSessionRecord session) => Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: MemberTheme.lavender.withOpacity(0.48),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: MemberTheme.glassEdge),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.fitness_center_rounded,
              color: MemberTheme.holiday,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.title,
                    style: const TextStyle(
                      color: MemberTheme.ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${formatActivityTime(session.startedAt)} – ${session.endedAt == null ? 'In progress' : formatActivityTime(session.endedAt!)} · ${session.duration?.inMinutes ?? 0} min',
                    style: const TextStyle(
                      color: MemberTheme.muted,
                      fontSize: 9,
                    ),
                  ),
                  Text(
                    'Source · ${session.source}',
                    style: const TextStyle(
                      color: MemberTheme.muted,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
            _statusTag(
              switch (session.status) {
                WorkoutSessionStatus.active => 'Active',
                WorkoutSessionStatus.paused => 'Paused',
                WorkoutSessionStatus.completed => 'Done',
                WorkoutSessionStatus.interrupted => 'Interrupted',
              },
              switch (session.status) {
                WorkoutSessionStatus.active => MemberTheme.emerald,
                WorkoutSessionStatus.paused => MemberTheme.amber,
                WorkoutSessionStatus.completed => MemberTheme.muted,
                WorkoutSessionStatus.interrupted => MemberTheme.rose,
              },
            ),
          ],
        ),
      );

  Widget _gymTimeline() {
    if (!_store.gymTimelineEnabled) {
      return _pageMessage(
        Icons.visibility_off_outlined,
        'Gym timeline is hidden',
        'An administrator has hidden this view in the local demo settings.',
      );
    }

    final filters = <String, ActivityCategory?>{
      'All': null,
      'Members': ActivityCategory.member,
      'Sessions': ActivityCategory.workout,
      'Staff': ActivityCategory.staff,
      'Finance': ActivityCategory.finance,
      'Facility': ActivityCategory.facility,
      'Info': ActivityCategory.information,
    };
    final events = _store.events.where((event) {
      final selected = filters[_timelineFilter];
      return selected == null || event.category == selected;
    }).toList()
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final filter in filters.keys) ...[
                  Padding(
                    padding: const EdgeInsets.only(right: 5),
                    child: ChoiceChip(
                      key: ValueKey('timeline-filter-$filter'),
                      label: Text(filter),
                      selected: _timelineFilter == filter,
                      onSelected: (_) =>
                          setState(() => _timelineFilter = filter),
                      selectedColor: MemberTheme.mint,
                      backgroundColor: MemberTheme.surface,
                      side: const BorderSide(color: MemberTheme.glassEdge),
                      labelStyle: TextStyle(
                        color: _timelineFilter == filter
                            ? MemberTheme.emeraldDeep
                            : MemberTheme.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 7),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Gym-wide activity · 29 Nov 2026',
                  style: TextStyle(
                    color: MemberTheme.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${events.length} events',
                style: const TextStyle(
                  color: MemberTheme.muted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: events.isEmpty
              ? _emptyState(
                  Icons.filter_alt_off_rounded,
                  'No matching events',
                  'Change the filter to view other activity.',
                )
              : ListView.separated(
                  key: const ValueKey('activity-gym-timeline-list'),
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                  itemCount: events.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: MemberTheme.glassEdge),
                  itemBuilder: (context, index) => _eventRow(events[index]),
                ),
        ),
      ],
    );
  }

  Widget _eventRow(GymActivityEvent event) {
    final color = priorityColor(event.priority);
    return Container(
      key: ValueKey('event-${event.id}'),
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 48,
            child: Text(
              formatActivityTime(event.occurredAt),
              style: const TextStyle(
                color: MemberTheme.muted,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(event.icon, color: color, size: 17),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: const TextStyle(
                    color: MemberTheme.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  event.detail,
                  style: const TextStyle(
                    color: MemberTheme.muted,
                    fontSize: 10,
                  ),
                ),
                if (event.actor != null)
                  Text(
                    'By ${event.actor}',
                    style: const TextStyle(
                      color: MemberTheme.mutedSoft,
                      fontSize: 9,
                    ),
                  ),
                if (event.location != null || event.source != null)
                  Text(
                    [
                      if (event.location != null) event.location!,
                      if (event.source != null) event.source!,
                    ].join(' · '),
                    style: const TextStyle(
                      color: MemberTheme.mutedSoft,
                      fontSize: 9,
                    ),
                  ),
              ],
            ),
          ),
          _statusTag(
            activityCategoryLabel(event.category),
            MemberTheme.muted,
          ),
        ],
      ),
    );
  }

  Widget _incidentPanel() => ListView(
        key: const ValueKey('activity-incidents-list'),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: [
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const ValueKey('report-incident-open'),
              onPressed: _reportIncident,
              icon: const Icon(Icons.add_alert_rounded, size: 17),
              label: const Text('Report an incident'),
              style: FilledButton.styleFrom(
                backgroundColor: MemberTheme.emeraldDeep,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 11),
              ),
            ),
          ),
          const SizedBox(height: 9),
          _softNotice(
            'Acknowledged ≠ Resolved',
            'A report remains open until an authorized person records a resolution note. Critical alerts stay prominent until resolved.',
            icon: Icons.info_outline_rounded,
          ),
          const SizedBox(height: 10),
          for (final incident in _store.incidents) ...[
            _incidentCard(incident),
            const SizedBox(height: 10),
          ],
        ],
      );

  Widget _incidentCard(IncidentRecord incident) {
    final tone = priorityColor(incident.priority);
    return _surface(
      key: ValueKey('incident-${incident.id}'),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  incident.title,
                  style: const TextStyle(
                    color: MemberTheme.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _statusTag(priorityLabel(incident.priority), tone),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            incident.description,
            style: const TextStyle(
              color: MemberTheme.muted,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            '${incident.location} · ${incident.id}',
            style: const TextStyle(
              color: MemberTheme.muted,
              fontSize: 10,
            ),
          ),
          Text(
            'Reported ${formatActivityTime(incident.reportedAt)} by ${incident.reporter}',
            style: const TextStyle(
              color: MemberTheme.muted,
              fontSize: 9,
            ),
          ),
          if (incident.isTrainingScenario) ...[
            const SizedBox(height: 6),
            _statusTag('TRAINING SCENARIO · NOT LIVE', MemberTheme.amber),
          ],
          const SizedBox(height: 10),
          const Divider(height: 1, color: MemberTheme.glassEdge),
          const SizedBox(height: 8),
          for (final entry in incident.history) ...[
            _timelineLine(
              _incidentIcon(entry.status),
              incidentStatusLabel(entry.status),
              '${formatActivityTime(entry.at)} · ${entry.actor}${entry.note == null ? '' : ' · ${entry.note}'}',
              entry.status == IncidentStatus.resolved ||
                      entry.status == IncidentStatus.closed
                  ? MemberTheme.emerald
                  : tone,
            ),
            const SizedBox(height: 6),
          ],
          if (incident.assignedTo != null)
            Text(
              'Assigned to · ${incident.assignedTo!}',
              style: const TextStyle(
                color: MemberTheme.ink,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          if (incident.resolutionNote != null) ...[
            const SizedBox(height: 5),
            _softNotice(
              'Resolution note',
              incident.resolutionNote!,
              icon: Icons.task_alt_rounded,
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _incidentActions(incident),
          ),
        ],
      ),
    );
  }

  Future<void> _reportIncident() async {
    final draft = await showDialog<_IncidentReportDraft>(
      context: context,
      builder: (_) => const _IncidentReportDialog(),
    );
    if (!mounted || draft == null) return;

    final category = switch (draft.type) {
      'Medical / safety' => ActivityCategory.safety,
      'Machine fault' || 'Facility issue' => ActivityCategory.facility,
      'System issue' => ActivityCategory.system,
      _ => ActivityCategory.complaint,
    };
    final priority = draft.type == 'Medical / safety'
        ? ActivityPriority.critical
        : draft.type == 'Machine fault' ||
                draft.type == 'Facility issue' ||
                draft.type == 'System issue'
            ? ActivityPriority.high
            : ActivityPriority.normal;

    _store.reportIncident(
      title: draft.type,
      description: draft.description,
      location: draft.location,
      reporter: 'Demo Manager',
      category: category,
      priority: priority,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Demo incident report created')),
    );
  }

  List<Widget> _incidentActions(IncidentRecord incident) {
    switch (incident.status) {
      case IncidentStatus.reported:
      case IncidentStatus.reopened:
        return [
          _actionButton(
            'Acknowledge',
            Icons.visibility_rounded,
            () => _transitionIncident(
              incident,
              IncidentStatus.acknowledged,
              actor: 'Demo Manager',
            ),
            primary: true,
          ),
        ];
      case IncidentStatus.acknowledged:
        return [
          _actionButton(
            'Assign responder',
            Icons.person_add_alt_1_rounded,
            () => _transitionIncident(
              incident,
              IncidentStatus.assigned,
              actor: 'Demo Manager',
              assignedTo: 'Rakesh · Technician',
            ),
          ),
        ];
      case IncidentStatus.assigned:
        return [
          _actionButton(
            'Start work',
            Icons.play_arrow_rounded,
            () => _transitionIncident(
              incident,
              IncidentStatus.inProgress,
              actor: incident.assignedTo ?? 'Assigned responder',
            ),
            primary: true,
          ),
        ];
      case IncidentStatus.inProgress:
        return [
          _actionButton(
            'Resolve with note',
            Icons.check_circle_outline_rounded,
            () => _resolveIncident(incident),
            primary: true,
          ),
        ];
      case IncidentStatus.resolved:
        return [
          _actionButton(
            'Close case',
            Icons.lock_rounded,
            () => _transitionIncident(
              incident,
              IncidentStatus.closed,
              actor: 'Demo Manager',
            ),
          ),
          _actionButton(
            'Reopen',
            Icons.refresh_rounded,
            () => _transitionIncident(
              incident,
              IncidentStatus.reopened,
              actor: 'Demo Manager',
            ),
          ),
        ];
      case IncidentStatus.closed:
      case IncidentStatus.cancelled:
        return [
          _actionButton(
            'Reopen',
            Icons.refresh_rounded,
            () => _transitionIncident(
              incident,
              IncidentStatus.reopened,
              actor: 'Demo Manager',
            ),
          ),
        ];
    }
  }

  Widget _actionButton(
    String label,
    IconData icon,
    VoidCallback onPressed, {
    bool primary = false,
  }) {
    return primary
        ? FilledButton.tonalIcon(
            onPressed: onPressed,
            icon: Icon(icon, size: 14),
            label: Text(label),
            style: FilledButton.styleFrom(
              foregroundColor: MemberTheme.emeraldDeep,
              backgroundColor: MemberTheme.mint,
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 7,
              ),
              textStyle: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          )
        : OutlinedButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: 14),
            label: Text(label),
            style: OutlinedButton.styleFrom(
              foregroundColor: MemberTheme.ink,
              side: const BorderSide(color: MemberTheme.glassEdge),
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 7,
              ),
              textStyle: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          );
  }

  void _transitionIncident(
    IncidentRecord incident,
    IncidentStatus status, {
    required String actor,
    String? assignedTo,
  }) {
    _store.transitionIncident(
      incidentId: incident.id,
      status: status,
      actor: actor,
      assignedTo: assignedTo,
    );
  }

  Future<void> _resolveIncident(IncidentRecord incident) async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => const _IncidentResolutionDialog(),
    );
    if (!mounted || note == null || note.trim().isEmpty) return;
    _store.transitionIncident(
      incidentId: incident.id,
      status: IncidentStatus.resolved,
      actor: incident.assignedTo ?? 'Demo Manager',
      resolutionNote: note.trim(),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Demo incident marked resolved')),
    );
  }

  Widget _adminPanel() => ListView(
        key: const ValueKey('activity-admin-list'),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: [
          _softNotice(
            'Admin controls · local preview',
            'These switches update this app session only. Backend persistence, authentication and branch policies are not connected.',
            icon: Icons.tune_rounded,
          ),
          const SizedBox(height: 12),
          _sectionTitle(
            'Dashboard contexts',
            'Choose which timelines are available',
          ),
          _settingTile(
            'Member Journey',
            'Member-specific visit and workout history',
            _store.memberTimelineEnabled,
            _store.setMemberTimelineEnabled,
            settingKey: 'setting-member-timeline',
          ),
          _settingTile(
            'Gym Timeline',
            'Branch-wide member, staff and system activity',
            _store.gymTimelineEnabled,
            _store.setGymTimelineEnabled,
            settingKey: 'setting-gym-timeline',
          ),
          const Divider(height: 18, color: MemberTheme.glassEdge),
          _sectionTitle(
            'Event display',
            'Turning a category off hides it from the strip, not its audit history',
          ),
          _settingTile(
            'Intelligence Strip',
            'Pause normal events; critical incidents still override',
            _store.stripEnabled,
            _store.setStripEnabled,
            settingKey: 'setting-intelligence-strip',
          ),
          for (final item in _categorySettings)
            _settingTile(
              item.$1,
              item.$2,
              _store.isCategoryEnabled(item.$3),
              (value) => _store.setCategoryEnabled(item.$3, value),
              settingKey: 'setting-category-${item.$3.name}',
              locked: item.$3 == ActivityCategory.safety ||
                  item.$3 == ActivityCategory.system,
            ),
          const Divider(height: 18, color: MemberTheme.glassEdge),
          _sectionTitle(
            'Rotation & advertising',
            'Ads stay inside the P3 information slot',
          ),
          _settingTile(
            'Rotate normal information',
            'Low-priority content only; never rotates over active alerts',
            _store.normalRotationEnabled,
            _store.setNormalRotationEnabled,
            settingKey: 'setting-normal-rotation',
          ),
          _settingTile(
            'Sponsored content',
            'Allowed only as clearly labelled information',
            _store.sponsoredInfoEnabled,
            _store.setSponsoredInfoEnabled,
            settingKey: 'setting-sponsored-info',
          ),
          const SizedBox(height: 8),
          _surface(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Information rotation interval',
                    style: TextStyle(
                      color: MemberTheme.ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                DropdownButton<int>(
                  key: const ValueKey('setting-rotation-interval'),
                  value: _store.rotationSeconds,
                  items: const [5, 10, 15, 20, 30]
                      .map(
                        (seconds) => DropdownMenuItem(
                          value: seconds,
                          child: Text('$seconds sec'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) _store.setRotationSeconds(value);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _softNotice(
            'Safety controls are protected',
            'P0 safety and system monitoring cannot be disabled from this panel. Critical alerts remain prominent until resolved.',
            icon: Icons.shield_outlined,
          ),
          const SizedBox(height: 10),
          _sectionTitle(
            'Role policy',
            'Production permissions must be enforced by the API',
          ),
          _ruleTile(
            Icons.admin_panel_settings_outlined,
            'Developer / Super Admin',
            'Platform event schemas and global defaults.',
          ),
          _ruleTile(
            Icons.workspace_premium_outlined,
            'Owner / Branch Manager',
            'Gym settings, responders and branch incident operations.',
          ),
          _ruleTile(
            Icons.badge_outlined,
            'Trainer / Reception / Maintenance',
            'Only assigned events and actions allowed by role permissions.',
          ),
        ],
      );

  static const _categorySettings =
      <(String, String, ActivityCategory)>[
    (
      'Member activity',
      'Check-in, check-out and visit presence',
      ActivityCategory.member,
    ),
    (
      'Workout & sessions',
      'Self workout, PT and group sessions',
      ActivityCategory.workout,
    ),
    (
      'Payments & finance',
      'Received, due, failed and refunded payments',
      ActivityCategory.finance,
    ),
    (
      'Trainer & staff',
      'Shift, attendance and duty events',
      ActivityCategory.staff,
    ),
    (
      'Equipment & facility',
      'Machine faults and maintenance',
      ActivityCategory.facility,
    ),
    (
      'Incidents & safety',
      'Medical, injury, fire and SOS · Always on',
      ActivityCategory.safety,
    ),
    (
      'Complaints & service',
      'Member complaints and service issues',
      ActivityCategory.complaint,
    ),
    (
      'Information & ads',
      'Announcements, tips and sponsored offers',
      ActivityCategory.information,
    ),
    (
      'System & IoT',
      'Device offline, sync and access control · Always on',
      ActivityCategory.system,
    ),
  ];

  Widget _settingTile(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged, {
    required String settingKey,
    bool locked = false,
  }) {
    return SwitchListTile.adaptive(
      key: ValueKey(settingKey),
      value: value,
      onChanged: locked ? null : onChanged,
      activeColor: MemberTheme.emerald,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      dense: true,
      title: Text(
        title,
        style: const TextStyle(
          color: MemberTheme.ink,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        locked ? '$subtitle · Locked on' : subtitle,
        style: const TextStyle(
          color: MemberTheme.muted,
          fontSize: 9,
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: MemberTheme.ink,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              color: MemberTheme.muted,
              fontSize: 9,
            ),
          ),
        ],
      );

  Widget _timelineLine(
    IconData icon,
    String title,
    String detail,
    Color color,
  ) =>
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 15),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: MemberTheme.ink,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  detail,
                  style: const TextStyle(
                    color: MemberTheme.muted,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
        ],
      );

  Widget _ruleTile(IconData icon, String title, String detail) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: MemberTheme.emerald, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: MemberTheme.ink,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    detail,
                    style: const TextStyle(
                      color: MemberTheme.muted,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _softNotice(
    String title,
    String detail, {
    IconData icon = Icons.info_outline_rounded,
  }) =>
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: MemberTheme.raised,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: MemberTheme.glassEdge),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: MemberTheme.emeraldDeep, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: MemberTheme.ink,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: const TextStyle(
                      color: MemberTheme.muted,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _statusTag(String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: color.withOpacity(0.18)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      );

  Widget _surface({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(10),
    Key? key,
  }) =>
      Container(
        key: key,
        padding: padding,
        decoration: BoxDecoration(
          color: MemberTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: MemberTheme.glassEdge),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A123D2B),
              blurRadius: 5,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: child,
      );

  Widget _pageMessage(IconData icon, String title, String detail) => ListView(
        padding: const EdgeInsets.all(16),
        children: [_messageCard(icon, title, detail)],
      );

  Widget _emptyState(IconData icon, String title, String detail) => Padding(
        padding: const EdgeInsets.all(16),
        child: _messageCard(icon, title, detail),
      );

  Widget _messageCard(IconData icon, String title, String detail) => _surface(
        child: Column(
          children: [
            Icon(icon, color: MemberTheme.muted, size: 26),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                color: MemberTheme.ink,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: MemberTheme.muted,
                fontSize: 10,
              ),
            ),
          ],
        ),
      );

  IconData _incidentIcon(IncidentStatus status) {
    switch (status) {
      case IncidentStatus.reported:
        return Icons.report_gmailerrorred_rounded;
      case IncidentStatus.acknowledged:
        return Icons.visibility_rounded;
      case IncidentStatus.assigned:
        return Icons.person_add_alt_1_rounded;
      case IncidentStatus.inProgress:
        return Icons.build_circle_outlined;
      case IncidentStatus.resolved:
        return Icons.task_alt_rounded;
      case IncidentStatus.closed:
        return Icons.lock_rounded;
      case IncidentStatus.reopened:
        return Icons.refresh_rounded;
      case IncidentStatus.cancelled:
        return Icons.cancel_outlined;
    }
  }
}


class _IncidentReportDraft {
  const _IncidentReportDraft({
    required this.type,
    required this.description,
    required this.location,
  });

  final String type;
  final String description;
  final String location;
}

class _IncidentReportDialog extends StatefulWidget {
  const _IncidentReportDialog();

  @override
  State<_IncidentReportDialog> createState() => _IncidentReportDialogState();
}

class _IncidentReportDialogState extends State<_IncidentReportDialog> {
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  String _selectedType = 'Machine fault';

  @override
  void dispose() {
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _submit() {
    final description = _descriptionController.text.trim();
    final location = _locationController.text.trim();
    if (description.isEmpty || location.isEmpty) return;
    Navigator.of(context).pop(
      _IncidentReportDraft(
        type: _selectedType,
        description: description,
        location: location,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      actionsOverflowDirection: VerticalDirection.down,
      actionsOverflowButtonSpacing: 8,
      title: const Text('Report an incident'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              value: _selectedType,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Incident type'),
              items: const [
                'Machine fault',
                'Medical / safety',
                'Facility issue',
                'Member complaint',
                'System issue',
              ]
                  .map(
                    (value) => DropdownMenuItem(
                      value: value,
                      child: Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _selectedType = value);
              },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _descriptionController,
              key: const ValueKey('report-incident-description'),
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'What happened?',
                hintText: 'Describe the issue',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _locationController,
              key: const ValueKey('report-incident-location'),
              decoration: const InputDecoration(
                labelText: 'Location',
                hintText: 'Zone / floor / machine',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Local demo only. Medical reports are not sent to emergency services.',
              style: TextStyle(
                color: MemberTheme.muted,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('report-incident-save'),
          onPressed: _submit,
          child: const Text('Create report'),
        ),
      ],
    );
  }
}

class _IncidentResolutionDialog extends StatefulWidget {
  const _IncidentResolutionDialog();

  @override
  State<_IncidentResolutionDialog> createState() =>
      _IncidentResolutionDialogState();
}

class _IncidentResolutionDialogState extends State<_IncidentResolutionDialog> {
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _confirm() {
    final note = _noteController.text.trim();
    if (note.isEmpty) return;
    Navigator.of(context).pop(note);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Confirm resolution'),
      content: TextField(
        controller: _noteController,
        key: const ValueKey('resolution-note-input'),
        minLines: 2,
        maxLines: 4,
        decoration: const InputDecoration(
          labelText: 'Resolution note (required)',
          hintText: 'What was fixed and who verified it?',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('confirm-resolution'),
          onPressed: _confirm,
          child: const Text('Confirm resolution'),
        ),
      ],
    );
  }
}

