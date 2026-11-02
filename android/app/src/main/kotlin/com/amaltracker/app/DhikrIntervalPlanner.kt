package com.amaltracker.app

import java.time.Duration
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId
import java.time.ZonedDateTime
import java.time.temporal.ChronoUnit

/** The two interval reminders: Durood and Istighfar. */
enum class DhikrIntervalKind(val id: String) {
    DUROOD("durood"),
    ISTIGHFAR("istighfar");

    companion object {
        fun fromId(id: String?): DhikrIntervalKind? = entries.firstOrNull { it.id == id }
    }
}

/**
 * A time range the user does not want reminders in, as minutes of the day.
 * [endMinute] before [startMinute] means the range runs past midnight.
 */
data class DhikrQuietSlot(val startMinute: Int, val endMinute: Int) {
    fun contains(minuteOfDay: Int): Boolean = when {
        startMinute == endMinute -> false
        startMinute < endMinute -> minuteOfDay in startMinute until endMinute
        else -> minuteOfDay >= startMinute || minuteOfDay < endMinute
    }
}

data class DhikrIntervalRule(
    val kind: DhikrIntervalKind,
    val enabled: Boolean,
    val intervalMinutes: Int,
    /** Last reminder at or before this time (the user's sleep time). */
    val endMinute: Int,
    val quietSlots: List<DhikrQuietSlot> = emptyList(),
    /** "Not today": the day (window start date) the user paused. */
    val pausedDate: LocalDate? = null
) {
    val safeIntervalMinutes: Int
        get() = intervalMinutes.coerceIn(MIN_INTERVAL_MINUTES, MAX_INTERVAL_MINUTES)

    companion object {
        const val MIN_INTERVAL_MINUTES = 15
        const val MAX_INTERVAL_MINUTES = 240
    }
}

/**
 * Prayer times of one day: Fajr starts the reminders, and nothing rings
 * close to the start of the other prayers (their own reminders ring then).
 */
data class DhikrDayAnchors(
    val fajr: ZonedDateTime,
    val prayerStarts: List<ZonedDateTime> = emptyList()
)

data class DhikrIntervalFire(
    val at: ZonedDateTime,
    val kinds: List<DhikrIntervalKind>,
    /** The day each reminder belongs to (its window starts on this date). */
    val windowDate: LocalDate
)

/**
 * Plans Durood/Istighfar reminders: from Fajr, every interval minutes, until
 * the sleep time, skipping quiet slots and the minutes around a prayer start.
 * Pure (no Android), so it can be unit tested.
 */
object DhikrIntervalPlanner {
    const val PRAYER_GUARD_MINUTES = 10L

    /** Used when no location (no prayer engine config) is known. */
    val FALLBACK_FAJR: LocalTime = LocalTime.of(5, 0)

    fun fallbackAnchors(date: LocalDate, zone: ZoneId): DhikrDayAnchors =
        DhikrDayAnchors(fajr = ZonedDateTime.of(date, FALLBACK_FAJR, zone))

    /** Every reminder of [rule] whose window starts on [date]. */
    fun occurrences(
        rule: DhikrIntervalRule,
        date: LocalDate,
        anchors: DhikrDayAnchors
    ): List<ZonedDateTime> {
        if (!rule.enabled || rule.pausedDate == date) return emptyList()
        val fajr = anchors.fajr.truncatedTo(ChronoUnit.MINUTES)
        val end = windowEnd(rule, date, anchors)

        val result = mutableListOf<ZonedDateTime>()
        val step = rule.safeIntervalMinutes.toLong()
        var at = fajr.plusMinutes(step)
        while (!at.isAfter(end)) {
            if (!inQuietSlot(rule, at) && !nearPrayerStart(anchors, at)) result.add(at)
            at = at.plusMinutes(step)
        }
        return result
    }

    /**
     * When the reminders of [date] stop: the sleep time on [date], or on the
     * next day when it is at or before Fajr (a sleep time after midnight).
     */
    fun windowEnd(rule: DhikrIntervalRule, date: LocalDate, anchors: DhikrDayAnchors): ZonedDateTime {
        val zone = anchors.fajr.zone
        val fajr = anchors.fajr.truncatedTo(ChronoUnit.MINUTES)
        val endTime = LocalTime.of(
            (rule.endMinute / 60).coerceIn(0, 23),
            (rule.endMinute % 60).coerceIn(0, 59)
        )
        val end = ZonedDateTime.of(date, endTime, zone)
        return if (end.isAfter(fajr)) end else end.plusDays(1)
    }

    /**
     * True while a "Not today" still silences [rule]: from the tap until the
     * end of the paused day's window. Turned-off rules are never "paused".
     */
    fun isPausedNow(
        rule: DhikrIntervalRule,
        now: ZonedDateTime,
        anchorsFor: (LocalDate) -> DhikrDayAnchors?
    ): Boolean {
        val paused = rule.pausedDate ?: return false
        if (!rule.enabled) return false
        val anchors = anchorsFor(paused) ?: fallbackAnchors(paused, now.zone)
        return now.isBefore(windowEnd(rule, paused, anchors))
    }

    /**
     * The next fire strictly after [now]. Reminders of different kinds at the
     * same minute come as one fire. [anchorsFor] gives the prayer times of a
     * date, or null to use [fallbackAnchors].
     */
    fun nextFire(
        rules: List<DhikrIntervalRule>,
        now: ZonedDateTime,
        anchorsFor: (LocalDate) -> DhikrDayAnchors?
    ): DhikrIntervalFire? {
        val active = rules.filter { it.enabled }
        if (active.isEmpty()) return null
        val zone = now.zone
        val today = now.toLocalDate()
        val candidates = mutableListOf<Triple<ZonedDateTime, DhikrIntervalKind, LocalDate>>()
        for (rule in active) {
            // Yesterday's window can run past midnight; tomorrow covers late nights.
            for (offset in -1L..2L) {
                val date = today.plusDays(offset)
                val anchors = anchorsFor(date) ?: fallbackAnchors(date, zone)
                val next = occurrences(rule, date, anchors).firstOrNull { it.isAfter(now) }
                if (next != null) {
                    candidates.add(Triple(next, rule.kind, date))
                    break
                }
            }
        }
        val first = candidates.minByOrNull { it.first.toInstant() } ?: return null
        val minute = first.first.truncatedTo(ChronoUnit.MINUTES).toInstant()
        val together = candidates
            .filter { it.first.truncatedTo(ChronoUnit.MINUTES).toInstant() == minute }
            .map { it.second }
            .distinct()
            .sortedBy { it.ordinal }
        return DhikrIntervalFire(at = first.first, kinds = together, windowDate = first.third)
    }

    private fun inQuietSlot(rule: DhikrIntervalRule, at: ZonedDateTime): Boolean {
        val minuteOfDay = at.hour * 60 + at.minute
        return rule.quietSlots.any { it.contains(minuteOfDay) }
    }

    private fun nearPrayerStart(anchors: DhikrDayAnchors, at: ZonedDateTime): Boolean =
        anchors.prayerStarts.any { start ->
            Duration.between(start, at).abs().toMinutes() < PRAYER_GUARD_MINUTES
        }
}
