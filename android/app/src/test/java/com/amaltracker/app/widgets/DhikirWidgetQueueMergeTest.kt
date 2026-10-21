package com.amaltracker.app.widgets

import org.json.JSONArray
import org.junit.Assert.assertEquals
import org.junit.Test

class DhikirWidgetQueueMergeTest {
    private fun tap(
        id: String,
        item: String = "item-1",
        date: String = "2026-10-21",
        source: String = "android_home_widget",
        amount: Int = 1
    ) = AmalWidgetActionEvent(
        id = id,
        type = "increment_dhikir_count",
        trackerItemId = item,
        dateIso = date,
        createdAtIso = "2026-10-21T10:00:00+06:00",
        source = source,
        amount = amount
    )

    @Test
    fun `taps on the same item and day become one entry with the total`() {
        var queue = JSONArray()
        repeat(150) { queue = DhikirWidgetDataStore.appendOrMerge(queue, tap("t$it"), 100) }

        assertEquals(1, queue.length())
        val entry = queue.getJSONObject(0)
        assertEquals("t0", entry.getString("id"))
        assertEquals(150, entry.getInt("amount"))
    }

    @Test
    fun `different items, days or sources are separate entries`() {
        var queue = JSONArray()
        queue = DhikirWidgetDataStore.appendOrMerge(queue, tap("a"), 100)
        queue = DhikirWidgetDataStore.appendOrMerge(queue, tap("b", item = "item-2"), 100)
        queue = DhikirWidgetDataStore.appendOrMerge(queue, tap("c", item = "item-2", date = "2026-10-22"), 100)
        queue = DhikirWidgetDataStore.appendOrMerge(
            queue,
            tap("d", item = "item-2", date = "2026-10-22", source = "android_dhikr_reminder", amount = 11),
            100
        )

        assertEquals(4, queue.length())
        assertEquals(11, queue.getJSONObject(3).getInt("amount"))
    }

    @Test
    fun `a reminder amount adds to a merged entry`() {
        var queue = JSONArray()
        queue = DhikirWidgetDataStore.appendOrMerge(
            queue,
            tap("r1", source = "android_dhikr_reminder", amount = 11),
            100
        )
        queue = DhikirWidgetDataStore.appendOrMerge(
            queue,
            tap("r2", source = "android_dhikr_reminder", amount = 11),
            100
        )
        assertEquals(1, queue.length())
        assertEquals(22, queue.getJSONObject(0).getInt("amount"))
    }

    @Test
    fun `the cap still applies to entries that cannot merge`() {
        var queue = JSONArray()
        repeat(5) { queue = DhikirWidgetDataStore.appendOrMerge(queue, tap("t$it", item = "i$it"), 3) }
        assertEquals(3, queue.length())
        assertEquals("t2", queue.getJSONObject(0).getString("id"))
    }
}
