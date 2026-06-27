package com.amaltracker.app

import android.content.Context
import android.content.SharedPreferences
import android.util.Log

fun interface AlarmMissionSessionLogger {
    fun error(message: String, throwable: Throwable?)
}

open class AlarmMissionSessionStore(
    private val prefs: SharedPreferences,
    private val logger: AlarmMissionSessionLogger = AlarmMissionSessionLogger { msg, err -> Log.e(TAG, msg, err) }
) {
    companion object {
        private const val PREFS_NAME = "iam_alarm_mission_prefs"
        private const val SESSION_KEY = "active_session"
        private const val TAG = "AlarmMissionSessionStore"
        private val STORE_LOCK = Any()

        fun create(context: Context): AlarmMissionSessionStore {
            return AlarmMissionSessionStore(context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE))
        }
    }

    private fun safeLogError(message: String, throwable: Throwable? = null) {
        try {
            logger.error(message, throwable)
        } catch (e: Exception) {
            // Ignore logger failure
        }
    }

    private fun validateSession(session: AlarmMissionSession) {
        if (session.ruleId.isBlank() ||
            session.occurrenceId.isBlank() ||
            session.sessionToken.isBlank()) {
            throw IllegalArgumentException("Rule, occurrence, or session token cannot be blank")
        }
        if (session.missionProgress < 0) throw IllegalArgumentException("missionProgress cannot be negative")
        if (session.missionInactivityTimeoutSeconds <= 0) throw IllegalArgumentException("missionInactivityTimeoutSeconds must be > 0")
        if (session.snoozeCount < 0) throw IllegalArgumentException("snoozeCount cannot be negative")
        if (session.maxSnoozeCount < 0) throw IllegalArgumentException("maxSnoozeCount cannot be negative")
        if (session.snoozeCount > session.maxSnoozeCount) throw IllegalArgumentException("snoozeCount > maxSnoozeCount")
        if (session.missionTarget != null && session.missionTarget <= 0) throw IllegalArgumentException("missionTarget must be positive")
        if (session.updatedAtMillis < session.createdAtMillis) throw IllegalArgumentException("updatedAtMillis < createdAtMillis")
    }

    open fun saveSession(session: AlarmMissionSession): Boolean = synchronized(STORE_LOCK) {
        try {
            validateSession(session)
        } catch (e: Exception) {
            safeLogError("Session validation failed before save", e)
            return false
        }

        return try {
            val json = session.toJson()
            val success = prefs.edit().putString(SESSION_KEY, json).commit()
            if (!success) {
                safeLogError("Synchronous write of session failed (commit returned false).", null)
            }
            success
        } catch (e: Exception) {
            safeLogError("Failed to serialize and save session", e)
            false
        }
    }

    open fun readSession(): AlarmMissionSession? = synchronized(STORE_LOCK) {
        try {
            val jsonString = prefs.getString(SESSION_KEY, null) ?: return null
            val session = AlarmMissionSession.fromJson(jsonString)
            if (session == null) {
                safeLogError("Corrupt session data encountered, clearing it safely.", Exception("fromJson returned null"))
                clearSessionInternal()
                return null
            }
            validateSession(session)
            return session
        } catch (e: Exception) {
            safeLogError("Corrupt session data encountered, clearing it safely.", e)
            clearSessionInternal()
            return null
        }
    }

    open fun updateSessionSafely(updater: (AlarmMissionSession) -> AlarmMissionSession?): Boolean = synchronized(STORE_LOCK) {
        val current = readSession() ?: return false
        val next = updater(current) ?: return false

        try {
            validateSession(next)
        } catch (e: Exception) {
            safeLogError("Updater returned invalid session", e)
            return false
        }

        return saveSession(next)
    }

    /** 
     * Atomically updates only [lastHeartbeatAtMillis] without touching other session fields.
     * Identity-safe heartbeat: rejects if ruleId, occurrenceId, sessionToken, or serviceInstanceId mismatches.
     */
    open fun updateHeartbeat(
        ruleId: String,
        occurrenceId: String,
        sessionToken: String,
        serviceInstanceId: String,
        nowMillis: Long
    ): Boolean = synchronized(STORE_LOCK) {
        val current = readSession() ?: return false
        if (current.state.isTerminal()) return false
        
        if (current.ruleId != ruleId || 
            current.occurrenceId != occurrenceId || 
            current.sessionToken != sessionToken || 
            current.serviceInstanceId != serviceInstanceId) {
            safeLogError("Heartbeat rejected: identity mismatch. Expected [${current.ruleId}/${current.occurrenceId}/${current.sessionToken}/${current.serviceInstanceId}], got [$ruleId/$occurrenceId/$sessionToken/$serviceInstanceId]")
            return false
        }
        
        val updated = current.copy(lastHeartbeatAtMillis = nowMillis)
        return try {
            prefs.edit().putString(SESSION_KEY, updated.toJson()).commit()
        } catch (e: Exception) {
            safeLogError("Failed to update heartbeat", e)
            false
        }
    }

    open fun clearSession(): Boolean = synchronized(STORE_LOCK) {
        return clearSessionInternal()
    }

    private fun clearSessionInternal(): Boolean {
        return try {
            val success = prefs.edit().remove(SESSION_KEY).commit()
            if (!success) {
                safeLogError("Synchronous clear of session failed (commit returned false).", null)
            }
            success
        } catch (e: Exception) {
            safeLogError("Exception during clearSessionInternal", e)
            false
        }
    }

    fun hasIncompleteMission(): Boolean = synchronized(STORE_LOCK) {
        return readSession()?.hasIncompleteMission() == true
    }
}
