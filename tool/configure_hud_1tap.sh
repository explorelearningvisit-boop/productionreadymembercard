#!/usr/bin/env bash
# 1-Tap Zero-Typing Auto-Login for BAD GYM Cloud Studio APK (uses local tokens; never stored in Git).
set -euo pipefail
CS_NAME="${BADGYM_CODESPACE_NAME:-glowing-funicular-6v4j7vvwgxq6fx54p}"
GH_TOK="$(gh auth token 2>/dev/null || true)"
MON_TOK="$(cat "$HOME/.config/badgym-workstation/token" 2>/dev/null || true)"
AG_KEY="$(gh codespace ssh -c "$CS_NAME" -- '~/.antigem-web/app/bin/antigem --key 2>/dev/null || cat ~/.antigem-web/state/token* ~/.antigem-web/key* 2>/dev/null || true' | tail -n1 | tr -d '\r\n' || true)"
AG_KEY="${AG_KEY#*token=}"
AG_KEY="${AG_KEY%%&*}"

DEEP="badgymhud://setup?url=https%3A%2F%2Fcodespaces-6760ae.tail91cd24.ts.net&mon_url=https%3A%2F%2Fcodespaces-6760ae.tail91cd24.ts.net%3A8443&cs=${CS_NAME}"
[ -n "$GH_TOK" ] && DEEP="${DEEP}&gh=${GH_TOK}"
[ -n "$MON_TOK" ] && DEEP="${DEEP}&mon=${MON_TOK}"
[ -n "$AG_KEY" ] && DEEP="${DEEP}&ag=${AG_KEY}"

if command -v adb >/dev/null 2>&1 && adb devices 2>/dev/null | grep -q "device$"; then
  adb shell am start -a android.intent.action.VIEW -d "$DEEP" com.badgym.runner_hud >/dev/null 2>&1 && echo "Auto-configured HUD via ADB ✓"
else
  termux-open "$DEEP" 2>/dev/null || echo "Open deep-link in HUD app."
fi
