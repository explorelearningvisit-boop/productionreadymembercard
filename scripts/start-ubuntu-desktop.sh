#!/usr/bin/env bash
# Lightweight Cloud Chromium + AntiGem Browser Bridge + Ubuntu Web Desktop
# Runs Xvfb (:99) + Fluxbox + x11vnc + noVNC (:6080, Funnel :10000) + Chromium (CDP :9222).
set -euo pipefail

export PATH="/usr/local/bin:$HOME/.npm-global/bin:$HOME/.local/bin:$PATH"

if ! command -v Xvfb >/dev/null 2>&1 || ! command -v x11vnc >/dev/null 2>&1 || ! command -v websockify >/dev/null 2>&1; then
  echo "[ubuntu-desktop] Installing lightweight Xvfb + Fluxbox + x11vnc + noVNC..."
  sudo apt-get update -qq
  sudo apt-get install -y -qq --no-install-recommends xvfb fluxbox xterm x11vnc novnc websockify pcmanfm
  sudo rm -rf /var/lib/apt/lists/*
fi

# Ensure /usr/local/bin/chromium wrapper points to Playwright's verified Chrome binary
CHROME_BIN="$(find "$HOME/.cache/ms-playwright" -maxdepth 4 -type f -name chrome 2>/dev/null | head -n 1 || true)"
if [ -n "$CHROME_BIN" ] && [ ! -x /usr/local/bin/chromium ]; then
  sudo tee /usr/local/bin/chromium >/dev/null <<SH
#!/usr/bin/env bash
exec "${CHROME_BIN}" --no-sandbox --disable-dev-shm-usage --disable-gpu "\$@"
SH
  sudo chmod 755 /usr/local/bin/chromium
  sudo ln -sfn /usr/local/bin/chromium /usr/local/bin/chromium-browser
  sudo ln -sfn /usr/local/bin/chromium /usr/local/bin/google-chrome
  sudo ln -sfn /usr/local/bin/chromium /usr/local/bin/chrome
fi

# Ensure AntiGem Browser Bridge native messaging host is registered for Chromium
BRIDGE_BIN="$HOME/.antigem-web/app/bin/antigem-bridge-linux-x64"
EXT_DIR="$HOME/.antigem-web/app/dist/chrome-extension"
if [ -x "$BRIDGE_BIN" ]; then
  mkdir -p "$HOME/.antigem/chrome" "$HOME/.antigem/run" "$HOME/.config/chromium/NativeMessagingHosts" "$HOME/.config/google-chrome/NativeMessagingHosts"
  cat > "$HOME/.antigem/chrome/antigem-native-host" <<SH
#!/bin/sh
exec "$BRIDGE_BIN" --native-host --socket "$HOME/.antigem/run/browser.sock" "\$@"
SH
  chmod 755 "$HOME/.antigem/chrome/antigem-native-host"
  cat > "$HOME/.config/chromium/NativeMessagingHosts/com.antigem.browser_bridge.json" <<JSON
{
  "name": "com.antigem.browser_bridge",
  "description": "AntiGem browser bridge (connects the AntiGem extension to AntiGem Web)",
  "path": "$HOME/.antigem/chrome/antigem-native-host",
  "type": "stdio",
  "allowed_origins": [
    "chrome-extension://kbdjcdlfeoijcchepbldpldeaeijgibi/"
  ]
}
JSON
  cp -f "$HOME/.config/chromium/NativeMessagingHosts/com.antigem.browser_bridge.json" \
        "$HOME/.config/google-chrome/NativeMessagingHosts/com.antigem.browser_bridge.json"
fi

export DISPLAY=:99
if ! pgrep -x Xvfb >/dev/null 2>&1; then
  nohup Xvfb :99 -screen 0 1280x800x24 >/tmp/xvfb.log 2>&1 &
  sleep 1
fi
if ! pgrep -x fluxbox >/dev/null 2>&1; then
  nohup fluxbox >/tmp/fluxbox.log 2>&1 &
fi
if ! pgrep -x x11vnc >/dev/null 2>&1; then
  nohup x11vnc -display :99 -forever -shared -nopw -listen 127.0.0.1 -rfbport 5900 >/tmp/x11vnc.log 2>&1 &
fi
if ! pgrep -f "websockify.*6080" >/dev/null 2>&1; then
  NOVNC_DIR="/usr/share/novnc"
  nohup websockify --web="$NOVNC_DIR" 0.0.0.0:6080 127.0.0.1:5900 >/tmp/novnc.log 2>&1 &
fi

# Start persistent Chromium with AntiGem Browser Bridge + user Extensions + CDP (:9222)
mkdir -p "$HOME/.config/chromium" "$HOME/.config/badgym-chromium-extensions"
if [ -x /usr/local/bin/chromium ] && ! curl -sS http://127.0.0.1:9222/json/version >/dev/null 2>&1; then
  CHROME_ARGS=(
    "--remote-debugging-port=9222"
    "--user-data-dir=$HOME/.config/chromium"
    "--window-size=1280,800"
    "--no-first-run"
    "--no-default-browser-check"
    "--restore-last-session"
  )
  LOAD_EXTS=""
  [ -d "$EXT_DIR" ] && LOAD_EXTS="$EXT_DIR"
  for uext in "$HOME/.config/badgym-chromium-extensions"/*; do
    if [ -d "$uext" ] && [ -f "$uext/manifest.json" ]; then
      LOAD_EXTS="${LOAD_EXTS:+$LOAD_EXTS,}$uext"
    fi
  done
  [ -n "$LOAD_EXTS" ] && CHROME_ARGS+=("--load-extension=$LOAD_EXTS")
  nohup /usr/local/bin/chromium "${CHROME_ARGS[@]}" "http://127.0.0.1:8787/" >/tmp/chromium.log 2>&1 &
  sleep 2
fi

if command -v tailscale >/dev/null 2>&1 && tailscale ip -4 >/dev/null 2>&1; then
  (sudo tailscale funnel --bg --https=10000 6080 || tailscale funnel --bg --https=10000 6080 || true) >/dev/null 2>&1 || true
fi

echo "[ubuntu-desktop] Ready on :6080 (noVNC) and :9222 (Chromium CDP + AntiGem Bridge)"
