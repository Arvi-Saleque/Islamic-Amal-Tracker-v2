package com.amaltracker.app.widgets

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Test

/** Routine widget rows per routine time and day (routine review #7, #9, 2026-11-18). */
class RoutineWidgetDataStoreRowsTest {
    private fun dhikr(slot: String, count: Int, target: Int, slotOwn: Boolean, date: String = "") =
        JSONObject()
            .put("kind", "dhikr")
            .put("id", "d1")
            .put("slot", slot)
            .put("slotOwn", slotOwn)
            .put("dateIso", date)
            .put("count", count)
            .put("target", target)

    private fun snapshot(vararg rows: JSONObject) =
        JSONObject().put("localeCode", "en").put("rows", JSONArray().apply { rows.forEach { put(it) } })

    @Test
    fun aCountInATimeChangesTheDayRowsAndThatTimesOwnRow() {
        val fajr = dhikr("after_fajr", 10, 11, slotOwn = true)
        val maghrib = dhikr("after_maghrib", 3, 11, slotOwn = true)
        val day = dhikr("time:x", 20, 33, slotOwn = false)
        val snap = snapshot(fajr, maghrib, day)

        RoutineWidgetDataStore.addDhikrCount(snap, "d1", "after_fajr", "", 1)

        assertEquals(11, fajr.optInt("count"))
        assertEquals("done", fajr.optString("state"))
        assertEquals("11/11", fajr.optString("countLabel"))
        assertEquals(3, maghrib.optInt("count"))
        assertEquals(21, day.optInt("count"))
        assertEquals("open", day.optString("state"))
    }

    @Test
    fun lastNightsRowsAreAnotherDay() {
        val tonight = dhikr("after_isha", 0, 11, slotOwn = true)
        val lastNight = dhikr("after_isha", 5, 11, slotOwn = true, date = "2026-11-17")
        val snap = snapshot(lastNight, tonight)

        assertSame(tonight, RoutineWidgetDataStore.findRow(snap, "dhikr", "d1", "after_isha", ""))
        assertSame(lastNight, RoutineWidgetDataStore.findRow(snap, "dhikr", "d1", "after_isha", "2026-11-17"))
        assertNull(RoutineWidgetDataStore.findRow(snap, "dhikr", "d1", "after_fajr", ""))

        RoutineWidgetDataStore.addDhikrCount(snap, "d1", "after_isha", "2026-11-17", 1)
        assertEquals(6, lastNight.optInt("count"))
        assertEquals(0, tonight.optInt("count"))
    }

    @Test
    fun progressLeavesLastNightOutAndCountsATimeTargetPerTime() {
        val snap = snapshot(
            dhikr("after_fajr", 11, 11, slotOwn = true).put("state", "done"),
            dhikr("after_maghrib", 0, 11, slotOwn = true).put("state", "open"),
            dhikr("after_isha", 11, 11, slotOwn = true, date = "2026-11-17").put("state", "done")
        )
        assertEquals(50, RoutineWidgetRows.progressPercent(snap))
    }
}
