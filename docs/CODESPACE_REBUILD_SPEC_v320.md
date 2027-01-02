# BAD GYM v320 Rebuild & Cloud Codespace Handoff Spec

> **Handoff Target**: GitHub Codespace `glowing-funicular-6v4j7vvwgxq6fx54p` (branch `grok/purple-neon-member-dashboard`)
> **Boot First**: Read [`AI_BOOT_CHEATSHEET.md`](AI_BOOT_CHEATSHEET.md), [`SKILLS_INTENT_MAP.md`](SKILLS_INTENT_MAP.md), and [`AI_MASTER_OPERATING_SYSTEM.md`](AI_MASTER_OPERATING_SYSTEM.md).
> **Uploaded Images Copied Inside Codespace**: `.workstation/handoff_references/`
> - `media_*_a85aeb17.jpg`, `22165c46.jpg`, `e736736d.jpg`, `57415949.jpg`: Installed `v319` phone screenshots showing exact defects to fix.
> - `media_*_0bd3761f.jpg`, `5ccac319.jpg`, `52212f1a.jpg`, `144a2e99.jpg`: New Reference Quartet (exact visual language, graphs, colors, ticks, mini-sparklines, and layout density to clone into existing horizontal & vertical menus).

---

## 1. Critical Bugs Observed in Installed `v319` Screenshots (Must Fix)

1. **Unselectable / Undeletable Behind-Art Layers on KPI Tiles (`lib/widgets/dashboard_primitives.dart`)**:
   - Behind the shoes (`Attend`), dumbbell (`Workout`), SBI card (`PayKPI`), and torso (`Body`), decorative `shellAsset` / faint wave & circle backdrops cannot be individually selected or deleted in Studio.
   - **Required Fix**:
     - Wrap every KPI behind-art / `shellAsset` / background layer in its own `DebugBoundsTag(label: '$tagId:ShellBg', isGraphic: true)` and register it in `LayoutDebugController` / `LayerExplorerOverlay` + `StudioLayer` picker so tapping or opening Layers lets the owner select, style, hide, or delete any behind-art layer cleanly (defaulting to clean un-cluttered glass when hidden/deleted).
2. **Vertical Rail Too Wide + Needs Auto-Hide Compact Symbol Mode (`lib/screens/member_dashboard_screen.dart`)**:
   - Current `_navigationRail` (`56dp`) steals too much horizontal width from the Workspace.
   - **Required Fix**:
     - Add a **Compact Symbol / Auto-Hide Vertical Rail** mode (`28–36dp` slim icon + tiny 3–5 char micro-label like `Pay / Trd / Ins / Inv`, plus an optional auto-hide thin edge handle that expands on tap and auto-retracts after selection or timeout), giving maximum width to the Workspace!
3. **Excessive Margins, Paddings & Double Borders Across Workspace**:
   - Reduce outer/inner gaps, card paddings, and thick double borders in `_expandedWorkspace` (`member_dashboard_screen.dart`), `AttendancePanel` (`attendance_panel.dart`), `ModuleDashboardView` (`module_dashboard_views.dart`), and `module_intelligence_widgets.dart` so dense multi-card information fits cleanly with crisp hairline rims (`1.0–1.2dp`).
   - *(Note: The floating `CS:OFF | TAG:ON | CI Pass ...` dark pill seen in the phone screenshot is the external `runner_hud_android` Android overlay, not Flutter `lib/` code.)*

---

## 2. Exact Visual Language & Widget Clones from Reference Images 5–8

Clone the exact **Clinical Pearl-Aqua Luminous Glass** palette, typography, rounded pill headers, gradients, sparklines, vertical status bars, and tick icons into our existing Horizontal KPI Menu (`Attendance`, `Workout`, `Payment`, `Body`) & Vertical Rail sub-options — **without** adding a competing navigation bar:

1. **Theme & Menu Preset**:
   - Add `Clinical Pearl Aqua Pro` (`kBuiltinDesignThemes`) + `clinical_pearl_aqua` (`kStudioMenuPresets`): pale ice-mint/lavender frost canvas, crisp white/translucent cards (`1.1dp` aqua-pearl rim), vivid emerald `#10B981`, electric blue `#2563EB`, royal purple `#7C3AED`, coral `#EF4444`.
2. **Body Stats 4-Card Mini Sparkline Strip** (`Body` Overview & Insights):
   - 4 side-by-side compact cards (`Weight 69.5 kg ↓ 2.5 kg` green curve `Good Progress`, `Muscle 57.2 kg ↑ 1.4 kg` purple curve `Improving`, `Body Fat 17.6% ↓ 1.2%` coral curve `Leaner`, `BMI 22.8 Normal` blue curve `Healthy`).
3. **Gym Activity / Workout Trend & Attendance 30-Day Gradient Bar Chart + Status Ticks** (Images 6 & 8 — `Attendance` & `Workout` tabs):
   - Multi-color blue-to-teal-to-green gradient vertical bars (`1..30`, `0m–60m`), `Peak 52m (10 Oct)` blue callout bubble, `Lowest 12m (16 Oct)` red callout bubble, `Avg 28m` dashed line, right-side heat legend (`High 45m+`, `Good 30-45m`, `Normal 15-30m`, `Low <15m`) or circular rainbow `48m Avg / Day (↗ +12% vs Sep)` gauge.
   - **Row of 30 circular status dots (`✓` green Present, `✕` red Absent, `★` gold Holiday, `−` grey Closed)** directly under the bars + Legend (`✓ Present | 📊 Workout Minutes | ✕ Absent | ★ Holiday | − Closed`) + 4 compact summary cards (`Attendance 24/31 77%`, `Avg. Workout 48 min ▲ +12%`, `Total Calories 8,960 kcal ▲ +18%`, `Active Days 22 Days`) + 2 bottom action pills (`View Attendance >`, `View Workout Trend >`).
4. **Attendance 31-Day Vertical Pill Strip** (Images 5 & 7 — `Attendance` Overview/Cal):
   - `77% This Month` ring + `Present 24 / Absent 3 / Late 2 / Off 2` + 31 vertical colored pills (`1..31`).
5. **Payment & Plan + 12-Month Vertical Status Bars** (Images 5, 6, 7 — `Payment` Overview & History):
   - `Paid · On Time / ₹2,800 (01 Sep 2026)` + `Next Due 30 Sep 2026 (25 Days Left)` + `View Receipt` + `Collect Money` green CTA.
   - **12-Month Payment History (`Nov`..`Oct`)**: 12 vertical status pills (`₹600` each) color-coded `On Time` (green), `Late` (amber), `Failed` (red), `Pending` (grey).
6. **Today's Activity + Streak + Member Notes** (`Attendance` / `Workout`):
   - `Check-in 06:10 AM`, `Workout 62 min`, `Check-out 07:42 AM`, `Streak 12 Days (Best: 28 Days)`, `Member Notes`.

---

## 3. Execution & Verification Steps Inside Codespace

1. Consult `.agents/skills/unslop/SKILL.md`, `.agents/skills/awwwards-motionsites/SKILL.md`, `.agents/skills/antialgorithm/SKILL.md`, and `.agents/skills/flutter-ui-performance-engineering/SKILL.md`.
2. Implement all fixes + cloned widgets cleanly across `lib/widgets/` & `lib/screens/member_dashboard_screen.dart` & `lib/studio_editor/`.
3. Bump version to `1.0.5+320` (`320 BADGYM` / `v320`) in `pubspec.yaml` and `lib/app_edition.dart` + update `test/vision_and_self_evolution_test.dart` (`320 BADGYM` / `v320`).
4. Run `dart format --output=none --set-exit-if-changed lib test && flutter analyze && flutter test`.
5. Commit & push to `grok/purple-neon-member-dashboard` (triggers `android-build.yml` APK build automatically), or also run `bash scripts/build-apk.sh --flavor studio --mode release`.
6. Update `docs/CLOUD_MOBILE_HANDOFF.json` with `--source codespace` and **stop the Codespace** (`auto_stop_guard.py` / `gh codespace stop`) when finished to preserve quota!
