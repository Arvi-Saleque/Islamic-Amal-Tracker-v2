package com.amaltracker.app.widgets

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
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

        views.setOnClickPendingIntent(R.id.widget_root, openAppPendingIntent(context, widgetId))

        if (snapshot == null) {
            renderFallback(context, views, widgetId)
            return views
        }

        val isSnapshotFromToday = snapshot.snapshotDateIso == LocalDate.now().toString()
        val activePrayer = if (isSnapshotFromToday) activePrayerFromSnapshot(snapshot) else null
        val currentParts = activePrayer?.parts ?: emptyList()
        val currentPrayerKey = activePrayer?.prayerKey ?: ""
        val currentPrayerLabel = activePrayer?.prayerLabel
            ?: if (isSnapshotFromToday) "Next ${nextPrayerLabel(snapshot)}" else "Open Prayer"
        val currentStartText = activePrayer?.startText ?: nextPrayerTimeText(snapshot)
        val currentEndText = activePrayer?.endText ?: ""
        val isCurrentFardActive = activePrayer != null

        views.setTextViewText(R.id.tv_current_prayer, currentPrayerLabel)
        views.setTextViewText(R.id.tv_time_range, compactTimeRange(currentStartText, currentEndText))
        views.setViewVisibility(R.id.tv_next_prayer, View.GONE)
        if (isSnapshotFromToday) {
            renderUndo(context, views, widgetId, snapshot)
        } else {
            views.setViewVisibility(R.id.btn_undo, View.GONE)
        }

        val fardPart = currentParts.firstOrNull { it.isPrimary }
        if (fardPart == null || !isCurrentFardActive) {
            views.setTextViewText(R.id.btn_fard_action, "Open Prayer")
            views.setOnClickPendingIntent(
                R.id.btn_fard_action,
                openAppPendingIntent(context, widgetId + 7000)
            )
        } else {
            views.setTextViewText(
                R.id.btn_fard_action,
                if (isCompletedStatus(fardPart.status)) {
                    "Fard ${statusSymbol(fardPart.status, false)}"
                } else {
                    "I prayed"
                }
            )
            views.setOnClickPendingIntent(
                R.id.btn_fard_action,
                if (fardPart.isActionEnabled && !isCompletedStatus(fardPart.status)) {
                    markPartPendingIntent(context, widgetId, fardPart)
                } else {
                    openAppPendingIntent(context, widgetId + 7001)
                }
            )
        }

        renderSecondaryParts(context, views, widgetId, currentParts, isCurrentFardActive)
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
            openAppPendingIntent(context, widgetId + 7002)
        )
        views.setViewVisibility(R.id.secondary_parts_container, View.GONE)
        secondaryButtonIds.forEach { views.setViewVisibility(it, View.GONE) }
    }

    private fun renderUndo(
        context: Context,
        views: RemoteViews,
        widgetId: Int,
        snapshot: PrayerWidgetSnapshot
    ) {
        if (!PrayerWidgetDataStore.hasOptimisticSnapshot(context)) {
            views.setViewVisibility(R.id.btn_undo, View.GONE)
            return
        }

        views.setViewVisibility(R.id.btn_undo, View.VISIBLE)
        views.setTextViewText(R.id.btn_undo, snapshot.undoLabel.ifBlank { "Undo" })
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
        isCurrentFardActive: Boolean
    ) {
        val secondaryParts = parts.filter { !it.isPrimary }.take(2)
        views.setViewVisibility(
            R.id.secondary_parts_container,
            if (secondaryParts.isEmpty()) View.GONE else View.VISIBLE
        )

        for (index in secondaryButtonIds.indices) {
            val buttonId = secondaryButtonIds[index]
            val part = secondaryParts.getOrNull(index)
            if (part == null) {
                views.setViewVisibility(buttonId, View.GONE)
                continue
            }

            views.setViewVisibility(buttonId, View.VISIBLE)
            views.setTextViewText(buttonId, compactPartLabel(part))
            views.setOnClickPendingIntent(
                buttonId,
                if (isCurrentFardActive &&
                    part.isActionEnabled &&
                    !isCompletedStatus(part.status)
                ) {
                    markPartPendingIntent(context, widgetId + index + 1, part)
                } else {
                    openAppPendingIntent(context, widgetId + 7100 + index)
                }
            )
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

    private fun compactPartLabel(part: PrayerWidgetPartSnapshot): String {
        val prefix = when (part.type) {
            "sunnah_before" -> "B"
            "sunnah_after" -> "A"
            "witr" -> "W"
            "fard" -> "F"
            else -> part.label.take(1).ifBlank { "P" }
        }
        return "$prefix ${statusSymbol(part.status, false)}"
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
