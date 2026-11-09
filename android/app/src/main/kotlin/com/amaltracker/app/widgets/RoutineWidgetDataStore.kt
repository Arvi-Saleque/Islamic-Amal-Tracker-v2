package com.amaltracker.app.widgets

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.time.LocalDate
import java.time.OffsetDateTime

/**
 * The "আজকের রুটিন" widget's data (W5): the app's snapshot
 * (`routine_widget_snapshot_json`, written by Dart), plus the widget's own
 * optimistic marks and the last mark it can still take back ("ফিরিয়ে নিন").
 *
 * Marks go through the amal and dhikir widget queues, so the app applies
 * them exactly like taps on those widgets. Undo works while the mark is
 * still in the queue (the app takes the queue when it opens).
 */
object RoutineWidgetDataStore {
    private const val PREFERENCES_NAME = "HomeWidgetPreferences"
    const val SNAPSHOT_KEY = "routine_widget_snapshot_json"
    private const val UNDO_KEY = "routine_widget_undo_json"
    const val UNDO_WINDOW_MS = 8_000L
    private const val SOURCE = "android_routine_widget"

    private val lock = Any()

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)

    /** Today's snapshot, or null (none yet, or from another day). */
    fun readCurrentSnapshot(context: Context): JSONObject? {
        val raw = prefs(context).getString(SNAPSHOT_KEY, null) ?: return null
        val json = try {
            JSONObject(raw)
        } catch (_: Exception) {
            return null
        }
        return if (WidgetSnapshotDate.isCurrent(json.optString("snapshotDateIso"))) json else null
    }

    fun hasAnySnapshot(context: Context): Boolean = prefs(context).contains(SNAPSHOT_KEY)

    /** The app's language from the last routine (or amal) snapshot of any day; empty if none. */
    fun lastLocaleCode(context: Context): String {
        for (key in listOf(SNAPSHOT_KEY, DailyAmalWidgetDataStore.SNAPSHOT_KEY)) {
            val raw = prefs(context).getString(key, null) ?: continue
            val code = try {
                JSONObject(raw).optString("localeCode")
            } catch (_: Exception) {
                ""
            }
            if (code.isNotEmpty()) return code
        }
        return ""
    }

    /** The mark that can still be taken back, or null. */
    fun pendingUndo(context: Context, nowMs: Long = System.currentTimeMillis()): JSONObject? {
        val raw = prefs(context).getString(UNDO_KEY, null) ?: return null
        val json = try {
            JSONObject(raw)
        } catch (_: Exception) {
            return null
        }
        return if (nowMs - json.optLong("at", 0L) in 0 until UNDO_WINDOW_MS) json else null
    }

    /** Marks an amal row done. False when it is not open (or no snapshot). */
    fun markAmalDone(context: Context, itemId: String): Boolean {
        synchronized(lock) {
            val snapshot = readCurrentSnapshot(context) ?: return false
            val row = findRow(snapshot, "amal", itemId) ?: return false
            if (row.optString("state") == "done") return false
            row.put("state", "done")
            writeSnapshot(context, snapshot)
            DailyAmalWidgetDataStore.appendPendingAction(
                context,
                AmalWidgetActionEvent(
                    id = "routine_widget_${System.currentTimeMillis()}",
                    type = "mark_daily_amal_done",
                    trackerItemId = itemId,
                    dateIso = LocalDate.now().toString(),
                    createdAtIso = OffsetDateTime.now().toString(),
                    source = SOURCE
                )
            )
            val removed = amalSnapshotItem(context, itemId)
            DailyAmalWidgetDataStore.optimisticallyMarkItemDone(context, itemId)
            saveUndo(
                context,
                JSONObject()
                    .put("kind", "amal")
                    .put("id", itemId)
                    .put("title", row.optString("title"))
                    .put("at", System.currentTimeMillis())
                    .put("amalItem", removed ?: JSONObject.NULL)
            )
            return true
        }
    }

    /** Adds one to a dhikr row. False when there is no such row. */
    fun incrementDhikr(context: Context, itemId: String): Boolean {
        synchronized(lock) {
            val snapshot = readCurrentSnapshot(context) ?: return false
            val row = findRow(snapshot, "dhikr", itemId) ?: return false
            setDhikrCount(snapshot, row, row.optInt("count", 0) + 1)
            writeSnapshot(context, snapshot)
            DhikirWidgetDataStore.appendPendingAction(
                context,
                AmalWidgetActionEvent(
                    id = "routine_widget_${System.currentTimeMillis()}",
                    type = "increment_dhikir_count",
                    trackerItemId = itemId,
                    dateIso = LocalDate.now().toString(),
                    createdAtIso = OffsetDateTime.now().toString(),
                    source = SOURCE
                )
            )
            DhikirWidgetDataStore.optimisticallyIncrementCount(context, itemId)
            saveUndo(
                context,
                JSONObject()
                    .put("kind", "dhikr")
                    .put("id", itemId)
                    .put("title", row.optString("title"))
                    .put("at", System.currentTimeMillis())
            )
            return true
        }
    }

    /**
     * Marks a prayer part (fard as jamaat / awal / late, or a sunnah) through
     * the prayer widget's queue, so both widgets and the app agree. [title]
     * is what the undo bar shows. False when it was already marked.
     */
    fun markPrayerPart(
        context: Context,
        prayerKey: String,
        partId: String,
        partType: String,
        dateIso: String?,
        title: String
    ): Boolean {
        synchronized(lock) {
            if (!PrayerWidgetActionReceiver.markPart(context, prayerKey, partId, partType, dateIso)) return false
            saveUndo(
                context,
                JSONObject()
                    .put("kind", "prayer")
                    .put("id", partId)
                    .put("title", title)
                    .put("at", System.currentTimeMillis())
            )
            return true
        }
    }

    /**
     * Takes back the last mark if it is still in its queue. Returns false
     * when there is nothing to take back (too late, or the app took it).
     */
    fun undo(context: Context): Boolean {
        synchronized(lock) {
            val record = pendingUndo(context) ?: return false
            prefs(context).edit().remove(UNDO_KEY).commit()
            val itemId = record.optString("id")
            when (record.optString("kind")) {
                "amal" -> {
                    if (!removeLastQueued(context, DailyAmalWidgetDataStore.PENDING_ACTIONS_KEY, itemId, decrement = false)) {
                        return false
                    }
                    readCurrentSnapshot(context)?.let { snapshot ->
                        findRow(snapshot, "amal", itemId)?.put("state", "open")
                        writeSnapshot(context, snapshot)
                    }
                    restoreAmalItem(context, record.optJSONObject("amalItem"))
                }
                "dhikr" -> {
                    if (!removeLastQueued(context, DhikirWidgetDataStore.PENDING_ACTIONS_KEY, itemId, decrement = true)) {
                        return false
                    }
                    readCurrentSnapshot(context)?.let { snapshot ->
                        findRow(snapshot, "dhikr", itemId)?.let { row ->
                            setDhikrCount(snapshot, row, (row.optInt("count", 0) - 1).coerceAtLeast(0))
                        }
                        writeSnapshot(context, snapshot)
                    }
                    DhikirWidgetDataStore.optimisticallyIncrementCount(context, itemId, -1)
                }
                "prayer" -> PrayerWidgetActionReceiver.undoLast(context)
                else -> return false
            }
            return true
        }
    }

    private fun saveUndo(context: Context, record: JSONObject) {
        prefs(context).edit().putString(UNDO_KEY, record.toString()).commit()
    }

    private fun writeSnapshot(context: Context, snapshot: JSONObject) {
        prefs(context).edit().putString(SNAPSHOT_KEY, snapshot.toString()).commit()
    }

    private fun findRow(snapshot: JSONObject, kind: String, id: String): JSONObject? {
        val rows = snapshot.optJSONArray("rows") ?: return null
        for (i in 0 until rows.length()) {
            val row = rows.optJSONObject(i) ?: continue
            if (row.optString("kind") == kind && row.optString("id") == id) return row
        }
        return null
    }

    /** Updates a dhikr row's count, its label and done state (every copy of the item). */
    private fun setDhikrCount(snapshot: JSONObject, row: JSONObject, count: Int) {
        val rows = snapshot.optJSONArray("rows") ?: return
        val locale = snapshot.optString("localeCode")
        val id = row.optString("id")
        for (i in 0 until rows.length()) {
            val r = rows.optJSONObject(i) ?: continue
            if (r.optString("kind") != "dhikr" || r.optString("id") != id) continue
            val target = r.optInt("target", 0)
            r.put("count", count)
            r.put("countLabel", WidgetThemeUtils.localizeDigits(if (target > 0) "$count/$target" else "$count", locale))
            r.put("state", if (target in 1..count) "done" else "open")
        }
    }

    /** Removes the last unsynced queue entry of [itemId] (or one from its amount). */
    private fun removeLastQueued(context: Context, key: String, itemId: String, decrement: Boolean): Boolean {
        val raw = prefs(context).getString(key, "[]") ?: "[]"
        val queue = try {
            JSONArray(raw)
        } catch (_: Exception) {
            return false
        }
        for (i in queue.length() - 1 downTo 0) {
            val entry = queue.optJSONObject(i) ?: continue
            if (entry.optString("trackerItemId") != itemId || entry.optBoolean("synced", false)) continue
            val amount = entry.optInt("amount", 1)
            val next = JSONArray()
            for (j in 0 until queue.length()) {
                if (j != i) {
                    queue.optJSONObject(j)?.let { next.put(it) }
                } else if (decrement && amount > 1) {
                    next.put(JSONObject(entry.toString()).put("amount", amount - 1))
                }
            }
            prefs(context).edit().putString(key, next.toString()).commit()
            return true
        }
        return false
    }

    /** The amal widget's entry for [itemId] (to put back on undo). */
    private fun amalSnapshotItem(context: Context, itemId: String): JSONObject? {
        val raw = prefs(context).getString(DailyAmalWidgetDataStore.SNAPSHOT_KEY, null) ?: return null
        val items = try {
            JSONObject(raw).optJSONArray("pendingItems")
        } catch (_: Exception) {
            null
        } ?: return null
        for (i in 0 until items.length()) {
            val item = items.optJSONObject(i) ?: continue
            if (item.optString("trackerItemId") == itemId) return JSONObject(item.toString())
        }
        return null
    }

    /** Puts an amal item back on the amal widget after an undo. */
    private fun restoreAmalItem(context: Context, item: JSONObject?) {
        if (item == null) return
        val raw = prefs(context).getString(DailyAmalWidgetDataStore.SNAPSHOT_KEY, null) ?: return
        val json = try {
            JSONObject(raw)
        } catch (_: Exception) {
            return
        }
        val items = json.optJSONArray("pendingItems") ?: JSONArray()
        items.put(item)
        json.put("pendingItems", items)
        val locale = json.optString("localeCode")
        val total = json.optInt("totalCount", 0)
        val done = (json.optInt("doneCount", 0) - 1).coerceAtLeast(0)
        json.put("doneCount", done)
        if (total > 0) json.put("progressLabel", WidgetThemeUtils.localizeDigits("$done/$total", locale))
        json.put(
            "remainingLabel",
            if (locale == "bn") "${WidgetThemeUtils.localizeDigits(items.length().toString(), locale)} বাকি"
            else "${items.length()} left"
        )
        prefs(context).edit().putString(DailyAmalWidgetDataStore.SNAPSHOT_KEY, json.toString()).commit()
    }
}
