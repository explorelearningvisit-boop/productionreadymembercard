package com.badgym.runner_hud

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.content.res.ColorStateList
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.text.TextUtils
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewConfiguration
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.ScrollView
import android.widget.TextView
import android.widget.Toast
import java.util.Locale
import java.util.concurrent.Executors

/**
 * Translucent faded floating HUD ("Display over other apps") + Notification Drawer
 * controller showing live Codespace ON/OFF uptime, Stop re-verification, runtime
 * quota warning alerts, RAM/Disk/CPU telemetry, installed tools, and CI steps.
 */
class RunnerOverlayService : Service() {
    private lateinit var prefs: HudPrefs
    private lateinit var windowManager: WindowManager
    private lateinit var layoutParams: WindowManager.LayoutParams
    private lateinit var rootContainer: LinearLayout
    private lateinit var compactPill: LinearLayout
    private lateinit var compactTopRow: LinearLayout
    private lateinit var spinnerRing: MiniSpinnerView
    private lateinit var pillStatusDot: TextView
    private lateinit var pillCsBadge: TextView
    private lateinit var pillAgBadge: TextView
    private lateinit var pillLabel: TextView
    private lateinit var pillTimer: TextView
    private lateinit var pillSubMetrics: TextView

    private lateinit var expandedCard: LinearLayout
    private lateinit var expandedTitle: TextView
    private lateinit var expandedSub: TextView
    private lateinit var expandedMetricsBox: TextView
    private lateinit var expandedQuotaBar: ProgressBar
    private lateinit var expandedStepsBox: LinearLayout
    private lateinit var apkActionBtn: TextView

    private val mainHandler = Handler(Looper.getMainLooper())
    private val ioExecutor = Executors.newSingleThreadExecutor()
    private val liveExecutor = Executors.newSingleThreadExecutor()

    private var expanded = false
    private var lastPollElapsedMs = 0L
    private var isFetching = false
    private var isLiveFetching = false
    private var liveTickCount = 0

    private val stateListener: (RunnerSnapshot?) -> Unit = { snap ->
        mainHandler.post { renderUi(snap) }
    }

    private val tickRunnable = object : Runnable {
        override fun run() {
            if (!RunnerStateBus.serviceRunning) return
            val snap = RunnerStateBus.latestSnapshot
            val now = System.currentTimeMillis()
            val running = snap?.latestRun?.status?.let { it != "completed" } ?: false
            val csTransition = snap?.codespace?.isTransitioning ?: false
            val verifyingStop = prefs.verifyStopUntilMs > now
            val csActive = snap?.codespace?.isActive ?: false
            val hasToken = prefs.githubToken.isNotBlank()
            val pollEveryMs = when {
                (verifyingStop || csTransition) && hasToken -> 3_000L
                running && hasToken -> 4_000L
                csActive && hasToken -> 6_000L
                running -> 10_000L
                hasToken -> 4_000L
                else -> 20_000L
            }
            if (!isFetching && (snap == null || now - lastPollElapsedMs >= pollEveryMs)) {
                triggerPoll()
            }
            liveTickCount++
            if (csActive && !isLiveFetching && liveTickCount % 2 == 0) {
                triggerLiveTick()
            }
            spinnerRing.stepFrame()
            renderTimersOnly(snap)
            mainHandler.postDelayed(this, 1_000L)
        }
    }

    override fun onCreate() {
        super.onCreate()
        prefs = HudPrefs(this)
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        createChannels()
        startForegroundCompat("Syncing Cloud & Runner...", "Checking Codespace...", csActive = false)
        buildOverlayView()
        RunnerStateBus.serviceRunning = true
        RunnerStateBus.addListener(stateListener)
        triggerPoll()
        mainHandler.post(tickRunnable)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_REFRESH -> triggerPoll()
            ACTION_UPDATE_FADE -> applyTranslucentStyle(RunnerStateBus.latestSnapshot)
            ACTION_START_CS -> sendCodespaceCmd("start")
            ACTION_STOP_CS -> sendCodespaceCmd("stop")
            ACTION_RESTART_AG -> restartAntiGemFromService()
            ACTION_KEEP_CS_ON -> {
                prefs.quotaAlertWarnedForSessionMs = System.currentTimeMillis()
                getSystemService(NotificationManager::class.java).cancel(ALERT_NOTIF_ID)
                Toast.makeText(this, "Codespace alert snoozed for this session", Toast.LENGTH_SHORT).show()
            }
        }
        return START_STICKY
    }

    override fun onDestroy() {
        RunnerStateBus.serviceRunning = false
        RunnerStateBus.removeListener(stateListener)
        mainHandler.removeCallbacksAndMessages(null)
        ioExecutor.shutdownNow()
        liveExecutor.shutdownNow()
        try {
            if (::rootContainer.isInitialized) {
                windowManager.removeView(rootContainer)
            }
        } catch (_: Throwable) {
        }
        HudAlarmReceiver.scheduleNext(this)
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun servicePendingIntent(action: String, reqCode: Int): PendingIntent {
        return PendingIntent.getService(
            this,
            reqCode,
            Intent(this, RunnerOverlayService::class.java).setAction(action),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun buildOngoingNotification(title: String, bodyText: String, csActive: Boolean): Notification {
        val openIntent = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = Notification.Builder(this, CHANNEL_ID)
            .setContentTitle(title)
            .setContentText(bodyText)
            .setSmallIcon(android.R.drawable.stat_sys_download_done)
            .setContentIntent(openIntent)
            .setOngoing(true)
            .setOnlyAlertOnce(true)

        if (csActive) {
            builder.addAction(Notification.Action.Builder(null, "Stop CS ■", servicePendingIntent(ACTION_STOP_CS, 11)).build())
        } else {
            builder.addAction(Notification.Action.Builder(null, "Start CS ▶", servicePendingIntent(ACTION_START_CS, 10)).build())
        }
        builder.addAction(Notification.Action.Builder(null, "↻ Sync", servicePendingIntent(ACTION_REFRESH, 12)).build())
        builder.addAction(Notification.Action.Builder(null, "Hide HUD", servicePendingIntent(ACTION_STOP, 13)).build())
        return builder.build()
    }

    private fun startForegroundCompat(title: String, text: String, csActive: Boolean) {
        val notif = buildOngoingNotification(title, text, csActive)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIF_ID, notif, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
        } else {
            startForeground(NOTIF_ID, notif)
        }
    }

    private fun createChannels() {
        val nm = getSystemService(NotificationManager::class.java)
        val ongoing = NotificationChannel(
            CHANNEL_ID,
            "Cloud & Runner Live Drawer",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "Persistent status bar timer & Start/Stop Codespace drawer controls."
            setShowBadge(false)
        }
        val alerts = NotificationChannel(
            ALERT_CHANNEL_ID,
            "Codespace Start/Stop & Quota Alerts",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Real-time notifications when Codespace starts, runs long, or finishes Shutdown."
            enableVibration(true)
        }
        nm.createNotificationChannel(ongoing)
        nm.createNotificationChannel(alerts)
    }

    private fun postAlertNotification(title: String, text: String, includeStopPrompt: Boolean = false) {
        val nm = getSystemService(NotificationManager::class.java)
        val openIntent = PendingIntent.getActivity(
            this,
            20,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = Notification.Builder(this, ALERT_CHANNEL_ID)
            .setContentTitle(title)
            .setContentText(text)
            .setStyle(Notification.BigTextStyle().bigText(text))
            .setSmallIcon(android.R.drawable.stat_notify_sync_noanim)
            .setContentIntent(openIntent)
            .setAutoCancel(true)
        if (includeStopPrompt) {
            builder.addAction(Notification.Action.Builder(null, "Stop & Verify ■", servicePendingIntent(ACTION_STOP_CS, 21)).build())
            builder.addAction(Notification.Action.Builder(null, "Keep ON", servicePendingIntent(ACTION_KEEP_CS_ON, 22)).build())
        }
        nm.notify(ALERT_NOTIF_ID, builder.build())
    }

    private fun dp(v: Int): Int =
        TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v.toFloat(), resources.displayMetrics).toInt()

    private fun buildOverlayView() {
        val dm = resources.displayMetrics
        val pillW = (dm.widthPixels * 0.72f).toInt().coerceIn(dp(205), dp(290))
        val cardW = (dm.widthPixels * 0.90f).toInt().coerceIn(dp(260), dp(380))
        val stepsH = (dm.heightPixels * 0.24f).toInt().coerceIn(dp(110), dp(210))

        rootContainer = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
        }

        // 1. Compact translucent faded pill (responsive for Oppo A53, Xiaomi & Tablets)
        compactPill = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(10), dp(6), dp(10), dp(6))
            layoutParams = LinearLayout.LayoutParams(pillW, LinearLayout.LayoutParams.WRAP_CONTENT)
        }

        compactTopRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        spinnerRing = MiniSpinnerView(this).apply {
            layoutParams = LinearLayout.LayoutParams(dp(13), dp(13)).apply {
                marginEnd = dp(6)
            }
        }
        pillStatusDot = TextView(this).apply {
            textSize = 11f
            setTypeface(Typeface.DEFAULT_BOLD)
            setPadding(0, 0, dp(5), 0)
            visibility = View.GONE
        }
        pillCsBadge = TextView(this).apply {
            text = "CS"
            textSize = 9.5f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor("#CBD5E1"))
            setPadding(dp(5), dp(1), dp(5), dp(1))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#1E293B"))
                cornerRadius = dp(6).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { marginEnd = dp(4) }
        }
        pillAgBadge = TextView(this).apply {
            text = "AG"
            textSize = 9f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor("#94A3B8"))
            setPadding(dp(4), dp(1), dp(4), dp(1))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#0F172A"))
                cornerRadius = dp(6).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { marginEnd = dp(5) }
        }
        pillLabel = TextView(this).apply {
            text = "Syncing Cloud..."
            textSize = 11f
            setTextColor(Color.parseColor("#E8EEF5"))
            maxLines = 1
            ellipsize = TextUtils.TruncateAt.END
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
                marginEnd = dp(6)
            }
        }
        pillTimer = TextView(this).apply {
            text = "00:00"
            textSize = 10.5f
            typeface = Typeface.MONOSPACE
            setTextColor(Color.parseColor("#A3E635"))
        }

        compactTopRow.addView(spinnerRing)
        compactTopRow.addView(pillStatusDot)
        compactTopRow.addView(pillCsBadge)
        compactTopRow.addView(pillAgBadge)
        compactTopRow.addView(pillLabel)
        compactTopRow.addView(pillTimer)

        pillSubMetrics = TextView(this).apply {
            text = "2c · 8GB · Tap for Start/Stop, RAM & Tools"
            textSize = 9.5f
            setTextColor(Color.parseColor("#94A3B8"))
            maxLines = 1
            ellipsize = TextUtils.TruncateAt.END
            setPadding(0, dp(2), 0, 0)
        }

        compactPill.addView(compactTopRow)
        compactPill.addView(pillSubMetrics)

        // 2. Expanded floating micro-drawer (viewport-responsive for Oppo/Xiaomi/Tablet)
        expandedCard = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(12), dp(10), dp(12), dp(10))
            visibility = View.GONE
            layoutParams = LinearLayout.LayoutParams(cardW, LinearLayout.LayoutParams.WRAP_CONTENT).apply {
                topMargin = dp(6)
            }
        }

        expandedTitle = TextView(this).apply {
            text = "BAD GYM Cloud HUD"
            textSize = 12.5f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.WHITE)
        }
        expandedSub = TextView(this).apply {
            text = "Loading workstation telemetry..."
            textSize = 10.5f
            setTextColor(Color.parseColor("#9AA5B4"))
            setPadding(0, dp(2), 0, dp(6))
        }
        expandedMetricsBox = TextView(this).apply {
            text = "RAM: — · Disk: — · Tools: —"
            textSize = 10.5f
            setTextColor(Color.parseColor("#BAE6FD"))
            setPadding(dp(8), dp(6), dp(8), dp(6))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#111924"))
                cornerRadius = dp(10).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { bottomMargin = dp(4) }
        }
        expandedQuotaBar = ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal).apply {
            max = 100
            progress = 0
            progressTintList = ColorStateList.valueOf(Color.parseColor("#A3E635"))
            progressBackgroundTintList = ColorStateList.valueOf(Color.parseColor("#1E293B"))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(6),
            ).apply { bottomMargin = dp(6) }
        }

        expandedStepsBox = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
        }
        val scroll = ScrollView(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                stepsH,
            )
            addView(expandedStepsBox)
        }

        val csRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(0, dp(6), 0, 0)
        }
        csRow.addView(makeChip("Start CS ▶", "#173317", "#86EFAC") { sendCodespaceCmd("start") })
        csRow.addView(makeChip("Stop & Verify ■", "#3D181C", "#FCA5A5") { sendCodespaceCmd("stop") })
        csRow.addView(makeChip("Billing", "#1E2530", "#FDE68A") { openExternalUrl(prefs.billingUrl()) })
        csRow.addView(makeChip("App ↗", "#1E2530", "#93C5FD") {
            startActivity(Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        })

        val btnRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(0, dp(6), 0, 0)
        }
        apkActionBtn = makeChip("APK ↓", "#1F3315", "#A3E635") {
            val branch = RunnerStateBus.latestSnapshot?.latestRun?.branch
            openExternalUrl(prefs.releaseApkUrl(branch))
        }
        btnRow.addView(makeChip("−", "#1E2530", "#FDE68A") {
            expanded = false
            expandedCard.visibility = View.GONE
            applyTranslucentStyle(RunnerStateBus.latestSnapshot)
        })
        btnRow.addView(makeChip("↻", "#1E2530", "#E8EEF5") { triggerPoll() })
        btnRow.addView(makeChip("Fade", "#1E2530", "#CBD5E1") {
            prefs.fadePercent = if (prefs.fadePercent <= 35) 85 else prefs.fadePercent - 18
            applyTranslucentStyle(RunnerStateBus.latestSnapshot)
        })
        btnRow.addView(makeChip("Web ↗", "#1E2530", "#93C5FD") {
            openEmbeddedTab(MainActivity.TAB_BROWSER)
        })
        btnRow.addView(makeChip("⚡ Reload", "#172554", "#93C5FD") {
            openEmbeddedTab(MainActivity.TAB_ANTIGEM)
            Toast.makeText(this, "Hot Reloading Cloud UI...", Toast.LENGTH_SHORT).show()
        })
        btnRow.addView(apkActionBtn)
        btnRow.addView(makeChip("✕", "#351A20", "#FDA4AF") {
            stopSelf()
        })

        val webRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(0, dp(5), 0, 0)
        }
        webRow.addView(makeChip("AntiGem ↗", "#221638", "#D8B4FE") {
            openEmbeddedTab(MainActivity.TAB_ANTIGEM)
        })
        webRow.addView(makeChip("Browser ↗", "#281D12", "#FCD34D") {
            openEmbeddedTab(MainActivity.TAB_BROWSER)
        })
        webRow.addView(makeChip("Mon :8443 ↗", "#14261E", "#6EE7B7") {
            openEmbeddedTab(MainActivity.TAB_MONITOR)
        })
        webRow.addView(makeChip("↻ AG", "#33220D", "#FDE68A") { restartAntiGemFromService() })

        expandedCard.addView(expandedTitle)
        expandedCard.addView(expandedSub)
        expandedCard.addView(expandedMetricsBox)
        expandedCard.addView(expandedQuotaBar)
        expandedCard.addView(scroll)
        expandedCard.addView(csRow)
        expandedCard.addView(btnRow)
        expandedCard.addView(webRow)

        rootContainer.addView(compactPill)
        rootContainer.addView(expandedCard)

        layoutParams = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = prefs.hudX.coerceIn(0, (dm.widthPixels - pillW).coerceAtLeast(0))
            y = prefs.hudY.coerceIn(dp(24), (dm.heightPixels - dp(96)).coerceAtLeast(dp(24)))
        }

        setupDragAndTap(compactPill)
        applyTranslucentStyle(null)
        windowManager.addView(rootContainer, layoutParams)
    }

    private fun sendCodespaceCmd(action: String) {
        if (action == "stop") {
            prefs.verifyStopUntilMs = System.currentTimeMillis() + 90_000L
        }
        ioExecutor.execute {
            val (ok, msg) = GitHubRunnerClient.controlCodespace(prefs, action)
            mainHandler.post {
                Toast.makeText(this, msg, Toast.LENGTH_SHORT).show()
                if (ok) triggerPoll()
            }
        }
    }

    private fun restartAntiGemFromService() {
        Toast.makeText(this, "Restarting AntiGem Server (:1270)...", Toast.LENGTH_SHORT).show()
        ioExecutor.execute {
            val (ok, msg) = GitHubRunnerClient.postMonitorAction(prefs, "/api/actions/restart-antigem")
            mainHandler.post {
                Toast.makeText(this, msg, Toast.LENGTH_SHORT).show()
                if (ok) mainHandler.postDelayed({ triggerPoll() }, 3_500L)
            }
        }
    }

    private fun makeChip(label: String, bgHex: String, fgHex: String, onClick: () -> Unit): TextView {
        return TextView(this).apply {
            text = label
            textSize = 10f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor(fgHex))
            setPadding(dp(7), dp(4), dp(7), dp(4))
            background = GradientDrawable().apply {
                setColor(Color.parseColor(bgHex))
                cornerRadius = dp(9).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply {
                marginEnd = dp(5)
            }
            setOnClickListener { onClick() }
        }
    }

    private fun setupDragAndTap(handle: View) {
        val touchSlop = ViewConfiguration.get(this).scaledTouchSlop
        var startRawX = 0f
        var startRawY = 0f
        var startParamX = 0
        var startParamY = 0
        var moved = false

        handle.setOnTouchListener { _, event ->
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    startRawX = event.rawX
                    startRawY = event.rawY
                    startParamX = layoutParams.x
                    startParamY = layoutParams.y
                    moved = false
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = (event.rawX - startRawX).toInt()
                    val dy = (event.rawY - startRawY).toInt()
                    if (kotlin.math.abs(dx) > touchSlop || kotlin.math.abs(dy) > touchSlop) {
                        moved = true
                    }
                    if (moved) {
                        layoutParams.x = (startParamX + dx).coerceAtLeast(0)
                        layoutParams.y = (startParamY + dy).coerceAtLeast(0)
                        windowManager.updateViewLayout(rootContainer, layoutParams)
                    }
                    true
                }
                MotionEvent.ACTION_UP -> {
                    if (moved) {
                        prefs.hudX = layoutParams.x
                        prefs.hudY = layoutParams.y
                    } else {
                        expanded = !expanded
                        expandedCard.visibility = if (expanded) View.VISIBLE else View.GONE
                        renderUi(RunnerStateBus.latestSnapshot)
                    }
                    true
                }
                else -> false
            }
        }
    }

    private fun triggerPoll() {
        if (isFetching) return
        isFetching = true
        lastPollElapsedMs = System.currentTimeMillis()
        ioExecutor.execute {
            try {
                val snap = GitHubRunnerClient.fetchLatest(prefs)
                ServerLifecycleTracker.evaluateAndNotify(this, prefs, snap)
                RunnerStateBus.publish(snap)
            } catch (t: Throwable) {
                val fallback = RunnerStateBus.latestSnapshot?.copy(
                    errorText = t.localizedMessage ?: "Network error",
                    fetchedAtMs = System.currentTimeMillis(),
                ) ?: RunnerSnapshot(null, emptyList(), emptyList(), t.localizedMessage ?: "Network error", -1, System.currentTimeMillis())
                RunnerStateBus.publish(fallback)
            } finally {
                isFetching = false
            }
        }
    }

    private fun triggerLiveTick() {
        if (isLiveFetching) return
        isLiveFetching = true
        liveExecutor.execute {
            try {
                val liveSnap = GitHubRunnerClient.fetchLiveSyncTick(prefs)
                if (liveSnap != null) {
                    ServerLifecycleTracker.evaluateAndNotify(this, prefs, liveSnap)
                    RunnerStateBus.publish(liveSnap)
                }
            } catch (_: Throwable) {
            } finally {
                isLiveFetching = false
            }
        }
    }

    private fun applyTranslucentStyle(snap: RunnerSnapshot?) {
        val alphaPct = prefs.fadePercent
        val bgAlpha = ((alphaPct / 100f) * 245).toInt().coerceIn(150, 245)

        val run = snap?.latestRun
        val cs = snap?.codespace
        val strokeHex = when {
            cs?.isActive == true -> "#38BDF8"
            cs?.isTransitioning == true -> "#FACC15"
            snap?.errorText != null -> "#F59E0B"
            run == null -> "#475569"
            run.status != "completed" -> "#A3E635"
            run.conclusion == "success" -> "#22C55E"
            else -> "#EF4444"
        }

        val th = prefs.activeTheme()
        val cardCol = Color.parseColor(th.cardHex)
        val strokeColor = Color.parseColor(strokeHex)
        compactPill.background = GradientDrawable().apply {
            setColor(Color.argb(if (expanded) 244 else bgAlpha, Color.red(cardCol), Color.green(cardCol), Color.blue(cardCol)))
            cornerRadius = dp(16).toFloat()
            setStroke(dp(1), Color.argb(if (expanded) 230 else (bgAlpha * 0.85f).toInt(), Color.red(strokeColor), Color.green(strokeColor), Color.blue(strokeColor)))
        }
        expandedCard.background = GradientDrawable().apply {
            setColor(Color.argb(248, Color.red(cardCol), Color.green(cardCol), Color.blue(cardCol)))
            cornerRadius = dp(16).toFloat()
            setStroke(dp(1), Color.argb(210, Color.red(strokeColor), Color.green(strokeColor), Color.blue(strokeColor)))
        }
        val textCol = Color.parseColor(th.textHex)
        val subCol = Color.parseColor(th.subTextHex)
        expandedTitle.setTextColor(textCol)
        expandedSub.setTextColor(subCol)
        expandedMetricsBox.setTextColor(subCol)
        rootContainer.alpha = if (expanded) 0.98f else (alphaPct / 100f).coerceIn(0.28f, 0.98f)
        val sc = prefs.uiScalePercent / 100f
        expandedTitle.textSize = 13f * sc
        expandedSub.textSize = 11f * sc
        expandedMetricsBox.textSize = 10.5f * sc
    }

    private fun computeTimerDisplay(snap: RunnerSnapshot?): String {
        val now = System.currentTimeMillis()
        val run = snap?.latestRun
        val cs = snap?.codespace
        return when {
            cs?.isActive == true && prefs.csActiveSinceMs > 0L ->
                GitHubRunnerClient.formatDuration(now - prefs.csActiveSinceMs)
            run != null && run.status != "completed" && run.startedMs > 0L ->
                GitHubRunnerClient.formatDuration(now - run.startedMs)
            cs?.state.equals("Shutdown", ignoreCase = true) && prefs.csStoppedSinceMs > 0L ->
                "OFF " + GitHubRunnerClient.formatDuration(now - prefs.csStoppedSinceMs)
            run != null && run.startedMs > 0L -> {
                val endMs = if (run.status == "completed" && run.completedMs > 0L) run.completedMs else now
                GitHubRunnerClient.formatDuration(endMs - run.startedMs)
            }
            else -> "--:--"
        }
    }

    private fun renderTimersOnly(snap: RunnerSnapshot?) {
        pillTimer.text = computeTimerDisplay(snap)
        if (snap?.codespace?.isActive == true && prefs.csActiveSinceMs > 0L) {
            pillTimer.setTextColor(Color.parseColor("#38BDF8"))
        }
    }

    private fun renderUi(snap: RunnerSnapshot?) {
        applyTranslucentStyle(snap)
        val run = snap?.latestRun
        val cs = snap?.codespace
        val ws = snap?.workstation
        val now = System.currentTimeMillis()

        val (csShort, csBg, csFg) = when {
            cs == null -> Triple("CS?", "#1E293B", "#94A3B8")
            cs.isActive -> Triple("CS:ON", "#14532D", "#86EFAC")
            cs.state.equals("ShuttingDown", ignoreCase = true) -> Triple("VERIFY", "#422006", "#FDE047")
            cs.isTransitioning -> Triple("CS:BOOT", "#422006", "#FDE047")
            cs.state.equals("Shutdown", ignoreCase = true) -> Triple("CS:OFF", "#1E293B", "#94A3B8")
            else -> Triple(cs.state.take(6), "#312E81", "#C7D2FE")
        }
        pillCsBadge.text = csShort
        pillCsBadge.setTextColor(Color.parseColor(csFg))
        pillCsBadge.background = GradientDrawable().apply {
            setColor(Color.parseColor(csBg))
            cornerRadius = dp(6).toFloat()
        }

        val (agShort, agBg, agFg) = when {
            ws == null -> Triple("AG?", "#0F172A", "#64748B")
            ws.antigemWebUp -> Triple("AG:ON", "#1E1B4B", "#C4B5FD")
            ws.reachable -> Triple("AG:OFF", "#451A03", "#FCD34D")
            else -> Triple("AG:OFF", "#1E293B", "#64748B")
        }
        pillAgBadge.text = agShort
        pillAgBadge.setTextColor(Color.parseColor(agFg))
        pillAgBadge.background = GradientDrawable().apply {
            setColor(Color.parseColor(agBg))
            cornerRadius = dp(6).toFloat()
        }

        pillSubMetrics.text = if (ws != null) {
            val tag = if (ws.reachable) "LIVE" else "LAST"
            val agAge = if (ws.antigemWebUp && ws.antigemStartedEpochMs > 0L) {
                GitHubRunnerClient.formatDuration(System.currentTimeMillis() - ws.antigemStartedEpochMs)
            } else {
                ""
            }
            val agentTag = ws.activeAgents.firstOrNull() ?: if (ws.antigemWebUp) "Idle" else "OFF"
            val stepTag = if (run != null && run.status != "completed" && snap.steps.isNotEmpty()) {
                " · Step ${snap.completedStepsCount}/${snap.steps.size}"
            } else ""
            if (ws.ramTotalGb > 0.0) {
                String.format(
                    Locale.US,
                    "%s · %s%s · CPU %d%% · RAM %.1fG%s",
                    tag,
                    agentTag,
                    if (agAge.isNotEmpty()) " $agAge" else "",
                    ws.cpuPct,
                    ws.ramUsedGb,
                    stepTag,
                )
            } else {
                "$tag · AG:$agentTag$stepTag"
            }
        } else {
            cs?.machineDisplay ?: "Checking Tailscale :8443 + GitHub..."
        }

        val timerStr = computeTimerDisplay(snap)
        pillTimer.text = timerStr

        if (cs?.isTransitioning == true) {
            spinnerRing.visibility = View.VISIBLE
            spinnerRing.isActive = true
            pillStatusDot.visibility = View.GONE
            pillLabel.text = if (cs.state.equals("ShuttingDown", ignoreCase = true)) "Verifying Stop..." else "Codespace Starting..."
            pillTimer.setTextColor(Color.parseColor("#FDE047"))
        } else if (ws != null && ws.activeTaskCount > 0) {
            spinnerRing.visibility = View.VISIBLE
            spinnerRing.isActive = true
            pillStatusDot.visibility = View.GONE
            pillLabel.text = "Work: ${ws.activeTaskCount} active"
            pillTimer.setTextColor(Color.parseColor("#38BDF8"))
        } else if (run == null) {
            spinnerRing.visibility = View.VISIBLE
            spinnerRing.isActive = isFetching
            pillStatusDot.visibility = View.GONE
            pillLabel.text = snap?.errorText ?: "Connecting GitHub..."
        } else if (run.status != "completed") {
            val branchTag = if (run.branch == "user-member-app") "user" else "studio"
            spinnerRing.visibility = View.VISIBLE
            spinnerRing.isActive = true
            pillStatusDot.visibility = View.GONE
            pillLabel.text = "$branchTag: ${snap.activeStep?.name ?: run.status}"
            pillTimer.setTextColor(Color.parseColor("#A3E635"))
        } else if (cs?.isActive == true) {
            spinnerRing.visibility = View.GONE
            pillStatusDot.visibility = View.VISIBLE
            pillStatusDot.text = "●"
            pillStatusDot.setTextColor(Color.parseColor("#38BDF8"))
            pillLabel.text = "Codespace Active"
            pillTimer.setTextColor(Color.parseColor("#38BDF8"))
        } else if (run.conclusion == "success") {
            val branchTag = if (run.branch == "user-member-app") "user" else "studio"
            spinnerRing.visibility = View.GONE
            pillStatusDot.visibility = View.VISIBLE
            pillStatusDot.text = "✓"
            pillStatusDot.setTextColor(Color.parseColor("#22C55E"))
            pillLabel.text = "CI Pass · $branchTag #${run.runNumber}"
            pillTimer.setTextColor(Color.parseColor("#94A3B8"))
        } else {
            spinnerRing.visibility = View.GONE
            pillStatusDot.visibility = View.VISIBLE
            pillStatusDot.text = "✗"
            pillStatusDot.setTextColor(Color.parseColor("#EF4444"))
            pillLabel.text = snap.steps.firstOrNull { it.conclusion == "failure" }?.name?.let { "Fail: $it" } ?: "CI Fail"
            pillTimer.setTextColor(Color.parseColor("#FDA4AF"))
        }

        // Update persistent notification drawer with Start/Stop actions + live server status
        val (vName, vCode) = HudPrefs.readAppVersion(this)
        val vTag = HudPrefs.formatVersionBadge(vName, vCode)
        val agStateTag = if (ws?.antigemWebUp == true) "AG:ON" else "AG:OFF"
        val brStateTag = if (ws?.chromiumRunning == true || ws?.desktopRunning == true) "BR:ON" else "BR:OFF"
        val notifTitle = when {
            cs?.isActive == true && ws?.antigemWebUp == true -> "🟢 Server LIVE ($agStateTag · $brStateTag) · $timerStr"
            cs?.isActive == true -> "🟡 Codespace ON (AntiGem ${if (ws?.antigemWebUp == true) "ON" else "OFF"}) · $timerStr"
            cs?.state.equals("ShuttingDown", ignoreCase = true) -> "⏳ Verifying Codespace Stop..."
            cs?.isTransitioning == true -> "🟡 Codespace Booting..."
            cs?.state.equals("Shutdown", ignoreCase = true) -> "⚫ Codespace Shutdown ✓ ($timerStr)"
            else -> "BAD GYM Cloud HUD [$vTag] ($csShort · $agStateTag)"
        }
        val notifBody = "${pillLabel.text} | ${pillSubMetrics.text}"
        getSystemService(NotificationManager::class.java)
            .notify(NOTIF_ID, buildOngoingNotification(notifTitle, notifBody, cs?.isActive == true))

        if (!expanded) return

        val csLine = if (cs != null) "${cs.name.take(18)} · ${cs.state} (${cs.machineDisplay})" else "Codespace: —"
        expandedTitle.text = "$notifTitle [$vTag]"
        expandedSub.text = buildString {
            append(csLine)
            if (cs?.errorText != null) append("\n⚠ ").append(cs.errorText)
            if (!snap?.errorText.isNullOrBlank()) append("\n⚠ ").append(snap?.errorText)
        }

        expandedMetricsBox.text = if (ws != null) {
            val idleMin = ws.idleSeconds / 60
            val maxIdle = ws.autoStopThresholdSeconds / 60
            val missStr = if (ws.missingTools.isEmpty()) "None" else ws.missingTools.joinToString(", ")
            expandedQuotaBar.progress = ws.quotaUsedPct.toInt().coerceIn(0, 100)
            String.format(
                Locale.US,
                "[%s] Today: %.0fm (%.2f ch) · Pending: %.1f / %.0f ch (%.1f%%)\nRAM: %.2f / %.2f GB · CPU: %d%%\nSpace Free: %.2f / %.2f GB (Used %.2f GB)\nIdle: %dm / %dm · AntiGem :1270 %s · GUI :6080 %s\nTools: %d/%d OK · MCP: %d/%d · Skills: %d\nTasks: %d run / %d fail · Missing: %s",
                ws.sourceLabel,
                ws.todayMinutes, ws.todayCoreHours, ws.remainingCoreHours, ws.quotaLimitCoreHours, ws.quotaUsedPct,
                ws.ramUsedGb, ws.ramTotalGb, ws.cpuPct,
                ws.diskFreeGb, ws.diskTotalGb, ws.diskUsedGb,
                idleMin, maxIdle, if (ws.antigemWebUp) "ON" else "OFF", if (ws.desktopRunning) "ON" else "OFF",
                ws.toolsInstalled, ws.toolsTotal, ws.mcpReady, ws.mcpTotal, ws.skillsCount,
                ws.activeTaskCount, ws.failedTaskCount, missStr,
            )
        } else {
            expandedQuotaBar.progress = 0
            "Telemetry awaits first cloud sync.\nEnter GitHub Token (repo+codespace+gist) and tap Start CS once."
        }

        apkActionBtn.visibility = if (run != null && run.status == "completed" && run.conclusion == "success") View.VISIBLE else View.GONE

        expandedStepsBox.removeAllViews()
        if (ws != null && ws.errorLogs.isNotEmpty()) {
            expandedStepsBox.addView(TextView(this).apply {
                text = "RECENT CLOUD ERRORS / LOGS"
                textSize = 9.5f
                setTypeface(Typeface.DEFAULT_BOLD)
                setTextColor(Color.parseColor("#FCA5A5"))
                setPadding(0, dp(4), 0, dp(2))
            })
            for (el in ws.errorLogs.takeLast(4)) {
                addStepRow("!", el, "log", "#FCA5A5")
            }
        }

        if (ws != null && ws.recentTasks.isNotEmpty()) {
            expandedStepsBox.addView(TextView(this).apply {
                text = "CLOUD WORK QUEUE"
                textSize = 9.5f
                setTypeface(Typeface.DEFAULT_BOLD)
                setTextColor(Color.parseColor("#38BDF8"))
                setPadding(0, dp(2), 0, dp(2))
            })
            for (t in ws.recentTasks.take(4)) {
                val (ic, col) = when (t.status) {
                    "COMPLETED" -> "✓" to "#4ADE80"
                    "FAILED" -> "✗" to "#F87171"
                    else -> "●" to "#38BDF8"
                }
                addStepRow(ic, "[${t.agent}] ${t.prompt}", t.status, col)
            }
        }

        if (ws != null && ws.liveOutputLogs.isNotEmpty()) {
            expandedStepsBox.addView(TextView(this).apply {
                text = "LIVE CONSOLE OUTPUT"
                textSize = 9.5f
                setTypeface(Typeface.DEFAULT_BOLD)
                setTextColor(Color.parseColor("#7DD3FC"))
                setPadding(0, dp(4), 0, dp(2))
            })
            for (ln in ws.liveOutputLogs.takeLast(5)) {
                addStepRow("›", ln, "out", "#E2E8F0")
            }
        }

        if (snap != null && snap.steps.isNotEmpty()) {
            expandedStepsBox.addView(TextView(this).apply {
                text = "GITHUB ACTIONS STEPS"
                textSize = 9.5f
                setTypeface(Typeface.DEFAULT_BOLD)
                setTextColor(Color.parseColor("#A3E635"))
                setPadding(0, dp(4), 0, dp(2))
            })
            for (st in snap.steps) {
                val (icon, colorHex, durText) = when {
                    st.status == "in_progress" -> {
                        val d = if (st.startedMs > 0L) GitHubRunnerClient.formatDuration(now - st.startedMs) else "00:00"
                        Triple("●", "#A3E635", d)
                    }
                    st.status == "completed" && st.conclusion == "success" -> {
                        val d = if (st.startedMs > 0L && st.completedMs >= st.startedMs) GitHubRunnerClient.formatDuration(st.completedMs - st.startedMs) else "00:00"
                        Triple("✓", "#4ADE80", d)
                    }
                    st.status == "completed" && st.conclusion == "skipped" -> Triple("-", "#64748B", "skip")
                    st.status == "completed" -> {
                        val d = if (st.startedMs > 0L && st.completedMs >= st.startedMs) GitHubRunnerClient.formatDuration(st.completedMs - st.startedMs) else "fail"
                        Triple("✗", "#F87171", d)
                    }
                    else -> Triple("○", "#64748B", "wait")
                }
                addStepRow(icon, st.name, durText, colorHex)
            }
        }
    }

    private fun addStepRow(icon: String, label: String, rightTag: String, colorHex: String) {
        val row = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(2), 0, dp(2))
        }
        row.addView(TextView(this).apply {
            text = icon
            textSize = 10.5f
            setTextColor(Color.parseColor(colorHex))
            setPadding(0, 0, dp(5), 0)
        })
        row.addView(TextView(this).apply {
            text = label
            textSize = 10.5f
            maxLines = 1
            ellipsize = TextUtils.TruncateAt.END
            setTextColor(Color.parseColor("#E2E8F0"))
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
                marginEnd = dp(6)
            }
        })
        row.addView(TextView(this).apply {
            text = rightTag
            textSize = 9.5f
            typeface = Typeface.MONOSPACE
            setTextColor(Color.parseColor(colorHex))
        })
        expandedStepsBox.addView(row)
    }

    private fun openEmbeddedTab(tab: String) {
        expanded = false
        expandedCard.visibility = View.GONE
        val intent = Intent(this, MainActivity::class.java).apply {
            putExtra(MainActivity.EXTRA_OPEN_TAB, tab)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        startActivity(intent)
    }

    private fun openGuardedCloudUrl(url: String, label: String) {
        val cs = RunnerStateBus.latestSnapshot?.codespace
        if (cs != null && !cs.isActive) {
            Toast.makeText(this, "$label unavailable (${cs.state}). Tap 'Start CS ▶' first!", Toast.LENGTH_LONG).show()
            return
        }
        openExternalUrl(url)
    }

    private fun openExternalUrl(url: String) {
        try {
            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (_: Throwable) {
        }
    }

    private class MiniSpinnerView(context: Context) : View(context) {
        private var angle = 0f
        var isActive: Boolean = true

        private val trackPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 3.5f
            color = Color.argb(80, 148, 163, 184)
        }
        private val arcPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeCap = Paint.Cap.ROUND
            strokeWidth = 4f
            color = Color.parseColor("#A3E635")
        }
        private val rect = RectF()

        fun stepFrame() {
            if (isActive && visibility == VISIBLE) {
                angle = (angle + 54f) % 360f
                invalidate()
            }
        }

        override fun onDraw(canvas: Canvas) {
            super.onDraw(canvas)
            val pad = 3f
            rect.set(pad, pad, width - pad, height - pad)
            canvas.drawArc(rect, 0f, 360f, false, trackPaint)
            canvas.drawArc(rect, angle, 115f, false, arcPaint)
        }
    }

    companion object {
        private const val CHANNEL_ID = "badgym_runner_hud_channel"
        private const val ALERT_CHANNEL_ID = "badgym_codespace_alerts_channel"
        private const val NOTIF_ID = 4109
        private const val ALERT_NOTIF_ID = 4110
        const val ACTION_STOP = "com.badgym.runner_hud.ACTION_STOP"
        const val ACTION_REFRESH = "com.badgym.runner_hud.ACTION_REFRESH"
        const val ACTION_UPDATE_FADE = "com.badgym.runner_hud.ACTION_UPDATE_FADE"
        const val ACTION_START_CS = "com.badgym.runner_hud.ACTION_START_CS"
        const val ACTION_STOP_CS = "com.badgym.runner_hud.ACTION_STOP_CS"
        const val ACTION_RESTART_AG = "com.badgym.runner_hud.ACTION_RESTART_AG"
        const val ACTION_KEEP_CS_ON = "com.badgym.runner_hud.ACTION_KEEP_CS_ON"
    }
}
