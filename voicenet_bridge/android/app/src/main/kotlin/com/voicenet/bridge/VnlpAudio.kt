package com.voicenet.bridge

import android.media.AudioFormat
import android.media.AudioRecord
import android.media.AudioTrack
import android.media.MediaRecorder
import android.media.AudioAttributes
import android.media.AudioManager
import kotlin.math.cos
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.PI

data class VnlpFrame(
    val payload: ByteArray,
    val sequence: Int,
    val packetType: Int,
    val flags: Int,
    val priority: Int,
    val ackSequence: Int,
)

object VnlpAudio {
    const val SAMPLE_RATE = 8_000
    const val BAUD = 600
    const val SAMPLES_PER_BIT = 13
    const val MARK_HZ = 1_200
    const val SPACE_HZ = 2_200
    const val PACKET_DATA = 1
    const val PACKET_ACK = 2
    const val PACKET_NACK = 3
    private const val MAGIC_0 = 0x56
    private const val MAGIC_1 = 0x4E
    private const val VERSION = 1
    private const val START = 0xD3
    private const val PREAMBLE_BYTES = 8
    private const val HEADER_SIZE = 12
    private const val MAX_PAYLOAD = 512

    fun crc16(data: ByteArray): Int {
        var crc = 0xFFFF
        for (value in data) {
            crc = crc xor ((value.toInt() and 0xFF) shl 8)
            repeat(8) {
                crc = if ((crc and 0x8000) != 0) ((crc shl 1) xor 0x1021) and 0xFFFF else (crc shl 1) and 0xFFFF
            }
        }
        return crc
    }

    fun frameBytes(
        payload: ByteArray,
        sequence: Int,
        packetType: Int = PACKET_DATA,
        flags: Int = 1,
        priority: Int = 1,
        ackSequence: Int = 0,
    ): ByteArray {
        require(payload.size <= MAX_PAYLOAD) { "payload exceeds $MAX_PAYLOAD bytes" }
        require(priority in 1..4) { "priority must be between 1 and 4" }
        val header = byteArrayOf(
            MAGIC_0.toByte(), MAGIC_1.toByte(), VERSION.toByte(), packetType.toByte(), flags.toByte(), priority.toByte(),
            ((sequence ushr 8) and 0xFF).toByte(), (sequence and 0xFF).toByte(),
            ((ackSequence ushr 8) and 0xFF).toByte(), (ackSequence and 0xFF).toByte(),
            ((payload.size ushr 8) and 0xFF).toByte(), (payload.size and 0xFF).toByte(),
        )
        val body = header + payload
        val crc = crc16(body)
        return ByteArray(PREAMBLE_BYTES + 1 + body.size + 2).also { output ->
            java.util.Arrays.fill(output, 0, PREAMBLE_BYTES, 0x55.toByte())
            output[PREAMBLE_BYTES] = START.toByte()
            body.copyInto(output, PREAMBLE_BYTES + 1)
            output[output.lastIndex - 1] = ((crc ushr 8) and 0xFF).toByte()
            output[output.lastIndex] = (crc and 0xFF).toByte()
        }
    }

    fun encode(
        payload: ByteArray,
        sequence: Int,
        packetType: Int = PACKET_DATA,
        flags: Int = 1,
        priority: Int = 1,
        ackSequence: Int = 0,
    ): ShortArray {
        val bytes = frameBytes(payload, sequence, packetType, flags, priority, ackSequence)
        val samples = ShortArray(bytes.size * 8 * SAMPLES_PER_BIT)
        var cursor = 0
        var phase = 0.0
        for (value in bytes) {
            val unsigned = value.toInt() and 0xFF
            for (bit in 0 until 8) {
                val one = ((unsigned ushr bit) and 1) == 1
                val frequency = if (one) MARK_HZ else SPACE_HZ
                val step = 2.0 * PI * frequency / SAMPLE_RATE
                repeat(SAMPLES_PER_BIT) {
                    samples[cursor++] = (0.50 * Short.MAX_VALUE * sin(phase)).roundToInt().toShort()
                    phase += step
                }
            }
        }
        return samples
    }

    fun decode(samples: ShortArray): VnlpFrame? {
        val marker = ByteArray(PREAMBLE_BYTES + 1).also {
            java.util.Arrays.fill(it, 0, PREAMBLE_BYTES, 0x55.toByte())
            it[PREAMBLE_BYTES] = START.toByte()
        }
        for (offset in 0 until SAMPLES_PER_BIT) {
            val bytes = demodulateBytes(samples, offset)
            val markerIndex = bytes.indexOfSubsequence(marker)
            if (markerIndex < 0) continue
            val frameStart = markerIndex + marker.size
            if (bytes.size < frameStart + HEADER_SIZE + 2) continue
            val header = bytes.copyOfRange(frameStart, frameStart + HEADER_SIZE)
            if ((header[0].toInt() and 0xFF) != MAGIC_0 || (header[1].toInt() and 0xFF) != MAGIC_1) continue
            if ((header[2].toInt() and 0xFF) != VERSION) continue
            val packetType = header[3].toInt() and 0xFF
            val flags = header[4].toInt() and 0xFF
            val priority = header[5].toInt() and 0xFF
            val sequence = u16(header, 6)
            val ackSequence = u16(header, 8)
            val length = u16(header, 10)
            if (priority !in 1..4 || length > MAX_PAYLOAD) continue
            val end = frameStart + HEADER_SIZE + length + 2
            if (bytes.size < end) continue
            val body = bytes.copyOfRange(frameStart, frameStart + HEADER_SIZE + length)
            val expected = u16(bytes, end - 2)
            if (crc16(body) != expected) continue
            return VnlpFrame(body.copyOfRange(HEADER_SIZE, body.size), sequence, packetType, flags, priority, ackSequence)
        }
        return null
    }

    private fun demodulateBytes(samples: ShortArray, offset: Int): ByteArray {
        val bits = ArrayList<Int>()
        var cursor = offset
        while (cursor + SAMPLES_PER_BIT <= samples.size) {
            var markCos = 0.0
            var markSin = 0.0
            var spaceCos = 0.0
            var spaceSin = 0.0
            for (index in 0 until SAMPLES_PER_BIT) {
                val sample = samples[cursor + index].toDouble()
                val markAngle = 2.0 * PI * MARK_HZ * index / SAMPLE_RATE
                val spaceAngle = 2.0 * PI * SPACE_HZ * index / SAMPLE_RATE
                markCos += sample * cos(markAngle)
                markSin += sample * sin(markAngle)
                spaceCos += sample * cos(spaceAngle)
                spaceSin += sample * sin(spaceAngle)
            }
            val markPower = markCos * markCos + markSin * markSin
            val spacePower = spaceCos * spaceCos + spaceSin * spaceSin
            bits += if (markPower > spacePower) 1 else 0
            cursor += SAMPLES_PER_BIT
        }
        val output = ByteArray(bits.size / 8)
        for (position in output.indices) {
            var value = 0
            for (bit in 0 until 8) value = value or (bits[position * 8 + bit] shl bit)
            output[position] = value.toByte()
        }
        return output
    }

    private fun u16(data: ByteArray, offset: Int): Int = ((data[offset].toInt() and 0xFF) shl 8) or (data[offset + 1].toInt() and 0xFF)

    private fun ByteArray.indexOfSubsequence(needle: ByteArray): Int {
        if (needle.isEmpty() || needle.size > size) return -1
        for (start in 0..(size - needle.size)) {
            var matches = true
            for (index in needle.indices) if (this[start + index] != needle[index]) { matches = false; break }
            if (matches) return start
        }
        return -1
    }
}

class AudioTransport {
    @Volatile
    private var callSideChannel = false

    fun setCallSideChannel(enabled: Boolean) {
        callSideChannel = enabled
    }

    fun transmit(frame: ShortArray) {
        val usage = if (callSideChannel) {
            AudioAttributes.USAGE_VOICE_COMMUNICATION
        } else {
            AudioAttributes.USAGE_MEDIA
        }
        val track = AudioTrack(
            AudioAttributes.Builder().setUsage(usage).setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build(),
            AudioFormat.Builder().setEncoding(AudioFormat.ENCODING_PCM_16BIT).setSampleRate(VnlpAudio.SAMPLE_RATE).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).build(),
            frame.size * 2,
            AudioTrack.MODE_STATIC,
            AudioManager.AUDIO_SESSION_ID_GENERATE,
        )
        try {
            track.write(frame, 0, frame.size)
            track.play()
            Thread.sleep((frame.size * 1_000L / VnlpAudio.SAMPLE_RATE) + 120L)
        } finally {
            track.stop()
            track.release()
        }
    }

    fun listen(durationMs: Long): VnlpFrame? {
        val min = AudioRecord.getMinBufferSize(VnlpAudio.SAMPLE_RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT)
        val bufferSize = maxOf(min, VnlpAudio.SAMPLE_RATE * 2)
        val record = AudioRecord(MediaRecorder.AudioSource.MIC, VnlpAudio.SAMPLE_RATE, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, bufferSize)
        val samples = ShortArray((VnlpAudio.SAMPLE_RATE * durationMs / 1_000L).toInt())
        val chunk = ShortArray(VnlpAudio.SAMPLE_RATE)
        var cursor = 0
        return try {
            record.startRecording()
            while (cursor < samples.size) {
                val count = record.read(chunk, 0, minOf(chunk.size, samples.size - cursor))
                if (count <= 0) break
                chunk.copyInto(samples, cursor, 0, count)
                cursor += count
                // Return as soon as a complete short frame is decoded. This keeps
                // the receiver fast enough to send an acoustic ACK before the
                // sender's retry window closes.
                val decoded = VnlpAudio.decode(samples.copyOf(cursor))
                if (decoded != null) return decoded
            }
            VnlpAudio.decode(if (cursor == samples.size) samples else samples.copyOf(cursor))
        } finally {
            record.stop()
            record.release()
        }
    }
}
