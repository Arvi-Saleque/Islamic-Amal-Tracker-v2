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
}
