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
 *   device admin, accessibility), and
 * - swallows the volume keys.
 * and brings the alarm screen back. It reads only window titles and the
 * visible texts of system windows, keeps nothing and sends nothing.
 */
class AlarmGuardAccessibilityService : AccessibilityService() {
    private val handler = Handler(Looper.getMainLooper())
    private var lastActionAtMillis = 0L

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        val e = event ?: return
        if (e.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED &&
            e.eventType != AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
        ) return
        val pkg = e.packageName?.toString() ?: return
        if (pkg == packageName || !AlarmGuardPolicy.isWatchedPackage(pkg)) return
        if (!AlarmGuardSettings.isGuardActiveNow(this)) return

        val texts = ArrayList<String>()
        e.text?.forEach { t -> t?.toString()?.let { texts.add(it) } }
        try {
            collectTexts(rootInActiveWindow, texts, 0)
        } catch (_: Exception) {}

        val action = AlarmGuardPolicy.actionFor(
            packageName = pkg,
            className = e.className?.toString(),
            texts = texts,
            ownPackage = packageName,
            appLabel = applicationInfo.loadLabel(packageManager).toString()
        )
        if (action == AlarmGuardPolicy.WindowAction.NONE) return

        val now = System.currentTimeMillis()
        if (now - lastActionAtMillis < 400L) return
        lastActionAtMillis = now
        Log.i(TAG, "Alarm guard: $action on $pkg")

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
        handler.postDelayed({ bringAlarmToFront() }, 250L)
    }

    private fun collectTexts(node: AccessibilityNodeInfo?, out: MutableList<String>, depth: Int) {
        if (node == null || depth > 12 || out.size > 120) return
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
    }
}
