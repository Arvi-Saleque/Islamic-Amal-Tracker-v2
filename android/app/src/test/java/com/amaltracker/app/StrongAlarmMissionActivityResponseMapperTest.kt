package com.amaltracker.app

import com.amaltracker.app.PendingAlarmQueue
import com.amaltracker.app.TerminalOccurrenceLedger

import org.junit.Assert.assertEquals
import org.junit.Test

class StrongAlarmMissionActivityResponseMapperTest {

    @Test
    fun `Response map exactly matches Flutter contract`() {
        val session = AlarmMissionSessionSnapshot(
            ruleId = "rule123",
            occurrenceId = "occ456",
            sessionToken = "tok789",
            state = AlarmMissionState.MISSION_MUTED,
            missionPhase = MissionPhase.CHALLENGE,
            missionProgress = 5,
            missionSnapshot = "{\"k\":\"v\"}",
            muteDeadlineAtMillis = 1000L,
            timeoutSeconds = 30
        )

        val map = StrongAlarmMissionActivityResponseMapper.success(MissionActivityResult.RECORDED, session)

        assertEquals(10, map.size)
        assertEquals(true, map["success"])
        assertEquals("RECORDED", map["result"])
        assertEquals("rule123", map["ruleId"])
        assertEquals("occ456", map["occurrenceId"])
        assertEquals("tok789", map["sessionToken"])
        assertEquals("MISSION_MUTED", map["state"])
        assertEquals("CHALLENGE", map["missionPhase"])
        assertEquals(5, map["missionProgress"])
        assertEquals("{\"k\":\"v\"}", map["missionSnapshot"])
        assertEquals(1000L, map["muteDeadlineAtMillis"])
    }
}
