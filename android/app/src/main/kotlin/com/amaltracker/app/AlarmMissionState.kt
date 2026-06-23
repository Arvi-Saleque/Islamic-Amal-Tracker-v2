package com.amaltracker.app

enum class AlarmMissionState {
    RINGING,
    MISSION_MUTED,
    MISSION_RINGING,
    DUA_MUTED,
    DUA_RINGING,
    SNOOZED,
    DISMISSED;

    fun isTerminal(): Boolean {
        return this == SNOOZED || this == DISMISSED
    }
}
