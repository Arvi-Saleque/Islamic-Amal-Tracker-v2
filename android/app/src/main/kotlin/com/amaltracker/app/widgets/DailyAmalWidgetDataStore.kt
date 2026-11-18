package com.amaltracker.app.widgets

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

data class AmalWidgetSnapshot(
    val snapshotDateIso: String,
    val localeCode: String,
    val title: String,
    val remainingLabel: String,
    val pendingItems: List<AmalWidgetItem>,
    val emptyTitle: String,
    val emptySubtitle: String,
    val bgColor: String,
    val primaryTextColor: String,
    val secondaryTextColor: String,
    val accentColor: String,
    val borderColor: String,
    val doneCount: Int = 0,
    val totalCount: Int = 0,
    val progressLabel: String = ""
)

data class AmalWidgetItem(
    val trackerItemId: String,
    val title: String,
    val categoryName: String?
)

data class AmalWidgetActionEvent(
    val id: String,
    val type: String,
    val trackerItemId: String,
    val dateIso: String,
    val createdAtIso: String,
    val source: String = "android_home_widget",
    val synced: Boolean = false,
    /** How much an increment_dhikir_count adds (Durood/Istighfar reminder). */
    val amount: Int = 1,
    /** The routine time a routine-widget "+" counted in (its key value). */
    val routineSlot: String? = null
) {
    fun toJson(): JSONObject {
        val json = JSONObject()
            .put("id", id)
            .put("type", type)
            .put("trackerItemId", trackerItemId)
            .put("dateIso", dateIso)
            .put("createdAtIso", createdAtIso)
            .put("source", source)
            .put("synced", synced)
        if (amount != 1) json.put("amount", amount)
        if (!routineSlot.isNullOrEmpty()) json.put("routineSlot", routineSlot)
        return json
    }
}

object DailyAmalWidgetDataStore {
    private const val PREFERENCES_NAME = "HomeWidgetPreferences"
    private const val MAX_PENDING_ACTIONS = 100

    const val SNAPSHOT_KEY = "amal_widget_snapshot_json"
    const val PENDING_ACTIONS_KEY = "pending_amal_widget_actions_json"

    private val lock = Any()

    fun readSnapshot(context: Context): AmalWidgetSnapshot? {
        val raw = prefs(context).getString(SNAPSHOT_KEY, null) ?: return null
        return try {
            parseSnapshot(JSONObject(raw))
        } catch (_: Exception) {
            null
        }
    }

    fun readCurrentSnapshot(context: Context): AmalWidgetSnapshot? {
        return readSnapshot(context)?.takeIf {
            WidgetSnapshotDate.isCurrent(it.snapshotDateIso)
        }
    }

    fun isItemPending(context: Context, trackerItemId: String): Boolean {
        return readCurrentSnapshot(context)?.pendingItems?.any {
            it.trackerItemId == trackerItemId
        } ?: false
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

    fun optimisticallyMarkItemDone(context: Context, trackerItemId: String) {
        synchronized(lock) {
            val preferences = prefs(context)
            val raw = preferences.getString(SNAPSHOT_KEY, null) ?: return
            val json = try {
                JSONObject(raw)
            } catch (_: Exception) {
                return
            }
            val items = json.optJSONArray("pendingItems") ?: return
            val nextItems = JSONArray()
            for (i in 0 until items.length()) {
                val item = items.optJSONObject(i) ?: continue
                if (item.optString("trackerItemId") != trackerItemId) {
                    nextItems.put(item)
                }
            }
            json.put("pendingItems", nextItems)
            val localeCode = json.optString("localeCode")
            json.put("remainingLabel", remainingLabel(localeCode, nextItems.length()))
            // Keep "3/7" and the bar in step until the app sends a new snapshot.
            val total = json.optInt("totalCount", 0)
            if (total > 0 && nextItems.length() < items.length()) {
                val done = (json.optInt("doneCount", 0) + 1).coerceAtMost(total)
                json.put("doneCount", done)
                json.put("progressLabel", WidgetThemeUtils.localizeDigits("$done/$total", localeCode))
            }
            preferences.edit().putString(SNAPSHOT_KEY, json.toString()).commit()
        }
    }

    private fun remainingLabel(localeCode: String, count: Int): String {
        if (count == 0) {
            return if (localeCode == "bn") "সম্পন্ন" else "Done"
        }
        return if (localeCode == "bn") {
            "${WidgetThemeUtils.localizeDigits(count.toString(), localeCode)} বাকি"
        } else {
            "$count left"
        }
    }

    private fun parseSnapshot(json: JSONObject): AmalWidgetSnapshot {
        return AmalWidgetSnapshot(
            snapshotDateIso = json.optString("snapshotDateIso", ""),
            localeCode = json.optString("localeCode", "en"),
            title = json.optString("title", "AMAL"),
            remainingLabel = json.optString("remainingLabel", ""),
            pendingItems = parseItems(json.optJSONArray("pendingItems")),
            emptyTitle = json.optString("emptyTitle", "All completed ✓"),
            emptySubtitle = json.optString("emptySubtitle", "Open app"),
            bgColor = json.optString("bgColor", "#F7F6F1"),
            primaryTextColor = json.optString("primaryTextColor", "#1F2937"),
            secondaryTextColor = json.optString("secondaryTextColor", "#4B5563"),
            accentColor = json.optString("accentColor", "#E4B007"),
            borderColor = json.optString("borderColor", "#E6E3DA"),
            doneCount = json.optInt("doneCount", 0),
            totalCount = json.optInt("totalCount", 0),
            progressLabel = json.optString("progressLabel", "")
        )
    }

    private fun parseItems(json: JSONArray?): List<AmalWidgetItem> {
        if (json == null) return emptyList()
        val items = mutableListOf<AmalWidgetItem>()
        for (i in 0 until json.length()) {
            val item = json.optJSONObject(i) ?: continue
            val id = item.optString("trackerItemId")
            val title = item.optString("title")
            if (id.isBlank() || title.isBlank()) continue
            items.add(
                AmalWidgetItem(
                    trackerItemId = id,
                    title = title,
                    categoryName = item.optString("categoryName").takeIf { it.isNotBlank() }
                )
            )
        }
        return items
    }

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
}
