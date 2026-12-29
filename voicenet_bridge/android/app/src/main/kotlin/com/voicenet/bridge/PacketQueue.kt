package com.voicenet.bridge

import java.util.PriorityQueue
import java.util.UUID

data class BridgePacket(
    val payload: String,
    val priority: Int,
    val id: String = UUID.randomUUID().toString(),
    val createdAtMillis: Long = System.currentTimeMillis(),
) {
    init {
        require(priority in 1..4) { "priority must be between 1 and 4" }
    }
}

class PacketQueue {
    private val packets = PriorityQueue<BridgePacket>(compareBy<BridgePacket> { it.priority }.thenBy { it.createdAtMillis })

    @Synchronized
    fun offer(packet: BridgePacket) {
        packets.add(packet)
    }

    @Synchronized
    fun poll(): BridgePacket? = packets.poll()

    @Synchronized
    fun size(): Int = packets.size

    @Synchronized
    fun snapshot(): List<BridgePacket> = packets.toList().sortedWith(compareBy<BridgePacket> { it.priority }.thenBy { it.createdAtMillis })
}
