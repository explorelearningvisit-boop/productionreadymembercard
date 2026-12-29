# VoiceNet Bridge Implementation Plan

## Phases

1. Repository investigation and architecture docs — complete on this branch.
2. Python audio modem prototype — initial FSK framed loopback implemented.
3. Bidirectional controlled-device text experiment — next; add live PCM
   capture/playback and measure loss/latency.
4. Kotlin Android client and modem integration — client shell and queue first;
   audio I/O remains gated by measurements.
5. Reliable transport — ACK/retry, adaptive rate, FEC and packet-loss model.
6. Cellular voice-bearer feasibility — controlled, consented measurements only;
   no call-audio interception or telecom bypass.
7. Remote gateway — token-authenticated queue prototype implemented; add
   delivery acknowledgements and monitoring.
8. VPNService — scaffold only; implement packet routing only after transport
   reliability and authorization are demonstrated.
9. AI/Codespaces integration — adapter contracts, verified APIs/webhooks only.
10. Test, document and deliver — CI artifact, APK verification and limitation
    report.

## Acceptance gates

- Every transport claim has sample rate, baud, packet size, loss, latency and
  test fixture evidence.
- Important control packets cannot be starved by media packets.
- Android UI says “experimental” when transport is not verified.
- Gateway refuses unauthenticated message operations.
- No feature claims access to ordinary cellular call audio.
- APK is built by the VoiceNet workflow and published as a separate artifact.
