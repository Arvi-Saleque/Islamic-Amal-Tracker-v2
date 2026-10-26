package com.amaltracker.app.widgets

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class DhikirWidgetRolloverTest {
    private fun snapshot(date: String) = JSONObject()
        .put("snapshotDateIso", date)
        .put("title", "DHIKIR")
        .put(
            "items",
            JSONArray()
                .put(JSONObject().put("trackerItemId", "a").put("completedCount", 33).put("targetCount", 33))
                .put(JSONObject().put("trackerItemId", "b").put("completedCount", 7).put("targetCount", 100))
        )

    @Test
    fun `yesterday's items carry over with counts at zero`() {
        val rolled = DhikirWidgetDataStore.rolledOverSnapshot(snapshot("2026-10-20"), "2026-10-21")!!

        assertEquals("2026-10-21", rolled.getString("snapshotDateIso"))
        assertEquals("DHIKIR", rolled.getString("title"))
        val items = rolled.getJSONArray("items")
        assertEquals(2, items.length())
        assertEquals(0, items.getJSONObject(0).getInt("completedCount"))
        assertEquals(33, items.getJSONObject(0).getInt("targetCount"))
        assertEquals(0, items.getJSONObject(1).getInt("completedCount"))
    }

    @Test
    fun `a snapshot from today or the future is not rolled`() {
        assertNull(DhikirWidgetDataStore.rolledOverSnapshot(snapshot("2026-10-21"), "2026-10-21"))
        assertNull(DhikirWidgetDataStore.rolledOverSnapshot(snapshot("2026-10-22"), "2026-10-21"))
        assertNull(DhikirWidgetDataStore.rolledOverSnapshot(snapshot("garbage"), "2026-10-21"))
    }
}
