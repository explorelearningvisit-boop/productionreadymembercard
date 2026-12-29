package com.badgym.runner_hud

import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import java.util.concurrent.CopyOnWriteArraySet

data class StudioThemeSpec(
    val id: String,
    val label: String,
    val bgHex: String,
    val cardHex: String,
    val borderHex: String,
    val accentHex: String,
    val textHex: String,
    val subTextHex: String,
    val inputBgHex: String,
    val isLight: Boolean,
)

data class RunnerStep(
    val number: Int,
    val name: String,
    val status: String,
    val conclusion: String,
    val startedMs: Long,
    val completedMs: Long,
)

data class WorkflowRunSummary(
    val runId: Long,
    val runNumber: Int,
    val branch: String,
    val shaShort: String,
    val title: String,
    val status: String,
    val conclusion: String,
    val htmlUrl: String,
    val startedMs: Long,
    val completedMs: Long,
)

data class CodespaceStatus(
    val name: String,
    val state: String,
    val machineDisplay: String,
    val machineName: String,
    val lastUsedIso: String,
    val idleTimeoutMin: Int,
    val errorText: String? = null,
) {
    val isActive: Boolean
        get() = state.equals("Available", ignoreCase = true)

    val isTransitioning: Boolean
        get() = state.equals("Starting", ignoreCase = true) ||
            state.equals("Rebuilding", ignoreCase = true) ||
            state.equals("ShuttingDown", ignoreCase = true)
}

data class ProcessBarItem(
    val pid: Int,
    val name: String,
    val cpuPct: Double,
    val memMb: Double,
)

data class WorkstationTelemetry(
    val reachable: Boolean,
    val fromCache: Boolean,
    val cpuPct: Int,
    val ramUsedGb: Double,
    val ramTotalGb: Double,
    val diskFreeGb: Double,
    val diskUsedGb: Double,
    val diskTotalGb: Double,
    val idleSeconds: Int,
    val autoStopThresholdSeconds: Int,
    val toolsInstalled: Int,
    val toolsTotal: Int,
    val readyTools: List<String>,
    val missingTools: List<String>,
    val mcpReady: Int,
    val mcpTotal: Int,
    val antigemWebUp: Boolean,
    val antigemBridgeRunning: Boolean = false,
    val antigemStartedEpochMs: Long = 0L,
    val activeAgents: List<String> = emptyList(),
    val cpuTop: String = "",
    val chromiumRunning: Boolean = false,
    val desktopRunning: Boolean = false,
    val antigemLaunchUrl: String = "",
    val tailscaleIp: String,
    val activeTaskCount: Int,
    val failedTaskCount: Int,
    val recentTasks: List<CloudTaskItem>,
    val monthLabel: String = "",
    val monthCoreHoursEst: Double = 0.0,
    val monthTotalMinutes: Double = 0.0,
    val monthSessionsCount: Int = 0,
    val quotaLimitCoreHours: Double = 120.0,
    val remainingCoreHours: Double = 120.0,
    val remainingWallHours2Core: Double = 60.0,
    val quotaUsedPct: Double = 0.0,
    val todayDate: String = "",
    val todayMinutes: Double = 0.0,
    val todayCoreHours: Double = 0.0,
    val todaySessionsCount: Int = 0,
    val last24hMinutes: Double = 0.0,
    val last48hMinutes: Double = 0.0,
    val twoDayMinutes: Double = 0.0,
    val remainingDaysAt2h: Double = 30.0,
    val processBars: List<ProcessBarItem> = emptyList(),
    val serviceLogs: List<String> = emptyList(),
    val dailyBreakdown: List<DailyQuotaItem> = emptyList(),
    val recentSessions: List<SessionHistoryItem> = emptyList(),
    val errorLogs: List<String> = emptyList(),
    val skillsCount: Int = 0,
    val liveOutputLogs: List<String> = emptyList(),
    val sourceLabel: String = "Monitor",
    val errorText: String? = null,
)

data class DailyQuotaItem(
    val date: String,
    val minutes: Double,
    val coreHours: Double,
    val sessions: Int,
)

data class SessionHistoryItem(
    val startedIso: String,
    val durationSec: Int,
    val coreHours: Double,
    val endReason: String,
)

data class CloudTaskItem(
    val id: String,
    val agent: String,
    val status: String,
    val prompt: String,
)

data class RunnerSnapshot(
    val latestRun: WorkflowRunSummary?,
    val recentRuns: List<WorkflowRunSummary>,
    val steps: List<RunnerStep>,
    val errorText: String?,
    val rateRemaining: Int,
    val fetchedAtMs: Long,
    val codespace: CodespaceStatus? = null,
    val workstation: WorkstationTelemetry? = null,
) {
    val activeStep: RunnerStep?
        get() = steps.firstOrNull { it.status == "in_progress" }
            ?: steps.firstOrNull { it.status == "completed" && it.conclusion == "failure" }

    val completedStepsCount: Int
        get() = steps.count { it.status == "completed" }
}

object RunnerStateBus {
    @Volatile
    var latestSnapshot: RunnerSnapshot? = null
        private set

    @Volatile
    var serviceRunning: Boolean = false

    private val listeners = CopyOnWriteArraySet<(RunnerSnapshot?) -> Unit>()

    fun publish(snapshot: RunnerSnapshot?) {
        latestSnapshot = snapshot
        listeners.forEach { listener ->
            try {
                listener(snapshot)
            } catch (_: Throwable) {
            }
        }
    }

    fun addListener(listener: (RunnerSnapshot?) -> Unit) {
        listeners.add(listener)
    }

    fun removeListener(listener: (RunnerSnapshot?) -> Unit) {
        listeners.remove(listener)
    }
}

class HudPrefs(context: Context) {
    private val prefs: SharedPreferences =
        context.applicationContext.getSharedPreferences("badgym_runner_hud", Context.MODE_PRIVATE)

    var repo: String
        get() = prefs.getString("repo", DEFAULT_REPO).orEmpty().ifBlank { DEFAULT_REPO }
        set(value) = prefs.edit().putString("repo", value.trim().ifBlank { DEFAULT_REPO }).apply()

    var branchFilter: String
        get() = prefs.getString("branch_filter", "").orEmpty()
        set(value) = prefs.edit().putString("branch_filter", value.trim()).apply()

    var githubToken: String
        get() = prefs.getString("github_token", "").orEmpty()
        set(value) = prefs.edit().putString("github_token", value.trim()).apply()

    var codespaceName: String
        get() = prefs.getString("codespace_name", DEFAULT_CODESPACE).orEmpty().ifBlank { DEFAULT_CODESPACE }
        set(value) = prefs.edit().putString("codespace_name", value.trim().ifBlank { DEFAULT_CODESPACE }).apply()

    /** Direct URL to Workstation Monitor (defaults to Tailscale Funnel :8443 for instant HTTPS auto-detection). */
    var monitorUrl: String
        get() = prefs.getString("monitor_url", DEFAULT_MONITOR_URL).orEmpty().trim().trimEnd('/').ifBlank { DEFAULT_MONITOR_URL }
        set(value) = prefs.edit().putString("monitor_url", value.trim().trimEnd('/').ifBlank { DEFAULT_MONITOR_URL }).apply()

    fun monitorHealthBaseUrl(): String = monitorUrl.ifBlank { DEFAULT_MONITOR_URL }

    var lastAntiGemUp: String
        get() = prefs.getString("last_antigem_up", "").orEmpty()
        set(value) = prefs.edit().putString("last_antigem_up", value).apply()

    var lastMonitorUp: String
        get() = prefs.getString("last_monitor_up", "").orEmpty()
        set(value) = prefs.edit().putString("last_monitor_up", value).apply()

    var lastDesktopUp: String
        get() = prefs.getString("last_desktop_up", "").orEmpty()
        set(value) = prefs.edit().putString("last_desktop_up", value).apply()

    var bgWatchdogIntervalSec: Int
        get() = prefs.getInt("bg_watchdog_sec", 30).coerceIn(20, 120)
        set(value) = prefs.edit().putInt("bg_watchdog_sec", value.coerceIn(20, 120)).apply()

    var eventTimelineRaw: String
        get() = prefs.getString("event_timeline_raw", "").orEmpty()
        set(value) = prefs.edit().putString("event_timeline_raw", value).apply()

    fun appendTimelineEvent(msg: String) {
        val stamp = java.text.SimpleDateFormat("HH:mm:ss", java.util.Locale.getDefault()).format(java.util.Date())
        val line = "$stamp · $msg"
        val existing = eventTimelineRaw.lines().filter { it.isNotBlank() }
        val updated = (listOf(line) + existing).take(20).joinToString("\n")
        eventTimelineRaw = updated
    }

    var monitorToken: String
        get() = prefs.getString("monitor_token", "").orEmpty()
        set(value) = prefs.edit().putString("monitor_token", value.trim()).apply()

    var lastTelemetryJson: String
        get() = prefs.getString("last_telemetry_json", "").orEmpty()
        set(value) = prefs.edit().putString("last_telemetry_json", value).apply()

    var telemetryGistId: String
        get() = prefs.getString("telemetry_gist_id", "").orEmpty()
        set(value) = prefs.edit().putString("telemetry_gist_id", value.trim()).apply()

    /** Overlay opacity in 20..95 (default 68 = subtle translucent faded pill). */
    var fadePercent: Int
        get() = prefs.getInt("fade_percent", 68).coerceIn(20, 95)
        set(value) = prefs.edit().putInt("fade_percent", value.coerceIn(20, 95)).apply()

    var hudX: Int
        get() = prefs.getInt("hud_x", 24)
        set(value) = prefs.edit().putInt("hud_x", value).apply()

    var hudY: Int
        get() = prefs.getInt("hud_y", 260)
        set(value) = prefs.edit().putInt("hud_y", value).apply()

    var lastCsState: String
        get() = prefs.getString("last_cs_state", "").orEmpty()
        set(value) = prefs.edit().putString("last_cs_state", value).apply()

    var csActiveSinceMs: Long
        get() = prefs.getLong("cs_active_since_ms", 0L)
        set(value) = prefs.edit().putLong("cs_active_since_ms", value).apply()

    var csStoppedSinceMs: Long
        get() = prefs.getLong("cs_stopped_since_ms", 0L)
        set(value) = prefs.edit().putLong("cs_stopped_since_ms", value).apply()

    var quotaAlertWarnedForSessionMs: Long
        get() = prefs.getLong("quota_alert_warned_session", 0L)
        set(value) = prefs.edit().putLong("quota_alert_warned_session", value).apply()

    var verifyStopUntilMs: Long
        get() = prefs.getLong("verify_stop_until_ms", 0L)
        set(value) = prefs.edit().putLong("verify_stop_until_ms", value).apply()

    /** Alert threshold in minutes before prompting user to Stop active Codespace (default 15m). */
    var runtimeWarnMinutes: Int
        get() = prefs.getInt("runtime_warn_minutes", 15).coerceIn(5, 120)
        set(value) = prefs.edit().putInt("runtime_warn_minutes", value.coerceIn(5, 120)).apply()

    var bgAlertsEnabled: Boolean
        get() = prefs.getBoolean("bg_alerts_enabled", true)
        set(value) = prefs.edit().putBoolean("bg_alerts_enabled", value).apply()

    var themeId: String
        get() = prefs.getString("theme_id", "obsidian").orEmpty().ifBlank { "obsidian" }
        set(value) = prefs.edit().putString("theme_id", value.trim().ifBlank { "obsidian" }).apply()

    var customBgHex: String
        get() = prefs.getString("custom_bg_hex", "#090D16").orEmpty().ifBlank { "#090D16" }
        set(value) = prefs.edit().putString("custom_bg_hex", safeHex(value, "#090D16")).apply()

    var customCardHex: String
        get() = prefs.getString("custom_card_hex", "#121927").orEmpty().ifBlank { "#121927" }
        set(value) = prefs.edit().putString("custom_card_hex", safeHex(value, "#121927")).apply()

    var customAccentHex: String
        get() = prefs.getString("custom_accent_hex", "#A3E635").orEmpty().ifBlank { "#A3E635" }
        set(value) = prefs.edit().putString("custom_accent_hex", safeHex(value, "#A3E635")).apply()

    var uiScalePercent: Int
        get() = prefs.getInt("ui_scale_pct", 100).coerceIn(85, 120)
        set(value) = prefs.edit().putInt("ui_scale_pct", value.coerceIn(85, 120)).apply()

    var desktopModeBrowser: Boolean
        get() = prefs.getBoolean("browser_desktop_mode", false)
        set(value) = prefs.edit().putBoolean("browser_desktop_mode", value).apply()

    var browserUserscript: String
        get() = prefs.getString("browser_userscript", "").orEmpty()
        set(value) = prefs.edit().putString("browser_userscript", value).apply()

    var browserLastUrl: String
        get() = prefs.getString("browser_last_url", "").orEmpty()
        set(value) = prefs.edit().putString("browser_last_url", value.trim()).apply()

    fun isCardCollapsed(key: String): Boolean = prefs.getBoolean("card_col_$key", false)

    fun setCardCollapsed(key: String, collapsed: Boolean) {
        prefs.edit().putBoolean("card_col_$key", collapsed).apply()
    }

    fun activeTheme(): StudioThemeSpec = resolveTheme(themeId, customBgHex, customCardHex, customAccentHex)

    /** Saved AntiGem ?token=... key (accepts either raw token or full http://...?token=... URL). */
    var antigemKey: String
        get() = prefs.getString("antigem_key", "").orEmpty()
        set(value) {
            val cleaned = extractToken(value)
            prefs.edit().putString("antigem_key", cleaned).apply()
        }

    fun extractToken(raw: String): String {
        val s = raw.trim()
        val idx = s.indexOf("token=")
        val tok = if (idx >= 0) s.substring(idx + 6).substringBefore('&').substringBefore('#') else s
        return tok.trim()
    }

    /** Returns direct LAN/Tailscale host if user configured http://100.x.x.x:8787 (bypasses mobile Chrome port-forward errors). */
    fun directMonitorHost(): String? {
        val u = monitorUrl.trim()
        if (u.isBlank() || u.contains("github.dev")) return null
        return try {
            val host = java.net.URI(u).host
            if (!host.isNullOrBlank()) host else null
        } catch (_: Throwable) {
            null
        }
    }

    fun releaseApkUrl(branch: String?): String {
        val tag = if (branch == "user-member-app") "latest-user" else "latest-qa"
        return "https://github.com/$repo/releases/tag/$tag"
    }

    fun actionsUrl(): String = "https://github.com/$repo/actions"

    fun billingUrl(): String = "https://github.com/settings/billing"

    fun vscodeWebUrl(): String = "https://$codespaceName.github.dev/"

    /** Public Tailscale Funnel HTTPS base (works on Oppo, Xiaomi, Tablet & PC without cookies). */
    var funnelUrl: String
        get() = prefs.getString("funnel_url", DEFAULT_FUNNEL_URL).orEmpty().ifBlank { DEFAULT_FUNNEL_URL }.trimEnd('/')
        set(value) = prefs.edit().putString("funnel_url", value.trim().trimEnd('/')).apply()

    fun antigemWebUrl(): String {
        val host = directMonitorHost()
        val base = when {
            host != null && host.endsWith(".ts.net") -> "https://$host/"
            host != null -> "http://$host:1270/"
            else -> "${funnelUrl}/"
        }
        return if (antigemKey.isNotBlank()) "${base}?token=$antigemKey" else base
    }

    fun monitorWebUrl(): String {
        val host = directMonitorHost()
        val base = when {
            host != null && host.endsWith(".ts.net") -> "https://$host:8443/"
            host != null -> "http://$host:8787/"
            else -> "${funnelUrl}:8443/"
        }
        return if (monitorToken.isNotBlank()) "${base}?token=$monitorToken" else base
    }

    fun ubuntuDesktopUrl(): String {
        val host = directMonitorHost()
        return when {
            host != null && host.endsWith(".ts.net") -> "https://$host:10000/vnc.html?autoconnect=1&resize=scale"
            host != null -> "http://$host:6080/vnc.html?autoconnect=1&resize=scale"
            else -> "${funnelUrl}:10000/vnc.html?autoconnect=1&resize=scale"
        }
    }

    fun universalPortalUrl(includeGhToken: Boolean = true): String {
        val params = mutableListOf("url=${android.net.Uri.encode(funnelUrl)}")
        if (antigemKey.isNotBlank()) params.add("ag=${android.net.Uri.encode(antigemKey)}")
        if (monitorToken.isNotBlank()) params.add("mon=${android.net.Uri.encode(monitorToken)}")
        if (includeGhToken && githubToken.isNotBlank()) params.add("gh=${android.net.Uri.encode(githubToken)}")
        params.add("auto=1")
        return "${PORTAL_BASE_URL}#${params.joinToString("&")}"
    }

    fun hudSetupDeepLink(): String {
        val params = mutableListOf(
            "url=${android.net.Uri.encode(funnelUrl)}",
            "mon_url=${android.net.Uri.encode(monitorUrl)}",
            "repo=${android.net.Uri.encode(repo)}",
            "cs=${android.net.Uri.encode(codespaceName)}",
        )
        if (antigemKey.isNotBlank()) params.add("ag=${android.net.Uri.encode(antigemKey)}")
        if (monitorToken.isNotBlank()) params.add("mon=${android.net.Uri.encode(monitorToken)}")
        if (githubToken.isNotBlank()) params.add("gh=${android.net.Uri.encode(githubToken)}")
        return "badgymhud://setup?${params.joinToString("&")}"
    }

    companion object {
        const val DEFAULT_REPO = "explorelearningvisit-boop/productionreadymembercard"
        const val DEFAULT_CODESPACE = "glowing-funicular-6v4j7vvwgxq6fx54p"
        const val DEFAULT_MONITOR_URL = "https://codespaces-6760ae.tail91cd24.ts.net:8443"
        const val DEFAULT_FUNNEL_URL = "https://codespaces-6760ae.tail91cd24.ts.net"
        const val PORTAL_BASE_URL = "https://explorelearningvisit-boop.github.io/productionreadymembercard/"

        fun safeHex(raw: String, fallback: String): String {
            val s = raw.trim().let { if (it.startsWith("#")) it else "#$it" }
            return if (Regex("^#[0-9A-Fa-f]{6}$").matches(s)) s.uppercase() else fallback
        }

        fun isLightHex(hex: String): Boolean {
            return try {
                val h = safeHex(hex, "#090D16")
                val r = h.substring(1, 3).toInt(16) / 255.0
                val g = h.substring(3, 5).toInt(16) / 255.0
                val b = h.substring(5, 7).toInt(16) / 255.0
                (0.2126 * r + 0.7152 * g + 0.0722 * b) > 0.55
            } catch (_: Throwable) {
                false
            }
        }

        fun resolveTheme(
            id: String,
            customBg: String = "#090D16",
            customCard: String = "#121927",
            customAccent: String = "#A3E635",
        ): StudioThemeSpec {
            return when (id) {
                "amoled" -> StudioThemeSpec(
                    id = "amoled",
                    label = "Pure Black",
                    bgHex = "#000000",
                    cardHex = "#0B0F17",
                    borderHex = "#1F2937",
                    accentHex = "#38BDF8",
                    textHex = "#FFFFFF",
                    subTextHex = "#94A3B8",
                    inputBgHex = "#111827",
                    isLight = false,
                )
                "pearl" -> StudioThemeSpec(
                    id = "pearl",
                    label = "Pearl Light",
                    bgHex = "#F1F5F3",
                    cardHex = "#FFFFFF",
                    borderHex = "#CBD5E1",
                    accentHex = "#059669",
                    textHex = "#0F172A",
                    subTextHex = "#475569",
                    inputBgHex = "#E2E8F0",
                    isLight = true,
                )
                "paper" -> StudioThemeSpec(
                    id = "paper",
                    label = "Warm Paper",
                    bgHex = "#FBF7F0",
                    cardHex = "#FFFFFF",
                    borderHex = "#E7E5E4",
                    accentHex = "#D97706",
                    textHex = "#1C1917",
                    subTextHex = "#57534E",
                    inputBgHex = "#F5F5F4",
                    isLight = true,
                )
                "custom" -> {
                    val bg = safeHex(customBg, "#090D16")
                    val card = safeHex(customCard, "#121927")
                    val acc = safeHex(customAccent, "#A3E635")
                    val light = isLightHex(bg)
                    StudioThemeSpec(
                        id = "custom",
                        label = "Custom",
                        bgHex = bg,
                        cardHex = card,
                        borderHex = if (light) "#CBD5E1" else "#2A323D",
                        accentHex = acc,
                        textHex = if (light) "#0F172A" else "#F8FAFC",
                        subTextHex = if (light) "#475569" else "#94A3B8",
                        inputBgHex = if (light) "#E2E8F0" else "#1E293B",
                        isLight = light,
                    )
                }
                else -> StudioThemeSpec(
                    id = "obsidian",
                    label = "Obsidian Dark",
                    bgHex = "#090D16",
                    cardHex = "#121927",
                    borderHex = "#1E293B",
                    accentHex = "#A3E635",
                    textHex = "#F8FAFC",
                    subTextHex = "#94A3B8",
                    inputBgHex = "#1E293B",
                    isLight = false,
                )
            }
        }

        fun normalizeBrowserUrl(raw: String): String {
            val s = raw.trim()
            if (s.isEmpty()) return "https://www.google.com/"
            if (s.startsWith("http://", ignoreCase = true) || s.startsWith("https://", ignoreCase = true)) {
                return s
            }
            if (!s.contains(" ") && s.contains(".")) {
                return "https://$s"
            }
            return "https://www.google.com/search?q=${java.net.URLEncoder.encode(s, "UTF-8")}"
        }

        fun formatVersionBadge(versionName: String?, versionCode: Long): String {
            val cleanName = versionName?.trim()?.takeIf { it.isNotEmpty() }?.trimStart('v', 'V') ?: "0.0.0"
            return "v$cleanName · #$versionCode"
        }

        fun readAppVersion(context: Context): Pair<String, Long> {
            return try {
                val pi = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.TIRAMISU) {
                    context.packageManager.getPackageInfo(
                        context.packageName,
                        android.content.pm.PackageManager.PackageInfoFlags.of(0),
                    )
                } else {
                    @Suppress("DEPRECATION")
                    context.packageManager.getPackageInfo(context.packageName, 0)
                }
                val code = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.P) {
                    pi.longVersionCode
                } else {
                    @Suppress("DEPRECATION")
                    pi.versionCode.toLong()
                }
                (pi.versionName ?: "3.1.0") to code
            } catch (_: Throwable) {
                "3.1.0" to 20L
            }
        }
    }
}
