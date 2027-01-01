# Swarm Task Report: `stage5_motion_and_a11y`

- **Model:** `codex:gpt-6-luna`
- **When:** `2027-01-01T08:00:19Z` (`109.63s`)
- **Mode:** `read-only`
- **Purpose / Why:** Verify Stage 1-4 zero-occlusion artboard, slim 5-Layer Explorer, and release A11y polish
- **Changed Files (1):** docs/swarm_reports/

## Full Output

## Alpha/Beta assessment

**Alpha: conditional pass. Beta: hold for targeted verification.** Source inspection supports the slim layer explorer, a safe-area-aware auto-fit path, and a `blurRise` rendering branch. The current release-gate test does **not** verify the behavior its title claims, and reduced-motion handling in `StudioAnimWrapper` has a likely ticking-animation gap.

This is a **source review**, not a test run or rendered-device audit. The worktree is dirty, package version is `1.0.5+313`, but HEAD and the latest recorded CI/device verification are b312. The work log reports b312 CI `53103005852` at **184 passing tests** and device verification; I found no b313 CI or device result in the available log.

## Feature review

### `LayerExplorerOverlay` slim mode

- **Layout and center clearance:** It uses an expanded overlay, computes top/right/bottom chrome padding, and places a compact chip strip at the top and detail card at the bottom: [layer_explorer_overlay.dart](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/features/awwwards_layers/layer_explorer_overlay.dart:166), [lines 188–198](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/features/awwwards_layers/layer_explorer_overlay.dart:188), [lines 249–309](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/features/awwwards_layers/layer_explorer_overlay.dart:249). The spotlight ignores pointer input, so it should not intercept dashboard taps: [lines 205–247](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/features/awwwards_layers/layer_explorer_overlay.dart:205).
- **Actions:** Selecting a chip updates the active layer and controller selection; “Select & Edit” opens its panel then closes the explorer; close actions route through the callback or shared visibility state: [lines 133–149](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/features/awwwards_layers/layer_explorer_overlay.dart:133).
- **Hit targets:** Close control is at least **48×48dp**; each chip is at least **88×48dp**; detail actions have a **48dp minimum height**: [lines 329–347](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/features/awwwards_layers/layer_explorer_overlay.dart:329), [lines 368–382](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/features/awwwards_layers/layer_explorer_overlay.dart:368), [lines 542–585](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/features/awwwards_layers/layer_explorer_overlay.dart:542). Chip semantics include button, selected state, and descriptive labels: [lines 370–378](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/features/awwwards_layers/layer_explorer_overlay.dart:370).
- **Reduced motion:** Highlight and opacity transitions switch to zero duration when animations are disabled: [lines 161–164](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/features/awwwards_layers/layer_explorer_overlay.dart:161), [lines 225–258](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/features/awwwards_layers/layer_explorer_overlay.dart:225).

### `StudioZoomCanvas` auto-fit artboard

- Auto-fit is gated on Studio being enabled, chrome visible, interactive zoom off, peek off, auto-retract on, and viewport at least 300×450dp: [studio_widgets.dart](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/studio_widgets.dart:117).
- It derives usable dimensions from top, right, and bottom chrome margins, computes a contain scale, and fits the artboard into padded space: [lines 125–160](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/studio_widgets.dart:125).
- **Beta risk:** `fitScale` is clamped to a minimum of `0.68` at lines 141–143. If the computed safe-area scale needs to go below that, the artboard may still intrude into chrome. That limit and the actual fitted bounds lack a regression assertion.

### `DebugAnimType.blurRise`

- The effect applies a cubic ease, fades from 0 to 1, translates upward by 22px, and reduces blur from 10px to zero: [studio_image_fx.dart](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/studio_image_fx.dart:566).
- **Reduced-motion risk:** `build` returns the unanimated child when animations are disabled, but the animation controller is initialized and scheduled separately; this branch does not stop it: [lines 252–275](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/studio_image_fx.dart:252), [lines 316–320](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/studio_image_fx.dart:316). The child is visually static, but the controller may continue ticking. The existing release test does not check that it stops.
- **Behavior risk:** `once` defaults to `false`, and non-special animation types repeat in reverse: [lines 230–238](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/studio_image_fx.dart:230), [lines 280–289](/data/user/0/ai.antigem/files/home/projects/bad-gym/lib/studio_editor/studio_image_fx.dart:280). So `blurRise` loops between blurred/low-opacity and clear/visible by default. Confirm that this is intended for a named entrance animation before Beta.

## What `alpha_beta_release_gate_test.dart` actually covers

- First test pumps app sizes **320×620, 360×760, 430×932, 680×900**, uses text scale **1.25**, enables `disableAnimations` only at width 320, checks the consumer edition does not mount `DebugInspectorOverlay`, and checks for Flutter exceptions: [test lines 12–42](/data/user/0/ai.antigem/files/home/projects/bad-gym/test/alpha_beta_release_gate_test.dart:12).
- Second test builds the zoom canvas and explorer at **393×825**, enables auto-retract, and asserts the chip is above 220dp and detail card below 450dp: [lines 49–90](/data/user/0/ai.antigem/files/home/projects/bad-gym/test/alpha_beta_release_gate_test.dart:49).
- It **does not** assert the artboard’s fitted bounds or safe margins, tap a layer chip, verify “Select & Edit”/close behavior, inspect hit target rectangles, or verify `blurRise` under reduced motion. `expect(tester.takeException(), isNull)` is useful layout evidence, but not interaction coverage. The named test also does not exercise the overlay at 320dp; the app-wide test at 320dp does not mount this overlay.

## Remaining Beta risks / next verification

1. Add assertions for auto-fit bounds at tight and normal viewport sizes, including a case that would challenge the `0.68` minimum.
2. Tap chips and both close/edit actions at 320dp; assert selected controller state, panel-open behavior, dismissal, and actual hit rectangles.
3. Under `disableAnimations`, verify `blurRise` does not schedule or continue controller ticks, and test its intended `once` behavior.
4. Run the project’s required CI checks for b313 and capture a real Flutter/device rendering before treating this as Beta verified. No visual proof is available from this review.
