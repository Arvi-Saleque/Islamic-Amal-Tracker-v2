package com.amaltracker.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class StrictLockPolicyTest {
    private val min = 60_000L

    private val raw = """
        {
          "windows": [
            {"id": "dhuhr-1", "prayer": "dhuhr", "day": "2026-11-02", "startMs": ${100 * 60_000L}, "endMs": ${130 * 60_000L}},
            {"id": "bad", "prayer": "asr", "day": "2026-11-02", "startMs": 5, "endMs": 5},
            {"id": "asr-1", "prayer": "asr", "day": "2026-11-02", "startMs": ${300 * 60_000L}, "endMs": ${330 * 60_000L}}
          ],
          "blocked": ["com.google.android.youtube", "com.android.dialer", ""],
          "sentence": "I open this app knowingly in salah time",
          "waitSeconds": 30,
          "unlockMinutes": 10,
          "maxUnlocksPerDay": 3,
          "labels": {"title": "Time for {prayer}", "prayerNames": {"dhuhr": "Dhuhr"}}
        }
    """.trimIndent()

    @Test
    fun parsesThePlanAndDropsEmptyWindows() {
        val config = StrictLockConfig.parse(raw)
        assertEquals(listOf("dhuhr-1", "asr-1"), config.windows.map { it.id })
        assertEquals(setOf("com.google.android.youtube", "com.android.dialer"), config.blocked)
        assertEquals("Dhuhr", config.labels.prayerName("dhuhr"))
        assertEquals("asr", config.labels.prayerName("asr"))
        assertEquals(StrictLockConfig.EMPTY, StrictLockConfig.parse("not json"))
    }

    @Test
    fun activeWindowAndNextStartSkipEndedOnes() {
        val config = StrictLockConfig.parse(raw)
        assertEquals("dhuhr-1", StrictLockPolicy.activeWindow(config, 110 * min, emptySet())?.id)
        assertNull(StrictLockPolicy.activeWindow(config, 110 * min, setOf("dhuhr-1")))
        assertNull(StrictLockPolicy.activeWindow(config, 130 * min, emptySet()))
        assertEquals(110 * min, StrictLockPolicy.nextStart(config, 110 * min, emptySet()))
        assertEquals(300 * min, StrictLockPolicy.nextStart(config, 110 * min, setOf("dhuhr-1")))
        assertNull(StrictLockPolicy.nextStart(config, 400 * min, emptySet()))
    }

    @Test
    fun blocksOnlyListedAppsInAWindowAndNotWhenUnlocked() {
        val config = StrictLockConfig.parse(raw)
        val yt = "com.google.android.youtube"
        assertTrue(StrictLockPolicy.shouldBlock(config, yt, 110 * min, emptySet(), emptyMap()))
        assertFalse(StrictLockPolicy.shouldBlock(config, yt, 200 * min, emptySet(), emptyMap()))
        assertFalse(StrictLockPolicy.shouldBlock(config, "com.whatsapp", 110 * min, emptySet(), emptyMap()))
        assertFalse(
            "the phone app is never locked",
            StrictLockPolicy.shouldBlock(config, "com.android.dialer", 110 * min, emptySet(), emptyMap()),
        )
        assertFalse(StrictLockPolicy.shouldBlock(config, yt, 110 * min, emptySet(), mapOf(yt to 115 * min)))
        assertTrue(StrictLockPolicy.shouldBlock(config, yt, 116 * min, emptySet(), mapOf(yt to 115 * min)))
        assertFalse(StrictLockPolicy.shouldBlock(config, yt, 110 * min, setOf("dhuhr-1"), emptyMap()))
    }

    private val focusRaw = """
        {
          "kind": "focus",
          "windows": [
            {"id": "timer:abc:0", "day": "2026-11-02", "startMs": ${100 * 60_000L}, "endMs": ${150 * 60_000L}, "title": "Study", "source": "timer:abc"},
            {"id": "time:study@2026-11-02", "day": "2026-11-02", "startMs": ${200 * 60_000L}, "endMs": ${260 * 60_000L}, "title": "Study"}
          ],
          "blocked": ["com.google.android.youtube", "com.whatsapp"],
          "sentence": "",
          "maxUnlocksPerDay": 20
        }
    """.trimIndent()

    @Test
    fun focusPlanAndSeveralKinds() {
        val salah = StrictLockConfig.parse(raw)
        val focus = StrictLockConfig.parse(focusRaw)
        assertEquals("focus", focus.kind)
        assertEquals("salah", salah.kind)
        assertFalse(focus.canMarkPrayed)
        assertTrue(salah.canMarkPrayed)
        assertEquals("Study", focus.windows.first().title)
        assertEquals("timer:abc", focus.windows.first().source)

        val configs = listOf(salah, focus)
        val yt = "com.google.android.youtube"
        // 110 min: both run; salah wins for YouTube, WhatsApp only by focus.
        assertEquals("salah", StrictLockPolicy.blockingLock(configs, yt, 110 * min, emptySet(), emptyMap())?.config?.kind)
        assertEquals("focus", StrictLockPolicy.blockingLock(configs, "com.whatsapp", 110 * min, emptySet(), emptyMap())?.config?.kind)
        assertEquals(2, StrictLockPolicy.activeLocks(configs, 110 * min, emptySet()).size)
        assertNull(StrictLockPolicy.blockingLock(configs, yt, 110 * min, emptySet(), mapOf(yt to 120 * min)))
        assertNull(StrictLockPolicy.blockingLock(configs, "com.android.dialer", 110 * min, emptySet(), emptyMap()))
        // 140 min: only focus runs.
        assertEquals("focus", StrictLockPolicy.blockingLock(configs, yt, 140 * min, emptySet(), emptyMap())?.config?.kind)
        assertEquals(200 * min, StrictLockPolicy.nextStart(configs, 160 * min, emptySet()))
    }

    @Test
    fun timerWindowsEndWhenTheTimerIsPausedOrStopped() {
        val focus = listOf(StrictLockConfig.parse(focusRaw))
        val running = """{"v":1,"id":"abc","segments":[[1,2],[3,null]],"stoppedAt":null}"""
        val paused = """{"v":1,"id":"abc","segments":[[1,2]],"stoppedAt":null}"""
        val stopped = """{"v":1,"id":"abc","segments":[[1,null]],"stoppedAt":5}"""
        val other = """{"v":1,"id":"xyz","segments":[[1,null]]}"""
        assertTrue(StrictLockPolicy.timerRunning(running, "abc"))
        assertFalse(StrictLockPolicy.timerRunning(paused, "abc"))
        assertFalse(StrictLockPolicy.timerRunning(stopped, "abc"))
        assertFalse(StrictLockPolicy.timerRunning(other, "abc"))
        assertFalse(StrictLockPolicy.timerRunning(null, "abc"))
        assertEquals(emptySet<String>(), StrictLockPolicy.stoppedTimerWindows(focus, running))
        // Only the timer window ends; the routine time window stays.
        assertEquals(setOf("timer:abc:0"), StrictLockPolicy.stoppedTimerWindows(focus, paused))
        assertEquals(setOf("timer:abc:0"), StrictLockPolicy.stoppedTimerWindows(focus, null))
    }

    @Test
    fun unlocksAndSentence() {
        val config = StrictLockConfig.parse(raw)
        assertEquals(3, StrictLockPolicy.unlocksLeft(config, 0))
        assertEquals(0, StrictLockPolicy.unlocksLeft(config, 5))
        assertTrue(StrictLockPolicy.sentenceMatches("I open  this app", "  I open this  app "))
        assertFalse(StrictLockPolicy.sentenceMatches("I open this app", "I open this"))
        assertFalse(StrictLockPolicy.sentenceMatches("", ""))
        // Case, punctuation and hidden joiners don't count.
        assertTrue(StrictLockPolicy.sentenceMatches("I am leaving my focus time knowingly", "i am leaving my focus time knowingly."))
        assertTrue(StrictLockPolicy.sentenceMatches("জেনে-বুঝে খুলছি", "জেনে বুঝে\u200C খুলছি"))
        assertFalse(StrictLockPolicy.sentenceMatches("...", "!!"))
        assertEquals("Time for Dhuhr", StrictLockPolicy.fill("Time for {prayer}", mapOf("prayer" to "Dhuhr")))
    }
}
