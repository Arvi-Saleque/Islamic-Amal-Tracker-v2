package com.amaltracker.app

enum class NotificationActionDecision {
    ALLOW,
    REJECT_INCOMPLETE_MISSION,
    REJECT_STALE_IDENTITY,
    REJECT_TERMINAL_SESSION,
    REJECT_SNOOZE_DISABLED
}

object AlarmActionDecisionHelper {

    fun evaluateDismiss(
        actionRuleId: String,
        actionOccurrenceId: String,
        activeIdentity: ActiveAlarmIdentity?,
        sessionSnapshot: SessionProtectionSnapshot?
    ): NotificationActionDecision {
        val rId = actionRuleId.trim()
        val oId = actionOccurrenceId.trim()
        
        if (rId.isBlank() || oId.isBlank()) {
            return NotificationActionDecision.REJECT_STALE_IDENTITY
        }
        
        if (activeIdentity != null && (activeIdentity.ruleId != rId || activeIdentity.occurrenceId != oId)) {
            return NotificationActionDecision.REJECT_STALE_IDENTITY
        }
        
        if (activeIdentity != null && !activeIdentity.missionRequired) {
            return NotificationActionDecision.ALLOW
        }
        
        if (activeIdentity != null && activeIdentity.missionRequired) {
            if (sessionSnapshot == null) {
                return NotificationActionDecision.REJECT_INCOMPLETE_MISSION
            }
            if (sessionSnapshot.state == AlarmMissionState.DISMISSED || sessionSnapshot.state == AlarmMissionState.SNOOZED) {
                return NotificationActionDecision.REJECT_TERMINAL_SESSION
            }
            return NotificationActionDecision.REJECT_INCOMPLETE_MISSION
        }
        
        return NotificationActionDecision.REJECT_STALE_IDENTITY
    }

    fun evaluateSnooze(
        actionRuleId: String,
        actionOccurrenceId: String,
        activeIdentity: ActiveAlarmIdentity?,
        sessionSnapshot: SessionProtectionSnapshot?,
        isReliabilityTest: Boolean
    ): NotificationActionDecision {
        val rId = actionRuleId.trim()
        val oId = actionOccurrenceId.trim()
        
        if (rId.isBlank() || oId.isBlank()) {
            return NotificationActionDecision.REJECT_STALE_IDENTITY
        }
        
        if (activeIdentity != null && (activeIdentity.ruleId != rId || activeIdentity.occurrenceId != oId)) {
            return NotificationActionDecision.REJECT_STALE_IDENTITY
        }
        
        if (activeIdentity != null) {
            if (isReliabilityTest) {
                return NotificationActionDecision.ALLOW
            }
            
            if (!activeIdentity.missionRequired) {
                return if (activeIdentity.snoozeAllowed) {
                    NotificationActionDecision.ALLOW
                } else {
                    NotificationActionDecision.REJECT_SNOOZE_DISABLED
                }
            } else {
                if (sessionSnapshot == null) {
                    return NotificationActionDecision.REJECT_INCOMPLETE_MISSION
                }
                if (sessionSnapshot.state == AlarmMissionState.DISMISSED || sessionSnapshot.state == AlarmMissionState.SNOOZED) {
                    return NotificationActionDecision.REJECT_TERMINAL_SESSION
                }
                if (sessionSnapshot.state == AlarmMissionState.RINGING) {
                    if (sessionSnapshot.snoozeAllowed && activeIdentity.snoozeAllowed) {
                        return NotificationActionDecision.ALLOW
                    } else {
                        return NotificationActionDecision.REJECT_SNOOZE_DISABLED
                    }
                } else {
                    return NotificationActionDecision.REJECT_INCOMPLETE_MISSION
                }
            }
        }
        
        return NotificationActionDecision.REJECT_STALE_IDENTITY
    }
}
