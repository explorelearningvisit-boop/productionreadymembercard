# Cloud Development & Tailscale Phone Sync Environment

## BAD GYM Codespaces + Tailscale profile

The `.devcontainer` configuration provisions Ubuntu 24.04 with Node.js 22, Python 3.12, OpenJDK 17, Flutter 3.50.1, Dart, Android SDK command-line tools, Android platform API 36, build-tools 36.0.0, platform-tools, **Tailscale** (`ghcr.io/tailscale/codespace/tailscale`), **Codex CLI**, **OpenCode CLI** (`@opencode/cli`), **OpenRouter** (`OPENROUTER_API_KEY`), `pnpm`, and BAD GYM's live Studio AI Bridge (`tool/studio_bridge_server.py`, forwarded on port `8765`).

Recommended Codespaces machine: 4 cores, 16 GB RAM, 32 GB storage. Firebase Test Lab is intentionally NOT required — APK builds are published directly via GitHub Releases (`latest-qa`), and real-device screenshot/control verification runs directly against your Xiaomi phone over **Tailscale**.

## Open a Codespace & connect your phone

1. Open this repository on GitHub and switch to `grok/purple-neon-member-dashboard`.
2. Select **Code → Codespaces → Create codespace** (4-core).
3. Once ready, verify tools:
   ```bash
   bash scripts/dev-doctor.sh
   python3 tool/ai_context_sync.py
   ```
4. Start Tailscale + BAD GYM Bridge (`port 8765`) inside the Codespace:
   ```bash
   bash scripts/start-cloud-studio.sh
   ```
5. Connect phone ↔ cloud directly:
   - **Direct APK download**: download `latest-qa` APK from GitHub Releases directly on your phone (or run `bash tool/ci_watch_and_stage.sh <run_id>` in AntiGem/Termux).
   - **Live Phone QA over Tailscale**: trigger **Actions → BAD GYM Xiaomi Device QA → Run workflow** with your phone's Tailscale IP (`100.x.x.x`) and ADB port (`5555`). It installs the `latest-qa` APK using your existing `TAILSCALE_AUTHKEY` & `DEVICE_ADB_PRIVATE_KEY_B64` secrets and captures real screenshots + UI hierarchy!
   - **GitHub Context Sync across AI tools**: every edit pushed to `grok/purple-neon-member-dashboard` updates `docs/AI_LIVING_CONTEXT.md`, `docs/AI_DISTILLED_KNOWLEDGE.md`, and `docs/AI_WORK_LOG.md`, so AntiGem on your phone and Codex/OpenCode/OpenRouter in Codespaces read the exact same state.

## Useful commands

```bash
flutter doctor -v
flutter pub get
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64
codex
opencode
tailscale status
gh auth status
```

## Security & platform boundaries

- Never store passwords, Google/Firebase tokens, signing keys, or API keys in Git or chat. Use GitHub Secrets / Codespaces Secrets (`TAILSCALE_AUTHKEY`, `DEVICE_ADB_PRIVATE_KEY_B64`, `OPENROUTER_API_KEY`).
- AntiGem (`ai.antigem`) runs on your Android phone as a host client and has no public source repo; Codespaces runs `tool/studio_bridge_server.py`, `OpenCode`, `OpenRouter`, and `Codex CLI` instead, communicating cleanly via GitHub + Tailscale.
- `flutter-ios-ci.yml` is `workflow_dispatch`-only so macOS runner minutes are only used when requested manually.

## Reusable template

A portable starter is stored at `templates/universal-devcontainer/`. Copy its `.devcontainer/` directory and `scripts/bootstrap.sh` into another repository.
