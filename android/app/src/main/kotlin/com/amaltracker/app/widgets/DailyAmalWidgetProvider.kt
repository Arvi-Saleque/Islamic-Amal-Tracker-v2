package com.amaltracker.app.widgets

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import com.amaltracker.app.R

class DailyAmalWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        appWidgetIds.forEach { widgetId ->
            appWidgetManager.updateAppWidget(
                widgetId,
                DailyAmalWidgetRenderer.render(context, widgetId)
            )
        }
        appWidgetManager.notifyAppWidgetViewDataChanged(
            appWidgetIds,
            R.id.list_amal_widget_items
        )
    }

    companion object {
        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, DailyAmalWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            ids.forEach { widgetId ->
                manager.updateAppWidget(
                    widgetId,
                    DailyAmalWidgetRenderer.render(context, widgetId)
                )
            }
            manager.notifyAppWidgetViewDataChanged(ids, R.id.list_amal_widget_items)
        }
    }
}
