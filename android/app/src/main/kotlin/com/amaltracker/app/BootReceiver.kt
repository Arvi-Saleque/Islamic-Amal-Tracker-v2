package com.amaltracker.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import com.amaltracker.app.widgets.CurrentPrayerWidgetProvider
import com.amaltracker.app.widgets.DailyAmalWidgetProvider
import com.amaltracker.app.widgets.DhikirWidgetProvider
import com.amaltracker.app.widgets.PrayerWidgetRefreshScheduler

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        Log.d("BootReceiver", "BootReceiver triggered with action $action")
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == "android.intent.action.QUICKBOOT_POWERON" ||
            action == "com.htc.intent.action.QUICKBOOT_POWERON" ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            NativeAlarmScheduler.rescheduleAllActiveAlarms(context)
            NativeAlarmScheduler.rescheduleStandardWakes(context)
            DhikrIntervalScheduler.reschedule(context)
            RoutineStickyScheduler.reschedule(context)
            StrictLockScheduler.reschedule(context)
            // Content filter held back from 4112 (NativeFeatureFlags).
            if (NativeFeatureFlags.CONTENT_FILTER) FilterVpnService.sync(context)
            NativeFullScreenReminderScheduler.rescheduleAll(context)
            PrayerWidgetRefreshScheduler.rescheduleStoredRefreshes(context)
            PrayerWidgetRefreshScheduler.scheduleMidnightRefresh(context)
            CurrentPrayerWidgetProvider.updateAll(context)
            DailyAmalWidgetProvider.updateAll(context)
            DhikirWidgetProvider.updateAll(context)
        }
    }
}
