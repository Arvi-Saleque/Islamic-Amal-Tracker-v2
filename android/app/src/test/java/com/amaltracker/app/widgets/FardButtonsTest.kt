package com.amaltracker.app.widgets

import org.json.JSONArray
import org.junit.Assert.assertEquals
import org.junit.Test

/** The widgets' fard buttons follow the snapshot (gender plan, 2026-11-17). */
class FardButtonsTest {
    @Test
    fun `old snapshots and junk give all three`() {
        assertEquals(FardButtons.DEFAULT, FardButtons.parse(null))
        assertEquals(FardButtons.DEFAULT, FardButtons.parse(JSONArray()))
        assertEquals(FardButtons.DEFAULT, FardButtons.parse(JSONArray().put("nope")))
    }

    @Test
    fun `a woman's snapshot has no jamaat button`() {
        val types = FardButtons.parse(JSONArray().put("fard_awal").put("fard_late"))
        assertEquals(listOf(FardButtons.AWAL, FardButtons.LATE), types)
        // A marked prayer selects its button; a plain "prayed" is awal.
        assertEquals(0, types.indexOf(FardButtons.typeForStatus("awal")))
        assertEquals(0, types.indexOf(FardButtons.typeForStatus("prayed")))
        assertEquals(1, types.indexOf(FardButtons.typeForStatus("late")))
        assertEquals(-1, types.indexOf(FardButtons.typeForStatus("jamaah")))
    }
}
