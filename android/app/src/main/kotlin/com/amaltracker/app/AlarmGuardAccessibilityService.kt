package com.amaltracker.app

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.KeyEvent
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

/**
 * The alarm guard's accessibility service. It does nothing unless the guard
 * is on AND a mission alarm is ringing (AlarmGuardSettings.isGuardActiveNow).
 * Then it:
 * - closes the power menu (so the phone can't be turned off from it),
 * - leaves this app's pages in Settings (App info, force stop, uninstall,
 *   device admin, accessibility), any uninstall dialog (package installer
 *   or the home screen's own), the device admin add/remove page and the
 *   screen-lock prompt shown before an admin can be turned off, and
 * - swallows the volume keys.
 * and brings the alarm screen back. It reads only window titles and the
 * visible texts of system windows, keeps nothing and sends nothing.
 *
 * The content filter shares this service (one switch for the user): see
 * [ContentGuard] (short videos, browser words) and [FilterGuardPolicy]
 * (hard mode). Both do nothing unless the user turned them on.
 */
class AlarmGuardAccessibilityService : AccessibilityService() {
    private val handler = Handler(Looper.getMainLooper())
    private var lastActionAtMillis = 0L

    /** The class of the last window that opened, per package. Content
     *  changes only carry a view class, so this keeps the page's class. */
    private var lastWindowPackage: String? = null
    private var lastWindowClass: String? = null

    private val contentGuard = ContentGuard(this)
    private var lastFilterCheckAt = 0L

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        val e = event ?: return
        val isStateChange = e.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED
        if (!isStateChange && e.eventType != AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED) return
        val pkg = e.packageName?.toString() ?: return
        if (pkg == packageName) return
        // Content filter: short videos and browser words (off unless set).
        contentGuard.onEvent(pkg, isStateChange)
        if (!AlarmGuardPolicy.isWatchedPackage(pkg) && pkg != FilterGuardPolicy.VPN_DIALOGS) return
        // Home screens change content all the time; only their new windows
        // (an uninstall dialog) matter.
        if (!isStateChange && AlarmGuardPolicy.isLauncherPackage(pkg)) return
        if (isStateChange) {
            lastWindowPackage = pkg
            lastWindowClass = e.className?.toString()
        }
        val mode = guardMode() ?: return
        // The filter guard is on all day: look at content changes of
        // Settings at most every 600 ms (state changes always).
        if (mode == GuardMode.FILTER && !isStateChange) {
            val now = System.currentTimeMillis()
            if (now - lastFilterCheckAt < 600L) return
            lastFilterCheckAt = now
        }

        val className = if (isStateChange) e.className?.toString()
        else lastWindowClass.takeIf { lastWindowPackage == pkg } ?: e.className?.toString()

        val eventTexts = ArrayList<String>()
        e.text?.forEach { t -> t?.toString()?.let { eventTexts.add(it) } }
        val source = try { e.source } catch (_: Exception) { null }

        val acted = check(mode, pkg, className, eventTexts, source, isStateChange)
        if (!acted && isStateChange) {
            // A new window is often not filled in yet when its event comes,
            // so look again a moment later.
            for (delay in RECHECK_DELAYS_MILLIS) {
                handler.postDelayed({ recheck(pkg, className) }, delay)
            }
        }
    }

    /**
     * Which guard acts now: the alarm guard while a mission alarm rings,
     * else the content filter's guard (hard mode with a mentor), else none.
     */
    private fun guardMode(): GuardMode? = when {
        AlarmGuardSettings.isGuardActiveNow(this) -> GuardMode.ALARM
        ContentFilterStore.config(this).guard -> GuardMode.FILTER
        else -> null
    }

    private enum class GuardMode { ALARM, FILTER }

    private fun recheck(pkg: String, className: String?) {
        val mode = guardMode() ?: return
        val root = try { rootInActiveWindow } catch (_: Exception) { null } ?: return
        if (root.packageName?.toString() != pkg) return
        check(mode, pkg, className, emptyList(), null, windowStateChange = true)
    }

    /** Looks at the window and acts on it. True if it acted. */
    private fun check(
        mode: GuardMode,
        pkg: String,
        className: String?,
        eventTexts: List<String>,
        source: AccessibilityNodeInfo?,
        windowStateChange: Boolean
    ): Boolean {
        val label = applicationInfo.loadLabel(packageManager).toString()
        val texts = ArrayList(eventTexts)
        val root = try { rootInActiveWindow } catch (_: Exception) { null }
        try {
            collectTexts(source, texts, 0)
            if (root != null && root.packageName?.toString() == pkg) collectTexts(root, texts, 0)
        } catch (_: Exception) {}

        // Deep pages (App info on OxygenOS, One UI) hide our name below
        // what collectTexts reaches, so search the whole window for it.
        val found = mentionsUs(source, label) ||
            (root != null && root.packageName?.toString() == pkg && mentionsUs(root, label))

        val action = if (mode == GuardMode.ALARM) {
            AlarmGuardPolicy.actionFor(
                packageName = pkg,
                className = className,
                texts = texts,
                ownPackage = packageName,
                appLabel = label,
                mentionsUsFound = found,
                windowStateChange = windowStateChange
            )
        } else if (FilterGuardPolicy.shouldLeave(
                packageName = pkg,
                className = className,
                texts = texts,
                ownPackage = packageName,
                appLabel = label,
                mentionsUsFound = found,
                windowStateChange = windowStateChange
            )
        ) {
            AlarmGuardPolicy.WindowAction.LEAVE_SETTINGS_PAGE
        } else {
            AlarmGuardPolicy.WindowAction.NONE
        }
        if (action == AlarmGuardPolicy.WindowAction.NONE) return false

        val now = System.currentTimeMillis()
        if (now - lastActionAtMillis < 400L) return true
        lastActionAtMillis = now
        Log.i(TAG, "${mode.name.lowercase()} guard: $action on $pkg ($className)")

        when (action) {
            AlarmGuardPolicy.WindowAction.CLOSE_POWER_MENU -> {
                performGlobalAction(GLOBAL_ACTION_BACK)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    performGlobalAction(GLOBAL_ACTION_DISMISS_NOTIFICATION_SHADE)
                }
            }
            AlarmGuardPolicy.WindowAction.LEAVE_SETTINGS_PAGE -> {
                performGlobalAction(GLOBAL_ACTION_BACK)
                performGlobalAction(GLOBAL_ACTION_HOME)
            }
            AlarmGuardPolicy.WindowAction.NONE -> Unit
        }
        if (mode == GuardMode.ALARM) handler.postDelayed({ bringAlarmToFront() }, 250L)
        return true
    }

    private fun mentionsUs(node: AccessibilityNodeInfo?, label: String): Boolean {
        if (node == null) return false
        return try {
            (label.isNotBlank() && node.findAccessibilityNodeInfosByText(label).isNotEmpty()) ||
                node.findAccessibilityNodeInfosByText(packageName).isNotEmpty()
        } catch (_: Exception) {
            false
        }
    }

    private fun collectTexts(node: AccessibilityNodeInfo?, out: MutableList<String>, depth: Int) {
        if (node == null || depth > 40 || out.size > 400) return
        node.text?.toString()?.let { if (it.isNotBlank()) out.add(it) }
        node.contentDescription?.toString()?.let { if (it.isNotBlank()) out.add(it) }
        for (i in 0 until node.childCount) {
            collectTexts(node.getChild(i), out, depth + 1)
        }
    }

    private fun bringAlarmToFront() {
        val payload = AlarmForegroundService.activePayload ?: return
        try {
            val intent = Intent(this, AlarmFullScreenActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP
                )
                payload.toIntentExtras(this)
                putExtra("isStrongAlarm", true)
            }
            startActivity(intent)
        } catch (e: Exception) {
            Log.w(TAG, "Could not bring the alarm back", e)
        }
    }

    override fun onKeyEvent(event: KeyEvent?): Boolean {
        val code = event?.keyCode ?: return false
        val isVolume = code == KeyEvent.KEYCODE_VOLUME_DOWN ||
            code == KeyEvent.KEYCODE_VOLUME_UP ||
            code == KeyEvent.KEYCODE_VOLUME_MUTE
        return isVolume && AlarmGuardSettings.isGuardActiveNow(this)
    }

    override fun onInterrupt() {}

    companion object {
        private const val TAG = "AlarmGuardA11y"
        private val RECHECK_DELAYS_MILLIS = longArrayOf(300L, 800L)
    }
}
