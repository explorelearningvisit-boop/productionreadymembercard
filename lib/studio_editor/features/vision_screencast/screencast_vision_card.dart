import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import '../canva_shell/canva_theme.dart';
import '../runtime_ui_schema/live_ui_schema_engine.dart';
import 'live_screencast_controller.dart';

/// Compact Canva-style card controlling real-time **NOCA + NVIDIA Nemotron**
/// Screencast Vision, pluggable role binding, live JSON UI schema dock, and
/// multi-cursor autonomous UI editing (`305 BADGYM`).
class ScreencastVisionCard extends StatefulWidget {
  const ScreencastVisionCard({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<ScreencastVisionCard> createState() => _ScreencastVisionCardState();
}

class _ScreencastVisionCardState extends State<ScreencastVisionCard> {
  final TextEditingController _goalCtrl = TextEditingController();
  bool _nocaBusy = false;
  String _nocaRoleModel = 'nemotron-super-vl';

  @override
  void dispose() {
    _goalCtrl.dispose();
    super.dispose();
  }

  Future<void> _triggerNocaStep(String bridgeBase) async {
    if (_nocaBusy) return;
    setState(() => _nocaBusy = true);
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 1200);
    try {
      final cleanBase = bridgeBase.replaceAll(RegExp(r'/+$'), '');
      final req = await client
          .postUrl(Uri.parse('$cleanBase/noca/step'))
          .timeout(const Duration(seconds: 4));
      req.headers.contentType = ContentType.json;
      req.write(
        jsonEncode(<String, dynamic>{
          'goal': _goalCtrl.text.trim().isEmpty
              ? 'Inspect screen & verify contrast/layout cleanly'
              : _goalCtrl.text.trim(),
          'model': _nocaRoleModel,
        }),
      );
      await req.close().timeout(const Duration(seconds: 35));
    } catch (_) {
      await LiveScreencastController.instance.tickOnce(
        widget.ctrl,
        goal: _goalCtrl.text.trim(),
        forceAnalyze: true,
      );
    } finally {
      client.close(force: true);
      if (mounted) setState(() => _nocaBusy = false);
    }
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
                  const Flexible(
                    fit: FlexFit.tight,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Live Vision · 0-Tok',
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            color: CanvaStudioTokens.inkPrimary,
                            fontSize: 9.8,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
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
                    ('nemotron', 'Nemotron VL'),
                    ('auto', 'Auto'),
                    ('opencode', 'Gemini 3.5'),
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
              const SizedBox(height: 5),
              ListenableBuilder(
                listenable: LiveUiSchemaEngine.instance,
                builder: (_, _) {
                  final schema = LiveUiSchemaEngine.instance;
                  return Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      CanvaMiniChip(
                        key: const ValueKey('screencast-schema-toggle-btn'),
                        label: schema.customDockVisible
                            ? 'Schema Dock: ON (r${schema.schemaRevision})'
                            : 'Schema Dock (r${schema.schemaRevision})',
                        active: schema.customDockVisible,
                        onTap: () {
                          unawaited(
                            schema.applyPatch(<String, dynamic>{
                              'customDockVisible': !schema.customDockVisible,
                              if (schema.customWidgets.isEmpty)
                                'customWidgets': const [
                                  {
                                    'id': 'audit',
                                    'label': 'QA 7/7',
                                    'actionOp': 'self_test',
                                    'accentHex': 0xFF10B981,
                                  },
                                  {
                                    'id': 'fit360',
                                    'label': '360dp',
                                    'actionOp': 'ui_action',
                                    'payload': {
                                      'op': 'preview_width',
                                      'width': 360,
                                    },
                                    'accentHex': 0xFF38BDF8,
                                  },
                                ],
                            }),
                          );
                        },
                      ),
                      CanvaMiniChip(
                        key: const ValueKey('noca-step-btn'),
                        label: _nocaBusy
                            ? 'NOCA Running...'
                            : 'NOCA Step (${_nocaRoleModel == 'nemotron-super-vl' ? 'Nemotron' : _nocaRoleModel})',
                        active: _nocaBusy,
                        onTap: () => _triggerNocaStep(cast.bridgeUrl),
                      ),
                      CanvaMiniChip(
                        key: const ValueKey('noca-swap-model-btn'),
                        label: _nocaRoleModel == 'nemotron-super-vl'
                            ? 'Plug: Nemotron VL'
                            : (_nocaRoleModel == 'gemini-3.8-flash'
                                  ? 'Plug: Gemini 3.8'
                                  : 'Plug: GPT-6 Luna'),
                        onTap: () {
                          setState(() {
                            _nocaRoleModel =
                                _nocaRoleModel == 'nemotron-super-vl'
                                ? 'gemini-3.8-flash'
                                : (_nocaRoleModel == 'gemini-3.8-flash'
                                      ? 'gpt-6-luna'
                                      : 'nemotron-super-vl');
                          });
                        },
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
