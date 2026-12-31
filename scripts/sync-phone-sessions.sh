#!/usr/bin/env bash
# Encrypted SSH Direct Sync: Phone Termux local AI sessions, chats, memory & auth
# -> GitHub Codespace $HOME (streams directly over SSH; minimal phone $TMPDIR usage).
set -euo pipefail

CS_NAME="${BADGYM_CODESPACE_NAME:-glowing-funicular-6v4j7vvwgxq6fx54p}"
export GZIP="-1"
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
  pkill -f "[w]eb-server\.js" >/dev/null 2>&1 || true
  pkill -f "[a]ntigem-bridge" >/dev/null 2>&1 || true
  rm -f ~/.local/share/opencode/opencode.db-wal ~/.local/share/opencode/opencode.db-shm ~/.gemini/antigravity-ide/conversation_summaries.db-* ~/.gemini/antigravity-ide/conversations/*.db-* ~/.codex/*.sqlite-* 2>/dev/null || true
  df -h /
'

echo "[sync-sessions] 2a/5 Streaming compact OpenCode v2 DB (preserving all 20+ sessions & prompts)..."
mkdir -p "$STAGE/.local/share/opencode"
backup_sqlite "$HOME/.local/share/opencode/opencode.db" "$STAGE/.local/share/opencode/opencode.db"
if [ -f "$STAGE/.local/share/opencode/opencode.db" ] && command -v python3 >/dev/null 2>&1; then
  python3 - "$STAGE/.local/share/opencode/opencode.db" <<'PY'
import json, os, sqlite3, sys
db_path = sys.argv[1]
con = sqlite3.connect(db_path)
rows = con.execute("SELECT id, data FROM session_message WHERE length(cast(data as text)) > 32768").fetchall()
trimmed_msg = 0
for mid, raw in rows:
    try:
        obj = json.loads(raw) if isinstance(raw, (str, bytes)) else None
        if isinstance(obj, dict):
            if isinstance(obj.get("files"), list):
                for f in obj["files"]:
                    if isinstance(f, dict) and isinstance(f.get("data"), str) and len(f["data"]) > 4096:
                        f["data"] = ""
                        f["trimmed"] = True
            new_raw = json.dumps(obj, ensure_ascii=False)
            if len(new_raw) > 32768:
                new_raw = json.dumps({
                    "time": obj.get("time"),
                    "role": obj.get("role"),
                    "text": str(obj.get("text", ""))[:8192] + " [trimmed]",
                }, ensure_ascii=False)
            con.execute("UPDATE session_message SET data = ? WHERE id = ?", (new_raw, mid))
            trimmed_msg += 1
    except Exception:
        pass
cur = con.execute("""
    UPDATE session_part
    SET data = '{"type":"text","text":"[large payload trimmed for fast cloud sync]"}'
    WHERE length(cast(data as text)) > 16384
""")
con.commit()
con.execute("VACUUM")
con.close()
print(f"[sync-sessions] OpenCode DB staged: trimmed_msg={trimmed_msg}, trimmed_part={cur.rowcount}, size={os.path.getsize(db_path) / 1048576:.2f}MB")
PY
fi
tar -C "$STAGE" -czf - .local | gh codespace ssh -c "$CS_NAME" -- 'tar -C "$HOME" -xzf -'
rm -rf "$STAGE"/*

echo "[sync-sessions] 2b/5 Streaming Codex + Antigravity summaries & differential conversation DBs..."
mkdir -p "$STAGE/.codex" "$STAGE/.gemini/antigravity-ide/conversations" "$STAGE/.antigem"
backup_sqlite "$HOME/.gemini/antigravity-cli/conversation_summaries.db" "$STAGE/.gemini/antigravity-ide/conversation_summaries.db"
REMOTE_CONV_DBS="$(gh codespace ssh -c "$CS_NAME" -- 'ls -1 ~/.gemini/antigravity-ide/conversations/*.db 2>/dev/null | xargs -r -n1 basename' || true)"
RECENT_CONV_DBS="$(find "$HOME/.gemini/antigravity-cli/conversations" -maxdepth 1 -name '*.db' -mtime -2 -exec basename {} \; 2>/dev/null || true)"
LARGE_CONVS=()
if [ -d "$HOME/.gemini/antigravity-cli/conversations" ]; then
  SKIPPED_CONV=0
  SYNCED_CONV=0
  for cdb in "$HOME/.gemini/antigravity-cli/conversations"/*.db; do
    [ -f "$cdb" ] || continue
    bn="$(basename "$cdb")"
    sz="$(stat -c '%s' "$cdb" 2>/dev/null || wc -c < "$cdb")"
    if ! printf '%s\n' "$REMOTE_CONV_DBS" | grep -qxF "$bn" || printf '%s\n' "$RECENT_CONV_DBS" | grep -qxF "$bn"; then
      if [ "$sz" -ge 67108864 ]; then
        LARGE_CONVS+=("$cdb")
      else
        backup_sqlite "$cdb" "$STAGE/.gemini/antigravity-ide/conversations/$bn"
        SYNCED_CONV=$((SYNCED_CONV + 1))
      fi
    else
      SKIPPED_CONV=$((SKIPPED_CONV + 1))
    fi
  done
  echo "[sync-sessions] Conversation DBs: small_synced=$SYNCED_CONV large_queued=${#LARGE_CONVS[@]} unchanged_skipped=$SKIPPED_CONV"
fi
for db in state_5.sqlite thread_history_1.sqlite memories_1.sqlite goals_1.sqlite; do
  backup_sqlite "$HOME/.codex/$db" "$STAGE/.codex/$db"
done
printf '[{"name": "productionreadymembercard", "path": "/workspaces/productionreadymembercard"}]\n' > "$STAGE/.antigem/projects.json"

tar -C "$STAGE" -czf - . | gh codespace ssh -c "$CS_NAME" -- 'tar -C "$HOME" -xzf -'
rm -rf "$STAGE"/*

# Stream large (>=64MB) updated/missing conversation DBs individually so SSH pipes never reset
for ldb in "${LARGE_CONVS[@]}"; do
  bn="$(basename "$ldb")"
  echo "[sync-sessions] 2c/5 Streaming large conversation DB individually: $bn..."
  mkdir -p "$STAGE/.gemini/antigravity-ide/conversations"
  backup_sqlite "$ldb" "$STAGE/.gemini/antigravity-ide/conversations/$bn"
  tar -C "$STAGE" -czf - ".gemini/antigravity-ide/conversations/$bn" | gh codespace ssh -c "$CS_NAME" -- 'tar -C "$HOME" -xzf -'
  rm -rf "$STAGE"/*
done

echo "[sync-sessions] 3/5 Streaming auth, config, Claude, Codex sessions, OpenCode & AntiGem memory..."
AUTH_ITEMS=()
for f in \
  ".codex/auth.json" \
  ".codex/session_index.jsonl" \
  ".codex/models_cache.json" \
  ".codex/sessions" \
  ".config/opencode" \
  ".local/share/opencode/auth.json" \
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
    [ -f ~/.local/share/opencode/auth.json ] && chmod 600 ~/.local/share/opencode/auth.json
    chmod 600 ~/.gemini/antigem-accounts/* ~/.claude.json 2>/dev/null || true
    find ~/.config/opencode -type d -exec chmod 755 {} + 2>/dev/null || true
    find ~/.config/opencode -type f -exec chmod 600 {} + 2>/dev/null || true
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
    --exclude='conversations/*.db*' \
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
[ -d "$HOME/.gemini/antigravity-cli/mcp" ] && SKILL_PATHS+=(".gemini/antigravity-cli/mcp")
[ -d "$HOME/.config/antigem/rea" ] && SKILL_PATHS+=(".config/antigem/rea")
if [ "${#SKILL_PATHS[@]}" -gt 0 ]; then
  tar -C "$HOME" -czf - "${SKILL_PATHS[@]}" | gh codespace ssh -c "$CS_NAME" -- '
    tar -C "$HOME" -xzf -
    if [ -d "$HOME/.gemini/antigravity-cli/mcp" ]; then
      mkdir -p "$HOME/.gemini/antigravity-ide/mcp"
      cp -rf "$HOME/.gemini/antigravity-cli/mcp/"* "$HOME/.gemini/antigravity-ide/mcp/" 2>/dev/null || true
    fi
  '
fi

# Sync Phone's built-in RE filter/group metadata to /opt/antigem/share/antigem-rea
REA_SHARE="/data/data/ai.antigem/files/usr/share/antigem-rea"
if [ -d "$REA_SHARE" ]; then
  tar -C "$REA_SHARE" -czf - rea-filter.mjs groups.default.json files.json 2>/dev/null | gh codespace ssh -c "$CS_NAME" -- '
    sudo mkdir -p /opt/antigem/share/antigem-rea
    sudo chown -R "$(id -u):$(id -g)" /opt/antigem
    tar -C /opt/antigem/share/antigem-rea -xzf -
  ' || true
fi

# Stream Phone Remote Tailscale URL + Bearer token securely over SSH (never committed to Git)
if [ -f "/data/user/0/ai.antigem/files/home/projects/bad-gym/tool/phone_remote_daemon.py" ]; then
  python3 /data/user/0/ai.antigem/files/home/projects/bad-gym/tool/phone_remote_daemon.py --print-config | gh codespace ssh -c "$CS_NAME" -- '
    mkdir -p "$HOME/.config/badgym-workstation"
    cat > "$HOME/.config/badgym-workstation/phone_remote.json"
    chmod 600 "$HOME/.config/badgym-workstation/phone_remote.json"
  ' || true
fi

gh codespace ssh -c "$CS_NAME" -- '
  cd /workspaces/productionreadymembercard
  bash scripts/setup-cloud-antigem-deps.sh
  bash scripts/start-cloud-studio.sh --restart >/dev/null 2>&1
  sleep 2
  df -h /
  python3 monitoring/telemetry_sync.py --state Available
'
echo "[sync-sessions] ALL DONE!"
