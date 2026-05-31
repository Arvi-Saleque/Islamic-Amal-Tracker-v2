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
        val isDark = if (themeMode == "system") isSystemDark else themeMode == "dark" || themeMode == "iamDark" || themeMode == "blackGold"

        val rootBg = if (isDark) R.drawable.widget_prayer_background_dark else R.drawable.widget_prayer_background_light
        views.setInt(R.id.widget_root, "setBackgroundResource", rootBg)

        val primaryTextColor = ContextCompat.getColor(context, if (isDark) R.color.iam_widget_primary_text_dark else R.color.iam_widget_primary_text_light)
        val secondaryTextColor = ContextCompat.getColor(context, if (isDark) R.color.iam_widget_secondary_text_dark else R.color.iam_widget_secondary_text_light)
        val accentColor = ContextCompat.getColor(context, if (isDark) R.color.iam_widget_accent_dark else R.color.iam_widget_accent_light)
        views.setTextColor(R.id.tv_current_prayer, primaryTextColor)
        views.setTextColor(R.id.tv_time_range, secondaryTextColor)

        // Theme new label texts
        views.setTextColor(R.id.tv_fard_label, primaryTextColor)
        views.setTextColor(R.id.tv_extra_label, primaryTextColor)
        views.setTextColor(R.id.tv_missed_label, primaryTextColor)
        views.setTextColor(R.id.tv_missed_prayers, secondaryTextColor)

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

            // Dynamic remaining time text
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
                val redColor = android.graphics.Color.parseColor(if (isDark) "#EF5350" else "#D32F2F")
                views.setTextColor(R.id.tv_current_prayer, redColor)
            } else {
                views.setTextColor(R.id.tv_current_prayer, primaryTextColor)
            }

            // Fard Row rendering
            renderFardButtons(context, views, widgetId, activePrayer, isDark)

            // Extra Row rendering
            renderSecondaryParts(context, views, widgetId, activePrayer.parts, true, isDark)

            // Missed prayers rendering
            views.setTextViewText(R.id.tv_missed_prayers, snapshot.missedPrayersText.ifBlank { "None" })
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
            views.setTextViewText(R.id.tv_time_range, nextPrayerTimeText(snapshot))

            // Fallback Missed row & action button
            views.setTextViewText(R.id.tv_missed_prayers_fallback, snapshot.missedPrayersText.ifBlank { "None" })

            val primaryBtnBg = if (isDark) R.drawable.widget_action_button_primary_dark else R.drawable.widget_action_button_primary_light
            val primaryBtnText = ContextCompat.getColor(context, if (isDark) R.color.iam_widget_button_text_dark else R.color.iam_widget_button_text_light)
            views.setInt(R.id.btn_fallback_action, "setBackgroundResource", primaryBtnBg)
            views.setTextColor(R.id.btn_fallback_action, primaryBtnText)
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
        isDark: Boolean
    ) {
        val fardPart = activePrayer.parts.firstOrNull { it.isPrimary }
        val fardButtons = intArrayOf(R.id.btn_fard_j, R.id.btn_fard_a, R.id.btn_fard_l)

        if (fardPart == null) {
            views.setViewVisibility(R.id.row_fard, View.GONE)
            return
        }
        views.setViewVisibility(R.id.row_fard, View.VISIBLE)

        val status = fardPart.status // e.g. "jamaah", "awal", "late", "prayed", "not_marked"
        val isCompleted = isCompletedStatus(status)

        val selectedBg = if (isDark) R.drawable.widget_action_button_primary_dark else R.drawable.widget_action_button_primary_light
        val selectedTextColor = ContextCompat.getColor(context, if (isDark) R.color.iam_widget_button_text_dark else R.color.iam_widget_button_text_light)

        val unselectedBg = if (isDark) R.drawable.widget_action_button_secondary_dark else R.drawable.widget_action_button_secondary_light
        val unselectedTextColor = ContextCompat.getColor(context, if (isDark) R.color.iam_widget_primary_text_dark else R.color.iam_widget_primary_text_light)

        // Helper to theme buttons
        fun styleButton(btnId: Int, isSelected: Boolean) {
            views.setInt(btnId, "setBackgroundResource", if (isSelected) selectedBg else unselectedBg)
            views.setTextColor(btnId, if (isSelected) selectedTextColor else unselectedTextColor)
        }

        if (isCompleted) {
            // Fard is completed, highlight the selected one
            val selectedType = when (status) {
                "jamaah" -> "J"
                "late" -> "L"
                else -> "A" // "awal" or fallback "prayed"
            }

            styleButton(R.id.btn_fard_j, selectedType == "J")
            styleButton(R.id.btn_fard_a, selectedType == "A")
            styleButton(R.id.btn_fard_l, selectedType == "L")

            // Disable clicks
            val noOp = noOpPendingIntent(context, widgetId + 7100)
            views.setOnClickPendingIntent(R.id.btn_fard_j, noOp)
            views.setOnClickPendingIntent(R.id.btn_fard_a, noOp)
            views.setOnClickPendingIntent(R.id.btn_fard_l, noOp)
        } else {
            // Not completed, all are clickable
            styleButton(R.id.btn_fard_j, false)
            styleButton(R.id.btn_fard_a, false)
            styleButton(R.id.btn_fard_l, false)

            if (fardPart.isActionEnabled) {
                views.setOnClickPendingIntent(R.id.btn_fard_j, markFardPendingIntent(context, widgetId, fardPart.prayerKey, fardPart.id, "fard_jamaah"))
                views.setOnClickPendingIntent(R.id.btn_fard_a, markFardPendingIntent(context, widgetId, fardPart.prayerKey, fardPart.id, "fard_awal"))
                views.setOnClickPendingIntent(R.id.btn_fard_l, markFardPendingIntent(context, widgetId, fardPart.prayerKey, fardPart.id, "fard_late"))
            } else {
                val noOp = noOpPendingIntent(context, widgetId + 7101)
                views.setOnClickPendingIntent(R.id.btn_fard_j, noOp)
                views.setOnClickPendingIntent(R.id.btn_fard_a, noOp)
                views.setOnClickPendingIntent(R.id.btn_fard_l, noOp)
            }
        }
    }

    private fun renderFallback(context: Context, views: RemoteViews, widgetId: Int) {
        views.setTextViewText(
            R.id.tv_current_prayer,
            context.getString(R.string.widget_prayer_title).uppercase()
        )
        views.setTextViewText(R.id.tv_time_range, "--")
        views.setViewVisibility(R.id.pb_prayer_progress, View.GONE)
        views.setViewVisibility(R.id.active_controls_container, View.GONE)
        views.setViewVisibility(R.id.fallback_container, View.VISIBLE)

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

            val selectedBg = if (isDark) R.drawable.widget_action_button_primary_dark else R.drawable.widget_action_button_primary_light
            val selectedTextColor = ContextCompat.getColor(context, if (isDark) R.color.iam_widget_button_text_dark else R.color.iam_widget_button_text_light)

            val unselectedBg = if (isDark) R.drawable.widget_action_button_secondary_dark else R.drawable.widget_action_button_secondary_light
            val unselectedTextColor = ContextCompat.getColor(context, if (isDark) R.color.iam_widget_primary_text_dark else R.color.iam_widget_primary_text_light)

            views.setInt(buttonId, "setBackgroundResource", if (isCompleted) selectedBg else unselectedBg)
            views.setTextColor(buttonId, if (isCompleted) selectedTextColor else unselectedTextColor)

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
        fardPartType: String // e.g. "fard_jamaah", "fard_awal", "fard_late"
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
