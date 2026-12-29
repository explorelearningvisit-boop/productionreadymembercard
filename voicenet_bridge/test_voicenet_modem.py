import random
import unittest

from audio_modem.voicenet_modem import (
    FLAG_ACK_REQUIRED,
    FrameError,
    ModemConfig,
    PACKET_DATA,
    decode_samples,
    encode_fsk,
)


class VoiceNetModemTest(unittest.TestCase):
    def test_fsk_loopback_preserves_payload_metadata(self):
        samples = encode_fsk(
            b"hello VoiceNet",
            sequence=42,
            flags=FLAG_ACK_REQUIRED,
            packet_type=PACKET_DATA,
            priority=1,
            ack_sequence=9,
        )
        decoded = decode_samples(samples)
        self.assertEqual(decoded.payload, b"hello VoiceNet")
        self.assertEqual(decoded.sequence, 42)
        self.assertEqual(decoded.flags, FLAG_ACK_REQUIRED)
        self.assertEqual(decoded.packet_type, PACKET_DATA)
        self.assertEqual(decoded.priority, 1)
        self.assertEqual(decoded.ack_sequence, 9)

    def test_wav_scale_does_not_require_exact_sample_count(self):
        cfg = ModemConfig(sample_rate=8_000, baud=500)
        samples = encode_fsk("नमस्ते".encode(), sequence=7, config=cfg)
        decoded = decode_samples(samples, cfg)
        self.assertEqual(decoded.payload.decode(), "नमस्ते")

    def test_noise_that_destroys_sync_is_reported(self):
        random.seed(7)
        samples = [random.randint(-500, 500) for _ in range(800)]
        with self.assertRaises(FrameError):
            decode_samples(samples)

    def test_payload_limit_is_explicit(self):
        with self.assertRaises(ValueError):
            encode_fsk(b"x" * 4097)


if __name__ == "__main__":
    unittest.main()
