package com.badgym.runner_hud

import org.json.JSONObject
import java.io.BufferedReader
import java.io.InputStreamReader
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.time.Instant

object GitHubRunnerClient {
    data class ServerPulse(
        val reachable: Boolean = false,
        val antigemWeb: Boolean = false,
        val antigemBridge: Boolean = false,
        val desktop: Boolean = false,
        val chromium: Boolean = false,
        val codespaceName: String = "",
        val csStartedEpochMs: Long = 0L,
        val lastStoppedEpochMs: Long = 0L,
        val cpuPct: Int = 0,
        val ramUsedGb: Double = 0.0,
        val ramTotalGb: Double = 7.8,
        val diskFreeGb: Double = 0.0,
        val diskUsedGb: Double = 0.0,
        val diskTotalGb: Double = 32.0,
        val idleSeconds: Int = 0,
        val antigemStartedEpochMs: Long = 0L,
        val activeAgents: List<String> = emptyList(),
        val cpuTop: String = "",
        val todayMinutes: Double = 0.0,
        val last24hMinutes: Double = 0.0,
        val last48hMinutes: Double = 0.0,
        val twoDayMinutes: Double = 0.0,
        val monthCoreHoursEst: Double = 0.0,
        val quotaLimitCoreHours: Double = 120.0,
        val remainingDaysAt2h: Double = 30.0,
        val processBars: List<ProcessBarItem> = emptyList(),
        val serviceLogs: List<String> = emptyList(),
    )

    fun fetchServerHealthPulse(prefs: HudPrefs): ServerPulse {
        val base = prefs.monitorHealthBaseUrl().trimEnd('/')
        if (base.isBlank()) return ServerPulse()
        return try {
            val (code, body, _) = httpRequest("GET", "$base/healthz", "", timeoutMs = 2500)
            if (code == 200 && body.isNotBlank()) {
                val obj = JSONObject(body)
                if (obj.optBoolean("ok", false)) {
                    val startedMs = obj.optLong("cs_started_epoch_ms", 0L)
                    val stoppedMs = obj.optLong("last_stopped_epoch_ms", 0L)
                    if (startedMs > 0L) prefs.csActiveSinceMs = startedMs
                    if (stoppedMs > 0L && prefs.csStoppedSinceMs == 0L) prefs.csStoppedSinceMs = stoppedMs
                    val agents = ArrayList<String>()
                    obj.optJSONArray("active_agents")?.let { arr ->
                        for (i in 0 until arr.length()) arr.optString(i).takeIf { it.isNotBlank() }?.let { agents.add(it) }
                    }
                    val pBars = ArrayList<ProcessBarItem>()
                    obj.optJSONArray("process_bars")?.let { arr ->
                        for (i in 0 until arr.length()) {
                            val pb = arr.optJSONObject(i) ?: continue
                            pBars.add(ProcessBarItem(pb.optInt("pid", 0), pb.optString("name", ""), pb.optDouble("cpu_pct", 0.0), pb.optDouble("mem_mb", 0.0)))
                        }
                    }
                    val svcLogs = ArrayList<String>()
                    obj.optJSONArray("service_logs")?.let { arr ->
                        for (i in 0 until arr.length()) arr.optString(i).takeIf { it.isNotBlank() }?.let { svcLogs.add(it) }
                    }
                    ServerPulse(
                        reachable = true,
                        antigemWeb = obj.optBoolean("antigem_web", false),
                        antigemBridge = obj.optBoolean("antigem_bridge", false),
                        desktop = obj.optBoolean("desktop", false),
                        chromium = obj.optBoolean("chromium", false),
                        codespaceName = obj.optString("codespace_name", ""),
                        csStartedEpochMs = startedMs,
                        lastStoppedEpochMs = stoppedMs,
                        cpuPct = obj.optInt("cpu_pct_est", 0),
                        ramUsedGb = obj.optDouble("ram_used_gb", 0.0),
                        ramTotalGb = obj.optDouble("ram_total_gb", 7.8),
                        diskFreeGb = obj.optDouble("disk_free_gb", 0.0),
                        diskUsedGb = obj.optDouble("disk_used_gb", 0.0),
                        diskTotalGb = obj.optDouble("disk_total_gb", 32.0),
                        idleSeconds = obj.optInt("idle_seconds", 0),
                        antigemStartedEpochMs = obj.optLong("antigem_started_epoch_ms", 0L),
                        activeAgents = agents,
                        cpuTop = obj.optString("cpu_top", ""),
                        todayMinutes = obj.optDouble("today_minutes", 0.0),
                        last24hMinutes = obj.optDouble("last_24h_minutes", 0.0),
                        last48hMinutes = obj.optDouble("last_48h_minutes", 0.0),
                        twoDayMinutes = obj.optDouble("two_day_minutes", 0.0),
                        monthCoreHoursEst = obj.optDouble("month_core_hours_est", 0.0),
                        quotaLimitCoreHours = obj.optDouble("quota_limit_core_hours", 120.0),
                        remainingDaysAt2h = obj.optDouble("remaining_days_at_2h", 30.0),
                        processBars = pBars,
                        serviceLogs = svcLogs,
                    )
                } else {
                    ServerPulse()
                }
            } else {
                ServerPulse()
            }
        } catch (_: Throwable) {
            ServerPulse()
        }
    }

    /** 1-second real-time Cloud pulse (/api/live -> fallback /healthz) synced across all phones. */
    fun fetchLiveSyncTick(prefs: HudPrefs): RunnerSnapshot? {
        val base = prefs.monitorHealthBaseUrl().trimEnd('/')
        if (base.isBlank()) return null
        val prevSnap = RunnerStateBus.latestSnapshot
        val prevWs = prevSnap?.workstation
        if (prefs.monitorToken.isNotBlank()) {
            try {
                val (code, body, _) = httpRequest("GET", "$base/api/live", prefs.monitorToken, timeoutMs = 2500)
                if (code == 200 && body.isNotBlank()) {
                    val obj = JSONObject(body)
                    val startedMs = obj.optLong("cs_started_epoch_ms", 0L)
                    val stoppedMs = obj.optLong("last_stopped_epoch_ms", 0L)
                    if (startedMs > 0L) prefs.csActiveSinceMs = startedMs
                    if (stoppedMs > 0L) prefs.csStoppedSinceMs = stoppedMs
                    val parsed = parseTelemetryJson(body, reachable = true, fromCache = false, sourceLabel = "Live 1s :8443")
                    val mergedWs = parsed.copy(
                        toolsInstalled = if (parsed.toolsInstalled > 0) parsed.toolsInstalled else (prevWs?.toolsInstalled ?: 0),
                        toolsTotal = if (parsed.toolsTotal > 0) parsed.toolsTotal else (prevWs?.toolsTotal ?: 0),
                        readyTools = if (parsed.readyTools.isNotEmpty()) parsed.readyTools else (prevWs?.readyTools ?: emptyList()),
                        missingTools = if (parsed.readyTools.isNotEmpty()) parsed.missingTools else (prevWs?.missingTools ?: emptyList()),
                        mcpReady = if (parsed.mcpTotal > 0) parsed.mcpReady else (prevWs?.mcpReady ?: 0),
                        mcpTotal = if (parsed.mcpTotal > 0) parsed.mcpTotal else (prevWs?.mcpTotal ?: 0),
                        skillsCount = if (parsed.skillsCount > 0) parsed.skillsCount else (prevWs?.skillsCount ?: 0),
                        antigemLaunchUrl = parsed.antigemLaunchUrl.ifBlank { prevWs?.antigemLaunchUrl ?: "" },
                        tailscaleIp = parsed.tailscaleIp.ifBlank { prevWs?.tailscaleIp ?: "" },
                    )
                    val curCs = prevSnap?.codespace?.copy(state = "Available", errorText = null)
                        ?: CodespaceStatus(prefs.codespaceName, "Available", "2 cores · 8 GB RAM", "basicLinux32gb", "", 15)
                    return RunnerSnapshot(
                        latestRun = prevSnap?.latestRun,
                        recentRuns = prevSnap?.recentRuns ?: emptyList(),
                        steps = prevSnap?.steps ?: emptyList(),
                        errorText = null,
                        rateRemaining = prevSnap?.rateRemaining ?: -1,
                        fetchedAtMs = System.currentTimeMillis(),
                        codespace = curCs,
                        workstation = mergedWs,
                    )
                }
            } catch (_: Throwable) {
            }
        }
        val pulse = fetchServerHealthPulse(prefs)
        if (!pulse.reachable) return null
        val ws = (prevWs ?: WorkstationTelemetry(
            reachable = true, fromCache = false, cpuPct = pulse.cpuPct, ramUsedGb = pulse.ramUsedGb,
            ramTotalGb = pulse.ramTotalGb, diskFreeGb = pulse.diskFreeGb, diskUsedGb = pulse.diskUsedGb,
            diskTotalGb = pulse.diskTotalGb, idleSeconds = pulse.idleSeconds, autoStopThresholdSeconds = 600,
            toolsInstalled = 0, toolsTotal = 0, readyTools = emptyList(), missingTools = emptyList(),
            mcpReady = 0, mcpTotal = 0, antigemWebUp = pulse.antigemWeb, tailscaleIp = "", activeTaskCount = 0, failedTaskCount = 0, recentTasks = emptyList(),
        )).copy(
            reachable = true,
            fromCache = false,
            cpuPct = pulse.cpuPct,
            ramUsedGb = pulse.ramUsedGb,
            ramTotalGb = pulse.ramTotalGb,
            diskFreeGb = pulse.diskFreeGb,
            diskUsedGb = pulse.diskUsedGb,
            diskTotalGb = pulse.diskTotalGb,
            idleSeconds = pulse.idleSeconds,
            antigemWebUp = pulse.antigemWeb,
            antigemBridgeRunning = pulse.antigemBridge,
            antigemStartedEpochMs = pulse.antigemStartedEpochMs,
            activeAgents = pulse.activeAgents,
            cpuTop = pulse.cpuTop,
            todayMinutes = if (pulse.todayMinutes > 0) pulse.todayMinutes else (prevWs?.todayMinutes ?: 0.0),
            last24hMinutes = if (pulse.last24hMinutes > 0) pulse.last24hMinutes else (prevWs?.last24hMinutes ?: 0.0),
            last48hMinutes = if (pulse.last48hMinutes > 0) pulse.last48hMinutes else (prevWs?.last48hMinutes ?: 0.0),
            twoDayMinutes = if (pulse.twoDayMinutes > 0) pulse.twoDayMinutes else (prevWs?.twoDayMinutes ?: 0.0),
            monthCoreHoursEst = if (pulse.monthCoreHoursEst > 0) pulse.monthCoreHoursEst else (prevWs?.monthCoreHoursEst ?: 0.0),
            quotaLimitCoreHours = pulse.quotaLimitCoreHours,
            remainingDaysAt2h = pulse.remainingDaysAt2h,
            processBars = if (pulse.processBars.isNotEmpty()) pulse.processBars else (prevWs?.processBars ?: emptyList()),
            serviceLogs = if (pulse.serviceLogs.isNotEmpty()) pulse.serviceLogs else (prevWs?.serviceLogs ?: emptyList()),
            desktopRunning = pulse.desktop,
            chromiumRunning = pulse.chromium,
            sourceLabel = "Live 1s /healthz",
        )
        val curCs = prevSnap?.codespace?.copy(state = "Available", errorText = null)
            ?: CodespaceStatus(prefs.codespaceName, "Available", "2 cores · 8 GB RAM", "basicLinux32gb", "", 15)
        return RunnerSnapshot(
            latestRun = prevSnap?.latestRun,
            recentRuns = prevSnap?.recentRuns ?: emptyList(),
            steps = prevSnap?.steps ?: emptyList(),
            errorText = null,
            rateRemaining = prevSnap?.rateRemaining ?: -1,
            fetchedAtMs = System.currentTimeMillis(),
            codespace = curCs,
            workstation = ws,
        )
    }

    fun fetchLightPulse(prefs: HudPrefs): RunnerSnapshot {
        val pulse = fetchServerHealthPulse(prefs)
        val rawCs = fetchCodespaceStatus(prefs)
        val cs = if (rawCs.errorText != null && pulse.reachable) {
            rawCs.copy(state = "Available", machineDisplay = "2 cores · Live :8443", errorText = null)
        } else {
            rawCs
        }
        val prevWs = RunnerStateBus.latestSnapshot?.workstation
        val ws = WorkstationTelemetry(
            reachable = pulse.reachable,
            fromCache = false,
            cpuPct = prevWs?.cpuPct ?: 0,
            ramUsedGb = prevWs?.ramUsedGb ?: 0.0,
            ramTotalGb = prevWs?.ramTotalGb ?: 7.8,
            diskFreeGb = prevWs?.diskFreeGb ?: 0.0,
            diskUsedGb = prevWs?.diskUsedGb ?: 0.0,
            diskTotalGb = prevWs?.diskTotalGb ?: 32.0,
            idleSeconds = prevWs?.idleSeconds ?: 0,
            autoStopThresholdSeconds = prevWs?.autoStopThresholdSeconds ?: 600,
            toolsInstalled = prevWs?.toolsInstalled ?: 0,
            toolsTotal = prevWs?.toolsTotal ?: 0,
            readyTools = prevWs?.readyTools ?: emptyList(),
            missingTools = prevWs?.missingTools ?: emptyList(),
            mcpReady = prevWs?.mcpReady ?: 0,
            mcpTotal = prevWs?.mcpTotal ?: 0,
            antigemWebUp = pulse.antigemWeb,
            antigemBridgeRunning = pulse.antigemBridge,
            chromiumRunning = pulse.chromium,
            desktopRunning = pulse.desktop,
            antigemLaunchUrl = prevWs?.antigemLaunchUrl ?: "",
            tailscaleIp = prevWs?.tailscaleIp ?: "",
            activeTaskCount = prevWs?.activeTaskCount ?: 0,
            failedTaskCount = prevWs?.failedTaskCount ?: 0,
            recentTasks = prevWs?.recentTasks ?: emptyList(),
            sourceLabel = if (pulse.reachable) "Pulse :8443" else "Offline",
        )
        return RunnerSnapshot(
            latestRun = RunnerStateBus.latestSnapshot?.latestRun,
            recentRuns = RunnerStateBus.latestSnapshot?.recentRuns ?: emptyList(),
            steps = RunnerStateBus.latestSnapshot?.steps ?: emptyList(),
            errorText = null,
            rateRemaining = -1,
            fetchedAtMs = System.currentTimeMillis(),
            codespace = cs,
            workstation = ws,
        )
    }

    fun fetchLatest(prefs: HudPrefs): RunnerSnapshot {
        val repo = prefs.repo
        val token = prefs.githubToken
        val branch = prefs.branchFilter

        val pulse = fetchServerHealthPulse(prefs)
        val rawCs = fetchCodespaceStatus(prefs)
        val codespace = if (rawCs.errorText != null && pulse.reachable) {
            rawCs.copy(state = "Available", machineDisplay = "2 cores · Live :8443", errorText = null)
        } else {
            rawCs
        }
        val workstation = fetchWorkstationOverview(prefs, codespace, pulse)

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

    private fun fetchWorkstationOverview(
        prefs: HudPrefs,
        codespace: CodespaceStatus?,
        pulse: ServerPulse,
    ): WorkstationTelemetry? {
        val url = prefs.monitorUrl
        if (url.isNotBlank() && (pulse.reachable || codespace == null || codespace.isActive || codespace.errorText != null)) {
            try {
                val (code, body, _) = httpRequest("GET", "$url/api/overview?fast=1", prefs.monitorToken, timeoutMs = 4500)
                if (code == 200 && body.isNotBlank()) {
                    prefs.lastTelemetryJson = body
                    val parsed = parseTelemetryJson(body, reachable = true, fromCache = false, sourceLabel = "Direct :8443", pulse = pulse)
                    if (parsed.antigemLaunchUrl.contains("token=")) {
                        prefs.antigemKey = parsed.antigemLaunchUrl
                    }
                    return parsed
                }
            } catch (_: Throwable) {
            }
        }

        // Fallback: Auto-discover & read secret-free Private Telemetry Gist using GitHub Token
        val ghTok = prefs.githubToken
        if (ghTok.isNotBlank()) {
            try {
                val gistJson = fetchTelemetryFromPrivateGist(prefs, ghTok)
                if (gistJson != null) {
                    prefs.lastTelemetryJson = gistJson
                    val isLive = pulse.reachable || codespace?.isActive == true
                    return parseTelemetryJson(
                        gistJson,
                        reachable = isLive,
                        fromCache = !isLive,
                        sourceLabel = if (pulse.reachable) "Gist + Pulse" else if (isLive) "Live Gist" else "Last Gist",
                        pulse = pulse,
                    )
                }
            } catch (_: Throwable) {
            }
        }

        val cached = prefs.lastTelemetryJson
        if (cached.isNotBlank()) {
            return try {
                parseTelemetryJson(
                    cached,
                    reachable = pulse.reachable,
                    fromCache = !pulse.reachable,
                    sourceLabel = if (pulse.reachable) "Pulse + Cache" else "Cached",
                    err = if (pulse.reachable) null else "Offline cache",
                    pulse = pulse,
                )
            } catch (_: Throwable) {
                null
            }
        }
        if (pulse.reachable) {
            return WorkstationTelemetry(
                reachable = true,
                fromCache = false,
                cpuPct = 0,
                ramUsedGb = 0.0,
                ramTotalGb = 7.8,
                diskFreeGb = 0.0,
                diskUsedGb = 0.0,
                diskTotalGb = 32.0,
                idleSeconds = 0,
                autoStopThresholdSeconds = 600,
                toolsInstalled = 0,
                toolsTotal = 0,
                readyTools = emptyList(),
                missingTools = emptyList(),
                mcpReady = 0,
                mcpTotal = 0,
                antigemWebUp = pulse.antigemWeb,
                antigemBridgeRunning = pulse.antigemBridge,
                chromiumRunning = pulse.chromium,
                desktopRunning = pulse.desktop,
                tailscaleIp = "",
                activeTaskCount = 0,
                failedTaskCount = 0,
                recentTasks = emptyList(),
                sourceLabel = "Pulse :8443",
            )
        }
        return null
    }

    private fun fetchTelemetryFromPrivateGist(prefs: HudPrefs, ghTok: String): String? {
        var gid = prefs.telemetryGistId
        if (gid.isBlank()) {
            val (code, body, _) = httpRequest("GET", "https://api.github.com/gists?per_page=20", ghTok, timeoutMs = 7000)
            if (code == 200 && body.isNotBlank()) {
                val arr = org.json.JSONArray(body)
                for (i in 0 until arr.length()) {
                    val g = arr.getJSONObject(i)
                    val files = g.optJSONObject("files")
                    if (files != null && files.has("badgym-workstation-telemetry.json")) {
                        gid = g.optString("id", "")
                        if (gid.isNotBlank()) {
                            prefs.telemetryGistId = gid
                            break
                        }
                    }
                }
            }
        }
        if (gid.isBlank()) return null
        val (gCode, gBody, _) = httpRequest("GET", "https://api.github.com/gists/$gid", ghTok, timeoutMs = 7000)
        if (gCode == 404) {
            prefs.telemetryGistId = ""
            return null
        }
        if (gCode != 200 || gBody.isBlank()) return null
        val gObj = JSONObject(gBody)
        val fileObj = gObj.optJSONObject("files")?.optJSONObject("badgym-workstation-telemetry.json") ?: return null
        val rawUrl = fileObj.optString("raw_url", "")
        val content = fileObj.optString("content", "")
        if (content.isNotBlank() && !fileObj.optBoolean("truncated", false)) {
            return content
        }
        if (rawUrl.isNotBlank()) {
            val (rCode, rBody, _) = httpRequest("GET", rawUrl, ghTok, timeoutMs = 7000)
            if (rCode == 200 && rBody.isNotBlank()) return rBody
        }
        return null
    }

    private fun parseTelemetryJson(
        body: String,
        reachable: Boolean,
        fromCache: Boolean,
        sourceLabel: String = "Monitor",
        err: String? = null,
        pulse: ServerPulse? = null,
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

        val ledger = obj.optJSONObject("quota_ledger") ?: JSONObject()
        val sessionsArr = ledger.optJSONArray("recent_sessions")
        val sessions = ArrayList<SessionHistoryItem>()
        if (sessionsArr != null) {
            for (i in 0 until sessionsArr.length()) {
                val s = sessionsArr.optJSONObject(i) ?: continue
                sessions.add(
                    SessionHistoryItem(
                        startedIso = s.optString("started_iso", ""),
                        durationSec = s.optInt("duration_sec", 0),
                        coreHours = s.optDouble("core_hours", 0.0),
                        endReason = s.optString("end_reason", ""),
                    ),
                )
            }
        }
        val errArr = obj.optJSONArray("error_log_tail")
        val errLogs = ArrayList<String>()
        if (errArr != null) {
            for (i in 0 until errArr.length()) errLogs.add(errArr.optString(i))
        }
        val skillsInv = health.optJSONObject("skills_inventory") ?: JSONObject()
        val skillsCount = skillsInv.optInt("count", 0)
        val liveArr = obj.optJSONArray("live_output_tail")
        val liveOutputLogs = ArrayList<String>()
        if (liveArr != null) {
            for (i in 0 until liveArr.length()) liveOutputLogs.add(liveArr.optString(i))
        }
        val dailyArr = ledger.optJSONArray("daily_breakdown")
        val dailyList = ArrayList<DailyQuotaItem>()
        if (dailyArr != null) {
            for (i in 0 until dailyArr.length()) {
                val d = dailyArr.optJSONObject(i) ?: continue
                dailyList.add(
                    DailyQuotaItem(
                        date = d.optString("date", ""),
                        minutes = d.optDouble("minutes", 0.0),
                        coreHours = d.optDouble("core_hours", 0.0),
                        sessions = d.optInt("sessions", 0),
                    ),
                )
            }
        }
        val limitCh = ledger.optDouble("free_quota_core_hours_limit", 120.0)
        val usedCh = ledger.optDouble("month_core_hours_est", 0.0)
        val remCh = if (ledger.has("remaining_core_hours")) {
            ledger.optDouble("remaining_core_hours", 120.0)
        } else {
            (limitCh - usedCh).coerceAtLeast(0.0)
        }
        val remWall2c = if (ledger.has("remaining_wall_hours_2core")) {
            ledger.optDouble("remaining_wall_hours_2core", remCh / 2.0)
        } else {
            remCh / 2.0
        }
        val usedPct = if (ledger.has("quota_used_pct")) {
            ledger.optDouble("quota_used_pct", 0.0)
        } else {
            ((usedCh / limitCh) * 100.0).coerceIn(0.0, 100.0)
        }

        val agStartedMs = obj.optLong("antigem_started_epoch_ms", 0L)
        val agentsArr = obj.optJSONArray("active_agents")
        val agentsList = ArrayList<String>()
        if (agentsArr != null) {
            for (i in 0 until agentsArr.length()) {
                agentsArr.optString(i).takeIf { it.isNotBlank() }?.let { agentsList.add(it) }
            }
        }
        val cpuTopStr = obj.optString("cpu_top", "")
        val pBars = ArrayList<ProcessBarItem>()
        obj.optJSONArray("process_bars")?.let { arr ->
            for (i in 0 until arr.length()) {
                val pb = arr.optJSONObject(i) ?: continue
                pBars.add(ProcessBarItem(pb.optInt("pid", 0), pb.optString("name", ""), pb.optDouble("cpu_pct", 0.0), pb.optDouble("mem_mb", 0.0)))
            }
        }
        val svcLogs = ArrayList<String>()
        obj.optJSONArray("service_logs")?.let { arr ->
            for (i in 0 until arr.length()) arr.optString(i).takeIf { it.isNotBlank() }?.let { svcLogs.add(it) }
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
            autoStopThresholdSeconds = obj.optInt("auto_stop_threshold_seconds", 600),
            toolsInstalled = toolsInv.optInt("installed_count", readyTools.size),
            toolsTotal = toolsInv.optInt("total_count", readyTools.size + missingTools.size),
            readyTools = readyTools,
            missingTools = missingTools,
            mcpReady = mcpReady,
            mcpTotal = mcpTotal,
            antigemWebUp = if (pulse?.reachable == true) pulse.antigemWeb else health.optBoolean("antigem_web_running", false),
            antigemBridgeRunning = if (pulse?.reachable == true) pulse.antigemBridge else health.optBoolean("antigem_bridge_running", false),
            antigemStartedEpochMs = agStartedMs,
            activeAgents = agentsList,
            cpuTop = cpuTopStr,
            chromiumRunning = if (pulse?.reachable == true) pulse.chromium else health.optBoolean("chromium_cdp_running", false),
            desktopRunning = if (pulse?.reachable == true) pulse.desktop else health.optBoolean("desktop_running", false),
            antigemLaunchUrl = health.optString("antigem_launch_url", ""),
            tailscaleIp = health.optString("tailscale_ip", ""),
            activeTaskCount = activeTasks,
            failedTaskCount = failedTasks,
            recentTasks = tasksList,
            monthLabel = ledger.optString("month", ""),
            monthCoreHoursEst = usedCh,
            monthTotalMinutes = ledger.optDouble("month_total_minutes", 0.0),
            monthSessionsCount = ledger.optInt("month_sessions_count", 0),
            quotaLimitCoreHours = limitCh,
            remainingCoreHours = remCh,
            remainingWallHours2Core = remWall2c,
            quotaUsedPct = usedPct,
            todayDate = ledger.optString("today_date", ""),
            todayMinutes = ledger.optDouble("today_minutes", 0.0),
            todayCoreHours = ledger.optDouble("today_core_hours", 0.0),
            todaySessionsCount = ledger.optInt("today_sessions_count", 0),
            last24hMinutes = ledger.optDouble("last_24h_minutes", 0.0),
            last48hMinutes = ledger.optDouble("last_48h_minutes", 0.0),
            twoDayMinutes = ledger.optDouble("two_day_minutes", 0.0),
            remainingDaysAt2h = ledger.optDouble("remaining_days_at_2h", 30.0),
            processBars = pBars,
            serviceLogs = svcLogs,
            dailyBreakdown = dailyList,
            recentSessions = sessions,
            errorLogs = errLogs,
            skillsCount = skillsCount,
            liveOutputLogs = liveOutputLogs,
            sourceLabel = sourceLabel,
            errorText = err,
        )
    }

    fun dispatchWorkflow(
        prefs: HudPrefs,
        workflowFile: String,
        refBranch: String,
        inputsJson: String = "{}",
    ): Pair<Boolean, String> {
        if (prefs.githubToken.isBlank()) {
            return false to "GitHub Token required to trigger workflows"
        }
        return try {
            val payload = JSONObject().apply {
                put("ref", refBranch)
                put("inputs", JSONObject(inputsJson))
            }.toString()
            val url = "https://api.github.com/repos/${prefs.repo}/actions/workflows/$workflowFile/dispatches"
            val (code, body, _) = httpRequest("POST", url, prefs.githubToken, payload)
            if (code in 200..299) {
                true to "Triggered $workflowFile ($refBranch) ✓"
            } else {
                val msg = try {
                    JSONObject(body).optString("message", body.take(120))
                } catch (_: Throwable) {
                    body.take(120)
                }
                false to "CI dispatch HTTP $code: $msg"
            }
        } catch (t: Throwable) {
            false to "CI dispatch error: ${t.localizedMessage}"
        }
    }

    fun postMonitorAction(
        prefs: HudPrefs,
        apiPath: String,
        jsonBody: String = "{}",
    ): Pair<Boolean, String> {
        val base = prefs.monitorUrl.trim().trimEnd('/')
        if (base.isBlank()) {
            return false to "Set Monitor URL (http://100.x.x.x:8787) below for direct cloud actions"
        }
        return try {
            val (code, body, _) = httpRequest("POST", "$base$apiPath", prefs.monitorToken, jsonBody, timeoutMs = 8000)
            if (code in 200..299) {
                val note = try {
                    val j = JSONObject(body)
                    when {
                        j.has("freed_summary") -> "Disk cleaned: ${j.optString("freed_summary")}"
                        j.has("status") -> "Cloud action OK (${j.optString("status")})"
                        else -> "Cloud action sent ✓"
                    }
                } catch (_: Throwable) {
                    "Cloud action sent ✓"
                }
                true to note
            } else {
                false to "Monitor HTTP $code: ${body.take(100)}"
            }
        } catch (t: Throwable) {
            false to "Monitor unreachable: ${t.localizedMessage}"
        }
    }

    fun sendCloudTask(
        prefs: HudPrefs,
        agent: String,
        prompt: String,
        autoStop: Boolean,
    ): Pair<Boolean, String> {
        val clean = prompt.trim()
        if (clean.isBlank()) {
            return false to "Enter a prompt or shell command first"
        }
        val body = JSONObject().apply {
            put("agent", agent)
            put("prompt", clean)
            put("auto_stop", autoStop)
        }.toString()
        return postMonitorAction(prefs, "/api/tasks", body)
    }

    fun requestDeviceCode(): Map<String, String> {
        val body = "client_id=178c6fc778ccc68e1d6a&scope=" + URLEncoder.encode("repo codespace gist", "UTF-8")
        val (code, resp, _) = httpFormPost("https://github.com/login/device/code", body)
        if (code !in 200..299) {
            return mapOf("error" to "GitHub HTTP $code: ${resp.take(120)}")
        }
        val obj = JSONObject(resp)
        return mapOf(
            "device_code" to obj.optString("device_code", ""),
            "user_code" to obj.optString("user_code", ""),
            "verification_uri" to obj.optString("verification_uri", "https://github.com/login/device"),
            "interval" to obj.optInt("interval", 5).toString(),
        )
    }

    fun pollDeviceToken(deviceCode: String): Map<String, String> {
        val body = "client_id=178c6fc778ccc68e1d6a&device_code=" +
            URLEncoder.encode(deviceCode, "UTF-8") +
            "&grant_type=" + URLEncoder.encode("urn:ietf:params:oauth:grant-type:device_code", "UTF-8")
        val (code, resp, _) = httpFormPost("https://github.com/login/oauth/access_token", body)
        if (code !in 200..299) {
            return mapOf("error" to "HTTP $code")
        }
        val obj = JSONObject(resp)
        return mapOf(
            "access_token" to obj.optString("access_token", ""),
            "error" to obj.optString("error", ""),
        )
    }

    private fun httpFormPost(urlStr: String, formBody: String): Triple<Int, String, Int> {
        val conn = (URL(urlStr).openConnection() as HttpURLConnection).apply {
            requestMethod = "POST"
            connectTimeout = 9000
            readTimeout = 9000
            doOutput = true
            setRequestProperty("Accept", "application/json")
            setRequestProperty("Content-Type", "application/x-www-form-urlencoded")
            setRequestProperty("User-Agent", "BadGymRunnerHud/1.3")
            outputStream.use { it.write(formBody.toByteArray(Charsets.UTF_8)) }
        }
        return try {
            val code = conn.responseCode
            val stream = if (code in 200..299) conn.inputStream else conn.errorStream
            val body = if (stream != null) BufferedReader(InputStreamReader(stream)).use { it.readText() } else ""
            Triple(code, body, -1)
        } finally {
            conn.disconnect()
        }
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

    fun parseIso(raw: String?): Long {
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
