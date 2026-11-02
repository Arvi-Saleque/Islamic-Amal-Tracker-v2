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

    @Test
    fun unlocksAndSentence() {
        val config = StrictLockConfig.parse(raw)
        assertEquals(3, StrictLockPolicy.unlocksLeft(config, 0))
        assertEquals(0, StrictLockPolicy.unlocksLeft(config, 5))
        assertTrue(StrictLockPolicy.sentenceMatches("I open  this app", "  I open this  app "))
        assertFalse(StrictLockPolicy.sentenceMatches("I open this app", "I open this"))
        assertFalse(StrictLockPolicy.sentenceMatches("", ""))
        assertEquals("Time for Dhuhr", StrictLockPolicy.fill("Time for {prayer}", mapOf("prayer" to "Dhuhr")))
    }
}
