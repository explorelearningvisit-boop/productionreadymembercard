#!/usr/bin/env bash
# Starts live_session_sync.py completely detached from the caller terminal/chat
# so AntiGem never shows a hanging "Executing in Termux" command.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG="${TMPDIR:-/tmp}/badgym_live_sync.log"
pkill -f "tool/live_session_sync.py" >/dev/null 2>&1 || true
nohup python3 "$ROOT/tool/live_session_sync.py" --daemon --interval 6 </dev/null >"$LOG" 2>&1 &
disown || true
echo "Detached live_session_sync started (pid=$!, log=$LOG)"
