#!/usr/bin/env bash
# Wrapper for Flutter verify + APK build inside the Cloud Workstation.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
exec bash "$ROOT/scripts/build-apk.sh" --mode "${1:-debug}" --flavor "${2:-studio}"
