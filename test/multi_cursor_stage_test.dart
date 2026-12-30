import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/studio_editor/canva_studio_bar.dart';

void main() {
  double overlapArea(Rect a, Rect b) {
    final ix =
        (a.right < b.right ? a.right : b.right) -
        (a.left > b.left ? a.left : b.left);
    final iy =
        (a.bottom < b.bottom ? a.bottom : b.bottom) -
        (a.top > b.top ? a.top : b.top);
    return (ix > 0 && iy > 0) ? ix * iy : 0.0;
  }

  test(
    'CursorCollisionSolver guarantees 0 pill-to-pill overlap for 6 bots on same card at 320/360/390dp',
    () {
      const solver = CursorCollisionSolver();
      const targetRect = Rect.fromLTWH(80, 180, 180, 120);

      for (final width in [320.0, 360.0, 390.0]) {
        final stage = Size(width, 720);
        final bots = List.generate(6, (i) {
          final role = AgentBotRole.values[i];
          final phase = i == 0
              ? AgentCursorPhase.mutating
              : AgentCursorPhase.inspecting;
          return AgentCursorState(
            id: 'b_$i',
            botName: role.displayName,
            role: role,
            modelSlot: 'AGY#${i + 1}',
            intentTitle: 'Editing edge $i',
            actionDetail: '',
            phase: phase,
            position: targetRect.center,
            targetAnchor: CursorCollisionSolver.perimeterAnchor(
              targetRect,
              slotIndex: i,
              stageSize: stage,
            ),
            accentColor: role.accentColor,
            priority: AgentCursorState.priorityForPhase(phase),
            confidence: 0.9,
            ttl: 10,
            source: 'test',
          );
        });

        solver.solveInstant(
          bots,
          stageSize: stage,
          topChrome: 50,
          bottomChrome: 76,
          rightChrome: 56,
        );

        final rects = [
          for (final b in bots) (b.position + b.pillOffset) & b.pillSize,
        ];
        for (int i = 0; i < rects.length; i++) {
          for (int j = i + 1; j < rects.length; j++) {
            expect(
              overlapArea(rects[i], rects[j]),
              lessThanOrEqualTo(0.01),
              reason:
                  'Width $width: pills $i and $j overlapped (${rects[i]} vs ${rects[j]})',
            );
          }
        }
      }
    },
  );

  test('CursorCollisionSolver pushes bots away from owner thumb', () {
    const solver = CursorCollisionSolver();
    final bot = AgentCursorState(
      id: 'b_thumb',
      botName: 'LayoutBot',
      role: AgentBotRole.layout,
      modelSlot: 'OpenCode',
      intentTitle: 'Checking fit',
      actionDetail: '',
      phase: AgentCursorPhase.inspecting,
      position: const Offset(150, 250),
      targetAnchor: const Offset(150, 250),
      accentColor: Colors.amber,
      priority: 40,
      confidence: 0.9,
      ttl: 10,
      source: 'test',
    );
    solver.step(
      [bot],
      stageSize: const Size(360, 720),
      dtSec: 0.032,
      ownerThumbPos: const Offset(145, 250),
    );
    expect(bot.position.dx, greaterThan(150));
  });

  test(
    'deduplicateUploadPaths collapses vault duplicate Ninja H2R entries',
    () {
      final deduped = deduplicateUploadPaths(const [
        '/data/user/0/app/vault_1798625829630_h2r.jpg',
        '/data/user/0/app/1798625829630_3c6c_h2r.jpg',
        'assets/material_pack/inbox/PulseVault/01_whey_protein_tub_cutout.png',
      ]);
      expect(deduped.length, 2);
    },
  );

  testWidgets(
    'MultiCursorControlCard wakes, pauses, and sleeps preview team cleanly',
    (tester) async {
      final orch = MultiCursorOrchestrator.instance;
      orch.stopAll(includePreview: true);

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: MultiCursorControlCard())),
      );
      expect(
        find.byKey(const ValueKey('multi-cursor-preview-btn')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('multi-cursor-preview-btn')));
      await tester.pump();
      expect(orch.previewActive, isTrue);
      expect(orch.activeCount, greaterThanOrEqualTo(2));

      await tester.tap(
        find.byKey(const ValueKey('multi-cursor-sleep-all-btn')),
      );
      await tester.pump();
      expect(orch.previewActive, isFalse);
      expect(orch.activeCount, 0);
    },
  );
}
