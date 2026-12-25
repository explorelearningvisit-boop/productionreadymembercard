#!/usr/bin/env bash
set -euo pipefail

export PATH="$HOME/.local/bin:$HOME/.npm-global/bin:$PATH"

mkdir -p "$HOME/.npm-global" "$HOME/.local/bin"
npm config set prefix "$HOME/.npm-global"
export PATH="$HOME/.npm-global/bin:$PATH"

if ! command -v agy >/dev/null 2>&1; then
  curl --connect-timeout 5 -fsSL https://antigravity.google/cli/install.sh | bash || true
fi

if ! command -v antigem >/dev/null 2>&1; then
  curl --connect-timeout 5 -fsSL https://raw.githubusercontent.com/antigem/antigem_for_pc/master/install-web.sh | sh || true
fi

if ! command -v claude >/dev/null 2>&1; then
  npm install --global @anthropic-ai/claude-code || true
fi

if ! command -v codex >/dev/null 2>&1; then
  curl --connect-timeout 5 -fsSL https://chatgpt.com/codex/install.sh | sh || npm install --global @openai/codex || true
fi

if ! command -v opencode >/dev/null 2>&1; then
  npm install --global @opencode/cli || true
fi

npm install --global pnpm

if ! command -v gh >/dev/null 2>&1; then
  echo "GitHub CLI is not present in this image; install it from https://cli.github.com/ if needed."
fi

echo "Installed CLI tools:"
antigem --version || true
agy --version || true
claude --version || true
codex --version || true
opencode --version || true
tailscale --version || true
node --version
npm --version
pnpm --version
