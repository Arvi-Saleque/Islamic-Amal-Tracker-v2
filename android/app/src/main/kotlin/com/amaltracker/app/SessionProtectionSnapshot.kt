package com.amaltracker.app

data class SessionProtectionSnapshot(
    val ruleId: String,
    val occurrenceId: String,
    val missionRequired: Boolean,
    val state: AlarmMissionState,
    val snoozeAllowed: Boolean
)
