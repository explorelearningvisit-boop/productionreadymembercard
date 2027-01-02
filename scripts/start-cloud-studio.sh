#!/usr/bin/env bash
# Unified launcher for the BAD GYM Universal Cloud AI Development Workstation.
# Starts SSHD (Tailscale Connect-to-PC), Tailscale mesh, AntiGem Web (1270),
# Studio Bridge (8765), Monitoring Dashboard & Queue (8787), and 15-min Auto-Stop Guard.
# Usage: bash scripts/start-cloud-studio.sh [--daemon]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

DAEMON_MODE="0"
RESTART_MODE="0"
START_ANTIGEM="${BADGYM_START_ANTIGEM:-0}"
for arg in "$@"; do
  case "$arg" in
    --daemon) DAEMON_MODE="1" ;;
    --restart) RESTART_MODE="1"; DAEMON_MODE="1" ;;
    --with-antigem) START_ANTIGEM="1" ;;
  esac
done

export PATH="/opt/workstation-venv/bin:${FLUTTER_HOME:-/opt/flutter}/bin:${ANDROID_SDK_ROOT:-/opt/android-sdk}/cmdline-tools/latest/bin:${ANDROID_SDK_ROOT:-/opt/android-sdk}/platform-tools:/opt/gradle/bin:/opt/kotlin/bin:$HOME/.npm-global/bin:$HOME/.local/bin:$PATH"
if [ -z "${JAVA_HOME:-}" ] && [ -d /usr/lib/jvm/java-17-openjdk-amd64 ]; then
  export JAVA_HOME="/usr/lib/jvm/java-17-openjdk-amd64"
fi

mkdir -p "$ROOT/.workstation/logs" "$ROOT/.workstation/builds" "$ROOT/.workstation/checkpoints" "$HOME/.config/badgym-workstation" "$HOME/.antigem"
if [ ! -f "$HOME/.antigem/projects.json" ] || ! grep -q "productionreadymembercard" "$HOME/.antigem/projects.json" 2>/dev/null; then
  printf '[{"name": "productionreadymembercard", "path": "%s"}]\n' "$ROOT" > "$HOME/.antigem/projects.json"
fi

CORES="$(nproc 2>/dev/null || echo 2)"
echo "[cloud-studio] Machine CPU cores: ${CORES} (target: 2-core basicLinux32gb)"
if [ "${CORES}" -gt 2 ]; then
  echo "[cloud-studio] WARNING: Running on ${CORES} cores; prefer 2-core basicLinux32gb to maximize monthly quota."
fi

# 1. Start OpenSSH Server for private Tailscale / AntiGem Server Mode connectivity
if [ -x /usr/sbin/sshd ]; then
  if ! pgrep -x sshd >/dev/null 2>&1; then
    echo "[cloud-studio] Starting OpenSSH daemon (:22)..."
    sudo mkdir -p /var/run/sshd
    sudo ssh-keygen -A >/dev/null 2>&1 || true
    sudo /usr/sbin/sshd || true
  fi
fi

# 2. Tailscale private mesh (uses Codespaces/repo secret TS_AUTH_KEY or TAILSCALE_AUTHKEY)
TS_KEY="${TS_AUTH_KEY:-${TAILSCALE_AUTHKEY:-}}"
TS_IP=""
if command -v tailscale >/dev/null 2>&1; then
  if [ -n "$TS_KEY" ]; then
    echo "[cloud-studio] Connecting Tailscale mesh..."
    sudo tailscale up --accept-routes --auth-key="$TS_KEY" >/dev/null 2>&1 || tailscale up --accept-routes --auth-key="$TS_KEY" >/dev/null 2>&1 || true
  fi
  TS_IP="$(tailscale ip -4 2>/dev/null | head -n 1 || true)"
  if [ -n "$TS_IP" ]; then
    echo "[cloud-studio] Tailscale IPv4: ${TS_IP}"
    (sudo tailscale funnel --bg 1270 || tailscale funnel --bg 1270 || sudo tailscale serve --bg 1270 || true) >/dev/null 2>&1
    (sudo tailscale funnel --bg --https=8443 8787 || tailscale funnel --bg --https=8443 8787 || sudo tailscale serve --bg --https=8443 8787 || true) >/dev/null 2>&1
    (sudo tailscale funnel --bg --https=10000 6080 || tailscale funnel --bg --https=10000 6080 || sudo tailscale serve --bg --https=10000 6080 || true) >/dev/null 2>&1
  else
    echo "[cloud-studio] Tailscale installed (not yet joined tailnet)."
  fi
else
  echo "[cloud-studio] Tailscale CLI not found."
fi

# 0. Boot-First Continuity Fetch: pull latest GitHub memory/assets & missed Phone DBs BEFORE AntiGem starts
echo "[cloud-studio] 0/6 Boot-first GitHub continuity fetch..."
git fetch origin grok/purple-neon-member-dashboard >/dev/null 2>&1 || true
if [ -z "$(git status --porcelain --untracked-files=no 2>/dev/null || true)" ]; then
  git merge --ff-only origin/grok/purple-neon-member-dashboard >/dev/null 2>&1 || true
else
  mkdir -p "$ROOT/.workstation/remote_handoff"
  git show origin/grok/purple-neon-member-dashboard:docs/CLOUD_MOBILE_HANDOFF.json > "$ROOT/.workstation/remote_handoff/CLOUD_MOBILE_HANDOFF.json" 2>/dev/null || true
  git show origin/grok/purple-neon-member-dashboard:docs/MOBILE_SESSION_SNAPSHOT.json > "$ROOT/.workstation/remote_handoff/MOBILE_SESSION_SNAPSHOT.json" 2>/dev/null || true
  git show origin/grok/purple-neon-member-dashboard:docs/AI_LIVING_CONTEXT.md > "$ROOT/.workstation/remote_handoff/AI_LIVING_CONTEXT.md" 2>/dev/null || true
fi
if [ -f "$ROOT/tool/github_continuity_sync.py" ]; then
  python3 "$ROOT/tool/github_continuity_sync.py" --cloud-boot-pull >/dev/null 2>&1 || true
fi
if [ -f "$ROOT/scripts/patch_cloud_antigem_web.py" ] && [ -d "$HOME/.antigem-web/app/dist" ]; then
  python3 -c "import sys; sys.path.insert(0, '$ROOT/scripts'); import patch_cloud_antigem_web as p; p.hydrate_titles()" >/dev/null 2>&1 || true
fi

# 3. AntiGem Web UI (:1270) — OFF by default (start only when --with-antigem / BADGYM_START_ANTIGEM=1)
if [ "$START_ANTIGEM" = "1" ] && command -v antigem >/dev/null 2>&1; then
  touch "$ROOT/.workstation/antigem_wanted"
  if [ "$RESTART_MODE" = "1" ]; then
    pkill -f "[w]eb-server\.js" >/dev/null 2>&1 || true
    pkill -f "[a]ntigem-bridge" >/dev/null 2>&1 || true
    sleep 1
  fi
  echo "[cloud-studio] Ensuring AntiGem Web UI on 0.0.0.0:1270 (explicitly enabled)..."
  antigem --no-open --host 0.0.0.0 >/dev/null 2>&1 || true
  echo "[cloud-studio] AntiGem auth URL stored locally via 'antigem --key' (not printed in shared logs)."
else
  rm -f "$ROOT/.workstation/antigem_wanted"
  echo "[cloud-studio] AntiGem Web OFF by default (NOCA-only Cloud mode saves RAM/CPU; pass --with-antigem to enable)."
  pkill -f "[w]eb-server\.js" >/dev/null 2>&1 || true
  pkill -f "[a]ntigem-bridge" >/dev/null 2>&1 || true
fi

# 4. Studio Live Bridge (:8765) + NOCA 3-Controller Stack (:8000/:8001/:8002)
if [ -f "$ROOT/tool/start_noca_stack.sh" ]; then
  echo "[cloud-studio] Starting BAD GYM Bridge (:8765) + NOCA Controllers (:8000/:8001/:8002)..."
  bash "$ROOT/tool/start_noca_stack.sh" >/dev/null 2>&1 || true
elif [ -f "$ROOT/tool/start_bridge.sh" ]; then
  echo "[cloud-studio] Starting BAD GYM Studio Bridge (:8765)..."
  bash "$ROOT/tool/start_bridge.sh" --bg >/dev/null 2>&1 || true
fi

# 4b. Ensure CLI agent symlinks + Cloud Chromium + AntiGem Browser Bridge + noVNC (:6080 / :9222)
mkdir -p "$HOME/.local/bin" "$HOME/.opencode/bin"
for agent_cli in claude codex; do
  [ -x "$HOME/.npm-global/bin/$agent_cli" ] && ln -sfn "$HOME/.npm-global/bin/$agent_cli" "$HOME/.local/bin/$agent_cli"
done
[ -x "$HOME/.npm-global/bin/opencode" ] && ln -sfn "$HOME/.npm-global/bin/opencode" "$HOME/.opencode/bin/opencode"
if [ "${BADGYM_START_DESKTOP:-0}" = "1" ]; then
  if command -v pulseaudio >/dev/null 2>&1; then
    pulseaudio --check >/dev/null 2>&1 || pulseaudio --daemonize --exit-idle-time=-1 >/dev/null 2>&1 || true
  fi
  if [ -f "$ROOT/scripts/start-ubuntu-desktop.sh" ] && command -v Xvfb >/dev/null 2>&1; then
    echo "[cloud-studio] Ensuring Cloud Chromium + noVNC (:6080 / CDP :9222)..."
    bash "$ROOT/scripts/start-ubuntu-desktop.sh" >/dev/null 2>&1 || true
  fi
else
  echo "[cloud-studio] Skipping idle Desktop Browser on boot (saves RAM/CPU; starts on-demand)."
fi

# 5. Cloud Workstation Monitoring & Persistent Task Queue Server (:8787)
PY_BIN="python3"
[ -x /opt/workstation-venv/bin/python3 ] && PY_BIN="/opt/workstation-venv/bin/python3"

if [ "$RESTART_MODE" = "1" ]; then
  pkill -f "monitoring/workstation_server.py" >/dev/null 2>&1 || true
  pkill -f "monitoring/auto_stop_guard.py" >/dev/null 2>&1 || true
  # Prune orphan standalone opencode.exe service when bridged opencode serve handles ACP
  if pgrep -f "\.opencode/bin/opencode serve" >/dev/null 2>&1; then
    pkill -f "opencode\.exe serve --service" >/dev/null 2>&1 || true
  fi
  sleep 1
fi

if pgrep -f "monitoring/workstation_server.py" >/dev/null 2>&1; then
  echo "[cloud-studio] Workstation Monitoring Server already running on :8787."
else
  echo "[cloud-studio] Starting Workstation Monitoring Server (:8787)..."
  "$PY_BIN" - "$ROOT/monitoring/workstation_server.py" "$ROOT/.workstation/logs/workstation_server.log" <<'PY'
import subprocess, sys
with open(sys.argv[2], "a", encoding="utf-8") as lf:
    subprocess.Popen(
        [sys.executable, sys.argv[1], "--host", "0.0.0.0", "--port", "8787"],
        start_new_session=True, close_fds=True, stdin=subprocess.DEVNULL, stdout=lf, stderr=subprocess.STDOUT,
    )
PY
  sleep 1
fi

# 6. Idle Auto-Stop Guard (8-min idle + active-job check + git checkpoint + strict API verify)
[ -n "${CODESPACE_NAME:-}" ] && printf '%s\n' "$CODESPACE_NAME" > "$ROOT/.workstation/codespace_name"
"$PY_BIN" -c "import sys; sys.path.insert(0, '$ROOT/monitoring'); import quota_ledger; quota_ledger.record_start(reason='cloud_studio_start')" >/dev/null 2>&1 || true
if pgrep -f "monitoring/auto_stop_guard.py" >/dev/null 2>&1; then
  echo "[cloud-studio] Auto-Stop Guard already active."
else
  echo "[cloud-studio] Starting Auto-Stop Guard + Telemetry daemon..."
  "$PY_BIN" - "$ROOT/monitoring/auto_stop_guard.py" "$ROOT/.workstation/logs/auto_stop_guard.log" <<'PY'
import subprocess, sys
with open(sys.argv[2], "a", encoding="utf-8") as lf:
    subprocess.Popen(
        [sys.executable, sys.argv[1], "--daemon"],
        start_new_session=True, close_fds=True, stdin=subprocess.DEVNULL, stdout=lf, stderr=subprocess.STDOUT,
    )
PY
fi

# Print clean redacted summary
echo ""
echo "=================================================================="
echo " BAD GYM Cloud AI Workstation Active (daemon=${DAEMON_MODE})"
echo "------------------------------------------------------------------"
if [ -n "${CODESPACE_NAME:-}" ]; then
  DOMAIN="${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-app.github.dev}"
  echo "  Codespace:           ${CODESPACE_NAME}"
  echo "  AntiGem Web (1270):  https://${CODESPACE_NAME}-1270.${DOMAIN}/"
  echo "  Monitor UI  (8787):  https://${CODESPACE_NAME}-8787.${DOMAIN}/"
fi
if [ -n "$TS_IP" ]; then
  echo "  Tailscale SSH:       ssh $(whoami)@${TS_IP}"
  echo "  Tailscale AntiGem:   http://${TS_IP}:1270/"
  echo "  Tailscale Monitor:   http://${TS_IP}:8787/"
fi
echo "  Monitor Auth Token:  ~/.config/badgym-workstation/token (or \$WORKSTATION_TOKEN)"
echo "  AntiGem Auth URL:    run 'antigem --key' inside SSH"
echo "=================================================================="
