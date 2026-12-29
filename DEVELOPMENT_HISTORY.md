# Development History

This is a tooling/ecosystem history, not a history of BAD GYM UI features.

## Last-month timeline

### 2026-12-20–24: local AI cockpit and continuity

- `832e1d2` bound Termux AI CLI tools, including OpenCode, Codex and Claude.
- `73bf35e` added the AntiGem model cockpit and model controls.
- `e3b9705` added the cross-agent work ledger.
- `AI_HANDOFF.md` records a 2026-12-08 DeepSeek-assisted BAD GYM theme pass.
- The Studio model catalog includes `opencode/deepseek-v4.1-flash-free` and
  `opencode/muse-ember-1.1-free`; this is a route/catalog entry, not proof of
  a repository-owned DeepSeek or Muse API.

### 2026-12-25: Codespaces and OpenCode foundation

- `9496958` added Tailscale, OpenCode, OpenRouter and cloud helper setup.
- `acee0ff` removed the Firebase setup path and moved phone QA toward Tailscale
  plus ADB keys.
- `a7be789` added AntiGem for PC, `agy`, Claude, Codex and OpenCode to the
  Codespaces profile.
- The `.devcontainer` and `scripts/install-ai-tools.sh` now establish the
  developer-tooling layer; they do not configure a VoiceNet runtime.

### 2026-12-26–28: workstation and agent operations

- `3a71c93` introduced the universal cloud workstation, MCP configuration,
  monitoring server, task queue, build helpers and CI.
- `83ab3eb` added media utilities, voice/upload UI, Dart/DevTools MCP and
  encrypted session synchronization.
- `495abc8`, `398bdaa`, and related commits added Cloud Auto-Pilot, quota
  ledger, private Gist telemetry and guarded auto-stop.
- `20537fc` added the Tailscale phone-remote MCP bridge and remote device
  daemon.
- `9270c50` added Cloud Chromium/noVNC, AntiGem browser bridge and additional
  CLI/developer tooling.

### 2026-12-29: Antigravity-era cloud integration

- `d38a092` synchronized Antigravity, OpenCode, Codex, Claude sessions and
  skills into Codespaces.
- `39acfc9` and follow-up commits synchronized OpenCode v2.4.3 session data and
  optimized differential SQLite transfer.
- `ed349d4` embedded AntiGem, Browser and Monitor WebViews in the HUD.
- `01cdc74` added live Antigravity/agent/runner progress, CPU governor and
  crash auto-heal behavior.
- `533e702` added fullscreen WebView and remote MCP DOM/JS/cursor bridge.
- `484dd47` recorded the v2.1.0+15 release in the work log.

## OpenCode to Antigravity transition

OpenCode remains the configured command-line/provider route and persists
session data. Antigravity became the broader orchestration/development setup:
it supplies `agy`, skills, conversation synchronization, browser/cloud UI and
agent telemetry. The repository contains bridges between these systems, but
does not prove that any one agent exposes a stable external task API.

## Important conclusion

The ecosystem is useful infrastructure, not an application dependency. VoiceNet
must use its own package ID, Gradle project, gateway protocol and CI lane.
