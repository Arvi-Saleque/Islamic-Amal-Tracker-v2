package com.amaltracker.app

import java.time.LocalDateTime
import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class FixedStrongAlarmRolloverTest {
    private val dhaka = ZoneId.of("Asia/Dhaka")
    private val fixed = FixedStrongAlarmRollover.FIXED_TIME_SCHEDULE_TYPE

    private fun millis(text: String): Long =
        LocalDateTime.parse(text).atZone(dhaka).toInstant().toEpochMilli()

    @Test
    fun `a fired alarm rolls over to the same time next week`() {
        val next = FixedStrongAlarmRollover.next(
            ruleId = "rule-1",
            occurrenceId = "rule-1_2026-10-20_03-30",
            scheduleType = fixed,
            nowMillis = millis("2026-10-20T03:30:05"),
            zone = dhaka
        )!!
        assertEquals("rule-1_2026-10-27_03-30", next.occurrenceId)
        assertEquals(millis("2026-10-27T03:30:00"), next.triggerAtMillis)
    }

    @Test
    fun `rule ids with underscores keep working`() {
        val next = FixedStrongAlarmRollover.next(
            ruleId = "core_prayer_fajr",
            occurrenceId = "core_prayer_fajr_2026-12-29_23-05",
            scheduleType = fixed,
            nowMillis = millis("2026-12-29T23:05:00"),
            zone = dhaka
        )!!
        assertEquals("core_prayer_fajr_2027-01-05_23-05", next.occurrenceId)
    }

    @Test
    fun `an occurrence missed for weeks skips to the first one still ahead`() {
        val next = FixedStrongAlarmRollover.next(
            ruleId = "rule-1",
            occurrenceId = "rule-1_2026-10-01_05-00",
            scheduleType = fixed,
            nowMillis = millis("2026-10-20T09:00:00"),
            zone = dhaka
        )!!
        assertEquals("rule-1_2026-10-22_05-00", next.occurrenceId)
    }

    @Test
    fun `prayer-relative alarms are not rolled over`() {
        assertNull(
            FixedStrongAlarmRollover.next(
                ruleId = "rule-1",
                occurrenceId = "rule-1_2026-10-20_04-40",
                scheduleType = "after_prayer_start",
                nowMillis = millis("2026-10-20T04:40:00"),
                zone = dhaka
            )
        )
    }

    @Test
    fun `snoozed and malformed occurrences are not rolled over`() {
        val now = millis("2026-10-20T03:40:00")
        for (occurrenceId in listOf(
            "rule-1_2026-10-20_03-30_snooze_1792440000000",
            "rule-1",
            "other_2026-10-20_03-30",
            "rule-1_2026-13-40_03-30"
        )) {
            assertNull(
                occurrenceId,
                FixedStrongAlarmRollover.next("rule-1", occurrenceId, fixed, now, dhaka)
            )
        }
    }

    @Test
    fun `scheduleType is read from the Flutter payload`() {
        assertEquals(
            "fixed_time",
            FixedStrongAlarmRollover.scheduleTypeOf("""{"kind":"reminder","scheduleType":"fixed_time"}""")
        )
        assertNull(FixedStrongAlarmRollover.scheduleTypeOf("""{"kind":"reminder"}"""))
        assertNull(FixedStrongAlarmRollover.scheduleTypeOf("not json"))
    }
}
