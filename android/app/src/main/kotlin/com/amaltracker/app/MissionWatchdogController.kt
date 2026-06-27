package com.amaltracker.app

import android.os.Handler
import android.os.Looper

class MissionWatchdogController(
    private val timeProvider: () -> Long,
    private val callbackScheduler: (Runnable, Long) -> Boolean,
    private val cancelCallbacks: () -> Unit,
    private val expiryAction: (String, String, String, Long) -> WatchdogExpiryTransitionResult,
    private val resumeEffectsAction: (String?) -> Unit,
    private val rebuildNotificationAction: () -> Unit,
    private val recoverMissingDeadlineAction: (String, String, String) -> WatchdogExpiryTransitionResult,
    private val emitFailSafeEventAction: (String, String, String?, MissionPhase?, Int?, Boolean) -> Unit
) {
    private var watchdogGeneration: Long = 0
    private var armedWatchdog: ArmedMissionWatchdog? = null
    
    // For testability, capture the runnable without necessarily needing a real Android Handler
    private var capturedRunnable: Runnable? = null

    fun currentArmedWatchdog(): ArmedMissionWatchdog? = armedWatchdog

    fun arm(session: AlarmMissionSessionSnapshot): WatchdogArmResult {
        // 1. terminal state
        if (session.state.isTerminal()) {
            cancel()
            return WatchdogArmResult.TERMINAL_NO_ARM
        }
        
        // 2. ringing state
        if (session.state == AlarmMissionState.MISSION_RINGING || 
            session.state == AlarmMissionState.DUA_RINGING || 
            session.state == AlarmMissionState.RINGING) {
            cancel()
            return WatchdogArmResult.RINGING_NO_ARM
        }

        // 3. exact armable muted state/phase
        val isValidCombination = (session.state == AlarmMissionState.MISSION_MUTED && session.missionPhase == MissionPhase.CHALLENGE) ||
                                 (session.state == AlarmMissionState.DUA_MUTED && session.missionPhase == MissionPhase.WAKE_UP_DUA)

        if (!isValidCombination) {
            cancel()
            resumeEffectsAction("Invalid muted session state/phase combination (${session.state}/${session.missionPhase})")
            try { rebuildNotificationAction() } catch (e: Exception) { }
            emitFailSafeEventAction(session.ruleId, session.occurrenceId, null, null, null, false)
            return WatchdogArmResult.INVALID_SESSION_FAIL_SAFE
        }

        // 4. deadline presence/validity
        val deadlineAtMillis = session.muteDeadlineAtMillis
        if (deadlineAtMillis == null) {
            val transitionResult = recoverMissingDeadlineAction(session.ruleId, session.occurrenceId, session.sessionToken)
            val result = transitionResult.result
            val updatedSession = transitionResult.session

            return when (result) {
                WatchdogExpiryResult.EXPIRED_TO_MISSION_RINGING,
                WatchdogExpiryResult.EXPIRED_TO_DUA_RINGING -> {
                    resumeEffectsAction("Watchdog missing deadline recovered ($result)")
                    try { rebuildNotificationAction() } catch(e: Exception){}
                    val stateString = if (result == WatchdogExpiryResult.EXPIRED_TO_MISSION_RINGING) "MISSION_RINGING" else "DUA_RINGING"
                    emitFailSafeEventAction(session.ruleId, session.occurrenceId, stateString, updatedSession?.missionPhase, updatedSession?.missionProgress, false)
                    cancel()
                    WatchdogArmResult.EXPIRED_AND_RESUMED
                }
                WatchdogExpiryResult.STALE_DEADLINE_IGNORED,
                WatchdogExpiryResult.STALE_DEADLINE_IGNORED,
                WatchdogExpiryResult.EARLY_CALLBACK_IGNORED,
                WatchdogExpiryResult.STALE_DEADLINE_IGNORED,
                WatchdogExpiryResult.SESSION_ALREADY_CHANGED,
                WatchdogExpiryResult.INVALID_SESSION_FAIL_SAFE,
                WatchdogExpiryResult.MISSING_DEADLINE -> {
                    if (updatedSession != null &&
                        updatedSession.muteDeadlineAtMillis != null &&
                        updatedSession.muteDeadlineAtMillis > timeProvider() &&
                        ((updatedSession.state == AlarmMissionState.MISSION_MUTED && updatedSession.missionPhase == MissionPhase.CHALLENGE) ||
                         (updatedSession.state == AlarmMissionState.DUA_MUTED && updatedSession.missionPhase == MissionPhase.WAKE_UP_DUA))) {
                        arm(updatedSession)
                    } else {
                        resumeEffectsAction("Watchdog missing deadline recovered to unarmable state ($result)")
                        try { rebuildNotificationAction() } catch(e: Exception){}
                        emitFailSafeEventAction(session.ruleId, session.occurrenceId, updatedSession?.state?.name, updatedSession?.missionPhase, updatedSession?.missionProgress, false)
                        cancel()
                        WatchdogArmResult.INVALID_SESSION_FAIL_SAFE
                    }
                }
                WatchdogExpiryResult.ALREADY_TERMINAL -> {
                    cancel()
                    WatchdogArmResult.ALREADY_TERMINAL_NO_ARM
                }
                WatchdogExpiryResult.NO_SESSION -> {
                    resumeEffectsAction("Watchdog missing deadline no session fail-safe")
                    try { rebuildNotificationAction() } catch(e: Exception){}
                    emitFailSafeEventAction(session.ruleId, session.occurrenceId, null, null, null, false)
                    cancel()
                    WatchdogArmResult.NO_SESSION_NO_ARM
                }
                WatchdogExpiryResult.IDENTITY_MISMATCH -> {
                    cancel()
                    WatchdogArmResult.IDENTITY_MISMATCH_NO_ARM
                }
                WatchdogExpiryResult.PERSISTENCE_FAILED,
                WatchdogExpiryResult.STALE_DEADLINE_IGNORED,
                WatchdogExpiryResult.EARLY_CALLBACK_IGNORED,
                WatchdogExpiryResult.STALE_DEADLINE_IGNORED,
                WatchdogExpiryResult.SESSION_ALREADY_CHANGED,
                WatchdogExpiryResult.INVALID_SESSION_FAIL_SAFE,
                WatchdogExpiryResult.MISSING_DEADLINE -> {
                    resumeEffectsAction("Watchdog missing deadline failed ($result)")
                    try { rebuildNotificationAction() } catch(e: Exception){}
                    emitFailSafeEventAction(session.ruleId, session.occurrenceId, updatedSession?.state?.name, updatedSession?.missionPhase, updatedSession?.missionProgress, result == WatchdogExpiryResult.PERSISTENCE_FAILED)
                    cancel()
                    when (result) {
                        WatchdogExpiryResult.PERSISTENCE_FAILED -> WatchdogArmResult.PERSISTENCE_FAILED_AUDIO_RESUMED
                        WatchdogExpiryResult.EARLY_CALLBACK_IGNORED -> WatchdogArmResult.MISSING_DEADLINE_FAIL_SAFE
                        else -> WatchdogArmResult.INVALID_SESSION_FAIL_SAFE
                    }
                }
            }
        }

        // 5. schedule callback
        watchdogGeneration++
        val currentGen = watchdogGeneration

        val watchdogInfo = ArmedMissionWatchdog(
            generation = currentGen,
            ruleId = session.ruleId,
            occurrenceId = session.occurrenceId,
            sessionToken = session.sessionToken,
            deadlineAtMillis = deadlineAtMillis
        )
        
        armedWatchdog = watchdogInfo
        cancelCallbacks()

        val delayMillis = maxOf(0L, deadlineAtMillis - timeProvider())
        
        val runnable = Runnable {
            executeWatchdogCallback(watchdogInfo)
        }
        
        capturedRunnable = runnable
        
        try {
            val posted = callbackScheduler(runnable, delayMillis)
            if (!posted) {
                cancel(currentGen)
                resumeEffectsAction("Failed to post watchdog callback")
                try { rebuildNotificationAction() } catch (e: Exception) {}
                emitFailSafeEventAction(session.ruleId, session.occurrenceId, null, null, null, true)
                return WatchdogArmResult.HANDLER_REJECTED
            }
        } catch (e: Exception) {
            cancel(currentGen)
            resumeEffectsAction("Runtime failure posting watchdog callback")
            try { rebuildNotificationAction() } catch (ex: Exception) {}
            emitFailSafeEventAction(session.ruleId, session.occurrenceId, null, null, null, true)
            return WatchdogArmResult.RUNTIME_FAILURE
        }
        
        return WatchdogArmResult.ARMED
    }

    private fun isStillCurrent(expected: ArmedMissionWatchdog): Boolean {
        val current = armedWatchdog ?: return false
        return watchdogGeneration == expected.generation && current == expected
    }

    private fun executeWatchdogCallback(watchdogInfo: ArmedMissionWatchdog) {
        val currentArmed = armedWatchdog
        if (watchdogGeneration != watchdogInfo.generation || currentArmed == null ||
            currentArmed.ruleId != watchdogInfo.ruleId ||
            currentArmed.occurrenceId != watchdogInfo.occurrenceId ||
            currentArmed.sessionToken != watchdogInfo.sessionToken ||
            currentArmed.deadlineAtMillis != watchdogInfo.deadlineAtMillis) {
            return
        }
        val now = timeProvider()
        if (now < watchdogInfo.deadlineAtMillis) {
            val remainingMillis = watchdogInfo.deadlineAtMillis - now
            val runnable = Runnable {
                executeWatchdogCallback(watchdogInfo)
            }
            capturedRunnable = runnable
            val posted = try {
                callbackScheduler(runnable, remainingMillis)
            } catch (e: Exception) { false }
            
            if (!posted) {
                cancel(watchdogInfo.generation)
                resumeEffectsAction("Failed to post re-arm callback")
                try { rebuildNotificationAction() } catch(e: Exception){}
                emitFailSafeEventAction(watchdogInfo.ruleId, watchdogInfo.occurrenceId, null, null, null, true)
            }
            return
        }

        val transitionResult = expiryAction(
            watchdogInfo.ruleId,
            watchdogInfo.occurrenceId,
            watchdogInfo.sessionToken,
            watchdogInfo.deadlineAtMillis
        )
        val result = transitionResult.result
        val session = transitionResult.session
        
        if (result == WatchdogExpiryResult.EXPIRED_TO_MISSION_RINGING || 
            result == WatchdogExpiryResult.EXPIRED_TO_DUA_RINGING) {
            
            resumeEffectsAction("Watchdog expired ($result)")
            try { rebuildNotificationAction() } catch (e: Exception) {}
            val stateString = if (result == WatchdogExpiryResult.EXPIRED_TO_MISSION_RINGING) "MISSION_RINGING" else "DUA_RINGING"
            emitFailSafeEventAction(watchdogInfo.ruleId, watchdogInfo.occurrenceId, stateString, session?.missionPhase, session?.missionProgress, false)
            cancel(watchdogInfo.generation)
            
        } else if (result == WatchdogExpiryResult.PERSISTENCE_FAILED) {
            
            resumeEffectsAction("Watchdog expired ($result)")
            try { rebuildNotificationAction() } catch (e: Exception) {}
            emitFailSafeEventAction(watchdogInfo.ruleId, watchdogInfo.occurrenceId, session?.state?.name, session?.missionPhase, session?.missionProgress, result == WatchdogExpiryResult.PERSISTENCE_FAILED)
            cancel(watchdogInfo.generation)
            
        } else {
            // Ignored callback: EARLY_CALLBACK_IGNORED, STALE_DEADLINE_IGNORED, SESSION_ALREADY_CHANGED, IDENTITY_MISMATCH, ALREADY_TERMINAL
            reconcileIgnoredExpiry(watchdogInfo, session, result)
        }
    }
    
    private fun reconcileIgnoredExpiry(
        oldWatchdog: ArmedMissionWatchdog,
        session: AlarmMissionSessionSnapshot?,
        result: WatchdogExpiryResult
    ) {
        if (!isStillCurrent(oldWatchdog)) return

        if (result == WatchdogExpiryResult.ALREADY_TERMINAL || result == WatchdogExpiryResult.IDENTITY_MISMATCH) {
            cancel(oldWatchdog.generation)
            return
        }

        if (session == null) {
            resumeEffectsAction("Watchdog ignored callback no session fail-safe")
            try { rebuildNotificationAction() } catch(e: Exception){}
            emitFailSafeEventAction(oldWatchdog.ruleId, oldWatchdog.occurrenceId, null, null, null, false)
            cancel(oldWatchdog.generation)
            return
        }
        if (session.sessionToken != oldWatchdog.sessionToken || 
            session.ruleId != oldWatchdog.ruleId || 
            session.occurrenceId != oldWatchdog.occurrenceId) {
            cancel(oldWatchdog.generation)
            return
        }
        if (session.state.isTerminal() || 
            session.state == AlarmMissionState.MISSION_RINGING || 
            session.state == AlarmMissionState.DUA_RINGING) {
            cancel(oldWatchdog.generation)
            return
        }
        
        val deadline = session.muteDeadlineAtMillis
        val now = timeProvider()
        
        if (deadline != null && deadline > now) {
            arm(session)
        } else {
            // session is muted but deadline is missing, expired, or invalid
            resumeEffectsAction("Watchdog fail safe for ignored expiry ($result, deadline: $deadline)")
            try { rebuildNotificationAction() } catch (e: Exception) {}
            emitFailSafeEventAction(oldWatchdog.ruleId, oldWatchdog.occurrenceId, session.state.name, session.missionPhase, session.missionProgress, false)
            cancel(oldWatchdog.generation)
        }
    }

    fun cancel(expectedGeneration: Long? = null) {
        if (expectedGeneration != null && watchdogGeneration != expectedGeneration) {
            return // Do not clear a newer valid arm from an old/ignored callback
        }
        watchdogGeneration++
        armedWatchdog = null
        capturedRunnable = null
        cancelCallbacks()
    }
    
    // Exposed for testing without actual Handler delays
    fun executeCapturedCallback() {
        capturedRunnable?.run()
    }
    
    companion object {
        fun createAndroidDefault(
            recoverMissingDeadline: (String, String, String) -> WatchdogExpiryTransitionResult,
            expiryAction: (String, String, String, Long) -> WatchdogExpiryTransitionResult,
            resumeEffectsAction: (String?) -> Unit,
            rebuildNotificationAction: () -> Unit,
            emitFailSafeEventAction: (String, String, String?, MissionPhase?, Int?, Boolean) -> Unit
        ): MissionWatchdogController {
            val handler = Handler(Looper.getMainLooper())
            return MissionWatchdogController(
                timeProvider = { System.currentTimeMillis() },
                callbackScheduler = { runnable, delayMillis -> handler.postDelayed(runnable, delayMillis) },
                cancelCallbacks = { handler.removeCallbacksAndMessages(null) },
                expiryAction = expiryAction,
                resumeEffectsAction = resumeEffectsAction,
                rebuildNotificationAction = rebuildNotificationAction,
                recoverMissingDeadlineAction = recoverMissingDeadline,
                emitFailSafeEventAction = emitFailSafeEventAction
            )
        }
    }
}
