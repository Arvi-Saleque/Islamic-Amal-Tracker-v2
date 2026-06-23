package com.amaltracker.app

import io.flutter.plugin.common.MethodCall

object StrongAlarmScheduleValidator {
    fun validate(call: MethodCall): String? {
        val ruleId = call.argument<String>("ruleId") ?: ""
        val occurrenceId = call.argument<String>("occurrenceId") ?: ""
        val triggerAtMillis = call.argument<Number>("triggerAtMillis")?.toLong() ?: 0L
        val missionRequired = call.argument<Boolean>("missionRequired") ?: false
        val missionType = call.argument<String>("missionType")
        val missionInactivityTimeoutSeconds = call.argument<Number>("missionInactivityTimeoutSeconds")?.toInt() ?: 30
        val maxSnoozeCount = call.argument<Number>("maxSnoozeCount")?.toInt() ?: 2

        if (ruleId.isBlank() || occurrenceId.isBlank() || triggerAtMillis <= 0L) {
            return "ruleId, occurrenceId, or triggerAtMillis is invalid or blank"
        }
        if (missionInactivityTimeoutSeconds <= 0) {
            return "missionInactivityTimeoutSeconds must be positive"
        }
        if (maxSnoozeCount < 0) {
            return "maxSnoozeCount cannot be negative"
        }
        if (missionRequired && missionType.isNullOrBlank()) {
            return "missionType is required when missionRequired is true"
        }
        
        return null
    }
}
