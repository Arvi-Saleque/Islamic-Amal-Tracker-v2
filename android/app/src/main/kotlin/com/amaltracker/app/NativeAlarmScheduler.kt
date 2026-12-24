package com.amaltracker.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.util.Log
import java.text.SimpleDateFormat
import java.util.HashSet
import java.util.Locale

data class NativeAlarmScheduleResult(
    val exactAlarmScheduled: Boolean,
    val fallbackScheduled: Boolean,
    val exactAlarmPermissionAvailable: Boolean,
    val failureReason: String?
) {
    val isSuccess: Boolean get() = exactAlarmScheduled || fallbackScheduled
}

data class SnoozeScheduleResult(
    val status: SnoozeScheduleStatus,
    val handoff: AlarmTerminalHandoffResult? = null
)

enum class SnoozeScheduleStatus {
    SCHEDULED,
    REJECTED_IDENTITY,
    REJECTED_STATE,
    SESSION_PERSISTENCE_FAILED,
    NEW_SCHEDULE_FAILED,
    COMPENSATION_FAILED,
    STATE_TRANSITION_FAILED,
    OLD_OCCURRENCE_CLEANUP_FAILED
}


object NativeAlarmScheduler {
    private const val PREFS_NAME = "iam_native_alarms_prefs"
    private const val LOGOUT_CLEANUP_PENDING = "account_logout_cleanup_pending"
    private const val LAST_STANDARD_WAKE_SCHEDULED_AT = "lastStandardWakeScheduledAt"
    private const val LAST_STANDARD_WAKE_RULE_ID = "lastStandardWakeRuleId"
    private const val LAST_STANDARD_WAKE_NOTIFICATION_ID = "lastStandardWakeNotificationId"
    private const val LAST_STANDARD_WAKE_TRIGGER_AT_MILLIS = "lastStandardWakeTriggerAtMillis"
    private const val LAST_STANDARD_WAKE_SCHEDULE_ERROR = "lastStandardWakeScheduleError"
    private const val LAST_STANDARD_WAKE_REQUEST_CODE = "lastStandardWakeRequestCode"
    private const val LAST_STANDARD_WAKE_PENDING_INTENT_ACTION = "lastStandardWakePendingIntentAction"
    private const val STANDARD_WAKE_ACTION = "com.amaltracker.app.STANDARD_WAKE"
    private const val STANDARD_WAKE_REQUEST_CODE_PREFIX = "standard_wake_request_code_"
    private const val STANDARD_WAKE_NOTIFICATION_RULE_PREFIX = "standard_wake_rule_for_notification_"
    private const val ACTIVE_STANDARD_WAKE_RULE_IDS = "active_standard_wake_rule_ids"
    private const val STANDARD_WAKE_IDS_PREFIX = "standard_wake_ids_"
    private const val STANDARD_WAKE_TRIGGER_PREFIX = "standard_wake_trigger_"
    private const val STANDARD_WAKE_OCCURRENCE_PREFIX = "standard_wake_occurrence_"
    private const val STANDARD_WAKE_SCHEDULED_TRIGGER_PREFIX = "standard_wake_scheduled_trigger_"
    private const val STANDARD_WAKE_SPEC_PREFIX = "standard_wake_spec_"

    fun isAccountLogoutPending(context: Context): Boolean =
        getPrefs(context).getBoolean(LOGOUT_CLEANUP_PENDING, false)

    fun isStrongOccurrenceScheduled(context: Context, ruleId: String, occurrenceId: String): Boolean =
        !isAccountLogoutPending(context) &&
            (getPrefs(context).getStringSet("strong_occurrences_$ruleId", emptySet())
                ?.contains(occurrenceId) == true)

    fun isStandardWakeScheduled(context: Context, ruleId: String, notificationId: Int): Boolean =
        !isAccountLogoutPending(context) &&
            getPrefs(context).getString("$STANDARD_WAKE_NOTIFICATION_RULE_PREFIX$notificationId", null) == ruleId

    fun strongAlarmRequestCode(ruleId: String, occurrenceId: String): Int {
        val input = "$ruleId:$occurrenceId"
        var hash = 17
        for (char in input) {
            hash = (hash * 31 + char.code) and 0x7fffffff
        }
        return if (hash == 0) 1 else hash
    }

    internal fun scheduleStrongAlarmOccurrenceOnly(
        context: Context,
        payloadObj: StrongAlarmPayload
    ): NativeAlarmScheduleResult {
        if (getPrefs(context).getBoolean(LOGOUT_CLEANUP_PENDING, false)) {
            return NativeAlarmScheduleResult(false, false, false, "ACCOUNT_LOGOUT_PENDING")
        }
        val ruleId = payloadObj.ruleId
        val occurrenceId = payloadObj.occurrenceId
        val triggerAtMillis = payloadObj.triggerAtMillis
        Log.d("NativeAlarmScheduler", "Scheduling strong alarm for rule $ruleId, occurrence $occurrenceId at $triggerAtMillis")
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return NativeAlarmScheduleResult(false, false, false, "ALARM_SERVICE unavailable")

        val requestCode = strongAlarmRequestCode(ruleId, occurrenceId)

        val intent = Intent(context, AlarmReceiver::class.java).apply {
            payloadObj.toIntentExtras(this)
        }

        // IDENTITY CONTRACT:
        // Strong alarms use deterministic requestCode from ruleId + occurrenceId.
        // This ensures rescheduling the same occurrence overwrites existing PendingIntent.
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // Strong Alarm uses setAlarmClock for user-visible alarm behavior.
        // The app intentionally declares SCHEDULE_EXACT_ALARM, not USE_EXACT_ALARM,
        // to avoid unnecessary Play policy risk. Exact alarm availability is surfaced
        // through Reminder Reliability diagnostics.
        val showIntent = PendingIntent.getActivity(
            context,
            requestCode xor 0x7777777,
            Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        var exactScheduled = false
        var fallbackScheduled = false
        var reason: String? = null

        try {
            alarmManager.setAlarmClock(
                AlarmManager.AlarmClockInfo(triggerAtMillis, showIntent),
                pendingIntent
            )
            exactScheduled = true
        } catch (e: SecurityException) {
            Log.e("NativeAlarmScheduler", "SecurityException scheduling exact alarm: ${e.message}, falling back to setAndAllowWhileIdle")
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMillis,
                        pendingIntent
                    )
                } else {
                    alarmManager.set(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMillis,
                        pendingIntent
                    )
                }
                fallbackScheduled = true
                reason = "Exact alarm failed (${e.javaClass.simpleName}), fallback used."
            } catch (ex: Exception) {
                Log.e("NativeAlarmScheduler", "Failed scheduling fallback alarm: ${ex.message}")
                reason = "Exact failed, and fallback failed: ${ex.message}"
            }
        } catch (e: Exception) {
            Log.e("NativeAlarmScheduler", "Exception scheduling alarm: ${e.message}")
            reason = e.message
        }

        val exactAlarmAvailable = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            alarmManager.canScheduleExactAlarms()
        } else {
            true
        }

        return NativeAlarmScheduleResult(exactScheduled, fallbackScheduled, exactAlarmAvailable, reason)
    }

    fun scheduleStrongAlarm(
        context: Context,
        payloadObj: StrongAlarmPayload
    ): NativeAlarmScheduleResult {
        if (getPrefs(context).getBoolean(LOGOUT_CLEANUP_PENDING, false)) {
            return NativeAlarmScheduleResult(false, false, false, "ACCOUNT_LOGOUT_PENDING")
        }
        val scheduleResult = scheduleStrongAlarmOccurrenceOnly(context, payloadObj)

        if (!scheduleResult.isSuccess) {
            removeAlarmOccurrenceMetadata(
                context,
                payloadObj.ruleId,
                payloadObj.occurrenceId
            )
            return scheduleResult
        }

        // A reminder update can cancel an occurrence and then schedule the same
        // deterministic identity again. The previous CANCELLED/STALE ledger
        // entry must not suppress this newly scheduled occurrence.
        val ledgerReset = TerminalOccurrenceLedger.create(context)
            .removeTerminalState(payloadObj.ruleId, payloadObj.occurrenceId)

        if (!ledgerReset) {
            cancelStrongAlarmOccurrenceOnly(
                context,
                payloadObj.ruleId,
                payloadObj.occurrenceId
            )
            removeAlarmOccurrenceMetadata(
                context,
                payloadObj.ruleId,
                payloadObj.occurrenceId
            )

            return NativeAlarmScheduleResult(
                exactAlarmScheduled = false,
                fallbackScheduled = false,
                exactAlarmPermissionAvailable =
                    scheduleResult.exactAlarmPermissionAvailable,
                failureReason = "TERMINAL_LEDGER_RESET_FAILED"
            )
        }

        saveAlarmMetadata(context, payloadObj)
        return scheduleResult
    }

    /**
     * Schedules the same wall-clock time one week after [fired] when it is a
     * fixed-time strong alarm (see [FixedStrongAlarmRollover]), so the alarm
     * keeps ringing even if the app is never opened. Title, labels, tone and
     * mission are copied from [fired]. Does nothing for other alarms or when
     * that occurrence is already scheduled.
     */
    fun scheduleNextWeekOccurrence(
        context: Context,
        fired: StrongAlarmPayload,
        nowMillis: Long = System.currentTimeMillis()
    ) {
        val next = FixedStrongAlarmRollover.next(
            ruleId = fired.ruleId,
            occurrenceId = fired.occurrenceId,
            scheduleType = FixedStrongAlarmRollover.scheduleTypeOf(fired.payload),
            nowMillis = nowMillis,
            zone = java.time.ZoneId.systemDefault()
        ) ?: return
        if (isStrongOccurrenceScheduled(context, fired.ruleId, next.occurrenceId)) return

        val nextPayload = fired.copy(
            occurrenceId = next.occurrenceId,
            triggerAtMillis = next.triggerAtMillis,
            payload = NativeReminderEventStore.payloadForTrigger(
                fired.payload,
                next.triggerAtMillis,
                next.occurrenceId
            )
        )
        val result = scheduleStrongAlarm(context, nextPayload)
        if (!result.isSuccess) {
            Log.w(
                "NativeAlarmScheduler",
                "Could not roll strong alarm ${fired.occurrenceId} over to ${next.occurrenceId}: ${result.failureReason}"
            )
        }
    }

    fun cancelStrongAlarm(context: Context, ruleId: String): Boolean {
        Log.d("NativeAlarmScheduler", "Canceling all occurrences for strong alarm rule $ruleId")
        val prefs = getPrefs(context)
        val occurrences = prefs.getStringSet("strong_occurrences_$ruleId", HashSet<String>()) ?: HashSet<String>()
        // The app's start-up reschedule cancels every occurrence of each rule.
        // The one whose mission is ringing now stays: cancelling it marked it
        // CANCELLED and dropped its data, so after a reboot or a killed app
        // it never rang again.
        val keep = ringingOccurrenceToKeep(context, ruleId)
        var success = true
        for (occurrenceId in occurrences.toList()) {
            if (occurrenceId == keep) continue
            success = cancelStrongAlarmOccurrence(context, ruleId, occurrenceId) && success
        }
        if (keep != null && occurrences.contains(keep)) {
            Log.i("NativeAlarmScheduler", "Kept ringing mission occurrence $keep of rule $ruleId")
            prefs.edit().putStringSet("strong_occurrences_$ruleId", HashSet(setOf(keep))).apply()
        } else {
            removeAlarmMetadata(context, ruleId)
        }
        PendingAlarmQueue.create(context).cancelByRuleId(ruleId, System.currentTimeMillis())
        return success
    }

    /** See [AlarmGuardPolicy.ringingOccurrenceToKeep]. */
    private fun ringingOccurrenceToKeep(context: Context, ruleId: String): String? {
        val session = try {
            AlarmMissionSessionStore.create(context).readSession()
        } catch (e: Exception) {
            null
        } ?: return null
        return AlarmGuardPolicy.ringingOccurrenceToKeep(
            ruleId = ruleId,
            sessionRuleId = session.ruleId,
            sessionOccurrenceId = session.occurrenceId,
            missionRequired = session.missionRequired,
            terminal = session.state.isTerminal(),
            sessionCreatedAtMillis = session.createdAtMillis,
            nowMillis = System.currentTimeMillis()
        )
    }

    /**
     * The stored alarm of one occurrence, as it was scheduled; null when its
     * data is gone (dismissed, cancelled).
     */
    fun loadStrongAlarmPayload(context: Context, ruleId: String, occurrenceId: String): StrongAlarmPayload? {
        val prefs = getPrefs(context)
        if (!prefs.contains("strong_alarm_${ruleId}_${occurrenceId}_time")) return null
        val title = prefs.getString("strong_alarm_${ruleId}_${occurrenceId}_title", null) ?: context.getString(R.string.alarm_fallback_title)
        val body = prefs.getString("strong_alarm_${ruleId}_${occurrenceId}_body", "") ?: ""
        val time = prefs.getLong("strong_alarm_${ruleId}_${occurrenceId}_time", 0L)
        val payload = prefs.getString("strong_alarm_${ruleId}_${occurrenceId}_payload", "") ?: ""
        val dismissLabel = prefs.getString("strong_alarm_${ruleId}_${occurrenceId}_dismiss_label", null) ?: context.getString(R.string.alarm_action_dismiss)
        val snoozeLabel = prefs.getString("strong_alarm_${ruleId}_${occurrenceId}_snooze_label", null) ?: context.getString(R.string.alarm_action_snooze)
        val snoozeMinutes = getSnoozeMinutes(context, ruleId, occurrenceId) ?: 5
        val tone = prefs.getString("strong_alarm_${ruleId}_${occurrenceId}_tone", "default") ?: "default"
        return StrongAlarmPayload(
            ruleId = ruleId,
            occurrenceId = occurrenceId,
            title = title,
            body = body,
            triggerAtMillis = time,
            payload = payload,
            dismissLabel = dismissLabel,
            snoozeLabel = snoozeLabel,
            snoozeMinutes = snoozeMinutes,
            tone = tone,
            missionRequired = prefs.getBoolean("strong_alarm_${ruleId}_${occurrenceId}_missionRequired", false),
            missionType = prefs.getString("strong_alarm_${ruleId}_${occurrenceId}_missionType", null),
            missionTarget = if (prefs.contains("strong_alarm_${ruleId}_${occurrenceId}_missionTarget")) prefs.getInt("strong_alarm_${ruleId}_${occurrenceId}_missionTarget", 0) else null,
            missionDhikrText = prefs.getString("strong_alarm_${ruleId}_${occurrenceId}_missionDhikrText", null),
            missionInactivityTimeoutSeconds = prefs.getInt("strong_alarm_${ruleId}_${occurrenceId}_missionInactivityTimeoutSeconds", 30),
            snoozeAllowed = prefs.getBoolean("strong_alarm_${ruleId}_${occurrenceId}_snoozeAllowed", true),
            maxSnoozeCount = prefs.getInt("strong_alarm_${ruleId}_${occurrenceId}_maxSnoozeCount", 2)
        )
    }

    /** Cancels this app's reminder alarms before account rows are removed. */
    fun cancelAllAccountAlarmsForSignOut(context: Context): Boolean {
        val prefs = getPrefs(context)
        // Commit before cancelling so a process death cannot let BootReceiver
        // recreate User A's alarm from metadata that has not been cleared yet.
        if (!prefs.edit().putBoolean(LOGOUT_CLEANUP_PENDING, true).commit()) return false
        val queue = PendingAlarmQueue.create(context)
        val now = System.currentTimeMillis()
        val queued = queue.readAll(now)
        var success = true

        val strongRules = prefs.getStringSet("active_strong_rule_ids", emptySet()) ?: emptySet()
        for (ruleId in strongRules.toList()) {
            val occurrences = prefs.getStringSet("strong_occurrences_$ruleId", emptySet()) ?: emptySet()
            for (occurrenceId in occurrences.toList()) {
                success = cancelStrongAlarmOccurrenceOnly(context, ruleId, occurrenceId) && success
            }
        }
        // An alarm can already be in the pending queue while its scheduled
        // metadata was consumed. Its PendingIntent must still be cancelled.
        for (entry in queued) {
            success = cancelStrongAlarmOccurrenceOnly(context, entry.ruleId, entry.occurrenceId) && success
        }

        success = NativeFullScreenReminderScheduler.cancelAll(context) && success
        success = DhikrIntervalScheduler.clearForSignOut(context) && success
        // Salah lock plan, unlocks and state (phase 5a).
        StrictLockScheduler.clear(context)
        // Running notifications of routine times (their titles are account data).
        RoutineStickyScheduler.clear(context)
        // Daily Quran Journey J0: the lock-screen snapshot and its events.
        QuranLockStore.clear(context)
        QuranLockNotifier.cancel(context)

        val wakeRules = prefs.getStringSet(ACTIVE_STANDARD_WAKE_RULE_IDS, emptySet()) ?: emptySet()
        for (ruleId in wakeRules.toList()) {
            val notificationIds = prefs.getStringSet("$STANDARD_WAKE_IDS_PREFIX$ruleId", emptySet()) ?: emptySet()
            for (rawId in notificationIds.toList()) {
                val notificationId = rawId.toIntOrNull() ?: return false
                success = cancelStandardWake(context, notificationId) && success
            }
        }
        if (!success) return false

        AlarmForegroundService.activeInstance?.stopForSignOut()
        context.stopService(Intent(context, AlarmForegroundService::class.java))
        if (!queue.clearForSignOut()) return false
        if (!AlarmMissionSessionStore.create(context).clearSession()) return false
        // Synchronous commit makes BootReceiver unable to restore User A's
        // title, body, or occurrence after a successful return.
        return prefs.edit().clear().putBoolean(LOGOUT_CLEANUP_PENDING, true).commit()
    }

    fun resumeAccountAlarmsForAuthenticatedUser(context: Context): Boolean =
        getPrefs(context).edit().remove(LOGOUT_CLEANUP_PENDING).commit()

    internal fun cancelStrongAlarmOccurrenceOnly(context: Context, ruleId: String, occurrenceId: String): Boolean {
        Log.d("NativeAlarmScheduler", "Canceling strong alarm occurrence $occurrenceId for rule $ruleId without metadata removal")
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return false
        try {
            val requestCode = strongAlarmRequestCode(ruleId, occurrenceId)
            val intent = Intent(context, AlarmReceiver::class.java)
            // IDENTITY CONTRACT MATCH: Reconstruct exactly with FLAG_NO_CREATE
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )
            if (pendingIntent != null) {
                alarmManager.cancel(pendingIntent)
                pendingIntent.cancel()
            }
            return true
        } catch (e: Exception) {
            Log.e("NativeAlarmScheduler", "Error canceling occurrence $occurrenceId for rule $ruleId: ${e.message}")
            return false
        }
    }

    fun cancelStrongAlarmOccurrence(context: Context, ruleId: String, occurrenceId: String): Boolean {
        Log.d("NativeAlarmScheduler", "Canceling strong alarm occurrence $occurrenceId for rule $ruleId")
        val prefs = getPrefs(context)
        val occurrences = prefs.getStringSet("strong_occurrences_$ruleId", HashSet<String>()) ?: HashSet<String>()
        val matches = occurrences.filter { it == occurrenceId || it.startsWith("${occurrenceId}_") }
        if (matches.isEmpty()) {
            val cancelled = cancelStrongAlarmOccurrenceOnly(context, ruleId, occurrenceId)
            if (cancelled) {
                removeAlarmOccurrenceMetadata(context, ruleId, occurrenceId)
                val now = System.currentTimeMillis()
                TerminalOccurrenceLedger.create(context).recordTerminalState(ruleId, occurrenceId, TerminalOccurrenceState.CANCELLED, now)
                PendingAlarmQueue.create(context).removeByOccurrenceId(ruleId, occurrenceId, now)
            }
            return cancelled
        }
        var success = true
        for (match in matches) {
            val cancelled = cancelStrongAlarmOccurrenceOnly(context, ruleId, match)
            if (cancelled) {
                removeAlarmOccurrenceMetadata(context, ruleId, match)
                val now = System.currentTimeMillis()
                TerminalOccurrenceLedger.create(context).recordTerminalState(ruleId, match, TerminalOccurrenceState.CANCELLED, now)
                PendingAlarmQueue.create(context).removeByOccurrenceId(ruleId, match, now)
            } else {
                success = false
            }
        }
        return success
    }

    fun generateSnoozeIdentityAndPayload(
        occurrenceId: String,
        payload: String,
        triggerAtMillis: Long
    ): Pair<String, String> {
        val snoozeOccurrenceId = "${occurrenceId}_snooze_$triggerAtMillis"
        val snoozePayload = NativeReminderEventStore.payloadForTrigger(payload, triggerAtMillis, snoozeOccurrenceId)
        return Pair(snoozeOccurrenceId, snoozePayload)
    }

    data class SnoozeTransactionInput(
        val currentPayload: StrongAlarmPayload,
        val sessionToken: String?,
        val snoozeMinutes: Int
    )

    fun snoozeStrongAlarm(
        context: Context,
        input: SnoozeTransactionInput,
        // Injectables for testing
        scheduleOp: (Context, StrongAlarmPayload) -> Any = NativeAlarmScheduler::scheduleStrongAlarmOccurrenceOnly,
        cancelOp: (Context, StrongAlarmPayload) -> Boolean = NativeAlarmScheduler::cancelStrongAlarmForSnoozeCompensation,
        markSnoozedOp: (Context?, String, String, String?) -> SnoozeSessionTransitionResult = AlarmMissionSessionCoordinator::snoozeInitialRingingSession,
        performHandoffOp: (Context?, AlarmMissionState, AlarmMissionSession) -> AlarmTerminalHandoffResult = AlarmMissionSessionCoordinator::performTerminalHandoff,
        rollbackSnoozedOp: (Context?, String, String, String, AlarmMissionSession) -> LiveMissionCommandResult = { ctx, rId, oId, token, prev -> AlarmMissionSessionCoordinator.rollbackTransition(ctx, rId, oId, token, AlarmMissionState.SNOOZED, MissionPhase.NONE, prev) },
        saveMetadataOp: (Context, StrongAlarmPayload) -> Boolean = NativeAlarmScheduler::saveAlarmMetadataSync,
        removeMetadataOp: (Context, String, String) -> Boolean = NativeAlarmScheduler::removeAlarmOccurrenceMetadataSync
    ): SnoozeScheduleResult {
        val currentPayload = input.currentPayload
        val safeSnoozeMinutes = sanitizeSnoozeMinutes(input.snoozeMinutes)
        val triggerAtMillis = System.currentTimeMillis() + (safeSnoozeMinutes.toLong() * 60L * 1000L)
        val (snoozeOccurrenceId, snoozePayloadStr) = generateSnoozeIdentityAndPayload(currentPayload.occurrenceId, currentPayload.payload, triggerAtMillis)
        Log.d("NativeAlarmScheduler", "Snoozing alarm for rule ${currentPayload.ruleId} occurrence ${currentPayload.occurrenceId} for $safeSnoozeMinutes mins")

        val newPayloadObj = currentPayload.copy(
            occurrenceId = snoozeOccurrenceId,
            triggerAtMillis = triggerAtMillis,
            payload = snoozePayloadStr,
            snoozeMinutes = safeSnoozeMinutes
        )

        val metadataSaved = saveMetadataOp(context, newPayloadObj)
        if (!metadataSaved) {
            return SnoozeScheduleResult(SnoozeScheduleStatus.NEW_SCHEDULE_FAILED)
        }

        if (!currentPayload.missionRequired) {
            val scheduled = scheduleOp(context, newPayloadObj)
            val isSuccess = if (scheduled is NativeAlarmScheduleResult) scheduled.isSuccess else if (scheduled is Boolean) scheduled else false
            if (!isSuccess) {
                val removed = removeMetadataOp(context, newPayloadObj.ruleId, newPayloadObj.occurrenceId)
                return SnoozeScheduleResult(if (removed) SnoozeScheduleStatus.NEW_SCHEDULE_FAILED else SnoozeScheduleStatus.COMPENSATION_FAILED)
            }

            val oldRemoved = removeMetadataOp(context, currentPayload.ruleId, currentPayload.occurrenceId)
            if (oldRemoved) {
                return SnoozeScheduleResult(SnoozeScheduleStatus.SCHEDULED)
            } else {
                val compensated = cancelOp(context, newPayloadObj)
                if (!compensated) return SnoozeScheduleResult(SnoozeScheduleStatus.COMPENSATION_FAILED)
                val oldResaved = saveMetadataOp(context, currentPayload)
                if (!oldResaved) return SnoozeScheduleResult(SnoozeScheduleStatus.COMPENSATION_FAILED)
                return SnoozeScheduleResult(SnoozeScheduleStatus.OLD_OCCURRENCE_CLEANUP_FAILED)
            }
        } else {
            // Mission-required: transactional
            val scheduled = scheduleOp(context, newPayloadObj)
            val isSuccess = if (scheduled is NativeAlarmScheduleResult) scheduled.isSuccess else if (scheduled is Boolean) scheduled else false
            if (!isSuccess) {
                val removed = removeMetadataOp(context, newPayloadObj.ruleId, newPayloadObj.occurrenceId)
                return SnoozeScheduleResult(if (removed) SnoozeScheduleStatus.NEW_SCHEDULE_FAILED else SnoozeScheduleStatus.COMPENSATION_FAILED)
            }

            val transitionResult = markSnoozedOp(context, currentPayload.ruleId, currentPayload.occurrenceId, input.sessionToken)
            when (transitionResult.status) {
                SessionTerminalResult.IDENTITY_MISMATCH -> {
                    val compensated = cancelOp(context, newPayloadObj)
                    return SnoozeScheduleResult(if (compensated) SnoozeScheduleStatus.REJECTED_IDENTITY else SnoozeScheduleStatus.COMPENSATION_FAILED)
                }
                SessionTerminalResult.ALREADY_TERMINAL, SessionTerminalResult.NO_SESSION -> {
                    val compensated = cancelOp(context, newPayloadObj)
                    return SnoozeScheduleResult(if (compensated) SnoozeScheduleStatus.REJECTED_STATE else SnoozeScheduleStatus.COMPENSATION_FAILED)
                }
                SessionTerminalResult.PERSISTENCE_FAILED -> {
                    Log.e("NativeAlarmScheduler", "Persistence failed while marking session SNOOZED for [${currentPayload.ruleId}/${currentPayload.occurrenceId}].")
                    val compensated = cancelOp(context, newPayloadObj)
                    if (!compensated) {
                        Log.e("NativeAlarmScheduler", "COMPENSATION FAILED: failed to cancel new snooze occurrence [${newPayloadObj.ruleId}/${newPayloadObj.occurrenceId}].")
                        return SnoozeScheduleResult(SnoozeScheduleStatus.COMPENSATION_FAILED)
                    }
                    return SnoozeScheduleResult(SnoozeScheduleStatus.SESSION_PERSISTENCE_FAILED)
                }
                SessionTerminalResult.TRANSITIONED -> {
                    val oldRemoved = removeMetadataOp(context, currentPayload.ruleId, currentPayload.occurrenceId)
                    if (oldRemoved) {
                        val updatedSession = transitionResult.previousSession!!.copy(state = AlarmMissionState.SNOOZED)
                        val handoff = performHandoffOp(context, AlarmMissionState.SNOOZED, updatedSession)
                        return SnoozeScheduleResult(SnoozeScheduleStatus.SCHEDULED, handoff)
                    } else {
                        val compensated = cancelOp(context, newPayloadObj)
                        if (!compensated) return SnoozeScheduleResult(SnoozeScheduleStatus.COMPENSATION_FAILED)
                        val rollbackResult = rollbackSnoozedOp(context, currentPayload.ruleId, currentPayload.occurrenceId, input.sessionToken ?: "", transitionResult.previousSession!!)
                        if (rollbackResult != LiveMissionCommandResult.TRANSITIONED) return SnoozeScheduleResult(SnoozeScheduleStatus.COMPENSATION_FAILED)
                        val oldResaved = saveMetadataOp(context, currentPayload)
                        if (!oldResaved) return SnoozeScheduleResult(SnoozeScheduleStatus.COMPENSATION_FAILED)
                        return SnoozeScheduleResult(SnoozeScheduleStatus.OLD_OCCURRENCE_CLEANUP_FAILED)
                    }
                }
                else -> {
                    val compensated = cancelOp(context, newPayloadObj)
                    return SnoozeScheduleResult(if (compensated) SnoozeScheduleStatus.STATE_TRANSITION_FAILED else SnoozeScheduleStatus.COMPENSATION_FAILED)
                }
            }
        }
    }

    private fun verifyOrSynchronouslyRemoveNewOccurrenceMetadata(
        context: Context,
        ruleId: String,
        occurrenceId: String
    ): Boolean {
        return removeAlarmOccurrenceMetadataSync(context, ruleId, occurrenceId)
    }

    private fun cancelStrongAlarmForSnoozeCompensation(context: Context, payloadObj: StrongAlarmPayload): Boolean {
        val cancelled = cancelStrongAlarmOccurrenceOnly(context, payloadObj.ruleId, payloadObj.occurrenceId)
        if (!cancelled) {
            return false
        }
        return verifyOrSynchronouslyRemoveNewOccurrenceMetadata(context, payloadObj.ruleId, payloadObj.occurrenceId)
    }

    fun saveAlarmMetadataSync(context: Context, payloadObj: StrongAlarmPayload): Boolean {
        val ruleId = payloadObj.ruleId
        val occurrenceId = payloadObj.occurrenceId
        val prefs = getPrefs(context)
        val activeRules = prefs.getStringSet("active_strong_rule_ids", HashSet<String>()) ?: HashSet<String>()
        val updatedRules = HashSet(activeRules)
        updatedRules.add(ruleId)

        val occurrences = prefs.getStringSet("strong_occurrences_$ruleId", HashSet<String>()) ?: HashSet<String>()
        val updatedOccurrences = HashSet(occurrences)
        updatedOccurrences.add(occurrenceId)

        return prefs.edit().apply {
            putStringSet("active_strong_rule_ids", updatedRules)
            putStringSet("strong_occurrences_$ruleId", updatedOccurrences)
            putString("strong_alarm_${ruleId}_${occurrenceId}_title", payloadObj.title)
            putString("strong_alarm_${ruleId}_${occurrenceId}_body", payloadObj.body)
            putLong("strong_alarm_${ruleId}_${occurrenceId}_time", payloadObj.triggerAtMillis)
            putString("strong_alarm_${ruleId}_${occurrenceId}_payload", payloadObj.payload)
            putString("strong_alarm_${ruleId}_${occurrenceId}_dismiss_label", payloadObj.dismissLabel)
            putString("strong_alarm_${ruleId}_${occurrenceId}_snooze_label", payloadObj.snoozeLabel)
            putInt("strong_alarm_${ruleId}_${occurrenceId}_snooze_minutes", sanitizeSnoozeMinutes(payloadObj.snoozeMinutes))
            putString("strong_alarm_${ruleId}_${occurrenceId}_tone", payloadObj.tone)
            putBoolean("strong_alarm_${ruleId}_${occurrenceId}_missionRequired", payloadObj.missionRequired)
            if (payloadObj.missionType != null) putString("strong_alarm_${ruleId}_${occurrenceId}_missionType", payloadObj.missionType) else remove("strong_alarm_${ruleId}_${occurrenceId}_missionType")
            if (payloadObj.missionTarget != null) putInt("strong_alarm_${ruleId}_${occurrenceId}_missionTarget", payloadObj.missionTarget) else remove("strong_alarm_${ruleId}_${occurrenceId}_missionTarget")
            if (payloadObj.missionDhikrText != null) putString("strong_alarm_${ruleId}_${occurrenceId}_missionDhikrText", payloadObj.missionDhikrText) else remove("strong_alarm_${ruleId}_${occurrenceId}_missionDhikrText")
            putInt("strong_alarm_${ruleId}_${occurrenceId}_missionInactivityTimeoutSeconds", payloadObj.missionInactivityTimeoutSeconds)
            putBoolean("strong_alarm_${ruleId}_${occurrenceId}_snoozeAllowed", payloadObj.snoozeAllowed)
            putInt("strong_alarm_${ruleId}_${occurrenceId}_maxSnoozeCount", payloadObj.maxSnoozeCount)
        }.commit()
    }

    fun removeAlarmOccurrenceMetadataSync(context: Context, ruleId: String, occurrenceId: String): Boolean {
        val prefs = getPrefs(context)
        val occurrences = prefs.getStringSet("strong_occurrences_$ruleId", HashSet<String>()) ?: HashSet<String>()
        if (!occurrences.contains(occurrenceId)) {
            // Already removed or doesn't exist
            return true
        }
        val updatedOccurrences = HashSet(occurrences)
        updatedOccurrences.remove(occurrenceId)

        val editor = prefs.edit().apply {
            remove("strong_alarm_${ruleId}_${occurrenceId}_title")
            remove("strong_alarm_${ruleId}_${occurrenceId}_body")
            remove("strong_alarm_${ruleId}_${occurrenceId}_time")
            remove("strong_alarm_${ruleId}_${occurrenceId}_payload")
            remove("strong_alarm_${ruleId}_${occurrenceId}_dismiss_label")
            remove("strong_alarm_${ruleId}_${occurrenceId}_snooze_label")
            remove("strong_alarm_${ruleId}_${occurrenceId}_snooze_minutes")
            remove("strong_alarm_${ruleId}_${occurrenceId}_tone")
            remove("strong_alarm_${ruleId}_${occurrenceId}_missionRequired")
            remove("strong_alarm_${ruleId}_${occurrenceId}_missionType")
            remove("strong_alarm_${ruleId}_${occurrenceId}_missionTarget")
            remove("strong_alarm_${ruleId}_${occurrenceId}_missionDhikrText")
            remove("strong_alarm_${ruleId}_${occurrenceId}_missionInactivityTimeoutSeconds")
            remove("strong_alarm_${ruleId}_${occurrenceId}_snoozeAllowed")
            remove("strong_alarm_${ruleId}_${occurrenceId}_maxSnoozeCount")
        }

        if (updatedOccurrences.isEmpty()) {
            val activeRules = prefs.getStringSet("active_strong_rule_ids", HashSet<String>()) ?: HashSet<String>()
            val updatedRules = HashSet(activeRules)
            updatedRules.remove(ruleId)
            editor.remove("strong_occurrences_$ruleId")
            editor.putStringSet("active_strong_rule_ids", updatedRules)
        } else {
            editor.putStringSet("strong_occurrences_$ruleId", updatedOccurrences)
        }
        return editor.commit()
    }

    private fun sanitizeSnoozeMinutes(snoozeMinutes: Int): Int {
        return if (snoozeMinutes > 0) snoozeMinutes else 5
    }

    private fun getPrefs(context: Context): SharedPreferences {
        return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    }

    private fun saveAlarmMetadata(
        context: Context,
        payloadObj: StrongAlarmPayload
    ) {
        val ruleId = payloadObj.ruleId
        val occurrenceId = payloadObj.occurrenceId
        val prefs = getPrefs(context)
        val activeRules = prefs.getStringSet("active_strong_rule_ids", HashSet<String>()) ?: HashSet<String>()
        val updatedRules = HashSet(activeRules)
        updatedRules.add(ruleId)

        val occurrences = prefs.getStringSet("strong_occurrences_$ruleId", HashSet<String>()) ?: HashSet<String>()
        val updatedOccurrences = HashSet(occurrences)
        updatedOccurrences.add(occurrenceId)

        prefs.edit().apply {
            putStringSet("active_strong_rule_ids", updatedRules)
            putStringSet("strong_occurrences_$ruleId", updatedOccurrences)
            putString("strong_alarm_${ruleId}_${occurrenceId}_title", payloadObj.title)
            putString("strong_alarm_${ruleId}_${occurrenceId}_body", payloadObj.body)
            putLong("strong_alarm_${ruleId}_${occurrenceId}_time", payloadObj.triggerAtMillis)
            putString("strong_alarm_${ruleId}_${occurrenceId}_payload", payloadObj.payload)
            putString("strong_alarm_${ruleId}_${occurrenceId}_dismiss_label", payloadObj.dismissLabel)
            putString("strong_alarm_${ruleId}_${occurrenceId}_snooze_label", payloadObj.snoozeLabel)
            putInt("strong_alarm_${ruleId}_${occurrenceId}_snooze_minutes", sanitizeSnoozeMinutes(payloadObj.snoozeMinutes))
            putString("strong_alarm_${ruleId}_${occurrenceId}_tone", payloadObj.tone)
            putBoolean("strong_alarm_${ruleId}_${occurrenceId}_missionRequired", payloadObj.missionRequired)
            if (payloadObj.missionType != null) putString("strong_alarm_${ruleId}_${occurrenceId}_missionType", payloadObj.missionType) else remove("strong_alarm_${ruleId}_${occurrenceId}_missionType")
            if (payloadObj.missionTarget != null) putInt("strong_alarm_${ruleId}_${occurrenceId}_missionTarget", payloadObj.missionTarget) else remove("strong_alarm_${ruleId}_${occurrenceId}_missionTarget")
            if (payloadObj.missionDhikrText != null) putString("strong_alarm_${ruleId}_${occurrenceId}_missionDhikrText", payloadObj.missionDhikrText) else remove("strong_alarm_${ruleId}_${occurrenceId}_missionDhikrText")
            putInt("strong_alarm_${ruleId}_${occurrenceId}_missionInactivityTimeoutSeconds", payloadObj.missionInactivityTimeoutSeconds)
            putBoolean("strong_alarm_${ruleId}_${occurrenceId}_snoozeAllowed", payloadObj.snoozeAllowed)
            putInt("strong_alarm_${ruleId}_${occurrenceId}_maxSnoozeCount", payloadObj.maxSnoozeCount)
            apply()
        }
    }

    fun removeAlarmMetadata(context: Context, ruleId: String) {
        val prefs = getPrefs(context)
        val activeRules = prefs.getStringSet("active_strong_rule_ids", HashSet<String>()) ?: HashSet<String>()
        val updatedRules = HashSet(activeRules)
        updatedRules.remove(ruleId)

        prefs.edit().apply {
            remove("strong_occurrences_$ruleId")
            putStringSet("active_strong_rule_ids", updatedRules)
            apply()
        }
    }

    fun removeAlarmOccurrenceMetadata(context: Context, ruleId: String, occurrenceId: String) {
        val prefs = getPrefs(context)
        val occurrences = prefs.getStringSet("strong_occurrences_$ruleId", HashSet<String>()) ?: HashSet<String>()
        val updatedOccurrences = HashSet(occurrences)
        updatedOccurrences.remove(occurrenceId)

        val editor = prefs.edit().apply {
            remove("strong_alarm_${ruleId}_${occurrenceId}_title")
            remove("strong_alarm_${ruleId}_${occurrenceId}_body")
            remove("strong_alarm_${ruleId}_${occurrenceId}_time")
            remove("strong_alarm_${ruleId}_${occurrenceId}_payload")
            remove("strong_alarm_${ruleId}_${occurrenceId}_dismiss_label")
            remove("strong_alarm_${ruleId}_${occurrenceId}_snooze_label")
            remove("strong_alarm_${ruleId}_${occurrenceId}_snooze_minutes")
            remove("strong_alarm_${ruleId}_${occurrenceId}_tone")
            remove("strong_alarm_${ruleId}_${occurrenceId}_missionRequired")
            remove("strong_alarm_${ruleId}_${occurrenceId}_missionType")
            remove("strong_alarm_${ruleId}_${occurrenceId}_missionTarget")
            remove("strong_alarm_${ruleId}_${occurrenceId}_missionDhikrText")
            remove("strong_alarm_${ruleId}_${occurrenceId}_missionInactivityTimeoutSeconds")
            remove("strong_alarm_${ruleId}_${occurrenceId}_snoozeAllowed")
            remove("strong_alarm_${ruleId}_${occurrenceId}_maxSnoozeCount")
        }

        if (updatedOccurrences.isEmpty()) {
            val activeRules = prefs.getStringSet("active_strong_rule_ids", HashSet<String>()) ?: HashSet<String>()
            val updatedRules = HashSet(activeRules)
            updatedRules.remove(ruleId)
            editor.remove("strong_occurrences_$ruleId")
            editor.putStringSet("active_strong_rule_ids", updatedRules)
        } else {
            editor.putStringSet("strong_occurrences_$ruleId", updatedOccurrences)
        }
        editor.apply()
    }

    fun getSnoozeMinutes(context: Context, ruleId: String, occurrenceId: String): Int? {
        if (ruleId.isEmpty() || occurrenceId.isEmpty()) return null
        val prefs = getPrefs(context)
        if (!prefs.contains("strong_alarm_${ruleId}_${occurrenceId}_snooze_minutes")) return null
        val minutes = prefs.getInt("strong_alarm_${ruleId}_${occurrenceId}_snooze_minutes", 5)
        return if (minutes > 0) minutes else null
    }

    fun getAlarmDiagnostics(context: Context): List<Map<String, Any?>> {
        val prefs = getPrefs(context)
        val activeRules = prefs.getStringSet("active_strong_rule_ids", HashSet<String>()) ?: HashSet<String>()
        return activeRules.sorted().flatMap { ruleId ->
            val occurrences = prefs.getStringSet("strong_occurrences_$ruleId", HashSet<String>()) ?: HashSet<String>()
            occurrences.sorted().map { occurrenceId ->
                mapOf(
                    "ruleId" to ruleId,
                    "occurrenceId" to occurrenceId,
                    "title" to (prefs.getString("strong_alarm_${ruleId}_${occurrenceId}_title", null) ?: ""),
                    "body" to (prefs.getString("strong_alarm_${ruleId}_${occurrenceId}_body", null) ?: ""),
                    "triggerAtMillis" to prefs.getLong("strong_alarm_${ruleId}_${occurrenceId}_time", 0L),
                    "payload" to (prefs.getString("strong_alarm_${ruleId}_${occurrenceId}_payload", null) ?: ""),
                    "dismissLabel" to (prefs.getString("strong_alarm_${ruleId}_${occurrenceId}_dismiss_label", null) ?: context.getString(R.string.alarm_action_dismiss)),
                    "snoozeLabel" to (prefs.getString("strong_alarm_${ruleId}_${occurrenceId}_snooze_label", null) ?: context.getString(R.string.alarm_action_snooze)),
                    "snoozeMinutes" to (getSnoozeMinutes(context, ruleId, occurrenceId) ?: 5),
                    "storedInActiveAlarmIds" to true,
                    "pendingIntentExists" to pendingIntentExists(context, ruleId, occurrenceId)
                )
            }
        }
    }

    fun getStandardWakeDiagnostics(context: Context): Map<String, Any?> {
        val prefs = getPrefs(context)
        return mapOf(
            LAST_STANDARD_WAKE_SCHEDULED_AT to prefs.getNullableLong(LAST_STANDARD_WAKE_SCHEDULED_AT),
            LAST_STANDARD_WAKE_RULE_ID to prefs.getString(LAST_STANDARD_WAKE_RULE_ID, null),
            LAST_STANDARD_WAKE_NOTIFICATION_ID to prefs.getNullableInt(LAST_STANDARD_WAKE_NOTIFICATION_ID),
            LAST_STANDARD_WAKE_TRIGGER_AT_MILLIS to prefs.getNullableLong(LAST_STANDARD_WAKE_TRIGGER_AT_MILLIS),
            LAST_STANDARD_WAKE_SCHEDULE_ERROR to prefs.getString(LAST_STANDARD_WAKE_SCHEDULE_ERROR, null),
            LAST_STANDARD_WAKE_REQUEST_CODE to prefs.getNullableInt(LAST_STANDARD_WAKE_REQUEST_CODE),
            LAST_STANDARD_WAKE_PENDING_INTENT_ACTION to prefs.getString(LAST_STANDARD_WAKE_PENDING_INTENT_ACTION, null),
            "lastStandardWakeFiredAt" to prefs.getNullableLong("lastStandardWakeFiredAt"),
            "lastStandardWakeFiredRuleId" to prefs.getString("lastStandardWakeFiredRuleId", null),
            "lastStandardWakeFiredNotificationId" to prefs.getNullableInt("lastStandardWakeFiredNotificationId"),
            "lastStandardWakeFiredRequestCode" to prefs.getNullableInt("lastStandardWakeFiredRequestCode"),
            "lastStandardWakeFiredOccurrenceId" to prefs.getString("lastStandardWakeFiredOccurrenceId", null),
            "lastStandardWakeFiredScheduledTriggerMillis" to prefs.getNullableLong("lastStandardWakeFiredScheduledTriggerMillis"),
            "lastStandardWakeWasInteractive" to prefs.getNullableBoolean("lastStandardWakeWasInteractive"),
            "lastStandardWakeWasLocked" to prefs.getNullableBoolean("lastStandardWakeWasLocked"),
            "lastStrongAlarmFiredAt" to prefs.getNullableLong("lastStrongAlarmFiredAt"),
            "lastStrongAlarmFiredRuleId" to prefs.getString("lastStrongAlarmFiredRuleId", null),
            "lastStandardFallbackPostedAt" to prefs.getNullableLong("lastStandardFallbackPostedAt"),
            "lastStandardFallbackNotificationId" to prefs.getNullableInt("lastStandardFallbackNotificationId"),
            "lastStandardFallbackError" to prefs.getString("lastStandardFallbackError", null),
            "fallbackSkippedBecauseNotificationAlreadyActive" to prefs.getNullableBoolean("fallbackSkippedBecauseNotificationAlreadyActive"),
            "lastStandardFallbackSkippedAlreadyActive" to prefs.getNullableBoolean("lastStandardFallbackSkippedAlreadyActive"),
            "lastStandardFallbackSkippedNotificationId" to prefs.getNullableInt("lastStandardFallbackSkippedNotificationId"),
            "scheduledStandardWakeOccurrences" to getStandardWakeOccurrenceDiagnostics(context)
        )
    }

    private fun getStandardWakeOccurrenceDiagnostics(context: Context): List<Map<String, Any?>> {
        val prefs = getPrefs(context)
        val activeRuleIds = prefs.getStringSet(ACTIVE_STANDARD_WAKE_RULE_IDS, HashSet<String>()) ?: HashSet<String>()
        return activeRuleIds.sorted().flatMap { ruleId ->
            val notificationIds = prefs.getStringSet("$STANDARD_WAKE_IDS_PREFIX$ruleId", HashSet<String>())
                ?: HashSet<String>()
            notificationIds.mapNotNull { rawId ->
                val notificationId = rawId.toIntOrNull() ?: return@mapNotNull null
                val requestCode = prefs.getNullableInt("$STANDARD_WAKE_REQUEST_CODE_PREFIX$notificationId")
                    ?: notificationId
                mapOf(
                    "ruleId" to ruleId,
                    "notificationId" to notificationId,
                    "requestCode" to requestCode,
                    "triggerAtMillis" to prefs.getNullableLong("$STANDARD_WAKE_TRIGGER_PREFIX$notificationId"),
                    "occurrenceId" to (prefs.getString("$STANDARD_WAKE_OCCURRENCE_PREFIX$notificationId", null) ?: ""),
                    "scheduledTriggerMillis" to prefs.getNullableLong("$STANDARD_WAKE_SCHEDULED_TRIGGER_PREFIX$notificationId"),
                    "pendingIntentExists" to standardWakePendingIntentExists(context, requestCode)
                )
            }
        }
    }

    private fun pendingIntentExists(context: Context, ruleId: String, occurrenceId: String): Boolean {
        val intent = Intent(context, AlarmReceiver::class.java)
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            strongAlarmRequestCode(ruleId, occurrenceId),
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        )
        return pendingIntent != null
    }

    fun rescheduleAllActiveAlarms(context: Context) {
        val prefs = getPrefs(context)
        if (prefs.getBoolean(LOGOUT_CLEANUP_PENDING, false)) return
        val activeRules = prefs.getStringSet("active_strong_rule_ids", HashSet<String>()) ?: HashSet<String>()
        val now = System.currentTimeMillis()
        // Strict alarm protection: a mission that was still unfinished when the
        // phone went off (or the app was updated) rings again.
        val interrupted = interruptedGuardedMission(context)
        for (ruleId in activeRules.toList()) {
            val occurrences = prefs.getStringSet("strong_occurrences_$ruleId", HashSet<String>()) ?: HashSet<String>()
            // Alarms missed while the phone was off: at most one per rule rings
            // now, and only if it is not too late (see MissedAlarmRecoveryPolicy).
            val pastDue = occurrences.mapNotNull { id ->
                val time = prefs.getLong("strong_alarm_${ruleId}_${id}_time", 0L)
                if (time <= now) id to time else null
            }
            val occurrenceToRing = AlarmGuardPolicy.occurrenceToRingAfterBoot(
                pastDue,
                interrupted?.takeIf { it.first == ruleId }?.second,
                now
            )
            for (occurrenceId in occurrences.toList()) {
                val payloadObj = loadStrongAlarmPayload(context, ruleId, occurrenceId)
                if (payloadObj == null) {
                    // Listed but its data is gone: nothing to ring.
                    removeAlarmOccurrenceMetadata(context, ruleId, occurrenceId)
                    continue
                }
                val time = payloadObj.triggerAtMillis

                if (time > now) {
                    scheduleStrongAlarm(context, payloadObj)
                } else if (occurrenceId != occurrenceToRing) {
                    // Too late, or an older miss of the same rule: drop it
                    // silently instead of ringing hours after its time.
                    val ledger = TerminalOccurrenceLedger.create(context)
                    if (!ledger.isTerminal(ruleId, occurrenceId)) {
                        ledger.recordTerminalState(ruleId, occurrenceId, TerminalOccurrenceState.STALE, now)
                    }
                    removeAlarmOccurrenceMetadata(context, ruleId, occurrenceId)
                    // It never fired, so nothing rolled it over yet.
                    scheduleNextWeekOccurrence(context, payloadObj, now)
                } else {
                    scheduleNextWeekOccurrence(context, payloadObj, now)
                    // Requirement 8: Repair Boot Recovery (Enqueue past-due occurrences)
                    val ledger = TerminalOccurrenceLedger.create(context)
                    if (!ledger.isTerminal(ruleId, occurrenceId)) {
                        val store = AlarmMissionSessionStore.create(context)
                        val queue = PendingAlarmQueue.create(context)
                        var currentSession = store.readSession()

                        // An interrupted guarded mission starts over: drop its
                        // old session instead of marking the occurrence stale.
                        if (interrupted != null &&
                            interrupted.first == ruleId &&
                            interrupted.second == occurrenceId &&
                            currentSession != null &&
                            currentSession.ruleId == ruleId &&
                            currentSession.occurrenceId == occurrenceId
                        ) {
                            store.clearSession()
                            currentSession = null
                        }

                        // Mark orphaned session stale
                        if (currentSession != null && !currentSession.state.isTerminal()) {
                            val activeServiceId = AlarmForegroundService.activeInstance?.serviceInstanceId
                            val isOwnedByActiveService = activeServiceId != null && currentSession.serviceInstanceId == activeServiceId
                            if (!isOwnedByActiveService) {
                                store.saveSession(currentSession.copy(state = AlarmMissionState.STALE, updatedAtMillis = now))
                                ledger.recordTerminalState(ruleId, occurrenceId, TerminalOccurrenceState.STALE, now)
                            }
                        }

                        queue.recoverExpiredClaims(now)
                        queue.enqueue(payloadObj, time, now) { r, o -> ledger.isTerminal(r, o) }

                        // Start dispatcher/service without pre-claiming.
                        // Android 15+ (target 35+) does not let a
                        // BOOT_COMPLETED receiver start a mediaPlayback
                        // service, so there the start goes through a short
                        // exact alarm (allowed to start one).
                        val intent = android.content.Intent(context, AlarmForegroundService::class.java)
                        payloadObj.toIntentExtras(intent)
                        if (android.os.Build.VERSION.SDK_INT >= 35) {
                            AlarmRestartWatch.scheduleStart(context, payloadObj, AlarmRestartWatch.BOOT_START_DELAY_MILLIS)
                        } else if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                            try {
                                context.startForegroundService(intent)
                            } catch (e: Exception) {
                                android.util.Log.e("NativeAlarmScheduler", "startForegroundService failed during boot recovery.", e)
                                AlarmRestartWatch.scheduleStart(context, payloadObj, AlarmRestartWatch.BOOT_START_DELAY_MILLIS)
                            }
                        } else {
                            context.startService(intent)
                        }
                    } else {
                        removeAlarmOccurrenceMetadata(context, ruleId, occurrenceId)
                    }
                }
            }
        }
    }

    /**
     * The (ruleId, occurrenceId) of a mission alarm that was ringing when the
     * phone went off, if strict alarm protection is on; otherwise null.
     */
    private fun interruptedGuardedMission(context: Context): Pair<String, String>? {
        if (!AlarmGuardSettings.isEnabled(context)) return null
        val session = try {
            AlarmMissionSessionStore.create(context).readSession()
        } catch (e: Exception) {
            null
        } ?: return null
        if (!session.hasIncompleteMission()) return null
        val activeServiceId = AlarmForegroundService.activeInstance?.serviceInstanceId
        if (activeServiceId != null && session.serviceInstanceId == activeServiceId) return null
        return session.ruleId to session.occurrenceId
    }

    fun scheduleStandardWake(
        context: Context,
        ruleId: String,
        notificationId: Int,
        triggerAtMillis: Long,
        payload: String,
        title: String,
        body: String,
        deliveryMode: String,
        channelId: String,
        targetType: String,
        targetId: String,
        scheduleType: String,
        occurrenceId: String,
        scheduledTriggerMillis: Long,
        nativeWakeRequestCode: Int,
        fallbackNotificationId: Int = notificationId
    ): Boolean {
        if (getPrefs(context).getBoolean(LOGOUT_CLEANUP_PENDING, false)) return false
        Log.d("NativeAlarmScheduler", "Scheduling standard wake for rule $ruleId at $triggerAtMillis")
        val requestCode = sanitizeStandardWakeRequestCode(
            nativeWakeRequestCode,
            ruleId,
            scheduledTriggerMillis,
            notificationId
        )
        saveStandardWakeScheduleAttempt(
            context,
            ruleId,
            notificationId,
            triggerAtMillis,
            requestCode,
            STANDARD_WAKE_ACTION
        )
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
        if (alarmManager == null) {
            saveStandardWakeScheduleError(context, "AlarmManager unavailable")
            return false
        }

        val intent = Intent(context, StandardReminderReceiver::class.java).apply {
            action = STANDARD_WAKE_ACTION
            putExtra("ruleId", ruleId)
            putExtra("notificationId", notificationId)
            putExtra("fallbackNotificationId", fallbackNotificationId)
            putExtra("nativeWakeRequestCode", requestCode)
            putExtra("triggerAtMillis", triggerAtMillis)
            putExtra("payload", payload)
            putExtra("title", title)
            putExtra("body", body)
            putExtra("deliveryMode", deliveryMode)
            putExtra("channelId", channelId)
            putExtra("targetType", targetType)
            putExtra("targetId", targetId)
            putExtra("scheduleType", scheduleType)
            putExtra("occurrenceId", occurrenceId)
            putExtra("scheduledTriggerMillis", scheduledTriggerMillis)
        }

        // Identity contract:
        // FLAG_UPDATE_CURRENT + deterministic requestCode ensures that rescheduling
        // the same occurrence overwrites the existing alarm instead of accumulating duplicates.
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val showIntent = PendingIntent.getActivity(
            context,
            requestCode xor 0x5157A11,
            Intent(context, LockScreenReminderWakeActivity::class.java).apply {
                putExtra("deliveryMode", deliveryMode)
                putExtra("isStrongAlarm", false)
                putExtra("ruleId", ruleId)
                putExtra("triggerAtMillis", triggerAtMillis)
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP or
                        Intent.FLAG_ACTIVITY_EXCLUDE_FROM_RECENTS
                )
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // Standard wake/gentle/silent reminders use exact APIs. We use setAlarmClock
        // to guarantee exact delivery even in deep Doze, avoiding 9-minute quotas or App Standby.
        val success = try {
            alarmManager.setAlarmClock(
                AlarmManager.AlarmClockInfo(triggerAtMillis, showIntent),
                pendingIntent
            )
            Log.d("NativeAlarmScheduler", "Scheduled standard wake with AlarmClockInfo for rule $ruleId")
            true
        } catch (e: SecurityException) {
            Log.e("NativeAlarmScheduler", "SecurityException scheduling alarm-clock standard wake: ${e.message}, falling back")
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && alarmManager.canScheduleExactAlarms()) {
                    alarmManager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMillis,
                        pendingIntent
                    )
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMillis,
                        pendingIntent
                    )
                } else {
                    alarmManager.set(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMillis,
                        pendingIntent
                    )
                }
                true
            } catch (ex: Exception) {
                Log.e("NativeAlarmScheduler", "Failed scheduling standard wake fallback: ${ex.message}")
                saveStandardWakeScheduleError(context, ex.diagnosticMessage())
                false
            }
        } catch (e: Exception) {
            Log.e("NativeAlarmScheduler", "Exception scheduling standard wake: ${e.message}")
            saveStandardWakeScheduleError(context, e.diagnosticMessage())
            false
        }
        if (success) {
            saveStandardWakeScheduled(
                context,
                ruleId,
                notificationId,
                requestCode,
                triggerAtMillis,
                occurrenceId,
                scheduledTriggerMillis
            )
            val spec = StandardWakeSpec(
                ruleId = ruleId,
                notificationId = notificationId,
                fallbackNotificationId = fallbackNotificationId,
                requestCode = requestCode,
                triggerAtMillis = triggerAtMillis,
                payload = payload,
                title = title,
                body = body,
                deliveryMode = deliveryMode,
                channelId = channelId,
                targetType = targetType,
                targetId = targetId,
                scheduleType = scheduleType,
                occurrenceId = occurrenceId,
                scheduledTriggerMillis = scheduledTriggerMillis
            )
            getPrefs(context).edit()
                .putString("$STANDARD_WAKE_SPEC_PREFIX$notificationId", spec.toJson())
                .apply()
        }
        return success
    }

    /**
     * After a reboot AlarmManager has no alarms left. Arms every stored
     * standard wake that is still ahead again; past ones are dropped. Wakes
     * stored by older builds have no spec and wait for the next app start.
     */
    fun rescheduleStandardWakes(context: Context, nowMillis: Long = System.currentTimeMillis()) {
        val prefs = getPrefs(context)
        if (prefs.getBoolean(LOGOUT_CLEANUP_PENDING, false)) return
        val ruleIds = prefs.getStringSet(ACTIVE_STANDARD_WAKE_RULE_IDS, HashSet<String>())
            ?: HashSet<String>()
        for (ruleId in ruleIds.toList()) {
            val notificationIds = prefs.getStringSet("$STANDARD_WAKE_IDS_PREFIX$ruleId", HashSet<String>())
                ?: HashSet<String>()
            for (rawId in notificationIds.toList()) {
                val notificationId = rawId.toIntOrNull() ?: continue
                val spec = StandardWakeSpec.fromJson(
                    prefs.getString("$STANDARD_WAKE_SPEC_PREFIX$notificationId", null)
                ) ?: continue
                if (!spec.shouldRestore(nowMillis)) {
                    cancelStandardWake(context, notificationId)
                    continue
                }
                try {
                    scheduleStandardWake(
                        context = context,
                        ruleId = spec.ruleId,
                        notificationId = spec.notificationId,
                        triggerAtMillis = spec.triggerAtMillis,
                        payload = spec.payload,
                        title = spec.title,
                        body = spec.body,
                        deliveryMode = spec.deliveryMode,
                        channelId = spec.channelId,
                        targetType = spec.targetType,
                        targetId = spec.targetId,
                        scheduleType = spec.scheduleType,
                        occurrenceId = spec.occurrenceId,
                        scheduledTriggerMillis = spec.scheduledTriggerMillis,
                        nativeWakeRequestCode = spec.requestCode,
                        fallbackNotificationId = spec.fallbackNotificationId
                    )
                } catch (e: Exception) {
                    Log.e("NativeAlarmScheduler", "Failed to restore standard wake $notificationId: ${e.message}")
                }
            }
        }
    }

    fun standardWakeRequestCode(
        ruleId: String,
        scheduledTriggerMillis: Long,
        notificationId: Int
    ): Int {
        val input = "$ruleId:$scheduledTriggerMillis:$notificationId"
        var hash = 17
        for (char in input) {
            hash = (hash * 31 + char.code) and 0x7fffffff
        }
        return if (hash == 0) notificationId else hash
    }

    private fun sanitizeStandardWakeRequestCode(
        requestCode: Int,
        ruleId: String,
        scheduledTriggerMillis: Long,
        notificationId: Int
    ): Int {
        return if (requestCode > 0) {
            requestCode
        } else {
            standardWakeRequestCode(ruleId, scheduledTriggerMillis, notificationId)
        }
    }

    private fun saveStandardWakeScheduleAttempt(
        context: Context,
        ruleId: String,
        notificationId: Int,
        triggerAtMillis: Long,
        requestCode: Int,
        pendingIntentAction: String
    ) {
        getPrefs(context).edit().apply {
            putString(LAST_STANDARD_WAKE_RULE_ID, ruleId)
            putInt(LAST_STANDARD_WAKE_NOTIFICATION_ID, notificationId)
            putLong(LAST_STANDARD_WAKE_TRIGGER_AT_MILLIS, triggerAtMillis)
            putInt(LAST_STANDARD_WAKE_REQUEST_CODE, requestCode)
            putString(LAST_STANDARD_WAKE_PENDING_INTENT_ACTION, pendingIntentAction)
            remove(LAST_STANDARD_WAKE_SCHEDULED_AT)
            remove(LAST_STANDARD_WAKE_SCHEDULE_ERROR)
            apply()
        }
    }

    private fun saveStandardWakeScheduled(
        context: Context,
        ruleId: String,
        notificationId: Int,
        requestCode: Int,
        triggerAtMillis: Long,
        occurrenceId: String,
        scheduledTriggerMillis: Long
    ) {
        val prefs = getPrefs(context)
        val activeRuleIds = prefs.getStringSet(ACTIVE_STANDARD_WAKE_RULE_IDS, HashSet<String>()) ?: HashSet<String>()
        val updatedRuleIds = HashSet(activeRuleIds)
        updatedRuleIds.add(ruleId)
        val notificationIds = prefs.getStringSet("$STANDARD_WAKE_IDS_PREFIX$ruleId", HashSet<String>())
            ?: HashSet<String>()
        val updatedNotificationIds = HashSet(notificationIds)
        updatedNotificationIds.add(notificationId.toString())

        prefs.edit().apply {
            putLong(LAST_STANDARD_WAKE_SCHEDULED_AT, System.currentTimeMillis())
            putInt("$STANDARD_WAKE_REQUEST_CODE_PREFIX$notificationId", requestCode)
            putString("$STANDARD_WAKE_NOTIFICATION_RULE_PREFIX$notificationId", ruleId)
            putLong("$STANDARD_WAKE_TRIGGER_PREFIX$notificationId", triggerAtMillis)
            putString("$STANDARD_WAKE_OCCURRENCE_PREFIX$notificationId", occurrenceId)
            putLong("$STANDARD_WAKE_SCHEDULED_TRIGGER_PREFIX$notificationId", scheduledTriggerMillis)
            putStringSet(ACTIVE_STANDARD_WAKE_RULE_IDS, updatedRuleIds)
            putStringSet("$STANDARD_WAKE_IDS_PREFIX$ruleId", updatedNotificationIds)
            remove(LAST_STANDARD_WAKE_SCHEDULE_ERROR)
            apply()
        }
    }

    private fun saveStandardWakeScheduleError(context: Context, error: String) {
        getPrefs(context).edit().apply {
            remove(LAST_STANDARD_WAKE_SCHEDULED_AT)
            putString(LAST_STANDARD_WAKE_SCHEDULE_ERROR, error)
            apply()
        }
    }

    fun cancelStandardWake(context: Context, notificationId: Int): Boolean {
        Log.d("NativeAlarmScheduler", "Canceling standard wake for id $notificationId")
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return false
        try {
            val prefs = getPrefs(context)
            val requestCodes = linkedSetOf(notificationId)
            prefs.getNullableInt("$STANDARD_WAKE_REQUEST_CODE_PREFIX$notificationId")
                ?.let { requestCodes.add(it) }

            for (requestCode in requestCodes) {
                cancelStandardWakePendingIntent(
                    alarmManager,
                    context,
                    requestCode,
                    STANDARD_WAKE_ACTION
                )
                cancelStandardWakePendingIntent(
                    alarmManager,
                    context,
                    requestCode,
                    null
                )
            }
            removeStandardWakeMetadata(prefs, notificationId)
            return true
        } catch (e: Exception) {
            Log.e("NativeAlarmScheduler", "Error canceling standard wake for id $notificationId: ${e.message}")
            return false
        }
    }

    /**
     * Cancels the standard wakes of [ruleId]. [keepNotificationId] (the rule's
     * snooze) is left alone, so rescheduling an enabled rule keeps a snooze.
     */
    fun cancelStandardWakesForRule(
        context: Context,
        ruleId: String,
        keepNotificationId: Int? = null
    ): Boolean {
        Log.d("NativeAlarmScheduler", "Canceling standard wakes for rule $ruleId")
        if (ruleId.isEmpty()) return false
        val prefs = getPrefs(context)
        val notificationIds = prefs.getStringSet("$STANDARD_WAKE_IDS_PREFIX$ruleId", HashSet<String>())
            ?: HashSet<String>()
        var success = true
        var keptAny = false
        for (rawId in notificationIds.toList()) {
            val notificationId = rawId.toIntOrNull() ?: continue
            if (notificationId == keepNotificationId) {
                keptAny = true
                continue
            }
            success = cancelStandardWake(context, notificationId) && success
        }
        if (!keptAny) removeStandardWakeRuleSet(prefs, ruleId)
        return success
    }

    private fun removeStandardWakeMetadata(prefs: SharedPreferences, notificationId: Int) {
        val ruleId = prefs.getString("$STANDARD_WAKE_NOTIFICATION_RULE_PREFIX$notificationId", null)
        val editor = prefs.edit()
            .remove("$STANDARD_WAKE_REQUEST_CODE_PREFIX$notificationId")
            .remove("$STANDARD_WAKE_NOTIFICATION_RULE_PREFIX$notificationId")
            .remove("$STANDARD_WAKE_TRIGGER_PREFIX$notificationId")
            .remove("$STANDARD_WAKE_OCCURRENCE_PREFIX$notificationId")
            .remove("$STANDARD_WAKE_SCHEDULED_TRIGGER_PREFIX$notificationId")
            .remove("$STANDARD_WAKE_SPEC_PREFIX$notificationId")

        if (!ruleId.isNullOrEmpty()) {
            val notificationIds = prefs.getStringSet("$STANDARD_WAKE_IDS_PREFIX$ruleId", HashSet<String>())
                ?: HashSet<String>()
            val updatedNotificationIds = HashSet(notificationIds)
            updatedNotificationIds.remove(notificationId.toString())
            if (updatedNotificationIds.isEmpty()) {
                val activeRuleIds = prefs.getStringSet(ACTIVE_STANDARD_WAKE_RULE_IDS, HashSet<String>())
                    ?: HashSet<String>()
                val updatedRuleIds = HashSet(activeRuleIds)
                updatedRuleIds.remove(ruleId)
                editor.remove("$STANDARD_WAKE_IDS_PREFIX$ruleId")
                editor.putStringSet(ACTIVE_STANDARD_WAKE_RULE_IDS, updatedRuleIds)
            } else {
                editor.putStringSet("$STANDARD_WAKE_IDS_PREFIX$ruleId", updatedNotificationIds)
            }
        }
        editor.apply()
    }

    private fun removeStandardWakeRuleSet(prefs: SharedPreferences, ruleId: String) {
        val activeRuleIds = prefs.getStringSet(ACTIVE_STANDARD_WAKE_RULE_IDS, HashSet<String>())
            ?: HashSet<String>()
        val updatedRuleIds = HashSet(activeRuleIds)
        updatedRuleIds.remove(ruleId)
        prefs.edit()
            .remove("$STANDARD_WAKE_IDS_PREFIX$ruleId")
            .putStringSet(ACTIVE_STANDARD_WAKE_RULE_IDS, updatedRuleIds)
            .apply()
    }

    private fun cancelStandardWakePendingIntent(
        alarmManager: AlarmManager,
        context: Context,
        requestCode: Int,
        action: String?
    ) {
        val intent = Intent(context, StandardReminderReceiver::class.java).apply {
            if (action != null) this.action = action
        }
        // Cancel contract:
        // Uses FLAG_NO_CREATE to only cancel if it exactly matches the scheduled identity
        // (same receiver, action, and requestCode).
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        )
        if (pendingIntent != null) {
            alarmManager.cancel(pendingIntent)
            pendingIntent.cancel()
        }
    }

    private fun standardWakePendingIntentExists(context: Context, requestCode: Int): Boolean {
        val intent = Intent(context, StandardReminderReceiver::class.java).apply {
            action = STANDARD_WAKE_ACTION
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        )
        return pendingIntent != null
    }
}

private fun SharedPreferences.getNullableLong(key: String): Long? {
    return if (contains(key)) getLong(key, 0L) else null
}

private fun SharedPreferences.getNullableInt(key: String): Int? {
    return if (contains(key)) getInt(key, 0) else null
}

private fun SharedPreferences.getNullableBoolean(key: String): Boolean? {
    return if (contains(key)) getBoolean(key, false) else null
}

private fun Exception.diagnosticMessage(): String {
    return message ?: javaClass.simpleName
}
