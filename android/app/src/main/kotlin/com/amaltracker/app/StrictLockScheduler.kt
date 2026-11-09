package com.amaltracker.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import android.util.Log
import androidx.core.content.ContextCompat
import org.json.JSONObject
import java.time.LocalDate

/**
 * Strict mode (phase 5a salah lock, 5b focus lock): keeps one plan per kind
 * and the day's state on the phone and starts [StrictLockService] when a
 * window begins. The service stops itself when no window runs. Re-armed on
 * boot and on clock/zone changes.
 */
object StrictLockScheduler {
    private const val PREFS = "iam_strict_lock"
    private const val KEY_CONFIG = "config"
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    private const val KEY_LIMITS = "limits"
    private const val KEY_MENTOR_SEEDS = "mentor_seeds"
    private const val KEY_LIMIT_WARNED_DAY = "limit_warned_day"
    private const val KEY_LIMIT_WARNED = "limit_warned"
    private const val FOCUS_TIMER_STATE = "flutter.focus_timer_state"
    private const val KEY_ENDED = "ended"
    private const val KEY_UNLOCKED = "unlocked_until"
    private const val KEY_UNLOCK_DAY = "unlock_day"
    private const val KEY_UNLOCK_COUNT = "unlock_count"
    private const val REQUEST_START = 7401
    private const val TAG = "IamStrict"

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** The salah plan keeps the 5a key; other kinds get their own. */
    private fun configKey(kind: String) =
        if (kind == StrictLockConfig.KIND_SALAH) KEY_CONFIG else "${KEY_CONFIG}_$kind"

    fun config(context: Context, kind: String = StrictLockConfig.KIND_SALAH): StrictLockConfig =
        StrictLockConfig.parse(prefs(context).getString(configKey(kind), null))
            .let { if (it.kind == kind) it else it.copy(kind = kind) }

    /** Every kind's plan, salah first. */
    fun configs(context: Context): List<StrictLockConfig> =
        StrictLockConfig.KINDS.map { config(context, it) }

    /** Saves a plan from Dart and re-arms. */
    fun setConfig(context: Context, raw: String?, kind: String = StrictLockConfig.KIND_SALAH) {
        if (kind !in StrictLockConfig.KINDS) return
        prefs(context).edit().putString(configKey(kind), raw ?: "").apply()
        val parsed = StrictLockConfig.parse(raw)
        Log.i(TAG, "setConfig kind=$kind windows=${parsed.windows.size} blocked=${parsed.blocked.size}")
        // Ended ids of windows that are gone are dropped.
        val ids = configs(context).flatMap { it.windows }.map { it.id }.toSet()
        saveEnded(context, endedWindows(context).intersect(ids))
        reschedule(context)
    }

    /** Seeds of the student's accepted mentors (hard mode, phase 6c-2). */
    fun mentorSeeds(context: Context): Set<String> =
        prefs(context).getStringSet(KEY_MENTOR_SEEDS, emptySet())?.filter { it.isNotEmpty() }?.toSet()
            ?: emptySet()

    fun setMentorSeeds(context: Context, seeds: List<String>) {
        prefs(context).edit().putStringSet(KEY_MENTOR_SEEDS, seeds.filter { it.isNotEmpty() }.toSet()).apply()
    }

    /** The daily limits (phase 5c-2). */
    fun limits(context: Context): DailyLimitConfig =
        DailyLimitConfig.parse(prefs(context).getString(KEY_LIMITS, null))

    /** Saves the daily limits from Dart and re-arms. */
    fun setLimits(context: Context, raw: String?) {
        prefs(context).edit().putString(KEY_LIMITS, raw ?: "").apply()
        reschedule(context)
    }

    /** Limit warnings already shown today. */
    fun limitWarnedToday(context: Context): Set<String> {
        val p = prefs(context)
        if (p.getString(KEY_LIMIT_WARNED_DAY, null) != LocalDate.now().toString()) return emptySet()
        return p.getStringSet(KEY_LIMIT_WARNED, emptySet())?.toSet() ?: emptySet()
    }

    fun markLimitWarned(context: Context, key: String) {
        val today = LocalDate.now().toString()
        prefs(context).edit()
            .putString(KEY_LIMIT_WARNED_DAY, today)
            .putStringSet(KEY_LIMIT_WARNED, limitWarnedToday(context) + key)
            .apply()
    }

    /** Ended early, plus the windows of a focus timer paused or stopped since. */
    fun effectiveEnded(context: Context, configs: List<StrictLockConfig> = configs(context)): Set<String> {
        val timer = try {
            context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
                .getString(FOCUS_TIMER_STATE, null)
        } catch (error: Exception) {
            null
        }
        return endedWindows(context) + StrictLockPolicy.stoppedTimerWindows(configs, timer)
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

    private fun unlockDayKey(kind: String) =
        if (kind == StrictLockConfig.KIND_SALAH) KEY_UNLOCK_DAY else "${KEY_UNLOCK_DAY}_$kind"

    private fun unlockCountKey(kind: String) =
        if (kind == StrictLockConfig.KIND_SALAH) KEY_UNLOCK_COUNT else "${KEY_UNLOCK_COUNT}_$kind"

    /** "Open anyway" used today for [kind] (each kind has its own count). */
    fun unlocksUsedToday(context: Context, kind: String = StrictLockConfig.KIND_SALAH): Int {
        val today = LocalDate.now().toString()
        val p = prefs(context)
        return if (p.getString(unlockDayKey(kind), null) == today) p.getInt(unlockCountKey(kind), 0) else 0
    }

    /** "Open anyway": [pkg] is free for the minutes [config] gives. */
    fun unlock(context: Context, pkg: String, config: StrictLockConfig) {
        val until = System.currentTimeMillis() + config.unlockMinutes * 60_000L
        val map = unlockedUntil(context).toMutableMap()
        map[pkg] = until
        val json = JSONObject()
        map.forEach { (k, v) -> json.put(k, v) }
        val today = LocalDate.now().toString()
        prefs(context).edit()
            .putString(KEY_UNLOCKED, json.toString())
            .putString(unlockDayKey(config.kind), today)
            .putInt(unlockCountKey(config.kind), unlocksUsedToday(context, config.kind) + 1)
            .apply()
    }

    fun canDrawOverlays(context: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(context)

    /** Starts the service now if a window runs, else arms the next start. */
    fun reschedule(context: Context) {
        val configs = configs(context)
        val now = System.currentTimeMillis()
        val ended = effectiveEnded(context, configs)
        cancelAlarm(context)
        val active = StrictLockPolicy.activeLocks(configs, now, ended)
        Log.i(
            TAG,
            "reschedule active=${active.map { it.window.id }} limits=${limits(context).isActive} " +
                "next=${StrictLockPolicy.nextStart(configs, now, ended)} ended=${ended.size}",
        )
        // Daily limits need the service all day.
        if (active.isNotEmpty() || limits(context).isActive) {
            startService(context)
            return
        }
        StrictLockService.stop(context)
        StrictDnd.release(context)
        val next = StrictLockPolicy.nextStart(configs, now, ended) ?: return
        armAlarm(context, next)
    }

    private fun startService(context: Context) {
        try {
            ContextCompat.startForegroundService(
                context,
                Intent(context, StrictLockService::class.java),
            )
        } catch (error: Exception) {
            Log.w(TAG, "startService failed", error)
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
        if (StrictLockConfig.KINDS.any { prefs.contains(configKey(it)) } || prefs.contains(KEY_LIMITS)) {
            runCatching { cancelAlarm(context) }
            runCatching { StrictLockService.stop(context) }
        }
        runCatching { StrictDnd.release(context) }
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
