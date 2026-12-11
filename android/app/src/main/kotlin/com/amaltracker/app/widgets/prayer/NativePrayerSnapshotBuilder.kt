package com.amaltracker.app.widgets.prayer

import java.time.DayOfWeek
import java.time.LocalDate
import java.time.ZoneId
import java.time.ZonedDateTime
import org.json.JSONArray
import org.json.JSONObject

/** A generated prayer widget snapshot plus the moments its content changes. */
data class NativePrayerDay(
    val snapshot: JSONObject,
    /** Window starts and the next midnight, for refresh alarms. */
    val transitionMillis: List<Long>
)

/**
 * Builds a prayer widget snapshot for any date entirely on the device, in the
 * same JSON shape the app writes (`PrayerWidgetSnapshot` in Dart). Used for
 * days the app has not been opened, so the widget keeps showing correct
 * windows and accepting marks indefinitely.
 *
 * The app's database is not reachable here, so statuses come from what the
 * widget itself knows: marks the user made on the widget (pending actions,
 * applied to the database next time the app runs) and, for yesterday's Isha,
 * the previous snapshot.
 */
object NativePrayerSnapshotBuilder {

    const val SOURCE_NATIVE = "native"
    const val PREVIOUS_DAY_PART_PREFIX = "prev_"
    private const val NOT_MARKED = "not_marked"
    private val FARD_KEYS = listOf("fajr", "dhuhr", "asr", "maghrib", "isha")
    private const val ISHA = "isha"

    fun build(
        config: PrayerEngineConfig,
        date: LocalDate,
        zone: ZoneId,
        now: ZonedDateTime,
        previousSnapshot: JSONObject?,
        pendingActions: JSONArray?
    ): NativePrayerDay {
        val today = PrayerTimeEngine.calculate(config.calculation, date, zone)
        val tomorrow = PrayerTimeEngine.calculate(config.calculation, date.plusDays(1), zone)
        val yesterday = PrayerTimeEngine.calculate(config.calculation, date.minusDays(1), zone)
        val windows = PrayerWindowResolver.resolve(today, tomorrow, config.windowRules, yesterday)
        val deadlines = PrayerWindowResolver.fardDeadlines(today, tomorrow)

        val dateIso = date.toString()
        val previousDateIso = date.minusDays(1).toString()
        val isFriday = date.dayOfWeek == DayOfWeek.FRIDAY
        val marks = WidgetMarks.from(pendingActions)
        val carriedIsha = carriedIshaStatuses(previousSnapshot, previousDateIso)

        val prayers = JSONArray()
        for (window in windows) {
            val key = window.type.key
            var label = config.labels.window(key)
            var isJumuah = false
            var parts = JSONArray()

            if (window.type.isFard) {
                config.templateFor(key, isFriday)?.let { template ->
                    label = template.label
                    isJumuah = template.isJumuah
                    parts = instantiate(template, prefix = "", partDateIso = null) { type ->
                        marks.statusFor(dateIso, key, type)
                    }
                }
            } else if (window.type == PrayerWindowType.TAHAJJUD_NIGHT) {
                // Isha and Witr stay valid until Fajr, so the night windows
                // keep offering them: before Fajr yesterday's, after the
                // Islamic midnight today's.
                config.prayers[ISHA]?.let { isha ->
                    label = config.labels.nightIsha
                    // The early-morning one ends at today's Fajr (it starts at last
                    // night's Islamic midnight, before 00:00).
                    parts = if (!window.end.isAfter(today.fajr)) {
                        instantiate(isha, PREVIOUS_DAY_PART_PREFIX, previousDateIso) { type ->
                            marks.statusFor(previousDateIso, ISHA, type) ?: carriedIsha[type]
                        }
                    } else {
                        instantiate(isha, prefix = "", partDateIso = null) { type ->
                            marks.statusFor(dateIso, ISHA, type)
                        }
                    }
                }
            }

            prayers.put(
                JSONObject()
                    .put("prayerKey", key)
                    .put("prayerLabel", label)
                    .put("startText", config.clockFormat.format(window.start))
                    .put("endText", config.clockFormat.format(window.shownEnd))
                    .put("startMillis", window.start.toInstant().toEpochMilli())
                    .put("endMillis", window.end.toInstant().toEpochMilli())
                    .put("waqtEndMillis", window.shownEnd.toInstant().toEpochMilli())
                    .put("isJumuah", isJumuah)
                    .put("parts", parts)
            )
        }

        val snapshot = JSONObject(config.snapshotTemplate.toString())
            .put("source", SOURCE_NATIVE)
            .put("snapshotDateIso", dateIso)
            .put("lastUpdatedIso", now.toOffsetDateTime().toString())
            .put("isCurrentFardActive", false)
            .put("currentPrayerKey", "")
            .put("nextPrayerKey", "")
            .put("nextPrayerLabel", "")
            .put("nextPrayerTimeText", "")
            .put("nextPrayerText", "")
            .put("currentParts", JSONArray())
            .put("prayers", prayers)
            .put("todayFardStatuses", fardStatuses(config, prayers))
            .put("missedPrayersText", "")
            .put("missedTracking", missedTracking(config, deadlines, isFriday))

        val nextMidnight = date.plusDays(1).atStartOfDay(zone)
        val transitions = (windows.map { it.start } + nextMidnight)
            .filter { !it.isAfter(nextMidnight) }
            .map { it.toInstant().toEpochMilli() }
            .distinct()
            .sorted()

        return NativePrayerDay(snapshot, transitions)
    }

    /**
     * Copies [template]'s parts with ids, statuses and (for parts of another
     * day) a `dateIso`. [statusOf] maps a part type to a known status.
     */
    private inline fun instantiate(
        template: PrayerTemplate,
        prefix: String,
        partDateIso: String?,
        statusOf: (String) -> String?
    ): JSONArray {
        val parts = JSONArray()
        for (i in 0 until template.parts.length()) {
            val source = template.parts.optJSONObject(i) ?: continue
            val part = JSONObject(source.toString())
            val type = part.optString("type")
            val status = statusOf(type) ?: NOT_MARKED
            if (prefix.isNotEmpty()) part.put("id", prefix + part.optString("id"))
            if (partDateIso != null) part.put("dateIso", partDateIso)
            part.put("status", status)
            part.put("isActionEnabled", !PrayerStatuses.isCompleted(status))
            parts.put(part)
        }
        return parts
    }

    /** Yesterday's Isha part statuses, taken from yesterday's snapshot. */
    private fun carriedIshaStatuses(previous: JSONObject?, previousDateIso: String): Map<String, String> {
        if (previous == null || previous.optString("snapshotDateIso") != previousDateIso) {
            return emptyMap()
        }
        val result = HashMap<String, String>()
        val prayers = previous.optJSONArray("prayers") ?: return result
        for (i in 0 until prayers.length()) {
            val prayer = prayers.optJSONObject(i) ?: continue
            if (prayer.optString("prayerKey") != ISHA) continue
            val parts = prayer.optJSONArray("parts") ?: continue
            for (j in 0 until parts.length()) {
                val part = parts.optJSONObject(j) ?: continue
                result[part.optString("type")] = part.optString("status", NOT_MARKED)
            }
        }
        return result
    }

    private fun fardStatuses(config: PrayerEngineConfig, prayers: JSONArray): JSONArray {
        val fardStatusByKey = HashMap<String, String>()
        for (i in 0 until prayers.length()) {
            val prayer = prayers.optJSONObject(i) ?: continue
            val key = prayer.optString("prayerKey")
            if (key !in FARD_KEYS) continue
            val parts = prayer.optJSONArray("parts") ?: continue
            for (j in 0 until parts.length()) {
                val part = parts.optJSONObject(j) ?: continue
                if (part.optBoolean("isPrimary")) fardStatusByKey[key] = part.optString("status", NOT_MARKED)
            }
        }
        val statuses = JSONArray()
        for (key in FARD_KEYS) {
            statuses.put(
                JSONObject()
                    .put("prayerKey", key)
                    .put("shortLabel", config.labels.shortLabels[key] ?: key)
                    .put("status", fardStatusByKey[key] ?: NOT_MARKED)
                    .put("isCurrent", false)
            )
        }
        return statuses
    }

    /**
     * What the renderer needs to list missed prayers live: a fard is missed
     * once its deadline has passed without a mark. (Isha's deadline is
     * tomorrow's Fajr, so it never shows as missed on its own day.)
     */
    private fun missedTracking(
        config: PrayerEngineConfig,
        deadlines: Map<String, ZonedDateTime>,
        isFriday: Boolean
    ): JSONObject {
        val deadlineJson = JSONObject()
        val labelJson = JSONObject()
        for ((key, deadline) in deadlines) {
            deadlineJson.put(key, deadline.toInstant().toEpochMilli())
            labelJson.put(key, config.templateFor(key, isFriday)?.label ?: config.labels.window(key))
        }
        return JSONObject()
            .put("deadlines", deadlineJson)
            .put("labels", labelJson)
            .put("none", config.labels.none)
    }
}

/** Completed-status rules shared by the builder, renderer and data store. */
object PrayerStatuses {
    private val COMPLETED = setOf(
        "prayed", "on_time", "completed_on_time", "late_within_time", "kaza",
        "kaza_completed", "excused", "jamaah", "masbuq", "awal", "late"
    )

    fun isCompleted(status: String): Boolean = status in COMPLETED

    /** Status shown after the widget marks a part of [partType]. */
    fun markedStatus(partType: String): String = when (partType) {
        "fard_jamaah", "fard_takbir_ula" -> "jamaah"
        "fard_masbuq" -> "masbuq"
        "fard_awal" -> "awal"
        "fard_late" -> "late"
        else -> "prayed"
    }

    /** Normalises widget part types (`fard_jamaah` …) to snapshot types. */
    fun snapshotPartType(partType: String): String =
        if (partType.startsWith("fard")) "fard" else partType
}

/**
 * Marks the user made on the widget that the app has not applied yet,
 * including the effect of "undo" (which cancels the latest mark), mirroring
 * `_collapseUndoEvents` in the app's `WidgetActionSyncService`.
 */
internal class WidgetMarks private constructor(
    private val statuses: Map<Triple<String, String, String>, String>
) {
    fun statusFor(dateIso: String, prayerKey: String, partType: String): String? =
        statuses[Triple(dateIso, prayerKey, partType)]

    companion object {
        fun from(pendingActions: JSONArray?): WidgetMarks {
            if (pendingActions == null) return WidgetMarks(emptyMap())
            val applied = ArrayList<JSONObject>()
            for (i in 0 until pendingActions.length()) {
                val event = pendingActions.optJSONObject(i) ?: continue
                when (event.optString("type")) {
                    "undo_last_prayer_widget_action" -> {
                        val last = applied.indexOfLast { it.optString("type") == "mark_prayer_part" }
                        if (last >= 0) applied.removeAt(last)
                    }
                    "mark_prayer_part" -> applied.add(event)
                }
            }
            val statuses = HashMap<Triple<String, String, String>, String>()
            for (event in applied) {
                val partType = event.optString("partType")
                val prayerKey = event.optString("prayerKey")
                val dateIso = event.optString("dateIso")
                if (partType.isEmpty() || prayerKey.isEmpty() || dateIso.isEmpty()) continue
                statuses[Triple(dateIso, prayerKey, PrayerStatuses.snapshotPartType(partType))] =
                    PrayerStatuses.markedStatus(partType)
            }
            return WidgetMarks(statuses)
        }
    }
}
