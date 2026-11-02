package com.amaltracker.app

import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZonedDateTime
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class DhikrIntervalPlannerTest {
    private val dhaka = ZoneId.of("Asia/Dhaka")
    private val day = LocalDate.of(2026, 10, 20)

    private fun at(text: String): ZonedDateTime =
        LocalDateTime.parse(text).atZone(dhaka)

    private fun hm(time: ZonedDateTime) = "%02d:%02d".format(time.hour, time.minute)

    private fun anchors(date: LocalDate, prayers: List<String> = emptyList()) =
        DhikrDayAnchors(
            fajr = ZonedDateTime.of(date, java.time.LocalTime.of(4, 42), dhaka),
            prayerStarts = prayers.map {
                ZonedDateTime.of(date, java.time.LocalTime.parse(it), dhaka)
            }
        )

    private fun rule(
        kind: DhikrIntervalKind = DhikrIntervalKind.DUROOD,
        interval: Int = 60,
        end: Int = 22 * 60,
        quiet: List<DhikrQuietSlot> = emptyList(),
        paused: LocalDate? = null,
        enabled: Boolean = true
    ) = DhikrIntervalRule(kind, enabled, interval, end, quiet, paused)

    @Test
    fun `every hour from Fajr until the sleep time`() {
        val times = DhikrIntervalPlanner.occurrences(rule(), day, anchors(day)).map(::hm)
        assertEquals("05:42", times.first())
        assertEquals("21:42", times.last())
        assertEquals(17, times.size)
    }

    @Test
    fun `quiet slots and prayer starts are skipped`() {
        val times = DhikrIntervalPlanner.occurrences(
            rule(quiet = listOf(DhikrQuietSlot(14 * 60, 17 * 60))),
            day,
            anchors(day, prayers = listOf("11:48", "15:45", "17:30", "18:45"))
        ).map(::hm)
        // 11:42 is 6 min before Dhuhr, 17:42 is 12 min after Maghrib (kept),
        // 18:42 is 3 min before Isha; 14:42-16:42 are quiet.
        assertTrue("11:42" !in times)
        assertTrue("18:42" !in times)
        assertTrue("17:42" in times)
        assertTrue(times.none { it in listOf("14:42", "15:42", "16:42") })
        assertTrue("13:42" in times)
    }

    @Test
    fun `a quiet slot can run past midnight`() {
        val slot = DhikrQuietSlot(23 * 60, 6 * 60)
        assertTrue(slot.contains(23 * 60 + 30))
        assertTrue(slot.contains(5 * 60 + 59))
        assertTrue(!slot.contains(6 * 60))
        assertTrue(!DhikrQuietSlot(600, 600).contains(600))
    }

    @Test
    fun `a sleep time after midnight belongs to the same window`() {
        val times = DhikrIntervalPlanner.occurrences(
            rule(interval = 120, end = 60),
            day,
            anchors(day)
        )
        assertEquals(at("2026-10-21T00:42"), times.last())
    }

    @Test
    fun `durood and istighfar at the same minute come as one fire`() {
        val fire = DhikrIntervalPlanner.nextFire(
            listOf(rule(), rule(kind = DhikrIntervalKind.ISTIGHFAR)),
            at("2026-10-20T06:00")
        ) { anchors(it) }!!
        assertEquals(at("2026-10-20T06:42"), fire.at)
        assertEquals(listOf(DhikrIntervalKind.DUROOD, DhikrIntervalKind.ISTIGHFAR), fire.kinds)
    }

    @Test
    fun `different intervals give the earlier kind alone`() {
        val fire = DhikrIntervalPlanner.nextFire(
            listOf(rule(interval = 60), rule(kind = DhikrIntervalKind.ISTIGHFAR, interval = 45)),
            at("2026-10-20T05:00")
        ) { anchors(it) }!!
        assertEquals(at("2026-10-20T05:27"), fire.at)
        assertEquals(listOf(DhikrIntervalKind.ISTIGHFAR), fire.kinds)
    }

    @Test
    fun `after the sleep time the next one is after tomorrow's Fajr`() {
        val fire = DhikrIntervalPlanner.nextFire(listOf(rule()), at("2026-10-20T22:30")) {
            anchors(it)
        }!!
        assertEquals(at("2026-10-21T05:42"), fire.at)
        assertEquals(LocalDate.of(2026, 10, 21), fire.windowDate)
    }

    @Test
    fun `not today skips the rest of today only`() {
        val fire = DhikrIntervalPlanner.nextFire(
            listOf(rule(paused = day)),
            at("2026-10-20T09:00")
        ) { anchors(it) }!!
        assertEquals(at("2026-10-21T05:42"), fire.at)
    }

    @Test
    fun `late night fire belongs to yesterday's window`() {
        val fire = DhikrIntervalPlanner.nextFire(
            listOf(rule(interval = 120, end = 60)),
            at("2026-10-21T00:10")
        ) { anchors(it) }!!
        assertEquals(at("2026-10-21T00:42"), fire.at)
        assertEquals(day, fire.windowDate)
    }

    @Test
    fun `without a location Fajr falls back to 5 am`() {
        val fire = DhikrIntervalPlanner.nextFire(listOf(rule()), at("2026-10-20T04:00")) { null }!!
        assertEquals(at("2026-10-20T06:00"), fire.at)
    }

    @Test
    fun `nothing enabled means no fire and intervals are clamped`() {
        assertNull(
            DhikrIntervalPlanner.nextFire(listOf(rule(enabled = false)), at("2026-10-20T06:00")) {
                anchors(it)
            }
        )
        val times = DhikrIntervalPlanner.occurrences(rule(interval = 1), day, anchors(day))
        assertEquals("04:57", hm(times.first()))
    }

    @Test
    fun `not today silences the rest of that day's window only`() {
        val paused = rule(paused = day)
        val anchorsFor: (LocalDate) -> DhikrDayAnchors? = { anchors(it) }
        assertTrue(DhikrIntervalPlanner.isPausedNow(paused, at("2026-10-20T10:13"), anchorsFor))
        assertTrue(DhikrIntervalPlanner.isPausedNow(paused, at("2026-10-20T21:59"), anchorsFor))
        assertFalse(DhikrIntervalPlanner.isPausedNow(paused, at("2026-10-20T22:00"), anchorsFor))
        assertFalse(DhikrIntervalPlanner.isPausedNow(paused, at("2026-10-21T10:00"), anchorsFor))
        assertFalse(DhikrIntervalPlanner.isPausedNow(rule(), at("2026-10-20T10:13"), anchorsFor))
        assertFalse(
            DhikrIntervalPlanner.isPausedNow(
                rule(paused = day, enabled = false),
                at("2026-10-20T10:13"),
                anchorsFor
            )
        )
        // The next fire of a paused rule is the next day's first one.
        val fire = DhikrIntervalPlanner.nextFire(listOf(paused), at("2026-10-20T10:13"), anchorsFor)!!
        assertEquals(at("2026-10-21T05:42"), fire.at)
    }

    @Test
    fun `a sleep time after midnight keeps the pause until then`() {
        val paused = rule(end = 60, paused = day)
        assertEquals(at("2026-10-21T01:00"), DhikrIntervalPlanner.windowEnd(paused, day, anchors(day)))
        assertTrue(DhikrIntervalPlanner.isPausedNow(paused, at("2026-10-21T00:30")) { anchors(it) })
        assertFalse(DhikrIntervalPlanner.isPausedNow(paused, at("2026-10-21T01:00")) { anchors(it) })
    }
}
