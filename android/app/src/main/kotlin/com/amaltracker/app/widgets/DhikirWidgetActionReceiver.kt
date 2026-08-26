package com.amaltracker.app.widgets

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import java.time.LocalDate
import java.time.OffsetDateTime

class DhikirWidgetActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_INCREMENT_DHIKIR_COUNT) return

        val trackerItemId = intent.getStringExtra(EXTRA_TRACKER_ITEM_ID) ?: return
        val actionExtra = intent.getStringExtra("action")

        if (actionExtra == "OPEN_DHIKIR_INPUT") {
            val mainIntent = Intent(context, com.amaltracker.app.MainActivity::class.java).apply {
                action = "es.antonborri.home_widget.action.LAUNCH"
                data = android.net.Uri.parse("homeWidget://dhikir/input?id=$trackerItemId")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            }
            context.startActivity(mainIntent)
            return
        }

        if (!DhikirWidgetDataStore.isSnapshotCurrent(context)) return

        val dateIso = intent.getStringExtra(EXTRA_DATE_ISO) ?: return
        if (dateIso.substringBefore('T') != LocalDate.now().toString()) return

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
