package com.amaltracker.app

import android.app.*
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.MediaPlayer
import android.os.*
import android.util.Log
import androidx.core.app.NotificationCompat

class AlarmForegroundService : Service() {
    private var mediaPlayer: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var currentRuleId: String? = null

    companion object {
        const val CHANNEL_ID = "iam_alarm_critical_v3"
        const val NOTIFICATION_ID = 20260524
        var isRinging = false
        var activeRuleId: String? = null
    }

    override fun onCreate() {
        super.onCreate()
        Log.d("AlarmForegroundService", "AlarmForegroundService onCreate")
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.d("AlarmForegroundService", "AlarmForegroundService onStartCommand")
        val ruleId = intent?.getStringExtra("ruleId") ?: ""
        val title = intent?.getStringExtra("title") ?: "Reminder"
        val body = intent?.getStringExtra("body") ?: ""
        val payload = intent?.getStringExtra("payload") ?: ""
        val dismissLabel = intent?.getStringExtra("dismissLabel") ?: "Dismiss"
        val snoozeLabel = intent?.getStringExtra("snoozeLabel") ?: "Snooze"

        currentRuleId = ruleId
        activeRuleId = ruleId
        isRinging = true

        // 1. Setup Notification Channel
        createNotificationChannel()

        // 2. Actions Intents
        val dismissIntent = Intent(this, AlarmActionReceiver::class.java).apply {
            action = "DISMISS"
            putExtra("ruleId", ruleId)
            putExtra("payload", payload)
        }
        val dismissPendingIntent = PendingIntent.getBroadcast(
            this,
            ruleId.hashCode() + 1,
            dismissIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val snoozeIntent = Intent(this, AlarmActionReceiver::class.java).apply {
            action = "SNOOZE"
            putExtra("ruleId", ruleId)
            putExtra("payload", payload)
            putExtra("title", title)
            putExtra("body", body)
            putExtra("dismissLabel", dismissLabel)
            putExtra("snoozeLabel", snoozeLabel)
        }
        val snoozePendingIntent = PendingIntent.getBroadcast(
            this,
            ruleId.hashCode() + 2,
            snoozeIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // 3. Fullscreen Intent
        val fullScreenIntent = Intent(this, MainActivity::class.java).apply {
            this.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra("ruleId", ruleId)
            putExtra("payload", payload)
        }
        val fullScreenPendingIntent = PendingIntent.getActivity(
            this,
            ruleId.hashCode(),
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

        // 6. Play Audio in loop
        stopAudio()
        try {
            mediaPlayer = MediaPlayer.create(this, R.raw.alarm).apply {
                isLooping = true
                start()
            }
        } catch (e: Exception) {
            Log.e("AlarmForegroundService", "Error starting media player", e)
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
            Log.e("AlarmForegroundService", "Error starting vibrator", e)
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
        Log.d("AlarmForegroundService", "AlarmForegroundService onDestroy")
        stopAudio()
        stopVibration()
        isRinging = false
        activeRuleId = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
