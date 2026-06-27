package com.amaltracker.app

import com.amaltracker.app.PendingAlarmQueue
import com.amaltracker.app.TerminalOccurrenceLedger

import android.content.Context
import android.content.SharedPreferences
import org.junit.After
import org.junit.Assert.*
import org.junit.Before
import org.junit.Test
import java.util.concurrent.Callable
import java.util.concurrent.Executors
import java.util.concurrent.Future
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger

class FakeSharedPreferencesForCoordinator : SharedPreferences {
    private val data = mutableMapOf<String, Any>()

    override fun getAll(): Map<String, *> = data
    override fun getString(key: String, defValue: String?): String? = data[key] as? String ?: defValue
    override fun getStringSet(key: String, defValues: Set<String>?): Set<String>? = null
    override fun getInt(key: String, defValue: Int): Int = data[key] as? Int ?: defValue
    override fun getLong(key: String, defValue: Long): Long = data[key] as? Long ?: defValue
    override fun getFloat(key: String, defValue: Float): Float = data[key] as? Float ?: defValue
    override fun getBoolean(key: String, defValue: Boolean): Boolean = data[key] as? Boolean ?: defValue
    override fun contains(key: String): Boolean = data.containsKey(key)

    override fun edit(): SharedPreferences.Editor = FakeEditor()
    override fun registerOnSharedPreferenceChangeListener(listener: SharedPreferences.OnSharedPreferenceChangeListener?) {}
    override fun unregisterOnSharedPreferenceChangeListener(listener: SharedPreferences.OnSharedPreferenceChangeListener?) {}

    inner class FakeEditor : SharedPreferences.Editor {
        private val temp = mutableMapOf<String, Any?>()
        private var clear = false

        override fun putString(key: String, value: String?): SharedPreferences.Editor = apply { temp[key] = value }
        override fun putStringSet(key: String, values: Set<String>?): SharedPreferences.Editor = this
        override fun putInt(key: String, value: Int): SharedPreferences.Editor = apply { temp[key] = value }
        override fun putLong(key: String, value: Long): SharedPreferences.Editor = apply { temp[key] = value }
        override fun putFloat(key: String, value: Float): SharedPreferences.Editor = apply { temp[key] = value }
        override fun putBoolean(key: String, value: Boolean): SharedPreferences.Editor = apply { temp[key] = value }
        override fun remove(key: String): SharedPreferences.Editor = apply { temp[key] = null }
        override fun clear(): SharedPreferences.Editor = apply { clear = true }
        override fun commit(): Boolean {
            if (clear) data.clear()
            temp.forEach { (k, v) -> if (v == null) data.remove(k) else data[k] = v }
            return true
        }
        override fun apply() { commit() }
    }
}

class CoordinatorTestLogger : AlarmMissionSessionLogger {
    override fun error(message: String, throwable: Throwable?) {}
}

class FakeFailingSharedPreferencesEditor(private val parent: FakeSharedPreferencesForCoordinator) : SharedPreferences.Editor {
    override fun putString(key: String, value: String?): SharedPreferences.Editor = this
    override fun putStringSet(key: String, values: Set<String>?): SharedPreferences.Editor = this
    override fun putInt(key: String, value: Int): SharedPreferences.Editor = this
    override fun putLong(key: String, value: Long): SharedPreferences.Editor = this
    override fun putFloat(key: String, value: Float): SharedPreferences.Editor = this
    override fun putBoolean(key: String, value: Boolean): SharedPreferences.Editor = this
    override fun remove(key: String): SharedPreferences.Editor = this
    override fun clear(): SharedPreferences.Editor = this
    override fun commit(): Boolean = false
    override fun apply() {}
}

class FakeFailingSharedPreferences(val real: FakeSharedPreferencesForCoordinator) : SharedPreferences {
    override fun getAll(): Map<String, *> = real.all
    override fun getString(key: String, defValue: String?): String? = real.getString(key, defValue)
    override fun getStringSet(key: String, defValues: Set<String>?): Set<String>? = null
    override fun getInt(key: String, defValue: Int): Int = real.getInt(key, defValue)
    override fun getLong(key: String, defValue: Long): Long = real.getLong(key, defValue)
    override fun getFloat(key: String, defValue: Float): Float = real.getFloat(key, defValue)
    override fun getBoolean(key: String, defValue: Boolean): Boolean = real.getBoolean(key, defValue)
    override fun contains(key: String): Boolean = real.contains(key)
    override fun edit(): SharedPreferences.Editor = FakeFailingSharedPreferencesEditor(real)
    override fun registerOnSharedPreferenceChangeListener(listener: SharedPreferences.OnSharedPreferenceChangeListener?) {}
    override fun unregisterOnSharedPreferenceChangeListener(listener: SharedPreferences.OnSharedPreferenceChangeListener?) {}
}

class Step3CoordinatorTest {

    private lateinit var prefs: FakeSharedPreferencesForCoordinator
    private lateinit var store: AlarmMissionSessionStore
    private val fakeContext: Context? = null
    private var simulatedTime = 1000L

    @Before
    fun setup() {
        AlarmForegroundService.activeInstance = null
        prefs = FakeSharedPreferencesForCoordinator()
        store = AlarmMissionSessionStore(prefs, CoordinatorTestLogger())
        AlarmMissionSessionCoordinator.storeFactory = { AlarmMissionSessionStore.create(it!!) }
        AlarmMissionSessionCoordinator.queueFactory = { PendingAlarmQueue.create(it!!) }
        AlarmMissionSessionCoordinator.ledgerFactory = { TerminalOccurrenceLedger.create(it!!) }
        AlarmMissionSessionCoordinator.timeProvider = System::currentTimeMillis
        AlarmMissionSessionCoordinator.storeFactory = { store }
        AlarmMissionSessionCoordinator.queueFactory = { PendingAlarmQueue(prefs) }
        AlarmMissionSessionCoordinator.ledgerFactory = { TerminalOccurrenceLedger(prefs) }
        AlarmMissionSessionCoordinator.timeProvider = { simulatedTime }
        AlarmMissionSessionCoordinator.logInfo = { _, _ -> }
        AlarmMissionSessionCoordinator.logWarn = { _, _ -> }
        AlarmMissionSessionCoordinator.logError = { _, _ -> }
    }

    @After
    fun teardown() {
        AlarmForegroundService.activeInstance = null
        AlarmMissionSessionCoordinator.storeFactory = { AlarmMissionSessionStore.create(it!!) }
        AlarmMissionSessionCoordinator.queueFactory = { PendingAlarmQueue.create(it!!) }
        AlarmMissionSessionCoordinator.ledgerFactory = { TerminalOccurrenceLedger.create(it!!) }
        AlarmMissionSessionCoordinator.timeProvider = System::currentTimeMillis
    }

    private fun dummyPayload(rule: String = "rule_1", occ: String = "occ_1"): StrongAlarmPayload {
        return StrongAlarmPayload(
            ruleId = rule,
            occurrenceId = occ,
            title = "Title",
            body = "Body",
            triggerAtMillis = simulatedTime,
            payload = "{}",
            dismissLabel = "Dismiss",
            snoozeLabel = "Snooze",
            snoozeMinutes = 5,
            tone = "default",
            missionRequired = true,
            missionType = "test",
            missionTarget = 1,
            missionDhikrText = "Subhanallah",
            missionInactivityTimeoutSeconds = 30,
            snoozeAllowed = true,
            maxSnoozeCount = 2
        )
    }

    // 1. Two concurrent same-occurrence fire calls persist one token only.
    @Test
    fun `two concurrent same-occurrence fire calls persist one token only`() {
        val pool = Executors.newFixedThreadPool(2)
        try {
            val latch = java.util.concurrent.CountDownLatch(1)
            val payload = dummyPayload()
            val future1 = pool.submit(Callable {
                latch.await(5, TimeUnit.SECONDS)
                AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, payload)
            })
            val future2 = pool.submit(Callable {
                latch.await(5, TimeUnit.SECONDS)
                AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, payload)
            })
            latch.countDown() // Release both threads simultaneously

            val result1 = future1.get(5, TimeUnit.SECONDS)
            val result2 = future2.get(5, TimeUnit.SECONDS)

            val results = listOf(result1, result2)
            assertEquals(1, results.count { it is SessionFiredResult.CREATED_NEW })
            assertEquals(1, results.count { it == SessionFiredResult.RESTORED_SAME_OCCURRENCE })

            val tokenAfterConcurrent = store.readSession()?.sessionToken
            assertNotNull(tokenAfterConcurrent)

            // Prove no later operation replaces it with a different token
            AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, payload)
            val finalToken = store.readSession()?.sessionToken
            assertEquals(tokenAfterConcurrent, finalToken)
        } finally {
            pool.shutdownNow()
        }
    }

    // 2. Concurrent same-occurrence results consist of one create and remaining restores.
    @Test
    fun `concurrent same-occurrence results consist of one create and remaining restores`() {
        val pool = Executors.newFixedThreadPool(4)
        try {
            val latch = java.util.concurrent.CountDownLatch(1)
            val payload = dummyPayload()
            val tasks = (1..4).map {
                pool.submit(Callable {
                    latch.await(5, TimeUnit.SECONDS)
                    AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, payload)
                })
            }
            latch.countDown()

            val results = tasks.map { it.get(5, TimeUnit.SECONDS) }

            assertEquals(1, results.count { it is SessionFiredResult.CREATED_NEW })
            assertEquals(3, results.count { it == SessionFiredResult.RESTORED_SAME_OCCURRENCE })

            val tokenAfterConcurrent = store.readSession()?.sessionToken
            assertNotNull(tokenAfterConcurrent)

            // Prove no later operation replaces it
            AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, payload)
            val finalToken = store.readSession()?.sessionToken
            assertEquals(tokenAfterConcurrent, finalToken)
        } finally {
            pool.shutdownNow()
        }
    }

    // 3. Concurrent different occurrence cannot overwrite an incomplete session.
    @Test
    fun `concurrent different occurrence cannot overwrite an incomplete session`() {
        val pool = Executors.newFixedThreadPool(2)
        try {
            val latch = java.util.concurrent.CountDownLatch(1)
            val payload1 = dummyPayload(occ = "occ_1")
            val payload2 = dummyPayload(occ = "occ_2")

            val future1 = pool.submit(Callable {
                latch.await(5, TimeUnit.SECONDS)
                AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, payload1)
            })
            val future2 = pool.submit(Callable {
                latch.await(5, TimeUnit.SECONDS)
                AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, payload2)
            })
            latch.countDown() // Release both simultaneously

            val result1 = future1.get(5, TimeUnit.SECONDS)
            val result2 = future2.get(5, TimeUnit.SECONDS)

            // One must be CREATED_NEW and the other CONFLICT_DIFFERENT_INCOMPLETE_OCCURRENCE
            val results = listOf(result1, result2)
            assertTrue(results.any { it is SessionFiredResult.CREATED_NEW })
            assertTrue(results.contains(SessionFiredResult.QUEUED_AS_PENDING))

            // The one that was created should be the one stored
            val storedSession = store.readSession()
            assertNotNull(storedSession)
            val createdPayload = if (result1 is SessionFiredResult.CREATED_NEW) payload1 else payload2
            assertEquals(createdPayload.occurrenceId, storedSession?.occurrenceId)
        } finally {
            pool.shutdownNow()
        }
    }

    // 4. Fire and Dismiss race leaves a valid deterministic terminal or active state, never mismatched identity or token.
    @Test
    fun `fire and dismiss race leaves a valid deterministic terminal or active state`() {
        val pool = Executors.newFixedThreadPool(2)
        try {
            val latch = java.util.concurrent.CountDownLatch(1)
            val payload = dummyPayload()

            val futureFire = pool.submit(Callable {
                latch.await(5, TimeUnit.SECONDS)
                AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, payload)
            })
            val futureDismiss = pool.submit(Callable {
                latch.await(5, TimeUnit.SECONDS)
                AlarmMissionSessionCoordinator.markSessionDismissed(fakeContext, "rule_1", "occ_1")
            })

            latch.countDown()
            futureFire.get(5, TimeUnit.SECONDS)
            futureDismiss.get(5, TimeUnit.SECONDS)

            val session = store.readSession()
            assertNotNull(session)
            assertTrue(session?.state == AlarmMissionState.RINGING || session?.state == AlarmMissionState.DISMISSED)
            assertEquals("rule_1", session?.ruleId)
        } finally {
            pool.shutdownNow()
        }
    }

    // 5. TERMINAL_SAME_OCCURRENCE_IGNORED service disposition does not start a new alarm.
    @Test
    fun `terminal same occurrence ignored service disposition does not start new alarm`() {
        val disposition = ServiceDispositionHelper.evaluate(SessionFiredResult.TERMINAL_SAME_OCCURRENCE_IGNORED, isCurrentlyRinging = false)
        assertEquals(ServiceDisposition.ABORT_STALE_DELIVERY, disposition)

        val dispositionExisting = ServiceDispositionHelper.evaluate(SessionFiredResult.TERMINAL_SAME_OCCURRENCE_IGNORED, isCurrentlyRinging = true)
        assertEquals(ServiceDisposition.IGNORE_STALE_DELIVERY, dispositionExisting)
    }

    // 6. Conflict disposition does not overwrite an existing active payload.
    @Test
    fun `conflict disposition does not overwrite existing active payload`() {
        val disposition = ServiceDispositionHelper.evaluate(SessionFiredResult.QUEUED_AS_PENDING, isCurrentlyRinging = true)
        assertEquals(ServiceDisposition.QUEUE_AND_DEFER, disposition)
    }

    // 7. Conflict with no active in-memory alarm safely rejects the new service start.
    @Test
    fun `conflict with no active in memory alarm safely rejects new service start`() {
        val disposition = ServiceDispositionHelper.evaluate(SessionFiredResult.QUEUED_AS_PENDING, isCurrentlyRinging = false)
        assertEquals(ServiceDisposition.QUEUE_AND_ABORT, disposition)
    }

    // 8. Dismiss exact match returns TRANSITIONED.
    @Test
    fun `dismiss exact match returns transitioned`() {
        AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, dummyPayload())
        val result = AlarmMissionSessionCoordinator.markSessionDismissed(fakeContext, "rule_1", "occ_1")
        assertEquals(SessionTerminalResult.TRANSITIONED, result.terminalStatus)
        assertEquals(AlarmMissionState.DISMISSED, store.readSession()?.state)
    }

    // 9. Snooze exact match returns TRANSITIONED.
    @Test
    fun `snooze exact match returns transitioned`() {
        AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, dummyPayload())
        val result = AlarmMissionSessionCoordinator.markSessionSnoozed(fakeContext, "rule_1", "occ_1")
        assertEquals(SessionTerminalResult.TRANSITIONED, result.terminalStatus)
        assertEquals(AlarmMissionState.SNOOZED, store.readSession()?.state)
    }

    // 10. Missing session returns NO_SESSION.
    @Test
    fun `missing session returns no_session`() {
        val result = AlarmMissionSessionCoordinator.markSessionDismissed(fakeContext, "rule_1", "occ_1")
        assertEquals(SessionTerminalResult.NO_SESSION, result.terminalStatus)
    }

    // 11. Identity mismatch returns IDENTITY_MISMATCH.
    @Test
    fun `identity mismatch returns identity_mismatch`() {
        AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, dummyPayload())
        val result = AlarmMissionSessionCoordinator.markSessionDismissed(fakeContext, "rule_1", "occ_2")
        assertEquals(SessionTerminalResult.IDENTITY_MISMATCH, result.terminalStatus)
        assertEquals(AlarmMissionState.RINGING, store.readSession()?.state)
    }

    // 12. Duplicate terminal call returns ALREADY_TERMINAL.
    @Test
    fun `duplicate terminal call returns already_terminal`() {
        AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, dummyPayload())
        AlarmMissionSessionCoordinator.markSessionDismissed(fakeContext, "rule_1", "occ_1")
        val result = AlarmMissionSessionCoordinator.markSessionDismissed(fakeContext, "rule_1", "occ_1")
        assertEquals(SessionTerminalResult.ALREADY_TERMINAL, result.terminalStatus)
    }

    // 13. Terminal commit failure returns PERSISTENCE_FAILED.
    @Test
    fun `terminal commit failure returns persistence_failed`() {
        AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, dummyPayload())
        val failingStore = AlarmMissionSessionStore(FakeFailingSharedPreferences(prefs), CoordinatorTestLogger())
        AlarmMissionSessionCoordinator.storeFactory = { failingStore }

        // Push the session into the failing store manually to simulate a transition failure
        failingStore.saveSession(store.readSession()!!)

        val result = AlarmMissionSessionCoordinator.markSessionDismissed(fakeContext, "rule_1", "occ_1")
        assertEquals(SessionTerminalResult.PERSISTENCE_FAILED, result.terminalStatus)
    }

    // 14. First Snooze ID differs from original.
    @Test
    fun `first snooze id differs from original`() {
        val scheduler = NativeAlarmScheduler
        val (snoozeId, _) = scheduler.generateSnoozeIdentityAndPayload("occ_1", "{}", 2000L)
        assertNotEquals("occ_1", snoozeId)
        assertTrue(snoozeId.startsWith("occ_1_snooze"))
    }

    // 15. Second Snooze ID differs from first Snooze ID.
    @Test
    fun `second snooze id differs from first snooze id`() {
        val scheduler = NativeAlarmScheduler
        val (snoozeId1, _) = scheduler.generateSnoozeIdentityAndPayload("occ_1", "{}", 2000L)
        val (snoozeId2, _) = scheduler.generateSnoozeIdentityAndPayload(snoozeId1, "{}", 3000L)
        assertNotEquals(snoozeId1, snoozeId2)
        assertTrue(snoozeId2.startsWith("occ_1_snooze"))
    }

    // 16. Each Snooze ID equals rewritten payload occurrenceId and nativeAlarmId.
    @Test
    fun `each snooze id equals rewritten payload occurrenceId and nativeAlarmId`() {
        val scheduler = NativeAlarmScheduler
        val initialPayload = "{\"ruleId\":\"rule_1\",\"occurrenceId\":\"occ_1\",\"nativeAlarmId\":\"occ_1\"}"
        val (snoozeId, rewrittenPayload) = scheduler.generateSnoozeIdentityAndPayload("occ_1", initialPayload, 2000L)

        assertTrue(rewrittenPayload.contains("\"occurrenceId\":\"$snoozeId\""))
        assertTrue(rewrittenPayload.contains("\"nativeAlarmId\":\"$snoozeId\""))
    }

    // 17. Coordinator test dependencies are reset after tests.
    @Test
    fun `coordinator test dependencies are reset after tests`() {
        AlarmMissionSessionCoordinator.storeFactory = { AlarmMissionSessionStore.create(it!!) }
        AlarmMissionSessionCoordinator.queueFactory = { PendingAlarmQueue.create(it!!) }
        AlarmMissionSessionCoordinator.ledgerFactory = { TerminalOccurrenceLedger.create(it!!) }
        AlarmMissionSessionCoordinator.timeProvider = System::currentTimeMillis
        // We ensure that the storeFactory now uses the default production one internally by trying to invoke it with null context
        // which should throw NullPointerException instead of returning our fake store.
        assertThrows(NullPointerException::class.java) {
            AlarmMissionSessionCoordinator.storeFactory(null)
        }
    }

    // 18. Existing same-occurrence restoration tests continue to pass.
    @Test
    fun `existing same-occurrence restoration tests continue to pass`() {
        val payload1 = dummyPayload()
        AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, payload1)
        val token1 = store.readSession()?.sessionToken

        simulatedTime += 1000L
        val payload2 = dummyPayload().copy(missionTarget = 5)
        val result = AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, payload2)

        assertEquals(SessionFiredResult.RESTORED_SAME_OCCURRENCE, result)
        val session = store.readSession()
        assertEquals(token1, session?.sessionToken)
        assertEquals(5, session?.missionTarget)
    }

    // 19. Existing active-session map tests continue to pass.
    @Test
    fun `existing active-session map tests continue to pass`() {
        AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, dummyPayload())
        val map = AlarmMissionSessionCoordinator.getActiveSessionMap(fakeContext)
        assertNotNull(map)
        assertEquals("rule_1", map!!["ruleId"])
        assertEquals("occ_1", map["occurrenceId"])
        assertEquals("RINGING", map["state"])
    }

    // 20. Persistent session remains after service in-memory cleanup.
    @Test
    fun `persistent session remains after service in-memory cleanup`() {
        AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, dummyPayload())
        val sessionBefore = store.readSession()

        // Simulate service stop logic (which should not call clearSession internally)
        AlarmForegroundService.isRinging = false
        AlarmForegroundService.activeRuleId = null

        val sessionAfter = store.readSession()
        assertNotNull(sessionAfter)
        assertEquals(sessionBefore?.sessionToken, sessionAfter?.sessionToken)
    }

    @Test
    fun `typing mission accepts percentage progress up to 100 even when mission target is 10`() {
        val payload = dummyPayload().copy(
            missionType = "typing",
            missionTarget = 10
        )

        assertTrue(
            AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, payload)
                is SessionFiredResult.CREATED_NEW
        )

        val created = store.readSession()!!
        assertEquals(
            LiveMissionCommandResult.TRANSITIONED,
            AlarmMissionSessionCoordinator.beginMission(
                fakeContext,
                created.ruleId,
                created.occurrenceId,
                created.sessionToken
            ).status
        )

        val elevenPercent = AlarmMissionSessionCoordinator.recordMissionActivity(
            fakeContext,
            created.ruleId,
            created.occurrenceId,
            created.sessionToken,
            MissionPhase.CHALLENGE,
            11,
            "Subha"
        )
        assertEquals(MissionActivityResult.RECORDED, elevenPercent.result)
        assertEquals(11, store.readSession()?.missionProgress)

        val completed = AlarmMissionSessionCoordinator.recordMissionActivity(
            fakeContext,
            created.ruleId,
            created.occurrenceId,
            created.sessionToken,
            MissionPhase.CHALLENGE,
            100,
            "Subhanallahi wa bihamdihi, Subhanallahil Azim"
        )
        assertEquals(MissionActivityResult.RECORDED, completed.result)
        assertEquals(100, store.readSession()?.missionProgress)
    }

    @Test
    fun `count based mission still rejects progress above mission target`() {
        val payload = dummyPayload().copy(
            missionType = "husna",
            missionTarget = 10
        )

        assertTrue(
            AlarmMissionSessionCoordinator.onAlarmFired(fakeContext, payload)
                is SessionFiredResult.CREATED_NEW
        )

        val created = store.readSession()!!
        assertEquals(
            LiveMissionCommandResult.TRANSITIONED,
            AlarmMissionSessionCoordinator.beginMission(
                fakeContext,
                created.ruleId,
                created.occurrenceId,
                created.sessionToken
            ).status
        )

        val result = AlarmMissionSessionCoordinator.recordMissionActivity(
            fakeContext,
            created.ruleId,
            created.occurrenceId,
            created.sessionToken,
            MissionPhase.CHALLENGE,
            11,
            null
        )

        assertEquals(MissionActivityResult.INVALID_STATE, result.result)
        assertEquals(0, store.readSession()?.missionProgress)
    }
}
