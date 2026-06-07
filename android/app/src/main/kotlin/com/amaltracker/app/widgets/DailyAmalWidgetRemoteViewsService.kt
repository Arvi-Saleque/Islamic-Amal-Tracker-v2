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
    private var theme: WidgetThemeColors? = null

    override fun onCreate() {
        load()
    }

    override fun onDataSetChanged() {
        load()
    }

    override fun onDestroy() {
        items = emptyList()
        theme = null
    }

    override fun getCount(): Int = minOf(items.size, MAX_VISIBLE_ITEMS)

    override fun getViewAt(position: Int): RemoteViews {
        val item = items.getOrNull(position)
        val views = RemoteViews(context.packageName, R.layout.widget_daily_amal_row)
        if (item == null) return views

        val rowTheme = theme ?: WidgetTheme.fallback(context, false)
        views.setTextViewText(R.id.tv_amal_widget_row_title, item.title)
        views.setInt(R.id.amal_widget_row_root, "setBackgroundResource", rowTheme.rowSurfaceBackgroundRes)
        views.setInt(R.id.tv_amal_widget_row_bullet, "setBackgroundResource", rowTheme.badgeCircleBackgroundRes)
        views.setTextColor(R.id.tv_amal_widget_row_title, rowTheme.primaryTextColor)
        views.setTextColor(R.id.tv_amal_widget_row_bullet, rowTheme.accentColor)

        val fillInIntent = Intent().apply {
            putExtra(
                DailyAmalWidgetActionReceiver.EXTRA_TRACKER_ITEM_ID,
                item.trackerItemId
            )
        }
        views.setOnClickFillInIntent(R.id.amal_widget_row_root, fillInIntent)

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
        val snapshot = DailyAmalWidgetDataStore.readSnapshot(context)
        items = snapshot?.pendingItems ?: emptyList()
        theme = if (snapshot == null) {
            WidgetTheme.fallback(context, false)
        } else {
            WidgetTheme.fromSnapshotColors(
                context = context,
                bgColor = snapshot.bgColor,
                primaryTextColor = snapshot.primaryTextColor,
                secondaryTextColor = snapshot.secondaryTextColor,
                accentColor = snapshot.accentColor,
                borderColor = snapshot.borderColor
            )
        }
    }

    private companion object {
        const val MAX_VISIBLE_ITEMS = 4
    }
}
