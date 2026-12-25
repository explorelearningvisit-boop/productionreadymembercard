#!/usr/bin/env bash
set -euo pipefail

export PATH="$HOME/.local/bin:$HOME/.npm-global/bin:$PATH"

mkdir -p "$HOME/.npm-global"
npm config set prefix "$HOME/.npm-global"
export PATH="$HOME/.npm-global/bin:$PATH"

if ! command -v codex >/dev/null 2>&1; then
  curl -fsSL https://chatgpt.com/codex/install.sh | sh || npm install --global @openai/codex || true
fi

if ! command -v opencode >/dev/null 2>&1; then
  npm install --global @opencode/cli || true
fi

npm install --global pnpm firebase-tools

if ! command -v gh >/dev/null 2>&1; then
  echo "GitHub CLI is not present in this image; install it from https://cli.github.com/ if needed."
fi

echo "Installed CLI tools:"
codex --version || true
opencode --version || true
tailscale --version || true
node --version
npm --version
pnpm --version
firebase --version
echo "OPENROUTER_API_KEY configured: $([ -n "${OPENROUTER_API_KEY:-}" ] && echo yes || echo no)"
