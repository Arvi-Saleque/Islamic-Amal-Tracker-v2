package com.amaltracker.app

import android.content.Context
import android.content.res.Configuration
import java.util.Locale

/**
 * Order of full-screen reminders that fire together. Same-minute reminders
 * arrive as separate alarms in no fixed order, so the screen sorts them:
 * the louder one first (Gentle before Silent, like the same-minute policy in
 * Dart, `reminder_same_minute_policy.dart`), then in arrival order.
 */
object FullScreenReminderOrder {
    private const val MINUTE_MILLIS = 60_000L

    fun rank(reminder: FullScreenReminderPayload): Int = if (reminder.isSilent) 0 else 1

    fun sameMinute(a: FullScreenReminderPayload, b: FullScreenReminderPayload): Boolean =
        a.triggerAtMillis / MINUTE_MILLIS == b.triggerAtMillis / MINUTE_MILLIS

    /** True when [next] should take the screen now and [current] wait. */
    fun shouldJumpAhead(current: FullScreenReminderPayload, next: FullScreenReminderPayload): Boolean =
        sameMinute(current, next) && rank(next) > rank(current)

    /** Where [item] goes in [waiting]: earlier minute first, louder first. */
    fun insertIndex(waiting: List<FullScreenReminderPayload>, item: FullScreenReminderPayload): Int {
        val index = waiting.indexOfFirst { comesAfter(it, item) }
        return if (index < 0) waiting.size else index
    }

    private fun comesAfter(queued: FullScreenReminderPayload, item: FullScreenReminderPayload): Boolean {
        val queuedMinute = queued.triggerAtMillis / MINUTE_MILLIS
        val itemMinute = item.triggerAtMillis / MINUTE_MILLIS
        return queuedMinute > itemMinute || (queuedMinute == itemMinute && rank(queued) < rank(item))
    }

    /**
     * [base] in the app's language [localeCode], so the screen's own texts
     * follow the app even when the phone uses another language.
     */
    fun localized(base: Context, localeCode: String): Context {
        if (localeCode.isBlank()) return base
        val configuration = Configuration(base.resources.configuration)
        configuration.setLocale(Locale.forLanguageTag(localeCode))
        return base.createConfigurationContext(configuration)
    }
}
