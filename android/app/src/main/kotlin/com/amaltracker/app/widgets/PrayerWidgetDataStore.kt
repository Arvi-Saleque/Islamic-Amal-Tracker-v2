package com.amaltracker.app.widgets

import android.content.Context
import android.util.Log
import com.amaltracker.app.widgets.prayer.NativePrayerDay
import com.amaltracker.app.widgets.prayer.NativePrayerSnapshotBuilder
import com.amaltracker.app.widgets.prayer.PrayerEngineConfig
import com.amaltracker.app.widgets.prayer.PrayerStatuses
import java.time.ZonedDateTime
import org.json.JSONArray
import org.json.JSONObject

data class PrayerWidgetSnapshot(
    val themeMode: String,
    val backgroundColor: String = "#161410",
    val primaryTextColor: String = "#F8F4E8",
    val secondaryTextColor: String = "#C8BFB0",
    val accentColor: String = "#D4AF37",
    val borderColor: String = "#2C2415",
    val secondarySurfaceColor: String = "#1E1A14",
    val inverseTextColor: String = "#1A101E",
    val disabledColor: String = "#A08D9E",
    val progressTrackColor: String = "#2C2415",
    val dangerColor: String = "#EF4444",
    val isDark: Boolean = true,
    val isCurrentFardActive: Boolean,
    val currentPrayerKey: String,
    val currentPrayerLabel: String,
    val currentPrayerStartText: String,
    val currentPrayerEndText: String,
    val nextPrayerPrefix: String,
    val nextPrayerLabel: String,
    val nextPrayerTimeText: String,
    val nextPrayerText: String,
    val fardCompactActionLabel: String,
    val fardCompactCompletedLabel: String,
    val openPrayerCompactLabel: String,
    val nextPrayerCompactPrefix: String,
    val timeRemainingPrefix: String,
    val fardActionLabel: String,
    val undoLabel: String,
    val openAppLabel: String,
    val currentParts: List<PrayerWidgetPartSnapshot>,
    val prayers: List<PrayerWidgetPrayerSnapshot>,
    val todayFardStatuses: List<PrayerFardStatusSnapshot>,
    val missedPrayersText: String,
    val snapshotDateIso: String,
    /** Present on app and widget snapshots (see [MissedTracking]); not on old ones. */
    val missedTracking: MissedTracking? = null,
    /** Row labels and short Jamaat / Awwal / Late buttons, in the app's language. */
    val rowFardLabel: String = "FARD:",
    val rowExtraLabel: String = "EXTRA:",
    val rowMissedLabel: String = "MISSED:",
    val fardJamaahShort: String = "J",
    val fardAwalShort: String = "A",
    val fardLateShort: String = "L",
    val fardTakbirUlaShort: String = "T",
    val fardMasbuqShort: String = "M",
    /**
     * The fard buttons in order (`fard_jamaah`, `fard_awal`, `fard_late`);
     * a woman has no `fard_jamaah` (gender plan, 2026-11-17). Old snapshots
     * have none: all three.
     */
    val fardButtons: List<String> = FardButtons.DEFAULT,
    /**
     * No location set: the app has no prayer times, so the widgets ask for a
     * location (tap opens the location setup) instead of prayer windows.
     */
    val needsLocation: Boolean = false
)

/** The widgets' fard buttons: types, labels and which one a status selects. */
object FardButtons {
    const val JAMAAH = "fard_jamaah"
    const val AWAL = "fard_awal"
    const val LATE = "fard_late"
    /** Jamaat split on (a man's choice): from the first takbir / a rakat missed. */
    const val TAKBIR_ULA = "fard_takbir_ula"
    const val MASBUQ = "fard_masbuq"
    val DEFAULT = listOf(JAMAAH, AWAL, LATE)
    private val KNOWN = setOf(JAMAAH, AWAL, LATE, TAKBIR_ULA, MASBUQ)

    fun parse(json: JSONArray?): List<String> {
        if (json == null) return DEFAULT
        val types = (0 until json.length()).map { json.optString(it) }.filter { it in KNOWN }
        return if (types.isEmpty()) DEFAULT else types.take(3)
    }

    /** The button of [types] a marked fard's snapshot status stands for. */
    fun typeForStatus(status: String, types: List<String> = DEFAULT): String = when (status) {
        "jamaah" -> if (TAKBIR_ULA in types) TAKBIR_ULA else JAMAAH
        "masbuq" -> if (MASBUQ in types) MASBUQ else JAMAAH
        "late" -> LATE
        else -> AWAL // "awal" or a plain "prayed"
    }

    fun shortLabel(snapshot: PrayerWidgetSnapshot, type: String): String = when (type) {
        JAMAAH -> snapshot.fardJamaahShort
        TAKBIR_ULA -> snapshot.fardTakbirUlaShort
        MASBUQ -> snapshot.fardMasbuqShort
        LATE -> snapshot.fardLateShort
        else -> snapshot.fardAwalShort
    }

    fun labelRes(type: String): Int = when (type) {
        JAMAAH -> com.amaltracker.app.R.string.routine_widget_jamaah
        TAKBIR_ULA -> com.amaltracker.app.R.string.routine_widget_takbir_ula
        MASBUQ -> com.amaltracker.app.R.string.routine_widget_masbuq
        LATE -> com.amaltracker.app.R.string.routine_widget_late
        else -> com.amaltracker.app.R.string.routine_widget_awal
    }
}

/**
 * Lets the renderer list missed prayers live on widget-calculated days: a
 * fard is missed once its deadline passed without being marked.
 */
data class MissedTracking(
    val deadlinesMillis: Map<String, Long>,
    val labels: Map<String, String>,
    val noneLabel: String
)

data class PrayerWidgetPrayerSnapshot(
    val prayerKey: String,
    val prayerLabel: String,
    val startText: String,
    val endText: String,
    val startMillis: Long,
    val endMillis: Long,
    val isJumuah: Boolean,
    val parts: List<PrayerWidgetPartSnapshot>,
    /** When the prayer's waqt ends (0 in older snapshots): the countdown and bar run to it. */
    val waqtEndMillis: Long = 0L
) {
    val shownEndMillis: Long get() = if (waqtEndMillis > 0L) waqtEndMillis else endMillis
}

data class PrayerWidgetPartSnapshot(
    val id: String,
    val prayerKey: String,
    val type: String,
    val label: String,
    val rakat: Int?,
    val status: String,
    val compactActionLabel: String,
    val compactCompletedLabel: String,
    val actionLabel: String,
    val completedActionLabel: String,
    val isPrimary: Boolean,
    val isActionEnabled: Boolean,
    /** Prayer day of this part when it is not the snapshot's own date. */
    val dateIso: String? = null
)

data class PrayerFardStatusSnapshot(
    val prayerKey: String,
    val shortLabel: String,
    val status: String,
    val isCurrent: Boolean
)

data class WidgetActionEvent(
    val id: String,
    val type: String,
    val prayerKey: String?,
    val partId: String?,
    val partType: String?,
    val dateIso: String,
    val createdAtIso: String,
    val source: String = "android_home_widget",
    val synced: Boolean = false
) {
    fun toJson(): JSONObject {
        return JSONObject()
            .put("id", id)
            .put("type", type)
            .put("prayerKey", prayerKey)
            .put("partId", partId)
            .put("partType", partType)
            .put("dateIso", dateIso)
            .put("createdAtIso", createdAtIso)
            .put("source", source)
            .put("synced", synced)
    }
}

object PrayerWidgetDataStore {
    private const val PREFERENCES_NAME = "HomeWidgetPreferences"
    private const val LAST_OPTIMISTIC_SNAPSHOT_KEY = "last_prayer_widget_optimistic_snapshot_json"
    private const val TAG = "PrayerWidgetDataStore"

    /**
     * Marks wait here until the app applies them. Generous, because the
     * widget keeps working for weeks without the app being opened.
     */
    private const val MAX_PENDING_ACTIONS = 1000

    const val SNAPSHOT_KEY = "current_prayer_widget_snapshot_json"
    const val PENDING_ACTIONS_KEY = "pending_prayer_widget_actions_json"
    const val ENGINE_CONFIG_KEY = "prayer_widget_engine_config_json"

    private val lock = Any()

    fun readSnapshot(context: Context): PrayerWidgetSnapshot? {
        val raw = prefs(context).getString(SNAPSHOT_KEY, null) ?: return null
        return try {
            parseSnapshot(JSONObject(raw))
        } catch (_: Exception) {
            null
        }
    }

    /**
     * The snapshot to draw now.
     *
     * The app's snapshot is used while it is for today (it reflects the
     * database). Once the date moves on and the app has not refreshed it, a
     * snapshot for today is calculated here from the engine config, saved in
     * its place (so marking and undo keep working unchanged) and the next
     * refreshes are scheduled. Returns the stored snapshot — possibly stale,
     * which the renderer shows as "open app" — when no config exists.
     */
    fun resolveSnapshot(context: Context, now: ZonedDateTime = ZonedDateTime.now()): PrayerWidgetSnapshot? {
        val resolution = synchronized(lock) {
            val preferences = prefs(context)
            val resolution = resolveSnapshotJson(
                storedRaw = preferences.getString(SNAPSHOT_KEY, null),
                configRaw = preferences.getString(ENGINE_CONFIG_KEY, null),
                pendingRaw = preferences.getString(PENDING_ACTIONS_KEY, null),
                now = now
            )
            if (resolution is SnapshotResolution.Generated) {
                preferences.edit()
                    .putString(SNAPSHOT_KEY, resolution.day.snapshot.toString())
                    // An undo must never bring back a previous day's snapshot.
                    .remove(LAST_OPTIMISTIC_SNAPSHOT_KEY)
                    .commit()
            }
            resolution
        }

        return when (resolution) {
            is SnapshotResolution.Stored -> resolution.json?.let(::parseSnapshotOrNull)
            is SnapshotResolution.Generated -> {
                PrayerWidgetRefreshScheduler.scheduleRefreshes(context, resolution.day.transitionMillis)
                parseSnapshotOrNull(resolution.day.snapshot)
            }
        }
    }

    /** Outcome of [resolveSnapshotJson]. */
    sealed class SnapshotResolution {
        /** Keep using the stored snapshot (current, or nothing better exists). */
        data class Stored(val json: JSONObject?) : SnapshotResolution()

        /** A snapshot for today calculated by the widget engine. */
        data class Generated(val day: NativePrayerDay) : SnapshotResolution()
    }

    /** Pure decision behind [resolveSnapshot]; see there. */
    internal fun resolveSnapshotJson(
        storedRaw: String?,
        configRaw: String?,
        pendingRaw: String?,
        now: ZonedDateTime
    ): SnapshotResolution {
        val stored = storedRaw?.let(::parseJsonOrNull)
        val today = now.toLocalDate()
        if (stored != null && stored.optString("snapshotDateIso") == today.toString()) {
            return SnapshotResolution.Stored(stored)
        }

        val config = PrayerEngineConfig.parse(configRaw) ?: return SnapshotResolution.Stored(stored)
        return try {
            SnapshotResolution.Generated(
                NativePrayerSnapshotBuilder.build(
                    config = config,
                    date = today,
                    // Prayer times follow the location's zone, like the app.
                    zone = config.zoneId ?: now.zone,
                    now = now,
                    previousSnapshot = stored,
                    pendingActions = pendingRaw?.let(::parseJsonArrayOrNull)
                )
            )
        } catch (e: Exception) {
            Log.w(TAG, "Could not calculate today's prayer widget snapshot", e)
            SnapshotResolution.Stored(stored)
        }
    }

    private fun parseJsonArrayOrNull(raw: String): JSONArray? = try {
        JSONArray(raw)
    } catch (_: Exception) {
        null
    }

    private fun parseJsonOrNull(raw: String): JSONObject? = try {
        JSONObject(raw)
    } catch (_: Exception) {
        null
    }

    internal fun parseSnapshotOrNull(json: JSONObject): PrayerWidgetSnapshot? = try {
        parseSnapshot(json)
    } catch (_: Exception) {
        null
    }

    fun isPartCompleted(context: Context, partId: String): Boolean {
        val raw = prefs(context).getString(SNAPSHOT_KEY, null) ?: return false
        return try {
            findPart(JSONObject(raw), partId)?.let { isCompletedStatus(it.optString("status")) }
                ?: false
        } catch (_: Exception) {
            false
        }
    }

    fun hasOptimisticSnapshot(context: Context): Boolean {
        return prefs(context).contains(LAST_OPTIMISTIC_SNAPSHOT_KEY)
    }

    fun appendPendingAction(context: Context, event: WidgetActionEvent) {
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

    fun optimisticallyMarkPartCompleted(context: Context, partId: String, partType: String) {
        synchronized(lock) {
            val preferences = prefs(context)
            val raw = preferences.getString(SNAPSHOT_KEY, null) ?: return
            val json = try {
                JSONObject(raw)
            } catch (_: Exception) {
                return
            }

            preferences.edit().putString(LAST_OPTIMISTIC_SNAPSHOT_KEY, raw).commit()

            val targetStatus = PrayerStatuses.markedStatus(partType)

            val completedLabel = markPartCompleted(json, partId, targetStatus) ?: return
            json.put("fardActionLabel", completedLabel.takeIf { it.isNotBlank() }
                ?: json.optString("currentPrayerLabel", "Prayer") + " ✓")

            preferences.edit().putString(SNAPSHOT_KEY, json.toString()).commit()
        }
    }

    fun restoreLastOptimisticSnapshot(context: Context) {
        synchronized(lock) {
            val preferences = prefs(context)
            val previous = preferences.getString(LAST_OPTIMISTIC_SNAPSHOT_KEY, null) ?: return
            preferences.edit()
                .putString(SNAPSHOT_KEY, previous)
                .remove(LAST_OPTIMISTIC_SNAPSHOT_KEY)
                .commit()
        }
    }

    private fun markPartCompleted(json: JSONObject, partId: String, statusVal: String): String? {
        var completedLabel: String? = null
        updatePartArrays(json, partId) { part ->
            part.put("status", statusVal)
            part.put("isActionEnabled", false)
            completedLabel = part.optString(
                "completedActionLabel",
                part.optString("actionLabel", part.optString("label"))
            )
        }

        val part = findPart(json, partId)
        val prayerKey = part?.optString("prayerKey")
        val partType = part?.optString("type")
        // Parts of another day (yesterday's Isha) must not touch today's row.
        val isOtherDay = !part?.optString("dateIso").isNullOrEmpty()
        if (partType == "fard" && !prayerKey.isNullOrBlank() && !isOtherDay) {
            val statuses = json.optJSONArray("todayFardStatuses")
            if (statuses != null) {
                for (i in 0 until statuses.length()) {
                    val status = statuses.optJSONObject(i) ?: continue
                    if (status.optString("prayerKey") == prayerKey) {
                        status.put("status", statusVal)
                    }
                }
            }
        }

        return completedLabel
    }

    private fun updatePartArrays(
        json: JSONObject,
        partId: String,
        update: (JSONObject) -> Unit
    ) {
        updatePartArray(json.optJSONArray("currentParts"), partId, update)
        val prayers = json.optJSONArray("prayers") ?: return
        for (i in 0 until prayers.length()) {
            val prayer = prayers.optJSONObject(i) ?: continue
            updatePartArray(prayer.optJSONArray("parts"), partId, update)
        }
    }

    private fun updatePartArray(
        parts: JSONArray?,
        partId: String,
        update: (JSONObject) -> Unit
    ) {
        if (parts == null) return
        for (i in 0 until parts.length()) {
            val part = parts.optJSONObject(i) ?: continue
            if (part.optString("id") == partId) update(part)
        }
    }

    private fun findPart(json: JSONObject, partId: String): JSONObject? {
        findPartInArray(json.optJSONArray("currentParts"), partId)?.let { return it }
        val prayers = json.optJSONArray("prayers") ?: return null
        for (i in 0 until prayers.length()) {
            val prayer = prayers.optJSONObject(i) ?: continue
            findPartInArray(prayer.optJSONArray("parts"), partId)?.let { return it }
        }
        return null
    }

    private fun findPartInArray(parts: JSONArray?, partId: String): JSONObject? {
        if (parts == null) return null
        for (i in 0 until parts.length()) {
            val part = parts.optJSONObject(i) ?: continue
            if (part.optString("id") == partId) return part
        }
        return null
    }

    private fun parseSnapshot(json: JSONObject): PrayerWidgetSnapshot {
        val bgColorStr = json.optString("backgroundColor", "#161410")
        val parsedBg = WidgetThemeUtils.parseColor(bgColorStr, android.graphics.Color.TRANSPARENT)
        val isDark = if (json.has("isDark")) json.optBoolean("isDark") else WidgetThemeUtils.isDarkColor(parsedBg)

        return PrayerWidgetSnapshot(
            themeMode = json.optString("themeMode", "system"),
            backgroundColor = bgColorStr,
            primaryTextColor = json.optString("primaryTextColor", "#F8F4E8"),
            secondaryTextColor = json.optString("secondaryTextColor", "#C8BFB0"),
            accentColor = json.optString("accentColor", "#D4AF37"),
            borderColor = json.optString("borderColor", "#2C2415"),
            secondarySurfaceColor = json.optString("secondarySurfaceColor", "#1E1A14"),
            inverseTextColor = json.optString("inverseTextColor", "#1A101E"),
            disabledColor = json.optString("disabledColor", "#A08D9E"),
            progressTrackColor = json.optString("progressTrackColor", "#2C2415"),
            dangerColor = json.optString("dangerColor", "#EF4444"),
            isDark = isDark,
            isCurrentFardActive = json.optBoolean("isCurrentFardActive"),
            currentPrayerKey = json.optString("currentPrayerKey"),
            currentPrayerLabel = json.optString("currentPrayerLabel", "Prayer"),
            currentPrayerStartText = json.optString("currentPrayerStartText", "--"),
            currentPrayerEndText = json.optString("currentPrayerEndText", "--"),
            nextPrayerPrefix = json.optString("nextPrayerPrefix", "Next"),
            nextPrayerLabel = json.optString("nextPrayerLabel"),
            nextPrayerTimeText = json.optString("nextPrayerTimeText"),
            nextPrayerText = json.optString("nextPrayerText", "Open app to update"),
            fardCompactActionLabel = json.optString("fardCompactActionLabel", "I prayed"),
            fardCompactCompletedLabel = json.optString("fardCompactCompletedLabel", "Fard \u2713"),
            openPrayerCompactLabel = json.optString("openPrayerCompactLabel", "Open"),
            nextPrayerCompactPrefix = json.optString("nextPrayerCompactPrefix", "Next"),
            timeRemainingPrefix = json.optString("timeRemainingPrefix", "Remaining"),
            fardActionLabel = json.optString("fardActionLabel", "Open app"),
            undoLabel = json.optString("undoLabel", "Undo"),
            openAppLabel = json.optString("openAppLabel", "Open app"),
            currentParts = parseParts(json.optJSONArray("currentParts")),
            prayers = parsePrayers(json.optJSONArray("prayers")),
            todayFardStatuses = parseStatuses(json.optJSONArray("todayFardStatuses")),
            missedPrayersText = json.optString("missedPrayersText", ""),
            snapshotDateIso = json.optString("snapshotDateIso"),
            missedTracking = json.optJSONObject("missedTracking")?.let(::parseMissedTracking),
            rowFardLabel = json.optString("rowFardLabel", "FARD:"),
            rowExtraLabel = json.optString("rowExtraLabel", "EXTRA:"),
            rowMissedLabel = json.optString("rowMissedLabel", "MISSED:"),
            fardJamaahShort = json.optString("fardJamaahShort", "J"),
            fardAwalShort = json.optString("fardAwalShort", "A"),
            fardLateShort = json.optString("fardLateShort", "L"),
            fardTakbirUlaShort = json.optString("fardTakbirUlaShort", "T"),
            fardMasbuqShort = json.optString("fardMasbuqShort", "M"),
            fardButtons = FardButtons.parse(json.optJSONArray("fardButtons")),
            needsLocation = json.optBoolean("needsLocation", false)
        )
    }

    private fun parseMissedTracking(json: JSONObject): MissedTracking {
        val deadlines = LinkedHashMap<String, Long>()
        val deadlineJson = json.optJSONObject("deadlines") ?: JSONObject()
        for (key in deadlineJson.keys()) deadlines[key] = deadlineJson.optLong(key)
        val labels = HashMap<String, String>()
        val labelJson = json.optJSONObject("labels") ?: JSONObject()
        for (key in labelJson.keys()) labels[key] = labelJson.optString(key)
        return MissedTracking(deadlines, labels, json.optString("none", ""))
    }

    private fun parsePrayers(json: JSONArray?): List<PrayerWidgetPrayerSnapshot> {
        if (json == null) return emptyList()
        val prayers = mutableListOf<PrayerWidgetPrayerSnapshot>()
        for (i in 0 until json.length()) {
            val prayer = json.optJSONObject(i) ?: continue
            prayers.add(
                PrayerWidgetPrayerSnapshot(
                    prayerKey = prayer.optString("prayerKey"),
                    prayerLabel = prayer.optString("prayerLabel", "Prayer"),
                    startText = prayer.optString("startText", "--"),
                    endText = prayer.optString("endText", "--"),
                    startMillis = prayer.optLong("startMillis"),
                    endMillis = prayer.optLong("endMillis"),
                    isJumuah = prayer.optBoolean("isJumuah"),
                    parts = parseParts(prayer.optJSONArray("parts")),
                    waqtEndMillis = prayer.optLong("waqtEndMillis")
                )
            )
        }
        return prayers
    }

    private fun parseParts(json: JSONArray?): List<PrayerWidgetPartSnapshot> {
        if (json == null) return emptyList()
        val parts = mutableListOf<PrayerWidgetPartSnapshot>()
        for (i in 0 until json.length()) {
            val part = json.optJSONObject(i) ?: continue
            parts.add(
                PrayerWidgetPartSnapshot(
                    id = part.optString("id"),
                    prayerKey = part.optString("prayerKey"),
                    type = part.optString("type"),
                    label = part.optString("label"),
                    rakat = if (part.isNull("rakat")) null else part.optInt("rakat"),
                    status = part.optString("status", "not_marked"),
                    compactActionLabel = part.optString("compactActionLabel", ""), 
                    compactCompletedLabel = part.optString("compactCompletedLabel", ""), 
                    actionLabel = part.optString("actionLabel", part.optString("label")),
                    completedActionLabel = part.optString(
                        "completedActionLabel",
                        part.optString("actionLabel", part.optString("label"))
                    ),
                    isPrimary = part.optBoolean("isPrimary"),
                    isActionEnabled = part.optBoolean("isActionEnabled"),
                    dateIso = part.optString("dateIso").ifEmpty { null }
                )
            )
        }
        return parts
    }

    private fun parseStatuses(json: JSONArray?): List<PrayerFardStatusSnapshot> {
        if (json == null) return emptyList()
        val statuses = mutableListOf<PrayerFardStatusSnapshot>()
        for (i in 0 until json.length()) {
            val status = json.optJSONObject(i) ?: continue
            statuses.add(
                PrayerFardStatusSnapshot(
                    prayerKey = status.optString("prayerKey"),
                    shortLabel = status.optString("shortLabel"),
                    status = status.optString("status", "not_marked"),
                    isCurrent = status.optBoolean("isCurrent")
                )
            )
        }
        return statuses
    }

    private fun isCompletedStatus(status: String): Boolean = PrayerStatuses.isCompleted(status)

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)
}
