package com.badgym.runner_hud

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class HudCoreLogicTest {
    @Test
    fun formatDuration_formatsMinutesAndHours() {
        assertEquals("00:00", GitHubRunnerClient.formatDuration(0L))
        assertEquals("01:05", GitHubRunnerClient.formatDuration(65_000L))
        assertEquals("1h 02m 03s", GitHubRunnerClient.formatDuration((3600L + 120L + 3L) * 1000L))
    }

    @Test
    fun parseIso_parsesValidAndRejectsInvalid() {
        assertTrue(GitHubRunnerClient.parseIso("2026-12-29T05:00:00Z") > 0L)
        assertEquals(0L, GitHubRunnerClient.parseIso(""))
        assertEquals(0L, GitHubRunnerClient.parseIso("null"))
        assertEquals(0L, GitHubRunnerClient.parseIso("not-a-date"))
    }

    @Test
    fun codespaceStatus_flagsActiveAndTransitioningCorrectly() {
        val active = CodespaceStatus("cs", "Available", "2c", "basicLinux32gb", "", 30)
        assertTrue(active.isActive)
        assertFalse(active.isTransitioning)

        val starting = active.copy(state = "Starting")
        assertFalse(starting.isActive)
        assertTrue(starting.isTransitioning)

        val stopping = active.copy(state = "ShuttingDown")
        assertFalse(stopping.isActive)
        assertTrue(stopping.isTransitioning)

        val down = active.copy(state = "Shutdown")
        assertFalse(down.isActive)
        assertFalse(down.isTransitioning)
    }

    @Test
    fun defaultMonitorUrl_usesTailscaleFunnelPort8443() {
        assertTrue(HudPrefs.DEFAULT_MONITOR_URL.startsWith("https://"))
        assertTrue(HudPrefs.DEFAULT_MONITOR_URL.endsWith(":8443"))
    }

    @Test
    fun workspaceTabs_haveDistinctStableKeys() {
        val tabs = setOf(
            MainActivity.TAB_HUD,
            MainActivity.TAB_ANTIGEM,
            MainActivity.TAB_BROWSER,
            MainActivity.TAB_MONITOR,
        )
        assertEquals(4, tabs.size)
        assertEquals("antigem", MainActivity.TAB_ANTIGEM)
    }

    @Test
    fun themeResolution_supportsLightDarkAndCustomHexSafety() {
        val pearl = HudPrefs.resolveTheme("pearl")
        assertTrue(pearl.isLight)
        assertEquals("#0F172A", pearl.textHex)

        val obsidian = HudPrefs.resolveTheme("obsidian")
        assertFalse(obsidian.isLight)
        assertEquals("#A3E635", obsidian.accentHex)

        val customLight = HudPrefs.resolveTheme("custom", "#ffffff", "#f5f5f5", "10b981")
        assertTrue(customLight.isLight)
        assertEquals("#FFFFFF", customLight.bgHex)
        assertEquals("#10B981", customLight.accentHex)

        assertEquals("#090D16", HudPrefs.safeHex("bad-hex", "#090D16"))
    }

    @Test
    fun normalizeBrowserUrl_handlesHttpDomainsAndSearchQueries() {
        assertEquals("https://github.com/codespaces", HudPrefs.normalizeBrowserUrl("https://github.com/codespaces"))
        assertEquals("https://figma.com", HudPrefs.normalizeBrowserUrl("figma.com"))
        val search = HudPrefs.normalizeBrowserUrl("flutter webview tutorial")
        assertTrue(search.startsWith("https://www.google.com/search?q="))
    }

    @Test
    fun formatVersionBadge_formatsSemverAndBuild() {
        assertEquals("v3.1.0 · #20", HudPrefs.formatVersionBadge("3.1.0", 20L))
        assertEquals("v1.0.5 · #275", HudPrefs.formatVersionBadge("v1.0.5", 275L))
        assertEquals("v0.0.0 · #1", HudPrefs.formatVersionBadge(null, 1L))
    }
}
