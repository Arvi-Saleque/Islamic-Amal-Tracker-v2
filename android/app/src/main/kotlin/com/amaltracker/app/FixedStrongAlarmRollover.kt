package com.amaltracker.app

import java.time.Instant
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId
import java.util.Locale
import org.json.JSONObject

/**
 * Keeps fixed-time strong alarms going without the app. Flutter schedules them
 * only a few days ahead; every time one fires (or is found missed after a
 * reboot), the same wall-clock time one week later is scheduled here. That
 * one rule covers daily and weekly reminders alike.
 *
 * Occurrence ids follow Flutter's format `<ruleId>_<yyyy-MM-dd>_<HH-mm>`.
 * Prayer-relative alarms use the same shape, so the payload's `scheduleType`
 * decides; snoozed (`…_snooze_<millis>`) and test alarms never match.
 */
object FixedStrongAlarmRollover {
    const val FIXED_TIME_SCHEDULE_TYPE = "fixed_time"

    private val DATE_TIME_SUFFIX = Regex("""^(\d{4}-\d{2}-\d{2})_(\d{2})-(\d{2})$""")

    data class NextOccurrence(val occurrenceId: String, val triggerAtMillis: Long)

    /** `scheduleType` from a Flutter reminder payload, or `null`. */
    fun scheduleTypeOf(payload: String): String? = try {
        JSONObject(payload).optString("scheduleType").takeIf { it.isNotEmpty() }
    } catch (_: Exception) {
        null
    }

    /**
     * The occurrence one week after [occurrenceId] (more weeks if that is not
     * after [nowMillis]), or `null` when the alarm is not a fixed-time one.
     */
    fun next(
        ruleId: String,
        occurrenceId: String,
        scheduleType: String?,
        nowMillis: Long,
        zone: ZoneId
    ): NextOccurrence? {
        if (scheduleType != FIXED_TIME_SCHEDULE_TYPE || ruleId.isEmpty()) return null
        val prefix = "${ruleId}_"
        if (!occurrenceId.startsWith(prefix)) return null
        val match = DATE_TIME_SUFFIX.matchEntire(occurrenceId.removePrefix(prefix)) ?: return null

        val (dateText, hourText, minuteText) = match.destructured
        val wallClock = try {
            LocalDate.parse(dateText).atTime(hourText.toInt(), minuteText.toInt())
        } catch (_: Exception) {
            return null
        }

        val now = Instant.ofEpochMilli(nowMillis)
        var next: LocalDateTime = wallClock.plusWeeks(1)
        while (!next.atZone(zone).toInstant().isAfter(now)) {
            next = next.plusWeeks(1)
        }
        val nextId = String.format(
            Locale.US,
            "%s_%s_%02d-%02d",
            ruleId,
            next.toLocalDate(),
            next.hour,
            next.minute
        )
        return NextOccurrence(nextId, next.atZone(zone).toInstant().toEpochMilli())
    }
}
