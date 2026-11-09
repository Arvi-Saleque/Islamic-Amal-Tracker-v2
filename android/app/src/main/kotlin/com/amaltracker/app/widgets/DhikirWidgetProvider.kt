package com.amaltracker.app.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import com.amaltracker.app.R

class DhikirWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        appWidgetIds.forEach { widgetId ->
            appWidgetManager.updateAppWidget(
                widgetId,
                DhikirWidgetRenderer.render(context, widgetId)
            )
        }
        appWidgetManager.notifyAppWidgetViewDataChanged(
            appWidgetIds,
            R.id.list_dhikir_items
        )
    }

    // Resizing can switch between the one-line and the stacked rows.
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: android.os.Bundle
    ) {
        appWidgetManager.updateAppWidget(appWidgetId, DhikirWidgetRenderer.render(context, appWidgetId))
        appWidgetManager.notifyAppWidgetViewDataChanged(intArrayOf(appWidgetId), R.id.list_dhikir_items)
    }

    companion object {
        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, DhikirWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            ids.forEach { widgetId ->
                manager.updateAppWidget(
                    widgetId,
                    DhikirWidgetRenderer.render(context, widgetId)
                )
            }
            manager.notifyAppWidgetViewDataChanged(ids, R.id.list_dhikir_items)
        }
    }
}
