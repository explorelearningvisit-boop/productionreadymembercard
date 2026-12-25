package com.badgym.runner_hud

import org.json.JSONObject
import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.time.Instant

object GitHubRunnerClient {
    fun fetchLatest(prefs: HudPrefs): RunnerSnapshot {
        val repo = prefs.repo
        val token = prefs.githubToken
        val branch = prefs.branchFilter

        val runsUrl = buildString {
            append("https://api.github.com/repos/").append(repo).append("/actions/runs?per_page=4")
            if (branch.isNotEmpty()) {
                append("&branch=").append(URLEncoder.encode(branch, "UTF-8"))
            }
        }

        val (runsCode, runsBody, rateRemaining) = httpGet(runsUrl, token)
        if (runsCode != 200) {
            val hint = if (runsCode == 403) {
                "API limit reached ($runsCode) — add optional token"
            } else {
                "GitHub HTTP $runsCode"
            }
            return RunnerSnapshot(
                latestRun = RunnerStateBus.latestSnapshot?.latestRun,
                recentRuns = RunnerStateBus.latestSnapshot?.recentRuns ?: emptyList(),
                steps = RunnerStateBus.latestSnapshot?.steps ?: emptyList(),
                errorText = hint,
                rateRemaining = rateRemaining,
                fetchedAtMs = System.currentTimeMillis(),
            )
        }

        val root = JSONObject(runsBody)
        val arr = root.optJSONArray("workflow_runs")
        val runs = ArrayList<WorkflowRunSummary>()
        if (arr != null) {
            for (i in 0 until arr.length()) {
                val obj = arr.getJSONObject(i)
                val status = obj.optString("status", "unknown")
                val createdMs = parseIso(obj.optString("run_started_at").ifBlank { obj.optString("created_at") })
                val updatedMs = if (status == "completed") parseIso(obj.optString("updated_at")) else 0L
                runs.add(
                    WorkflowRunSummary(
                        runId = obj.optLong("id", 0L),
                        runNumber = obj.optInt("run_number", 0),
                        branch = obj.optString("head_branch", ""),
                        shaShort = obj.optString("head_sha", "").take(7),
                        title = obj.optString("display_title", obj.optString("name", "Workflow")),
                        status = status,
                        conclusion = obj.optString("conclusion", "").let { if (it == "null") "" else it },
                        htmlUrl = obj.optString("html_url", prefs.actionsUrl()),
                        startedMs = createdMs,
                        completedMs = updatedMs,
                    ),
                )
            }
        }

        // Prefer an active run if one is running across recent runs, else newest run
        val latest = runs.firstOrNull { it.status != "completed" } ?: runs.firstOrNull()
        val steps = ArrayList<RunnerStep>()
        var latestWithJobTimes = latest
        var finalRemaining = rateRemaining

        if (latest != null && latest.runId > 0L) {
            val jobsUrl = "https://api.github.com/repos/$repo/actions/runs/${latest.runId}/jobs?per_page=5"
            val (jobsCode, jobsBody, jobsRem) = httpGet(jobsUrl, token)
            if (jobsRem >= 0) finalRemaining = jobsRem
            if (jobsCode == 200) {
                val jobsRoot = JSONObject(jobsBody)
                val jobsArr = jobsRoot.optJSONArray("jobs")
                if (jobsArr != null && jobsArr.length() > 0) {
                    val job = jobsArr.getJSONObject(0)
                    val jobStart = parseIso(job.optString("started_at"))
                    val jobEnd = parseIso(job.optString("completed_at"))
                    if (jobStart > 0L) {
                        latestWithJobTimes = latest.copy(
                            startedMs = jobStart,
                            completedMs = if (jobEnd > 0L) jobEnd else latest.completedMs,
                        )
                    }
                    val stepsArr = job.optJSONArray("steps")
                    if (stepsArr != null) {
                        for (j in 0 until stepsArr.length()) {
                            val st = stepsArr.getJSONObject(j)
                            steps.add(
                                RunnerStep(
                                    number = st.optInt("number", j + 1),
                                    name = st.optString("name", "Step ${j + 1}"),
                                    status = st.optString("status", "queued"),
                                    conclusion = st.optString("conclusion", "").let { if (it == "null") "" else it },
                                    startedMs = parseIso(st.optString("started_at")),
                                    completedMs = parseIso(st.optString("completed_at")),
                                ),
                            )
                        }
                    }
                }
            }
        }

        return RunnerSnapshot(
            latestRun = latestWithJobTimes,
            recentRuns = runs,
            steps = steps,
            errorText = null,
            rateRemaining = finalRemaining,
            fetchedAtMs = System.currentTimeMillis(),
        )
    }

    private fun httpGet(urlStr: String, token: String): Triple<Int, String, Int> {
        val conn = (URL(urlStr).openConnection() as HttpURLConnection).apply {
            requestMethod = "GET"
            connectTimeout = 9000
            readTimeout = 10000
            setRequestProperty("Accept", "application/vnd.github+json")
            setRequestProperty("User-Agent", "BadGymRunnerHud/1.0")
            if (token.isNotBlank()) {
                setRequestProperty("Authorization", "Bearer $token")
            }
        }
        return try {
            val code = conn.responseCode
            val rem = conn.getHeaderField("X-RateLimit-Remaining")?.toIntOrNull() ?: -1
            val stream = if (code in 200..299) conn.inputStream else conn.errorStream
            val body = if (stream != null) {
                BufferedReader(InputStreamReader(stream)).use { it.readText() }
            } else {
                ""
            }
            Triple(code, body, rem)
        } finally {
            conn.disconnect()
        }
    }

    private fun parseIso(raw: String?): Long {
        if (raw.isNullOrBlank() || raw == "null") return 0L
        return try {
            Instant.parse(raw).toEpochMilli()
        } catch (_: Throwable) {
            0L
        }
    }

    fun formatDuration(ms: Long): String {
        val totalSec = (ms / 1000L).coerceAtLeast(0L)
        val mins = totalSec / 60L
        val secs = totalSec % 60L
        val hrs = mins / 60L
        val remMins = mins % 60L
        return if (hrs > 0L) {
            String.format("%dh %02dm %02ds", hrs, remMins, secs)
        } else {
            String.format("%02d:%02d", mins, secs)
        }
    }
}
