package com.amaltracker.app

data class MissionActivityTransitionResult(
    val result: MissionActivityResult,
    val previousSessionSnapshot: AlarmMissionSession? = null,
    val updatedSession: AlarmMissionSession? = null
)
