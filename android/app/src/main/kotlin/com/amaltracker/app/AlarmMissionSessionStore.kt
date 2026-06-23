package com.amaltracker.app

import android.content.Context
import android.content.SharedPreferences
import android.util.Log
import org.json.JSONObject

class AlarmMissionSessionStore(private val prefs: SharedPreferences) {
    companion object {
        private const val PREFS_NAME = "iam_alarm_mission_prefs"
        private const val SESSION_KEY = "active_session"
        private const val TAG = "AlarmMissionSessionStore"
        private val STORE_LOCK = Any()

        fun create(context: Context): AlarmMissionSessionStore {
            return AlarmMissionSessionStore(context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE))
        }
    }

    fun saveSession(session: AlarmMissionSession): Boolean = synchronized(STORE_LOCK) {
        return try {
            val json = JSONObject().apply {
                put("ruleId", session.ruleId)
                put("occurrenceId", session.occurrenceId)
                put("sessionToken", session.sessionToken)
                put("missionRequired", session.missionRequired)
                if (session.missionType != null) put("missionType", session.missionType)
                if (session.missionTarget != null) put("missionTarget", session.missionTarget)
                if (session.missionDhikrText != null) put("missionDhikrText", session.missionDhikrText)
                put("missionProgress", session.missionProgress)
                if (session.missionSnapshot != null) put("missionSnapshot", session.missionSnapshot)
                put("missionPhase", session.missionPhase.name)
                put("state", session.state.name)
                put("lastMissionActivityAtMillis", session.lastMissionActivityAtMillis)
                if (session.muteDeadlineAtMillis != null) put("muteDeadlineAtMillis", session.muteDeadlineAtMillis)
                put("snoozeAllowed", session.snoozeAllowed)
                put("snoozeCount", session.snoozeCount)
                put("maxSnoozeCount", session.maxSnoozeCount)
                put("createdAtMillis", session.createdAtMillis)
                put("updatedAtMillis", session.updatedAtMillis)
            }
            val success = prefs.edit().putString(SESSION_KEY, json.toString()).commit()
            if (!success) {
                Log.e(TAG, "Synchronous write of session failed (commit returned false).")
            }
            success
        } catch (e: Exception) {
            Log.e(TAG, "Failed to serialize and save session", e)
            false
        }
    }

    fun readSession(): AlarmMissionSession? = synchronized(STORE_LOCK) {
        val jsonString = prefs.getString(SESSION_KEY, null) ?: return null

        try {
            val json = JSONObject(jsonString)
            val session = AlarmMissionSession(
                ruleId = json.getString("ruleId"),
                occurrenceId = json.getString("occurrenceId"),
                sessionToken = json.getString("sessionToken"),
                missionRequired = json.getBoolean("missionRequired"),
                missionType = if (json.has("missionType")) json.getString("missionType") else null,
                missionTarget = if (json.has("missionTarget")) json.getInt("missionTarget") else null,
                missionDhikrText = if (json.has("missionDhikrText")) json.getString("missionDhikrText") else null,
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
                updatedAtMillis = json.getLong("updatedAtMillis")
            )

            if (session.ruleId.isBlank() || 
                session.occurrenceId.isBlank() || 
                session.sessionToken.isBlank()) {
                throw IllegalArgumentException("Rule, occurrence or session token cannot be blank")
            }
            if (session.missionProgress < 0) throw IllegalArgumentException("missionProgress cannot be negative")
            if (session.snoozeCount < 0) throw IllegalArgumentException("snoozeCount cannot be negative")
            if (session.maxSnoozeCount < 0) throw IllegalArgumentException("maxSnoozeCount cannot be negative")
            if (session.snoozeCount > session.maxSnoozeCount) throw IllegalArgumentException("snoozeCount > maxSnoozeCount")
            if (session.missionTarget != null && session.missionTarget <= 0) throw IllegalArgumentException("missionTarget must be positive")
            if (session.updatedAtMillis < session.createdAtMillis) throw IllegalArgumentException("updatedAtMillis < createdAtMillis")

            return session
        } catch (e: Exception) {
            Log.e(TAG, "Corrupt session data encountered, clearing it safely.", e)
            clearSessionInternal()
            return null
        }
    }

    fun updateSessionSafely(updater: (AlarmMissionSession) -> AlarmMissionSession?): Boolean = synchronized(STORE_LOCK) {
        val current = readSession() ?: return false
        val next = updater(current)
        if (next != null) {
            return saveSession(next)
        }
        return false
    }

    fun clearSession(): Boolean = synchronized(STORE_LOCK) {
        return clearSessionInternal()
    }

    private fun clearSessionInternal(): Boolean {
        val success = prefs.edit().remove(SESSION_KEY).commit()
        if (!success) {
            Log.e(TAG, "Synchronous clear of session failed (commit returned false).")
        }
        return success
    }

    fun hasIncompleteMission(): Boolean = synchronized(STORE_LOCK) {
        return readSession()?.hasIncompleteMission() == true
    }
}
