import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import '../canva_shell/canva_theme.dart';
import '../spatial_stage/spatial_scene_layer.dart';
import 'agent_lifecycle_models.dart';
import 'master_orchestrator.dart';
import 'model_capability_registry.dart';
import 'offline_task_queue.dart';

/// Compact Ecosystem Inspector showing Master Orchestrator FSM states,
/// 2.5D spatial scene switch, offline queue toggle, and a real 3-agent E2E run.
class MasterEcosystemPanel extends StatefulWidget {
  const MasterEcosystemPanel({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<MasterEcosystemPanel> createState() => _MasterEcosystemPanelState();
}

class _MasterEcosystemPanelState extends State<MasterEcosystemPanel> {
  String _lastSummary = 'Ready · 0 active locks';
  bool _running = false;

  Future<void> _runRealWorkflow() async {
    if (_running) return;
    setState(() {
      _running = true;
      _lastSummary = 'Running 3-agent coordinated workflow...';
    });
    final res = await MasterOrchestrator.instance.runWorkflow(
      goal: 'Polish PassFrame rim & PayKPI radius safely',
      ctrl: widget.ctrl,
      taskNodes: [
        OrchestratorTaskNode(
          taskId: 'obs_1',
          title: 'Observe & Audit Layout',
          goal: 'Inspect registered elements & contrast',
          capability: AgentCapability.qa,
        ),
        OrchestratorTaskNode(
          taskId: 'edit_pass',
          title: 'PassFrame Frost & Rim',
          goal: 'Update PassFrame border radius',
          capability: AgentCapability.design,
          targetElementId: 'PassFrame',
          dependsOn: const ['obs_1'],
          patchOp: const {
            'op': 'setStyle',
            'targetId': 'PassFrame',
            'borderRadius': 18.0,
          },
        ),
        OrchestratorTaskNode(
          taskId: 'edit_pay',
          title: 'PayKPI Crisp Accent',
          goal: 'Refine PayKPI border width',
          capability: AgentCapability.coding,
          targetElementId: 'PayKPI',
          dependsOn: const ['obs_1'],
          patchOp: const {
            'op': 'setStyle',
            'targetId': 'PayKPI',
            'borderWidth': 1.5,
          },
        ),
      ],
    );
    if (!mounted) return;
    setState(() {
      _running = false;
      _lastSummary = res.summary;
    });
  }

  @override
  Widget build(BuildContext context) {
    final orch = MasterOrchestrator.instance;
    final spatial = SpatialSceneController.instance;
    final offline = OfflineTaskQueue.instance;
    final reg = ModelCapabilityRegistry.instance;

    return ListenableBuilder(
      listenable: Listenable.merge([orch, spatial, offline, reg]),
      builder: (_, _) {
        final agents = orch.agents;
        return Container(
          key: const ValueKey('master-ecosystem-panel'),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: CanvaStudioTokens.surfaceSoft,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: CanvaStudioTokens.headerViolet.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.account_tree_rounded,
                    size: 13,
                    color: CanvaStudioTokens.headerViolet,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      'Master Orchestrator · ${orch.workflowState.label}',
                      style: const TextStyle(
                        color: CanvaStudioTokens.inkPrimary,
                        fontSize: 9.8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                _lastSummary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: CanvaStudioTokens.inkSecondary,
                  fontSize: 8.6,
                ),
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  CanvaMiniChip(
                    key: const ValueKey('eco-run-workflow-btn'),
                    label: _running ? 'Working...' : 'Run 3-Agent E2E',
                    active: true,
                    onTap: _runRealWorkflow,
                  ),
                  CanvaMiniChip(
                    key: const ValueKey('eco-spatial-25d-btn'),
                    label: spatial.spatialMode ? '2.5D: ON' : '2.5D Depth',
                    active: spatial.spatialMode,
                    onTap: () => spatial.setSpatialMode(!spatial.spatialMode),
                  ),
                  CanvaMiniChip(
                    key: const ValueKey('eco-offline-toggle-btn'),
                    label: offline.isOnline ? 'Net: Online' : 'Net: Offline',
                    active: !offline.isOnline,
                    onTap: () => offline.setOnline(!offline.isOnline),
                  ),
                  if (_running)
                    CanvaMiniChip(
                      key: const ValueKey('eco-cancel-workflow-btn'),
                      label: 'Cancel',
                      onTap: orch.cancelWorkflow,
                    ),
                ],
              ),
              if (agents.isNotEmpty) ...[
                const SizedBox(height: 5),
                for (final a in agents.take(3))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      '${a.displayName} [${a.modelId}] → ${a.status.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CanvaStudioTokens.inkPrimary,
                        fontSize: 8.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}
