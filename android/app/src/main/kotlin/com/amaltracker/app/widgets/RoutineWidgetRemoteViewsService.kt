package com.amaltracker.app.widgets

import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import com.amaltracker.app.R

class RoutineWidgetRemoteViewsService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory =
        RoutineRemoteViewsFactory(applicationContext)
}

/** The rows of the routine widget's list (and the red "now" line). */
class RoutineRemoteViewsFactory(private val context: Context) : RemoteViewsService.RemoteViewsFactory {
    private var rows: List<RoutineDisplayRow> = emptyList()
    private var nowLabel = ""
    private var primary = Color.DKGRAY
    private var secondary = Color.GRAY
    private var accent = Color.rgb(228, 176, 7)
    private var prayerColor = Color.rgb(228, 176, 7)

    override fun onCreate() = load()
    override fun onDataSetChanged() = load()
    override fun onDestroy() {
        rows = emptyList()
    }

    override fun getCount(): Int = rows.size
    override fun getLoadingView(): RemoteViews? = null
    override fun getViewTypeCount(): Int = 1
    override fun getItemId(position: Int): Long {
        val entry = rows.getOrNull(position) ?: return position.toLong()
        val row = entry.row ?: return -1L
        return "${row.optString("kind")}:${row.optString("id")}:${row.optString("slot")}:${row.optString("dateIso")}:$position".hashCode().toLong()
    }

    override fun hasStableIds(): Boolean = false

    override fun getViewAt(position: Int): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_routine_row)
        val entry = rows.getOrNull(position) ?: return views
        if (entry.isNow) {
            views.setViewVisibility(R.id.routine_now_container, View.VISIBLE)
            views.setViewVisibility(R.id.routine_row_card, View.GONE)
            views.setTextViewText(R.id.tv_routine_now_label, nowLabel)
            return views
        }
        val row = entry.row ?: return views
        views.setViewVisibility(R.id.routine_now_container, View.GONE)
        views.setViewVisibility(R.id.routine_row_card, View.VISIBLE)
        val kind = row.optString("kind")
        val id = row.optString("id")
        val slot = row.optString("slot")
        val rowDate = row.optString("dateIso")
        val state = row.optString("state")
        val done = state == "done"

        views.setTextViewText(R.id.tv_routine_row_time, row.optString("timeLabel"))
        views.setTextColor(R.id.tv_routine_row_time, if (kind == "prayer") prayerColor else accent)
        views.setTextViewText(R.id.tv_routine_row_title, row.optString("title"))
        views.setTextColor(R.id.tv_routine_row_title, if (kind == "amal" || kind == "dhikr") secondary else primary)
        val stateLabel = row.optString("stateLabel")
        views.setViewVisibility(R.id.tv_routine_row_state, if (stateLabel.isBlank()) View.GONE else View.VISIBLE)
        views.setTextViewText(R.id.tv_routine_row_state, stateLabel)
        val chipColor = when (state) {
            "missed" -> Color.rgb(210, 75, 58)
            else -> accent
        }
        views.setTextColor(R.id.tv_routine_row_state, chipColor)
        WidgetThemeUtils.applyViewBackgroundTint(views, R.id.tv_routine_row_state, WidgetThemeUtils.withAlpha(chipColor, 0x22))
        val count = row.optString("countLabel")
        views.setViewVisibility(R.id.tv_routine_row_count, if (count.isBlank()) View.GONE else View.VISIBLE)
        views.setTextViewText(R.id.tv_routine_row_count, count)
        views.setTextColor(R.id.tv_routine_row_count, secondary)

        // Prayer and time rows are tinted more strongly than their items.
        val cardAlpha = if (kind == "amal" || kind == "dhikr") 0x10 else 0x1C
        WidgetThemeUtils.applyViewBackgroundTint(
            views,
            R.id.routine_row_card,
            WidgetThemeUtils.withAlpha(if (kind == "prayer") prayerColor else accent, cardAlpha)
        )

        // The action at the end: amal circle / tick, dhikr "+".
        views.setViewVisibility(R.id.iv_routine_row_circle, View.GONE)
        views.setViewVisibility(R.id.tv_routine_row_done, View.GONE)
        views.setViewVisibility(R.id.routine_row_plus, View.GONE)
        views.setViewVisibility(R.id.routine_row_action, if (kind == "amal" || kind == "dhikr") View.VISIBLE else View.GONE)
        when (kind) {
            "amal" -> if (done) {
                views.setViewVisibility(R.id.tv_routine_row_done, View.VISIBLE)
                views.setTextColor(R.id.tv_routine_row_done, accent)
            } else {
                views.setViewVisibility(R.id.iv_routine_row_circle, View.VISIBLE)
                views.setInt(R.id.iv_routine_row_circle, "setColorFilter", accent)
                views.setOnClickFillInIntent(R.id.routine_row_action, fill(RoutineWidgetActionReceiver.OP_AMAL, id, slot, rowDate))
            }
            "dhikr" -> if (done) {
                views.setViewVisibility(R.id.tv_routine_row_done, View.VISIBLE)
                views.setTextColor(R.id.tv_routine_row_done, accent)
            } else {
                views.setViewVisibility(R.id.routine_row_plus, View.VISIBLE)
                views.setInt(R.id.iv_routine_row_plus, "setColorFilter", accent)
                WidgetThemeUtils.applyViewBackgroundTint(views, R.id.routine_row_plus, WidgetThemeUtils.withAlpha(accent, 0x2E))
                views.setOnClickFillInIntent(R.id.routine_row_action, fill(RoutineWidgetActionReceiver.OP_DHIKR, id, slot, rowDate))
            }
        }
        // The rest of the row opens the prayer page (prayers) or the routine page.
        views.setOnClickFillInIntent(
            R.id.routine_row_card,
            fill(RoutineWidgetActionReceiver.OP_OPEN, if (kind == "prayer") "prayer" else "routines")
        )
        return views
    }

    private fun fill(op: String, id: String, slot: String = "", rowDate: String = "") = Intent().apply {
        putExtra(RoutineWidgetActionReceiver.EXTRA_OP, op)
        putExtra(RoutineWidgetActionReceiver.EXTRA_ID, id)
        putExtra(RoutineWidgetActionReceiver.EXTRA_SLOT, slot)
        putExtra(RoutineWidgetActionReceiver.EXTRA_DATE_ISO, rowDate)
    }

    private fun load() {
        val snapshot = RoutineWidgetDataStore.readCurrentSnapshot(context)
        if (snapshot == null) {
            rows = emptyList()
            return
        }
        val prayer = PrayerWidgetDataStore.resolveSnapshot(context)
        RoutineWidgetRows.withPrayerMarks(
            snapshot,
            RoutineWidgetRows.fardStatuses(prayer, snapshot.optString("snapshotDateIso")),
            RoutineWidgetRenderer.localizedContext(context, snapshot.optString("localeCode"))
                .getString(R.string.routine_widget_jamaah)
        )
        rows = RoutineWidgetRows.displayRows(snapshot, RoutineWidgetRenderer.nowMinute())
        nowLabel = snapshot.optString("nowLabel")
        primary = WidgetThemeUtils.parseColor(snapshot.optString("primaryTextColor"), primary)
        secondary = WidgetThemeUtils.parseColor(snapshot.optString("secondaryTextColor"), secondary)
        accent = WidgetThemeUtils.parseColor(snapshot.optString("accentColor"), accent)
        prayerColor = WidgetThemeUtils.parseColor(snapshot.optString("prayerColor"), prayerColor)
    }
}
