package com.amaltracker.app.widgets

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class PrayerWidgetRefreshReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_REFRESH_PRAYER_WIDGET -> {
                CurrentPrayerWidgetProvider.updateAll(context)
            }
            ACTION_REFRESH_ALL_HOME_WIDGETS -> {
                CurrentPrayerWidgetProvider.updateAll(context)
                DailyAmalWidgetProvider.updateAll(context)
                DhikirWidgetProvider.updateAll(context)
                PrayerWidgetRefreshScheduler.scheduleMidnightRefresh(context)
            }
        }
    }

    companion object {
        const val ACTION_REFRESH_PRAYER_WIDGET =
            "com.amaltracker.app.widgets.ACTION_REFRESH_PRAYER_WIDGET"
        const val ACTION_REFRESH_ALL_HOME_WIDGETS =
            "com.amaltracker.app.widgets.ACTION_REFRESH_ALL_HOME_WIDGETS"
    }
}
