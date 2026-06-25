package com.amaltracker.app

import org.junit.Assert.*
import org.junit.Before
import org.junit.Test

class MissionWatchdogControllerTest {
    private var currentTime = 10000L
    private var capturedDelay: Long? = null
    private var postedRunnable: java.lang.Runnable? = null
    private var schedulerResult = true
    private var cancelCalled = false
    private var expiryCalledCount = 0
    private var expiryResult = WatchdogExpiryResult.EXPIRED_TO_MISSION_RINGING
    private var expirySession: AlarmMissionSessionSnapshot? = null
    private var resumeEffectsCalled = false
    private var rebuildNotificationCalledCount = 0
    private var rebuildShouldThrow = false
    private var recoverMissingResult = WatchdogExpiryResult.MISSING_DEADLINE
    private var recoverMissingSession: AlarmMissionSessionSnapshot? = null
    private var emittedFailSafeState: String? = null
    private var emittedFailSafePhase: MissionPhase? = null
    private var emittedFailSafeProgress: Int? = null
    private var emittedFailSafePersistence: Boolean? = null
    
    private lateinit var controller: MissionWatchdogController

    @Before
    fun setup() {
        currentTime = 10000L
        capturedDelay = null
        postedRunnable = null
        schedulerResult = true
        cancelCalled = false
        expiryCalledCount = 0
        resumeEffectsCalled = false
        rebuildNotificationCalledCount = 0
        rebuildShouldThrow = false
        emittedFailSafeState = null
        emittedFailSafePhase = null
        emittedFailSafeProgress = null
        emittedFailSafePersistence = null
        expirySession = mockSnapshot(currentTime)
        recoverMissingSession = mockSnapshot(null)
        
        controller = MissionWatchdogController(
            timeProvider = { currentTime },
            callbackScheduler = { r, delay -> 
                postedRunnable = r
                capturedDelay = delay
                schedulerResult 
            },
            cancelCallbacks = { cancelCalled = true },
            expiryAction = { _, _, _, _ -> 
                expiryCalledCount++
                WatchdogExpiryTransitionResult(expiryResult, expirySession)
            },
            resumeEffectsAction = { resumeEffectsCalled = true },
            rebuildNotificationAction = {
                rebuildNotificationCalledCount++
                if (rebuildShouldThrow) throw RuntimeException("Notification rebuild failed")
            },
            recoverMissingDeadlineAction = { _, _, _ -> 
                WatchdogExpiryTransitionResult(recoverMissingResult, recoverMissingSession)
            },
            emitFailSafeEventAction = { _, _, state, phase, progress, isPersistenceFail -> 
                emittedFailSafeState = state
                emittedFailSafePhase = phase
                emittedFailSafeProgress = progress
                emittedFailSafePersistence = isPersistenceFail
            }
        )
    }

    private fun mockSnapshot(deadline: Long?): AlarmMissionSessionSnapshot {
        return AlarmMissionSessionSnapshot(
            ruleId = "r1", occurrenceId = "o1", sessionToken = "t1",
            state = AlarmMissionState.MISSION_MUTED, missionPhase = MissionPhase.CHALLENGE,
            missionProgress = 0, missionSnapshot = null, timeoutSeconds = 30,
            muteDeadlineAtMillis = deadline
        )
    }

    @Test
    fun `1_Generation-invalid callback invokes no action`() {
        controller.arm(mockSnapshot(currentTime + 5000L))
        val runnable = postedRunnable!!
        controller.cancel() // increments generation
        
        currentTime += 5000L
        runnable.run() // Should be ignored
        
        assertEquals(0, expiryCalledCount)
        assertFalse(resumeEffectsCalled)
    }

    @Test
    fun `2_Rearming leaves exactly one active callback`() {
        controller.arm(mockSnapshot(currentTime + 5000L))
        assertTrue(cancelCalled) // first arm cancels any existing
        
        cancelCalled = false
        controller.arm(mockSnapshot(currentTime + 10000L))
        assertTrue(cancelCalled) // second arm cancels the first
        
        assertEquals(currentTime + 10000L, controller.currentArmedWatchdog()?.deadlineAtMillis)
    }

    @Test
    fun `3_Future deadline uses exact millisecond delay`() {
        controller.arm(mockSnapshot(currentTime + 4500L))
        assertEquals(4500L, capturedDelay)
        assertEquals(WatchdogArmResult.ARMED, controller.arm(mockSnapshot(currentTime + 4500L)))
    }

    @Test
    fun `4_Expired deadline executes immediate expiry`() {
        controller.arm(mockSnapshot(currentTime - 1000L))
        assertEquals(0L, capturedDelay) // Max of 0L, delay
    }

    @Test
    fun `5_postDelayed == false returns failure`() {
        schedulerResult = false
        val result = controller.arm(mockSnapshot(currentTime + 5000L))
        assertEquals(WatchdogArmResult.HANDLER_REJECTED, result)
        assertTrue(resumeEffectsCalled)
        assertEquals(1, rebuildNotificationCalledCount)
        assertEquals(true, emittedFailSafePersistence) // Persistence fail fallback
    }

    @Test
    fun `6_INVALID_SESSION arm result cannot return success`() {
        recoverMissingResult = WatchdogExpiryResult.INVALID_SESSION_FAIL_SAFE
        val result = controller.arm(mockSnapshot(null))
        assertEquals(WatchdogArmResult.INVALID_SESSION_FAIL_SAFE, result)
        assertTrue(resumeEffectsCalled)
        assertEquals(1, rebuildNotificationCalledCount)
    }

    @Test
    fun `7_EXPIRED_AND_RESUMED cannot return muted success`() {
        recoverMissingResult = WatchdogExpiryResult.EXPIRED_TO_MISSION_RINGING
        val result = controller.arm(mockSnapshot(null))
        assertEquals(WatchdogArmResult.EXPIRED_AND_RESUMED, result)
        assertTrue(resumeEffectsCalled)
        assertEquals(1, rebuildNotificationCalledCount)
    }

    @Test
    fun `8_Invalid muted state or phase fails safe`() {
        val snapshot = mockSnapshot(currentTime + 5000L).copy(missionPhase = MissionPhase.NONE)
        val result = controller.arm(snapshot)
        assertEquals(WatchdogArmResult.INVALID_SESSION_FAIL_SAFE, result)
        assertTrue(resumeEffectsCalled)
        assertEquals(1, rebuildNotificationCalledCount)
        assertEquals(false, emittedFailSafePersistence)
    }

    @Test
    fun `9_Successful expiry clears current armed state`() {
        controller.arm(mockSnapshot(currentTime - 1000L))
        controller.executeCapturedCallback()
        assertNull(controller.currentArmedWatchdog())
    }

    @Test
    fun `10_Stale callback does not clear the newer arm`() {
        controller.arm(mockSnapshot(currentTime + 5000L))
        val staleRunnable = postedRunnable!!
        
        controller.arm(mockSnapshot(currentTime + 10000L))
        val currentArmed = controller.currentArmedWatchdog()
        
        staleRunnable.run()
        assertEquals(currentArmed, controller.currentArmedWatchdog())
    }

    // --- 9 Controller Regression Tests ---

    @Test
    fun `11_Early callback re-arms the exact remaining milliseconds`() {
        controller.arm(mockSnapshot(currentTime + 5000L))
        
        // Advance time but not past deadline
        currentTime += 2000L
        postedRunnable!!.run()
        
        // It should have re-armed with 3000L remaining
        assertEquals(3000L, capturedDelay)
        assertEquals(0, expiryCalledCount)
    }

    @Test
    fun `12_Early re-arm failure activates fail-safe effects`() {
        controller.arm(mockSnapshot(currentTime + 5000L))
        
        currentTime += 2000L
        schedulerResult = false // fail the re-arm
        postedRunnable!!.run()
        
        assertTrue(resumeEffectsCalled)
        assertEquals(1, rebuildNotificationCalledCount)
        assertEquals(true, emittedFailSafePersistence)
        assertNull(controller.currentArmedWatchdog())
    }

    @Test
    fun `13_MISSING_DEADLINE never emits DUA_RINGING by default`() {
        recoverMissingResult = WatchdogExpiryResult.MISSING_DEADLINE
        recoverMissingSession = mockSnapshot(null).copy(state = AlarmMissionState.MISSION_MUTED)
        controller.arm(mockSnapshot(null))
        
        assertEquals("MISSION_MUTED", emittedFailSafeState)
        assertEquals(false, emittedFailSafePersistence)
    }

    @Test
    fun `14_Invalid-session missing deadline resumes effects`() {
        recoverMissingResult = WatchdogExpiryResult.INVALID_SESSION_FAIL_SAFE
        controller.arm(mockSnapshot(null))
        
        assertTrue(resumeEffectsCalled)
        assertEquals(1, rebuildNotificationCalledCount)
        assertNull(controller.currentArmedWatchdog())
    }

    @Test
    fun `15_Stale deadline does not clear a newer arm`() {
        controller.arm(mockSnapshot(currentTime + 5000L))
        val firstRunnable = postedRunnable!!
        
        // Second arm
        controller.arm(mockSnapshot(currentTime + 10000L))
        val currentArmed = controller.currentArmedWatchdog()
        
        firstRunnable.run() // Old generation, ignored
        assertEquals(currentArmed, controller.currentArmedWatchdog())
    }

    @Test
    fun `16_Coordinator EARLY_CALLBACK_IGNORED does not lose watchdog protection`() {
        controller.arm(mockSnapshot(currentTime)) // expires exactly
        
        expiryResult = WatchdogExpiryResult.EARLY_CALLBACK_IGNORED
        expirySession = mockSnapshot(currentTime + 5000L) // newer valid muted deadline
        
        postedRunnable!!.run()
        
        // Should have re-armed it
        assertNotNull(controller.currentArmedWatchdog())
        assertEquals(currentTime + 5000L, controller.currentArmedWatchdog()?.deadlineAtMillis)
    }

    @Test
    fun `17_Successful mission expiry emits exact phase and progress`() {
        controller.arm(mockSnapshot(currentTime))
        expiryResult = WatchdogExpiryResult.EXPIRED_TO_MISSION_RINGING
        expirySession = mockSnapshot(currentTime).copy(missionPhase = MissionPhase.CHALLENGE, missionProgress = 42)
        
        postedRunnable!!.run()
        
        assertEquals("MISSION_RINGING", emittedFailSafeState)
        assertEquals(MissionPhase.CHALLENGE, emittedFailSafePhase)
        assertEquals(42, emittedFailSafeProgress)
        assertNull(controller.currentArmedWatchdog())
    }

    @Test
    fun `18_Successful Dua expiry emits exact phase and progress`() {
        controller.arm(mockSnapshot(currentTime).copy(state = AlarmMissionState.DUA_MUTED, missionPhase = MissionPhase.WAKE_UP_DUA))
        expiryResult = WatchdogExpiryResult.EXPIRED_TO_DUA_RINGING
        expirySession = mockSnapshot(currentTime).copy(state = AlarmMissionState.DUA_RINGING, missionPhase = MissionPhase.WAKE_UP_DUA, missionProgress = 100)
        
        postedRunnable!!.run()
        
        assertEquals("DUA_RINGING", emittedFailSafeState)
        assertEquals(MissionPhase.WAKE_UP_DUA, emittedFailSafePhase)
        assertEquals(100, emittedFailSafeProgress)
        assertNull(controller.currentArmedWatchdog())
    }

    @Test
    fun `19_Persistence failure emits actual persisted state plus fail-safe flag`() {
        controller.arm(mockSnapshot(currentTime))
        expiryResult = WatchdogExpiryResult.PERSISTENCE_FAILED
        expirySession = mockSnapshot(currentTime).copy(state = AlarmMissionState.MISSION_MUTED, missionPhase = MissionPhase.CHALLENGE, missionProgress = 10)
        
        postedRunnable!!.run()
        
        assertEquals("MISSION_MUTED", emittedFailSafeState) // Actual persisted state
        assertEquals(MissionPhase.CHALLENGE, emittedFailSafePhase)
        assertEquals(10, emittedFailSafeProgress)
        assertEquals(true, emittedFailSafePersistence) // Fail-safe flag
        assertNull(controller.currentArmedWatchdog())
    }
    @Test
    fun `20_STALE_DEADLINE_IGNORED with future deadline re-arms exact session`() {
        controller.arm(mockSnapshot(currentTime))
        expiryResult = WatchdogExpiryResult.STALE_DEADLINE_IGNORED
        expirySession = mockSnapshot(currentTime + 5000L) // Future deadline
        
        postedRunnable!!.run()
        
        val newWatchdog = controller.currentArmedWatchdog()
        assertNotNull(newWatchdog)
        assertEquals(currentTime + 5000L, newWatchdog?.deadlineAtMillis)
    }

    @Test
    fun `21_STALE_DEADLINE_IGNORED with expired muted deadline fails safe`() {
        controller.arm(mockSnapshot(currentTime))
        expiryResult = WatchdogExpiryResult.STALE_DEADLINE_IGNORED
        expirySession = mockSnapshot(currentTime - 1000L) // Expired deadline
        
        postedRunnable!!.run()
        
        assertTrue(resumeEffectsCalled)
        assertEquals(1, rebuildNotificationCalledCount)
        assertEquals("MISSION_MUTED", emittedFailSafeState)
        assertNull(controller.currentArmedWatchdog())
    }

    @Test
    fun `22_SESSION_ALREADY_CHANGED with missing deadline fails safe`() {
        controller.arm(mockSnapshot(currentTime))
        expiryResult = WatchdogExpiryResult.SESSION_ALREADY_CHANGED
        expirySession = mockSnapshot(null) // Missing deadline
        
        postedRunnable!!.run()
        
        assertTrue(resumeEffectsCalled)
        assertEquals(1, rebuildNotificationCalledCount)
        assertEquals("MISSION_MUTED", emittedFailSafeState)
        assertNull(controller.currentArmedWatchdog())
    }

    @Test
    fun `23_IDENTITY_MISMATCH does not clear a newer occurrence watchdog`() {
        controller.arm(mockSnapshot(currentTime))
        val firstRunnable = postedRunnable!!
        
        // Re-arm with new occurrence
        controller.arm(mockSnapshot(currentTime).copy(occurrenceId = "o2"))
        
        expiryResult = WatchdogExpiryResult.IDENTITY_MISMATCH
        expirySession = mockSnapshot(currentTime).copy(occurrenceId = "o2")
        
        // Old callback runs
        firstRunnable.run()
        
        // The new watchdog should survive
        val current = controller.currentArmedWatchdog()
        assertNotNull(current)
        assertEquals("o2", current?.occurrenceId)
    }

    @Test
    fun `24_Terminal snapshot passed to arm clears previous watchdog`() {
        controller.arm(mockSnapshot(currentTime))
        assertNotNull(controller.currentArmedWatchdog())
        
        val res = controller.arm(mockSnapshot(currentTime).copy(state = AlarmMissionState.DISMISSED))
        assertEquals(WatchdogArmResult.TERMINAL_NO_ARM, res)
        assertNull(controller.currentArmedWatchdog())
    }

    @Test
    fun `25_Ringing snapshot passed to arm clears previous watchdog`() {
        controller.arm(mockSnapshot(currentTime))
        assertNotNull(controller.currentArmedWatchdog())
        
        val res = controller.arm(mockSnapshot(currentTime).copy(state = AlarmMissionState.MISSION_RINGING))
        assertEquals(WatchdogArmResult.RINGING_NO_ARM, res)
        assertNull(controller.currentArmedWatchdog())
    }

    @Test
    fun `26_Ignored callback never leaves muted session with no pending callback`() {
        controller.arm(mockSnapshot(currentTime))
        expiryResult = WatchdogExpiryResult.EARLY_CALLBACK_IGNORED
        expirySession = mockSnapshot(currentTime + 1000L) // Future
        postedRunnable!!.run()
        assertNotNull(controller.currentArmedWatchdog())
        
        expiryResult = WatchdogExpiryResult.EARLY_CALLBACK_IGNORED
        expirySession = mockSnapshot(currentTime - 1000L) // Expired
        currentTime = 11000L // Advance time past the new deadline
        postedRunnable!!.run()
        assertNull(controller.currentArmedWatchdog())
        assertTrue(resumeEffectsCalled) // Failed safe
    }

    @Test
    fun `27_Early callback cannot repost after newer generation replaces it`() {
        controller.arm(mockSnapshot(currentTime + 5000L))
        val oldRunnable = postedRunnable!!
        
        // Replace
        controller.arm(mockSnapshot(currentTime + 10000L))
        
        // Advance time but still before old deadline
        currentTime += 1000L
        
        postedRunnable = null // Clear to detect if old reposts itself
        oldRunnable.run()
        
        // It should NOT repost itself
        assertNull(postedRunnable)
    }
    @Test
    fun `28_Terminal snapshot with null deadline clears an existing watchdog`() {
        controller.arm(mockSnapshot(currentTime + 5000L))
        assertNotNull(controller.currentArmedWatchdog())

        val res = controller.arm(mockSnapshot(null).copy(state = AlarmMissionState.DISMISSED))
        assertEquals(WatchdogArmResult.TERMINAL_NO_ARM, res)
        assertNull(controller.currentArmedWatchdog())
    }

    @Test
    fun `29_Ringing snapshot with null deadline clears an existing watchdog`() {
        controller.arm(mockSnapshot(currentTime + 5000L))
        
        val res = controller.arm(mockSnapshot(null).copy(state = AlarmMissionState.MISSION_RINGING))
        assertEquals(WatchdogArmResult.RINGING_NO_ARM, res)
        assertNull(controller.currentArmedWatchdog())
    }

    @Test
    fun `30_Invalid state_phase with null deadline activates fail-safe`() {
        controller.arm(mockSnapshot(currentTime + 5000L))

        val res = controller.arm(mockSnapshot(null).copy(state = AlarmMissionState.MISSION_MUTED, missionPhase = MissionPhase.NONE))
        assertEquals(WatchdogArmResult.INVALID_SESSION_FAIL_SAFE, res)
        assertNull(controller.currentArmedWatchdog())
        assertTrue(resumeEffectsCalled)
    }

    @Test
    fun `31_Missing-deadline SESSION_ALREADY_CHANGED re-arms the returned future deadline`() {
        recoverMissingResult = WatchdogExpiryResult.SESSION_ALREADY_CHANGED
        recoverMissingSession = mockSnapshot(currentTime + 10000L) // Valid future muted deadline
        
        val res = controller.arm(mockSnapshot(null))
        assertEquals(WatchdogArmResult.ARMED, res)
        val current = controller.currentArmedWatchdog()
        assertNotNull(current)
        assertEquals(currentTime + 10000L, current?.deadlineAtMillis)
    }

    @Test
    fun `32_Missing-deadline ALREADY_TERMINAL clears old watchdog`() {
        controller.arm(mockSnapshot(currentTime + 5000L))
        
        recoverMissingResult = WatchdogExpiryResult.ALREADY_TERMINAL
        recoverMissingSession = mockSnapshot(null).copy(state = AlarmMissionState.DISMISSED)
        
        val res = controller.arm(mockSnapshot(null))
        assertEquals(WatchdogArmResult.ALREADY_TERMINAL_NO_ARM, res)
        assertNull(controller.currentArmedWatchdog())
    }

    @Test
    fun `33_Missing-deadline NO_SESSION clears old watchdog`() {
        controller.arm(mockSnapshot(currentTime + 5000L))
        
        recoverMissingResult = WatchdogExpiryResult.NO_SESSION
        recoverMissingSession = null
        
        val res = controller.arm(mockSnapshot(null))
        assertEquals(WatchdogArmResult.NO_SESSION_NO_ARM, res)
        assertNull(controller.currentArmedWatchdog())
    }

    @Test
    fun `34_A newer generation appearing during expiryAction cannot be overwritten by old reconciliation`() {
        controller.arm(mockSnapshot(currentTime))
        val firstRunnable = postedRunnable!!
        
        // Let's pretend expiryAction takes long, and a newer heartbeat arrives
        expiryResult = WatchdogExpiryResult.EARLY_CALLBACK_IGNORED
        expirySession = mockSnapshot(currentTime + 5000L)
        
        // Simulating the race by overriding what expiryAction sees:
        // Actually we can't pause expiryAction, but we can test isStillCurrent implicitly
        // by arming a new watchdog inside expiryAction, or just arming before the runnable runs.
        controller.arm(mockSnapshot(currentTime + 10000L))
        val newWatchdog = controller.currentArmedWatchdog()
        
        // Now run the old callback which returns EARLY_CALLBACK_IGNORED
        firstRunnable.run()
        
        // The old callback should see isStillCurrent = false, and do nothing!
        assertEquals(newWatchdog, controller.currentArmedWatchdog())
    }

    @Test
    fun `35_Old reconciliation cannot resume effects after a newer heartbeat`() {
        controller.arm(mockSnapshot(currentTime))
        val firstRunnable = postedRunnable!!
        
        controller.arm(mockSnapshot(currentTime + 10000L))
        
        expiryResult = WatchdogExpiryResult.STALE_DEADLINE_IGNORED
        expirySession = mockSnapshot(null) // which would normally fail-safe
        
        firstRunnable.run()
        
        // Because of isStillCurrent() check, it should NOT fail-safe
        assertFalse(resumeEffectsCalled)
    }

    @Test
    fun `36_Ignored expiry always ends with either a valid current watchdog, or active runtime effects`() {
        controller.arm(mockSnapshot(currentTime))
        
        // Give it an invalid session
        expiryResult = WatchdogExpiryResult.SESSION_ALREADY_CHANGED
        expirySession = mockSnapshot(currentTime + 5000L).copy(state = AlarmMissionState.MISSION_MUTED, missionPhase = MissionPhase.NONE)
        
        postedRunnable!!.run()
        
        // It couldn't re-arm, so it MUST have resumed effects
        assertNull(controller.currentArmedWatchdog())
        assertTrue(resumeEffectsCalled)
    }

    @Test
    fun `37_Callback NO_SESSION resumes effects and clears watchdog`() {
        controller.arm(mockSnapshot(currentTime))
        val firstRunnable = postedRunnable!!
        
        expiryResult = WatchdogExpiryResult.NO_SESSION
        expirySession = null
        
        firstRunnable.run()
        
        assertTrue(resumeEffectsCalled)
        assertNull(controller.currentArmedWatchdog())
    }

    @Test
    fun `38_Missing-deadline NO_SESSION resumes effects when exact alarm active`() {
        recoverMissingResult = WatchdogExpiryResult.NO_SESSION
        recoverMissingSession = null
        
        val res = controller.arm(mockSnapshot(null))
        assertEquals(WatchdogArmResult.NO_SESSION_NO_ARM, res)
        assertTrue(resumeEffectsCalled)
        assertNull(controller.currentArmedWatchdog())
    }

    @Test
    fun `39_ALREADY_TERMINAL clears watchdog without resuming effects`() {
        recoverMissingResult = WatchdogExpiryResult.ALREADY_TERMINAL
        recoverMissingSession = mockSnapshot(null).copy(state = AlarmMissionState.DISMISSED)
        
        val res = controller.arm(mockSnapshot(null))
        assertEquals(WatchdogArmResult.ALREADY_TERMINAL_NO_ARM, res)
        assertFalse(resumeEffectsCalled)
        assertNull(controller.currentArmedWatchdog())
    }

    @Test
    fun `40_Missing-deadline ALREADY_TERMINAL does not rebuild ringing notification`() {
        recoverMissingResult = WatchdogExpiryResult.ALREADY_TERMINAL
        recoverMissingSession = mockSnapshot(null).copy(state = AlarmMissionState.DISMISSED)
        val res = controller.arm(mockSnapshot(null))
        assertEquals(WatchdogArmResult.ALREADY_TERMINAL_NO_ARM, res)
        assertEquals(0, rebuildNotificationCalledCount)
    }

    @Test
    fun `41_IDENTITY_MISMATCH does not resume effects for another occurrence`() {
        recoverMissingResult = WatchdogExpiryResult.IDENTITY_MISMATCH
        recoverMissingSession = mockSnapshot(null).copy(occurrenceId = "other")
        val res = controller.arm(mockSnapshot(null))
        assertEquals(WatchdogArmResult.IDENTITY_MISMATCH_NO_ARM, res)
        assertFalse(resumeEffectsCalled)
        assertNull(controller.currentArmedWatchdog())
    }

    @Test
    fun `42_A newer generation remains untouched by old NO_SESSION`() {
        controller.arm(mockSnapshot(currentTime))
        val firstRunnable = postedRunnable!!
        
        controller.arm(mockSnapshot(currentTime + 5000L))
        
        expiryResult = WatchdogExpiryResult.NO_SESSION
        expirySession = null
        
        firstRunnable.run()
        
        assertFalse(resumeEffectsCalled)
        assertNotNull(controller.currentArmedWatchdog())
    }

    @Test
    fun `43_Every active muted failure ends with a confirmed watchdog or active native effects`() {
        controller.arm(mockSnapshot(currentTime))
        expiryResult = WatchdogExpiryResult.PERSISTENCE_FAILED
        expirySession = null
        
        postedRunnable!!.run()
        
        assertNull(controller.currentArmedWatchdog())
        assertTrue(resumeEffectsCalled)
    }

    @Test
    fun `44_Callback ALREADY_TERMINAL with null session clears watchdog without resuming effects`() {
        controller.arm(mockSnapshot(currentTime))
        expiryResult = WatchdogExpiryResult.ALREADY_TERMINAL
        expirySession = null
        postedRunnable!!.run()
        assertNull(controller.currentArmedWatchdog())
        assertFalse(resumeEffectsCalled)
    }

    @Test
    fun `45_Callback ALREADY_TERMINAL with terminal session clears watchdog without resuming effects`() {
        controller.arm(mockSnapshot(currentTime))
        expiryResult = WatchdogExpiryResult.ALREADY_TERMINAL
        expirySession = mockSnapshot(currentTime).copy(state = AlarmMissionState.DISMISSED)
        postedRunnable!!.run()
        assertNull(controller.currentArmedWatchdog())
        assertFalse(resumeEffectsCalled)
    }

    @Test
    fun `46_Callback IDENTITY_MISMATCH with null session does not resume effects`() {
        controller.arm(mockSnapshot(currentTime))
        expiryResult = WatchdogExpiryResult.IDENTITY_MISMATCH
        expirySession = null
        postedRunnable!!.run()
        assertNull(controller.currentArmedWatchdog())
        assertFalse(resumeEffectsCalled)
    }

    @Test
    fun `47_Callback IDENTITY_MISMATCH with newer session does not modify newer watchdog`() {
        controller.arm(mockSnapshot(currentTime))
        val firstRunnable = postedRunnable!!
        controller.arm(mockSnapshot(currentTime + 5000L))
        expiryResult = WatchdogExpiryResult.IDENTITY_MISMATCH
        expirySession = mockSnapshot(currentTime + 5000L)
        firstRunnable.run()
        assertNotNull(controller.currentArmedWatchdog())
        assertFalse(resumeEffectsCalled)
    }

    @Test
    fun `48_Callback NO_SESSION with current exact muted watchdog resumes effects`() {
        controller.arm(mockSnapshot(currentTime))
        expiryResult = WatchdogExpiryResult.NO_SESSION
        expirySession = null
        postedRunnable!!.run()
        assertNull(controller.currentArmedWatchdog())
        assertTrue(resumeEffectsCalled)
    }

    @Test
    fun `49_Callback racing with final completion never restarts effects`() {
        controller.arm(mockSnapshot(currentTime))
        val firstRunnable = postedRunnable!!
        controller.cancel() // simulate final completion
        expiryResult = WatchdogExpiryResult.NO_SESSION
        expirySession = null
        firstRunnable.run()
        assertFalse(resumeEffectsCalled)
    }

    @Test
    fun `50_Callback racing with successful Snooze never restarts effects`() {
        controller.arm(mockSnapshot(currentTime))
        val firstRunnable = postedRunnable!!
        controller.cancel() // simulate snooze clearing watchdog
        controller.arm(mockSnapshot(currentTime + 5000L)) // arm new
        expiryResult = WatchdogExpiryResult.NO_SESSION
        expirySession = null
        firstRunnable.run()
        assertFalse(resumeEffectsCalled)
        assertNotNull(controller.currentArmedWatchdog())
    }

}
