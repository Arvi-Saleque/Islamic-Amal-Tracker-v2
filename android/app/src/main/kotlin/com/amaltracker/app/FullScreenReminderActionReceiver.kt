package com.amaltracker.app

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class FullScreenReminderActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val reminder = FullScreenReminderPayload.fromIntent(intent)
        if (!reminder.isValid()) return

        when (intent.action) {
            ACTION_DISMISS -> dismiss(context, reminder)
            ACTION_SNOOZE -> snooze(context, reminder)
            ACTION_OPEN -> openApp(context, reminder)
        }
    }

    private fun dismiss(context: Context, reminder: FullScreenReminderPayload) {
        cancelNotification(context, reminder.notificationId)
        NativeFullScreenReminderScheduler.cancelOccurrence(
            context,
            reminder.ruleId,
            reminder.occurrenceId
        )
        NativeReminderEventStore.append(
            context,
            reminder.ruleId,
            reminder.occurrenceId,
            "DISMISS",
            reminder.payload,
            isReliabilityTest = reminder.isReliabilityTest
        )
        FullScreenReminderActivity.finishIfShowing(
            reminder.ruleId,
            reminder.occurrenceId
        )
    }

    private fun snooze(context: Context, reminder: FullScreenReminderPayload) {
        val triggerAt = System.currentTimeMillis() +
            reminder.snoozeMinutes.toLong() * 60L * 1000L
        val nextOccurrenceId = "${reminder.ruleId}:$triggerAt"
        val next = reminder.copy(
            occurrenceId = nextOccurrenceId,
            triggerAtMillis = triggerAt,
            payload = NativeReminderEventStore.payloadForTrigger(
                reminder.payload,
                triggerAt,
                nextOccurrenceId
            )
        )
        val result = NativeFullScreenReminderScheduler.schedule(context, next)
        if (!result.isSuccess) {
            Log.e(TAG, "Unable to schedule full-screen reminder snooze")
            return
        }

        cancelNotification(context, reminder.notificationId)
        NativeReminderEventStore.append(
            context,
            reminder.ruleId,
            reminder.occurrenceId,
            "SNOOZE",
            reminder.payload,
            snoozeMinutes = reminder.snoozeMinutes,
            snoozedUntilMillis = triggerAt,
            isReliabilityTest = reminder.isReliabilityTest
        )
        FullScreenReminderActivity.finishIfShowing(
            reminder.ruleId,
            reminder.occurrenceId
        )
    }

    private fun openApp(context: Context, reminder: FullScreenReminderPayload) {
        cancelNotification(context, reminder.notificationId)
        NativeReminderEventStore.append(
            context,
            reminder.ruleId,
            reminder.occurrenceId,
            "OPENED",
            reminder.payload,
            isReliabilityTest = reminder.isReliabilityTest
        )
        FullScreenReminderActivity.finishIfShowing(
            reminder.ruleId,
            reminder.occurrenceId
        )
        val appIntent = Intent(context, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            )
            reminder.toIntentExtras(this)
            putExtra("openedFromFullScreenReminder", true)
        }
        context.startActivity(appIntent)
    }

    private fun cancelNotification(context: Context, notificationId: Int) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
            as? NotificationManager
        manager?.cancel(notificationId)
    }

    companion object {
        const val ACTION_DISMISS =
            "com.amaltracker.app.FULLSCREEN_REMINDER_DISMISS"
        const val ACTION_SNOOZE =
            "com.amaltracker.app.FULLSCREEN_REMINDER_SNOOZE"
        const val ACTION_OPEN =
            "com.amaltracker.app.FULLSCREEN_REMINDER_OPEN"
        private const val TAG = "FullScreenReminderAction"
    }
}
