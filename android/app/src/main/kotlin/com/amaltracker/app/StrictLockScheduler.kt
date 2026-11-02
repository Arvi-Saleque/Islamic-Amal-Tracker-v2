package com.amaltracker.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import androidx.core.content.ContextCompat
import org.json.JSONObject
import java.time.LocalDate

/**
 * Salah lock (phase 5a): keeps the plan and the day's state on the phone and
 * starts [StrictLockService] when a window begins. The service stops itself
 * when no window runs. Re-armed on boot and on clock/zone changes.
 */
object StrictLockScheduler {
    private const val PREFS = "iam_strict_lock"
    private const val KEY_CONFIG = "config"
    private const val KEY_ENDED = "ended"
    private const val KEY_UNLOCKED = "unlocked_until"
    private const val KEY_UNLOCK_DAY = "unlock_day"
    private const val KEY_UNLOCK_COUNT = "unlock_count"
    private const val REQUEST_START = 7401

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun config(context: Context): StrictLockConfig =
        StrictLockConfig.parse(prefs(context).getString(KEY_CONFIG, null))

    /** Saves the plan from Dart and re-arms. */
    fun setConfig(context: Context, raw: String?) {
        prefs(context).edit().putString(KEY_CONFIG, raw ?: "").apply()
        // Ended ids of windows that are gone are dropped.
        val ids = config(context).windows.map { it.id }.toSet()
        saveEnded(context, endedWindows(context).intersect(ids))
        reschedule(context)
    }

    fun endedWindows(context: Context): Set<String> =
        prefs(context).getStringSet(KEY_ENDED, emptySet())?.toSet() ?: emptySet()

    private fun saveEnded(context: Context, ids: Set<String>) {
        prefs(context).edit().putStringSet(KEY_ENDED, ids).apply()
    }

    /** The prayer was marked (here or in the app): its window ends now. */
    fun endWindow(context: Context, windowId: String) {
        saveEnded(context, endedWindows(context) + windowId)
        reschedule(context)
    }

    /** Ends every window of [prayer] on [day] (marked in the app). */
    fun endPrayer(context: Context, prayer: String, day: String) {
        val ids = config(context).windows
            .filter { it.prayer == prayer && it.day == day }
            .map { it.id }
        if (ids.isEmpty()) return
        saveEnded(context, endedWindows(context) + ids)
        reschedule(context)
    }

    fun unlockedUntil(context: Context): Map<String, Long> {
        val raw = prefs(context).getString(KEY_UNLOCKED, null) ?: return emptyMap()
        return try {
            val json = JSONObject(raw)
            val now = System.currentTimeMillis()
            json.keys().asSequence()
                .associateWith { json.optLong(it, 0L) }
                .filterValues { it > now }
        } catch (error: Exception) {
            emptyMap()
        }
    }

    fun unlocksUsedToday(context: Context): Int {
        val today = LocalDate.now().toString()
        val p = prefs(context)
        return if (p.getString(KEY_UNLOCK_DAY, null) == today) p.getInt(KEY_UNLOCK_COUNT, 0) else 0
    }

    /** "Open anyway": [pkg] is free for the configured minutes. */
    fun unlock(context: Context, pkg: String) {
        val config = config(context)
        val until = System.currentTimeMillis() + config.unlockMinutes * 60_000L
        val map = unlockedUntil(context).toMutableMap()
        map[pkg] = until
        val json = JSONObject()
        map.forEach { (k, v) -> json.put(k, v) }
        val today = LocalDate.now().toString()
        prefs(context).edit()
            .putString(KEY_UNLOCKED, json.toString())
            .putString(KEY_UNLOCK_DAY, today)
            .putInt(KEY_UNLOCK_COUNT, unlocksUsedToday(context) + 1)
            .apply()
    }

    fun canDrawOverlays(context: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(context)

    /** Starts the service now if a window runs, else arms the next start. */
    fun reschedule(context: Context) {
        val config = config(context)
        val now = System.currentTimeMillis()
        val ended = endedWindows(context)
        cancelAlarm(context)
        if (StrictLockPolicy.activeWindow(config, now, ended) != null) {
            startService(context)
            return
        }
        StrictLockService.stop(context)
        val next = StrictLockPolicy.nextStart(config, now, ended) ?: return
        armAlarm(context, next)
    }

    private fun startService(context: Context) {
        try {
            ContextCompat.startForegroundService(
                context,
                Intent(context, StrictLockService::class.java),
            )
        } catch (error: Exception) {
            // Not allowed to start from here (background limits): try again
            // in a minute from an exact alarm, which is allowed to.
            armAlarm(context, System.currentTimeMillis() + 60_000L)
        }
    }

    private fun pendingIntent(context: Context): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            REQUEST_START,
            Intent(context, StrictLockReceiver::class.java).setAction(StrictLockReceiver.ACTION_START),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    private fun armAlarm(context: Context, at: Long) {
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = pendingIntent(context)
        val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || manager.canScheduleExactAlarms()
        if (exact) {
            manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
        } else {
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent)
        }
    }

    private fun cancelAlarm(context: Context) {
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        manager.cancel(pendingIntent(context))
    }

    /** Sign-out: nothing stays. */
    fun clear(context: Context) {
        val prefs = prefs(context)
        // Only touch system services when a plan was ever set.
        if (prefs.contains(KEY_CONFIG)) {
            runCatching { cancelAlarm(context) }
            runCatching { StrictLockService.stop(context) }
        }
        prefs.edit().clear().apply()
    }
}

class StrictLockReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_START,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED -> StrictLockScheduler.reschedule(context)
        }
    }

    companion object {
        const val ACTION_START = "com.amaltracker.app.strict.ACTION_START"
    }
}
