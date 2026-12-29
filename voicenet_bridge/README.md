# VoiceNet Bridge Experimental Prototype

This directory is independent of the BAD GYM application source.

## Python modem and gateway

The modem uses framed binary packets over baseline FSK. It is intentionally
dependency-free so the first experiment can run in a Codespace or ordinary
Python 3 installation.

```bash
python3 -m unittest discover -s voicenet_bridge -p 'test_*.py'
python3 voicenet_bridge/audio_modem/voicenet_modem.py loopback --text 'hello VoiceNet'
python3 voicenet_bridge/audio_modem/voicenet_modem.py encode --text 'hello' --output sample.wav
python3 voicenet_bridge/audio_modem/voicenet_modem.py decode --input sample.wav
```

The gateway requires a token and stores queued messages in SQLite:

```bash
export VOICENET_GATEWAY_TOKEN='use-a-local-secret'
python3 voicenet_bridge/gateway/server.py --bind 127.0.0.1 --port 8787
```

It is a message relay prototype, not an open internet proxy.

## Android

`android/` is a standalone Kotlin application with package
`com.voicenet.bridge`. It has a dashboard, queue model, network status and an
explicitly experimental `VpnService` shell. Its call-side-channel mode uses
audible speaker/microphone tones during a user-started voice call; it does not
access the protected cellular call stream and does not route general traffic.

For the distant call experiment, start a normal call on both phones, manually
enable speakerphone, press **Listen** on the receiver, and then **Transmit** on
the sender. A successful result must be measured on real devices; a loopback
test alone does not prove cellular-call transport.
