package com.amaltracker.app.widgets

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class PrayerWidgetRefreshReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_REFRESH_PRAYER_WIDGET) {
            CurrentPrayerWidgetProvider.updateAll(context)
        }
    }

    companion object {
        const val ACTION_REFRESH_PRAYER_WIDGET =
            "com.amaltracker.app.widgets.ACTION_REFRESH_PRAYER_WIDGET"
    }
}
