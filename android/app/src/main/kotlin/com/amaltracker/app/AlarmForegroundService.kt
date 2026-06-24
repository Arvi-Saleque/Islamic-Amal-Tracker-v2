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
        const val ACTION_BEGIN_MISSION = "com.amaltracker.app.ACTION_BEGIN_MISSION"
        const val ACTION_ENTER_WAKE_UP_DUA = "com.amaltracker.app.ACTION_ENTER_WAKE_UP_DUA"

        var activeRuleId: String? = null
        var isRinging: Boolean = false
        var activePayload: StrongAlarmPayload? = null
            internal set
            
        var activeInstance: AlarmForegroundService? = null
            internal set
    }

    override fun onCreate() {
        super.onCreate()
        Log.d(TAG, "AlarmForegroundService onCreate")
        activeInstance = this
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent == null) return START_NOT_STICKY

        if (intent.action == ACTION_BEGIN_MISSION || intent.action == ACTION_ENTER_WAKE_UP_DUA) {
            // These intents are no longer used for live command transitions.
            // We use AlarmMissionCommandFacade instead.
            Log.w(TAG, "Ignoring deprecated intent command: ${intent.action}")
            return START_STICKY
        }

        val payloadObj = StrongAlarmPayload.fromIntent(
            intent,
            getString(R.string.alarm_fallback_title),
            getString(R.string.alarm_action_dismiss),
            getString(R.string.alarm_action_snooze)
        )
        val occurrenceId = payloadObj.occurrenceId
        Log.i("IAM_ALARM", "Service started: id=$occurrenceId")
        Log.d(TAG, "AlarmForegroundService onStartCommand")
        val ruleId = payloadObj.ruleId
        val title = payloadObj.title
        val body = payloadObj.body
        val scheduledTriggerAtMillis = intent.getLongExtra("triggerAtMillis", 0L)
        val triggerAtMillis = if (scheduledTriggerAtMillis > 0L) {
            scheduledTriggerAtMillis
        } else {
            System.currentTimeMillis()
        }
        val payload = payloadObj.payload
        val dismissLabel = payloadObj.dismissLabel
        val snoozeLabel = payloadObj.snoozeLabel
        val snoozeMinutes = payloadObj.snoozeMinutes
        Log.d(TAG, "Notification labels: dismiss=$dismissLabel, snooze=$snoozeLabel")

        val sessionResult = AlarmMissionSessionCoordinator.onAlarmFired(this, payloadObj)
        Log.i(TAG, "AlarmMissionSessionCoordinator result: $sessionResult")

        val disposition = ServiceDispositionHelper.evaluate(sessionResult, isRinging)
        when (disposition) {
            ServiceDisposition.ABORT_STALE_DELIVERY,
            ServiceDisposition.ABORT_CONFLICTING_DELIVERY -> {
                Log.w(TAG, "Disposition: $disposition. Aborting service start safely.")
                stopSelf(startId)
                return START_NOT_STICKY
            }
            ServiceDisposition.IGNORE_STALE_DELIVERY,
            ServiceDisposition.IGNORE_CONFLICTING_DELIVERY -> {
                Log.w(TAG, "Disposition: $disposition. Ignoring new delivery, existing payload continues ringing.")
                return START_NOT_STICKY
            }
            ServiceDisposition.CONTINUE_RINGING -> {
                if (sessionResult == SessionFiredResult.PERSISTENCE_FAILED) {
                    Log.e(TAG, "Mission session persistence failed, but alarm will still ring normally.")
                }
                currentRuleId = ruleId
                activeRuleId = ruleId
                isRinging = true
                activePayload = payloadObj
            }
        }
        
        if (ruleId.isNotEmpty() && payload.isNotEmpty()) {
            NativeReminderEventStore.append(this, ruleId, occurrenceId, "FIRED", payload)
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
            payloadObj.toIntentExtras(this)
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
            payloadObj.toIntentExtras(this)
        }
        val snoozePendingIntent = PendingIntent.getBroadcast(
            this,
            triggerRequestCode + 2,
            snoozeIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val rawSnapshot = AlarmMissionSessionCoordinator.getProtectionSnapshot(this)
        val actualSnapshot = if (rawSnapshot != null && rawSnapshot.ruleId == payloadObj.ruleId && rawSnapshot.occurrenceId == payloadObj.occurrenceId) {
            rawSnapshot
        } else {
            null
        }
        val actionPolicy = AlarmNotificationActionPolicy.evaluate(payloadObj, actualSnapshot)

        // 3. Fullscreen Intent
        val fullScreenIntent = Intent(this, AlarmFullScreenActivity::class.java).apply {
            action = "com.amaltracker.app.ALARM_FULLSCREEN_${ruleId}_${triggerAtMillis}"
            setData(alarmUri.buildUpon().appendPath("fullscreen").build())
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            )
            payloadObj.toIntentExtras(this)
            putExtra("isStrongAlarm", true)
            putExtra("notificationContentAction", actionPolicy.contentAction.name)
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

        // Already captured actionPolicy above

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

        if (actionPolicy.showDismiss) {
            notificationBuilder.addAction(android.R.drawable.ic_menu_close_clear_cancel, dismissLabel, dismissPendingIntent)
        }

        if (actionPolicy.showSnooze) {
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
            val audioResId = when (payloadObj.tone) {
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
            payloadObj.toIntentExtras(this)
        }
        sendBroadcast(broadcastIntent)

        return START_STICKY
    }

    internal fun executeLiveMissionTransition(
        context: Context?,
        ruleId: String,
        occurrenceId: String,
        sessionToken: String,
        commandType: String,
        missionProgress: Int?,
        missionSnapshot: String?
    ): LiveMissionCommandResult {
        val payloadObj = activePayload
        if (payloadObj == null || payloadObj.ruleId != ruleId || payloadObj.occurrenceId != occurrenceId) {
            Log.w(TAG, "Live Command $commandType rejected: IDENTITY_MISMATCH. Active is [${payloadObj?.ruleId}/${payloadObj?.occurrenceId}], request is [$ruleId/$occurrenceId].")
            return LiveMissionCommandResult.IDENTITY_MISMATCH
        }

        val transitionResult = when (commandType) {
            "BEGIN_MISSION" -> AlarmMissionSessionCoordinator.beginMission(context, ruleId, occurrenceId, sessionToken)
            "ENTER_WAKE_UP_DUA" -> AlarmMissionSessionCoordinator.enterWakeUpDua(context, ruleId, occurrenceId, sessionToken, missionProgress ?: 0, missionSnapshot)
            "COMPLETE_MISSION" -> CoordinatorTransitionResult(AlarmMissionSessionCoordinator.completeMissionAndDismiss(context, ruleId, occurrenceId, sessionToken))
            else -> CoordinatorTransitionResult(LiveMissionCommandResult.INVALID_STATE)
        }

        val result = transitionResult.status
        val previousSession = transitionResult.previousSession

        if (result == LiveMissionCommandResult.TRANSITIONED || result == LiveMissionCommandResult.ALREADY_IN_STATE) {
            if (commandType != "COMPLETE_MISSION") {
                stopAudio()
                stopVibration()
                try {
                    rebuildNotification(payloadObj)
                } catch (e: Exception) {
                    Log.e(TAG, "Failed to rebuild notification during transition", e)
                    if (previousSession != null) {
                        val expectedFailedState = when (commandType) {
                            "BEGIN_MISSION" -> AlarmMissionState.MISSION_MUTED
                            "ENTER_WAKE_UP_DUA" -> AlarmMissionState.DUA_MUTED
                            else -> null
                        }
                        val expectedFailedPhase = when (commandType) {
                            "BEGIN_MISSION" -> MissionPhase.CHALLENGE
                            "ENTER_WAKE_UP_DUA" -> MissionPhase.WAKE_UP_DUA
                            else -> null
                        }
                        if (expectedFailedState != null && expectedFailedPhase != null) {
                            val rollbackResult = AlarmMissionSessionCoordinator.rollbackTransition(
                                context, ruleId, occurrenceId, sessionToken, expectedFailedState, expectedFailedPhase, previousSession
                            )
                            if (rollbackResult != LiveMissionCommandResult.TRANSITIONED) {
                                return LiveMissionCommandResult.CONSISTENCY_FAILURE
                            }
                        }
                        
                        if (previousSession.state == AlarmMissionState.RINGING || 
                            previousSession.state == AlarmMissionState.MISSION_RINGING || 
                            previousSession.state == AlarmMissionState.DUA_RINGING) {
                            
                            stopAudio()
                            try {
                                val audioResId = when (payloadObj.tone) {
                                    "beep" -> R.raw.beep
                                    "azan" -> R.raw.azan
                                    else -> R.raw.alarm
                                }
                                mediaPlayer = android.media.MediaPlayer.create(this@AlarmForegroundService, audioResId).apply {
                                    isLooping = true
                                    start()
                                }
                            } catch (e: Exception) {
                                Log.e(TAG, "Error starting media player on rollback", e)
                                return LiveMissionCommandResult.CONSISTENCY_FAILURE
                            }
                            
                            stopVibration()
                            try {
                                vibrator = getSystemService(Context.VIBRATOR_SERVICE) as? android.os.Vibrator
                                val pattern = longArrayOf(0, 800, 800)
                                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                                    vibrator?.vibrate(android.os.VibrationEffect.createWaveform(pattern, 0))
                                } else {
                                    @Suppress("DEPRECATION")
                                    vibrator?.vibrate(pattern, 0)
                                }
                            } catch (e: Exception) {
                                Log.e(TAG, "Error starting vibrator on rollback", e)
                                return LiveMissionCommandResult.CONSISTENCY_FAILURE
                            }
                        }
                        
                        // Try rebuilding notification one last time to match the rolled-back state
                        try {
                            rebuildNotification(payloadObj)
                        } catch (e: Exception) {
                            Log.e(TAG, "Failed to rebuild notification on rollback compensation", e)
                            return LiveMissionCommandResult.CONSISTENCY_FAILURE
                        }
                    }
                    return LiveMissionCommandResult.RUNTIME_UPDATE_FAILED
                }
            } else {
                // For complete mission, MainActivity will handle service stop and UI tear down
                stopAudio()
                stopVibration()
            }
        }
        
        return result
    }

    private fun rebuildNotification(payloadObj: StrongAlarmPayload) {
        val rawSnapshot = AlarmMissionSessionCoordinator.getProtectionSnapshot(this)
        val actualSnapshot = if (rawSnapshot != null && rawSnapshot.ruleId == payloadObj.ruleId && rawSnapshot.occurrenceId == payloadObj.occurrenceId) {
            rawSnapshot
        } else {
            null
        }
        val actionPolicy = AlarmNotificationActionPolicy.evaluate(payloadObj, actualSnapshot)
        
        val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val triggerRequestCode = payloadObj.ruleId.hashCode() * 31 + payloadObj.triggerAtMillis.hashCode()
        val alarmUri = Uri.parse("iam://alarm/${Uri.encode(payloadObj.ruleId)}/${payloadObj.triggerAtMillis}")

        val dismissIntent = Intent(this, AlarmActionReceiver::class.java).apply {
            action = "DISMISS"
            setData(alarmUri.buildUpon().appendPath("dismiss").build())
            payloadObj.toIntentExtras(this)
        }
        val dismissPendingIntent = PendingIntent.getBroadcast(this, triggerRequestCode + 1, dismissIntent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

        val snoozeIntent = Intent(this, AlarmActionReceiver::class.java).apply {
            action = "SNOOZE"
            setData(alarmUri.buildUpon().appendPath("snooze").build())
            payloadObj.toIntentExtras(this)
        }
        val snoozePendingIntent = PendingIntent.getBroadcast(this, triggerRequestCode + 2, snoozeIntent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        
        val fullScreenIntent = Intent(this, AlarmFullScreenActivity::class.java).apply {
            action = "com.amaltracker.app.ALARM_FULLSCREEN_${payloadObj.ruleId}_${payloadObj.triggerAtMillis}"
            setData(alarmUri.buildUpon().appendPath("fullscreen").build())
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            payloadObj.toIntentExtras(this)
            putExtra("isStrongAlarm", true)
            putExtra("notificationContentAction", actionPolicy.contentAction.name)
        }
        val fullScreenPendingIntent = PendingIntent.getActivity(this, triggerRequestCode, fullScreenIntent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

        val notificationBuilder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_notification)
            .setContentTitle(payloadObj.title)
            .setContentText(payloadObj.body)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setFullScreenIntent(fullScreenPendingIntent, true)
            .setContentIntent(fullScreenPendingIntent)
            .setOngoing(true)
            .setAutoCancel(false)

        if (actionPolicy.showDismiss) {
            notificationBuilder.addAction(android.R.drawable.ic_menu_close_clear_cancel, payloadObj.dismissLabel, dismissPendingIntent)
        }

        if (actionPolicy.showSnooze) {
            notificationBuilder.addAction(android.R.drawable.ic_popup_sync, payloadObj.snoozeLabel, snoozePendingIntent)
        }
        
        notificationManager.notify(NOTIFICATION_ID, notificationBuilder.build())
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
        activePayload = null
        activeInstance = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
