package com.amaltracker.app

data class ActiveAlarmIdentity(
    val ruleId: String,
    val occurrenceId: String,
    val missionRequired: Boolean,
    val snoozeAllowed: Boolean
) {
    companion object {
        fun fromPayload(payload: StrongAlarmPayload?): ActiveAlarmIdentity? {
            if (payload == null) return null
            val rId = payload.ruleId.trim()
            val oId = payload.occurrenceId.trim()
            if (rId.isBlank() || oId.isBlank()) return null
            
            return ActiveAlarmIdentity(
                ruleId = rId,
                occurrenceId = oId,
                missionRequired = payload.missionRequired,
                snoozeAllowed = payload.snoozeAllowed
            )
        }
    }
}
