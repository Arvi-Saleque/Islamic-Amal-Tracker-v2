package com.amaltracker.app.widgets

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews
import com.amaltracker.app.MainActivity
import com.amaltracker.app.R
import java.time.LocalDate

object PrayerWidgetRenderer {

    fun render(context: Context, widgetId: Int): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_current_prayer)
        val snapshot = PrayerWidgetDataStore.readSnapshot(context)

        if (snapshot == null) {
            renderFallback(context, views, widgetId)
            return views
        }

        val theme = WidgetTheme.fromPrayerSnapshot(context, snapshot)
        applyChrome(views, theme)

        val isSnapshotFromToday = snapshot.snapshotDateIso == LocalDate.now().toString()
        val activePrayer = if (isSnapshotFromToday) activePrayerFromSnapshot(snapshot) else null

        if (activePrayer != null) {
            views.setViewVisibility(R.id.active_controls_container, View.VISIBLE)
            views.setViewVisibility(R.id.fallback_container, View.GONE)
            views.setViewVisibility(R.id.pb_prayer_progress, View.VISIBLE)

            val nowMs = System.currentTimeMillis()
            val totalMs = activePrayer.endMillis - activePrayer.startMillis
            val elapsedMs = nowMs - activePrayer.startMillis
            val progress = if (totalMs > 0) {
                (elapsedMs.toDouble() / totalMs.toDouble() * 100).toInt().coerceIn(0, 100)
            } else {
                0
            }
            views.setProgressBar(R.id.pb_prayer_progress, 100, progress, false)

            val diffMs = activePrayer.endMillis - nowMs
            val timeStr = if (diffMs > 0) {
                val hours = diffMs / (1000 * 60 * 60)
                val minutes = (diffMs / (1000 * 60)) % 60
                if (hours > 0) "${hours}h ${minutes}m" else "${minutes}m"
            } else {
                "0m"
            }
            val remainingPrefix = snapshot.timeRemainingPrefix.ifBlank { "Remaining" }
            views.setTextViewText(R.id.tv_current_prayer, activePrayer.prayerLabel)
            views.setTextViewText(R.id.tv_time_range, "$remainingPrefix: $timeStr")

            if (activePrayer.prayerKey.startsWith("forbidden", ignoreCase = true)) {
                views.setTextColor(
                    R.id.tv_current_prayer,
                    Color.parseColor(if (theme.isDark) "#EF5350" else "#D32F2F")
                )
            } else {
                views.setTextColor(R.id.tv_current_prayer, theme.primaryTextColor)
            }

            views.setTextViewText(R.id.tv_fard_label, snapshot.fardLabel)
            views.setTextViewText(R.id.tv_extra_label, snapshot.extraLabel)
            views.setTextViewText(R.id.tv_missed_label, snapshot.missedLabel)
            
            renderFardButtons(context, views, widgetId, activePrayer, theme, snapshot)
            renderSecondaryParts(context, views, widgetId, activePrayer.parts, true, theme)
            views.setTextViewText(R.id.tv_missed_prayers, snapshot.missedPrayersText.ifBlank { snapshot.noneLabel })
        } else {
            views.setViewVisibility(R.id.active_controls_container, View.GONE)
            views.setViewVisibility(R.id.fallback_container, View.VISIBLE)
            views.setViewVisibility(R.id.pb_prayer_progress, View.GONE)

            val displayLabel = if (isSnapshotFromToday) {
                "${snapshot.nextPrayerCompactPrefix} ${nextPrayerLabel(snapshot)}"
            } else {
                snapshot.openPrayerCompactLabel.ifBlank { "Open Prayer" }
            }
            views.setTextViewText(R.id.tv_current_prayer, displayLabel)
            views.setTextViewText(R.id.tv_time_range, nextPrayerTimeText(snapshot))
            views.setTextViewText(R.id.tv_missed_label, snapshot.missedLabel)
            views.setTextViewText(R.id.tv_missed_prayers_fallback, snapshot.missedPrayersText.ifBlank { snapshot.noneLabel })
            views.setTextViewText(R.id.btn_fallback_action, snapshot.openAppLabel.ifBlank { "Open App" })
            views.setOnClickPendingIntent(
                R.id.btn_fallback_action,
                openAppPendingIntent(context, widgetId + 7500)
            )
        }

        return views
    }

    private fun applyChrome(views: RemoteViews, theme: WidgetThemeColors) {
        views.setInt(R.id.widget_root, "setBackgroundResource", theme.cardBackgroundRes)

        views.setInt(R.id.badge_prayer_header, "setBackgroundResource", theme.badgeBackgroundRes)
        views.setInt(R.id.badge_fard, "setBackgroundResource", theme.badgeCircleBackgroundRes)
        views.setInt(R.id.badge_extra, "setBackgroundResource", theme.badgeCircleBackgroundRes)
        views.setInt(R.id.badge_missed, "setBackgroundResource", theme.badgeCircleBackgroundRes)
        views.setInt(R.id.badge_missed_fallback, "setBackgroundResource", theme.badgeCircleBackgroundRes)
        views.setInt(R.id.tv_missed_prayers, "setBackgroundResource", theme.valuePillBackgroundRes)
        views.setInt(R.id.tv_missed_prayers_fallback, "setBackgroundResource", theme.valuePillBackgroundRes)
        views.setInt(R.id.btn_fallback_action, "setBackgroundResource", theme.selectedButtonBackgroundRes)

        views.setTextColor(R.id.tv_current_prayer, theme.primaryTextColor)
        views.setTextColor(R.id.tv_time_range, theme.secondaryTextColor)
        views.setTextColor(R.id.tv_fard_label, theme.primaryTextColor)
        views.setTextColor(R.id.tv_extra_label, theme.primaryTextColor)
        views.setTextColor(R.id.tv_missed_label, theme.primaryTextColor)
        views.setTextColor(R.id.tv_missed_prayers, theme.secondaryTextColor)
        views.setTextColor(R.id.tv_missed_prayers_fallback, theme.secondaryTextColor)
        views.setTextColor(R.id.btn_fallback_action, theme.buttonTextColor)

        views.setInt(R.id.separator_fard_extra, "setBackgroundColor", theme.borderColor)
        views.setInt(R.id.separator_extra_missed, "setBackgroundColor", theme.borderColor)
        views.setInt(R.id.iv_prayer_corner_ornament, "setColorFilter", theme.borderColor)
        views.setInt(R.id.iv_prayer_header_icon, "setColorFilter", theme.accentColor)
        views.setInt(R.id.iv_fard_icon, "setColorFilter", theme.accentColor)
        views.setInt(R.id.iv_extra_icon, "setColorFilter", theme.accentColor)
        views.setInt(R.id.iv_missed_icon, "setColorFilter", theme.accentColor)
        views.setInt(R.id.iv_missed_fallback_icon, "setColorFilter", theme.accentColor)
    }

    private fun renderFardButtons(
        context: Context,
        views: RemoteViews,
        widgetId: Int,
        activePrayer: PrayerWidgetPrayerSnapshot,
        theme: WidgetThemeColors,
        snapshot: PrayerWidgetSnapshot
    ) {
        val fardPart = activePrayer.parts.firstOrNull { it.isPrimary }

        if (fardPart == null) {
            views.setViewVisibility(R.id.row_fard, View.GONE)
            views.setViewVisibility(R.id.separator_fard_extra, View.GONE)
            return
        }
        views.setViewVisibility(R.id.row_fard, View.VISIBLE)
        views.setViewVisibility(R.id.separator_fard_extra, View.VISIBLE)

        val status = fardPart.status
        val isCompleted = isCompletedStatus(status)

        fun styleButton(btnId: Int, isSelected: Boolean) {
            views.setInt(
                btnId,
                "setBackgroundResource",
                if (isSelected) theme.selectedButtonBackgroundRes else theme.unselectedButtonBackgroundRes
            )
            views.setTextColor(btnId, if (isSelected) theme.buttonTextColor else theme.primaryTextColor)
        }

        if (isCompleted) {
            val selectedType = when (status) {
                "jamaah" -> "J"
                "late" -> "L"
                else -> "A"
            }

            views.setTextViewText(R.id.btn_fard_j, snapshot.jamaahShortLabel)
            views.setTextViewText(R.id.btn_fard_a, snapshot.awalShortLabel)
            views.setTextViewText(R.id.btn_fard_l, snapshot.lateShortLabel)

            styleButton(R.id.btn_fard_j, selectedType == "J")
            styleButton(R.id.btn_fard_a, selectedType == "A")
            styleButton(R.id.btn_fard_l, selectedType == "L")

            val noOp = noOpPendingIntent(context, widgetId + 7100)
            views.setOnClickPendingIntent(R.id.btn_fard_j, noOp)
            views.setOnClickPendingIntent(R.id.btn_fard_a, noOp)
            views.setOnClickPendingIntent(R.id.btn_fard_l, noOp)
        } else {
            views.setTextViewText(R.id.btn_fard_j, snapshot.jamaahShortLabel)
            views.setTextViewText(R.id.btn_fard_a, snapshot.awalShortLabel)
            views.setTextViewText(R.id.btn_fard_l, snapshot.lateShortLabel)

            styleButton(R.id.btn_fard_j, false)
            styleButton(R.id.btn_fard_a, false)
            styleButton(R.id.btn_fard_l, false)

            if (fardPart.isActionEnabled) {
                views.setOnClickPendingIntent(
                    R.id.btn_fard_j,
                    markFardPendingIntent(context, widgetId, fardPart.prayerKey, fardPart.id, "fard_jamaah")
                )
                views.setOnClickPendingIntent(
                    R.id.btn_fard_a,
                    markFardPendingIntent(context, widgetId, fardPart.prayerKey, fardPart.id, "fard_awal")
                )
                views.setOnClickPendingIntent(
                    R.id.btn_fard_l,
                    markFardPendingIntent(context, widgetId, fardPart.prayerKey, fardPart.id, "fard_late")
                )
            } else {
                val noOp = noOpPendingIntent(context, widgetId + 7101)
                views.setOnClickPendingIntent(R.id.btn_fard_j, noOp)
                views.setOnClickPendingIntent(R.id.btn_fard_a, noOp)
                views.setOnClickPendingIntent(R.id.btn_fard_l, noOp)
            }
        }
    }

    private fun renderFallback(context: Context, views: RemoteViews, widgetId: Int) {
        val theme = WidgetTheme.fallback(
            context,
            WidgetTheme.isDarkThemeMode(context, "system")
        )
        applyChrome(views, theme)

        views.setTextViewText(R.id.tv_current_prayer, context.getString(R.string.widget_prayer_title))
        views.setTextViewText(R.id.tv_time_range, "--")
        views.setViewVisibility(R.id.pb_prayer_progress, View.GONE)
        views.setViewVisibility(R.id.active_controls_container, View.GONE)
        views.setViewVisibility(R.id.fallback_container, View.VISIBLE)
        views.setTextViewText(R.id.tv_missed_label, context.getString(R.string.widget_missed))
        views.setTextViewText(R.id.tv_missed_label_fallback, context.getString(R.string.widget_missed))
        views.setTextViewText(R.id.tv_missed_prayers_fallback, context.getString(R.string.widget_none))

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
        theme: WidgetThemeColors
    ) {
        val secondaryButtonIds = intArrayOf(R.id.btn_part_1, R.id.btn_part_2)

        if (!isCurrentFardActive) {
            views.setViewVisibility(R.id.row_extra, View.GONE)
            views.setViewVisibility(R.id.separator_extra_missed, View.GONE)
            return
        }

        val secondaryParts = parts.filter { !it.isPrimary }.take(2)
        if (secondaryParts.isEmpty()) {
            views.setViewVisibility(R.id.row_extra, View.GONE)
            views.setViewVisibility(R.id.separator_extra_missed, View.GONE)
            return
        }

        views.setViewVisibility(R.id.row_extra, View.VISIBLE)
        views.setViewVisibility(R.id.separator_extra_missed, View.VISIBLE)

        for (index in secondaryButtonIds.indices) {
            val buttonId = secondaryButtonIds[index]
            val part = secondaryParts.getOrNull(index)

            if (part == null) {
                views.setViewVisibility(buttonId, View.GONE)
                continue
            }

            views.setViewVisibility(buttonId, View.VISIBLE)

            val isCompleted = isCompletedStatus(part.status)
            views.setTextViewText(
                buttonId,
                if (isCompleted) part.compactCompletedLabel else part.compactActionLabel
            )
            views.setInt(
                buttonId,
                "setBackgroundResource",
                if (isCompleted) theme.selectedButtonBackgroundRes else theme.unselectedButtonBackgroundRes
            )
            views.setTextColor(buttonId, if (isCompleted) theme.buttonTextColor else theme.primaryTextColor)

            if (isCompleted) {
                views.setOnClickPendingIntent(buttonId, noOpPendingIntent(context, widgetId + 8000 + index))
            } else if (part.isActionEnabled) {
                views.setOnClickPendingIntent(buttonId, markPartPendingIntent(context, widgetId + index + 1, part))
            } else {
                views.setOnClickPendingIntent(buttonId, noOpPendingIntent(context, widgetId + 8100 + index))
            }
        }
    }

    private fun markPartPendingIntent(
        context: Context,
        widgetId: Int,
        part: PrayerWidgetPartSnapshot
    ): PendingIntent {
        val intent = Intent(context, PrayerWidgetActionReceiver::class.java).apply {
            action = PrayerWidgetActionReceiver.ACTION_MARK_PRAYER_PART
            putExtra(PrayerWidgetActionReceiver.EXTRA_PRAYER_KEY, part.prayerKey)
            putExtra(PrayerWidgetActionReceiver.EXTRA_PART_ID, part.id)
            putExtra(PrayerWidgetActionReceiver.EXTRA_PART_TYPE, part.type)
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
        fardPartType: String
    ): PendingIntent {
        val intent = Intent(context, PrayerWidgetActionReceiver::class.java).apply {
            action = PrayerWidgetActionReceiver.ACTION_MARK_PRAYER_PART
            putExtra(PrayerWidgetActionReceiver.EXTRA_PRAYER_KEY, prayerKey)
            putExtra(PrayerWidgetActionReceiver.EXTRA_PART_ID, fardPartId)
            putExtra(PrayerWidgetActionReceiver.EXTRA_PART_TYPE, fardPartType)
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

    private fun isCompletedStatus(status: String): Boolean {
        return status == "prayed" ||
            status == "on_time" ||
            status == "completed_on_time" ||
            status == "late_within_time" ||
            status == "kaza" ||
            status == "kaza_completed" ||
            status == "excused" ||
            status == "jamaah" ||
            status == "awal" ||
            status == "late"
    }
}
