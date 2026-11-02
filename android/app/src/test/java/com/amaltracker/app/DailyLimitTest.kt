package com.amaltracker.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class DailyLimitTest {
    private val min = 60_000L
    private val yt = "com.google.android.youtube"
    private val fb = "com.facebook.katana"
    private val game = "com.example.game"

    private val raw = """
        {
          "kind": "limit",
          "apps": {"$yt": 60, "bad": 0},
          "total": 90,
          "totalApps": ["$yt", "$fb", "$game"],
          "warnMinutes": 5,
          "sentence": "x",
          "maxUnlocksPerDay": 3,
          "totalName": "Time-wasting apps",
          "warnTitle": "{title}: {minutes} min left",
          "labels": {"title": "{title}: today's limit is used up"}
        }
    """.trimIndent()

    @Test
    fun parses() {
        val config = DailyLimitConfig.parse(raw)
        assertTrue(config.isActive)
        assertEquals(mapOf(yt to 60 * min), config.apps)
        assertEquals(90 * min, config.totalMs)
        assertEquals("limit", config.lock.kind)
        assertFalse(config.lock.canMarkPrayed)
        assertTrue(config.lock.windows.isEmpty())
        assertFalse(DailyLimitConfig.parse("{}").isActive)
        assertFalse(DailyLimitConfig.parse("nope").isActive)
    }

    @Test
    fun ownLimitThenTotal() {
        val config = DailyLimitConfig.parse(raw)
        assertTrue(DailyLimitPolicy.relevant(config, yt))
        assertTrue(DailyLimitPolicy.relevant(config, game))
        assertFalse(DailyLimitPolicy.relevant(config, "com.whatsapp"))
        assertFalse(DailyLimitPolicy.relevant(config, "com.android.dialer"))

        assertNull(DailyLimitPolicy.hit(config, mapOf(yt to 59 * min), yt))
        val own = DailyLimitPolicy.hit(config, mapOf(yt to 60 * min), yt)
        assertEquals(false, own?.total)
        // YouTube 50 + Facebook 40 = 90: the total is used up for both.
        val usage = mapOf(yt to 50 * min, fb to 40 * min)
        assertEquals(true, DailyLimitPolicy.hit(config, usage, fb)?.total)
        assertEquals(true, DailyLimitPolicy.hit(config, usage, game)?.total)
        assertNull(DailyLimitPolicy.hit(config, usage, "com.whatsapp"))
    }

    @Test
    fun warnsOnceWhenAFewMinutesAreLeft() {
        val config = DailyLimitConfig.parse(raw)
        val w = DailyLimitPolicy.warning(config, mapOf(yt to 56 * min), yt, emptySet())
        assertEquals("app:$yt", w?.key)
        assertEquals(4 * min, w?.leftMs)
        assertNull(DailyLimitPolicy.warning(config, mapOf(yt to 56 * min), yt, setOf("app:$yt")))
        assertNull(DailyLimitPolicy.warning(config, mapOf(yt to 40 * min), yt, emptySet()))
        assertNull("used up: no warning", DailyLimitPolicy.warning(config, mapOf(yt to 60 * min), yt, emptySet()))
        assertEquals("total", DailyLimitPolicy.warning(config, mapOf(fb to 87 * min), game, emptySet())?.key)
    }

    @Test
    fun lockAndLiveTime() {
        val config = DailyLimitConfig.parse(raw)
        val lock = DailyLimitPolicy.lockFor(config, "YouTube", "2026-11-02", 0L, 1000L)
        assertEquals("limit@2026-11-02", lock.window.id)
        assertEquals("YouTube", lock.window.title)
        assertEquals("limit", lock.config.kind)
        val live = DailyLimitPolicy.withLive(mapOf(yt to 10L), yt, 100L, 150L)
        assertEquals(60L, live[yt])
        assertEquals(mapOf(yt to 10L), DailyLimitPolicy.withLive(mapOf(yt to 10L), null, 100L, 150L))
    }
}
