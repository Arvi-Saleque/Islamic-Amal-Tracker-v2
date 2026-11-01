package com.amaltracker.app

import org.junit.Assert.assertEquals
import org.junit.Test

class ScreenTimeUsageTest {
    private val r = ScreenTimeUsage.RESUMED
    private val p = ScreenTimeUsage.PAUSED

    private fun e(pkg: String, type: Int, minute: Long) =
        UsageEventLite(pkg, type, minute * 60_000)

    @Test
    fun countsForegroundTimeInsideTheWindowOnly() {
        val events = listOf(
            e("yt", r, 50), // opened before the window
            e("yt", p, 70),
            e("fb", r, 80),
            e("fb", p, 95),
            e("yt", r, 100),
            e("yt", p, 130), // runs past the window
        )
        val totals = ScreenTimeUsage.foregroundMs(events, 60 * 60_000, 120 * 60_000, Long.MAX_VALUE)
        assertEquals(30L * 60_000, totals["yt"]) // 60..70 + 100..120
        assertEquals(15L * 60_000, totals["fb"])
    }

    @Test
    fun switchingAppsAndScreenOffCloseTheOpenApp() {
        val events = listOf(
            e("a", r, 0),
            e("b", r, 10), // no pause for a
            e("b", ScreenTimeUsage.SCREEN_OFF, 25),
            e("b", p, 40), // late pause after screen off is ignored
        )
        val totals = ScreenTimeUsage.foregroundMs(events, 0, 60 * 60_000, Long.MAX_VALUE)
        assertEquals(10L * 60_000, totals["a"])
        assertEquals(15L * 60_000, totals["b"])
    }

    @Test
    fun anAppStillOpenCountsUntilNow() {
        val events = listOf(e("a", r, 10))
        val totals = ScreenTimeUsage.foregroundMs(events, 0, 60 * 60_000, 25 * 60_000)
        assertEquals(15L * 60_000, totals["a"])
    }

    @Test
    fun countsUnlocksAndDropsExcludedPackages() {
        val events = listOf(
            e("", ScreenTimeUsage.KEYGUARD_HIDDEN, 5),
            e("", ScreenTimeUsage.KEYGUARD_HIDDEN, 30),
            e("", ScreenTimeUsage.KEYGUARD_HIDDEN, 90),
        )
        assertEquals(2, ScreenTimeUsage.unlocks(events, 0, 60 * 60_000))
        assertEquals(
            mapOf("yt" to 1L),
            ScreenTimeUsage.withoutPackages(mapOf("yt" to 1L, "launcher" to 5L), setOf("launcher")),
        )
    }
}
