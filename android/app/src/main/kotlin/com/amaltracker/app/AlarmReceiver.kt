package com.amaltracker.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.PowerManager
import android.util.Log

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (NativeAlarmScheduler.isAccountLogoutPending(context)) return
        Log.d("AlarmReceiver", "AlarmReceiver triggered!")
        val payloadObj = StrongAlarmPayload.fromIntent(
            intent,
            context.getString(R.string.alarm_fallback_title),
            context.getString(R.string.alarm_action_dismiss),
            context.getString(R.string.alarm_action_snooze)
        )
        if (!NativeAlarmScheduler.isStrongOccurrenceScheduled(context, payloadObj.ruleId, payloadObj.occurrenceId)) return

        if (TerminalOccurrenceLedger.create(context).isTerminal(
                payloadObj.ruleId,
                payloadObj.occurrenceId
            )
        ) {
            Log.i(
                "AlarmReceiver",
                "Ignoring terminal occurrence before foreground-service start: " +
                    "[${payloadObj.ruleId}/${payloadObj.occurrenceId}]"
            )
            return
        }

        // Fixed-time alarms schedule next week's occurrence themselves, so they
        // keep going even if the app is never opened again.
        try {
            NativeAlarmScheduler.scheduleNextWeekOccurrence(context, payloadObj)
        } catch (e: Exception) {
            Log.e("AlarmReceiver", "Could not schedule next week's occurrence", e)
        }

        val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
        val wakeLock = pm?.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "IAM:AlarmWakeLock"
        )
        wakeLock?.acquire(10000L) // 10 seconds

        val serviceIntent = Intent(context, AlarmForegroundService::class.java).apply {
            payloadObj.toIntentExtras(this)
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
