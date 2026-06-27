package com.amaltracker.app

enum class LiveMissionCommandResult {
    TRANSITIONED,
    ALREADY_IN_STATE,
    SERVICE_NOT_ACTIVE,
    IDENTITY_MISMATCH,
    TOKEN_MISMATCH,
    INVALID_STATE,
    NO_SESSION,
    PERSISTENCE_FAILED,
    RUNTIME_UPDATE_FAILED,
    CONSISTENCY_FAILURE,
    INVALID_CONFIGURATION
}

data class CoordinatorTransitionResult(
    val status: LiveMissionCommandResult,
    val previousSession: AlarmMissionSession? = null,
    val handoff: AlarmTerminalHandoffResult? = null
)
