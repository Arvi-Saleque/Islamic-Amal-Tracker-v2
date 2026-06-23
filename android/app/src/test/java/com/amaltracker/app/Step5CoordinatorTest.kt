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
}
