# BAD GYM · LIVE STUDIO TOOL MAP (b318, 2027-01-01)

Source: live app agent `127.0.0.1:8766` (app `318 BADGYM`, viewport 393x825) + repo code.
Everything here is a *mapping* used for real-time testing/fixing: when a problem is
reported, pick the matching tool below and call it (e.g. `POST /agent/ui-action`).

## 1. Live agent HTTP API (45 routes, `/agent/*`)
`command, control/start, control/stop, crawlers, crawlers/run, curiosity/answer,
curiosity/debate, cursor-event, cursor-focus, cursor-snapshot, cursors/clear,
diagnostics, dp-edit, ecosystem/full, ecosystem/l1, ecosystem/mode, element-lease,
element-leases, extract-subjects, full-screenshot, health, inspect, inspect-at,
manager-state, memory/forget, memory/record, orchestrator, orchestrator/cancel,
orchestrator/export, orchestrator/restore, orchestrator/run, pixel-audit,
reference/approve, reference/attach, reference/reconstruct, reference/remove,
screencast/scan, screencast/status, screenshot, self-test-all, spatial, spatial-map,
ui-action, ui-schema, ui-schema/reset`

Read-only examples: `GET /agent/spatial-map`, `POST /agent/pixel-audit`,
`POST /agent/self-test-all`, `GET /agent/inspect-at?id=<elementId>`.

## 2. `/agent/ui-action` ops (38) — `{"op":"<name>", ...}`
`enable_studio, disable_studio, select, rail_tab, open_pinterest, open_ai,
toggle_position, toggle_properties, toggle_layers, toggle_features, toggle_ref_kits,
toggle_motion, toggle_pro_tools, toggle_pages, toggle_code, toggle_menus,
toggle_quick_themes, toggle_resize, toggle_layers5, zoom, preview_width, toggle_peek,
toggle_top_min, toggle_hide_toolbar, toggle_focused_tray, set_grid, drag_panel,
resize_panel, drag_toolbar, reset_panels, set_inspect_mode, apply_theme, set_auto_retract,
set_safe_fit, clear_leases, undo, redo, reset_all`
- `rail_tab {index:0..7}` (negative index closes the rail)
- `apply_theme {name:"<theme name>"}` (79 built-in themes, names in
  `lib/studio_editor/studio_models.dart` `kAllBuiltinDesignThemes`)
- `zoom {scale:...}`, `preview_width {width: 0|320|360|390}`

## 3. Studio right rail (8 tabs, index 0..7)
`0 Design · 1 Elements · 2 Type · 3 Uploads · 4 Canvas · 5 Stack · 6 Animate · 7 Apps`
(`lib/studio_editor/features/canva_shell/canva_right_rail.dart`)

## 4. Panels / drawers (mutually exclusive since v318)
properties, position, layers, layers5 (Layer Explorer), pinterest, ai, shapes,
refKits (51 boards), themes, motion, proTools, pages, code, menus, quickThemes,
resize, features, team.

## 5. `/agent/dp-edit` (per-element live edit, id + fields)
`id, bgColor(bg), textColor(tc), borderColor(bc), borderWidth, radiusDelta,
fontSizeDelta, fontFamily, paddingDelta, opacity, scale, text, bgImageBase64,'
imageBase64, clearBgImage` — used for instant fixes without a rebuild.

## 6. Crawler bots (5): layout, asset, style, tools, subject — `/agent/crawlers/run`
## 7. Self-test probes (7): studio_enable, canva_rail_tabs_0_7,
passframe_recolor_and_dp_edit, text_fx_and_undo_redo, pinterest_ai_and_split_compare,
shape_spawn_and_align, canvas_zoom_and_restore — `/agent/self-test-all`
## 8. Pixel audit: 35 text elements checked (`GET /agent/pixel-audit`)
## 9. Live element registry: ~128 elements (`/agent/spatial-map`, `elements`)
## 10. Built-in design themes: 79 (`kAllBuiltinDesignThemes`)
## 11. Python dev tools in `tool/`: 72 files (live_exhaustive_studio_tester.py,
full_studio_swarm_runner.py, live_reference_director.py, chatgpt_boss.py, ...)

## Problem list — live QA session 2027-01-01 (b318)
| # | Problem | Tool/evidence | Status |
|---|---|---|---|
| 1 | `Pay+Promo:OfferVal` white text on yellow pill — pixel contrast 2.67:1 (<3.0) | `/agent/pixel-audit` | FIXED live via dp-edit textColor 0xFF10151C (failures 1→0); code fix in `studio_controller.dart` (OfferVal removed from white-force loops) commit b27e356 |
| 2 | Theme occlusion 14/15 (Training Floor Graphite, Neon Iron) | `live_exhaustive_studio_tester.py` themeResults | OPEN — theme-applied state overlaps StudioTopBar; verify after rebuild |
| 3 | Training Floor Graphite overlaps 2 | same | OPEN |
| 4 | Pearl Mint theme not found during theme test | same | OPEN — test uses a name not in kAllBuiltinDesignThemes or theme not applicable |
| 5 | Store:Week:protein-yogurt-shake + Store:WeekArt OFFSCREEN_X | crawler layout findings | INFO — inside horizontal scroll list (expected) |
| 6 | Live pixel audit 0/0/0 after cleanup (disabled studio) | `/agent/pixel-audit` | PASS |
