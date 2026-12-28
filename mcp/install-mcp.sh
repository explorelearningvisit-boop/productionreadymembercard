#!/usr/bin/env bash
# Pre-installs and validates trusted MCP server packages cleanly inside Codespace.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export PATH="/opt/workstation-venv/bin:$HOME/.npm-global/bin:$HOME/.local/bin:$PATH"

npm config set prefix "$HOME/.npm-global"

echo "[mcp] Installing trusted npm MCP packages globally for instant zero-lag startup..."
npm install --global --no-fund --no-audit \
  @modelcontextprotocol/server-github \
  @modelcontextprotocol/server-filesystem \
  @playwright/mcp \
  @upstash/context7-mcp \
  @modelcontextprotocol/server-sequential-thinking \
  @modelcontextprotocol/server-postgres || true

echo "[mcp] Checking optional Python sqlite MCP server..."
if [ -x /opt/workstation-venv/bin/pip ]; then
  /opt/workstation-venv/bin/pip install --quiet mcp-server-sqlite || true
fi

echo "[mcp] Validating custom badgym_project_mcp.py..."
python3 "$ROOT/mcp/badgym_project_mcp.py" --self-test >/dev/null
echo "[mcp] Self-test PASSED. See mcp/README.md for client wiring & least-privilege scopes."
