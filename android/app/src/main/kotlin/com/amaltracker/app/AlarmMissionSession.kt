package com.amaltracker.app

import java.util.UUID

data class AlarmMissionSession(
    val ruleId: String,
    val occurrenceId: String,
    val sessionToken: String,
    val missionRequired: Boolean,
    val missionType: String?,
    val missionTarget: Int?,
    val missionDhikrText: String?,
    val missionInactivityTimeoutSeconds: Int,
    val missionProgress: Int,
    val missionSnapshot: String?,
    val missionPhase: MissionPhase,
    val state: AlarmMissionState,
    val lastMissionActivityAtMillis: Long,
    val muteDeadlineAtMillis: Long?,
    val snoozeAllowed: Boolean,
    val snoozeCount: Int,
    val maxSnoozeCount: Int,
    val createdAtMillis: Long,
    val updatedAtMillis: Long
) {
    companion object {
        fun generateSessionToken(): String {
            return UUID.randomUUID().toString()
        }
    }

    fun toSnapshot(): AlarmMissionSessionSnapshot {
        return AlarmMissionSessionSnapshot(
            ruleId = ruleId,
            occurrenceId = occurrenceId,
            sessionToken = sessionToken,
            state = state,
            missionPhase = missionPhase,
            missionProgress = missionProgress,
            missionSnapshot = missionSnapshot,
            timeoutSeconds = missionInactivityTimeoutSeconds,
            muteDeadlineAtMillis = muteDeadlineAtMillis
        )
    }

    fun hasIncompleteMission(): Boolean {
        return missionRequired && !state.isTerminal()
    }
}
