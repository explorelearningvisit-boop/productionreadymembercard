# Repository Analysis

## Scope and baseline

Audit performed on 2026-12-29 against the checked-out repository
`explorelearningvisit-boop/productionreadymembercard`.

- Current source of truth: branch `grok/purple-neon-member-dashboard`, commit
  `484dd47` (`Cloud Studio v2.1.0+15` documentation).
- Working tree was already dirty in seven BAD GYM files. Those edits were
  preserved and are not part of VoiceNet commits.
- Existing product: BAD GYM, a Flutter member-dashboard and visual Studio
  project. It uses local sample data and is not a VoiceNet dependency.
- Remote: `origin` points to the public GitHub repository shown above.
- VoiceNet work is isolated on `feature/voicenet-bridge`.

## Repository shape

| Area | Evidence | Relevance |
|---|---|---|
| Flutter product | `lib/`, `test/`, `pubspec.yaml`, `android/` | Existing product; deliberately not reused |
| Companion Android | `runner_hud_android/` | Independent Kotlin/Gradle precedent; not modified by VoiceNet |
| Cloud workstation | `.devcontainer/`, `monitoring/`, `scripts/` | Reusable development and observability patterns |
| MCP | `mcp/mcp-servers.json`, `mcp/*.py` | Reusable only through least-privilege, read-only interfaces |
| CI | `.github/workflows/` | VoiceNet gets its own workflow |
| Agent context | `AI_HANDOFF.md`, `docs/AI_*`, `scripts/configure-agents.sh` | Documents the OpenCode/Antigravity transition |

The tracked repository contains 473 asset files and substantial historical
reference material. VoiceNet does not import those assets or application
widgets.

## Existing state assessment

- BAD GYM Flutter UI and tests are active and heavily iterated.
- `runner_hud_android` is a separate Kotlin app with its own application ID,
  Gradle project and CI workflow.
- Cloud workstation monitoring, task queue, telemetry, phone remote and MCP
  tooling are active in source, but their live availability depends on
  Codespaces secrets, installed binaries and a running remote service.
- OpenCode configuration is generated outside Git under
  `~/.config/opencode/opencode.json`; secrets are environment references.
- No VoiceNet, audio modem, gateway, VPN transport, or dedicated Android
  package existed before this branch.
- No verified public webhook/API for Antigravity, DeepSeek, or Muse Amber was
  found in the repository. Existing model names are catalog entries routed via
  OpenCode/OpenRouter.

## Safety boundary

An ordinary Android application cannot claim access to the carrier call audio
path. The VoiceNet prototype therefore starts with generated PCM/WAV and
speaker/microphone experiments. Cellular voice feasibility is a later,
measurement-only phase and will not bypass Android, carrier, or telecom
controls.

## Initial implementation decision

VoiceNet is implemented under `voicenet_bridge/` with three independent,
dependency-light pieces:

1. a Python FSK framed modem and deterministic tests;
2. a token-authenticated Python gateway queue;
3. a standalone Kotlin Android client with a dashboard, packet prioritization,
   network status, and an explicitly experimental `VpnService` shell.

The modem currently supports a controlled loopback/file experiment, not an
unverified cellular call claim. FSK is the first baseline because it is easy to
measure and debug before comparing PSK/QAM variants.
