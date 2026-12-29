package com.voicenet.bridge

import android.content.Intent
import android.net.VpnService

/**
 * Deliberately empty VPN shell. Establishing a VPN without a measured,
 * authorized transport would black-hole traffic, so routing is not enabled in
 * this prototype. The class exists to keep the future integration boundary
 * explicit and testable.
 */
class VoiceNetVpnService : VpnService() {
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        stopSelf(startId)
        return START_NOT_STICKY
    }
}
