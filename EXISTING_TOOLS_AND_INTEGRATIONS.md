# Existing Tools and Integrations

| Tool/integration | Location | Current evidence | VoiceNet use |
|---|---|---|---|
| GitHub Actions | `.github/workflows/` | Flutter, HUD, workstation, web and device-QA workflows are tracked | Dedicated VoiceNet workflow, artifacts and test logs |
| Codespaces devcontainer | `.devcontainer/` | Ubuntu 24.04, Java, Android, Node, Python, Tailscale and build tools declared | Reproducible Android/modem/gateway builds |
| OpenCode/OpenRouter | `scripts/configure-agents.sh` | Config uses `{env:OPENROUTER_API_KEY}` and local MCP wiring | Optional coding-agent workflow; never a runtime secret |
| Antigravity/AntiGem | `scripts/install-ai-tools.sh`, `scripts/start-cloud-studio.sh` | `agy`, AntiGem web, skills and cloud bridge are configured | Future status adapter only; no assumed API |
| Custom workstation MCP | `mcp/badgym_project_mcp.py` | Read-only health/task/build/git tools and self-test | Can expose VoiceNet build/health later without write access |
| Phone remote MCP | `mcp/phone_remote_mcp.py` | Tailscale-backed screenshot/UI/device operations | Optional manual QA, subject to explicit device availability |
| Workstation server | `monitoring/workstation_server.py` | Token-authenticated REST/SSE and SQLite queue | Pattern for gateway auth/queue, not imported as app code |
| Telemetry sync | `monitoring/telemetry_sync.py` | Redacted health/task telemetry to a private Gist | Optional future development-status bridge |
| Tailscale | `.devcontainer/devcontainer.json`, scripts | Declared and used for phone/Codespace mesh | Private development connectivity only |

Existing tools are not automatically functional in this Termux checkout. A
Codespace, secrets, installed binaries, Tailscale state and remote daemons are
required for live operation. No secrets are committed or copied into VoiceNet.
