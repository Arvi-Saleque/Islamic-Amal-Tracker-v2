package com.amaltracker.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class AlarmActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        val ruleId = intent.getStringExtra("ruleId") ?: ""
        val occurrenceId = intent.getStringExtra("occurrenceId") ?: ""
        val payload = intent.getStringExtra("payload") ?: ""
        val title = intent.getStringExtra("title") ?: context.getString(R.string.alarm_fallback_title)
        val body = intent.getStringExtra("body") ?: ""
        val dismissLabel = intent.getStringExtra("dismissLabel") ?: context.getString(R.string.alarm_action_dismiss)
        val snoozeLabel = intent.getStringExtra("snoozeLabel") ?: context.getString(R.string.alarm_action_snooze)
        val fallbackSnoozeMinutes = intent.getIntExtra("snoozeMinutes", 5).takeIf { it > 0 } ?: 5

        Log.d("AlarmActionReceiver", "Received action $action for rule $ruleId")

        // 1. Stop Foreground Service
        val serviceIntent = Intent(context, AlarmForegroundService::class.java)
        context.stopService(serviceIntent)

        if (ruleId == "reminder_reliability_test_alarm") {
            NativeAlarmScheduler.removeAlarmOccurrenceMetadata(context, ruleId, occurrenceId)
            NativeAlarmScheduler.removeAlarmMetadata(context, ruleId)
            NativeReminderEventStore.append(
                context,
                ruleId,
                "DISMISS",
                payload,
                isReliabilityTest = true
            )
            return
        }

        if (action == "SNOOZE") {
            val snoozeMinutes = NativeAlarmScheduler.getSnoozeMinutes(context, ruleId, occurrenceId)
                ?: fallbackSnoozeMinutes
            NativeAlarmScheduler.snoozeStrongAlarm(
                context,
                ruleId,
                occurrenceId,
                title,
                body,
                snoozeMinutes,
                payload,
                dismissLabel,
                snoozeLabel
            )
            NativeReminderEventStore.append(
                context,
                ruleId,
                action,
                payload,
                snoozeMinutes = snoozeMinutes,
                snoozedUntilMillis = System.currentTimeMillis() + snoozeMinutes.toLong() * 60L * 1000L
            )
        } else if (action == "DISMISS") {
            NativeAlarmScheduler.removeAlarmOccurrenceMetadata(context, ruleId, occurrenceId)
            NativeReminderEventStore.append(
                context,
                ruleId,
                action,
                payload
            )
        }
    }
}
