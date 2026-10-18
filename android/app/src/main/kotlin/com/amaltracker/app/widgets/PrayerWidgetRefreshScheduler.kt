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
    private const val MIDNIGHT_REQUEST_CODE = 42999
    private const val PREFS_NAME = "PrayerWidgetRefreshScheduler"
    private const val STORED_TRANSITIONS_KEY = "transition_times_millis"

    fun scheduleRefreshes(context: Context, transitionTimesMillis: List<Long>) {
        val transitions = transitionTimesMillis
            .distinct()
            .sorted()
            .take(MAX_REFRESH_ALARMS)
        storeRefreshes(context, transitions)
        scheduleRefreshesInternal(context, transitions)
    }

    /**
     * Schedules refreshes at every remaining window boundary of [snapshot]
     * and the next midnight. Called on each render, so the schedule heals
     * itself whenever the widget is drawn for any reason.
     */
    fun ensureScheduled(context: Context, snapshot: PrayerWidgetSnapshot) {
        val now = System.currentTimeMillis()
        try {
            scheduleRefreshes(context, upcomingRefreshTimes(snapshot, now))
            scheduleMidnightRefresh(context)
        } catch (e: Exception) {
            Log.w(TAG, "Could not re-arm prayer widget refreshes", e)
        }
    }

    /** Window starts and ends still ahead of [nowMillis], plus the next midnight. */
    internal fun upcomingRefreshTimes(
        snapshot: PrayerWidgetSnapshot,
        nowMillis: Long,
        nextMidnightMillis: Long = WidgetSnapshotDate.nextMidnightMillis(nowMillis)
    ): List<Long> {
        val boundaries = snapshot.prayers.flatMap { listOf(it.startMillis, it.endMillis) }
        return (boundaries + nextMidnightMillis)
            .filter { it > nowMillis }
            .distinct()
            .sorted()
    }

    fun rescheduleStoredRefreshes(context: Context) {
        val transitions = readStoredRefreshes(context)
        if (transitions.isNotEmpty()) {
            scheduleRefreshesInternal(context, transitions)
        }
    }

    fun scheduleMidnightRefresh(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        scheduleAlarm(
            alarmManager = alarmManager,
            triggerAtMillis = WidgetSnapshotDate.nextMidnightMillis(),
            pendingIntent = midnightPendingIntent(context)
        )
    }

    fun cancelRefreshes(context: Context) {
        clearStoredRefreshes(context)
        cancelScheduledAlarms(context)
    }

    fun cancelAllRefreshes(context: Context) {
        cancelRefreshes(context)
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarmManager.cancel(midnightPendingIntent(context))
    }

    private fun scheduleRefreshesInternal(context: Context, transitionTimesMillis: List<Long>) {
        cancelScheduledAlarms(context)

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarmTimes(transitionTimesMillis, System.currentTimeMillis())
            .forEachIndexed { index, triggerAtMillis ->
                scheduleAlarm(
                    alarmManager = alarmManager,
                    triggerAtMillis = triggerAtMillis,
                    pendingIntent = pendingIntent(context, index)
                )
            }
    }

    /**
     * The refresh times that get an alarm: every one still ahead of
     * [nowMillis], however close. All alarms are cancelled before these are
     * set, so skipping a near boundary would leave it with no refresh at all
     * (the widget then shows the old prayer until the next one).
     */
    internal fun alarmTimes(transitionTimesMillis: List<Long>, nowMillis: Long): List<Long> {
        return transitionTimesMillis
            .filter { it > nowMillis }
            .take(MAX_REFRESH_ALARMS)
    }

    private fun scheduleAlarm(
        alarmManager: AlarmManager,
        triggerAtMillis: Long,
        pendingIntent: PendingIntent
    ) {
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

    private fun cancelScheduledAlarms(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (index in 0 until MAX_REFRESH_ALARMS) {
            alarmManager.cancel(pendingIntent(context, index))
        }
    }

    private fun storeRefreshes(context: Context, transitionTimesMillis: List<Long>) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(STORED_TRANSITIONS_KEY, transitionTimesMillis.joinToString(","))
            .apply()
    }

    private fun readStoredRefreshes(context: Context): List<Long> {
        val raw = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(STORED_TRANSITIONS_KEY, null)
            ?: return emptyList()
        return raw.split(",").mapNotNull { value -> value.toLongOrNull() }
    }

    private fun clearStoredRefreshes(context: Context) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .remove(STORED_TRANSITIONS_KEY)
            .apply()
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

    private fun midnightPendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, PrayerWidgetRefreshReceiver::class.java).apply {
            action = PrayerWidgetRefreshReceiver.ACTION_REFRESH_ALL_HOME_WIDGETS
        }
        return PendingIntent.getBroadcast(
            context,
            MIDNIGHT_REQUEST_CODE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }
}
