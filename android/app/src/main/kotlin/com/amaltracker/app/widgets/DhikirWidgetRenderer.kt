package com.amaltracker.app.widgets

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import com.amaltracker.app.MainActivity
import com.amaltracker.app.R
import org.json.JSONArray
import org.json.JSONObject

object DhikirWidgetRenderer {

    fun render(context: Context, widgetId: Int): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_dhikir)
        val prefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        val snapshotJson = prefs.getString(DhikirWidgetDataStore.SNAPSHOT_KEY, null)

        if (snapshotJson == null) {
            renderFallback(context, views)
            return views
        }

        try {
            val snapshot = JSONObject(snapshotJson)
            val title = snapshot.optString("title", "DHIKIR").uppercase()
            val subtitle = snapshot.optString("subtitle", "Remember Allah, find peace.")
            val emptyTitle = snapshot.optString("emptyTitle", "No Dhikir")
            val emptySubtitle = snapshot.optString("emptySubtitle", "Add from app")
            val theme = WidgetTheme.fromSnapshotColors(
                context = context,
                bgColor = snapshot.optString("bgColor", null),
                primaryTextColor = snapshot.optString("primaryTextColor", null),
                secondaryTextColor = snapshot.optString("secondaryTextColor", null),
                accentColor = snapshot.optString("accentColor", null),
                borderColor = snapshot.optString("borderColor", null)
            )

            applyChrome(views, theme)
            views.setTextViewText(R.id.tv_widget_title, title)
            views.setTextViewText(R.id.tv_widget_subtitle, subtitle)
            views.setTextViewText(R.id.tv_empty_title, emptyTitle)
            views.setTextViewText(R.id.tv_empty_subtitle, emptySubtitle)

            val intent = Intent(context, DhikirWidgetRemoteViewsService::class.java).apply {
                putExtra(AppWidgetManagerExtra.APP_WIDGET_ID, widgetId)
                data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
            }
            views.setRemoteAdapter(R.id.list_dhikir_items, intent)

            val items = snapshot.optJSONArray("items") ?: JSONArray()
            if (items.length() == 0) {
                views.setViewVisibility(R.id.empty_state, View.VISIBLE)
                views.setViewVisibility(R.id.list_dhikir_items, View.GONE)
            } else {
                views.setViewVisibility(R.id.empty_state, View.GONE)
                views.setViewVisibility(R.id.list_dhikir_items, View.VISIBLE)
            }

            val actionIntent = Intent(context, DhikirWidgetActionReceiver::class.java).apply {
                action = DhikirWidgetActionReceiver.ACTION_INCREMENT_DHIKIR_COUNT
            }
            val pendingActionIntent = PendingIntent.getBroadcast(
                context,
                0,
                actionIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
            )
            views.setPendingIntentTemplate(R.id.list_dhikir_items, pendingActionIntent)
            views.setOnClickPendingIntent(
                R.id.widget_container,
                openAppPendingIntent(context)
            )
        } catch (_: Exception) {
            renderFallback(context, views)
        }

        return views
    }

    private fun renderFallback(context: Context, views: RemoteViews) {
        val theme = WidgetTheme.fallback(
            context,
            WidgetTheme.isDarkThemeMode(context, "system")
        )
        applyChrome(views, theme)
        views.setTextViewText(R.id.tv_widget_title, "DHIKIR")
        views.setTextViewText(R.id.tv_widget_subtitle, "Remember Allah, find peace.")
        views.setTextViewText(R.id.tv_empty_title, "No Dhikir")
        views.setTextViewText(R.id.tv_empty_subtitle, "Open app")
        views.setViewVisibility(R.id.empty_state, View.VISIBLE)
        views.setViewVisibility(R.id.list_dhikir_items, View.GONE)
    }

    private fun applyChrome(views: RemoteViews, theme: WidgetThemeColors) {
        views.setInt(R.id.widget_container, "setBackgroundResource", theme.cardBackgroundRes)
        views.setInt(R.id.badge_dhikir_header, "setBackgroundResource", theme.badgeBackgroundRes)
        views.setInt(R.id.dhikir_widget_divider, "setBackgroundColor", theme.borderColor)
        views.setInt(R.id.iv_dhikir_corner_ornament, "setColorFilter", theme.borderColor)
        views.setInt(R.id.iv_dhikir_header_icon, "setColorFilter", theme.accentColor)

        views.setTextColor(R.id.tv_widget_title, theme.primaryTextColor)
        views.setTextColor(R.id.tv_widget_subtitle, theme.secondaryTextColor)
        views.setTextColor(R.id.tv_empty_title, theme.primaryTextColor)
        views.setTextColor(R.id.tv_empty_subtitle, theme.secondaryTextColor)
    }

    private fun openAppPendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
        }
        return PendingIntent.getActivity(
            context,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }
}
