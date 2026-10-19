package com.amaltracker.app

import org.junit.Assert.assertEquals
import org.junit.Test

class AlarmActionReceiverEventNameTest {

    @Test
    fun `notification actions are stored with the names Flutter reads`() {
        assertEquals("DISMISS", AlarmActionReceiver.eventNameFor(AlarmActionReceiver.ACTION_DISMISS))
        assertEquals("SNOOZE", AlarmActionReceiver.eventNameFor(AlarmActionReceiver.ACTION_SNOOZE))
    }

    @Test
    fun `other names pass through unchanged`() {
        assertEquals("FIRED", AlarmActionReceiver.eventNameFor("FIRED"))
    }
}
