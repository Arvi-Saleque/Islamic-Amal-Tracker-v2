package com.amaltracker.app

import android.content.ComponentName
import android.content.Context
import android.provider.Settings

/**
 * "Strict alarm protection" (কড়া অ্যালার্ম সুরক্ষা): while a strong alarm's
 * mission is unfinished, the alarm can't be escaped by a reboot, the volume,
 * the power menu or the app's own settings pages.
 *
 * Off by default; the user turns it on in Settings → Locks. Only alarms with a
 * mission are protected, and only for [AlarmGuardPolicy.MAX_GUARD_MILLIS]
 * after the alarm starts, so a broken mission can never lock the phone for
 * long.
 */
object AlarmGuardSettings {
    private const val PREFS = "iam_alarm_guard"
    private const val KEY_ENABLED = "enabled"
    private const val KEY_RESTORE_VOLUME = "restore_music_volume"

    fun isEnabled(context: Context): Boolean =
        prefs(context).getBoolean(KEY_ENABLED, false)

    fun setEnabled(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(KEY_ENABLED, enabled).apply()
    }

    /** The media volume before an alarm raised it, to put back afterwards. */
    fun saveVolumeToRestore(context: Context, volume: Int) {
        prefs(context).edit().putInt(KEY_RESTORE_VOLUME, volume).apply()
    }

    fun takeVolumeToRestore(context: Context): Int? {
        val p = prefs(context)
        if (!p.contains(KEY_RESTORE_VOLUME)) return null
        val volume = p.getInt(KEY_RESTORE_VOLUME, -1)
        p.edit().remove(KEY_RESTORE_VOLUME).apply()
        return volume.takeIf { it >= 0 }
    }

    fun isAccessibilityServiceOn(context: Context): Boolean {
        val wanted = ComponentName(context, AlarmGuardAccessibilityService::class.java)
        val enabled = Settings.Secure.getString(
            context.contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        return enabled.split(':').any {
            ComponentName.unflattenFromString(it) == wanted
        }
    }

    /**
     * True while the guard should act right now: the switch is on and a
     * mission alarm is ringing (see [AlarmGuardPolicy.isGuardActive]).
     */
    fun isGuardActiveNow(context: Context, nowMillis: Long = System.currentTimeMillis()): Boolean {
        if (!isEnabled(context)) return false
        val session = try {
            AlarmMissionSessionStore.create(context).readSession()
        } catch (e: Exception) {
            null
        } ?: return false
        return AlarmGuardPolicy.isGuardActive(
            enabled = true,
            missionRequired = session.missionRequired,
            terminal = session.state.isTerminal(),
            sessionCreatedAtMillis = session.createdAtMillis,
            serviceAlive = AlarmForegroundService.activeInstance != null,
            nowMillis = nowMillis
        )
    }

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
}

/** Pure decisions of the alarm guard, kept apart so they can be unit tested. */
object AlarmGuardPolicy {
    /** The guard stops by itself this long after an alarm starts ringing. */
    const val MAX_GUARD_MILLIS: Long = 30L * 60L * 1000L

    /**
     * After a reboot, an unfinished mission rings again if its alarm time is
     * at most this long ago (longer than the 60 minutes of
     * [MissedAlarmRecoveryPolicy], which is for alarms that never rang).
     */
    const val MAX_BOOT_RESUME_MILLIS: Long = 3L * 60L * 60L * 1000L

    fun isGuardActive(
        enabled: Boolean,
        missionRequired: Boolean,
        terminal: Boolean,
        sessionCreatedAtMillis: Long,
        serviceAlive: Boolean,
        nowMillis: Long
    ): Boolean {
        if (!enabled || !missionRequired || terminal || !serviceAlive) return false
        val age = nowMillis - sessionCreatedAtMillis
        return age in 0..MAX_GUARD_MILLIS
    }

    /**
     * Which occurrence of one rule should ring after boot. An unfinished
     * mission of this rule ([interruptedOccurrenceId], only when the guard is
     * on) wins if it is past due and at most [MAX_BOOT_RESUME_MILLIS] late;
     * otherwise the normal missed-alarm rule applies.
     */
    fun occurrenceToRingAfterBoot(
        pastDue: List<Pair<String, Long>>,
        interruptedOccurrenceId: String?,
        nowMillis: Long
    ): String? {
        if (interruptedOccurrenceId != null) {
            val time = pastDue.firstOrNull { it.first == interruptedOccurrenceId }?.second
            if (time != null && nowMillis - time <= MAX_BOOT_RESUME_MILLIS) {
                return interruptedOccurrenceId
            }
        }
        return MissedAlarmRecoveryPolicy.occurrenceToRing(pastDue, nowMillis)
    }

    enum class WindowAction { NONE, CLOSE_POWER_MENU, LEAVE_SETTINGS_PAGE }

    private val powerMenuWords = listOf(
        // English
        "power off", "restart", "reboot", "shut down", "switch off", "turn off",
        // Bangla
        "বন্ধ করুন", "পাওয়ার বন্ধ", "রিস্টার্ট", "পুনরায় চালু",
        // Common OEM wording
        "emergency mode", "airplane mode"
    )

    private val settingsPackages = setOf(
        "com.android.settings",
        "com.samsung.android.settings",
        "com.miui.securitycenter",
        "com.coloros.safecenter",
        "com.oplus.safecenter",
        "com.android.permissioncontroller",
        "com.google.android.permissioncontroller",
        "com.android.packageinstaller",
        "com.google.android.packageinstaller",
        "com.samsung.android.packageinstaller",
        "com.miui.packageinstaller",
        "com.android.vending"
    )

    private val systemUiPackages = setOf("android", "com.android.systemui")

    /** Only system UI and settings-like apps are looked at, never other apps. */
    fun isWatchedPackage(packageName: String): Boolean =
        packageName in systemUiPackages ||
            packageName in settingsPackages ||
            packageName.contains("settings") ||
            packageName.contains("packageinstaller")

    /**
     * What to do about a window that just came up while the guard is active.
     * [texts] are the visible texts of the window (lowercased by the caller
     * or not; matching ignores case). [appLabel] and [ownPackage] identify
     * this app on settings pages (App info, uninstall, device admin).
     */
    fun actionFor(
        packageName: String?,
        className: String?,
        texts: List<String>,
        ownPackage: String,
        appLabel: String
    ): WindowAction {
        val pkg = packageName ?: return WindowAction.NONE
        if (pkg == ownPackage) return WindowAction.NONE
        val lowered = texts.map { it.lowercase() }
        val cls = className?.lowercase() ?: ""

        if (pkg in systemUiPackages) {
            val looksLikePowerMenu = cls.contains("globalactions") ||
                cls.contains("shutdown") ||
                lowered.count { text -> powerMenuWords.any { text.contains(it) } } >= 2
            if (looksLikePowerMenu) return WindowAction.CLOSE_POWER_MENU
            return WindowAction.NONE
        }

        if (isWatchedPackage(pkg)) {
            val label = appLabel.lowercase()
            val mentionsUs = lowered.any { it.contains(label) || it.contains(ownPackage) }
            if (mentionsUs) return WindowAction.LEAVE_SETTINGS_PAGE
            // The device admin and accessibility pages name us only further
            // down; their class names give them away.
            if (cls.contains("deviceadmin") || cls.contains("uninstall")) {
                return WindowAction.LEAVE_SETTINGS_PAGE
            }
        }
        return WindowAction.NONE
    }

    /**
     * The media volume the alarm keeps while the guard is active: at least
     * 80 % of the maximum, or what the user had if that was louder.
     */
    fun lockedVolume(current: Int, max: Int): Int {
        if (max <= 0) return current
        val floor = (max * 8 + 9) / 10
        return maxOf(current, floor).coerceAtMost(max)
    }
}
