package com.amaltracker.app

enum class NotificationActionDecision {
    ALLOW,
    REJECT_INCOMPLETE_MISSION,
    REJECT_STALE_IDENTITY,
    REJECT_TERMINAL_SESSION,
    REJECT_SNOOZE_DISABLED
}

enum class AlarmReceiverDisposition {
    EXECUTE_DISMISS,
    EXECUTE_SNOOZE,
    EXECUTE_RELIABILITY_DISMISS,
    REJECT_NO_SIDE_EFFECTS
}

enum class SnoozeExecutionDisposition {
    STOP_SERVICE_AND_APPEND_EVENT,
    KEEP_ALARM_ACTIVE_NO_SIDE_EFFECTS
}

object AlarmActionDecisionHelper {

    fun evaluateDismiss(
        actionRuleId: String,
        actionOccurrenceId: String,
        activeIdentity: ActiveAlarmIdentity?,
        sessionSnapshot: AlarmMissionSessionSnapshot?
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
        sessionSnapshot: AlarmMissionSessionSnapshot?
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
                    if (activeIdentity.snoozeAllowed) {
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

    fun evaluateDisposition(
        action: String,
        actionRuleId: String,
        actionOccurrenceId: String,
        activeIdentity: ActiveAlarmIdentity?,
        sessionSnapshot: AlarmMissionSessionSnapshot?
    ): AlarmReceiverDisposition {
        val rId = actionRuleId.trim()
        val oId = actionOccurrenceId.trim()

        if (rId.isBlank() || oId.isBlank()) {
            return AlarmReceiverDisposition.REJECT_NO_SIDE_EFFECTS
        }

        val isMatchingActiveReliabilityAlarm =
            activeIdentity != null &&
            activeIdentity.ruleId == RELIABILITY_TEST_RULE_ID &&
            activeIdentity.ruleId == rId &&
            activeIdentity.occurrenceId == oId

        if (rId == RELIABILITY_TEST_RULE_ID) {
            if (!isMatchingActiveReliabilityAlarm) {
                return AlarmReceiverDisposition.REJECT_NO_SIDE_EFFECTS
            }
            return if (action == AlarmActionReceiver.ACTION_DISMISS) {
                AlarmReceiverDisposition.EXECUTE_RELIABILITY_DISMISS
            } else {
                AlarmReceiverDisposition.REJECT_NO_SIDE_EFFECTS
            }
        }

        if (action == AlarmActionReceiver.ACTION_DISMISS) {
            val decision = evaluateDismiss(rId, oId, activeIdentity, sessionSnapshot)
            if (decision == NotificationActionDecision.ALLOW) {
                return AlarmReceiverDisposition.EXECUTE_DISMISS
            }
        } else if (action == AlarmActionReceiver.ACTION_SNOOZE) {
            val decision = evaluateSnooze(rId, oId, activeIdentity, sessionSnapshot)
            if (decision == NotificationActionDecision.ALLOW) {
                return AlarmReceiverDisposition.EXECUTE_SNOOZE
            }
        }

        return AlarmReceiverDisposition.REJECT_NO_SIDE_EFFECTS
    }

    fun evaluateSnoozeExecution(schedulerSuccess: Boolean): SnoozeExecutionDisposition {
        return if (schedulerSuccess) {
            SnoozeExecutionDisposition.STOP_SERVICE_AND_APPEND_EVENT
        } else {
            SnoozeExecutionDisposition.KEEP_ALARM_ACTIVE_NO_SIDE_EFFECTS
        }
    }
}
