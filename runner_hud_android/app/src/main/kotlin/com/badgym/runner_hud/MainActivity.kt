package com.badgym.runner_hud

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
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
import java.util.concurrent.Executors

/**
 * Companion controller UI for BAD GYM Runner HUD.
 * Grants Display-Over-Other-Apps permission, toggles the translucent floating
 * HUD pill, configures opacity/fade + branch filter, and shows live runs.
 */
class MainActivity : Activity() {
    private lateinit var prefs: HudPrefs
    private lateinit var permBadge: TextView
    private lateinit var toggleHudBtn: Button
    private lateinit var fadeLabel: TextView
    private lateinit var liveSummaryText: TextView
    private lateinit var runsContainer: LinearLayout
    private lateinit var repoInput: EditText
    private lateinit var tokenInput: EditText

    private val ioExecutor = Executors.newSingleThreadExecutor()
    private val busListener: (RunnerSnapshot?) -> Unit = { snap ->
        runOnUiThread { renderSnapshot(snap) }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        prefs = HudPrefs(this)
        buildUi()
        RunnerStateBus.addListener(busListener)
        refreshSnapshotOnce()
    }

    override fun onResume() {
        super.onResume()
        updatePermissionAndButtonState()
    }

    override fun onDestroy() {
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
            text = "BAD GYM Runner HUD"
            textSize = 21f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.WHITE)
        }
        val subtitle = TextView(this).apply {
            text = "Translucent floating monitor over all apps (Zero AI tokens, no Termux command needed)"
            textSize = 12.5f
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
        val permBtn = makeActionButton("1. Allow Display Over Other Apps", "#1E293B", "#E2E8F0") {
            if (!Settings.canDrawOverlays(this)) {
                val intent = Intent(
                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                    Uri.parse("package:$packageName"),
                )
                startActivity(intent)
            }
            requestNotificationPermIfNeeded()
        }
        toggleHudBtn = makeActionButton("2. Start Floating HUD", "#A3E635", "#0B1106") {
            toggleOverlayService()
        }

        fadeLabel = TextView(this).apply {
            text = "Floating HUD Opacity / Fade: ${prefs.fadePercent}%"
            textSize = 12f
            setTextColor(Color.parseColor("#CBD5E1"))
            setPadding(0, dp(12), 0, dp(4))
        }
        val fadeBar = SeekBar(this).apply {
            max = 75 // maps 20..95
            progress = prefs.fadePercent - 20
            setOnSeekBarChangeListener(object : SeekBar.OnSeekBarChangeListener {
                override fun onProgressChanged(seekBar: SeekBar?, p: Int, fromUser: Boolean) {
                    val pct = (p + 20).coerceIn(20, 95)
                    prefs.fadePercent = pct
                    fadeLabel.text = "Floating HUD Opacity / Fade: $pct%"
                    if (RunnerStateBus.serviceRunning) {
                        startService(
                            Intent(this@MainActivity, RunnerOverlayService::class.java)
                                .setAction(RunnerOverlayService.ACTION_UPDATE_FADE),
                        )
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

        // Card 2: Branch Filter + Repo / Token
        val cfgCard = makeCard()
        cfgCard.addView(TextView(this).apply {
            text = "Branch Filter & GitHub Access"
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

        repoInput = EditText(this).apply {
            setText(prefs.repo)
            hint = "owner/repo"
            textSize = 12f
            setTextColor(Color.WHITE)
            setHintTextColor(Color.parseColor("#64748B"))
        }
        tokenInput = EditText(this).apply {
            setText(prefs.githubToken)
            hint = "Optional GitHub Token (only for 4s ultra-fast polling)"
            textSize = 12f
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD
            setTextColor(Color.WHITE)
            setHintTextColor(Color.parseColor("#64748B"))
        }
        val saveBtn = makeActionButton("Save Config & Sync Now", "#1E293B", "#93C5FD") {
            prefs.repo = repoInput.text.toString()
            prefs.githubToken = tokenInput.text.toString()
            refreshSnapshotOnce()
            if (RunnerStateBus.serviceRunning) {
                startService(
                    Intent(this, RunnerOverlayService::class.java)
                        .setAction(RunnerOverlayService.ACTION_REFRESH),
                )
            }
        }
        cfgCard.addView(repoInput)
        cfgCard.addView(tokenInput)
        cfgCard.addView(saveBtn)
        root.addView(cfgCard)

        // Card 3: Live Runs + Direct APK Links
        val runsCard = makeCard()
        liveSummaryText = TextView(this).apply {
            text = "Fetching live GitHub Runner runs..."
            textSize = 13f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor("#E2E8F0"))
            setPadding(0, 0, 0, dp(8))
        }
        runsContainer = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
        }
        val linksRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            setPadding(0, dp(8), 0, 0)
        }
        linksRow.addView(makeMiniLink("User APK (68MB)") {
            openUrl(prefs.releaseApkUrl("user-member-app"))
        })
        linksRow.addView(makeMiniLink("Studio APK") {
            openUrl(prefs.releaseApkUrl("grok/purple-neon-member-dashboard"))
        })
        linksRow.addView(makeMiniLink("Codespaces") {
            openUrl("https://github.com/codespaces")
        })

        runsCard.addView(liveSummaryText)
        runsCard.addView(runsContainer)
        runsCard.addView(linksRow)
        root.addView(runsCard)

        scroll.addView(root)
        setContentView(scroll)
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
            textSize = 11.5f
            setTypeface(Typeface.DEFAULT_BOLD)
            setTextColor(Color.parseColor("#93C5FD"))
            setPadding(dp(10), dp(6), dp(10), dp(6))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#1E293B"))
                cornerRadius = dp(10).toFloat()
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { marginEnd = dp(8) }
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
        permBadge.text = if (canDraw) {
            "Overlay Permission: Granted ✓"
        } else {
            "Overlay Permission: Needed (tap step 1 below)"
        }
        permBadge.setTextColor(Color.parseColor(if (canDraw) "#4ADE80" else "#FBBF24"))

        val active = RunnerStateBus.serviceRunning
        toggleHudBtn.text = if (active) "Stop Floating HUD" else "2. Start Floating HUD"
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
                runOnUiThread {
                    liveSummaryText.text = "Sync error: ${t.localizedMessage}"
                }
            }
        }
    }

    private fun renderSnapshot(snap: RunnerSnapshot?) {
        updatePermissionAndButtonState()
        if (snap == null) return
        val latest = snap.latestRun
        liveSummaryText.text = if (latest == null) {
            snap.errorText ?: "No workflow runs found"
        } else {
            val active = snap.activeStep?.name ?: latest.conclusion.ifBlank { latest.status }
            "Latest: #${latest.runNumber} (${latest.branch}) — $active"
        }

        runsContainer.removeAllViews()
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
            val row = TextView(this).apply {
                text = "$icon #${run.runNumber} [${run.branch}] · ${run.shaShort} · ${run.title}"
                textSize = 11.5f
                setTextColor(Color.parseColor(color))
                setPadding(0, dp(4), 0, dp(4))
                gravity = Gravity.CENTER_VERTICAL
                setOnClickListener { openUrl(run.htmlUrl) }
            }
            runsContainer.addView(row)
        }
    }

    private fun openUrl(url: String) {
        try {
            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
        } catch (_: Throwable) {
        }
    }
}
