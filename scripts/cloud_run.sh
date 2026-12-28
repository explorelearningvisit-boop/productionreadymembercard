#!/usr/bin/env bash
# "cloud" keyword autopilot: Starts Codespace, runs detached cloud task (--auto-stop default),
# and safely auto-stops Codespace via 3-layer failsafe even if phone loses network mid-run.
# Usage: bash scripts/cloud_run.sh [--agent shell|codex|opencode|claude|agy] [--keep-alive] [--wait] "<prompt_or_cmd>"
set -euo pipefail

CS="${BADGYM_CODESPACE_NAME:-glowing-funicular-6v4j7vvwgxq6fx54p}"
AGENT="shell"
AUTO_STOP="true"
WAIT_FOR_RESULT="0"

while [ $# -gt 0 ]; do
  case "$1" in
    --agent) AGENT="${2:-shell}"; shift 2 ;;
    --keep-alive) AUTO_STOP="false"; shift ;;
    --wait) WAIT_FOR_RESULT="1"; shift ;;
    *) break ;;
  esac
done

PROMPT="$*"
if [ -z "$PROMPT" ]; then
  echo "Usage: bash scripts/cloud_run.sh [--agent shell|codex|opencode|claude|agy] [--keep-alive] [--wait] \"<prompt_or_cmd>\"" >&2
  exit 2
fi

KIND="agent"
[ "$AGENT" = "shell" ] && KIND="shell"
B64_PROMPT="$(printf '%s' "$PROMPT" | base64 | tr -d '\n')"

echo "[cloud-autopilot] Starting Codespace $CS..."
gh api -X POST "/user/codespaces/${CS}/start" --silent || true

OUT="$(gh codespace ssh -c "$CS" -- "
set -e
cd /workspaces/productionreadymembercard
git pull --ff-only origin \"\$(git rev-parse --abbrev-ref HEAD)\" >/dev/null 2>&1 || true
bash scripts/start-cloud-studio.sh --daemon >/dev/null 2>&1
export AGENT='$AGENT' KIND='$KIND' B64_PROMPT='$B64_PROMPT' AUTO_STOP='$AUTO_STOP'
python3 - <<'PY'
import base64, json, os, pathlib, urllib.request
tok = pathlib.Path.home().joinpath('.config/badgym-workstation/token').read_text().strip()
prompt = base64.b64decode(os.environ['B64_PROMPT']).decode('utf-8')
payload = json.dumps({
    'agent': os.environ['AGENT'],
    'kind': os.environ['KIND'],
    'prompt': prompt,
    'auto_stop': os.environ['AUTO_STOP'] == 'true',
}).encode('utf-8')
req = urllib.request.Request(
    'http://127.0.0.1:8787/api/tasks',
    data=payload,
    headers={'Authorization': f'Bearer {tok}', 'Content-Type': 'application/json'},
    method='POST',
)
print(urllib.request.urlopen(req, timeout=10).read().decode('utf-8'))
PY
")"

echo "[cloud-autopilot] Task queued in Cloud: $OUT"
echo "[cloud-autopilot] Auto-stop failsafe armed=$AUTO_STOP (even if mobile internet drops, Cloud finishes & stops itself)."

if [ "$WAIT_FOR_RESULT" = "1" ]; then
  TID="$(python3 -c 'import json,sys; print(json.loads(sys.argv[1])["id"])' "$OUT")"
  echo "[cloud-autopilot] Waiting for $TID..."
  while true; do
    ST_JSON="$(gh codespace ssh -c "$CS" -- "python3 - <<'PY'
import urllib.request, json, pathlib
tok = pathlib.Path.home().joinpath('.config/badgym-workstation/token').read_text().strip()
req = urllib.request.Request('http://127.0.0.1:8787/api/tasks', headers={'Authorization': f'Bearer {tok}'})
tasks = json.loads(urllib.request.urlopen(req, timeout=5).read()).get('tasks', [])
print(json.dumps(next((t for t in tasks if t['id']=='$TID'), {})))
PY" 2>/dev/null || echo '{"status":"CODESPACE_OFF"}')"
    ST="$(python3 -c 'import json,sys; print(json.loads(sys.argv[1]).get("status","UNKNOWN"))' "$ST_JSON")"
    echo "  [$TID] status=$ST"
    if [ "$ST" = "COMPLETED" ] || [ "$ST" = "FAILED" ] || [ "$ST" = "CANCELLED" ] || [ "$ST" = "CODESPACE_OFF" ]; then
      gh codespace ssh -c "$CS" -- "cat /workspaces/productionreadymembercard/.workstation/logs/${TID}.log" 2>/dev/null || true
      break
    fi
    sleep 6
  done
fi
