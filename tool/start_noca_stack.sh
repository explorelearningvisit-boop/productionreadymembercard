#!/usr/bin/env bash
# Launch unified BAD GYM + NVIDIA NOCA Mobile Stack (:8765 Bridge + :8000/:8001/:8002 Controllers).
# Usage:
#   bash tool/start_noca_stack.sh          # Start background daemons and verify health
#   bash tool/start_noca_stack.sh --status # Check all ports
set -euo pipefail

TMP_ROOT="${TMPDIR:-/tmp}"
BRIDGE_LOG="$TMP_ROOT/badgym_bridge_8765.log"
NOCA_LOG="$TMP_ROOT/badgym_noca_800x.log"

check_port() {
  local name="$1"
  local url="$2"
  if curl -fsS --max-time 2 "$url" >/dev/null 2>&1; then
    echo "  [UP]   $name -> $url"
    return 0
  fi
  echo "  [DOWN] $name -> $url"
  return 1
}

if [ "${1:-}" = "--status" ]; then
  check_port "Bridge :8765" "http://127.0.0.1:8765/health" || true
  check_port "NOCA Computer :8000" "http://127.0.0.1:8000/health" || true
  check_port "NOCA Browser  :8001" "http://127.0.0.1:8001/health" || true
  check_port "NOCA Terminal :8002" "http://127.0.0.1:8002/health" || true
  check_port "App Studio    :8766" "http://127.0.0.1:8766/agent/health" || true
  exit 0
fi

if ! curl -fsS --max-time 1 http://127.0.0.1:8765/health >/dev/null 2>&1; then
  nohup python3 tool/studio_bridge_server.py --host 0.0.0.0 --port 8765 >"$BRIDGE_LOG" 2>&1 &
  sleep 1.2
fi

AGENT_TARGET="${BADGYM_AGENT_URL:-http://127.0.0.1:8766}"
if ! curl -fsS --max-time 1 http://127.0.0.1:8000/health >/dev/null 2>&1; then
  nohup python3 tool/noca_mobile_controllers.py --host 127.0.0.1 --agent-url "$AGENT_TARGET" >"$NOCA_LOG" 2>&1 &
  sleep 1.2
fi

check_port "Bridge :8765" "http://127.0.0.1:8765/health"
check_port "NOCA Computer :8000" "http://127.0.0.1:8000/health"
check_port "NOCA Browser  :8001" "http://127.0.0.1:8001/health"
check_port "NOCA Terminal :8002" "http://127.0.0.1:8002/health"
check_port "App Studio    $AGENT_TARGET" "${AGENT_TARGET%/}/agent/health" || true
