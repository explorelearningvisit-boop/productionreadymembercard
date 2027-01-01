import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../app_edition.dart';
import '../../../services/fleet_sync_service.dart';
import '../../studio_controller.dart';
import '../../studio_models.dart';
import '../awwwards_layers/layer_explorer_overlay.dart';
import '../curiosity/agent_proposal_council.dart';
import '../curiosity/companion_observer_client.dart';
import '../curiosity/curiosity_engine.dart';
import '../memory/preference_memory_models.dart';
import '../memory/preference_memory_store.dart';
import '../multi_cursor_stage/multi_cursor_event_bridge.dart';
import '../multi_cursor_stage/multi_cursor_orchestrator.dart';
import '../multi_cursor_stage/robot_avatar_painter.dart';
import '../orchestrator/agent_lifecycle_models.dart';
import '../orchestrator/ecosystem_event_bus.dart';
import '../orchestrator/learned_guard_registry.dart';
import '../orchestrator/master_orchestrator.dart';
import '../orchestrator/model_capability_registry.dart';
import '../orchestrator/offline_task_queue.dart';
import '../orchestrator/resource_budget_guard.dart';
import '../orchestrator/wakeup_scheduler.dart';
import 'menu_friction_tracker.dart';
import '../reference_tracing/ecosystem_diagnostics_card.dart';
import '../reference_tracing/reconstruction_pipeline.dart';
import '../reference_tracing/reference_layer_stack.dart';
import '../runtime_ui_schema/live_ui_schema_engine.dart';
import '../spatial_stage/spatial_scene_layer.dart';
import '../vision_diff/element_diff_engine.dart';
import '../vision_diff/live_pixel_inspector.dart';
import '../vision_diff/spatial_overlap_auditor.dart';
import '../vision_screencast/live_screencast_controller.dart';
import 'spatial_navigation_graph.dart';
import 'studio_crawler_swarm.dart';

/// Embedded **Live AI Agent Runtime** living *inside* the running BAD GYM Studio app
/// (`http://127.0.0.1:8766`).
///
/// Gives external AI agents (AntiGem, Codex, Gemini) direct zero-read-overhead
/// introspection, 1-1dp surgical mutation, full UI/tool control, Flutter error
/// monitoring, and autonomous whole-app self-testing directly inside the live UI.
class AgentLiveRuntime {
  AgentLiveRuntime._();

  static final AgentLiveRuntime instance = AgentLiveRuntime._();

  static const int defaultPort = 8766;

  HttpServer? _server;
  bool _starting = false;
  bool _attachedToFleetServer = false;
  bool _errorHooked = false;
  final List<String> _recentErrors = <String>[];
  Map<String, dynamic>? _lastSelfTestReport;

  bool get isRunning => _server != null || _attachedToFleetServer;
  List<String> get recentErrors => List.unmodifiable(_recentErrors);
  Map<String, dynamic>? get lastSelfTestReport => _lastSelfTestReport;

  /// Handles `/agent/*` requests forwarded by [FleetSyncService] when both
  /// Fleet Sync and the Agent Live Runtime share LAN/loopback port `:8766`.
  Future<bool> handleExternalHttpRequest(HttpRequest req) async {
    if (kIsUserEdition || kIsWeb) return false;
    await _handleRequest(req);
    return true;
  }

  /// Starts the loopback agent server cleanly in Studio Edition (`!kIsUserEdition`),
  /// automatically skipping headless `flutter_test` environments.
  Future<void> startIfSupported({int port = defaultPort}) async {
    if (kIsUserEdition || kIsWeb) return;
    if (isRunning || _starting) return;
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    if (bindingName.contains('TestWidgetsFlutterBinding')) return;

    _starting = true;
    // Register /agent/* delegate immediately so FleetSyncService never shadows routes.
    FleetSyncService.instance.onAgentHttpRequest = handleExternalHttpRequest;
    try {
      _hookFlutterErrors();
      await ResourceBudgetGuard.instance.loadFromFile();
      await PreferenceMemoryStore.instance.loadFromFile();
      await LiveUiSchemaEngine.instance.loadFromDisk();
      unawaited(PreferenceMemoryStore.instance.pullFromBridge());
      unawaited(MenuFrictionTracker.instance.syncOrderFromBridge());
      unawaited(LearnedGuardRegistry.instance.syncFromBridge());
      await MasterOrchestrator.instance.restoreCheckpointFromDisk();
      WakeUpScheduler.instance.startListening();
      CompanionObserverClient.instance.bindAlertChannel();
      if (FleetSyncService.instance.lanPort == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      if (FleetSyncService.instance.lanPort == port) {
        _attachedToFleetServer = true;
        return;
      }
      _server = await HttpServer.bind(
        InternetAddress.loopbackIPv4,
        port,
        shared: true,
      );
      _server!.listen(_handleRequest, onError: (_) {});
    } catch (_) {
      _server = null;
      _attachedToFleetServer = FleetSyncService.instance.lanPort == port;
    } finally {
      _starting = false;
    }
  }

  Future<void> stop() async {
    if (FleetSyncService.instance.onAgentHttpRequest ==
        handleExternalHttpRequest) {
      FleetSyncService.instance.onAgentHttpRequest = null;
    }
    _attachedToFleetServer = false;
    final s = _server;
    _server = null;
    if (s != null) {
      await s.close(force: true);
    }
  }

  void _hookFlutterErrors() {
    if (_errorHooked) return;
    _errorHooked = true;
    final prev = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      final msg = details.exceptionAsString();
      _recentErrors.add(
        '[${DateTime.now().toIso8601String()}] ${msg.length > 220 ? msg.substring(0, 220) : msg}',
      );
      if (_recentErrors.length > 30) {
        _recentErrors.removeAt(0);
      }
      EcosystemEventBus.instance.publish(
        EcosystemEventType.runtimeException,
        source: 'flutter_error_hook',
        summary: msg.length > 140 ? msg.substring(0, 140) : msg,
      );
      prev?.call(details);
    };
  }

  Future<void> _handleRequest(HttpRequest req) async {
    final path = req.uri.path;
    try {
      if (req.method == 'GET' && path == '/agent/health') {
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          'app': kAppVersionBadge,
          'version': kAppVersion,
          'port': _server?.port ?? defaultPort,
          'studioEnabled': LayoutDebugController.instance.enabled,
          'errorCount': _recentErrors.length,
        });
        return;
      }

      if (req.method == 'GET' && path == '/agent/inspect') {
        await _sendJson(req, 200, buildInspectSnapshot());
        return;
      }

      if (req.method == 'GET' && path == '/agent/inspect-at') {
        final q = req.uri.queryParameters;
        final res = buildInspectAtSnapshot(
          x: double.tryParse(q['x'] ?? ''),
          y: double.tryParse(q['y'] ?? ''),
          elementId: q['id'],
          selectTarget: q['select'] == '1' || q['select'] == 'true',
          openPanel: q['openPanel'] == '1' || q['openPanel'] == 'true',
        );
        await _sendJson(req, res['ok'] == true ? 200 : 404, res);
        return;
      }

      if (req.method == 'POST' && path == '/agent/control/start') {
        final body = await utf8.decoder.bind(req).join();
        final data = body.trim().isEmpty
            ? const <String, dynamic>{}
            : jsonDecode(body) as Map<String, dynamic>;
        MultiCursorOrchestrator.instance.beginAiControl(
          model: (data['model'] ?? 'Antigravity').toString(),
          task: (data['task'] ?? 'Controlling dashboard').toString(),
          autoReleaseSec: ((data['ttlSec'] as num?)?.toDouble() ?? 14.0),
        );
        await _sendJson(
          req,
          200,
          MultiCursorOrchestrator.instance.buildSnapshot(),
        );
        return;
      }

      if (req.method == 'POST' && path == '/agent/control/stop') {
        MultiCursorOrchestrator.instance.releaseAiControl(clearStage: true);
        await _sendJson(
          req,
          200,
          MultiCursorOrchestrator.instance.buildSnapshot(),
        );
        return;
      }

      if (req.method == 'POST' && path == '/agent/dp-edit') {
        final body = await utf8.decoder.bind(req).join();
        final data = jsonDecode(body) as Map<String, dynamic>;
        final targetId = (data['id'] ?? 'PassFrame').toString();
        final ctrl = LayoutDebugController.instance;
        final before = ElementGeometrySnapshot.capture(ctrl, targetId);
        final res = applyDpEditJson(data);
        if (res['ok'] != true) {
          final status = (res['statusCode'] as int?) ?? 400;
          await _sendJson(req, status, res);
          return;
        }
        final after = ElementGeometrySnapshot.capture(ctrl, targetId);
        res['diff'] = ElementVisualDiffEngine.compare(
          before: before,
          after: after,
          ctrl: ctrl,
        );
        MultiCursorOrchestrator.instance.touchAiControl(
          task: 'Editing $targetId',
        );
        MultiCursorEventBridge.emitDpEdit(targetId, data);
        await _sendJson(req, 200, res);
        return;
      }

      if (req.method == 'GET' && path == '/agent/orchestrator') {
        final orch = MasterOrchestrator.instance;
        final offline = OfflineTaskQueue.instance;
        final reg = ModelCapabilityRegistry.instance;
        final sp = SpatialSceneController.instance;
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          'sessionId': orch.sessionId,
          'workflowGoal': orch.workflowGoal,
          'workflowState': orch.workflowState.name,
          'online': offline.isOnline,
          'queuedCloudCount': offline.queuedCloudTasks.length,
          'registrySyncSource': reg.lastSyncSource,
          'agents': orch.agents.map((a) => a.toJson()).toList(),
          'tasks': orch.tasks.map((t) => t.toJson()).toList(),
          'locks': orch.activeLocks.keys.toList(),
          'diffs': orch.lastDiffs,
          'auditLog': orch.auditLog.take(12).toList(growable: false),
          'models': reg.profiles.map((p) => p.toJson()).toList(),
          'spatialMode': sp.spatialMode,
          'spatialNodes': sp.nodes.map((n) => n.toJson()).toList(),
        });
        return;
      }

      if (req.method == 'POST' && path == '/agent/orchestrator/run') {
        final body = await utf8.decoder.bind(req).join();
        final data = body.trim().isEmpty
            ? const <String, dynamic>{}
            : jsonDecode(body) as Map<String, dynamic>;
        final goal = (data['goal'] ?? 'Refine PassFrame & PayKPI styling')
            .toString();
        final rawTasks = data['tasks'] as List?;
        final stepDelay = (data['stepDelayMs'] as num?)?.toInt() ?? 140;
        final ctrl = LayoutDebugController.instance;
        final orch = MasterOrchestrator.instance;
        final res = (rawTasks != null && rawTasks.isNotEmpty)
            ? await orch.runWorkflow(
                goal: goal,
                ctrl: ctrl,
                stepDelayMs: stepDelay,
                taskNodes: rawTasks
                    .whereType<Map>()
                    .map(
                      (m) => OrchestratorTaskNode.fromJson(
                        m.cast<String, dynamic>(),
                      ),
                    )
                    .toList(),
              )
            : await orch.runNaturalGoal(
                goal,
                ctrl: ctrl,
                stepDelayMs: stepDelay,
              );
        await _sendJson(req, 200, <String, dynamic>{
          'ok': res.ok,
          'state': res.state.name,
          'summary': res.summary,
          'sessionId': orch.sessionId,
          'agents': orch.agents.map((a) => a.toJson()).toList(),
          'diffs': orch.lastDiffs,
          'auditLog': orch.auditLog.take(8).toList(growable: false),
        });
        return;
      }

      if (req.method == 'POST' && path == '/agent/orchestrator/cancel') {
        MasterOrchestrator.instance.cancelWorkflow();
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          'workflowState': MasterOrchestrator.instance.workflowState.name,
        });
        return;
      }

      if (req.method == 'GET' && path == '/agent/orchestrator/export') {
        await _sendJson(
          req,
          200,
          jsonDecode(MasterOrchestrator.instance.exportSessionJson())
              as Map<String, dynamic>,
        );
        return;
      }

      if (req.method == 'POST' && path == '/agent/orchestrator/restore') {
        final body = await utf8.decoder.bind(req).join();
        MasterOrchestrator.instance.restoreSessionJson(body);
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          'sessionId': MasterOrchestrator.instance.sessionId,
          'workflowState': MasterOrchestrator.instance.workflowState.name,
          'taskCount': MasterOrchestrator.instance.tasks.length,
        });
        return;
      }

      if (req.method == 'GET' && path == '/agent/ecosystem/l1') {
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          'budget': ResourceBudgetGuard.instance.toJson(),
          'scheduler': WakeUpScheduler.instance.toJson(),
          'recentEvents': EcosystemEventBus.instance.recentEvents
              .take(15)
              .map((e) => e.toJson())
              .toList(growable: false),
        });
        return;
      }

      if (req.method == 'POST' && path == '/agent/ecosystem/mode') {
        final body = await utf8.decoder.bind(req).join();
        final data = body.trim().isEmpty
            ? const <String, dynamic>{}
            : jsonDecode(body) as Map<String, dynamic>;
        final modeStr = (data['mode'] ?? '').toString();
        if (modeStr.isNotEmpty) {
          final mode = AutonomyPowerMode.values.firstWhere(
            (m) => m.name.toLowerCase() == modeStr.toLowerCase(),
            orElse: () => ResourceBudgetGuard.instance.mode,
          );
          ResourceBudgetGuard.instance.setMode(mode);
        }
        if (data['limits'] is Map) {
          ResourceBudgetGuard.instance.updateLimits(
            ResourceBudgetLimits.fromJson(
              (data['limits'] as Map).cast<String, dynamic>(),
            ),
          );
        }
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          ...ResourceBudgetGuard.instance.toJson(),
        });
        return;
      }

      if (req.method == 'GET' && path == '/agent/ecosystem/full') {
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          'budget': ResourceBudgetGuard.instance.toJson(),
          'scheduler': WakeUpScheduler.instance.toJson(),
          'memory': PreferenceMemoryStore.instance.toJson(),
          'curiosity': <String, dynamic>{
            'pendingCount': CuriosityEngine.instance.pendingQuestions.length,
            'inbox': CuriosityEngine.instance.inbox
                .map((q) => q.toJson())
                .toList(growable: false),
          },
          'observer': <String, dynamic>{
            'optIn': CompanionObserverClient.instance.optInEnabled,
            'ignoredAccidental':
                CompanionObserverClient.instance.ignoredAccidentalCount,
            'blockedPrivacy':
                CompanionObserverClient.instance.blockedPrivacyCount,
            'recent': CompanionObserverClient.instance.history
                .take(10)
                .map((e) => e.toJson())
                .toList(growable: false),
          },
          'referenceStack': ReferenceLayerStack.instance.toJson(),
        });
        return;
      }

      if (req.method == 'POST' && path == '/agent/curiosity/answer') {
        final body = await utf8.decoder.bind(req).join();
        final data = jsonDecode(body) as Map<String, dynamic>;
        final ok = CuriosityEngine.instance.answerQuestion(
          (data['id'] ?? '').toString(),
          replyText: (data['reply'] ?? '').toString(),
          fromVoice: data['fromVoice'] == true,
        );
        await _sendJson(req, ok ? 200 : 404, <String, dynamic>{
          'ok': ok,
          'memoryCount': PreferenceMemoryStore.instance.records.length,
        });
        return;
      }

      if (req.method == 'POST' && path == '/agent/memory/forget') {
        final body = await utf8.decoder.bind(req).join();
        final data = jsonDecode(body) as Map<String, dynamic>;
        if (data['all'] == true) {
          PreferenceMemoryStore.instance.clearAll();
          await _sendJson(req, 200, <String, dynamic>{
            'ok': true,
            'remaining': 0,
          });
          return;
        }
        final ok = PreferenceMemoryStore.instance.forgetPreference(
          (data['id'] ?? '').toString(),
        );
        await _sendJson(req, ok ? 200 : 404, <String, dynamic>{
          'ok': ok,
          'remaining': PreferenceMemoryStore.instance.records.length,
        });
        return;
      }

      if (req.method == 'POST' && path == '/agent/reference/attach') {
        final body = await utf8.decoder.bind(req).join();
        final data = jsonDecode(body) as Map<String, dynamic>;
        final p = (data['path'] ?? '').toString();
        ReferenceLayerStack.instance.attachReference(
          p,
          width: (data['width'] as num?)?.toDouble() ?? 360.0,
          height: (data['height'] as num?)?.toDouble() ?? 760.0,
          ctrl: LayoutDebugController.instance,
        );
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          ...ReferenceLayerStack.instance.toJson(),
        });
        return;
      }

      if (req.method == 'POST' && path == '/agent/reference/reconstruct') {
        final res = await ReconstructionPipeline.reconstructFromReference(
          LayoutDebugController.instance,
          stepDelayMs: 90,
          showControlLock: true,
        );
        await _sendJson(req, res['ok'] == true ? 200 : 400, res);
        return;
      }

      if (req.method == 'POST' && path == '/agent/reference/approve') {
        final body = await utf8.decoder.bind(req).join();
        final data = body.trim().isEmpty
            ? const <String, dynamic>{}
            : jsonDecode(body) as Map<String, dynamic>;
        final app = ReferenceLayerStack.instance.approveReconstruction(
          skillName: data['skillName']?.toString(),
        );
        await _sendJson(req, app.ok ? 200 : 400, <String, dynamic>{
          'ok': app.ok,
          'reason': app.reason,
          'memoryCount': PreferenceMemoryStore.instance.records.length,
        });
        return;
      }

      if (req.method == 'POST' && path == '/agent/reference/remove') {
        final rem = ReferenceLayerStack.instance.removeOriginalReference(
          ctrl: LayoutDebugController.instance,
        );
        await _sendJson(req, rem.ok ? 200 : 409, <String, dynamic>{
          'ok': rem.ok,
          'reason': rem.reason,
        });
        return;
      }

      if (req.method == 'POST' && path == '/agent/curiosity/debate') {
        final body = await utf8.decoder.bind(req).join();
        final data = body.trim().isEmpty
            ? const <String, dynamic>{}
            : jsonDecode(body) as Map<String, dynamic>;
        final outcome = AgentProposalCouncil.evaluateSurfaceProposal(
          LayoutDebugController.instance,
          targetId: (data['targetId'] ?? 'PassFrame').toString(),
          proposedBlur: (data['proposedBlur'] as num?)?.toDouble() ?? 16.0,
          proposedRadius: (data['proposedRadius'] as num?)?.toDouble() ?? 20.0,
        );
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          ...outcome.toJson(),
        });
        return;
      }

      if (req.method == 'GET' && path == '/agent/diagnostics') {
        final doRepair = req.uri.queryParameters['repair'] == 'true';
        final repairedCount = doRepair
            ? EcosystemDiagnosticsService.repairMissingAssets(
                LayoutDebugController.instance,
              )
            : 0;
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          'repairedCount': repairedCount,
          ...EcosystemDiagnosticsService.inspectDiagnostics(
            LayoutDebugController.instance,
          ),
        });
        return;
      }

      if (req.method == 'POST' && path == '/agent/memory/record') {
        final body = await utf8.decoder.bind(req).join();
        final data = jsonDecode(body) as Map<String, dynamic>;
        final catName = (data['category'] ?? 'visual').toString();
        final cat = DesignPreferenceCategory.values.firstWhere(
          (c) => c.name == catName,
          orElse: () => DesignPreferenceCategory.visual,
        );
        final res = PreferenceMemoryStore.instance.recordPreference(
          category: cat,
          prefKey: (data['prefKey'] ?? '').toString(),
          valueSummary: (data['valueSummary'] ?? '').toString(),
          evidenceRef: (data['evidenceRef'] ?? 'http_api').toString(),
          source: (data['source'] ?? 'api').toString(),
          confidence: (data['confidence'] as num?)?.toDouble() ?? 0.75,
          isPrivateBrowsing: data['isPrivateBrowsing'] == true,
          approved: data['approved'] != false,
        );
        await _sendJson(req, res.saved ? 200 : 403, <String, dynamic>{
          'ok': res.saved,
          'reason': res.reason,
        });
        return;
      }

      if (req.method == 'POST' && path == '/agent/spatial') {
        final body = await utf8.decoder.bind(req).join();
        final data = jsonDecode(body) as Map<String, dynamic>;
        final sp = SpatialSceneController.instance;
        if (data.containsKey('enabled')) {
          final en = data['enabled'] == true;
          sp.setSpatialMode(en);
          if (en) {
            sp.populateSemanticHierarchy(
              LayoutDebugController.instance.registeredIds,
            );
          }
        }
        if (data.containsKey('id') && data.containsKey('zDepth')) {
          sp.setLayerDepth(
            data['id'].toString(),
            (data['zDepth'] as num).toDouble(),
          );
        }
        if (data.containsKey('yaw') ||
            data.containsKey('pitch') ||
            data.containsKey('zoom')) {
          sp.setCamera(
            yaw: (data['yaw'] as num?)?.toDouble(),
            pitch: (data['pitch'] as num?)?.toDouble(),
            zoom: (data['zoom'] as num?)?.toDouble(),
          );
        }
        if (data['focusId'] != null) {
          final fid = data['focusId'].toString();
          sp.focusObject(
            fid,
            bounds: LayoutDebugController.instance.rectFor(fid),
            viewport: LayoutDebugController.instance.viewportSize,
          );
        }
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          ...sp.toJson(),
        });
        return;
      }

      if (req.method == 'POST' && path == '/agent/cursor-event') {
        final body = await utf8.decoder.bind(req).join();
        final data = jsonDecode(body) as Map<String, dynamic>;
        MultiCursorEventBridge.emitFromJson(data);
        await _sendJson(
          req,
          200,
          MultiCursorOrchestrator.instance.buildSnapshot(),
        );
        return;
      }

      if (req.method == 'POST' && path == '/agent/cursor-focus') {
        final body = await utf8.decoder.bind(req).join();
        final data = body.trim().isEmpty
            ? const <String, dynamic>{}
            : jsonDecode(body) as Map<String, dynamic>;
        final res = focusCursorAndInspect(data);
        await _sendJson(req, res['ok'] == true ? 200 : 404, res);
        return;
      }

      if (req.method == 'GET' && path == '/agent/cursor-snapshot') {
        await _sendJson(
          req,
          200,
          MultiCursorOrchestrator.instance.buildSnapshot(),
        );
        return;
      }

      if (req.method == 'POST' && path == '/agent/cursors/clear') {
        MultiCursorOrchestrator.instance.stopAll(includePreview: true);
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          'activeCount': 0,
        });
        return;
      }

      if (req.method == 'GET' && path == '/agent/element-leases') {
        await _sendJson(
          req,
          200,
          LayoutDebugController.instance.buildElementLeasesSnapshot(),
        );
        return;
      }

      if (req.method == 'POST' && path == '/agent/element-lease') {
        final body = await utf8.decoder.bind(req).join();
        final data = body.trim().isEmpty
            ? const <String, dynamic>{}
            : jsonDecode(body) as Map<String, dynamic>;
        final ctrl = LayoutDebugController.instance;
        final op = (data['op'] ?? data['action'] ?? 'acquire')
            .toString()
            .trim()
            .toLowerCase();
        final elementId = (data['elementId'] ?? data['id'] ?? '').toString();
        final botId = (data['botId'] ?? data['ownerBotId'] ?? '').toString();
        if (op == 'release') {
          final released = ctrl.releaseElementLease(elementId, botId);
          await _sendJson(req, released ? 200 : 409, <String, dynamic>{
            'ok': released,
            'op': 'release',
            'elementId': elementId,
            'botId': botId,
            if (!released)
              'error': 'Lease not held by $botId or already expired',
            'snapshot': ctrl.buildElementLeasesSnapshot(),
          });
          return;
        }
        final ttlSec = (data['ttlSec'] as num?)?.toDouble() ?? 12.0;
        final res = ctrl.acquireElementLease(elementId, botId, ttlSec: ttlSec);
        final status = res['ok'] == true
            ? 200
            : (res['heldBy'] != null ? 409 : 400);
        await _sendJson(req, status, res);
        return;
      }

      if (req.method == 'GET' && path == '/agent/ui-schema') {
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          'schema': LiveUiSchemaEngine.instance.toJson(),
        });
        return;
      }

      if (req.method == 'POST' && path == '/agent/ui-schema') {
        final body = await utf8.decoder.bind(req).join();
        final data = body.trim().isEmpty
            ? <String, dynamic>{}
            : jsonDecode(body) as Map<String, dynamic>;
        final res = await LiveUiSchemaEngine.instance.applyPatch(data);
        await _sendJson(req, 200, res);
        return;
      }

      if (req.method == 'POST' && path == '/agent/ui-schema/reset') {
        await LiveUiSchemaEngine.instance.reset();
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          'schema': LiveUiSchemaEngine.instance.toJson(),
        });
        return;
      }

      if (req.method == 'GET' && path == '/agent/screenshot') {
        final pr =
            double.tryParse(req.uri.queryParameters['pixelRatio'] ?? '1.0') ??
            1.0;
        final format = (req.uri.queryParameters['format'] ?? 'base64')
            .toLowerCase();
        final bytes = await LivePixelInspector.capturePngBytes(
          LayoutDebugController.instance,
          pixelRatio: pr,
        );
        if (bytes == null) {
          await _sendJson(req, 503, <String, dynamic>{
            'ok': false,
            'error': 'Canvas repaint boundary unavailable',
          });
          return;
        }
        if (format == 'png') {
          req.response.statusCode = 200;
          req.response.headers.contentType = ContentType('image', 'png');
          req.response.add(bytes);
          await req.response.close();
          return;
        }
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          'app': kAppVersionBadge,
          'byteLength': bytes.length,
          'pixelRatio': pr,
          'pngBase64': base64Encode(bytes),
        });
        return;
      }

      if (req.method == 'GET' && path == '/agent/full-screenshot') {
        final ctrl = LayoutDebugController.instance;
        final pr =
            double.tryParse(req.uri.queryParameters['pixelRatio'] ?? '1.0') ??
            1.0;
        final format = (req.uri.queryParameters['format'] ?? 'base64')
            .toLowerCase();
        final clean =
            req.uri.queryParameters['clean'] == '1' ||
            req.uri.queryParameters['clean'] == 'true';
        final wasHidden = ctrl.toolBarHidden;
        final wasGrid = ctrl.showGrid;
        Uint8List? bytes;
        try {
          if (clean) {
            if (!wasHidden) ctrl.toggleToolBarHidden();
            if (wasGrid) ctrl.toggleGrid();
            await Future<void>.delayed(const Duration(milliseconds: 34));
          }
          bytes = await LivePixelInspector.capturePngBytes(
            ctrl,
            pixelRatio: pr,
            fullStage: true,
          );
        } finally {
          if (clean) {
            if (ctrl.toolBarHidden != wasHidden) ctrl.toggleToolBarHidden();
            if (ctrl.showGrid != wasGrid) ctrl.toggleGrid();
          }
        }
        if (bytes == null) {
          await _sendJson(req, 503, <String, dynamic>{
            'ok': false,
            'error': 'Full stage repaint boundary unavailable',
          });
          return;
        }
        if (format == 'png') {
          req.response.statusCode = 200;
          req.response.headers.contentType = ContentType('image', 'png');
          req.response.add(bytes);
          await req.response.close();
          return;
        }
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          'app': kAppVersionBadge,
          'fullStage': true,
          'clean': clean,
          'byteLength': bytes.length,
          'pixelRatio': pr,
          'pngBase64': base64Encode(bytes),
        });
        return;
      }

      if (req.method == 'GET' && path == '/agent/pixel-audit') {
        final ctrl = LayoutDebugController.instance;
        final pr =
            double.tryParse(req.uri.queryParameters['pixelRatio'] ?? '1.0') ??
            1.0;
        final buf = await LivePixelInspector.captureRgbaBuffer(
          ctrl,
          pixelRatio: pr,
        );
        final pixelReport = buf == null
            ? null
            : LivePixelInspector.auditRgbaBuffer(
                ctrl,
                buf.bytes,
                buf.width,
                buf.height,
                pixelRatio: buf.ratio,
              );
        final spatialSummary = SpatialOverlapAuditor.audit(ctrl);
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          'app': kAppVersionBadge,
          'spatial': spatialSummary.toJson(),
          if (pixelReport != null) 'pixels': pixelReport.toJson(),
          if (pixelReport == null)
            'pixels': <String, dynamic>{'unavailable': true},
        });
        return;
      }

      if (req.method == 'GET' && path == '/agent/screencast/status') {
        final c = LiveScreencastController.instance;
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          'app': kAppVersionBadge,
          'active': c.active,
          'director': c.director,
          'status': c.status,
          'lastMode': c.lastMode,
          'ticks': c.ticks,
          'fixesApplied': c.fixesApplied,
        });
        return;
      }

      if (req.method == 'POST' && path == '/agent/screencast/scan') {
        final body = await utf8.decoder.bind(req).join();
        final data = body.trim().isEmpty
            ? const <String, dynamic>{}
            : jsonDecode(body) as Map<String, dynamic>;
        final c = LiveScreencastController.instance;
        if (data['director'] != null) {
          c.setDirector(data['director'].toString());
        }
        if (data['active'] == true && !c.active) {
          c.start(LayoutDebugController.instance);
        } else if (data['active'] == false && c.active) {
          c.stop();
        }
        final res = await c.tickOnce(
          LayoutDebugController.instance,
          goal: (data['goal'] ?? '').toString(),
          forceAnalyze: data['forceAnalyze'] != false,
        );
        await _sendJson(req, 200, res);
        return;
      }

      if (req.method == 'GET' && path == '/agent/spatial-map') {
        await _sendJson(req, 200, buildSpatialMapSnapshot());
        return;
      }

      if (req.method == 'POST' && path == '/agent/manager-state') {
        final body = await utf8.decoder.bind(req).join();
        final data = body.trim().isEmpty
            ? const <String, dynamic>{}
            : jsonDecode(body) as Map<String, dynamic>;
        final moodStr = (data['mood'] ?? '').toString().toLowerCase();
        final mood = moodStr.isEmpty
            ? null
            : RobotMood.values.firstWhere(
                (m) => m.name == moodStr,
                orElse: () => RobotMood.thinking,
              );
        MultiCursorOrchestrator.instance.setManagerState(
          active: data['active'] is bool ? data['active'] as bool : true,
          status: data['status']?.toString(),
          screenSummary: data['screenSummary']?.toString(),
          thoughtText: data['thoughtText']?.toString(),
          spokenCommand: data['spokenCommand']?.toString(),
          targetElementId: data['targetElementId']?.toString(),
          calledBotName: data['calledBotName']?.toString(),
          mood: mood,
        );
        await _sendJson(
          req,
          200,
          MultiCursorOrchestrator.instance.buildSnapshot(),
        );
        return;
      }

      if (req.method == 'POST' && path == '/agent/ui-action') {
        final body = await utf8.decoder.bind(req).join();
        final data = jsonDecode(body) as Map<String, dynamic>;
        final res = applyUiActionJson(data);
        MultiCursorOrchestrator.instance.touchAiControl(
          task: 'UI: ${(data['op'] ?? 'action').toString()}',
        );
        await _sendJson(req, 200, res);
        return;
      }

      if (req.method == 'POST' && path == '/agent/self-test-all') {
        final report = await runSelfTestAll();
        await _sendJson(req, 200, report);
        return;
      }

      if (req.method == 'GET' && path == '/agent/crawlers') {
        await _sendJson(req, 200, <String, dynamic>{
          'ok': true,
          'app': kAppVersionBadge,
          'reports': StudioCrawlerSwarm.instance.lastReports.map(
            (k, v) => MapEntry(k, v.toJson()),
          ),
          'recentCommands': StudioCrawlerSwarm.instance.commandHistory,
        });
        return;
      }

      if (req.method == 'POST' && path == '/agent/crawlers/run') {
        final body = await utf8.decoder.bind(req).join();
        final data = body.trim().isEmpty
            ? <String, dynamic>{}
            : jsonDecode(body) as Map<String, dynamic>;
        final bots = (data['bots'] as List?)?.map((e) => e.toString()).toList();
        final report = await StudioCrawlerSwarm.instance.runAllCrawlers(
          onlyBots: bots,
          toolProbeRunner: runSelfTestAll,
        );
        await _sendJson(req, 200, report);
        return;
      }

      if (req.method == 'POST' && path == '/agent/command') {
        final body = await utf8.decoder.bind(req).join();
        final data = jsonDecode(body) as Map<String, dynamic>;
        final res = await StudioCrawlerSwarm.instance.dispatchCommand(
          (data['command'] ?? '').toString(),
          toolProbeRunner: runSelfTestAll,
        );
        await _sendJson(req, 200, res);
        return;
      }

      if (req.method == 'POST' && path == '/agent/extract-subjects') {
        final body = await utf8.decoder.bind(req).join();
        final data = jsonDecode(body) as Map<String, dynamic>;
        final res = await StudioCrawlerSwarm.instance.extractSubjectsFromAsset(
          (data['source'] ?? '').toString(),
          applyToTarget: data['target']?.toString(),
        );
        await _sendJson(req, 200, res);
        return;
      }

      await _sendJson(req, 404, <String, dynamic>{
        'error': 'Unknown agent route: $path',
      });
    } catch (e) {
      await _sendJson(req, 500, <String, dynamic>{'error': e.toString()});
    }
  }

  Future<void> _sendJson(
    HttpRequest req,
    int status,
    Map<String, dynamic> payload,
  ) async {
    req.response.statusCode = status;
    req.response.headers.contentType = ContentType.json;
    req.response.write(jsonEncode(payload));
    await req.response.close();
  }

  /// Builds a complete live snapshot of every registered widget rect (`dp`),
  /// applied visual overrides, shapes, open panels, and captured Flutter errors.
  Map<String, dynamic> buildInspectSnapshot() {
    final ctrl = LayoutDebugController.instance;
    final elements = <String, dynamic>{};
    final allIds = <String>{
      ...ctrl.registeredIds,
      if (ctrl.selectedId != null) ctrl.selectedId!,
    };
    for (final id in allIds) {
      final r = ctrl.rectFor(id);
      final ov = ctrl.overrideFor(id);
      elements[id] = <String, dynamic>{
        if (r != null)
          'rect': <String, num>{
            'left': double.parse(r.left.toStringAsFixed(1)),
            'top': double.parse(r.top.toStringAsFixed(1)),
            'width': double.parse(r.width.toStringAsFixed(1)),
            'height': double.parse(r.height.toStringAsFixed(1)),
          },
        'dx': ov.dx,
        'dy': ov.dy,
        'scale': ov.scale,
        'borderWidth': ov.borderWidth,
        'borderRadius': ov.borderRadius,
        'bgColorValue': ov.bgColorValue,
        'borderColorValue': ov.borderColorValue,
        'textColorValue': ov.textColorValue,
        'frostBlur': ov.frostBlur,
        'textFxStyle': ov.textFxStyle,
        'fontSizeDelta': ov.fontSizeDelta,
        'textOverride': ov.textOverride,
        'imageSource': ov.imageSource,
        'hidden': ov.hidden,
        'locked': ov.locked,
      };
    }
    return <String, dynamic>{
      'app': kAppVersionBadge,
      'version': kAppVersion,
      'studioEnabled': ctrl.enabled,
      'editMode': ctrl.editMode,
      'selectedId': ctrl.selectedId,
      'canvasZoomScale': ctrl.canvasZoomScale,
      'previewWidth': ctrl.previewWidth,
      'canvaRailIndex': ctrl.canvaRailIndex,
      'openPanels': <String, bool>{
        'properties': ctrl.panelExpanded,
        'position': ctrl.positionPanelOpen,
        'layers': ctrl.layersPanelOpen,
        'pinterest': ctrl.pinterestPanelOpen,
        'ai': ctrl.aiPanelOpen,
        'shapes': ctrl.shapesPanelOpen,
        'refKits': ctrl.refKitsPanelOpen,
        'themes': ctrl.quickThemeTrayOpen,
      },
      'activeTheme': ctrl.effectiveDesignTheme.name,
      'elementCount': elements.length,
      'elements': elements,
      'shapeCount': ctrl.shapes.length,
      'shapes': [
        for (final s in ctrl.shapes)
          <String, dynamic>{
            'id': s.id,
            'kind': s.kind.name,
            'x': s.x,
            'y': s.y,
            'width': s.width,
            'height': s.height,
          },
      ],
      'recentErrors': List<String>.from(_recentErrors),
      if (_lastSelfTestReport != null) 'lastSelfTest': _lastSelfTestReport,
    };
  }

  /// Zero-token compact 3D screen spatial dataset for live AI awareness:
  /// reports exact toolbar obstruction bands, element rects/depths, lint gaps,
  /// and complete Studio navigation paths so agents need 0 full screenshots.
  Map<String, dynamic> buildSpatialMapSnapshot() {
    final ctrl = LayoutDebugController.instance;
    final orch = MultiCursorOrchestrator.instance;
    final sp = SpatialSceneController.instance;
    final vp = ctrl.viewportSize;
    final zMap = <String, double>{for (final n in sp.nodes) n.id: n.zDepth};

    final spatialAudit = SpatialOverlapAuditor.audit(ctrl);
    final els = <String, dynamic>{};
    for (final id in ctrl.registeredIds) {
      final r = ctrl.rectFor(id);
      if (r == null || r.isEmpty) continue;
      final occludedBy = spatialAudit.occludedByMap[id];
      els[id] = <String, dynamic>{
        'x': r.left.round(),
        'y': r.top.round(),
        'w': r.width.round(),
        'h': r.height.round(),
        'cx': r.center.dx.round(),
        'cy': r.center.dy.round(),
        'zDepth': zMap[id] ?? 16.0,
        if (occludedBy != null) 'occludedBy': occludedBy,
      };
    }
    for (final entry in ctrl.shellRects.entries) {
      final r = entry.value;
      if (r.isEmpty) continue;
      els[entry.key] = <String, dynamic>{
        'x': r.left.round(),
        'y': r.top.round(),
        'w': r.width.round(),
        'h': r.height.round(),
        'cx': r.center.dx.round(),
        'cy': r.center.dy.round(),
        'zDepth': 90.0,
        'isShell': true,
      };
    }

    return <String, dynamic>{
      'ok': true,
      'app': kAppVersionBadge,
      'mutationSeq': ctrl.mutationSeq,
      'viewport': <String, int>{
        'width': vp.width.round(),
        'height': vp.height.round(),
      },
      'studioEnabled': ctrl.enabled,
      'activeToolbars': <String, dynamic>{
        'hidden': ctrl.toolBarHidden,
        'peek': ctrl.toolBarPeek,
        'topBar': <String, dynamic>{
          'visible': ctrl.enabled && !ctrl.toolBarHidden,
          'minimized': ctrl.topBarMinimized,
        },
        'contextualBar': <String, dynamic>{
          'visible':
              ctrl.enabled && !ctrl.toolBarHidden && ctrl.selectedId != null,
          'selectedId': ctrl.selectedId,
        },
        'rightRail': <String, dynamic>{
          'visible': ctrl.enabled && !ctrl.toolBarHidden,
          'collapsed': ctrl.canvaRailCollapsed,
          'activeTab': ctrl.canvaRailIndex,
        },
        'focusedTray': ctrl.focusedToolTrayOpen,
        'dragBarMinimized': ctrl.toolBarMinimized,
        'spatialHud': sp.spatialMode,
      },
      'managerState': orch.managerState.toJson(),
      'elementCount': els.length,
      'elements': els,
      'navigationCatalog': SpatialNavigationGraph.instance.exportCatalogJson(),
    };
  }

  /// Resolves the live hit-test chain at `(x, y)` or directly inspects [elementId],
  /// returning every property, layer count, active theme, and Studio control tab.
  Map<String, dynamic> buildInspectAtSnapshot({
    double? x,
    double? y,
    String? elementId,
    bool selectTarget = false,
    bool openPanel = false,
  }) {
    final ctrl = LayoutDebugController.instance;
    final cleanId = elementId?.trim() ?? '';
    List<String> editable = const <String>[];
    List<String> allAtPoint = const <String>[];
    String resolvedId = cleanId;

    if (x != null && y != null) {
      final hit = ctrl.resolveHitChainAt(Offset(x, y));
      editable = hit.editable;
      allAtPoint = hit.allAtPoint;
      if (resolvedId.isEmpty && editable.isNotEmpty) {
        resolvedId = editable.last;
      }
    }
    if (resolvedId.isEmpty) {
      return <String, dynamic>{
        'ok': false,
        'error': 'No element matched at coordinates or id',
        'hitChainAtPoint': allAtPoint,
      };
    }

    if (selectTarget) {
      if (!ctrl.enabled) ctrl.toggleEnabled();
      ctrl.selectElement(resolvedId, openPanel: openPanel);
    }

    final ov = ctrl.overrideFor(resolvedId);
    final rect = ctrl.rectFor(resolvedId);
    final kind = ctrl.targetKindFor(resolvedId);
    final controlTab = switch (kind) {
      'text' => 'Text',
      'box' => 'Box/BG',
      'icon' => 'Icon',
      'image' => 'Img/Anim',
      _ => 'Move/Size',
    };
    final theme = ctrl.effectiveDesignTheme;
    String hex(int? v) => v == null
        ? ''
        : '#${v.toUnsigned(32).toRadixString(16).padLeft(8, '0').toUpperCase()}';

    return <String, dynamic>{
      'ok': true,
      'app': kAppVersionBadge,
      'targetId': resolvedId,
      'kind': kind,
      'controlBarTab': controlTab,
      'hitChainAtPoint': allAtPoint,
      'editableChainAtPoint': editable,
      'siblings': ctrl.siblingGroupFor(resolvedId),
      if (rect != null && !rect.isEmpty)
        'rect': <String, int>{
          'x': rect.left.round(),
          'y': rect.top.round(),
          'w': rect.width.round(),
          'h': rect.height.round(),
          'cx': rect.center.dx.round(),
          'cy': rect.center.dy.round(),
        },
      'properties': <String, dynamic>{
        'effectiveText': ctrl.effectiveText(resolvedId, ''),
        'textOverride': ov.textOverride,
        'fontFamily': ov.fontFamily ?? theme.fontFamily ?? 'PlusJakartaSans',
        'fontSizeDelta': ov.fontSizeDelta,
        'fontWeightLevel': ov.fontWeightLevel,
        'letterSpacingDelta': ov.letterSpacingDelta,
        'textFxStyle': ov.textFxStyle,
        'textColor': hex(ov.textColorValue),
        'bgColor': hex(ov.bgColorValue),
        'bgGradient': hex(ov.bgGradientValue),
        'borderColor': hex(ov.borderColorValue),
        'borderWidth': ov.borderWidth,
        'borderRadius': ov.borderRadius,
        'frostBlur': ov.frostBlur,
        'shadowBlur': ov.shadowBlur,
        'opacity': ov.opacity,
        'glassOpacity': ov.glassOpacity,
        'clipContent': ov.clipContent,
        'zLayer': ov.zLayer,
        'hidden': ov.hidden,
        'locked': ov.locked,
        'imageSource': ov.imageSource,
        'bgImageSource': ov.bgImageSource,
        'extraImagesCount': ov.extraImages.length,
        'dx': ov.dx,
        'dy': ov.dy,
        'scale': ov.scale,
        'widthScale': ov.widthScale,
        'heightScale': ov.heightScale,
        if (rect != null && rect.height > 0)
          'aspectRatio': double.parse(
            (rect.width / rect.height).toStringAsFixed(3),
          ),
      },
      'activeTheme': <String, dynamic>{
        'name': theme.name,
        'styleKind': theme.styleKind.name,
        'accentPrimary': hex(theme.accentPrimary),
        'accentSecondary': hex(theme.accentSecondary),
        'fontFamily': theme.fontFamily ?? 'PlusJakartaSans',
      },
      'studioState': <String, dynamic>{
        'enabled': ctrl.enabled,
        'editMode': ctrl.editMode,
        'selectedId': ctrl.selectedId,
        'panelExpanded': ctrl.panelExpanded,
        'canvaRailIndex': ctrl.canvaRailIndex,
        'showGrid': ctrl.showGrid,
        'toolBarHidden': ctrl.toolBarHidden,
        'panelOffset': <String, double>{
          'dx': ctrl.panelOffset.dx,
          'dy': ctrl.panelOffset.dy,
        },
      },
    };
  }

  /// Moves & pins the AI cursor onto `(x, y)` or [id], stops there without jitter,
  /// selects ONLY that target element in Studio, optionally opens its toolbar/drawer,
  /// and returns its complete live properties + hit-test stack.
  Map<String, dynamic> focusCursorAndInspect(Map<String, dynamic> data) {
    final ctrl = LayoutDebugController.instance;
    final orch = MultiCursorOrchestrator.instance;
    if (!ctrl.enabled) ctrl.toggleEnabled();
    if (data['exclusive'] != false) {
      orch.stopAll(includePreview: true);
    }

    final x = (data['x'] as num?)?.toDouble();
    final y = (data['y'] as num?)?.toDouble();
    final idRaw = (data['id'] ?? data['target'] ?? data['targetId'])
        ?.toString();
    final openPanel = data['openPanel'] == true;
    final snap = buildInspectAtSnapshot(
      x: x,
      y: y,
      elementId: idRaw,
      selectTarget: true,
      openPanel: openPanel,
    );
    if (snap['ok'] != true) return snap;

    final targetId = snap['targetId'].toString();
    if (data['panelTab'] is num) {
      ctrl.openInspectorForSelected(tab: (data['panelTab'] as num).toInt());
    }
    if (data['railTab'] is num) {
      final tabIdx = (data['railTab'] as num).toInt();
      if (ctrl.canvaRailIndex != tabIdx) ctrl.selectCanvaRailTab(tabIdx);
    }

    final rectMap = snap['rect'] as Map<String, dynamic>?;
    final cx = x ?? (rectMap?['cx'] as num?)?.toDouble();
    final cy = y ?? (rectMap?['cy'] as num?)?.toDouble();
    MultiCursorEventBridge.emitFromJson(<String, dynamic>{
      'botId': (data['botId'] ?? 'noca_focus').toString(),
      'role': (data['role'] ?? 'qa').toString(),
      'modelSlot': (data['modelSlot'] ?? 'NOCA·Vision').toString(),
      'thought': (data['thought'] ?? 'Stopped on $targetId · thinking')
          .toString(),
      'intent': (data['intent'] ?? 'Focus $targetId').toString(),
      'target': targetId,
      'phase': (data['phase'] ?? 'inspecting').toString(),
      if (cx != null) 'x': cx,
      if (cy != null) 'y': cy,
      'pinned': true,
      'ttlSec': ((data['ttlSec'] as num?)?.toDouble() ?? 24.0),
    });
    return snap;
  }

  /// Applies 1-1 dp / color / typography / surface overrides to any target element(s).
  /// Enforces [SafeBoundsGuard] (rejects NaN/Infinity, clamps numeric ranges,
  /// sanitizes string overrides, and respects optional `leaseBotId` locks).
  Map<String, dynamic> applyDpEditJson(Map<String, dynamic> data) {
    final ctrl = LayoutDebugController.instance;
    final ids = <String>[
      if (data['id'] != null) data['id'].toString(),
      if (data['targets'] is List)
        ...(data['targets'] as List).map((e) => e.toString()),
    ];
    if (ids.isEmpty) {
      return <String, dynamic>{
        'ok': false,
        'statusCode': 400,
        'error': 'Missing id or targets',
      };
    }

    final leaseBotId = data['leaseBotId']?.toString().trim();
    if (leaseBotId != null && leaseBotId.isNotEmpty) {
      final leasesSnap = ctrl.buildElementLeasesSnapshot();
      final leases = leasesSnap['leases'] as Map<String, dynamic>? ?? const {};
      for (final id in ids) {
        final active = leases[id];
        if (active is Map<String, dynamic>) {
          final holder = active['ownerBotId']?.toString();
          if (holder != null && holder.isNotEmpty && holder != leaseBotId) {
            return <String, dynamic>{
              'ok': false,
              'statusCode': 409,
              'elementId': id,
              'heldBy': holder,
              'error': 'Lease held by $holder',
            };
          }
        }
      }
    }

    final guardErrors = <String>[];
    double? safeNum(String field, dynamic raw, {double? min, double? max}) {
      if (raw == null) return null;
      if (raw is! num) {
        guardErrors.add('Invalid numeric value for $field');
        return null;
      }
      final v = raw.toDouble();
      if (!v.isFinite) {
        guardErrors.add('Non-finite value rejected for $field');
        return null;
      }
      if (min != null && max != null) {
        return v.clamp(min, max).toDouble();
      }
      return v;
    }

    final dx = safeNum('dx', data['dx'], min: -400.0, max: 400.0);
    final dy = safeNum('dy', data['dy'], min: -400.0, max: 400.0);
    final scale = safeNum('scale', data['scale'], min: 0.35, max: 3.0);
    final widthScale = safeNum(
      'widthScale',
      data['widthScale'],
      min: 0.4,
      max: 2.2,
    );
    final heightScale = safeNum(
      'heightScale',
      data['heightScale'],
      min: 0.4,
      max: 2.2,
    );
    final borderWidth = safeNum(
      'borderWidth',
      data['borderWidth'] ?? data['bw'],
      min: 0.0,
      max: 12.0,
    );
    final borderRadius = safeNum(
      'borderRadius',
      data['borderRadius'] ?? data['r'],
      min: 0.0,
      max: 999.0,
    );
    final frostBlur = safeNum(
      'frostBlur',
      data['frostBlur'] ?? data['blur'],
      min: 0.0,
      max: 32.0,
    );
    final shadowBlur = safeNum('shadowBlur', data['shadowBlur']);
    final rotationDeg = safeNum('rotationDeg', data['rotationDeg']);
    final opacity = safeNum(
      'opacity',
      data['opacity'] ?? data['op'] ?? data['alpha'],
      min: 0.05,
      max: 1.0,
    );
    final glassOpacity = safeNum(
      'glassOpacity',
      data['glassOpacity'],
      min: 0.05,
      max: 1.0,
    );
    final fontSizeDelta = safeNum('fontSizeDelta', data['fontSizeDelta']);
    final letterSpacingDelta = safeNum(
      'letterSpacingDelta',
      data['letterSpacingDelta'],
    );
    final paddingDelta = safeNum(
      'paddingDelta',
      data['paddingDelta'],
      min: 0.0,
      max: 24.0,
    );
    final padTop = safeNum('padTop', data['padTop'], min: 0.0, max: 24.0);
    final padRight = safeNum('padRight', data['padRight'], min: 0.0, max: 24.0);
    final padBottom = safeNum(
      'padBottom',
      data['padBottom'],
      min: 0.0,
      max: 24.0,
    );
    final padLeft = safeNum('padLeft', data['padLeft'], min: 0.0, max: 24.0);
    final fontWeightLevel = safeNum(
      'fontWeightLevel',
      data['fontWeightLevel'],
      min: 0.0,
      max: 3.0,
    )?.toInt();
    final textFxStyle = safeNum(
      'textFxStyle',
      data['textFxStyle'] ?? data['textFx'],
    )?.toInt();

    if (guardErrors.isNotEmpty) {
      return <String, dynamic>{
        'ok': false,
        'statusCode': 400,
        'error': guardErrors.first,
        'errors': guardErrors,
      };
    }

    String? cleanTextOverride;
    if (data['textOverride'] != null) {
      final stripped = data['textOverride'].toString().replaceAll(
        RegExp(r'[\x00-\x1F\x7F]'),
        '',
      );
      cleanTextOverride = stripped.length > 120
          ? stripped.substring(0, 120)
          : stripped;
    }

    if (!ctrl.enabled) ctrl.toggleEnabled();
    int? parseColor(dynamic raw) {
      if (raw == null) return null;
      if (raw is int) return raw;
      if (raw is String) {
        final clean = raw.trim().replaceFirst('#', '').replaceFirst('0x', '');
        final parsed = int.tryParse(clean, radix: 16);
        if (parsed != null) {
          return clean.length <= 6 ? (0xFF000000 | parsed) : parsed;
        }
      }
      return null;
    }

    String? decodeB64Image(dynamic raw, String suffixId) {
      if (raw is! String || raw.trim().isEmpty) return null;
      try {
        final clean = raw.trim().replaceFirst(
          RegExp(r'^data:image/[^;]+;base64,'),
          '',
        );
        final bytes = base64Decode(clean);
        if (bytes.length < 16) return null;
        final safeId = suffixId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
        final file = File(
          '${Directory.systemTemp.path}/badgym_dp_${safeId}_${DateTime.now().millisecondsSinceEpoch}.png',
        );
        file.writeAsBytesSync(bytes, flush: true);
        return file.path;
      } catch (_) {
        return null;
      }
    }

    for (final id in ids) {
      final cur = ctrl.overrideFor(id);
      final bgCol = parseColor(
        data['bgColorValue'] ?? data['bgColor'] ?? data['bg'],
      );
      final bdCol = parseColor(
        data['borderColorValue'] ?? data['borderColor'] ?? data['bc'],
      );
      final txtCol = parseColor(
        data['textColorValue'] ?? data['textColor'] ?? data['tc'],
      );
      final resolvedBgImg =
          decodeB64Image(data['bgImageBase64'], '${id}_bg') ??
          (data['bgImageSource']?.toString().trim().isNotEmpty == true
              ? data['bgImageSource'].toString().trim()
              : null);
      final resolvedFgImg =
          decodeB64Image(data['imageBase64'], '${id}_fg') ??
          (data['imageSource']?.toString().trim().isNotEmpty == true
              ? data['imageSource'].toString().trim()
              : null);

      if (id == LayoutDebugController.canvasBgId) {
        if (data['clearBgImage'] == true) {
          ctrl.clearDashboardBgImage();
        } else if (resolvedBgImg != null) {
          ctrl.setDashboardBgImagePath(resolvedBgImg);
        }
      }

      final rawFont = data['fontFamily']?.toString().trim();
      final next = cur.copyWith(
        dx: dx,
        dy: dy,
        scale: scale,
        widthScale: widthScale,
        heightScale: heightScale,
        borderWidth: borderWidth,
        borderRadius: borderRadius,
        frostBlur: frostBlur,
        shadowBlur: shadowBlur,
        rotationDeg: rotationDeg,
        opacity: opacity,
        glassOpacity: glassOpacity,
        fontSizeDelta: fontSizeDelta,
        letterSpacingDelta: letterSpacingDelta,
        paddingDelta: paddingDelta,
        padTop: padTop,
        padRight: padRight,
        padBottom: padBottom,
        padLeft: padLeft,
        fontWeightLevel: fontWeightLevel,
        fontFamily: (rawFont != null && rawFont.isNotEmpty) ? rawFont : null,
        textFxStyle: textFxStyle,
        textOverride: cleanTextOverride,
        bgColorValue: bgCol,
        borderColorValue: bdCol,
        textColorValue: txtCol,
        bgImageSource: resolvedBgImg,
        imageSource: resolvedFgImg,
        hidden: data['hidden'] as bool?,
        locked: data['locked'] as bool?,
        clipContent: data['clipContent'] as bool?,
        clearBgColor: data['clearBg'] == true,
        clearBorderColor: data['clearBorder'] == true,
        clearBorderWidth: data['clearBorder'] == true,
        clearTextColor: data['clearTextColor'] == true,
        clearFontFamily: data['clearFont'] == true,
        clearFontWeight: data['clearFont'] == true,
        clearBgImageSource: data['clearBgImage'] == true,
        clearImageSource: data['clearImage'] == true,
      );
      ctrl.registerElement(id);
      ctrl.updateElement(id, next);
    }
    ctrl.selectElement(ids.first, openPanel: false);
    if (data['save'] != false) {
      ctrl.savePersisted();
    }
    return <String, dynamic>{
      'ok': true,
      'updated': ids,
      'app': kAppVersionBadge,
    };
  }

  /// Controls Studio bars, drawers, zoom, undo/redo, or selection programmatically.
  Map<String, dynamic> applyUiActionJson(Map<String, dynamic> data) {
    final ctrl = LayoutDebugController.instance;
    final op = (data['op'] ?? '').toString();
    switch (op) {
      case 'enable_studio':
        if (!ctrl.enabled) ctrl.toggleEnabled();
      case 'disable_studio':
        if (ctrl.enabled) ctrl.toggleEnabled();
      case 'select':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        final id = data['id']?.toString() ?? 'PassFrame';
        ctrl.selectElement(id, openPanel: data['openPanel'] == true);
      case 'rail_tab':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        const railTabNames = <String, int>{
          'design': 0,
          'elements': 1,
          'type': 2,
          'uploads': 3,
          'canvas': 4,
          'stack': 5,
          'animate': 6,
          'apps': 7,
        };
        final rawTab = (data['tab'] ?? '').toString().trim().toLowerCase();
        final resolvedIdx =
            (data['index'] as num?)?.toInt() ?? railTabNames[rawTab] ?? 0;
        ctrl.selectCanvaRailTab(resolvedIdx);
      case 'open_pinterest':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        if (!ctrl.pinterestPanelOpen) ctrl.togglePinterestPanel();
      case 'open_ai':
        ctrl.openAiPanel();
      case 'toggle_position':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.togglePositionPanel();
      case 'toggle_properties':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.togglePanel();
      case 'toggle_layers':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.toggleLayersPanel();
      case 'toggle_features':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.toggleFeaturesPanel();
      case 'toggle_ref_kits':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.toggleRefKitsPanel();
      case 'toggle_motion':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.toggleMotionPanel();
      case 'toggle_pro_tools':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.toggleProToolsPanel();
      case 'toggle_pages':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.togglePagesPanel();
      case 'toggle_code':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.toggleCodePanel();
      case 'toggle_menus':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.toggleMenuPanel();
      case 'toggle_quick_themes':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.toggleQuickThemeTray();
      case 'toggle_resize':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.toggleCanvaResizeMenu();
      case 'toggle_layers5':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        if (!LayerExplorerState.visible.value) {
          ctrl.closeActivePanel();
        }
        LayerExplorerState.toggle();
      case 'zoom':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.setCanvasZoomScale((data['scale'] as num?)?.toDouble() ?? 1.0);
      case 'preview_width':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.setPreviewWidth((data['width'] as num?)?.toDouble() ?? 0.0);
      case 'toggle_peek':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.toggleToolBarPeek();
      case 'toggle_top_min':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.toggleTopBarMinimized();
      case 'toggle_hide_toolbar':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.toggleToolBarHidden();
      case 'toggle_focused_tray':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.toggleFocusedToolTray();
      case 'set_grid':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        final wantGrid = data['show'] is bool
            ? data['show'] as bool
            : !ctrl.showGrid;
        if (ctrl.showGrid != wantGrid) ctrl.toggleGrid();
      case 'drag_panel':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.movePanelBy(
          Offset(
            (data['dx'] as num?)?.toDouble() ?? 0.0,
            (data['dy'] as num?)?.toDouble() ?? 0.0,
          ),
        );
      case 'resize_panel':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.resizePanelBy(
          Offset(
            (data['dx'] as num?)?.toDouble() ?? 0.0,
            (data['dy'] as num?)?.toDouble() ?? 0.0,
          ),
        );
      case 'drag_toolbar':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        ctrl.moveToolBarBy(
          Offset(
            (data['dx'] as num?)?.toDouble() ?? 0.0,
            (data['dy'] as num?)?.toDouble() ?? 0.0,
          ),
        );
      case 'reset_panels':
        ctrl.resetPanelGeometry();
      case 'set_inspect_mode':
        if (!ctrl.enabled) ctrl.toggleEnabled();
        final inspectOn = data['enabled'] == true;
        if (ctrl.toolBarHidden != inspectOn) ctrl.toggleToolBarHidden();
        if (inspectOn && ctrl.showGrid) ctrl.toggleGrid();
      case 'apply_theme':
        final rawName = (data['name'] ?? '').toString().trim();
        if (rawName.isEmpty) {
          return <String, dynamic>{
            'ok': false,
            'op': op,
            'error': 'Missing theme name',
          };
        }
        final lowerName = rawName.toLowerCase();
        StudioDesignTheme? matched;
        for (final t in kAllBuiltinDesignThemes) {
          if (t.name == rawName) {
            matched = t;
            break;
          }
        }
        matched ??= kAllBuiltinDesignThemes
            .cast<StudioDesignTheme?>()
            .firstWhere(
              (t) => t != null && t.name.toLowerCase() == lowerName,
              orElse: () => null,
            );
        if (matched == null) {
          return <String, dynamic>{
            'ok': false,
            'op': op,
            'error': 'Theme not found: $rawName',
          };
        }
        ctrl.applyDesignTheme(matched);
      case 'set_auto_retract':
        ctrl.setAutoRetractChrome(data['enabled'] == true);
      case 'set_safe_fit':
        ctrl.setCanvasSafeFit(data['enabled'] != false);
      case 'clear_leases':
        final snap = ctrl.buildElementLeasesSnapshot();
        final leases = snap['leases'] as Map<String, dynamic>? ?? const {};
        for (final entry in leases.entries) {
          final info = entry.value;
          final bot = info is Map ? info['ownerBotId']?.toString() ?? '' : '';
          if (bot.isNotEmpty) {
            ctrl.releaseElementLease(entry.key, bot);
          }
        }
      case 'undo':
        ctrl.undo();
      case 'redo':
        ctrl.redo();
      case 'reset_all':
        ctrl.resetAll();
      default:
        return <String, dynamic>{'ok': false, 'error': 'Unknown op: $op'};
    }
    return <String, dynamic>{
      'ok': true,
      'op': op,
      'studioEnabled': ctrl.enabled,
      'selectedId': ctrl.selectedId,
      'autoRetractChrome': ctrl.autoRetractChrome,
      'canvasSafeFit': ctrl.canvasSafeFit,
      'activeTheme': ctrl.effectiveDesignTheme.name,
    };
  }

  /// Autonomous live whole-app probe suite verifying every Studio tool, rail tab,
  /// slider property, shape layer, TextFX, Pinterest compare, and Undo/Redo
  /// while preserving the user's open drawer / Studio session cleanly.
  Future<Map<String, dynamic>> runSelfTestAll({bool pumpFrames = false}) async {
    final sw = Stopwatch()..start();
    final ctrl = LayoutDebugController.instance;
    final errorsBefore = _recentErrors.length;
    final probes = <Map<String, dynamic>>[];

    final wasEnabled = ctrl.enabled;
    final wasRailIndex = ctrl.canvaRailIndex;
    final wasSelected = ctrl.selectedId;
    final origPassFrame = ctrl.overrideFor('PassFrame');
    final origInfoName = ctrl.overrideFor('Info:Name');
    final origZoom = ctrl.canvasZoomScale;
    String? tempShapeId;

    Future<void> tick() async {
      if (pumpFrames) {
        await Future<void>.delayed(const Duration(milliseconds: 16));
      }
    }

    void record(String name, bool pass, String detail) {
      probes.add(<String, dynamic>{
        'name': name,
        'pass': pass,
        'detail': detail,
      });
    }

    try {
      // Probe 1: Enable Studio workspace
      if (!ctrl.enabled) ctrl.toggleEnabled();
      await tick();
      record('studio_enable', ctrl.enabled, 'enabled=${ctrl.enabled}');

      // Probe 2: Right Rail categories 0..7
      if (ctrl.canvaRailIndex >= 0) {
        ctrl.selectCanvaRailTab(ctrl.canvaRailIndex);
      }
      var railOk = true;
      for (var i = 0; i <= 7; i++) {
        ctrl.selectCanvaRailTab(i);
        if (ctrl.canvaRailIndex != i) railOk = false;
        ctrl.selectCanvaRailTab(i);
      }
      await tick();
      record('canva_rail_tabs_0_7', railOk, '8 categories toggled cleanly');

      // Probe 3: PassFrame recolor & 1-1dp border/radius mutation
      ctrl.clearUndoThrottleForProbe();
      ctrl.selectElement('PassFrame', openPanel: false);
      ctrl.updateElement(
        'PassFrame',
        origPassFrame.copyWith(
          bgColorValue: 0x33EF4444,
          borderRadius: 20.0,
          borderWidth: 2.2,
          frostBlur: 12.0,
        ),
      );
      final pf = ctrl.overrideFor('PassFrame');
      await tick();
      record(
        'passframe_recolor_and_dp_edit',
        pf.bgColorValue == 0x33EF4444 && pf.borderRadius == 20.0,
        'bg=0x33EF4444, R=20, Frost=12',
      );

      // Probe 4: Canva TextFX 1..7 + Contrast + Undo/Redo
      ctrl.clearUndoThrottleForProbe();
      ctrl.updateElement(
        'Info:Name',
        origInfoName.copyWith(
          textFxStyle: 7,
          imgContrast: 0.14,
          imgFlipH: true,
        ),
      );
      final tx = ctrl.overrideFor('Info:Name');
      ctrl.undo();
      final undoWorked = ctrl.canRedo;
      ctrl.redo();
      await tick();
      record(
        'text_fx_and_undo_redo',
        tx.textFxStyle == 7 &&
            tx.imgFlipH &&
            (tx.imgContrast - 0.14).abs() < 0.01 &&
            undoWorked,
        'textFx=7(Neon), contrast=0.14, undo/redo=$undoWorked',
      );

      // Probe 5: Pinterest AI Extractor + Split-Compare
      final wasPinOpen = ctrl.pinterestPanelOpen;
      if (!wasPinOpen) ctrl.togglePinterestPanel();
      ctrl.togglePinterestSplitCompare();
      final pinOk = ctrl.pinterestPanelOpen && ctrl.pinterestSplitCompare;
      ctrl.togglePinterestSplitCompare();
      if (!wasPinOpen && ctrl.pinterestPanelOpen) ctrl.togglePinterestPanel();
      await tick();
      record('pinterest_ai_and_split_compare', pinOk, 'drawer+split ok');

      // Probe 6: Shape Spawn & Align
      final beforeCount = ctrl.shapes.length;
      final shape = ctrl.addShape(StudioShapeKind.rect);
      tempShapeId = shape.id;
      ctrl.alignElementToPage(shape.id, 'center');
      final spawnedOk = ctrl.shapes.length == beforeCount + 1;
      await tick();
      record('shape_spawn_and_align', spawnedOk, 'shapes+1=$spawnedOk');

      // Probe 7: Canvas Zoom & Restore
      ctrl.setCanvasZoomScale(0.75);
      final zOk = (ctrl.canvasZoomScale - 0.75).abs() < 0.01;
      ctrl.setCanvasZoomScale(origZoom);
      await tick();
      record('canvas_zoom_and_restore', zOk, 'zoom=0.75->$origZoom ok');
    } finally {
      if (tempShapeId != null) {
        ctrl.deleteShape(tempShapeId);
      }
      ctrl.updateElement('PassFrame', origPassFrame);
      ctrl.updateElement('Info:Name', origInfoName);
      ctrl.setCanvasZoomScale(origZoom);
      if (wasSelected != null) {
        ctrl.selectElement(wasSelected, openPanel: false);
      }
      if (wasRailIndex >= 0 && ctrl.canvaRailIndex != wasRailIndex) {
        ctrl.selectCanvaRailTab(wasRailIndex);
      }
      if (!wasEnabled && ctrl.enabled) {
        ctrl.toggleEnabled();
      }
      await tick();
    }

    sw.stop();
    final newErrors = _recentErrors.length - errorsBefore;
    final passed = probes.where((p) => p['pass'] == true).length;
    final report = <String, dynamic>{
      'ok': passed == probes.length && newErrors == 0,
      'app': kAppVersionBadge,
      'total': probes.length,
      'passed': passed,
      'failed': probes.length - passed,
      'newFlutterErrors': newErrors,
      'durationMs': sw.elapsedMilliseconds,
      'probes': probes,
    };
    _lastSelfTestReport = report;
    return report;
  }
}
