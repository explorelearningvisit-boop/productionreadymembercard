package com.badgym.runner_hud

import android.content.Context
import android.content.SharedPreferences
import java.util.concurrent.CopyOnWriteArraySet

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

data class RunnerSnapshot(
    val latestRun: WorkflowRunSummary?,
    val recentRuns: List<WorkflowRunSummary>,
    val steps: List<RunnerStep>,
    val errorText: String?,
    val rateRemaining: Int,
    val fetchedAtMs: Long,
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

    /** Overlay opacity in 20..95 (default 68 = subtle translucent faded pill). */
    var fadePercent: Int
        get() = prefs.getInt("fade_percent", 68).coerceIn(20, 95)
        set(value) = prefs.edit().putInt("fade_percent", value.coerceIn(20, 95)).apply()

    var hudX: Int
        get() = prefs.getInt("hud_x", 24)
        set(value) = prefs.edit().putInt("hud_x", value).apply()

    var hudY: Int
        get() = prefs.getInt("hud_y", 110)
        set(value) = prefs.edit().putInt("hud_y", value).apply()

    fun releaseApkUrl(branch: String?): String {
        val tag = if (branch == "user-member-app") "latest-user" else "latest-qa"
        return "https://github.com/$repo/releases/tag/$tag"
    }

    fun actionsUrl(): String = "https://github.com/$repo/actions"

    companion object {
        const val DEFAULT_REPO = "explorelearningvisit-boop/productionreadymembercard"
    }
}
