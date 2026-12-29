package com.badgym.runner_hud

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Reschedules background server/Codespace watchdog on phone reboot or APK update. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val prefs = HudPrefs(context)
        if (prefs.bgAlertsEnabled) {
            HudAlarmReceiver.scheduleNext(context, immediateMs = 3_000L)
        }
    }
}
