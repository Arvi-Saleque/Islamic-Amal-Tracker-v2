package com.amaltracker.app.widgets

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import com.amaltracker.app.MainActivity
import com.amaltracker.app.R

object DailyAmalWidgetRenderer {
    fun render(context: Context, widgetId: Int): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_daily_amal)
        views.setOnClickPendingIntent(
            R.id.amal_widget_root,
            openAppPendingIntent(context, widgetId + 6200)
        )
        val snapshot = DailyAmalWidgetDataStore.readSnapshot(context)

        if (snapshot == null) {
            renderFallback(context, views)
            return views
        }

        if (!WidgetSnapshotDate.isCurrent(snapshot.snapshotDateIso)) {
            renderStaleFallback(context, views, snapshot)
            return views
        }

        applyColors(views, snapshot)
        views.setTextViewText(R.id.tv_amal_widget_title, snapshot.title.uppercase())
        views.setTextViewText(R.id.tv_amal_widget_count, countText(snapshot))
        if (snapshot.totalCount > 0) {
            views.setViewVisibility(R.id.amal_widget_progress, View.VISIBLE)
            views.setProgressBar(
                R.id.amal_widget_progress,
                snapshot.totalCount,
                snapshot.doneCount.coerceIn(0, snapshot.totalCount),
                false
            )
        } else {
            views.setViewVisibility(R.id.amal_widget_progress, View.GONE)
        }

        if (snapshot.pendingItems.isEmpty()) {
            views.setViewVisibility(R.id.list_amal_widget_items, View.GONE)
            views.setViewVisibility(R.id.amal_widget_empty_container, View.VISIBLE)
            views.setTextViewText(R.id.tv_amal_widget_empty_title, snapshot.emptyTitle)
            views.setTextViewText(R.id.tv_amal_widget_empty_subtitle, snapshot.emptySubtitle)
            views.setOnClickPendingIntent(
                R.id.amal_widget_empty_container,
                openAppPendingIntent(context, widgetId + 6100)
            )
        } else {
            views.setViewVisibility(R.id.list_amal_widget_items, View.VISIBLE)
            views.setViewVisibility(R.id.amal_widget_empty_container, View.GONE)

            val serviceIntent = Intent(context, DailyAmalWidgetRemoteViewsService::class.java).apply {
                putExtra(AppWidgetManagerExtra.APP_WIDGET_ID, widgetId)
                data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
            }
            views.setRemoteAdapter(R.id.list_amal_widget_items, serviceIntent)
            views.setPendingIntentTemplate(
                R.id.list_amal_widget_items,
                markDoneTemplatePendingIntent(context, widgetId)
            )
        }

        return views
    }

    /** "3/7 · 4 left" (snapshots from older app builds have only "4 left"). */
    private fun countText(snapshot: AmalWidgetSnapshot): String =
        if (snapshot.progressLabel.isBlank() || snapshot.pendingItems.isEmpty()) {
            snapshot.remainingLabel
        } else {
            "${snapshot.progressLabel} · ${snapshot.remainingLabel}"
        }

    private fun renderFallback(context: Context, views: RemoteViews) {
        views.setViewVisibility(R.id.amal_widget_progress, View.GONE)
        views.setTextViewText(R.id.tv_amal_widget_title, context.getString(R.string.widget_amal_title).uppercase())
        views.setTextViewText(R.id.tv_amal_widget_count, context.getString(R.string.widget_amal_done))
        views.setViewVisibility(R.id.list_amal_widget_items, View.GONE)
        views.setViewVisibility(R.id.amal_widget_empty_container, View.VISIBLE)
        views.setTextViewText(
            R.id.tv_amal_widget_empty_title,
            context.getString(R.string.widget_amal_all_completed)
        )
        views.setTextViewText(
            R.id.tv_amal_widget_empty_subtitle,
            context.getString(R.string.widget_open_iam)
        )
    }

    private fun renderStaleFallback(
        context: Context,
        views: RemoteViews,
        snapshot: AmalWidgetSnapshot
    ) {
        applyColors(views, snapshot)
        views.setTextViewText(R.id.tv_amal_widget_title, snapshot.title.uppercase())
        views.setTextViewText(R.id.tv_amal_widget_count, "")
        views.setViewVisibility(R.id.amal_widget_progress, View.GONE)
        views.setViewVisibility(R.id.list_amal_widget_items, View.GONE)
        views.setViewVisibility(R.id.amal_widget_empty_container, View.VISIBLE)
        views.setTextViewText(
            R.id.tv_amal_widget_empty_title,
            context.getString(R.string.widget_open_app_to_update)
        )
        views.setTextViewText(
            R.id.tv_amal_widget_empty_subtitle,
            context.getString(R.string.widget_open_iam)
        )
    }

    private fun applyColors(views: RemoteViews, snapshot: AmalWidgetSnapshot) {
        val parsedBg = parseColor(snapshot.bgColor)
        val rootBg = if (isDarkColor(parsedBg)) {
            R.drawable.widget_prayer_background_dark
        } else {
            R.drawable.widget_prayer_background_light
        }
        views.setInt(R.id.amal_widget_root, "setBackgroundResource", rootBg)
        WidgetThemeUtils.applyViewBackgroundTint(views, R.id.amal_widget_root, parsedBg)
        val primary = parseColor(snapshot.primaryTextColor)
        val secondary = parseColor(snapshot.secondaryTextColor)
        val accent = parseColor(snapshot.accentColor)
        val border = parseColor(snapshot.borderColor)
        views.setTextColor(R.id.tv_amal_widget_title, accent)
        views.setTextColor(R.id.tv_amal_widget_count, secondary)
        views.setTextColor(R.id.tv_amal_widget_empty_title, primary)
        views.setTextColor(R.id.tv_amal_widget_empty_subtitle, secondary)
        WidgetThemeUtils.applyProgressTint(
            views,
            R.id.amal_widget_progress,
            accent,
            if (border != Color.TRANSPARENT) border else WidgetThemeUtils.withAlpha(accent, 0x33)
        )
    }

    private fun parseColor(value: String): Int {
        return try {
            Color.parseColor(value)
        } catch (_: Exception) {
            Color.TRANSPARENT
        }
    }

    private fun isDarkColor(color: Int): Boolean {
        val red = Color.red(color) / 255.0
        val green = Color.green(color) / 255.0
        val blue = Color.blue(color) / 255.0
        val luminance = 0.2126 * red + 0.7152 * green + 0.0722 * blue
        return luminance < 0.45
    }

    private fun markDoneTemplatePendingIntent(context: Context, widgetId: Int): PendingIntent {
        val intent = Intent(context, DailyAmalWidgetActionReceiver::class.java).apply {
            action = DailyAmalWidgetActionReceiver.ACTION_MARK_DAILY_AMAL_DONE
        }
        return PendingIntent.getBroadcast(
            context,
            41 * widgetId,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
        )
    }

    private fun openAppPendingIntent(context: Context, requestCode: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = Intent.ACTION_VIEW
            data = Uri.parse("homeWidget://amal")
            putExtra("initial_route", "/amal")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }
}

object AppWidgetManagerExtra {
    const val APP_WIDGET_ID = "appWidgetId"
}
