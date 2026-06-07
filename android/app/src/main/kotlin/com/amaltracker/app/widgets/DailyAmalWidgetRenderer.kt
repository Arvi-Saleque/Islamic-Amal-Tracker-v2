package com.amaltracker.app.widgets

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import com.amaltracker.app.MainActivity
import com.amaltracker.app.R

object DailyAmalWidgetRenderer {
    fun render(context: Context, widgetId: Int): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_daily_amal)
        val snapshot = DailyAmalWidgetDataStore.readSnapshot(context)

        if (snapshot == null) {
            renderFallback(context, views)
            return views
        }

        val theme = WidgetTheme.fromSnapshotColors(
            context = context,
            bgColor = snapshot.bgColor,
            primaryTextColor = snapshot.primaryTextColor,
            secondaryTextColor = snapshot.secondaryTextColor,
            accentColor = snapshot.accentColor,
            borderColor = snapshot.borderColor
        )
        applyChrome(views, theme)

        views.setTextViewText(R.id.tv_amal_widget_title, snapshot.title.uppercase())
        views.setTextViewText(R.id.tv_amal_widget_count, snapshot.remainingLabel)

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

        views.setOnClickPendingIntent(
            R.id.amal_widget_root,
            openAppPendingIntent(context, widgetId + 6200)
        )

        return views
    }

    private fun renderFallback(context: Context, views: RemoteViews) {
        val theme = WidgetTheme.fallback(
            context,
            WidgetTheme.isDarkThemeMode(context, "system")
        )
        applyChrome(views, theme)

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

    private fun applyChrome(views: RemoteViews, theme: WidgetThemeColors) {
        views.setInt(R.id.amal_widget_root, "setBackgroundResource", theme.cardBackgroundRes)
        views.setInt(R.id.badge_amal_header, "setBackgroundResource", theme.badgeBackgroundRes)
        views.setInt(R.id.tv_amal_widget_count, "setBackgroundResource", theme.valuePillBackgroundRes)
        views.setInt(R.id.amal_widget_divider, "setBackgroundColor", theme.borderColor)
        views.setInt(R.id.iv_amal_corner_ornament, "setColorFilter", theme.borderColor)
        views.setInt(R.id.iv_amal_header_icon, "setColorFilter", theme.accentColor)
        views.setInt(R.id.iv_amal_bottom_flourish, "setColorFilter", theme.borderColor)

        views.setTextColor(R.id.tv_amal_widget_title, theme.primaryTextColor)
        views.setTextColor(R.id.tv_amal_widget_count, theme.secondaryTextColor)
        views.setTextColor(R.id.tv_amal_widget_empty_title, theme.primaryTextColor)
        views.setTextColor(R.id.tv_amal_widget_empty_subtitle, theme.secondaryTextColor)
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
            putExtra("initial_route", "/")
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
