#!/usr/bin/env bash
# Start/restart the Tailscale-only Phone Remote Control Daemon (100.x.x.x:9090).
# Requires Shizuku (rish) or ADB active on phone. Never binds 0.0.0.0.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="${TMPDIR:-/tmp}"
PID_FILE="$LOG_DIR/phone_remote_daemon.pid"

bash "$ROOT/tool/ensure_device_bridge.sh" >/dev/null || true

if [ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
  kill "$(cat "$PID_FILE")" >/dev/null 2>&1 || true
  sleep 0.5
fi
pkill -f "^python3 .*tool/phone_remote_daemon\.py" >/dev/null 2>&1 || true

nohup python3 "$ROOT/tool/phone_remote_daemon.py" >"$LOG_DIR/phone_remote_daemon.log" 2>&1 &
echo $! > "$PID_FILE"
sleep 1
python3 "$ROOT/tool/phone_remote_daemon.py" --print-config | python3 -c "import sys,json; d=json.load(sys.stdin); print('[phone-remote] Active at', d['url'], '(token len=' + str(len(d['token'])) + ')')"
