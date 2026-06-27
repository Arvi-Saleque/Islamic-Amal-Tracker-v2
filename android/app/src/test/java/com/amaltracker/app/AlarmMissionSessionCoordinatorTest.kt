package com.amaltracker.app

import android.content.Context
import org.junit.Assert.*
import org.junit.Before
import org.junit.Test
import org.mockito.Mockito.*

class AlarmMissionSessionCoordinatorTest {
    private lateinit var context: Context
    private var currentTime = 1000000L
    private var mockSession: AlarmMissionSession? = null

    private val fakeStore = object : AlarmMissionSessionStore(mock(android.content.SharedPreferences::class.java)) {
        override fun readSession(): AlarmMissionSession? = mockSession
        override fun saveSession(session: AlarmMissionSession): Boolean {
            mockSession = session
            return true
        }
        override fun clearSession(): Boolean {
            mockSession = null
            return true
        }
    }

    @Before
    fun setup() {
        context = mock(Context::class.java)
        AlarmMissionSessionCoordinator.timeProvider = { currentTime }
        AlarmMissionSessionCoordinator.storeFactory = { fakeStore }
        AlarmMissionSessionCoordinator.logInfo = { _, _ -> }
        AlarmMissionSessionCoordinator.logWarn = { _, _ -> }
        AlarmMissionSessionCoordinator.logError = { _, _ -> }
        mockSession = null
    }

    private fun seedSession(state: AlarmMissionState, phase: MissionPhase, timeout: Int = 30, deadline: Long? = null) {
        mockSession = AlarmMissionSession(
            ruleId = "r1",
            occurrenceId = "o1",
            sessionToken = "t1",
            state = state,
            missionPhase = phase,
            missionProgress = 0,
            missionSnapshot = null,
            missionInactivityTimeoutSeconds = timeout,
            muteDeadlineAtMillis = deadline,
            createdAtMillis = currentTime,
            updatedAtMillis = currentTime,
            lastMissionActivityAtMillis = currentTime,
            missionType = "math",
            missionTarget = 3,
            missionDhikrText = null,
            missionRequired = true,
            snoozeAllowed = true,
            snoozeCount = 0,
            maxSnoozeCount = 3
        )
    }

    @Test fun `02_beginMission returns IDENTITY_MISMATCH for different active mission`() {
        seedSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 30)
        val result = AlarmMissionSessionCoordinator.beginMission(context, "r2", "o2", "t2")
        assertEquals(LiveMissionCommandResult.IDENTITY_MISMATCH, result.status)
    }

    @Test fun `1_Begin persists exact deadline`() {
        seedSession(AlarmMissionState.RINGING, MissionPhase.NONE, 30)
        val result = AlarmMissionSessionCoordinator.beginMission(context, "r1", "o1", "t1")
        assertEquals(LiveMissionCommandResult.TRANSITIONED, result.status)
        assertEquals(AlarmMissionState.MISSION_MUTED, mockSession?.state)
        assertEquals(currentTime + 30000L, mockSession?.muteDeadlineAtMillis)
    }

    @Test fun `2_Dua entry persists exact deadline`() {
        seedSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 30, currentTime + 10000L)
        val result = AlarmMissionSessionCoordinator.enterWakeUpDua(context, "r1", "o1", "t1", 3, null)
        assertEquals(LiveMissionCommandResult.TRANSITIONED, result.status)
        assertEquals(AlarmMissionState.DUA_MUTED, mockSession?.state)
        assertEquals(currentTime + 30000L, mockSession?.muteDeadlineAtMillis)
    }

    @Test fun `3_Valid challenge activity persists progress snapshot deadline`() {
        seedSession(AlarmMissionState.MISSION_RINGING, MissionPhase.CHALLENGE, 20, null)
        val result = AlarmMissionSessionCoordinator.recordMissionActivity(context, "r1", "o1", "t1", MissionPhase.CHALLENGE, 1, "snap")
        assertEquals(MissionActivityResult.RECORDED, result.result)
        assertEquals(AlarmMissionState.MISSION_MUTED, mockSession?.state)
        assertEquals(1, mockSession?.missionProgress)
        assertEquals("snap", mockSession?.missionSnapshot)
        assertEquals(currentTime + 20000L, mockSession?.muteDeadlineAtMillis)
    }

    @Test fun `4_Valid Dua activity refreshes deadline`() {
        seedSession(AlarmMissionState.DUA_MUTED, MissionPhase.WAKE_UP_DUA, 15, currentTime + 5000L)
        val result = AlarmMissionSessionCoordinator.recordMissionActivity(context, "r1", "o1", "t1", MissionPhase.WAKE_UP_DUA, 1, null)
        assertEquals(MissionActivityResult.RECORDED, result.result)
        assertEquals(currentTime + 15000L, mockSession?.muteDeadlineAtMillis)
    }

    @Test fun `5_MISSION_RINGING activity remutes`() {
        seedSession(AlarmMissionState.MISSION_RINGING, MissionPhase.CHALLENGE, 30, null)
        AlarmMissionSessionCoordinator.recordMissionActivity(context, "r1", "o1", "t1", MissionPhase.CHALLENGE, 1, null)
        assertEquals(AlarmMissionState.MISSION_MUTED, mockSession?.state)
    }

    @Test fun `6_DUA_RINGING activity remutes`() {
        seedSession(AlarmMissionState.DUA_RINGING, MissionPhase.WAKE_UP_DUA, 30, null)
        AlarmMissionSessionCoordinator.recordMissionActivity(context, "r1", "o1", "t1", MissionPhase.WAKE_UP_DUA, 1, null)
        assertEquals(AlarmMissionState.DUA_MUTED, mockSession?.state)
    }

    @Test fun `7_Wrong phase rejected`() {
        seedSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 30, currentTime + 10000L)
        val result = AlarmMissionSessionCoordinator.recordMissionActivity(context, "r1", "o1", "t1", MissionPhase.WAKE_UP_DUA, 1, null)
        assertEquals(MissionActivityResult.INVALID_STATE, result.result)
    }

    @Test fun `8_Wrong token rejected`() {
        seedSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 30, currentTime + 10000L)
        val result = AlarmMissionSessionCoordinator.recordMissionActivity(context, "r1", "o1", "wrong", MissionPhase.CHALLENGE, 1, null)
        assertEquals(MissionActivityResult.TOKEN_MISMATCH, result.result)
    }

    @Test fun `9_Wrong occurrence rejected`() {
        seedSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 30, currentTime + 10000L)
        val result = AlarmMissionSessionCoordinator.recordMissionActivity(context, "r1", "wrong", "t1", MissionPhase.CHALLENGE, 1, null)
        assertEquals(MissionActivityResult.IDENTITY_MISMATCH, result.result)
    }

    @Test fun `10_Invalid progress rejected`() {
        seedSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 30, currentTime + 10000L)
        val result = AlarmMissionSessionCoordinator.recordMissionActivity(context, "r1", "o1", "t1", MissionPhase.CHALLENGE, 5, null) // target is 3
        assertEquals(MissionActivityResult.INVALID_STATE, result.result)
    }

    @Test fun `11_Terminal activity rejected`() {
        seedSession(AlarmMissionState.DISMISSED, MissionPhase.WAKE_UP_DUA, 30, null)
        val result = AlarmMissionSessionCoordinator.recordMissionActivity(context, "r1", "o1", "t1", MissionPhase.WAKE_UP_DUA, 1, null)
        assertEquals(MissionActivityResult.ALREADY_TERMINAL, result.result)
    }

    @Test fun `12_Exact expiry transitions MISSION_MUTED`() {
        seedSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 30, currentTime + 1000L)
        currentTime += 1500L
        val result = AlarmMissionSessionCoordinator.expireMissionInactivity(context, "r1", "o1", "t1", currentTime - 500L)
        assertEquals(WatchdogExpiryResult.EXPIRED_TO_MISSION_RINGING, result.result)
        assertEquals(AlarmMissionState.MISSION_RINGING, mockSession?.state)
    }

    @Test fun `13_Exact expiry transitions DUA_MUTED`() {
        seedSession(AlarmMissionState.DUA_MUTED, MissionPhase.WAKE_UP_DUA, 30, currentTime + 1000L)
        currentTime += 1500L
        val result = AlarmMissionSessionCoordinator.expireMissionInactivity(context, "r1", "o1", "t1", currentTime - 500L)
        assertEquals(WatchdogExpiryResult.EXPIRED_TO_DUA_RINGING, result.result)
        assertEquals(AlarmMissionState.DUA_RINGING, mockSession?.state)
    }

    @Test fun `14_Early callback rejected`() {
        val deadline = currentTime + 5000L
        seedSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 30, deadline)
        val result = AlarmMissionSessionCoordinator.expireMissionInactivity(context, "r1", "o1", "t1", deadline)
        assertEquals(WatchdogExpiryResult.EARLY_CALLBACK_IGNORED, result.result)
    }

    @Test fun `15_Stale old deadline rejected`() {
        seedSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 30, currentTime + 5000L)
        currentTime += 6000L
        val result = AlarmMissionSessionCoordinator.expireMissionInactivity(context, "r1", "o1", "t1", currentTime - 2000L)
        assertEquals(WatchdogExpiryResult.STALE_DEADLINE_IGNORED, result.result)
    }

    @Test fun `16_New heartbeat defeats old callback`() {
        seedSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 30, currentTime + 5000L)
        AlarmMissionSessionCoordinator.recordMissionActivity(context, "r1", "o1", "t1", MissionPhase.CHALLENGE, 1, null)
        val oldDeadline = currentTime + 5000L
        currentTime += 6000L
        val result = AlarmMissionSessionCoordinator.expireMissionInactivity(context, "r1", "o1", "t1", oldDeadline)
        assertEquals(WatchdogExpiryResult.STALE_DEADLINE_IGNORED, result.result)
    }

    @Test fun `17_Old token callback rejected`() {
        seedSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 30, currentTime + 5000L)
        currentTime += 6000L
        val result = AlarmMissionSessionCoordinator.expireMissionInactivity(context, "r1", "o1", "wrong", currentTime - 1000L)
        assertEquals(WatchdogExpiryResult.IDENTITY_MISMATCH, result.result)
    }

    @Test fun `18_Old occurrence callback rejected`() {
        seedSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 30, currentTime + 5000L)
        currentTime += 6000L
        val result = AlarmMissionSessionCoordinator.expireMissionInactivity(context, "r1", "wrong", "t1", currentTime - 1000L)
        assertEquals(WatchdogExpiryResult.IDENTITY_MISMATCH, result.result)
    }


    @Test fun `23_Missing deadline fails safe`() {
        seedSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 30, null)
        val result = AlarmMissionSessionCoordinator.recoverMissingDeadline(context, "r1", "o1", "t1")
        assertEquals(WatchdogExpiryResult.EXPIRED_TO_MISSION_RINGING, result.result)
        assertEquals(AlarmMissionState.MISSION_RINGING, mockSession?.state)
    }

    @Test fun `24_Persistence failure resumes audio`() {
        seedSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 30, currentTime + 1000L)
        currentTime += 2000L
        AlarmMissionSessionCoordinator.storeFactory = {
            object : AlarmMissionSessionStore(mock(android.content.SharedPreferences::class.java)) {
                override fun readSession(): AlarmMissionSession? = mockSession
                override fun saveSession(session: AlarmMissionSession): Boolean = false
                override fun clearSession(): Boolean = false
            }
        }
        val result = AlarmMissionSessionCoordinator.expireMissionInactivity(context, "r1", "o1", "t1", currentTime - 1000L)
        assertEquals(WatchdogExpiryResult.PERSISTENCE_FAILED, result.result)
    }

    @Test fun `25_Activity persistence failure does not mute ringing effects`() {
        seedSession(AlarmMissionState.MISSION_RINGING, MissionPhase.CHALLENGE, 30, null)
        AlarmMissionSessionCoordinator.storeFactory = {
            object : AlarmMissionSessionStore(mock(android.content.SharedPreferences::class.java)) {
                override fun readSession(): AlarmMissionSession? = mockSession
                override fun saveSession(session: AlarmMissionSession): Boolean = false
                override fun clearSession(): Boolean = false
            }
        }
        val result = AlarmMissionSessionCoordinator.recordMissionActivity(context, "r1", "o1", "t1", MissionPhase.CHALLENGE, 1, null)
        assertEquals(MissionActivityResult.PERSISTENCE_FAILED, result.result)
    }


    @Test fun `27_Watchdog-arm failure compensates activity`() {
        seedSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 30, currentTime + 10000L)
        val snap = AlarmMissionSessionCoordinator.getRestoreSnapshot(context)
        val prevSession = mockSession!!
        val result = AlarmMissionSessionCoordinator.rollbackActivityTransition(
            context, "r1", "o1", "t1", AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, currentTime + 10000L, prevSession
        )
        assertEquals(LiveMissionCommandResult.TRANSITIONED, result)
    }

    @Test fun `28_Completion cancels watchdog`() {
        seedSession(AlarmMissionState.DUA_MUTED, MissionPhase.WAKE_UP_DUA, 30, currentTime + 10000L)
        val result = AlarmMissionSessionCoordinator.completeMissionAndDismiss(context, "r1", "o1", "t1")
        assertEquals(LiveMissionCommandResult.TRANSITIONED, result.status)
        assertEquals(AlarmMissionState.COMPLETED, mockSession?.state)
        assertNull(mockSession?.muteDeadlineAtMillis)
    }


    @Test fun `30_Rollback restores previous exact snapshot`() {
        seedSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 30, currentTime + 10000L)
        val previous = mockSession!!.copy(state = AlarmMissionState.MISSION_RINGING, muteDeadlineAtMillis = null)
        val result = AlarmMissionSessionCoordinator.rollbackActivityTransition(
            context, "r1", "o1", "t1", AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, currentTime + 10000L, previous
        )
        assertEquals(LiveMissionCommandResult.TRANSITIONED, result)
        assertEquals(AlarmMissionState.MISSION_RINGING, mockSession?.state)
    }

    @Test fun `31_Missing deadline recovery applies default timeout`() {
        seedSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 30, null)
        val result = AlarmMissionSessionCoordinator.recoverMissingDeadline(context, "r1", "o1", "t1")
        assertEquals(WatchdogExpiryResult.EXPIRED_TO_MISSION_RINGING, result.result)
    }
}
