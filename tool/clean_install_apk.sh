#!/usr/bin/env bash
# Mandatory pre-install cleanup + safe single-APK installer for BAD GYM.
# Always stages into the single shared folder:
#   /sdcard/Download/BADGYM_APP/bad-gym-latest.apk (auto-created if deleted)
# Usage:
#   bash tool/clean_install_apk.sh --clean-only
#   bash tool/clean_install_apk.sh [--user] [--stage-only] /path/to/new-release.apk
set -euo pipefail

EDITION="studio"
if [ "${1:-}" = "--user" ]; then
  EDITION="user"
  shift
fi

if [ "$EDITION" = "user" ]; then
  PKG_ID="com.badgym.bad_gym_member_intelligence.user"
  LATEST_APK_NAME="bad-gym-user-latest.apk"
  BUILD_INFO_NAME="BUILD_INFO_USER.txt"
else
  PKG_ID="com.badgym.bad_gym_member_intelligence"
  LATEST_APK_NAME="bad-gym-latest.apk"
  BUILD_INFO_NAME="BUILD_INFO.txt"
fi

DOWNLOAD_ROOT="/sdcard/Download"
APP_DIR="$DOWNLOAD_ROOT/BADGYM_APP"
LATEST_APK="$APP_DIR/$LATEST_APK_NAME"
LATEST_SHA="$LATEST_APK.sha256"
BUILD_INFO="$APP_DIR/$BUILD_INFO_NAME"
TMP_ROOT="${TMPDIR:-/tmp}"

clean_stale_storage() {
  echo "[cleanup] Ensuring shared folder $APP_DIR exists & purging stale temp APKs/backups..."
  mkdir -p "$APP_DIR" "$DOWNLOAD_ROOT/BADGYM_ASSETS_INBOX/shared_vault" "$DOWNLOAD_ROOT/BADGYM_ASSETS_INBOX/drop_here"
  rm -rf build/qa build/app/outputs 2>/dev/null || true

  rm -rf \
    "$TMP_ROOT"/gh-artifact.*.zip \
    "$TMP_ROOT"/opencode/apk* \
    "$TMP_ROOT"/opencode/v*.png \
    "$TMP_ROOT"/opencode/s*.png \
    "$TMP_ROOT"/tmp.* \
    "$TMP_ROOT"/pulsevault_audit.* 2>/dev/null || true

  if [ -d "$DOWNLOAD_ROOT" ]; then
    find "$DOWNLOAD_ROOT" -maxdepth 2 \
      \( -iname "*bad*gym*.apk" -o -iname "*bad*gym*.apk.sha256" -o -iname "app-arm64*.apk" \) \
      ! -path "$APP_DIR/*" \
      -delete 2>/dev/null || true

    find "$DOWNLOAD_ROOT" -maxdepth 1 -type d -iname "bad-gym-*" \
      -exec rm -rf {} + 2>/dev/null || true
  fi
  echo "[cleanup] Done. Free space:"
  df -h /data "$DOWNLOAD_ROOT" 2>/dev/null | awk 'NR==1 || NF{print "  " $0}' | head -n 4
}

run_priv_pm() {
  local cmd="$1"
  if command -v rish >/dev/null 2>&1 && rish -c "id" >/dev/null 2>&1; then
    rish -c "$cmd"
    return $?
  fi
  if command -v su >/dev/null 2>&1 && su -c "id" >/dev/null 2>&1; then
    su -c "$cmd"
    return $?
  fi
  return 127
}

STAGE_ONLY=0
if [ "${1:-}" = "--stage-only" ]; then
  STAGE_ONLY=1
  shift
fi

if [ "${1:-}" = "--retry-install" ]; then
  if [ ! -f "$LATEST_APK" ]; then
    echo "Error: staged APK not found at $LATEST_APK" >&2
    exit 1
  fi
  echo "[retry-install] Retrying installation of $LATEST_APK..."
elif [ "${1:-}" = "--clean-only" ] || [ $# -eq 0 ]; then
  clean_stale_storage
  exit 0
fi

if [ "${1:-}" != "--retry-install" ]; then
  NEW_APK="$1"
  if [ ! -f "$NEW_APK" ]; then
    echo "Error: APK not found at $NEW_APK" >&2
    exit 1
  fi

  # 1. Preserve incoming APK inside $APP_DIR before cleaning $TMP_ROOT/tmp.*
  mkdir -p "$APP_DIR"
  SRC_REAL="$(realpath "$NEW_APK")"
  DEST_REAL="$(realpath -m "$LATEST_APK")"
  INCOMING_APK="$APP_DIR/.incoming.apk"
  if [ "$SRC_REAL" != "$DEST_REAL" ]; then
    cp -f "$NEW_APK" "$INCOMING_APK"
    rm -f "$NEW_APK"
  fi

  # 2. Always recreate common folder if needed + purge stale files BEFORE swapping in new APK.
  clean_stale_storage

  # 3. Remove previous staged APK and activate the new one cleanly.
  if [ -f "$INCOMING_APK" ]; then
    rm -f "$LATEST_APK" "$LATEST_SHA" "$BUILD_INFO"
    mv -f "$INCOMING_APK" "$LATEST_APK"
  fi
  (cd "$APP_DIR" && sha256sum "$(basename "$LATEST_APK")" > "$(basename "$LATEST_SHA")")
  APP_VER="$(grep -E '^version:' pubspec.yaml 2>/dev/null | head -n 1 | awk '{print $2}' || echo 'unknown')"
  HEAD_SHA="$(git rev-parse --short HEAD 2>/dev/null || echo 'unknown')"
  cat > "$BUILD_INFO" <<EOF
app_folder: $APP_DIR
apk_file: $LATEST_APK
version: $APP_VER
commit: $HEAD_SHA
staged_at: $(date '+%Y-%m-%d %H:%M:%S %z')
sha256: $(awk '{print $1}' "$LATEST_SHA")
EOF
  echo "[staged] $LATEST_APK ($(du -h "$LATEST_APK" | awk '{print $1}'), version=$APP_VER)"
  if [ -f "tool/ai_notify.sh" ]; then
    bash tool/ai_notify.sh --type apk_ready --fallback-termux \
      --title "BAD GYM ($EDITION) $APP_VER APK Ready" \
      --body "Folder: $LATEST_APK ($HEAD_SHA) — इंस्टॉल के लिए तैयार।" || true
  fi
fi

if [ "$STAGE_ONLY" -eq 1 ]; then
  exit 0
fi

# 4. Install via Wireless ADB when attached (instant, zero manual prompts),
#    otherwise via Shizuku (rish)/su, falling back cleanly to termux-open.
EXPECTED_CODE="$(grep -E '^version:' pubspec.yaml 2>/dev/null | head -n 1 | sed -n 's/.*+\([0-9]*\).*/\1/p')"
ADB_DEV=""
if command -v adb >/dev/null 2>&1; then
  ADB_DEV="$(adb devices 2>/dev/null | awk 'NR>1 && $2=="device" {print $1; exit}' || true)"
fi
if [ -n "$ADB_DEV" ]; then
  echo "[install] Installing directly via Wireless ADB ($ADB_DEV)..."
  INSTALL_OUT="$(adb -s "$ADB_DEV" install -r -d "$LATEST_APK" 2>&1 || true)"
  if ! echo "$INSTALL_OUT" | grep -q 'Success'; then
    if echo "$INSTALL_OUT" | grep -Eq 'UPDATE_INCOMPATIBLE|signatures do not match'; then
      echo "[install] Signature changed; removing the prior package once via ADB..."
      adb -s "$ADB_DEV" uninstall "$PKG_ID" || true
      INSTALL_OUT="$(adb -s "$ADB_DEV" install -r -d "$LATEST_APK" 2>&1 || true)"
    fi
  fi
  echo "$INSTALL_OUT"
  if echo "$INSTALL_OUT" | grep -q 'Success'; then
    VER_OUT="$(adb -s "$ADB_DEV" shell dumpsys package "$PKG_ID" 2>/dev/null | grep -E 'versionCode|versionName' | head -n 4 || true)"
    if [ -n "$EXPECTED_CODE" ] && ! echo "$VER_OUT" | grep -q "versionCode=$EXPECTED_CODE"; then
      echo "[install] ADB install returned Success but versionCode did not match $EXPECTED_CODE." >&2
      exit 1
    fi
    echo "[install] Verified installed package via ADB:"
    echo "$VER_OUT"
    if [ -f "tool/ai_notify.sh" ]; then
      bash tool/ai_notify.sh --type apk_ready \
        --title "BAD GYM Installed (b${EXPECTED_CODE:-latest})" \
        --body "नया APK Wireless ADB से इंस्टॉल हो गया है।" || true
    fi
    rm -f "$LATEST_APK" "$LATEST_SHA"
    echo "[cleanup] Deleted installed setup APK to save phone storage."
  else
    echo "[install] ADB install did not succeed; opening fallback package installer..." >&2
    termux-open "$LATEST_APK" || true
    exit 1
  fi
elif run_priv_pm "id" >/dev/null 2>&1; then
  DEVICE_APK="/data/local/tmp/bad-gym-install.apk"
  echo "[install] Copying staged APK to $DEVICE_APK..."
  if ! run_priv_pm "cp '$LATEST_APK' '$DEVICE_APK'"; then
    echo "[install] Could not stage APK for PackageManager." >&2
    exit 1
  fi

  install_from_device_tmp() {
    run_priv_pm "pm install -r -d '$DEVICE_APK'" 2>&1 || true
  }

  INSTALL_OUT="$(install_from_device_tmp)"
  if ! echo "$INSTALL_OUT" | grep -q '^Success'; then
    # Only remove the old package when Android explicitly reports a signing
    # mismatch. Permission/policy failures must leave the installed app alone.
    if echo "$INSTALL_OUT" | grep -Eq 'UPDATE_INCOMPATIBLE|signatures do not match'; then
      echo "[install] Signature changed; removing the prior package once..."
      run_priv_pm "pm uninstall '$PKG_ID'" || true
      INSTALL_OUT="$(install_from_device_tmp)"
    fi
  fi

  echo "$INSTALL_OUT"
  if echo "$INSTALL_OUT" | grep -q '^Success'; then
    VER_OUT="$(run_priv_pm "dumpsys package $PKG_ID" 2>/dev/null | grep -E 'versionCode|versionName' | head -n 4 || true)"
    if [ -n "$EXPECTED_CODE" ] && ! echo "$VER_OUT" | grep -q "versionCode=$EXPECTED_CODE"; then
      echo "[install] Install returned Success but versionCode did not match $EXPECTED_CODE." >&2
      run_priv_pm "rm -f '$DEVICE_APK'" || true
      exit 1
    fi
    echo "[install] Verified installed package:"
    echo "$VER_OUT"
    if [ -f "tool/ai_notify.sh" ]; then
      bash tool/ai_notify.sh --type apk_ready \
        --title "BAD GYM Installed (b${EXPECTED_CODE:-latest})" \
        --body "नया APK सफलतापूर्वक इंस्टॉल हो गया है।" || true
    fi
    run_priv_pm "rm -f '$DEVICE_APK'" || true
    rm -f "$LATEST_APK" "$LATEST_SHA"
    echo "[cleanup] Deleted installed setup APK to save phone storage."
  else
    run_priv_pm "rm -f '$DEVICE_APK'" || true
    echo "[install] Android rejected installation; the previous app was preserved unless the signing key changed." >&2
    termux-open "$LATEST_APK" || true
    echo "$INSTALL_OUT" | grep -q 'INSTALL_FAILED_USER_RESTRICTED' && exit 2
    exit 1
  fi
else
  echo "[install] Shizuku (rish)/su inactive; opening Android package installer via termux-open..."
  echo "[note] If first prompt shows 'App not installed', run: bash tool/clean_install_apk.sh --retry-install"
  termux-open "$LATEST_APK"
fi
