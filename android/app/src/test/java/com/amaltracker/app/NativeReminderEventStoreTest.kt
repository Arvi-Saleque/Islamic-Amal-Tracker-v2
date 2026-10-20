package com.amaltracker.app

import org.junit.Assert.assertEquals
import org.junit.Test

/** Audit #10: events are joined by newline, and acks also clear old ';' joins. */
class NativeReminderEventStoreTest {
    @Test
    fun joinsWithNewline() {
        assertEquals("a", NativeReminderEventStore.joinEvents("", "a"))
        assertEquals("a\nb", NativeReminderEventStore.joinEvents("a", "b"))
    }

    @Test
    fun acknowledgedPrefixIsRemoved() {
        assertEquals("", NativeReminderEventStore.remainingAfterAcknowledged("a\nb", "a\nb"))
        assertEquals("c", NativeReminderEventStore.remainingAfterAcknowledged("a\nb\nc", "a\nb"))
    }

    @Test
    fun legacySemicolonJoinIsStillCleared() {
        assertEquals("c", NativeReminderEventStore.remainingAfterAcknowledged("a;b\nc", "a;b"))
        assertEquals("c", NativeReminderEventStore.remainingAfterAcknowledged("a;b;c", "a;b"))
    }

    @Test
    fun unrelatedOrEmptyAckKeepsEverything() {
        assertEquals("a\nb", NativeReminderEventStore.remainingAfterAcknowledged("a\nb", ""))
        assertEquals("a\nb", NativeReminderEventStore.remainingAfterAcknowledged("a\nb", "x"))
        // "ab" is not a whole event of "abc\n…".
        assertEquals("abc\nd", NativeReminderEventStore.remainingAfterAcknowledged("abc\nd", "ab"))
    }

    @Test
    fun textWithSemicolonStaysInsideOneEvent() {
        val event = "{\"ruleId\":\"r\",\"payload\":\"SubhanAllah; Alhamdulillah\"}"
        val joined = NativeReminderEventStore.joinEvents(event, event)
        assertEquals(listOf(event, event), joined.split(NativeReminderEventStore.EVENT_SEPARATOR))
    }
}
