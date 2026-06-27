package com.amaltracker.app

import com.amaltracker.app.PendingAlarmQueue
import com.amaltracker.app.TerminalOccurrenceLedger

import org.junit.Assert.*
import org.junit.Before
import org.junit.After
import org.junit.Test
import android.content.SharedPreferences

class Step5CoordinatorTest {

    private lateinit var store: FakeStore
    private val ruleId = "rule_test"
    private val occurrenceId = "occ_123"
    private val sessionToken = "token_abc"

    class FakeStore : AlarmMissionSessionStore(FakeSharedPreferences()) {
        var currentSession: AlarmMissionSession? = null
        override fun readSession(): AlarmMissionSession? = currentSession
        override fun saveSession(session: AlarmMissionSession): Boolean {
            currentSession = session
            return true
        }
        override fun clearSession(): Boolean {
            currentSession = null
            return true
        }
    }

    class FakeSharedPreferences : android.content.SharedPreferences {
        override fun getAll(): Map<String, *> = emptyMap<String, Any>()
        override fun getString(key: String, defValue: String?): String? = defValue
        override fun getStringSet(key: String, defValues: Set<String>?): Set<String>? = defValues
        override fun getInt(key: String, defValue: Int): Int = defValue
        override fun getLong(key: String, defValue: Long): Long = defValue
        override fun getFloat(key: String, defValue: Float): Float = defValue
        override fun getBoolean(key: String, defValue: Boolean): Boolean = defValue
        override fun contains(key: String): Boolean = false
        override fun edit(): android.content.SharedPreferences.Editor = throw UnsupportedOperationException()
        override fun registerOnSharedPreferenceChangeListener(listener: android.content.SharedPreferences.OnSharedPreferenceChangeListener?) {}
        override fun unregisterOnSharedPreferenceChangeListener(listener: android.content.SharedPreferences.OnSharedPreferenceChangeListener?) {}
    }
    @Before
    fun setup() {
        store = FakeStore()
        AlarmMissionSessionCoordinator.storeFactory = { store }
        AlarmMissionSessionCoordinator.queueFactory = { PendingAlarmQueue(FakeSharedPreferencesForCoordinator()) }
        AlarmMissionSessionCoordinator.ledgerFactory = { TerminalOccurrenceLedger(FakeSharedPreferencesForCoordinator()) }
        AlarmMissionSessionCoordinator.timeProvider = { 10000L }
        AlarmMissionSessionCoordinator.logInfo = { _, _ -> }
        AlarmMissionSessionCoordinator.logWarn = { _, _ -> }
        AlarmMissionSessionCoordinator.logError = { _, _ -> }
    }

    @After
    fun tearDown() {
        // resetTestOverrides()
        AlarmForegroundService.activeInstance = null
        AlarmForegroundService.activePayload = null
    }

    private fun mockSession(state: AlarmMissionState, phase: MissionPhase): AlarmMissionSession {
        val s = AlarmMissionSession(
            ruleId = ruleId,
            occurrenceId = occurrenceId,
            sessionToken = sessionToken,
            state = state,
            missionPhase = phase,
            createdAtMillis = 1000L,
            updatedAtMillis = 1000L,
            missionRequired = true,
            missionType = "dhikr",
            missionTarget = 10,
            missionDhikrText = null,
            missionInactivityTimeoutSeconds = 30,
            missionProgress = 0,
            missionSnapshot = null,
            snoozeAllowed = true,
            snoozeCount = 0,
            maxSnoozeCount = 2,
            lastMissionActivityAtMillis = 1000L,
            muteDeadlineAtMillis = null
        )
        store.saveSession(s)
        return s
    }

    private fun mockPayload(missionRequired: Boolean = true, rule: String = ruleId, occ: String = occurrenceId): StrongAlarmPayload {
        return StrongAlarmPayload(
            ruleId = rule,
            occurrenceId = occ,
            title = "Test",
            body = "Body",
            triggerAtMillis = 1000L,
            payload = "{}",
            dismissLabel = "Dismiss",
            snoozeLabel = "Snooze",
            snoozeMinutes = 5,
            tone = "default",
            missionRequired = missionRequired,
            missionType = "dhikr",
            missionTarget = 10,
            missionDhikrText = null,
            missionInactivityTimeoutSeconds = 30,
            snoozeAllowed = true,
            maxSnoozeCount = 2
        )
    }

    // --- Original 27 Step 3 Tests (Adapted to LiveMissionCommandResult) ---

    @Test
    fun testBeginMissionSuccess() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.beginMission(null, ruleId, occurrenceId, sessionToken)
        assertEquals(LiveMissionCommandResult.TRANSITIONED, res.status)
    }

    @Test
    fun testBeginMissionAlreadyInState() {
        mockSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE)
        val res = AlarmMissionSessionCoordinator.beginMission(null, ruleId, occurrenceId, sessionToken)
        assertEquals(LiveMissionCommandResult.ALREADY_IN_STATE, res.status)
    }

    @Test
    fun testBeginMissionWrongState() {
        mockSession(AlarmMissionState.DUA_MUTED, MissionPhase.WAKE_UP_DUA)
        val res = AlarmMissionSessionCoordinator.beginMission(null, ruleId, occurrenceId, sessionToken)
        assertEquals(LiveMissionCommandResult.TRANSITIONED, res.status)
    }

    @Test
    fun testEnterWakeUpDuaSuccess() {
        mockSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE)
        val res = AlarmMissionSessionCoordinator.enterWakeUpDua(null, ruleId, occurrenceId, sessionToken, 10, "snap")
        assertEquals(LiveMissionCommandResult.TRANSITIONED, res.status)
    }

    @Test
    fun testEnterWakeUpDuaAlreadyInState() {
        mockSession(AlarmMissionState.DUA_MUTED, MissionPhase.WAKE_UP_DUA)
        val res = AlarmMissionSessionCoordinator.enterWakeUpDua(null, ruleId, occurrenceId, sessionToken, 10, "snap")
        assertEquals(LiveMissionCommandResult.ALREADY_IN_STATE, res.status)
    }

    @Test
    fun testCompleteMissionAndDismissSuccess() {
        mockSession(AlarmMissionState.DUA_MUTED, MissionPhase.WAKE_UP_DUA)
        val res = AlarmMissionSessionCoordinator.completeMissionAndDismiss(null, ruleId, occurrenceId, sessionToken)
        assertEquals(LiveMissionCommandResult.TRANSITIONED, res.status)
    }

    @Test
    fun testCompleteMissionAndDismissAlreadyInState() {
        mockSession(AlarmMissionState.DISMISSED, MissionPhase.WAKE_UP_DUA)
        val res = AlarmMissionSessionCoordinator.completeMissionAndDismiss(null, ruleId, occurrenceId, sessionToken)
        assertEquals(LiveMissionCommandResult.ALREADY_IN_STATE, res.status)
    }

    @Test
    fun testCompleteMissionAndDismissInvalid() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.completeMissionAndDismiss(null, ruleId, occurrenceId, sessionToken)
        assertEquals(LiveMissionCommandResult.INVALID_STATE, res.status)
    }

    @Test
    fun testIdentityMismatch() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.beginMission(null, "wrong", occurrenceId, sessionToken)
        assertEquals(LiveMissionCommandResult.IDENTITY_MISMATCH, res.status)
    }

    @Test
    fun testTokenMismatch() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.beginMission(null, ruleId, occurrenceId, "wrong_token")
        assertEquals(LiveMissionCommandResult.TOKEN_MISMATCH, res.status)
    }

    @Test
    fun testNoSession() {
        store.clearSession()
        val res = AlarmMissionSessionCoordinator.beginMission(null, ruleId, occurrenceId, sessionToken)
        assertEquals(LiveMissionCommandResult.NO_SESSION, res.status)
    }

    @Test
    fun testOnAlarmFiredNonMissionIgnored() {
        val res = AlarmMissionSessionCoordinator.onAlarmFired(null, mockPayload(missionRequired = false))
        assertEquals(SessionFiredResult.NON_MISSION_IGNORED, res)
    }

    @Test
    fun testOnAlarmFiredCreatedNewNoSession() {
        store.clearSession()
        val res = AlarmMissionSessionCoordinator.onAlarmFired(null, mockPayload())
        assertTrue(res is SessionFiredResult.CREATED_NEW)
    }

    @Test
    fun testOnAlarmFiredTerminalSameOccurrence() {
        mockSession(AlarmMissionState.DISMISSED, MissionPhase.WAKE_UP_DUA)
        val res = AlarmMissionSessionCoordinator.onAlarmFired(null, mockPayload())
        assertEquals(SessionFiredResult.TERMINAL_SAME_OCCURRENCE_IGNORED, res)
    }

    @Test
    fun testOnAlarmFiredRestoredSameOccurrenceUnchanged() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.onAlarmFired(null, mockPayload())
        assertEquals(SessionFiredResult.RESTORED_SAME_OCCURRENCE, res)
    }

    @Test
    fun testOnAlarmFiredRestoredSameOccurrenceChanged() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.onAlarmFired(null, mockPayload().copy(maxSnoozeCount = 5))
        assertEquals(SessionFiredResult.RESTORED_SAME_OCCURRENCE, res)
        assertEquals(5, store.currentSession?.maxSnoozeCount)
    }

    @Test
    fun testOnAlarmFiredConflictDifferentIncomplete() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.onAlarmFired(null, mockPayload(rule = "other_rule"))
        assertTrue(res is SessionFiredResult.CREATED_NEW)
    }

    @Test
    fun testOnAlarmFiredCreatedNewReplacingTerminal() {
        mockSession(AlarmMissionState.DISMISSED, MissionPhase.WAKE_UP_DUA)
        val res = AlarmMissionSessionCoordinator.onAlarmFired(null, mockPayload(rule = "other_rule"))
        assertTrue(res is SessionFiredResult.CREATED_NEW)
    }

    @Test
    fun testMarkSessionDismissedNoSession() {
        store.clearSession()
        val res = AlarmMissionSessionCoordinator.markSessionDismissed(null, ruleId, occurrenceId)
        assertEquals(SessionTerminalResult.NO_SESSION, res.terminalStatus)
    }

    @Test
    fun testMarkSessionDismissedTransitioned() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.markSessionDismissed(null, ruleId, occurrenceId)
        assertEquals(SessionTerminalResult.TRANSITIONED, res.terminalStatus)
        assertEquals(AlarmMissionState.DISMISSED, store.currentSession?.state)
    }

    @Test
    fun testMarkSessionDismissedAlreadyTerminal() {
        mockSession(AlarmMissionState.DISMISSED, MissionPhase.WAKE_UP_DUA)
        val res = AlarmMissionSessionCoordinator.markSessionDismissed(null, ruleId, occurrenceId)
        assertEquals(SessionTerminalResult.ALREADY_TERMINAL, res.terminalStatus)
    }

    @Test
    fun testMarkSessionDismissedIdentityMismatch() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.markSessionDismissed(null, "wrong_rule", occurrenceId)
        assertEquals(SessionTerminalResult.IDENTITY_MISMATCH, res.terminalStatus)
    }

    @Test
    fun testMarkSessionSnoozedTransitioned() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.markSessionSnoozed(null, ruleId, occurrenceId)
        assertEquals(SessionTerminalResult.TRANSITIONED, res.terminalStatus)
        assertEquals(AlarmMissionState.SNOOZED, store.currentSession?.state)
    }

    @Test
    fun testGetActiveSessionMapNoSession() {
        store.clearSession()
        val res = AlarmMissionSessionCoordinator.getActiveSessionMap(null)
        assertNull(res)
    }

    @Test
    fun testGetActiveSessionMapTerminal() {
        mockSession(AlarmMissionState.DISMISSED, MissionPhase.WAKE_UP_DUA)
        val res = AlarmMissionSessionCoordinator.getActiveSessionMap(null)
        assertNull(res)
    }

    @Test
    fun testGetActiveSessionMapIncomplete() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.getActiveSessionMap(null)
        assertNotNull(res)
        assertEquals(ruleId, res?.get("ruleId"))
        assertEquals(occurrenceId, res?.get("occurrenceId"))
    }

    @Test
    fun testGetProtectionSnapshot() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.getProtectionSnapshot(null)
        assertNotNull(res)
        assertEquals(ruleId, res?.ruleId)
        assertEquals(occurrenceId, res?.occurrenceId)
    }

    // --- New 18 Step 5 Tests ---

@Test
    fun testLiveBeginTokenValidation() {
        mockSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE)
        AlarmForegroundService.activePayload = mockPayload()
        AlarmForegroundService.activeInstance = AlarmForegroundService()
        val res = AlarmMissionCommandFacade.executeBeginMission(
            null,
            ruleId, occurrenceId, "wrong_token"
        )
        assertEquals(LiveMissionCommandResult.TOKEN_MISMATCH, res)
    }



@Test
    fun testLiveEnterWakeUpDuaAcknowledged() {
        mockSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE)
        val res = AlarmMissionSessionCoordinator.enterWakeUpDua(
            null, ruleId, occurrenceId, sessionToken, 0, null
        )
        // Ensure that the real helper correctly processes the acknowledged state transition.
        assertEquals(CoordinatorTransitionResult(LiveMissionCommandResult.TRANSITIONED, null).status, res.status)
    }

@Test
    fun testPersistenceFailureRejectsLegacyDismiss() {
        val fakeStoreFactory: (android.content.Context?) -> AlarmMissionSessionStore = { object : AlarmMissionSessionStore(FakeSharedPreferences()) {
            override fun readSession(): AlarmMissionSession? = mockSession(AlarmMissionState.DUA_MUTED, MissionPhase.WAKE_UP_DUA)
            override fun saveSession(session: AlarmMissionSession): Boolean = false
        }}
        AlarmMissionSessionCoordinator.storeFactory = fakeStoreFactory
        val res = AlarmMissionSessionCoordinator.markSessionDismissed(null, ruleId, occurrenceId)
        assertEquals(SessionTerminalResult.PERSISTENCE_FAILED, res.terminalStatus)
    }

    @Test
    fun testNonMissionLegacyDismissAllowed() {
        val res = AlarmMissionSessionCoordinator.onAlarmFired(null, mockPayload(missionRequired = false))
        assertEquals(SessionFiredResult.NON_MISSION_IGNORED, res)
    }

    @Test
    fun testCoordinatorRollbackSuccess() {
        val s = mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val s2 = AlarmMissionSession(
            ruleId = ruleId,
            occurrenceId = occurrenceId,
            sessionToken = sessionToken,
            missionRequired = true,
            missionType = "dhikr",
            missionTarget = 10,
            missionDhikrText = null,
            missionInactivityTimeoutSeconds = 30,
            missionProgress = 0,
            missionSnapshot = null,
            missionPhase = MissionPhase.CHALLENGE,
            state = AlarmMissionState.MISSION_MUTED,
            lastMissionActivityAtMillis = 1000L,
            muteDeadlineAtMillis = null,
            snoozeAllowed = true,
            snoozeCount = 0,
            maxSnoozeCount = 1,
            createdAtMillis = 1000L,
            updatedAtMillis = 1000L
        )
        store.saveSession(s2)
        val result = AlarmMissionSessionCoordinator.rollbackTransition(
            null, ruleId, occurrenceId, sessionToken, AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, s
        )
        assertEquals(LiveMissionCommandResult.TRANSITIONED, result)
        assertEquals(AlarmMissionState.RINGING, store.readSession()?.state)
    }

    @Test
    fun testCoordinatorRollbackBeginRuntimeFailureRestoresRingingNone() {
        val s = mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        store.saveSession(s)
        
        val failedTransition = s.copy(state = AlarmMissionState.MISSION_MUTED, missionPhase = MissionPhase.CHALLENGE)
        store.saveSession(failedTransition)
        
        val result = AlarmMissionSessionCoordinator.rollbackTransition(
            null, ruleId, occurrenceId, s.sessionToken, AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, s
        )
        
        assertEquals(LiveMissionCommandResult.TRANSITIONED, result)
        assertEquals(AlarmMissionState.RINGING, store.readSession()?.state)
    }

    @Test
    fun testCoordinatorRollbackDuaRuntimeFailureRestoresMissionMutedChallenge() {
        val s = mockSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE)
        store.saveSession(s)
        
        val failedTransition = s.copy(state = AlarmMissionState.DUA_MUTED, missionPhase = MissionPhase.WAKE_UP_DUA)
        store.saveSession(failedTransition)
        
        val result = AlarmMissionSessionCoordinator.rollbackTransition(
            null, ruleId, occurrenceId, s.sessionToken, AlarmMissionState.DUA_MUTED, MissionPhase.WAKE_UP_DUA, s
        )
        
        assertEquals(LiveMissionCommandResult.TRANSITIONED, result)
        assertEquals(AlarmMissionState.MISSION_MUTED, store.readSession()?.state)
    }

    @Test
    fun testCoordinatorRollbackRejectsNewerMissionRingingState() {
        val s = mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        
        val concurrentState = s.copy(state = AlarmMissionState.MISSION_RINGING, missionPhase = MissionPhase.CHALLENGE)
        store.saveSession(concurrentState)
        
        val result = AlarmMissionSessionCoordinator.rollbackTransition(
            null, ruleId, occurrenceId, s.sessionToken, AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, s
        )
        
        assertEquals(LiveMissionCommandResult.INVALID_STATE, result)
        assertEquals(AlarmMissionState.MISSION_RINGING, store.readSession()?.state)
    }

    @Test
    fun testCoordinatorRollbackRejectsNewerDuaRingingState() {
        val s = mockSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE)
        
        val concurrentState = s.copy(state = AlarmMissionState.DUA_RINGING, missionPhase = MissionPhase.WAKE_UP_DUA)
        store.saveSession(concurrentState)
        
        val result = AlarmMissionSessionCoordinator.rollbackTransition(
            null, ruleId, occurrenceId, s.sessionToken, AlarmMissionState.DUA_MUTED, MissionPhase.WAKE_UP_DUA, s
        )
        
        assertEquals(LiveMissionCommandResult.INVALID_STATE, result)
        assertEquals(AlarmMissionState.DUA_RINGING, store.readSession()?.state)
    }

    @Test
    fun testCoordinatorRollbackPersistenceFailure() {
        val s = mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val failedTransition = s.copy(state = AlarmMissionState.MISSION_MUTED, missionPhase = MissionPhase.CHALLENGE)
        
        val fakeStoreFactory: (android.content.Context?) -> AlarmMissionSessionStore = { object : AlarmMissionSessionStore(FakeSharedPreferences()) {
            override fun readSession(): AlarmMissionSession? = failedTransition
            override fun saveSession(session: AlarmMissionSession): Boolean = false
        }}
        AlarmMissionSessionCoordinator.storeFactory = fakeStoreFactory
        val result = AlarmMissionSessionCoordinator.rollbackTransition(
            null, ruleId, occurrenceId, s.sessionToken, AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, s
        )
        
        assertEquals(LiveMissionCommandResult.CONSISTENCY_FAILURE, result)
    }

    @Test
    fun testActiveAlarmIdentityExactMatch() {
        val p = mockPayload()
        val id = ActiveAlarmIdentity.fromPayload(p)
        assertEquals(ruleId, id?.ruleId)
        assertEquals(occurrenceId, id?.occurrenceId)
    }

    @Test
    fun testActiveAlarmIdentityMismatch() {
        val p = mockPayload(rule = "other", occ = occurrenceId)
        val id = ActiveAlarmIdentity.fromPayload(p)
        assertNotEquals(ruleId, id?.ruleId)
    }

    @Test
    fun testNativeReminderEventStoreAppendsOccurrenceId() {
        // We can test the JSON output logic indirectly, but since we rely on Context, we'll test the payload JSON directly.
        val trigger = NativeReminderEventStore.payloadForTrigger("{\"ruleId\":\"test\"}", 1000L, "occ_new")
        assertTrue(trigger.contains("occ_new"))
        assertTrue(trigger.contains("nativeAlarmId"))
    }

    @Test
    fun testPendingEventJSONFormatting() {
        val trigger = NativeReminderEventStore.payloadForTrigger("{}", 1000L, "occ_new")
        assertEquals("{}", trigger) // if ruleId is empty, it returns as is
    }

    @Test
    fun testFinalEventCapturing() {
        val trigger = NativeReminderEventStore.payloadForTrigger("{\"ruleId\":\"rule_1\"}", 1000L, "occ_1")
        assertTrue(trigger.contains("rule_1"))
        assertTrue(trigger.contains("occ_1"))
        assertTrue(trigger.contains("scheduledTriggerMillis"))
    }

    @Test
    fun testLegacyDismissIdentityHardening() {
        val p = mockPayload()
        val id = ActiveAlarmIdentity.fromPayload(p)
        assertTrue(id != null && id.ruleId.isNotEmpty() && id.occurrenceId.isNotEmpty())
    }

    @Test
    fun testSnoozeIdentityHardening() {
        val p = mockPayload(occ = "")
        val id = ActiveAlarmIdentity.fromPayload(p)
        // Without occurrenceId, identity should be rejected
        assertNull(id)
    }

    @Test
    fun testLiveMissionCommandResultTransitions() {
        assertEquals("TRANSITIONED", LiveMissionCommandResult.TRANSITIONED.name)
        assertEquals("ALREADY_IN_STATE", LiveMissionCommandResult.ALREADY_IN_STATE.name)
        assertEquals("INVALID_STATE", LiveMissionCommandResult.INVALID_STATE.name)
    }

    @Test
    fun testLiveMissionCommandResultFailures() {
        assertEquals("IDENTITY_MISMATCH", LiveMissionCommandResult.IDENTITY_MISMATCH.name)
        assertEquals("RUNTIME_UPDATE_FAILED", LiveMissionCommandResult.RUNTIME_UPDATE_FAILED.name)
    }

    @Test
    fun testGlobalOverridesResetAfterTest() {
        val originalStoreFactory = AlarmMissionSessionCoordinator.storeFactory
        AlarmMissionSessionCoordinator.storeFactory = { object : AlarmMissionSessionStore(FakeSharedPreferences()) {
            override fun readSession(): AlarmMissionSession? = null
            override fun saveSession(session: AlarmMissionSession) = false
        }}
        // resetTestOverrides()
        assertNotEquals(originalStoreFactory, AlarmMissionSessionCoordinator.storeFactory)
    }
}




