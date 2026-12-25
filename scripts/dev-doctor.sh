#!/usr/bin/env bash
set +e

echo "===== Host ====="
uname -a
echo "===== Git ====="
git --version
echo "===== Java ====="
java -version
echo "===== Node ====="
node --version
npm --version
echo "===== Python ====="
python3 --version
echo "===== Flutter ====="
if [ -x "${FLUTTER_HOME:-/opt/flutter}/bin/flutter" ]; then
  "${FLUTTER_HOME:-/opt/flutter}/bin/flutter" doctor -v
else
  echo "Flutter not installed"
fi
echo "===== Android SDK ====="
echo "ANDROID_HOME=${ANDROID_HOME:-unset}"
if [ -x "${ANDROID_SDK_ROOT:-/opt/android-sdk}/cmdline-tools/latest/bin/sdkmanager" ]; then
  "${ANDROID_SDK_ROOT:-/opt/android-sdk}/cmdline-tools/latest/bin/sdkmanager" --list_installed
else
  echo "Android SDK command-line tools not installed"
fi
echo "===== AI CLIs & Cloud Bridge ====="
command -v antigem || true
command -v agy || true
command -v claude || true
command -v codex || true
command -v opencode || true
command -v adb || true
command -v tailscale || true
command -v gh || true
