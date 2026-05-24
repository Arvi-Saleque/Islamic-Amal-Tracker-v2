package com.amaltracker.app

import android.content.Context
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "iam/native_alarm"
    private var channel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val binaryMessenger = flutterEngine.dartExecutor.binaryMessenger
        channel = MethodChannel(binaryMessenger, CHANNEL)
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "scheduleStrongAlarm" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    val title = call.argument<String>("title") ?: ""
                    val body = call.argument<String>("body") ?: ""
                    val triggerAtMillis = call.argument<Number>("triggerAtMillis")?.toLong() ?: 0L
                    val payload = call.argument<String>("payload") ?: ""
                    val dismissLabel = call.argument<String>("dismissLabel") ?: "Dismiss"
                    val snoozeLabel = call.argument<String>("snoozeLabel") ?: "Snooze"
                    if (ruleId.isNotEmpty() && triggerAtMillis > 0L) {
                        val success = NativeAlarmScheduler.scheduleStrongAlarm(
                            this, ruleId, title, body, triggerAtMillis, payload, dismissLabel, snoozeLabel
                        )
                        result.success(success)
                    } else {
                        result.error("INVALID_ARGUMENTS", "ruleId or triggerAtMillis is invalid", null)
                    }
                }
                "cancelStrongAlarm" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    if (ruleId.isNotEmpty()) {
                        NativeAlarmScheduler.cancelStrongAlarm(this, ruleId)
                        
                        // Also check for any dated versions in active_alarm_ids and cancel them
                        val prefs = getSharedPreferences("iam_native_alarms_prefs", Context.MODE_PRIVATE)
                        val activeIds = prefs.getStringSet("active_alarm_ids", null)
                        if (activeIds != null) {
                            val toCancel = ArrayList<String>()
                            for (id in activeIds) {
                                if (id == ruleId || id.startsWith(ruleId + "_")) {
                                    toCancel.add(id)
                                }
                            }
                            for (id in toCancel) {
                                NativeAlarmScheduler.cancelStrongAlarm(this, id)
                            }
                        }
                        result.success(true)
                    } else {
                        result.error("INVALID_ARGUMENTS", "ruleId is invalid", null)
                    }
                }
                "dismissStrongAlarm" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    val serviceIntent = Intent(this, AlarmForegroundService::class.java)
                    stopService(serviceIntent)
                    channel?.invokeMethod("alarmStopped", null)
                    if (ruleId.isNotEmpty()) {
                        NativeAlarmScheduler.removeAlarmMetadata(this, ruleId)
                        val active = AlarmForegroundService.activeRuleId ?: ""
                        if (active == ruleId || active.startsWith(ruleId + "_")) {
                            NativeAlarmScheduler.removeAlarmMetadata(this, active)
                        }
                    }
                    result.success(true)
                }
                "snoozeStrongAlarm" -> {
                    val ruleId = call.argument<String>("ruleId") ?: ""
                    val title = call.argument<String>("title") ?: ""
                    val body = call.argument<String>("body") ?: ""
                    val snoozeMinutes = call.argument<Number>("snoozeMinutes")?.toInt() ?: 5
                    val payload = call.argument<String>("payload") ?: ""
                    val dismissLabel = call.argument<String>("dismissLabel") ?: "Dismiss"
                    val snoozeLabel = call.argument<String>("snoozeLabel") ?: "Snooze"
                    
                    val serviceIntent = Intent(this, AlarmForegroundService::class.java)
                    stopService(serviceIntent)
                    channel?.invokeMethod("alarmStopped", null)
                    
                    if (ruleId.isNotEmpty()) {
                        val success = NativeAlarmScheduler.snoozeStrongAlarm(
                            this, ruleId, title, body, snoozeMinutes, payload, dismissLabel, snoozeLabel
                        )
                        result.success(success)
                    } else {
                        result.error("INVALID_ARGUMENTS", "ruleId is invalid", null)
                    }
                }
                "isNativeAlarmRunning" -> {
                    result.success(AlarmForegroundService.isRinging)
                }
                "getActiveAlarmRuleId" -> {
                    result.success(AlarmForegroundService.activeRuleId)
                }
                "getPendingActions" -> {
                    val prefs = getSharedPreferences("iam_native_alarms_prefs", Context.MODE_PRIVATE)
                    val pendingStr = prefs.getString("pending_actions", "") ?: ""
                    prefs.edit().putString("pending_actions", "").apply()
                    result.success(pendingStr)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

        // If an alarm is already running, notify Flutter immediately
        val activeRuleId = AlarmForegroundService.activeRuleId ?: ""
        if (activeRuleId.isNotEmpty() && AlarmForegroundService.isRinging) {
            channel?.invokeMethod("alarmTriggered", activeRuleId)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    private fun handleIntent(intent: Intent?) {
        if (intent == null) return
        val ruleId = intent.getStringExtra("ruleId") ?: ""
        if (ruleId.isNotEmpty()) {
            AlarmForegroundService.activeRuleId = ruleId
            AlarmForegroundService.isRinging = true
            channel?.invokeMethod("alarmTriggered", ruleId)
        }
    }
}
