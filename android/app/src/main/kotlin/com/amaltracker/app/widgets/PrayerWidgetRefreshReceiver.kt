package com.amaltracker.app.widgets

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class PrayerWidgetRefreshReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_REFRESH_PRAYER_WIDGET -> {
                CurrentPrayerWidgetProvider.updateAll(context)
                // The routine widget's header shows the same prayer window.
                RoutineWidgetProvider.updateAll(context)
            }
            ACTION_REFRESH_ALL_HOME_WIDGETS,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            ACTION_EXACT_ALARM_PERMISSION_CHANGED -> {
                // The clock moved, or alarms may now be exact: redraw and
                // re-arm everything (rendering reschedules the refreshes).
                CurrentPrayerWidgetProvider.updateAll(context)
                DailyAmalWidgetProvider.updateAll(context)
                DhikirWidgetProvider.updateAll(context)
                RoutineWidgetProvider.updateAll(context)
                PrayerWidgetRefreshScheduler.scheduleMidnightRefresh(context)
            }
        }
    }

    companion object {
        /** AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED (API 31). */
        const val ACTION_EXACT_ALARM_PERMISSION_CHANGED =
            "android.app.action.SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED"

        const val ACTION_REFRESH_PRAYER_WIDGET =
            "com.amaltracker.app.widgets.ACTION_REFRESH_PRAYER_WIDGET"
        const val ACTION_REFRESH_ALL_HOME_WIDGETS =
            "com.amaltracker.app.widgets.ACTION_REFRESH_ALL_HOME_WIDGETS"
    }
}
