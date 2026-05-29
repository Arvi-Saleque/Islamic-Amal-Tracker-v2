package com.amaltracker.app

import android.app.AlarmManager
import android.app.KeyguardManager
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.util.Log
import android.view.WindowManager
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
                    val snoozeMinutes = call.argument<Number>("snoozeMinutes")?.toInt() ?: 5
                    if (ruleId.isNotEmpty() && triggerAtMillis > 0L) {
                        val success = NativeAlarmScheduler.scheduleStrongAlarm(
                            this, ruleId, title, body, triggerAtMillis, payload, dismissLabel, snoozeLabel, snoozeMinutes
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
                    result.success(openBatteryOptimizationSettings())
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
        applyAlarmWindowFlags()
        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        applyAlarmWindowFlags()
        handleIntent(intent)
    }

    private fun applyAlarmWindowFlags() {
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
            try {
                val keyguardManager = getSystemService(KeyguardManager::class.java)
                keyguardManager.requestDismissKeyguard(this, null)
            } catch (e: Exception) {
                Log.w("MainActivity", "Unable to request keyguard dismissal", e)
            }
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD
            )
        }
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

        return try {
            val manager = getSystemService(NotificationManager::class.java)
            val channel = manager.getNotificationChannel(AlarmForegroundService.CHANNEL_ID)
            channel == null || channel.importance >= NotificationManager.IMPORTANCE_HIGH
        } catch (e: Exception) {
            Log.w("MainActivity", "Unable to check alarm notification channel", e)
            false
        }
    }

    private fun openAlarmNotificationChannelSettings(): Boolean {
        return try {
            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                    putExtra(Settings.EXTRA_CHANNEL_ID, AlarmForegroundService.CHANNEL_ID)
                }
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.parse("package:$packageName")
                }
            }
            startActivity(intent)
            true
        } catch (e: Exception) {
            Log.w("MainActivity", "Unable to open alarm channel settings", e)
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

    private fun openBatteryOptimizationSettings(): Boolean {
        return try {
            val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                data = Uri.parse("package:$packageName")
            }
            startActivity(intent)
            true
        } catch (e: Exception) {
            Log.w("MainActivity", "Unable to open app battery optimization request", e)
            try {
                startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                true
            } catch (t: Throwable) {
                Log.w("MainActivity", "Unable to open battery optimization settings", t)
                openAppDetailsSettings()
            }
        }
    }

    private fun openManufacturerAutoStartSettings(): Boolean {
        for (component in knownManufacturerComponents()) {
            try {
                val intent = Intent().apply {
                    component?.let { this.component = it }
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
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
        if (ruleId.isNotEmpty()) {
            AlarmForegroundService.activeRuleId = ruleId
            AlarmForegroundService.isRinging = true
            channel?.invokeMethod("alarmTriggered", ruleId)
        }
    }
}
