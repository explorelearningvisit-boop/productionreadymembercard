#!/usr/bin/env bash
# Idempotent setup entrypoint for the Universal Cloud AI Development Workstation.
# Runs automatically in GitHub Codespaces postCreateCommand and can also be
# executed manually inside an existing Codespace after pulling updates.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

mkdir -p "$ROOT/.workstation/logs" "$ROOT/.workstation/builds" "$ROOT/.workstation/checkpoints" "$ROOT/.workstation/uploads"

echo "==> [Phase 1/5] Ensuring system packages (OpenJDK 17/21, SSHD, DB clients, media & build tools)"
if command -v apt-get >/dev/null 2>&1; then
  MISSING_PKGS=()
  for pair in "sshd:openssh-server" "sqlite3:sqlite3" "psql:postgresql-client" "tmux:tmux" "jq:jq" "rg:ripgrep" "ffmpeg:ffmpeg" "convert:imagemagick" "gs:ghostscript" "rsvg-convert:librsvg2-bin" "optipng:optipng" "pngquant:pngquant" "cwebp:webp" "fzf:fzf"; do
    bin="${pair%%:*}"
    pkg="${pair##*:}"
    if ! command -v "$bin" >/dev/null 2>&1; then
      MISSING_PKGS+=("$pkg")
    fi
  done
  if ! [ -d /usr/lib/jvm/java-21-openjdk-amd64 ] && ! [ -d /usr/lib/jvm/java-21-openjdk-arm64 ]; then
    MISSING_PKGS+=("openjdk-21-jdk-headless")
  fi
  if [ "${#MISSING_PKGS[@]}" -gt 0 ]; then
    sudo apt-get update
    sudo apt-get install -y --no-install-recommends "${MISSING_PKGS[@]}"
    sudo rm -rf /var/lib/apt/lists/*
  fi
fi

echo "==> [Phase 2/5] Configuring PATH & base SDKs (Flutter + Android SDK)"
bash scripts/setup-dev-environment.sh

echo "==> [Phase 3/5] Installing Gradle CLI, Kotlin CLI, MongoDB tools, Web & Python stacks"
ARCH="$(uname -m)"
if [ ! -x /opt/gradle/bin/gradle ]; then
  GRADLE_VER="8.12"
  TMP_G="$(mktemp -d)"
  curl -fL "https://services.gradle.org/distributions/gradle-${GRADLE_VER}-bin.zip" -o "$TMP_G/gradle.zip"
  unzip -q "$TMP_G/gradle.zip" -d "$TMP_G"
  sudo rm -rf /opt/gradle
  sudo mv "$TMP_G/gradle-${GRADLE_VER}" /opt/gradle
  sudo chown -R "$(id -u):$(id -g)" /opt/gradle
  rm -rf "$TMP_G"
fi

if [ ! -x /opt/kotlin/bin/kotlinc ]; then
  KOTLIN_VER="2.1.10"
  TMP_K="$(mktemp -d)"
  curl -fL "https://github.com/JetBrains/kotlin/releases/download/v${KOTLIN_VER}/kotlin-compiler-${KOTLIN_VER}.zip" -o "$TMP_K/kotlin.zip"
  unzip -q "$TMP_K/kotlin.zip" -d "$TMP_K"
  sudo rm -rf /opt/kotlin
  sudo mv "$TMP_K/kotlinc" /opt/kotlin
  sudo chown -R "$(id -u):$(id -g)" /opt/kotlin
  rm -rf "$TMP_K"
fi

if ! command -v mongosh >/dev/null 2>&1; then
  MONGOSH_VER="2.3.8"
  M_ARCH="x64"
  [ "$ARCH" = "aarch64" ] && M_ARCH="arm64"
  TMP_M="$(mktemp -d)"
  if curl -fL "https://downloads.mongodb.com/compass/mongosh-${MONGOSH_VER}-linux-${M_ARCH}.tgz" -o "$TMP_M/mongosh.tgz"; then
    tar -xzf "$TMP_M/mongosh.tgz" -C "$TMP_M"
    sudo install -m 0755 "$TMP_M/mongosh-${MONGOSH_VER}-linux-${M_ARCH}/bin/mongosh" /usr/local/bin/mongosh || true
  fi
  rm -rf "$TMP_M"
fi

export PATH="/opt/workstation-venv/bin:/opt/gradle/bin:/opt/kotlin/bin:$HOME/.npm-global/bin:$HOME/.local/bin:$PATH"

# Python Web & Automation environment
if [ ! -x /opt/workstation-venv/bin/python3 ]; then
  sudo mkdir -p /opt/workstation-venv
  sudo chown -R "$(id -u):$(id -g)" /opt/workstation-venv
  python3 -m venv /opt/workstation-venv
fi
/opt/workstation-venv/bin/pip install --upgrade --quiet pip wheel
/opt/workstation-venv/bin/pip install --quiet \
  fastapi uvicorn django pytest httpx Pillow mcp \
  numpy cairosvg aiohttp requests google-genai pydantic

# Node.js Web stack + Playwright
npm config set prefix "$HOME/.npm-global"
npm install --global --no-fund --no-audit \
  pnpm typescript eslint prettier jest vite create-next-app \
  storybook @playwright/test || true

if command -v npx >/dev/null 2>&1; then
  npx --yes playwright install chromium || true
  sudo env "PATH=$PATH" "$HOME/.npm-global/bin/playwright" install-deps chromium 2>/dev/null || true
fi

echo "==> [Phase 4/5] Configuring AI Agents, OpenRouter, Multi-Account Codex & MCP Servers"
bash scripts/configure-agents.sh || true
bash mcp/install-mcp.sh || true
if [ -f "$ROOT/scripts/codex-account.sh" ]; then
  sudo install -m 0755 "$ROOT/scripts/codex-account.sh" /usr/local/bin/codex-account 2>/dev/null || true
fi
mkdir -p "$HOME/.gemini/antigravity/skills" "$HOME/.codex/skills"
if [ -d "$ROOT/.agents/skills" ]; then
  for sk in "$ROOT/.agents/skills/"*; do
    [ -d "$sk" ] || continue
    ln -sfn "$sk" "$HOME/.gemini/antigravity/skills/$(basename "$sk")"
    ln -sfn "$sk" "$HOME/.codex/skills/$(basename "$sk")"
  done
fi

echo "==> [Phase 5/5] Ensuring SSHD, Cloud AntiGem Deps & persistent environment permissions"
if [ -x /usr/sbin/sshd ]; then
  sudo mkdir -p /var/run/sshd
  sudo ssh-keygen -A >/dev/null 2>&1 || true
fi
if [ -f "$ROOT/scripts/setup-cloud-antigem-deps.sh" ]; then
  bash "$ROOT/scripts/setup-cloud-antigem-deps.sh" || true
fi

echo "==> Setup complete! Running dev-doctor..."
bash scripts/dev-doctor.sh
