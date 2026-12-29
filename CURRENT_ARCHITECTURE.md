# Current Architecture

## Existing repository architecture

```text
BAD GYM Flutter app
  lib/ + test/ + pubspec.yaml
  android/ (Flutter host)
        |
        +-- runner_hud_android/ (separate Kotlin companion app)

Cloud development ecosystem
  Codespaces/.devcontainer
        |
        +-- AntiGem / agy / OpenCode / Codex / Claude CLIs
        +-- MCP servers (GitHub, Playwright, Context7, Dart, phone, REA)
        +-- monitoring workstation + SQLite task queue
        +-- Tailscale phone bridge and telemetry sync
```

The production/default BAD GYM paths remain outside the VoiceNet module.

## VoiceNet architecture on this branch

```text
Android client (com.voicenet.bridge)
  dashboard + NetworkCapabilities status
  priority packet queue
  experimental VpnService shell (no carrier-audio claim)
             |
             | HTTPS JSON messages (gateway token)
             v
Python gateway
  token auth -> SQLite message queue -> priority delivery

Controlled audio path
  Python framed FSK modem -> WAV / speaker -> microphone / WAV -> decoder
  CRC-16, sync preamble, sequence number, ACK-ready frame flags
```

## Deliberate boundaries

- The modem is a local experiment and does not read cellular call audio.
- The Android VPN service is a scaffold for future packet experiments; it does
  not silently route or tunnel traffic yet.
- The gateway is a message relay prototype, not an open internet proxy.
- AI/Codespaces status integration is an adapter boundary to be implemented
  only after a verified API or webhook is available.

## Data model

The shared conceptual packet has: version, flags, sequence, priority, payload,
CRC and an optional acknowledgement/retry lifecycle. The first Python wire
frame is self-contained and uses a preamble, start marker, length, sequence,
payload and CRC-16/CCITT. Android currently models the queue and dashboard
state; cross-platform wire interoperability is a next phase.
