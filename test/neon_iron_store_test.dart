import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/main.dart';
import 'package:bad_gym_member_intelligence/theme/member_theme.dart';

void setPhoneViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
}

void addViewportReset(WidgetTester tester) {
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Owner override 2026-12-13 b91 (Organic x ZERO visual language): sage
/// canvas, white cards, forest-ink type, deep lime-green action.
/// These tokens are the source of truth for the direction, so a regression
/// back to a dark canvas or the lavender pass fails here. (Migrated from
/// the 2026-12-12 neumorphism contract by owner request; geometry/text
/// contracts in this file are unchanged.)
void main() {
  test('Organic x ZERO tokens back the owner direction', () {
    expect(MemberTheme.canvas, const Color(0xFFE4EBDD));
    expect(MemberTheme.surface, const Color(0xFFFFFFFF));
    expect(MemberTheme.glass, const Color(0xFFF7FAF2));
    expect(MemberTheme.raised, const Color(0xFFFFFFFF));
    expect(MemberTheme.glassEdge, const Color(0xFFC9D8BE));
    expect(MemberTheme.ink, const Color(0xFF0E1510));
    expect(MemberTheme.muted, const Color(0xFF5F7163));
    expect(MemberTheme.neon, const Color(0xFF3F6D12));
    expect(MemberTheme.emerald, const Color(0xFF3F6D12));
    expect(MemberTheme.gold, const Color(0xFFBFE33A));
    expect(MemberTheme.rose, const Color(0xFFD9342B));
    expect(MemberTheme.light.brightness, Brightness.light);
    expect(MemberTheme.light.scaffoldBackgroundColor, const Color(0xFFE4EBDD));
    expect(MemberTheme.light.colorScheme.surface, const Color(0xFFFFFFFF));
    expect(MemberTheme.light.colorScheme.primary, const Color(0xFF3F6D12));
  });

  testWidgets(
    'Storefront carries the shopping concepts at the 360x780 reference',
    (tester) async {
      setPhoneViewport(tester, const Size(360, 780));
      addViewportReset(tester);
      await tester.pumpWidget(const BadGymApp());
      await tester.pumpAndSettle();

      // Locked store contracts stay intact.
      expect(find.byKey(const ValueKey('gym-store-search')), findsOneWidget);
      expect(find.text('Shop by category'), findsOneWidget);
      expect(find.text('Current picks'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('gym-store-preview-offers')),
        findsOneWidget,
      );

      // Owner shopping concepts: featured week rail, See all links, the
      // floating plan pill and the offer card with price + discount + Add.
      expect(find.text('Featured this week'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('gym-store-week-carousel')),
        findsOneWidget,
      );
      expect(find.text('See all'), findsNWidgets(3));
      expect(find.byKey(const ValueKey('gym-store-view-plan')), findsOneWidget);
      expect(find.text('View plan'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('gym-store-offer-muscleblaze-creatine-25')),
        findsOneWidget,
      );
      expect(find.text('₹1,499'), findsOneWidget);
      expect(find.text('25% OFF'), findsWidgets);
      expect(
        find.byKey(const ValueKey('gym-store-add-muscleblaze-creatine-25')),
        findsOneWidget,
      );

      // Add toggles the local Demo basket.
      await tester.tap(
        find.byKey(const ValueKey('gym-store-add-muscleblaze-creatine-25')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Added'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('gym-store-add-muscleblaze-creatine-25')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Add'), findsWidgets);

      // Week "See all" expands the rail from four cards to the full strip.
      ListView weekCarousel() => tester.widget<ListView>(
        find.byKey(const ValueKey('gym-store-week-carousel')),
      );
      final weekDelegate =
          weekCarousel().childrenDelegate as SliverChildBuilderDelegate;
      expect(weekDelegate.estimatedChildCount, 4 * 2 - 1);
      await tester.tap(find.byKey(const ValueKey('gym-store-see-all-week')));
      await tester.pumpAndSettle();
      final expandedDelegate =
          weekCarousel().childrenDelegate as SliverChildBuilderDelegate;
      expect(expandedDelegate.estimatedChildCount, 6 * 2 - 1);

      // Picks "See all" swaps the curated strip for the full catalogue.
      expect(find.text('7 previews'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('gym-store-see-all-picks')));
      await tester.pumpAndSettle();
      expect(find.text('13 previews'), findsOneWidget);

      // Category "See all" opens the full category grid and selection works.
      await tester.tap(
        find.byKey(const ValueKey('gym-store-see-all-categories')),
      );
      await tester.pumpAndSettle();
      expect(find.text('All categories'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('gym-store-sheet-protein')));
      await tester.pumpAndSettle();
      expect(find.text('All categories'), findsNothing);

      // The floating plan pill opens the member pass sheet.
      await tester.tap(find.byKey(const ValueKey('gym-store-view-plan')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('member-pass-sheet')), findsOneWidget);
    },
  );
}
