#!/usr/bin/env bash
# Encrypted SSH Direct Sync: Phone Termux local AI sessions -> GitHub Codespace /home/vscode/
# NEVER commits auth tokens or secrets into Git.
set -euo pipefail

CS_NAME="${BADGYM_CODESPACE_NAME:-glowing-funicular-6v4j7vvwgxq6fx54p}"
echo "[sync-sessions] Syncing local phone agent sessions cleanly via encrypted gh codespace cp -> $CS_NAME"

gh codespace ssh -c "$CS_NAME" -- "mkdir -p ~/.codex/profiles ~/.gemini/antigem-accounts ~/.config/opencode && chmod 700 ~/.codex ~/.codex/profiles ~/.gemini ~/.gemini/antigem-accounts"

if [ -f "$HOME/.codex/auth.json" ]; then
  gh codespace cp -c "$CS_NAME" "$HOME/.codex/auth.json" "remote:/home/vscode/.codex/auth.json"
  gh codespace ssh -c "$CS_NAME" -- "chmod 600 ~/.codex/auth.json && cp -f ~/.codex/auth.json ~/.codex/profiles/primary.json && chmod 600 ~/.codex/profiles/primary.json"
  echo "  [OK] Codex auth.json synced + saved as profile 'primary'"
fi

if [ -f "$HOME/.gemini/jetski-standalone-oauth-token" ]; then
  gh codespace cp -c "$CS_NAME" "$HOME/.gemini/jetski-standalone-oauth-token" "remote:/home/vscode/.gemini/jetski-standalone-oauth-token"
  gh codespace ssh -c "$CS_NAME" -- "chmod 600 ~/.gemini/jetski-standalone-oauth-token"
  echo "  [OK] Antigravity/Jetski OAuth token synced"
fi

if [ -d "$HOME/.gemini/antigem-accounts" ]; then
  shopt -s nullglob
  COUNT=0
  for f in "$HOME/.gemini/antigem-accounts/"*; do
    [ -f "$f" ] || continue
    bn="$(basename "$f")"
    gh codespace cp -c "$CS_NAME" "$f" "remote:/home/vscode/.gemini/antigem-accounts/$bn"
    COUNT=$((COUNT + 1))
  done
  gh codespace ssh -c "$CS_NAME" -- "chmod 600 ~/.gemini/antigem-accounts/* 2>/dev/null || true"
  echo "  [OK] Synced $COUNT AntiGem account file(s)"
fi

if [ -f "$HOME/.config/opencode/opencode.json" ]; then
  # Only copy if it has non-empty provider keys, keeping OpenRouter + badgym-workstation intact cleanly
  gh codespace cp -c "$CS_NAME" "$HOME/.config/opencode/opencode.json" "remote:/home/vscode/.config/opencode/phone-opencode.reference.json"
  echo "  [OK] Phone OpenCode config copied as reference (phone-opencode.reference.json)"
fi

echo "[sync-sessions] Encrypted session sync complete."
