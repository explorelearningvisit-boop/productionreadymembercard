#!/usr/bin/env bash
# Starts the BAD GYM AntiGem Termux AI & Multi-Phone Bridge on port 8765.
set -euo pipefail
pkill -f "studio_bridge_server.py" >/dev/null 2>&1 || true
exec python3 "$(dirname "$0")/studio_bridge_server.py" --host 0.0.0.0 --port 8765
