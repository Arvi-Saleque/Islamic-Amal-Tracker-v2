package com.amaltracker.app.widgets

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import java.time.LocalDate
import java.time.OffsetDateTime

class DailyAmalWidgetActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_MARK_DAILY_AMAL_DONE) return
        if (intent.getBooleanExtra(EXTRA_OPEN_AMAL, false)) {
            context.startActivity(
                Intent(context, com.amaltracker.app.MainActivity::class.java).apply {
                    // home_widget only reports this action to Dart (which then
                    // goes to /amal); ACTION_VIEW just opened the app.
                    action = "es.antonborri.home_widget.action.LAUNCH"
                    data = android.net.Uri.parse("homeWidget://amal")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                }
            )
            return
        }

        val trackerItemId = intent.getStringExtra(EXTRA_TRACKER_ITEM_ID) ?: return
        if (!DailyAmalWidgetDataStore.isItemPending(context, trackerItemId)) return

        val event = AmalWidgetActionEvent(
            id = generateWidgetEventId(),
            type = "mark_daily_amal_done",
            trackerItemId = trackerItemId,
            dateIso = LocalDate.now().toString(),
            createdAtIso = OffsetDateTime.now().toString()
        )

        DailyAmalWidgetDataStore.appendPendingAction(context, event)
        DailyAmalWidgetDataStore.optimisticallyMarkItemDone(context, trackerItemId)
        DailyAmalWidgetProvider.updateAll(context)
    }

    private fun generateWidgetEventId(): String {
        return "amal_widget_${System.currentTimeMillis()}"
    }

    companion object {
        const val ACTION_MARK_DAILY_AMAL_DONE =
            "com.amaltracker.app.widget.ACTION_MARK_DAILY_AMAL_DONE"
        const val EXTRA_TRACKER_ITEM_ID = "extra_tracker_item_id"
        const val EXTRA_OPEN_AMAL = "extra_open_amal"
    }
}
