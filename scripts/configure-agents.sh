#!/usr/bin/env bash
# Configure multi-agent coding workspace (OpenRouter, OpenCode, Codex, Claude Code, AntiGem, MCP)
# without ever writing real API keys into the repository.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
mkdir -p "$HOME/.config/opencode" "$HOME/.config/badgym-workstation"

# OpenCode provider config referencing {env:OPENROUTER_API_KEY} cleanly (no secret stored in git or disk)
cat > "$HOME/.config/opencode/opencode.json" <<'EOF'
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "openrouter": {
      "options": {
        "apiKey": "{env:OPENROUTER_API_KEY}"
      }
    }
  },
  "mcp": {
    "badgym-workstation": {
      "type": "local",
      "command": ["python3", "mcp/badgym_project_mcp.py"],
      "enabled": true
    }
  }
}
EOF

echo "==> Agent & Provider Environment Readiness (values redacted)"
for var in OPENROUTER_API_KEY OPENAI_API_KEY ANTHROPIC_API_KEY GEMINI_API_KEY TAILSCALE_AUTHKEY WORKSTATION_TOKEN; do
  if [ -n "${!var:-}" ]; then
    echo "  - ${var}: SET"
  else
    echo "  - ${var}: NOT SET (optional — add in GitHub Codespaces Secrets if needed)"
  fi
done
echo "  - OpenCode OpenRouter config written to: $HOME/.config/opencode/opencode.json"
