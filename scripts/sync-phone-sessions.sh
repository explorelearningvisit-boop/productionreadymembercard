#!/usr/bin/env bash
# Encrypted SSH Direct Sync: Phone Termux local AI sessions -> GitHub Codespace $HOME
# Streams directly over encrypted `gh codespace ssh` tar pipe (never commits secrets to Git).
set -euo pipefail

CS_NAME="${BADGYM_CODESPACE_NAME:-glowing-funicular-6v4j7vvwgxq6fx54p}"
echo "[sync-sessions] Packing phone AI session files for encrypted SSH transfer -> $CS_NAME"

FILES=()
[ -f "$HOME/.codex/auth.json" ] && FILES+=(".codex/auth.json")
[ -f "$HOME/.codex/state_5.sqlite" ] && FILES+=(".codex/state_5.sqlite")
[ -f "$HOME/.codex/session_index.jsonl" ] && FILES+=(".codex/session_index.jsonl")
[ -f "$HOME/.gemini/jetski-standalone-oauth-token" ] && FILES+=(".gemini/jetski-standalone-oauth-token")
if [ -d "$HOME/.gemini/antigem-accounts" ]; then
  while IFS= read -r rel; do
    [ -n "$rel" ] && FILES+=("$rel")
  done < <(cd "$HOME" && find .gemini/antigem-accounts -maxdepth 2 -type f 2>/dev/null)
fi

if [ "${#FILES[@]}" -gt 0 ]; then
  tar -C "$HOME" -czf - "${FILES[@]}" | gh codespace ssh -c "$CS_NAME" -- '
    mkdir -p ~/.codex/profiles ~/.gemini/antigem-accounts ~/.config/opencode
    tar -C "$HOME" -xzf -
    chmod 700 ~/.codex ~/.codex/profiles ~/.gemini ~/.gemini/antigem-accounts
    [ -f ~/.codex/auth.json ] && { chmod 600 ~/.codex/auth.json && cp -f ~/.codex/auth.json ~/.codex/profiles/primary.json && chmod 600 ~/.codex/profiles/primary.json; }
    [ -f ~/.gemini/jetski-standalone-oauth-token ] && chmod 600 ~/.gemini/jetski-standalone-oauth-token
    chmod 600 ~/.gemini/antigem-accounts/* 2>/dev/null || true
    echo "[remote] Synced session files cleanly into $HOME"
  '
  echo "  [OK] Synced ${#FILES[@]} session file(s) safely over encrypted SSH (Codex profile 'primary' ready)"
else
  echo "  [WARN] No phone session files found to sync"
fi

if [ -f "$HOME/.config/opencode/opencode.json" ]; then
  cat "$HOME/.config/opencode/opencode.json" | gh codespace ssh -c "$CS_NAME" -- 'mkdir -p ~/.config/opencode && cat > ~/.config/opencode/phone-opencode.reference.json && chmod 600 ~/.config/opencode/phone-opencode.reference.json'
  echo "  [OK] Phone OpenCode config synced to ~/.config/opencode/phone-opencode.reference.json"
fi

echo "[sync-sessions] Encrypted session sync complete."
