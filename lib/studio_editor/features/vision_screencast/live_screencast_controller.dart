import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../../studio_bridge_lint.dart';
import '../../studio_controller.dart';
import '../agent_runtime/agent_live_runtime.dart';
import '../memory/preference_memory_models.dart';
import '../memory/preference_memory_store.dart';
import '../multi_cursor_stage/multi_cursor_event_bridge.dart';
import '../multi_cursor_stage/multi_cursor_orchestrator.dart';
import '../multi_cursor_stage/robot_avatar_painter.dart';
import '../orchestrator/learned_guard_registry.dart';
import '../vision_diff/live_pixel_inspector.dart';
import '../vision_diff/spatial_overlap_auditor.dart';

/// Real-time "Screencast Vision -> Multi-Cursor Autonomous Studio Loop".
///
/// Watches live canvas frames (`LivePixelInspector.studioCanvasRepaintKey`) +
/// widget bounds (`SpatialOverlapAuditor`), skips unchanged idle frames at 0
/// AI tokens using a 16x16 perceptual luma signature, and streams diffs/crops
/// + spatial telemetry to `:8765/ecosystem/screencast-tick` (backed by the
/// owner's logged-in Pro CLI `opencode` / `codex` multimodal agents + local
/// zero-token guard solvers), falling back smoothly on-device if offline.
class LiveScreencastController extends ChangeNotifier
    with WidgetsBindingObserver {
  LiveScreencastController._();

  static final LiveScreencastController instance = LiveScreencastController._();

  Timer? _loopTimer;
  bool _active = false;
  bool _busy = false;
  bool _systemCapture = false;
  String _director = 'auto'; // auto | opencode | codex | local_only
  String _status = 'Off · Tap Live Cast to watch & auto-fix screen';
  String _lastMode = 'idle';
  int _ticks = 0;
  int _fixesApplied = 0;
  String _lastFrameSig = '';
  int _lastMutationSeq = -1;
  DateTime _lastExternalDispatch = DateTime.fromMillisecondsSinceEpoch(0);
  String bridgeUrl = 'http://127.0.0.1:8765';

  bool get active => _active;
  bool get busy => _busy;
  bool get systemCapture => _systemCapture;
  String get director => _director;
  String get status => _status;
  String get lastMode => _lastMode;
  int get ticks => _ticks;
  int get fixesApplied => _fixesApplied;

  static bool get _isTestBinding {
    try {
      return WidgetsBinding.instance.runtimeType.toString().contains(
        'TestWidgetsFlutterBinding',
      );
    } catch (_) {
      return false;
    }
  }

  void setDirector(String mode) {
    if (mode == 'auto' ||
        mode == 'opencode' ||
        mode == 'codex' ||
        mode == 'local_only') {
      _director = mode;
      notifyListeners();
    }
  }

  void toggleSystemCapture() {
    _systemCapture = !_systemCapture;
    notifyListeners();
  }

  void start(
    LayoutDebugController ctrl, {
    Duration interval = const Duration(milliseconds: 1600),
  }) {
    if (_active) return;
    _active = true;
    _status = 'Watching live canvas & layout (0 tok when steady)';
    WidgetsBinding.instance.addObserver(this);
    MultiCursorOrchestrator.instance.setManagerState(
      active: true,
      status: 'watching',
      screenSummary: 'Live Screencast Vision ON',
      thoughtText: 'Observing frame changes, pixel contrast & overlaps',
      spokenCommand: 'Real-time watchers active',
      mood: RobotMood.idle,
    );
    _loopTimer?.cancel();
    if (!_isTestBinding) {
      _loopTimer = Timer.periodic(interval, (_) {
        if (!_active || _busy) return;
        unawaited(tickOnce(ctrl));
      });
    }
    notifyListeners();
  }

  void stop({bool clearCursors = true}) {
    _loopTimer?.cancel();
    _loopTimer = null;
    if (_active) {
      WidgetsBinding.instance.removeObserver(this);
    }
    _active = false;
    _busy = false;
    _status = 'Paused';
    if (clearCursors) {
      MultiCursorOrchestrator.instance.setManagerState(
        active: false,
        status: 'idle',
        mood: RobotMood.idle,
      );
    }
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _active) {
      _loopTimer?.cancel();
      _loopTimer = null;
      _status = 'Background sleep (battery/quota saved)';
      notifyListeners();
    }
  }

  /// Computes a lightweight 64-bucket perceptual luma signature from raw RGBA.
  static String computeLumaSignature(Uint8List rgba, int width, int height) {
    if (width < 8 || height < 8 || rgba.length < width * height * 4) return '';
    final buf = StringBuffer();
    const grid = 8;
    for (int gy = 0; gy < grid; gy++) {
      final y = ((gy + 0.5) * height / grid).floor().clamp(0, height - 1);
      for (int gx = 0; gx < grid; gx++) {
        final x = ((gx + 0.5) * width / grid).floor().clamp(0, width - 1);
        final i = (y * width + x) * 4;
        final l = (rgba[i] * 3 + rgba[i + 1] * 6 + rgba[i + 2]) ~/ 160;
        buf.write(l.clamp(0, 15).toRadixString(16));
      }
    }
    return buf.toString();
  }

  /// Performs one complete real-time Observe -> Gate -> Diagnose -> Multi-Cursor
  /// Act -> Verify cycle. Returns `true` if any repair steps executed.
  Future<Map<String, dynamic>> tickOnce(
    LayoutDebugController ctrl, {
    String goal = '',
    bool forceAnalyze = false,
  }) async {
    if (_busy) {
      return <String, dynamic>{'ok': true, 'skipped': 'busy'};
    }
    _busy = true;
    _ticks++;
    notifyListeners();
    try {
      final spatialSummary = SpatialOverlapAuditor.audit(ctrl);
      final lintBefore = StudioLintEngine.audit(ctrl);

      PixelAuditReport? pixelReport;
      String? pngBase64;
      String sig = '';
      if (!_isTestBinding) {
        final buf = await LivePixelInspector.captureRgbaBuffer(ctrl);
        if (buf != null) {
          sig = computeLumaSignature(buf.bytes, buf.width, buf.height);
          pixelReport = LivePixelInspector.auditRgbaBuffer(
            ctrl,
            buf.bytes,
            buf.width,
            buf.height,
            pixelRatio: buf.ratio,
          );
        }
        if (forceAnalyze ||
            goal.isNotEmpty ||
            sig != _lastFrameSig ||
            ctrl.mutationSeq != _lastMutationSeq ||
            spatialSummary.overlapCount > 0 ||
            (pixelReport?.failures ?? 0) > 0) {
          final png = await LivePixelInspector.capturePngBytes(ctrl);
          if (png != null && png.isNotEmpty) {
            pngBase64 = base64Encode(png);
          }
        }
      }

      final hasDefect =
          spatialSummary.overlapCount > 0 ||
          (pixelReport?.failures ?? 0) > 0 ||
          lintBefore.contrastWarnings > 0 ||
          lintBefore.boundsWarnings > 0;
      final frameChanged = sig.isNotEmpty && sig != _lastFrameSig;
      final seqChanged = ctrl.mutationSeq != _lastMutationSeq;
      _lastFrameSig = sig.isEmpty ? _lastFrameSig : sig;
      _lastMutationSeq = ctrl.mutationSeq;

      if (!forceAnalyze &&
          goal.isEmpty &&
          !frameChanged &&
          !seqChanged &&
          !hasDefect) {
        _lastMode = 'watching_idle';
        _status = 'Watching cleanly · 0 defects (0 AI tok)';
        notifyListeners();
        return <String, dynamic>{
          'ok': true,
          'mode': 'watching_idle',
          'steps': 0,
        };
      }

      Map<String, dynamic>? bridgePlan;
      final now = DateTime.now();
      if (!_isTestBinding &&
          _director != 'local_only' &&
          (pngBase64 != null || _systemCapture) &&
          (forceAnalyze ||
              now.difference(_lastExternalDispatch).inSeconds >= 5)) {
        _lastExternalDispatch = now;
        bridgePlan = await _postTickToBridge(
          pngBase64: pngBase64,
          spatialMap: AgentLiveRuntime.instance.buildSpatialMapSnapshot(),
          pixelAudit: <String, dynamic>{
            'spatial': spatialSummary.toJson(),
            if (pixelReport != null) 'pixels': pixelReport.toJson(),
          },
          goal: goal,
          forceAnalyze: forceAnalyze,
        );
      }

      final rawSteps = (bridgePlan?['steps'] is List)
          ? (bridgePlan!['steps'] as List)
                .whereType<Map<String, dynamic>>()
                .toList()
          : _buildOnDeviceRepairSteps(
              ctrl,
              spatialSummary,
              pixelReport,
              lintBefore,
            );

      final managerMeta = bridgePlan?['manager'] as Map<String, dynamic>?;
      if (rawSteps.isEmpty) {
        _lastMode = 'watching_clean';
        _status =
            managerMeta?['screenSummary']?.toString() ??
            'Frame inspected · clean (${lintBefore.score}/100)';
        MultiCursorOrchestrator.instance.setManagerState(
          active: true,
          status: 'watching',
          screenSummary: _status,
          thoughtText: 'Contrast, borders & bounds verified OK',
          spokenCommand: 'Monitoring live',
          mood: RobotMood.idle,
        );
        notifyListeners();
        return <String, dynamic>{'ok': true, 'mode': _lastMode, 'steps': 0};
      }

      _lastMode = bridgePlan?['mode']?.toString() ?? 'on_device_vision_repair';
      MultiCursorOrchestrator.instance.setManagerState(
        active: true,
        status: 'calling',
        screenSummary:
            managerMeta?['screenSummary']?.toString() ??
            'Detected ${rawSteps.length} live UI issue(s)',
        thoughtText:
            managerMeta?['thoughtText']?.toString() ??
            'Dispatching multi-cursor agents to fix screen live',
        spokenCommand:
            managerMeta?['spokenCommand']?.toString() ??
            'Dispatching ${rawSteps.length} cursor bot(s)',
        targetElementId: rawSteps.first['targetId']?.toString(),
        calledBotName: rawSteps
            .map((s) => (s['subagent'] ?? s['role'] ?? 'Bot').toString())
            .take(2)
            .join(', '),
        mood: RobotMood.talking,
      );

      if (!ctrl.enabled) ctrl.toggleEnabled();
      var appliedHere = 0;
      var rolledBackHere = 0;

      for (int i = 0; i < rawSteps.length; i++) {
        final step = rawSteps[i];
        final tid = (step['targetId'] ?? 'PassFrame').toString();
        final op = step['op'] as Map<String, dynamic>?;
        final botId = (step['botId'] ?? 'cast_bot_${i + 1}').toString();
        final role = (step['role'] ?? 'design').toString();
        final sub = (step['subagent'] ?? 'VisionBot').toString();
        final thought = (step['thought'] ?? 'Inspecting $tid').toString();

        MultiCursorEventBridge.emitFromJson(<String, dynamic>{
          'botId': botId,
          'role': role,
          'modelSlot': _director == 'codex'
              ? 'gpt-6-luna'
              : 'gemini-4-hydrogen',
          'subagent': sub,
          'assignmentLabel': (step['assignmentLabel'] ?? 'LIVE: $tid')
              .toString(),
          'assignmentDurationSec': 12.0,
          'thought': thought,
          'intentTitle': thought,
          'targetElementId': tid,
          'phase': 'acting',
          'toolKind': (step['toolKind'] ?? 'edit').toString(),
          'ttl': 14.0,
        });

        if (op != null && op.isNotEmpty) {
          final preLint = StudioLintEngine.audit(ctrl);
          final res = StudioBridgeEngine.applyPatch(
            ctrl,
            <Map<String, dynamic>>[op],
          );
          final count = (res['appliedCount'] as num?)?.toInt() ?? 0;
          if (count > 0) {
            final postLint = StudioLintEngine.audit(ctrl);
            final blocked = LearnedGuardRegistry.instance.hasBlockingViolation(
              ctrl,
              tid,
            );
            if ((blocked || postLint.boundsWarnings > preLint.boundsWarnings) &&
                ctrl.canUndo) {
              ctrl.undo();
              rolledBackHere++;
              PreferenceMemoryStore.instance.recordPreference(
                category: DesignPreferenceCategory.failedImpl,
                prefKey: 'screencast:$tid',
                valueSummary: 'Rolled back $tid op=${op['op']}',
                evidenceRef: 'live_screencast',
                source: 'live_screencast_controller',
                confidence: 0.84,
                approved: true,
              );
            } else {
              appliedHere++;
              PreferenceMemoryStore.instance.recordPreference(
                category: DesignPreferenceCategory.successfulImpl,
                prefKey: 'screencast:$tid',
                valueSummary: 'Verified $tid lint=${postLint.score}',
                evidenceRef: 'live_screencast',
                source: 'live_screencast_controller',
                confidence: 0.86,
                approved: true,
              );
            }
          }
        }
        if (!_isTestBinding && i < rawSteps.length - 1) {
          await Future<void>.delayed(const Duration(milliseconds: 220));
        }
      }

      _fixesApplied += appliedHere;
      _status =
          'Verified $appliedHere fix(es)${rolledBackHere > 0 ? ', $rolledBackHere undo' : ''} ($_lastMode)';
      MultiCursorOrchestrator.instance.setManagerState(
        active: true,
        status: 'verifying',
        screenSummary: _status,
        thoughtText: 'Post-edit lint & pixel audit complete',
        spokenCommand: 'Updated $appliedHere element(s)',
        mood: RobotMood.happy,
      );
      notifyListeners();
      return <String, dynamic>{
        'ok': true,
        'mode': _lastMode,
        'steps': rawSteps.length,
        'applied': appliedHere,
        'rolledBack': rolledBackHere,
      };
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  List<Map<String, dynamic>> _buildOnDeviceRepairSteps(
    LayoutDebugController ctrl,
    SpatialAuditSummary spatial,
    PixelAuditReport? pixels,
    StudioLintReport lint,
  ) {
    final steps = <Map<String, dynamic>>[];
    final seen = <String>{};

    if (pixels != null) {
      for (final f in pixels.findings) {
        if (f.passed || seen.contains(f.elementId)) continue;
        seen.add(f.elementId);
        steps.add(<String, dynamic>{
          'botId': 'local_contrast_${steps.length + 1}',
          'role': 'contrast',
          'subagent': 'ContrastBot',
          'assignmentLabel': 'FIX ${f.measuredContrast.toStringAsFixed(1)}:1',
          'targetId': f.elementId,
          'thought':
              'Rendered contrast ${f.measuredContrast.toStringAsFixed(1)}:1 -> fixing AA ink',
          'toolKind': 'edit',
          'op': <String, dynamic>{
            'op': 'autoFixContrast',
            'targetId': f.elementId,
          },
        });
        if (steps.length >= 2) break;
      }
    }

    for (final issue in lint.issues) {
      if (issue.category == 'contrast' &&
          issue.autoFixable &&
          !seen.contains(issue.elementId)) {
        seen.add(issue.elementId);
        steps.add(<String, dynamic>{
          'botId': 'local_lint_${steps.length + 1}',
          'role': 'contrast',
          'subagent': 'LintBot',
          'assignmentLabel': 'AA Contrast Fix',
          'targetId': issue.elementId,
          'thought': issue.message,
          'toolKind': 'edit',
          'op': <String, dynamic>{
            'op': 'autoFixContrast',
            'targetId': issue.elementId,
          },
        });
        if (steps.length >= 3) break;
      }
    }

    for (final d in spatial.defects) {
      if (d.kind == 'parent_overflow' && !seen.contains(d.elementId)) {
        seen.add(d.elementId);
        steps.add(<String, dynamic>{
          'botId': 'local_bounds_${steps.length + 1}',
          'role': 'layout',
          'subagent': 'LayoutBot',
          'assignmentLabel': 'Recalc Padding',
          'targetId': d.elementId,
          'thought': d.message,
          'toolKind': 'move',
          'op': <String, dynamic>{
            'op': 'setStyle',
            'targetId': d.elementId,
            'padding': 4.0,
          },
        });
        if (steps.length >= 4) break;
      }
    }

    return steps;
  }

  Future<Map<String, dynamic>?> _postTickToBridge({
    String? pngBase64,
    required Map<String, dynamic> spatialMap,
    required Map<String, dynamic> pixelAudit,
    required String goal,
    required bool forceAnalyze,
  }) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 1200);
    try {
      final req = await client
          .postUrl(Uri.parse('$bridgeUrl/ecosystem/screencast-tick'))
          .timeout(const Duration(seconds: 6));
      req.headers.contentType = ContentType.json;
      req.write(
        jsonEncode(<String, dynamic>{
          'active': _active,
          'director': _director,
          'goal': goal,
          'forceAnalyze': forceAnalyze,
          'captureSystem': _systemCapture,
          if (pngBase64 != null) 'pngBase64': pngBase64,
          'spatialMap': spatialMap,
          'pixelAudit': pixelAudit,
        }),
      );
      final resp = await req.close().timeout(const Duration(seconds: 6));
      if (resp.statusCode != 200) return null;
      final body = await utf8.decodeStream(resp);
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
