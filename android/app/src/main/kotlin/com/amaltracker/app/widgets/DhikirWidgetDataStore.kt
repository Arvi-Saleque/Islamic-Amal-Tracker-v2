package com.amaltracker.app.widgets

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

object DhikirWidgetDataStore {
    private const val PREFERENCES_NAME = "HomeWidgetPreferences"
    private const val MAX_PENDING_ACTIONS = 100

    const val SNAPSHOT_KEY = "dhikir_widget_snapshot_json"
    const val PENDING_ACTIONS_KEY = "pending_dhikir_widget_actions_json"

    private val lock = Any()

    fun readCurrentSnapshot(context: Context): JSONObject? {
        val raw = prefs(context).getString(SNAPSHOT_KEY, null) ?: return null
        return try {
            JSONObject(raw).takeIf { snapshot ->
                WidgetSnapshotDate.isCurrent(
                    snapshot.optString("snapshotDateIso", "")
                )
            }
        } catch (_: Exception) {
            null
        }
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

            val compact = JSONArray()
            val start = maxOf(0, source.length() - MAX_PENDING_ACTIONS + 1)
            for (i in start until source.length()) {
                val item = source.optJSONObject(i) ?: continue
                compact.put(item)
            }
            compact.put(event.toJson())

            preferences.edit().putString(PENDING_ACTIONS_KEY, compact.toString()).commit()
        }
    }

    fun optimisticallyIncrementCount(context: Context, trackerItemId: String) {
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
                    item.put("completedCount", currentCount + 1)
                }
            }
            preferences.edit().putString(SNAPSHOT_KEY, json.toString()).commit()
        }
    }

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
}
