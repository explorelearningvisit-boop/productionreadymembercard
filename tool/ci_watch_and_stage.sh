#!/usr/bin/env bash
# Zero-token Termux CI watcher + automatic SHA-256 verified APK stager.
# Polls GitHub Actions quietly with zero AI agent turns until completion, then
# prints a compact summary and exits once so the waiting AI agent wakes up.
#
# Usage:
#   bash tool/ci_watch_and_stage.sh <run_id> [--poll-seconds 25] [--max-wait-seconds 1800] [--stage-only] [--edition studio|user] [--live]
set -euo pipefail

if [ $# -lt 1 ]; then
  echo "Usage: bash tool/ci_watch_and_stage.sh <run_id> [--poll-seconds 25] [--max-wait-seconds 1800] [--stage-only] [--edition studio|user] [--live]" >&2
  exit 2
fi

RUN_ID="$1"
shift

POLL_SECONDS=25
MAX_WAIT_SECONDS=1800
STAGE_FLAG=""
EDITION="studio"
LIVE_UI=0

while [ $# -gt 0 ]; do
  case "$1" in
    --poll-seconds)
      POLL_SECONDS="${2:?missing value for --poll-seconds}"
      shift 2
      ;;
    --max-wait-seconds)
      MAX_WAIT_SECONDS="${2:?missing value for --max-wait-seconds}"
      shift 2
      ;;
    --stage-only)
      STAGE_FLAG="--stage-only"
      shift
      ;;
    --edition)
      EDITION="${2:?missing value for --edition}"
      shift 2
      ;;
    --live)
      LIVE_UI=1
      shift
      ;;
    *)
      echo "Unknown flag: $1" >&2
      exit 2
      ;;
  esac
done

if [ "$LIVE_UI" -eq 1 ]; then
  exec python3 tool/live_ci_monitor.py "$RUN_ID" --edition "$EDITION" --stage
fi

START_TS="$(date +%s)"
STATUS=""
CONCLUSION=""
HEAD_SHA=""

while true; do
  META_JSON="$(gh run view "$RUN_ID" --json status,conclusion,headSha 2>/dev/null || true)"
  if [ -n "$META_JSON" ]; then
    PARSED="$(python3 -c '
import json, sys
d = json.loads(sys.argv[1])
print(d.get("status", ""), d.get("conclusion", "") or "", d.get("headSha", "")[:7])
' "$META_JSON" 2>/dev/null || true)"
    STATUS="$(echo "$PARSED" | awk '{print $1}')"
    CONCLUSION="$(echo "$PARSED" | awk '{print $2}')"
    HEAD_SHA="$(echo "$PARSED" | awk '{print $3}')"
  fi

  if [ "$STATUS" = "completed" ]; then
    break
  fi

  NOW_TS="$(date +%s)"
  ELAPSED=$((NOW_TS - START_TS))
  if [ "$ELAPSED" -ge "$MAX_WAIT_SECONDS" ]; then
    echo "[ci-watch] Timed out after ${ELAPSED}s waiting for run $RUN_ID (last status=$STATUS)" >&2
    exit 124
  fi
  sleep "$POLL_SECONDS"
done

echo "[ci-watch] Run $RUN_ID completed: status=$STATUS conclusion=$CONCLUSION commit=$HEAD_SHA"

if [ "$CONCLUSION" != "success" ]; then
  echo "[ci-watch] Failure tail:"
  gh run view "$RUN_ID" --log-failed | tail -n 80 || true
  if [ -f "tool/ai_notify.sh" ]; then
    bash tool/ai_notify.sh --type warning --fallback-termux \
      --title "BAD GYM CI Failed ($HEAD_SHA)" \
      --body "Run $RUN_ID failed ($CONCLUSION)" || true
  fi
  if [ -f "tool/ai_worklog.py" ]; then
    python3 tool/ai_worklog.py --actor "TermuxWatcher" --model "none (pure script)" \
      --kind "CI" --summary "CI run $RUN_ID ($HEAD_SHA) failed: $CONCLUSION" \
      --command "bash tool/ci_watch_and_stage.sh $RUN_ID" \
      --result "conclusion=$CONCLUSION" --device "not installed" || true
  fi
  exit 1
fi

LOG_SUMMARY="$(gh run view "$RUN_ID" --log | grep -E "tests? passed|All tests passed|No issues found|Built build/app/outputs" | tail -n 10 || true)"
echo "[ci-watch] CI summary lines:"
echo "$LOG_SUMMARY"

bash tool/clean_install_apk.sh --clean-only

TMP_ROOT="${TMPDIR:-/tmp}"
DL_DIR="$(mktemp -d "$TMP_ROOT/badgym-ci-${RUN_ID}.XXXXXX")"
trap 'rm -rf "$DL_DIR"' EXIT

RELEASE_TAG="latest-qa"
DL_PATTERNS=(-p "app-release.apk" -p "app-release.apk.sha256" -p "bad-gym-member-card-arm64-release.apk*")
if [ "$EDITION" = "user" ]; then
  RELEASE_TAG="latest-user"
  DL_PATTERNS=(-p "app-release.apk" -p "app-release.apk.sha256" -p "bad-gym-user-member-arm64-release.apk*")
fi
gh release download "$RELEASE_TAG" "${DL_PATTERNS[@]}" -D "$DL_DIR"
APK="$(find "$DL_DIR" -maxdepth 1 -name '*.apk' | head -n 1)"
SHA_FILE="$(find "$DL_DIR" -maxdepth 1 -name '*.sha256' | head -n 1)"

if [ -z "$APK" ] || [ -z "$SHA_FILE" ]; then
  echo "[ci-watch] Missing APK or SHA256 asset in $RELEASE_TAG release" >&2
  exit 1
fi

ACTUAL_SHA="$(sha256sum "$APK" | awk '{print $1}')"
EXPECTED_SHA="$(awk '{print $1}' "$SHA_FILE")"
echo "[ci-watch] ACTUAL_SHA=$ACTUAL_SHA"
echo "[ci-watch] EXPECTED_SHA=$EXPECTED_SHA"
if [ "$ACTUAL_SHA" != "$EXPECTED_SHA" ]; then
  echo "[ci-watch] SHA-256 mismatch!" >&2
  exit 1
fi

USER_FLAG=""
STAGED_APK_NAME="bad-gym-latest.apk"
if [ "$EDITION" = "user" ]; then
  USER_FLAG="--user"
  STAGED_APK_NAME="bad-gym-user-latest.apk"
fi

INSTALL_EXIT=0
if [ -n "$STAGE_FLAG" ] && [ -n "$USER_FLAG" ]; then
  bash tool/clean_install_apk.sh "$USER_FLAG" "$STAGE_FLAG" "$APK" || INSTALL_EXIT=$?
elif [ -n "$STAGE_FLAG" ]; then
  bash tool/clean_install_apk.sh "$STAGE_FLAG" "$APK" || INSTALL_EXIT=$?
elif [ -n "$USER_FLAG" ]; then
  bash tool/clean_install_apk.sh "$USER_FLAG" "$APK" || INSTALL_EXIT=$?
else
  bash tool/clean_install_apk.sh "$APK" || INSTALL_EXIT=$?
fi

echo "[ci-watch] clean_install_apk.sh exit=$INSTALL_EXIT"
ls -lh /sdcard/Download/BADGYM_APP/
if [ "$EDITION" = "user" ] && [ -f /sdcard/Download/BADGYM_APP/BUILD_INFO_USER.txt ]; then
  cat /sdcard/Download/BADGYM_APP/BUILD_INFO_USER.txt
else
  cat /sdcard/Download/BADGYM_APP/BUILD_INFO.txt
fi

if [ -f "tool/ai_worklog.py" ]; then
  TEST_LINE="$(echo "$LOG_SUMMARY" | grep -E "tests? passed|All tests passed" | tail -n 1 | xargs || echo "CI success")"
  python3 tool/ai_worklog.py --actor "TermuxWatcher" --model "none (pure script)" \
    --kind "CI" \
    --summary "CI run $RUN_ID ($HEAD_SHA) succeeded; APK staged with SHA-256 verified" \
    --command "bash tool/ci_watch_and_stage.sh $RUN_ID" \
    --result "$TEST_LINE; sha256=$ACTUAL_SHA; stage_exit=$INSTALL_EXIT" \
    --device "staged at /sdcard/Download/BADGYM_APP/$STAGED_APK_NAME (exit=$INSTALL_EXIT)" || true
fi

exit "$INSTALL_EXIT"
