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
- Verified the installed Android APK can transmit a binary acoustic frame and
  can complete an 8-second microphone receive attempt without crashing.

## Current task

Validate the ACK/retry Android build in GitHub Actions, then perform a genuine
two-device speaker/microphone measurement. A second Android device is not
currently connected to this workspace.

## Pending

- Real two-device speaker/microphone measurements and call-bearer feasibility.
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
- GitHub Actions run `52578326344` passed on commit `efd5a5f`: Python tests,
  Android unit tests, debug/release APK builds, SHA-256 verification and
  artifact upload. Artifact: `voicenet-bridge-apks-11` (not expired).
- Release artifact SHA-256: `5df3b2222375d50699d88ff7de50784f49d5e3588895aced1ec278448eadd2c6`.
- The release APK was installed on the connected Xiaomi device; package
  `com.voicenet.bridge`, `versionName=0.1.0`, `versionCode=1` verified.
- Local Android rebuild remains unavailable because this Termux workspace has
  no Java runtime; the hosted workflow is the authoritative Android build.

## Known limitations

The modem is a controlled PCM/WAV experiment. Android cannot be assumed to
access or alter carrier call audio. The VPN service is intentionally a shell,
not an internet tunnel.

## Next recommended action

Connect a second Android device, install the same release APK, start
`LISTEN FOR BINARY FRAME` on the receiver, then press
`TRANSMIT BINARY TEXT BY SPEAKER` on the sender. Record range, latency, packet
loss and ACK success before considering cellular-call audio.
