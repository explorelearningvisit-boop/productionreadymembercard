import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/services/ai_alert_service.dart';
import 'package:bad_gym_member_intelligence/services/fleet_sync_service.dart';
import 'package:bad_gym_member_intelligence/studio_editor/canva_studio_bar.dart';
import 'package:bad_gym_member_intelligence/studio_editor/studio_controller.dart';

class _LoopbackHttpOverrides extends HttpOverrides {}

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
      SpatialSceneController.instance.focusObject('PassFrame');
      await tester.pump();
      expect(find.byKey(const ValueKey('spatial-orbit-hud')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('spatial-yaw-right')));
      await tester.pump();
      expect(SpatialSceneController.instance.cameraYaw, greaterThan(0.06));
      await tester.tap(find.byKey(const ValueKey('spatial-z-up')));
      await tester.pump();
      final zAfterUp = SpatialSceneController.instance
          .nodeFor('PassFrame')
          .zDepth;
      expect(zAfterUp, closeTo(16.0, 0.01));
      await tester.tap(find.byKey(const ValueKey('spatial-z-down')));
      await tester.pump();
      expect(
        SpatialSceneController.instance.nodeFor('PassFrame').zDepth,
        closeTo(8.0, 0.01),
      );
      await tester.tap(find.byKey(const ValueKey('spatial-reset-2d')));
      await tester.pump();
      expect(SpatialSceneController.instance.spatialMode, isFalse);
    },
  );

  test(
    'Phase L7 (296): Live controller->bus wiring, AiAlert companion channel, bridge HTTP sync & honest verify mode',
    () async {
      final bus = EcosystemEventBus.instance..resetForTest();
      final ctrl = LayoutDebugController.instance..resetAll();
      final mem = PreferenceMemoryStore.instance..resetForTest();
      final obs = CompanionObserverClient.instance..resetForTest();
      final cur = CuriosityEngine.instance..resetForTest();
      final stack = ReferenceLayerStack.instance..resetForTest();
      MasterOrchestrator.instance.resetForTest();

      // 1. Human canvas gestures & edits publish straight onto EcosystemEventBus
      ctrl.selectElement('PayKPI');
      ctrl.updateElement(
        'PayKPI',
        ctrl.overrideFor('PayKPI').copyWith(borderRadius: 22),
      );
      ctrl.setTraceRefImage(
        'assets/material_pack/inbox/PulseVault/top_pass_glass_asset.png',
      );
      final busTypes = bus.recentEvents.map((e) => e.type).toSet();
      expect(busTypes, contains(EcosystemEventType.userInteraction));
      expect(busTypes, contains(EcosystemEventType.canvasMutation));
      expect(busTypes, contains(EcosystemEventType.imageSelected));

      // 2. Native Companion WebView event bridge -> CompanionObserverClient -> CuriosityEngine
      obs.bindAlertChannel();
      obs.setOptIn(true);
      expect(obs.isChannelBound, isTrue);
      expect(AiAlertService.instance.onCompanionBrowserEvent, isNotNull);
      AiAlertService.instance.onCompanionBrowserEvent!.call({
        'domain': 'pinterest.com',
        'itemTitle': 'Glass Pin A',
        'dwellMs': 6000,
        'userApprovedDownload': false,
        'styleTags': ['frosted_glass'],
      });
      AiAlertService.instance.onCompanionBrowserEvent!.call({
        'domain': 'pinterest.com',
        'itemTitle': 'Glass Pin B',
        'dwellMs': 6400,
        'userApprovedDownload': false,
        'styleTags': ['frosted_glass'],
      });
      expect(obs.history.length, 2);
      expect(cur.pendingQuestions.length, 1);

      // 3. Spin up ephemeral loopback HTTP server to verify Preference sync,
      //    MasterOrchestrator bridge dispatch & pixel reconstruction verification.
      await HttpOverrides.runWithHttpOverrides(() async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        try {
          final baseUrl = 'http://127.0.0.1:${server.port}';
          final pushedBodies = <Map<String, dynamic>>[];

          server.listen((req) async {
            final raw = await utf8.decodeStream(req);
            if (req.method == 'POST' &&
                req.uri.path == '/ecosystem/preferences') {
              pushedBodies.add(jsonDecode(raw) as Map<String, dynamic>);
              req.response
                ..statusCode = 200
                ..write('{"ok":true}');
            } else if (req.method == 'GET' &&
                req.uri.path == '/ecosystem/preferences') {
              req.response
                ..statusCode = 200
                ..write(
                  jsonEncode({
                    'ok': true,
                    'preferences': [
                      {
                        'id': 'colour::sqlite_lime',
                        'category': 'colour',
                        'pref_key': 'sqlite_lime',
                        'value_summary': '#C8FF2E Electric Lime from SQLite',
                        'confidence': 0.91,
                        'evidence_ref': 'sqlite_seed',
                        'source': 'bridge_sqlite',
                        'evidence_count': 3,
                        'corrected_by_owner': 0,
                      },
                    ],
                  }),
                );
            } else if (req.method == 'POST' &&
                req.uri.path == '/swarm/dispatch') {
              req.response
                ..statusCode = 200
                ..write('{"ok":true,"provider_used":"local_test_adapter"}');
            } else if (req.method == 'POST' &&
                req.uri.path == '/ecosystem/reconstruct-verify') {
              req.response
                ..statusCode = 200
                ..write(
                  jsonEncode({
                    'ok': true,
                    'similarity': 0.93,
                    'meanColorDiff': 4.2,
                  }),
                );
            } else {
              req.response.statusCode = 404;
            }
            await req.response.close();
          });

          final localRec = mem.recordPreference(
            category: DesignPreferenceCategory.colour,
            prefKey: 'graphite_base',
            valueSummary: '#12151B Graphite',
            evidenceRef: 'unit_test',
            source: 'manual',
          );
          expect(localRec.record, isNotNull);
          expect(
            await mem.syncRecordToBridge(
              localRec.record!,
              bridgeUrl: baseUrl,
              bypassTestGuard: true,
            ),
            isTrue,
          );
          expect(pushedBodies.length, 1);
          expect(
            await mem.pullFromBridge(bridgeUrl: baseUrl, bypassTestGuard: true),
            1,
          );
          expect(mem.records.any((r) => r.id == 'colour::sqlite_lime'), isTrue);

          final dispatchRes = await MasterOrchestrator.instance
              .dispatchBridgeTask(
                OrchestratorTaskNode(
                  taskId: 't_bridge',
                  title: 'Remote Audit',
                  goal: 'Check glass border contrast',
                  capability: AgentCapability.qa,
                ),
                overrideBridgeUrl: baseUrl,
                bypassTestGuard: true,
              );
          expect(dispatchRes.ok, isTrue);
          expect(dispatchRes.adapter, 'local_test_adapter');

          stack.attachReference(
            'assets/material_pack/inbox/PulseVault/top_pass_glass_asset.png',
            width: 360,
            height: 720,
            ctrl: ctrl,
          );
          final recGeo = await ReconstructionPipeline.reconstructFromReference(
            ctrl,
            showControlLock: false,
          );
          expect(recGeo['report']['verificationMode'], 'geometry_lint');

          final recPix = await ReconstructionPipeline.reconstructFromReference(
            ctrl,
            showControlLock: false,
            screenshotPath:
                'assets/material_pack/inbox/PulseVault/top_pass_glass_asset.png',
            bridgeUrl: baseUrl,
            bypassTestGuard: true,
          );
          expect(recPix['report']['verificationMode'], 'pixel_bridge');
          expect(recPix['report']['metrics']['structuralSimilarity'], 0.93);

          // 4. Verify FleetSyncService /agent/* delegate forwards cleanly to AgentLiveRuntime
          final fleetServer = await HttpServer.bind(
            InternetAddress.loopbackIPv4,
            0,
          );
          try {
            FleetSyncService.instance.onAgentHttpRequest =
                AgentLiveRuntime.instance.handleExternalHttpRequest;
            fleetServer.listen((req) async {
              if (req.uri.path.startsWith('/agent/')) {
                final handler = FleetSyncService.instance.onAgentHttpRequest;
                if (handler != null && await handler(req)) return;
              }
              req.response
                ..statusCode = 200
                ..write('{"edition":"STUDIO"}');
              await req.response.close();
            });
            final c = HttpClient();
            try {
              final agentReq = await c.getUrl(
                Uri.parse('http://127.0.0.1:${fleetServer.port}/agent/health'),
              );
              final agentResp = await agentReq.close();
              final agentJson =
                  jsonDecode(await utf8.decodeStream(agentResp))
                      as Map<String, dynamic>;
              expect(agentResp.statusCode, 200);
              expect(agentJson['ok'], isTrue);
              expect(agentJson['app'], isNotNull);
            } finally {
              c.close(force: true);
            }
          } finally {
            FleetSyncService.instance.onAgentHttpRequest = null;
            await fleetServer.close(force: true);
          }
        } finally {
          await server.close(force: true);
        }
      }, _LoopbackHttpOverrides());
    },
  );

  testWidgets(
    'Phase L7 (296): CompanionBrowserSheet opens from CuriosityInboxCard & ReferenceGuideOverlayPainter paints cleanly at 320dp',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final ctrl = LayoutDebugController.instance..resetAll();
      CompanionObserverClient.instance.resetForTest();
      CuriosityEngine.instance.resetForTest();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                CuriosityInboxCard(ctrl: ctrl),
                const Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: ReferenceGuideOverlayPainter(
                        showGuides: true,
                        showGrid: true,
                        refWidth: 360,
                        refHeight: 720,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      expect(
        find.byKey(const ValueKey('curiosity-open-browser-btn')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('curiosity-open-browser-btn')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('companion-browser-sheet')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('browser-sheet-optin-btn')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('browser-sheet-optin-btn')));
      await tester.pump();
      expect(CompanionObserverClient.instance.optInEnabled, isTrue);
    },
  );
}
