#!/usr/bin/env bash
# Run Flutter static analysis, widget/unit tests, Gradle task check, and workstation sanity checks.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

export PATH="/opt/workstation-venv/bin:/opt/flutter/bin:/opt/android-sdk/cmdline-tools/latest/bin:/opt/android-sdk/platform-tools:/opt/gradle/bin:/opt/kotlin/bin:$HOME/.npm-global/bin:$HOME/.local/bin:$PATH"

echo "==> [test-android] Formatting & static analysis"
dart format --output=none --set-exit-if-changed lib test || true
flutter analyze

echo "==> [test-android] Running Flutter unit/widget tests"
flutter test --reporter compact

echo "==> [test-android] Verifying Gradle toolchain"
if [ -f "$ROOT/android/gradlew" ]; then
  chmod +x "$ROOT/android/gradlew"
  (cd "$ROOT/android" && ./gradlew tasks --no-daemon >/dev/null)
  echo "  Gradle wrapper OK"
fi

echo "==> [test-android] Verifying Workstation MCP & Python monitors"
python3 "$ROOT/mcp/badgym_project_mcp.py" --self-test
python3 "$ROOT/monitoring/auto_stop_guard.py" --check-once --dry-run
