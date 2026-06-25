package com.amaltracker.app

data class AlarmMissionSessionSnapshot(
    val ruleId: String,
    val occurrenceId: String,
    val sessionToken: String,
    val state: AlarmMissionState,
    val missionPhase: MissionPhase,
    val missionProgress: Int,
    val missionSnapshot: String?,
    val timeoutSeconds: Int,
    val muteDeadlineAtMillis: Long?
)
