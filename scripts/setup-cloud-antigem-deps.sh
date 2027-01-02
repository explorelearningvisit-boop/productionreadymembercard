#!/usr/bin/env bash
# Cloud Workstation (Codespace Ubuntu 24.04) Complete AntiGem/IDE/RE/MCP Repair & Setup
# Fixes:
#   1. Non-interactive PATH symlinks (/usr/local/bin/flutter, dart, adb & ~/.opencode/bin/opencode)
#   2. Android phone path compatibility symlinks (/data/user/0/ai.antigem/files/home/.gemini -> ~/.gemini)
#   3. Reverse Engineering stack (rea-agents, apktool, jadx-headless-mcp, binwalk, rea-mcp)
#   4. Clean MCP configs across Antigravity (~/.gemini/config + ~/.gemini/antigravity), Codex, OpenCode
#   5. All 95+ skills symlinked across AGY, Claude, Codex, and OpenCode
#   6. Workspace path normalization in opencode.db, codex/state_5.sqlite, and ~/.claude/projects
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export PATH="$HOME/.npm-global/bin:$HOME/.local/bin:/opt/flutter/bin:/opt/android-sdk/platform-tools:$PATH"

echo "[cloud-deps] 1/5 Ensuring core binary symlinks (flutter, dart, adb, gradle, kotlin, chromium, opencode)..."
for bin_src in /usr/local/share/nvm/current/bin/node /usr/local/share/nvm/current/bin/npm /usr/local/share/nvm/current/bin/npx /opt/flutter/bin/flutter /opt/flutter/bin/dart /opt/android-sdk/platform-tools/adb /opt/gradle/bin/gradle /opt/kotlin/bin/kotlinc /opt/kotlin/bin/kotlin; do
  if [ -x "$bin_src" ]; then
    sudo ln -sfn "$bin_src" "/usr/local/bin/$(basename "$bin_src")"
  fi
done
CHROME_BIN="$(find "$HOME/.cache/ms-playwright" -maxdepth 4 -type f -name chrome 2>/dev/null | head -n 1 || true)"
if [ -n "$CHROME_BIN" ]; then
  sudo tee /usr/local/bin/chromium >/dev/null <<SH
#!/usr/bin/env bash
exec "${CHROME_BIN}" --no-sandbox --disable-dev-shm-usage --disable-gpu "\$@"
SH
  sudo chmod 755 /usr/local/bin/chromium
  sudo ln -sfn /usr/local/bin/chromium /usr/local/bin/chromium-browser
  sudo ln -sfn /usr/local/bin/chromium /usr/local/bin/google-chrome
  sudo ln -sfn /usr/local/bin/chromium /usr/local/bin/chrome
fi
OPENCODE_VER="2.4.3"
CUR_OC_VER="$("$HOME/.opencode/bin/opencode" --version 2>/dev/null | head -n 1 || true)"
if [[ "$CUR_OC_VER" != *"2.4."* && "$CUR_OC_VER" != *"2.5."* && "$CUR_OC_VER" != *"2.6."* ]]; then
  mkdir -p "$HOME/.opencode/bin"
  TMP_OC="$(mktemp -d)"
  if curl -fsSL --retry 3 "https://github.com/anomalyco/opencode/releases/download/v${OPENCODE_VER}/opencode-linux-x64.tar.gz" -o "$TMP_OC/oc.tgz"; then
    tar -C "$TMP_OC" -xzf "$TMP_OC/oc.tgz"
    OC_BIN="$(find "$TMP_OC" -type f -name opencode | head -n 1)"
    if [ -n "$OC_BIN" ]; then
      cp -f "$OC_BIN" "$HOME/.opencode/bin/opencode"
      chmod 755 "$HOME/.opencode/bin/opencode"
      sudo ln -sfn "$HOME/.opencode/bin/opencode" /usr/local/bin/opencode
    fi
  elif command -v opencode >/dev/null 2>&1; then
    ln -sfn "$(command -v opencode)" "$HOME/.opencode/bin/opencode"
  fi
  rm -rf "$TMP_OC"
fi
mkdir -p "$HOME/.local/bin"
for agent_cli in claude codex; do
  if [ -x "$HOME/.npm-global/bin/$agent_cli" ]; then
    ln -sfn "$HOME/.npm-global/bin/$agent_cli" "$HOME/.local/bin/$agent_cli"
  fi
done

# Resolve hardcoded phone media/workspace paths transparently on Cloud Ubuntu
sudo mkdir -p /data/user/0/ai.antigem/files/home/projects
sudo ln -sfn "$HOME/.gemini" /data/user/0/ai.antigem/files/home/.gemini
sudo ln -sfn "$ROOT" /data/user/0/ai.antigem/files/home/projects/bad-gym
mkdir -p "$HOME/projects"
ln -sfn "$ROOT" "$HOME/projects/bad-gym"

echo "[cloud-deps] 2/5 Installing Browser Desktop, DB/API CLIs, Audio & Reverse Engineering stack..."
NEED_APT=0
for pkg_cmd in binwalk Xvfb x11vnc websockify redis-cli parecord tmux xclip rg; do
  command -v "$pkg_cmd" >/dev/null 2>&1 || NEED_APT=1
done
[ ! -f /usr/share/novnc/vnc.html ] && NEED_APT=1
if [ "$NEED_APT" = "1" ]; then
  sudo apt-get update -qq
  sudo apt-get install -y -qq --no-install-recommends \
    binwalk unzip file xvfb fluxbox xterm x11vnc novnc websockify \
    sqlite3 postgresql-client redis-tools pulseaudio pulseaudio-utils alsa-utils \
    tmux xclip xsel xdg-utils ripgrep jq dnsutils netcat-openbsd >/dev/null
  sudo rm -rf /var/lib/apt/lists/*
fi
# Ensure Ubuntu sqlite3 takes precedence over /opt/android-sdk/platform-tools/sqlite3
[ -x /usr/bin/sqlite3 ] && sudo ln -sfn /usr/bin/sqlite3 /usr/local/bin/sqlite3

# Cloud Termux-replacement shims (/usr/local/bin) so Android/Termux scripts run seamlessly on Codespace
if [ ! -x /usr/local/bin/termux-notification ]; then
  sudo tee /usr/local/bin/termux-notification >/dev/null <<'SH'
#!/usr/bin/env python3
import os, sqlite3, sys, time
from pathlib import Path
args = sys.argv[1:]
msg = " ".join(args) if args else "notification"
db = Path("/workspaces/productionreadymembercard/.workstation/workstation.db")
if db.exists():
    try:
        with sqlite3.connect(str(db), timeout=3) as con:
            con.execute("INSERT INTO events (ts, category, level, message) VALUES (?, ?, ?, ?)", (time.time(), "termux_shim", "info", msg[:280]))
            con.commit()
    except Exception:
        pass
print(f"[cloud-termux-notification] {msg}")
SH
  sudo tee /usr/local/bin/termux-open >/dev/null <<'SH'
#!/usr/bin/env bash
TARGET="${1:-}"
[ -z "$TARGET" ] && exit 0
if [ -n "${DISPLAY:-}" ] && command -v xdg-open >/dev/null 2>&1; then
  nohup xdg-open "$TARGET" >/dev/null 2>&1 &
fi
echo "[cloud-termux-open] $TARGET"
SH
  sudo ln -sfn /usr/local/bin/termux-open /usr/local/bin/termux-open-url
  sudo tee /usr/local/bin/termux-clipboard-set >/dev/null <<'SH'
#!/usr/bin/env bash
DATA="$(cat)"
printf '%s' "$DATA" > "$HOME/.antigem/cloud_clipboard.txt" 2>/dev/null || true
if [ -n "${DISPLAY:-}" ] && command -v xclip >/dev/null 2>&1; then
  printf '%s' "$DATA" | xclip -selection clipboard >/dev/null 2>&1 || true
fi
SH
  sudo tee /usr/local/bin/termux-clipboard-get >/dev/null <<'SH'
#!/usr/bin/env bash
[ -f "$HOME/.antigem/cloud_clipboard.txt" ] && cat "$HOME/.antigem/cloud_clipboard.txt"
SH
  sudo tee /usr/local/bin/termux-toast >/dev/null <<'SH'
#!/usr/bin/env bash
echo "[cloud-termux-toast] $*"
SH
  sudo tee /usr/local/bin/termux-vibrate >/dev/null <<'SH'
#!/usr/bin/env bash
exit 0
SH
  sudo ln -sfn /usr/local/bin/termux-vibrate /usr/local/bin/termux-wake-lock
  sudo ln -sfn /usr/local/bin/termux-vibrate /usr/local/bin/termux-wake-unlock
  if ! command -v pkg >/dev/null 2>&1; then
    sudo tee /usr/local/bin/pkg >/dev/null <<'SH'
#!/usr/bin/env bash
sub="${1:-}"; shift || true
case "$sub" in
  install|in|add) sudo apt-get update -qq && sudo apt-get install -y -qq --no-install-recommends "$@" ;;
  update|up) sudo apt-get update -qq ;;
  upgrade) sudo apt-get update -qq && sudo apt-get upgrade -y -qq ;;
  *) echo "[cloud-pkg-shim] Unknown subcommand: $sub" >&2; exit 2 ;;
esac
SH
  fi
  sudo chmod 755 /usr/local/bin/termux-* /usr/local/bin/pkg 2>/dev/null || true
fi

# Start headless PulseAudio daemon with a virtual sink/source so audio probes do not error
if command -v pulseaudio >/dev/null 2>&1; then
  pulseaudio --check >/dev/null 2>&1 || pulseaudio --daemonize --exit-idle-time=-1 >/dev/null 2>&1 || true
  pactl list short sinks 2>/dev/null | grep -q antigem_sink || pactl load-module module-null-sink sink_name=antigem_sink >/dev/null 2>&1 || true
fi

# Register AntiGem Browser Bridge native messaging host for Chromium & Chrome
BRIDGE_BIN="$HOME/.antigem-web/app/bin/antigem-bridge-linux-x64"
if [ -x "$BRIDGE_BIN" ]; then
  mkdir -p "$HOME/.antigem/chrome" "$HOME/.antigem/run" "$HOME/.config/chromium/NativeMessagingHosts" "$HOME/.config/google-chrome/NativeMessagingHosts"
  cat > "$HOME/.antigem/chrome/antigem-native-host" <<SH
#!/bin/sh
exec "$BRIDGE_BIN" --native-host --socket "$HOME/.antigem/run/browser.sock" "\$@"
SH
  chmod 755 "$HOME/.antigem/chrome/antigem-native-host"
  cat > "$HOME/.config/chromium/NativeMessagingHosts/com.antigem.browser_bridge.json" <<JSON
{
  "name": "com.antigem.browser_bridge",
  "description": "AntiGem browser bridge (connects the AntiGem extension to AntiGem Web)",
  "path": "$HOME/.antigem/chrome/antigem-native-host",
  "type": "stdio",
  "allowed_origins": [
    "chrome-extension://kbdjcdlfeoijcchepbldpldeaeijgibi/"
  ]
}
JSON
  cp -f "$HOME/.config/chromium/NativeMessagingHosts/com.antigem.browser_bridge.json" \
        "$HOME/.config/google-chrome/NativeMessagingHosts/com.antigem.browser_bridge.json"
fi

if ! command -v chrome-devtools-mcp >/dev/null 2>&1; then
  npm install -g chrome-devtools-mcp@latest --no-fund --no-audit >/dev/null 2>&1 || true
fi
if [ "$(df -Pm / | awk 'NR==2{print $4}')" -gt 3500 ] && ! command -v firebase >/dev/null 2>&1; then
  npm install -g firebase-tools@latest --no-fund --no-audit >/dev/null 2>&1 || true
fi
npm cache clean --force >/dev/null 2>&1 || true

sudo tee /usr/local/bin/antigem-chrome-devtools-mcp >/dev/null <<'SH'
#!/usr/bin/env bash
export PATH="/usr/local/share/nvm/current/bin:/usr/local/bin:/home/vscode/.npm-global/bin:/usr/bin:/bin:$PATH"
if curl -sS http://127.0.0.1:9222/json/version >/dev/null 2>&1; then
  exec chrome-devtools-mcp --browserUrl=http://127.0.0.1:9222 "$@"
fi
exec chrome-devtools-mcp --headless --executablePath=/usr/local/bin/chromium --chromeArg=--no-sandbox "$@"
SH
sudo chmod 755 /usr/local/bin/antigem-chrome-devtools-mcp

sudo mkdir -p /opt/antigem/tools /opt/antigem/share/antigem-rea
sudo chown -R "$(id -u):$(id -g)" /opt/antigem

JADX_VER="0.7.1"
JADX_JAR="/opt/antigem/tools/jadx-headless-mcp-${JADX_VER}-all.jar"
if [ ! -f "$JADX_JAR" ]; then
  curl -fsSL --retry 3 -o "${JADX_JAR}.part" "https://github.com/1013503897/jadx-headless-mcp/releases/download/v${JADX_VER}/jadx-headless-mcp-${JADX_VER}-all.jar"
  mv -f "${JADX_JAR}.part" "$JADX_JAR"
fi

if [ ! -f /opt/antigem/tools/apktool.jar ]; then
  APKTOOL_VER="$(curl -fsSL https://api.github.com/repos/iBotPeaches/Apktool/releases/latest 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin)["tag_name"].lstrip("v"))' 2>/dev/null || echo 3.0.3)"
  curl -fsSL --retry 3 -o /opt/antigem/tools/apktool.jar.part "https://github.com/iBotPeaches/Apktool/releases/download/v${APKTOOL_VER}/apktool_${APKTOOL_VER}.jar"
  mv -f /opt/antigem/tools/apktool.jar.part /opt/antigem/tools/apktool.jar
fi
sudo tee /usr/local/bin/apktool >/dev/null <<'SH'
#!/bin/sh
exec java -jar /opt/antigem/tools/apktool.jar "$@"
SH
sudo chmod 755 /usr/local/bin/apktool

if ! command -v rea >/dev/null 2>&1; then
  npm install -g rea-agents@latest --no-fund --no-audit >/dev/null 2>&1 || true
fi

if [ -f /opt/antigem/share/antigem-rea/rea-filter.mjs ]; then
  sudo tee /usr/local/bin/rea-mcp >/dev/null <<'SH'
#!/usr/bin/env bash
set -euo pipefail
export HOME="${HOME:-/home/vscode}"
export PATH="/usr/local/share/nvm/current/bin:/usr/local/bin:/home/vscode/.npm-global/bin:/usr/bin:/bin:$PATH"
export REA_GROUPS="${REA_GROUPS:-all}"
export REA_MODE="${REA_MODE:-lazy}"
export REA_GROUPS_FILE="${REA_GROUPS_FILE:-$HOME/.config/antigem/rea/groups.json}"
export REA_JADX_MCP_JAR="/opt/antigem/tools/jadx-headless-mcp-0.7.1-all.jar"
export REA_APKTOOL_COMMAND="/usr/local/bin/apktool"
export REA_BINWALK_COMMAND="/usr/bin/binwalk"
export REA_ADB_PATH="/usr/local/bin/adb"
export REA_MCP_OUTPUT_SCHEMA_PROFILE="${REA_MCP_OUTPUT_SCHEMA_PROFILE:-off}"
exec /usr/local/bin/node /opt/antigem/share/antigem-rea/rea-filter.mjs "$@"
SH
  sudo chmod 755 /usr/local/bin/rea-mcp
fi

echo "[cloud-deps] 2b/5 Ensuring Python & Skill Node dependencies in Codespace..."
if [ -x /opt/workstation-venv/bin/pip ]; then
  /opt/workstation-venv/bin/pip install --quiet \
    numpy cairosvg aiohttp requests google-genai pydantic fastapi uvicorn httpx Pillow >/dev/null 2>&1 || true
fi
python3 -m pip install --user --break-system-packages --quiet \
  cairosvg aiohttp requests google-genai >/dev/null 2>&1 || true

for sk_dir in "$ROOT/.agents/skills/visualize" "$ROOT/.agents/skills/nano-banana-parallax/scripts"; do
  if [ -f "$sk_dir/package.json" ] && [ ! -d "$sk_dir/node_modules" ]; then
    (cd "$sk_dir" && (pnpm install --prod --ignore-scripts >/dev/null 2>&1 || npm install --omit=dev --no-fund --no-audit >/dev/null 2>&1)) || true
  fi
done
if [ -d "$ROOT/.agents/skills/scrolltide-ai-studio" ] && [ ! -d "$ROOT/.agents/skills/scrolltide-ai-studio/node_modules/puppeteer-core" ]; then
  (cd "$ROOT/.agents/skills/scrolltide-ai-studio" && npm install --no-save --no-fund --no-audit puppeteer-core >/dev/null 2>&1) || true
fi
if [ -d "$ROOT/.agents/skills/sprite-stacking" ] && [ ! -d "$ROOT/.agents/skills/sprite-stacking/node_modules/ply2d" ]; then
  (cd "$ROOT/.agents/skills/sprite-stacking" && npm install --no-save --no-fund --no-audit ply2d >/dev/null 2>&1) || true
fi
if [ -d "$ROOT/.agents/skills/cartoon-3d-short" ] && [ ! -d "$ROOT/.agents/skills/cartoon-3d-short/node_modules/three" ]; then
  (cd "$ROOT/.agents/skills/cartoon-3d-short" && npm install --no-save --no-fund --no-audit three zod >/dev/null 2>&1) || true
fi

echo "[cloud-deps] 3/5 Normalizing workspace paths & repairing OpenCode SQLite if needed..."
python3 - <<PY
import pathlib, shutil, sqlite3, subprocess, tempfile

ROOT = "${ROOT}"
PHONE_PATHS = (
    "/data/user/0/ai.antigem/files/home/projects/bad-gym",
    "/data/data/ai.antigem/files/home/projects/bad-gym",
    "/data/user/0/ai.antigem/files/home/projects",
    "/data/data/ai.antigem/files/home/projects",
)

# OpenCode SQLite (integrity check + WAL + directory normalization across v1/v2.4+ schemas)
oc = pathlib.Path.home() / ".local/share/opencode/opencode.db"
if oc.exists():
    try:
        chk = sqlite3.connect(f"file:{oc}?mode=ro", uri=True).execute("PRAGMA integrity_check").fetchall()
    except Exception:
        chk = [("corrupt",)]
    if chk != [("ok",)]:
        with tempfile.TemporaryDirectory(prefix="oc-fix-") as td:
            clean_db = pathlib.Path(td) / "clean.db"
            dump = subprocess.run(["/usr/bin/sqlite3", str(oc), ".dump"], capture_output=True)
            sql_text = dump.stdout.decode("utf-8", errors="replace").replace("ROLLBACK; -- due to errors", "COMMIT;")
            subprocess.run(["/usr/bin/sqlite3", str(clean_db)], input=sql_text.encode("utf-8"), capture_output=True)
            with sqlite3.connect(str(clean_db)) as c:
                if c.execute("PRAGMA integrity_check").fetchall() == [("ok",)]:
                    shutil.move(str(clean_db), str(oc))
                    for suf in ("-wal", "-shm"):
                        pathlib.Path(str(oc) + suf).unlink(missing_ok=True)
    con = sqlite3.connect(str(oc), timeout=10)
    try:
        con.execute("PRAGMA journal_mode=WAL")
    except Exception:
        pass
    for tbl, col in [
        ("project", "worktree"),
        ("project_directory", "directory"),
        ("workspace", "directory"),
        ("worktree", "directory"),
        ("session", "directory"),
        ("session_v2", "directory"),
    ]:
        try:
            for pp in PHONE_PATHS:
                con.execute(f"UPDATE {tbl} SET {col}=? WHERE {col}=?", (ROOT, pp))
        except Exception:
            pass
    con.commit()
    con.close()

# Codex SQLite
cs = pathlib.Path.home() / ".codex/state_5.sqlite"
if cs.exists():
    con = sqlite3.connect(str(cs))
    try:
        for pp in PHONE_PATHS:
            con.execute("UPDATE threads SET cwd=? WHERE cwd=?", (ROOT, pp))
        con.commit()
    except Exception:
        pass
    con.close()
PY

# Claude projects mapping
if [ -d "$HOME/.claude/projects/-data-user-0-ai-antigem-files-home-projects-bad-gym" ]; then
  ln -sfn "$HOME/.claude/projects/-data-user-0-ai-antigem-files-home-projects-bad-gym" \
    "$HOME/.claude/projects/-workspaces-productionreadymembercard"
fi

echo "[cloud-deps] 4/5 Writing clean Linux MCP configs & symlinking lean curated skills..."
SKILL_DIRS=(
  "$HOME/.gemini/antigravity/skills"
  "$HOME/.gemini/antigravity-ide/skills"
  "$HOME/.gemini/skills"
  "$HOME/.agents/skills"
  "$HOME/.codex/skills"
  "$HOME/.claude/skills"
  "$HOME/.config/opencode/skills"
)
mkdir -p "$HOME/.gemini/config" "$HOME/.gemini/antigravity" "${SKILL_DIRS[@]}"

chmod 755 "$HOME/.config/opencode" "$HOME/.config/opencode/skills" 2>/dev/null || true

should_link_skill() {
  local src="$1" name="$2"
  [ "${BADGYM_LINK_ALL_SKILLS:-0}" = "1" ] && return 0
  case "$src" in
    "$ROOT/.agents/skills/"*) return 0 ;;
  esac
  case "$name" in
    flutter-*|dart-*|android-*|chrome-*|a11y-debugging|modern-web-guidance|cookie-debugging|\
    debug-optimize-lcp|memory-leak-debugging|troubleshooting|firebase-firestore|firebase-auth-basics|\
    firebase-hosting-basics|firebase-crashlytics|firestore-rules-creation|gemini-api-dev|google-antigravity-sdk)
      return 0 ;;
  esac
  return 1
}

# Remove stale bloated symlinks unless full mode is requested; keeps source plugin files intact
if [ "${BADGYM_LINK_ALL_SKILLS:-0}" != "1" ]; then
  for d in "${SKILL_DIRS[@]}"; do
    for link in "$d"/*; do
      [ -L "$link" ] || continue
      lname="$(basename "$link")"
      ltarget="$(readlink "$link" 2>/dev/null || true)"
      if ! should_link_skill "$ltarget" "$lname"; then
        rm -f "$link"
      fi
    done
  done
fi

link_skill_all() {
  local src="$1" name="$2"
  should_link_skill "$src" "$name" || return 0
  for d in "${SKILL_DIRS[@]}"; do
    ln -sfn "$src" "$d/$name" 2>/dev/null || true
  done
}

for sk in "$ROOT/.agents/skills/"* "$HOME/.gemini/config/plugins/"*/skills/* "$HOME/.gemini/antigravity-cli/skills/"*; do
  [ -d "$sk" ] || continue
  link_skill_all "$sk" "$(basename "$sk")"
done

# Also register single-skill plugins where SKILL.md lives directly under <plugin>/skills/SKILL.md
for sm in "$HOME/.gemini/config/plugins/"*/skills/SKILL.md; do
  [ -f "$sm" ] || continue
  sdir="$(dirname "$sm")"
  sname="$(python3 -c 'import pathlib,re,sys; t=pathlib.Path(sys.argv[1]).read_text(errors="ignore"); m=re.search(r"^name:\s*([A-Za-z0-9._-]+)", t, re.M); print(m.group(1) if m else pathlib.Path(sys.argv[1]).parent.parent.name)' "$sm")"
  link_skill_all "$sdir" "$sname"
done

python3 - <<PY
import json, pathlib

ROOT = "${ROOT}"
HOME = pathlib.Path.home()
servers = {
    "dart-mcp": {
        "command": "/opt/flutter/bin/dart",
        "args": ["mcp-server"],
    },
    "badgym-workstation": {
        "command": "python3",
        "args": [f"{ROOT}/mcp/badgym_project_mcp.py"],
    },
    "phone-remote": {
        "command": "python3",
        "args": [f"{ROOT}/mcp/phone_remote_mcp.py"],
    },
    "chrome-devtools": {
        "command": "/usr/local/bin/antigem-chrome-devtools-mcp",
        "args": [],
    },
}
if pathlib.Path("/usr/local/bin/rea-mcp").exists():
    servers["rea"] = {
        "command": "/usr/local/bin/rea-mcp",
        "args": [],
        "env": {"REA_MODE": "lazy", "REA_GROUPS": "all"},
    }

for cfg_path in [
    HOME / ".gemini/config/mcp_config.json",
    HOME / ".gemini/antigravity/mcp_config.json",
]:
    existing = {}
    if cfg_path.exists() and cfg_path.stat().st_size > 0:
        try:
            existing = json.loads(cfg_path.read_text(encoding="utf-8"))
        except Exception:
            existing = {}
    cur = existing.get("mcpServers") or {}
    # Remove Android-only broken paths (/data/data/ai.antigem/...)
    cleaned = {
        k: v for k, v in cur.items()
        if "/data/data/ai.antigem" not in str(v.get("command", ""))
        and "/data/user/0/ai.antigem" not in str(v.get("command", ""))
    }
    cleaned.update(servers)
    existing["mcpServers"] = cleaned
    cfg_path.write_text(json.dumps(existing, indent=2) + "\n", encoding="utf-8")

# Merge into OpenCode config cleanly without wiping existing keys/providers
oc_cfg = HOME / ".config/opencode/opencode.json"
oc_data = {}
if oc_cfg.exists() and oc_cfg.stat().st_size > 0:
    try:
        oc_data = json.loads(oc_cfg.read_text(encoding="utf-8"))
    except Exception:
        oc_data = {}
oc_mcp = oc_data.setdefault("mcp", {})
oc_mcp.pop("servers", None)
for name, spec in servers.items():
    oc_mcp[name] = {
        "type": "local",
        "command": [spec["command"], *spec.get("args", [])],
        **({"environment": spec["env"]} if spec.get("env") else {}),
        "enabled": True,
    }
oc_cfg.write_text(json.dumps(oc_data, indent=2) + "\n", encoding="utf-8")
PY

echo "[cloud-deps] 5/5 Verifying MCPs, skills & applying Cloud Web perf/UX patch..."
if [ -f "$HOME/.antigem-web/app/dist/web-server.js" ] && [ -f "$ROOT/scripts/patch_cloud_antigem_web.py" ]; then
  python3 "$ROOT/scripts/patch_cloud_antigem_web.py"
fi
python3 "$ROOT/mcp/phone_remote_mcp.py" --self-test
python3 "$ROOT/mcp/badgym_project_mcp.py" --self-test >/dev/null
echo "skills_agy=$(ls -1 "$HOME/.gemini/antigravity/skills" | wc -l) skills_oc=$(ls -1 "$HOME/.config/opencode/skills" | wc -l) opencode_link=$(readlink -f "$HOME/.opencode/bin/opencode" 2>/dev/null || echo missing)"
echo "chromium=$(which chromium 2>/dev/null || echo missing) gradle=$(which gradle 2>/dev/null || echo missing) firebase=$(which firebase 2>/dev/null || echo missing) sqlite3=$(which sqlite3 2>/dev/null || echo missing)"
echo "rea=$(which rea 2>/dev/null || echo missing) apktool=$(which apktool 2>/dev/null || echo missing) binwalk=$(which binwalk 2>/dev/null || echo missing) flutter=$(which flutter 2>/dev/null || echo missing)"
