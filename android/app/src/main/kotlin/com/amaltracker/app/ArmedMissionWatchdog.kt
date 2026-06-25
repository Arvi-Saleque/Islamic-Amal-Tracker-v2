package com.amaltracker.app

data class ArmedMissionWatchdog(
    val generation: Long,
    val ruleId: String,
    val occurrenceId: String,
    val sessionToken: String,
    val deadlineAtMillis: Long,
)
