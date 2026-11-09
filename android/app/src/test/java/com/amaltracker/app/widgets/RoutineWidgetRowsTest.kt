package com.amaltracker.app.widgets

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class RoutineWidgetRowsTest {
    private fun row(kind: String, id: String, start: Int) =
        JSONObject().put("kind", kind).put("id", id).put("start", start)

    private val snapshot = JSONObject().put(
        "rows",
        JSONArray()
            .put(row("prayer", "fajr", 300))
            .put(row("time", "b1", 600))
            .put(row("amal", "a1", 600))
            .put(row("prayer", "asr", 930))
            .put(row("time", "b2", 960))
            .put(row("dhikr", "d1", 960))
    )

    private fun ids(list: List<RoutineDisplayRow>) =
        list.map { if (it.isNow) "NOW" else it.row!!.optString("id") }

    @Test
    fun nowLineGoesBeforeTheNextTimeAndKeepsItemsUnderTheirTime() {
        assertEquals(
            listOf("fajr", "b1", "a1", "NOW", "asr", "b2", "d1"),
            ids(RoutineWidgetRows.displayRows(snapshot, 700))
        )
        assertEquals(3, RoutineWidgetRows.nowIndex(RoutineWidgetRows.displayRows(snapshot, 700)))
    }

    @Test
    fun nowLineFirstBeforeFajrAndLastAfterEverything() {
        assertEquals("NOW", ids(RoutineWidgetRows.displayRows(snapshot, 100)).first())
        assertEquals("NOW", ids(RoutineWidgetRows.displayRows(snapshot, 1300)).last())
    }

    @Test
    fun currentAndNextPrayer() {
        val (current, next) = RoutineWidgetRows.currentAndNextPrayer(snapshot, 700)
        assertEquals("fajr", current!!.optString("id"))
        assertEquals("asr", next!!.optString("id"))
        val (before, first) = RoutineWidgetRows.currentAndNextPrayer(snapshot, 100)
        assertNull(before)
        assertEquals("fajr", first!!.optString("id"))
    }

    @Test
    fun nextStartIsTheNextRowStart() {
        assertEquals(930, RoutineWidgetRows.nextStart(snapshot, 700))
        assertTrue(RoutineWidgetRows.nextStart(snapshot, 1300) == null)
    }

    private fun stated(kind: String, id: String, state: String) =
        JSONObject().put("kind", kind).put("id", id).put("start", 0).put("state", state)

    @Test
    fun widgetPrayerMarksShowBeforeTheAppSyncs() {
        val snap = JSONObject().put(
            "rows",
            JSONArray()
                .put(stated("prayer", "fajr", "open"))
                .put(stated("prayer", "dhuhr", "open"))
                .put(stated("prayer", "asr", "kaza"))
                .put(stated("prayer", "isha", "open"))
        )
        RoutineWidgetRows.withPrayerMarks(
            snap,
            mapOf("fajr" to "jamaah", "dhuhr" to "awal", "asr" to "jamaah", "isha" to "not_marked"),
            "Jamaat"
        )
        val rows = snap.getJSONArray("rows")
        assertEquals("done", rows.getJSONObject(0).getString("state"))
        assertEquals("Jamaat ✓", rows.getJSONObject(0).getString("stateLabel"))
        assertEquals("✓", rows.getJSONObject(1).getString("stateLabel"))
        // The app's kaza stays; an unmarked prayer stays open.
        assertEquals("kaza", rows.getJSONObject(2).getString("state"))
        assertEquals("open", rows.getJSONObject(3).getString("state"))
    }

    @Test
    fun progressCountsPrayersAndEachItemOnce() {
        val snap = JSONObject().put(
            "rows",
            JSONArray()
                .put(stated("prayer", "fajr", "done"))
                .put(stated("prayer", "dhuhr", "kaza"))
                .put(stated("prayer", "asr", "excused"))
                .put(stated("prayer", "isha", "open"))
                .put(stated("amal", "a1", "done"))
                .put(stated("amal", "a1", "done"))
                .put(stated("dhikr", "d1", "open"))
        )
        // (fajr + dhuhr + a1) / (fajr, dhuhr, isha, a1, d1) = 3/5
        assertEquals(60, RoutineWidgetRows.progressPercent(snap))
    }

    private fun window(key: String, start: Long, end: Long) =
        PrayerWidgetPrayerSnapshot(key, key, "", "", start, end, false, emptyList())

    @Test
    fun activeWindowNextWindowAndHowMuchHasPassed() {
        val prayers = listOf(window("maghrib", 1_000, 2_000), window("isha", 3_000, 7_000))
        assertEquals("maghrib", RoutineWidgetRows.activePrayer(prayers, 1_500)?.prayerKey)
        assertNull(RoutineWidgetRows.activePrayer(prayers, 2_500))
        assertEquals("isha", RoutineWidgetRows.nextPrayer(prayers, 2_500)?.prayerKey)
        assertEquals(25, RoutineWidgetRows.windowPercent(prayers[1], 4_000))
        assertEquals(100, RoutineWidgetRows.windowPercent(prayers[1], 9_000))
    }

    @Test
    fun focusIsTheOpenItemOfTheLatestStartedTimeElseTheNextTime() {
        val snap = JSONObject().put(
            "rows",
            JSONArray()
                .put(stated("time", "b1", "open").put("start", 300))
                .put(stated("amal", "a1", "open").put("start", 300))
                .put(stated("time", "b2", "open").put("start", 600))
                .put(stated("amal", "a2", "done").put("start", 600))
                .put(stated("dhikr", "d2", "open").put("start", 600))
                .put(stated("prayer", "asr", "open").put("start", 900))
        )
        val now = RoutineWidgetRows.focus(snap, 700)
        assertEquals("d2", now.item?.optString("id"))
        assertEquals("b2", now.parent?.optString("id"))
        assertEquals("asr", now.next?.optString("id"))
        // Before b2 starts, b1's open amal; before everything, only the next.
        assertEquals("a1", RoutineWidgetRows.focus(snap, 400).item?.optString("id"))
        val early = RoutineWidgetRows.focus(snap, 100)
        assertNull(early.item)
        assertEquals("b1", early.next?.optString("id"))
    }
}
