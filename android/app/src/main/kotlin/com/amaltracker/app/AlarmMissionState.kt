package com.amaltracker.app

enum class AlarmMissionState {
    RINGING,
    MISSION_MUTED,
    MISSION_RINGING,
    DUA_MUTED,
    DUA_RINGING,
    SNOOZED,
    DISMISSED,
    COMPLETED,
    FAILED,
    STALE,
    CANCELLED;

    fun isTerminal(): Boolean {
        return this == SNOOZED
            || this == DISMISSED
            || this == COMPLETED
            || this == FAILED
            || this == STALE
            || this == CANCELLED
    }
}
