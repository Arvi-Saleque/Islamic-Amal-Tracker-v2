package com.amaltracker.app

import android.content.Context
import android.util.Log
import androidx.annotation.VisibleForTesting







sealed class SessionFiredResult {
    data class CREATED_NEW(val payload: StrongAlarmPayload, val claimToken: String) : SessionFiredResult()
    object RESTORED_SAME_OCCURRENCE : SessionFiredResult()
    object QUEUED_AS_PENDING : SessionFiredResult()
    object DUPLICATE_PENDING_IGNORED : SessionFiredResult()
    object TERMINAL_SAME_OCCURRENCE_IGNORED : SessionFiredResult()
    object NON_MISSION_IGNORED : SessionFiredResult()
    object PERSISTENCE_FAILED : SessionFiredResult()
}

data class SnoozeSessionTransitionResult(
    val status: SessionTerminalResult,
    val previousSession: AlarmMissionSession?,
    val handoff: AlarmTerminalHandoffResult? = null
)

data class AlarmTerminalHandoffResult(
    val terminalStatus: SessionTerminalResult,
    val nextOccurrenceActivated: Boolean,
    val nextPayload: StrongAlarmPayload?,
    val claimToken: String?,
    val claimedRuleId: String?,
    val claimedOccurrenceId: String?,
    val serviceShouldStop: Boolean
)

data class LiveMissionTerminalResult(
    val status: LiveMissionCommandResult,
    val handoff: AlarmTerminalHandoffResult? = null
)



enum class MissionUiVisibilityTransitionResult { NO_SESSION, IDENTITY_MISMATCH, TOKEN_MISMATCH, ALREADY_TERMINAL, INVALID_PHASE, ALREADY_RINGING, TRANSITIONED_TO_MISSION_RINGING, TRANSITIONED_TO_DUA_RINGING, PERSISTENCE_FAILED }

object AlarmMissionSessionCoordinator {
    private const val TAG = "AlarmMissionSessionCoordinator"
    private val COORDINATOR_LOCK = Any()

    @VisibleForTesting
    internal var storeFactory: (Context?) -> AlarmMissionSessionStore = { AlarmMissionSessionStore.create(it!!) }

    @VisibleForTesting
    internal var ledgerFactory: (Context?) -> TerminalOccurrenceLedger = { TerminalOccurrenceLedger.create(it!!) }

    @VisibleForTesting
    internal var queueFactory: (Context?) -> PendingAlarmQueue = { PendingAlarmQueue.create(it!!) }

    @VisibleForTesting
    internal var timeProvider: () -> Long = System::currentTimeMillis

    @VisibleForTesting
    internal var logInfo: (String, String) -> Unit = { tag, msg -> Log.i(tag, msg) }
    @VisibleForTesting
    internal var logWarn: (String, String) -> Unit = { tag, msg -> Log.w(tag, msg) }
    @VisibleForTesting
    internal var logError: (String, String) -> Unit = { tag, msg -> Log.e(tag, msg) }


    fun pumpQueue(context: Context?, serviceInstanceId: String): SessionFiredResult? {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val queue = queueFactory(context)
            val ledger = ledgerFactory(context)
            val now = timeProvider()

            val currentSession = store.readSession()
            if (currentSession != null) {
                val activeServiceId = AlarmForegroundService.activeInstance?.serviceInstanceId
                val isOwnedByActiveService = activeServiceId != null && currentSession.serviceInstanceId == activeServiceId
                val isProcessDead = currentSession.serviceInstanceId != serviceInstanceId && !isOwnedByActiveService
                val isStale = isProcessDead || currentSession.isHeartbeatStale(now, 30_000L)
                if (isStale) {
                    logInfo(TAG, "pumpQueue: Session [${currentSession.ruleId}/${currentSession.occurrenceId}] is STALE. Marking terminal.")
                    val staleSession = currentSession.copy(state = AlarmMissionState.STALE, updatedAtMillis = now)
                    store.saveSession(staleSession)
                    ledger.recordTerminalState(currentSession.ruleId, currentSession.occurrenceId, TerminalOccurrenceState.STALE, now)
                } else if (!currentSession.state.isTerminal()) {
                    logInfo(TAG, "pumpQueue: Active session exists. Doing nothing.")
                    return null
                }
            }

            queue.recoverExpiredClaims(now)

            val claimToken = java.util.UUID.randomUUID().toString()
            val oldest = queue.claimNextPending(claimToken, now) { r, o -> ledger.isTerminal(r, o) }
            if (oldest != null) {
                val newSession = AlarmMissionSession(
                    ruleId = oldest.payload.ruleId,
                    occurrenceId = oldest.payload.occurrenceId,
                    sessionToken = java.util.UUID.randomUUID().toString(),
                    missionRequired = oldest.payload.missionRequired,
                    missionType = oldest.payload.missionType,
                    missionTarget = oldest.payload.missionTarget,
                    missionDhikrText = oldest.payload.missionDhikrText,
                    missionInactivityTimeoutSeconds = oldest.payload.missionInactivityTimeoutSeconds,
                    missionProgress = 0,
                    missionSnapshot = null,
                    missionPhase = MissionPhase.NONE,
                    state = AlarmMissionState.RINGING,
                    lastMissionActivityAtMillis = now,
                    muteDeadlineAtMillis = null,
                    snoozeAllowed = oldest.payload.snoozeAllowed,
                    snoozeCount = 0,
                    maxSnoozeCount = oldest.payload.maxSnoozeCount,
                    createdAtMillis = now,
                    updatedAtMillis = now,
                    lastHeartbeatAtMillis = 0L,
                    serviceInstanceId = serviceInstanceId,
                    serviceOwnershipEstablishedAtMillis = now
                )

                if (!store.saveSession(newSession)) {
                    queue.releaseClaim(oldest.ruleId, oldest.occurrenceId, claimToken, now)
                    return SessionFiredResult.PERSISTENCE_FAILED
                }
                return SessionFiredResult.CREATED_NEW(oldest.payload, claimToken)
            }
            return null
        }
    }

    fun onAlarmFired(context: Context?, payload: StrongAlarmPayload, serviceInstanceId: String = ""): SessionFiredResult {
        if (!payload.missionRequired) return SessionFiredResult.NON_MISSION_IGNORED

        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val queue = queueFactory(context)
            val ledger = ledgerFactory(context)
            val now = timeProvider()

            if (ledger.isTerminal(payload.ruleId, payload.occurrenceId)) {
                logInfo(TAG, "onAlarmFired: Duplicate broadcast for terminal occurrence ${payload.occurrenceId}. Ignored.")
                return SessionFiredResult.TERMINAL_SAME_OCCURRENCE_IGNORED
            }

            val currentSession = store.readSession()
            if (currentSession != null) {
                val isSameOccurrence = currentSession.ruleId == payload.ruleId && currentSession.occurrenceId == payload.occurrenceId
                if (isSameOccurrence) {
                    if (currentSession.state.isTerminal()) {
                        logInfo(TAG, "Same terminal occurrence [${payload.ruleId}/${payload.occurrenceId}] ignored.")
                        ledger.recordTerminalState(currentSession.ruleId, currentSession.occurrenceId, TerminalOccurrenceState.valueOf(currentSession.state.name), now)
                        return SessionFiredResult.TERMINAL_SAME_OCCURRENCE_IGNORED
                    }

                    val updatedSession = currentSession.copy(
                        missionType = payload.missionType ?: currentSession.missionType,
                        missionTarget = payload.missionTarget ?: currentSession.missionTarget,
                        missionDhikrText = payload.missionDhikrText ?: currentSession.missionDhikrText,
                        snoozeAllowed = payload.snoozeAllowed,
                        maxSnoozeCount = payload.maxSnoozeCount
                    )

                    var didChange = updatedSession != currentSession
                    val finalSession = if (didChange || currentSession.serviceInstanceId != serviceInstanceId) {
                        updatedSession.copy(
                            updatedAtMillis = now,
                            serviceInstanceId = serviceInstanceId,
                            serviceOwnershipEstablishedAtMillis = now
                        )
                    } else updatedSession

                    if (finalSession !== currentSession) {
                        if (!store.saveSession(finalSession)) return SessionFiredResult.PERSISTENCE_FAILED
                    }
                    return SessionFiredResult.RESTORED_SAME_OCCURRENCE
                }

                val activeServiceId = AlarmForegroundService.activeInstance?.serviceInstanceId
                val isOwnedByActiveService =
                    activeServiceId != null && currentSession.serviceInstanceId == activeServiceId
                val isProcessDead =
                    currentSession.serviceInstanceId != serviceInstanceId && !isOwnedByActiveService
                val isStale = isProcessDead || currentSession.isHeartbeatStale(now, 30_000L) // 30s lease timeout
                if (isStale) {
                    logInfo(TAG, "Session [${currentSession.ruleId}/${currentSession.occurrenceId}] is STALE. Marking terminal.")
                    val staleSession = currentSession.copy(state = AlarmMissionState.STALE, updatedAtMillis = now)
                    store.saveSession(staleSession)
                    ledger.recordTerminalState(currentSession.ruleId, currentSession.occurrenceId, TerminalOccurrenceState.STALE, now)
                } else if (!currentSession.state.isTerminal()) {
                    queue.enqueue(payload, payload.triggerAtMillis, now) { r, o -> ledger.isTerminal(r, o) }
                    return SessionFiredResult.QUEUED_AS_PENDING
                }
            }

            queue.recoverExpiredClaims(now)
            queue.enqueue(payload, payload.triggerAtMillis, now) { r, o -> ledger.isTerminal(r, o) }

            val claimToken = java.util.UUID.randomUUID().toString()
            val oldest = queue.claimNextPending(claimToken, now) { r, o -> ledger.isTerminal(r, o) }
            if (oldest != null) {
                val newSession = AlarmMissionSession(
                    ruleId = oldest.payload.ruleId,
                    occurrenceId = oldest.payload.occurrenceId,
                    sessionToken = java.util.UUID.randomUUID().toString(),
                    missionRequired = oldest.payload.missionRequired,
                    missionType = oldest.payload.missionType,
                    missionTarget = oldest.payload.missionTarget,
                    missionDhikrText = oldest.payload.missionDhikrText,
                    missionInactivityTimeoutSeconds = oldest.payload.missionInactivityTimeoutSeconds,
                    missionProgress = 0,
                    missionSnapshot = null,
                    missionPhase = MissionPhase.NONE,
                    state = AlarmMissionState.RINGING,
                    lastMissionActivityAtMillis = now,
                    muteDeadlineAtMillis = null,
                    snoozeAllowed = oldest.payload.snoozeAllowed,
                    snoozeCount = 0,
                    maxSnoozeCount = oldest.payload.maxSnoozeCount,
                    createdAtMillis = now,
                    updatedAtMillis = now,
                    lastHeartbeatAtMillis = 0L,
                    serviceInstanceId = serviceInstanceId,
                    serviceOwnershipEstablishedAtMillis = now
                )

                if (!store.saveSession(newSession)) {
                    queue.releaseClaim(oldest.ruleId, oldest.occurrenceId, claimToken, now)
                    return SessionFiredResult.PERSISTENCE_FAILED
                }
                return SessionFiredResult.CREATED_NEW(oldest.payload, claimToken)
            }
            return SessionFiredResult.DUPLICATE_PENDING_IGNORED
        }
    }

    fun performTerminalHandoff(context: Context?, terminalState: AlarmMissionState, currentSession: AlarmMissionSession): AlarmTerminalHandoffResult {
        val now = timeProvider()
        val store = storeFactory(context)
        val ledger = ledgerFactory(context)
        val queue = queueFactory(context)

        val ledgerState = try { TerminalOccurrenceState.valueOf(terminalState.name) } catch(e: Exception) { TerminalOccurrenceState.DISMISSED }
        ledger.recordTerminalState(currentSession.ruleId, currentSession.occurrenceId, ledgerState, now)

        queue.recoverExpiredClaims(now)
        val claimToken = java.util.UUID.randomUUID().toString()
        val nextPending = queue.claimNextPending(claimToken, now) { r, o -> ledger.isTerminal(r, o) }

        if (nextPending == null) {
            return AlarmTerminalHandoffResult(SessionTerminalResult.TRANSITIONED, false, null, null, null, null, true)
        }

        val newSession = AlarmMissionSession(
            ruleId = nextPending.payload.ruleId,
            occurrenceId = nextPending.payload.occurrenceId,
            sessionToken = java.util.UUID.randomUUID().toString(),
            missionRequired = nextPending.payload.missionRequired,
            missionType = nextPending.payload.missionType,
            missionTarget = nextPending.payload.missionTarget,
            missionDhikrText = nextPending.payload.missionDhikrText,
            missionInactivityTimeoutSeconds = nextPending.payload.missionInactivityTimeoutSeconds,
            missionProgress = 0,
            missionSnapshot = null,
            missionPhase = MissionPhase.NONE,
            state = AlarmMissionState.RINGING,
            lastMissionActivityAtMillis = now,
            muteDeadlineAtMillis = null,
            snoozeAllowed = nextPending.payload.snoozeAllowed,
            snoozeCount = 0,
            maxSnoozeCount = nextPending.payload.maxSnoozeCount,
            createdAtMillis = now,
            updatedAtMillis = now,
            lastHeartbeatAtMillis = 0L,
            serviceInstanceId = currentSession.serviceInstanceId,
            serviceOwnershipEstablishedAtMillis = now
        )

        if (store.saveSession(newSession)) {
            // Keep the queue entry CLAIMED. AlarmForegroundService will acknowledge
            // and remove it only after the next occurrence is foreground-active.
            return AlarmTerminalHandoffResult(SessionTerminalResult.TRANSITIONED, true, nextPending.payload, claimToken, nextPending.payload.ruleId, nextPending.payload.occurrenceId, false)
        } else {
            queue.releaseClaim(nextPending.payload.ruleId, nextPending.payload.occurrenceId, claimToken, now)
            return AlarmTerminalHandoffResult(SessionTerminalResult.TRANSITIONED, false, null, null, null, null, true)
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
                return SnoozeSessionTransitionResult(SessionTerminalResult.NO_SESSION, null)
            }

            if (currentSession.ruleId != ruleId || currentSession.occurrenceId != occurrenceId) {
                return SnoozeSessionTransitionResult(SessionTerminalResult.IDENTITY_MISMATCH, currentSession)
            }

            if (sessionToken != null && currentSession.sessionToken != sessionToken) {
                return SnoozeSessionTransitionResult(SessionTerminalResult.IDENTITY_MISMATCH, currentSession)
            }

            if (currentSession.state.isTerminal()) {
                return SnoozeSessionTransitionResult(SessionTerminalResult.ALREADY_TERMINAL, currentSession)
            }

            if (currentSession.state != AlarmMissionState.RINGING || currentSession.missionPhase != MissionPhase.NONE) {
                return SnoozeSessionTransitionResult(SessionTerminalResult.IDENTITY_MISMATCH, currentSession)
            }

            if (!currentSession.missionRequired || !currentSession.snoozeAllowed) {
                return SnoozeSessionTransitionResult(SessionTerminalResult.IDENTITY_MISMATCH, currentSession)
            }

            val updated = currentSession.copy(
                state = AlarmMissionState.SNOOZED,
                updatedAtMillis = now,
                muteDeadlineAtMillis = null
            )

            if (store.saveSession(updated)) {
                return SnoozeSessionTransitionResult(SessionTerminalResult.TRANSITIONED, currentSession, null)
            } else {
                return SnoozeSessionTransitionResult(SessionTerminalResult.PERSISTENCE_FAILED, currentSession, null)
            }
        }
    }

    fun markSessionDismissed(context: Context?, ruleId: String, occurrenceId: String): AlarmTerminalHandoffResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val now = timeProvider()
            val currentSession = store.readSession()

            if (currentSession == null) {
                return AlarmTerminalHandoffResult(SessionTerminalResult.NO_SESSION, false, null, null, null, null, true)
            }

            if (currentSession.ruleId != ruleId || currentSession.occurrenceId != occurrenceId) {
                return AlarmTerminalHandoffResult(SessionTerminalResult.IDENTITY_MISMATCH, false, null, null, null, null, true)
            }

            if (currentSession.state.isTerminal()) {
                return AlarmTerminalHandoffResult(SessionTerminalResult.ALREADY_TERMINAL, false, null, null, null, null, true)
            }

            val updated = currentSession.copy(
                state = AlarmMissionState.DISMISSED,
                updatedAtMillis = now,
                muteDeadlineAtMillis = null
            )

            if (store.saveSession(updated)) {
                return performTerminalHandoff(context, AlarmMissionState.DISMISSED, updated)
            } else {
                return AlarmTerminalHandoffResult(SessionTerminalResult.PERSISTENCE_FAILED, false, null, null, null, null, true)
            }
        }
    }

    fun markSessionSnoozed(context: Context?, ruleId: String, occurrenceId: String): AlarmTerminalHandoffResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val now = timeProvider()
            val currentSession = store.readSession()

            if (currentSession == null) {
                return AlarmTerminalHandoffResult(SessionTerminalResult.NO_SESSION, false, null, null, null, null, true)
            }

            if (currentSession.ruleId != ruleId || currentSession.occurrenceId != occurrenceId) {
                return AlarmTerminalHandoffResult(SessionTerminalResult.IDENTITY_MISMATCH, false, null, null, null, null, true)
            }

            if (currentSession.state.isTerminal()) {
                return AlarmTerminalHandoffResult(SessionTerminalResult.ALREADY_TERMINAL, false, null, null, null, null, true)
            }

            val updated = currentSession.copy(
                state = AlarmMissionState.SNOOZED,
                updatedAtMillis = now,
                muteDeadlineAtMillis = null
            )

            if (store.saveSession(updated)) {
                return performTerminalHandoff(context, AlarmMissionState.SNOOZED, updated)
            } else {
                return AlarmTerminalHandoffResult(SessionTerminalResult.PERSISTENCE_FAILED, false, null, null, null, null, true)
            }
        }
    }

    fun completeMissionAndDismiss(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String
    ): LiveMissionTerminalResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val now = timeProvider()
            val currentSession = store.readSession()

            if (currentSession == null) {
                return LiveMissionTerminalResult(LiveMissionCommandResult.NO_SESSION, null)
            }

            if (currentSession.ruleId != ruleId || currentSession.occurrenceId != occurrenceId) {
                return LiveMissionTerminalResult(LiveMissionCommandResult.IDENTITY_MISMATCH, null)
            }

            if (currentSession.sessionToken != sessionToken) {
                return LiveMissionTerminalResult(LiveMissionCommandResult.TOKEN_MISMATCH, null)
            }

            if (currentSession.state == AlarmMissionState.COMPLETED) {
                return LiveMissionTerminalResult(LiveMissionCommandResult.ALREADY_IN_STATE, AlarmTerminalHandoffResult(SessionTerminalResult.ALREADY_TERMINAL, false, null, null, null, null, true))
            }

            if (currentSession.state.isTerminal()) {
                return LiveMissionTerminalResult(LiveMissionCommandResult.ALREADY_IN_STATE, null)
            }

            if (currentSession.state != AlarmMissionState.MISSION_MUTED && currentSession.state != AlarmMissionState.DUA_MUTED &&
                currentSession.state != AlarmMissionState.MISSION_RINGING && currentSession.state != AlarmMissionState.DUA_RINGING) {
                return LiveMissionTerminalResult(LiveMissionCommandResult.INVALID_STATE, null)
            }

            val updatedSession = currentSession.copy(
                state = AlarmMissionState.COMPLETED,
                updatedAtMillis = now,
                muteDeadlineAtMillis = null
            )

            if (store.saveSession(updatedSession)) {
                val handoff = performTerminalHandoff(context, AlarmMissionState.COMPLETED, updatedSession)
                return LiveMissionTerminalResult(LiveMissionCommandResult.TRANSITIONED, handoff)
            } else {
                return LiveMissionTerminalResult(LiveMissionCommandResult.PERSISTENCE_FAILED, null)
            }
        }
    }

    fun beginMission(context: Context?, ruleId: String, occurrenceId: String, sessionToken: String): CoordinatorTransitionResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val now = timeProvider()
            val currentSession = store.readSession()

            if (currentSession == null) return CoordinatorTransitionResult(LiveMissionCommandResult.NO_SESSION)
            if (currentSession.ruleId != ruleId || currentSession.occurrenceId != occurrenceId) return CoordinatorTransitionResult(LiveMissionCommandResult.IDENTITY_MISMATCH)
            if (currentSession.sessionToken != sessionToken) return CoordinatorTransitionResult(LiveMissionCommandResult.TOKEN_MISMATCH)
            if (currentSession.state == AlarmMissionState.MISSION_MUTED && currentSession.missionPhase == MissionPhase.CHALLENGE) {
                return CoordinatorTransitionResult(LiveMissionCommandResult.ALREADY_IN_STATE)
            }
            if (currentSession.state.isTerminal()) return CoordinatorTransitionResult(LiveMissionCommandResult.INVALID_STATE)

            val updatedSession = currentSession.copy(
                state = AlarmMissionState.MISSION_MUTED,
                missionPhase = MissionPhase.CHALLENGE,
                muteDeadlineAtMillis = now + (currentSession.missionInactivityTimeoutSeconds * 1000L),
                updatedAtMillis = now,
                lastMissionActivityAtMillis = now
            )

            if (store.saveSession(updatedSession)) {
                return CoordinatorTransitionResult(LiveMissionCommandResult.TRANSITIONED, currentSession)
            } else {
                return CoordinatorTransitionResult(LiveMissionCommandResult.PERSISTENCE_FAILED)
            }
        }
    }

    fun enterWakeUpDua(context: Context?, ruleId: String, occurrenceId: String, sessionToken: String, missionProgress: Int, missionSnapshot: String?): CoordinatorTransitionResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val now = timeProvider()
            val currentSession = store.readSession()

            if (currentSession == null) return CoordinatorTransitionResult(LiveMissionCommandResult.NO_SESSION)
            if (currentSession.ruleId != ruleId || currentSession.occurrenceId != occurrenceId) return CoordinatorTransitionResult(LiveMissionCommandResult.IDENTITY_MISMATCH)
            if (currentSession.sessionToken != sessionToken) return CoordinatorTransitionResult(LiveMissionCommandResult.TOKEN_MISMATCH)
            if (currentSession.state == AlarmMissionState.DUA_MUTED && currentSession.missionPhase == MissionPhase.WAKE_UP_DUA) {
                return CoordinatorTransitionResult(LiveMissionCommandResult.ALREADY_IN_STATE)
            }
            if (currentSession.state.isTerminal()) return CoordinatorTransitionResult(LiveMissionCommandResult.INVALID_STATE)

            val updatedSession = currentSession.copy(
                state = AlarmMissionState.DUA_MUTED,
                missionPhase = MissionPhase.WAKE_UP_DUA,
                missionProgress = missionProgress,
                missionSnapshot = missionSnapshot ?: currentSession.missionSnapshot,
                muteDeadlineAtMillis = now + (currentSession.missionInactivityTimeoutSeconds * 1000L),
                updatedAtMillis = now,
                lastMissionActivityAtMillis = now
            )

            if (store.saveSession(updatedSession)) {
                return CoordinatorTransitionResult(LiveMissionCommandResult.TRANSITIONED, currentSession)
            } else {
                return CoordinatorTransitionResult(LiveMissionCommandResult.PERSISTENCE_FAILED)
            }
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
            val now = timeProvider()
            val currentSession = store.readSession()

            if (currentSession == null) return MissionActivityTransitionResult(MissionActivityResult.NO_SESSION)
            if (currentSession.ruleId != ruleId || currentSession.occurrenceId != occurrenceId) return MissionActivityTransitionResult(MissionActivityResult.IDENTITY_MISMATCH)
            if (currentSession.sessionToken != sessionToken) return MissionActivityTransitionResult(MissionActivityResult.TOKEN_MISMATCH)
            if (currentSession.state.isTerminal()) return MissionActivityTransitionResult(MissionActivityResult.ALREADY_TERMINAL)
            if (currentSession.missionPhase != expectedPhase) return MissionActivityTransitionResult(MissionActivityResult.INVALID_STATE)
            if (missionProgress < 0) return MissionActivityTransitionResult(MissionActivityResult.INVALID_STATE)

            // Typing mission reports completion as a percentage (0..100).
            // Count-based missions continue to use missionTarget as their upper bound.
            val normalizedMissionType = currentSession.missionType?.trim()?.lowercase()
            val maximumAllowedProgress = if (normalizedMissionType == "typing") {
                100
            } else {
                currentSession.missionTarget
            }

            if (maximumAllowedProgress != null && missionProgress > maximumAllowedProgress) {
                return MissionActivityTransitionResult(MissionActivityResult.INVALID_STATE)
            }

            val wasRinging = currentSession.state == AlarmMissionState.MISSION_RINGING || currentSession.state == AlarmMissionState.DUA_RINGING
            val nextState = when {
                wasRinging && currentSession.missionPhase == MissionPhase.CHALLENGE -> AlarmMissionState.MISSION_MUTED
                wasRinging && currentSession.missionPhase == MissionPhase.WAKE_UP_DUA -> AlarmMissionState.DUA_MUTED
                else -> currentSession.state
            }

            val updatedSession = currentSession.copy(
                state = nextState,
                missionProgress = missionProgress,
                missionSnapshot = missionSnapshot ?: currentSession.missionSnapshot,
                muteDeadlineAtMillis = now + (currentSession.missionInactivityTimeoutSeconds * 1000L),
                updatedAtMillis = now,
                lastMissionActivityAtMillis = now
            )

            if (store.saveSession(updatedSession)) {
                return MissionActivityTransitionResult(MissionActivityResult.RECORDED, currentSession, updatedSession)
            } else {
                return MissionActivityTransitionResult(MissionActivityResult.PERSISTENCE_FAILED)
            }
        }
    }

    fun rollbackTransition(
        context: Context?,
        expectedRuleId: String,
        expectedOccurrenceId: String,
        expectedSessionToken: String,
        expectedState: AlarmMissionState,
        expectedPhase: MissionPhase,
        previousSession: AlarmMissionSession
    ): LiveMissionCommandResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val currentSession = store.readSession()
            if (currentSession == null) return LiveMissionCommandResult.NO_SESSION
            if (currentSession.ruleId != expectedRuleId || currentSession.occurrenceId != expectedOccurrenceId) return LiveMissionCommandResult.IDENTITY_MISMATCH
            if (currentSession.sessionToken != expectedSessionToken) return LiveMissionCommandResult.TOKEN_MISMATCH
            if (currentSession.state != expectedState || currentSession.missionPhase != expectedPhase) return LiveMissionCommandResult.INVALID_STATE
            if (store.saveSession(previousSession)) {
                return LiveMissionCommandResult.TRANSITIONED
            }
            return LiveMissionCommandResult.CONSISTENCY_FAILURE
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
                return LiveMissionCommandResult.TRANSITIONED
            }
            return LiveMissionCommandResult.CONSISTENCY_FAILURE
        }
    }

    fun expireMissionInactivity(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String,
        deadlineAtMillis: Long,
        isRecovery: Boolean = false
    ): WatchdogExpiryTransitionResult {
        synchronized(COORDINATOR_LOCK) {
            val store = storeFactory(context)
            val now = timeProvider()
            val currentSession = store.readSession()
            val snapshot = currentSession?.toSnapshot()

            if (currentSession == null) return WatchdogExpiryTransitionResult(WatchdogExpiryResult.NO_SESSION, null)
            if (currentSession.ruleId != ruleId || currentSession.occurrenceId != occurrenceId) return WatchdogExpiryTransitionResult(WatchdogExpiryResult.IDENTITY_MISMATCH, snapshot)
            if (currentSession.sessionToken != sessionToken) return WatchdogExpiryTransitionResult(WatchdogExpiryResult.IDENTITY_MISMATCH, snapshot)

            if (currentSession.state.isTerminal()) {
                return WatchdogExpiryTransitionResult(WatchdogExpiryResult.STALE_DEADLINE_IGNORED, snapshot)
            }

            if (!isRecovery && currentSession.muteDeadlineAtMillis != deadlineAtMillis) {
                return WatchdogExpiryTransitionResult(WatchdogExpiryResult.STALE_DEADLINE_IGNORED, snapshot)
            }

            if (currentSession.muteDeadlineAtMillis != null && currentSession.muteDeadlineAtMillis > now) {
                return WatchdogExpiryTransitionResult(WatchdogExpiryResult.EARLY_CALLBACK_IGNORED, snapshot)
            }

            val nextState = when {
                currentSession.state == AlarmMissionState.MISSION_MUTED && currentSession.missionPhase == MissionPhase.CHALLENGE -> AlarmMissionState.MISSION_RINGING
                currentSession.state == AlarmMissionState.DUA_MUTED && currentSession.missionPhase == MissionPhase.WAKE_UP_DUA -> AlarmMissionState.DUA_RINGING
                else -> return WatchdogExpiryTransitionResult(WatchdogExpiryResult.STALE_DEADLINE_IGNORED, snapshot)
            }

            val updatedSession = currentSession.copy(
                state = nextState,
                muteDeadlineAtMillis = null,
                updatedAtMillis = now
            )

            if (store.saveSession(updatedSession)) {
                val updatedSnapshot = snapshot?.copy(state = nextState, muteDeadlineAtMillis = null)
                val res = if (nextState == AlarmMissionState.MISSION_RINGING) WatchdogExpiryResult.EXPIRED_TO_MISSION_RINGING else WatchdogExpiryResult.EXPIRED_TO_DUA_RINGING
                return WatchdogExpiryTransitionResult(res, updatedSnapshot)
            }
            return WatchdogExpiryTransitionResult(WatchdogExpiryResult.PERSISTENCE_FAILED, snapshot)
        }
    }

    fun recoverMissingDeadline(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String
    ): WatchdogExpiryTransitionResult {
        return expireMissionInactivity(context, ruleId, occurrenceId, sessionToken, timeProvider() - 1000L, isRecovery = true)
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

            if (currentSession == null) return MissionUiVisibilityTransitionResult.NO_SESSION
            if (currentSession.ruleId != ruleId || currentSession.occurrenceId != occurrenceId) return MissionUiVisibilityTransitionResult.IDENTITY_MISMATCH
            if (currentSession.sessionToken != sessionToken) return MissionUiVisibilityTransitionResult.TOKEN_MISMATCH
            if (currentSession.state.isTerminal()) return MissionUiVisibilityTransitionResult.ALREADY_TERMINAL
            if (currentSession.missionPhase != expectedPhase) return MissionUiVisibilityTransitionResult.INVALID_PHASE
            if (currentSession.state == AlarmMissionState.MISSION_RINGING || currentSession.state == AlarmMissionState.DUA_RINGING) {
                return MissionUiVisibilityTransitionResult.ALREADY_RINGING
            }

            val nextState = when {
                currentSession.state == AlarmMissionState.MISSION_MUTED && currentSession.missionPhase == MissionPhase.CHALLENGE -> AlarmMissionState.MISSION_RINGING
                currentSession.state == AlarmMissionState.DUA_MUTED && currentSession.missionPhase == MissionPhase.WAKE_UP_DUA -> AlarmMissionState.DUA_RINGING
                else -> return MissionUiVisibilityTransitionResult.ALREADY_RINGING
            }

            val updated = currentSession.copy(
                state = nextState,
                muteDeadlineAtMillis = null,
                updatedAtMillis = now
            )

            if (store.saveSession(updated)) {
                return if (nextState == AlarmMissionState.MISSION_RINGING) MissionUiVisibilityTransitionResult.TRANSITIONED_TO_MISSION_RINGING else MissionUiVisibilityTransitionResult.TRANSITIONED_TO_DUA_RINGING
            }
            return MissionUiVisibilityTransitionResult.PERSISTENCE_FAILED
        }
    }

    fun getActiveSessionMap(context: Context?): Map<String, Any?>? {
        val store = storeFactory(context)
        val session = store.readSession() ?: return null
        if (session.state.isTerminal()) return null

        // Keep this map in sync with NativeStrongAlarmSession.tryParse().
        // Missing required fields cause the Dart parser to reject an otherwise
        // valid persisted native session and return null.
        return mapOf(
            "ruleId" to session.ruleId,
            "occurrenceId" to session.occurrenceId,
            "sessionToken" to session.sessionToken,
            "state" to session.state.name,
            "missionPhase" to session.missionPhase.name,
            "missionProgress" to session.missionProgress,
            "missionSnapshot" to session.missionSnapshot,
            "missionRequired" to session.missionRequired,
            "missionType" to session.missionType,
            "missionTarget" to session.missionTarget,
            "missionDhikrText" to session.missionDhikrText,
            "snoozeAllowed" to session.snoozeAllowed,
            "snoozeCount" to session.snoozeCount,
            "maxSnoozeCount" to session.maxSnoozeCount,
            "muteDeadlineAtMillis" to session.muteDeadlineAtMillis
        )
    }

    fun getRestoreSnapshot(context: Context?): AlarmMissionSessionSnapshot? {
        val store = storeFactory(context)
        return store.readSession()?.toSnapshot()
    }

    fun getProtectionSnapshot(context: Context?): AlarmMissionSessionSnapshot? {
        return getRestoreSnapshot(context)
    }
}
