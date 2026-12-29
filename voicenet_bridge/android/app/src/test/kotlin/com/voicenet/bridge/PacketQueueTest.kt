package com.voicenet.bridge

import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class PacketQueueTest {
    @Test
    fun urgentPackets_areDeliveredBeforeMedia() {
        val queue = PacketQueue()
        queue.offer(BridgePacket("image", priority = 3, createdAtMillis = 1))
        queue.offer(BridgePacket("status", priority = 1, createdAtMillis = 2))
        assertEquals("status", queue.poll()?.payload)
        assertEquals("image", queue.poll()?.payload)
    }

    @Test
    fun invalidPriority_isRejected() {
        assertThrows(IllegalArgumentException::class.java) { BridgePacket("bad", priority = 0) }
    }
}
