package com.amaltracker.app.widgets

import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import com.amaltracker.app.R

class DailyAmalWidgetRemoteViewsService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        return DailyAmalRemoteViewsFactory(applicationContext)
    }
}

class DailyAmalRemoteViewsFactory(
    private val context: Context
) : RemoteViewsService.RemoteViewsFactory {
    private var items: List<AmalWidgetItem> = emptyList()
    private var primaryTextColor: Int? = null
    private var accentColor: Int? = null

    override fun onCreate() {
        load()
    }

    override fun onDataSetChanged() {
        load()
    }

    override fun onDestroy() {
        items = emptyList()
    }

    override fun getCount(): Int = items.size

    override fun getViewAt(position: Int): RemoteViews {
        val item = items.getOrNull(position)
        val views = RemoteViews(context.packageName, R.layout.widget_daily_amal_row)
        if (item == null) return views

        views.setTextViewText(R.id.tv_amal_widget_row_title, item.title)
        primaryTextColor?.let {
            views.setTextColor(R.id.tv_amal_widget_row_title, it)
        }
        accentColor?.let {
            views.setInt(R.id.iv_amal_widget_row_check, "setColorFilter", it)
            WidgetThemeUtils.applyViewBackgroundTint(
                views,
                R.id.amal_widget_row_card,
                WidgetThemeUtils.withAlpha(it, 0x1A)
            )
        }

        val markIntent = Intent().apply {
            putExtra(
                DailyAmalWidgetActionReceiver.EXTRA_TRACKER_ITEM_ID,
                item.trackerItemId
            )
        }
        views.setOnClickFillInIntent(R.id.amal_widget_row_check_area, markIntent)
        // The rest of the row opens the Amal page (user, 2026-11-09).
        val openIntent = Intent().apply {
            putExtra(DailyAmalWidgetActionReceiver.EXTRA_OPEN_AMAL, true)
        }
        views.setOnClickFillInIntent(R.id.amal_widget_row_card, openIntent)

        return views
    }

    override fun getLoadingView(): RemoteViews? = null

    override fun getViewTypeCount(): Int = 1

    override fun getItemId(position: Int): Long {
        return items.getOrNull(position)?.trackerItemId?.hashCode()?.toLong()
            ?: position.toLong()
    }

    override fun hasStableIds(): Boolean = true

    private fun load() {
        val snapshot = DailyAmalWidgetDataStore.readCurrentSnapshot(context)
        items = snapshot?.pendingItems ?: emptyList()
        primaryTextColor = snapshot?.primaryTextColor?.let { parseColorOrNull(it) }
        accentColor = snapshot?.accentColor?.let { parseColorOrNull(it) }
    }

    private fun parseColorOrNull(value: String): Int? {
        return try {
            android.graphics.Color.parseColor(value)
        } catch (_: Exception) {
            null
        }
    }
}
