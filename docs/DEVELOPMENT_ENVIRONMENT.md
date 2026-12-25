# Cloud Development Environment

## BAD GYM Codespaces profile

The `.devcontainer` configuration provisions Ubuntu 24.04 with Node.js 22, Python 3.12, OpenJDK 17, Flutter 3.50.1, Dart, Android SDK command-line tools, Android platform API 36, build-tools 36.0.0, platform-tools, Tailscale (`ghcr.io/tailscale/codespace/tailscale`), Codex CLI, OpenCode CLI (`@opencode/cli`), OpenRouter (`OPENROUTER_API_KEY`) support, pnpm, and Firebase CLI — plus BAD GYM's Studio AI Bridge (`tool/studio_bridge_server.py`, forwarded on port `8765`).

Recommended Codespaces machine: 4 cores, 16 GB RAM, 32 GB storage. Actual choices and billing depend on account entitlements and organization policy.

## Open a Codespace

1. Open this repository on GitHub.
2. Select **Code → Codespaces → Create codespace**.
3. Select branch `grok/purple-neon-member-dashboard`.
4. Select a 4-core machine.
5. Wait for the post-create bootstrap to finish.
6. Run `bash scripts/dev-doctor.sh` (or `python3 tool/ai_context_sync.py`).

To start Tailscale + OpenCode/OpenRouter/Codex Bridge (`port 8765`) inside the Codespace:
```bash
bash scripts/start-cloud-studio.sh
```

To link Firebase (`com.badgym.bad_gym_member_intelligence`) and check required GitHub Secrets:
```bash
bash scripts/setup-firebase-cloud.sh
```

## Useful commands

```bash
flutter doctor -v
flutter pub get
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64
flutter build appbundle --release
npm run dev
codex
firebase login
gh auth status
```

## AI tools and authentication

Codex CLI is installed but must be authenticated interactively by the developer. Do not store credentials in Git. Codespaces Secrets can provide environment variables to a Codespace when needed.

Antigravity is a desktop IDE product, not a supported headless Linux Codespaces install target. Use its supported desktop client and connect to the repository through GitHub or a supported remote workflow. Termux is installed on the Android phone, not inside the cloud container; use it as a separate SSH client / local shell.

## Android and iOS boundaries

Codespaces builds Android APK/AAB files but does not provide a normal nested Android emulator or direct physical USB passthrough. Use a local Android phone, Firebase Test Lab or another device farm for runtime testing.

iOS builds require macOS/Xcode. The `flutter-ios-ci.yml` workflow uses a GitHub-hosted macOS runner for an unsigned build. App Store distribution still requires Apple signing credentials, provisioning profiles and a protected release process.

## Reusable template

A portable starter is stored at `templates/universal-devcontainer/`. Copy its `.devcontainer/` directory and `scripts/bootstrap.sh` into another repository. A separate GitHub template repository has not been created by this change.
