#!/usr/bin/env bash
# Lightweight Android/Termux Remote CLI Controller for the GitHub Codespace Workstation.
# Runs NO heavy builds or SDKs on phone — dispatches everything to Codespace or GitHub CI.
# Usage: bash scripts/workstation.sh <command> [args...]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CS_NAME="${BADGYM_CODESPACE_NAME:-glowing-funicular-6v4j7vvwgxq6fx54p}"
CMD="${1:-help}"
shift || true

confirm_action() {
  local prompt="$1"
  if [ "${FORCE_YES:-0}" = "1" ]; then
    return 0
  fi
  printf '%s [y/N]: ' "$prompt"
  read -r ans
  case "$ans" in
    y|Y|yes|YES) return 0 ;;
    *) echo "Cancelled."; exit 0 ;;
  esac
}

require_gh() {
  command -v gh >/dev/null 2>&1 || { echo "gh CLI not found." >&2; exit 1; }
}

cs_ssh() {
  require_gh
  gh codespace ssh -c "$CS_NAME" -- "$@"
}

case "$CMD" in
  start)
    require_gh
    echo "[workstation] Starting Codespace $CS_NAME..."
    gh api -X POST "/user/codespaces/${CS_NAME}/start" --silent || true
    cs_ssh "bash scripts/start-cloud-studio.sh --daemon"
    ;;
  stop)
    require_gh
    [ "${1:-}" = "-y" ] && FORCE_YES=1
    confirm_action "Stop Codespace $CS_NAME now (all unsaved RAM processes will halt)?"
    gh codespace stop -c "$CS_NAME"
    echo "[workstation] Codespace $CS_NAME stopped."
    ;;
  restart)
    require_gh
    [ "${1:-}" = "-y" ] && FORCE_YES=1
    confirm_action "Restart Codespace $CS_NAME?"
    gh codespace stop -c "$CS_NAME"
    sleep 3
    gh api -X POST "/user/codespaces/${CS_NAME}/start" --silent || true
    cs_ssh "bash scripts/start-cloud-studio.sh --daemon"
    ;;
  status)
    require_gh
    gh codespace view -c "$CS_NAME" --json name,state,machineName,lastUsedAt,gitStatus
    echo "--- Forwarded Ports ---"
    gh codespace ports -c "$CS_NAME" 2>/dev/null || echo "(Codespace stopped or no active ports)"
    ;;
  stats)
    cs_ssh "python3 - <<'PY'
import urllib.request, json, pathlib
tok = pathlib.Path.home().joinpath('.config/badgym-workstation/token').read_text().strip()
req = urllib.request.Request('http://127.0.0.1:8787/api/overview', headers={'Authorization': f'Bearer {tok}'})
print(json.dumps(json.loads(urllib.request.urlopen(req, timeout=5).read()), indent=2))
PY"
    ;;
  tasks)
    cs_ssh "python3 - <<'PY'
import urllib.request, json, pathlib
tok = pathlib.Path.home().joinpath('.config/badgym-workstation/token').read_text().strip()
req = urllib.request.Request('http://127.0.0.1:8787/api/tasks', headers={'Authorization': f'Bearer {tok}'})
print(json.dumps(json.loads(urllib.request.urlopen(req, timeout=5).read()), indent=2))
PY"
    ;;
  logs)
    TID="${1:-}"
    if [ -n "$TID" ]; then
      cs_ssh "tail -n 120 '.workstation/logs/${TID}.log'"
    else
      cs_ssh "ls -1t .workstation/logs/*.log | head -n 5 | xargs tail -n 30"
    fi
    ;;
  run-task)
    AGENT="${1:-shell}"
    shift || true
    PROMPT="$*"
    [ -n "$PROMPT" ] || { echo "Usage: bash scripts/workstation.sh run-task <codex|claude|opencode|agy|shell> <prompt>"; exit 2; }
    cs_ssh "python3 - <<'PY'
import urllib.request, json, pathlib, sys
tok = pathlib.Path.home().joinpath('.config/badgym-workstation/token').read_text().strip()
payload = json.dumps({'agent': sys.argv[1], 'kind': 'shell' if sys.argv[1]=='shell' else 'agent', 'prompt': sys.argv[2]}).encode()
req = urllib.request.Request('http://127.0.0.1:8787/api/tasks', data=payload, headers={'Authorization': f'Bearer {tok}', 'Content-Type': 'application/json'}, method='POST')
print(urllib.request.urlopen(req, timeout=10).read().decode())
PY
" "$AGENT" "$PROMPT"
    ;;
  build-apk)
    FLAVOR="${1:-studio}"
    MODE="${2:-debug}"
    cs_ssh "bash scripts/build-apk.sh --flavor '$FLAVOR' --mode '$MODE'"
    ;;
  build-aab)
    FLAVOR="${1:-studio}"
    cs_ssh "bash scripts/build-aab.sh --flavor '$FLAVOR' --mode release"
    ;;
  monitor)
    require_gh
    echo "=== Cloud Monitor URLs ==="
    gh codespace ports -c "$CS_NAME" 2>/dev/null || true
    echo "--- Tailscale + Local Token (from Codespace) ---"
    cs_ssh "echo \"Dashboard URL: https://\${CODESPACE_NAME}-8787.\${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-app.github.dev}/\" && echo \"Token file: ~/.config/badgym-workstation/token\" && tailscale ip -4 2>/dev/null | awk '{print \"Tailscale URL: http://\" \$1 \":8787/\"}' || true"
    ;;
  antigem-url)
    cs_ssh "antigem --key 2>/dev/null || echo 'AntiGem not running — run start first'"
    ;;
  download-apk)
    # Stages latest built APK cleanly into /sdcard/Download/BADGYM_APP/ without auto-installing.
    require_gh
    mkdir -p /sdcard/Download/BADGYM_APP
    bash "$ROOT/tool/clean_install_apk.sh" --clean-only || true
    LATEST="$(cs_ssh "ls -1t .workstation/builds/*.apk 2>/dev/null | head -n 1" || true)"
    if [ -n "$LATEST" ]; then
      TMP_APK="$(mktemp -p "${TMPDIR:-/tmp}" badgym-cloud-XXXXXX.apk)"
      gh codespace cp -c "$CS_NAME" "remote:${LATEST}" "$TMP_APK"
      cp -f "$TMP_APK" /sdcard/Download/BADGYM_APP/bad-gym-latest.apk
      sha256sum /sdcard/Download/BADGYM_APP/bad-gym-latest.apk > /sdcard/Download/BADGYM_APP/bad-gym-latest.apk.sha256
      rm -f "$TMP_APK"
      echo "[workstation] Staged APK at /sdcard/Download/BADGYM_APP/bad-gym-latest.apk (manual install ready)"
    else
      echo "[workstation] No built APK found in Codespace .workstation/builds/."
    fi
    ;;
  push)
    cs_ssh "git status -s && git push origin HEAD"
    ;;
  actions)
    require_gh
    gh run list --limit 8
    ;;
  ssh)
    require_gh
    gh codespace ssh -c "$CS_NAME"
    ;;
  help|*)
    cat <<'EOF'
BAD GYM Cloud Workstation Controller (Phone -> GitHub Codespace)
Usage: bash scripts/workstation.sh <command> [args...]

Lifecycle & Status:
  start                 Start Codespace & launch Cloud Studio + Monitor + Tailscale
  stop [-y]             Stop Codespace safely (requires confirmation unless -y)
  restart [-y]          Restart Codespace safely
  status                Show Codespace state, machine, git status & forwarded ports
  stats                 Fetch JSON overview from Cloud Monitor (:8787)
  monitor               Show Private Dashboard URL, Tailscale URL & token hint
  antigem-url           Show AntiGem Web URL + key from Codespace (:1270)
  ssh                   Open interactive SSH shell into Codespace

Tasks & Builds (run in Cloud):
  tasks                 List detached cloud tasks
  logs [task_id]        Tail task logs
  run-task <agent> <p>  Queue detached task (codex|claude|opencode|agy|shell)
  build-apk [f] [m]     Build APK in Codespace (studio|user, debug|release)
  build-aab [f]         Build signed/unsigned AAB in Codespace
  download-apk          Pull latest Cloud APK to /sdcard/Download/BADGYM_APP/
  push                  Push current Codespace git branch to origin
  actions               List recent GitHub Actions CI runs
EOF
    ;;
esac
