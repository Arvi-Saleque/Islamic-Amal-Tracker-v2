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

    private fun a(pkg: String, cls: String, type: Int, minute: Long) =
        UsageEventLite(pkg, type, minute * 60_000, cls)

    @Test
    fun aNewScreenInsideTheSameAppKeepsCounting() {
        // Facebook: the post opens before the feed is stopped.
        val events = listOf(
            a("fb", "Feed", r, 0),
            a("fb", "Feed", p, 5),
            a("fb", "Post", r, 5),
            a("fb", "Feed", ScreenTimeUsage.STOPPED, 5),
            a("fb", "Post", p, 20),
            a("fb", "Feed", r, 20),
            a("fb", "Post", ScreenTimeUsage.STOPPED, 20),
            a("fb", "Feed", p, 30),
            a("fb", "Feed", ScreenTimeUsage.STOPPED, 30),
        )
        val totals = ScreenTimeUsage.foregroundMs(events, 0, 60 * 60_000, Long.MAX_VALUE)
        assertEquals(30L * 60_000, totals["fb"])
    }

    @Test
    fun aScreenOverAnotherOneOfTheSameAppKeepsCounting() {
        // A see-through dialog activity: the one under it stays resumed.
        val events = listOf(
            a("yt", "Watch", r, 0),
            a("yt", "Share", r, 10),
            a("yt", "Share", p, 12),
            a("yt", "Watch", p, 25),
        )
        val totals = ScreenTimeUsage.foregroundMs(events, 0, 60 * 60_000, Long.MAX_VALUE)
        assertEquals(25L * 60_000, totals["yt"])
    }

    @Test
    fun anotherAppOrScreenOffStillEndsTheTime() {
        val events = listOf(
            a("fb", "Feed", r, 0),
            a("fb", "Post", r, 5),
            a("wa", "Chat", r, 10), // Facebook's activities were never paused
            a("wa", "Chat", ScreenTimeUsage.SCREEN_OFF, 15),
            a("fb", "Post", ScreenTimeUsage.STOPPED, 16),
        )
        val totals = ScreenTimeUsage.foregroundMs(events, 0, 60 * 60_000, Long.MAX_VALUE)
        assertEquals(10L * 60_000, totals["fb"])
        assertEquals(5L * 60_000, totals["wa"])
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
