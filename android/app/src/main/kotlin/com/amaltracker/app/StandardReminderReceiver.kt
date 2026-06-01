package com.amaltracker.app

import android.Manifest
import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

class StandardReminderReceiver : BroadcastReceiver() {
    companion object {
        private const val TAG = "StandardReminderReceiver"
        private const val CHANNEL_SILENT = "iam_soft_reminders_v7"
        private const val CHANNEL_GENTLE = "iam_gentle_default_v6"
        private const val CHANNEL_PRAYER = "iam_prayer_alerts_default_v6"
        private const val CHANNEL_AZKAR = "iam_azkar_default_v6"
        private const val CHANNEL_JAMAAH = "iam_jamaah_default_v6"
        private val STANDARD_CHANNELS = setOf(
            CHANNEL_SILENT,
            CHANNEL_GENTLE,
            CHANNEL_PRAYER,
            CHANNEL_AZKAR,
            CHANNEL_JAMAAH
        )
    }

    override fun onReceive(context: Context, intent: Intent) {
        Log.d(TAG, "Standard reminder receiver triggered")
        val ruleId = intent.getStringExtra("ruleId") ?: ""
        val payload = intent.getStringExtra("payload") ?: ""
        if (ruleId.isNotEmpty() && payload.isNotEmpty()) {
            NativeReminderEventStore.append(context, ruleId, "FIRED", payload)
        }

        val powerManager = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
        val keyguardManager = context.getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        val isInteractive = powerManager?.isInteractive ?: true
        val isLocked = keyguardManager?.isKeyguardLocked ?: false
        Log.d(TAG, "isInteractive=$isInteractive, isLocked=$isLocked")

        if (!isInteractive || isLocked) {
            wakeScreen(context, powerManager)
            postStandardReminderNotification(context, intent)
        }
    }

    @Suppress("DEPRECATION")
    private fun wakeScreen(context: Context, powerManager: PowerManager?) {
        val wakeLock = powerManager?.newWakeLock(
            PowerManager.SCREEN_BRIGHT_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP,
            "IAM:StandardReminderWakeLock"
        )
        wakeLock?.acquire(3000L)

        val wakeIntent = Intent(context, LockScreenReminderWakeActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_EXCLUDE_FROM_RECENTS
            )
        }
        try {
            context.startActivity(wakeIntent)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to start lock-screen wake activity", e)
        }
    }

    private fun postStandardReminderNotification(context: Context, intent: Intent) {
        val notificationId = intent.getIntExtra("notificationId", 0)
        val channelId = intent.getStringExtra("channelId") ?: ""
        if (notificationId <= 0 || channelId !in STANDARD_CHANNELS) {
            Log.w(TAG, "Skipping native fallback notification with invalid id or channel")
            return
        }
        if (
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            Log.w(TAG, "Skipping native fallback notification because POST_NOTIFICATIONS is denied")
            return
        }

        ensureStandardReminderChannel(context, channelId)
        val title = intent.getStringExtra("title")
            ?.takeIf { it.isNotBlank() }
            ?: context.getString(R.string.alarm_fallback_title)
        val body = intent.getStringExtra("body") ?: ""
        val scheduledTriggerMillis = intent.getLongExtra(
            "scheduledTriggerMillis",
            intent.getLongExtra("triggerAtMillis", System.currentTimeMillis())
        )
        val contentIntent = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            putExtras(intent.extras ?: return@apply)
        }
        val pendingIntent = PendingIntent.getActivity(
            context,
            notificationId,
            contentIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val builder = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title)
            .setContentText(body)
            .setContentIntent(pendingIntent)
            .setAutoCancel(true)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setWhen(scheduledTriggerMillis)
            .setShowWhen(true)
        if (body.isNotEmpty()) {
            builder.setStyle(NotificationCompat.BigTextStyle().bigText(body))
        }
        NotificationManagerCompat.from(context).notify(notificationId, builder.build())
    }

    private fun ensureStandardReminderChannel(context: Context, channelId: String) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val notificationManager = context.getSystemService(NotificationManager::class.java)
        if (notificationManager.getNotificationChannel(channelId) != null) return

        val isSilent = channelId == CHANNEL_SILENT
        val channel = NotificationChannel(
            channelId,
            context.getString(channelNameResource(channelId)),
            if (isSilent) NotificationManager.IMPORTANCE_DEFAULT else NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = context.getString(channelDescriptionResource(channelId))
            enableVibration(true)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            if (isSilent) {
                setSound(null, null)
            } else {
                setSound(
                    Settings.System.DEFAULT_NOTIFICATION_URI,
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                        .build()
                )
            }
        }
        notificationManager.createNotificationChannel(channel)
    }

    private fun channelNameResource(channelId: String): Int {
        return when (channelId) {
            CHANNEL_SILENT -> R.string.silent_reminder_channel_name
            CHANNEL_PRAYER -> R.string.prayer_reminder_channel_name
            CHANNEL_AZKAR -> R.string.azkar_reminder_channel_name
            CHANNEL_JAMAAH -> R.string.jamaah_reminder_channel_name
            else -> R.string.gentle_reminder_channel_name
        }
    }

    private fun channelDescriptionResource(channelId: String): Int {
        return when (channelId) {
            CHANNEL_SILENT -> R.string.silent_reminder_channel_description
            CHANNEL_PRAYER -> R.string.prayer_reminder_channel_description
            CHANNEL_AZKAR -> R.string.azkar_reminder_channel_description
            CHANNEL_JAMAAH -> R.string.jamaah_reminder_channel_description
            else -> R.string.gentle_reminder_channel_description
        }
    }
}
