package com.amaltracker.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class MissedAlarmRecoveryPolicyTest {
    private val minute = 60_000L
    private val now = 1_800_000_000_000L

    @Test
    fun `nothing missed rings nothing`() {
        assertNull(MissedAlarmRecoveryPolicy.occurrenceToRing(emptyList(), now))
    }

    @Test
    fun `a miss within 60 minutes still rings`() {
        val pastDue = listOf("fajr_today" to now - 59 * minute)
        assertEquals("fajr_today", MissedAlarmRecoveryPolicy.occurrenceToRing(pastDue, now))
    }

    @Test
    fun `exactly 60 minutes late still rings`() {
        val pastDue = listOf("fajr_today" to now - 60 * minute)
        assertEquals("fajr_today", MissedAlarmRecoveryPolicy.occurrenceToRing(pastDue, now))
    }

    @Test
    fun `a miss more than 60 minutes ago does not ring`() {
        val pastDue = listOf("fajr_today" to now - 61 * minute)
        assertNull(MissedAlarmRecoveryPolicy.occurrenceToRing(pastDue, now))
    }

    @Test
    fun `only the latest of several missed days is considered`() {
        val pastDue = listOf(
            "day1" to now - 2 * 24 * 60 * minute,
            "day3" to now - 10 * minute,
            "day2" to now - 24 * 60 * minute
        )
        assertEquals("day3", MissedAlarmRecoveryPolicy.occurrenceToRing(pastDue, now))
    }

    @Test
    fun `older misses never ring even when the latest is too late`() {
        val pastDue = listOf(
            "day1" to now - 2 * 24 * 60 * minute,
            "day2" to now - 3 * 60 * minute
        )
        assertNull(MissedAlarmRecoveryPolicy.occurrenceToRing(pastDue, now))
    }
}
