# BAD GYM project guardrails for Google Stitch utilities

The upstream Stitch utility skills are included as source tools, but they do not all apply to this repository's runtime.

## Current task: native member dashboard

- Product runtime: Flutter/Dart Android; primary viewport 360dp.
- Visual authority: `.stitch/DESIGN.md`, `DESIGN.md`, and `docs/BADGYM_PINK_PEARL_FINAL_VISUAL_SPEC_2026-11-30.md`.
- Use Stitch screen/design-system workflows as design references only, once Stitch MCP is configured.
- Translate approved output into current Dart widgets; preserve app identity, navigation, data contracts, and source artwork.
- Do not introduce React, React Native, HTML/CSS runtime, npm dependencies, or flatten the dashboard screenshot into an app background.

## Important: stitch-loop is website-only here

The upstream `stitch-loop` skill is intended for multi-page website generation. Its baton protocol creates `.stitch/next-prompt.md`, generates HTML into `.stitch/designs/`, and expects `site/public/`. These are not part of the BAD GYM dashboard pipeline.

Do not start or continue `stitch-loop` for the Flutter dashboard. Do not create a baton or trigger autonomous website iterations. Use it only in a separate, explicitly requested website project with its own scope and approval.

## Preserve owner-approved design

- Keep Pink + Pearl, blush/pearl surfaces, satin magenta structure, emerald success/progress and champagne Gold Plan.
- Keep exact owner-supplied art, member copy/data, 360dp constraints and one-screen order.
- Generic `taste-design` defaults are not authority for this project; never replace the approved project design with its generic sample palette, typography, or motion suggestions.
