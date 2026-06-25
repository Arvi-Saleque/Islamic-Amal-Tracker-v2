package com.amaltracker.app

import android.content.Context
import android.util.Log
import androidx.annotation.VisibleForTesting

enum class SessionFiredResult {
    CREATED_NEW,
    RESTORED_SAME_OCCURRENCE,
    TERMINAL_SAME_OCCURRENCE_IGNORED,
    CONFLICT_DIFFERENT_INCOMPLETE_OCCURRENCE,
    NON_MISSION_IGNORED,
    PERSISTENCE_FAILED
}

enum class SessionTerminalResult {
    TRANSITIONED,
    ALREADY_TERMINAL,
    NO_SESSION,
    IDENTITY_MISMATCH,
    PERSISTENCE_FAILED
}

enum class MissionUiVisibilityTransitionResult {
    TRANSITIONED_TO_MISSION_RINGING,
    TRANSITIONED_TO_DUA_RINGING,
    ALREADY_RINGING,
    ALREADY_TERMINAL,
    IDENTITY_MISMATCH,
    TOKEN_MISMATCH,
    INVALID_PHASE,
    NO_SESSION,
    PERSISTENCE_FAILED
}

data class SnoozeSessionTransitionResult(
    val status: SessionTerminalResult,
    val previousSession: AlarmMissionSession?
)

object AlarmMissionSessionCoordinator {
    private const val TAG = "AlarmMissionSessionCoordinator"
    private val COORDINATOR_LOCK = Any()

    @VisibleForTesting
    internal var storeFactory: (Context?) -> AlarmMissionSessionStore = { AlarmMissionSessionStore.create(it!!) }
    
    @VisibleForTesting
    internal var timeProvider: () -> Long = { System.currentTimeMillis() }
    
    @VisibleForTesting
    internal var logInfo: (String, String) -> Unit = { tag, msg -> Log.i(tag, msg) }
    
    @VisibleForTesting
    internal var logWarn: (String, String) -> Unit = { tag, msg -> Log.w(tag, msg) }
    
    @VisibleForTesting
    internal var logError: (String, String) -> Unit = { tag, msg -> Log.e(tag, msg) }

    @VisibleForTesting
    fun resetTestOverrides() {
        storeFactory = { AlarmMissionSessionStore.create(it!!) }
        timeProvider = { System.currentTimeMillis() }
        logInfo = { tag, msg -> Log.i(tag, msg) }
        logWarn = { tag, msg -> Log.w(tag, msg) }
        logError = { tag, msg -> Log.e(tag, msg) }
    }

    fun onAlarmFired(context: Context?, payload: StrongAlarmPayload): SessionFiredResult {
        if (!payload.missionRequired) {
            return SessionFiredResult.NON_MISSION_IGNORED
        }

        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val currentSession = store.readSession()
            val now = timeProvider()

            if (currentSession != null) {
                val isSameOccurrence = currentSession.ruleId == payload.ruleId && currentSession.occurrenceId == payload.occurrenceId
                if (isSameOccurrence) {
                    if (currentSession.state == AlarmMissionState.DISMISSED || currentSession.state == AlarmMissionState.SNOOZED) {
                        logInfo(TAG, "Same terminal occurrence [${payload.ruleId}/${payload.occurrenceId}] ignored.")
                        return SessionFiredResult.TERMINAL_SAME_OCCURRENCE_IGNORED
                    }

                    // Restore same occurrence
                    var didChange = false
                    val updatedSession = currentSession.copy(
                        missionType = payload.missionType ?: currentSession.missionType,
                        missionTarget = payload.missionTarget ?: currentSession.missionTarget,
                        missionDhikrText = payload.missionDhikrText ?: currentSession.missionDhikrText,
                        snoozeAllowed = payload.snoozeAllowed,
                        maxSnoozeCount = payload.maxSnoozeCount
                    )

                    if (updatedSession != currentSession) {
                        didChange = true
                    }

                    val finalSession = if (didChange) updatedSession.copy(updatedAtMillis = now) else updatedSession
                    if (didChange) {
                        if (!store.saveSession(finalSession)) {
                            logError(TAG, "Failed to persist restored session [${payload.ruleId}/${payload.occurrenceId}].")
                            return SessionFiredResult.PERSISTENCE_FAILED
                        }
                        logInfo(TAG, "Restored and updated session [${payload.ruleId}/${payload.occurrenceId}], tokenSuffix=${finalSession.sessionToken.takeLast(4)}.")
                    } else {
                        logInfo(TAG, "Restored unchanged session [${payload.ruleId}/${payload.occurrenceId}], tokenSuffix=${finalSession.sessionToken.takeLast(4)}.")
                    }
                    return SessionFiredResult.RESTORED_SAME_OCCURRENCE
                } else {
                    if (currentSession.hasIncompleteMission()) {
                        logWarn(TAG, "Conflict: Cannot overwrite different incomplete occurrence [${currentSession.ruleId}/${currentSession.occurrenceId}] with [${payload.ruleId}/${payload.occurrenceId}].")
                        return SessionFiredResult.CONFLICT_DIFFERENT_INCOMPLETE_OCCURRENCE
                    }
                    // Different terminal occurrence - fall through to create a new one, replacing the old terminal one.
                }
            }

            // Create new session
            val newSession = AlarmMissionSession(
                ruleId = payload.ruleId,
                occurrenceId = payload.occurrenceId,
                sessionToken = AlarmMissionSession.generateSessionToken(),
                missionRequired = true,
                missionType = payload.missionType,
                missionTarget = payload.missionTarget,
                missionDhikrText = payload.missionDhikrText,
                missionInactivityTimeoutSeconds = payload.missionInactivityTimeoutSeconds,
                missionProgress = 0,
                missionSnapshot = null,
                missionPhase = MissionPhase.NONE,
                state = AlarmMissionState.RINGING,
                lastMissionActivityAtMillis = 0L,
                muteDeadlineAtMillis = null,
                snoozeAllowed = payload.snoozeAllowed,
                snoozeCount = 0,
                maxSnoozeCount = payload.maxSnoozeCount,
                createdAtMillis = now,
                updatedAtMillis = now
            )

            if (store.saveSession(newSession)) {
                logInfo(TAG, "Created new RINGING session [${payload.ruleId}/${payload.occurrenceId}], tokenSuffix=${newSession.sessionToken.takeLast(4)}.")
                return SessionFiredResult.CREATED_NEW
            }

            logError(TAG, "Failed to persist new session [${payload.ruleId}/${payload.occurrenceId}].")
            return SessionFiredResult.PERSISTENCE_FAILED
        }
    }

    fun snoozeInitialRingingSession(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String?
    ): SnoozeSessionTransitionResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val now = timeProvider()
            val currentSession = store.readSession()

            if (currentSession == null) {
                logInfo(TAG, "snoozeInitialRingingSession: No session exists for [$ruleId/$occurrenceId].")
                return SnoozeSessionTransitionResult(SessionTerminalResult.NO_SESSION, null)
            }

            if (currentSession.ruleId != ruleId || currentSession.occurrenceId != occurrenceId) {
                logInfo(TAG, "snoozeInitialRingingSession: Identity mismatch. Expected [${currentSession.ruleId}/${currentSession.occurrenceId}], got [$ruleId/$occurrenceId].")
                return SnoozeSessionTransitionResult(SessionTerminalResult.IDENTITY_MISMATCH, currentSession)
            }

            if (sessionToken != null && currentSession.sessionToken != sessionToken) {
                logWarn(TAG, "snoozeInitialRingingSession: Token mismatch for [$ruleId/$occurrenceId].")
                return SnoozeSessionTransitionResult(SessionTerminalResult.IDENTITY_MISMATCH, currentSession) // Token mismatch counts as identity mismatch for Snooze
            }

            if (currentSession.state.isTerminal()) {
                logInfo(TAG, "snoozeInitialRingingSession: Session [$ruleId/$occurrenceId] is already terminal (${currentSession.state}).")
                return SnoozeSessionTransitionResult(SessionTerminalResult.ALREADY_TERMINAL, currentSession)
            }

            if (currentSession.state != AlarmMissionState.RINGING || currentSession.missionPhase != MissionPhase.NONE) {
                logInfo(TAG, "snoozeInitialRingingSession: Rejected state. Only valid from RINGING/NONE, but was ${currentSession.state}/${currentSession.missionPhase}.")
                return SnoozeSessionTransitionResult(SessionTerminalResult.IDENTITY_MISMATCH, currentSession) // Rejected state acts like an identity/state mismatch for Snooze
            }

            if (!currentSession.missionRequired || !currentSession.snoozeAllowed) {
                logWarn(TAG, "snoozeInitialRingingSession: Invalid configuration. missionRequired=${currentSession.missionRequired}, snoozeAllowed=${currentSession.snoozeAllowed}.")
                return SnoozeSessionTransitionResult(SessionTerminalResult.IDENTITY_MISMATCH, currentSession)
            }

            val updated = currentSession.copy(
                state = AlarmMissionState.SNOOZED,
                updatedAtMillis = now,
                muteDeadlineAtMillis = null
            )

            if (store.saveSession(updated)) {
                logInfo(TAG, "snoozeInitialRingingSession: Transitioned [$ruleId/$occurrenceId] to SNOOZED, tokenSuffix=${currentSession.sessionToken.takeLast(4)}.")
                return SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, currentSession)
            } else {
                logError(TAG, "snoozeInitialRingingSession: Failed to persist transition of [$ruleId/$occurrenceId] to SNOOZED.")
                return SnoozeSessionTransitionResult(SessionTerminalResult.PERSISTENCE_FAILED, currentSession)
            }
        }
    }

    fun rollbackSnoozeTransition(
        context: Context?,
        expectedRuleId: String,
        expectedOccurrenceId: String,
        expectedSessionToken: String,
        previousSession: AlarmMissionSession
    ): LiveMissionCommandResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val currentSession = store.readSession()

            if (currentSession == null) {
                logInfo(TAG, "rollbackSnoozeTransition: No session exists to rollback for [$expectedRuleId/$expectedOccurrenceId].")
                return LiveMissionCommandResult.NO_SESSION
            }

            if (currentSession.ruleId != expectedRuleId || currentSession.occurrenceId != expectedOccurrenceId) {
                logInfo(TAG, "rollbackSnoozeTransition: Identity mismatch. Expected [$expectedRuleId/$expectedOccurrenceId], got [${currentSession.ruleId}/${currentSession.occurrenceId}].")
                return LiveMissionCommandResult.IDENTITY_MISMATCH
            }

            if (currentSession.sessionToken != expectedSessionToken) {
                logWarn(TAG, "rollbackSnoozeTransition: Token mismatch.")
                return LiveMissionCommandResult.TOKEN_MISMATCH
            }

            if (currentSession.state != AlarmMissionState.SNOOZED) {
                logWarn(TAG, "rollbackSnoozeTransition: State is no longer SNOOZED, it is ${currentSession.state}. Cannot rollback.")
                return LiveMissionCommandResult.INVALID_STATE
            }

            if (store.saveSession(previousSession)) {
                logInfo(TAG, "rollbackSnoozeTransition: Successfully rolled back session to ${previousSession.state} for [$expectedRuleId/$expectedOccurrenceId].")
                return LiveMissionCommandResult.TRANSITIONED
            } else {
                logError(TAG, "rollbackSnoozeTransition: Failed to persist rollback session for [$expectedRuleId/$expectedOccurrenceId].")
                return LiveMissionCommandResult.PERSISTENCE_FAILED
            }
        }
    }

    fun markSessionDismissed(context: Context?, ruleId: String, occurrenceId: String): SessionTerminalResult {
        return markTerminalState(context, ruleId, occurrenceId, AlarmMissionState.DISMISSED)
    }

    fun markSessionSnoozed(context: Context?, ruleId: String, occurrenceId: String): SessionTerminalResult {
        return markTerminalState(context, ruleId, occurrenceId, AlarmMissionState.SNOOZED)
    }

    private fun markTerminalState(context: Context?, ruleId: String, occurrenceId: String, terminalState: AlarmMissionState): SessionTerminalResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val now = timeProvider()
            val currentSession = store.readSession()
            
            if (currentSession == null) {
                logInfo(TAG, "Mismatched terminal request $terminalState for [${ruleId}/${occurrenceId}]. No session exists.")
                return SessionTerminalResult.NO_SESSION
            }

            if (currentSession.ruleId == ruleId && currentSession.occurrenceId == occurrenceId) {
                if (currentSession.state != AlarmMissionState.DISMISSED && currentSession.state != AlarmMissionState.SNOOZED) {
                    val updated = currentSession.copy(
                        state = terminalState,
                        updatedAtMillis = now,
                        muteDeadlineAtMillis = null
                    )
                    if (store.saveSession(updated)) {
                        logInfo(TAG, "Transitioned [${ruleId}/${occurrenceId}] to $terminalState, tokenSuffix=${currentSession.sessionToken.takeLast(4)}.")
                        return SessionTerminalResult.TRANSITIONED
                    } else {
                        logError(TAG, "Failed to persist transition of [${ruleId}/${occurrenceId}] to $terminalState.")
                        return SessionTerminalResult.PERSISTENCE_FAILED
                    }
                } else {
                    logInfo(TAG, "Session [${ruleId}/${occurrenceId}] is already terminal (${currentSession.state}).")
                    return SessionTerminalResult.ALREADY_TERMINAL
                }
            } else {
                logInfo(TAG, "Mismatched terminal request $terminalState for [${ruleId}/${occurrenceId}]. Current is [${currentSession.ruleId}/${currentSession.occurrenceId}].")
                return SessionTerminalResult.IDENTITY_MISMATCH
            }
        }
    }

    fun rollbackTransition(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String,
        expectedFailedState: AlarmMissionState,
        expectedFailedPhase: MissionPhase,
        previousSession: AlarmMissionSession
    ): LiveMissionCommandResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val currentSession = store.readSession()
            
            if (currentSession == null) {
                logError(TAG, "Rollback aborted: No session exists for [$ruleId/$occurrenceId].")
                return LiveMissionCommandResult.NO_SESSION
            }
            if (currentSession.ruleId != ruleId || currentSession.occurrenceId != occurrenceId) {
                logError(TAG, "Rollback aborted: Session mismatch for [$ruleId/$occurrenceId].")
                return LiveMissionCommandResult.IDENTITY_MISMATCH
            }
            if (currentSession.sessionToken != sessionToken) {
                logError(TAG, "Rollback aborted: Token mismatch for [$ruleId/$occurrenceId].")
                return LiveMissionCommandResult.TOKEN_MISMATCH
            }
            
            if (currentSession.state != expectedFailedState || currentSession.missionPhase != expectedFailedPhase) {
                logError(TAG, "Rollback aborted: Current state/phase (${currentSession.state}/${currentSession.missionPhase}) does not match expected failed transition ($expectedFailedState/$expectedFailedPhase).")
                return LiveMissionCommandResult.CONSISTENCY_FAILURE
            }
            
            if (store.saveSession(previousSession)) {
                logInfo(TAG, "Successfully rolled back session to ${previousSession.state} for [$ruleId/$occurrenceId].")
                return LiveMissionCommandResult.TRANSITIONED
            } else {
                logError(TAG, "Persistence failed during rollback. Persisted/runtime state may require manual recovery.")
                return LiveMissionCommandResult.CONSISTENCY_FAILURE
            }
        }
    }

    fun beginMission(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String
    ): CoordinatorTransitionResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val currentSession = store.readSession()
            val now = timeProvider()

            if (currentSession == null) {
                logWarn(TAG, "beginMission: No session exists.")
                return CoordinatorTransitionResult(LiveMissionCommandResult.NO_SESSION)
            }

            if (currentSession.ruleId != ruleId || currentSession.occurrenceId != occurrenceId) {
                logWarn(TAG, "beginMission: Identity mismatch. Expected [${currentSession.ruleId}/${currentSession.occurrenceId}], got [$ruleId/$occurrenceId].")
                return CoordinatorTransitionResult(LiveMissionCommandResult.IDENTITY_MISMATCH, currentSession)
            }

            if (currentSession.sessionToken != sessionToken) {
                logWarn(TAG, "beginMission: Token mismatch.")
                return CoordinatorTransitionResult(LiveMissionCommandResult.TOKEN_MISMATCH, currentSession)
            }

            if (currentSession.state == AlarmMissionState.MISSION_MUTED && currentSession.missionPhase == MissionPhase.CHALLENGE) {
                logInfo(TAG, "beginMission: Already in state.")
                return CoordinatorTransitionResult(LiveMissionCommandResult.ALREADY_IN_STATE, currentSession)
            }

            if (currentSession.state.isTerminal()) {
                logWarn(TAG, "beginMission: Invalid state (already terminal).")
                return CoordinatorTransitionResult(LiveMissionCommandResult.INVALID_STATE, currentSession)
            }

            if (currentSession.state != AlarmMissionState.RINGING) {
                logWarn(TAG, "beginMission: Invalid state ${currentSession.state}. Only valid from RINGING.")
                return CoordinatorTransitionResult(LiveMissionCommandResult.INVALID_STATE, currentSession)
            }

            if (currentSession.missionInactivityTimeoutSeconds <= 0) {
                logWarn(TAG, "beginMission: Invalid configuration. Timeout is ${currentSession.missionInactivityTimeoutSeconds}.")
                return CoordinatorTransitionResult(LiveMissionCommandResult.INVALID_CONFIGURATION, currentSession)
            }

            val updated = currentSession.copy(
                state = AlarmMissionState.MISSION_MUTED,
                missionPhase = MissionPhase.CHALLENGE,
                updatedAtMillis = now,
                lastMissionActivityAtMillis = now,
                muteDeadlineAtMillis = now + (currentSession.missionInactivityTimeoutSeconds * 1000L)
            )

            if (store.saveSession(updated)) {
                logInfo(TAG, "beginMission: Transitioned [$ruleId/$occurrenceId] to MISSION_MUTED/CHALLENGE.")
                return CoordinatorTransitionResult(LiveMissionCommandResult.TRANSITIONED, currentSession)
            }

            logError(TAG, "beginMission: Persistence failed.")
            return CoordinatorTransitionResult(LiveMissionCommandResult.PERSISTENCE_FAILED, currentSession)
        }
    }

    fun enterWakeUpDua(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String,
        missionProgress: Int,
        missionSnapshot: String?
    ): CoordinatorTransitionResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val currentSession = store.readSession()
            val now = timeProvider()

            if (currentSession == null) {
                logWarn(TAG, "enterWakeUpDua: No session exists.")
                return CoordinatorTransitionResult(LiveMissionCommandResult.NO_SESSION)
            }

            if (currentSession.ruleId != ruleId || currentSession.occurrenceId != occurrenceId) {
                logWarn(TAG, "enterWakeUpDua: Identity mismatch. Expected [${currentSession.ruleId}/${currentSession.occurrenceId}], got [$ruleId/$occurrenceId].")
                return CoordinatorTransitionResult(LiveMissionCommandResult.IDENTITY_MISMATCH, currentSession)
            }

            if (currentSession.sessionToken != sessionToken) {
                logWarn(TAG, "enterWakeUpDua: Token mismatch.")
                return CoordinatorTransitionResult(LiveMissionCommandResult.TOKEN_MISMATCH, currentSession)
            }

            if (currentSession.state == AlarmMissionState.DUA_MUTED && currentSession.missionPhase == MissionPhase.WAKE_UP_DUA) {
                logInfo(TAG, "enterWakeUpDua: Already in state.")
                return CoordinatorTransitionResult(LiveMissionCommandResult.ALREADY_IN_STATE, currentSession)
            }
            
            if (currentSession.state.isTerminal()) {
                logWarn(TAG, "enterWakeUpDua: Invalid state (already terminal).")
                return CoordinatorTransitionResult(LiveMissionCommandResult.INVALID_STATE, currentSession)
            }

            if ((currentSession.state != AlarmMissionState.MISSION_MUTED && currentSession.state != AlarmMissionState.MISSION_RINGING) || currentSession.missionPhase != MissionPhase.CHALLENGE) {
                logWarn(TAG, "enterWakeUpDua: Invalid state/phase combination (${currentSession.state}/${currentSession.missionPhase}).")
                return CoordinatorTransitionResult(LiveMissionCommandResult.INVALID_STATE, currentSession)
            }

            if (currentSession.missionInactivityTimeoutSeconds <= 0) {
                logWarn(TAG, "enterWakeUpDua: Invalid configuration. Timeout is ${currentSession.missionInactivityTimeoutSeconds}.")
                return CoordinatorTransitionResult(LiveMissionCommandResult.INVALID_CONFIGURATION, currentSession)
            }

            val updated = currentSession.copy(
                state = AlarmMissionState.DUA_MUTED,
                missionPhase = MissionPhase.WAKE_UP_DUA,
                missionProgress = missionProgress,
                missionSnapshot = missionSnapshot,
                updatedAtMillis = now,
                lastMissionActivityAtMillis = now,
                muteDeadlineAtMillis = now + (currentSession.missionInactivityTimeoutSeconds * 1000L)
            )

            if (store.saveSession(updated)) {
                logInfo(TAG, "enterWakeUpDua: Transitioned [$ruleId/$occurrenceId] to DUA_MUTED/WAKE_UP_DUA.")
                return CoordinatorTransitionResult(LiveMissionCommandResult.TRANSITIONED, currentSession)
            }

            logError(TAG, "enterWakeUpDua: Persistence failed.")
            return CoordinatorTransitionResult(LiveMissionCommandResult.PERSISTENCE_FAILED, currentSession)
        }
    }

    fun completeMissionAndDismiss(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String
    ): LiveMissionCommandResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val currentSession = store.readSession()
            val now = timeProvider()

            if (currentSession == null) {
                logWarn(TAG, "completeMissionAndDismiss: No session exists.")
                return LiveMissionCommandResult.NO_SESSION
            }

            if (currentSession.ruleId != ruleId || currentSession.occurrenceId != occurrenceId) {
                logWarn(TAG, "completeMissionAndDismiss: Identity mismatch. Expected [${currentSession.ruleId}/${currentSession.occurrenceId}], got [$ruleId/$occurrenceId].")
                return LiveMissionCommandResult.IDENTITY_MISMATCH
            }

            if (currentSession.sessionToken != sessionToken) {
                logWarn(TAG, "completeMissionAndDismiss: Token mismatch.")
                return LiveMissionCommandResult.TOKEN_MISMATCH
            }
            
            if (currentSession.state == AlarmMissionState.DISMISSED) {
                logInfo(TAG, "completeMissionAndDismiss: Already dismissed.")
                return LiveMissionCommandResult.ALREADY_IN_STATE
            }
            
            if (currentSession.state.isTerminal()) {
                logWarn(TAG, "completeMissionAndDismiss: Invalid state (already terminal as ${currentSession.state}).")
                return LiveMissionCommandResult.INVALID_STATE
            }

            if ((currentSession.state != AlarmMissionState.DUA_MUTED && currentSession.state != AlarmMissionState.DUA_RINGING) || currentSession.missionPhase != MissionPhase.WAKE_UP_DUA) {
                logWarn(TAG, "completeMissionAndDismiss: Invalid state/phase combination (${currentSession.state}/${currentSession.missionPhase}).")
                return LiveMissionCommandResult.INVALID_STATE
            }

            val updated = currentSession.copy(
                state = AlarmMissionState.DISMISSED,
                muteDeadlineAtMillis = null,
                updatedAtMillis = now,
                lastMissionActivityAtMillis = now
            )

            if (store.saveSession(updated)) {
                logInfo(TAG, "completeMissionAndDismiss: Transitioned [$ruleId/$occurrenceId] to DISMISSED.")
                return LiveMissionCommandResult.TRANSITIONED
            }

            logError(TAG, "completeMissionAndDismiss: Persistence failed.")
            return LiveMissionCommandResult.PERSISTENCE_FAILED
        }
    }

    fun recordMissionActivity(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String,
        expectedPhase: MissionPhase,
        missionProgress: Int,
        missionSnapshot: String?
    ): MissionActivityTransitionResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val currentSession = store.readSession()
            val now = timeProvider()

            if (currentSession == null) {
                logWarn(TAG, "recordMissionActivity: No session exists.")
                return MissionActivityTransitionResult(MissionActivityResult.NO_SESSION)
            }

            if (currentSession.ruleId != ruleId || currentSession.occurrenceId != occurrenceId) {
                logWarn(TAG, "recordMissionActivity: Identity mismatch.")
                return MissionActivityTransitionResult(MissionActivityResult.IDENTITY_MISMATCH)
            }

            if (currentSession.sessionToken != sessionToken) {
                logWarn(TAG, "recordMissionActivity: Token mismatch.")
                return MissionActivityTransitionResult(MissionActivityResult.TOKEN_MISMATCH)
            }

            if (currentSession.state.isTerminal()) {
                logInfo(TAG, "recordMissionActivity: Already terminal.")
                return MissionActivityTransitionResult(MissionActivityResult.ALREADY_TERMINAL)
            }

            if (currentSession.missionPhase != expectedPhase) {
                logWarn(TAG, "recordMissionActivity: Phase mismatch. Expected $expectedPhase but got ${currentSession.missionPhase}.")
                return MissionActivityTransitionResult(MissionActivityResult.INVALID_STATE)
            }

            if (currentSession.missionInactivityTimeoutSeconds <= 0) {
                logWarn(TAG, "recordMissionActivity: Invalid timeout (${currentSession.missionInactivityTimeoutSeconds}).")
                return MissionActivityTransitionResult(MissionActivityResult.INVALID_STATE)
            }

            if (missionProgress < 0) {
                logWarn(TAG, "recordMissionActivity: Invalid progress ($missionProgress).")
                return MissionActivityTransitionResult(MissionActivityResult.INVALID_STATE)
            }

            val maxTarget = currentSession.missionTarget ?: 1
            if (currentSession.missionType == "typing" && missionProgress > 100) {
                logWarn(TAG, "recordMissionActivity: Invalid typing progress ($missionProgress > 100).")
                return MissionActivityTransitionResult(MissionActivityResult.INVALID_STATE)
            } else if (currentSession.missionType != "typing" && missionProgress > maxTarget) {
                logWarn(TAG, "recordMissionActivity: Invalid progress ($missionProgress > target $maxTarget).")
                return MissionActivityTransitionResult(MissionActivityResult.INVALID_STATE)
            }

            val newState = when (currentSession.state) {
                AlarmMissionState.MISSION_RINGING, AlarmMissionState.MISSION_MUTED -> {
                    if (expectedPhase != MissionPhase.CHALLENGE) return MissionActivityTransitionResult(MissionActivityResult.INVALID_STATE)
                    AlarmMissionState.MISSION_MUTED
                }
                AlarmMissionState.DUA_RINGING, AlarmMissionState.DUA_MUTED -> {
                    if (expectedPhase != MissionPhase.WAKE_UP_DUA) return MissionActivityTransitionResult(MissionActivityResult.INVALID_STATE)
                    AlarmMissionState.DUA_MUTED
                }
                else -> {
                    logWarn(TAG, "recordMissionActivity: Invalid state (${currentSession.state}). Only mission/dua states allow activity recording.")
                    return MissionActivityTransitionResult(MissionActivityResult.INVALID_STATE)
                }
            }

            val updated = currentSession.copy(
                state = newState,
                missionProgress = missionProgress,
                missionSnapshot = missionSnapshot ?: currentSession.missionSnapshot,
                lastMissionActivityAtMillis = now,
                muteDeadlineAtMillis = now + (currentSession.missionInactivityTimeoutSeconds * 1000L),
                updatedAtMillis = now
            )

            if (store.saveSession(updated)) {
                logInfo(TAG, "recordMissionActivity: Recorded activity for [$ruleId/$occurrenceId].")
                return MissionActivityTransitionResult(MissionActivityResult.RECORDED, currentSession, updated)
            }

            logError(TAG, "recordMissionActivity: Persistence failed.")
            return MissionActivityTransitionResult(MissionActivityResult.PERSISTENCE_FAILED)
        }
    }

    fun expireMissionInactivity(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String,
        expectedDeadlineAtMillis: Long
    ): WatchdogExpiryTransitionResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val currentSession = store.readSession()
            val now = timeProvider()

            if (currentSession == null) {
                logWarn(TAG, "expireMissionInactivity: No session exists.")
                return WatchdogExpiryTransitionResult(WatchdogExpiryResult.NO_SESSION, null)
            }

            val snapshot = AlarmMissionSessionSnapshot(
                ruleId = currentSession.ruleId,
                occurrenceId = currentSession.occurrenceId,
                sessionToken = currentSession.sessionToken,
                state = currentSession.state,
                missionPhase = currentSession.missionPhase,
                missionProgress = currentSession.missionProgress,
                missionSnapshot = currentSession.missionSnapshot,
                timeoutSeconds = currentSession.missionInactivityTimeoutSeconds,
                muteDeadlineAtMillis = currentSession.muteDeadlineAtMillis
            )

            if (currentSession.ruleId != ruleId || currentSession.occurrenceId != occurrenceId) {
                logWarn(TAG, "expireMissionInactivity: Identity mismatch.")
                return WatchdogExpiryTransitionResult(WatchdogExpiryResult.IDENTITY_MISMATCH, snapshot)
            }

            if (currentSession.sessionToken != sessionToken) {
                logWarn(TAG, "expireMissionInactivity: Token mismatch.")
                return WatchdogExpiryTransitionResult(WatchdogExpiryResult.IDENTITY_MISMATCH, snapshot)
            }

            if (currentSession.state.isTerminal()) {
                logInfo(TAG, "expireMissionInactivity: Already terminal.")
                return WatchdogExpiryTransitionResult(WatchdogExpiryResult.ALREADY_TERMINAL, snapshot)
            }

            val persistedDeadline = currentSession.muteDeadlineAtMillis
            if (persistedDeadline == null) {
                logWarn(TAG, "expireMissionInactivity: Missing deadline.")
                return WatchdogExpiryTransitionResult(WatchdogExpiryResult.MISSING_DEADLINE, snapshot)
            }

            if (persistedDeadline != expectedDeadlineAtMillis) {
                logWarn(TAG, "expireMissionInactivity: Stale deadline. Expected $expectedDeadlineAtMillis but got $persistedDeadline.")
                return WatchdogExpiryTransitionResult(WatchdogExpiryResult.STALE_DEADLINE_IGNORED, snapshot)
            }

            if (now < persistedDeadline) {
                logWarn(TAG, "expireMissionInactivity: Early callback. Now=$now, Deadline=$persistedDeadline.")
                return WatchdogExpiryTransitionResult(WatchdogExpiryResult.EARLY_CALLBACK_IGNORED, snapshot)
            }

            val nextState = when {
                currentSession.state == AlarmMissionState.MISSION_MUTED && currentSession.missionPhase == MissionPhase.CHALLENGE -> AlarmMissionState.MISSION_RINGING
                currentSession.state == AlarmMissionState.DUA_MUTED && currentSession.missionPhase == MissionPhase.WAKE_UP_DUA -> AlarmMissionState.DUA_RINGING
                else -> {
                    logWarn(TAG, "expireMissionInactivity: Invalid session ($currentSession.state/$currentSession.missionPhase).")
                    return WatchdogExpiryTransitionResult(WatchdogExpiryResult.INVALID_SESSION_FAIL_SAFE, snapshot)
                }
            }

            val updated = currentSession.copy(
                state = nextState,
                muteDeadlineAtMillis = null,
                updatedAtMillis = now
            )

            if (store.saveSession(updated)) {
                val updatedSnapshot = snapshot.copy(state = nextState, muteDeadlineAtMillis = null)
                logInfo(TAG, "expireMissionInactivity: Transitioned [$ruleId/$occurrenceId] from ${currentSession.state} to $nextState.")
                val res = if (nextState == AlarmMissionState.MISSION_RINGING) WatchdogExpiryResult.EXPIRED_TO_MISSION_RINGING else WatchdogExpiryResult.EXPIRED_TO_DUA_RINGING
                return WatchdogExpiryTransitionResult(res, updatedSnapshot)
            }

            logError(TAG, "expireMissionInactivity: Persistence failed.")
            return WatchdogExpiryTransitionResult(WatchdogExpiryResult.PERSISTENCE_FAILED, snapshot)
        }
    }

    fun getActiveSessionMap(context: Context?): Map<String, Any?>? {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val session = store.readSession() ?: return null

            if (!session.hasIncompleteMission()) {
                return null
            }

            return mapOf(
                "ruleId" to session.ruleId,
                "occurrenceId" to session.occurrenceId,
                "sessionToken" to session.sessionToken,
                "missionRequired" to session.missionRequired,
                "missionType" to session.missionType,
                "missionTarget" to session.missionTarget,
                "missionDhikrText" to session.missionDhikrText,
                "missionProgress" to session.missionProgress,
                "missionSnapshot" to session.missionSnapshot,
                "missionPhase" to session.missionPhase.name,
                "state" to session.state.name,
                "lastMissionActivityAtMillis" to session.lastMissionActivityAtMillis,
                "muteDeadlineAtMillis" to session.muteDeadlineAtMillis,
                "snoozeAllowed" to session.snoozeAllowed,
                "snoozeCount" to session.snoozeCount,
                "maxSnoozeCount" to session.maxSnoozeCount,
                "createdAtMillis" to session.createdAtMillis,
                "updatedAtMillis" to session.updatedAtMillis
            )
        }
    }

    fun getProtectionSnapshot(context: Context?): SessionProtectionSnapshot? {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val session = store.readSession() ?: return null

            return SessionProtectionSnapshot(
                ruleId = session.ruleId,
                occurrenceId = session.occurrenceId,
                missionRequired = session.missionRequired,
                state = session.state,
                snoozeAllowed = session.snoozeAllowed
            )
        }
    }

    fun getRestoreSnapshot(context: Context?): AlarmMissionSessionSnapshot? {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val session = store.readSession() ?: return null

            return AlarmMissionSessionSnapshot(
                ruleId = session.ruleId,
                occurrenceId = session.occurrenceId,
                sessionToken = session.sessionToken,
                state = session.state,
                missionPhase = session.missionPhase,
                missionProgress = session.missionProgress,
                missionSnapshot = session.missionSnapshot,
                timeoutSeconds = session.missionInactivityTimeoutSeconds,
                muteDeadlineAtMillis = session.muteDeadlineAtMillis
            )
        }
    }

    fun recoverMissingDeadline(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String
    ): WatchdogExpiryTransitionResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val currentSession = store.readSession()
            val now = timeProvider()

            if (currentSession == null) return WatchdogExpiryTransitionResult(WatchdogExpiryResult.NO_SESSION, null)
            
            val snapshot = AlarmMissionSessionSnapshot(
                ruleId = currentSession.ruleId,
                occurrenceId = currentSession.occurrenceId,
                sessionToken = currentSession.sessionToken,
                state = currentSession.state,
                missionPhase = currentSession.missionPhase,
                missionProgress = currentSession.missionProgress,
                missionSnapshot = currentSession.missionSnapshot,
                timeoutSeconds = currentSession.missionInactivityTimeoutSeconds,
                muteDeadlineAtMillis = currentSession.muteDeadlineAtMillis
            )
            
            if (currentSession.ruleId != ruleId || currentSession.occurrenceId != occurrenceId) return WatchdogExpiryTransitionResult(WatchdogExpiryResult.IDENTITY_MISMATCH, snapshot)
            if (currentSession.sessionToken != sessionToken) return WatchdogExpiryTransitionResult(WatchdogExpiryResult.IDENTITY_MISMATCH, snapshot)

            if (currentSession.state.isTerminal()) return WatchdogExpiryTransitionResult(WatchdogExpiryResult.ALREADY_TERMINAL, snapshot)
            if (currentSession.muteDeadlineAtMillis != null && currentSession.muteDeadlineAtMillis > now) {
                return WatchdogExpiryTransitionResult(WatchdogExpiryResult.SESSION_ALREADY_CHANGED, snapshot)
            }

            val nextState = when {
                currentSession.state == AlarmMissionState.MISSION_MUTED && currentSession.missionPhase == MissionPhase.CHALLENGE -> AlarmMissionState.MISSION_RINGING
                currentSession.state == AlarmMissionState.DUA_MUTED && currentSession.missionPhase == MissionPhase.WAKE_UP_DUA -> AlarmMissionState.DUA_RINGING
                else -> return WatchdogExpiryTransitionResult(WatchdogExpiryResult.INVALID_SESSION_FAIL_SAFE, snapshot)
            }

            val updated = currentSession.copy(
                state = nextState,
                muteDeadlineAtMillis = null,
                updatedAtMillis = now
            )

            if (store.saveSession(updated)) {
                val updatedSnapshot = snapshot.copy(state = nextState, muteDeadlineAtMillis = null)
                logInfo(TAG, "recoverMissingDeadline: Transitioned to $nextState.")
                val res = if (nextState == AlarmMissionState.MISSION_RINGING) WatchdogExpiryResult.EXPIRED_TO_MISSION_RINGING else WatchdogExpiryResult.EXPIRED_TO_DUA_RINGING
                return WatchdogExpiryTransitionResult(res, updatedSnapshot)
            }
            return WatchdogExpiryTransitionResult(WatchdogExpiryResult.PERSISTENCE_FAILED, snapshot)
        }
    }

    fun rollbackActivityTransition(
        context: Context?,
        expectedRuleId: String,
        expectedOccurrenceId: String,
        expectedSessionToken: String,
        expectedState: AlarmMissionState,
        expectedPhase: MissionPhase,
        expectedDeadlineAtMillis: Long?,
        previousSession: AlarmMissionSession
    ): LiveMissionCommandResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val currentSession = store.readSession()
            
            if (currentSession == null) return LiveMissionCommandResult.NO_SESSION
            if (currentSession.ruleId != expectedRuleId || currentSession.occurrenceId != expectedOccurrenceId) return LiveMissionCommandResult.IDENTITY_MISMATCH
            if (currentSession.sessionToken != expectedSessionToken) return LiveMissionCommandResult.TOKEN_MISMATCH
            
            if (currentSession.state != expectedState || currentSession.missionPhase != expectedPhase || currentSession.muteDeadlineAtMillis != expectedDeadlineAtMillis) {
                return LiveMissionCommandResult.INVALID_STATE
            }
            
            if (store.saveSession(previousSession)) {
                logInfo(TAG, "Successfully rolled back activity transition for [$expectedRuleId/$expectedOccurrenceId].")
                return LiveMissionCommandResult.TRANSITIONED
            } else {
                logError(TAG, "Persistence failed during rollback.")
                return LiveMissionCommandResult.CONSISTENCY_FAILURE
            }
        }
    }

    fun handleMissionUiHidden(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String,
        expectedPhase: MissionPhase
    ): MissionUiVisibilityTransitionResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val currentSession = store.readSession()
            val now = timeProvider()

            if (currentSession == null) {
                logInfo(TAG, "handleMissionUiHidden: No session exists for [$ruleId/$occurrenceId].")
                return MissionUiVisibilityTransitionResult.NO_SESSION
            }

            if (currentSession.ruleId != ruleId || currentSession.occurrenceId != occurrenceId) {
                logInfo(TAG, "handleMissionUiHidden: Identity mismatch. Expected [${currentSession.ruleId}/${currentSession.occurrenceId}], got [$ruleId/$occurrenceId].")
                return MissionUiVisibilityTransitionResult.IDENTITY_MISMATCH
            }

            if (currentSession.sessionToken != sessionToken) {
                logWarn(TAG, "handleMissionUiHidden: Token mismatch.")
                return MissionUiVisibilityTransitionResult.TOKEN_MISMATCH
            }

            if (currentSession.state.isTerminal()) {
                logInfo(TAG, "handleMissionUiHidden: Session is already terminal (${currentSession.state}).")
                return MissionUiVisibilityTransitionResult.ALREADY_TERMINAL
            }

            if (currentSession.missionPhase != expectedPhase) {
                logWarn(TAG, "handleMissionUiHidden: Phase mismatch. Expected $expectedPhase, got ${currentSession.missionPhase}.")
                return MissionUiVisibilityTransitionResult.INVALID_PHASE
            }

            if (currentSession.state == AlarmMissionState.MISSION_RINGING || currentSession.state == AlarmMissionState.DUA_RINGING) {
                logInfo(TAG, "handleMissionUiHidden: Already ringing (${currentSession.state}).")
                return MissionUiVisibilityTransitionResult.ALREADY_RINGING
            }

            val nextState = when {
                currentSession.state == AlarmMissionState.MISSION_MUTED && currentSession.missionPhase == MissionPhase.CHALLENGE -> AlarmMissionState.MISSION_RINGING
                currentSession.state == AlarmMissionState.DUA_MUTED && currentSession.missionPhase == MissionPhase.WAKE_UP_DUA -> AlarmMissionState.DUA_RINGING
                else -> {
                    logWarn(TAG, "handleMissionUiHidden: Invalid state for hidden transition (${currentSession.state}).")
                    return MissionUiVisibilityTransitionResult.ALREADY_RINGING // or INVALID_PHASE depending on how we treat it, falling back to safe defaults
                }
            }

            val updated = currentSession.copy(
                state = nextState,
                muteDeadlineAtMillis = null,
                updatedAtMillis = now
            )

            if (store.saveSession(updated)) {
                logInfo(TAG, "handleMissionUiHidden: Transitioned [$ruleId/$occurrenceId] to $nextState.")
                return if (nextState == AlarmMissionState.MISSION_RINGING) {
                    MissionUiVisibilityTransitionResult.TRANSITIONED_TO_MISSION_RINGING
                } else {
                    MissionUiVisibilityTransitionResult.TRANSITIONED_TO_DUA_RINGING
                }
            }

            logError(TAG, "handleMissionUiHidden: Persistence failed.")
            return MissionUiVisibilityTransitionResult.PERSISTENCE_FAILED
        }
    }
}
