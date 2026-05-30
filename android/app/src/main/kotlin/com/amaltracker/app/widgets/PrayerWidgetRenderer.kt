package com.amaltracker.app.widgets

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.view.View
import android.widget.RemoteViews
import androidx.core.content.ContextCompat
import com.amaltracker.app.MainActivity
import com.amaltracker.app.R
import java.time.LocalDate

object PrayerWidgetRenderer {
    private val secondaryButtonIds = intArrayOf(
        R.id.btn_part_1,
        R.id.btn_part_2
    )

    fun render(context: Context, widgetId: Int): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_current_prayer)
        val snapshot = PrayerWidgetDataStore.readSnapshot(context)

        if (snapshot == null) {
            renderFallback(context, views, widgetId)
            return views
        }

        // ----- THEME SYNC LOGIC -----
        val themeMode = snapshot.themeMode
        val isSystemDark = (context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
        val isDark = if (themeMode == "system") isSystemDark else themeMode == "dark"

        val rootBg = if (isDark) R.drawable.widget_prayer_background_dark else R.drawable.widget_prayer_background_light
        views.setInt(R.id.widget_root, "setBackgroundResource", rootBg)

        val primaryTextColor = ContextCompat.getColor(context, if (isDark) R.color.iam_widget_primary_text_dark else R.color.iam_widget_primary_text_light)
        val secondaryTextColor = ContextCompat.getColor(context, if (isDark) R.color.iam_widget_secondary_text_dark else R.color.iam_widget_secondary_text_light)

        views.setTextColor(R.id.tv_current_prayer, primaryTextColor)
        views.setTextColor(R.id.tv_time_range, secondaryTextColor)
        views.setTextColor(R.id.tv_fard_status_row, secondaryTextColor)

        val primaryBtnBg = if (isDark) R.drawable.widget_action_button_primary_dark else R.drawable.widget_action_button_primary_light
        val primaryBtnText = ContextCompat.getColor(context, if (isDark) R.color.iam_widget_button_text_dark else R.color.iam_widget_button_text_light)
        views.setInt(R.id.btn_fard_action, "setBackgroundResource", primaryBtnBg)
        views.setTextColor(R.id.btn_fard_action, primaryBtnText)

        val dividerRes = if (isDark) R.drawable.widget_divider_dark else R.drawable.widget_divider_light
        views.setInt(R.id.widget_divider, "setBackgroundResource", dividerRes)
        // ----------------------------

        val isSnapshotFromToday = snapshot.snapshotDateIso == LocalDate.now().toString()
        val activePrayer = if (isSnapshotFromToday) activePrayerFromSnapshot(snapshot) else null
        val currentParts = activePrayer?.parts ?: emptyList()
        val currentPrayerKey = activePrayer?.prayerKey ?: ""
        val currentPrayerLabel = activePrayer?.prayerLabel
            ?: if (isSnapshotFromToday) "${snapshot.nextPrayerCompactPrefix} ${nextPrayerLabel(snapshot)}" else snapshot.openPrayerCompactLabel
        var currentStartText = nextPrayerTimeText(snapshot)
        var currentEndText = ""
        val isCurrentFardActive = activePrayer != null
        var displayTimeRange = ""

        if (activePrayer != null) {
            val diff = activePrayer.endMillis - System.currentTimeMillis()
            if (diff > 0) {
                val hours = diff / (1000 * 60 * 60)
                val minutes = (diff / (1000 * 60)) % 60
                val timeStr = if (hours > 0) "${hours}h ${minutes}m" else "${minutes}m"
                displayTimeRange = "${snapshot.timeRemainingPrefix}\n$timeStr"
            } else {
                displayTimeRange = compactTimeRange(activePrayer.startText, activePrayer.endText)
            }
        } else {
            displayTimeRange = currentStartText
        }

        views.setTextViewText(R.id.tv_current_prayer, currentPrayerLabel)
        views.setTextViewText(R.id.tv_time_range, displayTimeRange)
        views.setViewVisibility(R.id.tv_next_prayer, View.GONE)
        
        if (isSnapshotFromToday) {
            renderUndo(context, views, widgetId, snapshot, isDark)
        } else {
            views.setViewVisibility(R.id.btn_undo, View.GONE)
        }

        val fardPart = currentParts.firstOrNull { it.isPrimary }
        if (fardPart == null || !isCurrentFardActive) {
            views.setTextViewText(R.id.btn_fard_action, snapshot.openPrayerCompactLabel.ifBlank { "Open Prayer" })
            views.setOnClickPendingIntent(
                R.id.btn_fard_action,
                noOpPendingIntent(context, widgetId + 7000)
            )
        } else {
            val fardText = if (isCompletedStatus(fardPart.status)) {
                fardPart.compactCompletedLabel
                    .ifBlank { snapshot.fardCompactCompletedLabel }
                    .ifBlank { snapshot.fardActionLabel }
                    .ifBlank { "Fard Done ✓" }
            } else {
                fardPart.compactActionLabel
                    .ifBlank { snapshot.fardCompactActionLabel }
                    .ifBlank { snapshot.fardActionLabel }
                    .ifBlank { "Mark Fard" }
            }
            views.setTextViewText(R.id.btn_fard_action, fardText)
            views.setOnClickPendingIntent(
                R.id.btn_fard_action,
                if (isCompletedStatus(fardPart.status)) {
                    noOpPendingIntent(context, widgetId + 7001)
                } else if (fardPart.isActionEnabled) {
                    markPartPendingIntent(context, widgetId, fardPart)
                } else {
                    noOpPendingIntent(context, widgetId + 7002)
                }
            )
        }

        renderSecondaryParts(context, views, widgetId, currentParts, isCurrentFardActive, isDark)
        renderFardStatusRow(views, snapshot, currentPrayerKey)

        return views
    }

    private fun renderFallback(context: Context, views: RemoteViews, widgetId: Int) {
        views.setTextViewText(
            R.id.tv_current_prayer,
            context.getString(R.string.widget_prayer_title)
        )
        views.setTextViewText(R.id.tv_time_range, "--")
        views.setViewVisibility(R.id.tv_next_prayer, View.GONE)
        views.setTextViewText(
            R.id.btn_fard_action,
            context.getString(R.string.widget_open_iam)
        )
        views.setTextViewText(R.id.tv_fard_status_row, "")
        views.setViewVisibility(R.id.btn_undo, View.GONE)
        views.setOnClickPendingIntent(
            R.id.btn_fard_action,
            noOpPendingIntent(context, widgetId + 7002)
        )
        views.setViewVisibility(R.id.secondary_parts_container, View.GONE)
        secondaryButtonIds.forEach { views.setViewVisibility(it, View.GONE) }
    }

    private fun renderUndo(
        context: Context,
        views: RemoteViews,
        widgetId: Int,
        snapshot: PrayerWidgetSnapshot,
        isDark: Boolean
    ) {
        if (!PrayerWidgetDataStore.hasOptimisticSnapshot(context)) {
            views.setViewVisibility(R.id.btn_undo, View.GONE)
            return
        }

        views.setViewVisibility(R.id.btn_undo, View.VISIBLE)
        views.setTextViewText(R.id.btn_undo, snapshot.undoLabel.ifBlank { "Undo" })

        val secBtnBg = if (isDark) R.drawable.widget_action_button_secondary_dark else R.drawable.widget_action_button_secondary_light
        val secBtnText = ContextCompat.getColor(context, if (isDark) R.color.iam_widget_primary_text_dark else R.color.iam_widget_primary_text_light)
        views.setInt(R.id.btn_undo, "setBackgroundResource", secBtnBg)
        views.setTextColor(R.id.btn_undo, secBtnText)

        views.setOnClickPendingIntent(
            R.id.btn_undo,
            undoPendingIntent(context, widgetId + 7200)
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

    private fun compactTimeRange(startText: String, endText: String): String {
        return if (startText.isBlank() || startText == "--" || endText.isBlank()) {
            startText.ifBlank { "--" }
        } else {
            "$startText-$endText"
        }
    }

    private fun renderSecondaryParts(
        context: Context,
        views: RemoteViews,
        widgetId: Int,
        parts: List<PrayerWidgetPartSnapshot>,
        isCurrentFardActive: Boolean,
        isDark: Boolean
    ) {
        if (!isCurrentFardActive) {
            views.setViewVisibility(R.id.secondary_parts_container, View.GONE)
            views.setViewVisibility(R.id.btn_part_1, View.GONE)
            views.setViewVisibility(R.id.btn_part_2, View.GONE)
            return
        }

        val secondaryParts = parts.filter { !it.isPrimary }.take(2)
        if (secondaryParts.isEmpty()) {
            views.setViewVisibility(R.id.secondary_parts_container, View.GONE)
            views.setViewVisibility(R.id.btn_part_1, View.GONE)
            views.setViewVisibility(R.id.btn_part_2, View.GONE)
            return
        }

        views.setViewVisibility(R.id.secondary_parts_container, View.VISIBLE)

        for (index in secondaryButtonIds.indices) {
            val buttonId = secondaryButtonIds[index]
            val part = secondaryParts.getOrNull(index)
            
            if (part == null) {
                views.setViewVisibility(buttonId, View.GONE)
                continue
            }

            views.setViewVisibility(buttonId, View.VISIBLE)
            views.setTextViewText(buttonId, if (isCompletedStatus(part.status)) part.compactCompletedLabel else part.compactActionLabel)
            
            val secBtnBg = if (isDark) R.drawable.widget_action_button_secondary_dark else R.drawable.widget_action_button_secondary_light
            val secBtnText = ContextCompat.getColor(context, if (isDark) R.color.iam_widget_primary_text_dark else R.color.iam_widget_primary_text_light)
            views.setInt(buttonId, "setBackgroundResource", secBtnBg)
            views.setTextColor(buttonId, secBtnText)

            if (isCompletedStatus(part.status)) {
                views.setOnClickPendingIntent(buttonId, noOpPendingIntent(context, widgetId + 8000 + index))
            } else if (part.isActionEnabled) {
                views.setOnClickPendingIntent(buttonId, markPartPendingIntent(context, widgetId + index + 1, part))
            } else {
                views.setOnClickPendingIntent(buttonId, noOpPendingIntent(context, widgetId + 8100 + index))
            }
        }
    }

    private fun renderFardStatusRow(
        views: RemoteViews,
        snapshot: PrayerWidgetSnapshot,
        currentPrayerKey: String
    ) {
        val row = snapshot.todayFardStatuses.joinToString(" ") { status ->
            val isCurrent = status.prayerKey == currentPrayerKey
            "${status.shortLabel}${statusSymbol(status.status, isCurrent)}"
        }
        views.setTextViewText(R.id.tv_fard_status_row, row)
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

    private fun undoPendingIntent(context: Context, requestCode: Int): PendingIntent {
        val intent = Intent(context, PrayerWidgetActionReceiver::class.java).apply {
            action = PrayerWidgetActionReceiver.ACTION_UNDO_LAST_PRAYER_WIDGET_ACTION
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode,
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

    private fun statusSymbol(status: String, isCurrent: Boolean): String {
        return when (status) {
            "prayed", "on_time", "completed_on_time" -> "✓"
            "late_within_time", "completed_late" -> "L"
            "kaza", "kaza_completed" -> "K"
            "missed" -> "×"
            "excused" -> "E"
            "pending", "not_marked" -> if (isCurrent) "●" else "○"
            "not_applicable" -> "–"
            else -> if (isCurrent) "●" else "○"
        }
    }

    private fun isCompletedStatus(status: String): Boolean {
        return status == "prayed" ||
            status == "on_time" ||
            status == "completed_on_time" ||
            status == "late_within_time" ||
            status == "kaza" ||
            status == "kaza_completed" ||
            status == "excused"
    }
}
