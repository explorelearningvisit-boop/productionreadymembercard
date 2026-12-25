#!/usr/bin/env bash
# Launch Tailscale + AntiGem Web (port 1270) + BAD GYM Studio AI Bridge (port 8765)
# in GitHub Codespaces or any cloud workstation.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

export PATH="${FLUTTER_HOME:-/opt/flutter}/bin:${ANDROID_SDK_ROOT:-/opt/android-sdk}/cmdline-tools/latest/bin:${ANDROID_SDK_ROOT:-/opt/android-sdk}/platform-tools:$HOME/.npm-global/bin:$HOME/.local/bin:$PATH"

TS_KEY="${TS_AUTH_KEY:-${TAILSCALE_AUTHKEY:-}}"
if command -v tailscale >/dev/null 2>&1; then
  if [ -n "$TS_KEY" ]; then
    echo "[cloud-studio] Joining Tailscale tailnet using auth key secret..."
    sudo tailscale up --accept-routes --auth-key="$TS_KEY" || tailscale up --accept-routes --auth-key="$TS_KEY" || true
  else
    echo "[cloud-studio] Tailscale installed. Run 'tailscale up' (or set TS_AUTH_KEY) to connect your phone."
  fi
  tailscale ip -4 2>/dev/null | awk '{print "[cloud-studio] Tailscale IPv4: " $1}' || true
else
  echo "[cloud-studio] Tailscale CLI not found in this container."
fi

if command -v antigem >/dev/null 2>&1; then
  echo "[cloud-studio] Starting AntiGem Web UI (port 1270, --host 0.0.0.0)..."
  antigem --no-open --host 0.0.0.0 || true
  echo "[cloud-studio] AntiGem Web URL (use 'antigem --key' anytime):"
  antigem --key 2>/dev/null || true
else
  echo "[cloud-studio] AntiGem web CLI not found. Install via: bash scripts/install-ai-tools.sh"
fi

echo "[cloud-studio] Starting BAD GYM Studio Bridge on 0.0.0.0:8765..."
bash tool/start_bridge.sh --bg

echo "[cloud-studio] Tool readiness:"
for tool in flutter dart adb gh antigem agy claude opencode codex tailscale; do
  if command -v "$tool" >/dev/null 2>&1; then
    echo "  - $tool: $(command -v "$tool")"
  else
    echo "  - $tool: missing"
  fi
done
