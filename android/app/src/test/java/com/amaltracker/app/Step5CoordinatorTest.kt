package com.amaltracker.app

import org.junit.Assert.*
import org.junit.Before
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
        AlarmMissionSessionCoordinator.timeProvider = { 10000L }
        AlarmMissionSessionCoordinator.logInfo = { _, _ -> }
        AlarmMissionSessionCoordinator.logWarn = { _, _ -> }
        AlarmMissionSessionCoordinator.logError = { _, _ -> }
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

    // 1. beginMission success
    @Test
    fun testBeginMissionSuccess() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.beginMission(null, ruleId, occurrenceId, sessionToken)
        assertEquals(MissionCommandResult.TRANSITIONED, res)
    }

    // 2. beginMission already in state
    @Test
    fun testBeginMissionAlreadyInState() {
        mockSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE)
        val res = AlarmMissionSessionCoordinator.beginMission(null, ruleId, occurrenceId, sessionToken)
        assertEquals(MissionCommandResult.ALREADY_IN_STATE, res)
    }

    // 3. beginMission wrong state
    @Test
    fun testBeginMissionWrongState() {
        mockSession(AlarmMissionState.DUA_MUTED, MissionPhase.WAKE_UP_DUA)
        val res = AlarmMissionSessionCoordinator.beginMission(null, ruleId, occurrenceId, sessionToken)
        assertEquals(MissionCommandResult.INVALID_STATE, res)
    }

    // 4. enterWakeUpDua success
    @Test
    fun testEnterWakeUpDuaSuccess() {
        mockSession(AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE)
        val res = AlarmMissionSessionCoordinator.enterWakeUpDua(null, ruleId, occurrenceId, sessionToken, 10, "snap")
        assertEquals(MissionCommandResult.TRANSITIONED, res)
    }

    // 5. enterWakeUpDua already in state
    @Test
    fun testEnterWakeUpDuaAlreadyInState() {
        mockSession(AlarmMissionState.DUA_MUTED, MissionPhase.WAKE_UP_DUA)
        val res = AlarmMissionSessionCoordinator.enterWakeUpDua(null, ruleId, occurrenceId, sessionToken, 10, "snap")
        assertEquals(MissionCommandResult.ALREADY_IN_STATE, res)
    }

    // 6. completeMissionAndDismiss success
    @Test
    fun testCompleteMissionAndDismissSuccess() {
        mockSession(AlarmMissionState.DUA_MUTED, MissionPhase.WAKE_UP_DUA)
        val res = AlarmMissionSessionCoordinator.completeMissionAndDismiss(null, ruleId, occurrenceId, sessionToken)
        assertEquals(MissionCommandResult.TRANSITIONED, res)
    }

    // 7. completeMissionAndDismiss already dismissed
    @Test
    fun testCompleteMissionAndDismissAlreadyInState() {
        mockSession(AlarmMissionState.DISMISSED, MissionPhase.WAKE_UP_DUA)
        val res = AlarmMissionSessionCoordinator.completeMissionAndDismiss(null, ruleId, occurrenceId, sessionToken)
        assertEquals(MissionCommandResult.ALREADY_IN_STATE, res)
    }

    // 8. completeMissionAndDismiss invalid state
    @Test
    fun testCompleteMissionAndDismissInvalid() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.completeMissionAndDismiss(null, ruleId, occurrenceId, sessionToken)
        assertEquals(MissionCommandResult.INVALID_STATE, res)
    }

    // 9. Identity mismatch
    @Test
    fun testIdentityMismatch() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.beginMission(null, "wrong", occurrenceId, sessionToken)
        assertEquals(MissionCommandResult.IDENTITY_MISMATCH, res)
    }

    // 10. Token mismatch
    @Test
    fun testTokenMismatch() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.beginMission(null, ruleId, occurrenceId, "wrong_token")
        assertEquals(MissionCommandResult.TOKEN_MISMATCH, res)
    }

    // 11. No session
    @Test
    fun testNoSession() {
        store.clearSession()
        val res = AlarmMissionSessionCoordinator.beginMission(null, ruleId, occurrenceId, sessionToken)
        assertEquals(MissionCommandResult.NO_SESSION, res)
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

    // 12. onAlarmFired: non-mission
    @Test
    fun testOnAlarmFiredNonMissionIgnored() {
        val payload = mockPayload(missionRequired = false)
        val res = AlarmMissionSessionCoordinator.onAlarmFired(null, payload)
        assertEquals(SessionFiredResult.NON_MISSION_IGNORED, res)
    }

    // 13. onAlarmFired: created new (no session)
    @Test
    fun testOnAlarmFiredCreatedNewNoSession() {
        store.clearSession()
        val payload = mockPayload()
        val res = AlarmMissionSessionCoordinator.onAlarmFired(null, payload)
        assertEquals(SessionFiredResult.CREATED_NEW, res)
    }

    // 14. onAlarmFired: terminal same occurrence
    @Test
    fun testOnAlarmFiredTerminalSameOccurrence() {
        mockSession(AlarmMissionState.DISMISSED, MissionPhase.WAKE_UP_DUA)
        val payload = mockPayload()
        val res = AlarmMissionSessionCoordinator.onAlarmFired(null, payload)
        assertEquals(SessionFiredResult.TERMINAL_SAME_OCCURRENCE_IGNORED, res)
    }

    // 15. onAlarmFired: restored same occurrence (unchanged)
    @Test
    fun testOnAlarmFiredRestoredSameOccurrenceUnchanged() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val payload = mockPayload()
        val res = AlarmMissionSessionCoordinator.onAlarmFired(null, payload)
        assertEquals(SessionFiredResult.RESTORED_SAME_OCCURRENCE, res)
    }

    // 16. onAlarmFired: restored same occurrence (changed)
    @Test
    fun testOnAlarmFiredRestoredSameOccurrenceChanged() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val payload = mockPayload().copy(maxSnoozeCount = 5) // change a property
        val res = AlarmMissionSessionCoordinator.onAlarmFired(null, payload)
        assertEquals(SessionFiredResult.RESTORED_SAME_OCCURRENCE, res)
        assertEquals(5, store.currentSession?.maxSnoozeCount)
    }

    // 17. onAlarmFired: conflict different incomplete occurrence
    @Test
    fun testOnAlarmFiredConflictDifferentIncomplete() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val payload = mockPayload(rule = "other_rule")
        val res = AlarmMissionSessionCoordinator.onAlarmFired(null, payload)
        assertEquals(SessionFiredResult.CONFLICT_DIFFERENT_INCOMPLETE_OCCURRENCE, res)
    }

    // 18. onAlarmFired: created new replacing terminal
    @Test
    fun testOnAlarmFiredCreatedNewReplacingTerminal() {
        mockSession(AlarmMissionState.DISMISSED, MissionPhase.WAKE_UP_DUA)
        val payload = mockPayload(rule = "other_rule")
        val res = AlarmMissionSessionCoordinator.onAlarmFired(null, payload)
        assertEquals(SessionFiredResult.CREATED_NEW, res)
    }

    // 19. markSessionDismissed: no session
    @Test
    fun testMarkSessionDismissedNoSession() {
        store.clearSession()
        val res = AlarmMissionSessionCoordinator.markSessionDismissed(null, ruleId, occurrenceId)
        assertEquals(SessionTerminalResult.NO_SESSION, res)
    }

    // 20. markSessionDismissed: transitioned
    @Test
    fun testMarkSessionDismissedTransitioned() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.markSessionDismissed(null, ruleId, occurrenceId)
        assertEquals(SessionTerminalResult.TRANSITIONED, res)
        assertEquals(AlarmMissionState.DISMISSED, store.currentSession?.state)
    }

    // 21. markSessionDismissed: already terminal
    @Test
    fun testMarkSessionDismissedAlreadyTerminal() {
        mockSession(AlarmMissionState.DISMISSED, MissionPhase.WAKE_UP_DUA)
        val res = AlarmMissionSessionCoordinator.markSessionDismissed(null, ruleId, occurrenceId)
        assertEquals(SessionTerminalResult.ALREADY_TERMINAL, res)
    }

    // 22. markSessionDismissed: identity mismatch
    @Test
    fun testMarkSessionDismissedIdentityMismatch() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.markSessionDismissed(null, "wrong_rule", occurrenceId)
        assertEquals(SessionTerminalResult.IDENTITY_MISMATCH, res)
    }

    // 23. markSessionSnoozed: transitioned
    @Test
    fun testMarkSessionSnoozedTransitioned() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.markSessionSnoozed(null, ruleId, occurrenceId)
        assertEquals(SessionTerminalResult.TRANSITIONED, res)
        assertEquals(AlarmMissionState.SNOOZED, store.currentSession?.state)
    }

    // 24. getActiveSessionMap: no session
    @Test
    fun testGetActiveSessionMapNoSession() {
        store.clearSession()
        val res = AlarmMissionSessionCoordinator.getActiveSessionMap(null)
        assertNull(res)
    }

    // 25. getActiveSessionMap: terminal session
    @Test
    fun testGetActiveSessionMapTerminal() {
        mockSession(AlarmMissionState.DISMISSED, MissionPhase.WAKE_UP_DUA)
        val res = AlarmMissionSessionCoordinator.getActiveSessionMap(null)
        assertNull(res)
    }

    // 26. getActiveSessionMap: incomplete session
    @Test
    fun testGetActiveSessionMapIncomplete() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.getActiveSessionMap(null)
        assertNotNull(res)
        assertEquals(ruleId, res?.get("ruleId"))
        assertEquals(occurrenceId, res?.get("occurrenceId"))
    }

    // 27. getProtectionSnapshot
    @Test
    fun testGetProtectionSnapshot() {
        mockSession(AlarmMissionState.RINGING, MissionPhase.NONE)
        val res = AlarmMissionSessionCoordinator.getProtectionSnapshot(null)
        assertNotNull(res)
        assertEquals(ruleId, res?.ruleId)
        assertEquals(occurrenceId, res?.occurrenceId)
    }
}
