package com.amaltracker.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class FullScreenReminderPayloadTest {
    private fun payload(
        mode: String = FullScreenReminderPayload.SILENT_MODE,
        occurrenceId: String = "rule-1:1000"
    ) = FullScreenReminderPayload(
        ruleId = "rule-1",
        occurrenceId = occurrenceId,
        notificationId = 101,
        title = "Reminder",
        body = "Body",
        triggerAtMillis = 1000L,
        payload = "{}",
        deliveryMode = mode,
        dismissLabel = "Dismiss",
        snoozeLabel = "Remind in 10 minutes",
        openLabel = "Open app"
    )

    @Test
    fun supportedModesPreserveSilentAndGentleSemantics() {
        assertTrue(payload().isValid())
        assertTrue(payload().isSilent)
        assertTrue(payload(FullScreenReminderPayload.GENTLE_MODE).isValid())
        assertFalse(payload(FullScreenReminderPayload.GENTLE_MODE).isSilent)
        assertFalse(payload("strong_alarm").isValid())
    }

    @Test
    fun requestCodeIsDeterministicPerOccurrence() {
        val first = NativeFullScreenReminderScheduler.requestCode(
            "rule-1",
            "rule-1:1000"
        )
        val same = NativeFullScreenReminderScheduler.requestCode(
            "rule-1",
            "rule-1:1000"
        )
        val different = NativeFullScreenReminderScheduler.requestCode(
            "rule-1",
            "rule-1:2000"
        )

        assertEquals(first, same)
        assertNotEquals(first, different)
        assertTrue(first > 0)
    }
}
