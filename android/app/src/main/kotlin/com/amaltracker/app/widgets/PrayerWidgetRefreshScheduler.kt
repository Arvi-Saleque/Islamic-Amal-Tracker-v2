package com.amaltracker.app.widgets

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

object PrayerWidgetRefreshScheduler {
    private const val TAG = "PrayerWidgetRefresh"
    private const val MAX_REFRESH_ALARMS = 16
    private const val REQUEST_CODE_BASE = 43000

    fun scheduleRefreshes(context: Context, transitionTimesMillis: List<Long>) {
        cancelRefreshes(context)

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val now = System.currentTimeMillis()
        transitionTimesMillis
            .filter { it > now + 30_000L }
            .distinct()
            .sorted()
            .take(MAX_REFRESH_ALARMS)
            .forEachIndexed { index, triggerAtMillis ->
                val pendingIntent = pendingIntent(context, index)
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                        !alarmManager.canScheduleExactAlarms()
                    ) {
                        alarmManager.setAndAllowWhileIdle(
                            AlarmManager.RTC_WAKEUP,
                            triggerAtMillis,
                            pendingIntent
                        )
                    } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        alarmManager.setExactAndAllowWhileIdle(
                            AlarmManager.RTC_WAKEUP,
                            triggerAtMillis,
                            pendingIntent
                        )
                    } else {
                        @Suppress("DEPRECATION")
                        alarmManager.setExact(
                            AlarmManager.RTC_WAKEUP,
                            triggerAtMillis,
                            pendingIntent
                        )
                    }
                } catch (e: SecurityException) {
                    Log.w(TAG, "Exact widget refresh denied; falling back", e)
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMillis,
                        pendingIntent
                    )
                }
            }
    }

    fun cancelRefreshes(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (index in 0 until MAX_REFRESH_ALARMS) {
            alarmManager.cancel(pendingIntent(context, index))
        }
    }

    private fun pendingIntent(context: Context, index: Int): PendingIntent {
        val intent = Intent(context, PrayerWidgetRefreshReceiver::class.java).apply {
            action = PrayerWidgetRefreshReceiver.ACTION_REFRESH_PRAYER_WIDGET
        }
        return PendingIntent.getBroadcast(
            context,
            REQUEST_CODE_BASE + index,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }
}
