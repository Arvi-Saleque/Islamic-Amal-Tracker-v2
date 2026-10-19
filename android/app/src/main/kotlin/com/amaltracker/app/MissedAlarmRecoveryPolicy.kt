package com.amaltracker.app

/**
 * Decides which strong alarms missed while the phone was off still ring once
 * it boots. Without a limit, a Fajr alarm would ring at 9 AM after a night
 * with the phone off, and several missed days would ring one after another.
 */
object MissedAlarmRecoveryPolicy {
    /** A missed alarm rings after boot only if it is at most this late. */
    const val MAX_LATENESS_MILLIS: Long = 60L * 60L * 1000L

    /**
     * Returns the occurrence id of one rule that should still ring, or `null`.
     * Only the latest past-due occurrence is considered, and only if it is at
     * most [MAX_LATENESS_MILLIS] late. [pastDue] holds (occurrenceId, trigger
     * time in millis) pairs whose time is not after [nowMillis].
     */
    fun occurrenceToRing(pastDue: List<Pair<String, Long>>, nowMillis: Long): String? {
        val latest = pastDue.maxByOrNull { it.second } ?: return null
        return if (nowMillis - latest.second <= MAX_LATENESS_MILLIS) latest.first else null
    }
}
