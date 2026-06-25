package com.amaltracker.app

object StrongAlarmMissionActivityResponseMapper {
    fun success(
        result: MissionActivityResult,
        session: AlarmMissionSessionSnapshot,
    ): Map<String, Any?> {
        return mapOf(
            "success" to true,
            "result" to result.name,
            "ruleId" to session.ruleId,
            "occurrenceId" to session.occurrenceId,
            "sessionToken" to session.sessionToken,
            "state" to session.state.name,
            "missionPhase" to session.missionPhase.name,
            "missionProgress" to session.missionProgress,
            "missionSnapshot" to session.missionSnapshot,
            "muteDeadlineAtMillis" to session.muteDeadlineAtMillis
        )
    }
}
