#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

BASHRC="${HOME}/.bashrc"
PATH_BLOCK='# >>> bad-gym-cloud-env >>>
export ANDROID_HOME="${ANDROID_HOME:-/opt/android-sdk}"
export ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-/opt/android-sdk}"
export FLUTTER_HOME="${FLUTTER_HOME:-/opt/flutter}"
export PATH="$FLUTTER_HOME/bin:$ANDROID_SDK_ROOT/cmdline-tools/latest/bin:$ANDROID_SDK_ROOT/platform-tools:$HOME/.npm-global/bin:$HOME/.local/bin:$PATH"
# <<< bad-gym-cloud-env <<<'
if [ -f "$BASHRC" ] && ! grep -q "bad-gym-cloud-env" "$BASHRC"; then
  printf '\n%s\n' "$PATH_BLOCK" >> "$BASHRC"
elif [ ! -f "$BASHRC" ]; then
  printf '%s\n' "$PATH_BLOCK" > "$BASHRC"
fi
export ANDROID_HOME="${ANDROID_HOME:-/opt/android-sdk}"
export ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-/opt/android-sdk}"
export FLUTTER_HOME="${FLUTTER_HOME:-/opt/flutter}"
export PATH="$FLUTTER_HOME/bin:$ANDROID_SDK_ROOT/cmdline-tools/latest/bin:$ANDROID_SDK_ROOT/platform-tools:$HOME/.npm-global/bin:$HOME/.local/bin:$PATH"

echo "==> Installing Flutter"
bash scripts/install-flutter.sh

echo "==> Installing Android command-line SDK"
bash scripts/install-android-sdk.sh

echo "==> Installing AI and JavaScript CLI tools"
bash scripts/install-ai-tools.sh

if [ -f pubspec.yaml ]; then
  echo "==> Resolving Flutter packages"
  export PATH="${FLUTTER_HOME:-/opt/flutter}/bin:$PATH"
  flutter pub get
fi

echo "==> Environment setup complete"
bash scripts/dev-doctor.sh
