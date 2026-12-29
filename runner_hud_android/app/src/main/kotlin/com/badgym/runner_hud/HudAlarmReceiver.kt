package com.badgym.runner_hud

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import java.util.concurrent.Executors

/**
 * Background watchdog using AlarmManager so mobile automatically detects
 * Server/AntiGem/Codespace ON/OFF transitions even when HUD & MainActivity are closed.
 */
class HudAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val prefs = HudPrefs(context)
        if (!prefs.bgAlertsEnabled) return

        val pending = goAsync()
        Executors.newSingleThreadExecutor().execute {
            try {
                val snap = GitHubRunnerClient.fetchLightPulse(prefs)
                ServerLifecycleTracker.evaluateAndNotify(context, prefs, snap)
            } catch (_: Throwable) {
            } finally {
                scheduleNext(context)
                pending.finish()
            }
        }
    }

    companion object {
        fun scheduleNext(context: Context, immediateMs: Long? = null) {
            val prefs = HudPrefs(context)
            if (!prefs.bgAlertsEnabled) return
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val pi = PendingIntent.getBroadcast(
                context,
                7701,
                Intent(context, HudAlarmReceiver::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val delayMs = immediateMs ?: (prefs.bgWatchdogIntervalSec * 1_000L)
            val triggerAt = System.currentTimeMillis() + delayMs
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
        }

        fun cancel(context: Context) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val pi = PendingIntent.getBroadcast(
                context,
                7701,
                Intent(context, HudAlarmReceiver::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            am.cancel(pi)
        }
    }
}
