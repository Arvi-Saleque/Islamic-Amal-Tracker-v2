package com.amaltracker.app

enum class NotificationActionDecision {
    ALLOW,
    REJECT_INCOMPLETE_MISSION,
    REJECT_STALE_IDENTITY
}

object AlarmActionDecisionHelper {

    fun evaluateDismiss(
        actionRuleId: String,
        actionOccurrenceId: String,
        isMissionRequiredByAction: Boolean,
        sessionSnapshot: SessionProtectionSnapshot?
    ): NotificationActionDecision {
        if (sessionSnapshot != null) {
            val isSameOccurrence = sessionSnapshot.ruleId == actionRuleId && sessionSnapshot.occurrenceId == actionOccurrenceId
            if (isSameOccurrence) {
                if (sessionSnapshot.state != AlarmMissionState.DISMISSED && sessionSnapshot.state != AlarmMissionState.SNOOZED) {
                    return NotificationActionDecision.REJECT_INCOMPLETE_MISSION
                }
            } else {
                return NotificationActionDecision.REJECT_STALE_IDENTITY
            }
        } else if (isMissionRequiredByAction) {
             // Protect strict mission intents even if session was lost/purged
             return NotificationActionDecision.REJECT_INCOMPLETE_MISSION
        }

        return NotificationActionDecision.ALLOW
    }

    fun evaluateSnooze(
        actionRuleId: String,
        actionOccurrenceId: String,
        isMissionRequiredByAction: Boolean,
        sessionSnapshot: SessionProtectionSnapshot?,
        isReliabilityTest: Boolean
    ): NotificationActionDecision {
        if (isReliabilityTest) {
            return NotificationActionDecision.ALLOW // Preserving special behavior
        }

        if (sessionSnapshot != null) {
            val isSameOccurrence = sessionSnapshot.ruleId == actionRuleId && sessionSnapshot.occurrenceId == actionOccurrenceId
            if (isSameOccurrence) {
                if (sessionSnapshot.state == AlarmMissionState.RINGING) {
                    if (sessionSnapshot.snoozeAllowed) {
                        return NotificationActionDecision.ALLOW
                    } else {
                        return NotificationActionDecision.REJECT_INCOMPLETE_MISSION // Snooze disabled
                    }
                } else {
                    return NotificationActionDecision.REJECT_INCOMPLETE_MISSION // Muted/progressing or terminal
                }
            } else {
                return NotificationActionDecision.REJECT_STALE_IDENTITY
            }
        }

        if (isMissionRequiredByAction) {
             return NotificationActionDecision.REJECT_INCOMPLETE_MISSION
        }
        
        return NotificationActionDecision.ALLOW
    }
}
