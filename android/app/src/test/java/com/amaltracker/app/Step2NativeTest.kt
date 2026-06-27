package com.amaltracker.app

import io.flutter.plugin.common.MethodCall
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.assertFalse
import org.junit.Test
import org.json.JSONObject

class Step2NativeTest {

    // 1-7. Validation Logic Tests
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
        assertTrue(StrongAlarmScheduleValidator.validate(MethodCall("scheduleStrongAlarm", args)).success)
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
        assertTrue(StrongAlarmScheduleValidator.validate(MethodCall("scheduleStrongAlarm", args)).success)
    }

    @Test
    fun blankRuleId_returnsError() {
        val args = mapOf<String, Any>(
            "ruleId" to "   ",
            "occurrenceId" to "occ1",
            "triggerAtMillis" to 1000L
        )
        assertEquals("ruleId, occurrenceId, or triggerAtMillis is invalid or blank", StrongAlarmScheduleValidator.validate(MethodCall("scheduleStrongAlarm", args)).errorMessage)
    }

    @Test
    fun blankOccurrenceId_returnsError() {
        val args = mapOf<String, Any>(
            "ruleId" to "rule1",
            "occurrenceId" to "  ",
            "triggerAtMillis" to 1000L
        )
        assertEquals("ruleId, occurrenceId, or triggerAtMillis is invalid or blank", StrongAlarmScheduleValidator.validate(MethodCall("scheduleStrongAlarm", args)).errorMessage)
    }

    @Test
    fun zeroOrNegativeTriggerTime_returnsError() {
        val args = mapOf<String, Any>(
            "ruleId" to "rule1",
            "occurrenceId" to "occ1",
            "triggerAtMillis" to 0L
        )
        assertEquals("ruleId, occurrenceId, or triggerAtMillis is invalid or blank", StrongAlarmScheduleValidator.validate(MethodCall("scheduleStrongAlarm", args)).errorMessage)
        
        val args2 = args.toMutableMap()
        args2["triggerAtMillis"] = -100L
        assertEquals("ruleId, occurrenceId, or triggerAtMillis is invalid or blank", StrongAlarmScheduleValidator.validate(MethodCall("scheduleStrongAlarm", args2)).errorMessage)
    }

    @Test
    fun zeroOrNegativeInactivityTimeout_returnsError() {
        val args = mapOf<String, Any>(
            "ruleId" to "rule1",
            "occurrenceId" to "occ1",
            "triggerAtMillis" to 1000L,
            "missionInactivityTimeoutSeconds" to 0
        )
        assertEquals("missionInactivityTimeoutSeconds must be positive", StrongAlarmScheduleValidator.validate(MethodCall("scheduleStrongAlarm", args)).errorMessage)
    }

    @Test
    fun negativeMaxSnoozeCount_returnsError() {
        val args = mapOf<String, Any>(
            "ruleId" to "rule1",
            "occurrenceId" to "occ1",
            "triggerAtMillis" to 1000L,
            "missionInactivityTimeoutSeconds" to 30,
            "maxSnoozeCount" to -1
        )
        assertEquals("maxSnoozeCount cannot be negative", StrongAlarmScheduleValidator.validate(MethodCall("scheduleStrongAlarm", args)).errorMessage)
    }

    @Test
    fun missionRequiredWithoutMissionType_returnsError() {
        val args = mapOf<String, Any>(
            "ruleId" to "rule1",
            "occurrenceId" to "occ1",
            "triggerAtMillis" to 1000L,
            "missionRequired" to true,
            "missionType" to "  ",
            "missionInactivityTimeoutSeconds" to 30,
            "maxSnoozeCount" to 2
        )
        assertEquals("missionType is required when missionRequired is true", StrongAlarmScheduleValidator.validate(MethodCall("scheduleStrongAlarm", args)).errorMessage)
    }

    // 8-11. Payload mapping and defaults
    @Test
    fun fullToFlutterTriggerMap_coverage() {
        val payload = StrongAlarmPayload(
            ruleId = "rule2",
            occurrenceId = "occ2",
            title = "Title",
            body = "Body",
            triggerAtMillis = 2000L,
            payload = "{}",
            dismissLabel = "Dim",
            snoozeLabel = "Sno",
            snoozeMinutes = 10,
            tone = "beep",
            missionRequired = true,
            missionType = "shake",
            missionTarget = 5,
            missionDhikrText = "SubhanAllah",
            missionInactivityTimeoutSeconds = 45,
            snoozeAllowed = false,
            maxSnoozeCount = 1
        )

        val map = payload.toFlutterTriggerMap()
        assertEquals("rule2", map["ruleId"])
        assertEquals("occ2", map["occurrenceId"])
        assertEquals("occ2", map["alarmId"]) // 9. alarmId == occurrenceId
        assertEquals("Title", map["title"])
        assertEquals("Body", map["body"])
        assertEquals(2000L, map["triggerAtMillis"])
        assertEquals("{}", map["payload"])
        assertEquals("beep", map["tone"])
        assertEquals(10, map["snoozeMinutes"])
        assertEquals(true, map["missionRequired"])
        assertEquals("shake", map["missionType"])
        assertEquals(5, map["missionTarget"])
        assertEquals("SubhanAllah", map["missionDhikrText"])
        assertEquals(45, map["missionInactivityTimeoutSeconds"])
        assertEquals(false, map["snoozeAllowed"])
        assertEquals(1, map["maxSnoozeCount"])
        assertEquals("strong_alarm", map["deliveryMode"])
        assertEquals(true, map["isStrongAlarm"])
    }

    @Test
    fun legacyPayloadDefaults() {
        val payload = StrongAlarmPayload(
            ruleId = "r3",
            occurrenceId = "o3",
            title = "",
            body = "",
            triggerAtMillis = 0L,
            payload = "",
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
        val map = payload.toFlutterTriggerMap()
        assertFalse(map.containsKey("missionType"))
        assertFalse(map.containsKey("missionTarget"))
        assertFalse(map.containsKey("missionDhikrText"))
    }

    // 12. Snooze identity and rewritten payload identity equality
    @Test
    fun snoozeIdentityAndRewrittenPayloadIdentityEquality() {
        val originalPayloadStr = "{\"ruleId\":\"r1\",\"occurrenceId\":\"occ1\",\"alarmId\":\"occ1\"}"
        val (snoozedId, snoozedPayloadStr) = NativeAlarmScheduler.generateSnoozeIdentityAndPayload(
            "occ1", 
            originalPayloadStr, 
            3000L
        )

        val snoozedJson = JSONObject(snoozedPayloadStr)
        val decodedOccurrenceId = snoozedJson.getString("occurrenceId")
        val decodedNativeAlarmId = snoozedJson.getString("nativeAlarmId")

        assertEquals(snoozedId, decodedOccurrenceId)
        assertEquals(snoozedId, decodedNativeAlarmId)
        assertTrue(snoozedId != "occ1")
    }

    // 13. Legacy actual production parsing fallback
    @Test
    fun legacyNativeParsingDefaults() {
        // Missing legacy mission fields
        val map = mapOf<String, Any?>(
            "ruleId" to "legacy_rule",
            "occurrenceId" to "legacy_occ"
        )
        
        val result = StrongAlarmPayload.fromMap(map, "DefTitle", "Dim", "Sno")
        val payload = result.payload
        
        assertEquals("legacy_rule", payload.ruleId)
        assertEquals("legacy_occ", payload.occurrenceId)
        assertEquals("DefTitle", payload.title)
        assertEquals(false, payload.missionRequired)
        assertNull(payload.missionType)
        assertNull(payload.missionTarget)
        assertNull(payload.missionDhikrText)
        assertEquals(30, payload.missionInactivityTimeoutSeconds)
        assertEquals(true, payload.snoozeAllowed)
        assertEquals(2, payload.maxSnoozeCount)
        assertFalse(result.usedLegacyOccurrenceFallback)
    }

    @Test
    fun legacyNativeParsingBlankOccurrenceIdUsesRuleId() {
        val map = mapOf<String, Any?>(
            "ruleId" to "legacy_rule_fallback",
            "occurrenceId" to "   "
        )
        val result = StrongAlarmPayload.fromMap(map, "T", "D", "S")
        assertEquals("legacy_rule_fallback", result.payload.ruleId)
        assertEquals("legacy_rule_fallback", result.payload.occurrenceId) // Falls back to ruleId
        assertTrue(result.usedLegacyOccurrenceFallback)
    }

    @Test
    fun legacyNativeParsingMissingOccurrenceIdUsesRuleId() {
        val map = mapOf<String, Any?>(
            "ruleId" to "legacy_rule_fallback_2"
        )
        val result = StrongAlarmPayload.fromMap(map, "T", "D", "S")
        assertEquals("legacy_rule_fallback_2", result.payload.ruleId)
        assertEquals("legacy_rule_fallback_2", result.payload.occurrenceId) // Falls back to ruleId
        assertTrue(result.usedLegacyOccurrenceFallback)
    }

    @Test
    fun legacyNativeParsingWrongTypeRuleIdAndOccurrenceId() {
        val map = mapOf<String, Any?>(
            "ruleId" to 123,
            "occurrenceId" to true
        )
        val result = StrongAlarmPayload.fromMap(map, "T", "D", "S")
        assertEquals("", result.payload.ruleId)
        assertEquals("", result.payload.occurrenceId) // Falls back to empty ruleId since supplied is wrong type
        assertTrue(result.usedLegacyOccurrenceFallback)
    }
}
