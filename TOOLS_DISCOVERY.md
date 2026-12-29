# Tools Discovery

Discovery is based on tracked files, Git history and the current working tree.
It does not treat a README claim as proof of a live external service.

| Tool | Purpose / how it works | Configuration | Functional status | VoiceNet benefit | Extra permissions/dependencies |
|---|---|---|---|---|---|
| GitHub Actions | Runs build/test jobs on push or dispatch and uploads artifacts | `.github/workflows/*.yml` | Workflow definitions verified; a run still requires GitHub | CI and downloadable APK | GitHub Actions permission; no app secret for debug build |
| Codespaces devcontainer | Builds a reproducible Ubuntu tool environment and runs setup | `.devcontainer/Dockerfile`, `devcontainer.json`, `setup.sh` | Declarative; needs Codespaces provisioning | Android/Gradle/Python build host | Codespaces quota; package/network access |
| OpenCode | CLI agent/provider client; config references OpenRouter env key | `scripts/configure-agents.sh`; `~/.config/opencode` at runtime | Configured by script; live provider not verified here | Optional coding assistance | `OPENROUTER_API_KEY` in Codespaces secret if used |
| DeepSeek route | Model catalog item routed through OpenCode/OpenRouter | `lib/studio_editor/studio_ai_copilot.dart`, `tool/studio_bridge_server.py` | Catalog evidence only; no dedicated API integration | Agent fallback when user configures provider | Provider account/key; route availability |
| Muse Amber route | Model catalog item routed through OpenCode/OpenRouter | Same catalog files | Catalog evidence only | Optional UI-oriented agent fallback | Provider account/key; route availability |
| Antigravity `agy` | Google/Antigravity CLI installed by a remote script | `scripts/install-ai-tools.sh`, `.devcontainer/setup.sh` | Installation path verified; account/runtime not verified | Future agent-status source | External login and network |
| AntiGem web/bridge | Local web UI and browser/phone bridge for agent workflows | `scripts/start-cloud-studio.sh`, `monitoring/`, `scripts/setup-cloud-antigem-deps.sh` | Source and health endpoints exist; daemon depends on environment | Human-visible development control and future status adapter | Local services, tokens, Tailscale in some modes |
| MCP registry | Starts scoped GitHub, filesystem, Playwright, Context7, SQLite, Dart, phone and REA servers | `mcp/mcp-servers.json`, `mcp/install-mcp.sh` | Definitions verified; each server needs packages/credentials | Diagnostics, build inspection, phone QA | Per-server packages and least-privilege tokens |
| Workstation queue | Token-authenticated server persists tasks/events in SQLite | `monitoring/workstation_server.py` | Code includes DB initialization and health APIs | Pattern for VoiceNet gateway queue | `WORKSTATION_TOKEN` or generated local token |
| Phone remote | JSON-RPC stdio MCP calls a Tailscale HTTP phone daemon | `mcp/phone_remote_mcp.py`, `tool/phone_remote_daemon.py` | Requires configured URL/token and live phone daemon | Manual Android install/screenshot/UI QA | Tailscale, phone bridge token, explicit device access |
| Device QA workflow | Connects to Xiaomi over ADB/Tailscale for install/capture | `.github/workflows/xiaomi-tailscale-device-qa.yml` | Workflow definition verified; target is external | Later VoiceNet device smoke tests | ADB target, network and device authorization |
| `gh` / release artifacts | GitHub CLI and Actions artifact/release operations | workflow files and scripts | Used by existing workflows; auth is environment-specific | Publish VoiceNet APK | GitHub token with appropriate repository scope |

## Not verified

The repository does not contain a verified DeepSeek API client, Muse Amber API,
Antigravity webhook, or Codespaces task webhook. VoiceNet will expose an
adapter interface for these later and will report `unavailable` until a real
endpoint is configured.
