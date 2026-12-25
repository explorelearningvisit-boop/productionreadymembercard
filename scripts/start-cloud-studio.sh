#!/usr/bin/env bash
# Launch Tailscale (when auth key secret is present) + BAD GYM Studio AI Bridge (port 8765)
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
    echo "[cloud-studio] Tailscale installed. Set TS_AUTH_KEY (or run 'tailscale up') to connect your phone."
  fi
  tailscale ip -4 2>/dev/null | awk '{print "[cloud-studio] Tailscale IPv4: " $1}' || true
else
  echo "[cloud-studio] Tailscale CLI not found in this container."
fi

echo "[cloud-studio] Starting BAD GYM Studio Bridge on 0.0.0.0:8765..."
bash tool/start_bridge.sh --bg

echo "[cloud-studio] Tool readiness:"
for tool in flutter dart gh firebase opencode codex tailscale; do
  if command -v "$tool" >/dev/null 2>&1; then
    echo "  - $tool: $(command -v "$tool")"
  else
    echo "  - $tool: missing"
  fi
done
echo "  - OPENROUTER_API_KEY: $([ -n "${OPENROUTER_API_KEY:-}" ] && echo configured || echo unset)"
