#!/usr/bin/env bash
set +e

echo "===== Host & Quota Profile ====="
uname -a
echo "CPU cores: $(nproc 2>/dev/null || echo unknown) (Target: 2 cores strict lifetime)"
echo "===== Git & GitHub ====="
git --version
gh --version || true
echo "===== Java & Node & Python ====="
java -version 2>&1 | head -n 2
node --version
npm --version
pnpm --version || true
python3 --version
uv --version || true
echo "===== Flutter ====="
if [ -x "${FLUTTER_HOME:-/opt/flutter}/bin/flutter" ]; then
  "${FLUTTER_HOME:-/opt/flutter}/bin/flutter" --version | head -n 3
else
  echo "Flutter not installed"
fi
echo "===== Android SDK ====="
echo "ANDROID_HOME=${ANDROID_HOME:-unset}"
if [ -x "${ANDROID_SDK_ROOT:-/opt/android-sdk}/cmdline-tools/latest/bin/sdkmanager" ]; then
  "${ANDROID_SDK_ROOT:-/opt/android-sdk}/cmdline-tools/latest/bin/sdkmanager" --list_installed | head -n 12
else
  echo "Android SDK command-line tools not installed"
fi
echo "===== AI CLIs & Cloud Bridge ====="
for bin in antigem agy claude codex opencode gemini adb tailscale; do
  command -v "$bin" || echo "$bin: missing"
done
