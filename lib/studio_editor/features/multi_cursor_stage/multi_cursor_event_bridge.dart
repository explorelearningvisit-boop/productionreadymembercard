import 'dart:async';
import 'dart:ui' show Offset;

import 'agent_pool_ledger.dart';
import 'cursor_tool_painters.dart';
import 'multi_cursor_models.dart';
import 'multi_cursor_orchestrator.dart';
import 'robot_avatar_painter.dart';

/// Translates real Studio runtime mutations (`:8766`), `StudioCrawlerSwarm`
/// bots, and `:8765/swarm/wake` DAG reports into live visible cursor lifecycles.
class MultiCursorEventBridge {
  MultiCursorEventBridge._();

  static void emitDpEdit(String elementId, Map<String, dynamic> fields) {
    final orch = MultiCursorOrchestrator.instance;
    if (fields.containsKey('borderWidth') ||
        fields.containsKey('borderRadius') ||
        fields.containsKey('borderColorValue')) {
      orch.emitEvent(
        AgentCursorEvent(
          botId: 'live_stroke',
          role: AgentBotRole.stroke,
          modelSlot: ':8766',
          intentTitle: 'Tuning border/radius',
          actionDetail: fields.keys.take(2).join(', '),
          phase: AgentCursorPhase.mutating,
          targetElementId: elementId,
          ttlSec: 5.5,
          source: 'runtime_8766',
        ),
      );
    }
    if (fields.containsKey('textFxStyle') ||
        fields.containsKey('fontSizeDelta') ||
        fields.containsKey('letterSpacingDelta') ||
        fields.containsKey('textOverride')) {
      orch.emitEvent(
        AgentCursorEvent(
          botId: 'live_type',
          role: AgentBotRole.type,
          modelSlot: ':8766',
          intentTitle: 'Editing typography',
          actionDetail: fields.keys.take(2).join(', '),
          phase: AgentCursorPhase.mutating,
          targetElementId: elementId,
          ttlSec: 5.5,
          source: 'runtime_8766',
        ),
      );
    }
    if (fields.containsKey('bgColorValue') ||
        fields.containsKey('frostBlur') ||
        fields.containsKey('bgOpacity')) {
      orch.emitEvent(
        AgentCursorEvent(
          botId: 'live_palette',
          role: AgentBotRole.palette,
          modelSlot: ':8766',
          intentTitle: 'Updating glass/fill',
          actionDetail: fields.keys.take(2).join(', '),
          phase: AgentCursorPhase.mutating,
          targetElementId: elementId,
          ttlSec: 5.5,
          source: 'runtime_8766',
        ),
      );
    }
    if (fields.containsKey('dx') ||
        fields.containsKey('dy') ||
        fields.containsKey('scale') ||
        fields.containsKey('layoutSizing')) {
      orch.emitEvent(
        AgentCursorEvent(
          botId: 'live_layout',
          role: AgentBotRole.layout,
          modelSlot: ':8766',
          intentTitle: 'Aligning geometry',
          actionDetail: fields.keys.take(2).join(', '),
          phase: AgentCursorPhase.mutating,
          targetElementId: elementId,
          ttlSec: 5.5,
          source: 'runtime_8766',
        ),
      );
    }
  }

  /// Visualizes real `POST :8765/swarm/wake` `reports[]` as staggered handoffs.
  static void visualizeSwarmWakeReports(List<dynamic> reports) {
    final orch = MultiCursorOrchestrator.instance;
    for (int i = 0; i < reports.length; i++) {
      final raw = reports[i];
      if (raw is! Map) continue;
      final identity = raw['identity'] is Map
          ? raw['identity'] as Map
          : const {};
      final result = raw['result'] is Map ? raw['result'] as Map : const {};
      final botId = (identity['bot_id'] ?? 'swarm_$i').toString();
      final task = (identity['task'] ?? 'Swarm task').toString();
      final provider = (result['provider_used'] ?? '0-tok').toString();
      final role = _roleFromBotId(botId);
      final target = switch (role) {
        AgentBotRole.pin => 'Attend',
        AgentBotRole.graphic => 'Attend',
        AgentBotRole.crop => 'Hero:Art',
        AgentBotRole.type => 'Workout',
        AgentBotRole.palette => 'CheckIn',
        AgentBotRole.checkIn => 'CheckIn',
        AgentBotRole.freeze => 'Freeze',
        AgentBotRole.horizontalBar => 'Pay+Promo',
        AgentBotRole.verticalRail => 'RightRail',
        AgentBotRole.workspace => 'PassFrame',
        AgentBotRole.toolOptimizer => 'DragBar',
        AgentBotRole.layout => 'PassFrame',
        _ => 'PassFrame',
      };
      final modelLabel = _shortSlot(provider);
      final shortIntent = task.length > 26 ? '${task.substring(0, 24)}…' : task;
      Timer(Duration(milliseconds: i * 420), () {
        orch.emitEvent(
          AgentCursorEvent(
            botId: 'swarm_$botId',
            role: role,
            modelSlot: modelLabel,
            intentTitle: shortIntent,
            actionDetail: result['ok'] == true ? '✓ done' : 'handoff',
            phase: i == reports.length - 1
                ? AgentCursorPhase.verifying
                : AgentCursorPhase.inspecting,
            targetElementId: target,
            ttlSec: 7.0,
            source: 'swarm_8765',
          ),
        );
      });
    }
  }

  static void emitFromJson(Map<String, dynamic> data) {
    final subagentRaw = data['subagent'];
    final subagentName = subagentRaw is String
        ? subagentRaw.trim()
        : (subagentRaw is Map
              ? (subagentRaw['name'] ?? subagentRaw['id'] ?? '')
                    .toString()
                    .trim()
              : '');
    final roleName =
        (data['role'] ?? (subagentName.isNotEmpty ? subagentName : 'manager'))
            .toString()
            .trim()
            .toLowerCase();
    final phaseName = (data['phase'] ?? 'inspecting').toString().toLowerCase();
    final role = AgentBotRole.values.firstWhere(
      (r) => r.name == roleName || r.displayName.toLowerCase() == roleName,
      orElse: () => subagentName.isNotEmpty
          ? _roleFromBotId(subagentName)
          : AgentBotRole.manager,
    );
    final phase = AgentCursorPhase.values.firstWhere(
      (p) => p.name == phaseName,
      orElse: () => AgentCursorPhase.inspecting,
    );
    final effortName = (data['effort'] ?? 'med').toString().toLowerCase();
    final effort = EffortLevel.values.firstWhere(
      (e) => e.name == effortName,
      orElse: () => EffortLevel.med,
    );
    final moodName = data['mood']?.toString().toLowerCase();
    final mood = moodName == null
        ? null
        : RobotMood.values.cast<RobotMood?>().firstWhere(
            (m) => m?.name == moodName,
            orElse: () => null,
          );
    final toolName = data['toolKind']?.toString().toLowerCase();
    final toolKind = toolName == null
        ? CursorToolKind.pointer
        : CursorToolKind.values.firstWhere(
            (t) => t.name.toLowerCase() == toolName,
            orElse: () => CursorToolKind.pointer,
          );
    final modelSlot = (data['modelSlot'] ?? 'CLI').toString();
    final accountAlias = (data['accountAlias'] ?? '').toString();
    final resolvedQuota = AgentPoolLedger.instance.quotaForSlot(
      modelSlot,
      accountAlias,
    );
    final quotaPct =
        (data['quotaPct'] as num?)?.toDouble().clamp(0.0, 1.0) ??
        resolvedQuota.quotaPct;
    final windowLabel =
        (data['windowLabel']?.toString().trim().isNotEmpty == true)
        ? data['windowLabel'].toString().trim()
        : resolvedQuota.windowLabel;
    final intent = (data['intent'] ?? data['intentTitle'] ?? 'Working')
        .toString();
    final target = (data['target'] ?? data['targetElementId'])?.toString();
    final explicitBotId = data['botId']?.toString().trim() ?? '';
    final subagentSlug = subagentName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final botId = explicitBotId.isNotEmpty
        ? explicitBotId
        : (subagentSlug.isNotEmpty ? 'sub_$subagentSlug' : 'ext_${role.name}');
    final assignmentLabel =
        (data['assignmentLabel'] ?? data['assignment'] ?? '').toString().trim();
    final assignDurRaw =
        data['assignmentDurationSec'] ?? data['haloDurationSec'];
    final assignDurParsed = assignDurRaw is num
        ? assignDurRaw.toDouble()
        : double.tryParse(assignDurRaw?.toString() ?? '');
    final assignmentDurationSec = (assignDurParsed ?? 1.8).clamp(0.4, 10.0);
    final ttlRaw = (data['ttlSec'] ?? data['ttl']) as num?;
    final rawX = (data['x'] as num?)?.toDouble();
    final rawY = (data['y'] as num?)?.toDouble();
    final explicitAnchor = (rawX != null && rawY != null)
        ? Offset(rawX, rawY)
        : null;
    MultiCursorOrchestrator.instance.emitEvent(
      AgentCursorEvent(
        botId: botId,
        role: role,
        modelSlot: modelSlot,
        accountAlias: accountAlias,
        effort: effort,
        mood: mood,
        toolKind: toolKind,
        quotaPct: quotaPct,
        windowLabel: windowLabel,
        thought: (data['thought'] ?? '').toString(),
        intentTitle: intent,
        actionDetail: (data['detail'] ?? '').toString(),
        assignmentLabel: assignmentLabel,
        assignmentDurationSec: assignmentDurationSec,
        phase: phase,
        targetElementId: target,
        handoffToBotId: data['handoffTo']?.toString(),
        handoffMessage: data['message']?.toString(),
        ttlSec: (ttlRaw?.toDouble() ?? 8.0).clamp(1.0, 60.0),
        isPreview: data['isPreview'] == true,
        diffSummary: (data['diffSummary'] ?? data['diff'] ?? '').toString(),
        difficultyTier: (data['difficultyTier'] ?? data['tier'] ?? '')
            .toString(),
        source: (data['source'] ?? 'external_cli').toString(),
        explicitAnchor: explicitAnchor,
        pinned: data['pinned'] == true,
      ),
    );
  }

  static AgentBotRole _roleFromBotId(String id) {
    final s = id.toLowerCase();
    if (s.contains('checkin')) return AgentBotRole.checkIn;
    if (s.contains('freeze')) return AgentBotRole.freeze;
    if (s.contains('topbar') || s.contains('horiz')) {
      return AgentBotRole.horizontalBar;
    }
    if (s.contains('rail')) return AgentBotRole.verticalRail;
    if (s.contains('workspace')) return AgentBotRole.workspace;
    if (s.contains('toolopt')) return AgentBotRole.toolOptimizer;
    if (s.contains('pin')) return AgentBotRole.pin;
    if (s.contains('subject') || s.contains('graphic')) {
      return AgentBotRole.graphic;
    }
    if (s.contains('asset') || s.contains('crop')) return AgentBotRole.crop;
    if (s.contains('font') || s.contains('type')) return AgentBotRole.type;
    if (s.contains('style') || s.contains('palette')) {
      return AgentBotRole.palette;
    }
    if (s.contains('motion')) return AgentBotRole.motion;
    if (s.contains('layout')) return AgentBotRole.layout;
    if (s.contains('qa') || s.contains('hygiene')) return AgentBotRole.qa;
    return AgentBotRole.manager;
  }

  static String _shortSlot(String provider) {
    final p = provider.toLowerCase();
    if (p.contains('slot_1')) return 'AGY#1';
    if (p.contains('slot_2')) return 'Claude';
    if (p.contains('slot_3')) return 'Codex';
    if (p.contains('opencode')) return 'OpenCode';
    if (p.contains('openrouter')) return 'Router';
    if (p.contains('colab')) return 'Colab';
    if (p.contains('local')) return '0-Tok';
    return provider;
  }
}
