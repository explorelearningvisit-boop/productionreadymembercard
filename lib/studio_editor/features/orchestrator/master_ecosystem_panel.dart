import 'package:flutter/material.dart';

import '../../studio_ai_copilot.dart';
import '../../studio_controller.dart';
import '../canva_shell/canva_theme.dart';
import '../curiosity/companion_observer_client.dart';
import '../curiosity/curiosity_engine.dart';
import '../curiosity/curiosity_inbox_card.dart';
import '../curiosity/design_research_panel.dart';
import '../memory/preference_memory_drawer.dart';
import '../reference_tracing/ecosystem_diagnostics_card.dart';
import '../reference_tracing/reconstruction_pipeline.dart';
import '../reference_tracing/reference_layer_stack.dart';
import '../reference_tracing/reference_tracing_panel.dart';
import '../spatial_stage/spatial_scene_layer.dart';
import 'agent_lifecycle_models.dart';
import 'ecosystem_event_bus.dart';
import 'master_orchestrator.dart';
import 'model_capability_registry.dart';
import 'offline_task_queue.dart';
import 'resource_budget_guard.dart';
import 'wakeup_scheduler.dart';

/// Compact Ecosystem Inspector showing Master Orchestrator FSM states,
/// natural-language goal planner, 2.5D spatial scene switch, offline queue,
/// resumable session checkpoint, and expandable selected-agent trace.
class MasterEcosystemPanel extends StatefulWidget {
  const MasterEcosystemPanel({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<MasterEcosystemPanel> createState() => _MasterEcosystemPanelState();
}

class _MasterEcosystemPanelState extends State<MasterEcosystemPanel> {
  final TextEditingController _goalCtrl = TextEditingController(
    text: 'Polish PassFrame rim & PayKPI radius safely',
  );
  String _lastSummary = 'Ready · 0 active locks';
  String? _savedCheckpointJson;
  String? _selectedAgentId;
  bool _running = false;
  bool _showLivingHub = false;

  @override
  void dispose() {
    _goalCtrl.dispose();
    super.dispose();
  }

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

  Future<void> _runNaturalGoal() async {
    final goal = _goalCtrl.text.trim();
    if (_running || goal.isEmpty) return;
    setState(() {
      _running = true;
      _lastSummary = 'Planning "$goal"...';
    });
    final res = await MasterOrchestrator.instance.runNaturalGoal(
      goal,
      ctrl: widget.ctrl,
    );
    if (!mounted) return;
    setState(() {
      _running = false;
      _lastSummary = res.summary;
    });
  }

  void _saveCheckpoint() {
    _savedCheckpointJson = MasterOrchestrator.instance.exportSessionJson();
    setState(
      () => _lastSummary =
          'Checkpoint saved (${MasterOrchestrator.instance.tasks.length} tasks)',
    );
  }

  void _resumeCheckpoint() {
    final raw = _savedCheckpointJson;
    if (raw == null || raw.isEmpty) return;
    MasterOrchestrator.instance.restoreSessionJson(raw);
    setState(
      () => _lastSummary =
          'Resumed session (${MasterOrchestrator.instance.tasks.length} tasks)',
    );
  }

  @override
  Widget build(BuildContext context) {
    final orch = MasterOrchestrator.instance;
    final spatial = SpatialSceneController.instance;
    final offline = OfflineTaskQueue.instance;
    final reg = ModelCapabilityRegistry.instance;
    final budget = ResourceBudgetGuard.instance;
    final scheduler = WakeUpScheduler.instance;
    final bus = EcosystemEventBus.instance;
    final observer = CompanionObserverClient.instance;
    final curiosity = CuriosityEngine.instance;

    return ListenableBuilder(
      listenable: Listenable.merge([
        orch,
        spatial,
        offline,
        reg,
        budget,
        scheduler,
        bus,
        observer,
        curiosity,
      ]),
      builder: (_, _) {
        final agents = orch.agents;
        final selectedAgent = _selectedAgentId == null
            ? null
            : agents.cast<AgentRuntimeRecord?>().firstWhere(
                (a) => a?.agentId == _selectedAgentId,
                orElse: () => null,
              );
        final availCount = reg.profiles.where((p) => p.available).length;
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
                      'Living AI · ${orch.workflowState.label} · $availCount/${reg.profiles.length} models',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CanvaStudioTokens.inkPrimary,
                        fontSize: 9.4,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  CanvaMiniChip(
                    key: const ValueKey('eco-obs-shortcut-btn'),
                    label: observer.optInEnabled ? 'Obs' : 'ObsOff',
                    active: observer.optInEnabled,
                    onTap: () => observer.setOptIn(!observer.optInEnabled),
                  ),
                  const SizedBox(width: 3),
                  CanvaMiniChip(
                    key: const ValueKey('eco-voice-shortcut-btn'),
                    label: 'Voice',
                    onTap: () => StudioAiCopilotEngine.instance
                        .startVoiceCommand(widget.ctrl),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  for (final m in AutonomyPowerMode.values) ...[
                    CanvaMiniChip(
                      key: ValueKey('eco-mode-${m.shortLabel.toLowerCase()}'),
                      label: m.shortLabel,
                      active: budget.mode == m,
                      onTap: () => budget.setMode(m),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Text(
                      'Cur:${curiosity.pendingQuestions.length} · Bus:${bus.recentEvents.length} · W:${scheduler.wakeLog.length}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        color: CanvaStudioTokens.inkSecondary,
                        fontSize: 8.0,
                        fontWeight: FontWeight.w700,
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
                  fontSize: 8.5,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 28,
                      child: TextField(
                        key: const ValueKey('eco-goal-input'),
                        controller: _goalCtrl,
                        style: const TextStyle(
                          fontSize: 9.2,
                          color: CanvaStudioTokens.inkPrimary,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          hintText: 'Goal (e.g. Boost PayKPI contrast)...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: CanvaStudioTokens.borderSubtle,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  CanvaMiniChip(
                    key: const ValueKey('eco-dispatch-goal-btn'),
                    label: _running ? '...' : 'Plan',
                    active: true,
                    onTap: _runNaturalGoal,
                  ),
                ],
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
                    label: spatial.spatialMode
                        ? '2.5D: ON (${spatial.nodes.length})'
                        : '2.5D Depth',
                    active: spatial.spatialMode,
                    onTap: () {
                      final next = !spatial.spatialMode;
                      spatial.setSpatialMode(next);
                      if (next) {
                        spatial.populateSemanticHierarchy(
                          widget.ctrl.registeredIds,
                        );
                      }
                    },
                  ),
                  CanvaMiniChip(
                    key: const ValueKey('eco-offline-toggle-btn'),
                    label: offline.isOnline
                        ? 'Net: Online'
                        : 'Offline (${offline.queuedCloudTasks.length}Q)',
                    active: !offline.isOnline,
                    onTap: () => offline.setOnline(!offline.isOnline),
                  ),
                  CanvaMiniChip(
                    key: const ValueKey('eco-save-session-btn'),
                    label: 'Save',
                    onTap: _saveCheckpoint,
                  ),
                  if (_savedCheckpointJson != null)
                    CanvaMiniChip(
                      key: const ValueKey('eco-resume-session-btn'),
                      label: 'Resume',
                      onTap: _resumeCheckpoint,
                    ),
                  if (_running)
                    CanvaMiniChip(
                      key: const ValueKey('eco-cancel-workflow-btn'),
                      label: 'Cancel',
                      onTap: orch.cancelWorkflow,
                    ),
                  CanvaMiniChip(
                    key: const ValueKey('eco-living-hub-toggle'),
                    label: _showLivingHub ? 'Hub: ON' : 'Living Hub',
                    active: _showLivingHub,
                    onTap: () =>
                        setState(() => _showLivingHub = !_showLivingHub),
                  ),
                ],
              ),
              if (_showLivingHub) ...[
                const SizedBox(height: 6),
                ListenableBuilder(
                  listenable: ReferenceLayerStack.instance,
                  builder: (_, _) {
                    final refStack = ReferenceLayerStack.instance;
                    return Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        CanvaMiniChip(
                          key: const ValueKey('eco-reconstruct-7l-btn'),
                          label: 'Reconstruct 7L (${refStack.layers.length})',
                          onTap: () async {
                            if (refStack.refImagePath == null) {
                              refStack.attachReference(
                                'assets/material_pack/inbox/PulseVault/top_pass_glass_asset.png',
                                ctrl: widget.ctrl,
                              );
                            }
                            final res =
                                await ReconstructionPipeline.reconstructFromReference(
                                  widget.ctrl,
                                  showControlLock: false,
                                );
                            if (mounted) {
                              setState(
                                () => _lastSummary =
                                    '7L verify=${res['ok'] == true ? "PASS" : "FAIL"}',
                              );
                            }
                          },
                        ),
                        if (refStack.verificationPassed &&
                            !refStack.approvedByOwner)
                          CanvaMiniChip(
                            key: const ValueKey('eco-approve-ref-btn'),
                            label: 'Approve Ref',
                            active: true,
                            onTap: () {
                              final app = refStack.approveReconstruction();
                              setState(() => _lastSummary = app.reason);
                            },
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 6),
                CuriosityInboxCard(ctrl: widget.ctrl),
                const SizedBox(height: 6),
                ReferenceTracingPanel(ctrl: widget.ctrl),
                const SizedBox(height: 6),
                DesignResearchPanel(ctrl: widget.ctrl),
                const SizedBox(height: 6),
                EcosystemDiagnosticsCard(ctrl: widget.ctrl),
                const SizedBox(height: 6),
                const PreferenceMemoryDrawer(),
              ],
              if (agents.isNotEmpty) ...[
                const SizedBox(height: 5),
                Wrap(
                  spacing: 4,
                  runSpacing: 3,
                  children: [
                    for (final a in agents.take(4))
                      GestureDetector(
                        onTap: () => setState(
                          () => _selectedAgentId = _selectedAgentId == a.agentId
                              ? null
                              : a.agentId,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: _selectedAgentId == a.agentId
                                ? CanvaStudioTokens.headerViolet.withValues(
                                    alpha: 0.14,
                                  )
                                : Colors.white.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: CanvaStudioTokens.borderSubtle,
                            ),
                          ),
                          child: Text(
                            '${a.displayName} · ${a.status.label}',
                            style: const TextStyle(
                              color: CanvaStudioTokens.inkPrimary,
                              fontSize: 8.0,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                if (selectedAgent != null) ...[
                  const SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: CanvaStudioTokens.borderSubtle),
                    ),
                    child: Text(
                      '${selectedAgent.modelProvider}/${selectedAgent.modelId} · target=${selectedAgent.activeTargetId ?? "canvas"} · tok=${selectedAgent.tokensUsed}\n'
                      '${selectedAgent.executionHistory.take(2).join(" | ")}',
                      style: const TextStyle(
                        color: CanvaStudioTokens.inkSecondary,
                        fontSize: 8.0,
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}
