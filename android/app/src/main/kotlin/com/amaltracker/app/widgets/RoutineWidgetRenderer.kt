package com.amaltracker.app.widgets

import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import com.amaltracker.app.MainActivity
import com.amaltracker.app.R
import com.amaltracker.app.widgets.prayer.PrayerStatuses
import org.json.JSONObject
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId

/** Draws the "আজকের রুটিন" widget (W5) from [RoutineWidgetDataStore]. */
object RoutineWidgetRenderer {
    private const val REQUEST_REFRESH = 7611

    fun nowMinute(): Int {
        val t = LocalTime.now()
        return t.hour * 60 + t.minute
    }

    /** Below this height (dp) the widget shows [R.layout.widget_routine_compact]. */
    private const val COMPACT_MAX_HEIGHT_DP = 190

    /** Short widget (about two rows high): no list, one focus row. */
    private fun isCompact(context: Context, widgetId: Int): Boolean {
        // Portrait height; 0 while the launcher has not told us yet.
        val height = android.appwidget.AppWidgetManager.getInstance(context)
            .getAppWidgetOptions(widgetId)
            .getInt(android.appwidget.AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
        return height in 1 until COMPACT_MAX_HEIGHT_DP
    }

    fun render(context: Context, widgetId: Int): RemoteViews {
        val compact = isCompact(context, widgetId)
        val views = RemoteViews(
            context.packageName,
            if (compact) R.layout.widget_routine_compact else R.layout.widget_routine
        )
        val raw = RoutineWidgetDataStore.readCurrentSnapshot(context)
        views.setOnClickPendingIntent(R.id.routine_widget_header, openIntent(context, "routines", 7600 + widgetId))
        if (raw == null) {
            renderStale(context, views)
            return views
        }
        // The launcher re-applies a new RemoteViews onto the views it already
        // has, so everything the stale state hides is shown again here.
        views.setViewVisibility(R.id.tv_routine_progress, View.VISIBLE)
        views.setViewVisibility(R.id.chrono_routine_next, View.VISIBLE)

        val locale = raw.optString("localeCode")
        val strings = localizedContext(context, locale)
        val nowMs = System.currentTimeMillis()
        val storedPrayer = PrayerWidgetDataStore.resolveSnapshot(context)
        // Kept from any day: without a location no newer snapshot comes.
        val needsLocation = storedPrayer?.needsLocation == true
        val prayer = storedPrayer?.takeIf { it.snapshotDateIso == LocalDate.now().toString() }
        // Prayer marks made on a widget show at once, before the app syncs.
        val snapshot = RoutineWidgetRows.withPrayerMarks(
            raw,
            RoutineWidgetRows.fardStatuses(prayer, raw.optString("snapshotDateIso")),
            strings.getString(R.string.routine_widget_jamaah)
        )
        val primary = WidgetThemeUtils.parseColor(snapshot.optString("primaryTextColor"), Color.DKGRAY)
        val secondary = WidgetThemeUtils.parseColor(snapshot.optString("secondaryTextColor"), Color.GRAY)
        val accent = WidgetThemeUtils.parseColor(snapshot.optString("accentColor"), Color.rgb(228, 176, 7))
        val bg = WidgetThemeUtils.parseColor(snapshot.optString("bgColor"), Color.WHITE)
        val colors = HeaderColors(primary, secondary, accent, bg)
        views.setInt(
            R.id.routine_widget_root,
            "setBackgroundResource",
            if (WidgetThemeUtils.isDarkColor(bg)) R.drawable.widget_prayer_background_dark else R.drawable.widget_prayer_background_light
        )
        WidgetThemeUtils.applyViewBackgroundTint(views, R.id.routine_widget_root, bg)

        // Header: date (with Hijri), the prayer window now with how much of
        // it has passed and the time left, and its mark buttons.
        views.setTextViewText(R.id.tv_routine_date, RoutineHijri.dateLine(context, LocalDate.now(), locale))
        views.setTextColor(R.id.tv_routine_date, secondary)
        views.setTextColor(R.id.tv_routine_now, primary)
        views.setTextColor(R.id.chrono_routine_next, accent)
        val active = prayer?.let { RoutineWidgetRows.activePrayer(it.prayers, nowMs) }
        if (needsLocation) {
            // No location: no prayer times; ask for one (tap opens the setup).
            views.setTextViewText(R.id.tv_routine_now, "\uD83D\uDCCD " + strings.getString(R.string.widget_set_location))
            views.setTextColor(R.id.tv_routine_now, accent)
            views.setViewVisibility(R.id.pb_routine_window, View.GONE)
            views.setViewVisibility(R.id.routine_prayer_actions, View.GONE)
            views.setChronometer(R.id.chrono_routine_next, SystemClock.elapsedRealtime(), null, false)
            views.setViewVisibility(R.id.chrono_routine_next, View.GONE)
            views.setOnClickPendingIntent(
                R.id.routine_widget_header,
                PrayerWidgetLargeRenderer.openLocationIntent(context, 7960 + widgetId)
            )
        } else if (prayer != null && active != null) {
            views.setTextViewText(R.id.tv_routine_now, active.prayerLabel)
            if (active.prayerKey.startsWith("forbidden", ignoreCase = true)) {
                views.setTextColor(R.id.tv_routine_now, Color.rgb(210, 75, 58))
            }
            views.setViewVisibility(R.id.pb_routine_window, View.VISIBLE)
            views.setProgressBar(R.id.pb_routine_window, 100, RoutineWidgetRows.windowPercent(active, nowMs), false)
            WidgetThemeUtils.applyProgressTint(views, R.id.pb_routine_window, accent, WidgetThemeUtils.withAlpha(accent, 0x33))
            val prefix = prayer.timeRemainingPrefix.ifBlank { strings.getString(R.string.routine_widget_left) }
            startCountdown(views, active.shownEndMillis - nowMs, "$prefix %s")
            renderPrayerButtons(context, views, widgetId, prayer, active, strings, colors)
        } else {
            views.setViewVisibility(R.id.pb_routine_window, View.GONE)
            views.setViewVisibility(R.id.routine_prayer_actions, View.GONE)
            val next = prayer?.let { RoutineWidgetRows.nextPrayer(it.prayers, nowMs) }
            if (prayer != null && next != null) {
                views.setTextViewText(R.id.tv_routine_now, "${prayer.nextPrayerCompactPrefix} ${next.prayerLabel}".trim())
                startCountdown(views, next.startMillis - nowMs, "${next.startText} · %s")
            } else {
                views.setTextViewText(R.id.tv_routine_now, snapshot.optString("title"))
                views.setChronometer(R.id.chrono_routine_next, SystemClock.elapsedRealtime(), null, false)
                views.setViewVisibility(R.id.chrono_routine_next, View.GONE)
            }
        }
        val percent = RoutineWidgetRows.progressPercent(snapshot)
        views.setTextViewText(R.id.tv_routine_progress, WidgetThemeUtils.localizeDigits("$percent%", locale))
        views.setTextColor(R.id.tv_routine_progress, primary)

        val undo = RoutineWidgetDataStore.pendingUndo(context)
        if (compact) {
            // One focus row instead of the list (hidden while the undo bar shows).
            views.setViewVisibility(R.id.tv_routine_empty, View.GONE)
            renderFocus(context, views, widgetId, snapshot, strings, colors, hide = undo != null)
        } else {
            renderList(context, views, widgetId, snapshot, secondary)
        }

        // Undo bar for a few seconds after a mark.
        if (undo != null) {
            views.setViewVisibility(R.id.routine_undo_bar, View.VISIBLE)
            val what = if (undo.optString("kind") == "dhikr") "+1" else "✓"
            views.setTextViewText(
                R.id.tv_routine_undo_text,
                "${WidgetThemeUtils.localizeDigits(what, locale)} ${undo.optString("title")}"
            )
            views.setTextColor(R.id.tv_routine_undo_text, primary)
            views.setTextColor(R.id.btn_routine_undo, accent)
            views.setTextViewText(R.id.btn_routine_undo, strings.getString(R.string.routine_widget_undo))
            WidgetThemeUtils.applyViewBackgroundTint(views, R.id.routine_undo_bar, WidgetThemeUtils.withAlpha(accent, 0x22))
            views.setOnClickPendingIntent(R.id.btn_routine_undo, actionIntent(context, RoutineWidgetActionReceiver.OP_UNDO, "", 7700 + widgetId))
        } else {
            views.setViewVisibility(R.id.routine_undo_bar, View.GONE)
        }
        return views
    }

    @Suppress("DEPRECATION")
    private fun localeOf(strings: Context): String =
        strings.resources.configuration.locale?.language ?: ""

    private fun renderList(context: Context, views: RemoteViews, widgetId: Int, snapshot: JSONObject, secondary: Int) {
        val display = RoutineWidgetRows.displayRows(snapshot, nowMinute())
        val onlyNow = display.size <= 1
        views.setViewVisibility(R.id.list_routine_rows, if (onlyNow) View.GONE else View.VISIBLE)
        views.setViewVisibility(R.id.tv_routine_empty, if (onlyNow) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.tv_routine_empty, snapshot.optString("emptyTitle"))
        views.setTextColor(R.id.tv_routine_empty, secondary)
        if (onlyNow) return
        val service = Intent(context, RoutineWidgetRemoteViewsService::class.java).apply {
            putExtra(AppWidgetManagerExtra.APP_WIDGET_ID, widgetId)
            data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
        }
        views.setRemoteAdapter(R.id.list_routine_rows, service)
        views.setPendingIntentTemplate(R.id.list_routine_rows, templateIntent(context, widgetId))
        views.setScrollPosition(R.id.list_routine_rows, (RoutineWidgetRows.nowIndex(display) - 1).coerceAtLeast(0))
    }

    /**
     * The short widget's one row: the open amal / dhikr of the time now with
     * its circle / "+", else "Next" and the next prayer or time.
     */
    private fun renderFocus(
        context: Context,
        views: RemoteViews,
        widgetId: Int,
        snapshot: JSONObject,
        strings: Context,
        colors: HeaderColors,
        hide: Boolean
    ) {
        val focus = RoutineWidgetRows.focus(snapshot, nowMinute())
        val item = focus.item
        val next = focus.next
        if (hide || (item == null && next == null)) {
            views.setViewVisibility(R.id.routine_focus_row, View.GONE)
            return
        }
        views.setViewVisibility(R.id.routine_focus_row, View.VISIBLE)
        WidgetThemeUtils.applyViewBackgroundTint(views, R.id.routine_focus_row, WidgetThemeUtils.withAlpha(colors.accent, 0x1C))
        views.setOnClickPendingIntent(R.id.routine_focus_row, openIntent(context, "routines", 7680 + widgetId))
        views.setTextColor(R.id.tv_routine_focus_meta, colors.secondary)
        views.setTextColor(R.id.tv_routine_focus_title, colors.primary)
        views.setTextColor(R.id.tv_routine_focus_count, colors.secondary)
        views.setViewVisibility(R.id.iv_routine_focus_circle, View.GONE)
        views.setViewVisibility(R.id.routine_focus_plus, View.GONE)
        views.setViewVisibility(R.id.tv_routine_focus_count, View.GONE)
        if (item != null) {
            val parent = focus.parent
            views.setTextViewText(
                R.id.tv_routine_focus_meta,
                listOfNotNull(parent?.optString("timeLabel"), parent?.optString("title"))
                    .filter { it.isNotBlank() }
                    .joinToString(" · ")
            )
            views.setTextViewText(R.id.tv_routine_focus_title, item.optString("title"))
            val id = item.optString("id")
            val slot = item.optString("slot")
            val rowDate = item.optString("dateIso")
            if (item.optString("kind") == "dhikr") {
                views.setViewVisibility(R.id.tv_routine_focus_count, View.VISIBLE)
                views.setTextViewText(R.id.tv_routine_focus_count, item.optString("countLabel"))
                views.setViewVisibility(R.id.routine_focus_plus, View.VISIBLE)
                views.setInt(R.id.iv_routine_focus_plus, "setColorFilter", colors.accent)
                WidgetThemeUtils.applyViewBackgroundTint(views, R.id.routine_focus_plus, WidgetThemeUtils.withAlpha(colors.accent, 0x2E))
                views.setOnClickPendingIntent(R.id.routine_focus_action, actionIntent(context, RoutineWidgetActionReceiver.OP_DHIKR, id, 7690 + widgetId, slot, rowDate))
            } else {
                views.setViewVisibility(R.id.iv_routine_focus_circle, View.VISIBLE)
                views.setInt(R.id.iv_routine_focus_circle, "setColorFilter", colors.accent)
                views.setOnClickPendingIntent(R.id.routine_focus_action, actionIntent(context, RoutineWidgetActionReceiver.OP_AMAL, id, 7690 + widgetId, slot, rowDate))
            }
        } else if (next != null) {
            views.setTextViewText(R.id.tv_routine_focus_meta, strings.getString(R.string.routine_widget_next))
            views.setTextViewText(R.id.tv_routine_focus_title, "${next.optString("timeLabel")} · ${next.optString("title")}")
            views.setOnClickPendingIntent(R.id.routine_focus_action, openIntent(context, "routines", 7680 + widgetId))
        }
    }

    private class HeaderColors(val primary: Int, val secondary: Int, val accent: Int, val bg: Int)

    private fun startCountdown(views: RemoteViews, leftMs: Long, format: String) {
        views.setViewVisibility(R.id.chrono_routine_next, View.VISIBLE)
        views.setChronometerCountDown(R.id.chrono_routine_next, true)
        views.setChronometer(
            R.id.chrono_routine_next,
            SystemClock.elapsedRealtime() + leftMs.coerceAtLeast(0L),
            format,
            true
        )
    }

    /**
     * Jamaat / awal / late for the fard of the window now, then up to two of
     * its sunnah / witr parts, like the prayer widget. A marked fard shows
     * its choice; marked parts can't be tapped again (the undo bar takes
     * them back).
     */
    private fun renderPrayerButtons(
        context: Context,
        views: RemoteViews,
        widgetId: Int,
        prayer: PrayerWidgetSnapshot,
        active: PrayerWidgetPrayerSnapshot,
        strings: Context,
        colors: HeaderColors
    ) {
        val fard = active.parts.firstOrNull { it.isPrimary }
        val extras = active.parts.filter { !it.isPrimary }.take(2)
        if (fard == null && extras.isEmpty()) {
            views.setViewVisibility(R.id.routine_prayer_actions, View.GONE)
            return
        }
        views.setViewVisibility(R.id.routine_prayer_actions, View.VISIBLE)

        fun style(id: Int, selected: Boolean, enabled: Boolean) {
            // An opaque base, so a selected chip is full accent (the row
            // background is see-through and stayed pale). Before Android 12
            // there is no tint: the gold button drawable marks the choice.
            views.setInt(
                id,
                "setBackgroundResource",
                if (selected) R.drawable.widget_action_button_primary_light
                else WidgetThemeUtils.chipBackground(WidgetThemeUtils.isDarkColor(colors.bg))
            )
            val fill = when {
                !enabled -> WidgetThemeUtils.withAlpha(colors.secondary, 0x1A)
                selected -> colors.accent
                else -> WidgetThemeUtils.withAlpha(colors.accent, 0x26)
            }
            val text = when {
                !enabled -> WidgetThemeUtils.withAlpha(colors.secondary, 0x99)
                selected -> colors.bg
                else -> colors.primary
            }
            WidgetThemeUtils.applyViewBackgroundTint(views, id, fill)
            views.setTextColor(id, text)
        }

        val noOp = actionIntent(context, RoutineWidgetActionReceiver.OP_NOOP, "", 7660 + widgetId)
        val fardIds = intArrayOf(R.id.btn_routine_fard_j, R.id.btn_routine_fard_a, R.id.btn_routine_fard_l)
        // Which buttons (a woman has no Jamaat one): from the prayer snapshot.
        val fardTypes = prayer.fardButtons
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
                views.setViewVisibility(id, View.VISIBLE)
                views.setTextViewText(id, label)
                style(id, completed && i == selected, completed || fard.isActionEnabled)
                val click = if (!completed && fard.isActionEnabled) {
                    prayerIntent(context, widgetId, i, fard, type, "${active.prayerLabel} · $label", fard.dateIso ?: prayer.snapshotDateIso)
                } else {
                    noOp
                }
                views.setOnClickPendingIntent(id, click)
            }
        }

        val partIds = intArrayOf(R.id.btn_routine_part_1, R.id.btn_routine_part_2)
        for (i in partIds.indices) {
            val id = partIds[i]
            val part = extras.getOrNull(i)
            if (part == null) {
                views.setViewVisibility(id, View.GONE)
                continue
            }
            val completed = PrayerStatuses.isCompleted(part.status)
            // "সুন্নত ২" / "সুন্নত ৪" tell Dhuhr's two sunnahs apart; others
            // (witr, nafl) keep the prayer widget's short label.
            val label = if (part.type.startsWith("sunnah") && part.rakat != null) {
                "${strings.getString(R.string.routine_widget_sunnah)} ${WidgetThemeUtils.localizeDigits(part.rakat.toString(), localeOf(strings))}"
            } else {
                part.compactActionLabel.removeSuffix("✓").trim()
            }
            views.setViewVisibility(id, View.VISIBLE)
            views.setTextViewText(id, if (completed) "$label ✓" else label)
            style(id, completed, completed || part.isActionEnabled)
            val click = if (!completed && part.isActionEnabled) {
                prayerIntent(context, widgetId, 3 + i, part, part.type, "${active.prayerLabel} · $label", part.dateIso ?: prayer.snapshotDateIso)
            } else {
                noOp
            }
            views.setOnClickPendingIntent(id, click)
        }
    }

    private fun prayerIntent(
        context: Context,
        widgetId: Int,
        index: Int,
        part: PrayerWidgetPartSnapshot,
        partType: String,
        title: String,
        dateIso: String
    ): PendingIntent {
        val intent = Intent(context, RoutineWidgetActionReceiver::class.java).apply {
            action = RoutineWidgetActionReceiver.ACTION
            // Distinct data per button: PendingIntents differing only in
            // extras would otherwise be one and the same.
            data = Uri.parse("amaltracker-routine://prayer/$widgetId/$index")
            putExtra(RoutineWidgetActionReceiver.EXTRA_OP, RoutineWidgetActionReceiver.OP_PRAYER)
            putExtra(RoutineWidgetActionReceiver.EXTRA_ID, part.id)
            putExtra(RoutineWidgetActionReceiver.EXTRA_PRAYER_KEY, part.prayerKey)
            putExtra(RoutineWidgetActionReceiver.EXTRA_PART_TYPE, partType)
            putExtra(RoutineWidgetActionReceiver.EXTRA_DATE_ISO, dateIso)
            putExtra(RoutineWidgetActionReceiver.EXTRA_TITLE, title)
        }
        return PendingIntent.getBroadcast(context, 7900, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    /** Opens the app on [host] ("routines" / "prayer") straight from the widget. */
    private fun openIntent(context: Context, host: String, requestCode: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = "es.antonborri.home_widget.action.LAUNCH"
            data = Uri.parse("homeWidget://$host")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        return PendingIntent.getActivity(context, requestCode, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    private fun renderStale(context: Context, views: RemoteViews) {
        val locale = RoutineWidgetDataStore.lastLocaleCode(context)
        val strings = localizedContext(context, locale)
        views.setTextViewText(R.id.tv_routine_date, RoutineHijri.dateLine(context, LocalDate.now(), locale.ifEmpty { "bn" }))
        views.setTextViewText(R.id.tv_routine_now, strings.getString(R.string.routine_widget_title))
        views.setViewVisibility(R.id.chrono_routine_next, View.GONE)
        views.setViewVisibility(R.id.pb_routine_window, View.GONE)
        views.setViewVisibility(R.id.routine_prayer_actions, View.GONE)
        views.setViewVisibility(R.id.tv_routine_progress, View.GONE)
        views.setViewVisibility(R.id.list_routine_rows, View.GONE)
        views.setViewVisibility(R.id.routine_focus_row, View.GONE)
        views.setViewVisibility(R.id.routine_undo_bar, View.GONE)
        views.setViewVisibility(R.id.tv_routine_empty, View.VISIBLE)
        views.setTextViewText(R.id.tv_routine_empty, strings.getString(R.string.widget_open_app_to_update))
        views.setOnClickPendingIntent(R.id.tv_routine_empty, openIntent(context, "routines", 7650))
    }

    /** [context] with the app's language (from the last snapshot), so the
     * stale state does not follow the phone's language. */
    internal fun localizedContext(context: Context, localeCode: String): Context {
        if (localeCode.isEmpty()) return context
        val config = android.content.res.Configuration(context.resources.configuration)
        config.setLocale(java.util.Locale(localeCode))
        return context.createConfigurationContext(config)
    }

    /** Re-draws when the next prayer / time starts (moves the "now" line), a
     * prayer window starts or ends, the undo bar ends, or at midnight; every
     * 5 minutes inside a window so its bar moves. */
    fun scheduleNextRefresh(context: Context) {
        val manager = AppWidgetManagerIds.ids(context)
        if (manager.isEmpty()) return
        val now = System.currentTimeMillis()
        val dayStart = LocalDate.now().atStartOfDay(ZoneId.systemDefault()).toInstant().toEpochMilli()
        val candidates = mutableListOf(WidgetSnapshotDate.nextMidnightMillis(now))
        RoutineWidgetDataStore.readCurrentSnapshot(context)?.let { snapshot ->
            RoutineWidgetRows.nextStart(snapshot, nowMinute())?.let { candidates.add(dayStart + it * 60_000L + 1_000L) }
        }
        RoutineWidgetDataStore.pendingUndo(context, now)?.let {
            candidates.add(it.optLong("at") + RoutineWidgetDataStore.UNDO_WINDOW_MS + 300L)
        }
        PrayerWidgetDataStore.resolveSnapshot(context)?.let { prayer ->
            val active = RoutineWidgetRows.activePrayer(prayer.prayers, now)
            if (active != null) {
                candidates.add(active.endMillis + 1_000L)
                candidates.add(now + 5 * 60_000L)
            }
            RoutineWidgetRows.nextPrayer(prayer.prayers, now)?.let { candidates.add(it.startMillis + 1_000L) }
        }
        val at = candidates.filter { it > now }.minOrNull() ?: return
        setWidgetRefreshAlarm(context, at, actionIntent(context, RoutineWidgetActionReceiver.OP_REFRESH, "", REQUEST_REFRESH))
    }

    private fun actionIntent(
        context: Context,
        op: String,
        id: String,
        requestCode: Int,
        slot: String = "",
        rowDate: String = ""
    ): PendingIntent {
        val intent = Intent(context, RoutineWidgetActionReceiver::class.java).apply {
            action = RoutineWidgetActionReceiver.ACTION
            // Unique per op and code: PendingIntents that differ only in
            // extras are the same one, and FLAG_UPDATE_CURRENT would swap them.
            data = Uri.parse("amaltracker-routine://$op/$requestCode")
            putExtra(RoutineWidgetActionReceiver.EXTRA_OP, op)
            putExtra(RoutineWidgetActionReceiver.EXTRA_ID, id)
            putExtra(RoutineWidgetActionReceiver.EXTRA_SLOT, slot)
            putExtra(RoutineWidgetActionReceiver.EXTRA_DATE_ISO, rowDate)
        }
        return PendingIntent.getBroadcast(context, requestCode, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    private fun templateIntent(context: Context, widgetId: Int): PendingIntent {
        val intent = Intent(context, RoutineWidgetActionReceiver::class.java).apply {
            action = RoutineWidgetActionReceiver.ACTION
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0)
        return PendingIntent.getBroadcast(context, 7800 + widgetId, intent, flags)
    }
}

/** Ids of the placed routine widgets. */
object AppWidgetManagerIds {
    fun ids(context: Context): IntArray =
        android.appwidget.AppWidgetManager.getInstance(context)
            .getAppWidgetIds(ComponentName(context, RoutineWidgetProvider::class.java))
}
