#!/usr/bin/env bash
set -euo pipefail

FLUTTER_HOME="${FLUTTER_HOME:-/opt/flutter}"
ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-/opt/android-sdk}"
FLUTTER_VERSION="${FLUTTER_VERSION:-stable}"
TOOLS_REVISION="15859902"
TOOLS_ZIP="commandlinetools-linux-${TOOLS_REVISION}_latest.zip"
TOOLS_SHA256="4e4c464f145a7512b57d088ac6c278c03c9eea610886b35a5e0804e74eedf583"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

if [ ! -x "$FLUTTER_HOME/bin/flutter" ]; then
  sudo mkdir -p "$FLUTTER_HOME"
  sudo chown "$(id -u):$(id -g)" "$FLUTTER_HOME"
  if [ "$FLUTTER_VERSION" = "stable" ]; then
    git clone --depth 1 --branch stable https://github.com/flutter/flutter.git "$FLUTTER_HOME"
  else
    git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$FLUTTER_HOME"
  fi
fi

if [ ! -x "$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/sdkmanager" ]; then
  curl -fL "https://dl.google.com/android/repository/$TOOLS_ZIP" -o "$TMP_DIR/$TOOLS_ZIP"
  echo "$TOOLS_SHA256  $TMP_DIR/$TOOLS_ZIP" | sha256sum -c -
  mkdir -p "$TMP_DIR/unpacked" "$ANDROID_SDK_ROOT/cmdline-tools/latest"
  unzip -q "$TMP_DIR/$TOOLS_ZIP" -d "$TMP_DIR/unpacked"
  cp -a "$TMP_DIR/unpacked/cmdline-tools/." "$ANDROID_SDK_ROOT/cmdline-tools/latest/"
fi

export PATH="$FLUTTER_HOME/bin:$ANDROID_SDK_ROOT/cmdline-tools/latest/bin:$ANDROID_SDK_ROOT/platform-tools:$HOME/.local/bin:$PATH"
export ANDROID_HOME="$ANDROID_SDK_ROOT"
export ANDROID_SDK_ROOT

yes | sdkmanager --sdk_root="$ANDROID_SDK_ROOT" --licenses >/dev/null || true
sdkmanager --sdk_root="$ANDROID_SDK_ROOT" --install "platform-tools" "platforms;android-36" "build-tools;36.0.0" "cmdline-tools;latest"
yes | sdkmanager --sdk_root="$ANDROID_SDK_ROOT" --licenses >/dev/null || true

flutter config --no-analytics
flutter precache --android --web
curl -fsSL https://chatgpt.com/codex/install.sh | sh
mkdir -p "$HOME/.npm-global"
npm config set prefix "$HOME/.npm-global"
export PATH="$HOME/.npm-global/bin:$PATH"
npm install --global pnpm firebase-tools

if [ -f pubspec.yaml ]; then flutter pub get; fi
flutter doctor -v
