package com.amaltracker.app

import com.amaltracker.app.PendingAlarmQueue
import com.amaltracker.app.TerminalOccurrenceLedger

import android.content.Context
import org.junit.Assert.*
import org.junit.Before
import org.junit.Test
import org.mockito.Mockito.*

class Step7BackgroundProtectionTest {

    private lateinit var mockContext: Context
    private lateinit var storeFactory: (Context?) -> AlarmMissionSessionStore
    private lateinit var fakeStore: FakeStore
    private lateinit var timeProvider: () -> Long

    private var currentTime = 1000L

    class FakeStore : AlarmMissionSessionStore(mock(android.content.SharedPreferences::class.java)) {
        var capturedSession: AlarmMissionSession? = null
        var sessionToReturn: AlarmMissionSession? = null

        override fun saveSession(s: AlarmMissionSession): Boolean {
            capturedSession = s
            return true
        }

        override fun readSession(): AlarmMissionSession? {
            return sessionToReturn
        }
    }

    @Before
    fun setup() {
        AlarmForegroundService.activeInstance = null
        mockContext = mock(Context::class.java)
        fakeStore = FakeStore()
        storeFactory = { fakeStore }
        timeProvider = { currentTime }
        AlarmMissionSessionCoordinator.storeFactory = storeFactory
        AlarmMissionSessionCoordinator.queueFactory = { PendingAlarmQueue(FakeSharedPreferencesForCoordinator()) }
        AlarmMissionSessionCoordinator.ledgerFactory = { TerminalOccurrenceLedger(FakeSharedPreferencesForCoordinator()) }
        AlarmMissionSessionCoordinator.timeProvider = timeProvider
    }

    private fun createSession(state: AlarmMissionState, phase: MissionPhase, progress: Int = 0): AlarmMissionSession {
        return AlarmMissionSession(
            ruleId = "rule1",
            occurrenceId = "occ1",
            sessionToken = "token1",
            missionRequired = true,
            missionType = "dhikr",
            missionTarget = 10,
            missionDhikrText = null,
            missionInactivityTimeoutSeconds = 30,
            missionProgress = progress,
            missionSnapshot = null,
            missionPhase = phase,
            state = state,
            lastMissionActivityAtMillis = 1000L,
            muteDeadlineAtMillis = null,
            snoozeAllowed = true,
            snoozeCount = 0,
            maxSnoozeCount = 3,
            createdAtMillis = 1000L,
            updatedAtMillis = 1000L
        )
    }

    @Test
    fun testHandleMissionUiHidden_TransitionToMissionRinging() {
        val session = createSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 0)
        fakeStore.sessionToReturn = session

        val result = AlarmMissionSessionCoordinator.handleMissionUiHidden(
            mockContext, "rule1", "occ1", "token1", MissionPhase.CHALLENGE
        )

        assertEquals(MissionUiVisibilityTransitionResult.TRANSITIONED_TO_MISSION_RINGING, result)
        assertNotNull(fakeStore.capturedSession)
        assertEquals(AlarmMissionState.MISSION_RINGING, fakeStore.capturedSession!!.state)
        assertNull(fakeStore.capturedSession!!.muteDeadlineAtMillis)
    }

    @Test
    fun testHandleMissionUiHidden_TransitionToDuaRinging() {
        val session = createSession(AlarmMissionState.DUA_MUTED, MissionPhase.WAKE_UP_DUA, 10)
        fakeStore.sessionToReturn = session

        val result = AlarmMissionSessionCoordinator.handleMissionUiHidden(
            mockContext, "rule1", "occ1", "token1", MissionPhase.WAKE_UP_DUA
        )

        assertEquals(MissionUiVisibilityTransitionResult.TRANSITIONED_TO_DUA_RINGING, result)
        assertNotNull(fakeStore.capturedSession)
        assertEquals(AlarmMissionState.DUA_RINGING, fakeStore.capturedSession!!.state)
    }

    @Test
    fun testHandleMissionUiHidden_NoSession() {
        fakeStore.sessionToReturn = null

        val result = AlarmMissionSessionCoordinator.handleMissionUiHidden(
            mockContext, "rule1", "occ1", "token1", MissionPhase.CHALLENGE
        )

        assertEquals(MissionUiVisibilityTransitionResult.NO_SESSION, result)
    }

    @Test
    fun testHandleMissionUiHidden_AlreadyRinging() {
        val session = createSession(AlarmMissionState.MISSION_RINGING, MissionPhase.CHALLENGE, 0)
        fakeStore.sessionToReturn = session

        val result = AlarmMissionSessionCoordinator.handleMissionUiHidden(
            mockContext, "rule1", "occ1", "token1", MissionPhase.CHALLENGE
        )

        assertEquals(MissionUiVisibilityTransitionResult.ALREADY_RINGING, result)
    }

    @Test
    fun testHandleMissionUiHidden_AlreadyTerminal() {
        val session = createSession(AlarmMissionState.DISMISSED, MissionPhase.NONE, 0)
        fakeStore.sessionToReturn = session

        val result = AlarmMissionSessionCoordinator.handleMissionUiHidden(
            mockContext, "rule1", "occ1", "token1", MissionPhase.CHALLENGE
        )

        assertEquals(MissionUiVisibilityTransitionResult.ALREADY_TERMINAL, result)
    }
}
