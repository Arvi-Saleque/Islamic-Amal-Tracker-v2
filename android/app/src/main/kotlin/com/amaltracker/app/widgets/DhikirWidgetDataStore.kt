package com.amaltracker.app.widgets

import android.content.Context
import java.time.LocalDate
import org.json.JSONArray
import org.json.JSONObject

object DhikirWidgetDataStore {
    private const val PREFERENCES_NAME = "HomeWidgetPreferences"
    /** Safety cap only: taps on the same item and day are merged into one. */
    internal const val MAX_PENDING_ACTIONS = 500

    const val SNAPSHOT_KEY = "dhikir_widget_snapshot_json"
    const val PENDING_ACTIONS_KEY = "pending_dhikir_widget_actions_json"

    private val lock = Any()

    /**
     * Today's snapshot. After midnight, before the app has written a new one,
     * yesterday's items are carried over with their counts at 0, so the widget
     * keeps showing them and taps count for the new day.
     */
    fun readCurrentSnapshot(context: Context): JSONObject? {
        synchronized(lock) {
            val preferences = prefs(context)
            val raw = preferences.getString(SNAPSHOT_KEY, null) ?: return null
            val snapshot = try {
                JSONObject(raw)
            } catch (_: Exception) {
                return null
            }
            val today = WidgetSnapshotDate.todayIso()
            if (snapshot.optString("snapshotDateIso", "") == today) return snapshot
            val rolled = rolledOverSnapshot(snapshot, today) ?: return null
            preferences.edit().putString(SNAPSHOT_KEY, rolled.toString()).commit()
            return rolled
        }
    }

    /**
     * [snapshot] moved to [todayIso] with every count reset, or null when it
     * is not from an earlier day (a clock set back, a broken date).
     */
    internal fun rolledOverSnapshot(snapshot: JSONObject, todayIso: String): JSONObject? {
        val snapshotDate = try {
            LocalDate.parse(snapshot.optString("snapshotDateIso", ""))
        } catch (_: Exception) {
            return null
        }
        val today = try {
            LocalDate.parse(todayIso)
        } catch (_: Exception) {
            return null
        }
        if (!snapshotDate.isBefore(today)) return null

        val rolled = JSONObject(snapshot.toString()).put("snapshotDateIso", todayIso)
        val items = rolled.optJSONArray("items") ?: return rolled
        for (i in 0 until items.length()) {
            items.optJSONObject(i)?.put("completedCount", 0)
        }
        return rolled
    }

    fun isSnapshotCurrent(context: Context): Boolean {
        return readCurrentSnapshot(context) != null
    }

    fun appendPendingAction(context: Context, event: AmalWidgetActionEvent) {
        synchronized(lock) {
            val preferences = prefs(context)
            val current = preferences.getString(PENDING_ACTIONS_KEY, "[]") ?: "[]"
            val source = try {
                JSONArray(current)
            } catch (_: Exception) {
                JSONArray()
            }

            val next = appendOrMerge(source, event, MAX_PENDING_ACTIONS)
            preferences.edit().putString(PENDING_ACTIONS_KEY, next.toString()).commit()
        }
    }

    /**
     * Adds [event] to the queue. A count increment for the same item, day and
     * source as the last unsynced entry is added to that entry's amount, so a
     * long tasbih session while the app is closed stays one entry and nothing
     * is dropped. Dart removes only the amount it applied (by id), so a merge
     * into an entry it is applying right now is not lost.
     */
    internal fun appendOrMerge(
        source: JSONArray,
        event: AmalWidgetActionEvent,
        max: Int
    ): JSONArray {
        val last = if (source.length() > 0) source.optJSONObject(source.length() - 1) else null
        if (last != null && canMerge(last, event)) {
            val merged = JSONArray()
            for (i in 0 until source.length() - 1) {
                source.optJSONObject(i)?.let { merged.put(it) }
            }
            val amount = last.optInt("amount", 1).coerceAtLeast(1) + event.amount
            merged.put(
                JSONObject(last.toString())
                    .put("amount", amount)
                    .put("createdAtIso", event.createdAtIso)
            )
            return merged
        }

        val compact = JSONArray()
        val start = maxOf(0, source.length() - max + 1)
        for (i in start until source.length()) {
            source.optJSONObject(i)?.let { compact.put(it) }
        }
        compact.put(event.toJson())
        return compact
    }

    private fun canMerge(last: JSONObject, event: AmalWidgetActionEvent): Boolean =
        event.type == INCREMENT_TYPE &&
            last.optString("type") == INCREMENT_TYPE &&
            !last.optBoolean("synced", false) &&
            last.optString("trackerItemId") == event.trackerItemId &&
            last.optString("dateIso") == event.dateIso &&
            last.optString("routineSlot") == (event.routineSlot ?: "") &&
            last.optString("source", "android_home_widget") == event.source

    private const val INCREMENT_TYPE = "increment_dhikir_count"

    fun optimisticallyIncrementCount(context: Context, trackerItemId: String, amount: Int = 1) {
        synchronized(lock) {
            val preferences = prefs(context)
            val raw = preferences.getString(SNAPSHOT_KEY, null) ?: return
            val json = try {
                JSONObject(raw)
            } catch (_: Exception) {
                return
            }
            val items = json.optJSONArray("items") ?: return
            for (i in 0 until items.length()) {
                val item = items.optJSONObject(i) ?: continue
                if (item.optString("trackerItemId") == trackerItemId) {
                    val currentCount = item.optInt("completedCount", 0)
                    item.put("completedCount", currentCount + amount)
                }
            }
            preferences.edit().putString(SNAPSHOT_KEY, json.toString()).commit()
        }
    }

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
}
