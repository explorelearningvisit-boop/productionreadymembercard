# BAD GYM — Gym Intelligence & Activity System

**Status:** Approved product architecture; Flutter demo implementation added 2026-11-29  
**Visual authority:** Emerald + Pearl master dashboard  
**Working branch:** `grok/purple-neon-member-dashboard`

This specification consolidates the decisions made across the Gym Intelligence Strip, event scenarios, incident handling, Member Journey, Gym Live Timeline, and visit/workout tracking discussions. It is the source of truth for these features; older instructions that put a permanent Freeze card beside a Check-in action in the top row are superseded.

## 1. Product model

BAD GYM has one shared Activity/Event domain and two operational views:

- **Member context:** the selected member's own visit and session journey, relevant transactions and member events, plus explicitly marked branch-wide critical alerts.
- **Owner / Manager context:** the branch's complete chronological operations feed across members, staff, trainers, payments, equipment, tasks, incidents and system devices.

The two contexts must not become two independent event stores. Both are projections of the same gym-scoped event stream, subject to authorization.

The existing compact dashboard remains the visual shell. The two top panels become a **Gym Intelligence Strip**:
- Left: the active visit's Check-in event while a visit is open; otherwise the latest event/action. A P0/P1 alert always takes priority.
- Right: Freeze plan preview during routine activity; switch to useful context — source, actor, status, location, responder, transaction reference or next action — when a P0/P1 alert takes priority.
- Freeze opens a local preview only; it does not submit a request or change membership dates. The full workflow remains unconnected until a verified service exists.
- The member's name, avatar, ID, plan and membership state stay in the Member Intelligence Card below. They must not be repeated above when the active member is already visible.
- The top strip is a live preview, not the complete history. Tapping it opens the relevant timeline or incident detail.
- The left and right panel dimensions remain fixed across event types to avoid layout jumps.

## 2. Locked owner decisions

| Decision | Approved behavior |
|---|---|
| Dashboard context | Member + Owner/Manager |
| Right card | Smart Context; suppress duplicate identity |
| Critical alert | Persistent until resolved (and closed under the applicable workflow) |
| Advertisement | P3 Information slot only |
| Top-left | Event / action |
| Top-right | Context / source / status / next action |
| Main Member Intelligence | Single identity source; no duplicated member cards |
| Visit and workout | Separate records and lifecycles |
| Timelines | Separate Member Journey and Gym Live Timeline views |
| Acknowledgement | Not equivalent to resolution |
| Admin | Category/display controls; Safety/System capture protected |

## 3. Visit, presence and workout are different concepts

### Gym visit
A visit begins when a check-in is explicitly recorded from a verified gate, access device, staff action or member action. A member can have multiple visits in a day. Each visit has its own ID, entry source/time and optional confirmed exit source/time.

### Workout session
A workout is optional and independent of the visit. A visit may contain zero, one or multiple workout sessions. A session starts only when a member, trainer or authorized system action actually records it. Check-in never auto-starts a workout.

A session has its own ID, start/end, source, optional trainer, pause duration and status:
- Active
- Paused
- Completed
- Interrupted

Ending a workout does not end the gym visit. A member may complete a session and remain in the gym, start another session later, make a payment, attend a consultation, or leave later.

### Check-out and uncertain presence
A checkout is confirmed only by an explicit checkout or trusted exit signal. Payment, end-of-workout, inactivity, elapsed time or BLE disappearance must not silently create a verified exit time.

Use distinct presence states:
- Inside — verified entry with no confirmed exit
- Exit — verified checkout
- Stale — last observed presence is old; current presence needs checking
- Unknown / Exit not recorded — no reliable exit signal

If a checkout occurs while a workout is still active/paused, close that session as **Interrupted by checkout**, not Completed. Preserve the original session history.

### Non-workout visits
Member purpose may optionally be recorded (workout, PT, group class, payment, consultation, guest visit, other). Do not require a purpose and do not infer it from a check-in.

## 4. Event taxonomy

Events use a common category, priority, subject, actor/source and timestamp model.

| Category | Example events |
|---|---|
| Member activity | Check-in, check-out, first visit, guest visit, duplicate entry, inactive, reactivated |
| Workout & sessions | Workout started/paused/resumed/completed/interrupted, PT session started/completed/missed, group class |
| Payment & finance | Payment received/due/failed/refunded/partial/disputed, invoice, renewal |
| Membership & plan | Freeze requested/approved/activated/expired, membership expiring/expired, plan upgraded/downgraded/cancelled |
| Trainer & staff | Shift start/end, trainer check-in, leave request, shift change, duty handover |
| Work tasks | Cleaning started/completed, maintenance assigned/completed, inspection, stock task |
| Equipment & facility | Machine fault, out of service, repair, AC/power/water/CCTV/access issue |
| Safety & emergency | Medical emergency report, injury/fall, fire, electrical hazard, SOS, evacuation |
| Complaint & service | Complaint, locker/lost-and-found, machine busy, cleanliness, behavior/safety report |
| System & IoT | Device offline, access failure, sync failure, payment gateway error, backup failure |
| Information & engagement | Announcement, class reminder, challenge, birthday, member milestone |
| Sponsored information | Clearly labelled offer/campaign, sponsor and validity window |

Medical descriptions entered by non-clinical staff are reports, not verified diagnoses. Use phrases such as “Suspected medical emergency — reported” and keep medical confirmation separate.

## 5. Event identities and smart context

Keep these entities distinct:
- **Subject:** person, member, staff member, equipment or system affected by the event.
- **Actor:** person/system that performed the action.
- **Reporter:** person who submitted the report.
- **Assigned responder:** authorized person/team responsible for action.
- **Current dashboard subject:** the member already represented by the main Member Intelligence Card.

The Smart Context renderer chooses only the most useful non-duplicated information. Examples:

| Event | Right-card context |
|---|---|
| Selected member Check-in | Gate / entry source / verification |
| Staff-recorded Check-in | Recorded by / staff identity |
| Payment received | Mode / transaction reference / verification |
| Freeze request | Approval state / requested duration |
| Trainer shift | Shift / on-duty state |
| Machine fault | Equipment / location / repair state |
| Medical report | Affected area / responder state / incident ID |
| Complaint | Case status / assigned manager |
| System error | Device / last sync / affected service |
| Sponsored item | Sponsor / offer validity; visibly marked Sponsored |

If no meaningful context exists, display a truthful fallback. Never fill the card with duplicated name, photo, plan, gender or unrelated information.

## 6. Two timeline projections

### Member Journey
A member profile has one identity record. Its daily journey groups events by Visit ID and nested Session IDs. It shows all visits, workouts, PT sessions, member-linked payments and explicit entry/exit records. Other members' events must not leak into this view.

### Gym Live Timeline
Owner/Manager view shows the whole branch in chronological order. It includes members, trainers, staff, visits, sessions, tasks, payments, facility events, incidents and system events. Filters include date/time, branch, person, event category, priority and status.

The top strip is only a compact preview of this larger feed. It must not attempt to show every event at once or duplicate the entire timeline in horizontal cards.

## 7. Priority and strip behavior

| Priority | Examples | Strip behavior |
|---|---|---|
| P0 Critical | Medical, fire, SOS, immediate safety | Persistent; never displaced by normal events or ads |
| P1 High | Equipment fault, major facility/safety issue | Prominent until acknowledged; then remains in incident workflow/history |
| P2 Normal | Check-in/out, payment, plan, workout, staff activity | Timed rotation / latest relevant event |
| P3 Information | Announcements, tips, sponsored offers | Rotates only in Information slot, only when no higher-priority work needs display |

Use semantic color plus icon and text label; color cannot be the sole signal. Rotation must respect reduced motion and stop while the app is backgrounded. A new P0/P1 alert takes precedence over routine rotation.

## 8. Incident lifecycle and recovery

Lifecycle:
1. Reported
2. Acknowledged
3. Assigned
4. In Progress
5. Resolved (resolution note required)
6. Closed (review/audit complete)

Additional states: Reopened, Cancelled/False Alarm (reason required).

Rules:
- Acknowledgement means a responsible person has seen/accepted the report. It is not resolution.
- P0 remains prominent until a verified resolution is recorded. Closure follows the permitted safety workflow.
- P1 remains prominent until acknowledged, then stays visible in the incident queue until resolved/closed.
- Resolution stores who, when, what changed and a required note/evidence reference.
- Reopening creates a new status history entry; it does not erase the earlier resolution.
- Multiple reports about one underlying issue may be linked/merged, preserving every reporter and timestamp.
- Unacknowledged incidents can escalate to the next configured responder.
- Open incidents must survive staff shift handover.

Emergency UI must not claim that an in-app alert has contacted responders or emergency services unless a real integration confirms delivery. India emergency contact information (e.g. 112) must be presented as an explicit user-initiated action, not a guarantee.

## 9. Admin and developer controls

Separate platform-level controls from Gym/branch controls.

Admin-configurable:
- Intelligence Strip visibility and view availability
- Member Journey and Gym Timeline visibility
- Event categories and display preferences
- P2 rotation interval and ordering
- P3 Information and sponsored campaign enablement/frequency
- Branch routing, recipients and escalation rules
- Role/action permissions
- Notification channels and sound/vibration preferences
- Incident acknowledgement/assignment/resolution policy

Safety and System event capture must not be disabled. A display preference may hide routine categories, but it must not delete event records or stop core safety/system ingestion. Category display OFF is not the same as event-generation OFF.

Production permissions must be enforced server-side. Developer/Super Admin manages platform schemas and global defaults; Gym Owner controls own gym configuration; Branch Manager operates assigned branch; staff/responders see only authorized events and actions.

## 10. Advertising rules

- Ads are P3 only and explicitly labelled Sponsored.
- No ad replaces P0/P1 or an unresolved operational event.
- Ads do not use private medical/incident data for targeting.
- Support campaign validity, branch targeting, frequency caps and impressions/click reporting.
- With no verified destination/campaign data, use a labelled demo preview only.

## 11. Data entities

Recommended persistence entities:
- `gym_visits`
- `workout_sessions`
- `training_sessions`
- `staff_shifts`
- `work_tasks`
- `gym_events`
- `incidents`
- `incident_history`
- `event_deliveries`
- `event_rules`
- `event_preferences`
- `gym_ads`
- `audit_logs`

Events reference IDs (gym, branch, member, visit, session, task, transaction, actor, subject, reporter, assignee). Preserve occurred time separately from server-recorded time. Use immutable append-only event/audit history, idempotency keys and deduplication for offline retries.

## 12. Current Flutter implementation boundary (2026-11-29)

The branch now contains a **local demo implementation** of:
- Dynamic two-card strip with event/context and duplicate suppression
- Timed routine-event rotation and active incident precedence
- Activity Center tabs for Member Journey, Gym Timeline, Incidents and Admin
- Separate demo Visit and Workout records
- Member-side demo check-in/check-out and Workout Start/Pause/Resume/End controls
- Manual demo incident report, acknowledgement, assignment, progress, resolution note, close/reopen
- Local Admin switches, P3-only sponsored preference, locked Safety/System display settings
- Unit/widget regression coverage for those interactions

**Not yet production-integrated:** backend/API, database persistence, authentication, real role/branch authorization, live access-gate/RFID/IoT sources, real payment provider, push/SMS/voice delivery, offline durable queue, server-side escalation, real ads/campaign analytics, device-level emergency integrations. The local state resets when the process restarts. Every sample is visibly labelled Demo; no live record is claimed.

## 13. Acceptance criteria

- Check-in never creates a Workout automatically.
- One Visit can have zero or multiple sessions.
- Workout completion does not check the member out.
- Only explicit/trusted exit creates confirmed checkout.
- Active workout at checkout becomes Interrupted.
- Each member has one identity record; event history references it.
- Member Journey excludes unrelated member transactions.
- Gym Timeline includes cross-member/staff/finance/facility events.
- Left and right top cards have stable geometry and no duplicate identity.
- P0 persists after acknowledgement until resolution; P1 remains in incident workflow.
- Incident transitions require valid state progression; resolution requires a note.
- Safety/System capture cannot be switched off by Gym Admin.
- Ads only appear as P3 information.
- Demo data never masquerades as production/live.
- Tests cover 320/360/390dp and the approved usable-height range; physical-device verification is tracked separately.
