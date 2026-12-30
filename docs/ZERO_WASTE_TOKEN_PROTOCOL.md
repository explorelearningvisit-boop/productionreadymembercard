# Zero-Waste Token & One-Shot Engineering Protocol

> **Permanent rule for all AI agents** (Gemini Helium / Hydrogen / Flash, Codex, Claude, OpenCode). Keep token burn minimal even on High / Extra-High thinking by hitting the exact line on the first try.

## 1. Never Read Blindly — Query SQLite First (1 command)
Before opening any file >300 lines (especially legacy monoliths `studio_widgets.dart`, `studio_controller.dart`, `ref_51_catalog.dart`):
```bash
python3 tool/ai_repo_db.py --build          # ~1.5s if files changed
python3 tool/ai_harness.py --route "<task>" --memory
python3 tool/ai_repo_db.py --query <symbol_or_key> --impact <file> --asset <name>
```
Read **only** `StartLine..EndLine` slices returned by the index (max ~100 lines per call).

## 2. Batch & One-Shot Plan (Zero Retry Loops)
- Combine independent reads, edits, and shell commands in parallel in a single turn.
- Before editing a shared widget/controller method:
  1. Check `--impact <file>` and grep `test/` for its `ValueKey` or method name.
  2. Never repurpose an existing state flag tested by legacy specs (e.g. keep `simpleCreativeMode` separate from `canvaDockOnly`).
  3. Check widget hit-test z-order / right-rail clearance (`rightPad = 64.0`) and 500ms undo throttles (`clearUndoThrottleForProbe()`) before pushing.
- **One clean local check before push**:
  - `python3 -m py_compile ...` for changed Python files.
  - `dart format <changed>` + `flutter analyze --no-pub <changed>`.
  - Never run full `flutter test` or APK builds on phone CPU (`4-5 hrs`). Offload to free Public GitHub Actions CI.

## 3. Zero-Token CI & Free-Tier Guard
- Docs / index / planning-only commits: ALWAYS append `[skip ci]` (and rely on `paths-ignore` in `.github/workflows/android-build.yml`).
- Never poll CI interactively with LLM turns. Always run:
  ```bash
  bash tool/ci_watch_and_stage.sh <run_id> --stage-only
  ```
- Keep repository **Public** (`$0.00` unlimited Actions minutes) and Codespaces **Shutdown** unless explicitly requested.

## 4. Keep Index & Memory Fresh (<2s)
After structural changes, run `python3 tool/ai_repo_db.py --build` and log only concise facts with `python3 tool/ai_worklog.py` and `python3 tool/ai_harness.py --reinforce-note`.
New UI code ALWAYS goes in `lib/studio_editor/features/<feature>/` (small focused files, ~100–400 lines each) so future agents never pay tokens to read a 28k-line monolith.

## 5. Exact Bug-Signature Checklist (Zero Repeat Failures)
- `BoxConstraints h=-4.0`: clamp derived heights `(h - pad).clamp(0.0, double.infinity)`.
- `Found 0 widgets` / obscured tap on `360dp`: leave `64dp` right clearance for `CanvaRightVerticalRail`, and place `StudioTelemetryHudRibbon` below interactive floating panels.
- `StudioInspectorPanel`: never shrink `maxHeight` below `368/300` while legacy tests expect `'No Fill'` / `'Img FX'` visible without extra scrolling; keep it bottom-docked.
- Embedded Agent `:8766` probes: always clear `_lastUndoAt` throttle and restore user state inside `finally` (never call `ctrl.resetAll()` in live probes!).
- Device install on Xiaomi: copy to `/data/local/tmp`, try `pm install -r -d` first; on `INSTALL_FAILED_USER_RESTRICTED`, keep installed app safe and open staged APK via `termux-open`.
