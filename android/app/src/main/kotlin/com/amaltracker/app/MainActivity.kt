package com.amaltracker.app

import android.Manifest
import android.app.AlarmManager
import android.app.KeyguardManager

import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.util.Log
import android.view.WindowManager

import androidx.core.app.NotificationManagerCompat
import com.amaltracker.app.widgets.PrayerWidgetRefreshScheduler
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "iam/native_alarm"
    private val WIDGET_CHANNEL = "iam/prayer_widget"

    // Keeps the screen on while a Quran page is open (the reader asks).
    // The strong alarm sets and clears the same window flag, so each side
    // leaves it alone while the other still wants it.
    private var quranKeepScreenOn = false
    private var strongAlarmWindowFlagsApplied = false
    private val RELIABILITY_TEST_ALARM_ID = "reminder_reliability_test_alarm"
    private val CHANNEL_GENTLE = "iam_gentle_default_v6"
    private val CHANNEL_PRAYER = "iam_prayer_alerts_default_v6"
    private val CHANNEL_AZKAR = "iam_azkar_default_v6"
    private val CHANNEL_JAMAAH = "iam_jamaah_default_v6"
    private val CHANNEL_STRONG_ALARM_FALLBACK = "iam_strong_alarm_fallback_v5"
    private val CHANNEL_SILENT = "iam_soft_reminders_v7"
    private var channel: MethodChannel? = null
    private var contentFilterChannel: ContentFilterChannel? = null

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (contentFilterChannel?.onActivityResult(requestCode, resultCode) == true) return
        super.onActivityResult(requestCode, resultCode, data)
    }

    // Quran recitation (audio_service): the activity and the media service
    // share one Flutter engine, so recitation goes on with the screen off or
    // the app in the background. The plugin destroys this engine when its
    // service ends with no activity open (nothing playing), as before.
    override fun provideFlutterEngine(context: Context): FlutterEngine? =
        AudioServicePlugin.getFlutterEngine(context)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val binaryMessenger = flutterEngine.dartExecutor.binaryMessenger
        // Screen time (phase 4): its own channel, read-only.
        ScreenTimeChannel.register(this, binaryMessenger)
        QuranLockChannel.register(this, binaryMessenger)
        // Content filter: plan, VPN consent, status.
        contentFilterChannel = ContentFilterChannel(this, binaryMessenger)
        channel = MethodChannel(binaryMessenger, CHANNEL)
        activeChannel = channel
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "setQuranKeepScreenOn" -> {
                    quranKeepScreenOn = call.argument<Boolean>("on") ?: false
                    if (quranKeepScreenOn) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    } else if (!strongAlarmWindowFlagsApplied) {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                    result.success(null)
                }
                "scheduleStrongAlarm" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    val occurrenceId = call.argument<String>("occurrenceId") ?: ""
                    val triggerAtMillis = call.argument<Number>("triggerAtMillis")?.toLong() ?: 0L
                    val missionRequired = call.argument<Boolean>("missionRequired") ?: false
                    val missionType = call.argument<String>("missionType")
                    val missionInactivityTimeoutSeconds = call.argument<Number>("missionInactivityTimeoutSeconds")?.toInt() ?: 30
                    val maxSnoozeCount = call.argument<Number>("maxSnoozeCount")?.toInt() ?: 2

                    val validationResult = StrongAlarmScheduleValidator.validate(call)
                    if (!validationResult.success) {
                        result.success(validationResult.toMap())
                        return@setMethodCallHandler
                    }

                    val payloadObj = StrongAlarmPayload(
                        ruleId = ruleId,
                        occurrenceId = occurrenceId,
                        title = call.argument<String>("title") ?: "",
                        body = call.argument<String>("body") ?: "",
                        triggerAtMillis = triggerAtMillis,
                        payload = call.argument<String>("payload") ?: "",
                        dismissLabel = call.argument<String>("dismissLabel") ?: getString(R.string.alarm_action_dismiss),
                        snoozeLabel = call.argument<String>("snoozeLabel") ?: getString(R.string.alarm_action_snooze),
                        snoozeMinutes = call.argument<Number>("snoozeMinutes")?.toInt() ?: 5,
                        tone = call.argument<String>("tone") ?: "default",
                        missionRequired = missionRequired,
                        missionType = missionType,
                        missionTarget = call.argument<Number>("missionTarget")?.toInt(),
                        missionDhikrText = call.argument<String>("missionDhikrText"),
                        missionInactivityTimeoutSeconds = missionInactivityTimeoutSeconds,
                        snoozeAllowed = call.argument<Boolean>("snoozeAllowed") ?: true,
                        maxSnoozeCount = maxSnoozeCount
                    )

                    val success = NativeAlarmScheduler.scheduleStrongAlarm(this, payloadObj)
                if (success.isSuccess) {
                        result.success(ScheduleResult(true).toMap())
                    } else {
                        result.success(ScheduleResult(false, "SCHEDULING_FAILED", "Failed to schedule alarm using AlarmManager").toMap())
                    }
                }
                "scheduleStandardWake" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    val notificationId = call.argument<Number>("notificationId")?.toInt() ?: 0
                    val triggerAtMillis = call.argument<Number>("triggerAtMillis")?.toLong() ?: 0L
                    val payload = call.argument<String>("payload") ?: ""
                    val title = call.argument<String>("title")?.ifBlank {
                        getString(R.string.alarm_fallback_title)
                    } ?: getString(R.string.alarm_fallback_title)
                    val body = call.argument<String>("body") ?: ""
                    val deliveryMode = call.argument<String>("deliveryMode") ?: ""
                    val channelId = call.argument<String>("channelId") ?: ""
                    val targetType = call.argument<String>("targetType") ?: ""
                    val targetId = call.argument<String>("targetId") ?: ""
                    val scheduleType = call.argument<String>("scheduleType") ?: ""
                    val occurrenceId = call.argument<String>("occurrenceId") ?: ""
                    val scheduledTriggerMillis = call.argument<Number>("scheduledTriggerMillis")?.toLong()
                        ?: triggerAtMillis
                    val nativeWakeRequestCode = call.argument<Number>("nativeWakeRequestCode")?.toInt()
                        ?: NativeAlarmScheduler.standardWakeRequestCode(ruleId, scheduledTriggerMillis, notificationId)
                    val fallbackNotificationId = call.argument<Number>("fallbackNotificationId")?.toInt()
                        ?: notificationId
                    if (ruleId.isNotEmpty() && notificationId > 0 && triggerAtMillis > 0L && channelId.isNotEmpty()) {
                        val success = NativeAlarmScheduler.scheduleStandardWake(
                            this,
                            ruleId,
                            notificationId,
                            triggerAtMillis,
                            payload,
                            title,
                            body,
                            deliveryMode,
                            channelId,
                            targetType,
                            targetId,
                            scheduleType,
                            occurrenceId,
                            scheduledTriggerMillis,
                            nativeWakeRequestCode,
                            fallbackNotificationId
                        )
                        result.success(success)
                    } else {
                        result.error("INVALID_ARGUMENTS", "ruleId, notificationId, triggerAtMillis, or channelId is invalid", null)
                    }
                }
                "cancelStandardWake" -> {
                    val notificationId = call.argument<Number>("notificationId")?.toInt() ?: 0
                    if (notificationId > 0) {
                        val success = NativeAlarmScheduler.cancelStandardWake(this, notificationId)
                        result.success(success)
                    } else {
                        result.error("INVALID_ARGUMENTS", "notificationId is invalid", null)
                    }
                }
                "cancelStandardWakesForRule" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    val keepNotificationId = call.argument<Int>("keepNotificationId")
                    if (ruleId.isNotEmpty()) {
                        val success = NativeAlarmScheduler.cancelStandardWakesForRule(
                            this,
                            ruleId,
                            keepNotificationId
                        )
                        result.success(success)
                    } else {
                        result.error("INVALID_ARGUMENTS", "ruleId is invalid", null)
                    }
                }
                "cancelStrongAlarm" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    if (ruleId.isNotEmpty()) {
                        val success = NativeAlarmScheduler.cancelStrongAlarm(this, ruleId)
                        result.success(success)
                    } else {
                        result.error("INVALID_ARGUMENTS", "ruleId is invalid", null)
                    }
                }
                "scheduleFullScreenReminder" -> {
                    val reminder = FullScreenReminderPayload(
                        ruleId = call.argument<String>("ruleId") ?: "",
                        occurrenceId = call.argument<String>("occurrenceId") ?: "",
                        notificationId = call.argument<Number>("notificationId")
                            ?.toInt() ?: 0,
                        title = call.argument<String>("title") ?: "",
                        body = call.argument<String>("body") ?: "",
                        triggerAtMillis = call.argument<Number>("triggerAtMillis")
                            ?.toLong() ?: 0L,
                        payload = call.argument<String>("payload") ?: "",
                        deliveryMode = call.argument<String>("deliveryMode") ?: "",
                        dismissLabel = call.argument<String>("dismissLabel")
                            ?: getString(R.string.alarm_action_dismiss),
                        snoozeLabel = call.argument<String>("snoozeLabel")
                            ?: getString(R.string.fullscreen_reminder_snooze),
                        openLabel = call.argument<String>("openLabel")
                            ?: getString(R.string.fullscreen_reminder_open_app),
                        snoozeMinutes = call.argument<Number>("snoozeMinutes")
                            ?.toInt() ?: 10,
                        isReliabilityTest = call.argument<Boolean>("isReliabilityTest")
                            ?: false,
                        windowEndMillis = call.argument<Number>("windowEndMillis")
                            ?.toLong() ?: 0L,
                        localeCode = call.argument<String>("localeCode") ?: ""
                    )
                    if (!reminder.isValid()) {
                        result.success(
                            mapOf(
                                "success" to false,
                                "errorCode" to "INVALID_ARGUMENTS",
                                "errorMessage" to "Invalid full-screen reminder payload"
                            )
                        )
                        return@setMethodCallHandler
                    }
                    val scheduleResult = NativeFullScreenReminderScheduler.schedule(
                        this,
                        reminder
                    )
                    result.success(
                        mapOf(
                            "success" to scheduleResult.isSuccess,
                            "exactAlarmScheduled" to scheduleResult.exactAlarmScheduled,
                            "fallbackScheduled" to scheduleResult.fallbackScheduled,
                            "exactAlarmPermissionAvailable" to
                                scheduleResult.exactAlarmPermissionAvailable,
                            "errorCode" to if (scheduleResult.isSuccess) null
                                else "SCHEDULING_FAILED",
                            "errorMessage" to scheduleResult.failureReason
                        )
                    )
                }
                "cancelFullScreenReminder" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    val keepSnoozed = call.argument<Boolean>("keepSnoozed") == true
                    if (ruleId.isNotBlank()) {
                        result.success(
                            NativeFullScreenReminderScheduler.cancelRule(
                                this,
                                ruleId,
                                keepSnoozed
                            )
                        )
                    } else {
                        result.error("INVALID_ARGUMENTS", "ruleId is invalid", null)
                    }
                }
                "cancelFullScreenReminderOccurrence" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    val occurrenceId = call.argument<String>("occurrenceId") ?: ""
                    if (ruleId.isNotBlank() && occurrenceId.isNotBlank()) {
                        result.success(
                            NativeFullScreenReminderScheduler.cancelOccurrence(
                                this,
                                ruleId,
                                occurrenceId
                            )
                        )
                    } else {
                        result.error(
                            "INVALID_ARGUMENTS",
                            "ruleId or occurrenceId is invalid",
                            null
                        )
                    }
                }
                "getFullScreenReminderDiagnostics" -> {
                    result.success(NativeFullScreenReminderScheduler.diagnostics(this))
                }
                "previewFullScreenReminder" -> {
                    // The app is in the foreground, so the screen can be
                    // started directly: exactly what the reminder shows.
                    val now = System.currentTimeMillis()
                    val preview = FullScreenReminderPayload(
                        ruleId = "full_screen_preview",
                        occurrenceId = "full_screen_preview:$now",
                        notificationId = 1,
                        title = call.argument<String>("title") ?: "",
                        body = call.argument<String>("body") ?: "",
                        triggerAtMillis = now,
                        payload = "",
                        deliveryMode = call.argument<String>("deliveryMode") ?: "",
                        dismissLabel = call.argument<String>("dismissLabel")
                            ?: getString(R.string.alarm_action_dismiss),
                        snoozeLabel = call.argument<String>("snoozeLabel")
                            ?: getString(R.string.fullscreen_reminder_snooze),
                        openLabel = call.argument<String>("openLabel")
                            ?: getString(R.string.fullscreen_reminder_open_app),
                        isPreview = true,
                        localeCode = call.argument<String>("localeCode") ?: ""
                    )
                    if (!preview.isValid()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    val intent = Intent(this, FullScreenReminderActivity::class.java).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        preview.toIntentExtras(this)
                    }
                    result.success(
                        try {
                            startActivity(intent)
                            true
                        } catch (e: Exception) {
                            Log.w("MainActivity", "Full-screen preview failed", e)
                            false
                        }
                    )
                }
                "setDhikrIntervalConfig" -> {
                    result.success(
                        DhikrIntervalScheduler.updateConfig(
                            this,
                            call.argument<String>("config"),
                            call.argument<List<String>>("resumeKinds").orEmpty()
                                .mapNotNull { DhikrIntervalKind.fromId(it) }
                        )
                    )
                }
                "setRoutineSticky" -> {
                    result.success(
                        RoutineStickyScheduler.update(
                            this,
                            call.argument<String>("windows"),
                            call.argument<String>("channelName"),
                            call.argument<String>("channelDescription"),
                            call.argument<String>("support")
                        )
                    )
                }
                "getDhikrIntervalStatus" -> {
                    result.success(
                        mapOf(
                            "nextFire" to DhikrIntervalScheduler.nextFireMillis(this),
                            "paused" to DhikrIntervalScheduler.pausedKindsNow(this).map { it.id },
                            "pausedAt" to DhikrIntervalScheduler.pausedAtMillis(this)
                        )
                    )
                }
                "resumeDhikrIntervalToday" -> {
                    DhikrIntervalScheduler.resume(this)
                    result.success(true)
                }
                "scheduleDhikrIntervalPreview" -> {
                    val delay = call.argument<Number>("delayMillis")?.toLong() ?: 60_000L
                    result.success(DhikrIntervalScheduler.schedulePreview(this, delay))
                }
                "getDhikrIntervalNextFire" -> {
                    result.success(DhikrIntervalScheduler.nextFireMillis(this))
                }
                "previewDhikrIntervalReminder" -> {
                    val config = DhikrIntervalScheduler.config(this)
                    val kind = DhikrIntervalKind.fromId(call.argument<String>("kind"))
                    if (config == null || kind == null) {
                        result.success(false)
                    } else {
                        DhikrIntervalScheduler.postNotification(
                            this,
                            config,
                            listOf(kind),
                            java.time.LocalDate.now(),
                            preview = true
                        )
                        // The app is open, so a full-screen choice is shown
                        // directly (Android would only show a banner now).
                        if (config.rule(kind)?.fullScreen == true) {
                            startActivity(DhikrIntervalScheduler.screenIntent(this, preview = true))
                        }
                        result.success(true)
                    }
                }
                "getFullScreenWakeScreen" -> {
                    result.success(FullScreenReminderSettings.wakeScreen(this))
                }
                "setFullScreenWakeScreen" -> {
                    val value = call.argument<Boolean>("wakeScreen")
                        ?: FullScreenReminderSettings.DEFAULT_WAKE_SCREEN
                    result.success(FullScreenReminderSettings.setWakeScreen(this, value))
                }
                "cancelAllAccountAlarmsForSignOut" -> {
                    result.success(NativeAlarmScheduler.cancelAllAccountAlarmsForSignOut(this))
                }
                "resumeAccountAlarmsForAuthenticatedUser" -> {
                    result.success(NativeAlarmScheduler.resumeAccountAlarmsForAuthenticatedUser(this))
                }
                "cancelStrongAlarmOccurrence" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    val occurrenceId = call.argument<String>("occurrenceId") ?: ""
                    if (ruleId.isNotEmpty() && occurrenceId.isNotEmpty()) {
                        val success = NativeAlarmScheduler.cancelStrongAlarmOccurrence(this, ruleId, occurrenceId)
                        result.success(success)
                    } else {
                        result.error("INVALID_ARGUMENTS", "ruleId or occurrenceId is invalid", null)
                    }
                }
                "dismissStrongAlarm" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    val occurrenceId = call.argument<String>("occurrenceId") ?: ""

                    if (ruleId.isEmpty() || occurrenceId.isEmpty()) {
                        Log.w("MainActivity", "Legacy dismissStrongAlarm rejected: missing ruleId or occurrenceId.")
                        result.error("INVALID_ARGUMENTS", "ruleId and occurrenceId must be provided", null)
                        return@setMethodCallHandler
                    }

                    val keepWindowFlags = call.argument<Boolean>("keepWindowFlags") ?: false
                    val payload = NativeAlarmScheduler.getAlarmDiagnostics(this)
                        .firstOrNull { it["ruleId"] == ruleId && it["occurrenceId"] == occurrenceId }
                        ?.get("payload") as? String
                        ?: ""

                    val activePayload = AlarmForegroundService.activePayload
                    if (activePayload == null ||
                        activePayload.ruleId != ruleId ||
                        activePayload.occurrenceId != occurrenceId
                    ) {
                        Log.w(
                            "MainActivity",
                            "dismissStrongAlarm rejected: active is " +
                                "[${activePayload?.ruleId}/${activePayload?.occurrenceId}], " +
                                "request is [$ruleId/$occurrenceId]."
                        )
                        result.error(
                            "IDENTITY_MISMATCH",
                            "Active payload does not match the request",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    if (activePayload.missionRequired) {
                        Log.w(
                            "MainActivity",
                            "dismissStrongAlarm rejected: mission-required alarms " +
                                "must use completeMissionAndDismiss."
                        )
                        result.error(
                            "INVALID_OPERATION",
                            "Mission-required alarms cannot use this dismiss path.",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    val terminalPersisted = TerminalOccurrenceLedger.create(this)
                        .recordTerminalState(
                            ruleId,
                            occurrenceId,
                            TerminalOccurrenceState.DISMISSED,
                            System.currentTimeMillis()
                        )

                    if (!terminalPersisted) {
                        Log.e(
                            "MainActivity",
                            "Could not persist Mission=None dismiss for " +
                                "[$ruleId/$occurrenceId]. Alarm remains active."
                        )
                        result.error(
                            "PERSISTENCE_FAILED",
                            "Could not persist terminal state.",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    NativeAlarmScheduler.removeAlarmOccurrenceMetadata(
                        this,
                        ruleId,
                        occurrenceId
                    )
                    if (payload.isNotEmpty()) {
                        NativeReminderEventStore.append(
                            this,
                            ruleId,
                            occurrenceId,
                            "DISMISS",
                            payload
                        )
                    }

                    stopService(Intent(this, AlarmForegroundService::class.java))

                    if (!keepWindowFlags) {
                        clearStrongAlarmWindowFlags()
                        channel?.invokeMethod("alarmStopped", null)
                    }

                    result.success(true)
                }
                "snoozeStrongAlarm" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    val occurrenceId = call.argument<String>("occurrenceId") ?: ""
                    if (ruleId.isEmpty() || occurrenceId.isEmpty()) {
                        result.error("INVALID_ARGUMENTS", "ruleId and occurrenceId must be provided", null)
                        return@setMethodCallHandler
                    }

                    val activePayload = AlarmForegroundService.activePayload
                    val activeIdentity = ActiveAlarmIdentity.fromPayload(activePayload)
                    val sessionSnapshot = AlarmMissionSessionCoordinator.getProtectionSnapshot(this)

                    val decision = AlarmActionDecisionHelper.evaluateSnooze(ruleId, occurrenceId, activeIdentity, sessionSnapshot)
                    if (decision != NotificationActionDecision.ALLOW) {
                        Log.w("MainActivity", "Legacy snoozeStrongAlarm rejected: decision was $decision. Active is [${activePayload?.ruleId}/${activePayload?.occurrenceId}], request is [$ruleId/$occurrenceId].")
                        result.success(false)
                        return@setMethodCallHandler
                    }

                    val title = call.argument<String>("title") ?: ""
                    val body = call.argument<String>("body") ?: ""
                    val snoozeMinutes = call.argument<Number>("snoozeMinutes")?.toInt() ?: 5

                    if (activePayload == null) {
                        Log.e("MainActivity", "Cannot snooze: activePayload is null.")
                        result.success(false)
                        return@setMethodCallHandler
                    }

                    val input = NativeAlarmScheduler.SnoozeTransactionInput(
                        currentPayload = activePayload,
                        sessionToken = null,
                        snoozeMinutes = snoozeMinutes
                    )

                    // Scheduler is authoritative for Snooze transitions and creating the new ID
                    val resultObj = NativeAlarmScheduler.snoozeStrongAlarm(
                        this, input
                    )

                    val success = resultObj.status == SnoozeScheduleStatus.SCHEDULED

                    if (success) {
                        if (resultObj.handoff?.nextOccurrenceActivated == true) {
                            val map = mutableMapOf<String, Any>(
                                "ruleId" to (resultObj.handoff.nextPayload?.ruleId ?: ""),
                                "occurrenceId" to (resultObj.handoff.nextPayload?.occurrenceId ?: ""),
                                "state" to "RINGING"
                            )
                            channel?.invokeMethod("strongAlarmMissionStateChanged", map)
                        } else {
                            clearStrongAlarmWindowFlags()
                            channel?.invokeMethod("alarmStopped", null)
                        }

                        val eventPayload = activePayload.payload
                        if (eventPayload.isNotEmpty()) {
                            NativeReminderEventStore.append(
                                this,
                                ruleId,
                                occurrenceId,
                                "SNOOZE",
                                eventPayload,
                                snoozeMinutes = snoozeMinutes,
                                snoozedUntilMillis = System.currentTimeMillis() + snoozeMinutes.toLong() * 60L * 1000L
                            )
                        }
                        AlarmForegroundService.activeInstance?.handleTerminalHandoff(resultObj.handoff)
                              ?: stopService(Intent(this, AlarmForegroundService::class.java))
                    }
                    result.success(success)
                }
                "beginStrongAlarmMission" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    val occurrenceId = call.argument<String>("occurrenceId") ?: ""
                    val sessionToken = call.argument<String>("sessionToken") ?: ""

                    val activePayload = AlarmForegroundService.activePayload
                    if (activePayload == null || activePayload.ruleId != ruleId || activePayload.occurrenceId != occurrenceId) {
                        Log.w("MainActivity", "beginStrongAlarmMission rejected: identity mismatch. Active is [${activePayload?.ruleId}/${activePayload?.occurrenceId}], request is [$ruleId/$occurrenceId].")
                        result.success(mapOf("success" to false, "result" to "IDENTITY_MISMATCH"))
                        return@setMethodCallHandler
                    }

                    val res = AlarmMissionCommandFacade.executeBeginMission(this, ruleId, occurrenceId, sessionToken)
                    if (res == LiveMissionCommandResult.TRANSITIONED || res == LiveMissionCommandResult.ALREADY_IN_STATE) {
                        result.success(mapOf("success" to true, "result" to res.name))
                    } else {
                        result.success(mapOf("success" to false, "result" to res.name))
                    }
                }
                "enterStrongAlarmWakeDua" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    val occurrenceId = call.argument<String>("occurrenceId") ?: ""
                    val sessionToken = call.argument<String>("sessionToken") ?: ""
                    val missionProgress = call.argument<Int>("missionProgress") ?: 0
                    val missionSnapshot = call.argument<String>("missionSnapshot")

                    val activePayload = AlarmForegroundService.activePayload
                    if (activePayload == null || activePayload.ruleId != ruleId || activePayload.occurrenceId != occurrenceId) {
                        Log.w("MainActivity", "enterStrongAlarmWakeDua rejected: identity mismatch. Active is [${activePayload?.ruleId}/${activePayload?.occurrenceId}], request is [$ruleId/$occurrenceId].")
                        result.success(mapOf("success" to false, "result" to "IDENTITY_MISMATCH"))
                        return@setMethodCallHandler
                    }

                    val res = AlarmMissionCommandFacade.executeEnterWakeUpDua(this, ruleId, occurrenceId, sessionToken, missionProgress, missionSnapshot)
                    if (res == LiveMissionCommandResult.TRANSITIONED || res == LiveMissionCommandResult.ALREADY_IN_STATE) {
                        result.success(mapOf("success" to true, "result" to res.name))
                    } else {
                        result.success(mapOf("success" to false, "result" to res.name))
                    }
                }
                "completeStrongAlarmMissionAndDismiss" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    val occurrenceId = call.argument<String>("occurrenceId") ?: ""
                    val sessionToken = call.argument<String>("sessionToken") ?: ""

                    val activePayload = AlarmForegroundService.activePayload
                    if (activePayload == null || activePayload.ruleId != ruleId || activePayload.occurrenceId != occurrenceId) {
                        Log.w("MainActivity", "completeStrongAlarmMissionAndDismiss rejected: identity mismatch. Active is [${activePayload?.ruleId}/${activePayload?.occurrenceId}], request is [$ruleId/$occurrenceId].")
                        result.success(mapOf("success" to false, "result" to "IDENTITY_MISMATCH", "performedCleanup" to false))
                        return@setMethodCallHandler
                    }

                    // 1. Capture exact active payload and encoded metadata
                    val payload = NativeAlarmScheduler.getAlarmDiagnostics(this)
                        .firstOrNull { it["ruleId"] == ruleId && it["occurrenceId"] == occurrenceId }
                        ?.get("payload") as? String
                        ?: ""

                    // 2. Persist DISMISSED transition via facade
                    val res = AlarmMissionCommandFacade.executeCompleteMission(this, ruleId, occurrenceId, sessionToken)

                    if (res.status == LiveMissionCommandResult.TRANSITIONED) {
                        // 4. Append exactly one final event using the captured payload
                        if (payload.isNotEmpty()) {
                            NativeReminderEventStore.append(this, ruleId, occurrenceId, "DISMISS", payload)
                        }

                        // 5. Remove exact occurrence metadata
                        NativeAlarmScheduler.removeAlarmOccurrenceMetadata(this, ruleId, occurrenceId)

                        // 6. Preserve the next queued alarm's UI and lock-screen state.
                        val nextHandoff = res.handoff
                        if (nextHandoff?.nextOccurrenceActivated == true &&
                            nextHandoff.nextPayload != null
                        ) {
                            channel?.invokeMethod(
                                "strongAlarmMissionStateChanged",
                                mapOf(
                                    "ruleId" to nextHandoff.nextPayload.ruleId,
                                    "occurrenceId" to nextHandoff.nextPayload.occurrenceId,
                                    "state" to "RINGING"
                                )
                            )
                        } else {
                            clearStrongAlarmWindowFlags()
                            channel?.invokeMethod("alarmStopped", null)
                        }

                        result.success(mapOf("success" to true, "result" to res.status.name, "performedCleanup" to true))
                    } else if (res.status == LiveMissionCommandResult.ALREADY_IN_STATE) {
                        result.success(mapOf("success" to true, "result" to res.status.name, "performedCleanup" to false))
                    } else {
                        result.success(mapOf("success" to false, "result" to res.status.name, "performedCleanup" to false))
                    }
                }
                "recordStrongAlarmMissionActivity" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    val occurrenceId = call.argument<String>("occurrenceId") ?: ""
                    val sessionToken = call.argument<String>("sessionToken") ?: ""
                    val missionPhaseStr = call.argument<String>("missionPhase") ?: ""
                    val missionProgress = call.argument<Int>("missionProgress") ?: 0
                    val missionSnapshot = call.argument<String>("missionSnapshot")

                    val missionPhase = try {
                        MissionPhase.valueOf(missionPhaseStr)
                    } catch (e: IllegalArgumentException) {
                        result.success(mapOf("success" to false, "result" to "INVALID_STATE"))
                        return@setMethodCallHandler
                    }

                    val res = AlarmMissionCommandFacade.executeRecordMissionActivity(
                        this, ruleId, occurrenceId, sessionToken, missionPhase, missionProgress, missionSnapshot
                    )

                    if (res.result == MissionActivityResult.RECORDED && res.updatedSession != null) {
                        result.success(StrongAlarmMissionActivityResponseMapper.success(res.result, res.updatedSession.toSnapshot()))
                    } else if (res.result == MissionActivityResult.RECORDED) {
                        result.success(mapOf("success" to false, "result" to "CONSISTENCY_FAILURE"))
                    } else {
                        result.success(mapOf("success" to false, "result" to res.result.name))
                    }
                }
                "strongAlarmMissionUiVisible" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    val occurrenceId = call.argument<String>("occurrenceId") ?: ""
                    val sessionToken = call.argument<String>("sessionToken") ?: ""
                    val missionPhaseStr = call.argument<String>("missionPhase") ?: ""
                    val missionPhase = try { MissionPhase.valueOf(missionPhaseStr) } catch (e: Exception) { null }

                    if (missionPhase != null) {
                        AlarmMissionCommandFacade.executeMissionUiVisible(
                            this, ruleId, occurrenceId, sessionToken, missionPhase
                        )
                    }
                    result.success(true)
                }
                "strongAlarmMissionUiHidden" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    val occurrenceId = call.argument<String>("occurrenceId") ?: ""
                    val sessionToken = call.argument<String>("sessionToken") ?: ""
                    val missionPhaseStr = call.argument<String>("missionPhase") ?: ""
                    val missionPhase = try { MissionPhase.valueOf(missionPhaseStr) } catch (e: Exception) { null }

                    if (missionPhase != null) {
                        AlarmMissionCommandFacade.executeMissionUiHidden(
                            this, ruleId, occurrenceId, sessionToken, missionPhase
                        )
                    }
                    result.success(true)
                }
                "isNativeAlarmRunning" -> {
                    result.success(AlarmForegroundService.isRinging)
                }
                "getActiveAlarmRuleId" -> {
                    result.success(AlarmForegroundService.activeRuleId)
                }
                "getActiveStrongAlarmPayload" -> {
                    val activePayload = AlarmForegroundService.activePayload
                    if (AlarmForegroundService.isRinging && activePayload != null) {
                        result.success(activePayload.toFlutterTriggerMap())
                    } else {
                        result.success(null)
                    }
                }
                "getActiveStrongAlarmSession" -> {
                    result.success(AlarmMissionSessionCoordinator.getActiveSessionMap(this))
                }
                "getPendingActions" -> {
                    val prefs = getSharedPreferences("iam_native_alarms_prefs", Context.MODE_PRIVATE)
                    result.success(prefs.getString("pending_actions", "") ?: "")
                }
                "clearPendingActions" -> {
                    val prefs = getSharedPreferences("iam_native_alarms_prefs", Context.MODE_PRIVATE)
                    val acknowledged = call.argument<String>("pending") ?: ""
                    val current = prefs.getString("pending_actions", "") ?: ""
                    val remaining = NativeReminderEventStore.remainingAfterAcknowledged(
                        current,
                        acknowledged
                    )
                    prefs.edit().putString("pending_actions", remaining).apply()
                    result.success(true)
                }
                "peekPendingNativeActions" -> {
                    if (isDebuggableBuild()) {
                        val prefs = getSharedPreferences("iam_native_alarms_prefs", Context.MODE_PRIVATE)
                        result.success(prefs.getString("pending_actions", "") ?: "")
                    } else {
                        result.notImplemented()
                    }
                }
                "getNativeAlarmDiagnostics" -> {
                    if (isDebuggableBuild()) {
                        result.success(NativeAlarmScheduler.getAlarmDiagnostics(this))
                    } else {
                        result.notImplemented()
                    }
                }
                "getStandardWakeDiagnostics" -> {
                    if (isDebuggableBuild()) {
                        result.success(NativeAlarmScheduler.getStandardWakeDiagnostics(this))
                    } else {
                        result.notImplemented()
                    }
                }
                "getReminderReliabilityStatus" -> {
                    result.success(getReminderReliabilityStatus())
                }
                "getAlarmGuardStatus" -> {
                    result.success(alarmGuardStatus())
                }
                "setAlarmGuardEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    AlarmGuardSettings.setEnabled(this, enabled)
                    if (!enabled) AlarmGuardDeviceAdminReceiver.remove(this)
                    result.success(alarmGuardStatus())
                }
                "openAlarmGuardAccessibilitySettings" -> {
                    result.success(
                        tryStart(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                    )
                }
                "requestAlarmGuardDeviceAdmin" -> {
                    result.success(
                        tryStart(AlarmGuardDeviceAdminReceiver.requestIntent(this))
                    )
                }
                "removeAlarmGuardDeviceAdmin" -> {
                    AlarmGuardDeviceAdminReceiver.remove(this)
                    result.success(alarmGuardStatus())
                }
                "openAppNotificationSettings" -> {
                    result.success(openAppNotificationSettings())
                }
                "openStrongAlarmChannelSettings" -> {
                    result.success(openNotificationChannelSettings(AlarmForegroundService.CHANNEL_ID))
                }
                "openNotificationChannelSettings" -> {
                    val channelId = call.argument<String>("channelId") ?: AlarmForegroundService.CHANNEL_ID
                    result.success(openNotificationChannelSettings(channelId))
                }
                "requestIgnoreBatteryOptimizations" -> {
                    result.success(requestIgnoreBatteryOptimizations(call.argument<String>("hint")))
                }
                "scheduleReliabilityTestAlarm" -> {
                    val title = call.argument<String>("title") ?: getString(R.string.alarm_reliability_test_title)
                    val body = call.argument<String>("body") ?: getString(R.string.alarm_reliability_test_body)
                    val dismissLabel = call.argument<String>("dismissLabel") ?: getString(R.string.alarm_action_dismiss)
                    val snoozeLabel = call.argument<String>("snoozeLabel") ?: getString(R.string.alarm_action_snooze)
                    val occurrenceId = call.argument<String>("occurrenceId") ?: RELIABILITY_TEST_ALARM_ID
                    val triggerAtMillis = System.currentTimeMillis() + 30_000L
                    val payloadObj = StrongAlarmPayload(
                        ruleId = RELIABILITY_TEST_ALARM_ID,
                        occurrenceId = occurrenceId,
                        title = title,
                        body = body,
                        triggerAtMillis = triggerAtMillis,
                        payload = "reminder_reliability_test",
                        dismissLabel = dismissLabel,
                        snoozeLabel = snoozeLabel,
                        snoozeMinutes = 5,
                        tone = "default",
                        missionRequired = false,
                        missionType = null,
                        missionTarget = null,
                        missionDhikrText = null,
                        missionInactivityTimeoutSeconds = 30,
                        snoozeAllowed = true,
                        maxSnoozeCount = 2
                    )
                    val schedRes = NativeAlarmScheduler.scheduleStrongAlarm(this, payloadObj)
                    val map = mapOf(
                        "exactAlarmScheduled" to schedRes.exactAlarmScheduled,
                        "fallbackScheduled" to schedRes.fallbackScheduled,
                        "exactAlarmPermissionAvailable" to schedRes.exactAlarmPermissionAvailable,
                        "failureReason" to schedRes.failureReason,
                        "isSuccess" to schedRes.isSuccess
                    )
                    result.success(map)
                }
                "cancelReliabilityTestAlarm" -> {
                    val occurrenceId = call.argument<String>("occurrenceId")
                    val serviceIntent = Intent(this, AlarmForegroundService::class.java)
                    stopService(serviceIntent)
                    clearStrongAlarmWindowFlags()
                    channel?.invokeMethod("alarmStopped", null)

                    val cancelSuccess = if (occurrenceId != null && occurrenceId.isNotEmpty()) {
                        NativeAlarmScheduler.cancelStrongAlarmOccurrence(this, RELIABILITY_TEST_ALARM_ID, occurrenceId)
                    } else {
                        NativeAlarmScheduler.cancelStrongAlarm(this, RELIABILITY_TEST_ALARM_ID)
                    }
                    result.success(cancelSuccess)
                }
                "canUseFullScreenIntent" -> {
                    result.success(canUseFullScreenIntent())
                }
                "openFullScreenIntentSettings" -> {
                    result.success(openFullScreenIntentSettings())
                }
                "canScheduleExactAlarms" -> {
                    result.success(canScheduleExactAlarms())
                }
                "openExactAlarmSettings" -> {
                    result.success(openExactAlarmSettings())
                }
                "isAlarmChannelHighImportance" -> {
                    result.success(isAlarmChannelHighImportance())
                }
                "openAlarmNotificationChannelSettings" -> {
                    result.success(openAlarmNotificationChannelSettings())
                }
                "isIgnoringBatteryOptimizations" -> {
                    result.success(isIgnoringBatteryOptimizations())
                }
                "openBatteryOptimizationSettings" -> {
                    result.success(openBatteryOptimizationSettings(call.argument<String>("hint")))
                }
                "getDeviceManufacturer" -> {
                    result.success(Build.MANUFACTURER ?: "")
                }
                "canOpenManufacturerAutoStartSettings" -> {
                    result.success(knownManufacturerComponents().isNotEmpty())
                }
                "openManufacturerAutoStartSettings" -> {
                    result.success(openManufacturerAutoStartSettings())
                }
                "canOpenManufacturerOtherPermissionsSettings" -> {
                    result.success(knownManufacturerOtherPermissionsComponents().isNotEmpty())
                }
                "openManufacturerOtherPermissionsSettings" -> {
                    result.success(openManufacturerOtherPermissionsSettings())
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

        MethodChannel(binaryMessenger, WIDGET_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "schedulePrayerWidgetRefreshes" -> {
                    val values = call.argument<List<Number>>("transitionTimesMillis")
                        ?: emptyList()
                    PrayerWidgetRefreshScheduler.scheduleRefreshes(
                        this,
                        values.map { it.toLong() }
                    )
                    result.success(true)
                }
                "cancelPrayerWidgetRefreshes" -> {
                    PrayerWidgetRefreshScheduler.cancelRefreshes(this)
                    result.success(true)
                }
                "scheduleHomeWidgetMidnightRefresh" -> {
                    PrayerWidgetRefreshScheduler.scheduleMidnightRefresh(this)
                    result.success(true)
                }
                "cancelAllHomeWidgetRefreshes" -> {
                    PrayerWidgetRefreshScheduler.cancelAllRefreshes(this)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        // If an alarm is already running, notify Flutter immediately
        val activeRuleId = AlarmForegroundService.activeRuleId ?: ""
        if (activeRuleId.isNotEmpty() && AlarmForegroundService.isRinging) {
            val payload = AlarmForegroundService.activePayload
            if (payload != null) {
                notifyAlarmTriggered(payload)
            } else {
                notifyAlarmTriggeredLegacy(activeRuleId, 0L)
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        super.cleanUpFlutterEngine(flutterEngine)
        activeChannel = null
    }

    private fun isDebuggableBuild(): Boolean {
        return (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
    }

    private fun getReminderReliabilityStatus(): Map<String, Any?> {
        val gentle = getNotificationChannelHealth(CHANNEL_GENTLE)
        val prayer = getNotificationChannelHealth(CHANNEL_PRAYER)
        val azkar = getNotificationChannelHealth(CHANNEL_AZKAR)
        val jamaah = getNotificationChannelHealth(CHANNEL_JAMAAH)
        val silent = getSilentNotificationChannelHealth()
        val strongAlarmFallback = getNotificationChannelHealth(CHANNEL_STRONG_ALARM_FALLBACK)

        val status = mutableMapOf<String, Any?>(
            "notificationsAllowed" to areAppNotificationsAllowed(),
            "exactAlarmAllowed" to canScheduleExactAlarms(),
            "fullScreenIntentLikelyAllowed" to canUseFullScreenIntent(),
            "batteryOptimizationIgnored" to isIgnoringBatteryOptimizations(),
            "strongAlarmChannelEnabled" to isNotificationChannelEnabled(
                AlarmForegroundService.CHANNEL_ID,
                NotificationManager.IMPORTANCE_HIGH
            ),
            "gentleChannelEnabled" to gentle.isHealthy,
            "silentChannelEnabled" to silent.isSilentHealthy,
            "doNotDisturbMayBlock" to doNotDisturbMayBlock(),
            "nativeAlarmBridgeAvailable" to true,
            "manufacturer" to (Build.MANUFACTURER ?: ""),
            "canOpenManufacturerSettings" to knownManufacturerComponents().isNotEmpty()
        )
        status.putAll(gentle.toMap("gentle"))
        status.putAll(prayer.toMap("prayer"))
        status.putAll(azkar.toMap("azkar"))
        status.putAll(jamaah.toMap("jamaah"))
        status.putAll(silent.toMap("silent"))
        status.putAll(strongAlarmFallback.toMap("strongAlarmFallback"))
        return status
    }

    private fun areAppNotificationsAllowed(): Boolean {
        val appEnabled = try {
            NotificationManagerCompat.from(this).areNotificationsEnabled()
        } catch (e: Exception) {
            Log.w("MainActivity", "Unable to check app notification state", e)
            true
        }

        val postNotificationsAllowed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }

        return appEnabled && postNotificationsAllowed
    }

    private fun isNotificationChannelEnabled(
        channelId: String,
        minimumImportance: Int = NotificationManager.IMPORTANCE_LOW
    ): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return areAppNotificationsAllowed()
        }

        return try {
            val manager = getSystemService(NotificationManager::class.java)
            val channel = manager.getNotificationChannel(channelId)
            channel != null && channel.importance >= minimumImportance
        } catch (e: Exception) {
            Log.w("MainActivity", "Unable to check notification channel $channelId", e)
            false
        }
    }

    private fun getNotificationChannelHealth(channelId: String): NotificationChannelHealth {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            val enabled = areAppNotificationsAllowed()
            return NotificationChannelHealth(
                exists = enabled,
                importanceOk = enabled,
                hasSound = enabled,
                vibrationOk = enabled
            )
        }

        return try {
            val manager = getSystemService(NotificationManager::class.java)
            val channel = manager.getNotificationChannel(channelId)
            NotificationChannelHealth(
                exists = channel != null,
                importanceOk = channel != null &&
                    channel.importance >= NotificationManager.IMPORTANCE_DEFAULT,
                hasSound = channel?.sound != null,
                vibrationOk = channel?.shouldVibrate() == true
            )
        } catch (e: Exception) {
            Log.w("MainActivity", "Unable to inspect notification channel $channelId", e)
            NotificationChannelHealth.unhealthy()
        }
    }

    private fun getSilentNotificationChannelHealth(): NotificationChannelHealth {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            val enabled = areAppNotificationsAllowed()
            return NotificationChannelHealth(
                exists = enabled,
                importanceOk = enabled,
                hasSound = false,
                vibrationOk = enabled
            )
        }

        return try {
            val manager = getSystemService(NotificationManager::class.java)
            val channel = manager.getNotificationChannel(CHANNEL_SILENT)
            NotificationChannelHealth(
                exists = channel != null,
                importanceOk = channel != null &&
                    channel.importance >= NotificationManager.IMPORTANCE_DEFAULT,
                hasSound = channel?.sound != null,
                vibrationOk = channel?.shouldVibrate() == true
            )
        } catch (e: Exception) {
            Log.w("MainActivity", "Unable to inspect silent notification channel", e)
            NotificationChannelHealth.unhealthy()
        }
    }

    private fun doNotDisturbMayBlock(): Boolean? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return null
        return try {
            val manager = getSystemService(NotificationManager::class.java)
            manager.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL
        } catch (e: Exception) {
            Log.w("MainActivity", "Unable to check DND state", e)
            null
        }
    }

    private fun alarmGuardStatus(): Map<String, Any> = mapOf(
        "enabled" to AlarmGuardSettings.isEnabled(this),
        "accessibility" to AlarmGuardSettings.isAccessibilityServiceOn(this),
        "deviceAdmin" to AlarmGuardDeviceAdminReceiver.isActive(this),
        "active" to AlarmGuardSettings.isGuardActiveNow(this)
    )

    private fun tryStart(intent: Intent): Boolean = try {
        startActivity(intent)
        true
    } catch (e: Exception) {
        Log.w("MainActivity", "Could not open ${intent.action}", e)
        false
    }

    /** Strict alarm protection: the volume keys do nothing while a mission rings. */
    override fun dispatchKeyEvent(event: android.view.KeyEvent): Boolean {
        val code = event.keyCode
        if ((code == android.view.KeyEvent.KEYCODE_VOLUME_DOWN ||
                code == android.view.KeyEvent.KEYCODE_VOLUME_UP ||
                code == android.view.KeyEvent.KEYCODE_VOLUME_MUTE) &&
            AlarmGuardSettings.isGuardActiveNow(this)
        ) {
            return true
        }
        return super.dispatchKeyEvent(event)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        if (isStrongAlarmIntent(intent)) {
            applyStrongAlarmWindowFlags()
        }
        super.onCreate(savedInstanceState)
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (isStrongAlarmIntent(intent)) {
            applyStrongAlarmWindowFlags()
        }
        handleIntent(intent)
    }



    private fun canUseFullScreenIntent(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            return true
        }

        return try {
            getSystemService(NotificationManager::class.java).canUseFullScreenIntent()
        } catch (e: Exception) {
            Log.w("MainActivity", "Unable to check full-screen intent access", e)
            false
        }
    }

    private fun canScheduleExactAlarms(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            return true
        }

        return try {
            val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarmManager.canScheduleExactAlarms()
        } catch (e: Exception) {
            Log.w("MainActivity", "Unable to check exact alarm access", e)
            false
        }
    }

    private fun openExactAlarmSettings(): Boolean {
        return try {
            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                    data = Uri.parse("package:$packageName")
                }
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.parse("package:$packageName")
                }
            }
            startActivity(intent)
            true
        } catch (e: Exception) {
            Log.w("MainActivity", "Unable to open exact alarm settings", e)
            openAppDetailsSettings()
        }
    }

    private fun openFullScreenIntentSettings(): Boolean {
        return try {
            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT).apply {
                    data = Uri.parse("package:$packageName")
                }
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.parse("package:$packageName")
                }
            }
            startActivity(intent)
            true
        } catch (e: Exception) {
            Log.w("MainActivity", "Unable to open full-screen intent settings", e)
            openAppDetailsSettings()
        }
    }

    private fun isAlarmChannelHighImportance(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return true
        }

        return isNotificationChannelEnabled(
            AlarmForegroundService.CHANNEL_ID,
            NotificationManager.IMPORTANCE_HIGH
        )
    }

    private fun openAlarmNotificationChannelSettings(): Boolean {
        return openNotificationChannelSettings(AlarmForegroundService.CHANNEL_ID)
    }

    private fun openNotificationChannelSettings(channelId: String): Boolean {
        return try {
            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    putExtra(Settings.EXTRA_CHANNEL_ID, channelId)
                }
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.parse("package:$packageName")
                }
            }
            startActivity(intent)
            true
        } catch (e: Exception) {
            Log.w("MainActivity", "Unable to open channel settings for $channelId", e)
            openAppNotificationSettings()
        }
    }

    private fun openAppNotificationSettings(): Boolean {
        return try {
            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                }
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.parse("package:$packageName")
                }
            }
            startActivity(intent)
            true
        } catch (e: Exception) {
            Log.w("MainActivity", "Unable to open app notification settings", e)
            openAppDetailsSettings()
        }
    }

    private fun isIgnoringBatteryOptimizations(): Boolean {
        return try {
            val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
            powerManager.isIgnoringBatteryOptimizations(packageName)
        } catch (e: Exception) {
            Log.w("MainActivity", "Unable to check battery optimization state", e)
            false
        }
    }

    private fun openBatteryOptimizationSettings(hint: String?): Boolean {
        return requestIgnoreBatteryOptimizations(hint)
    }

    /** [hint] is the app-language note from Dart; none is shown without it. */
    private fun requestIgnoreBatteryOptimizations(hint: String?): Boolean {
        return try {
            if (!hint.isNullOrBlank()) {
                android.widget.Toast.makeText(
                    this,
                    hint,
                    android.widget.Toast.LENGTH_LONG
                ).show()
            }

            try {
                startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
            } catch (e: Exception) {
                openAppDetailsSettings()
            }
            true
        } catch (e: Exception) {
            Log.w("MainActivity", "Unable to open battery optimization settings", e)
            openAppDetailsSettings()
            true
        }
    }

    private fun openManufacturerAutoStartSettings(): Boolean {
        for (component in knownManufacturerComponents()) {
            try {
                val intent = Intent().apply {
                    component?.let { this.component = it }
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    putExtra("extra_pkgname", packageName)
                }
                startActivity(intent)
                return true
            } catch (e: Exception) {
                Log.w("MainActivity", "Manufacturer settings intent failed: $component", e)
            }
        }

        return openAppDetailsSettings()
    }

    private fun knownManufacturerComponents(): List<ComponentName> {
        val manufacturer = (Build.MANUFACTURER ?: "").lowercase()
        return when {
            manufacturer.contains("xiaomi") ||
                manufacturer.contains("redmi") ||
                manufacturer.contains("poco") -> listOf(
                ComponentName("com.miui.securitycenter", "com.miui.permcenter.autostart.AutoStartManagementActivity"),
                ComponentName("com.miui.securitycenter", "com.miui.powercenter.PowerSettings")
            )
            manufacturer.contains("oppo") ||
                manufacturer.contains("realme") ||
                manufacturer.contains("oneplus") -> listOf(
                ComponentName("com.coloros.safecenter", "com.coloros.safecenter.permission.startup.StartupAppListActivity"),
                ComponentName("com.oppo.safe", "com.oppo.safe.permission.startup.StartupAppListActivity"),
                ComponentName("com.oneplus.security", "com.oneplus.security.chainlaunch.view.ChainLaunchAppListActivity")
            )
            manufacturer.contains("vivo") ||
                manufacturer.contains("iqoo") -> listOf(
                ComponentName("com.iqoo.secure", "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity"),
                ComponentName("com.vivo.permissionmanager", "com.vivo.permissionmanager.activity.BgStartUpManagerActivity")
            )
            manufacturer.contains("samsung") -> listOf(
                ComponentName("com.samsung.android.lool", "com.samsung.android.sm.ui.battery.BatteryActivity"),
                ComponentName("com.samsung.android.sm", "com.samsung.android.sm.ui.battery.BatteryActivity")
            )
            manufacturer.contains("huawei") ||
                manufacturer.contains("honor") -> listOf(
                ComponentName("com.huawei.systemmanager", "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity"),
                ComponentName("com.huawei.systemmanager", "com.huawei.systemmanager.optimize.process.ProtectActivity")
            )
            manufacturer.contains("tecno") ||
                manufacturer.contains("infinix") ||
                manufacturer.contains("itel") -> listOf(
                ComponentName("com.transsion.phonemanager", "com.itel.autobootmanager.activity.AutoBootMgrActivity"),
                ComponentName("com.transsion.phonemanager", "com.transsion.phonemanager.autostart.AutoStartActivity")
            )
            else -> emptyList()
        }
    }

    private fun openManufacturerOtherPermissionsSettings(): Boolean {
        for (component in knownManufacturerOtherPermissionsComponents()) {
            try {
                val intent = Intent().apply {
                    component?.let { this.component = it }
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    putExtra("extra_pkgname", packageName)
                }
                startActivity(intent)
                return true
            } catch (e: Exception) {
                Log.w("MainActivity", "Manufacturer other permissions intent failed: $component", e)
            }
        }
        return openAppDetailsSettings()
    }

    private fun knownManufacturerOtherPermissionsComponents(): List<ComponentName> {
        val manufacturer = (Build.MANUFACTURER ?: "").lowercase()
        return when {
            manufacturer.contains("xiaomi") ||
                manufacturer.contains("redmi") ||
                manufacturer.contains("poco") -> listOf(
                ComponentName("com.miui.securitycenter", "com.miui.permcenter.permissions.PermissionsEditorActivity")
            )
            else -> emptyList()
        }
    }

    private fun openAppDetailsSettings(): Boolean {
        return try {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:$packageName")
            }
            startActivity(intent)
            true
        } catch (e: Exception) {
            Log.w("MainActivity", "Unable to open app details settings", e)
            false
        }
    }

    private fun handleIntent(intent: Intent?) {
        if (intent == null) return
        val ruleId = intent.getStringExtra("ruleId") ?: ""
        if (ruleId.isNotEmpty() && isStrongAlarmIntent(intent)) {
            applyStrongAlarmWindowFlags()
            val payloadObj = StrongAlarmPayload.fromIntent(
                intent,
                getString(R.string.alarm_fallback_title),
                getString(R.string.alarm_action_dismiss),
                getString(R.string.alarm_action_snooze)
            )
            notifyAlarmTriggered(payloadObj)
        }
    }

    private fun isStrongAlarmIntent(intent: Intent?): Boolean {
        if (intent == null) return false
        return intent.getBooleanExtra("isStrongAlarm", false) ||
            intent.getStringExtra("deliveryMode") == "strong_alarm"
    }

    private fun applyStrongAlarmWindowFlags() {
        strongAlarmWindowFlagsApplied = true
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            )
        }
    }

    private fun clearStrongAlarmWindowFlags() {
        strongAlarmWindowFlagsApplied = false
        if (!quranKeepScreenOn) {
            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(false)
            setTurnScreenOn(false)
        } else {
            @Suppress("DEPRECATION")
            window.clearFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            )
        }
    }

    private fun notifyAlarmTriggered(payloadObj: StrongAlarmPayload) {
        channel?.invokeMethod("alarmTriggered", payloadObj.toFlutterTriggerMap())
    }

    private fun notifyAlarmTriggeredLegacy(ruleId: String, triggerAtMillis: Long = 0L) {
        channel?.invokeMethod(
            "alarmTriggered",
            mapOf(
                "ruleId" to ruleId,
                "deliveryMode" to "strong_alarm",
                "isStrongAlarm" to true,
                "triggerAtMillis" to triggerAtMillis
            )
        )
    }

    companion object {
        var activeChannel: MethodChannel? = null
    }
}

private data class NotificationChannelHealth(
    val exists: Boolean,
    val importanceOk: Boolean,
    val hasSound: Boolean,
    val vibrationOk: Boolean
) {
    val isHealthy: Boolean
        get() = exists && importanceOk && hasSound && vibrationOk

    val isSilentHealthy: Boolean
        get() = exists && importanceOk && !hasSound && vibrationOk

    fun toMap(prefix: String): Map<String, Boolean> {
        return mapOf(
            "${prefix}ChannelExists" to exists,
            "${prefix}ChannelImportanceOk" to importanceOk,
            "${prefix}ChannelHasSound" to hasSound,
            "${prefix}ChannelVibrationOk" to vibrationOk
        )
    }

    companion object {

        fun unhealthy() = NotificationChannelHealth(
            exists = false,
            importanceOk = false,
            hasSound = false,
            vibrationOk = false
        )
    }
}
