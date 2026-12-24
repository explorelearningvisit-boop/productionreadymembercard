#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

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
