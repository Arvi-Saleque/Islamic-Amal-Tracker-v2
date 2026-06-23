package com.amaltracker.app

import android.content.SharedPreferences
import org.junit.Assert.*
import org.junit.Before
import org.junit.Test
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors

class FakeSharedPreferences : SharedPreferences {
    val data = mutableMapOf<String, String>()

    override fun getAll(): MutableMap<String, *> = data.toMutableMap()
    override fun getString(key: String, defValue: String?): String? = data[key] ?: defValue
    override fun getStringSet(key: String, defValues: MutableSet<String>?): MutableSet<String>? = null
    override fun getInt(key: String, defValue: Int): Int = data[key]?.toIntOrNull() ?: defValue
    override fun getLong(key: String, defValue: Long): Long = data[key]?.toLongOrNull() ?: defValue
    override fun getFloat(key: String, defValue: Float): Float = data[key]?.toFloatOrNull() ?: defValue
    override fun getBoolean(key: String, defValue: Boolean): Boolean = data[key]?.toBoolean() ?: defValue
    override fun contains(key: String): Boolean = data.containsKey(key)
    override fun edit(): SharedPreferences.Editor = FakeEditor(this)
    override fun registerOnSharedPreferenceChangeListener(listener: SharedPreferences.OnSharedPreferenceChangeListener?) {}
    override fun unregisterOnSharedPreferenceChangeListener(listener: SharedPreferences.OnSharedPreferenceChangeListener?) {}

    class FakeEditor(private val prefs: FakeSharedPreferences) : SharedPreferences.Editor {
        private val updates = mutableMapOf<String, String?>()
        private var clear = false

        override fun putString(key: String, value: String?): SharedPreferences.Editor = apply { updates[key] = value }
        override fun putStringSet(key: String, values: MutableSet<String>?): SharedPreferences.Editor = this
        override fun putInt(key: String, value: Int): SharedPreferences.Editor = apply { updates[key] = value.toString() }
        override fun putLong(key: String, value: Long): SharedPreferences.Editor = apply { updates[key] = value.toString() }
        override fun putFloat(key: String, value: Float): SharedPreferences.Editor = apply { updates[key] = value.toString() }
        override fun putBoolean(key: String, value: Boolean): SharedPreferences.Editor = apply { updates[key] = value.toString() }
        override fun remove(key: String): SharedPreferences.Editor = apply { updates[key] = null }
        override fun clear(): SharedPreferences.Editor = apply { clear = true }
        override fun commit(): Boolean { 
            apply()
            return true 
        }
        override fun apply() {
            if (clear) prefs.data.clear()
            for ((k, v) in updates) {
                if (v == null) prefs.data.remove(k) else prefs.data[k] = v
            }
        }
    }
}

class AlarmMissionSessionStoreTest {

    private lateinit var prefs: FakeSharedPreferences
    private lateinit var store: AlarmMissionSessionStore

    @Before
    fun setup() {
        prefs = FakeSharedPreferences()
        store = AlarmMissionSessionStore(prefs)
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
            missionTarget = 3,
            missionDhikrText = null,
            missionProgress = 1,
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

    @Test
    fun `session can be serialized, saved, loaded, and remains equal`() {
        val session = createDummySession()
        assertTrue(store.saveSession(session))
        val loaded = store.readSession()
        assertEquals(session, loaded)
    }

    @Test
    fun `all enum values survive serialization`() {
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

    @Test
    fun `updating progress preserves occurrence ID and session token`() {
        val session = createDummySession()
        store.saveSession(session)

        val success = store.updateSessionSafely { it.copy(missionProgress = it.missionProgress + 1) }
        assertTrue(success)

        val updated = store.readSession()
        assertNotNull(updated)
        assertEquals(session.occurrenceId, updated!!.occurrenceId)
        assertEquals(session.sessionToken, updated.sessionToken)
        assertEquals(2, updated.missionProgress)
    }

    @Test
    fun `clearing session removes it`() {
        val session = createDummySession()
        store.saveSession(session)
        assertNotNull(store.readSession())

        assertTrue(store.clearSession())
        assertNull(store.readSession())
    }

    @Test
    fun `incomplete mission semantics - corrected tests`() {
        val t1 = createDummySession(state = AlarmMissionState.RINGING, phase = MissionPhase.NONE, required = true)
        assertTrue(t1.hasIncompleteMission())
        
        val t2 = createDummySession(state = AlarmMissionState.MISSION_MUTED, phase = MissionPhase.CHALLENGE, required = true)
        assertTrue(t2.hasIncompleteMission())
        
        val t3 = createDummySession(state = AlarmMissionState.DUA_MUTED, phase = MissionPhase.WAKE_UP_DUA, required = true)
        assertTrue(t3.hasIncompleteMission())
        
        val t4 = createDummySession(state = AlarmMissionState.DISMISSED, required = true)
        assertFalse(t4.hasIncompleteMission())
        
        val t5 = createDummySession(state = AlarmMissionState.SNOOZED, required = true)
        assertFalse(t5.hasIncompleteMission())
        
        val t6 = createDummySession(state = AlarmMissionState.RINGING, required = false)
        assertFalse(t6.hasIncompleteMission())
    }

    @Test
    fun `concurrent updates do not lose progress`() {
        val session = createDummySession().copy(missionProgress = 0)
        store.saveSession(session)

        val numThreads = 10
        val updatesPerThread = 100
        val latch = CountDownLatch(numThreads)
        val executor = Executors.newFixedThreadPool(numThreads)

        for (i in 0 until numThreads) {
            executor.submit {
                for (j in 0 until updatesPerThread) {
                    store.updateSessionSafely { it.copy(missionProgress = it.missionProgress + 1) }
                }
                latch.countDown()
            }
        }

        latch.await()
        executor.shutdown()

        val finalSession = store.readSession()
        assertNotNull(finalSession)
        assertEquals(numThreads * updatesPerThread, finalSession!!.missionProgress)
    }

    private fun assertCorruptDataHandled(invalidJson: String) {
        prefs.edit().putString("active_session", invalidJson).commit()
        assertNull(store.readSession())
        assertNull(prefs.getString("active_session", null))
    }

    @Test
    fun `missing required field returns null and clears`() {
        assertCorruptDataHandled("""{"ruleId":"1"}""")
    }

    @Test
    fun `invalid enum value returns null and clears`() {
        val validSession = createDummySession()
        store.saveSession(validSession)
        val json = prefs.getString("active_session", "")!!
        val invalidJson = json.replace("CHALLENGE", "UNKNOWN_PHASE")
        assertCorruptDataHandled(invalidJson)
    }

    @Test
    fun `wrong JSON type returns null and clears`() {
        val validSession = createDummySession()
        store.saveSession(validSession)
        val json = prefs.getString("active_session", "")!!
        val invalidJson = json.replace(""""missionProgress":1""", """"missionProgress":"one"""")
        assertCorruptDataHandled(invalidJson)
    }

    @Test
    fun `blank occurrence ID returns null and clears`() {
        val session = createDummySession().copy(occurrenceId = "  ")
        store.saveSession(session)
        assertNull(store.readSession())
        assertNull(prefs.getString("active_session", null))
    }

    @Test
    fun `negative progress returns null and clears`() {
        val session = createDummySession().copy(missionProgress = -1)
        store.saveSession(session)
        assertNull(store.readSession())
        assertNull(prefs.getString("active_session", null))
    }

    @Test
    fun `snooze count greater than maximum returns null and clears`() {
        val session = createDummySession().copy(snoozeCount = 4, maxSnoozeCount = 3)
        store.saveSession(session)
        assertNull(store.readSession())
        assertNull(prefs.getString("active_session", null))
    }

    @Test
    fun `updated timestamp earlier than created timestamp returns null and clears`() {
        val session = createDummySession().copy(createdAtMillis = 2000L, updatedAtMillis = 1000L)
        store.saveSession(session)
        assertNull(store.readSession())
        assertNull(prefs.getString("active_session", null))
    }
}
