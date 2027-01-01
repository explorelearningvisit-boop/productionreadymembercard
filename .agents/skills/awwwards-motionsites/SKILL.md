---
name: awwwards-motionsites
description: Apply extracted Awwwards-tier craft, liquid-glass hairline rims, editorial contrast, staggered motion choreography, and the 3-Move look-and-fix rubric from MotionSites AI (MIT) directly inside BAD GYM Flutter & Studio.
---

# Awwwards & MotionSites Craft Skill (BAD GYM Native Flutter Edition)

> Extracted from *"Prompts Aren't Enough: 100+ Skills for Awwwards-Style Websites"* (`youtu.be/hWrcDc21Vdo`) and MotionSites MIT-licensed skill references (`github.com/Motionsites-AI/claude-skill`, `github.com/Motionsites-AI/cinematic-scroll`).
> Copyright (c) 2026 MotionSites (MIT). Adapted strictly to native Flutter — **no React/Next/GSAP/Tailwind web runtime**.

## The Three Core Moves
1. **Specification (Exact Visual Brief):** Never prompt vaguely ("make it cool"). Specify viewport targets (`320dp`/`360dp`/`390dp`), surface tier, 1 accent rule, and measurable layout constraints.
2. **Context (Reusable Tokens & References):** Inject verified tokens (`DESIGN.md`, `PixelVault`, theme palettes, hairline rims) instead of letting the model invent random gradients or box clutter.
3. **Evaluation (Look-and-Fix Loop Against Reality):** Capture clean screenshots (`GET /agent/full-screenshot?clean=1`), check `GET /agent/pixel-audit` (`contrast >= 4.5:1`, `overlapCount`), score 1–10 on the 10-point rubric, fix the 2 weakest defects with concrete numbers, and re-verify.

## Mandatory Craft Laws (Translated to Flutter / Studio)
1. **Liquid-Glass Hairline Rims (`surfaces-and-buttons.md`):**
   - Subtle tier (chips, small KPIs): light glass tint + `frostBlur: 4..10`, `1.2–1.4dp` gradient rim (`borderWidth`).
   - Strong tier (`PassFrame` / panels): `frostBlur: 18..28` with inner scrim/contrast plate when footage or product cutouts sit underneath.
   - Bright canvas / light editorial surfaces: alabaster/bone fill + dark ink + subtle `1dp` hairline divider, avoiding generic rainbow blobs.
2. **Composition & Restraint:**
   - One clear focal hierarchy (`CheckIn/Freeze` action pair -> Member Pass -> `Pay+Promo` -> 4 KPIs). Keep microcopy calm and tabular (`12–14sp`), pair 1 accent color (`#E8B48A`, `#10B981`, `#B6FF2B`, or `#1B4332`) with neutral ink + canvas.
   - Never overlap badge/product art across numeric KPI values.
3. **Typography & Spacing (`type-and-text-motion.md`):**
   - Tight display headline tracking, legible contrast (`>= 4.5:1`), consistent corner radii (`14–20dp` cards, `999dp` pills), zero horizontal overflow at `320dp`/`360dp`.
4. **Choreography (`easeOutExpo` / `easeOutQuint`):**
   - Choreograph entrance/focus transitions smoothly (`~650–1050ms` staggered intervals, `80–160ms` step offsets), always respect `MediaQuery.disableAnimations`.

## Pre-Built BAD GYM Variation Presets
Run `python3 tool/apply_awwwards_variations.py --list` or `--apply-all --capture`:
1. `copperline_obsidian` — `Copperline Gym Obsidian` (dark charcoal `#FF0F0B0A` + warm apricot-copper `#FFE8B48A`)
2. `liquid_emerald` — `Liquid-Glass Hairline Emerald` (deep glass canvas `#FF0A1416` + emerald hairline `#FF10B981`)
3. `editorial_bone` — `Editorial Bone & Forest Couture` (warm museum paper `#FFF4F1EA` + espresso ink + `#FF1B4332`)
4. `cyber_bento_lime` — `Cyber Midnight Bento & Lime` (obsidian slate `#FF0B0E14` + electric lime `#FFB6FF2B`)
