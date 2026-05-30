package com.amaltracker.app.widgets

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import java.time.OffsetDateTime

class DhikirWidgetActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_INCREMENT_DHIKIR_COUNT) return

        val trackerItemId = intent.getStringExtra(EXTRA_TRACKER_ITEM_ID) ?: return
        val dateIso = intent.getStringExtra(EXTRA_DATE_ISO) ?: return

        val event = AmalWidgetActionEvent(
            id = generateWidgetEventId(),
            type = "increment_dhikir_count",
            trackerItemId = trackerItemId,
            dateIso = dateIso,
            createdAtIso = OffsetDateTime.now().toString()
        )

        DhikirWidgetDataStore.appendPendingAction(context, event)
        DhikirWidgetDataStore.optimisticallyIncrementCount(context, trackerItemId)
        DhikirWidgetProvider.updateAll(context)
    }

    private fun generateWidgetEventId(): String {
        return "dhikir_widget_${System.currentTimeMillis()}"
    }

    companion object {
        const val ACTION_INCREMENT_DHIKIR_COUNT = "increment_dhikir_count"
        const val EXTRA_TRACKER_ITEM_ID = "trackerItemId"
        const val EXTRA_DATE_ISO = "dateIso"
    }
}
