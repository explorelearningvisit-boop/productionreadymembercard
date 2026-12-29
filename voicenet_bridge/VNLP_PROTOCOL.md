# VNLP-1 — VoiceNet Link Protocol

VNLP is a binary link protocol for a noisy, narrow voice-band transport. It
does not attempt to access or bypass Android's protected carrier call-audio
streams. The physical experiment is acoustic speaker/microphone coupling, a
user-started call with speakerphone enabled on both ends, or an authorized
audio interface. The Android call mode is only a side-channel through the
physical speaker and microphone, not access to the carrier's protected
uplink/downlink stream.

## Physical profile: VN-AFSK-600

- Modulation: binary AFSK/2-FSK.
- Initial rate: 600 bit/s. A 1200 bit/s profile is negotiated only after
  measured packet-loss and latency tests pass.
- Mark/space baseline: 1200 Hz / 2200 Hz. These are Bell-202-like voice-band
  tones, not a claim of Bell-202 interoperability.
- Samples: mono PCM, 8 kHz, 16-bit in the controlled prototype.
- Link mode: token-controlled half-duplex at the packet layer. The cellular
  call may be full-duplex, but simultaneous modem transmissions create
  collisions and echo.

## Binary frame

All fields are transmitted as bytes; text is UTF-8 only inside a `TEXT`
payload. There is no JSON on the audio link.

```text
PREAMBLE(8 x 0x55)
START(0xD3)
MAGIC(2) VERSION(1) TYPE(1) FLAGS(1) PRIORITY(1)
SEQUENCE(2) ACK_SEQUENCE(2) LENGTH(2)
PAYLOAD(LENGTH)
CRC16-CCITT(2)
```

Types:

| Value | Type | Meaning |
|---:|---|---|
| 1 | DATA | text, JSON bytes or a chunk |
| 2 | ACK | received sequence acknowledged |
| 3 | NACK | request retransmission |
| 4 | HELLO | capability and profile negotiation |
| 5 | BYE | orderly link shutdown |

Priorities are 1 (control/text), 2 (JSON/log), 3 (image/audio), and 4
(experimental bulk). The sender must never transmit a priority-4 frame while a
priority-1 frame is waiting.

## Call-side-channel boundary

Android third-party apps cannot request `VOICE_CALL`, `VOICE_UPLINK`, or
`VOICE_DOWNLINK` capture; those sources require the system-only
`CAPTURE_AUDIO_OUTPUT` permission. Therefore VoiceNet does not claim to inject
tones into a call internally or to create a hotspot over a normal call. The
only app-only experiment is audible tone coupling while the user has placed a
call and enabled speakerphone. A true call-bearer data modem would require a
carrier-supported data service or an external/privileged modem endpoint.

## Reliability

1. `HELLO` exchanges supported profiles and maximum frame size.
2. A sender owns the transmit token for one frame or one short burst.
3. Receiver validates CRC and sequence, then returns `ACK` or `NACK`.
4. Missing ACK triggers bounded retransmission with exponential backoff.
5. After measured error rates are known, add interleaving and rate-1/2 FEC;
   do not enable an unmeasured FEC profile by default.

The protocol can later carry a gateway message envelope, but gateway JSON is
outside the audio wire format. This keeps the bearer compact and makes the
binary link independently testable.
