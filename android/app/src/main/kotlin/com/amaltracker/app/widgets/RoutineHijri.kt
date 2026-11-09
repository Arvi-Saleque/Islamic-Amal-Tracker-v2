package com.amaltracker.app.widgets

import android.os.Build
import java.time.LocalDate
import java.time.chrono.HijrahDate
import java.time.format.TextStyle
import java.time.temporal.ChronoField
import java.util.Locale

/**
 * The date line of the routine widget: "সোমবার, ৯ নভেম্বর · ১৮ জুমাদাল উলা
 * ১৪৪৮". The Hijri date is Java's (Umm al-Qura based) calendar; it needs
 * Android 8+, older phones show only the Gregorian date.
 */
object RoutineHijri {
    private val monthsBn = listOf(
        "মুহাররম", "সফর", "রবিউল আউয়াল", "রবিউস সানি", "জুমাদাল উলা", "জুমাদাস সানি",
        "রজব", "শাবান", "রমজান", "শাওয়াল", "জিলকদ", "জিলহজ"
    )
    private val monthsEn = listOf(
        "Muharram", "Safar", "Rabi al-Awwal", "Rabi al-Thani", "Jumada al-Ula", "Jumada al-Akhirah",
        "Rajab", "Sha'ban", "Ramadan", "Shawwal", "Dhu al-Qadah", "Dhu al-Hijjah"
    )

    fun dateLine(date: LocalDate, localeCode: String): String {
        val bn = localeCode == "bn"
        val locale = if (bn) Locale("bn") else Locale.ENGLISH
        val weekday = date.dayOfWeek.getDisplayName(TextStyle.FULL, locale)
        val month = date.month.getDisplayName(TextStyle.FULL, locale)
        val gregorian = WidgetThemeUtils.localizeDigits("$weekday, ${date.dayOfMonth} $month", localeCode)
        val hijri = hijri(date, bn) ?: return gregorian
        return "$gregorian · $hijri"
    }

    private fun hijri(date: LocalDate, bn: Boolean): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return null
        return try {
            val h = HijrahDate.from(date)
            val day = h.get(ChronoField.DAY_OF_MONTH)
            val month = h.get(ChronoField.MONTH_OF_YEAR)
            val year = h.get(ChronoField.YEAR)
            val name = (if (bn) monthsBn else monthsEn)[month - 1]
            WidgetThemeUtils.localizeDigits("$day $name $year", if (bn) "bn" else "en")
        } catch (_: Exception) {
            null
        }
    }
}
