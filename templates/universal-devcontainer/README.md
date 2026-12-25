# Universal Codespaces Dev Container Template

Portable starter for full-stack web, Python backend and Flutter/Android development.

## Copy into another repository

Copy these paths into the target repository:
- `.devcontainer/`
- `scripts/bootstrap.sh`

Then open **Code → Codespaces → Create codespace** and choose a 4-core machine. The dev container requests 4 CPUs, 16 GB RAM and 32 GB storage; the exact machine options depend on your GitHub plan and organization policy.

## Included

- Ubuntu 24.04 development container
- Node.js 22 and Python 3.12
- OpenJDK 17
- Flutter stable channel and Dart
- Android command-line tools, platform-tools, API 36 and build-tools 36
- Codex CLI installer
- pnpm and Firebase CLI
- Git, Docker CLI integration and common build tools

## Not installed in the cloud container

- Android Studio GUI or Android emulator: use a local Android device or a remote device farm.
- Antigravity desktop IDE: use its supported desktop installation / remote workflow; it is not a headless Codespaces package.
- Termux: install on the Android phone separately. Connect to Codespaces with SSH or the browser.
- Xcode and iOS simulator: use a macOS machine or GitHub Actions macOS runner.

## Bootstrap

Run:
```bash
bash scripts/bootstrap.sh
```

Codex requires interactive account authentication after installation:
```bash
codex
```

Never put API keys, signing keys, Firebase service-account JSON or passwords in this repository. Use Codespaces Secrets or GitHub Actions Secrets.
