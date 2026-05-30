package com.amaltracker.app.widgets

import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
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

    fun render(context: Context, prefs: SharedPreferences): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_dhikir)
        
        val snapshotJson = prefs.getString("dhikir_widget_snapshot_json", null)
        if (snapshotJson == null) {
            views.setTextViewText(R.id.tv_widget_title, "DHIKIR")
            views.setViewVisibility(R.id.empty_state, View.VISIBLE)
            views.setViewVisibility(R.id.ll_items_container, View.GONE)
            return views
        }

        try {
            val snapshot = JSONObject(snapshotJson)
            val title = snapshot.optString("title", "DHIKIR")
            val emptyTitle = snapshot.optString("emptyTitle", "No Dhikir")
            val emptySubtitle = snapshot.optString("emptySubtitle", "Add from app")
            val bgColor = snapshot.optString("bgColor", "#FFFFFF")
            val primaryTextColor = snapshot.optString("primaryTextColor", "#000000")
            val secondaryTextColor = snapshot.optString("secondaryTextColor", "#757575")
            val accentColor = snapshot.optString("accentColor", "#4CAF50")
            val borderColor = snapshot.optString("borderColor", "#E0E0E0")
            
            // Background
            views.setInt(R.id.widget_container, "setBackgroundColor", Color.parseColor(bgColor))
            
            // Header
            views.setTextViewText(R.id.tv_widget_title, title)
            views.setTextColor(R.id.tv_widget_title, Color.parseColor(primaryTextColor))
            
            // Empty state
            views.setTextViewText(R.id.tv_empty_title, emptyTitle)
            views.setTextColor(R.id.tv_empty_title, Color.parseColor(primaryTextColor))
            views.setTextViewText(R.id.tv_empty_subtitle, emptySubtitle)
            views.setTextColor(R.id.tv_empty_subtitle, Color.parseColor(secondaryTextColor))

            // Set Remote Adapter for ListView
            val intent = Intent(context, DhikirWidgetRemoteViewsService::class.java)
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
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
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
}
