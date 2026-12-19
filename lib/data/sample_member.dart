/// Local preview data. Replace this immutable model with repository data
/// when the member API is connected.
class MemberSample {
  const MemberSample({
    required this.name,
    required this.memberId,
    this.displayMemberId,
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
    this.paymentDueDate = '1st December',
    this.paymentOfferLead = 'Pay Now & Get',
    this.paymentOfferHighlight = '15% OFF',
    this.paymentOfferTail = 'on Renewal',
  });

  /// Changed sample dataset proving every dashboard element renders dynamically
  /// from programmatic model data (no baked-in screenshot text).
  static const demo = MemberSample(
    name: 'Ashwani Kumar Singh',
    memberId: 'IN-UP-VNS-22110-BG-000348',
    displayMemberId: 'BG215',
    age: '28 yrs',
    gender: 'Male',
    plan: 'Gold Plan',
    status: 'Active',
    passTagTitle: 'SPARK\nPASS',
    attendance: '81%',
    attendanceTrend: '▲ +6%',
    workout: '58 min',
    workoutTrend: '▲ +12%',
    bodyWeight: '69.5 kg',
    bodyTrend: '▼ -0.8 kg',
    paymentDue: '₹500',
    membershipDays: 22,
    membershipTotalDays: 30,
    daysRemaining: 8,
    updatesCount: 5,
    updatesLabel: 'Updates',
    activityLabel: 'Check-in',
    activityTime: 'Today, 6:20 AM',
    streakText: '2 Days Streak',
    freezeTitle: 'FREEZE',
    freezeSubtitle: 'Stay Cool • Pause Plan',
    freezeDateRange: '12 Dec – 18 Dec',
    freezeDaysLeft: 'UP TO 20% OFF',
    paymentDueLabel: 'Payment Due',
    paymentOfferLead: 'Pay Now & Get',
    paymentOfferHighlight: '10% Cashback',
    paymentOfferTail: 'Pay Now',
  );

  final String name;
  final String memberId;

  /// Short identifier shown on the identity card while [memberId] remains the
  /// canonical key used by activity data and navigation.
  final String? displayMemberId;

  String get memberBadge => displayMemberId ?? memberId;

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
  final String paymentDueDate;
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
    String? displayMemberId,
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
    String? paymentDueDate,
    String? paymentOfferLead,
    String? paymentOfferHighlight,
    String? paymentOfferTail,
  }) {
    return MemberSample(
      name: name ?? this.name,
      memberId: memberId ?? this.memberId,
      displayMemberId: displayMemberId ?? this.displayMemberId,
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
      paymentDueDate: paymentDueDate ?? this.paymentDueDate,
      paymentOfferLead: paymentOfferLead ?? this.paymentOfferLead,
      paymentOfferHighlight:
          paymentOfferHighlight ?? this.paymentOfferHighlight,
      paymentOfferTail: paymentOfferTail ?? this.paymentOfferTail,
    );
  }
}
