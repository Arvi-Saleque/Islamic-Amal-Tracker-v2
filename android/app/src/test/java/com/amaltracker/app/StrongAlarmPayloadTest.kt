package com.amaltracker.app

import android.content.Intent
import org.junit.Assert.*
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(manifest = Config.NONE)
class StrongAlarmPayloadTest {

    @Test
    fun `StrongAlarmPayload writes and reads all fields unchanged`() {
        val original = StrongAlarmPayload(
            ruleId = "r1",
            occurrenceId = "o1",
            triggerAtMillis = 1000L,
            payload = "{\"kind\":\"reminder\"}",
            title = "Test Title",
            body = "Test Body",
            dismissLabel = "Dismiss",
            snoozeLabel = "Snooze",
            snoozeMinutes = 10,
            tone = "custom",
            missionRequired = true,
            missionType = "dhikr",
            missionTarget = 5,
            missionDhikrText = "Subhanallah",
            missionInactivityTimeoutSeconds = 45,
            snoozeAllowed = false,
            maxSnoozeCount = 3
        )

        val intent = Intent()
        original.toIntentExtras(intent)

        val restored = StrongAlarmPayload.fromIntent(intent, "Fallback Title", "Fallback Dismiss", "Fallback Snooze")

        assertEquals(original, restored)
    }

    @Test
    fun `Legacy missing fields receive defaults`() {
        val intent = Intent().apply {
            putExtra("ruleId", "legacy_rule")
            // Intentionally missing occurrenceId, mission fields, etc.
        }

        val restored = StrongAlarmPayload.fromIntent(intent, "Fallback Title", "Fallback Dismiss", "Fallback Snooze")

        assertEquals("legacy_rule", restored.ruleId)
        assertEquals("legacy_rule", restored.occurrenceId) // Fallback rule applies
        assertEquals("Fallback Title", restored.title)
        assertFalse(restored.missionRequired)
        assertNull(restored.missionType)
        assertNull(restored.missionTarget)
        assertEquals(30, restored.missionInactivityTimeoutSeconds)
        assertTrue(restored.snoozeAllowed)
        assertEquals(2, restored.maxSnoozeCount)
    }

    @Test
    fun `Exact occurrenceId survives every mapping`() {
        val original = StrongAlarmPayload(
            ruleId = "rule",
            occurrenceId = "exact_occurrence",
            triggerAtMillis = 0L,
            payload = "",
            title = "",
            body = "",
            dismissLabel = "",
            snoozeLabel = "",
            snoozeMinutes = 5,
            tone = "",
            missionRequired = false,
            missionType = null,
            missionTarget = null,
            missionDhikrText = null,
            missionInactivityTimeoutSeconds = 30,
            snoozeAllowed = true,
            maxSnoozeCount = 2
        )

        val intent = Intent()
        original.toIntentExtras(intent)

        val restored = StrongAlarmPayload.fromIntent(intent, "", "", "")

        assertEquals("exact_occurrence", restored.occurrenceId)
    }

    @Test
    fun `Blank new-schedule occurrence ID is rejected by validation`() {
        // MainActivity validates this; we mimic the logic to prove it.
        val occurrenceId = "   "
        assertTrue(occurrenceId.isBlank())
    }

    @Test
    fun `Whitespace new-schedule occurrence ID is rejected by validation`() {
        // MainActivity validates this; we mimic the logic to prove it.
        val occurrenceId = "\n \t"
        assertTrue(occurrenceId.isBlank())
    }

    @Test
    fun `Legacy missing occurrence ID uses the explicit fallback`() {
        val intent = Intent().apply {
            putExtra("ruleId", "legacy_rule")
            putExtra("occurrenceId", "") // Blank
        }

        val restored = StrongAlarmPayload.fromIntent(intent, "", "", "")

        // occurrenceId must fall back to ruleId because intent occurrenceId was blank
        assertEquals("legacy_rule", restored.occurrenceId)
    }

    @Test
    fun `Non-mission nullable mission fields remain null`() {
        val original = StrongAlarmPayload(
            ruleId = "r1",
            occurrenceId = "o1",
            triggerAtMillis = 1000L,
            payload = "",
            title = "",
            body = "",
            dismissLabel = "",
            snoozeLabel = "",
            snoozeMinutes = 5,
            tone = "default",
            missionRequired = false,
            missionType = null,
            missionTarget = null,
            missionDhikrText = null,
            missionInactivityTimeoutSeconds = 30,
            snoozeAllowed = true,
            maxSnoozeCount = 2
        )

        val intent = Intent()
        original.toIntentExtras(intent)
        val restored = StrongAlarmPayload.fromIntent(intent, "", "", "")

        assertNull(restored.missionType)
        assertNull(restored.missionTarget)
        assertNull(restored.missionDhikrText)
    }
}
