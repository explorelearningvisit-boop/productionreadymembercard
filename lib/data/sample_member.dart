/// Local preview data. Replace this immutable model with repository data
/// when the member API is connected.
class MemberSample {
  const MemberSample({
    required this.name,
    required this.memberId,
    required this.age,
    required this.gender,
    required this.plan,
    required this.attendance,
    required this.workout,
    required this.bodyWeight,
    required this.paymentDue,
    required this.membershipDays,
    required this.membershipTotalDays,
    required this.daysRemaining,
    this.status = 'Inactive',
    this.passTagTitle = 'SILVER PASS',
    this.attendanceTrend = '▲ +4%',
    this.workoutTrend = '▲ +8%',
    this.bodyTrend = '▼ -1.4 kg',
    this.updatesCount = 5,
    this.updatesLabel = 'Updates',
    this.activityLabel = 'Check-out',
    this.activityTime = 'Today, 7:45 PM',
    this.streakText = '4 Days Streak',
    this.freezeTitle = 'Plan Paused',
    this.freezeSubtitle = 'Resume Anytime • 7d',
    this.freezeDateRange = '20 Dec – 26 Dec',
    this.freezeDaysLeft = '7 Days Left',
    this.paymentDueLabel = 'Payment Due',
    this.paymentOfferLead = 'Pay Now & Get',
    this.paymentOfferHighlight = '15% OFF',
    this.paymentOfferTail = 'on Renewal',
  });

  /// Changed sample dataset proving every dashboard element renders dynamically
  /// from programmatic model data (no baked-in screenshot text).
  static const demo = MemberSample(
    name: 'Ashwani Kumar Vishwakarma',
    memberId: 'IN-UP-VNS-22110-BG-000892',
    age: '29 Yrs',
    gender: 'Male',
    plan: 'Silver Plan',
    status: 'Inactive',
    passTagTitle: 'SILVER PASS',
    attendance: '76%',
    attendanceTrend: '▲ +4%',
    workout: '45 min',
    workoutTrend: '▲ +8%',
    bodyWeight: '71.2 kg',
    bodyTrend: '▼ -1.4 kg',
    paymentDue: '₹750',
    membershipDays: 18,
    membershipTotalDays: 30,
    daysRemaining: 12,
    updatesCount: 5,
    updatesLabel: 'Updates',
    activityLabel: 'Check-out',
    activityTime: 'Today, 7:45 PM',
    streakText: '4 Days Streak',
    freezeTitle: 'Plan Paused',
    freezeSubtitle: 'Resume Anytime • 7d',
    freezeDateRange: '20 Dec – 26 Dec',
    freezeDaysLeft: '7 Days Left',
    paymentDueLabel: 'Payment Due',
    paymentOfferLead: 'Pay Now & Get',
    paymentOfferHighlight: '15% OFF',
    paymentOfferTail: 'on Renewal',
  );

  final String name;
  final String memberId;
  final String age;
  final String gender;
  final String plan;
  final String status;
  final String passTagTitle;
  final String attendance;
  final String attendanceTrend;
  final String workout;
  final String workoutTrend;
  final String bodyWeight;
  final String bodyTrend;
  final String paymentDue;
  final int membershipDays;
  final int membershipTotalDays;
  final int daysRemaining;
  final int updatesCount;
  final String updatesLabel;
  final String activityLabel;
  final String activityTime;
  final String streakText;
  final String freezeTitle;
  final String freezeSubtitle;
  final String freezeDateRange;
  final String freezeDaysLeft;
  final String paymentDueLabel;
  final String paymentOfferLead;
  final String paymentOfferHighlight;
  final String paymentOfferTail;

  bool get isActive => status.trim().toLowerCase() == 'active';

  double get membershipProgress => membershipTotalDays <= 0
      ? 0
      : (membershipDays / membershipTotalDays).clamp(0.0, 1.0);

  MemberSample copyWith({
    String? name,
    String? memberId,
    String? age,
    String? gender,
    String? plan,
    String? status,
    String? passTagTitle,
    String? attendance,
    String? attendanceTrend,
    String? workout,
    String? workoutTrend,
    String? bodyWeight,
    String? bodyTrend,
    String? paymentDue,
    int? membershipDays,
    int? membershipTotalDays,
    int? daysRemaining,
    int? updatesCount,
    String? updatesLabel,
    String? activityLabel,
    String? activityTime,
    String? streakText,
    String? freezeTitle,
    String? freezeSubtitle,
    String? freezeDateRange,
    String? freezeDaysLeft,
    String? paymentDueLabel,
    String? paymentOfferLead,
    String? paymentOfferHighlight,
    String? paymentOfferTail,
  }) {
    return MemberSample(
      name: name ?? this.name,
      memberId: memberId ?? this.memberId,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      plan: plan ?? this.plan,
      status: status ?? this.status,
      passTagTitle: passTagTitle ?? this.passTagTitle,
      attendance: attendance ?? this.attendance,
      attendanceTrend: attendanceTrend ?? this.attendanceTrend,
      workout: workout ?? this.workout,
      workoutTrend: workoutTrend ?? this.workoutTrend,
      bodyWeight: bodyWeight ?? this.bodyWeight,
      bodyTrend: bodyTrend ?? this.bodyTrend,
      paymentDue: paymentDue ?? this.paymentDue,
      membershipDays: membershipDays ?? this.membershipDays,
      membershipTotalDays: membershipTotalDays ?? this.membershipTotalDays,
      daysRemaining: daysRemaining ?? this.daysRemaining,
      updatesCount: updatesCount ?? this.updatesCount,
      updatesLabel: updatesLabel ?? this.updatesLabel,
      activityLabel: activityLabel ?? this.activityLabel,
      activityTime: activityTime ?? this.activityTime,
      streakText: streakText ?? this.streakText,
      freezeTitle: freezeTitle ?? this.freezeTitle,
      freezeSubtitle: freezeSubtitle ?? this.freezeSubtitle,
      freezeDateRange: freezeDateRange ?? this.freezeDateRange,
      freezeDaysLeft: freezeDaysLeft ?? this.freezeDaysLeft,
      paymentDueLabel: paymentDueLabel ?? this.paymentDueLabel,
      paymentOfferLead: paymentOfferLead ?? this.paymentOfferLead,
      paymentOfferHighlight:
          paymentOfferHighlight ?? this.paymentOfferHighlight,
      paymentOfferTail: paymentOfferTail ?? this.paymentOfferTail,
    );
  }
}
