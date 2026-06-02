package com.amaltracker.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.util.Log
import java.util.HashSet

object NativeAlarmScheduler {
    private const val PREFS_NAME = "iam_native_alarms_prefs"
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

    fun scheduleStrongAlarm(
        context: Context,
        ruleId: String,
        title: String,
        body: String,
        triggerAtMillis: Long,
        payload: String,
        dismissLabel: String? = null,
        snoozeLabel: String? = null,
        snoozeMinutes: Int = 5
    ): Boolean {
        Log.d("NativeAlarmScheduler", "Scheduling alarm for rule $ruleId at $triggerAtMillis")
        val safeDismissLabel = dismissLabel ?: context.getString(R.string.alarm_action_dismiss)
        val safeSnoozeLabel = snoozeLabel ?: context.getString(R.string.alarm_action_snooze)
        Log.d("NativeAlarmScheduler", "Labels: dismiss=$safeDismissLabel, snooze=$safeSnoozeLabel")
        val safeSnoozeMinutes = sanitizeSnoozeMinutes(snoozeMinutes)
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return false
        
        val intent = Intent(context, AlarmReceiver::class.java).apply {
            putExtra("ruleId", ruleId)
            putExtra("title", title)
            putExtra("body", body)
            putExtra("triggerAtMillis", triggerAtMillis)
            putExtra("payload", payload)
            putExtra("dismissLabel", safeDismissLabel)
            putExtra("snoozeLabel", safeSnoozeLabel)
            putExtra("snoozeMinutes", safeSnoozeMinutes)
        }

        val pendingIntent = PendingIntent.getBroadcast(
            context,
            ruleId.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val success = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                if (alarmManager.canScheduleExactAlarms()) {
                    alarmManager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMillis,
                        pendingIntent
                    )
                } else {
                    Log.w("NativeAlarmScheduler", "Exact alarm permission missing on API 31+, falling back to setAndAllowWhileIdle")
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMillis,
                        pendingIntent
                    )
                }
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent
                )
            } else {
                alarmManager.setExact(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent
                )
            }
            true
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
                true
            } catch (ex: Exception) {
                Log.e("NativeAlarmScheduler", "Failed scheduling fallback alarm: ${ex.message}")
                false
            }
        } catch (e: Exception) {
            Log.e("NativeAlarmScheduler", "Exception scheduling alarm: ${e.message}")
            false
        }

        if (success) {
            saveAlarmMetadata(context, ruleId, title, body, triggerAtMillis, payload, safeDismissLabel, safeSnoozeLabel, safeSnoozeMinutes)
        } else {
            removeAlarmMetadata(context, ruleId)
        }

        return success
    }

    fun cancelStrongAlarm(context: Context, ruleId: String): Boolean {
        Log.d("NativeAlarmScheduler", "Canceling alarm for rule $ruleId")
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return false
        try {
            val intent = Intent(context, AlarmReceiver::class.java)
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                ruleId.hashCode(),
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )
            if (pendingIntent != null) {
                alarmManager.cancel(pendingIntent)
                pendingIntent.cancel()
            }
            removeAlarmMetadata(context, ruleId)
            return true
        } catch (e: Exception) {
            Log.e("NativeAlarmScheduler", "Error canceling alarm for rule $ruleId: ${e.message}")
            return false
        }
    }

    fun snoozeStrongAlarm(
        context: Context,
        ruleId: String,
        title: String,
        body: String,
        snoozeMinutes: Int,
        payload: String,
        dismissLabel: String? = null,
        snoozeLabel: String? = null
    ): Boolean {
        val safeSnoozeMinutes = sanitizeSnoozeMinutes(snoozeMinutes)
        val triggerAtMillis = System.currentTimeMillis() + (safeSnoozeMinutes.toLong() * 60L * 1000L)
        val snoozePayload = NativeReminderEventStore.payloadForTrigger(payload, triggerAtMillis, ruleId)
        Log.d("NativeAlarmScheduler", "Snoozing alarm for rule $ruleId for $safeSnoozeMinutes mins")
        return scheduleStrongAlarm(context, ruleId, title, body, triggerAtMillis, snoozePayload, dismissLabel, snoozeLabel, safeSnoozeMinutes)
    }

    private fun sanitizeSnoozeMinutes(snoozeMinutes: Int): Int {
        return if (snoozeMinutes > 0) snoozeMinutes else 5
    }

    private fun getPrefs(context: Context): SharedPreferences {
        return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    }

    private fun saveAlarmMetadata(
        context: Context,
        ruleId: String,
        title: String,
        body: String,
        triggerAtMillis: Long,
        payload: String,
        dismissLabel: String,
        snoozeLabel: String,
        snoozeMinutes: Int
    ) {
        val prefs = getPrefs(context)
        val activeIds = prefs.getStringSet("active_alarm_ids", HashSet<String>()) ?: HashSet<String>()
        val updated = HashSet(activeIds)
        updated.add(ruleId)

        prefs.edit().apply {
            putString("alarm_${ruleId}_title", title)
            putString("alarm_${ruleId}_body", body)
            putLong("alarm_${ruleId}_time", triggerAtMillis)
            putString("alarm_${ruleId}_payload", payload)
            putString("alarm_${ruleId}_dismiss_label", dismissLabel)
            putString("alarm_${ruleId}_snooze_label", snoozeLabel)
            putInt("alarm_${ruleId}_snooze_minutes", sanitizeSnoozeMinutes(snoozeMinutes))
            putStringSet("active_alarm_ids", updated)
            apply()
        }
    }

    fun removeAlarmMetadata(context: Context, ruleId: String) {
        val prefs = getPrefs(context)
        val activeIds = prefs.getStringSet("active_alarm_ids", HashSet<String>()) ?: HashSet<String>()
        val updated = HashSet(activeIds)
        updated.remove(ruleId)

        prefs.edit().apply {
            remove("alarm_${ruleId}_title")
            remove("alarm_${ruleId}_body")
            remove("alarm_${ruleId}_time")
            remove("alarm_${ruleId}_payload")
            remove("alarm_${ruleId}_dismiss_label")
            remove("alarm_${ruleId}_snooze_label")
            remove("alarm_${ruleId}_snooze_minutes")
            putStringSet("active_alarm_ids", updated)
            apply()
        }
    }

    fun getSnoozeMinutes(context: Context, ruleId: String): Int? {
        if (ruleId.isEmpty()) return null
        val prefs = getPrefs(context)
        if (!prefs.contains("alarm_${ruleId}_snooze_minutes")) return null
        val minutes = prefs.getInt("alarm_${ruleId}_snooze_minutes", 5)
        return if (minutes > 0) minutes else null
    }

    fun getAlarmPayload(context: Context, ruleId: String): String {
        if (ruleId.isEmpty()) return ""
        return getPrefs(context).getString("alarm_${ruleId}_payload", "") ?: ""
    }

    fun getAlarmDiagnostics(context: Context): List<Map<String, Any?>> {
        val prefs = getPrefs(context)
        val activeIds = prefs.getStringSet("active_alarm_ids", HashSet<String>()) ?: HashSet<String>()
        return activeIds.sorted().map { ruleId ->
            mapOf(
                "ruleId" to ruleId,
                "title" to (prefs.getString("alarm_${ruleId}_title", null) ?: ""),
                "body" to (prefs.getString("alarm_${ruleId}_body", null) ?: ""),
                "triggerAtMillis" to prefs.getLong("alarm_${ruleId}_time", 0L),
                "payload" to (prefs.getString("alarm_${ruleId}_payload", null) ?: ""),
                "dismissLabel" to (prefs.getString("alarm_${ruleId}_dismiss_label", null) ?: context.getString(R.string.alarm_action_dismiss)),
                "snoozeLabel" to (prefs.getString("alarm_${ruleId}_snooze_label", null) ?: context.getString(R.string.alarm_action_snooze)),
                "snoozeMinutes" to (getSnoozeMinutes(context, ruleId) ?: 5),
                "storedInActiveAlarmIds" to true,
                "pendingIntentExists" to pendingIntentExists(context, ruleId)
            )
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

    private fun pendingIntentExists(context: Context, ruleId: String): Boolean {
        val intent = Intent(context, AlarmReceiver::class.java)
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            ruleId.hashCode(),
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        )
        return pendingIntent != null
    }

    fun rescheduleAllActiveAlarms(context: Context) {
        val prefs = getPrefs(context)
        val activeIds = prefs.getStringSet("active_alarm_ids", HashSet<String>()) ?: return
        val now = System.currentTimeMillis()
        for (ruleId in activeIds) {
            val title = prefs.getString("alarm_${ruleId}_title", null) ?: context.getString(R.string.alarm_fallback_title)
            val body = prefs.getString("alarm_${ruleId}_body", "") ?: ""
            val time = prefs.getLong("alarm_${ruleId}_time", 0L)
            val payload = prefs.getString("alarm_${ruleId}_payload", "") ?: ""
            val dismissLabel = prefs.getString("alarm_${ruleId}_dismiss_label", null) ?: context.getString(R.string.alarm_action_dismiss)
            val snoozeLabel = prefs.getString("alarm_${ruleId}_snooze_label", null) ?: context.getString(R.string.alarm_action_snooze)
            val snoozeMinutes = getSnoozeMinutes(context, ruleId) ?: 5
            if (time > now) {
                scheduleStrongAlarm(context, ruleId, title, body, time, payload, dismissLabel, snoozeLabel, snoozeMinutes)
            } else {
                // Remove expired alarm metadata
                removeAlarmMetadata(context, ruleId)
            }
        }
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
        }
        return success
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

    fun cancelStandardWakesForRule(context: Context, ruleId: String): Boolean {
        Log.d("NativeAlarmScheduler", "Canceling standard wakes for rule $ruleId")
        if (ruleId.isEmpty()) return false
        val prefs = getPrefs(context)
        val notificationIds = prefs.getStringSet("$STANDARD_WAKE_IDS_PREFIX$ruleId", HashSet<String>())
            ?: HashSet<String>()
        var success = true
        for (rawId in notificationIds.toList()) {
            val notificationId = rawId.toIntOrNull() ?: continue
            success = cancelStandardWake(context, notificationId) && success
        }
        removeStandardWakeRuleSet(prefs, ruleId)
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
