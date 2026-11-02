package com.amaltracker.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.util.Log
import java.util.HashSet

object NativeFullScreenReminderScheduler {
    private const val PREFS_NAME = "iam_native_fullscreen_reminders"
    private const val ACTIVE_RULE_IDS = "active_rule_ids"
    private const val OCCURRENCES_PREFIX = "occurrences_"
    private const val ITEM_PREFIX = "item_"
    // Same limit as missed strong alarms after a reboot (MissedAlarmRecoveryPolicy).
    const val MAX_PAST_DUE_MILLIS = 60L * 60L * 1000L

    enum class BootAction { RESCHEDULE, FIRE_NOW, DROP }

    /** What to do with a stored occurrence after a reboot or app update. */
    fun bootAction(triggerAtMillis: Long, nowMillis: Long): BootAction = when {
        triggerAtMillis > nowMillis -> BootAction.RESCHEDULE
        nowMillis - triggerAtMillis <= MAX_PAST_DUE_MILLIS -> BootAction.FIRE_NOW
        else -> BootAction.DROP
    }

    fun requestCode(ruleId: String, occurrenceId: String): Int {
        val input = "fullscreen:$ruleId:$occurrenceId"
        var hash = 17
        for (char in input) {
            hash = (hash * 31 + char.code) and 0x7fffffff
        }
        return if (hash == 0) 2 else hash
    }

    fun schedule(
        context: Context,
        reminder: FullScreenReminderPayload
    ): NativeAlarmScheduleResult {
        if (!reminder.isValid()) {
            return NativeAlarmScheduleResult(false, false, false, "INVALID_PAYLOAD")
        }
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE)
            as? AlarmManager
            ?: return NativeAlarmScheduleResult(
                false,
                false,
                false,
                "ALARM_SERVICE unavailable"
            )
        val pendingIntent = firePendingIntent(
            context,
            reminder,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        ) ?: return NativeAlarmScheduleResult(false, false, false, "PENDING_INTENT_FAILED")

        val exactAvailable = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            alarmManager.canScheduleExactAlarms()
        } else {
            true
        }
        var exactScheduled = false
        var fallbackScheduled = false
        var failureReason: String? = null

        try {
            if (exactAvailable) {
                // Same as standard wakes and strong alarms: an alarm clock is
                // delivered on time even in deep Doze and after the app was
                // swiped away from recents. Falls back to exact/inexact below.
                val scheduledAsAlarmClock = try {
                    alarmManager.setAlarmClock(
                        AlarmManager.AlarmClockInfo(
                            reminder.triggerAtMillis,
                            showAppPendingIntent(context, reminder)
                        ),
                        pendingIntent
                    )
                    true
                } catch (alarmClockError: Exception) {
                    Log.w(TAG, "setAlarmClock failed, using exact alarm", alarmClockError)
                    false
                }
                if (!scheduledAsAlarmClock) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        alarmManager.setExactAndAllowWhileIdle(
                            AlarmManager.RTC_WAKEUP,
                            reminder.triggerAtMillis,
                            pendingIntent
                        )
                    } else {
                        alarmManager.setExact(
                            AlarmManager.RTC_WAKEUP,
                            reminder.triggerAtMillis,
                            pendingIntent
                        )
                    }
                }
                exactScheduled = true
            } else {
                scheduleInexact(alarmManager, reminder.triggerAtMillis, pendingIntent)
                fallbackScheduled = true
                failureReason = "Exact alarm access unavailable; inexact fallback scheduled"
            }
        } catch (securityError: SecurityException) {
            try {
                scheduleInexact(alarmManager, reminder.triggerAtMillis, pendingIntent)
                fallbackScheduled = true
                failureReason =
                    "Exact scheduling denied; inexact fallback scheduled"
            } catch (fallbackError: Exception) {
                failureReason = fallbackError.message ?: fallbackError.javaClass.simpleName
            }
        } catch (error: Exception) {
            failureReason = error.message ?: error.javaClass.simpleName
        }

        val result = NativeAlarmScheduleResult(
            exactAlarmScheduled = exactScheduled,
            fallbackScheduled = fallbackScheduled,
            exactAlarmPermissionAvailable = exactAvailable,
            failureReason = failureReason
        )
        if (result.isSuccess) {
            save(context, reminder)
        } else {
            pendingIntent.cancel()
        }
        return result
    }

    /**
     * Cancels every stored occurrence of [ruleId]. With [keepSnoozed] a pending
     * snooze survives, so rescheduling a still-enabled rule (app start, locale
     * change, ...) does not swallow a snooze the user just chose.
     */
    fun cancelRule(
        context: Context,
        ruleId: String,
        keepSnoozed: Boolean = false
    ): Boolean {
        if (ruleId.isBlank()) return false
        val prefs = prefs(context)
        val occurrenceIds = prefs.getStringSet(
            "$OCCURRENCES_PREFIX$ruleId",
            emptySet()
        ) ?: emptySet()
        var success = true
        var keptAny = false
        for (occurrenceId in occurrenceIds.toList()) {
            if (keepSnoozed && isSnoozeOccurrence(ruleId, occurrenceId)) {
                keptAny = true
                continue
            }
            success = cancelOccurrence(context, ruleId, occurrenceId) && success
        }
        if (!keptAny) removeRule(context, ruleId)
        return success
    }

    /**
     * Snoozes (native and Dart) use "<ruleId>:<triggerMillis>"; scheduled
     * occurrences use "<ruleId>_<date>_...".
     */
    fun isSnoozeOccurrence(ruleId: String, occurrenceId: String): Boolean =
        ruleId.isNotBlank() && occurrenceId.startsWith("$ruleId:")

    /** Cancels every stored full-screen reminder (used on sign-out). */
    fun cancelAll(context: Context): Boolean {
        val ruleIds = prefs(context).getStringSet(ACTIVE_RULE_IDS, emptySet())
            ?: emptySet()
        var success = true
        for (ruleId in ruleIds.toList()) {
            success = cancelRule(context, ruleId) && success
        }
        return success
    }

    fun cancelOccurrence(
        context: Context,
        ruleId: String,
        occurrenceId: String
    ): Boolean {
        if (ruleId.isBlank() || occurrenceId.isBlank()) return false
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE)
            as? AlarmManager
            ?: return false
        return try {
            val reminder = read(context, ruleId, occurrenceId)
            val pendingIntent = if (reminder != null) {
                firePendingIntent(
                    context,
                    reminder,
                    PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
                )
            } else {
                val intent = Intent(context, FullScreenReminderReceiver::class.java).apply {
                    action = FullScreenReminderReceiver.ACTION_FIRE
                }
                PendingIntent.getBroadcast(
                    context,
                    requestCode(ruleId, occurrenceId),
                    intent,
                    PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
                )
            }
            if (pendingIntent != null) {
                alarmManager.cancel(pendingIntent)
                pendingIntent.cancel()
            }
            removeOccurrence(context, ruleId, occurrenceId)
            true
        } catch (error: Exception) {
            Log.e(TAG, "Unable to cancel full-screen reminder", error)
            false
        }
    }

    fun consumeOccurrence(context: Context, ruleId: String, occurrenceId: String) {
        cancelOccurrence(context, ruleId, occurrenceId)
    }

    fun diagnostics(context: Context): List<Map<String, Any?>> {
        val prefs = prefs(context)
        val ruleIds = prefs.getStringSet(ACTIVE_RULE_IDS, emptySet()) ?: emptySet()
        return ruleIds.sorted().flatMap { ruleId ->
            val occurrences = prefs.getStringSet(
                "$OCCURRENCES_PREFIX$ruleId",
                emptySet()
            ) ?: emptySet()
            occurrences.sorted().mapNotNull { occurrenceId ->
                val reminder = read(context, ruleId, occurrenceId)
                    ?: return@mapNotNull null
                mapOf(
                    "ruleId" to reminder.ruleId,
                    "occurrenceId" to reminder.occurrenceId,
                    "notificationId" to reminder.notificationId,
                    "triggerAtMillis" to reminder.triggerAtMillis,
                    "deliveryMode" to reminder.deliveryMode,
                    "pendingIntentExists" to pendingIntentExists(context, reminder)
                )
            }
        }
    }

    fun rescheduleAll(context: Context) {
        val now = System.currentTimeMillis()
        val reminders = diagnostics(context).mapNotNull { row ->
            read(
                context,
                row["ruleId"] as? String ?: return@mapNotNull null,
                row["occurrenceId"] as? String ?: return@mapNotNull null
            )
        }
        for (reminder in reminders) {
            when (bootAction(reminder.triggerAtMillis, now)) {
                BootAction.RESCHEDULE -> schedule(context, reminder)
                BootAction.FIRE_NOW -> {
                    val fireIntent = Intent(
                        context,
                        FullScreenReminderReceiver::class.java
                    ).apply {
                        action = FullScreenReminderReceiver.ACTION_FIRE
                        reminder.toIntentExtras(this)
                    }
                    context.sendBroadcast(fireIntent)
                }
                BootAction.DROP -> consumeOccurrence(
                    context,
                    reminder.ruleId,
                    reminder.occurrenceId
                )
            }
        }
    }

    private fun scheduleInexact(
        alarmManager: AlarmManager,
        triggerAtMillis: Long,
        pendingIntent: PendingIntent
    ) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                triggerAtMillis,
                pendingIntent
            )
        } else {
            alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
        }
    }

    private fun firePendingIntent(
        context: Context,
        reminder: FullScreenReminderPayload,
        flags: Int
    ): PendingIntent? {
        val intent = Intent(context, FullScreenReminderReceiver::class.java).apply {
            action = FullScreenReminderReceiver.ACTION_FIRE
            reminder.toIntentExtras(this)
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode(reminder.ruleId, reminder.occurrenceId),
            intent,
            flags
        )
    }

    /** Opened when the user taps the upcoming-alarm entry in the system UI. */
    private fun showAppPendingIntent(
        context: Context,
        reminder: FullScreenReminderPayload
    ): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        return PendingIntent.getActivity(
            context,
            requestCode(reminder.ruleId, reminder.occurrenceId) xor 0x5A0C,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun pendingIntentExists(
        context: Context,
        reminder: FullScreenReminderPayload
    ): Boolean {
        return firePendingIntent(
            context,
            reminder,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        ) != null
    }

    private fun save(context: Context, reminder: FullScreenReminderPayload) {
        val prefs = prefs(context)
        val rules = HashSet(prefs.getStringSet(ACTIVE_RULE_IDS, emptySet()) ?: emptySet())
        rules.add(reminder.ruleId)
        val occurrences = HashSet(
            prefs.getStringSet(
                "$OCCURRENCES_PREFIX${reminder.ruleId}",
                emptySet()
            ) ?: emptySet()
        )
        occurrences.add(reminder.occurrenceId)
        val key = itemKey(reminder.ruleId, reminder.occurrenceId)
        prefs.edit().apply {
            putStringSet(ACTIVE_RULE_IDS, rules)
            putStringSet("$OCCURRENCES_PREFIX${reminder.ruleId}", occurrences)
            putInt("${key}notification_id", reminder.notificationId)
            putString("${key}title", reminder.title)
            putString("${key}body", reminder.body)
            putLong("${key}trigger_at", reminder.triggerAtMillis)
            putString("${key}payload", reminder.payload)
            putString("${key}delivery_mode", reminder.deliveryMode)
            putString("${key}dismiss_label", reminder.dismissLabel)
            putString("${key}snooze_label", reminder.snoozeLabel)
            putString("${key}open_label", reminder.openLabel)
            putInt("${key}snooze_minutes", reminder.snoozeMinutes)
            putBoolean("${key}is_test", reminder.isReliabilityTest)
            putLong("${key}window_end", reminder.windowEndMillis)
            putString("${key}locale", reminder.localeCode)
            apply()
        }
    }

    private fun read(
        context: Context,
        ruleId: String,
        occurrenceId: String
    ): FullScreenReminderPayload? {
        val prefs = prefs(context)
        val key = itemKey(ruleId, occurrenceId)
        if (!prefs.contains("${key}trigger_at")) return null
        return FullScreenReminderPayload(
            ruleId = ruleId,
            occurrenceId = occurrenceId,
            notificationId = prefs.getInt("${key}notification_id", 0),
            title = prefs.getString("${key}title", "") ?: "",
            body = prefs.getString("${key}body", "") ?: "",
            triggerAtMillis = prefs.getLong("${key}trigger_at", 0L),
            payload = prefs.getString("${key}payload", "") ?: "",
            deliveryMode = prefs.getString("${key}delivery_mode", "") ?: "",
            dismissLabel = prefs.getString("${key}dismiss_label", "") ?: "",
            snoozeLabel = prefs.getString("${key}snooze_label", "") ?: "",
            openLabel = prefs.getString("${key}open_label", "") ?: "",
            snoozeMinutes = prefs.getInt("${key}snooze_minutes", 10),
            isReliabilityTest = prefs.getBoolean("${key}is_test", false),
            windowEndMillis = prefs.getLong("${key}window_end", 0L),
            localeCode = prefs.getString("${key}locale", "") ?: ""
        ).takeIf { it.isValid() }
    }

    private fun removeOccurrence(
        context: Context,
        ruleId: String,
        occurrenceId: String
    ) {
        val prefs = prefs(context)
        val occurrences = HashSet(
            prefs.getStringSet("$OCCURRENCES_PREFIX$ruleId", emptySet()) ?: emptySet()
        )
        occurrences.remove(occurrenceId)
        val key = itemKey(ruleId, occurrenceId)
        val editor = prefs.edit()
            .remove("${key}notification_id")
            .remove("${key}title")
            .remove("${key}body")
            .remove("${key}trigger_at")
            .remove("${key}payload")
            .remove("${key}delivery_mode")
            .remove("${key}dismiss_label")
            .remove("${key}snooze_label")
            .remove("${key}open_label")
            .remove("${key}snooze_minutes")
            .remove("${key}is_test")
            .remove("${key}window_end")
            .remove("${key}locale")

        if (occurrences.isEmpty()) {
            val rules = HashSet(
                prefs.getStringSet(ACTIVE_RULE_IDS, emptySet()) ?: emptySet()
            )
            rules.remove(ruleId)
            editor.remove("$OCCURRENCES_PREFIX$ruleId")
            editor.putStringSet(ACTIVE_RULE_IDS, rules)
        } else {
            editor.putStringSet("$OCCURRENCES_PREFIX$ruleId", occurrences)
        }
        editor.apply()
    }

    private fun removeRule(context: Context, ruleId: String) {
        val prefs = prefs(context)
        val rules = HashSet(prefs.getStringSet(ACTIVE_RULE_IDS, emptySet()) ?: emptySet())
        rules.remove(ruleId)
        prefs.edit()
            .remove("$OCCURRENCES_PREFIX$ruleId")
            .putStringSet(ACTIVE_RULE_IDS, rules)
            .apply()
    }

    private fun itemKey(ruleId: String, occurrenceId: String): String =
        "$ITEM_PREFIX${ruleId}_${occurrenceId}_"

    private fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    private const val TAG = "NativeFullScreenScheduler"
}
