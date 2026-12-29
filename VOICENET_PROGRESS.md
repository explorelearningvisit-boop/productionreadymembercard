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

## Current task

Run the modem/gateway tests and prepare the standalone Android workflow. Local
Android execution is blocked until this workspace is opened in the configured
Codespace/Java environment.

## Pending

- Real speaker/microphone capture and two-device measurements.
- VNLP token scheduling, bounded retransmission and measured FEC.
- ACK/retransmission/FEC and adaptive rate.
- Android audio integration.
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
- GitHub Actions run `52560898393` passed on commit `ea792f8`: Python tests,
  Android unit tests, debug/release APK builds, SHA-256 verification and
  artifact upload. Artifact: `voicenet-bridge-apks-7` (not expired).

## Known limitations

The modem is a controlled PCM/WAV experiment. Android cannot be assumed to
access or alter carrier call audio. The VPN service is intentionally a shell,
not an internet tunnel.

## Next recommended action

Run `python3 -m unittest discover -s voicenet_bridge -p 'test_*.py'`, then build
`voicenet_bridge/android` with its Gradle wrapper or the Codespaces Gradle
environment.
