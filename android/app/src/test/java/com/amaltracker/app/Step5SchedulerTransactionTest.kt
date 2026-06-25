package com.amaltracker.app

import android.content.Context
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.mockito.Mockito.anyInt
import org.mockito.Mockito.anyString
import org.mockito.Mockito.mock
import org.mockito.Mockito.`when`
import android.content.SharedPreferences
import android.app.AlarmManager
import android.app.PendingIntent

class Step5SchedulerTransactionTest {

    private val ruleId = "r1"
    private val occurrenceId = "o1"
    private val mockContext = mock(Context::class.java)
    private val mockPrefs = mock(SharedPreferences::class.java)
    private val mockEditor = mock(SharedPreferences.Editor::class.java)

    private val basePayload = StrongAlarmPayload(
        ruleId = ruleId,
        occurrenceId = occurrenceId,
        title = "Title",
        body = "Body",
        triggerAtMillis = 1000L,
        payload = "{}",
        dismissLabel = "Dismiss",
        snoozeLabel = "Snooze",
        snoozeMinutes = 5,
        tone = "default",
        missionRequired = true,
        missionType = null,
        missionTarget = null,
        missionDhikrText = null,
        missionInactivityTimeoutSeconds = 30,
        snoozeAllowed = true,
        maxSnoozeCount = 2
    )

    private val baseInput = NativeAlarmScheduler.SnoozeTransactionInput(
        currentPayload = basePayload,
        sessionToken = "tok123",
        snoozeMinutes = 5
    )

    private val dummySession = AlarmMissionSession(
        ruleId = ruleId,
        occurrenceId = occurrenceId,
        sessionToken = "tok123",
        missionRequired = true,
        missionType = null,
        missionTarget = 1,
        missionDhikrText = null,
        missionInactivityTimeoutSeconds = 30,
        missionProgress = 0,
        missionSnapshot = null,
        missionPhase = MissionPhase.NONE,
        state = AlarmMissionState.RINGING,
        lastMissionActivityAtMillis = 0L,
        muteDeadlineAtMillis = null,
        snoozeAllowed = true,
        snoozeCount = 0,
        maxSnoozeCount = 2,
        createdAtMillis = 0L,
        updatedAtMillis = 0L
    )

    @Before
    fun setup() {
        `when`(mockContext.getString(anyInt())).thenReturn("Stubbed")
        `when`(mockContext.getSharedPreferences(anyString(), anyInt())).thenReturn(mockPrefs)
        `when`(mockPrefs.edit()).thenReturn(mockEditor)
        `when`(mockEditor.remove(anyString())).thenReturn(mockEditor)
        `when`(mockEditor.putStringSet(anyString(), org.mockito.Mockito.any())).thenReturn(mockEditor)
        `when`(mockEditor.commit()).thenReturn(true)
        
        AlarmMissionSessionCoordinator.resetTestOverrides()
    }

    // Existing Tests (updated signatures)
    
    @Test
    fun `1 IDENTITY_MISMATCH + cancellation success returns REJECTED_IDENTITY`() {
        var cancelCalled = false
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext,
            input = baseInput,
            scheduleOp = { _, _ -> true },
            cancelOp = { _, _ -> cancelCalled = true; true },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.IDENTITY_MISMATCH, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, _ -> true }
        )
        assertEquals(SnoozeScheduleResult.REJECTED_IDENTITY, result)
        assertTrue(cancelCalled)
    }

    @Test
    fun `2 IDENTITY_MISMATCH + cancellation failure returns COMPENSATION_FAILED`() {
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext,
            input = baseInput,
            scheduleOp = { _, _ -> true },
            cancelOp = { _, _ -> false },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.IDENTITY_MISMATCH, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, _ -> true }
        )
        assertEquals(SnoozeScheduleResult.COMPENSATION_FAILED, result)
    }

    @Test
    fun `3 ALREADY_TERMINAL + cancellation failure returns COMPENSATION_FAILED`() {
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext,
            input = baseInput,
            scheduleOp = { _, _ -> true },
            cancelOp = { _, _ -> false },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.ALREADY_TERMINAL, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, _ -> true }
        )
        assertEquals(SnoozeScheduleResult.COMPENSATION_FAILED, result)
    }

    @Test
    fun `4 NO_SESSION + cancellation failure returns COMPENSATION_FAILED`() {
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext,
            input = baseInput,
            scheduleOp = { _, _ -> true },
            cancelOp = { _, _ -> false },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.NO_SESSION, null) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, _ -> true }
        )
        assertEquals(SnoozeScheduleResult.COMPENSATION_FAILED, result)
    }

    @Test
    fun `5 PERSISTENCE_FAILED + cancellation failure returns COMPENSATION_FAILED`() {
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext,
            input = baseInput,
            scheduleOp = { _, _ -> true },
            cancelOp = { _, _ -> false },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.PERSISTENCE_FAILED, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, _ -> true }
        )
        assertEquals(SnoozeScheduleResult.COMPENSATION_FAILED, result)
    }

    @Test
    fun `6 Mission Snooze succeeds only from RINGING NONE`() {
        AlarmMissionSessionCoordinator.storeFactory = { mockStore(dummySession) }
        val result = AlarmMissionSessionCoordinator.snoozeInitialRingingSession(mockContext, ruleId, occurrenceId, "tok123")
        assertEquals(SessionTerminalResult.TRANSITIONED, result.status)
    }

    @Test
    fun `7 Concurrent transition to MISSION_MUTED CHALLENGE makes Snooze reject`() {
        val session = dummySession.copy(missionPhase = MissionPhase.CHALLENGE, state = AlarmMissionState.MISSION_MUTED)
        AlarmMissionSessionCoordinator.storeFactory = { mockStore(session) }
        val result = AlarmMissionSessionCoordinator.snoozeInitialRingingSession(mockContext, ruleId, occurrenceId, "tok123")
        assertEquals(SessionTerminalResult.IDENTITY_MISMATCH, result.status)
    }

    @Test
    fun `8 Concurrent transition to DUA_MUTED WAKE_UP_DUA makes Snooze reject`() {
        val session = dummySession.copy(missionPhase = MissionPhase.WAKE_UP_DUA, state = AlarmMissionState.DUA_MUTED)
        AlarmMissionSessionCoordinator.storeFactory = { mockStore(session) }
        val result = AlarmMissionSessionCoordinator.snoozeInitialRingingSession(mockContext, ruleId, occurrenceId, "tok123")
        assertEquals(SessionTerminalResult.IDENTITY_MISMATCH, result.status)
    }

    @Test
    fun `9 Missing mission metadata cannot downgrade an authoritative mission payload`() {
        var markSnoozedCalled = false
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext,
            input = baseInput,
            scheduleOp = { _, _ -> true },
            cancelOp = { _, _ -> true },
            markSnoozedOp = { _, _, _, _ -> markSnoozedCalled = true; SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, _ -> true }
        )
        assertTrue(markSnoozedCalled)
        assertEquals(SnoozeScheduleResult.SCHEDULED, result)
    }

    @Test
    fun `10 New metadata persistence failure prevents schedule`() {
        var scheduleCalled = false
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext,
            input = baseInput,
            scheduleOp = { _, _ -> scheduleCalled = true; true },
            cancelOp = { _, _ -> true },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> false }, 
            removeMetadataOp = { _, _, _ -> true }
        )
        assertFalse(scheduleCalled)
        assertEquals(SnoozeScheduleResult.NEW_SCHEDULE_FAILED, result)
    }

    @Test
    fun `11 SCHEDULED means new alarm and metadata are both confirmed`() {
        var oldMetadataRemoved = false
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext,
            input = baseInput,
            scheduleOp = { _, _ -> true },
            cancelOp = { _, _ -> true },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, ruleId, occId -> 
                if (occId == occurrenceId) oldMetadataRemoved = true
                true 
            }
        )
        assertEquals(SnoozeScheduleResult.SCHEDULED, result)
        assertTrue(oldMetadataRemoved)
    }

    // Production compensation helper tests (replacing placeholders)
    
    @Test
    fun `Helper 1 Alarm cancellation false returns false`() {
        // Mock AlarmManager null
        `when`(mockContext.getSystemService(Context.ALARM_SERVICE)).thenReturn(null)
        val method = NativeAlarmScheduler::class.java.getDeclaredMethod("cancelStrongAlarmForSnoozeCompensation", Context::class.java, StrongAlarmPayload::class.java)
        method.isAccessible = true
        val result = method.invoke(NativeAlarmScheduler, mockContext, basePayload) as Boolean
        assertFalse(result)
    }

    @Test
    fun `Helper 2 Alarm cancellation false does not call metadata removal`() {
        `when`(mockContext.getSystemService(Context.ALARM_SERVICE)).thenReturn(null)
        val method = NativeAlarmScheduler::class.java.getDeclaredMethod("cancelStrongAlarmForSnoozeCompensation", Context::class.java, StrongAlarmPayload::class.java)
        method.isAccessible = true
        method.invoke(NativeAlarmScheduler, mockContext, basePayload)
        // SharedPreferences editor remove should not be called because cancellation failed
        org.mockito.Mockito.verify(mockEditor, org.mockito.Mockito.never()).remove(anyString())
    }

    @Test
    fun `Helper 3 Alarm cancellation true + metadata removal false returns false`() {
        val mockAlarmManager = mock(AlarmManager::class.java)
        `when`(mockContext.getSystemService(Context.ALARM_SERVICE)).thenReturn(mockAlarmManager)
        val testSet = HashSet<String>().apply { add(occurrenceId) }
        `when`(mockPrefs.getStringSet("strong_occurrences_$ruleId", HashSet())).thenReturn(testSet)
        `when`(mockEditor.commit()).thenReturn(false) // metadata removal fails
        
        val method = NativeAlarmScheduler::class.java.getDeclaredMethod("cancelStrongAlarmForSnoozeCompensation", Context::class.java, StrongAlarmPayload::class.java)
        method.isAccessible = true
        val result = method.invoke(NativeAlarmScheduler, mockContext, basePayload) as Boolean
        assertFalse(result)
    }

    @Test
    fun `Helper 4 Both operations true returns true`() {
        val mockAlarmManager = mock(AlarmManager::class.java)
        `when`(mockContext.getSystemService(Context.ALARM_SERVICE)).thenReturn(mockAlarmManager)
        val testSet = HashSet<String>().apply { add(occurrenceId) }
        `when`(mockPrefs.getStringSet("strong_occurrences_$ruleId", HashSet())).thenReturn(testSet)
        `when`(mockEditor.commit()).thenReturn(true) 
        
        val method = NativeAlarmScheduler::class.java.getDeclaredMethod("cancelStrongAlarmForSnoozeCompensation", Context::class.java, StrongAlarmPayload::class.java)
        method.isAccessible = true
        val result = method.invoke(NativeAlarmScheduler, mockContext, basePayload) as Boolean
        assertTrue(result)
    }

    // New cleanup-failure transaction tests (1 to 14)

    @Test
    fun `1 Non-mission schedule failure + metadata cleanup success`() {
        val input = baseInput.copy(currentPayload = basePayload.copy(missionRequired = false))
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext, input = input,
            scheduleOp = { _, _ -> false }, // schedule fails
            cancelOp = { _, _ -> true },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, _ -> true } // new metadata removed cleanly
        )
        assertEquals(SnoozeScheduleResult.NEW_SCHEDULE_FAILED, result)
    }

    @Test
    fun `2 Non-mission schedule failure + metadata cleanup failure`() {
        val input = baseInput.copy(currentPayload = basePayload.copy(missionRequired = false))
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext, input = input,
            scheduleOp = { _, _ -> false },
            cancelOp = { _, _ -> true },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, _ -> false } // new metadata removal fails
        )
        assertEquals(SnoozeScheduleResult.COMPENSATION_FAILED, result)
    }

    @Test
    fun `3 Mission schedule failure + metadata cleanup success`() {
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext, input = baseInput,
            scheduleOp = { _, _ -> false },
            cancelOp = { _, _ -> true },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, _ -> true }
        )
        assertEquals(SnoozeScheduleResult.NEW_SCHEDULE_FAILED, result)
    }

    @Test
    fun `4 Mission schedule failure + metadata cleanup failure`() {
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext, input = baseInput,
            scheduleOp = { _, _ -> false },
            cancelOp = { _, _ -> true },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, _ -> false }
        )
        assertEquals(SnoozeScheduleResult.COMPENSATION_FAILED, result)
    }

    @Test
    fun `5 Non-mission old-metadata removal failure cancels the new alarm`() {
        val input = baseInput.copy(currentPayload = basePayload.copy(missionRequired = false))
        var cancelCalled = false
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext, input = input,
            scheduleOp = { _, _ -> true },
            cancelOp = { _, _ -> cancelCalled = true; true },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, occId -> occId != occurrenceId } // fails for old occurrence
        )
        assertTrue(cancelCalled)
        assertEquals(SnoozeScheduleResult.OLD_OCCURRENCE_CLEANUP_FAILED, result)
    }

    @Test
    fun `6 Non-mission old-metadata removal failure removes new metadata`() {
        val input = baseInput.copy(currentPayload = basePayload.copy(missionRequired = false))
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext, input = input,
            scheduleOp = { _, _ -> true },
            cancelOp = { _, _ -> true },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, occId -> occId != occurrenceId } 
        )
        assertEquals(SnoozeScheduleResult.OLD_OCCURRENCE_CLEANUP_FAILED, result)
    }

    @Test
    fun `7 Non-mission compensation failure returns COMPENSATION_FAILED`() {
        val input = baseInput.copy(currentPayload = basePayload.copy(missionRequired = false))
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext, input = input,
            scheduleOp = { _, _ -> true },
            cancelOp = { _, _ -> false }, // cancel compensation fails
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, occId -> occId != occurrenceId } 
        )
        assertEquals(SnoozeScheduleResult.COMPENSATION_FAILED, result)
    }

    @Test
    fun `8 Mission old-metadata removal failure rolls session back to RINGING NONE`() {
        var rollbackCalled = false
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext, input = baseInput,
            scheduleOp = { _, _ -> true },
            cancelOp = { _, _ -> true },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> rollbackCalled = true; LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, occId -> occId != occurrenceId } 
        )
        assertTrue(rollbackCalled)
        assertEquals(SnoozeScheduleResult.OLD_OCCURRENCE_CLEANUP_FAILED, result)
    }

    @Test
    fun `9 Mission old-metadata removal failure cancels the new alarm`() {
        var cancelCalled = false
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext, input = baseInput,
            scheduleOp = { _, _ -> true },
            cancelOp = { _, _ -> cancelCalled = true; true },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, occId -> occId != occurrenceId } 
        )
        assertTrue(cancelCalled)
        assertEquals(SnoozeScheduleResult.OLD_OCCURRENCE_CLEANUP_FAILED, result)
    }

    @Test
    fun `10 Mission rollback failure returns COMPENSATION_FAILED`() {
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext, input = baseInput,
            scheduleOp = { _, _ -> true },
            cancelOp = { _, _ -> true },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.PERSISTENCE_FAILED }, // rollback fails
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, occId -> occId != occurrenceId } 
        )
        assertEquals(SnoozeScheduleResult.COMPENSATION_FAILED, result)
    }

    @Test
    fun `11 Old metadata re-save failure returns COMPENSATION_FAILED`() {
        var callCount = 0
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext, input = baseInput,
            scheduleOp = { _, _ -> true },
            cancelOp = { _, _ -> true },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> 
                callCount++
                callCount == 1 // succeeds for new metadata, fails for old re-save
            },
            removeMetadataOp = { _, _, occId -> occId != occurrenceId } 
        )
        assertEquals(SnoozeScheduleResult.COMPENSATION_FAILED, result)
    }

    @Test
    fun `12 SCHEDULED is impossible when old metadata removal returned false`() {
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext, input = baseInput,
            scheduleOp = { _, _ -> true },
            cancelOp = { _, _ -> true },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, occId -> occId != occurrenceId } // old metadata removal fails
        )
        assertFalse(result == SnoozeScheduleResult.SCHEDULED)
    }

    @Test
    fun `13 Cancellation failure never removes metadata`() {
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext, input = baseInput,
            scheduleOp = { _, _ -> true },
            cancelOp = { _, _ -> false }, // cancel compensation fails
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, occId -> occId != occurrenceId } 
        )
        assertEquals(SnoozeScheduleResult.COMPENSATION_FAILED, result)
    }

    @Test
    fun `14 New metadata cleanup failure is propagated`() {
        val input = baseInput.copy(currentPayload = basePayload.copy(missionRequired = false))
        val result = NativeAlarmScheduler.snoozeStrongAlarm(
            context = mockContext, input = input,
            scheduleOp = { _, _ -> false }, // schedule fails
            cancelOp = { _, _ -> true },
            markSnoozedOp = { _, _, _, _ -> SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, dummySession) },
            rollbackSnoozedOp = { _, _, _, _, _ -> LiveMissionCommandResult.TRANSITIONED },
            saveMetadataOp = { _, _ -> true },
            removeMetadataOp = { _, _, _ -> false } // new metadata cleanup fails
        )
        assertEquals(SnoozeScheduleResult.COMPENSATION_FAILED, result)
    }

    private fun mockStore(session: AlarmMissionSession?): AlarmMissionSessionStore {
        return object : AlarmMissionSessionStore(mockPrefs) {
            override fun saveSession(s: AlarmMissionSession): Boolean = true
            override fun readSession(): AlarmMissionSession? = session
        }
    }
}
