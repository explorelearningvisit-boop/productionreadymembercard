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
