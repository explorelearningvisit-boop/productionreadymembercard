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
        audio[audio.size / 2] = (audio[audio.size / 2].toInt() xor 0x7FFF).toShort()
        assertEquals(null, VnlpAudio.decode(audio))
    }
}
