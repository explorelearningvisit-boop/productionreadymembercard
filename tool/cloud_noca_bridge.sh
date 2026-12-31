#!/usr/bin/env bash
# Phone <-> GitHub Codespace Live NOCA + Hot-Reload Reverse Tunnel.
# Connects your phone's Studio (:8766) and Wireless ADB (:5037) directly into
# the NOCA stack running inside Codespace (with AntiGem OFF by default),
# so Cloud NOCA can see your real screen, move cursors, edit code, and hot-reload.
#
# Usage:
#   bash tool/cloud_noca_bridge.sh                  # Start Codespace NOCA + keep live tunnel
#   bash tool/cloud_noca_bridge.sh --attach         # Also attach Cloud flutter hot-reload to phone
#   bash tool/cloud_noca_bridge.sh --with-antigem   # Enable AntiGem Web :1270 on Codespace too
#   bash tool/cloud_noca_bridge.sh --stop           # Stop Codespace immediately (save quota!)
set -euo pipefail

CS="${BADGYM_CODESPACE_NAME:-glowing-funicular-6v4j7vvwgxq6fx54p}"
WITH_ANTIGEM=0
ATTACH_HOTRELOAD=0
DO_STOP=0

for arg in "$@"; do
  case "$arg" in
    --with-antigem) WITH_ANTIGEM=1 ;;
    --attach) ATTACH_HOTRELOAD=1 ;;
    --stop) DO_STOP=1 ;;
  esac
done

if [ "$DO_STOP" = "1" ]; then
  echo "[cloud-noca] Stopping Codespace $CS to preserve monthly quota..."
  gh api -X POST "/user/codespaces/${CS}/stop" --silent
  echo "[cloud-noca] Stopped."
  exit 0
fi

# Ensure phone ADB server is up on 127.0.0.1:5037 before forwarding
adb start-server >/dev/null 2>&1 || true

echo "[cloud-noca] Starting Codespace $CS (2-core 8 GB RAM, NOCA-Only)..."
gh api -X POST "/user/codespaces/${CS}/start" --silent || true
for _i in $(seq 1 30); do
  _st=$(gh api "/user/codespaces/${CS}" --jq '.state' 2>/dev/null || echo "")
  [ "$_st" = "Available" ] && break
  sleep 2
done

ANTIGEM_ENV="BADGYM_START_ANTIGEM=${WITH_ANTIGEM}"
echo "[cloud-noca] Syncing latest branch & starting NOCA-Only Cloud Stack (:8765/:8000/:8001/:8002)..."
gh codespace ssh -c "$CS" -- "
set -e
cd /workspaces/productionreadymembercard
git pull --ff-only origin grok/purple-neon-member-dashboard >/dev/null 2>&1 || true
export BADGYM_AGENT_URL=http://127.0.0.1:18766
${ANTIGEM_ENV} bash scripts/start-cloud-studio.sh --daemon
"

echo "[cloud-noca] Opening Reverse Tunnel: Cloud :18766 -> Phone Studio :8766 | Cloud :15037 -> Phone ADB :5037"
VM_DEBUG_ARG=""
AUTH_PATH=""
if [ "$ATTACH_HOTRELOAD" = "1" ]; then
  DEV_LOCAL=$(adb devices | awk 'NR>1 && $2=="device" {print $1; exit}')
  VM_URI=""
  if [ -n "$DEV_LOCAL" ]; then
    VM_URI=$(adb -s "$DEV_LOCAL" logcat -d 2>/dev/null | grep -oE 'http://127\.0\.0\.1:[0-9]+/[^/ ]+/?' | tail -n 1 || true)
    if [ -n "$VM_URI" ]; then
      DEV_PORT=$(echo "$VM_URI" | sed -E 's|http://127\.0\.0\.1:([0-9]+)/.*|\1|')
      AUTH_PATH=$(echo "$VM_URI" | sed -E 's|http://127\.0\.0\.1:[0-9]+(/.*)|\1|')
      adb -s "$DEV_LOCAL" forward --remove tcp:38766 >/dev/null 2>&1 || true
      adb -s "$DEV_LOCAL" forward tcp:38766 "tcp:${DEV_PORT}" >/dev/null 2>&1 || true
      VM_DEBUG_ARG="export BADGYM_DEBUG_URL='http://127.0.0.1:38766${AUTH_PATH}';"
    fi
  fi
  gh codespace ssh -c "$CS" -- -N -T \
    -o ExitOnForwardFailure=yes \
    -o ServerAliveInterval=20 \
    -R 18766:127.0.0.1:8766 \
    -R 15037:127.0.0.1:5037 \
    -R 38766:127.0.0.1:38766 &
  TUN_PID=$!
  trap 'kill "$TUN_PID" 2>/dev/null || true' EXIT
  sleep 2
  gh codespace ssh -c "$CS" -- "
    cd /workspaces/productionreadymembercard
    export ADB_SERVER_SOCKET=tcp:127.0.0.1:15037
    ${VM_DEBUG_ARG}
    DEV=\$(adb devices | awk 'NR>1 && \$2==\"device\" {print \$1; exit}')
    echo \"[cloud-noca] Cloud sees Phone ADB=\$DEV; starting Continuous NOCA + Hot-Reload FIFO...\"
    curl -fsS -X POST http://127.0.0.1:8765/noca/start -H 'Content-Type: application/json' -d '{\"goal\":\"Cloud NOCA live watch & UI fix\",\"agentUrl\":\"http://127.0.0.1:18766\",\"intervalSec\":2.5,\"maxSteps\":120}' >/dev/null || true
    exec bash tool/hot_reload_attach.sh
  "
else
  echo "[cloud-noca] Tunnel active (Ctrl+C to close, then run --stop to shut down Codespace)."
  exec gh codespace ssh -c "$CS" -- -N \
    -o ExitOnForwardFailure=yes \
    -o ServerAliveInterval=20 \
    -R 18766:127.0.0.1:8766 \
    -R 15037:127.0.0.1:5037
fi
