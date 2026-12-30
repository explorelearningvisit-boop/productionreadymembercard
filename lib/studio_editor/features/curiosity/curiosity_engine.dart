import 'package:flutter/foundation.dart';

import '../../../services/ai_alert_service.dart';
import '../memory/preference_memory_models.dart';
import '../memory/preference_memory_store.dart';
import '../orchestrator/ecosystem_event_bus.dart';
import '../orchestrator/resource_budget_guard.dart';

enum CuriosityStatus { pending, answered, dismissed }

class AgentDiscussionNote {
  const AgentDiscussionNote({
    required this.fromAgent,
    required this.toAgent,
    required this.note,
    required this.timestampMs,
  });

  final String fromAgent;
  final String toAgent;
  final String note;
  final int timestampMs;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'fromAgent': fromAgent,
    'toAgent': toAgent,
    'note': note,
    'timestampMs': timestampMs,
  };
}

class CuriosityQuestion {
  CuriosityQuestion({
    required this.id,
    required this.dedupeKey,
    required this.question,
    required this.proposedPreferenceCategory,
    required this.proposedPrefKey,
    required this.proposedPrefValue,
    required this.curiosityScore,
    required this.evidenceSummary,
    required this.originAgent,
    this.status = CuriosityStatus.pending,
    this.ownerReply,
    this.answeredByVoice = false,
    List<AgentDiscussionNote>? discussion,
    int? createdAtMs,
  }) : discussion = discussion ?? <AgentDiscussionNote>[],
       createdAtMs = createdAtMs ?? DateTime.now().millisecondsSinceEpoch;

  final String id;
  final String dedupeKey;
  final String question;
  final DesignPreferenceCategory proposedPreferenceCategory;
  final String proposedPrefKey;
  final String proposedPrefValue;
  final double curiosityScore; // 0.0 .. 1.0
  final String evidenceSummary;
  final String originAgent;
  CuriosityStatus status;
  String? ownerReply;
  bool answeredByVoice;
  final List<AgentDiscussionNote> discussion;
  final int createdAtMs;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'dedupeKey': dedupeKey,
    'question': question,
    'category': proposedPreferenceCategory.name,
    'prefKey': proposedPrefKey,
    'prefValue': proposedPrefValue,
    'curiosityScore': double.parse(curiosityScore.toStringAsFixed(2)),
    'evidenceSummary': evidenceSummary,
    'originAgent': originAgent,
    'status': status.name,
    'ownerReply': ownerReply,
    'answeredByVoice': answeredByVoice,
    'discussion': discussion.map((d) => d.toJson()).toList(growable: false),
    'createdAtMs': createdAtMs,
  };
}

/// Autonomous pattern-sensing curiosity engine (Living AI Ecosystem Part 3).
/// Filters noise via curiosity scoring, deduplication, and hourly question caps.
class CuriosityEngine extends ChangeNotifier {
  CuriosityEngine._();
  static final CuriosityEngine instance = CuriosityEngine._();

  static const double minHighValueScore = 0.62;
  final List<CuriosityQuestion> _inbox = <CuriosityQuestion>[];
  final Map<String, int> _patternHits = <String, int>{};
  int _lastQuestionMs = 0;

  List<CuriosityQuestion> get inbox => List.unmodifiable(_inbox);
  List<CuriosityQuestion> get pendingQuestions {
    final p = _inbox
        .where((q) => q.status == CuriosityStatus.pending)
        .toList(growable: false);
    p.sort((a, b) => b.curiosityScore.compareTo(a.curiosityScore));
    return p;
  }

  void resetForTest() {
    _inbox.clear();
    _patternHits.clear();
    _lastQuestionMs = 0;
    notifyListeners();
  }

  /// Observes a pattern signal and spawns a prioritized question ONLY when
  /// score >= [minHighValueScore] and dedupe/rate-limit guards allow it.
  CuriosityQuestion? considerPattern({
    required String dedupeKey,
    required String question,
    required DesignPreferenceCategory category,
    required String prefKey,
    required String prefValue,
    required double score,
    required String evidenceSummary,
    required String originAgent,
    List<AgentDiscussionNote> discussion = const <AgentDiscussionNote>[],
    bool bypassRateLimit = false,
  }) {
    final hit = (_patternHits[dedupeKey] ?? 0) + 1;
    _patternHits[dedupeKey] = hit;

    final effectiveScore = (score + (hit - 1) * 0.08).clamp(0.0, 1.0);
    if (effectiveScore < minHighValueScore) return null;

    if (_inbox.any(
      (q) => q.dedupeKey == dedupeKey && q.status != CuriosityStatus.dismissed,
    )) {
      return null;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final budget = ResourceBudgetGuard.instance.limits;
    final minIntervalMs = budget.minimalCursorAnimations ? 120000 : 15000;
    if (!bypassRateLimit &&
        _lastQuestionMs > 0 &&
        (now - _lastQuestionMs) < minIntervalMs) {
      return null;
    }

    _lastQuestionMs = now;
    final item = CuriosityQuestion(
      id: 'cur_${now}_${_inbox.length + 1}',
      dedupeKey: dedupeKey,
      question: question,
      proposedPreferenceCategory: category,
      proposedPrefKey: prefKey,
      proposedPrefValue: prefValue,
      curiosityScore: effectiveScore,
      evidenceSummary: evidenceSummary,
      originAgent: originAgent,
      discussion: discussion,
      createdAtMs: now,
    );
    _inbox.insert(0, item);
    if (_inbox.length > 24) _inbox.removeLast();

    EcosystemEventBus.instance.publish(
      EcosystemEventType.agentRequest,
      source: originAgent,
      targetId: prefKey,
      summary:
          'Curiosity question (${(effectiveScore * 100).round()}%): $question',
    );
    if (effectiveScore >= 0.85) {
      // Non-blocking alert drawer prompt when available
      AiAlertService.instance.triggerAlert(
        type: 'question',
        title: 'AI Design Question',
        body: question,
      );
    }
    notifyListeners();
    return item;
  }

  /// Records owner answer (via Voice or Text), updates Personal Design Memory
  /// when affirmative, and resolves the question cleanly.
  bool answerQuestion(
    String questionId, {
    required String replyText,
    bool fromVoice = false,
  }) {
    final idx = _inbox.indexWhere((q) => q.id == questionId);
    if (idx < 0) return false;
    final q = _inbox[idx];
    final clean = replyText.trim();
    if (clean.isEmpty) return false;

    q.ownerReply = clean;
    q.answeredByVoice = fromVoice;
    q.status = CuriosityStatus.answered;

    final lower = clean.toLowerCase();
    final negative =
        lower == 'no' ||
        lower.startsWith('no ') ||
        lower.contains('nahi') ||
        lower.contains('skip') ||
        lower.contains('reject');

    final targetCat = negative
        ? DesignPreferenceCategory.rejectedPattern
        : q.proposedPreferenceCategory;
    final savedVal = negative ? 'Rejected: ${q.proposedPrefValue}' : clean;

    PreferenceMemoryStore.instance.recordPreference(
      category: targetCat,
      prefKey: q.proposedPrefKey,
      valueSummary: savedVal,
      evidenceRef: 'curiosity:${q.id}',
      source: fromVoice ? 'owner_voice' : 'curiosity_answer',
      confidence: negative ? 0.78 : 0.90,
      approved: true,
    );
    if (fromVoice) {
      PreferenceMemoryStore.instance.recordPreference(
        category: DesignPreferenceCategory.voiceFeedback,
        prefKey: q.proposedPrefKey,
        valueSummary: clean,
        evidenceRef: 'voice:${q.id}',
        source: 'owner_voice',
        confidence: 0.92,
        approved: true,
      );
    }

    EcosystemEventBus.instance.publish(
      EcosystemEventType.voiceCommand,
      source: 'curiosity_engine',
      targetId: q.proposedPrefKey,
      summary: 'Owner replied (${fromVoice ? "voice" : "text"}): $clean',
    );
    notifyListeners();
    return true;
  }

  void dismissQuestion(String questionId) {
    for (final q in _inbox) {
      if (q.id == questionId) {
        q.status = CuriosityStatus.dismissed;
        notifyListeners();
        return;
      }
    }
  }
}
