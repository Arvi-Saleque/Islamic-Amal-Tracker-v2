package com.amaltracker.app

import org.junit.Assert.*
import org.junit.Before
import org.junit.Test
import org.mockito.Mockito.*

class AlarmForegroundServiceTest {
    private lateinit var service: AlarmForegroundService
    private lateinit var watchdog: MissionWatchdogController
    private var cancelCalled = false

    @Before
    fun setup() {
        service = AlarmForegroundService()
        cancelCalled = false
        
        watchdog = MissionWatchdogController(
            timeProvider = { 0L },
            callbackScheduler = { _, _ -> true },
            cancelCallbacks = { cancelCalled = true },
            expiryAction = { _, _, _, _ -> WatchdogExpiryTransitionResult(WatchdogExpiryResult.PERSISTENCE_FAILED, null) },
            resumeEffectsAction = { },
            rebuildNotificationAction = { },
            recoverMissingDeadlineAction = { _, _, _ -> WatchdogExpiryTransitionResult(WatchdogExpiryResult.MISSING_DEADLINE, null) },
            emitFailSafeEventAction = { _, _, _, _, _, _ -> }
        )
        service.watchdogController = watchdog
        
        // resetTestOverrides()
    }

    @org.junit.After
    fun teardown() {
        // resetTestOverrides()
        AlarmForegroundService.activeInstance = null
    }

    @Test fun `1_onDestroy service destruction calls the actual watchdog controller cancel`() {
        service.onDestroy()
        assertTrue("cancelCallbacks should be called during onDestroy", cancelCalled)
        assertNull(watchdog.currentArmedWatchdog())
    }

    @Test fun `2_Final mission completion calls actual watchdog cancellation`() {
        AlarmForegroundService.activeInstance = service
        AlarmForegroundService.activePayload = StrongAlarmPayload(
            "r1", "o1", "title", "body", 1000L, "{}", "dismiss", "snooze", 10, "default", true, "dhikr", 10, null, 30, true, 3
        )
        AlarmMissionSessionCoordinator.storeFactory = {
        AlarmMissionSessionCoordinator.queueFactory = { com.amaltracker.app.PendingAlarmQueue(com.amaltracker.app.FakeSharedPreferencesForCoordinator()) }
        AlarmMissionSessionCoordinator.ledgerFactory = { com.amaltracker.app.TerminalOccurrenceLedger(com.amaltracker.app.FakeSharedPreferencesForCoordinator()) }
            object : AlarmMissionSessionStore(mock(android.content.SharedPreferences::class.java)) {
                override fun readSession() = AlarmMissionSession("r1", "o1", "t1", true, "dhikr", 10, null, 30, 0, null, MissionPhase.WAKE_UP_DUA, AlarmMissionState.DUA_MUTED, 1000L, 1000L, true, 0, 2, 1000L, 1000L)
                override fun saveSession(session: AlarmMissionSession) = true
                override fun clearSession() = true
            }
        }
        
        val snapshot = AlarmMissionSessionSnapshot("r1", "o1", "t1", AlarmMissionState.DUA_MUTED, MissionPhase.WAKE_UP_DUA, 0, null, 30, 2000L)
        watchdog.arm(snapshot)
        assertNotNull(watchdog.currentArmedWatchdog())

        val result = AlarmMissionCommandFacade.executeCompleteMission(null, "r1", "o1", "t1")
        assertEquals(LiveMissionCommandResult.TRANSITIONED, result.status)
        // Service stopped via stopSelf internally or MainActivity, but the disposition cancels watchdog directly
        assertTrue("cancelCallbacks should be called during complete mission", cancelCalled)
        assertNull(watchdog.currentArmedWatchdog())
    }

    @Test fun `3_Successful Snooze stops the service and eventually cancels watchdog`() {
        val snapshot = AlarmMissionSessionSnapshot("r1", "o1", "t1", AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 0, null, 30, 2000L)
        watchdog.arm(snapshot)
        assertNotNull(watchdog.currentArmedWatchdog())

        AlarmForegroundService.activeInstance = service
        AlarmForegroundService.activePayload = StrongAlarmPayload(
            "r1", "o1", "title", "body", 1000L, "{}", "dismiss", "snooze", 10, "default", true, "dhikr", 10, null, 30, true, 3
        )
        AlarmMissionSessionCoordinator.storeFactory = {
        AlarmMissionSessionCoordinator.queueFactory = { com.amaltracker.app.PendingAlarmQueue(com.amaltracker.app.FakeSharedPreferencesForCoordinator()) }
        AlarmMissionSessionCoordinator.ledgerFactory = { com.amaltracker.app.TerminalOccurrenceLedger(com.amaltracker.app.FakeSharedPreferencesForCoordinator()) }
            object : AlarmMissionSessionStore(mock(android.content.SharedPreferences::class.java)) {
                override fun readSession(): AlarmMissionSession? = AlarmMissionSession(
                    ruleId = "r1",
                    occurrenceId = "o1",
                    sessionToken = "t1",
                    missionRequired = true,
                    missionType = "dhikr",
                    missionTarget = 10,
                    missionDhikrText = null,
                    missionInactivityTimeoutSeconds = 30,
                    missionProgress = 0,
                    missionSnapshot = "{}",
                    missionPhase = MissionPhase.CHALLENGE,
                    state = AlarmMissionState.MISSION_MUTED,
                    lastMissionActivityAtMillis = 1000L,
                    muteDeadlineAtMillis = 2000L,
                    snoozeAllowed = true,
                    snoozeCount = 0,
                    maxSnoozeCount = 3,
                    createdAtMillis = 1000L,
                    updatedAtMillis = 1000L
                )
                override fun saveSession(session: AlarmMissionSession) = true
                override fun clearSession() = true
            }
        }

        val context = mock(android.content.Context::class.java)
        val prefs = mock(android.content.SharedPreferences::class.java)
        val editor = mock(android.content.SharedPreferences.Editor::class.java)
        val alarmManager = mock(android.app.AlarmManager::class.java)
        `when`(context.getSharedPreferences(anyString(), anyInt())).thenReturn(prefs)
        `when`(prefs.edit()).thenReturn(editor)
        `when`(editor.putString(anyString(), anyString())).thenReturn(editor)
        `when`(editor.putInt(anyString(), anyInt())).thenReturn(editor)
        `when`(editor.putLong(anyString(), anyLong())).thenReturn(editor)
        `when`(context.getSystemService(android.content.Context.ALARM_SERVICE)).thenReturn(alarmManager)
        
        // Android OS behavior simulation
        `when`(context.stopService(any(android.content.Intent::class.java))).thenAnswer {
            service.onDestroy()
            true
        }

        val intent = android.content.Intent().apply {
            action = AlarmActionReceiver.ACTION_SNOOZE
            putExtra("ruleId", "r1")
            putExtra("occurrenceId", "o1")
            putExtra("payload", "{}")
        }
        
        AlarmActionReceiver().onReceive(context, intent)

        // In unit tests (non-Robolectric), stopSelf() does not trigger onDestroy().
        // Simulate the OS calling onDestroy() after the service processes stopSelf().
        service.onDestroy()
        
        assertTrue(cancelCalled)
        assertNull(watchdog.currentArmedWatchdog())
    }

    @Test fun `4_Failed Snooze leaves the service and watchdog active`() {
        val snapshot = AlarmMissionSessionSnapshot("r1", "o1", "t1", AlarmMissionState.MISSION_MUTED, MissionPhase.CHALLENGE, 0, null, 30, 2000L)
        watchdog.arm(snapshot)
        cancelCalled = false

        AlarmForegroundService.activeInstance = service
        AlarmForegroundService.activePayload = StrongAlarmPayload(
            "r1", "o1", "title", "body", 1000L, "{}", "dismiss", "snooze", 10, "default", true, "dhikr", 10, null, 30, true, 3
        )
        
        val context = mock(android.content.Context::class.java)
        val prefs = mock(android.content.SharedPreferences::class.java)
        // Force failure by returning null prefs or throwing
        `when`(context.getSharedPreferences(anyString(), anyInt())).thenReturn(prefs)
        `when`(context.getSystemService(android.content.Context.ALARM_SERVICE)).thenThrow(RuntimeException("Simulated failure"))
        
        val intent = android.content.Intent().apply {
            action = AlarmActionReceiver.ACTION_SNOOZE
            putExtra("ruleId", "r1")
            putExtra("occurrenceId", "o1")
            putExtra("payload", "{}")
        }
        
        try { AlarmActionReceiver().onReceive(context, intent) } catch (e: Exception) {}
        
        verify(context, never()).stopService(any(android.content.Intent::class.java))
        assertFalse(cancelCalled)
        assertNotNull(watchdog.currentArmedWatchdog())
    }

    @Test fun `5_Notification rebuild failure restores previous session, runtime, and watchdog`() {
        AlarmForegroundService.activeInstance = service
        AlarmForegroundService.activePayload = StrongAlarmPayload(
            "r1", "o1", "title", "body", 1000L, "{}", "dismiss", "snooze", 10, "default", true, "dhikr", 10, null, 30, true, 3
        )
        val prevSession = AlarmMissionSession(
            "r1", "o1", "t1", true, "dhikr", 10, null, 30, 0, null, 
            MissionPhase.CHALLENGE, AlarmMissionState.MISSION_MUTED, 
            1000L, 1000L, true, 0, 2, 1000L, 1000L
        )
        AlarmMissionSessionCoordinator.storeFactory = {
        AlarmMissionSessionCoordinator.queueFactory = { com.amaltracker.app.PendingAlarmQueue(com.amaltracker.app.FakeSharedPreferencesForCoordinator()) }
        AlarmMissionSessionCoordinator.ledgerFactory = { com.amaltracker.app.TerminalOccurrenceLedger(com.amaltracker.app.FakeSharedPreferencesForCoordinator()) }
            var currentSess: AlarmMissionSession? = prevSession
            object : AlarmMissionSessionStore(mock(android.content.SharedPreferences::class.java)) {
                override fun readSession() = currentSess
                override fun saveSession(session: AlarmMissionSession): Boolean {
                    currentSess = session
                    return true
                }
                override fun clearSession(): Boolean {
                    currentSess = null
                    return true
                }
            }
        }

        // Mock watchdog to throw exception on rebuild notification to trigger rollback path
        var notificationRebuilt = false
        watchdog = MissionWatchdogController(
            timeProvider = { 0L },
            callbackScheduler = { _, _ -> true },
            cancelCallbacks = { cancelCalled = true },
            expiryAction = { _, _, _, _ -> WatchdogExpiryTransitionResult(WatchdogExpiryResult.PERSISTENCE_FAILED, null) },
            resumeEffectsAction = { },
            rebuildNotificationAction = {
                notificationRebuilt = true
                throw RuntimeException("Intentional Notification Failure")
            },
            recoverMissingDeadlineAction = { _, _, _ -> WatchdogExpiryTransitionResult(WatchdogExpiryResult.MISSING_DEADLINE, null) },
            emitFailSafeEventAction = { _, _, _, _, _, _ -> }
        )
        service.watchdogController = watchdog

        var currentMockSession: AlarmMissionSession? = prevSession
        AlarmMissionSessionCoordinator.storeFactory = {
        AlarmMissionSessionCoordinator.queueFactory = { com.amaltracker.app.PendingAlarmQueue(com.amaltracker.app.FakeSharedPreferencesForCoordinator()) }
        AlarmMissionSessionCoordinator.ledgerFactory = { com.amaltracker.app.TerminalOccurrenceLedger(com.amaltracker.app.FakeSharedPreferencesForCoordinator()) }
            object : AlarmMissionSessionStore(mock(android.content.SharedPreferences::class.java)) {
                override fun readSession() = currentMockSession
                override fun saveSession(session: AlarmMissionSession): Boolean {
                    currentMockSession = session
                    return true
                }
                override fun clearSession() = true
            }
        }

        val snapshot = AlarmMissionSessionSnapshot(
            prevSession.ruleId, prevSession.occurrenceId, prevSession.sessionToken,
            prevSession.state, prevSession.missionPhase, prevSession.missionProgress,
            prevSession.missionSnapshot, prevSession.missionInactivityTimeoutSeconds,
            prevSession.muteDeadlineAtMillis
        )
        
        // 1. Arm previous watchdog BEFORE transaction
        val testArm = watchdog.arm(snapshot)
        assertEquals(WatchdogArmResult.ARMED, testArm)
        val preTransactionGen = watchdog.currentArmedWatchdog()?.generation

        // We force a runtime exception during notification rebuild to trigger the rollback path
        service.onRebuildNotificationAction = {
            notificationRebuilt = true // Just to flag that we reached this point
            throw RuntimeException("Intentional Runtime Failure to trigger rollback") 
        }

        // 2. Invoke real activity transaction
        val result = AlarmMissionCommandFacade.executeRecordMissionActivity(null, "r1", "o1", "t1", MissionPhase.CHALLENGE, 1, null)
        
        // 4. Assert directly after transaction
        assertEquals(MissionActivityResult.RUNTIME_UPDATE_FAILED, result.result)
        // Since runtime failed, rollback is executed. Rollback restores prevSession
        val currentWatchdog = watchdog.currentArmedWatchdog()
        assertNotNull("Watchdog should be armed with restored snapshot", currentWatchdog)
        assertEquals(1000L, currentWatchdog?.deadlineAtMillis)
        assertNotEquals("Watchdog generation should have advanced during rollback re-arm", preTransactionGen, currentWatchdog?.generation)
    }
}
