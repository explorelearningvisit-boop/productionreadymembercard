#!/usr/bin/env python3
"""Dependency-free framed FSK modem for controlled VoiceNet experiments.

This module produces/consumes PCM samples and WAV files. It deliberately does
not claim access to Android's carrier call-audio path. The first baseline is
intended for cable, speaker/microphone, and deterministic loopback tests.
"""

from __future__ import annotations

import argparse
import json
import math
import struct
import wave
from dataclasses import dataclass
from pathlib import Path


MAGIC = b"VN"
VERSION = 1
PACKET_DATA = 1
PACKET_ACK = 2
PACKET_NACK = 3
PACKET_HELLO = 4
PACKET_BYE = 5
FLAG_ACK_REQUIRED = 0x01
FLAG_FEC_PRESENT = 0x02
PREAMBLE = b"\x55" * 8
START = 0xD3
HEADER_FORMAT = ">2sBBBBHHH"
HEADER_SIZE = struct.calcsize(HEADER_FORMAT)
MAX_PAYLOAD = 4096


class FrameError(ValueError):
    """Raised when a received frame fails synchronization or integrity checks."""


@dataclass(frozen=True)
class ModemConfig:
    sample_rate: int = 8_000
    baud: int = 600
    mark_hz: int = 1_200
    space_hz: int = 2_200
    amplitude: float = 0.65

    @property
    def samples_per_bit(self) -> int:
        return max(1, round(self.sample_rate / self.baud))


@dataclass(frozen=True)
class DecodedPacket:
    payload: bytes
    sequence: int
    flags: int
    packet_type: int
    priority: int
    ack_sequence: int
    samples_consumed: int


def crc16_ccitt(data: bytes, initial: int = 0xFFFF) -> int:
    crc = initial
    for byte in data:
        crc ^= byte << 8
        for _ in range(8):
            crc = ((crc << 1) ^ 0x1021) & 0xFFFF if crc & 0x8000 else (crc << 1) & 0xFFFF
    return crc


def build_frame(
    payload: bytes,
    sequence: int = 0,
    flags: int = 0,
    packet_type: int = PACKET_DATA,
    priority: int = 1,
    ack_sequence: int = 0,
) -> bytes:
    if len(payload) > MAX_PAYLOAD:
        raise ValueError(f"payload exceeds {MAX_PAYLOAD} bytes")
    if priority not in (1, 2, 3, 4):
        raise ValueError("priority must be between 1 and 4")
    header = struct.pack(
        HEADER_FORMAT,
        MAGIC,
        VERSION,
        packet_type & 0xFF,
        flags & 0xFF,
        priority,
        sequence & 0xFFFF,
        ack_sequence & 0xFFFF,
        len(payload),
    )
    body = header + payload
    return PREAMBLE + bytes((START,)) + body + struct.pack(">H", crc16_ccitt(body))


def _bits_lsb_first(data: bytes) -> list[int]:
    return [(byte >> bit) & 1 for byte in data for bit in range(8)]


def encode_fsk(
    payload: bytes,
    sequence: int = 0,
    flags: int = 0,
    packet_type: int = PACKET_DATA,
    priority: int = 1,
    ack_sequence: int = 0,
    config: ModemConfig | None = None,
) -> list[int]:
    cfg = config or ModemConfig()
    frame = build_frame(
        payload,
        sequence=sequence,
        flags=flags,
        packet_type=packet_type,
        priority=priority,
        ack_sequence=ack_sequence,
    )
    out: list[int] = []
    phase = 0.0
    for bit in _bits_lsb_first(frame):
        frequency = cfg.mark_hz if bit == 1 else cfg.space_hz
        step = 2.0 * math.pi * frequency / cfg.sample_rate
        for _ in range(cfg.samples_per_bit):
            out.append(round(cfg.amplitude * 32767 * math.sin(phase)))
            phase += step
    return out


def _tone_power(samples: list[int], frequency: int, sample_rate: int) -> float:
    if not samples:
        return 0.0
    omega = 2.0 * math.pi * frequency / sample_rate
    cosine = sum(sample * math.cos(omega * idx) for idx, sample in enumerate(samples))
    sine = sum(sample * math.sin(omega * idx) for idx, sample in enumerate(samples))
    return (cosine * cosine + sine * sine) / len(samples)


def _demodulate_bits(samples: list[int], cfg: ModemConfig, offset: int) -> list[int]:
    step = cfg.samples_per_bit
    bits: list[int] = []
    for start in range(offset, len(samples) - step + 1, step):
        window = samples[start : start + step]
        mark = _tone_power(window, cfg.mark_hz, cfg.sample_rate)
        space = _tone_power(window, cfg.space_hz, cfg.sample_rate)
        bits.append(1 if mark > space else 0)
    return bits


def _bytes_from_bits(bits: list[int]) -> bytes:
    usable = len(bits) - len(bits) % 8
    values = bytearray()
    for pos in range(0, usable, 8):
        value = 0
        for bit in range(8):
            value |= bits[pos + bit] << bit
        values.append(value)
    return bytes(values)


def decode_samples(samples: list[int], config: ModemConfig | None = None) -> DecodedPacket:
    cfg = config or ModemConfig()
    marker = PREAMBLE + bytes((START,))
    for offset in range(cfg.samples_per_bit):
        received = _bytes_from_bits(_demodulate_bits(samples, cfg, offset))
        start = received.find(marker)
        if start < 0:
            continue
        frame_start = start + len(marker)
        if len(received) < frame_start + HEADER_SIZE + 2:
            continue
        header = received[frame_start : frame_start + HEADER_SIZE]
        magic, version, packet_type, flags, priority, sequence, ack_sequence, length = struct.unpack(HEADER_FORMAT, header)
        if magic != MAGIC or version != VERSION or priority not in (1, 2, 3, 4) or length > MAX_PAYLOAD:
            continue
        end = frame_start + HEADER_SIZE + length + 2
        if len(received) < end:
            continue
        body = received[frame_start : frame_start + HEADER_SIZE + length]
        expected = struct.unpack(">H", received[end - 2 : end])[0]
        if crc16_ccitt(body) != expected:
            raise FrameError("CRC mismatch")
        return DecodedPacket(
            payload=received[frame_start + HEADER_SIZE : frame_start + HEADER_SIZE + length],
            sequence=sequence,
            flags=flags,
            packet_type=packet_type,
            priority=priority,
            ack_sequence=ack_sequence,
            samples_consumed=end * 8 * cfg.samples_per_bit + offset,
        )
    raise FrameError("frame synchronization failed")


def write_wav(path: str | Path, samples: list[int], sample_rate: int = 8_000) -> None:
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(sample_rate)
        wav.writeframes(struct.pack("<" + "h" * len(samples), *samples))


def read_wav(path: str | Path) -> tuple[list[int], int]:
    with wave.open(str(path), "rb") as wav:
        if wav.getnchannels() != 1 or wav.getsampwidth() != 2:
            raise ValueError("expected mono 16-bit PCM WAV")
        rate = wav.getframerate()
        raw = wav.readframes(wav.getnframes())
    return list(struct.unpack("<" + "h" * (len(raw) // 2), raw)), rate


def _parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    encode = sub.add_parser("encode")
    encode.add_argument("--text", required=True)
    encode.add_argument("--output", required=True)
    decode = sub.add_parser("decode")
    decode.add_argument("--input", required=True)
    loop = sub.add_parser("loopback")
    loop.add_argument("--text", required=True)
    return parser


def main() -> int:
    args = _parser().parse_args()
    if args.command == "encode":
        samples = encode_fsk(args.text.encode("utf-8"), sequence=1)
        write_wav(args.output, samples)
        print(json.dumps({"output": str(args.output), "samples": len(samples), "bytes": len(args.text.encode('utf-8'))}))
        return 0
    if args.command == "decode":
        samples, rate = read_wav(args.input)
        packet = decode_samples(samples, ModemConfig(sample_rate=rate))
        print(json.dumps({"sequence": packet.sequence, "flags": packet.flags, "text": packet.payload.decode("utf-8")}))
        return 0
    samples = encode_fsk(args.text.encode("utf-8"), sequence=1)
    packet = decode_samples(samples)
    print(json.dumps({"ok": packet.payload.decode("utf-8") == args.text, "samples": len(samples), "text": packet.payload.decode("utf-8")}))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
