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

        val codespace = fetchCodespaceStatus(prefs)
        val workstation = fetchWorkstationOverview(prefs, codespace)

        val runsUrl = buildString {
            append("https://api.github.com/repos/").append(repo).append("/actions/runs?per_page=4")
            if (branch.isNotEmpty()) {
                append("&branch=").append(URLEncoder.encode(branch, "UTF-8"))
            }
        }

        val (runsCode, runsBody, rateRemaining) = httpRequest("GET", runsUrl, token)
        if (runsCode != 200) {
            val hint = if (runsCode == 403) {
                "API limit reached ($runsCode) — add GitHub token"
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
                codespace = codespace,
                workstation = workstation,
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

        val latest = runs.firstOrNull { it.status != "completed" } ?: runs.firstOrNull()
        val steps = ArrayList<RunnerStep>()
        var latestWithJobTimes = latest
        var finalRemaining = rateRemaining

        if (latest != null && latest.runId > 0L) {
            val jobsUrl = "https://api.github.com/repos/$repo/actions/runs/${latest.runId}/jobs?per_page=5"
            val (jobsCode, jobsBody, jobsRem) = httpRequest("GET", jobsUrl, token)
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
            codespace = codespace,
            workstation = workstation,
        )
    }

    fun fetchCodespaceStatus(prefs: HudPrefs): CodespaceStatus {
        val csName = prefs.codespaceName
        val token = prefs.githubToken
        if (token.isBlank()) {
            return CodespaceStatus(
                name = csName,
                state = "Token Needed",
                machineDisplay = "2 cores · 8 GB RAM · 32 GB",
                machineName = "basicLinux32gb",
                lastUsedIso = "",
                idleTimeoutMin = 30,
                errorText = "Add GitHub token (codespace scope) for live ON/OFF",
            )
        }
        return try {
            val url = "https://api.github.com/user/codespaces/${URLEncoder.encode(csName, "UTF-8")}"
            val (code, body, _) = httpRequest("GET", url, token)
            if (code !in 200..299) {
                CodespaceStatus(
                    name = csName,
                    state = "HTTP $code",
                    machineDisplay = "Unknown",
                    machineName = "",
                    lastUsedIso = "",
                    idleTimeoutMin = 30,
                    errorText = if (code == 403 || code == 401) "Token missing 'codespace' scope" else "Codespace HTTP $code",
                )
            } else {
                val obj = JSONObject(body)
                val machine = obj.optJSONObject("machine")
                CodespaceStatus(
                    name = obj.optString("name", csName),
                    state = obj.optString("state", "Unknown"),
                    machineDisplay = machine?.optString("display_name", "2 cores · 8 GB RAM") ?: "2 cores · 8 GB RAM",
                    machineName = machine?.optString("name", "basicLinux32gb") ?: "basicLinux32gb",
                    lastUsedIso = obj.optString("last_used_at", ""),
                    idleTimeoutMin = obj.optInt("idle_timeout_minutes", 30),
                )
            }
        } catch (t: Throwable) {
            CodespaceStatus(
                name = csName,
                state = "Net Error",
                machineDisplay = "—",
                machineName = "",
                lastUsedIso = "",
                idleTimeoutMin = 30,
                errorText = t.localizedMessage ?: "Network failure",
            )
        }
    }

    fun controlCodespace(prefs: HudPrefs, action: String): Pair<Boolean, String> {
        val token = prefs.githubToken
        if (token.isBlank()) {
            return false to "GitHub Token with 'codespace' scope required"
        }
        val op = if (action == "stop") "stop" else "start"
        return try {
            val url = "https://api.github.com/user/codespaces/${URLEncoder.encode(prefs.codespaceName, "UTF-8")}/$op"
            val (code, body, _) = httpRequest("POST", url, token, "{}")
            if (code in 200..299) {
                true to "Codespace $op requested ($code)"
            } else {
                false to "HTTP $code: ${body.take(120)}"
            }
        } catch (t: Throwable) {
            false to (t.localizedMessage ?: "Control request failed")
        }
    }

    private fun fetchWorkstationOverview(prefs: HudPrefs, codespace: CodespaceStatus?): WorkstationTelemetry? {
        val url = prefs.monitorUrl
        if (url.isNotBlank() && (codespace == null || codespace.isActive || codespace.errorText != null)) {
            try {
                val (code, body, _) = httpRequest("GET", "$url/api/overview", prefs.monitorToken, timeoutMs = 4500)
                if (code == 200 && body.isNotBlank()) {
                    prefs.lastTelemetryJson = body
                    return parseTelemetryJson(body, reachable = true, fromCache = false)
                }
            } catch (_: Throwable) {
                // Fall back cleanly to cached telemetry below
            }
        }

        val cached = prefs.lastTelemetryJson
        if (cached.isNotBlank()) {
            return try {
                parseTelemetryJson(cached, reachable = false, fromCache = true, err = if (url.isBlank()) "Set Monitor URL (:8787) for live RAM/Disk" else "Codespace offline · showing cached")
            } catch (_: Throwable) {
                null
            }
        }
        return null
    }

    private fun parseTelemetryJson(
        body: String,
        reachable: Boolean,
        fromCache: Boolean,
        err: String? = null,
    ): WorkstationTelemetry {
        val obj = JSONObject(body)
        val sys = obj.optJSONObject("system") ?: JSONObject()
        val health = obj.optJSONObject("health") ?: JSONObject()
        val toolsInv = health.optJSONObject("tools_inventory") ?: JSONObject()
        val mcps = health.optJSONArray("mcp_servers")
        val tasksArr = obj.optJSONArray("tasks")

        val readyTools = ArrayList<String>()
        val readyArr = toolsInv.optJSONArray("ready")
        if (readyArr != null) {
            for (i in 0 until readyArr.length()) readyTools.add(readyArr.optString(i))
        }
        val missingTools = ArrayList<String>()
        val missArr = toolsInv.optJSONArray("missing")
        if (missArr != null) {
            for (i in 0 until missArr.length()) missingTools.add(missArr.optString(i))
        }

        var mcpReady = 0
        val mcpTotal = mcps?.length() ?: 0
        if (mcps != null) {
            for (i in 0 until mcps.length()) {
                if (mcps.getJSONObject(i).optBoolean("ready", false)) mcpReady++
            }
        }

        var activeTasks = 0
        var failedTasks = 0
        val tasksList = ArrayList<CloudTaskItem>()
        if (tasksArr != null) {
            for (i in 0 until tasksArr.length()) {
                val t = tasksArr.getJSONObject(i)
                val st = t.optString("status", "")
                if (st == "QUEUED" || st == "RUNNING") activeTasks++
                if (st == "FAILED") failedTasks++
                if (tasksList.size < 6) {
                    tasksList.add(
                        CloudTaskItem(
                            id = t.optString("id", ""),
                            agent = t.optString("agent", "shell"),
                            status = st,
                            prompt = t.optString("prompt", ""),
                        ),
                    )
                }
            }
        }

        return WorkstationTelemetry(
            reachable = reachable,
            fromCache = fromCache,
            cpuPct = sys.optInt("cpu_pct_est", 0),
            ramUsedGb = sys.optDouble("ram_used_gb", 0.0),
            ramTotalGb = sys.optDouble("ram_total_gb", 0.0),
            diskFreeGb = sys.optDouble("disk_free_gb", 0.0),
            diskUsedGb = sys.optDouble("disk_used_gb", 0.0),
            diskTotalGb = sys.optDouble("disk_total_gb", 0.0),
            idleSeconds = obj.optInt("idle_seconds", 0),
            autoStopThresholdSeconds = obj.optInt("auto_stop_threshold_seconds", 900),
            toolsInstalled = toolsInv.optInt("installed_count", readyTools.size),
            toolsTotal = toolsInv.optInt("total_count", readyTools.size + missingTools.size),
            readyTools = readyTools,
            missingTools = missingTools,
            mcpReady = mcpReady,
            mcpTotal = mcpTotal,
            antigemWebUp = health.optBoolean("antigem_web_running", false),
            tailscaleIp = health.optString("tailscale_ip", ""),
            activeTaskCount = activeTasks,
            failedTaskCount = failedTasks,
            recentTasks = tasksList,
            errorText = err,
        )
    }

    private fun httpRequest(
        method: String,
        urlStr: String,
        token: String,
        jsonBody: String? = null,
        timeoutMs: Int = 9000,
    ): Triple<Int, String, Int> {
        val conn = (URL(urlStr).openConnection() as HttpURLConnection).apply {
            requestMethod = method
            connectTimeout = timeoutMs
            readTimeout = timeoutMs
            setRequestProperty("Accept", "application/vnd.github+json, application/json")
            setRequestProperty("User-Agent", "BadGymRunnerHud/1.1")
            if (token.isNotBlank()) {
                setRequestProperty("Authorization", "Bearer $token")
            }
            if (jsonBody != null) {
                doOutput = true
                setRequestProperty("Content-Type", "application/json")
                outputStream.use { it.write(jsonBody.toByteArray(Charsets.UTF_8)) }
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
