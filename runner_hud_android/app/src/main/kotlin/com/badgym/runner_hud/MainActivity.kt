package com.badgym.runner_hud

import android.Manifest
import android.app.Activity
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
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
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.SeekBar
import android.widget.TextView
import android.widget.Toast
import java.util.Locale
import java.util.concurrent.Executors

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
    private lateinit var csTimerText: TextView
    private lateinit var csMetricsText: TextView
    private lateinit var toolsInventoryText: TextView
    private lateinit var ledgerAndErrorsText: TextView
    private lateinit var liveSummaryText: TextView
    private lateinit var runsContainer: LinearLayout
    private lateinit var repoInput: EditText
    private lateinit var tokenInput: EditText
    private lateinit var csNameInput: EditText
    private lateinit var monitorUrlInput: EditText
    private lateinit var monitorTokenInput: EditText

    private val ioExecutor = Executors.newSingleThreadExecutor()
    private val uiHandler = Handler(Looper.getMainLooper())
    private val busListener: (RunnerSnapshot?) -> Unit = { snap ->
        runOnUiThread { renderSnapshot(snap) }
    }
    private var pollCounter = 0
    private val timerTicker = object : Runnable {
        override fun run() {
            renderLiveTimerOnly()
            pollCounter++
            // Auto-refresh live Codespace/RAM/Space every 6s while dashboard is open
            if (pollCounter % 6 == 0 && !RunnerStateBus.serviceRunning && prefs.githubToken.isNotBlank()) {
                refreshSnapshotOnce()
            }
            uiHandler.postDelayed(this, 1_000L)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        prefs = HudPrefs(this)
        buildUi()
        RunnerStateBus.addListener(busListener)
        refreshSnapshotOnce()
        uiHandler.post(timerTicker)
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
        ioExecutor.shutdownNow()
        super.onDestroy()
    }

    private fun dp(v: Int): Int =
        TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v.toFloat(), resources.displayMetrics).toInt()

    private fun buildUi() {
        val scroll = ScrollView(this).apply {
            setBackgroundColor(Color.parseColor("#0D1117"))
        }
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(20), dp(16), dp(24))
        }

        val title = TextView(this).apply {
            text = "BAD GYM Cloud & Runner HUD"
            textSize = 21f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.WHITE)
        }
        val subtitle = TextView(this).apply {
            text = "Overlay + Notification Drawer controls: Live Codespace Timer, RAM, Space & Tools"
            textSize = 12f
            setTextColor(Color.parseColor("#94A3B8"))
            setPadding(0, dp(4), 0, dp(14))
        }
        root.addView(title)
        root.addView(subtitle)

        // Card 1: Overlay permission + Start/Stop + Fade
        val ctrlCard = makeCard()
        permBadge = TextView(this).apply {
            textSize = 12.5f
            setTypeface(Typeface.DEFAULT_BOLD)
            setPadding(0, 0, 0, dp(8))
        }
        val permBtn = makeActionButton("1. Allow Display Over Other Apps + Alerts", "#1E293B", "#E2E8F0") {
            if (!Settings.canDrawOverlays(this)) {
                startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName")))
            }
            requestNotificationPermIfNeeded()
        }
        toggleHudBtn = makeActionButton("2. Start Floating HUD & Drawer Bar", "#A3E635", "#0B1106") {
            toggleOverlayService()
        }

        fadeLabel = TextView(this).apply {
            text = "Floating HUD Opacity / Fade: ${prefs.fadePercent}%"
            textSize = 12f
            setTextColor(Color.parseColor("#CBD5E1"))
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
        root.addView(ctrlCard)

        // Card 2: Codespace ON/OFF + Live Timer + Alert Threshold + RAM/Disk/Tools
        val csCard = makeCard()
        csCard.addView(TextView(this).apply {
            text = "Cloud Workstation (Live Timer + Memory + Tools)"
            textSize = 14f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.WHITE)
            setPadding(0, 0, 0, dp(6))
        })
        csStateText = TextView(this).apply {
            text = "Codespace: checking..."
            textSize = 13f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor("#38BDF8"))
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
            textSize = 12.5f
            typeface = Typeface.MONOSPACE
            setTextColor(Color.parseColor("#A3E635"))
            setPadding(0, dp(3), 0, dp(4))
        }
        csMetricsText = TextView(this).apply {
            text = "RAM: — | Disk Space: — | CPU: —"
            textSize = 12f
            setTextColor(Color.parseColor("#CBD5E1"))
            setPadding(0, dp(2), 0, dp(6))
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
        csCard.addView(quickConnectBox)
        csCard.addView(csTimerText)
        csCard.addView(csMetricsText)
        csCard.addView(toolsInventoryText)
        csCard.addView(ledgerAndErrorsText)
        csCard.addView(warnRow)
        csCard.addView(TextView(this).apply {
            text = if (prefs.bgAlertsEnabled) "🔔 Background 60s Start/Stop Alerts: ON (tap to toggle)" else "🔕 Background 60s Alerts: OFF (tap to enable)"
            textSize = 11f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor(if (prefs.bgAlertsEnabled) "#4ADE80" else "#FBBF24"))
            setPadding(0, dp(2), 0, dp(6))
            setOnClickListener {
                prefs.bgAlertsEnabled = !prefs.bgAlertsEnabled
                if (prefs.bgAlertsEnabled) HudAlarmReceiver.scheduleNext(this@MainActivity) else HudAlarmReceiver.cancel(this@MainActivity)
                recreate()
            }
        })
        csCard.addView(csBtnRow)
        root.addView(csCard)

        // Card 3: Config + 1-Tap Clipboard Paste helpers
        val cfgCard = makeCard()
        cfgCard.addView(TextView(this).apply {
            text = "Branch Filter, GitHub & Monitor Connection"
            textSize = 13.5f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.WHITE)
            setPadding(0, 0, 0, dp(8))
        })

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
        monitorUrlInput = makeEdit(prefs.monitorUrl, "Workstation Monitor URL (http://100.x.x.x:8787)", secret = false)
        monitorTokenInput = makeEdit(prefs.monitorToken, "Workstation Monitor Token", secret = true)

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

        val saveBtn = makeActionButton("Save Config & Sync Now", "#1E293B", "#93C5FD") {
            prefs.repo = repoInput.text.toString()
            prefs.githubToken = tokenInput.text.toString()
            prefs.codespaceName = csNameInput.text.toString()
            prefs.monitorUrl = monitorUrlInput.text.toString()
            prefs.monitorToken = monitorTokenInput.text.toString()
            refreshSnapshotOnce()
            if (RunnerStateBus.serviceRunning) {
                startService(Intent(this, RunnerOverlayService::class.java).setAction(RunnerOverlayService.ACTION_REFRESH))
            }
        }
        cfgCard.addView(repoInput)
        cfgCard.addView(tokenInput)
        cfgCard.addView(csNameInput)
        cfgCard.addView(monitorUrlInput)
        cfgCard.addView(monitorTokenInput)
        cfgCard.addView(pasteRow)
        cfgCard.addView(saveBtn)
        root.addView(cfgCard)

        // Card 4: Live Work + GitHub Actions Runs + Quota Billing link
        val runsCard = makeCard()
        liveSummaryText = TextView(this).apply {
            text = "Fetching live Cloud & GitHub Runner status..."
            textSize = 13f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor("#E2E8F0"))
            setPadding(0, 0, 0, dp(8))
        }
        runsContainer = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        val linksRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(8), 0, 0)
        }
        linksRow.addView(makeMiniLink("Billing Quota") { openUrl(prefs.billingUrl()) })
        linksRow.addView(makeMiniLink("Codespaces") { openUrl("https://github.com/codespaces") })
        linksRow.addView(makeMiniLink("Studio APK") { openUrl(prefs.releaseApkUrl("grok/purple-neon-member-dashboard")) })
        linksRow.addView(makeMiniLink("User APK") { openUrl(prefs.releaseApkUrl("user-member-app")) })

        runsCard.addView(liveSummaryText)
        runsCard.addView(runsContainer)
        runsCard.addView(linksRow)
        root.addView(runsCard)

        scroll.addView(root)
        setContentView(scroll)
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
        return EditText(this).apply {
            setText(value)
            hint = hintText
            textSize = 12f
            if (secret) {
                inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD
            }
            setTextColor(Color.WHITE)
            setHintTextColor(Color.parseColor("#64748B"))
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

    private fun makeCard(): LinearLayout {
        return LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(14), dp(14), dp(14), dp(14))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#161B22"))
                cornerRadius = dp(16).toFloat()
                setStroke(dp(1), Color.parseColor("#2A323D"))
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
            textSize = 13f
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
        return TextView(this).apply {
            text = label
            textSize = 11f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor("#93C5FD"))
            setPadding(dp(8), dp(6), dp(8), dp(6))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#1E293B"))
                cornerRadius = dp(10).toFloat()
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
                RunnerStateBus.publish(snap)
            } catch (t: Throwable) {
                runOnUiThread { liveSummaryText.text = "Sync error: ${t.localizedMessage}" }
            }
        }
    }

    private fun renderLiveTimerOnly() {
        val snap = RunnerStateBus.latestSnapshot ?: return
        val cs = snap.codespace ?: return
        val now = System.currentTimeMillis()
        csTimerText.text = when {
            cs.isActive && prefs.csActiveSinceMs > 0L ->
                "Running Live Since: ${GitHubRunnerClient.formatDuration(now - prefs.csActiveSinceMs)} (reminder @ ${prefs.runtimeWarnMinutes}m)"
            cs.state.equals("ShuttingDown", ignoreCase = true) ->
                "Stopping: Re-verifying Shutdown every 3s..."
            cs.state.equals("Shutdown", ignoreCase = true) && prefs.csStoppedSinceMs > 0L ->
                "Stopped & Re-Verified Shutdown ✓ (${GitHubRunnerClient.formatDuration(now - prefs.csStoppedSinceMs)} ago)"
            cs.isTransitioning ->
                "Transitioning (${cs.state})..."
            else -> "State: ${cs.state}"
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
        if (ws != null) {
            csMetricsText.text = String.format(
                Locale.US,
                "[%s] RAM: %.2f / %.2f GB · CPU: %d%%\nDisk Free: %.2f GB / %.2f GB (Used %.2f GB) · Idle: %dm/%dm",
                ws.sourceLabel, ws.ramUsedGb, ws.ramTotalGb, ws.cpuPct,
                ws.diskFreeGb, ws.diskTotalGb, ws.diskUsedGb,
                ws.idleSeconds / 60, ws.autoStopThresholdSeconds / 60,
            )
            val miss = if (ws.missingTools.isEmpty()) "None" else ws.missingTools.joinToString(", ")
            toolsInventoryText.text =
                "Installed Tools: ${ws.toolsInstalled}/${ws.toolsTotal} · MCP: ${ws.mcpReady}/${ws.mcpTotal}\n" +
                "Ready: ${ws.readyTools.joinToString(", ")}\nMissing: $miss"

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
                "LEKHA-JOKHA (%s): %.2f / %.0f core-hrs (%.0fm, %d runs)\n%s\nRECENT BUG / ERROR LOGS:\n%s",
                ws.monthLabel.ifBlank { "Month" }, ws.monthCoreHoursEst, ws.quotaLimitCoreHours, ws.monthTotalMinutes, ws.monthSessionsCount,
                sessLines, errLines,
            )
        } else {
            csMetricsText.text = "RAM & Disk: Enter GitHub Token (auto Private Gist) or Tailscale URL"
            toolsInventoryText.text = "Tools & Dependencies count appears automatically on next Codespace run."
            ledgerAndErrorsText.text = "Quota Ledger & Bug Logs: waiting for first Codespace telemetry sync."
        }

        val latest = snap.latestRun
        liveSummaryText.text = if (latest == null) {
            snap.errorText ?: "No workflow runs found"
        } else {
            val active = snap.activeStep?.name ?: latest.conclusion.ifBlank { latest.status }
            "Latest CI: #${latest.runNumber} (${latest.branch}) — $active"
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

    private fun openUrl(url: String) {
        try {
            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
        } catch (_: Throwable) {
        }
    }
}
