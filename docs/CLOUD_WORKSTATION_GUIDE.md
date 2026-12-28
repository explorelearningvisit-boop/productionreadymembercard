# BAD GYM Universal Cloud AI Development Workstation Guide

This workstation makes **GitHub Codespaces (`glowing-funicular-6v4j7vvwgxq6fx54p`, 2-core `basicLinux32gb`)** the sole heavy execution computer while keeping your **Android phone (AntiGem Android + Termux)** strictly as a lightweight remote controller and monitor.

## 1. Architecture Overview

| Layer | Technology | Port / Path | Purpose |
| :--- | :--- | :--- | :--- |
| Cloud OS | Ubuntu 24.04 (`basicLinux32gb`, 2 cores / 8 GB) | — | Persistent container + `/workspaces/` volume |
| AntiGem Cloud UI | `antigem --no-open --host 0.0.0.0` | `1270` (Private HTTPS) | Browser/mobile AI workspace + IDE tabs |
| Connect-to-PC Mesh | Tailscale (`TAILSCALE_AUTHKEY`) + `sshd` | `22`, `1244`, `1245`, `1250` | Private mesh for AntiGem Android Server Mode |
| Monitor & Queue | `monitoring/workstation_server.py` (SQLite WAL) | `8787` (Private HTTPS + Token) | Live CPU/RAM/Git/CI + Offline-sync task queue |
| Idle Guard | `monitoring/auto_stop_guard.py` | Daemon | Saves WIP checkpoint & auto-stops after 15m idle |
| Agents & MCP | `codex`, `opencode`, `claude`, `agy`, `gemini` | `mcp/mcp-servers.json` | Shared workspace access via OpenRouter/MCP |

## 2. AntiGem Official Compatibility & Cloud Limitations

Based on `antigem/antigem_for_pc` & `antigem/antigem` documentation:
- **Supported natively in Codespaces**: Headless Linux Web UI (`antigem --no-open --host 0.0.0.0` on port `1270` protected by `?token=`) and VS Code extension (`santoshkurmi.antigem-vscode-extension`, ports `1244/1245/1246/1250`).
- **Limitation handled safely**: Official desktop GUI Electron features and phone-hardware Voice/Android-terminal tools require a local phone/desktop session, and local-LAN mDNS discovery cannot cross the internet. Therefore this workstation exposes:
  1. **Codespaces Private HTTPS Port Forwarding (`1270` & `8787`)** protected by GitHub SSO + app token.
  2. **Tailscale Private Mesh + OpenSSH (`sshd`)** for AntiGem Android **Server Mode / Connect-to-PC**. Raw public SSH is never exposed.

## 3. Daily Commands from Android Phone (Termux)

```bash
# 1. Start the 2-core Codespace and cloud services
bash scripts/workstation.sh start

# 2. Check live status, ports, and URLs
bash scripts/workstation.sh monitor
bash scripts/workstation.sh antigem-url

# 3. Queue a detached AI/shell task in the Cloud (survives mobile disconnect)
bash scripts/workstation.sh run-task codex "Fix layout overflow in lib/..."

# 4. Build APK / AAB in Cloud (never runs Gradle/Flutter heavily on phone)
bash scripts/workstation.sh build-apk studio debug
bash scripts/workstation.sh download-apk   # Stages to /sdcard/Download/BADGYM_APP/

# 5. Stop immediately when done to preserve 60 hrs/month free quota
bash scripts/workstation.sh stop
```

## 4. Security & Secrets Rules

Add optional personal API keys under **GitHub Settings → Codespaces → Secrets** (never commit them to the repo):
- `OPENROUTER_API_KEY` (used automatically by `~/.config/opencode/opencode.json` via `{env:OPENROUTER_API_KEY}`)
- `OPENAI_API_KEY` (for `codex`)
- `ANTHROPIC_API_KEY` (for `claude`)
- `WORKSTATION_TOKEN` (optional custom token for port `8787`; otherwise auto-generated securely at `~/.config/badgym-workstation/token`)
- `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` (for signed release AAB/APK in GitHub Actions)

## 5. Recovery & Rebuilding

If the container ever resets or becomes slow:
1. Run `bash .devcontainer/setup.sh` inside Codespace (idempotent — preserves `~/.config`, `.workstation/workstation.db`, and git commits).
2. Run `bash scripts/dev-doctor.sh` to verify every tool (`java` 17/21, `kotlinc`, `gradle`, `flutter`, `playwright`, `psql`, `mongosh`, `antigem`, `codex`, `opencode`, `claude`).
