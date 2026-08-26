package com.amaltracker.app.widgets

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDateTime
import java.time.ZoneId

class WidgetSnapshotDateTest {
    private val dhaka = ZoneId.of("Asia/Dhaka")

    @Test
    fun currentSnapshotMatchesLocalCalendarDate() {
        val now = LocalDateTime.of(2026, 8, 26, 23, 59)
            .atZone(dhaka)
            .toInstant()
            .toEpochMilli()

        assertTrue(WidgetSnapshotDate.isCurrent("2026-08-26", now, dhaka))
        assertFalse(WidgetSnapshotDate.isCurrent("2026-08-25", now, dhaka))
    }

    @Test
    fun nextMidnightUsesCalendarBoundaryAcrossDst() {
        val newYork = ZoneId.of("America/New_York")
        val now = LocalDateTime.of(2026, 3, 8, 12, 0)
            .atZone(newYork)
            .toInstant()
            .toEpochMilli()

        val nextMidnight = WidgetSnapshotDate.nextMidnightMillis(now, newYork)
        val localResult = java.time.Instant.ofEpochMilli(nextMidnight)
            .atZone(newYork)

        assertEquals(2026, localResult.year)
        assertEquals(3, localResult.monthValue)
        assertEquals(9, localResult.dayOfMonth)
        assertEquals(0, localResult.hour)
        assertEquals(0, localResult.minute)
    }
}
