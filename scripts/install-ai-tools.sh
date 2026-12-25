#!/usr/bin/env bash
set -euo pipefail

export PATH="$HOME/.local/bin:$HOME/.npm-global/bin:$PATH"

mkdir -p "$HOME/.npm-global" "$HOME/.local/bin"
npm config set prefix "$HOME/.npm-global"
export PATH="$HOME/.npm-global/bin:$PATH"

echo "[ai-tools] Installing Google Antigravity CLI (agy)..."
if ! command -v agy >/dev/null 2>&1; then
  curl --connect-timeout 8 -fsSL https://antigravity.google/cli/install.sh | bash || true
fi

echo "[ai-tools] Installing AntiGem Desktop/Web Studio (antigem)..."
if ! command -v antigem >/dev/null 2>&1; then
  curl --connect-timeout 8 -fsSL https://raw.githubusercontent.com/antigem/antigem_for_pc/master/install-web.sh | sh || true
fi

echo "[ai-tools] Installing Claude Code CLI..."
if ! command -v claude >/dev/null 2>&1; then
  npm install --global @anthropic-ai/claude-code || true
fi

echo "[ai-tools] Installing OpenAI Codex CLI..."
if ! command -v codex >/dev/null 2>&1; then
  npm install --global @openai/codex || curl --connect-timeout 8 -fsSL https://chatgpt.com/codex/install.sh | sh || true
fi

echo "[ai-tools] Installing OpenCode CLI (opencode-ai)..."
if ! command -v opencode >/dev/null 2>&1; then
  npm install --global opencode-ai || curl --connect-timeout 8 -fsSL https://opencode.ai/install | bash || true
fi

echo "[ai-tools] Installing Google Gemini CLI..."
if ! command -v gemini >/dev/null 2>&1; then
  npm install --global @google/gemini-cli || true
fi

echo "[ai-tools] Installing Python uv & Pillow..."
if ! command -v uv >/dev/null 2>&1; then
  curl --connect-timeout 8 -fsSL https://astral.sh/uv/install.sh | sh || true
fi
python3 -m pip install --user --break-system-packages --disable-pip-version-check "Pillow>=10,<13" 2>/dev/null \
  || python3 -m pip install --user --disable-pip-version-check "Pillow>=10,<13" || true

npm install --global pnpm || true

if ! command -v gh >/dev/null 2>&1; then
  echo "GitHub CLI is not present; install via apt (gh) or https://cli.github.com/."
fi

echo "Installed Cloud CLI tools:"
for bin in antigem agy claude codex opencode gemini tailscale uv gh pnpm python3 node npm; do
  if command -v "$bin" >/dev/null 2>&1; then
    echo "  ✓ $bin ($(command -v "$bin"))"
  else
    echo "  ✗ $bin (missing)"
  fi
done
