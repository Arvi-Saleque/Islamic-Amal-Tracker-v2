package com.amaltracker.app

import android.accessibilityservice.AccessibilityService
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.Toast
import java.time.LocalDate

/**
 * The content filter's part of the accessibility service: short videos
 * (block or a daily limit) and blocked words in browser address bars. It
 * looks only at the apps it knows (short-video apps, YouTube, Instagram,
 * browsers), finds screens by view id instead of walking the whole window,
 * and throttles itself, so cheap phones don't feel it. Nothing is stored
 * but today's short-video minutes.
 */
class ContentGuard(private val service: AccessibilityService) {
    private val handler = Handler(Looper.getMainLooper())
    private val lastCheckAt = HashMap<String, Long>()
    private var lastActionAt = 0L

    private var day = ""
    private var shortsUsedMs = 0L
    private var shortsLastSeenAt = 0L
    private var shortsSavedAt = 0L

    private var lastAddress: String? = null

    fun onEvent(pkg: String, windowStateChange: Boolean) {
        val config = ContentFilterStore.config(service)
        if (config.shorts == ShortsPolicy.Mode.OFF && !config.keywords) return
        val now = System.currentTimeMillis()
        if (!windowStateChange) {
            val last = lastCheckAt[pkg] ?: 0L
            if (now - last < THROTTLE_MS) return
        }
        lastCheckAt[pkg] = now
        try {
            if (config.shorts != ShortsPolicy.Mode.OFF && ShortsPolicy.isWatched(pkg, config.selectors)) {
                checkShorts(pkg, config, now)
            }
            if (config.keywords) {
                BrowserKeywordPolicy.addressBars[pkg]?.let { checkAddress(pkg, it, config, now) }
            }
        } catch (e: Exception) {
            Log.w(TAG, "Content guard check failed", e)
        }
    }

    private fun rollDay() {
        val today = LocalDate.now().toString()
        if (today != day) {
            day = today
            shortsUsedMs = ContentFilterStore.shortsMsToday(service)
            shortsLastSeenAt = 0L
        }
    }

    private fun checkShorts(pkg: String, config: ContentFilterConfig, now: Long) {
        rollDay()
        val wholeApp = pkg in ShortsPolicy.shortVideoApps
        if (pkg in ShortsPolicy.facebookApps) dumpTreeForDiagnosis(pkg, now)
        val seen = wholeApp || visibleById(pkg, ShortsPolicy.screensFor(pkg, config.selectors)) ||
            (pkg in ShortsPolicy.facebookApps && facebookReelsOpen(pkg))
        if (!seen) {
            shortsLastSeenAt = 0L
            return
        }
        shortsUsedMs = ShortsPolicy.accumulate(shortsUsedMs, shortsLastSeenAt, now)
        shortsLastSeenAt = now
        if (now - shortsSavedAt > 15_000L) {
            shortsSavedAt = now
            ContentFilterStore.setShortsMsToday(service, shortsUsedMs)
        }
        if (!ShortsPolicy.shouldClose(config.shorts, shortsUsedMs, config.shortsMinutes)) return
        if (now - lastActionAt < ACTION_GAP_MS) return
        lastActionAt = now
        shortsLastSeenAt = 0L
        ContentFilterStore.setShortsMsToday(service, shortsUsedMs)
        Log.i(TAG, "Short videos closed in $pkg")
        service.performGlobalAction(
            if (wholeApp) AccessibilityService.GLOBAL_ACTION_HOME else AccessibilityService.GLOBAL_ACTION_BACK
        )
        val text = if (config.shorts == ShortsPolicy.Mode.LIMIT) {
            config.label("shortsLimitReached", "Today's short video time is used up.")
        } else {
            config.label("shortsBlocked", "Short videos are off in Amal Tracker.")
        }
        toast(text)
    }

    private fun checkAddress(pkg: String, ids: List<String>, config: ContentFilterConfig, now: Long) {
        val root = service.rootInActiveWindow ?: return
        if (root.packageName?.toString() != pkg) return
        var text: String? = null
        for (id in ids) {
            val nodes = root.findAccessibilityNodeInfosByViewId(id) ?: continue
            text = nodes.firstOrNull()?.text?.toString()
            if (text != null) break
        }
        if (text == null || text == lastAddress) return
        lastAddress = text
        if (!BrowserKeywordPolicy.isBlocked(text)) return
        if (now - lastActionAt < ACTION_GAP_MS) return
        lastActionAt = now
        Log.i(TAG, "Blocked words in $pkg")
        ContentFilterStore.addBlocked(service, 1)
        service.performGlobalAction(AccessibilityService.GLOBAL_ACTION_BACK)
        handler.postDelayed({ service.performGlobalAction(AccessibilityService.GLOBAL_ACTION_BACK) }, 350L)
        toast(config.label("keywordBlocked", "This search is blocked by Amal Tracker's filter."))
    }

    private fun visibleById(pkg: String, ids: List<String>): Boolean {
        if (ids.isEmpty()) return false
        val root: AccessibilityNodeInfo = service.rootInActiveWindow ?: return false
        if (root.packageName?.toString() != pkg) return false
        for (id in ids) {
            val nodes = root.findAccessibilityNodeInfosByViewId(id) ?: continue
            if (nodes.any { it.isVisibleToUser }) return true
        }
        return false
    }

    private val metrics get() = service.resources.displayMetrics

    private fun facebookReelsOpen(pkg: String): Boolean {
        val root = service.rootInActiveWindow ?: return false
        if (root.packageName?.toString() != pkg) return false
        for (word in ShortsPolicy.facebookReelsWords) {
            val nodes = root.findAccessibilityNodeInfosByText(word) ?: continue
            for (node in nodes) {
                val desc = node.contentDescription?.toString()
                if (ShortsPolicy.isFacebookReelsTab(desc, node.isSelected)) return true
                if (!node.isVisibleToUser) continue
                val r = android.graphics.Rect().also { node.getBoundsInScreen(it) }
                if (ShortsPolicy.isFacebookReelViewer(desc, r.width(), r.height(), metrics.widthPixels, metrics.heightPixels)) return true
            }
        }
        return false
    }

    /**
     * Only when turned on from a computer
     * (`adb shell setprop log.tag.IamTree DEBUG`): writes the screen's
     * structure to logcat so new short-video screens can be found. Off for
     * everyone else; nothing leaves the phone.
     */
    private fun dumpTreeForDiagnosis(pkg: String, now: Long) {
        if (!Log.isLoggable(TREE_TAG, Log.DEBUG)) return
        if (now - lastTreeDumpAt < 3000L || treeDumps >= 40) return
        lastTreeDumpAt = now
        treeDumps++
        val root = service.rootInActiveWindow ?: return
        val lines = ArrayList<String>()
        fun walk(node: AccessibilityNodeInfo?, depth: Int) {
            if (node == null || depth > 40 || lines.size > 400) return
            val desc = node.contentDescription?.toString()?.take(60).orEmpty()
            val text = node.text?.toString()?.take(40).orEmpty()
            val id = node.viewIdResourceName.orEmpty()
            val cls = node.className?.toString()?.substringAfterLast('.').orEmpty()
            if (desc.isNotEmpty() || text.isNotEmpty() || node.isSelected || node.isScrollable) {
                val r = android.graphics.Rect().also { node.getBoundsInScreen(it) }
                lines.add("${" ".repeat(depth)}$cls id=$id desc=\"$desc\" text=\"$text\" sel=${node.isSelected} scroll=${node.isScrollable} $r")
            }
            for (i in 0 until node.childCount) walk(node.getChild(i), depth + 1)
        }
        walk(root, 0)
        Log.d(TREE_TAG, "---- $pkg dump #$treeDumps (${lines.size} nodes)")
        lines.forEach { Log.d(TREE_TAG, it) }
    }

    private var lastTreeDumpAt = 0L
    private var treeDumps = 0

    private fun toast(text: String) {
        handler.post {
            try {
                Toast.makeText(service, text, Toast.LENGTH_SHORT).show()
            } catch (_: Exception) {}
        }
    }

    companion object {
        private const val TAG = "IamContentGuard"
        private const val TREE_TAG = "IamTree"
        private const val THROTTLE_MS = 500L
        private const val ACTION_GAP_MS = 1500L
    }
}
