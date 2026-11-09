package com.amaltracker.app.widgets

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper

/**
 * A redraw alarm at [atMillis] for a widget (non-waking: it fires once the
 * phone is in use). Exact when the app may set exact alarms; otherwise
 * inexact, which Android may stretch by minutes.
 */
fun setWidgetRefreshAlarm(context: Context, atMillis: Long, pending: PendingIntent) {
    val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
    val exactAllowed = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarm.canScheduleExactAlarms()
    if (exactAllowed) {
        alarm.setExact(AlarmManager.RTC, atMillis, pending)
    } else {
        alarm.setWindow(AlarmManager.RTC, atMillis, 60_000L, pending)
    }
}

/**
 * Runs [block] on the main thread after [delayMs] (keep it under ~9 s),
 * keeping this receiver alive meanwhile. Used to hide an undo bar right on
 * time; an alarm for that could come minutes late.
 */
fun BroadcastReceiver.runAfter(delayMs: Long, block: () -> Unit) {
    val pending = goAsync()
    Handler(Looper.getMainLooper()).postDelayed({
        try {
            block()
        } finally {
            pending.finish()
        }
    }, delayMs)
}
