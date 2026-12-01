package com.amaltracker.app

/**
 * Screen time (phase 4): turns the phone's usage events into foreground
 * time per app inside a time window, and counts unlocks. Pure, so it is
 * unit tested; [ScreenTimeChannel] feeds it from UsageStatsManager.
 *
 * Nothing here leaves the phone: the details stay on the device.
 */
data class UsageEventLite(
    val packageName: String,
    val type: Int,
    val timeMs: Long,
    /** The activity's class; "" when unknown. */
    val className: String = "",
)

object ScreenTimeUsage {
    /** UsageEvents.Event.ACTIVITY_RESUMED (MOVE_TO_FOREGROUND). */
    const val RESUMED = 1

    /** UsageEvents.Event.ACTIVITY_PAUSED (MOVE_TO_BACKGROUND). */
    const val PAUSED = 2

    /** UsageEvents.Event.ACTIVITY_STOPPED. */
    const val STOPPED = 23

    /** UsageEvents.Event.SCREEN_NON_INTERACTIVE. */
    const val SCREEN_OFF = 16

    /** UsageEvents.Event.KEYGUARD_HIDDEN (the phone was unlocked). */
    const val KEYGUARD_HIDDEN = 18

    /** UsageEvents.Event.DEVICE_SHUTDOWN. */
    const val SHUTDOWN = 26

    /**
     * Foreground milliseconds per package inside [start, end). [events]
     * must be in time order and may start before [start] (an app opened
     * before the window counts from [start]). An app still open counts up
     * to [now] (at most [end]).
     *
     * An app counts while any of its activities is resumed. Inside one app
     * Android resumes the new screen before it stops the old one (Facebook,
     * YouTube: every post or video is its own activity), so a pause or stop
     * only ends the app's time when it was its last open activity. Before
     * 2.3.8 any pause or stop of the app ended it, and most of the time in
     * such apps was lost (customer report, 2026-12-01: "total 1 h 5 min").
     */
    fun foregroundMs(
        events: List<UsageEventLite>,
        start: Long,
        end: Long,
        now: Long,
    ): Map<String, Long> {
        val totals = HashMap<String, Long>()
        var current: String? = null
        var since = 0L
        val open = HashSet<String>() // resumed activities of [current]

        fun close(at: Long) {
            val pkg = current ?: return
            val from = maxOf(since, start)
            val to = minOf(at, end)
            if (to > from) totals[pkg] = (totals[pkg] ?: 0L) + (to - from)
            current = null
            open.clear()
        }

        for (event in events) {
            if (event.timeMs >= end) break
            when (event.type) {
                RESUMED -> {
                    if (current != event.packageName) {
                        close(event.timeMs)
                        current = event.packageName
                        since = event.timeMs
                    }
                    open.add(event.className)
                }
                PAUSED, STOPPED -> if (current == event.packageName) {
                    open.remove(event.className)
                    if (open.isEmpty()) close(event.timeMs)
                }
                SCREEN_OFF, SHUTDOWN -> close(event.timeMs)
            }
        }
        close(minOf(now, end))
        return totals
    }

    /** Unlocks inside [start, end). */
    fun unlocks(events: List<UsageEventLite>, start: Long, end: Long): Int =
        events.count { it.type == KEYGUARD_HIDDEN && it.timeMs >= start && it.timeMs < end }

    /** [totals] without [excluded] packages (this app, launchers, system UI). */
    fun withoutPackages(totals: Map<String, Long>, excluded: Set<String>): Map<String, Long> =
        totals.filterKeys { it !in excluded }
}
