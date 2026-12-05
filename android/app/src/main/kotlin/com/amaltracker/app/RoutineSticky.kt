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
import com.amaltracker.app.widgets.AmalWidgetActionEvent
import com.amaltracker.app.widgets.DailyAmalWidgetDataStore
import com.amaltracker.app.widgets.DhikirWidgetDataStore
import org.json.JSONArray
import org.json.JSONObject
import java.time.LocalDate
import java.time.OffsetDateTime

/** One routine time while it runs (made in Dart, `routine_sticky.dart`). */
data class RoutineStickyWindow(
    val id: String,
    val key: String,
    val name: String,
    val title: String,
    val body: String,
    val startMillis: Long,
    val endMillis: Long,
    /** The events "Done ✓" queues for the app; null = no button. */
    val done: JSONArray? = null,
) {
    val day: String get() = id.substringBefore('|')
}

/** Routine support's texts and today's numbers (made in Dart). */
data class RoutineSupportConfig(
    val doneToday: Int = 0,
    val totalToday: Int = 0,
    val summaryAt: Long? = null,
    val labels: Map<String, String> = emptyMap(),
) {
    fun label(key: String, fallback: String) = labels[key]?.takeIf { it.isNotEmpty() } ?: fallback

    /** [template] with `{n}`-style holes filled with the app's digits. */
    fun fill(template: String, vararg values: Pair<String, Int>): String {
        val digits = labels["digits"]?.takeIf { it.length == 10 } ?: "0123456789"
        var text = template
        for ((hole, value) in values) {
            text = text.replace("{$hole}", value.toString().map { digits[it - '0'] }.joinToString(""))
        }
        return text
    }

    companion object {
        fun parse(raw: String?): RoutineSupportConfig {
            if (raw.isNullOrBlank()) return RoutineSupportConfig()
            return try {
                val json = JSONObject(raw)
                val labels = json.optJSONObject("labels")
                RoutineSupportConfig(
                    doneToday = json.optInt("doneToday", 0),
                    totalToday = json.optInt("totalToday", 0),
                    summaryAt = if (json.isNull("summaryAt")) null else json.optLong("summaryAt"),
                    labels = labels?.keys()?.asSequence()?.associateWith { labels.optString(it) }.orEmpty(),
                )
            } catch (_: Exception) {
                RoutineSupportConfig()
            }
        }
    }
}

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
                    name = item.optString("name", ""),
                    title = item.optString("title", ""),
                    body = item.optString("body", ""),
                    startMillis = start,
                    endMillis = end,
                    done = item.optJSONArray("done"),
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

    /** [today]'s windows that have ended (not done: done ones are gone from the list). */
    fun missed(windows: List<RoutineStickyWindow>, now: Long, today: String): List<RoutineStickyWindow> =
        windows.filter { it.day == today && it.endMillis <= now }.sortedBy { it.startMillis }

    /** When the shown set changes next: a start, an end or [extra] after [now]. */
    fun nextChange(windows: List<RoutineStickyWindow>, now: Long, extra: Long? = null): Long? =
        (windows.flatMap { listOf(it.startMillis, it.endMillis) } + listOfNotNull(extra))
            .filter { it > now }
            .minOrNull()

    /** Shown with a sound: the first post within a few minutes of the start. */
    fun alertsAt(window: RoutineStickyWindow, now: Long): Boolean =
        now - window.startMillis in 0 until ALERT_GRACE_MILLIS

    /** Done today: the app's count plus what this phone marked that the app has not seen. */
    fun summaryCounts(
        windows: List<RoutineStickyWindow>,
        config: RoutineSupportConfig,
        doneIds: Set<String>,
        today: String,
    ): Pair<Int, Int> {
        val unseen = windows.count { it.day == today && it.id in doneIds }
        val done = config.doneToday + unseen
        return done to maxOf(config.totalToday, done)
    }

    /** A stable notification id for a time key. */
    fun notificationId(key: String): Int = NOTIFICATION_BASE + (key.hashCode() and 0x3FF)

    const val NOTIFICATION_BASE = 75000
    const val MISSED_ID = 76100
    const val SUMMARY_ID = 76101
    const val ALERT_GRACE_MILLIS = 5 * 60_000L
}

/**
 * The notification that stays while a routine time runs (2026-12-04) and
 * routine support (2026-12-05, the user): a sound once at the start, a
 * "Done ✓" button, the missed times together in one silent notification
 * ("Re-plan" / "Skip all today"), and the day's summary. Android 14+ lets the
 * user swipe even "ongoing" notifications away, so the delete intent posts
 * it again while the time still runs. What the buttons do reaches the app
 * through the widget queues (`WidgetActionSyncService`).
 */
object RoutineStickyScheduler {
    private const val TAG = "IamRoutineSticky"
    private const val PREFS = "iam_routine_sticky"
    private const val KEY_WINDOWS = "windows"
    private const val KEY_SUPPORT = "support"
    private const val KEY_SHOWN = "shown_ids"
    private const val KEY_ALERTED = "alerted_ids"
    private const val KEY_DONE = "done_ids"
    private const val KEY_SKIPPED = "skipped_ids"
    private const val KEY_SUMMARY_DAY = "summary_day"
    private const val KEY_CHANNEL_NAME = "channel_name"
    private const val KEY_CHANNEL_DESCRIPTION = "channel_description"
    private const val OLD_CHANNEL_ID = "iam_routine_sticky_v1"
    private const val CHANNEL_ID = "iam_routine_support_v1"
    private const val REQUEST_ALARM = 7510
    private const val SOURCE = "android_routine_support"

    fun update(
        context: Context,
        windowsJson: String?,
        channelName: String?,
        channelDescription: String?,
        supportJson: String? = null,
    ): Boolean {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putString(KEY_WINDOWS, windowsJson ?: "[]")
            .putString(KEY_SUPPORT, supportJson)
            .putString(KEY_CHANNEL_NAME, channelName)
            .putString(KEY_CHANNEL_DESCRIPTION, channelDescription)
            .apply()
        reschedule(context)
        return true
    }

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun today() = LocalDate.now().toString()

    /** The windows minus what this phone already marked done or skipped. */
    private fun windows(context: Context): List<RoutineStickyWindow> {
        val prefs = prefs(context)
        val handled = prefs.getStringSet(KEY_DONE, emptySet()).orEmpty() +
            prefs.getStringSet(KEY_SKIPPED, emptySet()).orEmpty()
        return RoutineStickyPolicy.parse(prefs.getString(KEY_WINDOWS, null)).filter { it.id !in handled }
    }

    private fun config(context: Context) = RoutineSupportConfig.parse(prefs(context).getString(KEY_SUPPORT, null))

    /** Shows what runs now, the missed ones and the summary; sets the alarm for the next change. */
    fun reschedule(context: Context) {
        try {
            val prefs = prefs(context)
            val windows = windows(context)
            val config = config(context)
            val now = System.currentTimeMillis()
            val today = today()
            val active = RoutineStickyPolicy.active(windows, now)
            val manager = context.getSystemService(NotificationManager::class.java)
            val shownBefore = prefs.getStringSet(KEY_SHOWN, emptySet()).orEmpty()
            val shownNow = active.map { RoutineStickyPolicy.notificationId(it.key).toString() }.toSet()
            for (id in shownBefore - shownNow) {
                id.toIntOrNull()?.let { manager?.cancel(it) }
            }
            val alerted = prefs.getStringSet(KEY_ALERTED, emptySet()).orEmpty()
                .filter { it.startsWith(today) }.toMutableSet()
            for (window in active) {
                val alert = window.id !in alerted && RoutineStickyPolicy.alertsAt(window, now)
                if (alert) alerted.add(window.id)
                post(context, window, now, config, alert)
            }
            prefs.edit().putStringSet(KEY_SHOWN, shownNow).putStringSet(KEY_ALERTED, alerted).apply()
            postMissed(context, RoutineStickyPolicy.missed(windows, now, today), config)
            val summaryAt = config.summaryAt
            if (summaryAt != null && now >= summaryAt && prefs.getString(KEY_SUMMARY_DAY, null) != today &&
                LocalDate.now().toEpochDay() == java.time.Instant.ofEpochMilli(summaryAt)
                    .atZone(java.time.ZoneId.systemDefault()).toLocalDate().toEpochDay()
            ) {
                prefs.edit().putString(KEY_SUMMARY_DAY, today).apply()
                postSummary(context, windows, config, today)
            }
            scheduleNext(context, RoutineStickyPolicy.nextChange(windows, now, summaryAt))
        } catch (e: Exception) {
            Log.w(TAG, "reschedule failed: ${e.message}")
        }
    }

    /** A swipe on [key]'s notification: post it again while its time runs. */
    fun repost(context: Context, key: String) {
        try {
            val now = System.currentTimeMillis()
            val window = RoutineStickyPolicy.active(windows(context), now).firstOrNull { it.key == key } ?: return
            post(context, window, now, config(context), alert = false)
        } catch (e: Exception) {
            Log.w(TAG, "repost failed: ${e.message}")
        }
    }

    /** "Done ✓": queue the window's events, drop it and its notification. */
    fun markDone(context: Context, id: String) {
        try {
            val window = RoutineStickyPolicy.parse(prefs(context).getString(KEY_WINDOWS, null))
                .firstOrNull { it.id == id } ?: return
            val events = window.done ?: return
            for (i in 0 until events.length()) {
                val event = events.optJSONObject(i) ?: continue
                queue(
                    context,
                    window,
                    queue = event.optString("q", "amal"),
                    type = event.optString("type"),
                    itemId = event.optString("id"),
                    amount = event.optInt("amount", 1),
                    slot = event.optString("slot").ifEmpty { window.key },
                )
            }
            addTo(context, KEY_DONE, listOf(window.id))
            context.getSystemService(NotificationManager::class.java)
                ?.cancel(RoutineStickyPolicy.notificationId(window.key))
            reschedule(context)
        } catch (e: Exception) {
            Log.w(TAG, "done failed: ${e.message}")
        }
    }

    /** "Skip all today" on the missed list, or "the rest tomorrow" on the summary. */
    fun skip(context: Context, onlyMissed: Boolean) {
        try {
            val now = System.currentTimeMillis()
            val today = today()
            val windows = windows(context)
            val skipped = if (onlyMissed) RoutineStickyPolicy.missed(windows, now, today)
            else windows.filter { it.day == today }
            for (window in skipped) {
                queue(context, window, "amal", ROUTINE_TIME_SKIP, window.key, 1, window.key)
            }
            addTo(context, KEY_SKIPPED, skipped.map { it.id })
            context.getSystemService(NotificationManager::class.java)?.apply {
                cancel(if (onlyMissed) RoutineStickyPolicy.MISSED_ID else RoutineStickyPolicy.SUMMARY_ID)
            }
            reschedule(context)
        } catch (e: Exception) {
            Log.w(TAG, "skip failed: ${e.message}")
        }
    }

    private fun queue(
        context: Context,
        window: RoutineStickyWindow,
        queue: String,
        type: String,
        itemId: String,
        amount: Int,
        slot: String,
    ) {
        if (type.isEmpty() || itemId.isEmpty()) return
        val event = AmalWidgetActionEvent(
            id = "routine_${type}_${itemId}_${System.nanoTime()}",
            type = type,
            trackerItemId = itemId,
            dateIso = window.day,
            createdAtIso = OffsetDateTime.now().toString(),
            source = SOURCE,
            amount = amount,
            routineSlot = slot,
        )
        if (queue == "dhikr") DhikirWidgetDataStore.appendPendingAction(context, event)
        else DailyAmalWidgetDataStore.appendPendingAction(context, event)
    }

    /** Adds [ids] to a set kept for today and yesterday only. */
    private fun addTo(context: Context, key: String, ids: List<String>) {
        val keep = setOf(today(), LocalDate.now().minusDays(1).toString())
        val prefs = prefs(context)
        val next = (prefs.getStringSet(key, emptySet()).orEmpty() + ids)
            .filter { it.substringBefore('|') in keep }.toSet()
        prefs.edit().putStringSet(key, next).commit()
    }

    fun clear(context: Context) {
        try {
            val prefs = prefs(context)
            val manager = context.getSystemService(NotificationManager::class.java)
            for (id in prefs.getStringSet(KEY_SHOWN, emptySet()).orEmpty()) {
                id.toIntOrNull()?.let { manager?.cancel(it) }
            }
            manager?.cancel(RoutineStickyPolicy.MISSED_ID)
            manager?.cancel(RoutineStickyPolicy.SUMMARY_ID)
            prefs.edit().clear().apply()
            scheduleNext(context, null)
        } catch (e: Exception) {
            Log.w(TAG, "clear failed: ${e.message}")
        }
    }

    private fun channel(context: Context, manager: NotificationManager) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val prefs = prefs(context)
        manager.deleteNotificationChannel(OLD_CHANNEL_ID)
        manager.createNotificationChannel(
            NotificationChannel(
                CHANNEL_ID,
                prefs.getString(KEY_CHANNEL_NAME, null) ?: "Routine",
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                description = prefs.getString(KEY_CHANNEL_DESCRIPTION, null)
                setShowBadge(false)
            }
        )
    }

    /** Opens the routine page ([replan]: with the re-plan sheet). */
    private fun openIntent(context: Context, requestCode: Int, replan: Boolean): PendingIntent =
        PendingIntent.getActivity(
            context,
            requestCode,
            Intent(context, MainActivity::class.java).apply {
                // home_widget reports this action to Dart, which opens /routines.
                action = "es.antonborri.home_widget.action.LAUNCH"
                data = Uri.parse(if (replan) "homeWidget://routines/replan" else "homeWidget://routines")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    private fun broadcast(context: Context, requestCode: Int, action: String, id: String? = null): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            requestCode,
            Intent(context, RoutineStickyReceiver::class.java).setAction(action).apply {
                if (id != null) putExtra(RoutineStickyReceiver.EXTRA_ID, id)
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    private fun notify(context: Context, id: Int, builder: NotificationCompat.Builder) {
        try {
            context.getSystemService(NotificationManager::class.java)?.notify(id, builder.build())
        } catch (e: SecurityException) {
            Log.w(TAG, "notify refused: ${e.message}")
        }
    }

    private fun post(
        context: Context,
        window: RoutineStickyWindow,
        now: Long,
        config: RoutineSupportConfig,
        alert: Boolean,
    ) {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        channel(context, manager)
        val id = RoutineStickyPolicy.notificationId(window.key)
        val dismissed = PendingIntent.getBroadcast(
            context,
            id,
            Intent(context, RoutineStickyReceiver::class.java)
                .setAction(RoutineStickyReceiver.ACTION_DISMISSED)
                .putExtra(RoutineStickyReceiver.EXTRA_KEY, window.key),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_notification)
            .setContentTitle(window.title)
            .setContentText(window.body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(window.body))
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(!alert)
            .setShowWhen(true)
            .setWhen(window.endMillis)
            .setUsesChronometer(true)
            .setChronometerCountDown(true)
            .setTimeoutAfter((window.endMillis - now).coerceAtLeast(1000L))
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setContentIntent(openIntent(context, id, replan = false))
            .setDeleteIntent(dismissed)
        if (window.done != null) {
            builder.addAction(
                0,
                config.label("done", "Done ✓"),
                broadcast(context, id + 2000, RoutineStickyReceiver.ACTION_DONE, window.id),
            )
        }
        notify(context, id, builder)
    }

    /** One silent notification for every missed time of today (none = removed). */
    private fun postMissed(context: Context, missed: List<RoutineStickyWindow>, config: RoutineSupportConfig) {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        if (missed.isEmpty()) {
            manager.cancel(RoutineStickyPolicy.MISSED_ID)
            return
        }
        channel(context, manager)
        val title = config.fill(config.label("missed", "{n} left"), "n" to missed.size)
        val body = missed.joinToString(" · ") { it.name.ifEmpty { it.title } }
        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_notification)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setSilent(true)
            .setOnlyAlertOnce(true)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setContentIntent(openIntent(context, RoutineStickyPolicy.MISSED_ID, replan = true))
            .addAction(0, config.label("replan", "Re-plan"), openIntent(context, RoutineStickyPolicy.MISSED_ID + 1, replan = true))
            .addAction(
                0,
                config.label("skipAll", "Skip all today"),
                broadcast(context, RoutineStickyPolicy.MISSED_ID, RoutineStickyReceiver.ACTION_SKIP_MISSED),
            )
        notify(context, RoutineStickyPolicy.MISSED_ID, builder)
    }

    /** The day's summary: "3 of 5 done today", the rest to tomorrow. */
    private fun postSummary(
        context: Context,
        windows: List<RoutineStickyWindow>,
        config: RoutineSupportConfig,
        today: String,
    ) {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        val doneIds = prefs(context).getStringSet(KEY_DONE, emptySet()).orEmpty()
        val all = RoutineStickyPolicy.parse(prefs(context).getString(KEY_WINDOWS, null))
        val (done, total) = RoutineStickyPolicy.summaryCounts(all, config, doneIds, today)
        if (total == 0) return
        channel(context, manager)
        manager.cancel(RoutineStickyPolicy.MISSED_ID)
        val left = windows.filter { it.day == today }
        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_notification)
            .setOnlyAlertOnce(true)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setContentIntent(openIntent(context, RoutineStickyPolicy.SUMMARY_ID, replan = false))
        if (left.isEmpty()) {
            builder.setContentTitle(config.label("allDone", "All done today"))
        } else {
            val body = left.joinToString(" · ") { it.name.ifEmpty { it.title } }
            builder.setContentTitle(config.fill(config.label("summary", "{d} of {t} done"), "d" to done, "t" to total))
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .addAction(
                    0,
                    config.label("later", "The rest tomorrow"),
                    broadcast(context, RoutineStickyPolicy.SUMMARY_ID, RoutineStickyReceiver.ACTION_LATER),
                )
        }
        notify(context, RoutineStickyPolicy.SUMMARY_ID, builder)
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

    /** `routine_sticky.dart` `routineTimeSkipEventType`. */
    private const val ROUTINE_TIME_SKIP = "skip_routine_time"
}

class RoutineStickyReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_DISMISSED -> intent.getStringExtra(EXTRA_KEY)?.let {
                RoutineStickyScheduler.repost(context, it)
            }
            ACTION_DONE -> intent.getStringExtra(EXTRA_ID)?.let {
                RoutineStickyScheduler.markDone(context, it)
            }
            ACTION_SKIP_MISSED -> RoutineStickyScheduler.skip(context, onlyMissed = true)
            ACTION_LATER -> RoutineStickyScheduler.skip(context, onlyMissed = false)
            else -> RoutineStickyScheduler.reschedule(context)
        }
    }

    companion object {
        const val ACTION_CHANGE = "com.amaltracker.app.ROUTINE_STICKY_CHANGE"
        const val ACTION_DISMISSED = "com.amaltracker.app.ROUTINE_STICKY_DISMISSED"
        const val ACTION_DONE = "com.amaltracker.app.ROUTINE_STICKY_DONE"
        const val ACTION_SKIP_MISSED = "com.amaltracker.app.ROUTINE_STICKY_SKIP_MISSED"
        const val ACTION_LATER = "com.amaltracker.app.ROUTINE_STICKY_LATER"
        const val EXTRA_KEY = "key"
        const val EXTRA_ID = "id"
    }
}
