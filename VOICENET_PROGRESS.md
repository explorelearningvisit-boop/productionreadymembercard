# VoiceNet Bridge Progress

Updated: 2026-12-29

## Completed

- Audited the repository structure, current branch, dirty worktree, recent
  history, OpenCode/DeepSeek/Muse catalog entries, Antigravity setup, MCP,
  Codespaces and CI configuration.
- Created isolated branch `feature/voicenet-bridge`.
- Added repository/ecosystem documentation without overwriting existing docs.
- Implemented the first Python framed FSK modem and deterministic tests.
- Defined and wired the first `VNLP-1` binary wire profile: AFSK-600,
  packet type, priority, sequence/ACK fields and CRC-16.
- Implemented a token-authenticated SQLite gateway prototype and tests.
- Added the independent Kotlin Android project shell with dashboard, queue,
  network status and experimental VPN service scaffold.
- Added Android `AudioTrack`/`AudioRecord` binary FSK transport with CRC-checked
  VNLP frames, receiver-first instructions, automatic ACK, and one bounded retry.
- Added an explicit call-side-channel mode for a user-started cellular call with
  manual speakerphone. It selects the communication audio route but does not
  request protected `VOICE_CALL` capture.
- Added `VOICENET_CALL_TEST.md` with the two-phone procedure and failure criteria.
- Verified the installed Android APK can transmit a binary acoustic frame and
  can complete an 8-second microphone receive attempt without crashing.

## Current task

Validate the call-side-channel Android build in GitHub Actions, then perform a
genuine two-device measurement during a normal cellular call. A second Android
device is not currently connected to this workspace.

## Pending

- Real two-device call-side-channel measurements and call-bearer feasibility.
- VNLP token scheduling, bounded retransmission and measured FEC.
- Adaptive rate and measured FEC.
- Gateway delivery acknowledgements and monitoring dashboard.
- Controlled cellular bearer research.
- VPN packet routing, only after transport evidence.
- Verified AI/Codespaces status adapter.

## Build status

- Python: `6` unittest cases passed on 2026-12-29.
- Modem CLI: deterministic `hello VoiceNet` loopback decoded successfully.
- Python bytecode compile: passed for modem and gateway.
- Android local build: unavailable; `./gradlew` reported that no `JAVA_HOME`
  or `java` executable is available in this Termux workspace.
- GitHub Actions run `52582075232` passed on commit `7ee9bb0`: Python tests,
  Android unit tests, debug/release APK builds, SHA-256 verification and
  artifact upload. Artifact: `voicenet-bridge-apks-13` (not expired).
- Release artifact SHA-256: `7af1cb929b2995dab0e91b724488f6ea126f5bde4bd6973a7ad8b3af13e7d827`.
- The release APK was installed on the connected Xiaomi device; package
  `com.voicenet.bridge`, `versionName=0.1.1`, `versionCode=2` verified.
- Runtime smoke-test opened the new call-side-channel UI and selected the
  speakerphone communication route successfully on the connected device.
- Single-device runtime smoke-test exercised transmit plus the bounded retry;
  it correctly ended with `no ACK after 1 retry` because no second sender or
  receiver was connected.
- Local Android rebuild remains unavailable because this Termux workspace has
  no Java runtime; the hosted workflow is the authoritative Android build.

## Known limitations

The modem is a controlled PCM/WAV experiment. Android cannot be assumed to
access or alter carrier call audio. The VPN service is intentionally a shell,
not an internet tunnel.

## Next recommended action

Connect a second Android device, place a normal cellular call, enable
speakerphone on both ends, press `PREPARE CALL SIDE-CHANNEL MODE`, then start
`LISTEN FOR BINARY FRAME` on the receiver before pressing
`TRANSMIT BINARY TEXT BY SPEAKER` on the sender. Record range, latency, packet
loss and ACK success; do not label the result a direct call-audio or hotspot
tunnel.
