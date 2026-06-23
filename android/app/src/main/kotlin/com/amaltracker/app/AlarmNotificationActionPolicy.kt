package com.amaltracker.app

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
        sessionSnapshot: SessionProtectionSnapshot?
    ): AlarmNotificationActions {
        val isReliabilityTest = payload.missionType == "test" || payload.ruleId == "reliability_test_alarm"

        if (!payload.missionRequired) {
            return AlarmNotificationActions(
                showDismiss = true,
                showSnooze = payload.snoozeAllowed,
                contentAction = AlarmNotificationContentAction.OPEN_ALARM
            )
        }

        // It is a mission-required alarm.
        // Terminal or missing session falls back to default mission handling (should not happen if firing).
        val state = sessionSnapshot?.state ?: AlarmMissionState.RINGING

        return when (state) {
            AlarmMissionState.RINGING -> {
                val showSnooze = payload.snoozeAllowed && !isReliabilityTest && (sessionSnapshot?.snoozeAllowed != false)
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
            AlarmMissionState.SNOOZED -> {
                // If it's already terminal, this shouldn't be active, but if it is:
                AlarmNotificationActions(
                    showDismiss = false,
                    showSnooze = false,
                    contentAction = AlarmNotificationContentAction.OPEN_ALARM
                )
            }
        }
    }
}
