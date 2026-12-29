package com.voicenet.bridge

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Test

class VnlpAudioTest {
    @Test
    fun binaryAudioLoopback_roundTripsTextAndMetadata() {
        val audio = VnlpAudio.encode("hello two devices".toByteArray(), sequence = 17, priority = 1, ackSequence = 8)
        val frame = VnlpAudio.decode(audio)
        assertNotNull(frame)
        assertEquals(17, frame?.sequence)
        assertEquals(8, frame?.ackSequence)
        assertEquals(1, frame?.priority)
        assertArrayEquals("hello two devices".toByteArray(), frame?.payload)
    }

    @Test
    fun corruptAudio_isRejectedByCrc() {
        val audio = VnlpAudio.encode("integrity".toByteArray(), sequence = 1)
        val corruptionStart = (8 + 1 + 12) * 8 * VnlpAudio.SAMPLES_PER_BIT
        for (index in corruptionStart until corruptionStart + (VnlpAudio.SAMPLES_PER_BIT * 8)) audio[index] = 0
        assertEquals(null, VnlpAudio.decode(audio))
    }

    @Test
    fun ackFrame_roundTripsWithEmptyPayload() {
        val audio = VnlpAudio.encode(
            payload = ByteArray(0),
            sequence = 22,
            packetType = VnlpAudio.PACKET_ACK,
            flags = 0,
            priority = 2,
            ackSequence = 17,
        )
        val frame = VnlpAudio.decode(audio)
        assertNotNull(frame)
        assertEquals(VnlpAudio.PACKET_ACK, frame?.packetType)
        assertEquals(17, frame?.ackSequence)
        assertEquals(0, frame?.payload?.size)
    }
}
