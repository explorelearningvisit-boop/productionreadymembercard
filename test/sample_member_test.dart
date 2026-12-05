import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/data/sample_member.dart';

void main() {
  group('MemberSample', () {
    test('demo membership progress and changed raw data are valid', () {
      const member = MemberSample.demo;
      expect(member.name, 'Ashwani Kumar Singh');
      expect(member.memberId, 'IN-UP-VNS-22110-BG-000348');
      expect(member.plan, 'Gold Plan');
      expect(member.status, 'Active');
      expect(member.membershipProgress, closeTo(0.733, 0.001));
      expect(member.membershipDays, lessThan(member.membershipTotalDays));
      expect(
        member.daysRemaining,
        member.membershipTotalDays - member.membershipDays,
      );
    });

    test('progress safely handles an invalid zero-day plan', () {
      const member = MemberSample(
        name: 'Test',
        memberId: 'T0',
        age: '0 yrs',
        gender: 'N/A',
        plan: 'Test',
        attendance: '0%',
        workout: '0 min',
        bodyWeight: '0 kg',
        paymentDue: '₹0',
        membershipDays: 0,
        membershipTotalDays: 0,
        daysRemaining: 0,
      );
      expect(member.membershipProgress, 0);
    });
  });
}
