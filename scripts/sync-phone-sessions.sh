#!/usr/bin/env bash
# Encrypted SSH Direct Sync: Phone Termux local AI sessions, chats, memory & auth
# -> GitHub Codespace $HOME (never commits secrets or personal chats to Git).
set -euo pipefail

CS_NAME="${BADGYM_CODESPACE_NAME:-glowing-funicular-6v4j7vvwgxq6fx54p}"
STAGE="$(mktemp -d "${TMPDIR:-/tmp}/badgym-sync.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT

echo "[sync-sessions] 1/5 Preparing safe SQLite snapshots (Codex + OpenCode + Antigravity summaries)..."
mkdir -p "$STAGE/home/.codex" "$STAGE/home/.local/share/opencode" "$STAGE/home/.config/opencode" \
         "$STAGE/home/.gemini/antigravity-ide" "$STAGE/home/.antigem" "$STAGE/home/.claude"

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

# Auth & config files
[ -f "$HOME/.codex/auth.json" ] && cp -f "$HOME/.codex/auth.json" "$STAGE/home/.codex/auth.json"
[ -f "$HOME/.codex/session_index.jsonl" ] && cp -f "$HOME/.codex/session_index.jsonl" "$STAGE/home/.codex/session_index.jsonl"
[ -f "$HOME/.codex/models_cache.json" ] && cp -f "$HOME/.codex/models_cache.json" "$STAGE/home/.codex/models_cache.json"
[ -f "$HOME/.gemini/jetski-standalone-oauth-token" ] && cp -f "$HOME/.gemini/jetski-standalone-oauth-token" "$STAGE/home/.gemini/jetski-standalone-oauth-token"
if [ -d "$HOME/.gemini/antigem-accounts" ]; then
  mkdir -p "$STAGE/home/.gemini/antigem-accounts"
  cp -rf "$HOME/.gemini/antigem-accounts/." "$STAGE/home/.gemini/antigem-accounts/" 2>/dev/null || true
fi

# Codex DBs + sessions
for db in state_5.sqlite thread_history_1.sqlite memories_1.sqlite goals_1.sqlite; do
  backup_sqlite "$HOME/.codex/$db" "$STAGE/home/.codex/$db"
done
if [ -d "$HOME/.codex/sessions" ]; then
  cp -rf "$HOME/.codex/sessions" "$STAGE/home/.codex/sessions"
fi

# OpenCode / OpenRouter DB + configs
backup_sqlite "$HOME/.local/share/opencode/opencode.db" "$STAGE/home/.local/share/opencode/opencode.db"
for sub in repos shell snapshot; do
  [ -d "$HOME/.local/share/opencode/$sub" ] && cp -rf "$HOME/.local/share/opencode/$sub" "$STAGE/home/.local/share/opencode/$sub"
done
[ -f "$HOME/.config/opencode/opencode.json" ] && cp -f "$HOME/.config/opencode/opencode.json" "$STAGE/home/.config/opencode/opencode.json"
[ -f "$HOME/.config/opencode/service.json" ] && cp -f "$HOME/.config/opencode/service.json" "$STAGE/home/.config/opencode/service.json"

# Claude sessions & auth
[ -f "$HOME/.claude.json" ] && cp -f "$HOME/.claude.json" "$STAGE/home/.claude.json"
for sub in sessions backups plugins; do
  [ -d "$HOME/.claude/$sub" ] && cp -rf "$HOME/.claude/$sub" "$STAGE/home/.claude/$sub"
done

# AntiGem memory, projects, teams & history
for sub in memory studio_context_history teams uploads; do
  [ -d "$HOME/.antigem/$sub" ] && cp -rf "$HOME/.antigem/$sub" "$STAGE/home/.antigem/$sub"
done
[ -f "$HOME/.antigem/studio_copilot_session.json" ] && cp -f "$HOME/.antigem/studio_copilot_session.json" "$STAGE/home/.antigem/studio_copilot_session.json"
printf '[{"name": "productionreadymembercard", "path": "/workspaces/productionreadymembercard"}]\n' > "$STAGE/home/.antigem/projects.json"

# Antigravity / AntiGem 151 conversations + lightweight brain transcripts/artifacts (excludes heavy user media uploads & scratch)
echo "[sync-sessions] 2/5 Packing Antigravity conversations, summaries & brain transcripts..."
AG_DST="$STAGE/home/.gemini/antigravity-ide"
AG_SRC="$HOME/.gemini/antigravity-cli"
backup_sqlite "$AG_SRC/conversation_summaries.db" "$AG_DST/conversation_summaries.db"
for item in agyhub_summaries_proto.pb antigravity_state.pbtxt jetski_state.pbtxt; do
  [ -f "$AG_SRC/$item" ] && cp -f "$AG_SRC/$item" "$AG_DST/$item"
done
for dir in conversations voice_chats annotations implicit; do
  [ -d "$AG_SRC/$dir" ] && cp -rf "$AG_SRC/$dir" "$AG_DST/$dir"
done
if [ -d "$AG_SRC/brain" ]; then
  (cd "$AG_SRC" && tar -cf - --exclude='*/.user_uploaded/*' --exclude='tempmediaStorage' --exclude='*/.system_generated/logs' --exclude='*/scratch' brain) | (cd "$AG_DST" && tar -xf -)
fi

echo "[sync-sessions] 3/5 Cleaning stale cloud build cache & streaming archive to $CS_NAME..."
du -sh "$STAGE/home"
tar -C "$STAGE/home" -czf - . | gh codespace ssh -c "$CS_NAME" -- '
  export PATH="$HOME/.npm-global/bin:$HOME/.local/bin:$PATH"
  rm -rf /workspaces/productionreadymembercard/build/app/outputs /workspaces/productionreadymembercard/build/linux ~/.cache/pip ~/.gradle/caches/build-cache-* 2>/dev/null || true
  pkill -f "antigem" >/dev/null 2>&1 || true
  sleep 1
  tar -C "$HOME" -xzf -
  chmod 700 ~/.codex ~/.codex/profiles ~/.gemini ~/.gemini/antigem-accounts ~/.antigem 2>/dev/null || true
  [ -f ~/.codex/auth.json ] && { mkdir -p ~/.codex/profiles && chmod 600 ~/.codex/auth.json && cp -f ~/.codex/auth.json ~/.codex/profiles/primary.json && chmod 600 ~/.codex/profiles/primary.json; }
  [ -f ~/.gemini/jetski-standalone-oauth-token ] && chmod 600 ~/.gemini/jetski-standalone-oauth-token
  chmod 600 ~/.gemini/antigem-accounts/* ~/.config/opencode/* ~/.claude.json 2>/dev/null || true
  if [ -d ~/.gemini/antigravity-ide/conversations ]; then
    ln -sfn ~/.gemini/antigravity-ide/conversations ~/.gemini/antigravity-cli/conversations
    ln -sfn ~/.gemini/antigravity-ide/brain ~/.gemini/antigravity-cli/brain
    ln -sfn ~/.gemini/antigravity-ide/conversation_summaries.db ~/.gemini/antigravity-cli/conversation_summaries.db
  fi
  echo "[remote] Conversations synced: $(ls -1 ~/.gemini/antigravity-ide/conversations 2>/dev/null | wc -l)"
  echo "[remote] OpenCode DB size: $(ls -lh ~/.local/share/opencode/opencode.db 2>/dev/null | awk "{print \$5}")"
  echo "[remote] Codex sessions count: $(find ~/.codex/sessions -type f 2>/dev/null | wc -l)"
  df -h /
'

echo "[sync-sessions] 4/5 Syncing GitHub CLI token, ALL 33 branches, & 96+ skills..."
if command -v gh >/dev/null 2>&1 && gh auth token >/dev/null 2>&1; then
  gh auth token | gh codespace ssh -c "$CS_NAME" -- 'env -u GITHUB_TOKEN -u GH_TOKEN gh auth login --with-token >/dev/null 2>&1 && env -u GITHUB_TOKEN -u GH_TOKEN gh auth status 2>&1 | head -n 3'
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

echo "[sync-sessions] 5/5 Restarting Cloud Studio & AntiGem Web (:1270) cleanly..."
gh codespace ssh -c "$CS_NAME" -- 'cd /workspaces/productionreadymembercard && bash scripts/start-cloud-studio.sh --restart >/dev/null 2>&1; sleep 2; python3 monitoring/telemetry_sync.py --state Available'
echo "[sync-sessions] DONE!"
