# Cloud Development, AntiGem PC & Tailscale Phone Sync

## BAD GYM GitHub Codespaces Profile (Zero Phone Data Burn)

When travelling on limited mobile data (2 GB/day), run ALL heavy Flutter/Android builds, `npm`/`pub` downloads, and AI workspaces inside **GitHub Codespaces** (4 cores, 16 GB RAM, 32 GB storage) using GitHub's cloud internet & CPU:

- **AntiGem for PC (`antigem/antigem_for_pc`)**:
  - **VS Code Extension**: `santoshkurmi.antigem-vscode-extension` is pre-configured in `.devcontainer/devcontainer.json`.
  - **Browser Web UI (`antigem` / `agm`)**: lightweight `~10 MB` server on port `1270` (`--host 0.0.0.0`) with **Antigravity (`agy`)**, **Claude Code (`claude`)**, **Codex (`codex`)**, and **OpenCode (`opencode`)** all in one multi-tab chat, plus **Connect phone** support for the AntiGem Android app.
- **Flutter + Android Toolchain**: Ubuntu 24.04, Flutter `3.50.1`, OpenJDK 17, Android SDK API 36, Build Tools 36.0.0, `adb` (`platform-tools`).
- **Private Device Bridge**: **Tailscale** (`ghcr.io/tailscale/codespace/tailscale`) + BAD GYM Studio Bridge (`tool/studio_bridge_server.py`, port `8765`).

## Launch in Cloud (No Laptop Needed — Strict Quota Discipline!)

> **CRITICAL (~30 hrs/month Free Quota)**: GitHub Codespaces free tier gives ~30 core-hours/month (on a 4-core machine that burns ~1 hr per 15–30 min!). Always plan edits offline/in Termux first, launch Codespaces ONLY in short **5-minute bursts**, and **STOP (`Stop codespace`) IMMEDIATELY** as soon as the cloud verification/debug burst finishes so quota lasts 10–12+ sessions/month.

1. Open [grok/purple-neon-member-dashboard](https://github.com/explorelearningvisit-boop/productionreadymembercard/tree/grok/purple-neon-member-dashboard) in Chrome (`Desktop site`).
2. Tap **Code → Codespaces → Create codespace** (or resume existing) on `grok/purple-neon-member-dashboard`.
3. Once the container finishes `scripts/setup-dev-environment.sh`, run:
   ```bash
   bash scripts/start-cloud-studio.sh
   ```
   - Open the forwarded **port `1270` (`AntiGem Web UI`)** link (or paste the `antigem --key` URL) in your browser or connect your AntiGem phone app.
   - Sign in once inside the Codespace to whichever AI CLI you want to use (`agy`, `codex`, `claude`, or `opencode` — no OpenRouter secret paste required).

## Debug / Control Your Xiaomi Phone over Tailscale

1. Keep **Tailscale** ON on your phone and note its `100.x.x.x` IP.
2. Connect from Codespaces directly via ADB over Tailscale:
   ```bash
   adb connect <phone_tailscale_ip>:5555
   adb exec-out screencap -p > screen.png
   ```
   Or trigger **Actions → BAD GYM Xiaomi Device QA → Run workflow** (`device_host` = your `100.x.x.x` IP, `adb_port` = `5555`, `use_latest_qa_release` = `true`) to install the cloud-built `latest-qa` APK and capture live screenshots + UI hierarchy XML + `logcat`.

## Security & Sync

- Never store account passwords or private tokens in Git or chat.
- GitHub docs (`docs/AI_LIVING_CONTEXT.md`, `docs/AI_DISTILLED_KNOWLEDGE.md`, `docs/AI_WORK_LOG.md`, and `python3 tool/ai_context_sync.py`) keep every AntiGem tab in Codespaces and on your phone synchronized.
