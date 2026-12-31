import 'dart:async';

import 'package:flutter/material.dart';

import '../../studio_bridge_lint.dart';
import '../../studio_controller.dart';
import '../agent_runtime/agent_live_runtime.dart';
import '../canva_shell/canva_theme.dart';
import 'live_ui_schema_engine.dart';

/// Draggable floating toolbar rendered directly from mobile-saved JSON schema
/// (`LiveUiSchemaEngine`) so AI agents can add/edit live Studio controls with
/// ZERO APK rebuilds during development.
class LiveSchemaDock extends StatelessWidget {
  const LiveSchemaDock({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  Future<void> _executeSpec(SchemaCustomWidgetSpec spec) async {
    switch (spec.actionOp) {
      case 'dp_edit':
        if (spec.payload.isNotEmpty) {
          AgentLiveRuntime.instance.applyDpEditJson(spec.payload);
        }
      case 'ui_schema':
        await LiveUiSchemaEngine.instance.applyPatch(spec.payload);
      case 'self_test':
        await AgentLiveRuntime.instance.runSelfTestAll();
      case 'patch_list':
        final ops = spec.payload['ops'];
        if (ops is List) {
          StudioBridgeEngine.applyPatch(
            ctrl,
            ops
                .whereType<Map>()
                .map((m) => Map<String, dynamic>.from(m))
                .toList(),
          );
        }
      default:
        if (spec.payload.isNotEmpty) {
          AgentLiveRuntime.instance.applyUiActionJson(spec.payload);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final schema = LiveUiSchemaEngine.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([schema, ctrl]),
      builder: (context, _) {
        if (!ctrl.enabled ||
            !schema.customDockVisible ||
            schema.customWidgets.isEmpty) {
          return const SizedBox.shrink();
        }
        final size = MediaQuery.sizeOf(context);
        final left = schema.customDockDx
            .clamp(4.0, (size.width - 170.0).clamp(4.0, size.width))
            .toDouble();
        final top = schema.customDockDy
            .clamp(44.0, (size.height - 120.0).clamp(44.0, size.height))
            .toDouble();
        return Positioned(
          left: left,
          top: top,
          child: Material(
            key: const ValueKey('live-schema-dock'),
            color: Colors.transparent,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (d) => schema.moveCustomDock(
                schema.customDockDx + d.delta.dx,
                schema.customDockDy + d.delta.dy,
              ),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 268),
                padding: const EdgeInsets.fromLTRB(7, 5, 7, 6),
                decoration: BoxDecoration(
                  color: const Color(0xF20B1220),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: CanvaStudioTokens.headerTeal.withValues(alpha: 0.72),
                    width: 1.0,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.schema_rounded,
                          size: 12,
                          color: CanvaStudioTokens.headerTeal,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '${schema.customDockTitle} · r${schema.schemaRevision}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8.6,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          key: const ValueKey('live-schema-close-btn'),
                          onTap: () => unawaited(
                            schema.applyPatch(const <String, dynamic>{
                              'customDockVisible': false,
                            }),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 13,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        for (final spec in schema.customWidgets.take(8))
                          InkWell(
                            key: ValueKey('live-schema-btn-${spec.id}'),
                            onTap: () => unawaited(_executeSpec(spec)),
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: Color(
                                  spec.accentHex,
                                ).withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: Color(
                                    spec.accentHex,
                                  ).withValues(alpha: 0.72),
                                  width: 0.85,
                                ),
                              ),
                              child: Text(
                                spec.label,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 8.2,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
