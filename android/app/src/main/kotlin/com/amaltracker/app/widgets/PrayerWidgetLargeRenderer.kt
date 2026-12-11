package com.amaltracker.app.widgets

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.net.Uri
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import com.amaltracker.app.MainActivity
import com.amaltracker.app.R
import com.amaltracker.app.widgets.prayer.PrayerStatuses
import org.json.JSONObject
import java.time.LocalDate

/**
 * The prayer widget (W2). Wide: the same header as the routine widget (date
 * with Hijri, the window now with its bar and time left), full mark
 * buttons, today's five prayers and the missed ones, and an undo bar after
 * a mark. Narrow (`widget_current_prayer_small`, same ids): the window now,
 * the fard buttons (short labels when very narrow), a row of sunnah / witr
 * buttons, the date when there is room. Without any snapshot,
 * [PrayerWidgetRenderer]'s fallback is shown.
 */
object PrayerWidgetLargeRenderer {
    private const val MIN_WIDTH_DP = 250
    private const val MIN_HEIGHT_DP = 140
    private const val MISSED_MIN_HEIGHT_DP = 165
    private const val RANGE_MIN_HEIGHT_DP = 185
    /** Narrow layout: below this width the fard buttons say জা / আ / দে. */
    private const val SHORT_FARD_MAX_WIDTH_DP = 170
    /** Narrow layout: the date line from this height, the parts row from the next. */
    private const val NARROW_DATE_MIN_HEIGHT_DP = 165
    private const val NARROW_PARTS_MIN_HEIGHT_DP = 130
    private const val PREFS = "HomeWidgetPreferences"
    private const val UNDO_KEY = "prayer_widget_undo_json"
    const val UNDO_WINDOW_MS = 4_000L
    private const val REQUEST_TICK = 7613

    /** Extra on a mark intent: what the undo bar shows after it. */
    const val EXTRA_UNDO_TITLE = "extra_undo_title"

    private val FARD_KEYS = listOf("fajr", "dhuhr", "asr", "maghrib", "isha")

    private fun sizeDp(context: Context, widgetId: Int): Pair<Int, Int> {
        // Portrait size: min width x max height (0 until the launcher says).
        val options = AppWidgetManager.getInstance(context).getAppWidgetOptions(widgetId)
        return options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0) to
            options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
    }

    fun isLarge(context: Context, widgetId: Int): Boolean {
        val (width, height) = sizeDp(context, widgetId)
        return width >= MIN_WIDTH_DP && height >= MIN_HEIGHT_DP
    }

    fun saveUndo(context: Context, title: String) {
        prefs(context).edit()
            .putString(UNDO_KEY, JSONObject().put("title", title).put("at", System.currentTimeMillis()).toString())
            .commit()
    }

    fun clearUndo(context: Context) {
        prefs(context).edit().remove(UNDO_KEY).commit()
    }

    private fun pendingUndo(context: Context, nowMs: Long): JSONObject? {
        val raw = prefs(context).getString(UNDO_KEY, null) ?: return null
        val json = try {
            JSONObject(raw)
        } catch (_: Exception) {
            return null
        }
        return if (nowMs - json.optLong("at", 0L) in 0 until UNDO_WINDOW_MS) json else null
    }

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private class Colors(
        val primary: Int,
        val secondary: Int,
        val accent: Int,
        val inverse: Int,
        val surface: Int,
        val disabled: Int,
        val track: Int,
        val danger: Int
    )

    fun render(context: Context, widgetId: Int, snapshot: PrayerWidgetSnapshot): RemoteViews {
        val (width, height) = sizeDp(context, widgetId)
        val narrow = !(width >= MIN_WIDTH_DP && height >= MIN_HEIGHT_DP)
        val views = RemoteViews(
            context.packageName,
            if (narrow) R.layout.widget_current_prayer_small else R.layout.widget_current_prayer_large
        )
        PrayerWidgetRefreshScheduler.ensureScheduled(context, snapshot)
        val nowMs = System.currentTimeMillis()

        val isDark = snapshot.isDark
        views.setInt(
            R.id.pwl_root,
            "setBackgroundResource",
            if (isDark) R.drawable.widget_prayer_background_dark else R.drawable.widget_prayer_background_light
        )
        WidgetThemeUtils.applyViewBackgroundTint(views, R.id.pwl_root, WidgetThemeUtils.parseColor(snapshot.backgroundColor, Color.TRANSPARENT))
        views.setOnClickPendingIntent(R.id.pwl_root, openPrayerIntent(context, 7620 + widgetId))
        val colors = Colors(
            primary = WidgetThemeUtils.parseColor(snapshot.primaryTextColor, if (isDark) Color.WHITE else Color.DKGRAY),
            secondary = WidgetThemeUtils.parseColor(snapshot.secondaryTextColor, Color.GRAY),
            accent = WidgetThemeUtils.parseColor(snapshot.accentColor, Color.rgb(228, 176, 7)),
            inverse = WidgetThemeUtils.parseColor(snapshot.inverseTextColor, Color.BLACK),
            surface = WidgetThemeUtils.parseColor(snapshot.secondarySurfaceColor, Color.LTGRAY),
            disabled = WidgetThemeUtils.parseColor(snapshot.disabledColor, Color.GRAY),
            track = WidgetThemeUtils.parseColor(snapshot.progressTrackColor, Color.TRANSPARENT),
            danger = WidgetThemeUtils.parseColor(snapshot.dangerColor, Color.RED)
        )

        val locale = localeOf(context, snapshot)
        val strings = RoutineWidgetRenderer.localizedContext(context, locale)

        if (snapshot.needsLocation) {
            renderNeedsLocation(context, views, widgetId, strings, colors, narrow, height)
            return views
        }

        // Header: date, the window now (bar, time left, start-end) or the next one.
        views.setTextViewText(R.id.tv_pwl_date, RoutineHijri.dateLine(context, LocalDate.now(), locale))
        views.setTextColor(R.id.tv_pwl_date, colors.secondary)
        views.setTextColor(R.id.tv_pwl_title, colors.primary)
        views.setTextColor(R.id.chrono_pwl_left, colors.accent)
        views.setTextColor(R.id.tv_pwl_range, colors.secondary)
        val isToday = snapshot.snapshotDateIso == LocalDate.now().toString()
        val active = if (isToday) RoutineWidgetRows.activePrayer(snapshot.prayers, nowMs) else null
        if (active != null) {
            views.setTextViewText(R.id.tv_pwl_title, active.prayerLabel)
            if (active.prayerKey.startsWith("forbidden", ignoreCase = true)) {
                views.setTextColor(R.id.tv_pwl_title, colors.danger)
            }
            views.setViewVisibility(R.id.pb_pwl_window, View.VISIBLE)
            views.setProgressBar(R.id.pb_pwl_window, 100, RoutineWidgetRows.windowPercent(active, nowMs), false)
            WidgetThemeUtils.applyProgressTint(views, R.id.pb_pwl_window, colors.accent, WidgetThemeUtils.withAlpha(colors.accent, 0x33))
            val prefix = snapshot.timeRemainingPrefix.ifBlank { strings.getString(R.string.routine_widget_left) }
            countdown(views, active.shownEndMillis - nowMs, "$prefix %s")
            val range = listOf(active.startText, active.endText).filter { it.isNotBlank() }.joinToString(" – ")
            views.setTextViewText(R.id.tv_pwl_range, range)
            views.setViewVisibility(R.id.tv_pwl_range, if (range.isNotBlank() && height >= RANGE_MIN_HEIGHT_DP) View.VISIBLE else View.GONE)
            renderButtons(
                context, views, widgetId, snapshot, active, strings, locale, colors,
                shortFard = narrow && width in 1 until SHORT_FARD_MAX_WIDTH_DP
            )
        } else {
            views.setViewVisibility(R.id.pb_pwl_window, View.GONE)
            views.setViewVisibility(R.id.pwl_actions, View.GONE)
            views.setViewVisibility(R.id.tv_pwl_range, View.GONE)
            val next = if (isToday) RoutineWidgetRows.nextPrayer(snapshot.prayers, nowMs) else null
            if (next != null) {
                views.setTextViewText(R.id.tv_pwl_title, "${snapshot.nextPrayerCompactPrefix} ${next.prayerLabel}".trim())
                countdown(views, next.startMillis - nowMs, "${next.startText} · %s")
            } else {
                views.setTextViewText(
                    R.id.tv_pwl_title,
                    snapshot.openPrayerCompactLabel.ifBlank { strings.getString(R.string.widget_open_app_to_update) }
                )
                views.setChronometer(R.id.chrono_pwl_left, SystemClock.elapsedRealtime(), null, false)
                views.setViewVisibility(R.id.chrono_pwl_left, View.GONE)
            }
        }

        // Today's five prayers, or the undo bar for a few seconds after a mark.
        val undo = pendingUndo(context, nowMs)
        if (undo != null) {
            views.setViewVisibility(R.id.pwl_day_row, View.GONE)
            views.setViewVisibility(R.id.tv_pwl_missed, View.GONE)
            views.setViewVisibility(R.id.pwl_undo_bar, View.VISIBLE)
            views.setTextViewText(R.id.tv_pwl_undo_text, "✓ ${undo.optString("title")}")
            views.setTextColor(R.id.tv_pwl_undo_text, colors.primary)
            views.setTextViewText(R.id.btn_pwl_undo, strings.getString(R.string.routine_widget_undo))
            views.setTextColor(R.id.btn_pwl_undo, colors.accent)
            WidgetThemeUtils.applyViewBackgroundTint(views, R.id.pwl_undo_bar, WidgetThemeUtils.withAlpha(colors.accent, 0x22))
            views.setOnClickPendingIntent(R.id.btn_pwl_undo, undoIntent(context, widgetId))
        } else {
            views.setViewVisibility(R.id.pwl_undo_bar, View.GONE)
            views.setViewVisibility(R.id.pwl_day_row, if (isToday) View.VISIBLE else View.GONE)
            if (isToday) renderDayRow(views, snapshot, active, strings, colors)
            val missed = PrayerWidgetRenderer.missedPrayersText(snapshot, nowMs)
            views.setTextViewText(R.id.tv_pwl_missed, "${snapshot.rowMissedLabel} ${missed.ifBlank { "—" }}".trim())
            views.setViewVisibility(R.id.tv_pwl_missed, if (isToday && height >= MISSED_MIN_HEIGHT_DP) View.VISIBLE else View.GONE)
        }
        if (narrow) {
            // 0 = size not known yet: show everything.
            val hasParts = active?.parts?.any { !it.isPrimary } == true
            val partsFit = height == 0 || height >= NARROW_PARTS_MIN_HEIGHT_DP
            views.setViewVisibility(R.id.pwl_parts, if (hasParts && partsFit && undo == null) View.VISIBLE else View.GONE)
            views.setViewVisibility(
                R.id.tv_pwl_date,
                if (height == 0 || height >= NARROW_DATE_MIN_HEIGHT_DP) View.VISIBLE else View.GONE
            )
            if (active?.parts?.none { it.isPrimary } != false) views.setViewVisibility(R.id.pwl_actions, View.GONE)
        }
        scheduleTick(context, active != null, undo)
        return views
    }

    /**
     * No location set (2.3.9): the app has no prayer times, so instead of an
     * empty widget it says "Set location"; a tap opens the location setup.
     * The normal render sets every view it uses again, so nothing hidden
     * here stays hidden once a location is set.
     */
    private fun renderNeedsLocation(
        context: Context,
        views: RemoteViews,
        widgetId: Int,
        strings: Context,
        colors: Colors,
        narrow: Boolean,
        height: Int
    ) {
        views.setTextViewText(R.id.tv_pwl_date, RoutineHijri.dateLine(context, LocalDate.now(), localeOfStrings(strings)))
        views.setTextColor(R.id.tv_pwl_date, colors.secondary)
        views.setTextViewText(R.id.tv_pwl_title, "\uD83D\uDCCD " + strings.getString(R.string.widget_set_location))
        views.setTextColor(R.id.tv_pwl_title, colors.accent)
        views.setViewVisibility(R.id.pb_pwl_window, View.GONE)
        views.setViewVisibility(R.id.pwl_actions, View.GONE)
        views.setChronometer(R.id.chrono_pwl_left, SystemClock.elapsedRealtime(), null, false)
        views.setViewVisibility(R.id.chrono_pwl_left, View.GONE)
        views.setViewVisibility(R.id.pwl_undo_bar, View.GONE)
        if (narrow) {
            views.setViewVisibility(R.id.pwl_parts, View.GONE)
            views.setViewVisibility(R.id.tv_pwl_date, View.VISIBLE)
        } else {
            views.setViewVisibility(R.id.pwl_day_row, View.GONE)
            views.setViewVisibility(R.id.tv_pwl_missed, View.GONE)
            views.setTextViewText(R.id.tv_pwl_range, strings.getString(R.string.widget_set_location_hint))
            views.setTextColor(R.id.tv_pwl_range, colors.secondary)
            views.setViewVisibility(R.id.tv_pwl_range, View.VISIBLE)
        }
        views.setOnClickPendingIntent(R.id.pwl_root, openLocationIntent(context, 7950 + widgetId))
    }

    @Suppress("DEPRECATION")
    private fun localeOfStrings(strings: Context): String =
        strings.resources.configuration.locale?.language ?: ""

    /** Opens the prayer page and its location setup (`homeWidget://prayer/location`). */
    internal fun openLocationIntent(context: Context, requestCode: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = "es.antonborri.home_widget.action.LAUNCH"
            data = Uri.parse("homeWidget://prayer/location")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        return PendingIntent.getActivity(context, requestCode, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    private fun countdown(views: RemoteViews, leftMs: Long, format: String) {
        views.setViewVisibility(R.id.chrono_pwl_left, View.VISIBLE)
        views.setChronometerCountDown(R.id.chrono_pwl_left, true)
        views.setChronometer(R.id.chrono_pwl_left, SystemClock.elapsedRealtime() + leftMs.coerceAtLeast(0L), format, true)
    }

    /** The app's language: Bangla when the snapshot's own labels are Bangla. */
    private fun localeOf(context: Context, snapshot: PrayerWidgetSnapshot): String {
        val sample = snapshot.timeRemainingPrefix + snapshot.currentPrayerLabel + snapshot.rowMissedLabel
        if (sample.any { it in 'ঀ'..'৿' }) return "bn"
        if (sample.isNotBlank()) return "en"
        return RoutineWidgetDataStore.lastLocaleCode(context)
    }

    /** Jamaat / awal / late, then up to two sunnah / witr parts, with rakats. */
    private fun renderButtons(
        context: Context,
        views: RemoteViews,
        widgetId: Int,
        snapshot: PrayerWidgetSnapshot,
        active: PrayerWidgetPrayerSnapshot,
        strings: Context,
        locale: String,
        colors: Colors,
        shortFard: Boolean = false
    ) {
        val fard = active.parts.firstOrNull { it.isPrimary }
        val extras = active.parts.filter { !it.isPrimary }.take(2)
        if (fard == null && extras.isEmpty()) {
            views.setViewVisibility(R.id.pwl_actions, View.GONE)
            return
        }
        views.setViewVisibility(R.id.pwl_actions, View.VISIBLE)

        fun style(id: Int, selected: Boolean, enabled: Boolean) {
            views.setInt(
                id,
                "setBackgroundResource",
                if (selected) R.drawable.widget_action_button_primary_light
                else WidgetThemeUtils.chipBackground(snapshot.isDark)
            )
            val fill = when {
                !enabled -> WidgetThemeUtils.withAlpha(colors.disabled, 0x22)
                selected -> colors.accent
                else -> WidgetThemeUtils.withAlpha(colors.accent, 0x26)
            }
            val text = when {
                !enabled -> colors.disabled
                selected -> colors.inverse
                else -> colors.primary
            }
            WidgetThemeUtils.applyViewBackgroundTint(views, id, fill)
            views.setTextColor(id, text)
        }

        val noOp = noOpIntent(context, 7640 + widgetId)
        val fardIds = intArrayOf(R.id.btn_pwl_fard_j, R.id.btn_pwl_fard_a, R.id.btn_pwl_fard_l)
        // Which buttons (a woman has no Jamaat one): from the snapshot.
        val fardTypes = snapshot.fardButtons
        if (fard == null) {
            fardIds.forEach { views.setViewVisibility(it, View.GONE) }
        } else {
            val completed = PrayerStatuses.isCompleted(fard.status)
            val selected = fardTypes.indexOf(FardButtons.typeForStatus(fard.status, fardTypes))
            for (i in fardIds.indices) {
                val id = fardIds[i]
                val type = fardTypes.getOrNull(i)
                if (type == null) {
                    views.setViewVisibility(id, View.GONE)
                    continue
                }
                val label = strings.getString(FardButtons.labelRes(type))
                val shortLabel = FardButtons.shortLabel(snapshot, type)
                views.setViewVisibility(id, View.VISIBLE)
                views.setTextViewText(id, if (shortFard && shortLabel.isNotBlank()) shortLabel else label)
                style(id, completed && i == selected, completed || fard.isActionEnabled)
                views.setOnClickPendingIntent(
                    id,
                    if (!completed && fard.isActionEnabled) {
                        markIntent(context, widgetId, i, fard, type, "${active.prayerLabel} · $label", fard.dateIso ?: snapshot.snapshotDateIso)
                    } else {
                        noOp
                    }
                )
            }
        }

        val partIds = intArrayOf(R.id.btn_pwl_part_1, R.id.btn_pwl_part_2)
        for (i in partIds.indices) {
            val id = partIds[i]
            val part = extras.getOrNull(i)
            if (part == null) {
                views.setViewVisibility(id, View.GONE)
                continue
            }
            val completed = PrayerStatuses.isCompleted(part.status)
            val label = partLabel(part, strings, locale)
            views.setViewVisibility(id, View.VISIBLE)
            views.setTextViewText(id, if (completed) "$label ✓" else label)
            style(id, completed, completed || part.isActionEnabled)
            views.setOnClickPendingIntent(
                id,
                if (!completed && part.isActionEnabled) {
                    markIntent(context, widgetId, 3 + i, part, part.type, "${active.prayerLabel} · $label", part.dateIso ?: snapshot.snapshotDateIso)
                } else {
                    noOp
                }
            )
        }
    }

    /** "সুন্নত ৪", "বিতর ৩"; other parts keep the snapshot's short label. */
    internal fun partLabel(part: PrayerWidgetPartSnapshot, strings: Context, locale: String): String {
        val base = if (part.type.startsWith("sunnah")) {
            strings.getString(R.string.routine_widget_sunnah)
        } else {
            part.compactActionLabel.removeSuffix("✓").trim()
        }
        val rakat = part.rakat
        val withRakat = part.type.startsWith("sunnah") || part.type == "witr"
        return if (withRakat && rakat != null && rakat > 0) {
            "$base ${WidgetThemeUtils.localizeDigits(rakat.toString(), locale)}"
        } else {
            base
        }
    }

    /** The five fard prayers of today with their marks; the one now is tinted. */
    private fun renderDayRow(
        views: RemoteViews,
        snapshot: PrayerWidgetSnapshot,
        active: PrayerWidgetPrayerSnapshot?,
        strings: Context,
        colors: Colors
    ) {
        val statuses = HashMap<String, String>()
        for (status in snapshot.todayFardStatuses) statuses[status.prayerKey] = status.status
        val today = snapshot.snapshotDateIso
        for (prayer in snapshot.prayers) {
            for (part in prayer.parts) {
                if (!part.isPrimary || (part.dateIso != null && part.dateIso != today)) continue
                if (part.prayerKey !in statuses || PrayerStatuses.isCompleted(part.status)) statuses[part.prayerKey] = part.status
            }
        }
        val isFriday = statuses.containsKey("jumuah") || snapshot.prayers.any { it.isJumuah }
        val cells = intArrayOf(R.id.pwl_cell_1, R.id.pwl_cell_2, R.id.pwl_cell_3, R.id.pwl_cell_4, R.id.pwl_cell_5)
        val names = intArrayOf(R.id.tv_pwl_name_1, R.id.tv_pwl_name_2, R.id.tv_pwl_name_3, R.id.tv_pwl_name_4, R.id.tv_pwl_name_5)
        val states = intArrayOf(R.id.tv_pwl_state_1, R.id.tv_pwl_state_2, R.id.tv_pwl_state_3, R.id.tv_pwl_state_4, R.id.tv_pwl_state_5)
        val activeKey = active?.prayerKey
        for (i in FARD_KEYS.indices) {
            val key = FARD_KEYS[i]
            val jumuah = key == "dhuhr" && isFriday
            val name = strings.getString(
                when (key) {
                    "fajr" -> R.string.prayer_widget_fajr
                    "dhuhr" -> if (jumuah) R.string.prayer_widget_jumuah else R.string.prayer_widget_dhuhr
                    "asr" -> R.string.prayer_widget_asr
                    "maghrib" -> R.string.prayer_widget_maghrib
                    else -> R.string.prayer_widget_isha
                }
            )
            val status = (if (jumuah) statuses["jumuah"] else null) ?: statuses[key] ?: "not_marked"
            val (text, color) = stateText(status, strings, colors)
            val isNow = activeKey == key || (key == "dhuhr" && activeKey == "jumuah")
            views.setTextViewText(names[i], name)
            views.setTextColor(names[i], if (isNow) colors.primary else colors.secondary)
            views.setTextViewText(states[i], text)
            views.setTextColor(states[i], color)
            views.setInt(cells[i], "setBackgroundResource", WidgetThemeUtils.chipBackground(snapshot.isDark))
            WidgetThemeUtils.applyViewBackgroundTint(
                views,
                cells[i],
                if (isNow) WidgetThemeUtils.withAlpha(colors.accent, 0x33) else WidgetThemeUtils.withAlpha(colors.surface, 0xCC)
            )
        }
    }

    private fun stateText(status: String, strings: Context, colors: Colors): Pair<String, Int> = when (status) {
        "jamaah" -> "${strings.getString(R.string.routine_widget_jamaah)} ✓" to colors.accent
        "masbuq" -> "${strings.getString(R.string.routine_widget_masbuq)} ✓" to colors.accent
        "late", "late_within_time" -> "${strings.getString(R.string.routine_widget_late)} ✓" to colors.accent
        "awal", "prayed", "on_time", "completed_on_time" -> "✓" to colors.accent
        "kaza", "kaza_completed" -> strings.getString(R.string.prayer_widget_kaza) to colors.primary
        "missed" -> strings.getString(R.string.prayer_widget_missed) to colors.danger
        "excused" -> strings.getString(R.string.prayer_widget_excused) to colors.secondary
        else -> "○" to colors.secondary
    }

    /**
     * Redraw when the undo bar ends, and every 5 minutes inside a window so
     * its bar moves (the refresh scheduler covers the window changes).
     */
    private fun scheduleTick(context: Context, inWindow: Boolean, undo: JSONObject?) {
        val now = System.currentTimeMillis()
        val candidates = mutableListOf<Long>()
        if (inWindow) candidates.add(now + 5 * 60_000L)
        undo?.let { candidates.add(it.optLong("at") + UNDO_WINDOW_MS + 300L) }
        val at = candidates.filter { it > now }.minOrNull() ?: return
        val intent = Intent(context, PrayerWidgetRefreshReceiver::class.java).apply {
            action = PrayerWidgetRefreshReceiver.ACTION_REFRESH_PRAYER_WIDGET
            data = Uri.parse("amaltracker-prayer://tick")
        }
        val pending = PendingIntent.getBroadcast(context, REQUEST_TICK, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        setWidgetRefreshAlarm(context, at, pending)
    }

    private fun markIntent(
        context: Context,
        widgetId: Int,
        index: Int,
        part: PrayerWidgetPartSnapshot,
        partType: String,
        title: String,
        dateIso: String
    ): PendingIntent {
        val intent = Intent(context, PrayerWidgetActionReceiver::class.java).apply {
            action = PrayerWidgetActionReceiver.ACTION_MARK_PRAYER_PART
            data = Uri.parse("amaltracker-prayer://mark/$widgetId/$index")
            putExtra(PrayerWidgetActionReceiver.EXTRA_PRAYER_KEY, part.prayerKey)
            putExtra(PrayerWidgetActionReceiver.EXTRA_PART_ID, part.id)
            putExtra(PrayerWidgetActionReceiver.EXTRA_PART_TYPE, partType)
            putExtra(PrayerWidgetActionReceiver.EXTRA_DATE_ISO, dateIso)
            putExtra(EXTRA_UNDO_TITLE, title)
        }
        return PendingIntent.getBroadcast(context, 7630, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    private fun undoIntent(context: Context, widgetId: Int): PendingIntent {
        val intent = Intent(context, PrayerWidgetActionReceiver::class.java).apply {
            action = PrayerWidgetActionReceiver.ACTION_UNDO_LAST_PRAYER_WIDGET_ACTION
            data = Uri.parse("amaltracker-prayer://undo/$widgetId")
        }
        return PendingIntent.getBroadcast(context, 7631, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    private fun noOpIntent(context: Context, requestCode: Int): PendingIntent {
        val intent = Intent(context, PrayerWidgetActionReceiver::class.java).apply {
            action = PrayerWidgetActionReceiver.ACTION_NO_OP
        }
        return PendingIntent.getBroadcast(context, requestCode, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    private fun openPrayerIntent(context: Context, requestCode: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = "es.antonborri.home_widget.action.LAUNCH"
            data = Uri.parse("homeWidget://prayer")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        return PendingIntent.getActivity(context, requestCode, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }
}
