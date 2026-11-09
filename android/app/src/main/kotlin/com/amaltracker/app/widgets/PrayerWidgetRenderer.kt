package com.amaltracker.app.widgets

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Color
import android.net.Uri
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import androidx.core.content.ContextCompat
import com.amaltracker.app.MainActivity
import com.amaltracker.app.R
import com.amaltracker.app.widgets.prayer.PrayerStatuses
import java.time.LocalDate

object PrayerWidgetRenderer {

    fun render(context: Context, widgetId: Int): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_current_prayer)
        // Today's snapshot from the app, or one the widget calculates itself
        // when the app has not been opened today.
        val snapshot = PrayerWidgetDataStore.resolveSnapshot(context)

        if (snapshot == null) {
            renderFallback(context, views, widgetId)
            return views
        }
        // Wide sizes get the full design (W2); narrow ones keep this layout.
        if (PrayerWidgetLargeRenderer.isLarge(context, widgetId)) {
            return PrayerWidgetLargeRenderer.render(context, widgetId, snapshot)
        }

        // Re-arm the refresh alarms on every render, so alarms the system
        // dropped or delayed (battery savers, app not opened for days) are
        // restored by the next redraw of any kind.
        PrayerWidgetRefreshScheduler.ensureScheduled(context, snapshot)

        // ----- THEME SYNC LOGIC -----
        val isDark = snapshot.isDark

        val rootBg = if (isDark) R.drawable.widget_prayer_background_dark else R.drawable.widget_prayer_background_light
        views.setInt(R.id.widget_root, "setBackgroundResource", rootBg)

        val parsedBg = WidgetThemeUtils.parseColor(snapshot.backgroundColor, Color.TRANSPARENT)
        WidgetThemeUtils.applyViewBackgroundTint(views, R.id.widget_root, parsedBg)

        views.setOnClickPendingIntent(R.id.widget_root, openAppPendingIntent(context, widgetId + 7600))

        val primaryTextColorVal = WidgetThemeUtils.parseColor(
            snapshot.primaryTextColor,
            ContextCompat.getColor(context, if (isDark) R.color.iam_widget_primary_text_dark else R.color.iam_widget_primary_text_light)
        )
        val secondaryTextColorVal = WidgetThemeUtils.parseColor(
            snapshot.secondaryTextColor,
            ContextCompat.getColor(context, if (isDark) R.color.iam_widget_secondary_text_dark else R.color.iam_widget_secondary_text_light)
        )
        val accentColorVal = WidgetThemeUtils.parseColor(
            snapshot.accentColor,
            ContextCompat.getColor(context, if (isDark) R.color.iam_widget_accent_dark else R.color.iam_widget_accent_light)
        )
        val secondarySurfaceColorVal = WidgetThemeUtils.parseColor(
            snapshot.secondarySurfaceColor,
            ContextCompat.getColor(context, if (isDark) R.color.iam_widget_secondary_button_bg_dark else R.color.iam_widget_secondary_button_bg_light)
        )
        val inverseTextColorVal = WidgetThemeUtils.parseColor(
            snapshot.inverseTextColor,
            ContextCompat.getColor(context, if (isDark) R.color.iam_widget_button_text_dark else R.color.iam_widget_button_text_light)
        )
        val disabledColorVal = WidgetThemeUtils.parseColor(
            snapshot.disabledColor,
            ContextCompat.getColor(context, if (isDark) R.color.iam_widget_border_dark else R.color.iam_widget_border_light)
        )
        val progressTrackColorVal = WidgetThemeUtils.parseColor(snapshot.progressTrackColor, Color.TRANSPARENT)
        val dangerColorVal = WidgetThemeUtils.parseColor(snapshot.dangerColor, Color.RED)
        val borderColorVal = WidgetThemeUtils.parseColor(snapshot.borderColor, Color.TRANSPARENT)

        views.setTextColor(R.id.tv_current_prayer, primaryTextColorVal)
        views.setTextColor(R.id.tv_time_range, secondaryTextColorVal)
        views.setTextColor(R.id.ch_time_remaining, secondaryTextColorVal)

        // Theme new label texts
        views.setTextColor(R.id.tv_fard_label, primaryTextColorVal)
        views.setTextColor(R.id.tv_extra_label, primaryTextColorVal)
        views.setTextColor(R.id.tv_missed_label, primaryTextColorVal)
        views.setTextColor(R.id.tv_missed_label_fallback, primaryTextColorVal)
        views.setTextColor(R.id.tv_missed_prayers, secondaryTextColorVal)

        // Labels in the app's language (the layout's are English defaults).
        views.setTextViewText(R.id.tv_fard_label, snapshot.rowFardLabel)
        views.setTextViewText(R.id.tv_extra_label, snapshot.rowExtraLabel)
        views.setTextViewText(R.id.tv_missed_label, snapshot.rowMissedLabel)
        views.setTextViewText(R.id.tv_missed_label_fallback, snapshot.rowMissedLabel)
        views.setTextViewText(R.id.btn_fard_j, snapshot.fardJamaahShort)
        views.setTextViewText(R.id.btn_fard_a, snapshot.fardAwalShort)
        views.setTextViewText(R.id.btn_fard_l, snapshot.fardLateShort)

        // ----------------------------

        val isSnapshotFromToday = snapshot.snapshotDateIso == LocalDate.now().toString()
        val activePrayer = if (isSnapshotFromToday) activePrayerFromSnapshot(snapshot) else null

        if (activePrayer != null) {
            // ----- ACTIVE PRAYER LAYOUT -----
            views.setViewVisibility(R.id.active_controls_container, View.VISIBLE)
            views.setViewVisibility(R.id.fallback_container, View.GONE)
            views.setViewVisibility(R.id.pb_prayer_progress, View.VISIBLE)

            // Dynamic progress bar calculation
            val nowMs = System.currentTimeMillis()
            val totalMs = activePrayer.endMillis - activePrayer.startMillis
            val elapsedMs = nowMs - activePrayer.startMillis
            val progress = if (totalMs > 0) {
                (elapsedMs.toDouble() / totalMs.toDouble() * 100).toInt().coerceIn(0, 100)
            } else {
                0
            }
            views.setProgressBar(R.id.pb_prayer_progress, 100, progress, false)
            WidgetThemeUtils.applyProgressTint(views, R.id.pb_prayer_progress, accentColorVal, progressTrackColorVal)

            // Remaining time as a live countdown: the launcher ticks it, so
            // it stays correct between refreshes even while the app is closed.
            val remainingMs = (activePrayer.endMillis - nowMs).coerceAtLeast(0L)
            val remainingPrefix = snapshot.timeRemainingPrefix.ifBlank { "Remaining" }
            views.setTextViewText(R.id.tv_current_prayer, activePrayer.prayerLabel)
            showCountdown(views, "$remainingPrefix: %s", remainingMs)

            if (activePrayer.prayerKey.startsWith("forbidden", ignoreCase = true)) {
                views.setTextColor(R.id.tv_current_prayer, dangerColorVal)
            } else {
                views.setTextColor(R.id.tv_current_prayer, primaryTextColorVal)
            }

            // Fard Row rendering
            renderFardButtons(context, views, widgetId, activePrayer, snapshot, isDark)

            // Extra Row rendering
            renderSecondaryParts(context, views, widgetId, activePrayer.parts, true, snapshot, isDark)

            // Missed prayers rendering
            views.setTextViewText(R.id.tv_missed_prayers, missedPrayersText(snapshot).ifBlank { "None" })
        } else {
            // ----- FALLBACK / NON-ACTIVE LAYOUT -----
            views.setViewVisibility(R.id.active_controls_container, View.GONE)
            views.setViewVisibility(R.id.fallback_container, View.VISIBLE)
            views.setViewVisibility(R.id.pb_prayer_progress, View.GONE)

            val displayLabel = if (isSnapshotFromToday) {
                "${snapshot.nextPrayerCompactPrefix} ${nextPrayerLabel(snapshot)}"
            } else {
                snapshot.openPrayerCompactLabel.ifBlank { "Open Prayer" }
            }
            views.setTextViewText(R.id.tv_current_prayer, displayLabel)
            hideCountdown(views)
            views.setTextViewText(R.id.tv_time_range, nextPrayerTimeText(snapshot))

            // Fallback Missed row & action button
            views.setTextViewText(R.id.tv_missed_prayers_fallback, missedPrayersText(snapshot).ifBlank { "None" })

            val primaryBtnBg = if (isDark) R.drawable.widget_action_button_primary_dark else R.drawable.widget_action_button_primary_light
            views.setInt(R.id.btn_fallback_action, "setBackgroundResource", primaryBtnBg)
            WidgetThemeUtils.applyViewBackgroundTint(views, R.id.btn_fallback_action, accentColorVal)
            views.setTextColor(R.id.btn_fallback_action, inverseTextColorVal)
            views.setTextViewText(R.id.btn_fallback_action, snapshot.openAppLabel.ifBlank { "Open App" })
            views.setOnClickPendingIntent(R.id.btn_fallback_action, openAppPendingIntent(context, widgetId + 7500))
        }

        return views
    }

    private fun renderFardButtons(
        context: Context,
        views: RemoteViews,
        widgetId: Int,
        activePrayer: PrayerWidgetPrayerSnapshot,
        snapshot: PrayerWidgetSnapshot,
        isDark: Boolean
    ) {
        val fardPart = activePrayer.parts.firstOrNull { it.isPrimary }

        if (fardPart == null) {
            views.setViewVisibility(R.id.row_fard, View.GONE)
            return
        }
        views.setViewVisibility(R.id.row_fard, View.VISIBLE)

        val status = fardPart.status // e.g. "jamaah", "awal", "late", "prayed", "not_marked"
        val isCompleted = isCompletedStatus(status)

        val accentColorVal = WidgetThemeUtils.parseColor(snapshot.accentColor, Color.YELLOW)
        val inverseTextColorVal = WidgetThemeUtils.parseColor(snapshot.inverseTextColor, Color.BLACK)
        val secondarySurfaceColorVal = WidgetThemeUtils.parseColor(snapshot.secondarySurfaceColor, Color.LTGRAY)
        val primaryTextColorVal = WidgetThemeUtils.parseColor(snapshot.primaryTextColor, Color.WHITE)
        val disabledColorVal = WidgetThemeUtils.parseColor(snapshot.disabledColor, Color.GRAY)

        fun styleButton(btnId: Int, isSelected: Boolean, isEnabled: Boolean) {
            val fallbackBg = if (isSelected) {
                if (isDark) R.drawable.widget_action_button_primary_dark else R.drawable.widget_action_button_primary_light
            } else {
                if (isDark) R.drawable.widget_action_button_secondary_dark else R.drawable.widget_action_button_secondary_light
            }
            views.setInt(btnId, "setBackgroundResource", fallbackBg)

            val bgTint = if (!isEnabled) {
                disabledColorVal
            } else if (isSelected) {
                accentColorVal
            } else {
                secondarySurfaceColorVal
            }

            val textCol = if (!isEnabled) {
                disabledColorVal
            } else if (isSelected) {
                inverseTextColorVal
            } else {
                primaryTextColorVal
            }

            WidgetThemeUtils.applyViewBackgroundTint(views, btnId, bgTint)
            views.setTextColor(btnId, textCol)
        }

        if (isCompleted) {
            val selectedType = when (status) {
                "jamaah" -> "J"
                "late" -> "L"
                else -> "A" // "awal" or fallback "prayed"
            }

            styleButton(R.id.btn_fard_j, selectedType == "J", true)
            styleButton(R.id.btn_fard_a, selectedType == "A", true)
            styleButton(R.id.btn_fard_l, selectedType == "L", true)

            // Disable clicks
            val noOp = noOpPendingIntent(context, widgetId + 7100)
            views.setOnClickPendingIntent(R.id.btn_fard_j, noOp)
            views.setOnClickPendingIntent(R.id.btn_fard_a, noOp)
            views.setOnClickPendingIntent(R.id.btn_fard_l, noOp)
        } else {
            // Not completed, all are clickable
            val isEnabled = fardPart.isActionEnabled
            styleButton(R.id.btn_fard_j, false, isEnabled)
            styleButton(R.id.btn_fard_a, false, isEnabled)
            styleButton(R.id.btn_fard_l, false, isEnabled)

            if (isEnabled) {
                val dateIso = fardPart.dateIso ?: snapshot.snapshotDateIso
                views.setOnClickPendingIntent(R.id.btn_fard_j, markFardPendingIntent(context, widgetId, fardPart.prayerKey, fardPart.id, "fard_jamaah", dateIso))
                views.setOnClickPendingIntent(R.id.btn_fard_a, markFardPendingIntent(context, widgetId, fardPart.prayerKey, fardPart.id, "fard_awal", dateIso))
                views.setOnClickPendingIntent(R.id.btn_fard_l, markFardPendingIntent(context, widgetId, fardPart.prayerKey, fardPart.id, "fard_late", dateIso))
            } else {
                val noOp = noOpPendingIntent(context, widgetId + 7101)
                views.setOnClickPendingIntent(R.id.btn_fard_j, noOp)
                views.setOnClickPendingIntent(R.id.btn_fard_a, noOp)
                views.setOnClickPendingIntent(R.id.btn_fard_l, noOp)
            }
        }
    }

    private fun renderFallback(context: Context, views: RemoteViews, widgetId: Int) {
        val isSystemDark = (context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
        views.setTextViewText(
            R.id.tv_current_prayer,
            context.getString(R.string.widget_prayer_title).uppercase()
        )
        hideCountdown(views)
        views.setTextViewText(R.id.tv_time_range, "--")
        views.setViewVisibility(R.id.pb_prayer_progress, View.GONE)
        views.setViewVisibility(R.id.active_controls_container, View.GONE)
        views.setViewVisibility(R.id.fallback_container, View.VISIBLE)

        val primaryBtnBg = if (isSystemDark) R.drawable.widget_action_button_primary_dark else R.drawable.widget_action_button_primary_light
        val primaryBtnText = ContextCompat.getColor(context, if (isSystemDark) R.color.iam_widget_button_text_dark else R.color.iam_widget_button_text_light)
        views.setInt(R.id.btn_fallback_action, "setBackgroundResource", primaryBtnBg)
        views.setTextColor(R.id.btn_fallback_action, primaryBtnText)

        views.setTextViewText(R.id.btn_fallback_action, context.getString(R.string.widget_open_iam))
        views.setOnClickPendingIntent(
            R.id.btn_fallback_action,
            openAppPendingIntent(context, widgetId + 7502)
        )
    }

    private fun activePrayerFromSnapshot(
        snapshot: PrayerWidgetSnapshot
    ): PrayerWidgetPrayerSnapshot? {
        val now = System.currentTimeMillis()
        return snapshot.prayers.firstOrNull { prayer ->
            prayer.startMillis > 0 &&
                prayer.endMillis > prayer.startMillis &&
                now >= prayer.startMillis &&
                now < prayer.endMillis
        }
    }

    private fun nextPrayerLabel(snapshot: PrayerWidgetSnapshot): String {
        val now = System.currentTimeMillis()
        val next = snapshot.prayers.firstOrNull { prayer -> prayer.startMillis > now }
        return next?.prayerLabel ?: snapshot.nextPrayerLabel.ifBlank { "Prayer" }
    }

    private fun nextPrayerTimeText(snapshot: PrayerWidgetSnapshot): String {
        val now = System.currentTimeMillis()
        val next = snapshot.prayers.firstOrNull { prayer -> prayer.startMillis > now }
        return next?.startText ?: snapshot.nextPrayerTimeText.ifBlank { "--" }
    }

    private fun renderSecondaryParts(
        context: Context,
        views: RemoteViews,
        widgetId: Int,
        parts: List<PrayerWidgetPartSnapshot>,
        isCurrentFardActive: Boolean,
        snapshot: PrayerWidgetSnapshot,
        isDark: Boolean
    ) {
        val secondaryButtonIds = intArrayOf(R.id.btn_part_1, R.id.btn_part_2)

        if (!isCurrentFardActive) {
            views.setViewVisibility(R.id.row_extra, View.GONE)
            return
        }

        val secondaryParts = parts.filter { !it.isPrimary }.take(2)
        if (secondaryParts.isEmpty()) {
            views.setViewVisibility(R.id.row_extra, View.GONE)
            return
        }

        views.setViewVisibility(R.id.row_extra, View.VISIBLE)

        val accentColorVal = WidgetThemeUtils.parseColor(snapshot.accentColor, Color.YELLOW)
        val inverseTextColorVal = WidgetThemeUtils.parseColor(snapshot.inverseTextColor, Color.BLACK)
        val secondarySurfaceColorVal = WidgetThemeUtils.parseColor(snapshot.secondarySurfaceColor, Color.LTGRAY)
        val primaryTextColorVal = WidgetThemeUtils.parseColor(snapshot.primaryTextColor, Color.WHITE)
        val disabledColorVal = WidgetThemeUtils.parseColor(snapshot.disabledColor, Color.GRAY)

        for (index in secondaryButtonIds.indices) {
            val buttonId = secondaryButtonIds[index]
            val part = secondaryParts.getOrNull(index)

            if (part == null) {
                views.setViewVisibility(buttonId, View.GONE)
                continue
            }

            views.setViewVisibility(buttonId, View.VISIBLE)

            val isCompleted = isCompletedStatus(part.status)
            views.setTextViewText(buttonId, if (isCompleted) part.compactCompletedLabel else part.compactActionLabel)

            val fallbackBg = if (isCompleted) {
                if (isDark) R.drawable.widget_action_button_primary_dark else R.drawable.widget_action_button_primary_light
            } else {
                if (isDark) R.drawable.widget_action_button_secondary_dark else R.drawable.widget_action_button_secondary_light
            }
            views.setInt(buttonId, "setBackgroundResource", fallbackBg)

            val isEnabled = part.isActionEnabled || isCompleted
            val bgTint = if (!isEnabled) {
                disabledColorVal
            } else if (isCompleted) {
                accentColorVal
            } else {
                secondarySurfaceColorVal
            }

            val textCol = if (!isEnabled) {
                disabledColorVal
            } else if (isCompleted) {
                inverseTextColorVal
            } else {
                primaryTextColorVal
            }

            WidgetThemeUtils.applyViewBackgroundTint(views, buttonId, bgTint)
            views.setTextColor(buttonId, textCol)

            if (isCompleted) {
                views.setOnClickPendingIntent(buttonId, noOpPendingIntent(context, widgetId + 8000 + index))
            } else if (part.isActionEnabled) {
                views.setOnClickPendingIntent(
                    buttonId,
                    markPartPendingIntent(context, widgetId + index + 1, part, part.dateIso ?: snapshot.snapshotDateIso)
                )
            } else {
                views.setOnClickPendingIntent(buttonId, noOpPendingIntent(context, widgetId + 8100 + index))
            }
        }
    }

    private fun markPartPendingIntent(
        context: Context,
        widgetId: Int,
        part: PrayerWidgetPartSnapshot,
        dateIso: String
    ): PendingIntent {
        val intent = Intent(context, PrayerWidgetActionReceiver::class.java).apply {
            action = PrayerWidgetActionReceiver.ACTION_MARK_PRAYER_PART
            putExtra(PrayerWidgetActionReceiver.EXTRA_PRAYER_KEY, part.prayerKey)
            putExtra(PrayerWidgetActionReceiver.EXTRA_PART_ID, part.id)
            putExtra(PrayerWidgetActionReceiver.EXTRA_PART_TYPE, part.type)
            putExtra(PrayerWidgetActionReceiver.EXTRA_DATE_ISO, dateIso)
        }

        return PendingIntent.getBroadcast(
            context,
            31 * widgetId + part.id.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun markFardPendingIntent(
        context: Context,
        widgetId: Int,
        prayerKey: String,
        fardPartId: String,
        fardPartType: String, // e.g. "fard_jamaah", "fard_awal", "fard_late"
        dateIso: String
    ): PendingIntent {
        val intent = Intent(context, PrayerWidgetActionReceiver::class.java).apply {
            action = PrayerWidgetActionReceiver.ACTION_MARK_PRAYER_PART
            putExtra(PrayerWidgetActionReceiver.EXTRA_PRAYER_KEY, prayerKey)
            putExtra(PrayerWidgetActionReceiver.EXTRA_PART_ID, fardPartId)
            putExtra(PrayerWidgetActionReceiver.EXTRA_PART_TYPE, fardPartType)
            putExtra(PrayerWidgetActionReceiver.EXTRA_DATE_ISO, dateIso)
        }

        return PendingIntent.getBroadcast(
            context,
            31 * widgetId + fardPartType.hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun noOpPendingIntent(context: Context, requestCode: Int): PendingIntent {
        val intent = Intent(context, PrayerWidgetActionReceiver::class.java).apply {
            action = PrayerWidgetActionReceiver.ACTION_NO_OP
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun openAppPendingIntent(context: Context, requestCode: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = Intent.ACTION_VIEW
            data = Uri.parse("homeWidget://prayer")
            putExtra("initial_route", "/prayer")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun isCompletedStatus(status: String): Boolean = PrayerStatuses.isCompleted(status)

    /**
     * Missed fard prayers to show. Widget-calculated days work it out live
     * from each prayer's deadline and the widget's own marks; the app's
     * snapshots carry the list from the database.
     */
    internal fun missedPrayersText(
        snapshot: PrayerWidgetSnapshot,
        nowMillis: Long = System.currentTimeMillis()
    ): String {
        val tracking = snapshot.missedTracking ?: return snapshot.missedPrayersText
        val fardStatus = HashMap<String, String>()
        for (prayer in snapshot.prayers) {
            for (part in prayer.parts) {
                if (part.isPrimary && part.dateIso == null) fardStatus[part.prayerKey] = part.status
            }
        }
        val missed = tracking.deadlinesMillis.entries
            .filter { (key, deadline) ->
                nowMillis >= deadline && !isCompletedStatus(fardStatus[key] ?: "not_marked")
            }
            .sortedBy { it.value }
            .map { (key, _) -> tracking.labels[key] ?: key }
        return if (missed.isEmpty()) tracking.noneLabel else missed.joinToString(", ")
    }

    private fun showCountdown(views: RemoteViews, format: String, remainingMs: Long) {
        views.setViewVisibility(R.id.tv_time_range, View.GONE)
        views.setViewVisibility(R.id.ch_time_remaining, View.VISIBLE)
        views.setChronometerCountDown(R.id.ch_time_remaining, true)
        views.setChronometer(
            R.id.ch_time_remaining,
            SystemClock.elapsedRealtime() + remainingMs,
            format,
            true
        )
    }

    private fun hideCountdown(views: RemoteViews) {
        views.setChronometer(R.id.ch_time_remaining, SystemClock.elapsedRealtime(), null, false)
        views.setViewVisibility(R.id.ch_time_remaining, View.GONE)
        views.setViewVisibility(R.id.tv_time_range, View.VISIBLE)
    }
}
