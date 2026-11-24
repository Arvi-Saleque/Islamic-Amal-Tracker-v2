package com.amaltracker.app.widgets

import android.content.Context
import android.os.Build
import com.amaltracker.app.widgets.prayer.PrayerEngineConfig
import com.amaltracker.app.widgets.prayer.PrayerTimeEngine
import java.time.LocalDate
import java.time.ZoneId
import java.time.ZonedDateTime
import java.time.chrono.HijrahDate
import java.time.format.TextStyle
import java.time.temporal.ChronoField
import java.util.Locale
import java.util.TimeZone

/**
 * The date line of the routine and large prayer widgets: "সোমবার, ২৩ নভেম্বর ·
 * ১২ জমাদিউস সানি ১৪৪৮". The Hijri date is Java's Umm al-Qura calendar shifted
 * by the same offset the app uses (`HijriCalendar` in Dart), which the app
 * saves as [OFFSET_KEY]. It needs Android 8+; older phones show only the
 * Gregorian date.
 */
object RoutineHijri {
    private const val PREFS = "HomeWidgetPreferences"
    internal const val OFFSET_KEY = "hijri_offset_days"

    // Same names as AppDateFormatter.hijriMonthNamesBengali / English.
    private val monthsBn = listOf(
        "মহররম", "সফর", "রবিউল আউয়াল", "রবিউস সানি", "জমাদিউল আউয়াল", "জমাদিউস সানি",
        "রজব", "শাবান", "রমজান", "শওয়াল", "জিলকদ", "জিলহজ"
    )
    private val monthsEn = listOf(
        "Muharram", "Safar", "Rabi' al-Awwal", "Rabi' al-Thani", "Jumada al-Awwal", "Jumada al-Thani",
        "Rajab", "Sha'ban", "Ramadan", "Shawwal", "Dhu al-Qa'dah", "Dhu al-Hijjah"
    )

    // Zones whose moon sighting is one day after Umm al-Qura (as in Dart).
    private val oneDayBehindZones = setOf(
        "Asia/Dhaka", "Asia/Dacca", "Asia/Kolkata", "Asia/Calcutta", "Asia/Karachi",
        "Asia/Kathmandu", "Asia/Katmandu", "Asia/Colombo", "Asia/Thimphu"
    )

    fun dateLine(context: Context, date: LocalDate, localeCode: String): String {
        val bn = localeCode == "bn"
        val locale = if (bn) Locale("bn") else Locale.ENGLISH
        val weekday = date.dayOfWeek.getDisplayName(TextStyle.FULL, locale)
        val month = date.month.getDisplayName(TextStyle.FULL, locale)
        val gregorian = WidgetThemeUtils.localizeDigits("$weekday, ${date.dayOfMonth} $month", localeCode)
        val hijri = hijri(hijriCivilDay(context, date), offsetDays(context), bn) ?: return gregorian
        return "$gregorian · $hijri"
    }

    /** The app's saved offset; before the app has saved one, the device zone decides. */
    fun offsetDays(context: Context): Int {
        val saved = try {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getString(OFFSET_KEY, null)?.trim()?.toIntOrNull()
        } catch (_: Exception) {
            null
        }
        return saved ?: autoOffset(TimeZone.getDefault().id)
    }

    /**
     * The day whose Hijri date is shown: the Islamic day starts at Maghrib,
     * so from today's Maghrib (the location's, from the prayer widget's
     * engine config) it is tomorrow's. Without prayer times, [date].
     */
    fun hijriCivilDay(context: Context, date: LocalDate): LocalDate {
        if (date != LocalDate.now()) return date
        return try {
            val raw = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getString(PrayerWidgetDataStore.ENGINE_CONFIG_KEY, null)
            val config = PrayerEngineConfig.parse(raw) ?: return date
            val zone = config.zoneId ?: ZoneId.systemDefault()
            val maghrib = PrayerTimeEngine.calculate(config.calculation, date, zone).maghrib
            if (ZonedDateTime.now(zone).isBefore(maghrib)) date else date.plusDays(1)
        } catch (_: Exception) {
            date
        }
    }

    internal fun autoOffset(zoneId: String?): Int = if (zoneId in oneDayBehindZones) -1 else 0

    /** "12 জমাদিউস সানি 1448" for [date] shifted by [offsetDays]; null before Android 8. */
    internal fun hijri(date: LocalDate, offsetDays: Int, bn: Boolean): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return null
        return try {
            val h = HijrahDate.from(date.plusDays(offsetDays.toLong()))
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
