package com.badgym.runner_hud

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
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
import android.widget.ScrollView
import android.widget.TextView
import java.util.concurrent.Executors

/**
 * Translucent faded floating HUD ("Display over other apps") showing live
 * GitHub Actions runner progress, animated spinner, MM:SS elapsed timer,
 * step breakdown, and pass/fail state over any Android screen.
 */
class RunnerOverlayService : Service() {
    private lateinit var prefs: HudPrefs
    private lateinit var windowManager: WindowManager
    private lateinit var layoutParams: WindowManager.LayoutParams
    private lateinit var rootContainer: LinearLayout
    private lateinit var compactPill: LinearLayout
    private lateinit var spinnerRing: MiniSpinnerView
    private lateinit var pillStatusDot: TextView
    private lateinit var pillLabel: TextView
    private lateinit var pillTimer: TextView

    private lateinit var expandedCard: LinearLayout
    private lateinit var expandedTitle: TextView
    private lateinit var expandedSub: TextView
    private lateinit var expandedStepsBox: LinearLayout
    private lateinit var apkActionBtn: TextView

    private val mainHandler = Handler(Looper.getMainLooper())
    private val ioExecutor = Executors.newSingleThreadExecutor()

    private var expanded = false
    private var lastPollElapsedMs = 0L
    private var isFetching = false

    private val stateListener: (RunnerSnapshot?) -> Unit = { snap ->
        mainHandler.post { renderUi(snap) }
    }

    private val tickRunnable = object : Runnable {
        override fun run() {
            if (!RunnerStateBus.serviceRunning) return
            val snap = RunnerStateBus.latestSnapshot
            val now = System.currentTimeMillis()
            val running = snap?.latestRun?.status?.let { it != "completed" } ?: false
            val hasToken = prefs.githubToken.isNotBlank()
            val pollEveryMs = when {
                running && hasToken -> 4_000L
                running -> 15_000L
                hasToken -> 20_000L
                else -> 45_000L
            }
            if (!isFetching && (snap == null || now - lastPollElapsedMs >= pollEveryMs)) {
                triggerPoll()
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
        createChannel()
        startForegroundCompat("Syncing GitHub Runner...")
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
        }
        return START_STICKY
    }

    override fun onDestroy() {
        RunnerStateBus.serviceRunning = false
        RunnerStateBus.removeListener(stateListener)
        mainHandler.removeCallbacksAndMessages(null)
        ioExecutor.shutdownNow()
        try {
            if (::rootContainer.isInitialized) {
                windowManager.removeView(rootContainer)
            }
        } catch (_: Throwable) {
        }
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun startForegroundCompat(text: String) {
        val openIntent = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val stopIntent = PendingIntent.getService(
            this,
            1,
            Intent(this, RunnerOverlayService::class.java).setAction(ACTION_STOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = Notification.Builder(this, CHANNEL_ID)
            .setContentTitle("BAD GYM Runner HUD")
            .setContentText(text)
            .setSmallIcon(android.R.drawable.stat_sys_download_done)
            .setContentIntent(openIntent)
            .setOngoing(true)
            .addAction(Notification.Action.Builder(null, "Hide HUD", stopIntent).build())

        val notif = builder.build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIF_ID, notif, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
        } else {
            startForeground(NOTIF_ID, notif)
        }
    }

    private fun createChannel() {
        val nm = getSystemService(NotificationManager::class.java)
        val ch = NotificationChannel(
            CHANNEL_ID,
            "Runner Overlay HUD",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "Keeps the floating GitHub Actions monitor pill alive over other apps."
            setShowBadge(false)
        }
        nm.createNotificationChannel(ch)
    }

    private fun dp(v: Int): Int =
        TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v.toFloat(), resources.displayMetrics).toInt()

    private fun buildOverlayView() {
        rootContainer = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
        }

        // 1. Compact translucent faded pill
        compactPill = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(10), dp(6), dp(10), dp(6))
        }

        spinnerRing = MiniSpinnerView(this).apply {
            layoutParams = LinearLayout.LayoutParams(dp(14), dp(14)).apply {
                marginEnd = dp(7)
            }
        }
        pillStatusDot = TextView(this).apply {
            textSize = 11f
            setTypeface(Typeface.DEFAULT_BOLD)
            setPadding(0, 0, dp(6), 0)
            visibility = View.GONE
        }
        pillLabel = TextView(this).apply {
            text = "Syncing Runner..."
            textSize = 11.5f
            setTextColor(Color.parseColor("#E8EEF5"))
            maxLines = 1
            ellipsize = TextUtils.TruncateAt.END
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
                marginEnd = dp(8)
            }
        }
        pillTimer = TextView(this).apply {
            text = "00:00"
            textSize = 11f
            typeface = Typeface.MONOSPACE
            setTextColor(Color.parseColor("#A3E635"))
        }

        compactPill.addView(spinnerRing)
        compactPill.addView(pillStatusDot)
        compactPill.addView(pillLabel)
        compactPill.addView(pillTimer)
        compactPill.layoutParams = LinearLayout.LayoutParams(dp(196), LinearLayout.LayoutParams.WRAP_CONTENT)

        // 2. Expanded floating micro-drawer
        expandedCard = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(12), dp(10), dp(12), dp(10))
            visibility = View.GONE
            layoutParams = LinearLayout.LayoutParams(dp(256), LinearLayout.LayoutParams.WRAP_CONTENT).apply {
                topMargin = dp(6)
            }
        }

        expandedTitle = TextView(this).apply {
            text = "BAD GYM Runner"
            textSize = 12.5f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.WHITE)
        }
        expandedSub = TextView(this).apply {
            text = "Loading workflow steps..."
            textSize = 10.5f
            setTextColor(Color.parseColor("#9AA5B4"))
            setPadding(0, dp(2), 0, dp(8))
        }

        expandedStepsBox = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
        }
        val scroll = ScrollView(this).apply {
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(170),
            )
            addView(expandedStepsBox)
        }

        val btnRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(0, dp(8), 0, 0)
        }
        apkActionBtn = makeChip("APK ↓", "#1F3315", "#A3E635") {
            val branch = RunnerStateBus.latestSnapshot?.latestRun?.branch
            openExternalUrl(prefs.releaseApkUrl(branch))
        }
        btnRow.addView(makeChip("↻", "#1E2530", "#E8EEF5") { triggerPoll() })
        btnRow.addView(makeChip("Fade", "#1E2530", "#CBD5E1") {
            prefs.fadePercent = if (prefs.fadePercent <= 35) 85 else prefs.fadePercent - 18
            applyTranslucentStyle(RunnerStateBus.latestSnapshot)
        })
        btnRow.addView(makeChip("Web ↗", "#1E2530", "#93C5FD") {
            openExternalUrl(RunnerStateBus.latestSnapshot?.latestRun?.htmlUrl ?: prefs.actionsUrl())
        })
        btnRow.addView(apkActionBtn)
        btnRow.addView(makeChip("✕", "#351A20", "#FDA4AF") {
            stopSelf()
        })

        expandedCard.addView(expandedTitle)
        expandedCard.addView(expandedSub)
        expandedCard.addView(scroll)
        expandedCard.addView(btnRow)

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
            x = prefs.hudX
            y = prefs.hudY
        }

        setupDragAndTap(compactPill)
        applyTranslucentStyle(null)
        windowManager.addView(rootContainer, layoutParams)
    }

    private fun makeChip(label: String, bgHex: String, fgHex: String, onClick: () -> Unit): TextView {
        return TextView(this).apply {
            text = label
            textSize = 10.5f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor(fgHex))
            setPadding(dp(8), dp(5), dp(8), dp(5))
            background = GradientDrawable().apply {
                setColor(Color.parseColor(bgHex))
                cornerRadius = dp(10).toFloat()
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

    private fun applyTranslucentStyle(snap: RunnerSnapshot?) {
        val alphaPct = prefs.fadePercent
        val bgAlpha = ((alphaPct / 100f) * 230).toInt().coerceIn(40, 235)
        val cardAlpha = ((alphaPct / 100f) * 245).toInt().coerceIn(70, 245)

        val run = snap?.latestRun
        val strokeHex = when {
            snap?.errorText != null -> "#F59E0B"
            run == null -> "#475569"
            run.status != "completed" -> "#A3E635"
            run.conclusion == "success" -> "#22C55E"
            else -> "#EF4444"
        }

        val strokeColor = Color.parseColor(strokeHex)
        compactPill.background = GradientDrawable().apply {
            setColor(Color.argb(bgAlpha, 15, 19, 26))
            cornerRadius = dp(20).toFloat()
            setStroke(dp(1), Color.argb((bgAlpha * 0.85f).toInt(), Color.red(strokeColor), Color.green(strokeColor), Color.blue(strokeColor)))
        }
        expandedCard.background = GradientDrawable().apply {
            setColor(Color.argb(cardAlpha, 13, 17, 23))
            cornerRadius = dp(16).toFloat()
            setStroke(dp(1), Color.argb(140, 56, 68, 84))
        }
        rootContainer.alpha = (alphaPct / 100f).coerceIn(0.25f, 0.98f)
    }

    private fun renderTimersOnly(snap: RunnerSnapshot?) {
        val run = snap?.latestRun ?: return
        val now = System.currentTimeMillis()
        val endMs = if (run.status == "completed" && run.completedMs > 0L) run.completedMs else now
        if (run.startedMs > 0L) {
            pillTimer.text = GitHubRunnerClient.formatDuration(endMs - run.startedMs)
        }
    }

    private fun renderUi(snap: RunnerSnapshot?) {
        applyTranslucentStyle(snap)
        val run = snap?.latestRun
        val now = System.currentTimeMillis()

        if (run == null) {
            spinnerRing.visibility = View.VISIBLE
            spinnerRing.isActive = isFetching
            pillStatusDot.visibility = View.GONE
            pillLabel.text = snap?.errorText ?: "Connecting GitHub..."
            pillTimer.text = "--:--"
            return
        }

        val branchTag = when (run.branch) {
            "user-member-app" -> "user"
            "grok/purple-neon-member-dashboard" -> "studio"
            else -> run.branch.take(8)
        }
        val endMs = if (run.status == "completed" && run.completedMs > 0L) run.completedMs else now
        val elapsedStr = if (run.startedMs > 0L) GitHubRunnerClient.formatDuration(endMs - run.startedMs) else "--:--"
        pillTimer.text = elapsedStr

        if (run.status != "completed") {
            spinnerRing.visibility = View.VISIBLE
            spinnerRing.isActive = true
            pillStatusDot.visibility = View.GONE
            val active = snap.activeStep
            val stepText = active?.name ?: run.status.replace('_', ' ')
            val countPrefix = if (snap.steps.isNotEmpty()) "${snap.completedStepsCount + 1}/${snap.steps.size} · " else ""
            pillLabel.text = "$branchTag: $countPrefix$stepText"
            pillTimer.setTextColor(Color.parseColor("#A3E635"))
        } else if (run.conclusion == "success") {
            spinnerRing.visibility = View.GONE
            pillStatusDot.visibility = View.VISIBLE
            pillStatusDot.text = "✓"
            pillStatusDot.setTextColor(Color.parseColor("#22C55E"))
            pillLabel.text = "Pass · $branchTag (#${run.runNumber})"
            pillTimer.setTextColor(Color.parseColor("#4ADE80"))
        } else {
            spinnerRing.visibility = View.GONE
            pillStatusDot.visibility = View.VISIBLE
            pillStatusDot.text = "✗"
            pillStatusDot.setTextColor(Color.parseColor("#EF4444"))
            val failedStep = snap.steps.firstOrNull { it.conclusion == "failure" }?.name
            pillLabel.text = if (failedStep != null) "Fail: $failedStep" else "Fail · $branchTag"
            pillTimer.setTextColor(Color.parseColor("#FDA4AF"))
        }

        // Update silent notification bar text
        val nm = getSystemService(NotificationManager::class.java)
        val notif = Notification.Builder(this, CHANNEL_ID)
            .setContentTitle("BAD GYM Runner HUD")
            .setContentText("${pillLabel.text} ($elapsedStr)")
            .setSmallIcon(android.R.drawable.stat_sys_download_done)
            .setOngoing(true)
            .build()
        nm.notify(NOTIF_ID, notif)

        if (!expanded) return

        val stateBadge = when {
            run.status != "completed" -> "RUNNING"
            run.conclusion == "success" -> "SUCCESS"
            else -> run.conclusion.uppercase().ifBlank { "FAILED" }
        }
        expandedTitle.text = "$branchTag #${run.runNumber} · $stateBadge ($elapsedStr)"
        expandedSub.text = buildString {
            append(run.shaShort).append(" · ").append(run.title.take(44))
            if (!snap.errorText.isNullOrBlank()) {
                append("\n⚠ ").append(snap.errorText)
            }
        }
        apkActionBtn.visibility = if (run.status == "completed" && run.conclusion == "success") View.VISIBLE else View.GONE

        expandedStepsBox.removeAllViews()
        if (snap.steps.isEmpty()) {
            expandedStepsBox.addView(TextView(this).apply {
                text = "Waiting for runner step list..."
                textSize = 11f
                setTextColor(Color.parseColor("#9AA5B4"))
            })
        } else {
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

                val row = LinearLayout(this).apply {
                    orientation = LinearLayout.HORIZONTAL
                    setPadding(0, dp(3), 0, dp(3))
                }
                row.addView(TextView(this).apply {
                    text = icon
                    textSize = 11f
                    setTextColor(Color.parseColor(colorHex))
                    setPadding(0, 0, dp(6), 0)
                })
                row.addView(TextView(this).apply {
                    text = st.name
                    textSize = 11f
                    maxLines = 1
                    ellipsize = TextUtils.TruncateAt.END
                    setTextColor(Color.parseColor(if (st.status == "in_progress") "#FFFFFF" else "#CBD5E1"))
                    layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
                        marginEnd = dp(6)
                    }
                })
                row.addView(TextView(this).apply {
                    text = durText
                    textSize = 10f
                    typeface = Typeface.MONOSPACE
                    setTextColor(Color.parseColor(colorHex))
                })
                expandedStepsBox.addView(row)
            }
        }
    }

    private fun openExternalUrl(url: String) {
        try {
            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (_: Throwable) {
        }
    }

    /** Lightweight Canvas rotating ring spinner for the floating pill. */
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
        private const val NOTIF_ID = 4109
        const val ACTION_STOP = "com.badgym.runner_hud.ACTION_STOP"
        const val ACTION_REFRESH = "com.badgym.runner_hud.ACTION_REFRESH"
        const val ACTION_UPDATE_FADE = "com.badgym.runner_hud.ACTION_UPDATE_FADE"
    }
}
