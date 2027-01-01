# BAD GYM (`316 BADGYM`) — Real Human-Tap UI/UX & Tool Defect Ledger

Every defect below was observed directly on live device (`21091116I`, `1080x2400 @ 440dpi`) via real `adb shell input tap` / `swipe` interactions and screenshot visual inspection (`human_test/00..51`):

| ID | Area | Severity | Visual Evidence | Status |
|---|---|---|---|---|
| `DEF-01` | Dark/Cosmic Glass Theme contrast on `Pay+Promo` | P0 | `human_test/00_initial_screen.png` | Fixed in v317 (Squad-1) |
| `DEF-02` | Store floating `View plan` CTA overlaps `Current picks` | P1 | `human_test/03_tap_260_shades.png` | Fixed in v317 (Squad-1) |
| `DEF-03` | `Properties` sheet height jumps `187px` under finger (`y=1179 -> 1366`) & clipped `Paste Style` / `4 KPI Offers` | P1 | `human_test/32`, `45` | Fixed in v317 (Squad-2) |
| `DEF-04` | `Drag Bar` (`W:Aut`) & Telemetry HUD (`35×5c`) right clipping | P1 | `human_test/23`, `24` | Fixed in v317 (Squad-2) |
| `DEF-05` | `Edit Theme` (`Glass Fro...`, `Tune FX`) & `260 Shades` (`Int`, `Strawb`) label clipping | P2 | `human_test/14`, `20` | Fixed in v317 (Squad-2) |
| `DEF-06` | `Layers 5` bottom card collides behind `AI · 0 / FIT / Watch` Omnibar | P0 | `human_test/34_tap_layers5_tree.png` | Fixed in v317 (Squad-3) |
| `DEF-07` | `AI MANAGER` HUD covers `Ashwani Kumar Singh` & `Gold Plan` and `Close` toggles instead of dismissing | P1 | `human_test/40`, `43` | Fixed in v317 (Squad-3) |
| `DEF-08` | Omnibar/Orchestrator default still shows exhausted `opencode/muse-ember-1.1-free` instead of Gemini/Nemotron | P1 | `human_test/35_tap_ai_omnibar.png` | Fixed in v317 (Squad-3) |
| `DEF-09` | `Apps & AI Swarm` `Live Vision Cast · 0-T...` title truncation | P2 | `human_test/31_rail_apps.png` | Fixed in v317 (Squad-4) |
| `DEF-10` | `Layers` drawer `Curves` filter chip right-edge clipping | P2 | `human_test/42_dragbar_layers.png` | Fixed in v317 (Squad-2) |

---

## v318 follow-up wave (pending CI)

Completion of the interrupted AGY/Gemini 4 Hydrogen manager work (quota exhausted 2027-01-01 22:10 IST) by a 4-agent follow-up wave. No new human-tap screenshots captured yet; CI and live-device verification are pending.

- Missing `StudioAiCopilotEngine.inAppAgentOnline` getter added, and `probeTermuxBridge` keeps Termux `:8765` distinct from the Studio loopback `:8766/health` fallback (only reports in-app agent online when `:8766` responds).
- Drawer/panel mutual exclusivity: opening a Canva rail tab or resize popover closes sibling panels, and `LayerExplorerOverlay` hides while sibling panels are open.
- Pay+Promo / PayKPI dark-theme contrast: PayKPI due/paid text `A50E2E`/`0A6B38`, Pay+Promo banner first gradient stop `E01E37`, non-white label colors `A50E2E`/`0A6B38`, and luminance-based white-text/light-plate rules for dark built-in theme styles.
- Store compact threshold set to `uiAuraPearlMode ? 245 : 330`; SpatialOverlapAuditor exempts `Workspace`/`Store` container-art pairs.
- AgentLiveRuntime panel-toggle action aliases added; version bumped to `1.0.5+318` (`318 BADGYM` / `v318`).
- Status: working-tree edits plus a small focused `inAppAgentOnline` default/reset test; full test suite via CI and device pass pending.

## Live QA session 2027-01-01 (318 BADGYM, viewport 393x825)

| ID | Area | Evidence | Status |
|---|---|---|---|
| LQ-01 | `Pay+Promo:OfferVal` white ink on bright yellow offer pill → rendered contrast 2.67:1 (<3.0) | `/agent/pixel-audit` failures 1/35 | FIXED live via dp-edit `textColor=0xFF10151C` (failures 0/35) + code commit `b27e356` (OfferVal removed from white-force loops in `studio_controller.dart`) |
| LQ-02 | Theme-level occlusions 14 (Training Floor Graphite) / 15 (Neon Iron) | `live_exhaustive_studio_tester.py` themeResults | OPEN |
| LQ-03 | Training Floor Graphite overlaps 2 | same | OPEN |
| LQ-04 | `Pearl Mint` theme not applied (theme not found) | same | OPEN — check theme name in test vs `kAllBuiltinDesignThemes` |
| LQ-05 | `Store:Week:protein-yogurt-shake` / `Store:WeekArt` OFFSCREEN_X (horizontal scroll list) | crawlers layout | INFO (expected) |

Tool map: `docs/studio_audit/STUDIO_TOOL_MAP_LIVE_2027-01-01.md`
