package com.amaltracker.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.text.format.DateFormat
import android.util.Log
import androidx.core.app.NotificationCompat
import java.time.LocalDate
import java.time.ZoneId
import java.util.Date

/**
 * Strict mode (salah lock 5a, focus lock 5b): runs only while a lock window
 * runs. Once a second it reads which app is in front (usage access) and
 * covers a blocked one with [StrictLockActivity] (needs "display over other
 * apps"). Stops itself when no window runs (ended, prayer marked, focus
 * timer paused or stopped).
 */
class StrictLockService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private var lastShownPackage: String? = null
    private var lastShownAt = 0L
    /** The window the notification describes. */
    private var notifiedWindowId: String? = null

    /** Today's usage per package (daily limits), re-read every [USAGE_EVERY_MS]. */
    private var usage: Map<String, Long> = emptyMap()
    private var usageAt = 0L
    private var usageDay = ""

    private var lastLoggedFront: String? = null
    private var loggedNoPermission = false

    private val tick = object : Runnable {
        override fun run() {
            if (!check()) return
            handler.postDelayed(this, TICK_MS)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val configs = StrictLockScheduler.configs(this)
        val lock = StrictLockPolicy.activeLocks(
            configs,
            System.currentTimeMillis(),
            StrictLockScheduler.effectiveEnded(this, configs),
        ).firstOrNull()
        Log.i(TAG, "service start lock=${lock?.window?.id}")
        startInForeground(lock)
        if (lock == null && !StrictLockScheduler.limits(this).isActive) {
            stopSelf()
            StrictLockScheduler.reschedule(this)
            return START_NOT_STICKY
        }
        handler.removeCallbacks(tick)
        handler.post(tick)
        return START_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(tick)
        StrictLockOverlay.hide(this)
        // Give the earlier sound mode back when no lock runs any more.
        val configs = StrictLockScheduler.configs(this)
        val locks = StrictLockPolicy.activeLocks(
            configs,
            System.currentTimeMillis(),
            StrictLockScheduler.effectiveEnded(this, configs),
        )
        if (!StrictLockPolicy.wantsDnd(locks)) StrictDnd.release(this)
        super.onDestroy()
    }

    /** One check; false when the service should stop. */
    private fun check(): Boolean {
        val now = System.currentTimeMillis()
        val configs = StrictLockScheduler.configs(this)
        val ended = StrictLockScheduler.effectiveEnded(this, configs)
        val locks = StrictLockPolicy.activeLocks(configs, now, ended)
        val running = locks.firstOrNull()
        StrictDnd.update(this, StrictLockPolicy.wantsDnd(locks))
        val limits = StrictLockScheduler.limits(this)
        if (running == null && !limits.isActive) {
            stopSelf()
            StrictLockScheduler.reschedule(this)
            return false
        }
        if ((running?.window?.id ?: LIMITS_ID) != notifiedWindowId) startInForeground(running)
        if (!ScreenTimeChannel.hasUsageAccess(this) || !StrictLockScheduler.canDrawOverlays(this)) {
            if (!loggedNoPermission) Log.w(TAG, "no usage access or overlay permission")
            loggedNoPermission = true
            return true
        }
        val front = foregroundPackage(now) ?: return true
        if (front != lastLoggedFront) {
            lastLoggedFront = front
            Log.i(TAG, "front=$front lock=${running?.window?.id} blocked=${running?.config?.blocked?.contains(front)}")
        }
        if (front == packageName) {
            StrictLockOverlay.hide(this)
            return true
        }
        val unlocked = StrictLockScheduler.unlockedUntil(this)
        var limitHit: DailyLimitPolicy.Hit? = null
        if (StrictLockPolicy.blockingLock(configs, front, now, ended, unlocked) == null) {
            if (!DailyLimitPolicy.relevant(limits, front) || (unlocked[front] ?: 0L) > now) {
                StrictLockOverlay.hide(this)
                return true
            }
            val today = DailyLimitPolicy.withLive(usageToday(now), front, usageAt, now)
            limitHit = DailyLimitPolicy.hit(limits, today, front)
            if (limitHit == null) {
                DailyLimitPolicy.warning(limits, today, front, StrictLockScheduler.limitWarnedToday(this))
                    ?.let { warn(limits, front, it) }
                StrictLockOverlay.hide(this)
                return true
            }
        }
        // The lock screen is in front already, or was just shown for this app.
        if (StrictLockOverlay.isShowing() && StrictLockOverlay.shownPackage == front) return true
        if (StrictLockActivity.isShowing()) return true
        if (front == lastShownPackage && now - lastShownAt < 1500) return true
        lastShownPackage = front
        lastShownAt = now
        // An overlay window: some phones (ColorOS) block activity starts from
        // the background even with "display over other apps".
        if (StrictLockOverlay.show(this, front, limitHit != null, limitHit?.total == true)) return true
        startActivity(
            Intent(this, StrictLockActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                .putExtra(StrictLockActivity.EXTRA_PACKAGE, front)
                .putExtra(StrictLockActivity.EXTRA_LIMIT, limitHit != null)
                .putExtra(StrictLockActivity.EXTRA_LIMIT_TOTAL, limitHit?.total == true)
        )
        return true
    }

    /** Foreground ms per package since midnight; re-read at most every [USAGE_EVERY_MS]. */
    private fun usageToday(now: Long): Map<String, Long> {
        val day = LocalDate.now().toString()
        if (day == usageDay && now - usageAt < USAGE_EVERY_MS) return usage
        val midnight = LocalDate.now().atStartOfDay(ZoneId.systemDefault()).toInstant().toEpochMilli()
        usage = try {
            ScreenTimeUsage.foregroundMs(ScreenTimeChannel.readEvents(this, midnight, now), midnight, now + 1, now)
        } catch (error: Exception) {
            usage
        }
        usageAt = now
        usageDay = day
        return usage
    }

    /** "A few minutes left" (once a day per limit). */
    private fun warn(limits: DailyLimitConfig, pkg: String, warning: DailyLimitPolicy.Warning) {
        StrictLockScheduler.markLimitWarned(this, warning.key)
        val title = if (warning.total) limits.totalName else appLabel(this, pkg)
        val minutes = ((warning.leftMs + 59_999L) / 60_000L).toString()
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(WARN_CHANNEL_ID, limits.lock.labels.notificationTitle, NotificationManager.IMPORTANCE_DEFAULT)
            )
        }
        val notification = NotificationCompat.Builder(this, WARN_CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_notification)
            .setContentTitle(StrictLockPolicy.fill(limits.warnTitle, mapOf("title" to title, "minutes" to minutes)))
            .setContentText(limits.warnBody)
            .setAutoCancel(true)
            .build()
        runCatching { manager.notify(WARN_NOTIFICATION_ID, notification) }
    }

    /** The app that last came to the front in the last minute. */
    private fun foregroundPackage(now: Long): String? {
        val manager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val events = manager.queryEvents(now - 60_000L, now)
        val event = UsageEvents.Event()
        var last: String? = null
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            if (event.eventType == UsageEvents.Event.ACTIVITY_RESUMED) last = event.packageName
        }
        return last
    }

    private fun startInForeground(lock: StrictLock?) {
        notifiedWindowId = lock?.window?.id ?: LIMITS_ID
        // No window runs: only the daily limits keep the service on.
        val config = lock?.config ?: StrictLockScheduler.limits(this).lock
        val window = lock?.window
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // One channel for every kind; both plans send the same name.
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, config.labels.channelName, NotificationManager.IMPORTANCE_LOW)
            )
        }
        val labels = config.labels
        val body = if (window == null) labels.notificationBody else StrictLockPolicy.fill(
            labels.notificationBody,
            mapOf(
                "prayer" to labels.prayerName(window.prayer),
                "title" to window.title,
                "time" to DateFormat.getTimeFormat(this).format(Date(window.endMs)),
            ),
        )
        val open = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_notification)
            .setContentTitle(labels.notificationTitle)
            .setContentText(body)
            .setOngoing(true)
            .setSilent(true)
            .setContentIntent(open)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    companion object {
        private const val CHANNEL_ID = "iam_strict_lock_v1"
        private const val TAG = "IamStrict"
        private const val NOTIFICATION_ID = 7402
        private const val TICK_MS = 1000L
        private const val LIMITS_ID = "limits"
        private const val USAGE_EVERY_MS = 15_000L
        private const val WARN_CHANNEL_ID = "iam_strict_limit_warn_v1"
        private const val WARN_NOTIFICATION_ID = 7403

        /** The app's name for messages, or its package. */
        fun appLabel(context: Context, pkg: String): String = try {
            val pm = context.packageManager
            pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
        } catch (error: Exception) {
            pkg
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, StrictLockService::class.java))
        }
    }
}
