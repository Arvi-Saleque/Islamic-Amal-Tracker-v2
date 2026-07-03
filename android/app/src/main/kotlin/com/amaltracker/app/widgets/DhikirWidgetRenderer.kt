package com.amaltracker.app.widgets

import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import com.amaltracker.app.R
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

object DhikirWidgetRenderer {

    fun render(context: Context, widgetId: Int): RemoteViews {
        val prefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        val views = RemoteViews(context.packageName, R.layout.widget_dhikir)
        
        val snapshotJson = prefs.getString("dhikir_widget_snapshot_json", null)
        if (snapshotJson == null) {
            views.setTextViewText(R.id.tv_widget_title, "DHIKIR")
            views.setViewVisibility(R.id.empty_state, View.VISIBLE)
            views.setViewVisibility(R.id.list_dhikir_items, View.GONE)
            return views
        }

        try {
            val snapshot = JSONObject(snapshotJson)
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

            // Open app intent
            val openAppIntent = Intent(context, com.amaltracker.app.MainActivity::class.java).apply {
                action = Intent.ACTION_VIEW
                data = Uri.parse("homeWidget://dhikir")
                putExtra("initial_route", "/dhikr")
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingOpenAppIntent = android.app.PendingIntent.getActivity(
                context, 0, openAppIntent,
                android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_container, pendingOpenAppIntent)
            
        } catch (e: Exception) {
            e.printStackTrace()
        }
        
        return views
    }

    
    private fun getTodayIsoDate(): String {
        val sdf = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS", Locale.US)
        sdf.timeZone = TimeZone.getDefault()
        return sdf.format(Date())
    }

    private fun isDarkColor(color: Int): Boolean {
        val red = Color.red(color) / 255.0
        val green = Color.green(color) / 255.0
        val blue = Color.blue(color) / 255.0
        val luminance = 0.2126 * red + 0.7152 * green + 0.0722 * blue
        return luminance < 0.45
    }
}
