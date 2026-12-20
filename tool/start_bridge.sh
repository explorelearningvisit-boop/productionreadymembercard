#!/usr/bin/env bash
# Starts the BAD GYM AntiGem Termux AI & Multi-Phone Bridge on port 8765.
# Usage:
#   bash tool/start_bridge.sh        # foreground (use inside daemon task)
#   bash tool/start_bridge.sh --bg   # detached background process
set -euo pipefail
pkill -f "studio_bridge_server.py" >/dev/null 2>&1 || true
LOG_FILE="${TMPDIR:-/tmp}/badgym_bridge.log"
if [ "${1:-}" = "--bg" ]; then
  nohup python3 "$(dirname "$0")/studio_bridge_server.py" --host 0.0.0.0 --port 8765 >"$LOG_FILE" 2>&1 < /dev/null &
  sleep 0.6
  curl -s http://127.0.0.1:8765/health || true
  exit 0
fi
exec python3 "$(dirname "$0")/studio_bridge_server.py" --host 0.0.0.0 --port 8765
