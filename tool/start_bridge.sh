#!/usr/bin/env bash
# Starts the BAD GYM AntiGem Termux AI & Multi-Phone Bridge on port 8765.
# Usage:
#   bash tool/start_bridge.sh        # foreground
#   bash tool/start_bridge.sh --bg   # detached session-independent daemon
set -euo pipefail
LOG_FILE="${TMPDIR:-/tmp}/badgym_bridge.log"
PID_FILE="${TMPDIR:-/tmp}/badgym_bridge.pid"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
if [ -f "$PID_FILE" ]; then
  OLD_PID="$(cat "$PID_FILE" 2>/dev/null || true)"
  if [ -n "$OLD_PID" ] && [ "$OLD_PID" != "$$" ] && kill -0 "$OLD_PID" 2>/dev/null; then
    kill "$OLD_PID" >/dev/null 2>&1 || true
    sleep 0.3
  fi
fi
python3 - <<'PY' >/dev/null 2>&1 || true
import os, signal, subprocess
me = os.getpid()
ppid = os.getppid()
out = subprocess.check_output(["ps", "-eo", "pid,args"], text=True)
for line in out.splitlines():
    parts = line.strip().split(None, 1)
    if len(parts) < 2:
        continue
    pid = int(parts[0])
    cmd = parts[1]
    if pid in (me, ppid):
        continue
    if "--port 8765" in cmd and "studio_bridge_server.py" in cmd:
        try:
            os.kill(pid, signal.SIGTERM)
        except Exception:
            pass
PY
if [ "${1:-}" = "--bg" ]; then
  python3 - "$SCRIPT_DIR/studio_bridge_server.py" "$LOG_FILE" "$PID_FILE" <<'PY'
import subprocess, sys
srv, log, pid_file = sys.argv[1], sys.argv[2], sys.argv[3]
with open(log, "a", encoding="utf-8") as lf:
    p = subprocess.Popen(
        [sys.executable, srv, "--host", "0.0.0.0", "--port", "8765"],
        start_new_session=True,
        close_fds=True,
        stdin=subprocess.DEVNULL,
        stdout=lf,
        stderr=subprocess.STDOUT,
    )
with open(pid_file, "w", encoding="utf-8") as pf:
    pf.write(str(p.pid))
print(f"[start_bridge] Detached AntiGem Bridge PID={p.pid} (log={log})")
PY
  sleep 0.7
  curl -s -m 2 http://127.0.0.1:8765/health | head -c 260 || true
  echo ""
  exit 0
fi
exec python3 "$SCRIPT_DIR/studio_bridge_server.py" --host 0.0.0.0 --port 8765
