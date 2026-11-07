package com.amaltracker.app

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import java.time.ZoneId

class FullScreenReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (NativeAlarmScheduler.isAccountLogoutPending(context)) return
        val reminder = FullScreenReminderPayload.fromIntent(intent)
        if (!reminder.isValid()) {
            Log.w(TAG, "Ignoring invalid full-screen reminder payload")
            return
        }
        if (
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                PackageManager.PERMISSION_GRANTED
        ) {
            Log.w(TAG, "POST_NOTIFICATIONS denied; full-screen reminder not posted")
            NativeFullScreenReminderScheduler.consumeOccurrence(
                context,
                reminder.ruleId,
                reminder.occurrenceId
            )
            return
        }

        ensureChannel(context, reminder)
        val actionUri = Uri.parse(
            "iam://fullscreen-reminder/${Uri.encode(reminder.ruleId)}/" +
                Uri.encode(reminder.occurrenceId)
        )
        val dismissIntent = actionIntent(
            context,
            reminder,
            FullScreenReminderActionReceiver.ACTION_DISMISS,
            actionUri.buildUpon().appendPath("dismiss").build()
        )
        val snoozeIntent = actionIntent(
            context,
            reminder,
            FullScreenReminderActionReceiver.ACTION_SNOOZE,
            actionUri.buildUpon().appendPath("snooze").build()
        )
        val openIntent = actionIntent(
            context,
            reminder,
            FullScreenReminderActionReceiver.ACTION_OPEN,
            actionUri.buildUpon().appendPath("open").build()
        )
        val requestCode = NativeFullScreenReminderScheduler.requestCode(
            reminder.ruleId,
            reminder.occurrenceId
        )
        val dismissPendingIntent = PendingIntent.getBroadcast(
            context,
            requestCode xor 0x0D15,
            dismissIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val snoozePendingIntent = PendingIntent.getBroadcast(
            context,
            requestCode xor 0x5100,
            snoozeIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val openPendingIntent = PendingIntent.getBroadcast(
            context,
            requestCode xor 0x0A11,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val screenIntent = Intent(context, FullScreenReminderActivity::class.java).apply {
            action = ACTION_PRESENT
            data = actionUri.buildUpon().appendPath("screen").build()
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_EXCLUDE_FROM_RECENTS
            )
            reminder.toIntentExtras(this)
        }
        val screenPendingIntent = PendingIntent.getActivity(
            context,
            requestCode xor 0xF511,
            screenIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // Fallback texts in the app's language, not the phone's.
        val texts = FullScreenReminderOrder.localized(context, reminder.localeCode)
        val channelId = channelId(reminder)
        val builder = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.drawable.ic_stat_notification)
            .setContentTitle(reminder.title.ifBlank {
                texts.getString(R.string.fullscreen_reminder_fallback_title)
            })
            .setContentText(reminder.body)
            .setContentIntent(screenPendingIntent)
            .addAction(
                android.R.drawable.ic_menu_recent_history,
                reminder.snoozeLabel.ifBlank {
                    texts.getString(R.string.fullscreen_reminder_snooze)
                },
                snoozePendingIntent
            )
            .addAction(
                android.R.drawable.ic_menu_close_clear_cancel,
                reminder.dismissLabel.ifBlank {
                    texts.getString(R.string.alarm_action_dismiss)
                },
                dismissPendingIntent
            )
            .addAction(
                android.R.drawable.ic_menu_view,
                reminder.openLabel.ifBlank {
                    texts.getString(R.string.fullscreen_reminder_open_app)
                },
                openPendingIntent
            )
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setWhen(reminder.triggerAtMillis)
            .setShowWhen(true)
            .setOnlyAlertOnce(true)
            // Swipeable: the full screen is the strong signal, the
            // notification only keeps the reminder reachable afterwards.
            .setOngoing(false)
            .setAutoCancel(false)

        if (reminder.body.isNotBlank()) {
            builder.setStyle(NotificationCompat.BigTextStyle().bigText(reminder.body))
        }

        // Prayer reminders: live countdown to the end of the prayer window,
        // and the notification goes away when the window ends.
        val now = System.currentTimeMillis()
        if (reminder.windowEndMillis > now) {
            builder.setWhen(reminder.windowEndMillis)
                .setUsesChronometer(true)
                .setChronometerCountDown(true)
                .setTimeoutAfter(reminder.windowEndMillis - now)
        }

        // Never replace an active Strong Alarm screen. The persistent reminder
        // notification remains available and can be opened after the alarm ends.
        if (!AlarmForegroundService.isRinging) {
            builder.setFullScreenIntent(screenPendingIntent, true)
        }

        if (reminder.isSilent) {
            builder.setSilent(true).setVibrate(null)
        } else if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            builder.setSound(gentleSoundUri(context))
            builder.setVibrate(longArrayOf(0L, 180L))
        }

        try {
            NotificationManagerCompat.from(context).notify(
                reminder.notificationId,
                builder.build()
            )
            // A screen already open gets it straight away: Android 14 shows
            // a second full-screen intent only as a notification then.
            if (!AlarmForegroundService.isRinging) {
                FullScreenReminderActivity.offerIfShowing(reminder)
            }
            NativeReminderEventStore.append(
                context,
                reminder.ruleId,
                reminder.occurrenceId,
                "FIRED",
                reminder.payload,
                isReliabilityTest = reminder.isReliabilityTest
            )
            NativeFullScreenReminderScheduler.consumeOccurrence(
                context,
                reminder.ruleId,
                reminder.occurrenceId
            )
        } catch (error: Exception) {
            Log.e(TAG, "Unable to post full-screen reminder", error)
        }
        scheduleNextWeek(context, reminder)
    }

    /**
     * Fixed-time full-screen reminders keep going without the app, like
     * fixed-time strong alarms (FixedStrongAlarmRollover): each firing
     * schedules the same wall-clock time one week later.
     */
    private fun scheduleNextWeek(context: Context, reminder: FullScreenReminderPayload) {
        if (reminder.isReliabilityTest) return
        val next = FixedStrongAlarmRollover.next(
            ruleId = reminder.ruleId,
            occurrenceId = reminder.occurrenceId,
            scheduleType = FixedStrongAlarmRollover.scheduleTypeOf(reminder.payload),
            nowMillis = System.currentTimeMillis(),
            zone = ZoneId.systemDefault()
        ) ?: return
        val rolled = reminder.copy(
            occurrenceId = next.occurrenceId,
            notificationId = NativeFullScreenReminderScheduler.requestCode(
                reminder.ruleId,
                next.occurrenceId
            ),
            triggerAtMillis = next.triggerAtMillis,
            // Prayer windows move only a few minutes a week; the app refreshes
            // the exact value whenever it is opened.
            windowEndMillis = if (reminder.windowEndMillis > 0L) {
                reminder.windowEndMillis + (next.triggerAtMillis - reminder.triggerAtMillis)
            } else {
                0L
            },
            payload = NativeReminderEventStore.payloadForTrigger(
                reminder.payload,
                next.triggerAtMillis,
                next.occurrenceId
            )
        )
        val result = NativeFullScreenReminderScheduler.schedule(context, rolled)
        if (!result.isSuccess) {
            Log.w(TAG, "Could not roll ${reminder.occurrenceId} to ${next.occurrenceId}: ${result.failureReason}")
        }
    }

    private fun actionIntent(
        context: Context,
        reminder: FullScreenReminderPayload,
        actionName: String,
        uri: Uri
    ): Intent {
        return Intent(context, FullScreenReminderActionReceiver::class.java).apply {
            action = actionName
            data = uri
            reminder.toIntentExtras(this)
        }
    }

    companion object {
        const val ACTION_FIRE = "com.amaltracker.app.FULLSCREEN_REMINDER_FIRE"
        const val ACTION_PRESENT = "com.amaltracker.app.FULLSCREEN_REMINDER_PRESENT"
        const val CHANNEL_SILENT = "iam_fullscreen_silent_v1"
        const val CHANNEL_GENTLE = "iam_fullscreen_gentle_v3"
        private const val TAG = "FullScreenReminder"

        fun channelId(reminder: FullScreenReminderPayload): String =
            if (reminder.isSilent) CHANNEL_SILENT else CHANNEL_GENTLE

        // Referenced through R.raw so release resource shrinking keeps it.
        private fun gentleSoundUri(context: Context): Uri =
            Uri.parse(
                "${ContentResolver.SCHEME_ANDROID_RESOURCE}://" +
                    "${context.packageName}/${R.raw.gentle_beep_once}"
            )

        fun ensureChannel(context: Context, reminder: FullScreenReminderPayload) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val manager = context.getSystemService(NotificationManager::class.java)
            val id = channelId(reminder)
            if (manager.getNotificationChannel(id) != null) return

            val channel = NotificationChannel(
                id,
                context.getString(
                    if (reminder.isSilent) {
                        R.string.fullscreen_silent_channel_name
                    } else {
                        R.string.fullscreen_gentle_channel_name
                    }
                ),
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = context.getString(
                    if (reminder.isSilent) {
                        R.string.fullscreen_silent_channel_description
                    } else {
                        R.string.fullscreen_gentle_channel_description
                    }
                )
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                setBypassDnd(false)
                if (reminder.isSilent) {
                    enableVibration(false)
                    vibrationPattern = null
                    setSound(null, null)
                } else {
                    enableVibration(true)
                    vibrationPattern = longArrayOf(0L, 180L)
                    setSound(
                        gentleSoundUri(context),
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                            .build()
                    )
                }
            }
            manager.createNotificationChannel(channel)
        }
    }
}
