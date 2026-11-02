package com.amaltracker.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.widget.Toast
import com.amaltracker.app.widgets.AmalWidgetActionEvent
import com.amaltracker.app.widgets.DhikirWidgetDataStore
import com.amaltracker.app.widgets.DhikirWidgetProvider
import java.time.LocalDate
import java.time.OffsetDateTime

/** Fires Durood/Istighfar reminders and handles their notification buttons. */
class DhikrIntervalReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_FIRE -> fire(context, intent)
            ACTION_DONE -> done(context, intent)
            ACTION_NOT_TODAY -> notToday(context, intent)
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            ACTION_EXACT_ALARM_PERMISSION_CHANGED -> DhikrIntervalScheduler.reschedule(context)
        }
    }

    private fun fire(context: Context, intent: Intent) {
        val triggerAt = intent.getLongExtra(EXTRA_TRIGGER_AT, 0L)
        val preview = intent.getBooleanExtra(EXTRA_PREVIEW, false)
        try {
            if (NativeAlarmScheduler.isAccountLogoutPending(context)) return
            val config = DhikrIntervalScheduler.config(context) ?: return
            val windowDate = windowDateOf(intent) ?: LocalDate.now()
            val kinds = intent.getStringExtra(EXTRA_KINDS).orEmpty()
                .split(",")
                .mapNotNull { DhikrIntervalKind.fromId(it) }
                .filter { kind ->
                    preview || (
                        config.rule(kind)?.enabled == true &&
                            DhikrIntervalScheduler.pausedDate(context, kind) != windowDate
                        )
                }
            val late = triggerAt > 0L &&
                System.currentTimeMillis() - triggerAt > DhikrIntervalScheduler.MAX_LATE_MILLIS
            if (kinds.isNotEmpty() && !late) {
                DhikrIntervalScheduler.postNotification(
                    context,
                    config,
                    kinds,
                    windowDate,
                    preview = preview
                )
                DhikrIntervalActivity.refreshIfShowing()
            }
        } finally {
            // A preview leaves the real schedule alone.
            if (!preview) {
                DhikrIntervalScheduler.reschedule(context, notBeforeMillis = triggerAt + 1_000L)
            }
        }
    }

    private fun done(context: Context, intent: Intent) {
        // A preview's button only closes it: nothing is added to the tracker.
        if (intent.getBooleanExtra(EXTRA_PREVIEW, false)) {
            DhikrIntervalScheduler.cancelPreview(context)
            return
        }
        val kind = DhikrIntervalKind.fromId(intent.getStringExtra(EXTRA_KIND)) ?: return
        val config = DhikrIntervalScheduler.config(context) ?: return
        val rule = config.rule(kind) ?: return
        val trackerItemId = rule.trackerItemId ?: return
        val now = OffsetDateTime.now()
        // Applied to the tracker by the app on its next start/resume, like a
        // Dhikir widget tap (WidgetActionSyncService).
        DhikirWidgetDataStore.appendPendingAction(
            context,
            AmalWidgetActionEvent(
                id = "dhikr_reminder_${kind.id}_${System.currentTimeMillis()}",
                type = "increment_dhikir_count",
                trackerItemId = trackerItemId,
                dateIso = LocalDate.now().toString(),
                createdAtIso = now.toString(),
                source = "android_dhikr_reminder",
                amount = rule.countPerTap
            )
        )
        // The Dhikir widget shows the new count right away, like a widget tap.
        DhikirWidgetDataStore.optimisticallyIncrementCount(context, trackerItemId, rule.countPerTap)
        DhikirWidgetProvider.updateAll(context)
        Toast.makeText(context, config.labels.added(kind), Toast.LENGTH_SHORT).show()

        val windowDate = windowDateOf(intent) ?: DhikrIntervalScheduler.shownWindowDate(context)
        val remaining = DhikrIntervalScheduler.shownKinds(context).filter { it != kind }
        if (remaining.isEmpty() || windowDate == null) {
            DhikrIntervalScheduler.cancelNotification(context)
        } else {
            DhikrIntervalScheduler.postNotification(context, config, remaining, windowDate, alert = false)
            DhikrIntervalActivity.refreshIfShowing()
        }
    }

    private fun notToday(context: Context, intent: Intent) {
        // A preview's "Not today" only closes it: the real reminders go on.
        if (intent.getBooleanExtra(EXTRA_PREVIEW, false)) {
            DhikrIntervalScheduler.cancelPreview(context)
            return
        }
        val windowDate = windowDateOf(intent) ?: LocalDate.now()
        val kinds = DhikrIntervalScheduler.shownKinds(context)
            .ifEmpty { DhikrIntervalKind.entries.toList() }
        DhikrIntervalScheduler.pauseFor(context, kinds, windowDate)
        DhikrIntervalScheduler.cancelNotification(context)
        DhikrIntervalScheduler.reschedule(context)
    }

    private fun windowDateOf(intent: Intent): LocalDate? =
        intent.getStringExtra(EXTRA_WINDOW_DATE)?.let { runCatching { LocalDate.parse(it) }.getOrNull() }

    companion object {
        const val ACTION_FIRE = "com.amaltracker.app.DHIKR_INTERVAL_FIRE"
        const val ACTION_DONE = "com.amaltracker.app.DHIKR_INTERVAL_DONE"
        const val ACTION_NOT_TODAY = "com.amaltracker.app.DHIKR_INTERVAL_NOT_TODAY"
        private const val ACTION_EXACT_ALARM_PERMISSION_CHANGED =
            "android.app.action.SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED"
        const val EXTRA_KINDS = "kinds"
        const val EXTRA_KIND = "kind"
        const val EXTRA_WINDOW_DATE = "windowDate"
        const val EXTRA_TRIGGER_AT = "triggerAtMillis"
        const val EXTRA_PREVIEW = "preview"
    }
}
