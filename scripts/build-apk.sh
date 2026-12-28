#!/usr/bin/env bash
# Cloud Workstation APK Builder (runs inside GitHub Codespace, NOT on Android phone).
# Usage: bash scripts/build-apk.sh [--mode debug|release] [--flavor studio|user] [--skip-tests] [--ci]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

MODE="debug"
FLAVOR="studio"
SKIP_TESTS="0"
DISPATCH_CI="0"

while [ $# -gt 0 ]; do
  case "$1" in
    --mode) MODE="${2:-debug}"; shift 2 ;;
    --flavor) FLAVOR="${2:-studio}"; shift 2 ;;
    --skip-tests) SKIP_TESTS="1"; shift ;;
    --ci) DISPATCH_CI="1"; shift ;;
    *) echo "Unknown arg: $1" >&2; exit 2 ;;
  esac
done

case "$MODE" in
  debug|release) ;;
  *) echo "Invalid --mode '$MODE' (expected debug|release)" >&2; exit 2 ;;
esac
case "$FLAVOR" in
  studio|user) ;;
  *) echo "Invalid --flavor '$FLAVOR' (expected studio|user)" >&2; exit 2 ;;
esac

export PATH="/opt/flutter/bin:/opt/android-sdk/cmdline-tools/latest/bin:/opt/android-sdk/platform-tools:/opt/gradle/bin:/opt/kotlin/bin:$HOME/.npm-global/bin:$HOME/.local/bin:$PATH"
export ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-/opt/android-sdk}"
if [ -z "${JAVA_HOME:-}" ] && [ -d /usr/lib/jvm/java-17-openjdk-amd64 ]; then
  export JAVA_HOME="/usr/lib/jvm/java-17-openjdk-amd64"
fi

if [ "$DISPATCH_CI" = "1" ]; then
  BTYPE="apk-${MODE}"
  echo "[build-apk] Dispatching GitHub Actions cloud-workstation-build.yml ($FLAVOR / $BTYPE)..."
  gh workflow run cloud-workstation-build.yml \
    -f "flavor=$FLAVOR" \
    -f "build_type=$BTYPE" \
    -f "skip_tests=$([ "$SKIP_TESTS" = "1" ] && echo true || echo false)"
  exit 0
fi

mkdir -p "$ROOT/.workstation/builds"
TS="$(date -u +%Y%m%dT%H%M%SZ)"

# Memory tuning for 2-core 8 GB RAM containers to prevent Gradle/Kotlin OOM kills
TOTAL_RAM_MB="$(awk '/MemTotal:/ {print int($2/1024)}' /proc/meminfo 2>/dev/null || echo 8000)"
if [ "${TOTAL_RAM_MB:-8000}" -lt 10000 ]; then
  export _JAVA_OPTIONS="-Xmx1536m -XX:MaxMetaspaceSize=512m ${JAVA_OPTS:-}"
  export GRADLE_OPTS="-Dorg.gradle.workers.max=2 -Dorg.gradle.parallel=false ${GRADLE_OPTS:-}"
fi

# Check available disk space (require at least 2000 MB) and keep builds dir lean
ls -1t "$ROOT/.workstation/builds/"*.apk 2>/dev/null | tail -n +2 | xargs -r rm -f || true
AVAIL_MB="$(df -Pm "$ROOT" | awk 'NR==2 {print $4}')"
if [ "${AVAIL_MB:-0}" -lt 2000 ]; then
  echo "[build-apk] WARNING: Low disk space (${AVAIL_MB} MB available). Pruning old caches..."
  rm -rf "$ROOT/build/app/outputs" "$HOME/.gradle/caches/build-cache-"* 2>/dev/null || true
fi

BUILD_KIND="unknown"
OUTPUT_APK=""

if [ -f "$ROOT/pubspec.yaml" ] && command -v flutter >/dev/null 2>&1; then
  BUILD_KIND="flutter"
  echo "[build-apk] Detected Flutter project (flavor=$FLAVOR, mode=$MODE)"
  flutter pub get
  if [ "$SKIP_TESTS" != "1" ]; then
    flutter analyze
    flutter test --reporter compact
  fi
  TARGET_DART="lib/main.dart"
  [ "$FLAVOR" = "user" ] && [ -f "$ROOT/lib/main_user.dart" ] && TARGET_DART="lib/main_user.dart"
  FLG="--$MODE"
  flutter build apk "$FLG" --target-platform android-arm64 -t "$TARGET_DART" \
    --dart-define="BADGYM_FLAVOR=$FLAVOR" \
    --dart-define="STUDIO_MODE=$([ "$FLAVOR" = "studio" ] && echo true || echo false)"
  CANDIDATE="$ROOT/build/app/outputs/flutter-apk/app-${MODE}.apk"
  if [ -f "$CANDIDATE" ]; then
    OUTPUT_APK="$CANDIDATE"
  fi
elif [ -f "$ROOT/android/gradlew" ]; then
  BUILD_KIND="gradle"
  echo "[build-apk] Detected Native/Hybrid Android Gradle project (mode=$MODE)"
  chmod +x "$ROOT/android/gradlew"
  TASK="assembleDebug"
  [ "$MODE" = "release" ] && TASK="assembleRelease"
  (cd "$ROOT/android" && ./gradlew "$TASK" --no-daemon)
  OUTPUT_APK="$(find "$ROOT/android/app/build/outputs/apk" -type f -name '*.apk' | head -n 1 || true)"
else
  echo "[build-apk] ERROR: No Flutter pubspec.yaml or android/gradlew found." >&2
  exit 1
fi

if [ -z "$OUTPUT_APK" ] || [ ! -f "$OUTPUT_APK" ]; then
  echo "[build-apk] ERROR: APK output file was not generated." >&2
  exit 1
fi

DEST_NAME="badgym-${FLAVOR}-${MODE}-${TS}.apk"
DEST_PATH="$ROOT/.workstation/builds/$DEST_NAME"
cp -f "$OUTPUT_APK" "$DEST_PATH"

SHA256="$(sha256sum "$DEST_PATH" | awk '{print $1}')"
printf '%s  %s\n' "$SHA256" "$DEST_NAME" > "${DEST_PATH}.sha256"

# Verify ZIP structure & APK signature when tools exist
ZIP_OK="false"
if unzip -tq "$DEST_PATH" >/dev/null 2>&1; then
  ZIP_OK="true"
fi

SIGN_STATUS="unchecked"
APKSIGNER="$(find "${ANDROID_SDK_ROOT}/build-tools" -maxdepth 2 -name apksigner 2>/dev/null | sort -V | tail -n 1 || true)"
if [ -n "$APKSIGNER" ] && [ -x "$APKSIGNER" ]; then
  if "$APKSIGNER" verify --print-certs "$DEST_PATH" >/dev/null 2>&1; then
    SIGN_STATUS="verified"
  else
    SIGN_STATUS="unsigned-or-invalid"
  fi
fi

SIZE_BYTES="$(stat -c%s "$DEST_PATH" 2>/dev/null || wc -c < "$DEST_PATH")"
MANIFEST_PATH="$ROOT/.workstation/builds/manifest-${TS}.json"
cat > "$MANIFEST_PATH" <<EOF
{
  "artifact_type": "apk",
  "build_kind": "${BUILD_KIND}",
  "flavor": "${FLAVOR}",
  "mode": "${MODE}",
  "file": "${DEST_NAME}",
  "size_bytes": ${SIZE_BYTES},
  "sha256": "${SHA256}",
  "zip_integrity": ${ZIP_OK},
  "signature_status": "${SIGN_STATUS}",
  "git_branch": "$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo unknown)",
  "git_sha": "$(git rev-parse --short HEAD 2>/dev/null || echo unknown)",
  "created_at": "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
}
EOF

echo "[build-apk] SUCCESS"
echo "  File:      .workstation/builds/${DEST_NAME}"
echo "  Size:      ${SIZE_BYTES} bytes"
echo "  SHA-256:   ${SHA256}"
echo "  Zip check: ${ZIP_OK}"
echo "  Signature: ${SIGN_STATUS}"
echo "  Manifest:  .workstation/builds/manifest-${TS}.json"
