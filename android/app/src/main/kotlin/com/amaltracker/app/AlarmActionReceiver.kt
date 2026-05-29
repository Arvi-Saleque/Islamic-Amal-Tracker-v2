package com.amaltracker.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class AlarmActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        val ruleId = intent.getStringExtra("ruleId") ?: ""
        val payload = intent.getStringExtra("payload") ?: ""
        val title = intent.getStringExtra("title") ?: "Reminder"
        val body = intent.getStringExtra("body") ?: ""
        val dismissLabel = intent.getStringExtra("dismissLabel") ?: "Dismiss"
        val snoozeLabel = intent.getStringExtra("snoozeLabel") ?: "Snooze"
        val fallbackSnoozeMinutes = intent.getIntExtra("snoozeMinutes", 5).takeIf { it > 0 } ?: 5

        Log.d("AlarmActionReceiver", "Received action $action for rule $ruleId")

        // 1. Stop Foreground Service
        val serviceIntent = Intent(context, AlarmForegroundService::class.java)
        context.stopService(serviceIntent)

        // 2. Persist the action for Flutter to read
        savePendingAction(context, ruleId, action)

        if (action == "SNOOZE") {
            val snoozeMinutes = NativeAlarmScheduler.getSnoozeMinutes(context, ruleId)
                ?: fallbackSnoozeMinutes
            NativeAlarmScheduler.snoozeStrongAlarm(
                context,
                ruleId,
                title,
                body,
                snoozeMinutes,
                payload,
                dismissLabel,
                snoozeLabel
            )
        } else if (action == "DISMISS") {
            NativeAlarmScheduler.removeAlarmMetadata(context, ruleId)
        }
    }

    private fun savePendingAction(context: Context, ruleId: String, action: String) {
        val prefs = context.getSharedPreferences("iam_native_alarms_prefs", Context.MODE_PRIVATE)
        val pendingStr = prefs.getString("pending_actions", "") ?: ""
        val entry = "$ruleId:$action"
        val newPending = if (pendingStr.isEmpty()) entry else "$pendingStr;$entry"
        prefs.edit().putString("pending_actions", newPending).apply()
    }
}
