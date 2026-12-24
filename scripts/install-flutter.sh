#!/usr/bin/env bash
set -euo pipefail

FLUTTER_HOME="${FLUTTER_HOME:-/opt/flutter}"
FLUTTER_VERSION="${FLUTTER_VERSION:-stable}"

if [ -x "$FLUTTER_HOME/bin/flutter" ]; then
  echo "Flutter already installed at $FLUTTER_HOME"
else
  sudo mkdir -p "$FLUTTER_HOME"
  sudo chown "$(id -u):$(id -g)" "$FLUTTER_HOME"
  if [ "$FLUTTER_VERSION" = "stable" ]; then
    git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "$FLUTTER_HOME"
  else
    git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$FLUTTER_HOME"
  fi
fi

export PATH="$FLUTTER_HOME/bin:$PATH"
flutter config --no-analytics
flutter precache --android --web
flutter --version
dart --version
