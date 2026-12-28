package com.badgym.runner_hud

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import java.util.concurrent.Executors

/**
 * Lightweight 60-second background watchdog using AlarmManager so mobile gets
 * instant notifications when Codespace turns ON or stays ON past Stop Reminder,
 * even when the Floating HUD pill or MainActivity is closed.
 */
class HudAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val prefs = HudPrefs(context)
        if (prefs.githubToken.isBlank() || !prefs.bgAlertsEnabled) return

        val pending = goAsync()
        Executors.newSingleThreadExecutor().execute {
            try {
                val cs = GitHubRunnerClient.fetchCodespaceStatus(prefs)
                if (cs.errorText == null) {
                    handleLifecycleAndNotify(context, prefs, cs)
                }
            } catch (_: Throwable) {
            } finally {
                scheduleNext(context)
                pending.finish()
            }
        }
    }

    companion object {
        private const val ALERT_CHANNEL_ID = "badgym_codespace_alerts_channel"
        private const val ALERT_NOTIF_ID = 4111
        private const val INTERVAL_MS = 60_000L

        fun scheduleNext(context: Context) {
            val prefs = HudPrefs(context)
            if (prefs.githubToken.isBlank() || !prefs.bgAlertsEnabled) return
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val pi = PendingIntent.getBroadcast(
                context,
                7701,
                Intent(context, HudAlarmReceiver::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val triggerAt = System.currentTimeMillis() + INTERVAL_MS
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

        fun handleLifecycleAndNotify(context: Context, prefs: HudPrefs, cs: CodespaceStatus) {
            val now = System.currentTimeMillis()
            val prev = prefs.lastCsState
            val cur = cs.state

            if (cur.equals("Available", ignoreCase = true)) {
                if (!prev.equals("Available", ignoreCase = true)) {
                    prefs.csActiveSinceMs = now
                    prefs.quotaAlertWarnedForSessionMs = 0L
                    prefs.verifyStopUntilMs = 0L
                    if (prev.isNotBlank() && !RunnerStateBus.serviceRunning) {
                        sendAlert(
                            context,
                            "🟢 Codespace ON हो गया!",
                            "${cs.name} अभी चालू (Available) है। कोटा बचाने के लिए काम होते ही बंद करें।",
                            withStopAction = true,
                        )
                    }
                } else if (!RunnerStateBus.serviceRunning) {
                    if (prefs.csActiveSinceMs == 0L) prefs.csActiveSinceMs = now
                    val warnMs = prefs.runtimeWarnMinutes * 60_000L
                    val activeDur = now - prefs.csActiveSinceMs
                    val sinceLastWarn = now - prefs.quotaAlertWarnedForSessionMs
                    if (activeDur >= warnMs && (prefs.quotaAlertWarnedForSessionMs == 0L || sinceLastWarn >= 300_000L)) {
                        prefs.quotaAlertWarnedForSessionMs = now
                        val elapsed = GitHubRunnerClient.formatDuration(activeDur)
                        sendAlert(
                            context,
                            "🚨 Codespace $elapsed से ON है — Stop करें!",
                            "${cs.name} को तुरंत बंद करने के लिए 'Stop & Verify' दबाएँ।",
                            withStopAction = true,
                        )
                    }
                }
            } else if (cur.equals("Shutdown", ignoreCase = true)) {
                if (!prev.equals("Shutdown", ignoreCase = true) && prev.isNotBlank() && !RunnerStateBus.serviceRunning) {
                    prefs.csStoppedSinceMs = now
                    prefs.quotaAlertWarnedForSessionMs = 0L
                    sendAlert(
                        context,
                        "⚫ Codespace Stopped & Verified ✓",
                        "${cs.name} सुरक्षित बंद (Shutdown) हो गया है।",
                        withStopAction = false,
                    )
                    prefs.csActiveSinceMs = 0L
                }
            }
            if (!RunnerStateBus.serviceRunning) {
                prefs.lastCsState = cur
            }
        }

        private fun sendAlert(context: Context, title: String, msg: String, withStopAction: Boolean) {
            val nm = context.getSystemService(NotificationManager::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val ch = NotificationChannel(
                    ALERT_CHANNEL_ID,
                    "Codespace Start/Stop & Quota Alerts",
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = "Alerts whenever Codespace starts, runs long, or finishes Shutdown."
                    enableVibration(true)
                }
                nm.createNotificationChannel(ch)
            }
            val openPi = PendingIntent.getActivity(
                context,
                30,
                Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val b = Notification.Builder(context, ALERT_CHANNEL_ID)
                .setContentTitle(title)
                .setContentText(msg)
                .setStyle(Notification.BigTextStyle().bigText(msg))
                .setSmallIcon(android.R.drawable.stat_notify_sync_noanim)
                .setContentIntent(openPi)
                .setAutoCancel(true)
            if (withStopAction) {
                val stopSvc = PendingIntent.getService(
                    context,
                    31,
                    Intent(context, RunnerOverlayService::class.java).setAction(RunnerOverlayService.ACTION_STOP_CS),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                b.addAction(Notification.Action.Builder(null, "Stop & Verify ■", stopSvc).build())
            }
            nm.notify(ALERT_NOTIF_ID, b.build())
        }
    }
}
