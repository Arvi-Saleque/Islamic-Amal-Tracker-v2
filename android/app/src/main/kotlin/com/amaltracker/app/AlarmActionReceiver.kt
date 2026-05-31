package com.amaltracker.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import org.json.JSONObject

class AlarmActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        val ruleId = intent.getStringExtra("ruleId") ?: ""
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
            NativeAlarmScheduler.removeAlarmMetadata(context, ruleId)
            savePendingAction(
                context,
                ruleId,
                "DISMISS",
                executedByNative = true,
                isReliabilityTest = true
            )
            return
        }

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
            savePendingAction(
                context,
                ruleId,
                action,
                executedByNative = true,
                snoozeMinutes = snoozeMinutes
            )
        } else if (action == "DISMISS") {
            NativeAlarmScheduler.removeAlarmMetadata(context, ruleId)
            savePendingAction(
                context,
                ruleId,
                action,
                executedByNative = true
            )
        }
    }

    private fun savePendingAction(
        context: Context,
        ruleId: String,
        action: String,
        executedByNative: Boolean,
        snoozeMinutes: Int? = null,
        isReliabilityTest: Boolean = false
    ) {
        val prefs = context.getSharedPreferences("iam_native_alarms_prefs", Context.MODE_PRIVATE)
        val pendingStr = prefs.getString("pending_actions", "") ?: ""
        val entry = JSONObject().apply {
            put("ruleId", ruleId)
            put("baseRuleId", baseRuleId(ruleId))
            put("action", action)
            put("executedByNative", executedByNative)
            put("timestampMillis", System.currentTimeMillis())
            if (snoozeMinutes != null) {
                put("snoozeMinutes", snoozeMinutes)
            }
            if (isReliabilityTest) {
                put("isReliabilityTest", true)
            }
        }.toString()
        val newPending = if (pendingStr.isEmpty()) entry else "$pendingStr;$entry"
        prefs.edit().putString("pending_actions", newPending).apply()
    }

    private fun baseRuleId(ruleId: String): String {
        val match = Regex("^(.*)_\\d{4}-\\d{2}-\\d{2}$").find(ruleId)
        return match?.groupValues?.getOrNull(1) ?: ruleId
    }
}
