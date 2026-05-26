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

class AlarmForegroundService : Service() {
    private var mediaPlayer: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var currentRuleId: String? = null

    companion object {
        private const val TAG = "AlarmForegroundService"
        const val CHANNEL_ID = "iam_alarm_critical_v4"
        const val NOTIFICATION_ID = 20260524
        var isRinging = false
        var activeRuleId: String? = null
    }

    override fun onCreate() {
        super.onCreate()
        Log.d(TAG, "AlarmForegroundService onCreate")
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.d(TAG, "AlarmForegroundService onStartCommand")
        val ruleId = intent?.getStringExtra("ruleId") ?: ""
        val title = intent?.getStringExtra("title") ?: "Reminder"
        val body = intent?.getStringExtra("body") ?: ""
        val scheduledTriggerAtMillis = intent?.getLongExtra("triggerAtMillis", 0L) ?: 0L
        val triggerAtMillis = if (scheduledTriggerAtMillis > 0L) {
            scheduledTriggerAtMillis
        } else {
            System.currentTimeMillis()
        }
        val payload = intent?.getStringExtra("payload") ?: ""
        val dismissLabel = intent?.getStringExtra("dismissLabel") ?: "Dismiss"
        val snoozeLabel = intent?.getStringExtra("snoozeLabel") ?: "Snooze"
        Log.d(TAG, "Notification labels: dismiss=$dismissLabel, snooze=$snoozeLabel")

        currentRuleId = ruleId
        activeRuleId = ruleId
        isRinging = true

        Log.d(
            TAG,
            "Alarm trigger metadata: ruleId=$ruleId, triggerAtMillis=$triggerAtMillis, " +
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
            putExtra("payload", payload)
            putExtra("title", title)
            putExtra("body", body)
            putExtra("dismissLabel", dismissLabel)
            putExtra("snoozeLabel", snoozeLabel)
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
        }
        val fullScreenPendingIntent = PendingIntent.getActivity(
            this,
            triggerRequestCode,
            fullScreenIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // 4. Build Notification
        val notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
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
            .addAction(android.R.drawable.ic_popup_sync, snoozeLabel, snoozePendingIntent)
            .build()

        // 5. Start Foreground
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        Log.d(TAG, "Foreground alarm notification posted; notification fallback remains active")

        attemptDirectFullScreenLaunch(
            ruleId = ruleId,
            title = title,
            body = body,
            triggerAtMillis = triggerAtMillis,
            payload = payload,
            dismissLabel = dismissLabel,
            snoozeLabel = snoozeLabel
        )

        // 6. Play Audio in loop
        stopAudio()
        try {
            mediaPlayer = MediaPlayer.create(this, R.raw.alarm).apply {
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
                "Critical Alarms",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Loud alarms that demand attention"
                setBypassDnd(true)
                enableLights(true)
                enableVibration(true)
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

    private fun shouldAttemptDirectAlarmLaunch(): Boolean {
        val keyguardManager = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        val powerManager = getSystemService(Context.POWER_SERVICE) as? PowerManager

        val isLocked = keyguardManager?.isKeyguardLocked ?: false
        val isInteractive = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT_WATCH) {
            powerManager?.isInteractive ?: false
        } else {
            @Suppress("DEPRECATION")
            powerManager?.isScreenOn ?: false
        }

        Log.d(
            TAG,
            "Alarm screen state: isInteractive=$isInteractive, isKeyguardLocked=$isLocked"
        )

        return isInteractive && !isLocked
    }

    private fun attemptDirectFullScreenLaunch(
        ruleId: String,
        title: String,
        body: String,
        triggerAtMillis: Long,
        payload: String,
        dismissLabel: String,
        snoozeLabel: String
    ) {
        if (!shouldAttemptDirectAlarmLaunch()) {
            Log.d(TAG, "Skipping direct launch; FSI path should handle locked/screen-off state")
            return
        }

        try {
            val directUri = Uri.parse(
                "iam://alarm/direct/${Uri.encode(ruleId)}/$triggerAtMillis"
            )

            val directIntent = Intent(this, AlarmFullScreenActivity::class.java).apply {
                action = "com.amaltracker.app.ALARM_DIRECT_FULLSCREEN_${ruleId}_$triggerAtMillis"
                data = directUri
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP)
                addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP)
                addFlags(Intent.FLAG_ACTIVITY_NO_ANIMATION)

                putExtra("ruleId", ruleId)
                putExtra("title", title)
                putExtra("body", body)
                putExtra("triggerAtMillis", triggerAtMillis)
                putExtra("payload", payload)
                putExtra("dismissLabel", dismissLabel)
                putExtra("snoozeLabel", snoozeLabel)
            }

            startActivity(directIntent)
            Log.d(TAG, "Direct full-screen launch attempted for screen-on alarm: $ruleId")
        } catch (t: Throwable) {
            Log.w(
                TAG,
                "Direct full-screen launch failed or was blocked. Notification fallback remains active.",
                t
            )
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
