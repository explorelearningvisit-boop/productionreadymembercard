#!/usr/bin/env bash
# Fast 2-Core GitHub Codespace Warm-Build & Instant Release Publisher.
# Keeps Gradle/NDK/build caches warm on Codespace SSD so repeated ARM64 builds
# finish fast, uploads APKs straight to GitHub Releases (`latest-qa` / `latest-user`),
# and optionally stops the Codespace immediately to preserve the 60h/month budget.
#
# Usage (inside Codespace):
#   bash scripts/codespace-fast-apk.sh [--edition studio|user|both] [--skip-tests] [--auto-stop]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

export FLUTTER_HOME="${FLUTTER_HOME:-/opt/flutter}"
export ANDROID_HOME="${ANDROID_HOME:-/opt/android-sdk}"
export ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-/opt/android-sdk}"
export PATH="$FLUTTER_HOME/bin:$ANDROID_SDK_ROOT/cmdline-tools/latest/bin:$ANDROID_SDK_ROOT/platform-tools:$HOME/.npm-global/bin:$HOME/.local/bin:$PATH"

EDITION="both"
SKIP_TESTS=0
AUTO_STOP=0

while [ $# -gt 0 ]; do
  case "$1" in
    --edition)
      EDITION="${2:?missing value for --edition}"
      shift 2
      ;;
    --skip-tests)
      SKIP_TESTS=1
      shift
      ;;
    --auto-stop)
      AUTO_STOP=1
      shift
      ;;
    *)
      echo "Unknown flag: $1" >&2
      exit 2
      ;;
  esac
done

CORES="$(nproc 2>/dev/null || echo 2)"
echo "[codespace-apk] Starting warm build on ${CORES}-core Codespace (edition=$EDITION)"
if [ "$CORES" -gt 2 ]; then
  echo "[codespace-apk] WARNING: ${CORES} cores active — switch machine to 2-core to protect 60h/month quota!"
fi

START_ALL="$(date +%s)"
APKSIGNER="$(find "$ANDROID_SDK_ROOT/build-tools" -name apksigner -type f 2>/dev/null | sort -V | tail -n 1 || true)"

upload_release_apk() {
  local tag="$1"
  local apk="$2"
  local remote_name="$3"
  local title="$4"
  local sha_file="${apk}.sha256"

  test -s "$apk"
  if [ -n "$APKSIGNER" ]; then
    "$APKSIGNER" verify "$apk" >/dev/null
  fi
  sha256sum "$apk" | tee "$sha_file"

  if command -v gh >/dev/null 2>&1; then
    if ! gh release view "$tag" >/dev/null 2>&1; then
      gh release create "$tag" --title "$title" --notes "Codespace warm ARM64 build" --prerelease
    fi
    gh release upload "$tag" "${apk}#${remote_name}" "${sha_file}#${remote_name}.sha256" --clobber
    echo "[codespace-apk] Uploaded $remote_name to release '$tag' ($(du -h "$apk" | awk '{print $1}'))"
  else
    echo "[codespace-apk] gh CLI not authenticated — built locally at $apk"
  fi
}

build_studio() {
  local t0="$(date +%s)"
  echo "[codespace-apk] [1/2] Building Owner Studio APK (`grok/purple-neon-member-dashboard`)..."
  if [ ! -f .dart_tool/package_config.json ] || [ pubspec.yaml -nt .dart_tool/package_config.json ]; then
    flutter pub get
  fi
  flutter analyze --no-pub
  if [ "$SKIP_TESTS" -eq 0 ]; then
    flutter test --no-pub test/widget_test.dart
  fi
  flutter build apk --release --target-platform android-arm64
  local commit_short
  commit_short="$(git rev-parse --short HEAD)"
  upload_release_apk "latest-qa" "build/app/outputs/flutter-apk/app-release.apk" \
    "bad-gym-member-card-arm64-release.apk" \
    "BAD GYM Latest QA APK - Studio ($commit_short)"
  echo "[codespace-apk] Studio finished in $(( $(date +%s) - t0 ))s"
}

build_user() {
  local t0="$(date +%s)"
  local warm_user_dir="${HOME}/.cache/badgym-user-warm"
  echo "[codespace-apk] [2/2] Building lightweight User Member APK (`user-member-app`) in warm dir $warm_user_dir..."
  mkdir -p "$warm_user_dir"
  # Preserve warm Gradle/Flutter build caches inside warm_user_dir while refreshing sources
  python3 tool/sync_user_branch.py --out-dir "$warm_user_dir"
  (
    cd "$warm_user_dir"
    flutter pub get
    flutter analyze --no-pub
    if [ "$SKIP_TESTS" -eq 0 ]; then
      flutter test --no-pub
    fi
    flutter build apk --release --target-platform android-arm64
  )
  local commit_short
  commit_short="$(git rev-parse --short HEAD)"
  upload_release_apk "latest-user" "$warm_user_dir/build/app/outputs/flutter-apk/app-release.apk" \
    "bad-gym-user-member-arm64-release.apk" \
    "BAD GYM User Member APK (Lightweight) - $commit_short"
  echo "[codespace-apk] User Edition finished in $(( $(date +%s) - t0 ))s"
}

case "$EDITION" in
  studio)
    build_studio
    ;;
  user)
    build_user
    ;;
  both)
    build_studio
    build_user
    ;;
  *)
    echo "Invalid --edition '$EDITION' (expected: studio | user | both)" >&2
    exit 2
    ;;
esac

TOTAL_S="$(( $(date +%s) - START_ALL ))"
echo "[codespace-apk] All done in ${TOTAL_S}s!"

if [ "$AUTO_STOP" -eq 1 ] && [ -n "${CODESPACE_NAME:-}" ] && command -v gh >/dev/null 2>&1; then
  echo "[codespace-apk] Auto-stopping Codespace $CODESPACE_NAME to save 2-core quota..."
  gh codespace stop -c "$CODESPACE_NAME" || true
else
  echo "[codespace-apk] REMEMBER: Stop this Codespace immediately on https://github.com/codespaces!"
fi
