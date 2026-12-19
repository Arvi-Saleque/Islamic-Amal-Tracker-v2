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

    /** Always false while [NativeFeatureFlags.STRICT_ALARM] is off. */
    fun isEnabled(context: Context): Boolean =
        NativeFeatureFlags.STRICT_ALARM && prefs(context).getBoolean(KEY_ENABLED, false)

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

    /**
     * The occurrence of [ruleId] that must survive a bulk cancel (the app's
     * start-up reschedule cancels every occurrence of a rule and schedules
     * the coming ones again): the one whose mission is ringing right now.
     * Cancelling it marked it CANCELLED and removed its data, so a reboot
     * or a killed app could not bring it back (strict alarm bypass, 2026-12-17).
     * Null when no unfinished mission of this rule started in the last
     * [MAX_BOOT_RESUME_MILLIS].
     */
    fun ringingOccurrenceToKeep(
        ruleId: String,
        sessionRuleId: String?,
        sessionOccurrenceId: String?,
        missionRequired: Boolean,
        terminal: Boolean,
        sessionCreatedAtMillis: Long,
        nowMillis: Long
    ): String? {
        if (sessionRuleId != ruleId || sessionOccurrenceId.isNullOrEmpty()) return null
        if (!missionRequired || terminal) return null
        val age = nowMillis - sessionCreatedAtMillis
        return if (age in 0..MAX_BOOT_RESUME_MILLIS) sessionOccurrenceId else null
    }

    /** How often the restart watch looks while a guarded mission rings. */
    const val RESTART_WATCH_MILLIS: Long = 30L * 1000L

    enum class RestartDecision { STOP, KEEP_WATCHING, RESTART }

    /**
     * The restart watch (an exact alarm every [RESTART_WATCH_MILLIS] while a
     * guarded mission rings): starts the alarm again when the app was killed
     * (Samsung's "Stop" in Recents, swipe-kill, low memory). Android keeps an
     * app's alarms after the Stop button of its foreground-service manager.
     * Stops for good once the mission ends, the guard is off or the guard's
     * [MAX_GUARD_MILLIS] are over.
     */
    fun restartDecision(
        enabled: Boolean,
        sessionMatches: Boolean,
        missionRequired: Boolean,
        terminal: Boolean,
        occurrenceTerminal: Boolean,
        hasAlarmData: Boolean,
        sessionCreatedAtMillis: Long,
        serviceAlive: Boolean,
        nowMillis: Long
    ): RestartDecision {
        if (!enabled || !sessionMatches || !missionRequired || terminal) return RestartDecision.STOP
        if (occurrenceTerminal || !hasAlarmData) return RestartDecision.STOP
        val age = nowMillis - sessionCreatedAtMillis
        if (age !in 0..MAX_GUARD_MILLIS) return RestartDecision.STOP
        return if (serviceAlive) RestartDecision.KEEP_WATCHING else RestartDecision.RESTART
    }

    enum class WindowAction { NONE, CLOSE_POWER_MENU, LEAVE_SETTINGS_PAGE }

    /**
     * Words of the "running apps" sheet with a Stop button (Android 13+
     * foreground service manager; Samsung: Recents > "1 active in
     * background" > "Check background activity"). Pressing Stop there kills
     * the app, so the sheet is closed while a mission rings.
     */
    private val activeAppsSheetWords = listOf(
        "background activity",
        "active in background",
        "active app",
        "running in the background",
        "active while running in the background",
        // Bangla (OEM wording varies)
        "ব্যাকগ্রাউন্ডে সক্রিয়",
        "ব্যাকগ্রাউন্ড কার্যকলাপ",
        "সক্রিয় অ্যাপ"
    )

    fun looksLikeActiveAppsSheet(texts: List<String>, mentionsUs: Boolean): Boolean {
        if (!mentionsUs) return false
        val lowered = texts.map { it.lowercase() }
        return lowered.any { text -> activeAppsSheetWords.any { text.contains(it) } }
    }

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
        "com.miui.securitycore",
        "com.coloros.safecenter",
        "com.oplus.safecenter",
        "com.oplus.securitypermission",
        "com.coloros.securitypermission",
        "com.oneplus.security",
        "com.android.permissioncontroller",
        "com.google.android.permissioncontroller",
        "com.android.vending"
    )

    /** Package installers show only install and uninstall dialogs. */
    private val installerPackages = setOf(
        "com.android.packageinstaller",
        "com.google.android.packageinstaller",
        "com.samsung.android.packageinstaller",
        "com.miui.packageinstaller",
        "com.oplus.packageinstaller",
        "com.coloros.packageinstaller",
        "com.oneplus.packageinstaller"
    )

    /** Home screens that show their own uninstall dialog (MIUI, OxygenOS, ...). */
    private val launcherPackages = setOf(
        "com.miui.home",
        "com.mi.android.globallauncher",
        "com.android.launcher",
        "com.android.launcher3",
        "com.google.android.apps.nexuslauncher",
        "com.sec.android.app.launcher",
        "net.oneplus.launcher",
        "com.oppo.launcher",
        "com.huawei.android.launcher"
    )

    private val systemUiPackages = setOf("android", "com.android.systemui")

    /**
     * Window classes in settings-like apps that are never needed while a
     * mission rings, whichever app they are about: uninstall dialogs, the
     * device admin add/remove page and the screen-lock prompt Android shows
     * before an admin can be turned off. OEMs rename the classes but keep
     * these words in them.
     */
    private val guardedClassHints = listOf(
        "uninstall",
        "deviceadmin",
        "confirmlock",
        "confirmdevicecredential",
        "confirmcredential",
        "confirmpassword",
        "verifypassword",
        "checkpassword",
        "verifylock",
        "checklock"
    )

    val uninstallWords = listOf("uninstall", "আনইনস্টল", "আন-ইনস্টল")

    fun isInstallerPackage(packageName: String): Boolean =
        packageName in installerPackages || packageName.contains("packageinstaller")

    fun isLauncherPackage(packageName: String): Boolean =
        packageName in launcherPackages || packageName.contains("launcher")

    /** Only system UI, settings-like apps and home screens are looked at. */
    fun isWatchedPackage(packageName: String): Boolean =
        packageName in systemUiPackages ||
            packageName in settingsPackages ||
            packageName.contains("settings") ||
            isInstallerPackage(packageName) ||
            isLauncherPackage(packageName)

    /**
     * What to do about a window that just came up while the guard is active.
     * [texts] are the visible texts of the window (matching ignores case).
     * [appLabel] and [ownPackage] identify this app on settings pages (App
     * info, uninstall, device admin). [mentionsUsFound] is true when the
     * caller found this app's name anywhere in the window by a full search
     * (texts may be cut short on deep pages). [windowStateChange] is false
     * for content changes inside a window that is already open.
     */
    fun actionFor(
        packageName: String?,
        className: String?,
        texts: List<String>,
        ownPackage: String,
        appLabel: String,
        mentionsUsFound: Boolean = false,
        windowStateChange: Boolean = true
    ): WindowAction {
        val pkg = packageName ?: return WindowAction.NONE
        if (pkg == ownPackage) return WindowAction.NONE
        val lowered = texts.map { it.lowercase() }
        val cls = className?.lowercase() ?: ""

        val label = appLabel.lowercase()
        val mentionsUs = mentionsUsFound ||
            lowered.any { (label.isNotEmpty() && it.contains(label)) || it.contains(ownPackage) }

        if (pkg in systemUiPackages) {
            val looksLikePowerMenu = cls.contains("globalactions") ||
                cls.contains("shutdown") ||
                lowered.count { text -> powerMenuWords.any { text.contains(it) } } >= 2
            if (looksLikePowerMenu) return WindowAction.CLOSE_POWER_MENU
            // The running-apps sheet whose Stop button kills this app.
            if (looksLikeActiveAppsSheet(texts, mentionsUs)) return WindowAction.CLOSE_POWER_MENU
            return WindowAction.NONE
        }

        // Installers only install or uninstall; no need for them mid-mission.
        if (isInstallerPackage(pkg)) return WindowAction.LEAVE_SETTINGS_PAGE

        if (isLauncherPackage(pkg)) {
            // The home screen itself is fine; only its uninstall dialog for
            // this app is left. Icons always show our name, so a new window
            // (the dialog) must also offer to uninstall.
            if (!windowStateChange || !mentionsUs) return WindowAction.NONE
            // Samsung shows the running-apps sheet over Recents.
            if (looksLikeActiveAppsSheet(texts, mentionsUs)) return WindowAction.CLOSE_POWER_MENU
            val offersUninstall = lowered.any { text -> uninstallWords.any { text.contains(it) } } ||
                cls.contains("uninstall")
            return if (offersUninstall) WindowAction.LEAVE_SETTINGS_PAGE else WindowAction.NONE
        }

        if (isWatchedPackage(pkg)) {
            if (mentionsUs) return WindowAction.LEAVE_SETTINGS_PAGE
            if (guardedClassHints.any { cls.contains(it) }) return WindowAction.LEAVE_SETTINGS_PAGE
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
