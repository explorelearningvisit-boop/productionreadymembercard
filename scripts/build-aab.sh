#!/usr/bin/env bash
# Cloud Workstation Android App Bundle (.aab) Builder.
# Usage: bash scripts/build-aab.sh [--mode release|debug] [--flavor studio|user] [--skip-tests]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

MODE="release"
FLAVOR="studio"
SKIP_TESTS="0"

while [ $# -gt 0 ]; do
  case "$1" in
    --mode) MODE="${2:-release}"; shift 2 ;;
    --flavor) FLAVOR="${2:-studio}"; shift 2 ;;
    --skip-tests) SKIP_TESTS="1"; shift ;;
    *) echo "Unknown arg: $1" >&2; exit 2 ;;
  esac
done

export PATH="/opt/flutter/bin:/opt/android-sdk/cmdline-tools/latest/bin:/opt/android-sdk/platform-tools:/opt/gradle/bin:/opt/kotlin/bin:$HOME/.npm-global/bin:$HOME/.local/bin:$PATH"
export ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-/opt/android-sdk}"
if [ -z "${JAVA_HOME:-}" ] && [ -d /usr/lib/jvm/java-17-openjdk-amd64 ]; then
  export JAVA_HOME="/usr/lib/jvm/java-17-openjdk-amd64"
fi

mkdir -p "$ROOT/.workstation/builds"
TS="$(date -u +%Y%m%dT%H%M%SZ)"
OUTPUT_AAB=""

if [ -f "$ROOT/pubspec.yaml" ] && command -v flutter >/dev/null 2>&1; then
  flutter pub get
  if [ "$SKIP_TESTS" != "1" ]; then
    flutter analyze
  fi
  TARGET_DART="lib/main.dart"
  [ "$FLAVOR" = "user" ] && [ -f "$ROOT/lib/main_user.dart" ] && TARGET_DART="lib/main_user.dart"
  flutter build appbundle "--$MODE" -t "$TARGET_DART" \
    --dart-define="BADGYM_FLAVOR=$FLAVOR" \
    --dart-define="STUDIO_MODE=$([ "$FLAVOR" = "studio" ] && echo true || echo false)"
  CANDIDATE="$ROOT/build/app/outputs/bundle/${MODE}/app-${MODE}.aab"
  [ -f "$CANDIDATE" ] && OUTPUT_AAB="$CANDIDATE"
elif [ -f "$ROOT/android/gradlew" ]; then
  chmod +x "$ROOT/android/gradlew"
  TASK="bundleRelease"
  [ "$MODE" = "debug" ] && TASK="bundleDebug"
  (cd "$ROOT/android" && ./gradlew "$TASK" --no-daemon)
  OUTPUT_AAB="$(find "$ROOT/android/app/build/outputs/bundle" -type f -name '*.aab' | head -n 1 || true)"
else
  echo "[build-aab] ERROR: No Flutter pubspec.yaml or android/gradlew found." >&2
  exit 1
fi

if [ -z "$OUTPUT_AAB" ] || [ ! -f "$OUTPUT_AAB" ]; then
  echo "[build-aab] ERROR: AAB output file was not generated." >&2
  exit 1
fi

DEST_NAME="badgym-${FLAVOR}-${MODE}-${TS}.aab"
DEST_PATH="$ROOT/.workstation/builds/$DEST_NAME"
cp -f "$OUTPUT_AAB" "$DEST_PATH"

SHA256="$(sha256sum "$DEST_PATH" | awk '{print $1}')"
printf '%s  %s\n' "$SHA256" "$DEST_NAME" > "${DEST_PATH}.sha256"
SIZE_BYTES="$(stat -c%s "$DEST_PATH" 2>/dev/null || wc -c < "$DEST_PATH")"

ZIP_OK="false"
unzip -tq "$DEST_PATH" >/dev/null 2>&1 && ZIP_OK="true"

cat > "$ROOT/.workstation/builds/manifest-aab-${TS}.json" <<EOF
{
  "artifact_type": "aab",
  "flavor": "${FLAVOR}",
  "mode": "${MODE}",
  "file": "${DEST_NAME}",
  "size_bytes": ${SIZE_BYTES},
  "sha256": "${SHA256}",
  "zip_integrity": ${ZIP_OK},
  "git_branch": "$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo unknown)",
  "git_sha": "$(git rev-parse --short HEAD 2>/dev/null || echo unknown)",
  "created_at": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
EOF

echo "[build-aab] SUCCESS: .workstation/builds/${DEST_NAME} (${SIZE_BYTES} bytes, sha256=${SHA256})"
