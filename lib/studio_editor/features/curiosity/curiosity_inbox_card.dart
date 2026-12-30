import 'package:flutter/material.dart';

import '../../studio_ai_copilot.dart';
import '../../studio_controller.dart';
import '../canva_shell/canva_theme.dart';
import 'agent_proposal_council.dart';
import 'companion_browser_sheet.dart';
import 'companion_observer_client.dart';
import 'curiosity_engine.dart';

/// Compact Curiosity Inbox & Opt-In Companion Observer status panel supporting
/// prioritized AI design questions and voice/text replies from the owner.
class CuriosityInboxCard extends StatefulWidget {
  const CuriosityInboxCard({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<CuriosityInboxCard> createState() => _CuriosityInboxCardState();
}

class _CuriosityInboxCardState extends State<CuriosityInboxCard> {
  final TextEditingController _replyCtrl = TextEditingController();

  @override
  void dispose() {
    _replyCtrl.dispose();
    super.dispose();
  }

  Future<void> _answerWithVoice(CuriosityQuestion q) async {
    final spoken = await StudioAiCopilotEngine.instance.startVoiceCommand(
      widget.ctrl,
    );
    if (spoken != null && spoken.trim().isNotEmpty) {
      CuriosityEngine.instance.answerQuestion(
        q.id,
        replyText: spoken,
        fromVoice: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final curiosity = CuriosityEngine.instance;
    final observer = CompanionObserverClient.instance;

    return ListenableBuilder(
      listenable: Listenable.merge([curiosity, observer]),
      builder: (_, _) {
        final pending = curiosity.pendingQuestions;
        final topQ = pending.isEmpty ? null : pending.first;

        return Container(
          key: const ValueKey('curiosity-inbox-card'),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: CanvaStudioTokens.surfaceSoft,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: CanvaStudioTokens.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 13,
                    color: Color(0xFFD97706),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      'Curiosity Inbox (${pending.length}) · Ignored:${observer.ignoredAccidentalCount}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: CanvaStudioTokens.inkPrimary,
                        fontSize: 9.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  CanvaMiniChip(
                    key: const ValueKey('curiosity-run-debate-btn'),
                    label: 'Debate',
                    onTap: () => AgentProposalCouncil.evaluateSurfaceProposal(
                      widget.ctrl,
                    ),
                  ),
                  const SizedBox(width: 4),
                  CanvaMiniChip(
                    key: const ValueKey('curiosity-open-browser-btn'),
                    label: 'Browse',
                    onTap: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => const CompanionBrowserSheet(),
                    ),
                  ),
                  const SizedBox(width: 4),
                  CanvaMiniChip(
                    key: const ValueKey('observer-optin-toggle'),
                    label: observer.optInEnabled ? 'Obs: ON' : 'Obs: OFF',
                    active: observer.optInEnabled,
                    onTap: () => observer.setOptIn(!observer.optInEnabled),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              if (topQ == null)
                const Text(
                  'No high-value pending questions. Observer stays quiet until repeated design patterns emerge.',
                  style: TextStyle(
                    color: CanvaStudioTokens.inkSecondary,
                    fontSize: 8.3,
                  ),
                )
              else ...[
                Text(
                  '[${(topQ.curiosityScore * 100).round()}% · ${topQ.originAgent}] ${topQ.question}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: CanvaStudioTokens.inkPrimary,
                    fontSize: 8.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (topQ.discussion.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    topQ.discussion
                        .map((d) => '${d.fromAgent}→${d.toAgent}: ${d.note}')
                        .join(' | '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: CanvaStudioTokens.headerViolet,
                      fontSize: 7.8,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 28,
                        child: TextField(
                          key: const ValueKey('curiosity-reply-input'),
                          controller: _replyCtrl,
                          style: const TextStyle(
                            fontSize: 9.0,
                            color: CanvaStudioTokens.inkPrimary,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: 'Reply or tap Voice...',
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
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
                      key: const ValueKey('curiosity-voice-answer-btn'),
                      label: 'Mic',
                      onTap: () => _answerWithVoice(topQ),
                    ),
                    const SizedBox(width: 3),
                    CanvaMiniChip(
                      key: const ValueKey('curiosity-send-answer-btn'),
                      label: 'Save',
                      active: true,
                      onTap: () {
                        final txt = _replyCtrl.text.trim();
                        if (txt.isEmpty) return;
                        CuriosityEngine.instance.answerQuestion(
                          topQ.id,
                          replyText: txt,
                        );
                        _replyCtrl.clear();
                      },
                    ),
                    const SizedBox(width: 3),
                    CanvaMiniChip(
                      key: const ValueKey('curiosity-dismiss-btn'),
                      label: 'Skip',
                      onTap: () => curiosity.dismissQuestion(topQ.id),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
