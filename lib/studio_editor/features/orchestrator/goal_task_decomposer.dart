import '../../studio_controller.dart';
import '../memory/preference_memory_models.dart';
import '../memory/preference_memory_store.dart';
import 'agent_lifecycle_models.dart';

/// Deterministic natural-language goal planner converting a single owner prompt
/// into an ordered DAG of independent element-level subtasks across multiple
/// capabilities (QA, Design, Coding, Vision Verification).
class GoalTaskDecomposer {
  GoalTaskDecomposer._();

  static List<OrchestratorTaskNode> decompose(
    String goal, {
    LayoutDebugController? ctrl,
    bool includeVisionVerify = false,
  }) {
    final lower = goal.toLowerCase();
    final primaryTarget = _detectTarget(
      lower,
      fallback: ctrl?.selectedId ?? 'PassFrame',
    );
    final secondaryTarget = _detectSecondaryTarget(
      lower,
      primary: primaryTarget,
    );

    final tasks = <OrchestratorTaskNode>[
      OrchestratorTaskNode(
        taskId: 'obs_layout',
        title: 'Observe $primaryTarget & Canvas',
        goal: 'Inspect registered bounds, overlaps, and contrast before edit',
        capability: AgentCapability.coordination,
        targetElementId: primaryTarget,
      ),
    ];

    final wantsGlass =
        lower.contains('glass') ||
        lower.contains('frost') ||
        lower.contains('blur');
    final wantsContrast =
        lower.contains('contrast') ||
        lower.contains('readable') ||
        lower.contains('wcag');
    final wantsBorder =
        lower.contains('border') ||
        lower.contains('rim') ||
        lower.contains('radius') ||
        lower.contains('round') ||
        !wantsGlass;

    // Consult personal memory: reuse proven radius/frost hints when available
    // and avoid repeating previously failed parameter tweaks.
    final memStore = PreferenceMemoryStore.instance;
    final wins = memStore.byCategory(DesignPreferenceCategory.successfulImpl);
    final fails = memStore.byCategory(DesignPreferenceCategory.failedImpl);
    final hasFailedRadius = fails.any(
      (e) =>
          e.prefKey.contains(primaryTarget) &&
          e.valueSummary.contains('borderRadius:28'),
    );
    final preferredRadius = wins.any((e) => e.valueSummary.contains('R20'))
        ? 20.0
        : (hasFailedRadius ? 16.0 : 18.0);

    final primaryPatch = <String, dynamic>{
      'op': wantsContrast ? 'autoFixContrast' : 'setStyle',
      'targetId': primaryTarget,
      if (!wantsContrast && wantsBorder) 'borderRadius': preferredRadius,
      if (!wantsContrast && wantsBorder) 'borderWidth': 1.5,
      if (!wantsContrast && wantsGlass) 'frostBlur': 14.0,
      if (!wantsContrast && wantsGlass) 'glassOpacity': 0.28,
    };

    tasks.add(
      OrchestratorTaskNode(
        taskId: 'edit_primary',
        title: 'Style $primaryTarget',
        goal: 'Apply targeted surface/border polish to $primaryTarget',
        capability: AgentCapability.design,
        targetElementId: primaryTarget,
        dependsOn: const ['obs_layout'],
        patchOp: primaryPatch,
      ),
    );

    tasks.add(
      OrchestratorTaskNode(
        taskId: 'edit_secondary',
        title: 'Align $secondaryTarget Accent',
        goal: 'Coordinate companion card styling on $secondaryTarget',
        capability: AgentCapability.coding,
        targetElementId: secondaryTarget,
        dependsOn: const ['obs_layout'],
        patchOp: <String, dynamic>{
          'op': 'setStyle',
          'targetId': secondaryTarget,
          'borderRadius': 18.0,
          'borderWidth': 1.4,
        },
      ),
    );

    tasks.add(
      OrchestratorTaskNode(
        taskId: 'verify_post_edit',
        title: 'Post-Edit Visual & Lint Verify',
        goal:
            'Audit contrast >=4.5:1, sibling overlaps, and bounds after edits',
        capability: includeVisionVerify
            ? AgentCapability.vision
            : AgentCapability.qa,
        requiresVision: includeVisionVerify,
        requiresCloud: includeVisionVerify,
        targetElementId: primaryTarget,
        dependsOn: const ['edit_primary', 'edit_secondary'],
      ),
    );

    return tasks;
  }

  static String _detectTarget(String lower, {required String fallback}) {
    if (lower.contains('pass')) return 'PassFrame';
    if (lower.contains('pay')) return 'PayKPI';
    if (lower.contains('attend')) return 'Attend';
    if (lower.contains('work')) return 'Workout';
    if (lower.contains('body')) return 'Body';
    if (lower.contains('check')) return 'CheckIn';
    if (lower.contains('freeze')) return 'Freeze';
    return fallback;
  }

  static String _detectSecondaryTarget(
    String lower, {
    required String primary,
  }) {
    for (final candidate in const [
      'PayKPI',
      'Attend',
      'Workout',
      'PassFrame',
    ]) {
      if (candidate != primary &&
          lower.contains(candidate.toLowerCase().replaceAll('kpi', ''))) {
        return candidate;
      }
    }
    return primary == 'PayKPI' ? 'Attend' : 'PayKPI';
  }
}
