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

    @Test
    fun `jamaat split - takbir-e-ula, masbuq, awal`() {
        val types = FardButtons.parse(
            JSONArray().put("fard_takbir_ula").put("fard_masbuq").put("fard_awal")
        )
        assertEquals(listOf(FardButtons.TAKBIR_ULA, FardButtons.MASBUQ, FardButtons.AWAL), types)
        // An old "jamaah" mark selects takbir-e-ula; masbuq its own button.
        assertEquals(0, types.indexOf(FardButtons.typeForStatus("jamaah", types)))
        assertEquals(1, types.indexOf(FardButtons.typeForStatus("masbuq", types)))
        // "late" is not on the widget then: nothing selected.
        assertEquals(-1, types.indexOf(FardButtons.typeForStatus("late", types)))
        // Split off again: a masbuq mark shows on the jamaat button.
        assertEquals(FardButtons.JAMAAH, FardButtons.typeForStatus("masbuq"))
    }
}
