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

        // Do NOT stop the service upfront here. We need to handle transitions first.
        val serviceIntent = Intent(context, AlarmForegroundService::class.java)

        if (ruleId == "reminder_reliability_test_alarm") {
            context.stopService(serviceIntent)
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
            val payloadObj = StrongAlarmPayload.fromIntent(intent, title, dismissLabel, snoozeLabel)
            val snapshot = AlarmMissionSessionCoordinator.getProtectionSnapshot(context)
            val decision = AlarmActionDecisionHelper.evaluateSnooze(ruleId, occurrenceId, payloadObj.missionRequired, snapshot, isReliabilityTest = false)
            
            if (decision != NotificationActionDecision.ALLOW) {
                Log.w("AlarmActionReceiver", "Snooze rejected by policy for [$ruleId/$occurrenceId]. Decision: $decision")
                return
            }

            val snoozeMinutes = NativeAlarmScheduler.getSnoozeMinutes(context, ruleId, occurrenceId)
                ?: fallbackSnoozeMinutes
            
            // Scheduler is authoritative for Snooze transitions and creating the new ID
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
            
            // Stop service after scheduler returns
            context.stopService(serviceIntent)
            
            NativeReminderEventStore.append(
                context,
                ruleId,
                action,
                payload,
                snoozeMinutes = snoozeMinutes,
                snoozedUntilMillis = System.currentTimeMillis() + snoozeMinutes.toLong() * 60L * 1000L
            )
        } else if (action == "DISMISS") {
            val payloadObj = StrongAlarmPayload.fromIntent(intent, title, dismissLabel, snoozeLabel)
            val snapshot = AlarmMissionSessionCoordinator.getProtectionSnapshot(context)
            val decision = AlarmActionDecisionHelper.evaluateDismiss(ruleId, occurrenceId, payloadObj.missionRequired, snapshot)
            
            if (decision != NotificationActionDecision.ALLOW) {
                Log.w("AlarmActionReceiver", "Dismiss rejected by policy for [$ruleId/$occurrenceId]. Decision: $decision")
                return
            }

            // 1. Mark session DISMISSED
            val terminalResult = AlarmMissionSessionCoordinator.markSessionDismissed(context, ruleId, occurrenceId)
            
            // 2. Log transition result
            Log.i("AlarmActionReceiver", "Dismiss transition result for [$ruleId/$occurrenceId]: $terminalResult")
            if (terminalResult == SessionTerminalResult.PERSISTENCE_FAILED) {
                Log.e("AlarmActionReceiver", "Persistence failed during Dismiss. Continuing legacy Dismiss flow.")
            }
            
            // 3. Stop service
            context.stopService(serviceIntent)
            
            // 4. Remove metadata
            NativeAlarmScheduler.removeAlarmOccurrenceMetadata(context, ruleId, occurrenceId)
            
            // 5. Append event
            NativeReminderEventStore.append(
                context,
                ruleId,
                action,
                payload
            )
        }
    }
}
