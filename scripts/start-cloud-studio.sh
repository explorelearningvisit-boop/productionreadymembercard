#!/usr/bin/env bash
# Launch Tailscale + AntiGem Web/Desktop (port 1270) + BAD GYM Studio AI Bridge (port 8765)
# inside a strict 2-core GitHub Codespace (60 hrs/month free quota).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

export PATH="${FLUTTER_HOME:-/opt/flutter}/bin:${ANDROID_SDK_ROOT:-/opt/android-sdk}/cmdline-tools/latest/bin:${ANDROID_SDK_ROOT:-/opt/android-sdk}/platform-tools:$HOME/.npm-global/bin:$HOME/.local/bin:$PATH"

CORES="$(nproc 2>/dev/null || echo 2)"
echo "[cloud-studio] Machine CPU cores: ${CORES}"
if [ "${CORES}" -gt 2 ]; then
  echo "[cloud-studio] WARNING: Codespace is running on ${CORES} cores! Switch to 2-core (8GB RAM) on https://github.com/codespaces to keep 60h/month budget."
fi
echo "[cloud-studio] QUOTA REMINDER: Stop this Codespace immediately on https://github.com/codespaces as soon as your burst finishes!"

TS_KEY="${TS_AUTH_KEY:-${TAILSCALE_AUTHKEY:-}}"
if command -v tailscale >/dev/null 2>&1; then
  if [ -n "$TS_KEY" ]; then
    echo "[cloud-studio] Joining Tailscale tailnet using auth key secret..."
    sudo tailscale up --accept-routes --auth-key="$TS_KEY" || tailscale up --accept-routes --auth-key="$TS_KEY" || true
  else
    echo "[cloud-studio] Tailscale ready. Run 'tailscale up' (or set TS_AUTH_KEY) to connect your phone."
  fi
  tailscale ip -4 2>/dev/null | awk '{print "[cloud-studio] Tailscale IPv4: " $1}' || true
else
  echo "[cloud-studio] Tailscale CLI not found."
fi

if command -v antigem >/dev/null 2>&1; then
  echo "[cloud-studio] Starting AntiGem Desktop/Web UI (port 1270, --host 0.0.0.0)..."
  antigem --no-open --host 0.0.0.0 || true
  echo "[cloud-studio] AntiGem Web URL ('antigem --key' anytime):"
  antigem --key 2>/dev/null || true
else
  echo "[cloud-studio] AntiGem CLI missing. Run: bash scripts/install-ai-tools.sh"
fi

echo "[cloud-studio] Starting BAD GYM Studio Bridge on 0.0.0.0:8765..."
bash tool/start_bridge.sh --bg || true

echo "[cloud-studio] Tool readiness:"
for tool in flutter dart adb gh antigem agy claude codex opencode gemini tailscale python3 uv pnpm; do
  if command -v "$tool" >/dev/null 2>&1; then
    echo "  - $tool: $(command -v "$tool")"
  else
    echo "  - $tool: missing"
  fi
done
