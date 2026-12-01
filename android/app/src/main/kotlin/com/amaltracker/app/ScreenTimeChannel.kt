package com.amaltracker.app

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors

/**
 * Screen time (phase 4) for Dart: whether usage access is granted, the
 * settings page to grant it, and the usage of a day plus some windows
 * (routine blocks, prayer times). Read-only; nothing is stored or sent.
 *
 * Only apps a launcher shows are visible to us (manifest `<queries>` for
 * MAIN/LAUNCHER and HOME); QUERY_ALL_PACKAGES is not used.
 */
object ScreenTimeChannel {
    const val CHANNEL = "com.amaltracker.app/screen_time"

    /** Events this long before a window are read too (an app opened before). */
    private const val LOOKBACK_MS = 6L * 60 * 60 * 1000

    private val executor = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    fun register(context: Context, messenger: BinaryMessenger) {
        val appContext = context.applicationContext
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasUsageAccess" -> result.success(hasUsageAccess(appContext))
                "openUsageAccessSettings" -> {
                    try {
                        val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        appContext.startActivity(intent)
                        result.success(true)
                    } catch (error: Exception) {
                        result.success(false)
                    }
                }
                // Mentor summary (phase 6a): today's "open anyway" per lock kind.
                "strictUnlockCounts" -> result.success(
                    (StrictLockConfig.KINDS + DailyLimitConfig.KIND_LIMIT)
                        .associateWith { StrictLockScheduler.unlocksUsedToday(appContext, it) }
                )
                // Hard mode (phase 6c-2): the student's mentors' code seeds.
                "setMentorUnlockSeeds" -> {
                    StrictLockScheduler.setMentorSeeds(
                        appContext,
                        call.argument<List<String>>("seeds") ?: emptyList(),
                    )
                    result.success(true)
                }
                // Daily limits (phase 5c-2).
                "setDailyLimits" -> {
                    StrictLockScheduler.setLimits(appContext, call.argument<String>("config"))
                    result.success(true)
                }
                // Do Not Disturb for the locks (phase 5c).
                "hasDndAccess" -> result.success(StrictDnd.hasAccess(appContext))
                "openDndSettings" -> {
                    try {
                        appContext.startActivity(
                            Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        )
                        result.success(true)
                    } catch (error: Exception) {
                        result.success(false)
                    }
                }
                // Salah lock (phase 5a).
                "setStrictLockConfig" -> {
                    StrictLockScheduler.setConfig(
                        appContext,
                        call.argument<String>("config"),
                        call.argument<String>("kind") ?: StrictLockConfig.KIND_SALAH,
                    )
                    result.success(true)
                }
                "endStrictLockPrayer" -> {
                    val prayer = call.argument<String>("prayer") ?: ""
                    val day = call.argument<String>("day") ?: ""
                    StrictLockScheduler.endPrayer(appContext, prayer, day)
                    result.success(true)
                }
                "clearStrictLock" -> {
                    StrictLockScheduler.clear(appContext)
                    result.success(true)
                }
                "canDrawOverlays" -> result.success(StrictLockScheduler.canDrawOverlays(appContext))
                "openOverlaySettings" -> {
                    try {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            android.net.Uri.parse("package:" + appContext.packageName),
                        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        appContext.startActivity(intent)
                        result.success(true)
                    } catch (error: Exception) {
                        result.success(false)
                    }
                }
                "listLaunchableApps" -> {
                    executor.execute {
                        val apps = try {
                            launchableApps(appContext)
                        } catch (error: Exception) {
                            emptyList()
                        }
                        main.post { result.success(apps) }
                    }
                }
                "appIcon" -> {
                    val pkg = call.argument<String>("package").orEmpty()
                    val size = (call.argument<Number>("size")?.toInt() ?: 96).coerceIn(24, 256)
                    executor.execute {
                        val png = try {
                            appIconPng(appContext, pkg, size)
                        } catch (error: Exception) {
                            null
                        }
                        main.post { result.success(png) }
                    }
                }
                "queryUsage" -> {
                    val start = call.argument<Number>("start")?.toLong() ?: 0L
                    val end = call.argument<Number>("end")?.toLong() ?: 0L
                    @Suppress("UNCHECKED_CAST")
                    val rawWindows = call.argument<List<List<Number>>>("windows") ?: emptyList()
                    val windows = rawWindows.mapNotNull {
                        if (it.size < 2) null else it[0].toLong() to it[1].toLong()
                    }
                    if (!hasUsageAccess(appContext)) {
                        result.success(null)
                        return@setMethodCallHandler
                    }
                    executor.execute {
                        val answer = try {
                            queryUsage(appContext, start, end, windows)
                        } catch (error: Exception) {
                            null
                        }
                        main.post { result.success(answer) }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Apps a launcher shows (not this one), with label and category. */
    private fun launchableApps(context: Context): List<Map<String, Any>> {
        val pm = context.packageManager
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val excluded = excludedPackages(context)
        return pm.queryIntentActivities(launcher, 0)
            .mapNotNull { it.activityInfo?.applicationInfo }
            .distinctBy { it.packageName }
            .filter { it.packageName !in excluded }
            .map { info ->
                val category = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) info.category else -1
                mapOf(
                    "package" to info.packageName,
                    "label" to pm.getApplicationLabel(info).toString(),
                    "category" to category,
                    "ms" to 0L,
                )
            }
            .sortedBy { (it["label"] as String).lowercase() }
    }

    /** An app's launcher icon as a [size]-pixel PNG, or null if unknown. */
    private fun appIconPng(context: Context, pkg: String, size: Int): ByteArray? {
        if (pkg.isBlank()) return null
        val drawable = context.packageManager.getApplicationIcon(pkg)
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        drawable.setBounds(0, 0, size, size)
        drawable.draw(Canvas(bitmap))
        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
        bitmap.recycle()
        return out.toByteArray()
    }

    fun hasUsageAccess(context: Context): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            @Suppress("DEPRECATION")
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName,
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName,
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    fun readEvents(context: Context, from: Long, to: Long): List<UsageEventLite> {
        val manager = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val events = manager.queryEvents(from, to)
        val out = ArrayList<UsageEventLite>()
        val event = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            out.add(UsageEventLite(event.packageName ?: "", event.eventType, event.timeStamp, event.className ?: ""))
        }
        out.sortBy { it.timeMs }
        return out
    }

    /** Launchers, this app and the system UI are not counted. */
    private fun excludedPackages(context: Context): Set<String> {
        val pm = context.packageManager
        val home = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val launchers = try {
            pm.queryIntentActivities(home, 0).mapNotNull { it.activityInfo?.packageName }
        } catch (error: Exception) {
            emptyList()
        }
        return (launchers + listOf(context.packageName, "com.android.systemui", "android")).toSet()
    }

    private fun queryUsage(
        context: Context,
        start: Long,
        end: Long,
        windows: List<Pair<Long, Long>>,
    ): Map<String, Any> {
        val now = System.currentTimeMillis()
        val earliest = (listOf(start) + windows.map { it.first }).minOrNull() ?: start
        val latest = (listOf(end) + windows.map { it.second }).maxOrNull() ?: end
        val events = readEvents(context, earliest - LOOKBACK_MS, minOf(latest, now))
        val excluded = excludedPackages(context)
        val day = ScreenTimeUsage.withoutPackages(
            ScreenTimeUsage.foregroundMs(events, start, end, now),
            excluded,
        )
        val pm = context.packageManager
        val apps = day.entries.sortedByDescending { it.value }.map { (pkg, ms) ->
            var label = pkg
            var category = -1
            try {
                val info = pm.getApplicationInfo(pkg, 0)
                label = pm.getApplicationLabel(info).toString()
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) category = info.category
                if (info.flags and ApplicationInfo.FLAG_SYSTEM != 0 && category == -1) category = -2
            } catch (error: PackageManager.NameNotFoundException) {
                // Not visible to us; keep the package name.
            }
            mapOf("package" to pkg, "label" to label, "category" to category, "ms" to ms)
        }
        val windowTotals = windows.map { (from, to) ->
            ScreenTimeUsage.withoutPackages(
                ScreenTimeUsage.foregroundMs(events, from, to, now),
                excluded,
            )
        }
        return mapOf(
            "apps" to apps,
            "unlocks" to ScreenTimeUsage.unlocks(events, start, end),
            "windows" to windowTotals,
        )
    }
}
