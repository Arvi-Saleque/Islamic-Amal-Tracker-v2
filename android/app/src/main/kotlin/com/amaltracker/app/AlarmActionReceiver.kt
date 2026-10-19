package com.amaltracker.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class AlarmActionReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_DISMISS = "com.amaltracker.app.ACTION_DISMISS"
        const val ACTION_SNOOZE = "com.amaltracker.app.ACTION_SNOOZE"

        /**
         * Name stored in [NativeReminderEventStore] for a notification action.
         * Flutter only reads "DISMISS" and "SNOOZE"; the raw intent action was
         * stored before, so these events were dropped on the Dart side.
         */
        internal fun eventNameFor(action: String): String = when (action) {
            ACTION_DISMISS -> "DISMISS"
            ACTION_SNOOZE -> "SNOOZE"
            else -> action
        }
    }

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

        val rawSnapshot = AlarmMissionSessionCoordinator.getProtectionSnapshot(context)
        val snapshot = if (rawSnapshot != null && activeIdentity != null && rawSnapshot.ruleId == activeIdentity.ruleId && rawSnapshot.occurrenceId == activeIdentity.occurrenceId) {
            rawSnapshot
        } else {
            null
        }

        val disposition = AlarmActionDecisionHelper.evaluateDisposition(
            action, rId, oId, activeIdentity, snapshot
        )

        when (disposition) {
            AlarmReceiverDisposition.REJECT_NO_SIDE_EFFECTS -> {
                Log.w("AlarmActionReceiver", "Action $action rejected with NO_SIDE_EFFECTS for [$rId/$oId]. activeId=${activeIdentity?.occurrenceId}.")
            }
            AlarmReceiverDisposition.EXECUTE_RELIABILITY_DISMISS -> {
                val serviceIntent = Intent(context, AlarmForegroundService::class.java)
                context.stopService(serviceIntent)
                NativeAlarmScheduler.removeAlarmOccurrenceMetadata(context, rId, oId)
                NativeAlarmScheduler.removeAlarmMetadata(context, rId)
                NativeReminderEventStore.append(
                    context,
                    rId,
                    oId,
                    "DISMISS",
                    payload,
                    isReliabilityTest = true
                )
            }
            AlarmReceiverDisposition.EXECUTE_SNOOZE -> {
                val activePayload = AlarmForegroundService.activePayload
                if (activePayload == null) {
                    Log.e("AlarmActionReceiver", "Cannot snooze: activePayload is null.")
                    return
                }

                val snoozeMinutes = NativeAlarmScheduler.getSnoozeMinutes(context, rId, oId)
                    ?: fallbackSnoozeMinutes

                val input = NativeAlarmScheduler.SnoozeTransactionInput(
                    currentPayload = activePayload,
                    sessionToken = null, // Or extract from payload if available
                    snoozeMinutes = snoozeMinutes
                )

                val result = NativeAlarmScheduler.snoozeStrongAlarm(
                    context,
                    input
                )

                val success = result.status == SnoozeScheduleStatus.SCHEDULED
                val executionDisposition = AlarmActionDecisionHelper.evaluateSnoozeExecution(success)

                if (executionDisposition == SnoozeExecutionDisposition.STOP_SERVICE_AND_APPEND_EVENT) {
                    NativeReminderEventStore.append(
                        context,
                        rId,
                        oId,
                        eventNameFor(action),
                        payload,
                        snoozeMinutes = snoozeMinutes,
                        snoozedUntilMillis = System.currentTimeMillis() + snoozeMinutes.toLong() * 60L * 1000L
                    )
                    Log.i("AlarmActionReceiver", "Snoozed successfully for [$rId/$oId]")
                    AlarmForegroundService.activeInstance?.handleTerminalHandoff(result.handoff)
                              ?: context.stopService(Intent(context, AlarmForegroundService::class.java))
                } else {
                    Log.w("AlarmActionReceiver", "Snooze failed for [$rId/$oId]. Alarm left ringing.")
                }
            }
            AlarmReceiverDisposition.EXECUTE_DISMISS -> {
                val activePayload = AlarmForegroundService.activePayload
                if (activePayload == null ||
                    activePayload.ruleId != rId ||
                    activePayload.occurrenceId != oId ||
                    activePayload.missionRequired
                ) {
                    Log.w(
                        "AlarmActionReceiver",
                        "Rejected Mission=None dismiss because the active alarm " +
                            "does not exactly match [$rId/$oId]."
                    )
                    return
                }

                val terminalPersisted = TerminalOccurrenceLedger.create(context)
                    .recordTerminalState(
                        rId,
                        oId,
                        TerminalOccurrenceState.DISMISSED,
                        System.currentTimeMillis()
                    )

                if (!terminalPersisted) {
                    Log.e(
                        "AlarmActionReceiver",
                        "Could not persist Mission=None dismiss. Alarm remains active."
                    )
                    return
                }

                NativeAlarmScheduler.removeAlarmOccurrenceMetadata(context, rId, oId)
                NativeReminderEventStore.append(
                    context,
                    rId,
                    oId,
                    eventNameFor(action),
                    payload
                )
                context.stopService(
                    Intent(context, AlarmForegroundService::class.java)
                )
            }
        }
    }
}
