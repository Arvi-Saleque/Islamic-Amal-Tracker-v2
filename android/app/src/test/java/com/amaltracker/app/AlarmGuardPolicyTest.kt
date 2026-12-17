package com.amaltracker.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class AlarmGuardPolicyTest {
    private val minute = 60_000L
    private val now = 1_800_000_000_000L
    private val own = "com.amaltracker.app"
    private val label = "Amal Tracker"

    private fun active(
        enabled: Boolean = true,
        missionRequired: Boolean = true,
        terminal: Boolean = false,
        createdAt: Long = now - minute,
        serviceAlive: Boolean = true
    ) = AlarmGuardPolicy.isGuardActive(enabled, missionRequired, terminal, createdAt, serviceAlive, now)

    @Test
    fun `guard is active only while a mission alarm rings`() {
        assertTrue(active())
        assertFalse(active(enabled = false))
        assertFalse(active(missionRequired = false))
        assertFalse(active(terminal = true))
        assertFalse(active(serviceAlive = false))
    }

    @Test
    fun `guard stops by itself after 30 minutes`() {
        assertTrue(active(createdAt = now - 30 * minute))
        assertFalse(active(createdAt = now - 31 * minute))
    }

    @Test
    fun `interrupted mission rings after boot up to 3 hours late`() {
        val pastDue = listOf("fajr" to now - 150 * minute)
        assertEquals("fajr", AlarmGuardPolicy.occurrenceToRingAfterBoot(pastDue, "fajr", now))
        val tooLate = listOf("fajr" to now - 181 * minute)
        assertNull(AlarmGuardPolicy.occurrenceToRingAfterBoot(tooLate, "fajr", now))
    }

    @Test
    fun `without an interrupted mission the 60 minute rule applies`() {
        val pastDue = listOf("fajr" to now - 90 * minute)
        assertNull(AlarmGuardPolicy.occurrenceToRingAfterBoot(pastDue, null, now))
        val recent = listOf("fajr" to now - 30 * minute)
        assertEquals("fajr", AlarmGuardPolicy.occurrenceToRingAfterBoot(recent, null, now))
    }

    @Test
    fun `power menu is recognised by class or by its buttons`() {
        assertEquals(
            AlarmGuardPolicy.WindowAction.CLOSE_POWER_MENU,
            AlarmGuardPolicy.actionFor("com.android.systemui", "com.android.systemui.globalactions.GlobalActionsDialogLite", emptyList(), own, label)
        )
        assertEquals(
            AlarmGuardPolicy.WindowAction.CLOSE_POWER_MENU,
            AlarmGuardPolicy.actionFor("android", "android.app.Dialog", listOf("Power off", "Restart"), own, label)
        )
        assertEquals(
            AlarmGuardPolicy.WindowAction.NONE,
            AlarmGuardPolicy.actionFor("com.android.systemui", "android.widget.FrameLayout", listOf("Wi-Fi"), own, label)
        )
    }

    @Test
    fun `settings pages about this app are left, others are not`() {
        assertEquals(
            AlarmGuardPolicy.WindowAction.LEAVE_SETTINGS_PAGE,
            AlarmGuardPolicy.actionFor("com.android.settings", "com.android.settings.SubSettings", listOf("App info", "Amal Tracker", "Force stop"), own, label)
        )
        assertEquals(
            AlarmGuardPolicy.WindowAction.LEAVE_SETTINGS_PAGE,
            AlarmGuardPolicy.actionFor("com.google.android.packageinstaller", "com.android.packageinstaller.UninstallerActivity", listOf("Do you want to uninstall this app?"), own, label)
        )
        assertEquals(
            AlarmGuardPolicy.WindowAction.NONE,
            AlarmGuardPolicy.actionFor("com.android.settings", "com.android.settings.SubSettings", listOf("Wi-Fi", "Bluetooth"), own, label)
        )
    }

    private fun leave(pkg: String, cls: String, texts: List<String> = emptyList(), found: Boolean = false, state: Boolean = true) =
        AlarmGuardPolicy.actionFor(pkg, cls, texts, own, label, mentionsUsFound = found, windowStateChange = state)

    @Test
    fun `any uninstall dialog of a package installer is left`() {
        val l = AlarmGuardPolicy.WindowAction.LEAVE_SETTINGS_PAGE
        // No text yet when the dialog opens, still left.
        assertEquals(l, leave("com.google.android.packageinstaller", "android.app.AlertDialog"))
        assertEquals(l, leave("com.android.packageinstaller", "com.android.packageinstaller.UninstallerActivity"))
        assertEquals(l, leave("com.oplus.packageinstaller", "android.widget.FrameLayout"))
        assertEquals(l, leave("com.samsung.android.packageinstaller", "x"))
        assertEquals(l, leave("com.miui.packageinstaller", "x"))
    }

    @Test
    fun `device admin page and the lock prompt before deactivating are left`() {
        val l = AlarmGuardPolicy.WindowAction.LEAVE_SETTINGS_PAGE
        assertEquals(l, leave("com.android.settings", "com.android.settings.applications.specialaccess.deviceadmin.DeviceAdminAdd"))
        assertEquals(l, leave("com.android.settings", "com.android.settings.DeviceAdminAdd"))
        assertEquals(l, leave("com.android.settings", "com.android.settings.password.ConfirmLockPassword\$InternalActivity"))
        assertEquals(l, leave("com.android.settings", "com.android.settings.password.ConfirmLockPin"))
        assertEquals(l, leave("com.android.settings", "com.android.settings.password.ConfirmDeviceCredentialActivity"))
        assertEquals(l, leave("com.oplus.securitypermission", "com.oplus.x.VerifyPasswordActivity"))
        assertEquals(l, leave("com.samsung.android.settings", "x.ConfirmLockPattern"))
    }

    @Test
    fun `our name found by a full search leaves deep settings pages`() {
        // OxygenOS 14 App info: our name sits too deep for the text walk.
        assertEquals(
            AlarmGuardPolicy.WindowAction.LEAVE_SETTINGS_PAGE,
            leave("com.android.settings", "com.android.settings.SubSettings", listOf("App info", "Force stop", "Uninstall"), found = true)
        )
        // A content change on the same page counts too.
        assertEquals(
            AlarmGuardPolicy.WindowAction.LEAVE_SETTINGS_PAGE,
            leave("com.android.settings", "com.android.settings.SubSettings", emptyList(), found = true, state = false)
        )
        assertEquals(
            AlarmGuardPolicy.WindowAction.NONE,
            leave("com.android.settings", "com.android.settings.SubSettings", listOf("App info", "WhatsApp"))
        )
    }

    @Test
    fun `home screen is left alone except its uninstall dialog for us`() {
        val l = AlarmGuardPolicy.WindowAction.LEAVE_SETTINGS_PAGE
        val n = AlarmGuardPolicy.WindowAction.NONE
        assertTrue(AlarmGuardPolicy.isWatchedPackage("com.android.launcher"))
        assertEquals(n, leave("com.android.launcher", "com.android.launcher.Launcher", listOf("Amal Tracker", "WhatsApp")))
        assertEquals(l, leave("com.android.launcher", "android.app.AlertDialog", listOf("Uninstall Amal Tracker?", "Cancel", "Uninstall")))
        assertEquals(l, leave("com.miui.home", "x.Dialog", listOf("Amal Tracker", "আনইনস্টল")))
        // Another app's uninstall dialog, or a mere content change, is not ours.
        assertEquals(n, leave("com.android.launcher", "android.app.AlertDialog", listOf("Uninstall WhatsApp?", "Uninstall")))
        assertEquals(n, leave("com.android.launcher", "x", listOf("Amal Tracker", "Uninstall"), found = true, state = false))
    }

    @Test
    fun `other apps are never touched`() {
        assertFalse(AlarmGuardPolicy.isWatchedPackage("com.whatsapp"))
        assertEquals(
            AlarmGuardPolicy.WindowAction.NONE,
            AlarmGuardPolicy.actionFor("com.whatsapp", "x", listOf("Amal Tracker", "Power off", "Restart"), own, label)
        )
        assertEquals(
            AlarmGuardPolicy.WindowAction.NONE,
            AlarmGuardPolicy.actionFor(own, "x", listOf("Power off", "Restart"), own, label)
        )
    }

    @Test
    fun `locked volume is at least 80 percent`() {
        assertEquals(12, AlarmGuardPolicy.lockedVolume(3, 15))
        assertEquals(15, AlarmGuardPolicy.lockedVolume(15, 15))
        assertEquals(13, AlarmGuardPolicy.lockedVolume(13, 15))
        assertEquals(5, AlarmGuardPolicy.lockedVolume(5, 0))
    }

    @Test
    fun `bulk cancel keeps the occurrence whose mission rings`() {
        fun keep(
            ruleId: String = "fajr",
            sessionRule: String? = "fajr",
            missionRequired: Boolean = true,
            terminal: Boolean = false,
            createdAt: Long = now - 5 * minute
        ) = AlarmGuardPolicy.ringingOccurrenceToKeep(
            ruleId, sessionRule, "fajr_1", missionRequired, terminal, createdAt, now
        )
        assertEquals("fajr_1", keep())
        assertNull(keep(ruleId = "isha"))
        assertNull(keep(sessionRule = null))
        assertNull(keep(missionRequired = false))
        assertNull(keep(terminal = true))
        // A session stuck for hours does not keep old data forever.
        assertNull(keep(createdAt = now - 181 * minute))
    }

    @Test
    fun `restart watch starts a killed mission again and stops when it ends`() {
        fun decide(
            enabled: Boolean = true,
            matches: Boolean = true,
            missionRequired: Boolean = true,
            terminal: Boolean = false,
            occurrenceTerminal: Boolean = false,
            hasData: Boolean = true,
            createdAt: Long = now - 2 * minute,
            alive: Boolean = false
        ) = AlarmGuardPolicy.restartDecision(
            enabled, matches, missionRequired, terminal, occurrenceTerminal, hasData, createdAt, alive, now
        )
        val restart = AlarmGuardPolicy.RestartDecision.RESTART
        val keep = AlarmGuardPolicy.RestartDecision.KEEP_WATCHING
        val stop = AlarmGuardPolicy.RestartDecision.STOP
        assertEquals(restart, decide())
        assertEquals(keep, decide(alive = true))
        assertEquals(stop, decide(enabled = false))
        assertEquals(stop, decide(matches = false))
        assertEquals(stop, decide(missionRequired = false))
        assertEquals(stop, decide(terminal = true))
        assertEquals(stop, decide(occurrenceTerminal = true))
        assertEquals(stop, decide(hasData = false))
        assertEquals(stop, decide(createdAt = now - 31 * minute))
    }

    @Test
    fun `running apps sheet with a Stop button is closed`() {
        val close = AlarmGuardPolicy.WindowAction.CLOSE_POWER_MENU
        val n = AlarmGuardPolicy.WindowAction.NONE
        // Samsung: Recents > "1 active in background" > sheet.
        val samsung = listOf(
            "Check background activity",
            "These apps and services are active while running in the background.",
            "Amal Tracker", "15 minutes", "Stop", "Done"
        )
        assertEquals(close, AlarmGuardPolicy.actionFor("com.android.systemui", "x.Dialog", samsung, own, label))
        assertEquals(close, AlarmGuardPolicy.actionFor("com.sec.android.app.launcher", "x.Dialog", samsung, own, label))
        // AOSP "Active apps" dialog.
        assertEquals(close, AlarmGuardPolicy.actionFor("com.android.systemui", "x", listOf("Active apps", "Amal Tracker", "Stop"), own, label))
        // Another app in the sheet, or our name without the sheet, is left.
        assertEquals(n, AlarmGuardPolicy.actionFor("com.android.systemui", "x", listOf("Check background activity", "WhatsApp", "Stop"), own, label))
        assertEquals(n, AlarmGuardPolicy.actionFor("com.android.systemui", "x", listOf("Amal Tracker", "Fajr alarm"), own, label))
    }
}
