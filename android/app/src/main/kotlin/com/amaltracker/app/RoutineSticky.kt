package com.amaltracker.app

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import org.json.JSONArray

/** One routine time while it runs (made in Dart, `routine_sticky.dart`). */
data class RoutineStickyWindow(
    val id: String,
    val key: String,
    val title: String,
    val body: String,
    val startMillis: Long,
    val endMillis: Long,
)

/** Pure rules of the running notification (tested in RoutineStickyPolicyTest). */
object RoutineStickyPolicy {
    fun parse(raw: String?): List<RoutineStickyWindow> {
        if (raw.isNullOrBlank()) return emptyList()
        return try {
            val array = JSONArray(raw)
            (0 until array.length()).mapNotNull { index ->
                val item = array.optJSONObject(index) ?: return@mapNotNull null
                val start = item.optLong("start", 0L)
                val end = item.optLong("end", 0L)
                val key = item.optString("key", "")
                if (key.isEmpty() || end <= start) return@mapNotNull null
                RoutineStickyWindow(
                    id = item.optString("id", key),
                    key = key,
                    title = item.optString("title", ""),
                    body = item.optString("body", ""),
                    startMillis = start,
                    endMillis = end,
                )
            }
        } catch (_: Exception) {
            emptyList()
        }
    }

    /** The windows running at [now], one per time key (the latest start wins). */
    fun active(windows: List<RoutineStickyWindow>, now: Long): List<RoutineStickyWindow> =
        windows.filter { it.startMillis <= now && now < it.endMillis }
            .groupBy { it.key }
            .map { (_, list) -> list.maxByOrNull { it.startMillis }!! }
            .sortedBy { it.startMillis }

    /** When the shown set changes next: a start or an end after [now]. */
    fun nextChange(windows: List<RoutineStickyWindow>, now: Long): Long? =
        windows.flatMap { listOf(it.startMillis, it.endMillis) }
            .filter { it > now }
            .minOrNull()

    /** A stable notification id for a time key. */
    fun notificationId(key: String): Int = NOTIFICATION_BASE + (key.hashCode() and 0x3FF)

    const val NOTIFICATION_BASE = 75000
}

/**
 * The notification that stays while a chosen routine time runs (2026-12-04,
 * the user: optional per time, off by default, a swipe brings it back).
 * Android 14+ lets the user swipe even "ongoing" notifications away, so the
 * delete intent posts it again while the time still runs.
 */
object RoutineStickyScheduler {
    private const val TAG = "IamRoutineSticky"
    private const val PREFS = "iam_routine_sticky"
    private const val KEY_WINDOWS = "windows"
    private const val KEY_SHOWN = "shown_ids"
    private const val KEY_CHANNEL_NAME = "channel_name"
    private const val KEY_CHANNEL_DESCRIPTION = "channel_description"
    private const val CHANNEL_ID = "iam_routine_sticky_v1"
    private const val REQUEST_ALARM = 7510

    fun update(context: Context, windowsJson: String?, channelName: String?, channelDescription: String?): Boolean {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putString(KEY_WINDOWS, windowsJson ?: "[]")
            .putString(KEY_CHANNEL_NAME, channelName)
            .putString(KEY_CHANNEL_DESCRIPTION, channelDescription)
            .apply()
        reschedule(context)
        return true
    }

    /** Shows what runs now, hides the rest, and sets the alarm for the next change. */
    fun reschedule(context: Context) {
        try {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val windows = RoutineStickyPolicy.parse(prefs.getString(KEY_WINDOWS, null))
            val now = System.currentTimeMillis()
            val active = RoutineStickyPolicy.active(windows, now)
            val manager = context.getSystemService(NotificationManager::class.java)
            val shownBefore = prefs.getStringSet(KEY_SHOWN, emptySet()).orEmpty()
            val shownNow = active.map { RoutineStickyPolicy.notificationId(it.key).toString() }.toSet()
            for (id in shownBefore - shownNow) {
                id.toIntOrNull()?.let { manager?.cancel(it) }
            }
            for (window in active) post(context, window, now)
            prefs.edit().putStringSet(KEY_SHOWN, shownNow).apply()
            scheduleNext(context, RoutineStickyPolicy.nextChange(windows, now))
        } catch (e: Exception) {
            Log.w(TAG, "reschedule failed: ${e.message}")
        }
    }

    /** A swipe on [key]'s notification: post it again while its time runs. */
    fun repost(context: Context, key: String) {
        try {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val now = System.currentTimeMillis()
            val window = RoutineStickyPolicy.active(
                RoutineStickyPolicy.parse(prefs.getString(KEY_WINDOWS, null)), now
            ).firstOrNull { it.key == key } ?: return
            post(context, window, now)
        } catch (e: Exception) {
            Log.w(TAG, "repost failed: ${e.message}")
        }
    }

    fun clear(context: Context) {
        try {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val manager = context.getSystemService(NotificationManager::class.java)
            for (id in prefs.getStringSet(KEY_SHOWN, emptySet()).orEmpty()) {
                id.toIntOrNull()?.let { manager?.cancel(it) }
            }
            prefs.edit().clear().apply()
            scheduleNext(context, null)
        } catch (e: Exception) {
            Log.w(TAG, "clear failed: ${e.message}")
        }
    }

    private fun post(context: Context, window: RoutineStickyWindow, now: Long) {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    prefs.getString(KEY_CHANNEL_NAME, null) ?: "Routine",
                    NotificationManager.IMPORTANCE_LOW,
                ).apply {
                    description = prefs.getString(KEY_CHANNEL_DESCRIPTION, null)
                    setSound(null, null)
                    enableVibration(false)
                    setShowBadge(false)
                }
            )
        }
        val id = RoutineStickyPolicy.notificationId(window.key)
        val open = PendingIntent.getActivity(
            context,
            id,
            Intent(context, MainActivity::class.java).apply {
                // home_widget reports this action to Dart, which opens /routines.
                action = "es.antonborri.home_widget.action.LAUNCH"
                data = Uri.parse("homeWidget://routines")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val dismissed = PendingIntent.getBroadcast(
            context,
            id,
            Intent(context, RoutineStickyReceiver::class.java)
                .setAction(RoutineStickyReceiver.ACTION_DISMISSED)
                .putExtra(RoutineStickyReceiver.EXTRA_KEY, window.key),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_notification)
            .setContentTitle(window.title)
            .setContentText(window.body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(window.body))
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setShowWhen(true)
            .setWhen(window.endMillis)
            .setUsesChronometer(true)
            .setChronometerCountDown(true)
            .setTimeoutAfter((window.endMillis - now).coerceAtLeast(1000L))
            .setCategory(NotificationCompat.CATEGORY_STATUS)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setContentIntent(open)
            .setDeleteIntent(dismissed)
            .build()
        try {
            manager.notify(id, notification)
        } catch (e: SecurityException) {
            Log.w(TAG, "notify refused: ${e.message}")
        }
    }

    private fun scheduleNext(context: Context, at: Long?) {
        val alarmManager = context.getSystemService(AlarmManager::class.java) ?: return
        val intent = PendingIntent.getBroadcast(
            context,
            REQUEST_ALARM,
            Intent(context, RoutineStickyReceiver::class.java).setAction(RoutineStickyReceiver.ACTION_CHANGE),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        alarmManager.cancel(intent)
        if (at == null) return
        try {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarmManager.canScheduleExactAlarms()) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
            } else {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
            }
        } catch (e: Exception) {
            Log.w(TAG, "alarm failed: ${e.message}")
            alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
        }
    }
}

class RoutineStickyReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_DISMISSED -> intent.getStringExtra(EXTRA_KEY)?.let {
                RoutineStickyScheduler.repost(context, it)
            }
            else -> RoutineStickyScheduler.reschedule(context)
        }
    }

    companion object {
        const val ACTION_CHANGE = "com.amaltracker.app.ROUTINE_STICKY_CHANGE"
        const val ACTION_DISMISSED = "com.amaltracker.app.ROUTINE_STICKY_DISMISSED"
        const val EXTRA_KEY = "key"
    }
}
