package com.voicenet.bridge

data class ConnectionSnapshot(
    val internetAvailable: Boolean = false,
    val gatewayReachable: Boolean = false,
    val voiceTransportReady: Boolean = false,
    val uploadedBytes: Long = 0,
    val downloadedBytes: Long = 0,
    val packetLossPercent: Double? = null,
    val latencyMillis: Long? = null,
)
