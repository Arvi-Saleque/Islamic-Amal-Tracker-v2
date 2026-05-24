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
        payload: String
    ) {
        Log.d("NativeAlarmScheduler", "Scheduling alarm for rule $ruleId at $triggerAtMillis")
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        
        val intent = Intent(context, AlarmReceiver::class.java).apply {
            putExtra("ruleId", ruleId)
            putExtra("title", title)
            putExtra("body", body)
            putExtra("payload", payload)
        }

        val pendingIntent = PendingIntent.getBroadcast(
            context,
            ruleId.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // Save metadata to SharedPreferences for Boot reschedules
        saveAlarmMetadata(context, ruleId, title, body, triggerAtMillis, payload)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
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
    }

    fun cancelStrongAlarm(context: Context, ruleId: String) {
        Log.d("NativeAlarmScheduler", "Canceling alarm for rule $ruleId")
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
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
    }

    fun snoozeStrongAlarm(
        context: Context,
        ruleId: String,
        title: String,
        body: String,
        snoozeMinutes: Int,
        payload: String
    ) {
        val triggerAtMillis = System.currentTimeMillis() + (snoozeMinutes.toLong() * 60L * 1000L)
        Log.d("NativeAlarmScheduler", "Snoozing alarm for rule $ruleId for $snoozeMinutes mins")
        scheduleStrongAlarm(context, ruleId, title, body, triggerAtMillis, payload)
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
        payload: String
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
            putStringSet("active_alarm_ids", updated)
            apply()
        }
    }

    fun rescheduleAllActiveAlarms(context: Context) {
        val prefs = getPrefs(context)
        val activeIds = prefs.getStringSet("active_alarm_ids", HashSet<String>()) ?: return
        val now = System.currentTimeMillis()
        for (ruleId in activeIds) {
            val title = prefs.getString("alarm_${ruleId}_title", "Reminder") ?: "Reminder"
            val body = prefs.getString("alarm_${ruleId}_body", "") ?: ""
            val time = prefs.getLong("alarm_${ruleId}_time", 0L)
            val payload = prefs.getString("alarm_${ruleId}_payload", "") ?: ""
            if (time > now) {
                scheduleStrongAlarm(context, ruleId, title, body, time, payload)
            } else {
                // Remove expired alarm metadata
                removeAlarmMetadata(context, ruleId)
            }
        }
    }
}
