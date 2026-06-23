package com.amaltracker.app

enum class MissionCommandResult {
    TRANSITIONED,
    ALREADY_IN_STATE,
    NO_SESSION,
    IDENTITY_MISMATCH,
    TOKEN_MISMATCH,
    INVALID_STATE,
    PERSISTENCE_FAILED
}
