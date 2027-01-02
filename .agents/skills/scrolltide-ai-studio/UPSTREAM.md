# scrolltide-ai-studio — Upstream Provenance & BAD GYM Notes

- **Skill**: `scrolltide-ai-studio`
- **Source Repository**: https://github.com/scrolltide/ai-studio-skill
- **Source Commit**: `c8c10b236cb6be5ad3bb30e31b51bfe521ad23a8`
- **License**: MIT (skill, house-style, patterns, checks, scripts, library/INDEX.md; proprietary library/*.md excluded per upstream LICENSE)
- **Added From**: YouTube Short https://youtube.com/shorts/thmb_o36bi4
- **Runtime Dependencies**: Node.js (`v26.13.1` installed). Optional web QA `scripts/scrollshot.mjs` requires `playwright` + Chromium. In BAD GYM Flutter Studio use native Flutter scroll/parallax + `:8766/agent/full-screenshot`.

## BAD GYM / AntiGem Usage Note
Translate scroll-driven choreography, layered depth, self-drawing paths (`CustomPainter`), and checkpoint visual QA into native Flutter (`AGENTS.md` forbids React/GSAP/web runtimes inside the Flutter app).
