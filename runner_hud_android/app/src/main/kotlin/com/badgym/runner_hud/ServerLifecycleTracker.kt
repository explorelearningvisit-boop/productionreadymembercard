package com.badgym.runner_hud

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build

/**
 * Single shared ON/OFF state detector & notifier used by MainActivity, RunnerOverlayService,
 * and HudAlarmReceiver. Detects both Codespace lifecycle (Available/Starting/ShuttingDown/Shutdown)
 * and live AntiGem/Monitor/Browser server availability (/healthz + telemetry).
 */
object ServerLifecycleTracker {
    private const val ALERT_CHANNEL_ID = "badgym_codespace_alerts_channel"
    private const val ALERT_ID_CS_ON = 4110
    private const val ALERT_ID_CS_STOP = 4112
    private const val ALERT_ID_QUOTA = 4113
    private const val ALERT_ID_SERVER = 4114
    private const val ALERT_ID_TEST = 4115

    fun ensureChannel(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = context.getSystemService(NotificationManager::class.java)
            val ch = NotificationChannel(
                ALERT_CHANNEL_ID,
                "Server & Codespace ON/OFF Alerts",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "Instant alerts whenever Codespace or AntiGem Server starts, restarts, or shuts down."
                enableVibration(true)
            }
            nm.createNotificationChannel(ch)
        }
    }

    @Synchronized
    fun evaluateAndNotify(context: Context, prefs: HudPrefs, snap: RunnerSnapshot?) {
        if (snap == null) return
        evaluateCodespace(context, prefs, snap.codespace, snap.workstation)
        evaluateServerPulse(context, prefs, snap.codespace, snap.workstation)
    }

    private fun evaluateCodespace(context: Context, prefs: HudPrefs, cs: CodespaceStatus?, ws: WorkstationTelemetry? = null) {
        val wsOnline = ws?.reachable == true
        if (cs == null || (cs.errorText != null && !wsOnline)) return
        val now = System.currentTimeMillis()
        val prev = prefs.lastCsState
        val cur = if (wsOnline) "Available" else cs.state

        if (cur.equals("Available", ignoreCase = true)) {
            if (!prev.equals("Available", ignoreCase = true)) {
                val parsedStart = GitHubRunnerClient.parseIso(cs.lastUsedIso)
                if (prefs.csActiveSinceMs == 0L) {
                    prefs.csActiveSinceMs = if (parsedStart > 0L && now - parsedStart < 86_400_000L && prev.isBlank()) parsedStart else now
                }
                prefs.quotaAlertWarnedForSessionMs = 0L
                prefs.verifyStopUntilMs = 0L
                prefs.appendTimelineEvent("🟢 Codespace ON (${cs.name})")
                if (prev.isNotBlank()) {
                    sendAlert(
                        context = context,
                        prefs = prefs,
                        notifId = ALERT_ID_CS_ON,
                        title = "🟢 Codespace Server ON!",
                        msg = "${cs.name} अभी चालू (Available) है। AntiGem और Cloud Browser चेक हो रहे हैं।",
                        withStopAction = true,
                        withOpenAntiGem = true,
                    )
                }
            } else {
                if (prefs.csActiveSinceMs == 0L) prefs.csActiveSinceMs = now
                val warnAfterMs = prefs.runtimeWarnMinutes * 60_000L
                val activeDur = now - prefs.csActiveSinceMs
                val sinceLastWarn = now - prefs.quotaAlertWarnedForSessionMs
                if (activeDur >= warnAfterMs && (prefs.quotaAlertWarnedForSessionMs == 0L || sinceLastWarn >= 300_000L)) {
                    prefs.quotaAlertWarnedForSessionMs = now
                    val elapsedStr = GitHubRunnerClient.formatDuration(activeDur)
                    prefs.appendTimelineEvent("🚨 Quota Alert: Codespace ON for $elapsedStr")
                    sendAlert(
                        context = context,
                        prefs = prefs,
                        notifId = ALERT_ID_QUOTA,
                        title = "🚨 Codespace $elapsedStr से ON है — Stop करें!",
                        msg = "${cs.name} लगातार $elapsedStr से चल रहा है। कोटा बचाने के लिए काम होते ही बंद करें।",
                        withStopAction = true,
                        withOpenAntiGem = false,
                    )
                }
            }
        } else if (cur.equals("Shutdown", ignoreCase = true)) {
            val wasVerifyStop = prefs.verifyStopUntilMs > 0L
            prefs.verifyStopUntilMs = 0L
            if (!prev.equals("Shutdown", ignoreCase = true)) {
                prefs.csStoppedSinceMs = now
                prefs.quotaAlertWarnedForSessionMs = 0L
                val ranMs = if (prefs.csActiveSinceMs > 0L) (now - prefs.csActiveSinceMs).coerceAtLeast(0L) else 0L
                val ranNote = if (ranMs > 0L) " (Session: ${GitHubRunnerClient.formatDuration(ranMs)})" else ""
                if (prev.isNotBlank() || wasVerifyStop) {
                    prefs.appendTimelineEvent("⚫ Codespace Shutdown ✓$ranNote")
                    sendAlert(
                        context = context,
                        prefs = prefs,
                        notifId = ALERT_ID_CS_STOP,
                        title = "⚫ Codespace Stopped & Verified ✓",
                        msg = "${cs.name} सुरक्षित बंद (Shutdown) हो गया है$ranNote। अब कोटा खर्च बंद है।",
                        withStopAction = false,
                        withOpenAntiGem = false,
                    )
                }
                prefs.csActiveSinceMs = 0L
            } else if (prefs.csStoppedSinceMs == 0L) {
                prefs.csStoppedSinceMs = GitHubRunnerClient.parseIso(cs.lastUsedIso).let { if (it > 0L) it else now }
            }
        } else if (cs.isTransitioning) {
            if (!prev.equals(cur, ignoreCase = true)) {
                val icon = if (cur.equals("ShuttingDown", ignoreCase = true)) "⏳" else "🟡"
                prefs.appendTimelineEvent("$icon Codespace $cur")
            }
            if (cur.equals("ShuttingDown", ignoreCase = true) && prefs.verifyStopUntilMs == 0L) {
                prefs.verifyStopUntilMs = now + 90_000L
            }
        }
        prefs.lastCsState = cur
    }

    private fun evaluateServerPulse(
        context: Context,
        prefs: HudPrefs,
        cs: CodespaceStatus?,
        ws: WorkstationTelemetry?,
    ) {
        if (ws == null) return
        val curAntiGem = if (ws.antigemWebUp) "true" else "false"
        val prevAntiGem = prefs.lastAntiGemUp
        val curMonitor = if (ws.reachable) "true" else "false"
        val prevMonitor = prefs.lastMonitorUp

        // Detect AntiGem :1270/:443 server coming ON or going OFF/Restarting
        if (prevAntiGem == "false" && curAntiGem == "true") {
            val brTag = if (ws.chromiumRunning || ws.desktopRunning) " + Browser Ready ✓" else ""
            prefs.appendTimelineEvent("🚀 AntiGem Server LIVE (:443)$brTag")
            sendAlert(
                context = context,
                prefs = prefs,
                notifId = ALERT_ID_SERVER,
                title = "🚀 AntiGem Server LIVE!",
                msg = "AntiGem Web (:443)$brTag और Monitor (:8443) चालू हो गए हैं — अब आप चला सकते हैं।",
                withStopAction = false,
                withOpenAntiGem = true,
            )
        } else if (prevAntiGem == "true" && (curAntiGem == "false" || !ws.antigemBridgeRunning) && cs?.isActive == true) {
            val downPart = if (curAntiGem == "false") "AntiGem Web (:1270)" else "AntiGem Bridge (:1274)"
            prefs.appendTimelineEvent("🔴 $downPart Crash / Restarting")
            sendAlert(
                context = context,
                prefs = prefs,
                notifId = ALERT_ID_SERVER,
                title = "🔴 Server Crash / Offline!",
                msg = "Codespace ON है लेकिन $downPart क्रैश/बंद हुआ है या रीस्टार्ट हो रहा है।",
                withStopAction = false,
                withOpenAntiGem = false,
            )
        } else if (prevMonitor == "false" && curMonitor == "true" && prevAntiGem.isBlank()) {
            prefs.appendTimelineEvent("🟢 Cloud Monitor Reachable (:8443)")
            sendAlert(
                context = context,
                prefs = prefs,
                notifId = ALERT_ID_SERVER,
                title = "🟢 Cloud Server Reachable!",
                msg = "Workstation Monitor (:8443) कनेक्ट हो गया है (AntiGem: ${if (ws.antigemWebUp) "ON" else "OFF"})।",
                withStopAction = false,
                withOpenAntiGem = ws.antigemWebUp,
            )
        }

        val curDesk = if (ws.desktopRunning) "true" else "false"
        if (prefs.lastDesktopUp == "false" && curDesk == "true") {
            prefs.appendTimelineEvent("🖥️ Cloud Chromium + GUI ON (:10000)")
        }
        prefs.lastAntiGemUp = curAntiGem
        prefs.lastMonitorUp = curMonitor
        prefs.lastDesktopUp = curDesk
    }

    fun sendTestNotification(context: Context, prefs: HudPrefs) {
        val cs = RunnerStateBus.latestSnapshot?.codespace
        val ws = RunnerStateBus.latestSnapshot?.workstation
        val summary = buildString {
            append("Codespace: ").append(cs?.state ?: "checking")
            append(" · AntiGem: ").append(if (ws?.antigemWebUp == true) "ON ✓" else "OFF")
            append(" · Browser: ").append(if (ws?.desktopRunning == true || ws?.chromiumRunning == true) "ON ✓" else "OFF")
        }
        prefs.appendTimelineEvent("🔔 Notification Test OK")
        sendAlert(
            context = context,
            prefs = prefs,
            notifId = ALERT_ID_TEST,
            title = "🔔 BAD GYM HUD Alert Working ✓",
            msg = summary,
            withStopAction = cs?.isActive == true,
            withOpenAntiGem = ws?.antigemWebUp == true,
        )
    }

    private fun sendAlert(
        context: Context,
        prefs: HudPrefs,
        notifId: Int,
        title: String,
        msg: String,
        withStopAction: Boolean,
        withOpenAntiGem: Boolean,
    ) {
        ensureChannel(context)
        val nm = context.getSystemService(NotificationManager::class.java)
        val openPi = PendingIntent.getActivity(
            context,
            notifId,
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
            .setShowWhen(true)
        if (withOpenAntiGem) {
            val webIntent = Intent(Intent.ACTION_VIEW, Uri.parse(prefs.antigemWebUrl()))
            val webPi = PendingIntent.getActivity(
                context,
                notifId + 100,
                webIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            b.addAction(Notification.Action.Builder(null, "Open AntiGem ↗", webPi).build())
        }
        if (withStopAction) {
            val stopSvc = PendingIntent.getService(
                context,
                notifId + 200,
                Intent(context, RunnerOverlayService::class.java).setAction(RunnerOverlayService.ACTION_STOP_CS),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            b.addAction(Notification.Action.Builder(null, "Stop & Verify ■", stopSvc).build())
        }
        nm.notify(notifId, b.build())
    }
}
