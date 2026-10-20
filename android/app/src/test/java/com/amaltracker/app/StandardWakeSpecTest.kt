package com.amaltracker.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Audit #11: standard wakes are stored so they can be armed again after boot. */
class StandardWakeSpecTest {
    private val spec = StandardWakeSpec(
        ruleId = "rule",
        notificationId = 1234,
        fallbackNotificationId = 1234,
        requestCode = 987,
        triggerAtMillis = 2_000L,
        payload = "{\"kind\":\"reminder\",\"missionDhikrText\":\"a; b\"}",
        title = "ফজর",
        body = "ওয়াক্ত চলছে",
        deliveryMode = "gentle_beep",
        channelId = "gentle_v6",
        targetType = "prayer",
        targetId = "fajr",
        scheduleType = "fixed_time",
        occurrenceId = "rule:2000",
        scheduledTriggerMillis = 2_000L
    )

    @Test
    fun roundTrip() {
        assertEquals(spec, StandardWakeSpec.fromJson(spec.toJson()))
    }

    @Test
    fun brokenOrEmptyIsNull() {
        assertNull(StandardWakeSpec.fromJson(null))
        assertNull(StandardWakeSpec.fromJson(""))
        assertNull(StandardWakeSpec.fromJson("{not json"))
        assertNull(StandardWakeSpec.fromJson("{\"notificationId\":1}"))
    }

    @Test
    fun onlyFutureWakesAreRestored() {
        assertTrue(spec.shouldRestore(1_999L))
        assertFalse(spec.shouldRestore(2_000L))
        assertFalse(spec.shouldRestore(5_000L))
    }

    @Test
    fun snoozeOccurrencesAreRecognised() {
        assertTrue(NativeFullScreenReminderScheduler.isSnoozeOccurrence("r1", "r1:1700000000000"))
        assertFalse(NativeFullScreenReminderScheduler.isSnoozeOccurrence("r1", "r1_2026-10-20_05-30"))
        assertFalse(NativeFullScreenReminderScheduler.isSnoozeOccurrence("r1", "r1_2026-10-20_full_screen"))
        assertFalse(NativeFullScreenReminderScheduler.isSnoozeOccurrence("r1", "r10:1700000000000"))
        assertFalse(NativeFullScreenReminderScheduler.isSnoozeOccurrence("", ":1"))
    }
}
