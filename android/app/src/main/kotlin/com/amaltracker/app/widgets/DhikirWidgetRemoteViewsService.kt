package com.amaltracker.app.widgets

import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import com.amaltracker.app.R
import org.json.JSONArray

class DhikirWidgetRemoteViewsService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        return DhikirRemoteViewsFactory(
            applicationContext,
            narrow = intent.getBooleanExtra(DhikirRemoteViewsFactory.EXTRA_NARROW, false)
        )
    }
}

class DhikirRemoteViewsFactory(
    private val context: Context,
    private val narrow: Boolean = false
) : RemoteViewsService.RemoteViewsFactory {
    companion object {
        const val EXTRA_NARROW = "dhikir_narrow"
    }

    private var itemsJson: JSONArray = JSONArray()
    private var primaryTextColor: Int? = null
    private var secondaryTextColor: Int? = null
    private var accentColor: Int? = null
    private var isDark: Boolean = false
    private var localeCode: String? = null

    override fun onCreate() {
        load()
    }

    override fun onDataSetChanged() {
        load()
    }

    override fun onDestroy() {
        itemsJson = JSONArray()
    }

    override fun getCount(): Int = itemsJson.length()

    override fun getViewAt(position: Int): RemoteViews {
        val views = RemoteViews(
            context.packageName,
            if (narrow) R.layout.widget_dhikir_item_stacked else R.layout.widget_dhikir_item
        )
        val item = itemsJson.optJSONObject(position) ?: return views

        val id = item.getString("trackerItemId")
        val title = item.optString("title", "")
        val completedCount = item.optInt("completedCount", 0)
        val targetCount = item.optInt("targetCount", 0)

        views.setTextViewText(R.id.tv_dhikir_title, title)
        primaryTextColor?.let { views.setTextColor(R.id.tv_dhikir_title, it) }



        views.setTextViewText(
            R.id.tv_dhikir_count,
            WidgetThemeUtils.localizeDigits(completedCount.toString(), localeCode)
        )
        primaryTextColor?.let { views.setTextColor(R.id.tv_dhikir_count, it) }

        if (targetCount > 0) {
            views.setTextViewText(
                R.id.tv_dhikir_target,
                WidgetThemeUtils.localizeDigits(" / $targetCount", localeCode)
            )
            secondaryTextColor?.let { views.setTextColor(R.id.tv_dhikir_target, it) }
            views.setViewVisibility(R.id.tv_dhikir_target, View.VISIBLE)
        } else {
            views.setViewVisibility(R.id.tv_dhikir_target, View.GONE)
        }

        // The big "+" takes the theme's accent (soft) on Android 12+.
        accentColor?.let {
            WidgetThemeUtils.applyViewBackgroundTint(
                views,
                R.id.btn_increment,
                WidgetThemeUtils.withAlpha(it, if (isDark) 0x40 else 0x2E)
            )
        }

        // Setup row click intent to open input dialog
        val rowFillInIntent = Intent().apply {
            putExtra("action", "OPEN_DHIKIR_INPUT")
            putExtra("trackerItemId", id)
        }
        views.setOnClickFillInIntent(R.id.dhikir_item_root, rowFillInIntent)

        if (targetCount > 0 && completedCount >= targetCount) {
            views.setOnClickFillInIntent(R.id.btn_increment, Intent())
            val disabledColor = Color.argb(100, 150, 150, 150)
            views.setInt(R.id.iv_increment_icon, "setColorFilter", disabledColor)
        } else {
            // Setup increment click intent
            val fillInIntent = Intent().apply {
                putExtra("action", "INCREMENT_DHIKIR")
                putExtra("trackerItemId", id)
                putExtra("dateIso", WidgetSnapshotDate.todayIso())
            }
            views.setOnClickFillInIntent(R.id.btn_increment, fillInIntent)
            accentColor?.let { views.setInt(R.id.iv_increment_icon, "setColorFilter", it) }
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
        val snapshot = DhikirWidgetDataStore.readCurrentSnapshot(context)
        if (snapshot != null) {
            try {
                itemsJson = snapshot.optJSONArray("items") ?: JSONArray()
                primaryTextColor = parseColorOrNull(snapshot.optString("primaryTextColor"))
                secondaryTextColor = parseColorOrNull(snapshot.optString("secondaryTextColor"))
                accentColor = parseColorOrNull(snapshot.optString("accentColor"))
                localeCode = snapshot.optString("localeCode", "")

                val bgColorStr = snapshot.optString("bgColor", "#FFFFFF")
                isDark = isDarkColor(parseColorOrNull(bgColorStr) ?: Color.WHITE)
            } catch (e: Exception) {
                e.printStackTrace()
            }
        } else {
            itemsJson = JSONArray()
        }
    }

    private fun isDarkColor(color: Int): Boolean {
        val red = Color.red(color) / 255.0
        val green = Color.green(color) / 255.0
        val blue = Color.blue(color) / 255.0
        val luminance = 0.2126 * red + 0.7152 * green + 0.0722 * blue
        return luminance < 0.45
    }

    private fun parseColorOrNull(value: String?): Int? {
        if (value.isNullOrEmpty()) return null
        return try {
            Color.parseColor(value)
        } catch (_: Exception) {
            null
        }
    }

}
