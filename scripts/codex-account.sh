#!/usr/bin/env bash
# Multi-Account Codex Profile Manager inside Codespace (~/.codex/profiles/<name>.json).
# Never stores credentials in git; keeps all auth JSON files chmod 600.
set -euo pipefail

CODEX_DIR="$HOME/.codex"
PROFILES_DIR="$CODEX_DIR/profiles"
AUTH_FILE="$CODEX_DIR/auth.json"
mkdir -p "$PROFILES_DIR"
chmod 700 "$CODEX_DIR" "$PROFILES_DIR"

CMD="${1:-list}"
NAME="${2:-}"

case "$CMD" in
  save)
    [ -n "$NAME" ] || { echo "Usage: codex-account save <profile_name>" >&2; exit 2; }
    [ -f "$AUTH_FILE" ] || { echo "No active $AUTH_FILE found. Run 'codex login' first." >&2; exit 1; }
    cp -f "$AUTH_FILE" "$PROFILES_DIR/${NAME}.json"
    chmod 600 "$PROFILES_DIR/${NAME}.json"
    echo "[codex-account] Saved active login as profile '$NAME'."
    ;;
  use)
    [ -n "$NAME" ] || { echo "Usage: codex-account use <profile_name>" >&2; exit 2; }
    SRC="$PROFILES_DIR/${NAME}.json"
    [ -f "$SRC" ] || { echo "Profile '$NAME' not found in $PROFILES_DIR" >&2; exit 1; }
    cp -f "$SRC" "$AUTH_FILE"
    chmod 600 "$AUTH_FILE"
    echo "[codex-account] Switched active Codex account to '$NAME'."
    ;;
  login-new)
    [ -n "$NAME" ] || { echo "Usage: codex-account login-new <profile_name>" >&2; exit 2; }
    codex login
    [ -f "$AUTH_FILE" ] && cp -f "$AUTH_FILE" "$PROFILES_DIR/${NAME}.json" && chmod 600 "$PROFILES_DIR/${NAME}.json"
    echo "[codex-account] Logged in & saved profile '$NAME'."
    ;;
  list)
    echo "Codex profiles in $PROFILES_DIR:"
    shopt -s nullglob
    for f in "$PROFILES_DIR"/*.json; do
      bn="$(basename "$f" .json)"
      mark=""
      if [ -f "$AUTH_FILE" ] && cmp -s "$f" "$AUTH_FILE"; then
        mark=" (ACTIVE)"
      fi
      echo "  - $bn$mark"
    done
    ;;
  *)
    echo "Usage: codex-account <list|save <name>|use <name>|login-new <name>>"
    exit 2
    ;;
esac
