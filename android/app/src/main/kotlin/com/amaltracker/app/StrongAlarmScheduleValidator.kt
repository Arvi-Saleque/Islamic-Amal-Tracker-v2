package com.amaltracker.app

import io.flutter.plugin.common.MethodCall

data class ScheduleResult(
    val success: Boolean,
    val errorCode: String? = null,
    val errorMessage: String? = null
) {
    fun toMap(): Map<String, Any?> = mapOf(
        "success" to success,
        "errorCode" to errorCode,
        "errorMessage" to errorMessage
    )
}

object StrongAlarmScheduleValidator {
    fun validate(call: MethodCall): ScheduleResult {
        val ruleId = call.argument<String>("ruleId") ?: ""
        val occurrenceId = call.argument<String>("occurrenceId") ?: ""
        val triggerAtMillis = call.argument<Number>("triggerAtMillis")?.toLong() ?: 0L
        val missionRequired = call.argument<Boolean>("missionRequired") ?: false
        val missionType = call.argument<String>("missionType")
        val missionInactivityTimeoutSeconds = call.argument<Number>("missionInactivityTimeoutSeconds")?.toInt() ?: 30
        val maxSnoozeCount = call.argument<Number>("maxSnoozeCount")?.toInt() ?: 2

        if (ruleId.isBlank() || occurrenceId.isBlank() || triggerAtMillis <= 0L) {
            return ScheduleResult(false, "INVALID_ARGUMENTS", "ruleId, occurrenceId, or triggerAtMillis is invalid or blank")
        }
        if (missionInactivityTimeoutSeconds <= 0) {
            return ScheduleResult(false, "INVALID_ARGUMENTS", "missionInactivityTimeoutSeconds must be positive")
        }
        if (maxSnoozeCount < 0) {
            return ScheduleResult(false, "INVALID_ARGUMENTS", "maxSnoozeCount cannot be negative")
        }
        if (missionRequired && missionType.isNullOrBlank()) {
            return ScheduleResult(false, "INVALID_ARGUMENTS", "missionType is required when missionRequired is true")
        }
        
        return ScheduleResult(true)
    }
}
