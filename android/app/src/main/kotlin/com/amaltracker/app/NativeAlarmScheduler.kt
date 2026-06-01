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
        scheduledTriggerMillis: Long
    ): Boolean {
        Log.d("NativeAlarmScheduler", "Scheduling standard wake for rule $ruleId at $triggerAtMillis")
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return false
        
        val intent = Intent(context, StandardReminderReceiver::class.java).apply {
            putExtra("ruleId", ruleId)
            putExtra("notificationId", notificationId)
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
            notificationId,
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
            Log.e("NativeAlarmScheduler", "SecurityException scheduling standard wake: ${e.message}, falling back to inexact scheduling")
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
                Log.e("NativeAlarmScheduler", "Failed scheduling standard wake fallback: ${ex.message}")
                false
            }
        } catch (e: Exception) {
            Log.e("NativeAlarmScheduler", "Exception scheduling standard wake: ${e.message}")
            false
        }
        return success
    }

    fun cancelStandardWake(context: Context, notificationId: Int): Boolean {
        Log.d("NativeAlarmScheduler", "Canceling standard wake for id $notificationId")
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return false
        try {
            val intent = Intent(context, StandardReminderReceiver::class.java)
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                notificationId,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )
            if (pendingIntent != null) {
                alarmManager.cancel(pendingIntent)
                pendingIntent.cancel()
            }
            return true
        } catch (e: Exception) {
            Log.e("NativeAlarmScheduler", "Error canceling standard wake for id $notificationId: ${e.message}")
            return false
        }
    }
}
