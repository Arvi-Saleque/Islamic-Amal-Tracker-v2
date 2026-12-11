package com.amaltracker.app.widgets

import org.json.JSONObject

/** One list entry of the routine widget: the "now" line or a snapshot row. */
data class RoutineDisplayRow(val isNow: Boolean, val row: JSONObject?)

/**
 * What the short routine widget shows instead of the list: the open amal /
 * dhikr item of the latest time that has started ([item], under [parent]),
 * else the next prayer or time ([next]).
 */
data class RoutineFocus(val item: JSONObject?, val parent: JSONObject?, val next: JSONObject?)

/** Pure list rules of the routine widget (unit tested). */
object RoutineWidgetRows {
    /**
     * The snapshot rows with the "now" line put before the first prayer or
     * routine time that starts after [nowMinute] (items stay under their
     * time). At the end when everything has started.
     */
    fun displayRows(snapshot: JSONObject, nowMinute: Int): List<RoutineDisplayRow> {
        val rows = snapshot.optJSONArray("rows") ?: return emptyList()
        val out = ArrayList<RoutineDisplayRow>(rows.length() + 1)
        var placed = false
        for (i in 0 until rows.length()) {
            val row = rows.optJSONObject(i) ?: continue
            val kind = row.optString("kind")
            val topLevel = kind == "prayer" || kind == "time"
            if (!placed && topLevel && row.optInt("start", 0) > nowMinute) {
                out.add(RoutineDisplayRow(true, null))
                placed = true
            }
            out.add(RoutineDisplayRow(false, row))
        }
        if (!placed) out.add(RoutineDisplayRow(true, null))
        return out
    }

    /** See [RoutineFocus]. */
    fun focus(snapshot: JSONObject, nowMinute: Int): RoutineFocus {
        val rows = snapshot.optJSONArray("rows") ?: return RoutineFocus(null, null, null)
        var parent: JSONObject? = null
        var item: JSONObject? = null
        var itemParent: JSONObject? = null
        var itemStart = Int.MIN_VALUE
        var next: JSONObject? = null
        for (i in 0 until rows.length()) {
            val row = rows.optJSONObject(i) ?: continue
            val start = row.optInt("start", 0)
            when (row.optString("kind")) {
                "prayer", "time" -> {
                    if (row.optString("kind") == "time") parent = row
                    if (next == null && start > nowMinute) next = row
                }
                "amal", "dhikr" -> if (row.optString("state") != "done" && start <= nowMinute && start > itemStart) {
                    item = row
                    itemParent = parent
                    itemStart = start
                }
            }
        }
        return RoutineFocus(item, itemParent, next)
    }

    /** Index of the "now" line in [list] (where the widget scrolls to). */
    fun nowIndex(list: List<RoutineDisplayRow>): Int = list.indexOfFirst { it.isNow }.coerceAtLeast(0)

    /** The prayer whose time has come (last started), and the next one. */
    fun currentAndNextPrayer(snapshot: JSONObject, nowMinute: Int): Pair<JSONObject?, JSONObject?> {
        val rows = snapshot.optJSONArray("rows") ?: return null to null
        var current: JSONObject? = null
        var next: JSONObject? = null
        for (i in 0 until rows.length()) {
            val row = rows.optJSONObject(i) ?: continue
            if (row.optString("kind") != "prayer") continue
            if (row.optInt("start", 0) <= nowMinute) {
                current = row
            } else if (next == null) {
                next = row
            }
        }
        return current to next
    }

    /** Fard statuses that a widget mark gives (kaza / excused come from the app). */
    private val WIDGET_MARKED = setOf(
        "jamaah", "masbuq", "awal", "late", "prayed", "on_time", "completed_on_time", "late_within_time"
    )

    /**
     * Today's fard statuses from the prayer widget's data (prayer key ->
     * status). They include marks made on a widget that the app has not
     * applied yet. Empty when that data is for another day.
     */
    fun fardStatuses(prayer: PrayerWidgetSnapshot?, dateIso: String): Map<String, String> {
        if (prayer == null || prayer.snapshotDateIso != dateIso) return emptyMap()
        val out = HashMap<String, String>()
        for (p in prayer.prayers) {
            for (part in p.parts) {
                if (!part.isPrimary) continue
                if (part.dateIso != null && part.dateIso != dateIso) continue
                out[part.prayerKey] = part.status
            }
        }
        return out
    }

    /**
     * Marks the prayer rows of [snapshot] done that [statuses] show as
     * prayed but the app's snapshot does not yet (a widget mark not synced).
     * Changes [snapshot] in place and returns it.
     */
    fun withPrayerMarks(snapshot: JSONObject, statuses: Map<String, String>, jamaatLabel: String): JSONObject {
        if (statuses.isEmpty()) return snapshot
        val rows = snapshot.optJSONArray("rows") ?: return snapshot
        for (i in 0 until rows.length()) {
            val row = rows.optJSONObject(i) ?: continue
            if (row.optString("kind") != "prayer") continue
            val state = row.optString("state")
            if (state != "open" && state != "missed") continue
            val id = row.optString("id")
            val status = statuses[id] ?: (if (id == "jumuah") statuses["dhuhr"] else null) ?: continue
            if (status !in WIDGET_MARKED) continue
            row.put("state", "done")
            row.put("stateLabel", if (status == "jamaah" || status == "masbuq") "$jamaatLabel ✓" else "✓")
        }
        return snapshot
    }

    /**
     * Today's progress, 0-100, the app's rule: done (prayed or kaza, item
     * complete) / countable (prayers not excused + each amal and dhikr once).
     */
    fun progressPercent(snapshot: JSONObject): Int {
        val rows = snapshot.optJSONArray("rows") ?: return snapshot.optInt("progressPercent", 0)
        var countable = 0
        var done = 0
        val items = HashMap<String, Boolean>()
        for (i in 0 until rows.length()) {
            val row = rows.optJSONObject(i) ?: continue
            val state = row.optString("state")
            when (row.optString("kind")) {
                "prayer" -> if (state != "excused") {
                    countable++
                    if (state == "done" || state == "kaza") done++
                }
                "amal", "dhikr" -> {
                    // A time carried over past midnight belongs to the day
                    // before; a dhikr with its own target counts per time
                    // (routine review #7, #9), as the app counts.
                    if (row.optString("dateIso").isNotEmpty()) continue
                    var key = row.optString("kind") + ":" + row.optString("id")
                    if (row.optBoolean("slotOwn", false)) key += "@" + row.optString("slot")
                    if (key !in items) items[key] = state == "done"
                }
            }
        }
        countable += items.size
        done += items.values.count { it }
        return if (countable == 0) 0 else Math.round(done * 100.0 / countable).toInt()
    }

    /** The prayer window [nowMillis] is in (a forbidden time too), or null. */
    fun activePrayer(prayers: List<PrayerWidgetPrayerSnapshot>, nowMillis: Long): PrayerWidgetPrayerSnapshot? =
        prayers.firstOrNull { it.startMillis > 0 && it.endMillis > it.startMillis && nowMillis >= it.startMillis && nowMillis < it.endMillis }

    /** The first prayer window starting after [nowMillis], or null. */
    fun nextPrayer(prayers: List<PrayerWidgetPrayerSnapshot>, nowMillis: Long): PrayerWidgetPrayerSnapshot? =
        prayers.filter { it.startMillis > nowMillis }.minByOrNull { it.startMillis }

    /** How much of [prayer]'s window has passed at [nowMillis], 0-100. */
    fun windowPercent(prayer: PrayerWidgetPrayerSnapshot, nowMillis: Long): Int {
        val total = prayer.shownEndMillis - prayer.startMillis
        if (total <= 0) return 0
        return ((nowMillis - prayer.startMillis) * 100 / total).toInt().coerceIn(0, 100)
    }

    /** Minutes of the first prayer or time starting after [nowMinute], or null. */
    fun nextStart(snapshot: JSONObject, nowMinute: Int): Int? {
        val rows = snapshot.optJSONArray("rows") ?: return null
        var best: Int? = null
        for (i in 0 until rows.length()) {
            val row = rows.optJSONObject(i) ?: continue
            val start = row.optInt("start", 0)
            if (start > nowMinute && (best == null || start < best)) best = start
        }
        return best
    }
}
