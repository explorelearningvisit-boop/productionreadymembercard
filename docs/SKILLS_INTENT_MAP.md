# BAD GYM & AntiGem — Master Skills & Intent Map (`FIRST READ`)

> **MANDATORY FIRST-READ RULE FOR ALL AI AGENTS** (OpenCode, OpenRouter, Codex, Claude Code, Gemini CLI, AntiGem, Cursor, Copilot, and any GitHub repo scanner):
> **BEFORE planning, making creative/UI/architecture decisions, or writing code:**
> 1. **Scan this file first** to match the user's command and task intent to the exact skills below.
> 2. **Open and read** the matching `.agents/skills/<skill>/SKILL.md` (or `~/.agents/skills/<skill>/SKILL.md`) BEFORE choosing a design, layout, visual style, motion, 3D/parallax pipeline, or explainer.
> 3. **Keep those skills active in mind throughout execution** — re-consult their rules, checklists, and scripts repeatedly as needed until verification passes with top-tier craft.
> 4. **Flutter Boundary (`AGENTS.md`)**: In the BAD GYM Flutter app (`pubspec.yaml`), translate all web/3D/motion guidance into **native Flutter** (`CustomPainter`, shaders, `AnimationController`, `ExtraImageLayer`). Never add React, Next.js, Tailwind, Vite, GSAP, or Three.js runtimes into `pubspec.yaml`.

---

## 1. Intent-to-Skill Routing Matrix (What Task Triggers Which Skill)

| User / Task Intent | Read These Skills FIRST (`SKILL.md`) | Scripts / Tools to Run | Key Goal & Output Standard |
|---|---|---|---|
| **Open-ended creative choice**: naming, slogans, new theme direction, campaign poster, layout idea, avoiding generic AI look ("too boring/generic") | [`antialgorithm`](../.agents/skills/antialgorithm/SKILL.md) | `python3 .agents/skills/antialgorithm/scripts/seed.py visual\|text\|idea`, `moves.py`, `rough.py`, `check.py` | Break default AI clichés using non-repeating seeds and intentional contrast while obeying `DESIGN.md` |
| **Any UI audit, polish, redesign, spacing/color/typography fix, or "make it clean/designed"** | [`unslop`](../.agents/skills/unslop/SKILL.md) + [`awwwards-motionsites`](../.agents/skills/awwwards-motionsites/SKILL.md) | 9-pass audit + `GET /agent/full-screenshot?clean=1` + `GET /agent/pixel-audit` | Editorial hierarchy, liquid-glass hairline rims (`1.2–1.4dp`), contrast `>= 4.5:1`, zero overlap |
| **Scroll-driven storytelling, layered parallax scenes, self-drawing paths, scroll choreography** | [`scrolltide-ai-studio`](../.agents/skills/scrolltide-ai-studio/SKILL.md) + [`nano-banana-parallax`](../.agents/skills/nano-banana-parallax/SKILL.md) | Native Flutter scroll/parallax + `:8766` capture (web fallback: `puppeteer-core` + `chromium-browser`) | Depth-tiered motion (near fast, far slow), single unforgettable scroll moment, checkpoint QA |
| **Transparent 2.5D/3D product cutouts, multi-plane background/midground/foreground art, 1K–8K asset gen** | [`nano-banana-parallax`](../.agents/skills/nano-banana-parallax/SKILL.md) + [`research-visuals`](../.agents/skills/research-visuals/SKILL.md) | `python3 .agents/skills/research-visuals/scripts/nb3.py generate\|transparent\|svg\|restyle\|upscale` | True alpha PNG layers (`nb3.py`), crisp silhouettes, verified over light & dark surfaces |
| **2.5D rotatable pixel-art / isometric badges, trophies, vehicles, props, VFX strips** | [`sprite-stacking`](../.agents/skills/sprite-stacking/SKILL.md) | `python3 .agents/skills/sprite-stacking/scripts/views_to_slices.py`, `articulate.py`, `vfx.py` | 4-view orthographic sheet -> carved slice strip (`slices.png`) rendered in Flutter Canvas / `ply2d` |
| **Explain how something works, interactive 3D cutaway, algorithm/data-flow visualizer, PR visual map** | [`visualize`](../.agents/skills/visualize/SKILL.md) | `node ~/.agents/skills/visualize/scripts/inspect-lesson.mjs` / `esbuild` + `three` + `katex` | Interactive step-through offline model with live controls, zero boilerplate |
| **Flutter springs, drag-to-dismiss, Hero/route transitions, interactive sheets, reduced-motion** | [`flutter-motion-engineering`](../.agents/skills/flutter-motion-engineering/SKILL.md) + [`animmaster-lib`](../.agents/skills/animmaster-lib/SKILL.md) + [`skiper-ui`](../.agents/skills/skiper-ui/SKILL.md) + [`vengeance-ui`](../.agents/skills/vengeance-ui/SKILL.md) | Translate motion patterns directly to Flutter `SpringSimulation` & `AnimationController` | Responsive, interruptible Apple-quality physics; respect `MediaQuery.disableAnimationsOf` |
| **Dropped frames, list/scroll jank, CustomPainter/blur/clip optimization, 90/120Hz tuning** | [`flutter-ui-performance-engineering`](../.agents/skills/flutter-ui-performance-engineering/SKILL.md) | Profile raster/build work; minimize `saveLayer`/backdrop blurs | Locked 60/90/120fps on Xiaomi/Android mobile GPUs |
| **Vertical 3D story Shorts, green-screen captions (`#00FF00`), Minecraft Shorts/stories** | [`cartoon-3d-short`](../.agents/skills/cartoon-3d-short/SKILL.md), [`captions`](../.agents/skills/captions/SKILL.md), [`minecraft-shorts`](../.agents/skills/minecraft-shorts/SKILL.md), [`minecraft-story`](../.agents/skills/minecraft-story/SKILL.md) | `ffmpeg`, `three`, `zod`, Python check scripts in skill folders | Shorts safe zones (top 8%, right 16%, bottom 25%, left 4%), word-synced captions, `music +3dB / SFX -6dB` |

---

## 2. Complete Installed Skills Catalog (17 Skills)

All 17 skills are tracked in `.agents/skills/` (GitHub repo) and installed globally in `/data/user/0/ai.antigem/files/home/.agents/skills/` with standalone dependencies ready on mobile:

1. **`antialgorithm`** — `.agents/skills/antialgorithm/SKILL.md` (MIT)
2. **`awwwards-motionsites`** — `.agents/skills/awwwards-motionsites/SKILL.md` (MIT)
3. **`unslop`** — `.agents/skills/unslop/SKILL.md` (CC BY 4.0)
4. **`nano-banana-parallax`** — `.agents/skills/nano-banana-parallax/SKILL.md` (Apache-2.0)
5. **`research-visuals`** — `.agents/skills/research-visuals/SKILL.md` (Apache-2.0)
6. **`scrolltide-ai-studio`** — `.agents/skills/scrolltide-ai-studio/SKILL.md` (MIT skill/patterns/checks)
7. **`sprite-stacking`** — `.agents/skills/sprite-stacking/SKILL.md` (MIT, `danielwh2/ply2d`)
8. **`visualize`** — `.agents/skills/visualize/SKILL.md` (MIT, `Aaryan1524/Visualize`)
9. **`flutter-motion-engineering`** — `.agents/skills/flutter-motion-engineering/SKILL.md`
10. **`flutter-ui-performance-engineering`** — `.agents/skills/flutter-ui-performance-engineering/SKILL.md`
11. **`animmaster-lib`** — `.agents/skills/animmaster-lib/SKILL.md`
12. **`skiper-ui`** — `.agents/skills/skiper-ui/SKILL.md`
13. **`vengeance-ui`** — `.agents/skills/vengeance-ui/SKILL.md`
14. **`cartoon-3d-short`** — `.agents/skills/cartoon-3d-short/SKILL.md` (MIT)
15. **`captions`** — `.agents/skills/captions/SKILL.md` (MIT)
16. **`minecraft-shorts`** — `.agents/skills/minecraft-shorts/SKILL.md` (MIT)
17. **`minecraft-story`** — `.agents/skills/minecraft-story/SKILL.md` (MIT)

---

## 3. Verified Mobile (Termux ARM64) Dependencies

Installed and verified on phone (2027-01-02):
- **Python 3 + Termux Native**: `python-numpy 2.6.0`, `Pillow 13.0.0`, `cairosvg 2.9.1`, `libvips 8.19.0`, `libcairo 1.18.6`, `librsvg 2.63.4`, `ffmpeg`, `chromium-browser 159.0.8154.112`.
- **Node.js `v26.13.1` inside `~/.agents/skills/`** (isolated from Flutter `pubspec.yaml`):
  - `~/.agents/skills/visualize`: `esbuild 0.28.2`, `katex`, `three`, `typescript`, `puppeteer-core` (`--omit=dev`; `onnxruntime-node` skipped on Android).
  - `~/.agents/skills/nano-banana-parallax/scripts`: `@google/genai`, `sharp 0.35.6` (via `@img/sharp-wasm32`), `playwright`.
  - `~/.agents/skills/scrolltide-ai-studio`: `puppeteer-core` (prefer `puppeteer-core` + `/data/user/0/ai.antigem/files/usr/bin/chromium-browser` on Termux since `playwright` rejects `os=android`).
  - `~/.agents/skills/sprite-stacking`: `ply2d`.
  - `~/.agents/skills/cartoon-3d-short`: `three` (`r188`), `zod`.

---

## 4. Agent Decision Checklist (Repeat Whenever Needed)

Before taking any non-trivial action:
1. Run `python3 tool/ai_context_sync.py` & `python3 tool/ai_harness.py --route "<task>" --memory`.
2. Check **Section 1** above and read all matching `SKILL.md` files.
3. Combine multiple skills when needed (example: `antialgorithm` seed -> `research-visuals`/`nb3.py` or `sprite-stacking` asset -> `nano-banana-parallax` depth -> `awwwards-motionsites` + `unslop` visual audit -> `flutter-motion-engineering` + `flutter-ui-performance-engineering` for 120Hz Flutter quality).
4. Re-check the loaded skills after editing to verify zero regressions and maximum craft.
