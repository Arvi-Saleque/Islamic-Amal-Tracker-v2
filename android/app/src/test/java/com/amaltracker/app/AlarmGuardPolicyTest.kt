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
}
