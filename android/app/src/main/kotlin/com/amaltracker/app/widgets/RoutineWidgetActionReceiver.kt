package com.amaltracker.app.widgets

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import com.amaltracker.app.MainActivity

/** Taps on the routine widget: tick an amal, +1 a dhikr, undo, or open a page. */
class RoutineWidgetActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION) return
        val id = intent.getStringExtra(EXTRA_ID) ?: ""
        // The row's routine time and, for a time carried over past
        // midnight, its day (routine review #7 and #9).
        val slot = intent.getStringExtra(EXTRA_SLOT) ?: ""
        val rowDate = intent.getStringExtra(EXTRA_DATE_ISO) ?: ""
        when (intent.getStringExtra(EXTRA_OP)) {
            OP_AMAL -> if (RoutineWidgetDataStore.markAmalDone(context, id, slot, rowDate)) afterMark(context)
            OP_DHIKR -> if (RoutineWidgetDataStore.incrementDhikr(context, id, slot, rowDate)) afterMark(context)
            OP_PRAYER -> {
                val prayerKey = intent.getStringExtra(EXTRA_PRAYER_KEY) ?: return
                val partType = intent.getStringExtra(EXTRA_PART_TYPE) ?: return
                val marked = RoutineWidgetDataStore.markPrayerPart(
                    context,
                    prayerKey,
                    id,
                    partType,
                    intent.getStringExtra(EXTRA_DATE_ISO),
                    intent.getStringExtra(EXTRA_TITLE) ?: ""
                )
                if (marked) afterMark(context)
            }
            OP_NOOP -> Unit
            OP_UNDO -> {
                RoutineWidgetDataStore.undo(context)
                refreshAll(context)
            }
            OP_REFRESH -> RoutineWidgetProvider.updateAll(context)
            OP_OPEN -> context.startActivity(
                Intent(context, MainActivity::class.java).apply {
                    action = "es.antonborri.home_widget.action.LAUNCH"
                    data = Uri.parse("homeWidget://${if (id == "prayer") "prayer" else "routines"}")
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                }
            )
        }
    }

    /**
     * Redraw now. No undo bar any more (user, 2026-11-18): it covered the
     * rows for 4 s, so the next "+" did nothing.
     */
    private fun afterMark(context: Context) {
        refreshAll(context)
    }

    /** The routine widget and the amal / dhikir widgets show the same marks. */
    private fun refreshAll(context: Context) {
        RoutineWidgetProvider.updateAll(context)
        DailyAmalWidgetProvider.updateAll(context)
        DhikirWidgetProvider.updateAll(context)
        CurrentPrayerWidgetProvider.updateAll(context)
    }

    companion object {
        const val ACTION = "com.amaltracker.app.widget.ROUTINE_ACTION"
        const val EXTRA_OP = "routine_op"
        const val EXTRA_ID = "routine_id"
        const val EXTRA_PRAYER_KEY = "routine_prayer_key"
        const val EXTRA_PART_TYPE = "routine_part_type"
        const val EXTRA_DATE_ISO = "routine_date_iso"
        const val EXTRA_TITLE = "routine_title"
        const val EXTRA_SLOT = "routine_slot"
        const val OP_PRAYER = "prayer"
        const val OP_NOOP = "noop"
        const val OP_AMAL = "amal"
        const val OP_DHIKR = "dhikr"
        const val OP_UNDO = "undo"
        const val OP_OPEN = "open"
        const val OP_REFRESH = "refresh"
    }
}
