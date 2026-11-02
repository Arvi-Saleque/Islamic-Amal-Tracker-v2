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
import androidx.core.app.NotificationCompat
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
        startInForeground(lock)
        if (lock == null) {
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
        if (running == null) {
            stopSelf()
            StrictLockScheduler.reschedule(this)
            return false
        }
        if (running.window.id != notifiedWindowId) startInForeground(running)
        if (!ScreenTimeChannel.hasUsageAccess(this) || !StrictLockScheduler.canDrawOverlays(this)) {
            return true
        }
        val front = foregroundPackage(now) ?: return true
        if (front == packageName) return true
        val unlocked = StrictLockScheduler.unlockedUntil(this)
        if (StrictLockPolicy.blockingLock(configs, front, now, ended, unlocked) == null) return true
        // The lock screen is in front already, or was just shown for this app.
        if (StrictLockActivity.isShowing()) return true
        if (front == lastShownPackage && now - lastShownAt < 1500) return true
        lastShownPackage = front
        lastShownAt = now
        startActivity(
            Intent(this, StrictLockActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                .putExtra(StrictLockActivity.EXTRA_PACKAGE, front)
        )
        return true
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
        notifiedWindowId = lock?.window?.id
        val config = lock?.config ?: StrictLockScheduler.config(this)
        val window = lock?.window
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // One channel for every kind; both plans send the same name.
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, config.labels.channelName, NotificationManager.IMPORTANCE_LOW)
            )
        }
        val labels = config.labels
        val body = if (window == null) "" else StrictLockPolicy.fill(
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
        private const val NOTIFICATION_ID = 7402
        private const val TICK_MS = 1000L

        fun stop(context: Context) {
            context.stopService(Intent(context, StrictLockService::class.java))
        }
    }
}
