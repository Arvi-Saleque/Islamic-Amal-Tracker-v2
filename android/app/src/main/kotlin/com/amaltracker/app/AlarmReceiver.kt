package com.amaltracker.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.PowerManager
import android.util.Log

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Log.d("AlarmReceiver", "AlarmReceiver triggered!")
        val ruleId = intent.getStringExtra("ruleId") ?: ""
        val occurrenceId = intent.getStringExtra("occurrenceId") ?: ""
        val title = intent.getStringExtra("title") ?: context.getString(R.string.alarm_fallback_title)
        val body = intent.getStringExtra("body") ?: ""
        val triggerAtMillis = intent.getLongExtra("triggerAtMillis", 0L)
        val payload = intent.getStringExtra("payload") ?: ""
        val dismissLabel = intent.getStringExtra("dismissLabel") ?: context.getString(R.string.alarm_action_dismiss)
        val snoozeLabel = intent.getStringExtra("snoozeLabel") ?: context.getString(R.string.alarm_action_snooze)
        val snoozeMinutes = intent.getIntExtra("snoozeMinutes", 5).takeIf { it > 0 } ?: 5
        val tone = intent.getStringExtra("tone") ?: "default"

        val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
        val wakeLock = pm?.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "IAM:AlarmWakeLock"
        )
        wakeLock?.acquire(10000L) // 10 seconds

        val serviceIntent = Intent(context, AlarmForegroundService::class.java).apply {
            putExtra("ruleId", ruleId)
            putExtra("occurrenceId", occurrenceId)
            putExtra("title", title)
            putExtra("body", body)
            putExtra("triggerAtMillis", triggerAtMillis)
            putExtra("payload", payload)
            putExtra("dismissLabel", dismissLabel)
            putExtra("snoozeLabel", snoozeLabel)
            putExtra("snoozeMinutes", snoozeMinutes)
            putExtra("tone", tone)
        }

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(serviceIntent)
            } else {
                context.startService(serviceIntent)
            }
        } catch (e: Exception) {
            Log.e("AlarmReceiver", "Failed to start AlarmForegroundService", e)
        }
    }
}
