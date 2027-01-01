import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/studio_editor/features/vision_diff/spatial_overlap_auditor.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_controller.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SpatialOverlapAuditor Store exemptions', () {
    test('exempts Workspace against Store surfaces', () {
      final ctrl = LayoutDebugController.instance..resetAll();
      ctrl.reportViewport(const Size(360, 780));

      // ~16% of Workspace and 54% of the Store child overlap: enough to
      // trip the sibling check, but below the generic 65% shell containment
      // exemption, so only the explicit Workspace/Store apply here.
      ctrl.reportRect('Workspace', const Rect.fromLTWH(8, 300, 200, 200));
      ctrl.reportRect(
        'Store:SearchBar',
        const Rect.fromLTWH(100, 400, 200, 60),
      );

      expect(SpatialOverlapAuditor.audit(ctrl).overlapCount, 0);
      ctrl.resetAll();
    });

    test('exempts Store:HeroBanner against Store:HeroImg', () {
      final ctrl = LayoutDebugController.instance..resetAll();
      ctrl.reportViewport(const Size(360, 780));

      ctrl.reportRect(
        'Store:HeroBanner',
        const Rect.fromLTWH(10, 100, 340, 70),
      );
      ctrl.reportRect('Store:HeroImg', const Rect.fromLTWH(330, 120, 60, 60));

      expect(SpatialOverlapAuditor.audit(ctrl).overlapCount, 0);
      ctrl.resetAll();
    });

    test('exempts only matching Store:Week and Store:WeekArt ids', () {
      final ctrl = LayoutDebugController.instance..resetAll();
      ctrl.reportViewport(const Size(360, 780));

      ctrl.reportRect(
        'Store:Week:week-1',
        const Rect.fromLTWH(10, 20, 120, 120),
      );
      ctrl.reportRect(
        'Store:WeekArt:week-1',
        const Rect.fromLTWH(16, 30, 54, 70),
      );
      expect(SpatialOverlapAuditor.audit(ctrl).overlapCount, 0);

      ctrl.resetAll();
      ctrl.reportViewport(const Size(360, 780));
      ctrl.reportRect(
        'Store:Week:week-1',
        const Rect.fromLTWH(10, 20, 120, 120),
      );
      ctrl.reportRect(
        'Store:WeekArt:week-2',
        const Rect.fromLTWH(16, 30, 54, 70),
      );
      final audit = SpatialOverlapAuditor.audit(ctrl);
      expect(audit.overlapCount, 1);
      expect(
        audit.defects.any(
          (d) =>
              d.kind == 'sibling_overlap' &&
              d.elementId == 'Store:Week:week-1' &&
              d.otherId == 'Store:WeekArt:week-2',
        ),
        isTrue,
      );
      ctrl.resetAll();
    });

    test('exempts only matching Store:Pick and Store:PickArt ids', () {
      final ctrl = LayoutDebugController.instance..resetAll();
      ctrl.reportViewport(const Size(360, 780));

      ctrl.reportRect(
        'Store:Pick:pick-1',
        const Rect.fromLTWH(10, 20, 120, 120),
      );
      ctrl.reportRect(
        'Store:PickArt:pick-1',
        const Rect.fromLTWH(16, 30, 54, 70),
      );
      expect(SpatialOverlapAuditor.audit(ctrl).overlapCount, 0);

      ctrl.resetAll();
      ctrl.reportViewport(const Size(360, 780));
      ctrl.reportRect(
        'Store:Pick:pick-1',
        const Rect.fromLTWH(10, 20, 120, 120),
      );
      ctrl.reportRect(
        'Store:PickArt:pick-2',
        const Rect.fromLTWH(16, 30, 54, 70),
      );
      final audit = SpatialOverlapAuditor.audit(ctrl);
      expect(audit.overlapCount, 1);
      expect(
        audit.defects.any(
          (d) =>
              d.kind == 'sibling_overlap' &&
              d.elementId == 'Store:Pick:pick-1' &&
              d.otherId == 'Store:PickArt:pick-2',
        ),
        isTrue,
      );
      ctrl.resetAll();
    });
  });

  group('Pay+Promo dark-theme text color rules', () {
    test('dark built-in glass banner forces white label/value text', () {
      final ctrl = LayoutDebugController.instance..resetAll();
      final cosmic = kAllBuiltinDesignThemes.firstWhere(
        (t) => t.name == 'Cosmic Neon Glass',
      );
      expect(cosmic.isDarkPassCard, isTrue);

      ctrl.applyDesignTheme(cosmic);
      expect(ctrl.overrideFor('Pay+Promo:Label').textColorValue, 0xFFFFFFFF);
      expect(ctrl.overrideFor('Pay+Promo:Val').textColorValue, 0xFFFFFFFF);
      ctrl.resetAll();
    });

    test(
      'switching from a dark theme to a light theme clears forced white',
      () {
        final ctrl = LayoutDebugController.instance..resetAll();
        final cosmic = kAllBuiltinDesignThemes.firstWhere(
          (t) => t.name == 'Cosmic Neon Glass',
        );
        final pearl = kAllBuiltinDesignThemes.firstWhere(
          (t) => t.name == 'Emerald Pearl',
        );
        expect(cosmic.isDarkPassCard, isTrue);
        expect(pearl.isDarkPassCard, isFalse);

        ctrl.applyDesignTheme(cosmic);
        expect(ctrl.overrideFor('Pay+Promo:Label').textColorValue, 0xFFFFFFFF);

        ctrl.applyDesignTheme(pearl);
        expect(ctrl.overrideFor('Pay+Promo:Label').textColorValue, isNull);
        expect(ctrl.overrideFor('Pay+Promo:Val').textColorValue, isNull);
        ctrl.resetAll();
      },
    );

    test('dark theme with a bright accent banner does not force white', () {
      final ctrl = LayoutDebugController.instance..resetAll();
      final lime = kAllBuiltinDesignThemes.firstWhere(
        (t) => t.name == 'Cyber Lime Dark',
      );
      expect(lime.isDarkPassCard, isTrue);
      // Bright lime/cyan accent gradient: dark text tokens are intended.
      expect(lime.styleKind, PosterStyleKind.royalPurple);

      ctrl.applyDesignTheme(lime);
      expect(ctrl.overrideFor('Pay+Promo').bgColorValue, isNull);
      expect(ctrl.overrideFor('Pay+Promo:Label').textColorValue, isNull);
      expect(ctrl.overrideFor('Pay+Promo:Val').textColorValue, isNull);
      ctrl.resetAll();
    });
  });
}
