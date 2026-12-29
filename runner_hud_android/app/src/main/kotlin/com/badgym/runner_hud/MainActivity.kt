package com.badgym.runner_hud

import android.Manifest
import android.app.Activity
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.ColorStateList
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.text.InputType
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.widget.Button
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.HorizontalScrollView
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.ScrollView
import android.widget.SeekBar
import android.widget.TextView
import android.widget.Toast
import java.util.Locale
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Companion controller UI for BAD GYM Cloud & Runner HUD.
 * Manages Display-Over-Other-Apps HUD, Notification Drawer controls,
 * live Codespace uptime/stopped timers, Stop re-verification, RAM/Disk/Tools,
 * and GitHub Actions workflow steps.
 */
class MainActivity : Activity() {
    private lateinit var prefs: HudPrefs
    private lateinit var permBadge: TextView
    private lateinit var toggleHudBtn: Button
    private lateinit var fadeLabel: TextView
    private lateinit var quickConnectBox: LinearLayout
    private lateinit var deviceCodeStatusText: TextView
    private lateinit var csStateText: TextView
    private lateinit var serverPulseRowText: TextView
    private lateinit var alertTimelineText: TextView
    private lateinit var csTimerText: TextView
    private lateinit var csRuntimeBar: ProgressBar
    private lateinit var csMetricsText: TextView
    private lateinit var monthQuotaLabel: TextView
    private lateinit var monthQuotaBar: ProgressBar
    private lateinit var todayQuotaLabel: TextView
    private lateinit var todayQuotaBar: ProgressBar
    private lateinit var day24hLabel: TextView
    private lateinit var day24hBar: ProgressBar
    private lateinit var day48hLabel: TextView
    private lateinit var day48hBar: ProgressBar
    private lateinit var remDaysLabel: TextView
    private lateinit var remDaysBar: ProgressBar
    private lateinit var ramLabel: TextView
    private lateinit var ramBar: ProgressBar
    private lateinit var diskLabel: TextView
    private lateinit var diskBar: ProgressBar
    private lateinit var antigemStatusLabel: TextView
    private lateinit var antigemBar: ProgressBar
    private lateinit var cpuLabel: TextView
    private lateinit var cpuBar: ProgressBar
    private lateinit var processBarsContainer: LinearLayout
    private lateinit var serviceLogsText: TextView
    private lateinit var runnerProgressLabel: TextView
    private lateinit var runnerProgressBar: ProgressBar
    private lateinit var runnerStepsBox: LinearLayout
    private lateinit var dailyBreakdownText: TextView
    private lateinit var cloudServiceStatusText: TextView
    private lateinit var toolsInventoryText: TextView
    private lateinit var ledgerAndErrorsText: TextView
    private lateinit var liveOutputText: TextView
    private lateinit var cloudPromptInput: EditText
    private lateinit var liveSummaryText: TextView
    private lateinit var runsContainer: LinearLayout
    private lateinit var repoInput: EditText
    private lateinit var tokenInput: EditText
    private lateinit var csNameInput: EditText
    private lateinit var funnelUrlInput: EditText
    private lateinit var monitorUrlInput: EditText
    private lateinit var monitorTokenInput: EditText
    private lateinit var antigemKeyInput: EditText
    private lateinit var hudScrollView: ScrollView
    private lateinit var workspaceHost: CloudWorkspaceHost
    private lateinit var navBarView: LinearLayout
    private lateinit var fullTogglePill: TextView
    private var webChromeExpanded = false
    private val navTabViews = LinkedHashMap<String, TextView>()
    private var activeTab: String = TAB_HUD
    private var fileUploadCallback: ValueCallback<Array<Uri>>? = null
    private var selectedCloudAgent: String = "codex"
    private var autoStopTaskEnabled: Boolean = true

    private val ioExecutor = Executors.newSingleThreadExecutor()
    private val liveExecutor = Executors.newSingleThreadExecutor()
    private val liveBusy = AtomicBoolean(false)
    private val uiHandler = Handler(Looper.getMainLooper())
    private val busListener: (RunnerSnapshot?) -> Unit = { snap ->
        runOnUiThread { renderSnapshot(snap) }
    }
    private var pollCounter = 0
    private val timerTicker = object : Runnable {
        override fun run() {
            renderLiveTimerOnly()
            pollCounter++
            val snap = RunnerStateBus.latestSnapshot
            val csActive = snap?.codespace?.isActive ?: false
            // 1-second live telemetry + rolling logs while Codespace is active
            if (csActive) {
                refreshLiveTickOnce()
            }
            // Cross-device state sync every 4s (Xiaomi <-> Oppo detect Start/Stop within ~4s)
            if (pollCounter % 4 == 0 && !RunnerStateBus.serviceRunning && prefs.githubToken.isNotBlank()) {
                refreshSnapshotOnce()
            }
            uiHandler.postDelayed(this, 1_000L)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        prefs = HudPrefs(this)
        handleSetupDeepLink(intent)
        buildUi()
        val reqTab = intent?.getStringExtra(EXTRA_OPEN_TAB)
        if (!reqTab.isNullOrBlank()) {
            selectWorkspaceTab(reqTab)
        }
        RunnerStateBus.addListener(busListener)
        refreshSnapshotOnce()
        uiHandler.post(timerTicker)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val reqTab = intent.getStringExtra(EXTRA_OPEN_TAB)
        if (!reqTab.isNullOrBlank()) {
            selectWorkspaceTab(reqTab)
        }
        if (handleSetupDeepLink(intent)) {
            workspaceHost.reloadAllLoaded()
            refreshSnapshotOnce()
            if (RunnerStateBus.serviceRunning) {
                startService(Intent(this, RunnerOverlayService::class.java).setAction(RunnerOverlayService.ACTION_REFRESH))
            }
        }
    }

    @Deprecated("Legacy activity result for WebView file/image chooser")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == FILE_CHOOSER_REQ) {
            val cb = fileUploadCallback
            fileUploadCallback = null
            val uris = WebChromeClient.FileChooserParams.parseResult(resultCode, data) ?: run {
                val clip = data?.clipData
                if (resultCode == RESULT_OK && clip != null && clip.itemCount > 0) {
                    Array(clip.itemCount) { i -> clip.getItemAt(i).uri }
                } else {
                    null
                }
            }
            cb?.onReceiveValue(uris)
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    @Suppress("OVERRIDE_DEPRECATION")
    override fun onBackPressed() {
        if (activeTab != TAB_HUD) {
            if (workspaceHost.handleBackPressed()) return
            selectWorkspaceTab(TAB_HUD)
            return
        }
        super.onBackPressed()
    }

    override fun onResume() {
        super.onResume()
        updatePermissionAndButtonState()
        if (prefs.githubToken.isNotBlank() && prefs.bgAlertsEnabled) {
            HudAlarmReceiver.scheduleNext(this)
        }
    }

    override fun onDestroy() {
        uiHandler.removeCallbacks(timerTicker)
        RunnerStateBus.removeListener(busListener)
        if (::workspaceHost.isInitialized) workspaceHost.destroyAll()
        ioExecutor.shutdownNow()
        liveExecutor.shutdownNow()
        super.onDestroy()
    }

    private fun handleSetupDeepLink(intent: Intent?): Boolean {
        val data = intent?.data ?: return false
        if (!data.scheme.equals("badgymhud", ignoreCase = true)) return false
        var changed = false
        data.getQueryParameter("repo")?.takeIf { it.isNotBlank() }?.let { prefs.repo = it; changed = true }
        data.getQueryParameter("cs")?.takeIf { it.isNotBlank() }?.let { prefs.codespaceName = it; changed = true }
        data.getQueryParameter("url")?.takeIf { it.isNotBlank() }?.let { prefs.funnelUrl = it; changed = true }
        data.getQueryParameter("mon_url")?.takeIf { it.isNotBlank() }?.let { prefs.monitorUrl = it; changed = true }
        data.getQueryParameter("gh")?.takeIf { it.isNotBlank() }?.let { prefs.githubToken = it; changed = true }
        data.getQueryParameter("mon")?.takeIf { it.isNotBlank() }?.let { prefs.monitorToken = it; changed = true }
        data.getQueryParameter("ag")?.takeIf { it.isNotBlank() }?.let { prefs.antigemKey = it; changed = true }
        if (changed) {
            prefs.bgAlertsEnabled = true
            HudAlarmReceiver.scheduleNext(this)
            if (::tokenInput.isInitialized) {
                repoInput.setText(prefs.repo)
                csNameInput.setText(prefs.codespaceName)
                funnelUrlInput.setText(prefs.funnelUrl)
                monitorUrlInput.setText(prefs.monitorUrl)
                tokenInput.setText(prefs.githubToken)
                monitorTokenInput.setText(prefs.monitorToken)
                antigemKeyInput.setText(prefs.antigemKey)
                updatePermissionAndButtonState()
            }
            Toast.makeText(this, "HUD Auto-Configured ✓ Syncing Live every 1s!", Toast.LENGTH_LONG).show()
        }
        return changed
    }

    private fun dp(v: Int): Int =
        TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v.toFloat(), resources.displayMetrics).toInt()

    private fun sp(base: Float): Float = base * (prefs.uiScalePercent / 100f)

    private fun makeCollapsibleCard(key: String, heading: String): Pair<LinearLayout, LinearLayout> {
        val th = prefs.activeTheme()
        val card = makeCard()
        val body = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            visibility = if (prefs.isCardCollapsed(key)) View.GONE else View.VISIBLE
        }
        val hdr = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(0, 0, 0, dp(6))
        }
        val lbl = TextView(this).apply {
            text = heading
            textSize = sp(14f)
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor(th.textHex))
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        }
        lateinit var minBtn: TextView
        minBtn = TextView(this).apply {
            text = if (prefs.isCardCollapsed(key)) "+" else "−"
            textSize = sp(13f)
            gravity = Gravity.CENTER
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor(th.accentHex))
            setPadding(dp(10), dp(3), dp(10), dp(3))
            background = GradientDrawable().apply {
                setColor(Color.parseColor(th.inputBgHex))
                cornerRadius = dp(8).toFloat()
            }
            setOnClickListener {
                val next = body.visibility == View.VISIBLE
                body.visibility = if (next) View.GONE else View.VISIBLE
                minBtn.text = if (next) "+" else "−"
                prefs.setCardCollapsed(key, next)
            }
        }
        hdr.addView(lbl)
        hdr.addView(minBtn)
        card.addView(hdr)
        card.addView(body)
        return card to body
    }

    private fun buildUi() {
        val th = prefs.activeTheme()
        val dm = resources.displayMetrics
        val compactScreen = dm.widthPixels < dp(380)
        val padH = if (compactScreen) dp(12) else dp(16)
        val scroll = ScrollView(this).apply {
            setBackgroundColor(Color.parseColor(th.bgHex))
            isFillViewport = true
        }
        val frame = FrameLayout(this)
        val maxColW = if (dm.widthPixels > dp(640)) dp(620) else LinearLayout.LayoutParams.MATCH_PARENT
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(padH, dp(18), padH, dp(24))
            layoutParams = FrameLayout.LayoutParams(maxColW, FrameLayout.LayoutParams.WRAP_CONTENT, Gravity.CENTER_HORIZONTAL)
        }

        val (vName, vCode) = HudPrefs.readAppVersion(this)
        val titleRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        val title = TextView(this).apply {
            text = "BAD GYM Cloud Studio v$vName"
            textSize = sp(if (compactScreen) 18f else 20f)
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor(th.textHex))
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        }
        val versionCornerBadge = TextView(this).apply {
            text = HudPrefs.formatVersionBadge(vName, vCode)
            textSize = sp(11f)
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor(th.accentHex))
            setPadding(dp(9), dp(4), dp(9), dp(4))
            background = GradientDrawable().apply {
                setColor(Color.parseColor(th.cardHex))
                setStroke(dp(1), Color.parseColor(th.accentHex))
                cornerRadius = dp(12).toFloat()
            }
            contentDescription = "App version ${HudPrefs.formatVersionBadge(vName, vCode)}"
        }
        titleRow.addView(title)
        titleRow.addView(versionCornerBadge)
        val oem = Build.MANUFACTURER.lowercase(Locale.US)
        val oemTip = if (oem.contains("oppo") || oem.contains("realme") || oem.contains("oneplus")) {
            "\nColorOS/Oppo Tip: Allow 'Display over other apps' + 'Auto-launch' in App Info so pill stays visible."
        } else ""
        val subtitle = TextView(this).apply {
            text = "All-in-One Cloud Workstation, Persistent Browser, GitHub Runner & Theme Studio$oemTip"
            textSize = sp(11.5f)
            setTextColor(Color.parseColor(th.subTextHex))
            setPadding(0, dp(4), 0, dp(12))
        }
        root.addView(titleRow)
        root.addView(subtitle)

        // Card 1: Floating Pill + Min/Max Controls
        val (ctrlOuter, ctrlCard) = makeCollapsibleCard("ctrl", "Floating Studio HUD & Controls")
        permBadge = TextView(this).apply {
            textSize = sp(12.5f)
            setTypeface(Typeface.DEFAULT_BOLD)
            setPadding(0, 0, 0, dp(8))
        }
        val permBtn = makeActionButton("1. Allow Display Over Other Apps + Alerts", th.inputBgHex, th.textHex) {
            if (!Settings.canDrawOverlays(this)) {
                startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName")))
            }
            requestNotificationPermIfNeeded()
        }
        toggleHudBtn = makeActionButton("2. Start Floating HUD & Drawer Bar", th.accentHex, if (HudPrefs.isLightHex(th.accentHex)) "#0B1106" else "#0B1106") {
            toggleOverlayService()
        }

        fadeLabel = TextView(this).apply {
            text = "Floating HUD Opacity / Fade: ${prefs.fadePercent}%"
            textSize = sp(12f)
            setTextColor(Color.parseColor(th.subTextHex))
            setPadding(0, dp(12), 0, dp(4))
        }
        val fadeBar = SeekBar(this).apply {
            max = 75
            progress = prefs.fadePercent - 20
            setOnSeekBarChangeListener(object : SeekBar.OnSeekBarChangeListener {
                override fun onProgressChanged(seekBar: SeekBar?, p: Int, fromUser: Boolean) {
                    val pct = (p + 20).coerceIn(20, 95)
                    prefs.fadePercent = pct
                    fadeLabel.text = "Floating HUD Opacity / Fade: $pct%"
                    if (RunnerStateBus.serviceRunning) {
                        startService(Intent(this@MainActivity, RunnerOverlayService::class.java).setAction(RunnerOverlayService.ACTION_UPDATE_FADE))
                    }
                }
                override fun onStartTrackingTouch(seekBar: SeekBar?) {}
                override fun onStopTrackingTouch(seekBar: SeekBar?) {}
            })
        }

        ctrlCard.addView(permBadge)
        ctrlCard.addView(permBtn)
        ctrlCard.addView(toggleHudBtn)
        ctrlCard.addView(fadeLabel)
        ctrlCard.addView(fadeBar)
        val quickStudioRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(6), 0, 0)
        }
        quickStudioRow.addView(makeActionButton("⚡ Hot Reload UI", "#1E293B", "#A3E635") {
            workspaceHost.hotReloadAll()
            refreshSnapshotOnce()
        }.apply {
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply { marginEnd = dp(6) }
        })
        quickStudioRow.addView(makeActionButton("↻ Sync Cloud Chats", "#172554", "#93C5FD") {
            runAsyncAction("Syncing Phone ↔ Codespace telemetry & chats...") {
                GitHubRunnerClient.postMonitorAction(prefs, "/api/actions/sync-now")
            }
        }.apply {
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        })
        ctrlCard.addView(quickStudioRow)
        root.addView(ctrlOuter)

        // Card 1B: Theme, Light/Dark Colors & Resizable UI Studio
        val (themeOuter, themeCard) = makeCollapsibleCard("theme", "Theme, Background Colors & UI Size")
        val presetScroll = HorizontalScrollView(this).apply { isHorizontalScrollBarEnabled = false }
        val presetRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, 0, 0, dp(8))
        }
        for (pid in listOf("obsidian", "amoled", "pearl", "paper")) {
            val spec = HudPrefs.resolveTheme(pid)
            val active = prefs.themeId == pid
            presetRow.addView(TextView(this).apply {
                text = spec.label
                textSize = sp(11.5f)
                setTypeface(Typeface.DEFAULT_BOLD)
                setTextColor(Color.parseColor(if (active) "#0B1106" else th.textHex))
                setPadding(dp(10), dp(7), dp(10), dp(7))
                background = GradientDrawable().apply {
                    setColor(Color.parseColor(if (active) th.accentHex else th.inputBgHex))
                    cornerRadius = dp(10).toFloat()
                    setStroke(dp(1), Color.parseColor(th.borderHex))
                }
                layoutParams = LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                ).apply { marginEnd = dp(6) }
                setOnClickListener {
                    prefs.themeId = pid
                    if (RunnerStateBus.serviceRunning) {
                        startService(Intent(this@MainActivity, RunnerOverlayService::class.java).setAction(RunnerOverlayService.ACTION_UPDATE_FADE))
                    }
                    recreate()
                }
            })
        }
        presetScroll.addView(presetRow)
        themeCard.addView(presetScroll)

        val bgHexIn = makeEdit(th.bgHex, "BG Hex (#090D16 or #F4F7F5)", secret = false)
        val cardHexIn = makeEdit(th.cardHex, "Card Hex (#121927 or #FFFFFF)", secret = false)
        val accHexIn = makeEdit(th.accentHex, "Accent Hex (#A3E635 or #059669)", secret = false)
        val applyThemeBtn = makeActionButton("Apply Custom Background & Accent Colors", th.inputBgHex, th.accentHex) {
            prefs.customBgHex = bgHexIn.text.toString()
            prefs.customCardHex = cardHexIn.text.toString()
            prefs.customAccentHex = accHexIn.text.toString()
            prefs.themeId = "custom"
            if (RunnerStateBus.serviceRunning) {
                startService(Intent(this@MainActivity, RunnerOverlayService::class.java).setAction(RunnerOverlayService.ACTION_UPDATE_FADE))
            }
            recreate()
        }
        themeCard.addView(bgHexIn)
        themeCard.addView(cardHexIn)
        themeCard.addView(accHexIn)
        themeCard.addView(applyThemeBtn)

        val sizeRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(8), 0, dp(2))
        }
        for ((lblSize, pctVal) in listOf("S 85%" to 85, "M 100%" to 100, "L 115%" to 115)) {
            val active = prefs.uiScalePercent == pctVal
            sizeRow.addView(TextView(this).apply {
                text = lblSize
                textSize = sp(11f)
                gravity = Gravity.CENTER
                setTypeface(Typeface.DEFAULT_BOLD)
                setTextColor(Color.parseColor(if (active) "#0B1106" else th.textHex))
                setPadding(dp(8), dp(7), dp(8), dp(7))
                background = GradientDrawable().apply {
                    setColor(Color.parseColor(if (active) th.accentHex else th.inputBgHex))
                    cornerRadius = dp(8).toFloat()
                }
                layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply { marginEnd = dp(5) }
                setOnClickListener {
                    prefs.uiScalePercent = pctVal
                    if (RunnerStateBus.serviceRunning) {
                        startService(Intent(this@MainActivity, RunnerOverlayService::class.java).setAction(RunnerOverlayService.ACTION_UPDATE_FADE))
                    }
                    recreate()
                }
            })
        }
        sizeRow.addView(TextView(this).apply {
            text = "Min/Max All"
            textSize = sp(11f)
            gravity = Gravity.CENTER
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor(th.textHex))
            setPadding(dp(8), dp(7), dp(8), dp(7))
            background = GradientDrawable().apply {
                setColor(Color.parseColor(th.inputBgHex))
                cornerRadius = dp(8).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1.2f)
            setOnClickListener {
                val allKeys = listOf("ctrl", "theme", "cs", "cmd", "cfg", "runs")
                val collapse = !prefs.isCardCollapsed("cs")
                for (k in allKeys) if (k != "theme") prefs.setCardCollapsed(k, collapse)
                recreate()
            }
        })
        themeCard.addView(sizeRow)
        root.addView(themeOuter)

        // Card 2: Codespace ON/OFF + Live Timer + Alert Threshold + RAM/Disk/Tools
        val (csOuter, csCard) = makeCollapsibleCard("cs", "Cloud Workstation & Agents")
        csStateText = TextView(this).apply {
            text = "Codespace: checking..."
            textSize = 13f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor("#38BDF8"))
        }
        serverPulseRowText = TextView(this).apply {
            text = "Pulse: Codespace — · Monitor — · AntiGem — · Browser —"
            textSize = 11.5f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor("#86EFAC"))
            setPadding(dp(8), dp(6), dp(8), dp(6))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#0D1917"))
                cornerRadius = dp(10).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(6); bottomMargin = dp(6) }
        }
        alertTimelineText = TextView(this).apply {
            text = "Server ON/OFF Timeline: waiting for transition..."
            textSize = 10.5f
            typeface = Typeface.MONOSPACE
            setTextColor(Color.parseColor("#CBD5E1"))
            setPadding(dp(8), dp(6), dp(8), dp(6))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#0A0F17"))
                cornerRadius = dp(10).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { bottomMargin = dp(6) }
        }
        quickConnectBox = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(10), dp(10), dp(10), dp(10))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#1D2636"))
                cornerRadius = dp(12).toFloat()
                setStroke(dp(1), Color.parseColor("#38BDF8"))
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(6); bottomMargin = dp(8) }
        }
        deviceCodeStatusText = TextView(this).apply {
            text = "Connect GitHub once for live ON/OFF, RAM, Space, Tools & Notifications:"
            textSize = 11.5f
            setTextColor(Color.parseColor("#BAE6FD"))
        }
        quickConnectBox.addView(deviceCodeStatusText)
        quickConnectBox.addView(makeActionButton("🔑 1-Tap Sign In with GitHub (Auto Token)", "#2563EB", "#FFFFFF") {
            startGitHubDeviceLogin()
        })
        quickConnectBox.addView(makeActionButton("📋 Paste Token from Clipboard & Connect", "#0F766E", "#CCFBF1") {
            pasteAndConnectToken()
        })
        csTimerText = TextView(this).apply {
            text = "Timer: —"
            textSize = sp(12.5f)
            typeface = Typeface.MONOSPACE
            setTextColor(Color.parseColor("#A3E635"))
            setPadding(0, dp(3), 0, dp(2))
        }
        csRuntimeBar = makeProgressBar("#A3E635")
        csMetricsText = TextView(this).apply {
            text = "Source: waiting for telemetry..."
            textSize = sp(11.5f)
            setTextColor(Color.parseColor(th.subTextHex))
            setPadding(0, dp(2), 0, dp(4))
        }
        monthQuotaLabel = TextView(this).apply {
            text = "Monthly Free Quota (120 core-hrs): —"
            textSize = sp(11.5f)
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor(th.textHex))
        }
        monthQuotaBar = makeProgressBar("#A3E635")
        todayQuotaLabel = TextView(this).apply {
            text = "Today Usage (IST): —"
            textSize = sp(11.5f)
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor("#7DD3FC"))
        }
        todayQuotaBar = makeProgressBar("#38BDF8")
        day24hLabel = TextView(this).apply {
            text = "Last 24h Usage: —"
            textSize = sp(11f)
            setTextColor(Color.parseColor(th.subTextHex))
        }
        day24hBar = makeProgressBar("#06B6D4")
        day48hLabel = TextView(this).apply {
            text = "Last 48h (2 Days) Usage: —"
            textSize = sp(11f)
            setTextColor(Color.parseColor(th.subTextHex))
        }
        day48hBar = makeProgressBar("#818CF8")
        remDaysLabel = TextView(this).apply {
            text = "Runway @ 2h/day: —"
            textSize = sp(11f)
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor("#4ADE80"))
        }
        remDaysBar = makeProgressBar("#22C55E")
        ramLabel = TextView(this).apply {
            text = "RAM: —"
            textSize = sp(11f)
            setTextColor(Color.parseColor(th.subTextHex))
        }
        ramBar = makeProgressBar("#A78BFA")
        diskLabel = TextView(this).apply {
            text = "Cloud Disk: —"
            textSize = sp(11f)
            setTextColor(Color.parseColor(th.subTextHex))
        }
        diskBar = makeProgressBar("#FBBF24")
        antigemStatusLabel = TextView(this).apply {
            text = "AntiGem & Active Agent: —"
            textSize = sp(11.5f)
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor("#C4B5FD"))
        }
        antigemBar = makeProgressBar("#A855F7")
        cpuLabel = TextView(this).apply {
            text = "Cloud CPU Load: —"
            textSize = sp(11f)
            setTextColor(Color.parseColor(th.subTextHex))
        }
        cpuBar = makeProgressBar("#38BDF8")
        processBarsContainer = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(0, dp(2), 0, dp(6))
        }
        serviceLogsText = TextView(this).apply {
            text = "Service Debug Logs: waiting for sync..."
            textSize = sp(10.5f)
            typeface = Typeface.MONOSPACE
            setTextColor(Color.parseColor("#CBD5E1"))
            setPadding(dp(8), dp(6), dp(8), dp(6))
            background = GradientDrawable().apply {
                setColor(Color.parseColor(th.inputBgHex))
                cornerRadius = dp(10).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { bottomMargin = dp(6) }
        }
        dailyBreakdownText = TextView(this).apply {
            text = "Per-Day Usage History: waiting for sync..."
            textSize = 11f
            setTextColor(Color.parseColor("#BAE6FD"))
            setPadding(dp(8), dp(6), dp(8), dp(6))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#0D1520"))
                cornerRadius = dp(10).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { bottomMargin = dp(6) }
        }
        toolsInventoryText = TextView(this).apply {
            text = "Tools & Dependencies: auto-loads after GitHub Token + first sync"
            textSize = 11.5f
            setTextColor(Color.parseColor("#94A3B8"))
            setPadding(0, 0, 0, dp(6))
        }
        ledgerAndErrorsText = TextView(this).apply {
            text = "Quota Ledger & Bug Logs: waiting for sync..."
            textSize = 11f
            setTextColor(Color.parseColor("#CBD5E1"))
            setPadding(dp(8), dp(6), dp(8), dp(6))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#0F151E"))
                cornerRadius = dp(10).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { bottomMargin = dp(8) }
        }

        val warnRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(2), 0, dp(6))
        }
        warnRow.addView(TextView(this).apply {
            text = "Stop Reminder: "
            textSize = 11.5f
            setTextColor(Color.parseColor("#94A3B8"))
            gravity = Gravity.CENTER_VERTICAL
        })
        for (mins in listOf(10, 15, 25, 45)) {
            val selected = prefs.runtimeWarnMinutes == mins
            warnRow.addView(TextView(this).apply {
                text = "${mins}m"
                textSize = 11f
                setTypeface(Typeface.DEFAULT_BOLD)
                setTextColor(Color.parseColor(if (selected) "#0B1106" else "#E2E8F0"))
                setPadding(dp(8), dp(4), dp(8), dp(4))
                background = GradientDrawable().apply {
                    setColor(Color.parseColor(if (selected) "#38BDF8" else "#1E293B"))
                    cornerRadius = dp(8).toFloat()
                }
                layoutParams = LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                ).apply { marginEnd = dp(6) }
                setOnClickListener {
                    prefs.runtimeWarnMinutes = mins
                    recreate()
                }
            })
        }

        val csBtnRow = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        csBtnRow.addView(makeActionButton("Start Codespace ▶", "#166534", "#DCFCE7") {
            controlCodespace("start")
        }.apply {
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply { marginEnd = dp(8) }
        })
        csBtnRow.addView(makeActionButton("Stop & Verify ■", "#7F1D1D", "#FEE2E2") {
            controlCodespace("stop")
        }.apply {
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        })
        csCard.addView(csStateText)
        csCard.addView(serverPulseRowText)
        csCard.addView(quickConnectBox)
        csCard.addView(csTimerText)
        csCard.addView(csRuntimeBar)
        csCard.addView(csMetricsText)
        csCard.addView(monthQuotaLabel)
        csCard.addView(monthQuotaBar)
        csCard.addView(todayQuotaLabel)
        csCard.addView(todayQuotaBar)
        csCard.addView(day24hLabel)
        csCard.addView(day24hBar)
        csCard.addView(day48hLabel)
        csCard.addView(day48hBar)
        csCard.addView(remDaysLabel)
        csCard.addView(remDaysBar)
        csCard.addView(ramLabel)
        csCard.addView(ramBar)
        csCard.addView(diskLabel)
        csCard.addView(diskBar)
        csCard.addView(antigemStatusLabel)
        csCard.addView(antigemBar)
        csCard.addView(cpuLabel)
        csCard.addView(cpuBar)
        csCard.addView(processBarsContainer)
        csCard.addView(makeActionButton("❄ Cool CPU (Stop Idle Browser/Audio Hogs)", "#0F172A", "#7DD3FC") {
            runAsyncAction("Cooling idle CPU hogs on Codespace...") {
                GitHubRunnerClient.postMonitorAction(prefs, "/api/actions/cool-cpu")
            }
        })
        csCard.addView(dailyBreakdownText)
        csCard.addView(toolsInventoryText)
        csCard.addView(ledgerAndErrorsText)
        csCard.addView(serviceLogsText)
        csCard.addView(alertTimelineText)
        csCard.addView(warnRow)
        val alertActionRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(2), 0, dp(6))
        }
        alertActionRow.addView(TextView(this).apply {
            text = if (prefs.bgAlertsEnabled) "🔔 Watchdog ${prefs.bgWatchdogIntervalSec}s: ON" else "🔕 Watchdog: OFF"
            textSize = 11f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor(if (prefs.bgAlertsEnabled) "#4ADE80" else "#FBBF24"))
            setPadding(dp(8), dp(5), dp(8), dp(5))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#0F172A"))
                cornerRadius = dp(8).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { marginEnd = dp(6) }
            setOnClickListener {
                prefs.bgAlertsEnabled = !prefs.bgAlertsEnabled
                if (prefs.bgAlertsEnabled) HudAlarmReceiver.scheduleNext(this@MainActivity, 2_000L) else HudAlarmReceiver.cancel(this@MainActivity)
                recreate()
            }
        })
        alertActionRow.addView(TextView(this).apply {
            text = "🔔 Test Alert"
            textSize = 11f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor("#93C5FD"))
            setPadding(dp(8), dp(5), dp(8), dp(5))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#1E293B"))
                cornerRadius = dp(8).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { marginEnd = dp(6) }
            setOnClickListener {
                requestNotificationPermIfNeeded()
                ServerLifecycleTracker.sendTestNotification(this@MainActivity, prefs)
                Toast.makeText(this@MainActivity, "Notification sent — check status bar!", Toast.LENGTH_SHORT).show()
                renderSnapshot(RunnerStateBus.latestSnapshot)
            }
        })
        for (sec in listOf(20, 30, 60)) {
            val sel = prefs.bgWatchdogIntervalSec == sec
            alertActionRow.addView(TextView(this).apply {
                text = "${sec}s"
                textSize = 10.5f
                setTypeface(Typeface.DEFAULT_BOLD)
                setTextColor(Color.parseColor(if (sel) "#0B1106" else "#CBD5E1"))
                setPadding(dp(7), dp(5), dp(7), dp(5))
                background = GradientDrawable().apply {
                    setColor(Color.parseColor(if (sel) "#A3E635" else "#1E293B"))
                    cornerRadius = dp(8).toFloat()
                }
                layoutParams = LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                ).apply { marginEnd = dp(4) }
                setOnClickListener {
                    prefs.bgWatchdogIntervalSec = sec
                    HudAlarmReceiver.scheduleNext(this@MainActivity, 2_000L)
                    recreate()
                }
            })
        }
        csCard.addView(alertActionRow)
        csCard.addView(csBtnRow)
        root.addView(csOuter)

        // Card 2B: Direct Browser Redirects, Live Output & Cloud Command Center
        val (cmdOuter, cmdCard) = makeCollapsibleCard("cmd", "Browser Controls & Cloud Command Center")
        cloudServiceStatusText = TextView(this).apply {
            text = "Status: Checking Codespace, AntiGem :1270 & Ubuntu :6080..."
            textSize = 11f
            setTextColor(Color.parseColor("#CBD5E1"))
            setPadding(0, 0, 0, dp(6))
        }

        val webGrid1 = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        webGrid1.addView(makeActionButton("VS Code Web ↗", "#132136", "#7DD3FC") {
            openGuardedCloudUrl(prefs.vscodeWebUrl(), "VS Code Web")
        }.apply {
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply { marginEnd = dp(6) }
        })
        webGrid1.addView(makeActionButton("AntiGem :443 ↗", "#221638", "#D8B4FE") {
            openSmartAntiGem()
        }.apply {
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        })

        val webGrid2 = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(6), 0, dp(6))
        }
        webGrid2.addView(makeActionButton("Monitor :8443 ↗", "#14261E", "#6EE7B7") {
            selectWorkspaceTab(TAB_MONITOR)
        }.apply {
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply { marginEnd = dp(6) }
        })
        webGrid2.addView(makeActionButton("Browser :10000 ↗", "#281D12", "#FCD34D") {
            openSmartUbuntuDesktop()
        }.apply {
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        })

        val helperScroll = HorizontalScrollView(this).apply { isHorizontalScrollBarEnabled = false }
        val helperRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, 0, 0, dp(8))
        }
        helperRow.addView(makeMiniLink("🔗 Copy Universal Link (Oppo/PC)") {
            copyToClipboard(prefs.universalPortalUrl(true), "Universal Auto-Wake Link copied! Paste on Oppo, Tablet, or Laptop.")
        })
        helperRow.addView(makeMiniLink("📤 Share Link") {
            val send = Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_TEXT, prefs.universalPortalUrl(true))
            }
            startActivity(Intent.createChooser(send, "Share BAD GYM Cloud Link to Oppo / Tablet / PC"))
        })
        helperRow.addView(makeMiniLink("Paste AntiGem Key") {
            pasteFromClipboardInto(antigemKeyInput, "AntiGem Key")
            prefs.antigemKey = antigemKeyInput.text.toString()
            renderSnapshot(RunnerStateBus.latestSnapshot)
        })
        helperRow.addView(makeMiniLink("Copy: antigem --key") {
            copyToClipboard("antigem --key", "Copied 'antigem --key' — run in VS Code Web terminal")
        })
        helperScroll.addView(helperRow)

        liveOutputText = TextView(this).apply {
            text = "Live Console Output: waiting for cloud telemetry..."
            textSize = 10.5f
            typeface = Typeface.MONOSPACE
            setTextColor(Color.parseColor("#CBD5E1"))
            setPadding(dp(8), dp(8), dp(8), dp(8))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#0A0F17"))
                cornerRadius = dp(10).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { bottomMargin = dp(8) }
        }

        cmdCard.addView(cloudServiceStatusText)
        cmdCard.addView(webGrid1)
        cmdCard.addView(webGrid2)
        cmdCard.addView(helperScroll)
        cmdCard.addView(liveOutputText)

        cmdCard.addView(TextView(this).apply {
            text = "Remote Actions (GitHub CI & Cloud Disk/GUI)"
            textSize = 12f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor("#94A3B8"))
            setPadding(0, dp(2), 0, dp(4))
        })

        val ciRow = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        ciRow.addView(makeActionButton("Studio APK (CI)", "#1F3315", "#A3E635") {
            runAsyncAction("Triggering Studio APK build on GitHub Actions...") {
                GitHubRunnerClient.dispatchWorkflow(prefs, "android-build.yml", "grok/purple-neon-member-dashboard")
            }
        }.apply {
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply { marginEnd = dp(6) }
        })
        ciRow.addView(makeActionButton("User APK (CI)", "#172554", "#93C5FD") {
            runAsyncAction("Triggering User APK build on GitHub Actions...") {
                GitHubRunnerClient.dispatchWorkflow(
                    prefs,
                    "cloud-workstation-build.yml",
                    "grok/purple-neon-member-dashboard",
                    """{"flavor":"user","build_type":"apk-release","skip_tests":false}""",
                )
            }
        }.apply {
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply { marginEnd = dp(6) }
        })
        ciRow.addView(makeActionButton("AAB (Cloud)", "#2E1065", "#DDD6FE") {
            runAsyncAction("Triggering Release AAB build on GitHub Actions...") {
                GitHubRunnerClient.dispatchWorkflow(
                    prefs,
                    "cloud-workstation-build.yml",
                    "grok/purple-neon-member-dashboard",
                    """{"flavor":"studio","build_type":"aab-release","skip_tests":false}""",
                )
            }
        }.apply {
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        })

        val directRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(6), 0, dp(8))
        }
        directRow.addView(makeActionButton("Restart AntiGem ↻", "#3B183B", "#F5D0FE") {
            runAsyncAction("Restarting AntiGem Server (:1270)...") {
                GitHubRunnerClient.postMonitorAction(prefs, "/api/actions/restart-antigem")
            }
        }.apply {
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply { marginEnd = dp(5) }
        })
        directRow.addView(makeActionButton("Clean Disk", "#33220D", "#FDE68A") {
            runAsyncAction("Cleaning stale cloud disk caches...") {
                GitHubRunnerClient.postMonitorAction(prefs, "/api/actions/clean-disk")
            }
        }.apply {
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply { marginEnd = dp(5) }
        })
        directRow.addView(makeActionButton("Start Browser", "#1E293B", "#38BDF8") {
            runAsyncAction("Starting Cloud Chromium + noVNC...") {
                GitHubRunnerClient.postMonitorAction(prefs, "/api/actions/start-desktop")
            }
        }.apply {
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        })

        val agentScroll = HorizontalScrollView(this).apply { isHorizontalScrollBarEnabled = false }
        val agentRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(2), 0, dp(4))
        }
        for (ag in listOf("codex", "opencode", "claude", "agy", "shell")) {
            val active = selectedCloudAgent == ag
            agentRow.addView(TextView(this).apply {
                text = ag
                textSize = 10.5f
                setTypeface(Typeface.DEFAULT_BOLD)
                setTextColor(Color.parseColor(if (active) "#0B1106" else "#CBD5E1"))
                setPadding(dp(8), dp(4), dp(8), dp(4))
                background = GradientDrawable().apply {
                    setColor(Color.parseColor(if (active) "#A3E635" else "#1E293B"))
                    cornerRadius = dp(8).toFloat()
                }
                layoutParams = LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                ).apply { marginEnd = dp(6) }
                setOnClickListener {
                    selectedCloudAgent = ag
                    recreate()
                }
            })
        }
        agentRow.addView(TextView(this).apply {
            text = if (autoStopTaskEnabled) "Auto-Stop: ON" else "Auto-Stop: OFF"
            textSize = 10.5f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor(if (autoStopTaskEnabled) "#4ADE80" else "#FBBF24"))
            setPadding(dp(8), dp(4), dp(8), dp(4))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#0F172A"))
                cornerRadius = dp(8).toFloat()
            }
            setOnClickListener {
                autoStopTaskEnabled = !autoStopTaskEnabled
                recreate()
            }
        })

        cloudPromptInput = makeEdit("", "Send prompt/cmd to Cloud ($selectedCloudAgent via :8787)...", secret = false)
        val sendTaskBtn = makeActionButton("Send Command to Cloud ($selectedCloudAgent) ▶", "#065F46", "#ECFDF5") {
            val promptVal = cloudPromptInput.text.toString()
            runAsyncAction("Dispatching $selectedCloudAgent command to Cloud...") {
                val res = GitHubRunnerClient.sendCloudTask(prefs, selectedCloudAgent, promptVal, autoStopTaskEnabled)
                if (res.first) {
                    runOnUiThread { cloudPromptInput.setText("") }
                }
                res
            }
        }

        agentScroll.addView(agentRow)
        cmdCard.addView(ciRow)
        cmdCard.addView(directRow)
        cmdCard.addView(agentScroll)
        cmdCard.addView(cloudPromptInput)
        cmdCard.addView(sendTaskBtn)
        root.addView(cmdOuter)

        // Card 3: Config + 1-Tap Clipboard Paste helpers
        val (cfgOuter, cfgCard) = makeCollapsibleCard("cfg", "GitHub, Codespace & Branch Settings")

        val branchRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, 0, 0, dp(10))
        }
        val branches = listOf(
            "All" to "",
            "Studio" to "grok/purple-neon-member-dashboard",
            "User App" to "user-member-app",
        )
        for ((label, branchVal) in branches) {
            val active = prefs.branchFilter == branchVal
            branchRow.addView(TextView(this).apply {
                text = label
                textSize = 11.5f
                setTypeface(Typeface.DEFAULT_BOLD)
                setTextColor(Color.parseColor(if (active) "#0B1106" else "#E2E8F0"))
                setPadding(dp(10), dp(6), dp(10), dp(6))
                background = GradientDrawable().apply {
                    setColor(Color.parseColor(if (active) "#A3E635" else "#1E293B"))
                    cornerRadius = dp(10).toFloat()
                }
                layoutParams = LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                ).apply { marginEnd = dp(8) }
                setOnClickListener {
                    prefs.branchFilter = branchVal
                    recreate()
                }
            })
        }
        cfgCard.addView(branchRow)

        repoInput = makeEdit(prefs.repo, "owner/repo", secret = false)
        tokenInput = makeEdit(prefs.githubToken, "GitHub Token (repo + codespace scopes)", secret = true)
        csNameInput = makeEdit(prefs.codespaceName, "Codespace name", secret = false)
        funnelUrlInput = makeEdit(prefs.funnelUrl, "Tailscale Funnel HTTPS URL (https://...ts.net)", secret = false)
        monitorUrlInput = makeEdit(prefs.monitorUrl, "Workstation Monitor URL (optional http://100.x.x.x:8787)", secret = false)
        monitorTokenInput = makeEdit(prefs.monitorToken, "Workstation Monitor Token", secret = true)
        antigemKeyInput = makeEdit(prefs.antigemKey, "AntiGem Web Key or URL (?token=...)", secret = true)

        val pasteScroll = HorizontalScrollView(this).apply { isHorizontalScrollBarEnabled = false }
        val pasteRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(4), 0, dp(4))
        }
        pasteRow.addView(makeMiniLink("Paste GH Token") {
            pasteFromClipboardInto(tokenInput, "GitHub Token")
        })
        pasteRow.addView(makeMiniLink("Paste Monitor Token") {
            pasteFromClipboardInto(monitorTokenInput, "Monitor Token")
        })
        pasteRow.addView(makeMiniLink("Paste AntiGem Key") {
            pasteFromClipboardInto(antigemKeyInput, "AntiGem Key")
        })
        pasteScroll.addView(pasteRow)

        val saveBtn = makeActionButton("Save Config & Sync Now", "#1E293B", "#93C5FD") {
            prefs.repo = repoInput.text.toString()
            prefs.githubToken = tokenInput.text.toString()
            prefs.codespaceName = csNameInput.text.toString()
            prefs.funnelUrl = funnelUrlInput.text.toString()
            prefs.monitorUrl = monitorUrlInput.text.toString()
            prefs.monitorToken = monitorTokenInput.text.toString()
            prefs.antigemKey = antigemKeyInput.text.toString()
            antigemKeyInput.setText(prefs.antigemKey)
            refreshSnapshotOnce()
            if (RunnerStateBus.serviceRunning) {
                startService(Intent(this, RunnerOverlayService::class.java).setAction(RunnerOverlayService.ACTION_REFRESH))
            }
        }
        cfgCard.addView(repoInput)
        cfgCard.addView(tokenInput)
        cfgCard.addView(csNameInput)
        cfgCard.addView(funnelUrlInput)
        cfgCard.addView(monitorUrlInput)
        cfgCard.addView(monitorTokenInput)
        cfgCard.addView(antigemKeyInput)
        cfgCard.addView(pasteScroll)
        cfgCard.addView(saveBtn)
        root.addView(cfgOuter)

        // Card 4: Live Work + GitHub Actions Runs + Quota Billing link
        val (runsOuter, runsCard) = makeCollapsibleCard("runs", "GitHub Actions Runner & Live Steps")
        liveSummaryText = TextView(this).apply {
            text = "Fetching live Cloud & GitHub Runner status..."
            textSize = sp(13f)
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor(th.textHex))
            setPadding(0, 0, 0, dp(8))
        }
        runnerProgressLabel = TextView(this).apply {
            text = "Runner Step Progress: —"
            textSize = 11.5f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor("#A3E635"))
        }
        runnerProgressBar = makeProgressBar("#A3E635")
        runnerStepsBox = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(0, dp(2), 0, dp(6))
        }
        runsContainer = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        val linksScroll = HorizontalScrollView(this).apply { isHorizontalScrollBarEnabled = false }
        val linksRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(8), 0, 0)
        }
        linksRow.addView(makeMiniLink("Billing Quota") { openUrl(prefs.billingUrl()) })
        linksRow.addView(makeMiniLink("Codespaces") { openUrl("https://github.com/codespaces") })
        linksRow.addView(makeMiniLink("Studio APK") { openUrl(prefs.releaseApkUrl("grok/purple-neon-member-dashboard")) })
        linksRow.addView(makeMiniLink("User APK") { openUrl(prefs.releaseApkUrl("user-member-app")) })
        linksScroll.addView(linksRow)

        runsCard.addView(liveSummaryText)
        runsCard.addView(runnerProgressLabel)
        runsCard.addView(runnerProgressBar)
        runsCard.addView(runnerStepsBox)
        runsCard.addView(runsContainer)
        runsCard.addView(linksScroll)
        root.addView(runsOuter)

        frame.addView(root)
        scroll.addView(frame)
        hudScrollView = scroll

        val masterRoot = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.parseColor("#0D1117"))
        }
        val workspaceStack = FrameLayout(this).apply {
            layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f)
        }
        workspaceStack.addView(scroll, FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.MATCH_PARENT,
        ))
        workspaceHost = CloudWorkspaceHost(
            activity = this,
            prefs = prefs,
            onLaunchFileChooser = { cb, chooserIntent ->
                fileUploadCallback?.onReceiveValue(null)
                fileUploadCallback = cb
                try {
                    startActivityForResult(chooserIntent, FILE_CHOOSER_REQ)
                } catch (_: Throwable) {
                    fileUploadCallback = null
                    cb.onReceiveValue(null)
                    Toast.makeText(this, "Cannot open file/image picker", Toast.LENGTH_SHORT).show()
                }
            },
            onRequestAudioPerm = {
                if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
                    requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), 203)
                }
            },
            onBridgeAction = { action, arg ->
                when (action) {
                    "open_tab" -> selectWorkspaceTab(arg.ifBlank { TAB_HUD })
                    "toggle_hud" -> toggleOverlayService()
                    "set_theme" -> {
                        if (arg.isNotBlank()) prefs.themeId = arg
                        recreate()
                    }
                }
            },
        )
        workspaceHost.attachPanes(workspaceStack)
        workspaceHost.startRemoteBridge()

        fullTogglePill = TextView(this).apply {
            text = "⚡"
            textSize = 11f
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#A3E635"))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#990B0F17"))
                setStroke(dp(1), Color.parseColor("#55A3E635"))
                cornerRadius = dp(12).toFloat()
            }
            visibility = View.GONE
            layoutParams = FrameLayout.LayoutParams(dp(24), dp(46), Gravity.CENTER_VERTICAL or Gravity.END).apply {
                marginEnd = dp(2)
            }
            setOnClickListener {
                webChromeExpanded = !webChromeExpanded
                navBarView.visibility = if (webChromeExpanded) View.VISIBLE else View.GONE
                workspaceHost.setChromeVisible(webChromeExpanded)
            }
        }
        workspaceStack.addView(fullTogglePill)

        navBarView = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setBackgroundColor(Color.parseColor(th.cardHex))
            setPadding(dp(6), dp(6), dp(6), dp(8))
        }
        navTabViews.clear()
        val tabDefs = listOf(
            TAB_ANTIGEM to "🤖 AntiGem",
            TAB_BROWSER to "🌐 Browser",
            TAB_MONITOR to "📊 Monitor",
            TAB_HUD to "⚡ Studio",
        )
        for ((tabKey, tabTitle) in tabDefs) {
            val tv = TextView(this).apply {
                text = tabTitle
                textSize = 11.5f
                gravity = Gravity.CENTER
                setTypeface(Typeface.DEFAULT_BOLD)
                setPadding(dp(4), dp(8), dp(4), dp(8))
                layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
                    marginEnd = dp(4)
                }
                setOnClickListener { selectWorkspaceTab(tabKey) }
            }
            navTabViews[tabKey] = tv
            navBarView.addView(tv)
        }

        masterRoot.addView(workspaceStack)
        masterRoot.addView(navBarView)
        setContentView(masterRoot)
        selectWorkspaceTab(TAB_HUD)
    }

    private fun selectWorkspaceTab(tab: String, forceReload: Boolean = false) {
        activeTab = tab
        val isHud = tab == TAB_HUD
        webChromeExpanded = false
        if (::hudScrollView.isInitialized) {
            hudScrollView.visibility = if (isHud) View.VISIBLE else View.GONE
        }
        if (::navBarView.isInitialized) {
            navBarView.visibility = if (isHud) View.VISIBLE else View.GONE
        }
        if (::fullTogglePill.isInitialized) {
            fullTogglePill.visibility = if (isHud) View.GONE else View.VISIBLE
        }
        if (::workspaceHost.isInitialized) {
            workspaceHost.setChromeVisible(false)
            workspaceHost.showTab(tab, forceReload = forceReload)
        }
        val th = prefs.activeTheme()
        for ((k, tv) in navTabViews) {
            val sel = k == tab
            tv.setTextColor(Color.parseColor(if (sel) "#0B1106" else th.textHex))
            tv.background = GradientDrawable().apply {
                setColor(Color.parseColor(if (sel) th.accentHex else th.inputBgHex))
                cornerRadius = dp(10).toFloat()
            }
        }
    }

    private fun pasteFromClipboardInto(target: EditText, label: String) {
        val cm = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        val txt = cm.primaryClip?.getItemAt(0)?.coerceToText(this)?.toString()?.trim().orEmpty()
        if (txt.isEmpty()) {
            Toast.makeText(this, "Clipboard is empty", Toast.LENGTH_SHORT).show()
            return
        }
        target.setText(txt)
        Toast.makeText(this, "Pasted $label", Toast.LENGTH_SHORT).show()
    }

    private fun pasteAndConnectToken() {
        val cm = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        val txt = cm.primaryClip?.getItemAt(0)?.coerceToText(this)?.toString()?.trim().orEmpty()
        if (txt.length < 12) {
            Toast.makeText(this, "Clipboard empty — run: gh auth token | termux-clipboard-set", Toast.LENGTH_LONG).show()
            return
        }
        prefs.githubToken = txt
        tokenInput.setText(txt)
        quickConnectBox.visibility = android.view.View.GONE
        HudAlarmReceiver.scheduleNext(this)
        Toast.makeText(this, "GitHub Token connected! Syncing live telemetry...", Toast.LENGTH_SHORT).show()
        refreshSnapshotOnce()
        if (RunnerStateBus.serviceRunning) {
            startService(Intent(this, RunnerOverlayService::class.java).setAction(RunnerOverlayService.ACTION_REFRESH))
        }
    }

    private fun startGitHubDeviceLogin() {
        deviceCodeStatusText.text = "Requesting 1-time GitHub login code..."
        ioExecutor.execute {
            val res = GitHubRunnerClient.requestDeviceCode()
            val err = res["error"].orEmpty()
            val userCode = res["user_code"].orEmpty()
            val deviceCode = res["device_code"].orEmpty()
            val uri = res["verification_uri"] ?: "https://github.com/login/device"
            val interval = res["interval"]?.toIntOrNull()?.coerceAtLeast(5) ?: 5
            if (err.isNotBlank() || userCode.isBlank() || deviceCode.isBlank()) {
                runOnUiThread { deviceCodeStatusText.text = "Error: $err" }
                return@execute
            }
            runOnUiThread {
                val cm = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                cm.setPrimaryClip(android.content.ClipData.newPlainText("GitHub Code", userCode))
                deviceCodeStatusText.text = "CODE COPIED: $userCode\nPaste this code on GitHub page opening now..."
                openUrl(uri)
            }
            // Poll up to 3 minutes for user approval
            for (i in 0 until 32) {
                Thread.sleep(interval * 1000L)
                val tokRes = GitHubRunnerClient.pollDeviceToken(deviceCode)
                val tok = tokRes["access_token"].orEmpty()
                if (tok.isNotBlank()) {
                    prefs.githubToken = tok
                    runOnUiThread {
                        tokenInput.setText(tok)
                        quickConnectBox.visibility = android.view.View.GONE
                        HudAlarmReceiver.scheduleNext(this)
                        Toast.makeText(this, "GitHub Connected ✓ Syncing Codespace!", Toast.LENGTH_LONG).show()
                        refreshSnapshotOnce()
                        if (RunnerStateBus.serviceRunning) {
                            startService(Intent(this, RunnerOverlayService::class.java).setAction(RunnerOverlayService.ACTION_REFRESH))
                        }
                    }
                    return@execute
                }
                val perr = tokRes["error"].orEmpty()
                if (perr.isNotBlank() && perr != "authorization_pending" && perr != "slow_down") {
                    runOnUiThread { deviceCodeStatusText.text = "Login cancelled/expired ($perr)" }
                    return@execute
                }
            }
        }
    }

    private fun makeEdit(value: String, hintText: String, secret: Boolean): EditText {
        val th = prefs.activeTheme()
        return EditText(this).apply {
            setText(value)
            hint = hintText
            textSize = sp(12f)
            if (secret) {
                inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD
            }
            setTextColor(Color.parseColor(th.textHex))
            setHintTextColor(Color.parseColor(th.subTextHex))
        }
    }

    private fun controlCodespace(action: String) {
        if (action == "stop") {
            prefs.verifyStopUntilMs = System.currentTimeMillis() + 90_000L
        }
        Toast.makeText(this, "Sending Codespace $action request...", Toast.LENGTH_SHORT).show()
        ioExecutor.execute {
            val (ok, msg) = GitHubRunnerClient.controlCodespace(prefs, action)
            runOnUiThread {
                Toast.makeText(this, msg, Toast.LENGTH_LONG).show()
                if (ok) {
                    if (RunnerStateBus.serviceRunning) {
                        startService(Intent(this, RunnerOverlayService::class.java).setAction(RunnerOverlayService.ACTION_REFRESH))
                    } else {
                        refreshSnapshotOnce()
                    }
                }
            }
        }
    }

    private fun runAsyncAction(toastStart: String, work: () -> Pair<Boolean, String>) {
        Toast.makeText(this, toastStart, Toast.LENGTH_SHORT).show()
        ioExecutor.execute {
            val (ok, msg) = work()
            runOnUiThread {
                Toast.makeText(this, msg, Toast.LENGTH_LONG).show()
                if (ok) refreshSnapshotOnce()
            }
        }
    }

    private fun makeCard(): LinearLayout {
        val th = prefs.activeTheme()
        return LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(14), dp(14), dp(14), dp(14))
            background = GradientDrawable().apply {
                setColor(Color.parseColor(th.cardHex))
                cornerRadius = dp(16).toFloat()
                setStroke(dp(1), Color.parseColor(th.borderHex))
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { bottomMargin = dp(12) }
        }
    }

    private fun makeActionButton(label: String, bgHex: String, fgHex: String, onClick: () -> Unit): Button {
        return Button(this).apply {
            text = label
            isAllCaps = false
            textSize = sp(13f)
            minimumHeight = dp(44)
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor(fgHex))
            background = GradientDrawable().apply {
                setColor(Color.parseColor(bgHex))
                cornerRadius = dp(12).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(8) }
            setOnClickListener { onClick() }
        }
    }

    private fun makeMiniLink(label: String, onClick: () -> Unit): TextView {
        val th = prefs.activeTheme()
        return TextView(this).apply {
            text = label
            textSize = sp(11f)
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor(th.textHex))
            setPadding(dp(10), dp(7), dp(10), dp(7))
            background = GradientDrawable().apply {
                setColor(Color.parseColor(th.inputBgHex))
                cornerRadius = dp(10).toFloat()
                setStroke(dp(1), Color.parseColor(th.borderHex))
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { marginEnd = dp(6) }
            setOnClickListener { onClick() }
        }
    }

    private fun requestNotificationPermIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 202)
            }
        }
    }

    private fun updatePermissionAndButtonState() {
        val canDraw = Settings.canDrawOverlays(this)
        permBadge.text = if (canDraw) "Overlay Permission: Granted ✓" else "Overlay Permission: Needed (tap step 1)"
        permBadge.setTextColor(Color.parseColor(if (canDraw) "#4ADE80" else "#FBBF24"))
        toggleHudBtn.text = if (RunnerStateBus.serviceRunning) "Stop Floating HUD" else "2. Start Floating HUD & Drawer Bar"
        quickConnectBox.visibility = if (prefs.githubToken.isBlank()) android.view.View.VISIBLE else android.view.View.GONE
    }

    private fun toggleOverlayService() {
        if (!Settings.canDrawOverlays(this)) {
            startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName")))
            return
        }
        requestNotificationPermIfNeeded()
        val intent = Intent(this, RunnerOverlayService::class.java)
        if (RunnerStateBus.serviceRunning) {
            intent.action = RunnerOverlayService.ACTION_STOP
            startService(intent)
        } else {
            startForegroundService(intent)
        }
        toggleHudBtn.postDelayed({ updatePermissionAndButtonState() }, 250)
    }

    private fun refreshSnapshotOnce() {
        ioExecutor.execute {
            try {
                val snap = GitHubRunnerClient.fetchLatest(prefs)
                ServerLifecycleTracker.evaluateAndNotify(this, prefs, snap)
                RunnerStateBus.publish(snap)
            } catch (t: Throwable) {
                runOnUiThread { liveSummaryText.text = "Sync error: ${t.localizedMessage}" }
            }
        }
    }

    private fun refreshLiveTickOnce() {
        if (!liveBusy.compareAndSet(false, true)) return
        liveExecutor.execute {
            try {
                val live = GitHubRunnerClient.fetchLiveSyncTick(prefs)
                if (live != null) {
                    ServerLifecycleTracker.evaluateAndNotify(this, prefs, live)
                    RunnerStateBus.publish(live)
                }
            } catch (_: Throwable) {
            } finally {
                liveBusy.set(false)
            }
        }
    }

    private fun renderLiveTimerOnly() {
        val snap = RunnerStateBus.latestSnapshot ?: return
        val cs = snap.codespace ?: return
        val now = System.currentTimeMillis()
        if (cs.isActive && prefs.csActiveSinceMs > 0L) {
            val activeMs = (now - prefs.csActiveSinceMs).coerceAtLeast(0L)
            val mins = activeMs / 60_000L
            csTimerText.text = "Running Live Since: ${GitHubRunnerClient.formatDuration(activeMs)} (reminder @ ${prefs.runtimeWarnMinutes}m)"
            val rtPct = ((mins * 100L) / 120L).toInt().coerceIn(4, 100)
            val rtCol = if (mins >= prefs.runtimeWarnMinutes * 2L) "#EF4444" else if (mins >= prefs.runtimeWarnMinutes) "#F59E0B" else "#A3E635"
            setProgressBarState(csRuntimeBar, rtPct, rtCol)
        } else {
            csTimerText.text = when {
                cs.state.equals("ShuttingDown", ignoreCase = true) ->
                    "Stopping: Re-verifying Shutdown every 3s..."
                cs.state.equals("Shutdown", ignoreCase = true) && prefs.csStoppedSinceMs > 0L ->
                    "Stopped & Re-Verified Shutdown ✓ (${GitHubRunnerClient.formatDuration(now - prefs.csStoppedSinceMs)} ago)"
                cs.isTransitioning ->
                    "Transitioning (${cs.state})..."
                else -> "State: ${cs.state}"
            }
            setProgressBarState(csRuntimeBar, 0, "#475569")
        }
    }

    private fun renderSnapshot(snap: RunnerSnapshot?) {
        updatePermissionAndButtonState()
        if (snap == null) return

        val cs = snap.codespace
        if (cs != null) {
            val csColor = when {
                cs.isActive -> "#4ADE80"
                cs.isTransitioning -> "#FACC15"
                cs.state.equals("Shutdown", ignoreCase = true) -> "#94A3B8"
                else -> "#FCA5A5"
            }
            csStateText.setTextColor(Color.parseColor(csColor))
            csStateText.text = "Codespace (${cs.name}): ${cs.state} · ${cs.machineDisplay}" +
                (if (cs.errorText != null) "\n⚠ ${cs.errorText}" else "")
            renderLiveTimerOnly()
        }

        val ws = snap.workstation
        val keyStatus = if (prefs.antigemKey.isNotBlank()) "Key Saved ✓" else "Key Needed (run antigem --key)"
        val guiStatus = if (ws?.desktopRunning == true || ws?.chromiumRunning == true) "Browser :10000 ON ✓" else "Browser OFF"
        val agStatus = if (ws?.antigemWebUp == true) "AntiGem :443 ON ✓" else "AntiGem OFF"
        val monStatus = if (ws?.reachable == true) "Monitor :8443 LIVE ✓" else "Monitor OFFLINE"
        val csActiveTag = if (cs?.isActive == true) "Codespace ON ✓" else "Codespace ${cs?.state ?: "—"}"
        cloudServiceStatusText.text = "$csActiveTag · $agStatus · $guiStatus"
        serverPulseRowText.text = "$csActiveTag | $monStatus | $agStatus | $guiStatus"
        serverPulseRowText.setTextColor(
            Color.parseColor(
                if (cs?.isActive == true && ws?.antigemWebUp == true) "#86EFAC"
                else if (cs?.isActive == true) "#FDE047"
                else "#94A3B8"
            )
        )
        val tl = prefs.eventTimelineRaw
        alertTimelineText.text = if (tl.isBlank()) {
            "SERVER ON/OFF TIMELINE:\nNo transitions logged yet — watchdog checks every ${prefs.bgWatchdogIntervalSec}s."
        } else {
            "SERVER ON/OFF TIMELINE (Latest):\n$tl"
        }

        if (ws != null) {
            if (prefs.antigemKey.isBlank() && ws.antigemLaunchUrl.contains("token=")) {
                prefs.antigemKey = ws.antigemLaunchUrl
                if (::antigemKeyInput.isInitialized) antigemKeyInput.setText(prefs.antigemKey)
            }
            csMetricsText.text = String.format(
                Locale.US,
                "[%s] CPU: %d%% · Idle: %dm/%dm · %s",
                ws.sourceLabel, ws.cpuPct,
                ws.idleSeconds / 60, ws.autoStopThresholdSeconds / 60,
                if (prefs.directMonitorHost() != null) "Tailscale Direct Ready ✓" else "Codespaces Web Proxy",
            )
            val mPct = if (ws.quotaLimitCoreHours > 0) ((ws.monthCoreHoursEst / ws.quotaLimitCoreHours) * 100.0).toInt().coerceIn(0, 100) else ws.quotaUsedPct.toInt().coerceIn(0, 100)
            monthQuotaLabel.text = String.format(
                Locale.US,
                "Monthly Quota (%s): Used %.2f / %.0f core-hrs (%d%%) · Pending %.2f ch (~%.1fh left)",
                ws.monthLabel.ifBlank { "Month" }, ws.monthCoreHoursEst, ws.quotaLimitCoreHours,
                mPct, ws.remainingCoreHours, ws.remainingWallHours2Core,
            )
            setProgressBarState(monthQuotaBar, mPct, if (mPct > 85) "#EF4444" else if (mPct > 65) "#F59E0B" else "#A3E635")

            val todayPct = ((ws.todayMinutes / 120.0) * 100.0).toInt().coerceIn(0, 100)
            todayQuotaLabel.text = String.format(
                Locale.US,
                "Today (%s): %.1f / 120 min (%.3f ch, %d runs)",
                ws.todayDate.ifBlank { "IST" }, ws.todayMinutes, ws.todayCoreHours, ws.todaySessionsCount,
            )
            setProgressBarState(todayQuotaBar, todayPct, if (todayPct > 90) "#F59E0B" else "#38BDF8")

            val p24 = ((ws.last24hMinutes / 120.0) * 100.0).toInt().coerceIn(0, 100)
            day24hLabel.text = String.format(Locale.US, "Last 24h: %.1f / 120 min (%d%%)", ws.last24hMinutes, p24)
            setProgressBarState(day24hBar, p24, if (p24 > 90) "#F59E0B" else "#06B6D4")

            val p48 = ((ws.last48hMinutes / 240.0) * 100.0).toInt().coerceIn(0, 100)
            day48hLabel.text = String.format(Locale.US, "Last 48h (2 Days): %.1f / 240 min · 2-Day IST: %.1f min", ws.last48hMinutes, ws.twoDayMinutes)
            setProgressBarState(day48hBar, p48, if (p48 > 90) "#F59E0B" else "#818CF8")

            val runwayPct = ((ws.remainingDaysAt2h / 30.0) * 100.0).toInt().coerceIn(0, 100)
            remDaysLabel.text = String.format(Locale.US, "Runway @ 2h/day: ~%.1f days left (~%.1fh total)", ws.remainingDaysAt2h, ws.remainingWallHours2Core)
            setProgressBarState(remDaysBar, runwayPct, if (ws.remainingDaysAt2h < 5.0) "#EF4444" else "#22C55E")

            val ramPct = if (ws.ramTotalGb > 0) ((ws.ramUsedGb / ws.ramTotalGb) * 100.0).toInt().coerceIn(0, 100) else 0
            ramLabel.text = String.format(Locale.US, "RAM: %.2f / %.2f GB (%d%%)", ws.ramUsedGb, ws.ramTotalGb, ramPct)
            setProgressBarState(ramBar, ramPct, if (ramPct > 85) "#EF4444" else "#A78BFA")

            val diskPct = if (ws.diskTotalGb > 0) ((ws.diskUsedGb / ws.diskTotalGb) * 100.0).toInt().coerceIn(0, 100) else 0
            diskLabel.text = String.format(
                Locale.US,
                "Cloud Disk: Used %.2f / %.2f GB (%d%%) · Free %.2f GB",
                ws.diskUsedGb, ws.diskTotalGb, diskPct, ws.diskFreeGb,
            )
            setProgressBarState(diskBar, diskPct, if (diskPct > 85) "#EF4444" else "#FBBF24")

            val agUpDur = if (ws.antigemWebUp && ws.antigemStartedEpochMs > 0L) {
                GitHubRunnerClient.formatDuration(System.currentTimeMillis() - ws.antigemStartedEpochMs)
            } else {
                "—"
            }
            val agAgents = if (ws.activeAgents.isEmpty()) "Idle (Ready)" else ws.activeAgents.joinToString(", ")
            antigemStatusLabel.text = "AntiGem: ${if (ws.antigemWebUp) "LIVE ($agUpDur)" else "OFF"} · Agent: $agAgents"
            setProgressBarState(
                antigemBar,
                if (ws.activeAgents.isNotEmpty()) 100 else if (ws.antigemWebUp) 45 else 0,
                if (ws.activeAgents.isNotEmpty()) "#22C55E" else "#A855F7",
            )
            val cpuTopNote = if (ws.cpuTop.isNotBlank()) " · Top: ${ws.cpuTop}" else ""
            cpuLabel.text = "Cloud CPU (Real): ${ws.cpuPct}%$cpuTopNote"
            setProgressBarState(cpuBar, ws.cpuPct, if (ws.cpuPct > 85) "#EF4444" else if (ws.cpuPct > 60) "#F59E0B" else "#38BDF8")

            processBarsContainer.removeAllViews()
            if (ws.processBars.isNotEmpty()) {
                val thCur = prefs.activeTheme()
                for (pb in ws.processBars.take(4)) {
                    processBarsContainer.addView(TextView(this).apply {
                        text = String.format(Locale.US, "  • %s (pid %d): %.1f%% CPU · %.0f MB", pb.name, pb.pid, pb.cpuPct, pb.memMb)
                        textSize = sp(10.5f)
                        setTextColor(Color.parseColor(thCur.subTextHex))
                    })
                    val pBar = makeProgressBar(if (pb.cpuPct > 50) "#EF4444" else "#38BDF8")
                    setProgressBarState(pBar, pb.cpuPct.toInt().coerceIn(2, 100), if (pb.cpuPct > 50) "#EF4444" else "#38BDF8")
                    processBarsContainer.addView(pBar)
                }
            }
            serviceLogsText.text = if (ws.serviceLogs.isEmpty()) {
                "SERVICE DEBUG LOGS: awaiting Monitor token or next live tick..."
            } else {
                "LIVE SERVICE DEBUG LOGS:\n" + ws.serviceLogs.takeLast(8).joinToString("\n")
            }

            dailyBreakdownText.text = if (ws.dailyBreakdown.isEmpty()) {
                "Per-Day Breakdown: no sessions logged yet."
            } else {
                "PER-DAY USAGE BREAKDOWN (IST):\n" + ws.dailyBreakdown.joinToString("\n") { d ->
                    String.format(Locale.US, "• %s : %.1f min (%.3f core-hrs · %d runs)", d.date, d.minutes, d.coreHours, d.sessions)
                }
            }

            val miss = if (ws.missingTools.isEmpty()) "None" else ws.missingTools.joinToString(", ")
            toolsInventoryText.text =
                "Installed Tools: ${ws.toolsInstalled}/${ws.toolsTotal} · MCP: ${ws.mcpReady}/${ws.mcpTotal} · Skills: ${ws.skillsCount}\n" +
                "Ready: ${ws.readyTools.joinToString(", ")}\nMissing: $miss"
            liveOutputText.text = if (ws.liveOutputLogs.isEmpty()) {
                "Live Console Output: idle (no active task output tail yet)"
            } else {
                "LIVE CONSOLE OUTPUT (${ws.sourceLabel}):\n" + ws.liveOutputLogs.takeLast(10).joinToString("\n")
            }

            val sessLines = if (ws.recentSessions.isEmpty()) {
                "No past sessions logged yet."
            } else {
                ws.recentSessions.take(4).joinToString("\n") { s ->
                    "• ${s.startedIso.take(16).replace('T', ' ')} | ${GitHubRunnerClient.formatDuration(s.durationSec * 1000L)} (${s.coreHours} ch) · ${s.endReason}"
                }
            }
            val errLines = if (ws.errorLogs.isEmpty()) "None ✓" else ws.errorLogs.takeLast(3).joinToString("\n")
            ledgerAndErrorsText.text = String.format(
                Locale.US,
                "RECENT SESSIONS (%s · %d runs):\n%s\nRECENT BUG / ERROR LOGS:\n%s",
                ws.monthLabel.ifBlank { "Month" }, ws.monthSessionsCount, sessLines, errLines,
            )
        } else {
            csMetricsText.text = "RAM & Disk: Enter GitHub Token (auto Private Gist) or Tailscale URL"
            monthQuotaLabel.text = "Monthly Free Quota (120 core-hrs): awaiting sync"
            todayQuotaLabel.text = "Today Usage (IST): awaiting sync"
            dailyBreakdownText.text = "Per-Day Usage Breakdown: waiting for first Codespace sync..."
            toolsInventoryText.text = "Tools & Dependencies count appears automatically on next Codespace run."
            liveOutputText.text = "Live Console Output: waiting for first Codespace sync..."
            ledgerAndErrorsText.text = "Quota Ledger & Bug Logs: waiting for first Codespace telemetry sync."
        }

        val latest = snap.latestRun
        liveSummaryText.text = if (latest == null) {
            snap.errorText ?: "No workflow runs found"
        } else {
            val active = snap.activeStep?.name ?: latest.conclusion.ifBlank { latest.status }
            val runDur = if (latest.startedMs > 0L) {
                val endMs = if (latest.status == "completed" && latest.completedMs > latest.startedMs) latest.completedMs else System.currentTimeMillis()
                " · ${GitHubRunnerClient.formatDuration(endMs - latest.startedMs)}"
            } else ""
            "GitHub Runner: #${latest.runNumber} (${latest.branch})$runDur — $active"
        }
        val totalSteps = snap.steps.size
        val doneSteps = snap.completedStepsCount
        val stepPct = if (totalSteps > 0) ((doneSteps * 100) / totalSteps).coerceIn(0, 100) else 0
        runnerProgressLabel.text = if (totalSteps > 0) {
            "Runner Steps: $doneSteps / $totalSteps ($stepPct%)"
        } else {
            "Runner Steps: ${latest?.status ?: "idle"}"
        }
        setProgressBarState(
            runnerProgressBar,
            stepPct,
            when {
                latest?.conclusion == "failure" -> "#EF4444"
                latest?.status == "completed" -> "#22C55E"
                else -> "#A3E635"
            },
        )
        runnerStepsBox.removeAllViews()
        for (st in snap.steps.take(12)) {
            val sIcon = when {
                st.status == "in_progress" -> "⟳"
                st.conclusion == "success" -> "✓"
                st.conclusion == "failure" -> "✕"
                st.status == "completed" -> "•"
                else -> "○"
            }
            val sCol = when {
                st.status == "in_progress" -> "#38BDF8"
                st.conclusion == "success" -> "#4ADE80"
                st.conclusion == "failure" -> "#F87171"
                else -> "#94A3B8"
            }
            val sDur = if (st.startedMs > 0L) {
                val end = if (st.completedMs > st.startedMs) st.completedMs else System.currentTimeMillis()
                " (${GitHubRunnerClient.formatDuration(end - st.startedMs)})"
            } else ""
            runnerStepsBox.addView(TextView(this).apply {
                text = "  $sIcon ${st.number}. ${st.name}$sDur"
                textSize = 11f
                setTextColor(Color.parseColor(sCol))
                setPadding(0, dp(1), 0, dp(1))
            })
        }

        runsContainer.removeAllViews()
        if (ws != null && ws.recentTasks.isNotEmpty()) {
            for (t in ws.recentTasks.take(3)) {
                val col = when (t.status) {
                    "COMPLETED" -> "#4ADE80"
                    "FAILED" -> "#F87171"
                    else -> "#38BDF8"
                }
                runsContainer.addView(TextView(this).apply {
                    text = "[Cloud ${t.status}] ${t.agent}: ${t.prompt.take(55)}"
                    textSize = 11.5f
                    setTextColor(Color.parseColor(col))
                    setPadding(0, dp(3), 0, dp(3))
                })
            }
        }
        for (run in snap.recentRuns.take(4)) {
            val icon = when {
                run.status != "completed" -> "●"
                run.conclusion == "success" -> "✓"
                else -> "✗"
            }
            val color = when {
                run.status != "completed" -> "#A3E635"
                run.conclusion == "success" -> "#4ADE80"
                else -> "#F87171"
            }
            runsContainer.addView(TextView(this).apply {
                text = "$icon #${run.runNumber} [${run.branch}] · ${run.shaShort} · ${run.title}"
                textSize = 11.5f
                setTextColor(Color.parseColor(color))
                setPadding(0, dp(4), 0, dp(4))
                gravity = Gravity.CENTER_VERTICAL
                setOnClickListener { openUrl(run.htmlUrl) }
            })
        }
    }

    private fun makeProgressBar(colorHex: String): ProgressBar {
        return ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal).apply {
            max = 100
            progress = 0
            progressTintList = ColorStateList.valueOf(Color.parseColor(colorHex))
            progressBackgroundTintList = ColorStateList.valueOf(Color.parseColor("#1E293B"))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(8),
            ).apply { topMargin = dp(2); bottomMargin = dp(6) }
        }
    }

    private fun setProgressBarState(bar: ProgressBar, pct: Int, colorHex: String) {
        bar.progress = pct.coerceIn(0, 100)
        bar.progressTintList = ColorStateList.valueOf(Color.parseColor(colorHex))
    }

    private fun copyToClipboard(value: String, toastMsg: String) {
        val cm = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        cm.setPrimaryClip(ClipData.newPlainText("badgym", value))
        Toast.makeText(this, toastMsg, Toast.LENGTH_LONG).show()
    }

    private fun openGuardedCloudUrl(url: String, label: String): Boolean {
        val cs = RunnerStateBus.latestSnapshot?.codespace
        if (cs != null && !cs.isActive) {
            Toast.makeText(
                this,
                "$label बंद है (Codespace ${cs.state}) — पहले 'Start Codespace ▶' दबाएं (~20s).",
                Toast.LENGTH_LONG,
            ).show()
            return false
        }
        openUrl(url)
        return true
    }

    private fun openSmartAntiGem() {
        val cs = RunnerStateBus.latestSnapshot?.codespace
        if (cs != null && !cs.isActive) {
            Toast.makeText(this, "Codespace ${cs.state} — पहले Start Codespace ▶ दबाएं.", Toast.LENGTH_LONG).show()
            return
        }
        selectWorkspaceTab(TAB_ANTIGEM)
    }

    private fun openSmartUbuntuDesktop() {
        val cs = RunnerStateBus.latestSnapshot?.codespace
        if (cs != null && !cs.isActive) {
            Toast.makeText(this, "Codespace ${cs.state} — पहले Start Codespace ▶ दबाएं.", Toast.LENGTH_LONG).show()
            return
        }
        val ws = RunnerStateBus.latestSnapshot?.workstation
        if (ws != null && (ws.desktopRunning || ws.chromiumRunning)) {
            selectWorkspaceTab(TAB_BROWSER)
            return
        }
        if (prefs.monitorUrl.isNotBlank()) {
            Toast.makeText(this, "Starting Cloud Browser (:10000)...", Toast.LENGTH_SHORT).show()
            ioExecutor.execute {
                GitHubRunnerClient.postMonitorAction(prefs, "/api/actions/start-desktop")
                Thread.sleep(4_500L)
                runOnUiThread {
                    selectWorkspaceTab(TAB_BROWSER, forceReload = true)
                    refreshSnapshotOnce()
                }
            }
        } else {
            selectWorkspaceTab(TAB_BROWSER)
        }
    }

    private fun openUrl(url: String) {
        if (::workspaceHost.isInitialized && (url.startsWith("http://") || url.startsWith("https://"))) {
            val targetTab = if (url.contains(":443") || url.contains("tail91cd24.ts.net/?token")) TAB_ANTIGEM else TAB_BROWSER
            activeTab = targetTab
            if (::hudScrollView.isInitialized) {
                hudScrollView.visibility = View.GONE
            }
            webChromeExpanded = false
            if (::navBarView.isInitialized) {
                navBarView.visibility = View.GONE
            }
            if (::fullTogglePill.isInitialized) {
                fullTogglePill.visibility = View.VISIBLE
            }
            workspaceHost.setChromeVisible(false)
            workspaceHost.openUrlInTab(targetTab, url)
            for ((k, tv) in navTabViews) {
                val sel = k == targetTab
                tv.setTextColor(Color.parseColor(if (sel) "#0B1106" else "#CBD5E1"))
                tv.background = GradientDrawable().apply {
                    setColor(Color.parseColor(if (sel) "#A3E635" else "#161B22"))
                    cornerRadius = dp(10).toFloat()
                }
            }
            return
        }
        try {
            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
        } catch (_: Throwable) {
        }
    }

    companion object {
        const val EXTRA_OPEN_TAB = "open_tab"
        const val TAB_HUD = "hud"
        const val TAB_ANTIGEM = "antigem"
        const val TAB_BROWSER = "browser"
        const val TAB_MONITOR = "monitor"
        private const val FILE_CHOOSER_REQ = 4401
    }
}
