#!/usr/bin/env bash
# Encrypted SSH Direct Sync: Phone Termux local AI sessions, chats, memory & auth
# -> GitHub Codespace $HOME (streams directly over SSH; minimal phone $TMPDIR usage).
set -euo pipefail

CS_NAME="${BADGYM_CODESPACE_NAME:-glowing-funicular-6v4j7vvwgxq6fx54p}"
STAGE="$(mktemp -d "${TMPDIR:-/tmp}/badgym-sync.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT

backup_sqlite() {
  local src="$1" dst="$2"
  if [ -f "$src" ]; then
    if command -v sqlite3 >/dev/null 2>&1; then
      sqlite3 "$src" ".timeout 5000" ".backup '$dst'" 2>/dev/null || cp -f "$src" "$dst"
    else
      cp -f "$src" "$dst"
    fi
  fi
}

echo "[sync-sessions] 0/5 Ensuring Codespace $CS_NAME is Available..."
gh api -X POST "/user/codespaces/$CS_NAME/start" >/dev/null 2>&1 || true
for _i in $(seq 1 24); do
  _st="$(gh api "/user/codespaces/$CS_NAME" --jq '.state' 2>/dev/null || echo 'Unknown')"
  if [ "$_st" = "Available" ]; then break; fi
  sleep 3
done
sleep 4

echo "[sync-sessions] 1/5 Preparing Codespace disk space & pulling latest branch..."
gh codespace ssh -c "$CS_NAME" -- '
  export PATH="$HOME/.npm-global/bin:$HOME/.local/bin:$PATH"
  cd /workspaces/productionreadymembercard
  git fetch origin grok/purple-neon-member-dashboard >/dev/null 2>&1 || true
  git checkout -B grok/purple-neon-member-dashboard origin/grok/purple-neon-member-dashboard >/dev/null 2>&1 || true
  rm -rf build .workstation/builds/*.apk ~/.cache/pip ~/.gradle/caches/build-cache-* 2>/dev/null || true
  pkill -f "[a]ntigem" >/dev/null 2>&1 || true
  df -h /
'

echo "[sync-sessions] 2/5 Streaming SQLite DBs (Codex + OpenCode/OpenRouter + Antigravity summaries) + Auth..."
mkdir -p "$STAGE/.codex" "$STAGE/.local/share/opencode" "$STAGE/.gemini/antigravity-ide" "$STAGE/.antigem"
backup_sqlite "$HOME/.local/share/opencode/opencode.db" "$STAGE/.local/share/opencode/opencode.db"
backup_sqlite "$HOME/.gemini/antigravity-cli/conversation_summaries.db" "$STAGE/.gemini/antigravity-ide/conversation_summaries.db"
for db in state_5.sqlite thread_history_1.sqlite memories_1.sqlite goals_1.sqlite; do
  backup_sqlite "$HOME/.codex/$db" "$STAGE/.codex/$db"
done
printf '[{"name": "productionreadymembercard", "path": "/workspaces/productionreadymembercard"}]\n' > "$STAGE/.antigem/projects.json"

tar -C "$STAGE" -czf - . | gh codespace ssh -c "$CS_NAME" -- 'tar -C "$HOME" -xzf -'
rm -rf "$STAGE"/*

echo "[sync-sessions] 3/5 Streaming auth, config, Claude, Codex sessions, OpenCode & AntiGem memory..."
AUTH_ITEMS=()
for f in \
  ".codex/auth.json" \
  ".codex/session_index.jsonl" \
  ".codex/models_cache.json" \
  ".codex/sessions" \
  ".config/opencode" \
  ".local/share/opencode/repos" \
  ".local/share/opencode/shell" \
  ".local/share/opencode/snapshot" \
  ".gemini/jetski-standalone-oauth-token" \
  ".gemini/antigem-accounts" \
  ".claude.json" \
  ".claude/sessions" \
  ".claude/backups" \
  ".claude/plugins" \
  ".antigem/memory" \
  ".antigem/studio_context_history" \
  ".antigem/teams" \
  ".antigem/studio_copilot_session.json"
do
  [ -e "$HOME/$f" ] && AUTH_ITEMS+=("$f")
done

if [ "${#AUTH_ITEMS[@]}" -gt 0 ]; then
  tar -C "$HOME" -czf - "${AUTH_ITEMS[@]}" | gh codespace ssh -c "$CS_NAME" -- '
    tar -C "$HOME" -xzf -
    chmod 700 ~/.codex ~/.gemini ~/.gemini/antigem-accounts ~/.antigem 2>/dev/null || true
    [ -f ~/.codex/auth.json ] && { mkdir -p ~/.codex/profiles && chmod 600 ~/.codex/auth.json && cp -f ~/.codex/auth.json ~/.codex/profiles/primary.json && chmod 600 ~/.codex/profiles/primary.json; }
    [ -f ~/.gemini/jetski-standalone-oauth-token ] && chmod 600 ~/.gemini/jetski-standalone-oauth-token
    chmod 600 ~/.gemini/antigem-accounts/* ~/.config/opencode/* ~/.claude.json 2>/dev/null || true
  '
fi

echo "[sync-sessions] 4/5 Streaming all 151 Antigravity/AntiGem chats + brain artifacts directly..."
AG_SRC="$HOME/.gemini/antigravity-cli"
AG_ITEMS=()
for item in conversations voice_chats annotations implicit agyhub_summaries_proto.pb antigravity_state.pbtxt jetski_state.pbtxt; do
  [ -e "$AG_SRC/$item" ] && AG_ITEMS+=("$item")
done
[ -d "$AG_SRC/brain" ] && AG_ITEMS+=("brain")

if [ "${#AG_ITEMS[@]}" -gt 0 ]; then
  (tar -C "$AG_SRC" \
    --ignore-failed-read \
    --warning=no-file-changed \
    --exclude='brain/*/.user_uploaded/*' \
    --exclude='brain/tempmediaStorage' \
    --exclude='brain/*/.system_generated/logs' \
    --exclude='brain/*/scratch' \
    -czf - "${AG_ITEMS[@]}" || [ $? -eq 1 ]) | gh codespace ssh -c "$CS_NAME" -- '
      mkdir -p ~/.gemini/antigravity-ide ~/.gemini/antigravity-cli
      tar -C ~/.gemini/antigravity-ide -xzf -
      ln -sfn ~/.gemini/antigravity-ide/conversations ~/.gemini/antigravity-cli/conversations
      ln -sfn ~/.gemini/antigravity-ide/brain ~/.gemini/antigravity-cli/brain
      ln -sfn ~/.gemini/antigravity-ide/conversation_summaries.db ~/.gemini/antigravity-cli/conversation_summaries.db
      echo "[remote] Conversations synced: $(ls -1 ~/.gemini/antigravity-ide/conversations 2>/dev/null | wc -l)"
      echo "[remote] Codex sessions: $(find ~/.codex/sessions -type f 2>/dev/null | wc -l)"
      echo "[remote] OpenCode DB: $(ls -lh ~/.local/share/opencode/opencode.db 2>/dev/null | awk "{print \$5}")"
    '
fi

echo "[sync-sessions] 5/5 Syncing GitHub token, ALL 33 branches, 96+ skills & starting AntiGem Web (:1270)..."
if command -v gh >/dev/null 2>&1 && gh auth token >/dev/null 2>&1; then
  gh auth token | gh codespace ssh -c "$CS_NAME" -- 'env -u GITHUB_TOKEN -u GH_TOKEN gh auth login --with-token >/dev/null 2>&1 || true'
fi
gh codespace ssh -c "$CS_NAME" -- '
  cd /workspaces/productionreadymembercard
  git config remote.origin.fetch "+refs/heads/*:refs/remotes/origin/*"
  git fetch --all --prune --quiet
  cur_br="$(git branch --show-current)"
  for b in $(git for-each-ref --format="%(refname:short)" refs/remotes/origin | grep -v "origin/HEAD"); do
    lb="${b#origin/}"
    if [ "$lb" != "$cur_br" ]; then
      git branch -f "$lb" "$b" >/dev/null 2>&1 || true
    fi
  done
  echo "[remote] Local branches synced: $(git branch | wc -l)"
'

SKILL_PATHS=()
[ -d "$HOME/.gemini/config/plugins" ] && SKILL_PATHS+=(".gemini/config/plugins")
[ -d "$HOME/.gemini/antigravity-cli/skills" ] && SKILL_PATHS+=(".gemini/antigravity-cli/skills")
if [ "${#SKILL_PATHS[@]}" -gt 0 ]; then
  tar -C "$HOME" -czf - "${SKILL_PATHS[@]}" | gh codespace ssh -c "$CS_NAME" -- '
    mkdir -p ~/.gemini/antigravity/skills ~/.codex/skills
    tar -C "$HOME" -xzf -
    for sk in /workspaces/productionreadymembercard/.agents/skills/* ~/.gemini/config/plugins/*/skills/* ~/.gemini/antigravity-cli/skills/*; do
      [ -d "$sk" ] || continue
      ln -sfn "$sk" "$HOME/.gemini/antigravity/skills/$(basename "$sk")"
      ln -sfn "$sk" "$HOME/.codex/skills/$(basename "$sk")"
    done
    echo "[remote] Synced skills: $(ls -1 ~/.gemini/antigravity/skills | wc -l)"
  '
fi

gh codespace ssh -c "$CS_NAME" -- 'cd /workspaces/productionreadymembercard && bash scripts/start-cloud-studio.sh --restart >/dev/null 2>&1; sleep 2; df -h /; python3 monitoring/telemetry_sync.py --state Available'
echo "[sync-sessions] ALL DONE!"
