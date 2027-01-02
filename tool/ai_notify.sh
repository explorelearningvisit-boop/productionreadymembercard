#!/usr/bin/env bash
# Triggers BAD GYM native AI Task / APK Ready / AI Question alert on Android
# (wakes Notification Drawer, plays distinct ring on Normal mode or vibrates
# distinctly on Silent/Vibrate mode, and logs alert inside BAD GYM Notification Drawer).
# Usage:
#   bash tool/ai_notify.sh --type apk_ready --title "APK Ready" --body "b175 installed"
#   bash tool/ai_notify.sh --type question --title "AI Question" --body "Confirmation needed"
set -uo pipefail

PKG_ID="com.badgym.bad_gym_member_intelligence"
RECEIVER="$PKG_ID/.AiAlertReceiver"
ACTION="$PKG_ID.ACTION_AI_ALERT"

TYPE="apk_ready"
TITLE=""
BODY=""
REPEAT=""
FALLBACK_TERMUX=0

while [ $# -gt 0 ]; do
  case "$1" in
    --type)
      TYPE="${2:-apk_ready}"
      shift 2
      ;;
    --title)
      TITLE="${2:-}"
      shift 2
      ;;
    --body)
      BODY="${2:-}"
      shift 2
      ;;
    --repeat)
      REPEAT="${2:-}"
      shift 2
      ;;
    --fallback-termux)
      FALLBACK_TERMUX=1
      shift
      ;;
    *)
      shift
      ;;
  esac
done

if [ -z "$TITLE" ]; then
  if [ "$TYPE" = "question" ]; then
    TITLE="AI Question · आपका जवाब चाहिए"
  else
    TITLE="APK & AI Task Ready · इंस्टॉल तैयार है"
  fi
fi

if [ -z "$BODY" ]; then
  if [ "$TYPE" = "question" ]; then
    BODY="AI आपके जवाब पर रुका हुआ है — कृपया ऐप या चैट खोलें।"
  else
    BODY="नया BAD GYM APK डाउनलोड/इंस्टॉल के लिए तैयार है।"
  fi
fi

ARGS=(
  -n "$RECEIVER"
  -a "$ACTION"
  --include-stopped-packages
  --receiver-foreground
  --es type "$TYPE"
  --es title "$TITLE"
  --es body "$BODY"
)
if [ -n "$REPEAT" ]; then
  ARGS+=(--es repeat "$REPEAT")
fi

BROADCAST_OK=0
if command -v am >/dev/null 2>&1; then
  if am broadcast "${ARGS[@]}" >/dev/null 2>&1; then
    BROADCAST_OK=1
    echo "[ai_notify] Sent Android AI alert ($TYPE): $TITLE"
  fi
fi

if [ "$BROADCAST_OK" -ne 1 ] || [ "$FALLBACK_TERMUX" -eq 1 ]; then
  if command -v termux-notification >/dev/null 2>&1; then
    if [ "$TYPE" = "question" ]; then
      termux-notification \
        -i "badgym-ai-question" \
        -t "$TITLE" \
        -c "$BODY" \
        --priority max \
        --sound \
        --vibrate "200,90,200,240,200" >/dev/null 2>&1 || true
    else
      termux-notification \
        -i "badgym-ai-apk" \
        -t "$TITLE" \
        -c "$BODY" \
        --priority high \
        --sound \
        --vibrate "340,130,340,130,620" >/dev/null 2>&1 || true
    fi
  fi
  if command -v termux-vibrate >/dev/null 2>&1; then
    if [ "$TYPE" = "question" ]; then
      termux-vibrate -f -d 220 >/dev/null 2>&1 || true
      termux-vibrate -f -d 220 >/dev/null 2>&1 || true
    else
      termux-vibrate -f -d 650 >/dev/null 2>&1 || true
    fi
  fi
fi

# Cloud Codespace / Linux Desktop fallback: record alert into Workstation Monitor DB (:8787)
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WS_DB="$ROOT_DIR/.workstation/workstation.db"
if [ "$BROADCAST_OK" -ne 1 ] && [ -f "$WS_DB" ]; then
  python3 - "$WS_DB" "$TYPE" "$TITLE" "$BODY" <<'PY' 2>/dev/null || true
import sqlite3, sys, time
db, kind, title, body = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
level = "warn" if kind in ("warning", "question") else "info"
with sqlite3.connect(db, timeout=5) as conn:
    conn.execute(
        "INSERT INTO events (ts, category, level, message) VALUES (?, ?, ?, ?)",
        (time.time(), f"ai_notify:{kind}", level, f"{title} — {body}"[:280]),
    )
    conn.commit()
print(f"[ai_notify] Logged Cloud Monitor event ({kind}): {title}")
PY
fi
if [ "$BROADCAST_OK" -ne 1 ] && command -v notify-send >/dev/null 2>&1 && [ -n "${DISPLAY:-}" ]; then
  notify-send "$TITLE" "$BODY" >/dev/null 2>&1 || true
fi
