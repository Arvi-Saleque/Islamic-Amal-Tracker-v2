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

        // 1. Parse and normalize action identity.
        val rId = ruleId.trim()
        val oId = occurrenceId.trim()
        
        // 2. Capture current active alarm identity.
        val activeIdentity = ActiveAlarmIdentity.fromPayload(AlarmForegroundService.activePayload)

        // 3. If no valid action identity exists -> reject.
        if (rId.isBlank() || oId.isBlank()) {
            Log.w("AlarmActionReceiver", "Rejected invalid action identity.")
            return
        }

        // 4. If an active alarm exists and action identity does not exactly match it -> reject stale identity.
        if (activeIdentity != null && (activeIdentity.ruleId != rId || activeIdentity.occurrenceId != oId)) {
            Log.w("AlarmActionReceiver", "Rejected stale identity. Action for [$rId/$oId] does not match active [${activeIdentity.ruleId}/${activeIdentity.occurrenceId}].")
            return
        }

        val serviceIntent = Intent(context, AlarmForegroundService::class.java)

        // 5. Only after identity matching, evaluate reliability-test handling.
        if (rId == "reminder_reliability_test_alarm") {
            context.stopService(serviceIntent)
            NativeAlarmScheduler.removeAlarmOccurrenceMetadata(context, rId, oId)
            NativeAlarmScheduler.removeAlarmMetadata(context, rId)
            NativeReminderEventStore.append(
                context,
                rId,
                "DISMISS",
                payload,
                isReliabilityTest = true
            )
            return
        }

        // 6. Then evaluate mission protection snapshot and action policy.
        val rawSnapshot = AlarmMissionSessionCoordinator.getProtectionSnapshot(context)
        val snapshot = if (rawSnapshot != null && activeIdentity != null && rawSnapshot.ruleId == activeIdentity.ruleId && rawSnapshot.occurrenceId == activeIdentity.occurrenceId) {
            rawSnapshot
        } else {
            null
        }

        if (action == "SNOOZE") {
            val payloadObj = StrongAlarmPayload.fromIntent(intent, title, dismissLabel, snoozeLabel)
            val decision = AlarmActionDecisionHelper.evaluateSnooze(rId, oId, activeIdentity, snapshot, isReliabilityTest = false)
            
            if (decision != NotificationActionDecision.ALLOW) {
                Log.w("AlarmActionReceiver", "Snooze rejected by policy for [$rId/$oId]. activeId=${activeIdentity?.occurrenceId}. Decision: $decision")
                return
            }

            val snoozeMinutes = NativeAlarmScheduler.getSnoozeMinutes(context, rId, oId)
                ?: fallbackSnoozeMinutes
            
            // 7. Only an allowed decision may trigger side effects.
            // Scheduler is authoritative for Snooze transitions and creating the new ID
            NativeAlarmScheduler.snoozeStrongAlarm(
                context,
                rId,
                oId,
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
                rId,
                action,
                payload,
                snoozeMinutes = snoozeMinutes,
                snoozedUntilMillis = System.currentTimeMillis() + snoozeMinutes.toLong() * 60L * 1000L
            )
        } else if (action == "DISMISS") {
            val decision = AlarmActionDecisionHelper.evaluateDismiss(rId, oId, activeIdentity, snapshot)
            
            if (decision != NotificationActionDecision.ALLOW) {
                Log.w("AlarmActionReceiver", "Dismiss rejected by policy for [$rId/$oId]. activeId=${activeIdentity?.occurrenceId}. Decision: $decision")
                return
            }

            // 1. Mark session DISMISSED
            val terminalResult = AlarmMissionSessionCoordinator.markSessionDismissed(context, rId, oId)
            
            // 2. Log transition result
            Log.i("AlarmActionReceiver", "Dismiss transition result for [$rId/$oId]: $terminalResult")
            if (terminalResult == SessionTerminalResult.PERSISTENCE_FAILED) {
                Log.e("AlarmActionReceiver", "Persistence failed during Dismiss. Continuing legacy Dismiss flow.")
            }
            
            // 3. Stop service
            context.stopService(serviceIntent)
            
            // 4. Remove metadata
            NativeAlarmScheduler.removeAlarmOccurrenceMetadata(context, rId, oId)
            
            // 5. Append event
            NativeReminderEventStore.append(
                context,
                rId,
                action,
                payload
            )
        }
    }
}
