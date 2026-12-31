import 'dart:async';

import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import '../canva_shell/canva_theme.dart';
import 'live_screencast_controller.dart';

/// Compact Canva-style card controlling real-time Screencast Vision +
/// multi-cursor autonomous UI editing (`300 BADGYM`).
class ScreencastVisionCard extends StatefulWidget {
  const ScreencastVisionCard({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<ScreencastVisionCard> createState() => _ScreencastVisionCardState();
}

class _ScreencastVisionCardState extends State<ScreencastVisionCard> {
  final TextEditingController _goalCtrl = TextEditingController();

  @override
  void dispose() {
    _goalCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cast = LiveScreencastController.instance;
    return ListenableBuilder(
      listenable: cast,
      builder: (_, _) {
        return Container(
          key: const ValueKey('screencast-vision-card'),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: CanvaStudioTokens.surfaceSoft,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: cast.active
                  ? const Color(0xFF10B981)
                  : CanvaStudioTokens.headerViolet.withValues(alpha: 0.65),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    cast.active
                        ? Icons.cast_connected_rounded
                        : Icons.visibility_rounded,
                    size: 14,
                    color: cast.active
                        ? const Color(0xFF059669)
                        : CanvaStudioTokens.headerViolet,
                  ),
                  const SizedBox(width: 5),
                  const Expanded(
                    child: Text(
                      'Live Screen Vision Cast · Zero API Fee',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: CanvaStudioTokens.inkPrimary,
                        fontSize: 9.8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  InkWell(
                    key: const ValueKey('screencast-toggle-btn'),
                    onTap: () =>
                        cast.active ? cast.stop() : cast.start(widget.ctrl),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: cast.active
                            ? const Color(0xFF059669)
                            : CanvaStudioTokens.headerViolet,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        cast.active ? 'ON' : 'Start',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8.6,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                cast.status,
                key: const ValueKey('screencast-status-text'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: CanvaStudioTokens.inkSecondary,
                  fontSize: 8.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final opt in const [
                    ('auto', 'Auto'),
                    ('opencode', 'Gemini CLI'),
                    ('codex', 'GPT-6'),
                    ('local_only', '0-Tok'),
                  ])
                    CanvaMiniChip(
                      label: opt.$2,
                      active: cast.director == opt.$1,
                      onTap: () => cast.setDirector(opt.$1),
                    ),
                ],
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 27,
                      child: TextField(
                        key: const ValueKey('screencast-goal-input'),
                        controller: _goalCtrl,
                        style: const TextStyle(
                          fontSize: 9.2,
                          color: CanvaStudioTokens.inkPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'See screen & fix contrast/layout...',
                          hintStyle: const TextStyle(
                            fontSize: 8.4,
                            color: CanvaStudioTokens.inkSecondary,
                          ),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.85),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(7),
                            borderSide: const BorderSide(
                              color: CanvaStudioTokens.borderSubtle,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  CanvaMiniChip(
                    key: const ValueKey('screencast-scan-now-btn'),
                    label: cast.busy ? '...' : 'Scan+Fix',
                    active: true,
                    onTap: () {
                      final g = _goalCtrl.text.trim();
                      unawaited(
                        cast.tickOnce(widget.ctrl, goal: g, forceAnalyze: true),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
