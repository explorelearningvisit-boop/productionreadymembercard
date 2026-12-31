#!/usr/bin/env bash
# Smart Incremental Test Selector for BAD GYM.
# Avoids re-running slow unrelated suites locally or on CI `[smart-test]` runs
# by inspecting modified files and running ONLY impacted test files + lint.
set -euo pipefail

DRY_RUN=0
if [ "${1:-}" = "--dry-run" ]; then
  DRY_RUN=1
fi

CHANGED="$(git status --porcelain | awk '{print $NF}'; git diff --name-only HEAD~1 HEAD 2>/dev/null || true)"
CHANGED="$(echo "$CHANGED" | sort -u | grep -v '^$' || true)"

DART_TESTS=()
add_test() {
  local f="$1"
  if [ -f "$f" ]; then
    for existing in "${DART_TESTS[@]:-}"; do
      if [ "$existing" = "$f" ]; then return 0; fi
    done
    DART_TESTS+=("$f")
  fi
}

while IFS= read -r path; do
  case "$path" in
    test/*.dart)
      add_test "$path"
      ;;
    lib/studio_editor/features/multi_cursor_stage/*)
      add_test "test/multi_cursor_stage_test.dart"
      ;;
    lib/studio_editor/features/vision_screencast/*|lib/studio_editor/features/runtime_ui_schema/*|lib/studio_editor/features/orchestrator/*)
      add_test "test/vision_and_self_evolution_test.dart"
      add_test "test/ecosystem_orchestrator_test.dart"
      ;;
    lib/studio_editor/canva_studio_bar.dart|lib/studio_editor/features/canva_shell/*|lib/studio_editor/features/ai_stitch/*)
      add_test "test/canva_studio_bar_test.dart"
      add_test "test/multi_cursor_stage_test.dart"
      ;;
    lib/studio_editor/*|lib/app_edition.dart)
      add_test "test/layout_debug_inspector_test.dart"
      add_test "test/canva_studio_bar_test.dart"
      ;;
    lib/*)
      add_test "test/widget_test.dart"
      ;;
  esac
done <<< "$CHANGED"

if [ "${#DART_TESTS[@]}" -eq 0 ]; then
  add_test "test/multi_cursor_stage_test.dart"
  add_test "test/vision_and_self_evolution_test.dart"
fi

echo "Selected Dart tests (${#DART_TESTS[@]}): ${DART_TESTS[*]}"
if [ "$DRY_RUN" = "1" ]; then
  exit 0
fi

python3 -m unittest discover -s tool -p "test_*.py" -v
flutter analyze --no-pub lib "${DART_TESTS[@]}"
flutter test "${DART_TESTS[@]}"
