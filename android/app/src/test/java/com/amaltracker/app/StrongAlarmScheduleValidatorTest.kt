package com.amaltracker.app

import io.flutter.plugin.common.MethodCall
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class StrongAlarmScheduleValidatorTest {

    @Test
    fun validMissionSchedule_returnsNull() {
        val args = mapOf<String, Any>(
            "ruleId" to "rule1",
            "occurrenceId" to "occ1",
            "triggerAtMillis" to 1000L,
            "missionRequired" to true,
            "missionType" to "dhikr",
            "missionInactivityTimeoutSeconds" to 30,
            "maxSnoozeCount" to 2
        )
        val call = MethodCall("scheduleStrongAlarm", args)
        assertNull(StrongAlarmScheduleValidator.validate(call))
    }

    @Test
    fun validNonMissionSchedule_returnsNull() {
        val args = mapOf<String, Any>(
            "ruleId" to "rule1",
            "occurrenceId" to "occ1",
            "triggerAtMillis" to 1000L,
            "missionRequired" to false,
            "missionInactivityTimeoutSeconds" to 30,
            "maxSnoozeCount" to 2
        )
        val call = MethodCall("scheduleStrongAlarm", args)
        assertNull(StrongAlarmScheduleValidator.validate(call))
    }

    @Test
    fun missingRuleId_returnsError() {
        val args = mapOf<String, Any>(
            "occurrenceId" to "occ1",
            "triggerAtMillis" to 1000L
        )
        val call = MethodCall("scheduleStrongAlarm", args)
        assertEquals("ruleId, occurrenceId, or triggerAtMillis is invalid or blank", StrongAlarmScheduleValidator.validate(call))
    }

    @Test
    fun blankOccurrenceId_returnsError() {
        val args = mapOf<String, Any>(
            "ruleId" to "rule1",
            "occurrenceId" to "  ",
            "triggerAtMillis" to 1000L
        )
        val call = MethodCall("scheduleStrongAlarm", args)
        assertEquals("ruleId, occurrenceId, or triggerAtMillis is invalid or blank", StrongAlarmScheduleValidator.validate(call))
    }

    @Test
    fun negativeTriggerAtMillis_returnsError() {
        val args = mapOf<String, Any>(
            "ruleId" to "rule1",
            "occurrenceId" to "occ1",
            "triggerAtMillis" to -10L
        )
        val call = MethodCall("scheduleStrongAlarm", args)
        assertEquals("ruleId, occurrenceId, or triggerAtMillis is invalid or blank", StrongAlarmScheduleValidator.validate(call))
    }

    @Test
    fun missingMissionTypeWhenRequired_returnsError() {
        val args = mapOf<String, Any>(
            "ruleId" to "rule1",
            "occurrenceId" to "occ1",
            "triggerAtMillis" to 1000L,
            "missionRequired" to true,
            "missionType" to "  "
        )
        val call = MethodCall("scheduleStrongAlarm", args)
        assertEquals("missionType is required when missionRequired is true", StrongAlarmScheduleValidator.validate(call))
    }
}
