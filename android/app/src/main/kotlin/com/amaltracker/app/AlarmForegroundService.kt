package com.amaltracker.app

import android.app.*
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.MediaPlayer
import android.net.Uri
import android.os.*
import android.util.Log
import androidx.core.app.NotificationCompat
import android.app.KeyguardManager

class AlarmForegroundService : Service() {
    private var mediaPlayer: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var currentRuleId: String? = null

    companion object {
        private const val TAG = "AlarmForegroundService"
        const val CHANNEL_ID = "iam_strong_alarm_service_v5"
        const val NOTIFICATION_ID = 20260524
        var isRinging = false
        var activeRuleId: String? = null
    }

    override fun onCreate() {
        super.onCreate()
        Log.d(TAG, "AlarmForegroundService onCreate")
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val occurrenceId = intent?.getStringExtra("occurrenceId") ?: ""
        Log.i("IAM_ALARM", "Service started: id=$occurrenceId")
        Log.d(TAG, "AlarmForegroundService onStartCommand")
        val ruleId = intent?.getStringExtra("ruleId") ?: ""
        val title = intent?.getStringExtra("title") ?: getString(R.string.alarm_fallback_title)
        val body = intent?.getStringExtra("body") ?: ""
        val scheduledTriggerAtMillis = intent?.getLongExtra("triggerAtMillis", 0L) ?: 0L
        val triggerAtMillis = if (scheduledTriggerAtMillis > 0L) {
            scheduledTriggerAtMillis
        } else {
            System.currentTimeMillis()
        }
        val payload = intent?.getStringExtra("payload") ?: ""
        val dismissLabel = intent?.getStringExtra("dismissLabel") ?: getString(R.string.alarm_action_dismiss)
        val snoozeLabel = intent?.getStringExtra("snoozeLabel") ?: getString(R.string.alarm_action_snooze)
        val snoozeMinutes = intent?.getIntExtra("snoozeMinutes", 5)?.takeIf { it > 0 } ?: 5
        Log.d(TAG, "Notification labels: dismiss=$dismissLabel, snooze=$snoozeLabel")

        currentRuleId = ruleId
        activeRuleId = ruleId
        isRinging = true
        if (ruleId.isNotEmpty() && payload.isNotEmpty()) {
            NativeReminderEventStore.append(this, ruleId, "FIRED", payload)
        }
        
        getSharedPreferences("iam_native_alarms_prefs", Context.MODE_PRIVATE).edit().apply {
            putLong("lastStrongAlarmFiredAt", System.currentTimeMillis())
            putString("lastStrongAlarmFiredRuleId", ruleId)
            apply()
        }

        Log.d(
            TAG,
            "Alarm trigger metadata: ruleId=$ruleId, occurrenceId=$occurrenceId, triggerAtMillis=$triggerAtMillis, " +
                "scheduledTriggerAtMillis=$scheduledTriggerAtMillis, title=$title, " +
                "hasBody=${body.isNotEmpty()}, hasPayload=${payload.isNotEmpty()}"
        )

        // 1. Setup Notification Channel
        createNotificationChannel()
        logFullScreenIntentAccess()

        val triggerRequestCode = ruleId.hashCode() * 31 + triggerAtMillis.hashCode()
        val alarmUri = Uri.parse(
            "iam://alarm/${Uri.encode(ruleId)}/$triggerAtMillis"
        )

        // 2. Actions Intents
        val dismissIntent = Intent(this, AlarmActionReceiver::class.java).apply {
            action = "DISMISS"
            setData(alarmUri.buildUpon().appendPath("dismiss").build())
            putExtra("ruleId", ruleId)
            putExtra("occurrenceId", occurrenceId)
            putExtra("payload", payload)
        }
        val dismissPendingIntent = PendingIntent.getBroadcast(
            this,
            triggerRequestCode + 1,
            dismissIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val snoozeIntent = Intent(this, AlarmActionReceiver::class.java).apply {
            action = "SNOOZE"
            setData(alarmUri.buildUpon().appendPath("snooze").build())
            putExtra("ruleId", ruleId)
            putExtra("occurrenceId", occurrenceId)
            putExtra("payload", payload)
            putExtra("title", title)
            putExtra("body", body)
            putExtra("dismissLabel", dismissLabel)
            putExtra("snoozeLabel", snoozeLabel)
            putExtra("snoozeMinutes", snoozeMinutes)
        }
        val snoozePendingIntent = PendingIntent.getBroadcast(
            this,
            triggerRequestCode + 2,
            snoozeIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // 3. Fullscreen Intent
        val fullScreenIntent = Intent(this, AlarmFullScreenActivity::class.java).apply {
            action = "com.amaltracker.app.ALARM_FULLSCREEN_${ruleId}_${triggerAtMillis}"
            setData(alarmUri.buildUpon().appendPath("fullscreen").build())
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            )
            putExtra("ruleId", ruleId)
            putExtra("title", title)
            putExtra("body", body)
            putExtra("triggerAtMillis", triggerAtMillis)
            putExtra("payload", payload)
            putExtra("dismissLabel", dismissLabel)
            putExtra("snoozeLabel", snoozeLabel)
            putExtra("snoozeMinutes", snoozeMinutes)
            putExtra("deliveryMode", "strong_alarm")
            putExtra("isStrongAlarm", true)
        }
        val fullScreenPendingIntent = PendingIntent.getActivity(
            this,
            triggerRequestCode,
            fullScreenIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // Definitive Logging for screen state
        val keyguardManager = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        var fsiAllowed = true
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val manager = getSystemService(NotificationManager::class.java)
            fsiAllowed = manager.canUseFullScreenIntent()
        }
        Log.i(
            "IAM_ALARM",
            "deviceLocked=${keyguardManager.isKeyguardLocked}, " +
            "interactive=${powerManager.isInteractive}, " +
            "fsiAllowed=$fsiAllowed"
        )
        Log.i("IAM_ALARM", "Posting full-screen notification")

        // 4. Build Notification
        val notificationBuilder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_notification)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setFullScreenIntent(fullScreenPendingIntent, true)
            .setContentIntent(fullScreenPendingIntent)
            .setOngoing(true)
            .setAutoCancel(false)
            .addAction(android.R.drawable.ic_menu_close_clear_cancel, dismissLabel, dismissPendingIntent)

        if (ruleId != "reminder_reliability_test_alarm") {
            notificationBuilder.addAction(android.R.drawable.ic_popup_sync, snoozeLabel, snoozePendingIntent)
        }
        val notification = notificationBuilder.build()

        // 5. Start Foreground
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        Log.d(TAG, "Foreground alarm notification posted; notification fallback remains active")

        // 6. Play Audio in loop
        stopAudio()
        try {
            val tone = intent?.getStringExtra("tone") ?: "default"
            val audioResId = when (tone) {
                "beep" -> R.raw.beep
                "azan" -> R.raw.azan
                else -> R.raw.alarm
            }
            mediaPlayer = MediaPlayer.create(this, audioResId).apply {
                isLooping = true
                start()
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error starting media player", e)
        }

        // 7. Start Vibration
        stopVibration()
        try {
            vibrator = getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            val pattern = longArrayOf(0, 800, 800)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator?.vibrate(VibrationEffect.createWaveform(pattern, 0))
            } else {
                @Suppress("DEPRECATION")
                vibrator?.vibrate(pattern, 0)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error starting vibrator", e)
        }

        // Broadcast active alarm to flutter (if foreground watcher is listening)
        val broadcastIntent = Intent("IAM_ALARM_TRIGGERED").apply {
            putExtra("ruleId", ruleId)
        }
        sendBroadcast(broadcastIntent)

        return START_STICKY
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val channel = NotificationChannel(
                CHANNEL_ID,
                getString(R.string.strong_alarm_service_channel_name),
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = getString(R.string.strong_alarm_service_channel_description)
                setBypassDnd(true)
                enableLights(true)
                enableVibration(false)
                setSound(null, null)
            }
            manager.createNotificationChannel(channel)
        }
    }

    private fun logFullScreenIntentAccess() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            try {
                val manager = getSystemService(NotificationManager::class.java)
                Log.d(
                    TAG,
                    "canUseFullScreenIntent=${manager.canUseFullScreenIntent()}"
                )
            } catch (e: Exception) {
                Log.w(TAG, "Unable to check full-screen intent access", e)
            }
        }
    }

    private fun stopAudio() {
        try {
            mediaPlayer?.stop()
            mediaPlayer?.release()
        } catch (e: Exception) {
            // Ignore
        } finally {
            mediaPlayer = null
        }
    }

    private fun stopVibration() {
        try {
            vibrator?.cancel()
        } catch (e: Exception) {
            // Ignore
        } finally {
            vibrator = null
        }
    }

    override fun onDestroy() {
        Log.d(TAG, "AlarmForegroundService onDestroy")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        manager?.cancel(NOTIFICATION_ID)
        stopAudio()
        stopVibration()
        isRinging = false
        activeRuleId = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
