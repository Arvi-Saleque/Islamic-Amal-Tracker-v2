package com.amaltracker.app

const val RELIABILITY_TEST_RULE_ID = "reminder_reliability_test_alarm"

enum class AlarmNotificationContentAction {
    OPEN_ALARM,
    CONTINUE_MISSION
}

data class AlarmNotificationActions(
    val showDismiss: Boolean,
    val showSnooze: Boolean,
    val contentAction: AlarmNotificationContentAction
)

object AlarmNotificationActionPolicy {

    fun evaluate(
        payload: StrongAlarmPayload,
        sessionSnapshot: AlarmMissionSessionSnapshot?
    ): AlarmNotificationActions {
        val isReliabilityTest = payload.ruleId == RELIABILITY_TEST_RULE_ID

        if (isReliabilityTest) {
            return AlarmNotificationActions(
                showDismiss = true,
                showSnooze = false,
                contentAction = AlarmNotificationContentAction.OPEN_ALARM
            )
        }

        if (!payload.missionRequired) {
            return AlarmNotificationActions(
                showDismiss = true,
                showSnooze = payload.snoozeAllowed,
                contentAction = AlarmNotificationContentAction.OPEN_ALARM
            )
        }

        // It is a mission-required alarm.
        
        // If snapshot identity mismatches, ignore it.
        val activeSnapshot = if (sessionSnapshot != null && sessionSnapshot.ruleId == payload.ruleId && sessionSnapshot.occurrenceId == payload.occurrenceId) {
            sessionSnapshot
        } else {
            null
        }

        if (activeSnapshot == null) {
            // Missing matching session -> Fail closed
            return AlarmNotificationActions(
                showDismiss = false,
                showSnooze = false,
                contentAction = AlarmNotificationContentAction.OPEN_ALARM
            )
        }

        return when (activeSnapshot.state) {
            AlarmMissionState.RINGING -> {
                val showSnooze = payload.snoozeAllowed && !isReliabilityTest
                AlarmNotificationActions(
                    showDismiss = false,
                    showSnooze = showSnooze,
                    contentAction = AlarmNotificationContentAction.OPEN_ALARM
                )
            }
            AlarmMissionState.MISSION_MUTED,
            AlarmMissionState.MISSION_RINGING,
            AlarmMissionState.DUA_MUTED,
            AlarmMissionState.DUA_RINGING -> {
                AlarmNotificationActions(
                    showDismiss = false,
                    showSnooze = false,
                    contentAction = AlarmNotificationContentAction.CONTINUE_MISSION
                )
            }
            AlarmMissionState.DISMISSED,
            AlarmMissionState.SNOOZED,
            AlarmMissionState.COMPLETED,
            AlarmMissionState.FAILED,
            AlarmMissionState.STALE,
            AlarmMissionState.CANCELLED -> {
                AlarmNotificationActions(
                    showDismiss = false,
                    showSnooze = false,
                    contentAction = AlarmNotificationContentAction.OPEN_ALARM
                )
            }
        }
    }
}
