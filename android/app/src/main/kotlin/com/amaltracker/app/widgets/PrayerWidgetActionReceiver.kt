package com.amaltracker.app.widgets

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import java.time.LocalDate
import java.time.OffsetDateTime

class PrayerWidgetActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_MARK_PRAYER_PART -> handleMarkPart(context, intent)
            ACTION_UNDO_LAST_PRAYER_WIDGET_ACTION -> handleUndo(context)
        }
    }

    private fun handleMarkPart(context: Context, intent: Intent) {
        val prayerKey = intent.getStringExtra(EXTRA_PRAYER_KEY) ?: return
        val partId = intent.getStringExtra(EXTRA_PART_ID) ?: return
        val partType = intent.getStringExtra(EXTRA_PART_TYPE) ?: return
        if (!markPart(context, prayerKey, partId, partType, intent.getStringExtra(EXTRA_DATE_ISO))) return
        // The wide prayer widget shows an undo bar for its own marks.
        val undoTitle = intent.getStringExtra(PrayerWidgetLargeRenderer.EXTRA_UNDO_TITLE)
        undoTitle?.let { PrayerWidgetLargeRenderer.saveUndo(context, it) }
        CurrentPrayerWidgetProvider.updateAll(context)
        RoutineWidgetProvider.updateAll(context)
        // Hide the undo bar right when it ends.
        if (undoTitle != null) {
            runAfter(PrayerWidgetLargeRenderer.UNDO_WINDOW_MS + 150L) { CurrentPrayerWidgetProvider.updateAll(context) }
        }
    }

    private fun handleUndo(context: Context) {
        undoLast(context)
        PrayerWidgetLargeRenderer.clearUndo(context)
        CurrentPrayerWidgetProvider.updateAll(context)
        RoutineWidgetProvider.updateAll(context)
    }

    companion object {
        /**
         * Queues a prayer part mark for the app and shows it at once. Shared
         * by the prayer widget and the routine widget (W5). False when the
         * part is already marked.
         */
        fun markPart(context: Context, prayerKey: String, partId: String, partType: String, dateIso: String?): Boolean {
            if (PrayerWidgetDataStore.isPartCompleted(context, partId)) return false
            val event = WidgetActionEvent(
                id = generateWidgetEventId(),
                type = "mark_prayer_part",
                prayerKey = prayerKey,
                partId = partId,
                partType = partType,
                // The prayer day the tapped part belongs to (yesterday's Isha can
                // still be marked after midnight); older widgets send no date.
                dateIso = dateIso ?: LocalDate.now().toString(),
                createdAtIso = OffsetDateTime.now().toString()
            )
            PrayerWidgetDataStore.appendPendingAction(context, event)
            PrayerWidgetDataStore.optimisticallyMarkPartCompleted(context, partId, partType)
            return true
        }

        /** Takes back the last prayer widget mark (restores the snapshot, queues the undo). */
        fun undoLast(context: Context) {
            PrayerWidgetDataStore.restoreLastOptimisticSnapshot(context)
            val event = WidgetActionEvent(
                id = generateWidgetEventId(),
                type = "undo_last_prayer_widget_action",
                prayerKey = null,
                partId = null,
                partType = null,
                dateIso = LocalDate.now().toString(),
                createdAtIso = OffsetDateTime.now().toString()
            )
            PrayerWidgetDataStore.appendPendingAction(context, event)
        }

        private fun generateWidgetEventId(): String {
            return "widget_${System.currentTimeMillis()}"
        }

        const val ACTION_MARK_PRAYER_PART = "com.amaltracker.app.widget.ACTION_MARK_PRAYER_PART"
        const val ACTION_NO_OP = "com.amaltracker.app.widget.ACTION_NO_OP"
        const val ACTION_UNDO_LAST_PRAYER_WIDGET_ACTION =
            "com.amaltracker.app.widget.ACTION_UNDO_LAST_PRAYER_WIDGET_ACTION"
        const val EXTRA_PRAYER_KEY = "extra_prayer_key"
        const val EXTRA_PART_ID = "extra_part_id"
        const val EXTRA_PART_TYPE = "extra_part_type"
        const val EXTRA_DATE_ISO = "extra_date_iso"
    }
}
