package com.amaltracker.app

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import com.amaltracker.app.widgets.PrayerWidgetDataStore
import com.amaltracker.app.widgets.prayer.PrayerEngineConfig
import com.amaltracker.app.widgets.prayer.PrayerTimeEngine
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.ZonedDateTime

/**
 * Durood/Istighfar interval reminders. One alarm is armed at a time, for the
 * next reminder of either kind; when it fires the receiver posts the
 * notification and arms the next one, so it keeps going without the app.
 */
object DhikrIntervalScheduler {
    private const val TAG = "DhikrInterval"
    private const val PREFS = "iam_dhikr_interval"
    private const val CONFIG_KEY = "config_json"
    private const val PAUSED_PREFIX = "paused_"
    private const val PAUSED_AT_PREFIX = "paused_at_"
    private const val NEXT_FIRE_KEY = "next_fire_millis"
    private const val NEXT_KINDS_KEY = "next_fire_kinds"
    private const val SHOWN_KINDS_KEY = "shown_kinds"
    private const val SHOWN_WINDOW_KEY = "shown_window_date"
    private const val PREVIEW_KINDS_KEY = "preview_kinds"
    private const val ALARM_REQUEST_CODE = 0x0D1C4
    private const val PREVIEW_REQUEST_CODE = 0x0D1C5
    private const val HOME_WIDGET_PREFS = "HomeWidgetPreferences"
    const val NOTIFICATION_ID = 7301

    /** A preview has its own notification, so it never replaces a real one. */
    const val PREVIEW_NOTIFICATION_ID = 7302

    /** A fire delivered this late (phone off, Doze) is skipped. */
    const val MAX_LATE_MILLIS = 30L * 60L * 1000L

    /**
     * Stores the app's settings and re-arms. [resumeKinds] are the kinds the
     * user just changed in Settings: their "Not today" is dropped, since
     * changing a reminder means wanting it today. Pushes on start, resume,
     * sync or a language change pass none and keep the pause.
     */
    fun updateConfig(
        context: Context,
        raw: String?,
        resumeKinds: List<DhikrIntervalKind> = emptyList()
    ): Boolean {
        val editor = prefs(context).edit().putString(CONFIG_KEY, raw)
        for (kind in resumeKinds) editor.remove("$PAUSED_PREFIX${kind.id}")
        val ok = editor.commit()
        reschedule(context)
        if (DhikrIntervalConfig.parse(raw)?.anyEnabled != true) cancelNotification(context)
        return ok
    }

    fun config(context: Context): DhikrIntervalConfig? =
        DhikrIntervalConfig.parse(prefs(context).getString(CONFIG_KEY, null))

    fun pausedDate(context: Context, kind: DhikrIntervalKind): LocalDate? =
        prefs(context).getString("$PAUSED_PREFIX${kind.id}", null)?.let {
            runCatching { LocalDate.parse(it) }.getOrNull()
        }

    fun pauseFor(context: Context, kinds: List<DhikrIntervalKind>, windowDate: LocalDate) {
        val editor = prefs(context).edit()
        val now = System.currentTimeMillis()
        for (kind in kinds) {
            editor.putString("$PAUSED_PREFIX${kind.id}", windowDate.toString())
            // When "Not today" was pressed: the app's day target then counts
            // only the reminders that rang before it.
            editor.putLong("$PAUSED_AT_PREFIX${kind.id}", now)
        }
        editor.commit()
    }

    /** When "Not today" silenced [kind], for the kinds paused right now. */
    fun pausedAtMillis(context: Context): Map<String, Long> {
        val prefs = prefs(context)
        return pausedKindsNow(context).mapNotNull { kind ->
            val at = prefs.getLong("$PAUSED_AT_PREFIX${kind.id}", 0L)
            if (at > 0L) kind.id to at else null
        }.toMap()
    }

    /** Drops "Not today" for [kinds] ("Turn on again today") and re-arms. */
    fun resume(context: Context, kinds: List<DhikrIntervalKind> = DhikrIntervalKind.entries) {
        val editor = prefs(context).edit()
        for (kind in kinds) editor.remove("$PAUSED_PREFIX${kind.id}")
        editor.commit()
        reschedule(context)
    }

    /** Turned-on kinds that a "Not today" still silences right now. */
    fun pausedKindsNow(context: Context): List<DhikrIntervalKind> {
        val config = config(context) ?: return emptyList()
        val zone = ZoneId.systemDefault()
        val now = ZonedDateTime.now(zone)
        val engine = engineConfig(context)
        return config.kinds
            .map { it.toPlannerRule(pausedDate(context, it.kind)) }
            .filter { rule ->
                runCatching {
                    DhikrIntervalPlanner.isPausedNow(rule, now) { date -> anchorsFor(engine, date, zone) }
                }.getOrDefault(false)
            }
            .map { it.kind }
    }

    private fun engineConfig(context: Context): PrayerEngineConfig? =
        PrayerEngineConfig.parse(
            context.getSharedPreferences(HOME_WIDGET_PREFS, Context.MODE_PRIVATE)
                .getString(PrayerWidgetDataStore.ENGINE_CONFIG_KEY, null)
        )

    /**
     * Arms the next reminder. [notBeforeMillis] keeps a fire that arrives a
     * moment early from finding itself again.
     */
    fun reschedule(context: Context, notBeforeMillis: Long = 0L) {
        cancelAlarm(context)
        val prefs = prefs(context)
        if (NativeAlarmScheduler.isAccountLogoutPending(context)) {
            prefs.edit().remove(NEXT_FIRE_KEY).remove(NEXT_KINDS_KEY).apply()
            return
        }
        val config = config(context)
        if (config == null || !config.anyEnabled) {
            prefs.edit().remove(NEXT_FIRE_KEY).remove(NEXT_KINDS_KEY).apply()
            return
        }
        val zone = ZoneId.systemDefault()
        val nowMillis = maxOf(System.currentTimeMillis(), notBeforeMillis)
        val now = ZonedDateTime.ofInstant(Instant.ofEpochMilli(nowMillis), zone)
        val engine = engineConfig(context)
        val rules = config.kinds.map { it.toPlannerRule(pausedDate(context, it.kind)) }
        val fire = try {
            DhikrIntervalPlanner.nextFire(rules, now) { date -> anchorsFor(engine, date, zone) }
        } catch (e: Exception) {
            Log.e(TAG, "Planning failed: ${e.message}")
            null
        }
        if (fire == null) {
            prefs.edit().remove(NEXT_FIRE_KEY).remove(NEXT_KINDS_KEY).apply()
            return
        }
        val triggerAt = fire.at.toInstant().toEpochMilli()
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val pendingIntent = firePendingIntent(context, fire, PendingIntent.FLAG_UPDATE_CURRENT)
        try {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarmManager.canScheduleExactAlarms()) {
                // An alarm clock, like the other reminders: phones that
                // stretch "exact" alarms to save battery (seen on OnePlus /
                // ColorOS: a window of up to 75% of the wait, 20 min for a
                // 30 min interval) still deliver an alarm clock on time.
                val asAlarmClock = try {
                    alarmManager.setAlarmClock(
                        AlarmManager.AlarmClockInfo(triggerAt, showAppPendingIntent(context)),
                        pendingIntent
                    )
                    true
                } catch (e: Exception) {
                    Log.w(TAG, "setAlarmClock failed, using an exact alarm: ${e.message}")
                    false
                }
                if (!asAlarmClock) {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pendingIntent)
                }
            } else {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pendingIntent)
            }
            prefs.edit()
                .putLong(NEXT_FIRE_KEY, triggerAt)
                .putString(NEXT_KINDS_KEY, fire.kinds.joinToString(",") { it.id })
                .apply()
        } catch (e: Exception) {
            Log.e(TAG, "Unable to arm dhikr reminder: ${e.message}")
        }
    }

    /**
     * Rings both kinds together once, [delayMillis] from now (preview for
     * screenshots: lock the phone to see the full screen). Does not touch
     * the real schedule.
     */
    fun schedulePreview(context: Context, delayMillis: Long): Boolean {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return false
        val triggerAt = System.currentTimeMillis() + delayMillis.coerceIn(5_000L, 10L * 60L * 1000L)
        val intent = Intent(context, DhikrIntervalReceiver::class.java).apply {
            action = DhikrIntervalReceiver.ACTION_FIRE
            putExtra(DhikrIntervalReceiver.EXTRA_KINDS, DhikrIntervalKind.entries.joinToString(",") { it.id })
            putExtra(DhikrIntervalReceiver.EXTRA_WINDOW_DATE, LocalDate.now().toString())
            putExtra(DhikrIntervalReceiver.EXTRA_TRIGGER_AT, triggerAt)
            putExtra(DhikrIntervalReceiver.EXTRA_PREVIEW, true)
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            PREVIEW_REQUEST_CODE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        return try {
            alarmManager.setAlarmClock(AlarmManager.AlarmClockInfo(triggerAt, null), pendingIntent)
            true
        } catch (_: Exception) {
            try {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pendingIntent)
                true
            } catch (e: Exception) {
                Log.e(TAG, "Unable to schedule dhikr preview: ${e.message}")
                false
            }
        }
    }

    fun nextFireMillis(context: Context): Long? =
        prefs(context).let { if (it.contains(NEXT_FIRE_KEY)) it.getLong(NEXT_FIRE_KEY, 0L) else null }

    /** Sign-out: forget the user's settings and stop everything. */
    fun clearForSignOut(context: Context): Boolean {
        val prefs = prefs(context)
        // Only touch system services when something was set up.
        if (prefs.contains(NEXT_FIRE_KEY) || prefs.contains(CONFIG_KEY)) {
            runCatching { cancelAlarm(context) }
        }
        if (prefs.contains(SHOWN_KINDS_KEY)) {
            runCatching { NotificationManagerCompat.from(context).cancel(NOTIFICATION_ID) }
        }
        if (prefs.contains(PREVIEW_KINDS_KEY)) {
            runCatching { NotificationManagerCompat.from(context).cancel(PREVIEW_NOTIFICATION_ID) }
        }
        return prefs.edit().clear().commit()
    }

    private fun anchorsFor(
        engine: PrayerEngineConfig?,
        date: LocalDate,
        zone: ZoneId
    ): DhikrDayAnchors? {
        engine ?: return null
        return try {
            val times = PrayerTimeEngine.calculate(engine.calculation, date, engine.zoneId ?: zone)
            DhikrDayAnchors(
                fajr = times.fajr.withZoneSameInstant(zone),
                prayerStarts = listOf(times.dhuhr, times.asr, times.maghrib, times.isha)
                    .map { it.withZoneSameInstant(zone) }
            )
        } catch (_: Exception) {
            null
        }
    }

    /** What the system's "next alarm" opens: the app. */
    private fun showAppPendingIntent(context: Context): PendingIntent? {
        val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
            ?.apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP) }
            ?: return null
        return PendingIntent.getActivity(
            context,
            ALARM_REQUEST_CODE xor 0x5A0C,
            launch,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun firePendingIntent(context: Context, fire: DhikrIntervalFire?, flag: Int): PendingIntent {
        val intent = Intent(context, DhikrIntervalReceiver::class.java).apply {
            action = DhikrIntervalReceiver.ACTION_FIRE
            if (fire != null) {
                putExtra(DhikrIntervalReceiver.EXTRA_KINDS, fire.kinds.joinToString(",") { it.id })
                putExtra(DhikrIntervalReceiver.EXTRA_WINDOW_DATE, fire.windowDate.toString())
                putExtra(DhikrIntervalReceiver.EXTRA_TRIGGER_AT, fire.at.toInstant().toEpochMilli())
            }
        }
        return PendingIntent.getBroadcast(
            context,
            ALARM_REQUEST_CODE,
            intent,
            flag or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun cancelAlarm(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            ALARM_REQUEST_CODE,
            Intent(context, DhikrIntervalReceiver::class.java).apply {
                action = DhikrIntervalReceiver.ACTION_FIRE
            },
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        ) ?: return
        alarmManager.cancel(pendingIntent)
        pendingIntent.cancel()
    }

    // ---- Notification -------------------------------------------------

    fun shownKinds(context: Context): List<DhikrIntervalKind> =
        prefs(context).getString(SHOWN_KINDS_KEY, "").orEmpty()
            .split(",").mapNotNull { DhikrIntervalKind.fromId(it) }

    /** The kinds of the preview on screen (see [postNotification] preview). */
    fun previewKinds(context: Context): List<DhikrIntervalKind> =
        prefs(context).getString(PREVIEW_KINDS_KEY, "").orEmpty()
            .split(",").mapNotNull { DhikrIntervalKind.fromId(it) }

    /** Closes a preview: its buttons only do this. */
    fun cancelPreview(context: Context) {
        NotificationManagerCompat.from(context).cancel(PREVIEW_NOTIFICATION_ID)
        prefs(context).edit().remove(PREVIEW_KINDS_KEY).apply()
        DhikrIntervalActivity.refreshIfShowing()
    }

    fun shownWindowDate(context: Context): LocalDate? =
        prefs(context).getString(SHOWN_WINDOW_KEY, null)?.let {
            runCatching { LocalDate.parse(it) }.getOrNull()
        }

    /**
     * Posts (or updates, without sound) the reminder for [kinds]. [alert]
     * false is used after one kind of a combined reminder was marked done.
     *
     * [preview] (Settings' "Try it" and "Show both together") looks the same
     * but has its own notification and state: its "Recited" and "Not today"
     * only close it, so a preview never pauses the real reminders or adds to
     * the tracker.
     */
    fun postNotification(
        context: Context,
        config: DhikrIntervalConfig,
        kinds: List<DhikrIntervalKind>,
        windowDate: LocalDate,
        alert: Boolean = true,
        preview: Boolean = false
    ) {
        if (kinds.isEmpty()) {
            if (preview) cancelPreview(context) else cancelNotification(context)
            return
        }
        if (
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                PackageManager.PERMISSION_GRANTED
        ) {
            Log.w(TAG, "POST_NOTIFICATIONS denied; dhikr reminder not posted")
            return
        }
        if (preview) {
            prefs(context).edit()
                .putString(PREVIEW_KINDS_KEY, kinds.joinToString(",") { it.id })
                .apply()
        } else {
            prefs(context).edit()
                .putString(SHOWN_KINDS_KEY, kinds.joinToString(",") { it.id })
                .putString(SHOWN_WINDOW_KEY, windowDate.toString())
                .apply()
        }
        val notificationId = if (preview) PREVIEW_NOTIFICATION_ID else NOTIFICATION_ID

        val labels = config.labels
        val audioKind = kinds.firstOrNull { config.rule(it)?.audio == true }
        ensureChannels(context, labels)
        val channelId = if (alert && audioKind != null) audioChannelId(audioKind) else CHANNEL_SILENT

        val openApp = context.packageManager.getLaunchIntentForPackage(context.packageName)
            ?.apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP) }
        val contentIntent = openApp?.let {
            PendingIntent.getActivity(
                context,
                ALARM_REQUEST_CODE xor 0x0A11,
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        val wantsFullScreen = kinds.any { config.rule(it)?.fullScreen == true }

        // High importance: a banner at the top while the phone is in use.
        val builder = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.drawable.ic_stat_notification)
            .setContentTitle(labels.title(kinds))
            .setContentText(labels.body(kinds))
            .setStyle(NotificationCompat.BigTextStyle().bigText(labels.body(kinds)))
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            // With full screen chosen, a tap opens that screen and the
            // notification stays until a button handles it.
            .setAutoCancel(!wantsFullScreen)
            .setOnlyAlertOnce(!alert)
        if (wantsFullScreen) {
            builder.setContentIntent(screenPendingIntent(context, preview))
        } else if (contentIntent != null) {
            builder.setContentIntent(contentIntent)
        }

        // Full screen (user's choice) covers the lock screen; Android shows a
        // banner instead while the phone is unlocked. Never over a ringing
        // Strong Alarm.
        val fullScreenNow = alert && wantsFullScreen && !AlarmForegroundService.isRinging
        if (fullScreenNow) {
            builder.setFullScreenIntent(screenPendingIntent(context, preview), true)
        }

        val doneKinds = kinds.filter { config.rule(it)?.trackerItemId != null }
        for (kind in doneKinds) {
            builder.addAction(
                android.R.drawable.checkbox_on_background,
                labels.notificationDone(kind, together = doneKinds.size > 1),
                actionPendingIntent(context, DhikrIntervalReceiver.ACTION_DONE, kind, windowDate, preview)
            )
        }
        builder.addAction(
            android.R.drawable.ic_menu_close_clear_cancel,
            labels.notToday,
            actionPendingIntent(context, DhikrIntervalReceiver.ACTION_NOT_TODAY, null, windowDate, preview)
        )

        if (alert && audioKind != null && Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            builder.setSound(soundUri(context, audioKind))
        }

        try {
            val manager = NotificationManagerCompat.from(context)
            // A new reminder replaces one still left in the panel. Posting over
            // it would only update it, and Android shows no full screen (and
            // often no banner) for an update, so a reminder left unhandled
            // kept every later one off the lock screen. A silent refresh after
            // one kind was marked done stays an update.
            if (alert) manager.cancel(notificationId)
            // With the screen off, an older reminder screen may still be
            // open behind it; close it so this one opens afresh and wakes
            // the phone. While the phone is in use it is redrawn instead.
            if (fullScreenNow && !isInteractive(context)) {
                DhikrIntervalActivity.closeForNewReminder()
            }
            manager.notify(notificationId, builder.build())
        } catch (e: SecurityException) {
            Log.e(TAG, "Unable to post dhikr reminder: ${e.message}")
        }
    }

    private fun isInteractive(context: Context): Boolean =
        (context.getSystemService(Context.POWER_SERVICE) as? PowerManager)?.isInteractive ?: true

    fun cancelNotification(context: Context) {
        NotificationManagerCompat.from(context).cancel(NOTIFICATION_ID)
        prefs(context).edit().remove(SHOWN_KINDS_KEY).remove(SHOWN_WINDOW_KEY).apply()
        DhikrIntervalActivity.refreshIfShowing()
    }

    fun screenIntent(context: Context, preview: Boolean = false): Intent =
        Intent(context, DhikrIntervalActivity::class.java).apply {
            putExtra(DhikrIntervalReceiver.EXTRA_PREVIEW, preview)
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_EXCLUDE_FROM_RECENTS
            )
        }

    private fun screenPendingIntent(context: Context, preview: Boolean): PendingIntent =
        PendingIntent.getActivity(
            context,
            ALARM_REQUEST_CODE xor (if (preview) 0xF512 else 0xF511),
            screenIntent(context, preview),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

    private fun actionPendingIntent(
        context: Context,
        action: String,
        kind: DhikrIntervalKind?,
        windowDate: LocalDate,
        preview: Boolean
    ): PendingIntent {
        val scope = if (preview) "preview" else "real"
        val intent = Intent(context, DhikrIntervalReceiver::class.java).apply {
            this.action = action
            data = Uri.parse("iam://dhikr-interval/$scope/$action/${kind?.id ?: "all"}")
            if (kind != null) putExtra(DhikrIntervalReceiver.EXTRA_KIND, kind.id)
            putExtra(DhikrIntervalReceiver.EXTRA_WINDOW_DATE, windowDate.toString())
            putExtra(DhikrIntervalReceiver.EXTRA_PREVIEW, preview)
        }
        val code = ALARM_REQUEST_CODE xor
            (action.hashCode() * 31 + (kind?.ordinal ?: 9) + (if (preview) 17 else 0))
        return PendingIntent.getBroadcast(
            context,
            code,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    // Channel ids carry a version: Android keeps a channel's sound forever,
    // so a new sound file needs a new id.
    // v2: high importance (banner while the phone is in use).
    const val CHANNEL_SILENT = "iam_dhikr_silent_v2"
    private const val CHANNEL_DUROOD = "iam_dhikr_durood_v2"
    private const val CHANNEL_ISTIGHFAR = "iam_dhikr_istighfar_v2"
    private val OLD_CHANNELS = listOf(
        "iam_dhikr_silent_v1",
        "iam_dhikr_durood_v1",
        "iam_dhikr_istighfar_v1"
    )

    private fun audioChannelId(kind: DhikrIntervalKind) =
        if (kind == DhikrIntervalKind.ISTIGHFAR) CHANNEL_ISTIGHFAR else CHANNEL_DUROOD

    /**
     * The reminder sound of each kind, referenced through R.raw so release
     * resource shrinking keeps it. The gentle beep stands in until the
     * durood/istighfar audio files are added (then bump the channel ids).
     */
    private fun soundRes(kind: DhikrIntervalKind): Int = when (kind) {
        DhikrIntervalKind.DUROOD -> R.raw.gentle_beep_once
        DhikrIntervalKind.ISTIGHFAR -> R.raw.gentle_beep_once
    }

    private fun soundUri(context: Context, kind: DhikrIntervalKind): Uri =
        Uri.parse("${ContentResolver.SCHEME_ANDROID_RESOURCE}://${context.packageName}/${soundRes(kind)}")

    private fun ensureChannels(context: Context, labels: DhikrIntervalLabels) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        for (old in OLD_CHANNELS) {
            if (manager.getNotificationChannel(old) != null) manager.deleteNotificationChannel(old)
        }
        // Re-creating an existing channel only updates its name/description.
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_SILENT, labels.channelSilent, NotificationManager.IMPORTANCE_HIGH).apply {
                description = labels.channelDescription
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                enableVibration(false)
                setSound(null, null)
            }
        )
        for (kind in DhikrIntervalKind.entries) {
            val name = if (kind == DhikrIntervalKind.ISTIGHFAR) labels.channelIstighfar else labels.channelDurood
            manager.createNotificationChannel(
                NotificationChannel(audioChannelId(kind), name, NotificationManager.IMPORTANCE_HIGH).apply {
                    description = labels.channelDescription
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                    enableVibration(true)
                    vibrationPattern = longArrayOf(0L, 150L)
                    setSound(
                        soundUri(context, kind),
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                }
            )
        }
    }

    private fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
}
