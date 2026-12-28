#!/usr/bin/env bash
# Optional Lightweight Ubuntu Web Desktop (Xvfb + Fluxbox + x11vnc + noVNC on :6080).
# Opens an Ubuntu GUI inside any browser (`https://<codespace>-6080.app.github.dev/`).
set -euo pipefail

if ! command -v Xvfb >/dev/null 2>&1 || ! command -v x11vnc >/dev/null 2>&1 || ! command -v websockify >/dev/null 2>&1; then
  echo "[ubuntu-desktop] Installing lightweight Xvfb + Fluxbox + x11vnc + noVNC..."
  sudo apt-get update
  sudo apt-get install -y --no-install-recommends xvfb fluxbox xterm x11vnc novnc websockify pcmanfm
  sudo rm -rf /var/lib/apt/lists/*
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
echo "[ubuntu-desktop] Ready on :6080 (https://${CODESPACE_NAME:-localhost}-6080.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-app.github.dev}/vnc.html)"
