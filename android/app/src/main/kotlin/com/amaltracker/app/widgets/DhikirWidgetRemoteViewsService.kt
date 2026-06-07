package com.amaltracker.app.widgets

import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import com.amaltracker.app.R
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

class DhikirWidgetRemoteViewsService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        return DhikirRemoteViewsFactory(applicationContext)
    }
}

class DhikirRemoteViewsFactory(
    private val context: Context
) : RemoteViewsService.RemoteViewsFactory {
    private var itemsJson: JSONArray = JSONArray()
    private var theme: WidgetThemeColors? = null

    override fun onCreate() {
        load()
    }

    override fun onDataSetChanged() {
        load()
    }

    override fun onDestroy() {
        itemsJson = JSONArray()
        theme = null
    }

    override fun getCount(): Int = minOf(itemsJson.length(), MAX_VISIBLE_ITEMS)

    override fun getViewAt(position: Int): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_dhikir_item)
        val item = itemsJson.optJSONObject(position) ?: return views
        val rowTheme = theme ?: WidgetTheme.fallback(context, false)

        val id = item.getString("trackerItemId")
        val title = item.optString("title", "")
        val completedCount = item.optInt("completedCount", 0)
        val targetCount = item.optInt("targetCount", 0)
        val progress = if (targetCount > 0) {
            (completedCount.toDouble() / targetCount.toDouble() * 100).toInt().coerceIn(0, 100)
        } else {
            0
        }

        views.setInt(R.id.dhikir_item_root, "setBackgroundResource", rowTheme.rowSurfaceBackgroundRes)
        views.setInt(R.id.badge_dhikir_row, "setBackgroundResource", rowTheme.badgeCircleBackgroundRes)
        views.setInt(R.id.btn_increment, "setBackgroundResource", rowTheme.unselectedButtonBackgroundRes)
        views.setInt(R.id.iv_dhikir_row_icon, "setColorFilter", rowTheme.accentColor)

        views.setTextViewText(R.id.tv_dhikir_title, title)
        views.setTextViewText(R.id.tv_dhikir_count, completedCount.toString())
        views.setTextColor(R.id.tv_dhikir_title, rowTheme.primaryTextColor)
        views.setTextColor(R.id.tv_dhikir_count, rowTheme.accentColor)
        views.setTextColor(R.id.tv_dhikir_target, rowTheme.secondaryTextColor)

        if (targetCount > 0) {
            views.setTextViewText(R.id.tv_dhikir_target, " / $targetCount")
            views.setViewVisibility(R.id.tv_dhikir_target, View.VISIBLE)
            views.setViewVisibility(R.id.pb_dhikir_progress, View.VISIBLE)
            views.setProgressBar(R.id.pb_dhikir_progress, 100, progress, false)
        } else {
            views.setViewVisibility(R.id.tv_dhikir_target, View.GONE)
            views.setViewVisibility(R.id.pb_dhikir_progress, View.GONE)
        }

        if (targetCount > 0 && completedCount >= targetCount) {
            views.setOnClickFillInIntent(R.id.btn_increment, Intent())
            views.setInt(R.id.iv_increment_icon, "setColorFilter", disabledColor(rowTheme))
        } else {
            val fillInIntent = Intent().apply {
                putExtra(DhikirWidgetActionReceiver.EXTRA_TRACKER_ITEM_ID, id)
                putExtra(DhikirWidgetActionReceiver.EXTRA_DATE_ISO, getTodayIsoDate())
            }
            views.setOnClickFillInIntent(R.id.btn_increment, fillInIntent)
            views.setInt(R.id.iv_increment_icon, "setColorFilter", rowTheme.accentColor)
        }

        return views
    }

    override fun getLoadingView(): RemoteViews? = null

    override fun getViewTypeCount(): Int = 1

    override fun getItemId(position: Int): Long {
        return itemsJson.optJSONObject(position)?.optString("trackerItemId")?.hashCode()?.toLong()
            ?: position.toLong()
    }

    override fun hasStableIds(): Boolean = true

    private fun load() {
        val prefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        val raw = prefs.getString(DhikirWidgetDataStore.SNAPSHOT_KEY, null)
        if (raw == null) {
            itemsJson = JSONArray()
            theme = WidgetTheme.fallback(context, false)
            return
        }

        try {
            val snapshot = JSONObject(raw)
            itemsJson = snapshot.optJSONArray("items") ?: JSONArray()
            theme = WidgetTheme.fromSnapshotColors(
                context = context,
                bgColor = snapshot.optString("bgColor", null),
                primaryTextColor = snapshot.optString("primaryTextColor", null),
                secondaryTextColor = snapshot.optString("secondaryTextColor", null),
                accentColor = snapshot.optString("accentColor", null),
                borderColor = snapshot.optString("borderColor", null)
            )
        } catch (_: Exception) {
            itemsJson = JSONArray()
            theme = WidgetTheme.fallback(context, false)
        }
    }

    private fun disabledColor(theme: WidgetThemeColors): Int {
        return Color.argb(
            120,
            Color.red(theme.secondaryTextColor),
            Color.green(theme.secondaryTextColor),
            Color.blue(theme.secondaryTextColor)
        )
    }

    private fun getTodayIsoDate(): String {
        val sdf = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS", Locale.US)
        sdf.timeZone = TimeZone.getDefault()
        return sdf.format(Date())
    }

    private companion object {
        const val MAX_VISIBLE_ITEMS = 3
    }
}
