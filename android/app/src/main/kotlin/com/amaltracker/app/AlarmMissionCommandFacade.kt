package com.amaltracker.app

import android.content.Context
import android.util.Log

object AlarmMissionCommandFacade {
    private const val TAG = "AlarmMissionCommandFacade"

    fun executeBeginMission(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String
    ): LiveMissionCommandResult {
        val service = AlarmForegroundService.activeInstance
        if (service == null) {
            Log.w(TAG, "executeBeginMission failed: SERVICE_NOT_ACTIVE")
            return LiveMissionCommandResult.SERVICE_NOT_ACTIVE
        }
        return service.executeLiveMissionTransition(
            context = context,
            ruleId = ruleId,
            occurrenceId = occurrenceId,
            sessionToken = sessionToken,
            commandType = "BEGIN_MISSION",
            missionProgress = null,
            missionSnapshot = null
        )
    }

    fun executeEnterWakeUpDua(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String,
        missionProgress: Int,
        missionSnapshot: String?
    ): LiveMissionCommandResult {
        val service = AlarmForegroundService.activeInstance
        if (service == null) {
            Log.w(TAG, "executeEnterWakeUpDua failed: SERVICE_NOT_ACTIVE")
            return LiveMissionCommandResult.SERVICE_NOT_ACTIVE
        }
        return service.executeLiveMissionTransition(
            context = context,
            ruleId = ruleId,
            occurrenceId = occurrenceId,
            sessionToken = sessionToken,
            commandType = "ENTER_WAKE_UP_DUA",
            missionProgress = missionProgress,
            missionSnapshot = missionSnapshot
        )
    }

    fun executeCompleteMission(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String
    ): LiveMissionCommandResult {
        val service = AlarmForegroundService.activeInstance
        if (service == null) {
            Log.w(TAG, "executeCompleteMission failed: SERVICE_NOT_ACTIVE")
            return LiveMissionCommandResult.SERVICE_NOT_ACTIVE
        }
        return service.executeLiveMissionTransition(
            context = context,
            ruleId = ruleId,
            occurrenceId = occurrenceId,
            sessionToken = sessionToken,
            commandType = "COMPLETE_MISSION",
            missionProgress = null,
            missionSnapshot = null
        )
    }

    fun executeRecordMissionActivity(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String,
        expectedPhase: MissionPhase,
        missionProgress: Int,
        missionSnapshot: String?
    ): MissionActivityTransitionResult {
        val service = AlarmForegroundService.activeInstance
        if (service == null) {
            Log.w(TAG, "executeRecordMissionActivity failed: SERVICE_NOT_ACTIVE")
            return MissionActivityTransitionResult(MissionActivityResult.NO_SESSION)
        }
        return service.executeRecordMissionActivity(
            context = context,
            ruleId = ruleId,
            occurrenceId = occurrenceId,
            sessionToken = sessionToken,
            expectedPhase = expectedPhase,
            missionProgress = missionProgress,
            missionSnapshot = missionSnapshot
        )
    }

    fun executeMissionUiVisible(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String,
        missionPhase: MissionPhase
    ) {
        val service = AlarmForegroundService.activeInstance
        if (service == null) {
            Log.w(TAG, "executeMissionUiVisible failed: SERVICE_NOT_ACTIVE")
            return
        }
        val payloadObj = AlarmForegroundService.activePayload
        if (payloadObj == null || payloadObj.ruleId != ruleId || payloadObj.occurrenceId != occurrenceId) {
            Log.w(TAG, "executeMissionUiVisible failed: IDENTITY_MISMATCH")
            return
        }
        service.executeMissionUiVisible()
    }

    fun executeMissionUiHidden(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String,
        missionPhase: MissionPhase
    ) {
        val service = AlarmForegroundService.activeInstance
        if (service == null) {
            Log.w(TAG, "executeMissionUiHidden failed: SERVICE_NOT_ACTIVE")
            return
        }
        val payloadObj = AlarmForegroundService.activePayload
        if (payloadObj == null || payloadObj.ruleId != ruleId || payloadObj.occurrenceId != occurrenceId) {
            Log.w(TAG, "executeMissionUiHidden failed: IDENTITY_MISMATCH")
            return
        }
        service.executeMissionUiHidden()
    }
}
