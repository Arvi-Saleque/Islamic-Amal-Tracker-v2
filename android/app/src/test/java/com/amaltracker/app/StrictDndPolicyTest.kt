package com.amaltracker.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class StrictDndPolicyTest {
    private val all = StrictDndPolicy.FILTER_ALL
    private val priority = StrictDndPolicy.FILTER_PRIORITY
    private val alarmsOnly = 4

    @Test
    fun turnsOnOnlyFromNormalMode() {
        assertEquals(StrictDndPolicy.Action.TurnOn, StrictDndPolicy.decide(true, false, all, -1))
        // The user has DND on already: leave it alone.
        assertEquals(StrictDndPolicy.Action.None, StrictDndPolicy.decide(true, false, alarmsOnly, -1))
        assertEquals(StrictDndPolicy.Action.None, StrictDndPolicy.decide(true, true, priority, all))
    }

    @Test
    fun restoresOnlyWhatItSet() {
        assertEquals(StrictDndPolicy.Action.Restore, StrictDndPolicy.decide(false, true, priority, all))
        // The user changed the mode meanwhile: keep theirs.
        assertEquals(StrictDndPolicy.Action.Forget, StrictDndPolicy.decide(false, true, all, all))
        assertEquals(StrictDndPolicy.Action.Forget, StrictDndPolicy.decide(false, true, alarmsOnly, all))
        assertEquals(StrictDndPolicy.Action.None, StrictDndPolicy.decide(false, false, priority, -1))
    }

    @Test
    fun sleepPlanAndDndFlag() {
        val sleep = StrictLockConfig.parse(
            """{"kind":"sleep","dnd":true,"windows":[{"id":"sleep@2026-11-02","day":"2026-11-02","startMs":10,"endMs":100,"title":"Sleep"}],"blocked":["a"]}"""
        )
        val salah = StrictLockConfig.parse("""{"windows":[{"id":"x","prayer":"isha","day":"d","startMs":10,"endMs":50}],"blocked":["a"]}""")
        assertEquals("sleep", sleep.kind)
        assertTrue(sleep.dnd)
        assertFalse(salah.dnd)
        assertFalse(sleep.canMarkPrayed)
        assertTrue(StrictLockPolicy.wantsDnd(StrictLockPolicy.activeLocks(listOf(salah, sleep), 20, emptySet())))
        assertFalse(StrictLockPolicy.wantsDnd(StrictLockPolicy.activeLocks(listOf(salah, sleep), 20, setOf("sleep@2026-11-02"))))
        // Salah first when both lock the same app.
        assertEquals("salah", StrictLockPolicy.blockingLock(listOf(salah, sleep), "a", 20, emptySet(), emptyMap())?.config?.kind)
        assertEquals("sleep", StrictLockPolicy.blockingLock(listOf(salah, sleep), "a", 60, emptySet(), emptyMap())?.config?.kind)
    }
}
