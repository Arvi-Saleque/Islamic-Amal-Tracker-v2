package com.amaltracker.app.widgets

import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import com.amaltracker.app.R
import org.json.JSONArray

object DhikirWidgetRenderer {

    fun render(context: Context, widgetId: Int): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_dhikir)

        val openAppIntent = Intent(context, com.amaltracker.app.MainActivity::class.java).apply {
            action = Intent.ACTION_VIEW
            data = Uri.parse("homeWidget://dhikir")
            putExtra("initial_route", "/dhikr")
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingOpenAppIntent = android.app.PendingIntent.getActivity(
            context,
            widgetId + 6300,
            openAppIntent,
            android.app.PendingIntent.FLAG_UPDATE_CURRENT or
                android.app.PendingIntent.FLAG_IMMUTABLE
        )
        views.setOnClickPendingIntent(R.id.widget_container, pendingOpenAppIntent)

        val snapshot = DhikirWidgetDataStore.readCurrentSnapshot(context)
        if (snapshot == null) {
            views.setTextViewText(R.id.tv_widget_title, context.getString(R.string.widget_dhikir_title))
            views.setTextViewText(
                R.id.tv_empty_title,
                context.getString(R.string.widget_open_app_to_update)
            )
            views.setTextViewText(
                R.id.tv_empty_subtitle,
                context.getString(R.string.widget_open_iam)
            )
            views.setViewVisibility(R.id.empty_state, View.VISIBLE)
            views.setViewVisibility(R.id.list_dhikir_items, View.GONE)
            return views
        }

        try {
            val title = snapshot.optString("title", "DHIKIR").uppercase()
            val emptyTitle = snapshot.optString("emptyTitle", "No Dhikir")
            val emptySubtitle = snapshot.optString("emptySubtitle", "Add from app")
            val bgColor = snapshot.optString("bgColor", "#FFFFFF")
            val primaryTextColor = snapshot.optString("primaryTextColor", "#000000")
            val secondaryTextColor = snapshot.optString("secondaryTextColor", "#757575")
            val accentColor = snapshot.optString("accentColor", "#4CAF50")
            val borderColor = snapshot.optString("borderColor", "#E0E0E0")
            
            // Background
            val parsedBg = try { Color.parseColor(bgColor) } catch (_: Exception) { Color.TRANSPARENT }
            val rootBg = if (isDarkColor(parsedBg)) {
                R.drawable.widget_prayer_background_dark
            } else {
                R.drawable.widget_prayer_background_light
            }
            views.setInt(R.id.widget_container, "setBackgroundResource", rootBg)
            if (parsedBg != Color.TRANSPARENT) {
                WidgetThemeUtils.applyViewBackgroundTint(
                    views,
                    R.id.widget_container,
                    parsedBg
                )
            }
            
            // Header
            views.setTextViewText(R.id.tv_widget_title, title)
            views.setTextColor(R.id.tv_widget_title, Color.parseColor(accentColor))
            views.setInt(R.id.dhikir_widget_divider, "setBackgroundColor", Color.parseColor(borderColor))

            // Empty state
            views.setTextViewText(R.id.tv_empty_title, emptyTitle)
            views.setTextColor(R.id.tv_empty_title, Color.parseColor(primaryTextColor))
            views.setTextViewText(R.id.tv_empty_subtitle, emptySubtitle)
            views.setTextColor(R.id.tv_empty_subtitle, Color.parseColor(secondaryTextColor))

            // Set Remote Adapter for ListView
            val intent = Intent(context, DhikirWidgetRemoteViewsService::class.java).apply {
                putExtra(AppWidgetManagerExtra.APP_WIDGET_ID, widgetId)
                // Narrow widgets stack the name over the count (a ×2 wide one
                // has no room for name, count and "+" on one line). Part of the
                // data URI, so each width gets its own list factory.
                putExtra(DhikirRemoteViewsFactory.EXTRA_NARROW, isNarrow(context, widgetId))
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
            
            // PendingIntentTemplate for ListView items (like increment button)
            val actionIntent = Intent(context, DhikirWidgetActionReceiver::class.java).apply {
                action = "increment_dhikir_count"
            }
            val pendingActionIntent = android.app.PendingIntent.getBroadcast(
                context,
                0,
                actionIntent,
                android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_MUTABLE
            )
            views.setPendingIntentTemplate(R.id.list_dhikir_items, pendingActionIntent)

        } catch (e: Exception) {
            e.printStackTrace()
        }
        
        return views
    }

    private fun isDarkColor(color: Int): Boolean {
        val red = Color.red(color) / 255.0
        val green = Color.green(color) / 255.0
        val blue = Color.blue(color) / 255.0
        val luminance = 0.2126 * red + 0.7152 * green + 0.0722 * blue
        return luminance < 0.45
    }

    /** True below ~3 cells of width (launcher-reported minimum width, dp). */
    private fun isNarrow(context: Context, widgetId: Int): Boolean {
        val width = android.appwidget.AppWidgetManager.getInstance(context)
            .getAppWidgetOptions(widgetId)
            .getInt(android.appwidget.AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
        return width in 1 until 220
    }
}
