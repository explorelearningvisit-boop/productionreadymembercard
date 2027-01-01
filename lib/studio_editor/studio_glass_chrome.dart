import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'features/canva_shell/studio_chrome_geometry.dart';
import 'studio_controller.dart';

/// Shared Crystal-Glass chrome palette & blur tuning used by both the main
/// `Drag Bar` toolbar and every floating drawer (`Frost Pearl`, `Crystal Clear`,
/// and `Smoke Glass`).
class StudioGlassSpec {
  const StudioGlassSpec({
    required this.gradientTop,
    required this.gradientBottom,
    required this.borderColor,
    required this.headerFill,
    required this.blurSigma,
    required this.label,
  });

  final Color gradientTop;
  final Color gradientBottom;
  final Color borderColor;
  final Color headerFill;
  final double blurSigma;
  final String label;

  static StudioGlassSpec resolve(int skin, double opacity) {
    final op = opacity.clamp(0.10, 0.92);
    switch (skin) {
      case 1: // Crystal Clear: ultra-clean optical glass
        return StudioGlassSpec(
          gradientTop: const Color(0xFFE0F2FE).withValues(alpha: op * 0.65),
          gradientBottom: const Color(0xFF0F172A).withValues(alpha: op * 0.52),
          borderColor: Colors.white.withValues(alpha: 0.45),
          headerFill: const Color(0xFF0F172A).withValues(alpha: 0.22),
          blurSigma: 3.5,
          label: 'Clear',
        );
      case 2: // Smoke Glass: soft midnight contrast when editing bright themes
        return StudioGlassSpec(
          gradientTop: const Color(0xFF0B1120).withValues(alpha: op),
          gradientBottom: const Color(0xFF1E1B4B).withValues(alpha: op * 0.92),
          borderColor: const Color(0xFF38BDF8).withValues(alpha: 0.55),
          headerFill: Colors.black.withValues(alpha: 0.28),
          blurSigma: 6.5,
          label: 'Smoke',
        );
      default: // 0 = Ice Frost: luminous sapphire-ice optical glass (matches Neumorph Ice Blue)
        return StudioGlassSpec(
          gradientTop: const Color(0xFF0F2557).withValues(alpha: op * 0.88),
          gradientBottom: const Color(0xFF1E3A8A).withValues(alpha: op * 0.72),
          borderColor: const Color(0xFFDBEAFE).withValues(alpha: 0.78),
          headerFill: const Color(0xFF0B122B).withValues(alpha: op * 0.72),
          blurSigma: 8.5,
          label: 'Frost',
        );
    }
  }
}

/// Live canvas telemetry ribbon showing exact `dp`, `sp`, shift deltas,
/// clip/overflow state, border/fill hex, and Parent->Child relationship in real
/// time whenever an element is selected or dragged.
class StudioTelemetryHudRibbon extends StatelessWidget {
  const StudioTelemetryHudRibbon({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  Widget build(BuildContext context) {
    final id = ctrl.selectedId;
    if (!ctrl.enabled ||
        !ctrl.showHudBanner ||
        ctrl.toolBarHidden ||
        id == null) {
      ctrl.reportShellRect('StudioTelemetryHud', null);
      return const SizedBox.shrink();
    }
    final ov = ctrl.overrideFor(id);
    final rect = ctrl.rectFor(id);
    final sz = rect?.size ?? ctrl.sizeFor(id);
    final parentId = ctrl.componentParentOf(id);
    final spec = StudioGlassSpec.resolve(ctrl.glassSkin, ctrl.panelOpacity);

    final isClipped =
        id == 'PassFrame' || id == LayoutDebugController.canvasBgId
        ? (ov.clipContent == true)
        : (ov.clipContent ?? true);

    final effectiveScale = ov.imgScale != 1.0 ? ov.imgScale : ov.scale;
    final hasFont =
        ctrl.targetKindFor(id) == 'text' || ov.fontSizeDelta.abs() > 0.01;
    final fontSp = (14.0 + ov.fontSizeDelta).clamp(6.0, 96.0);
    final activeHex = ov.bgColorValue != null
        ? '#${(ov.bgColorValue! & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}'
        : ov.textColorValue != null
        ? '#${(ov.textColorValue! & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}'
        : null;

    Widget chip(String text, {Color color = Colors.white, Color? bg}) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1.5),
        decoration: BoxDecoration(
          color: bg ?? Colors.black.withValues(alpha: 0.28),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: color.withValues(alpha: 0.35), width: 0.7),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 8.2,
            fontWeight: FontWeight.w700,
            height: 1.1,
          ),
        ),
      );
    }

    final tbBottom = StudioChromeGeometry.telemetryBottom(ctrl);
    return Positioned(
      left: 8,
      right: 8,
      bottom: tbBottom.clamp(44.0, 380.0),
      child: Builder(
        builder: (hudCtx) {
          final szHud = MediaQuery.sizeOf(hudCtx);
          ctrl.reportShellRect(
            'StudioTelemetryHud',
            Rect.fromLTWH(
              8.0,
              math.max(0.0, szHud.height - tbBottom.clamp(44.0, 380.0) - 28.0),
              math.max(80.0, szHud.width - 16.0),
              28.0,
            ),
          );
          return Center(
            child: AnimatedOpacity(
              opacity: ctrl.toolBarPeek ? 0.24 : 1.0,
              duration: const Duration(milliseconds: 140),
              child: ClipRRect(
                key: const ValueKey('studio-telemetry-hud'),
                borderRadius: BorderRadius.circular(10),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(
                    sigmaX: spec.blurSigma,
                    sigmaY: spec.blurSigma,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [spec.gradientTop, spec.gradientBottom],
                      ),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: spec.borderColor, width: 0.9),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.only(right: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          chip(
                            id,
                            color: const Color(0xFF7DD3FC),
                            bg: const Color(0xFF0284C7).withValues(alpha: 0.28),
                          ),
                          const SizedBox(width: 2),
                          InkWell(
                            key: const ValueKey('hud-clip-toggle'),
                            onTap: () =>
                                ctrl.setSyncedClipContent([id], !isClipped),
                            borderRadius: BorderRadius.circular(6),
                            child: chip(
                              isClipped ? 'Clip:IN' : 'Ovfl:ON',
                              color: isClipped
                                  ? const Color(0xFF86EFAC)
                                  : const Color(0xFFFDBA74),
                              bg:
                                  (isClipped
                                          ? const Color(0xFF16A34A)
                                          : const Color(0xFFD97706))
                                      .withValues(alpha: 0.28),
                            ),
                          ),
                          const SizedBox(width: 2),
                          for (final edge in const [
                            ('T', 'top'),
                            ('R', 'right'),
                            ('B', 'bottom'),
                            ('L', 'left'),
                          ]) ...[
                            InkWell(
                              key: ValueKey('hud-edge-${edge.$2}'),
                              onTap: () {
                                final cur = ov.effectiveEdgeClip(true, edge.$2);
                                ctrl.setPerEdgeClip(
                                  [id],
                                  top: edge.$2 == 'top' ? !cur : null,
                                  right: edge.$2 == 'right' ? !cur : null,
                                  bottom: edge.$2 == 'bottom' ? !cur : null,
                                  left: edge.$2 == 'left' ? !cur : null,
                                );
                              },
                              borderRadius: BorderRadius.circular(5),
                              child: chip(
                                '${edge.$1}${ov.effectiveEdgeClip(true, edge.$2) ? "✓" : "↗"}',
                                color: ov.effectiveEdgeClip(true, edge.$2)
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFFFDE047),
                                bg: ov.effectiveEdgeClip(true, edge.$2)
                                    ? Colors.black.withValues(alpha: 0.24)
                                    : const Color(
                                        0xFFD97706,
                                      ).withValues(alpha: 0.34),
                              ),
                            ),
                            const SizedBox(width: 1.5),
                          ],
                          const SizedBox(width: 2.5),
                          chip(
                            'Δ(${ov.dx >= 0 ? '+' : ''}${ov.dx.toStringAsFixed(0)},${ov.dy >= 0 ? '+' : ''}${ov.dy.toStringAsFixed(0)})dp',
                            color: const Color(0xFFFDE68A),
                          ),
                          if (sz != null) ...[
                            const SizedBox(width: 2.5),
                            chip(
                              '${sz.width.toStringAsFixed(0)}×${sz.height.toStringAsFixed(0)}dp',
                            ),
                          ],
                          if (rect != null) ...[
                            const SizedBox(width: 2.5),
                            chip(
                              'X:${rect.left.toStringAsFixed(0)} Y:${rect.top.toStringAsFixed(0)}',
                            ),
                          ],
                          const SizedBox(width: 2.5),
                          chip('${effectiveScale.toStringAsFixed(2)}x'),
                          if (hasFont) ...[
                            const SizedBox(width: 2.5),
                            chip(
                              '${fontSp.toStringAsFixed(1)}sp',
                              color: const Color(0xFFC4B5FD),
                            ),
                          ],
                          if (ov.borderWidth != null) ...[
                            const SizedBox(width: 2.5),
                            chip('B:${ov.borderWidth!.toStringAsFixed(1)}dp'),
                          ],
                          if (activeHex != null) ...[
                            const SizedBox(width: 2.5),
                            chip(activeHex),
                          ],
                          if (parentId != null) ...[
                            const SizedBox(width: 2.5),
                            InkWell(
                              onTap: () => ctrl.selectElement(parentId),
                              borderRadius: BorderRadius.circular(6),
                              child: chip(
                                '↑$parentId',
                                color: const Color(0xFF5EEAD4),
                              ),
                            ),
                          ],
                          const SizedBox(width: 2.5),
                          InkWell(
                            key: const ValueKey('hud-close-btn'),
                            onTap: ctrl.toggleHudBanner,
                            borderRadius: BorderRadius.circular(6),
                            child: const Padding(
                              padding: EdgeInsets.all(2),
                              child: Icon(
                                Icons.close_rounded,
                                size: 12,
                                color: Colors.white70,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
