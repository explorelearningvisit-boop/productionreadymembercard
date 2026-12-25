# BAD GYM Pro Studio Ultra — Deep Architecture & Implementation Plan

> Date: 2026-12-26 · Target Branches: `grok/purple-neon-member-dashboard` (Owner Studio) & `user-member-app` (Lightweight End-User)

---

## 1. Universal Tap-Everywhere Layer & Widget Selection

| Layer Group | Widget IDs / Registration | Interactive Editing Capabilities |
|---|---|---|
| Top Action Pills | `CheckIn`, `CheckIn:Title`, `CheckIn:Time`, `CheckIn:Sponsor`, `CheckIn:Icon`, `CheckIn:Art`, `Freeze`, `Freeze:Title`, `Freeze:Sub`, `Freeze:Date`, `Freeze:Days`, `Freeze:Icon`, `Freeze:Art` | Dynamic font family (`17` fonts), weight, tracking, glow, underline, UPPER, FG/BG assets, 4-edge clip |
| Identity & Progress | `PassFrame`, `Portrait`, `Portrait:Plate`, `Portrait:Art`, `Info`, `Info:Name`, `Info:Badge`, `Info:Age`, `Info:Gender`, `PlanPill`, `StatusPill`, `BellBadge`, `Progress`, `Progress:Bar`, `Progress:Days`, `Progress:Left`, `Progress:Pct` | Per-layer drag, resize (`W/H`), opacity, multi-stop gradients, frosted backdrop |
| Pay + Creatine Row | `Pay+Promo`, `Pay+Promo:Wallet`, `Pay+Promo:Label`, `Pay+Promo:Val`, `Pay+Promo:Sub`, `PromoGfx` | Directional 4-edge clip (`T/R/B/L`) so product cutouts pop out top/sides while clipping flush on bottom |
| KPI Quartet | `KPIStats`, `Attend`, `Workout`, `PayKPI`, `Body` + `:Label`, `:Val`, `:Trend`, `:Art`, `:Offer`, `:Wave` | Group multi-apply across all 4 cards/values/art simultaneously |
| Navigation & Rail | `Rail`, `Rail:<Item>` | Frosted `BackdropFilter` translucency, custom colors, active pill gradient |
| Workspace Analytics & Store | `Workspace`, `att*/wor*/pay*/bod*:stat-*`, `*:chart-*`, `*:trend-*`, `*:filter-range`, `*:history-*`, `*:goal-*`, `*:feature-*`, `*:note-*`, `Store:SearchBar`, `Store:Cat:*`, `Store:HeroBanner`, `Store:HeroImg`, `Store:Week:*`, `Store:Pick:*`, `Store:ViewPlan` | Every workspace tile, chart, period filter, and Nutrition storefront card/graphic selectable on tap |
| Vector / Behind Canvas | `CanvasBG`, `Shape:<kind><n>` (`zLayer = -1, 0, +1`) | Interactive behind-canvas selection in Edit Mode + 1-tap `+Wave`, `+Ribbon`, `+S-Curve`, `+Stripe`, `Draw Pen Curve` |

---

## 2. Task-Specific Studio Toolbar Matrix

1. **Top Telemetry HUD (`StudioTelemetryHudRibbon`)**:
   - Real-time `W×H dp`, `X/Y`, scale, `sp`, hex tint, parent jump (`↑Parent`), global `Clip:IN / Ovfl:ON`, plus **4-Edge `T / R / B / L`** toggles.
2. **Properties Inspector — Frequent Quick Bar**:
   - Always-accessible `Layers(N)`, `Clip ✓ / FreeOvfl`, **`T / R / B / L` directional clip pills**, `+Box`, `W-/W+/H-/H+`, `Img+`.
3. **Tab 0 — Move / Size / Align / Shapes**:
   - Figma alignment (`←L`, `↔C`, `R→`, `↑T`, `↕M`, `B↓`), `CanvasBG` backdrop curve sliders (`Curve H`, `Swing`), Pen Bezier curve point editor, `Behind / Mid / Front` stack ordering, Multi-shadow list.
4. **Tab 1 — Text Studio Pro**:
   - 17 bundled fonts (`PlusJakartaSans`, `Poppins`, `Montserrat`, `Outfit`, `Sora`, `BebasNeue`, `Oswald`, `SpaceGrotesk`, `Rubik`, `PlayfairDisplay`, `DMSans`, etc.), live inline rename/text override synced to `textTargetFor`, `Font Δ`, `Track Δ`, `Weight (Reg/Semi/Bold/Black)`, `UPPER`, `Glow`, `Underline`, `Txt Clr`, `Txt BG` pill.
5. **Tab 2 — Box / Glass / Shadow Studio**:
   - Surface presets (`Glass`, `Clay`, `Neon`, `Berry`, `Ruby`, `Gold`, `Emerald`), multi-stop `Linear / Radial / Sweep` gradient angle, border widths per-edge (`T/R/B/L`), per-corner radii (`TL/TR/BR/BL`), **`ShdwBlur` / `Shdw X` / `Shdw Y` / `Box Op`**, blur, shadow color, `Underline`, `Behind / Front` z-layer.
6. **Tab 3 — Icon & Clipart Vector Studio**:
   - Category-filtered vector icon/clipart library (`All`, `Fitness`, `Store`, `Status`, `UI`), `Default / Show / Remove` toggles, quick vector icon tint swatches, icon size slider (`Font Δ`).
7. **Tab 4 — Image, Animation, Transition, Hover & 3D Studio**:
   - Multi-layer slot stack, Crop (`T/R/B/L`), Feather fade, Tint, Flip H/V, PhotoLab cutout, Entrance animations (`Pulse`, `Float`, `Shimmer`, `Glow`, `PopScale`, `Swing`, `Fade`), **Transition Easing (`Ease`, `Linear`, `Bouncy`, `Snappy`, `Elastic`)**, **Delay (ms)**, **Hover Lift (dp)**, **Press Scale (%)**, **3D Tilt X/Y**, and **2D Rotation**.

---

## 3. Cloud Codespaces (2-Core Lifetime) & Zero-Token Watcher Workflow

- **Codespace Hardware Policy**: `.devcontainer/devcontainer.json` locks `cpus: 2, memory: 8gb, storage: 32gb` (`~60 hrs/month` free budget). Never leave an idle `Active` Codespace running; stop immediately after each burst (`bash scripts/codespace-fast-apk.sh --edition both --auto-stop`).
- **Pre-installed Cloud Tooling (`scripts/install-ai-tools.sh`)**: Flutter `3.50.1`, Android SDK + `adb`, AntiGem (`antigem`), `@google/antigravity-cli` (`agy`), `@google/gemini-cli`, `@openai/codex`, `opencode-ai`, `@anthropic-ai/claude-code`, `uv`, `Pillow`, `pnpm`, `gh`, `tailscale`.
- **Auth Prerequisite**: User runs `gh auth refresh -h github.com -s codespace` once (and signs into Antigravity/Tailscale or stores `TS_AUTH_KEY` in Codespace Secrets) before autonomous cloud Codespace start/stop runs.
- **Phone Live Companion (`BAD GYM Runner HUD`)**: Standalone `43 KB` `SYSTEM_ALERT_WINDOW` Android overlay (`com.badgym.runner_hud`, `latest-hud`) displaying live GitHub Runner state with zero Termux commands or AI tokens.
