# VoiceNet Bridge call-side-channel test

## What this test proves

It tests whether the specific phone pair and carrier preserve audible FSK
tones when a normal voice call is active. It does **not** prove that the app
can read the protected call uplink/downlink, and it does not create a general
IP or hotspot tunnel.

## Two-phone procedure

1. Install the same `com.voicenet.bridge` release APK (version `0.1.1`) on both phones.
2. Place and answer a normal cellular voice call between the phones.
3. Enable speakerphone manually on both phones; do not use Bluetooth or a
   headset for the first test.
4. Open VoiceNet Bridge on both phones and press `Prepare call side-channel
   mode`.
5. On the receiving phone press `Listen for binary frame` first.
6. On the sending phone enter a short text (start with `VNLP ping`) and press
   `Transmit binary text by speaker`.
7. Record whether the receiver displays `RX ... ACK sent` and the sender
   displays `ACK confirmed`.

Repeat at least ten times and record successful packets, failed packets,
round-trip ACK latency, and the distance between the phones. Test with the
phones in different locations after the first successful call, because the
cellular call—not physical proximity—is the intended bearer.

## Expected failure modes

- `RX error` or an immediate microphone failure means the handset's call owns
  the audio input; a third-party app cannot override that restriction.
- `No valid VNLP frame` means the call path, speakerphone route, voice codec,
  gain control, or echo suppression did not preserve this tone profile.
- A successful text packet is still only a low-rate acoustic side-channel. It
  must not be described as direct call-audio access or as internet sharing.

## If a true call-bearer modem is required

The app-only route is insufficient. Use a carrier-supported circuit-switched
data service where available, or an authorized external/privileged modem with
an audio/PCM interface. That changes the hardware and carrier requirements;
it is not something a normal APK can enable by adding a permission.
