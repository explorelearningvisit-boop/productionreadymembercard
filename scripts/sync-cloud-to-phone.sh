#!/usr/bin/env bash
# Lightweight Cloud -> Phone Drawer & Context Sync (run explicitly or on Wi-Fi).
# Pulls updated summaries, brain artifacts, memory, and <32MB changed conversation DBs
# from Codespace back into Phone ~/.gemini/antigravity-cli so Mobile AntiGem Drawer stays in sync
# without wasting mobile internet on huge blobs.
set -euo pipefail

CS_NAME="${BADGYM_CODESPACE_NAME:-glowing-funicular-6v4j7vvwgxq6fx54p}"
export GZIP="-1"

_st="$(gh api "/user/codespaces/$CS_NAME" --jq '.state' 2>/dev/null || echo 'Unknown')"
if [ "$_st" != "Available" ]; then
  echo "[sync-cloud-to-phone] Codespace $CS_NAME is $_st (not Available); pulling GitHub handoff only."
  git pull --ff-only origin "$(git branch --show-current)" 2>/dev/null || true
  exit 0
fi

echo "[sync-cloud-to-phone] Pulling compact summaries, brain artifacts, memory & <32MB recent DBs from $CS_NAME..."
gh codespace ssh -c "$CS_NAME" -- '
  STAGE="$(mktemp -d /tmp/cloud-to-phone.XXXXXX)"
  trap "rm -rf $STAGE" EXIT
  mkdir -p "$STAGE/.gemini/antigravity-cli/conversations" "$STAGE/.antigem/memory" "$STAGE/.codex"
  [ -f ~/.gemini/antigravity-ide/conversation_summaries.db ] && \
    sqlite3 ~/.gemini/antigravity-ide/conversation_summaries.db ".backup '\''$STAGE/.gemini/antigravity-cli/conversation_summaries.db'\''" 2>/dev/null || true
  for f in ~/.gemini/antigravity-ide/conversations/*.db; do
    [ -f "$f" ] || continue
    sz="$(stat -c "%s" "$f" 2>/dev/null || echo 0)"
    if [ "$sz" -gt 0 ] && [ "$sz" -lt 33554432 ]; then
      # Only recently modified in last 2 days
      if [ -n "$(find "$f" -mtime -2 2>/dev/null)" ]; then
        sqlite3 "$f" ".backup '\''$STAGE/.gemini/antigravity-cli/conversations/$(basename "$f")'\''" 2>/dev/null || true
      fi
    fi
  done
  [ -d ~/.antigem/memory ] && cp -rf ~/.antigem/memory/* "$STAGE/.antigem/memory/" 2>/dev/null || true
  [ -f ~/.codex/session_index.jsonl ] && cp -f ~/.codex/session_index.jsonl "$STAGE/.codex/" 2>/dev/null || true
  tar -C "$STAGE" -czf - .
' | tar -C "$HOME" -xzf -

git pull --ff-only origin "$(git branch --show-current)" 2>/dev/null || true
echo "[sync-cloud-to-phone] Done! Mobile AntiGem Drawer & memory are now synced with Cloud."
