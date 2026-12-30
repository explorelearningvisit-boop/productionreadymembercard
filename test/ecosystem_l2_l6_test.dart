import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/studio_editor/canva_studio_bar.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_controller.dart';

void main() {
  test(
    'Phase L2-L4: PreferenceMemoryStore privacy/forget, CompanionObserver accidental filter & Curiosity voice reply',
    () async {
      final mem = PreferenceMemoryStore.instance..resetForTest();
      final obs = CompanionObserverClient.instance..resetForTest();
      final cur = CuriosityEngine.instance..resetForTest();
      final bus = EcosystemEventBus.instance..resetForTest();
      final budget = ResourceBudgetGuard.instance..resetForTest();

      // 1. Privacy gate rejects private browsing / unapproved observations
      final blocked = mem.recordPreference(
        category: DesignPreferenceCategory.visual,
        prefKey: 'secret_theme',
        valueSummary: 'Should not save',
        evidenceRef: 'incognito',
        source: 'browser',
        isPrivateBrowsing: true,
      );
      expect(blocked.saved, isFalse);
      expect(mem.privacyRejections, isNotEmpty);

      // 2. Approved record + reinforce + correct + forget + disk roundtrip
      final ok = mem.recordPreference(
        category: DesignPreferenceCategory.borderRadius,
        prefKey: 'card_corner',
        valueSummary: 'Rounded 20dp',
        evidenceRef: 'pin_1',
        source: 'manual',
      );
      expect(ok.saved, isTrue);
      expect(
        mem.correctPreference(ok.record!.id, newValueSummary: 'Rounded 22dp'),
        isTrue,
      );
      expect(mem.records.first.correctedByOwner, isTrue);

      final tmpDir = await Directory.systemTemp.createTemp('badgym_l2_');
      addTearDown(() => tmpDir.deleteSync(recursive: true));
      final memFile = File('${tmpDir.path}/pref_mem.json');
      expect(await mem.saveToFile(memFile), isTrue);
      mem.clearAll();
      expect(mem.records, isEmpty);
      expect(await mem.loadFromFile(memFile), isTrue);
      expect(mem.records.length, 1);

      expect(mem.forgetPreference(ok.record!.id), isTrue);
      expect(mem.records, isEmpty);

      // 3. CompanionObserver blocks opted-out or unrelated apps, filters accidental click
      expect(
        obs.recordBrowserEvent(
          domain: 'pinterest.com',
          itemTitle: 'Glass Card',
          dwellMs: 6000,
        ),
        isNull, // Opt-in is false by default
      );
      obs.setOptIn(true);
      expect(
        obs.recordBrowserEvent(
          domain: 'mail.private.example',
          itemTitle: 'Private Inbox',
          dwellMs: 9000,
        ),
        isNull, // Unsupported private site
      );
      final accidental = obs.recordBrowserEvent(
        domain: 'pinterest.com',
        itemTitle: 'Accidental Tap',
        dwellMs: 450,
        styleTags: const ['neon_glass'],
      );
      expect(accidental?.kind, ObservationKind.accidentalClick);
      expect(cur.pendingQuestions, isEmpty);

      // 4. Two repeated intentional selections wake CuriosityEngine -> voice answer stores memory
      obs.recordBrowserEvent(
        domain: 'pinterest.com',
        itemTitle: 'Frosted Fitness UI 1',
        dwellMs: 6500,
        styleTags: const ['frosted_glass'],
      );
      obs.recordBrowserEvent(
        domain: 'pinterest.com',
        itemTitle: 'Frosted Fitness UI 2',
        dwellMs: 7200,
        styleTags: const ['frosted_glass'],
      );
      expect(cur.pendingQuestions.length, 1);
      final q = cur.pendingQuestions.first;
      expect(q.discussion, isNotEmpty);

      // Duplicate question is filtered cleanly
      expect(
        cur.considerPattern(
          dedupeKey: q.dedupeKey,
          question: q.question,
          category: DesignPreferenceCategory.glassMaterial,
          prefKey: 'frosted_glass',
          prefValue: 'Frosted',
          score: 0.9,
          evidenceSummary: 'Dup',
          originAgent: 'CuriosityBot',
          bypassRateLimit: true,
        ),
        isNull,
      );

      // Voice answer resolves inbox and persists voiceFeedback + domain preference
      expect(
        cur.answerQuestion(
          q.id,
          replyText: 'Yes make frosted glass default',
          fromVoice: true,
        ),
        isTrue,
      );
      expect(cur.pendingQuestions, isEmpty);
      expect(mem.byCategory(DesignPreferenceCategory.voiceFeedback).length, 1);
      expect(bus.recentEvents, isNotEmpty);
      budget.resetForTest();
    },
  );

  test(
    'Phase L5: ReferenceLayerStack 35% default, 7 layers, specialist reconstruction & keep-until-approved lock',
    () async {
      final ctrl = LayoutDebugController.instance..resetAll();
      final stack = ReferenceLayerStack.instance..resetForTest();
      final mem = PreferenceMemoryStore.instance..resetForTest();
      MasterOrchestrator.instance.resetForTest();

      expect(ctrl.traceRefOpacity, closeTo(0.35, 0.001));
      stack.attachReference(
        'assets/material_pack/inbox/PulseVault/top_pass_glass_asset.png',
        width: 360,
        height: 720,
        ctrl: ctrl,
      );
      expect(stack.layers.length, 7);
      expect(
        stack.layer(ReferenceLayerKind.originalReference).opacity,
        closeTo(0.35, 0.001),
      );
      expect(ctrl.traceRefOpacity, closeTo(0.35, 0.001));

      // Aspect ratio lock preserves proportions when resizing
      stack.resizeReference(newWidth: 180);
      expect(stack.refHeight, closeTo(360, 0.5));

      // Refuses removal before verification + owner approval
      expect(stack.removeOriginalReference(ctrl: ctrl).ok, isFalse);

      // Run 9-specialist reconstruction creating real editable StudioShape items
      final shapesBefore = ctrl.shapes.length;
      final recRes = await ReconstructionPipeline.reconstructFromReference(
        ctrl,
        showControlLock: false,
      );
      expect(recRes['ok'], isTrue);
      expect(ctrl.shapes.length, greaterThan(shapesBefore));
      expect(stack.verificationPassed, isTrue);

      // Still blocked from removal until explicit owner approval
      expect(stack.removeOriginalReference(ctrl: ctrl).ok, isFalse);

      // Owner approves -> unlocks removal + saves reusable skill in memory
      expect(
        stack.approveReconstruction(skillName: 'glass_pass_skill').ok,
        isTrue,
      );
      expect(stack.removeOriginalReference(ctrl: ctrl).ok, isTrue);
      expect(ctrl.traceRefImage, isNull);
      expect(
        mem.byCategory(DesignPreferenceCategory.successfulImpl),
        isNotEmpty,
      );
    },
  );

  testWidgets(
    'Phase L6: MasterEcosystemPanel Living Hub renders Curiosity, Memory & 7L Reconstruct cleanly at 320dp',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = LayoutDebugController.instance..resetAll();
      PreferenceMemoryStore.instance.resetForTest();
      CuriosityEngine.instance.resetForTest();
      CompanionObserverClient.instance.resetForTest();
      ReferenceLayerStack.instance.resetForTest();
      MasterOrchestrator.instance.resetForTest();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MasterEcosystemPanel(ctrl: ctrl),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('eco-living-hub-toggle')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('curiosity-inbox-card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('reference-tracing-panel')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('design-research-panel')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('ecosystem-diagnostics-card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('preference-memory-drawer')),
        findsOneWidget,
      );

      // Agent Debate (StyleBot vs PerfGuard) inside Curiosity Inbox
      await tester.tap(find.byKey(const ValueKey('curiosity-run-debate-btn')));
      await tester.pumpAndSettle();
      expect(CuriosityEngine.instance.pendingQuestions.length, 1);

      // Ghost Mode toggles reference layer visibility
      await tester.tap(find.byKey(const ValueKey('ref-ghost-mode-btn')));
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('eco-reconstruct-7l-btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('eco-approve-ref-btn')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('eco-approve-ref-btn')));
      await tester.pump();
      expect(ReferenceLayerStack.instance.approvedByOwner, isTrue);

      // Stage P5 Missing-Asset Repair & Diagnostics
      ctrl.registerElement('PassFrame');
      ctrl.updateElement(
        'PassFrame',
        ctrl
            .overrideFor('PassFrame')
            .copyWith(imageSource: '/nonexistent/app_private/missing.png'),
      );
      final diagBefore = EcosystemDiagnosticsService.inspectDiagnostics(ctrl);
      expect(diagBefore['missingAssetCount'], 1);
      expect(EcosystemDiagnosticsService.repairMissingAssets(ctrl), 1);
      final diagAfter = EcosystemDiagnosticsService.inspectDiagnostics(ctrl);
      expect(diagAfter['missingAssetCount'], 0);

      // Spatial 2.5D Orbit HUD renders and toggles yaw/pitch/2D cleanly
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(children: [SpatialOrbitHud(ctrl: ctrl)]),
          ),
        ),
      );
      SpatialSceneController.instance.setSpatialMode(true);
      await tester.pump();
      expect(find.byKey(const ValueKey('spatial-orbit-hud')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('spatial-yaw-right')));
      await tester.pump();
      expect(SpatialSceneController.instance.cameraYaw, greaterThan(0.06));
      await tester.tap(find.byKey(const ValueKey('spatial-reset-2d')));
      await tester.pump();
      expect(SpatialSceneController.instance.spatialMode, isFalse);
    },
  );
}
