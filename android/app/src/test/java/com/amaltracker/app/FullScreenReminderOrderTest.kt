package com.amaltracker.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class FullScreenReminderOrderTest {
    // 14:33 on some day, in millis.
    private val minute = 29_000_000L * 60_000L

    private fun reminder(id: String, silent: Boolean, at: Long = minute + 5_000L) =
        FullScreenReminderPayload(
            ruleId = id,
            occurrenceId = "$id:$at",
            notificationId = 1,
            title = id,
            body = "",
            triggerAtMillis = at,
            payload = "",
            deliveryMode = if (silent) {
                FullScreenReminderPayload.SILENT_MODE
            } else {
                FullScreenReminderPayload.GENTLE_MODE
            },
            dismissLabel = "",
            snoozeLabel = "",
            openLabel = ""
        )

    @Test
    fun `a gentle reminder of the same minute goes before a silent one`() {
        val silent = reminder("reminder2", silent = true)
        val gentle = reminder("reminder1", silent = false, at = minute + 5_400L)
        // The silent alarm happened to arrive first: the gentle one jumps ahead.
        assertTrue(FullScreenReminderOrder.shouldJumpAhead(silent, gentle))
        // The other way round nothing moves.
        assertFalse(FullScreenReminderOrder.shouldJumpAhead(gentle, silent))
        // Same loudness keeps the arrival order.
        assertFalse(FullScreenReminderOrder.shouldJumpAhead(gentle, reminder("other", silent = false)))
    }

    @Test
    fun `a louder reminder of a later minute does not jump ahead`() {
        val silent = reminder("now", silent = true)
        val later = reminder("later", silent = false, at = minute + 60_000L)
        assertFalse(FullScreenReminderOrder.shouldJumpAhead(silent, later))
    }

    @Test
    fun `waiting reminders are kept by minute, then loudest first`() {
        val waiting = mutableListOf(
            reminder("silentA", silent = true),
            reminder("next-minute", silent = true, at = minute + 60_000L)
        )
        val gentle = reminder("gentle", silent = false)
        waiting.add(FullScreenReminderOrder.insertIndex(waiting, gentle), gentle)
        val silentB = reminder("silentB", silent = true)
        waiting.add(FullScreenReminderOrder.insertIndex(waiting, silentB), silentB)
        assertEquals(listOf("gentle", "silentA", "silentB", "next-minute"), waiting.map { it.ruleId })
    }
}
