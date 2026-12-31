#!/usr/bin/env bash
# Connect Termux ADB to this Android device over Wireless Debugging and attach
# Flutter Hot Reload (`flutter attach`) to a running BAD GYM Debug APK.
# Usage:
#   bash tool/hot_reload_attach.sh                 # Auto-detect connected ADB device
#   bash tool/hot_reload_attach.sh 127.0.0.1:41234 # Connect Wireless Debugging port & attach
#   bash tool/hot_reload_attach.sh --pair 127.0.0.1:37123 123456
set -euo pipefail

if ! command -v adb >/dev/null 2>&1; then
  echo "[hot-reload] adb not found in PATH" >&2
  exit 1
fi

if [ "${1:-}" = "--pair" ]; then
  PAIR_ADDR="${2:?Missing host:port}"
  PAIR_CODE="${3:?Missing 6-digit pairing code}"
  adb pair "$PAIR_ADDR" "$PAIR_CODE"
  exit 0
fi

if [ -n "${1:-}" ]; then
  adb connect "$1" || true
fi

DEV=$(adb devices | awk 'NR>1 && $2=="device" {print $1; exit}')
if [ -z "$DEV" ]; then
  echo "[hot-reload] No active ADB device connected."
  echo "  1) Phone Settings -> Developer options -> Wireless debugging (ON)"
  echo "  2) Tap 'Pair device with pairing code': bash tool/hot_reload_attach.sh --pair 127.0.0.1:<pair_port> <code>"
  echo "  3) Connect & attach: bash tool/hot_reload_attach.sh 127.0.0.1:<connect_port>"
  exit 2
fi

TMP_ROOT="${TMPDIR:-/tmp}"
FIFO="$TMP_ROOT/badgym_flutter_attach.fifo"
rm -f "$FIFO"
mkfifo "$FIFO"
echo "[hot-reload] Attaching flutter to ADB device: $DEV (FIFO ready at $FIFO for NOCA :8002/hot-reload; press r/R/q)"
# Keep FIFO open read-write in background fd 3 so :8002/hot-reload writes never EOF flutter attach.
exec 3<>"$FIFO"
if [ -t 0 ]; then
  (while IFS= read -r line; do printf '%s\n' "$line" >&3; done) &
fi
ATTACH_ARGS=(-d "$DEV" -t lib/main.dart)
if [ -n "${BADGYM_DEBUG_URL:-}" ]; then
  ATTACH_ARGS+=(--no-dds --host-vmservice-port=38766 --debug-url="$BADGYM_DEBUG_URL")
fi
exec flutter attach "${ATTACH_ARGS[@]}" <&3
