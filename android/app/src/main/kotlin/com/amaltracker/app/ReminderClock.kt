package com.amaltracker.app

import android.content.Context
import android.text.format.DateFormat
import com.amaltracker.app.widgets.WidgetThemeUtils
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Times and numbers on the native screens (full-screen reminders, durood
 * reminders, app locks) written like the app writes them: 12-hour "h:mm AM"
 * as `AppTimeFormatter` does, with Bangla digits when the app is in Bangla,
 * whatever the phone's own language is.
 */
object ReminderClock {
    /** "bn" for any Bangla locale code ("bn", "bn_BD"), else the code as is. */
    fun normalize(localeCode: String?): String {
        val code = localeCode?.trim().orEmpty()
        return if (code.startsWith("bn")) "bn" else code
    }

    /** The time of [millis] in the app's style; the phone's own format when no app language is known. */
    fun time(context: Context, millis: Long, localeCode: String?): String {
        val code = normalize(localeCode)
        if (code.isEmpty()) return DateFormat.getTimeFormat(context).format(Date(millis))
        val text = SimpleDateFormat("h:mm a", Locale.ENGLISH).format(Date(millis))
        return digits(text, code)
    }

    /** [text] with its digits in the app language's digit set. */
    fun digits(text: CharSequence, localeCode: String?): String =
        WidgetThemeUtils.localizeDigits(text.toString(), normalize(localeCode))
}
