package com.amaltracker.app

import java.util.UUID
import org.json.JSONObject
import android.util.Log

data class AlarmMissionSession(
    val ruleId: String,
    val occurrenceId: String,
    val sessionToken: String,
    val missionRequired: Boolean,
    val missionType: String?,
    val missionTarget: Int?,
    val missionDhikrText: String?,
    val missionInactivityTimeoutSeconds: Int,
    val missionProgress: Int,
    val missionSnapshot: String?,
    val missionPhase: MissionPhase,
    val state: AlarmMissionState,
    val lastMissionActivityAtMillis: Long,
    val muteDeadlineAtMillis: Long?,
    val snoozeAllowed: Boolean,
    val snoozeCount: Int,
    val maxSnoozeCount: Int,
    val createdAtMillis: Long,
    val updatedAtMillis: Long,
    /** Updated every ~30 s by the foreground service while it is alive. Zero means never set. */
    val lastHeartbeatAtMillis: Long = 0L,
    val serviceInstanceId: String? = null,
    val serviceOwnershipEstablishedAtMillis: Long? = null
) {
    companion object {
        private const val TAG = "AlarmMissionSession"
        fun generateSessionToken(): String {
            return UUID.randomUUID().toString()
        }

        fun fromJson(jsonStr: String): AlarmMissionSession? {
            return try {
                val json = JSONObject(jsonStr)
                AlarmMissionSession(
                    ruleId = json.getString("ruleId"),
                    occurrenceId = json.getString("occurrenceId"),
                    sessionToken = json.getString("sessionToken"),
                    missionRequired = json.getBoolean("missionRequired"),
                    missionType = if (json.has("missionType")) json.getString("missionType") else null,
                    missionTarget = if (json.has("missionTarget")) json.getInt("missionTarget") else null,
                    missionDhikrText = if (json.has("missionDhikrText")) json.getString("missionDhikrText") else null,
                    missionInactivityTimeoutSeconds = if (json.has("missionInactivityTimeoutSeconds")) json.getInt("missionInactivityTimeoutSeconds") else 30,
                    missionProgress = json.getInt("missionProgress"),
                    missionSnapshot = if (json.has("missionSnapshot")) json.getString("missionSnapshot") else null,
                    missionPhase = MissionPhase.valueOf(json.getString("missionPhase")),
                    state = AlarmMissionState.valueOf(json.getString("state")),
                    lastMissionActivityAtMillis = json.getLong("lastMissionActivityAtMillis"),
                    muteDeadlineAtMillis = if (json.has("muteDeadlineAtMillis")) json.getLong("muteDeadlineAtMillis") else null,
                    snoozeAllowed = json.getBoolean("snoozeAllowed"),
                    snoozeCount = json.getInt("snoozeCount"),
                    maxSnoozeCount = json.getInt("maxSnoozeCount"),
                    createdAtMillis = json.getLong("createdAtMillis"),
                    updatedAtMillis = json.getLong("updatedAtMillis"),
                    lastHeartbeatAtMillis = if (json.has("lastHeartbeatAtMillis")) json.getLong("lastHeartbeatAtMillis") else 0L,
                    serviceInstanceId = if (json.has("serviceInstanceId") && !json.isNull("serviceInstanceId")) json.getString("serviceInstanceId") else null,
                    serviceOwnershipEstablishedAtMillis = if (json.has("serviceOwnershipEstablishedAtMillis") && !json.isNull("serviceOwnershipEstablishedAtMillis")) json.getLong("serviceOwnershipEstablishedAtMillis") else null
                )
            } catch (e: Exception) {
                Log.e(TAG, "Failed to deserialize AlarmMissionSession", e)
                null
            }
        }
    }

    fun toJson(): String {
        return JSONObject().apply {
            put("ruleId", ruleId)
            put("occurrenceId", occurrenceId)
            put("sessionToken", sessionToken)
            put("missionRequired", missionRequired)
            if (missionType != null) put("missionType", missionType)
            if (missionTarget != null) put("missionTarget", missionTarget)
            if (missionDhikrText != null) put("missionDhikrText", missionDhikrText)
            put("missionInactivityTimeoutSeconds", missionInactivityTimeoutSeconds)
            put("missionProgress", missionProgress)
            if (missionSnapshot != null) put("missionSnapshot", missionSnapshot)
            put("missionPhase", missionPhase.name)
            put("state", state.name)
            put("lastMissionActivityAtMillis", lastMissionActivityAtMillis)
            if (muteDeadlineAtMillis != null) put("muteDeadlineAtMillis", muteDeadlineAtMillis)
            put("snoozeAllowed", snoozeAllowed)
            put("snoozeCount", snoozeCount)
            put("maxSnoozeCount", maxSnoozeCount)
            put("createdAtMillis", createdAtMillis)
            put("updatedAtMillis", updatedAtMillis)
            put("lastHeartbeatAtMillis", lastHeartbeatAtMillis)
            if (serviceInstanceId != null) put("serviceInstanceId", serviceInstanceId)
            if (serviceOwnershipEstablishedAtMillis != null) put("serviceOwnershipEstablishedAtMillis", serviceOwnershipEstablishedAtMillis)
        }.toString()
    }

    fun toSnapshot(): AlarmMissionSessionSnapshot {
        return AlarmMissionSessionSnapshot(
            ruleId = ruleId,
            occurrenceId = occurrenceId,
            sessionToken = sessionToken,
            state = state,
            missionPhase = missionPhase,
            missionProgress = missionProgress,
            missionSnapshot = missionSnapshot,
            timeoutSeconds = missionInactivityTimeoutSeconds,
            muteDeadlineAtMillis = muteDeadlineAtMillis
        )
    }

    fun hasIncompleteMission(): Boolean {
        return missionRequired && !state.isTerminal()
    }

    /** True when the session heartbeat has not been updated within [staleTimeoutMs]. */
    fun isHeartbeatStale(nowMillis: Long, staleTimeoutMs: Long): Boolean {
        if (lastHeartbeatAtMillis <= 0L) {
            // Never set — treat as stale only if the session itself is old enough
            return (nowMillis - createdAtMillis) > staleTimeoutMs
        }
        return (nowMillis - lastHeartbeatAtMillis) > staleTimeoutMs
    }
}
