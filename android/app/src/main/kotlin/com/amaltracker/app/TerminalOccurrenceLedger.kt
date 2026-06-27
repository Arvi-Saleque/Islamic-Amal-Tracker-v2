package com.amaltracker.app

import android.content.Context
import android.content.SharedPreferences
import android.util.Log

enum class TerminalOccurrenceState {
    DISMISSED,
    SNOOZED,
    COMPLETED,
    FAILED,
    STALE,
    CANCELLED
}

/**
 * A persistent ledger that definitively records when an alarm occurrence has reached a terminal state.
 * This prevents duplicate delivery of broadcasts from AlarmManager from attempting to revive
 * an occurrence that was already handled.
 */
class TerminalOccurrenceLedger(private val prefs: SharedPreferences) {
    companion object {
        private const val PREFS_NAME = "iam_terminal_occurrence_ledger"
        private const val TAG = "TerminalLedger"
        
        // TTL for ledger entries (e.g., 48 hours)
        private const val LEDGER_TTL_MILLIS = 48 * 60 * 60 * 1000L

        fun create(context: Context): TerminalOccurrenceLedger {
            return TerminalOccurrenceLedger(context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE))
        }
    }

    private fun getCompositeId(ruleId: String, occurrenceId: String): String {
        return "${ruleId}_${occurrenceId}"
    }

    /**
     * Records an occurrence as having reached a terminal state.
     * Overwrites any existing state for this occurrence.
     * Returns true if successfully persisted.
     */
    fun recordTerminalState(ruleId: String, occurrenceId: String, state: TerminalOccurrenceState, nowMillis: Long): Boolean {
        if (ruleId.isBlank() || occurrenceId.isBlank()) return false
        val compositeId = getCompositeId(ruleId, occurrenceId)
        val value = "${state.name}|$nowMillis"
        val success = prefs.edit().putString(compositeId, value).commit()
        if (System.currentTimeMillis() % 10 < 2) { // 20% chance to prune
            prune(nowMillis)
        }
        if (success) {
            Log.i(TAG, "Recorded terminal state [$state] for $compositeId")
        } else {
            Log.e(TAG, "Failed to persist terminal state for $compositeId")
        }
        return success
    }

    /**
     * Removes the terminal state for an occurrence (e.g. during a rollback).
     * Returns true if successfully removed.
     */
    fun removeTerminalState(ruleId: String, occurrenceId: String): Boolean {
        if (ruleId.isBlank() || occurrenceId.isBlank()) return false
        val compositeId = getCompositeId(ruleId, occurrenceId)
        if (!prefs.contains(compositeId)) return true // Already gone
        
        val success = prefs.edit().remove(compositeId).commit()
        if (success) {
            Log.i(TAG, "Removed terminal state for $compositeId")
        } else {
            Log.e(TAG, "Failed to remove terminal state for $compositeId")
        }
        return success
    }

    /**
     * Returns true if the occurrence is recorded as terminal.
     */
    fun isTerminal(ruleId: String, occurrenceId: String): Boolean {
        if (ruleId.isBlank() || occurrenceId.isBlank()) return false
        return prefs.contains(getCompositeId(ruleId, occurrenceId))
    }

    /**
     * Returns the terminal state if recorded, else null.
     */
    fun getTerminalState(ruleId: String, occurrenceId: String): TerminalOccurrenceState? {
        if (ruleId.isBlank() || occurrenceId.isBlank()) return null
        val value = prefs.getString(getCompositeId(ruleId, occurrenceId), null) ?: return null
        val parts = value.split("|")
        if (parts.isEmpty()) return null
        return try {
            TerminalOccurrenceState.valueOf(parts[0])
        } catch (e: Exception) {
            null
        }
    }

    /**
     * Prunes entries older than the TTL.
     */
    fun prune(nowMillis: Long) {
        val editor = prefs.edit()
        var prunedCount = 0
        val allEntries = prefs.all
        
        for ((key, valueObj) in allEntries) {
            val value = valueObj as? String ?: continue
            val parts = value.split("|")
            if (parts.size >= 2) {
                val timestamp = parts[1].toLongOrNull()
                if (timestamp != null && (nowMillis - timestamp > LEDGER_TTL_MILLIS)) {
                    editor.remove(key)
                    prunedCount++
                }
            }
        }
        
        if (prunedCount > 0) {
            editor.apply()
            Log.i(TAG, "Pruned $prunedCount expired entries from the ledger.")
        }
    }
}
