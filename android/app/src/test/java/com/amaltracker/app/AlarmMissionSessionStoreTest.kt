package com.amaltracker.app

import com.amaltracker.app.PendingAlarmQueue
import com.amaltracker.app.TerminalOccurrenceLedger

import android.content.SharedPreferences
import org.junit.Assert.*
import org.junit.Before
import org.junit.Test
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

class FakeSharedPreferences : SharedPreferences {
    val data = mutableMapOf<String, Any?>()
    var failCommit = false
    var failRemove = false

    override fun getAll(): MutableMap<String, *> = data.toMutableMap()
    override fun getString(key: String, defValue: String?): String? {
        val value = data[key] ?: return defValue
        if (value !is String) throw ClassCastException("Wrong type")
        return value
    }
    override fun getStringSet(key: String, defValues: MutableSet<String>?): MutableSet<String>? = null
    override fun getInt(key: String, defValue: Int): Int = data[key] as? Int ?: defValue
    override fun getLong(key: String, defValue: Long): Long = data[key] as? Long ?: defValue
    override fun getFloat(key: String, defValue: Float): Float = data[key] as? Float ?: defValue
    override fun getBoolean(key: String, defValue: Boolean): Boolean = data[key] as? Boolean ?: defValue
    override fun contains(key: String): Boolean = data.containsKey(key)
    override fun edit(): SharedPreferences.Editor = FakeEditor(this)
    override fun registerOnSharedPreferenceChangeListener(listener: SharedPreferences.OnSharedPreferenceChangeListener?) {}
    override fun unregisterOnSharedPreferenceChangeListener(listener: SharedPreferences.OnSharedPreferenceChangeListener?) {}

    class FakeEditor(private val prefs: FakeSharedPreferences) : SharedPreferences.Editor {
        private val updates = mutableMapOf<String, Any?>()
        private var clear = false

        override fun putString(key: String, value: String?): SharedPreferences.Editor = apply { updates[key] = value }
        override fun putStringSet(key: String, values: MutableSet<String>?): SharedPreferences.Editor = this
        override fun putInt(key: String, value: Int): SharedPreferences.Editor = apply { updates[key] = value }
        override fun putLong(key: String, value: Long): SharedPreferences.Editor = apply { updates[key] = value }
        override fun putFloat(key: String, value: Float): SharedPreferences.Editor = apply { updates[key] = value }
        override fun putBoolean(key: String, value: Boolean): SharedPreferences.Editor = apply { updates[key] = value }
        override fun remove(key: String): SharedPreferences.Editor = apply { updates[key] = null }
        override fun clear(): SharedPreferences.Editor = apply { clear = true }
        override fun commit(): Boolean { 
            if (prefs.failCommit) return false
            applyUpdates()
            return true 
        }
        override fun apply() {
            applyUpdates()
        }
        private fun applyUpdates() {
            if (clear) prefs.data.clear()
            for ((k, v) in updates) {
                if (v == null && prefs.failRemove) continue
                if (v == null) prefs.data.remove(k) else prefs.data[k] = v
            }
        }
    }
}

class TestLogger : AlarmMissionSessionLogger {
    val errors = mutableListOf<String>()
    override fun error(message: String, throwable: Throwable?) {
        errors.add(message)
    }
}

class AlarmMissionSessionStoreTest {

    private lateinit var prefs: FakeSharedPreferences
    private lateinit var testLogger: TestLogger
    private lateinit var store: AlarmMissionSessionStore

    @Before
    fun setup() {
        AlarmForegroundService.activeInstance = null
        prefs = FakeSharedPreferences()
        testLogger = TestLogger()
        store = AlarmMissionSessionStore(prefs, testLogger)
    }

    private fun createDummySession(
        state: AlarmMissionState = AlarmMissionState.MISSION_RINGING,
        phase: MissionPhase = MissionPhase.CHALLENGE,
        required: Boolean = true
    ): AlarmMissionSession {
        return AlarmMissionSession(
            ruleId = "rule_1",
            occurrenceId = "occ_1",
            sessionToken = "tok_1",
            missionRequired = required,
            missionType = "math",
            missionTarget = 10,
            missionDhikrText = "Subhanallah",
            missionInactivityTimeoutSeconds = 30,
            missionProgress = 5,
            missionSnapshot = null,
            missionPhase = phase,
            state = state,
            lastMissionActivityAtMillis = 1000L,
            muteDeadlineAtMillis = 2000L,
            snoozeAllowed = true,
            snoozeCount = 0,
            maxSnoozeCount = 3,
            createdAtMillis = 500L,
            updatedAtMillis = 1500L
        )
    }

    // 1. Valid session save/load equality.
    @Test
    fun `valid session save load equality`() {
        val session = createDummySession()
        assertTrue(store.saveSession(session))
        val loaded = store.readSession()
        assertEquals(session, loaded)
    }

    // 2. Every state and phase enum serializes correctly.
    @Test
    fun `every state and phase enum serializes correctly`() {
        for (state in AlarmMissionState.values()) {
            for (phase in MissionPhase.values()) {
                val session = createDummySession(state = state, phase = phase)
                store.saveSession(session)
                val loaded = store.readSession()
                assertNotNull(loaded)
                assertEquals(state, loaded!!.state)
                assertEquals(phase, loaded.missionPhase)
            }
        }
    }

    // 3. RINGING + missionRequired + NONE is incomplete.
    @Test
    fun `ringing missionRequired none is incomplete`() {
        val session = createDummySession(state = AlarmMissionState.RINGING, phase = MissionPhase.NONE, required = true)
        assertTrue(session.hasIncompleteMission())
    }

    // 4. Terminal states are not incomplete.
    @Test
    fun `terminal states are not incomplete`() {
        val s1 = createDummySession(state = AlarmMissionState.DISMISSED, required = true)
        assertFalse(s1.hasIncompleteMission())
        val s2 = createDummySession(state = AlarmMissionState.SNOOZED, required = true)
        assertFalse(s2.hasIncompleteMission())
    }

    // 5. Non-mission session is not an incomplete mission.
    @Test
    fun `non-mission session is not an incomplete mission`() {
        val session = createDummySession(state = AlarmMissionState.RINGING, required = false)
        assertFalse(session.hasIncompleteMission())
    }

    // 6. Generated token is non-empty.
    @Test
    fun `generated token is non empty`() {
        assertTrue(AlarmMissionSession.generateSessionToken().isNotEmpty())
    }

    // 7. Multiple generated tokens are different.
    @Test
    fun `multiple generated tokens are different`() {
        assertNotEquals(AlarmMissionSession.generateSessionToken(), AlarmMissionSession.generateSessionToken())
    }

    // 8. Clearing removes a session.
    @Test
    fun `clearing removes a session`() {
        store.saveSession(createDummySession())
        assertTrue(store.clearSession())
        assertNull(store.readSession())
    }

    // 9. Cross-instance concurrent updates lose no progress.
    @Test
    fun `cross instance concurrent updates lose no progress`() {
        val storeA = AlarmMissionSessionStore(prefs, testLogger)
        val storeB = AlarmMissionSessionStore(prefs, testLogger)
        
        val session = createDummySession().copy(missionProgress = 0)
        storeA.saveSession(session)

        val numThreads = 10
        val updatesPerThread = 100
        val executor = Executors.newFixedThreadPool(numThreads)
        
        try {
            val futures = (0 until numThreads).map { i ->
                executor.submit {
                    val storeToUse = if (i % 2 == 0) storeA else storeB
                    for (j in 0 until updatesPerThread) {
                        storeToUse.updateSessionSafely { it.copy(missionProgress = it.missionProgress + 1) }
                    }
                }
            }
            futures.forEach { it.get(5, TimeUnit.SECONDS) }
        } finally {
            executor.shutdownNow()
        }

        val finalSession = storeA.readSession()
        assertNotNull(finalSession)
        assertEquals(numThreads * updatesPerThread, finalSession!!.missionProgress)
    }

    private fun assertCorruptDataHandled(invalidJson: String) {
        prefs.edit().putString("active_session", invalidJson).commit()
        assertNull(store.readSession())
        assertNull(prefs.getString("active_session", null))
        assertTrue(testLogger.errors.isNotEmpty())
    }

    // 10. Malformed JSON is cleared safely.
    @Test
    fun `malformed json is cleared safely`() {
        assertCorruptDataHandled("{ invalid ]")
    }

    // 11. Missing required field is cleared safely.
    @Test
    fun `missing required field is cleared safely`() {
        assertCorruptDataHandled("""{"ruleId":"1"}""")
    }

    // 12. Invalid enum is cleared safely.
    @Test
    fun `invalid enum is cleared safely`() {
        store.saveSession(createDummySession())
        val json = prefs.getString("active_session", "")!!
        assertCorruptDataHandled(json.replace("CHALLENGE", "UNKNOWN_PHASE"))
    }

    // 13. Wrong JSON field type is cleared safely.
    @Test
    fun `wrong json field type is cleared safely`() {
        store.saveSession(createDummySession())
        val json = prefs.getString("active_session", "")!!
        assertCorruptDataHandled(json.replace(Regex("\"missionProgress\":\\d+"), "\"missionProgress\":\"five\""))
    }

    // 14. Wrong SharedPreferences stored value type is cleared safely.
    @Test
    fun `wrong sharedpreferences stored value type is cleared safely`() {
        prefs.data["active_session"] = 12345 // Int instead of String
        assertNull(store.readSession())
        assertNull(prefs.getString("active_session", null))
        assertTrue(testLogger.errors.isNotEmpty())
    }

    private fun assertInvalidSessionRejected(invalidSession: AlarmMissionSession) {
        val validSession = createDummySession().copy(missionProgress = 100)
        store.saveSession(validSession)
        
        // 24. Direct save of an invalid session returns false and preserves the previous valid session.
        assertFalse(store.saveSession(invalidSession))
        assertEquals(100, store.readSession()?.missionProgress)
        
        // 25. Invalid updater result returns false and preserves the previous valid session.
        assertFalse(store.updateSessionSafely { invalidSession })
        assertEquals(100, store.readSession()?.missionProgress)
    }

    // 15. Blank rule ID is rejected.
    @Test
    fun `blank rule id is rejected`() {
        assertInvalidSessionRejected(createDummySession().copy(ruleId = "  "))
    }

    // 16. Blank occurrence ID is rejected.
    @Test
    fun `blank occurrence id is rejected`() {
        assertInvalidSessionRejected(createDummySession().copy(occurrenceId = "  "))
    }

    // 17. Blank session token is rejected.
    @Test
    fun `blank session token is rejected`() {
        assertInvalidSessionRejected(createDummySession().copy(sessionToken = ""))
    }

    // 18. Negative mission progress is rejected.
    @Test
    fun `negative mission progress is rejected`() {
        assertInvalidSessionRejected(createDummySession().copy(missionProgress = -1))
    }

    // 19. Negative Snooze count is rejected.
    @Test
    fun `negative snooze count is rejected`() {
        assertInvalidSessionRejected(createDummySession().copy(snoozeCount = -1))
    }

    // 20. Negative maximum Snooze count is rejected.
    @Test
    fun `negative max snooze count is rejected`() {
        assertInvalidSessionRejected(createDummySession().copy(maxSnoozeCount = -1))
    }

    // 21. Snooze count greater than maximum is rejected.
    @Test
    fun `snooze count greater than maximum is rejected`() {
        assertInvalidSessionRejected(createDummySession().copy(snoozeCount = 4, maxSnoozeCount = 3))
    }

    // 22. Non-positive mission target is rejected.
    @Test
    fun `non positive mission target is rejected`() {
        assertInvalidSessionRejected(createDummySession().copy(missionTarget = 0))
        assertInvalidSessionRejected(createDummySession().copy(missionTarget = -5))
    }

    // 23. Invalid timestamp ordering is rejected.
    @Test
    fun `invalid timestamp ordering is rejected`() {
        assertInvalidSessionRejected(createDummySession().copy(createdAtMillis = 2000L, updatedAtMillis = 1000L))
    }

    // 26. Save commit failure returns false and preserves existing storage.
    @Test
    fun `save commit failure returns false and preserves existing storage`() {
        val validSession = createDummySession().copy(missionProgress = 100)
        store.saveSession(validSession)
        
        prefs.failCommit = true
        val newSession = createDummySession().copy(missionProgress = 200)
        assertFalse(store.saveSession(newSession))
        
        prefs.failCommit = false
        assertEquals(100, store.readSession()?.missionProgress)
    }

    // 27. Update commit failure returns false and preserves the previous session.
    @Test
    fun `update commit failure returns false and preserves previous session`() {
        val validSession = createDummySession().copy(missionProgress = 100)
        store.saveSession(validSession)
        
        prefs.failCommit = true
        assertFalse(store.updateSessionSafely { it.copy(missionProgress = 200) })
        
        prefs.failCommit = false
        assertEquals(100, store.readSession()?.missionProgress)
    }

    // 28. Clear commit failure returns false and leaves the stored session available.
    @Test
    fun `clear commit failure returns false and leaves stored session available`() {
        val validSession = createDummySession().copy(missionProgress = 100)
        store.saveSession(validSession)
        
        prefs.failCommit = true
        assertFalse(store.clearSession())
        
        prefs.failCommit = false
        assertNotNull(store.readSession())
    }

    // 29. Logging failures do not crash the store.
    @Test
    fun `logging failures do not crash the store`() {
        val crashingLogger = AlarmMissionSessionLogger { _, _ -> throw RuntimeException("Logger crashed") }
        val crashingStore = AlarmMissionSessionStore(prefs, crashingLogger)
        
        // This save will cause validation to fail, which triggers logger.error(), which crashes.
        // But safeLogError swallows it, so the save should just gracefully return false without crashing.
        val invalidSession = createDummySession().copy(missionProgress = -1)
        assertFalse(crashingStore.saveSession(invalidSession))
    }
}
