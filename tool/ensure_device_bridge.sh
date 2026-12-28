#!/usr/bin/env bash
# Smart Android Device Bridge helper (Shizuku rish <-> ADB).
# Never bypasses Android OS security; uses official documented paths when
# at least one privileged shell (ADB or Shizuku) is already running:
#   - If ADB is connected and Shizuku is down -> starts Shizuku via ADB shell.
#   - If Shizuku is running and ADB has no device -> tries enabling Wireless
#     Debugging / reporting live state cleanly.
#   - If BOTH are stopped on unrooted Android 13+ -> prompts user cleanly.
set -euo pipefail

have_adb_device() {
  command -v adb >/dev/null 2>&1 && adb devices 2>/dev/null | awk 'NR>1 && $2=="device" {found=1} END {exit !found}'
}

have_rish() {
  command -v rish >/dev/null 2>&1 && rish -c "id" >/dev/null 2>&1
}

echo "[bridge] Checking Android device control bridges..."
ADB_OK=0
RISH_OK=0
if have_adb_device; then ADB_OK=1; fi
if have_rish; then RISH_OK=1; fi

if [ "$ADB_OK" = "1" ] && [ "$RISH_OK" = "0" ]; then
  echo "[bridge] ADB active -> starting Shizuku..."
  adb shell "sh /sdcard/Android/data/moe.shizuku.privileged.api/start.sh" 2>&1 || true
  sleep 2
  if have_rish; then RISH_OK=1; fi
fi

if [ "$RISH_OK" = "1" ] && [ "$ADB_OK" = "0" ]; then
  echo "[bridge] Shizuku (rish) active; checking ADB Wi-Fi / local port..."
  rish -c "settings put global adb_wifi_enabled 1 2>/dev/null || true"
  TCP_PORT="$(rish -c 'getprop service.adb.tcp.port 2>/dev/null | tr -d "\r\n"' || true)"
  if [ -n "$TCP_PORT" ] && [ "$TCP_PORT" != "0" ] && command -v adb >/dev/null 2>&1; then
    adb connect "127.0.0.1:${TCP_PORT}" >/dev/null 2>&1 || true
    if have_adb_device; then ADB_OK=1; fi
  fi
fi

echo "[bridge] Status: ADB=${ADB_OK} (1=ready) | Shizuku(rish)=${RISH_OK} (1=ready)"
if [ "$ADB_OK" = "0" ] && [ "$RISH_OK" = "0" ]; then
  echo "[bridge] Both ADB and Shizuku are currently stopped (unrooted Android requires one manual start after reboot):"
  echo "  1) Recommended: Open the Shizuku app and tap Start (1 tap), OR"
  echo "  2) Developer Options -> Wireless debugging -> 'adb pair <ip>:<pair_port>' & 'adb connect <ip>:<port>'."
  exit 1
fi
exit 0
