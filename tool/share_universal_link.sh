#!/usr/bin/env bash
# Builds the 1-Tap Auto-Wake Universal Link for Oppo / Tablet / Laptop (using
# local credentials on Xiaomi, never committing tokens to Git), copies it to
# clipboard, and opens Android's Share Sheet so the user can send it in 1 tap.
set -euo pipefail

KEY_DIR="$HOME/.config/badgym-cloud-keys"
mkdir -p "$KEY_DIR"
chmod 700 "$KEY_DIR"

GH_TOK="$(gh auth token 2>/dev/null || true)"
AG_KEY="${1:-$(cat "$KEY_DIR/antigem_token" 2>/dev/null || true)}"
MON_TOK="$(cat "$KEY_DIR/monitor_token" 2>/dev/null || true)"
FUNNEL="https://codespaces-6760ae.tail91cd24.ts.net"

if [ -n "$AG_KEY" ]; then
  printf '%s\n' "$AG_KEY" > "$KEY_DIR/antigem_token"
  chmod 600 "$KEY_DIR/antigem_token"
fi

URL="$(python3 - <<PY
import urllib.parse
params = [("url", "${FUNNEL}"), ("auto", "1")]
ag = """${AG_KEY}""".strip()
gh = """${GH_TOK}""".strip()
mon = """${MON_TOK}""".strip()
if ag: params.append(("ag", ag))
if mon: params.append(("mon", mon))
if gh: params.append(("gh", gh))
print("https://explorelearningvisit-boop.github.io/productionreadymembercard/#" + urllib.parse.urlencode(params))
PY
)"

if command -v termux-clipboard-set >/dev/null 2>&1; then
  printf '%s' "$URL" | termux-clipboard-set
  echo "[share] Copied 1-Tap Auto-Wake Link to Android Clipboard."
fi

# Launch Android Share Chooser directly on Xiaomi (for WhatsApp / Quick Share -> Oppo)
DEV="$(adb devices 2>/dev/null | awk 'NR>1 && $2=="device" {print $1; exit}' || true)"
if [ -n "$DEV" ]; then
  adb -s "$DEV" shell "am start -a android.intent.action.SEND -t text/plain --es android.intent.extra.TEXT '$URL'" >/dev/null 2>&1 || true
  echo "[share] Opened Android Share Sheet on $DEV (send to Oppo / WhatsApp / Quick Share)."
elif rish -c "true" >/dev/null 2>&1; then
  rish -c "am start -a android.intent.action.SEND -t text/plain --es android.intent.extra.TEXT '$URL'" >/dev/null 2>&1 || true
  echo "[share] Opened Android Share Sheet via rish."
fi
