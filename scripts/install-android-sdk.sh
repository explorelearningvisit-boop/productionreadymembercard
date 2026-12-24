#!/usr/bin/env bash
set -euo pipefail

SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/opt/android-sdk}}"
TOOLS_REVISION="15859902"
TOOLS_ZIP="commandlinetools-linux-${TOOLS_REVISION}_latest.zip"
TOOLS_URL="https://dl.google.com/android/repository/${TOOLS_ZIP}"
TOOLS_SHA256="4e4c464f145a7512b57d088ac6c278c03c9eea610886b35a5e0804e74eedf583"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

sudo mkdir -p "$SDK_ROOT/cmdline-tools"
sudo chown -R "$(id -u):$(id -g)" "$SDK_ROOT"

if [ ! -x "$SDK_ROOT/cmdline-tools/latest/bin/sdkmanager" ]; then
  curl -fL "$TOOLS_URL" -o "$TMP_DIR/$TOOLS_ZIP"
  echo "$TOOLS_SHA256  $TMP_DIR/$TOOLS_ZIP" | sha256sum -c -
  mkdir -p "$TMP_DIR/unpacked"
  unzip -q "$TMP_DIR/$TOOLS_ZIP" -d "$TMP_DIR/unpacked"
  rm -rf "$SDK_ROOT/cmdline-tools/latest"
  mkdir -p "$SDK_ROOT/cmdline-tools/latest"
  cp -a "$TMP_DIR/unpacked/cmdline-tools/." "$SDK_ROOT/cmdline-tools/latest/"
fi

export ANDROID_HOME="$SDK_ROOT"
export ANDROID_SDK_ROOT="$SDK_ROOT"
export PATH="$SDK_ROOT/cmdline-tools/latest/bin:$SDK_ROOT/platform-tools:$PATH"

yes | sdkmanager --sdk_root="$SDK_ROOT" --licenses >/dev/null || true
sdkmanager --sdk_root="$SDK_ROOT" --install \
  "platform-tools" \
  "platforms;android-36" \
  "build-tools;36.0.0" \
  "cmdline-tools;latest"

if [ "${INSTALL_ANDROID_NDK:-false}" = "true" ]; then
  sdkmanager --sdk_root="$SDK_ROOT" --install "ndk;27.0.12077973" "cmake;3.22.1"
fi

yes | sdkmanager --sdk_root="$SDK_ROOT" --licenses >/dev/null || true
echo "Android SDK installed at $SDK_ROOT"
