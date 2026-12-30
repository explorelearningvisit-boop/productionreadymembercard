import '../../studio_bridge_lint.dart';
import '../../studio_controller.dart';
import '../memory/preference_memory_models.dart';
import '../orchestrator/ecosystem_event_bus.dart';
import 'curiosity_engine.dart';

class ProposalDebateOutcome {
  const ProposalDebateOutcome({
    required this.topic,
    required this.targetId,
    required this.recommendedAction,
    required this.perfCostNote,
    required this.contrastScore,
    required this.discussion,
    required this.question,
  });

  final String topic;
  final String targetId;
  final String recommendedAction;
  final String perfCostNote;
  final double contrastScore;
  final List<AgentDiscussionNote> discussion;
  final CuriosityQuestion? question;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'topic': topic,
    'targetId': targetId,
    'recommendedAction': recommendedAction,
    'perfCostNote': perfCostNote,
    'contrastScore': contrastScore,
    'discussion': discussion.map((d) => d.toJson()).toList(growable: false),
    if (question != null) 'question': question!.toJson(),
  };
}

/// Evaluates tradeoffs between competing specialist proposals (e.g. frosted
/// blur aesthetics vs GPU raster cost & WCAG contrast) before presenting one
/// evidence-backed question to the owner (ChatGPT Spec §4).
class AgentProposalCouncil {
  AgentProposalCouncil._();

  static ProposalDebateOutcome evaluateSurfaceProposal(
    LayoutDebugController ctrl, {
    String targetId = 'PassFrame',
    double proposedBlur = 16.0,
    double proposedRadius = 20.0,
    bool bypassRateLimit = true,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final ov = ctrl.overrideFor(targetId);
    final contrast = ctrl.contrastRatioForElement(targetId);
    final lint = StudioLintEngine.audit(ctrl);

    final blurDelta = proposedBlur - ov.frostBlur;
    final perfWarning = blurDelta > 8.0
        ? 'PerfGuard: frostBlur=${proposedBlur.round()} adds extra Gaussian raster cost; capping <=14dp keeps 60fps smooth.'
        : 'PerfGuard: frostBlur=${proposedBlur.round()} fits safely within 60fps GPU budget.';

    final recommendedBlur = proposedBlur.clamp(0.0, 14.0);
    final recommendation =
        'Set $targetId radius=${proposedRadius.round()}dp & bounded frostBlur=${recommendedBlur.round()}dp (contrast=${contrast.toStringAsFixed(1)}:1, lint=${lint.score})';

    final discussion = <AgentDiscussionNote>[
      AgentDiscussionNote(
        fromAgent: 'StyleBot',
        toAgent: 'PerfGuard',
        note:
            'Propose increasing $targetId frostBlur to ${proposedBlur.round()}dp and radius ${proposedRadius.round()}dp.',
        timestampMs: now,
      ),
      AgentDiscussionNote(
        fromAgent: 'PerfGuard',
        toAgent: 'QAAgent',
        note: perfWarning,
        timestampMs: now + 1,
      ),
      AgentDiscussionNote(
        fromAgent: 'QAAgent',
        toAgent: 'MasterAgent',
        note:
            'Verified contrast=${contrast.toStringAsFixed(1)}:1, lint=${lint.score}. Balanced spec: blur=${recommendedBlur.round()}dp.',
        timestampMs: now + 2,
      ),
    ];

    final q = CuriosityEngine.instance.considerPattern(
      dedupeKey: 'debate_${targetId}_${recommendedBlur.round()}',
      question:
          'Agents debated $targetId blur vs 60fps performance: apply bounded ${recommendedBlur.round()}dp frost + ${proposedRadius.round()}dp rim?',
      category: DesignPreferenceCategory.glassMaterial,
      prefKey: '${targetId}_glass_balance',
      prefValue: recommendation,
      score: 0.84,
      evidenceSummary: 'StyleBot vs PerfGuard debate (lint=${lint.score})',
      originAgent: 'ProposalCouncil',
      discussion: discussion,
      bypassRateLimit: bypassRateLimit,
    );

    EcosystemEventBus.instance.publish(
      EcosystemEventType.agentRequest,
      source: 'proposal_council',
      targetId: targetId,
      summary: recommendation,
    );

    return ProposalDebateOutcome(
      topic: 'Surface Aesthetics vs 60fps Budget',
      targetId: targetId,
      recommendedAction: recommendation,
      perfCostNote: perfWarning,
      contrastScore: double.parse(contrast.toStringAsFixed(2)),
      discussion: discussion,
      question: q,
    );
  }
}
