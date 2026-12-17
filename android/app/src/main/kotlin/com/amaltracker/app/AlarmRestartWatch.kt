package com.amaltracker.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

/**
 * Brings a strict (guarded) mission alarm back when the app is killed while
 * it rings, and starts recovered alarms after boot on Android 15+.
 *
 * - Watch: while a guarded mission rings, an exact alarm looks every
 *   [AlarmGuardPolicy.RESTART_WATCH_MILLIS]. If the alarm's service is gone
 *   (Samsung "Stop" in Recents > "active in background", swipe-kill, low
 *   memory) it starts the same occurrence again; the mission session is
 *   kept, so the service restores it (RESTORED_SAME_OCCURRENCE). Android
 *   keeps an app's alarms after that Stop button; a real Force stop from
 *   App info clears them, which no app can prevent.
 * - Boot start: Android 15+ refuses a mediaPlayback service started from a
 *   BOOT_COMPLETED receiver, so boot recovery starts the alarm a few seconds
 *   later from this exact alarm instead.
 */
object AlarmRestartWatch {
    private const val TAG = "AlarmRestartWatch"
    const val ACTION_WATCH = "com.amaltracker.app.ACTION_ALARM_RESTART_WATCH"
    const val ACTION_BOOT_START = "com.amaltracker.app.ACTION_ALARM_BOOT_START"
    const val EXTRA_RULE_ID = "restartRuleId"
    const val EXTRA_OCCURRENCE_ID = "restartOccurrenceId"
    const val BOOT_START_DELAY_MILLIS = 3_000L
    private const val WATCH_REQUEST_CODE = 20261217
    private const val BOOT_REQUEST_CODE = 20261218

    /** Starts (or moves on) the watch for a guarded mission that rings now. */
    fun watch(context: Context, ruleId: String, occurrenceId: String) {
        if (!AlarmGuardSettings.isEnabled(context)) return
        val intent = Intent(context, AlarmRestartReceiver::class.java).apply {
            action = ACTION_WATCH
            putExtra(EXTRA_RULE_ID, ruleId)
            putExtra(EXTRA_OCCURRENCE_ID, occurrenceId)
        }
        setExact(context, WATCH_REQUEST_CODE, intent, AlarmGuardPolicy.RESTART_WATCH_MILLIS)
    }

    fun cancelWatch(context: Context) {
        val intent = Intent(context, AlarmRestartReceiver::class.java).apply { action = ACTION_WATCH }
        val pending = PendingIntent.getBroadcast(
            context,
            WATCH_REQUEST_CODE,
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        ) ?: return
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
        alarmManager?.cancel(pending)
        pending.cancel()
    }

    /** Starts the alarm service for [payload] after [delayMillis] (boot). */
    fun scheduleStart(context: Context, payload: StrongAlarmPayload, delayMillis: Long) {
        val intent = Intent(context, AlarmRestartReceiver::class.java).apply {
            action = ACTION_BOOT_START
            putExtra(EXTRA_RULE_ID, payload.ruleId)
            putExtra(EXTRA_OCCURRENCE_ID, payload.occurrenceId)
        }
        setExact(context, BOOT_REQUEST_CODE, intent, delayMillis)
    }

    private fun setExact(context: Context, requestCode: Int, intent: Intent, delayMillis: Long) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val pending = PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val at = System.currentTimeMillis() + delayMillis
        try {
            // An exact alarm may start a foreground service from the
            // background; an inexact one may not.
            val canExact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarmManager.canScheduleExactAlarms()
            if (canExact) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
            } else {
                Log.w(TAG, "Exact alarms not allowed; restart may come late and may not start the service")
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Could not schedule the restart alarm", e)
        }
    }

    internal fun startAlarmService(context: Context, payload: StrongAlarmPayload): Boolean {
        val intent = Intent(context, AlarmForegroundService::class.java)
        payload.toIntentExtras(intent)
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
            true
        } catch (e: Exception) {
            Log.e(TAG, "Could not start the alarm service", e)
            false
        }
    }
}

class AlarmRestartReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (NativeAlarmScheduler.isAccountLogoutPending(context)) return
        val ruleId = intent.getStringExtra(AlarmRestartWatch.EXTRA_RULE_ID) ?: return
        val occurrenceId = intent.getStringExtra(AlarmRestartWatch.EXTRA_OCCURRENCE_ID) ?: return
        val payload = NativeAlarmScheduler.loadStrongAlarmPayload(context, ruleId, occurrenceId)
        val occurrenceTerminal = TerminalOccurrenceLedger.create(context).isTerminal(ruleId, occurrenceId)

        when (intent.action) {
            AlarmRestartWatch.ACTION_BOOT_START -> {
                if (payload == null || occurrenceTerminal) return
                if (AlarmForegroundService.activeInstance != null) return
                Log.i(TAG, "Starting recovered alarm [$ruleId/$occurrenceId] after boot")
                AlarmRestartWatch.startAlarmService(context, payload)
            }
            AlarmRestartWatch.ACTION_WATCH -> {
                val session = try {
                    AlarmMissionSessionStore.create(context).readSession()
                } catch (e: Exception) {
                    null
                }
                val decision = AlarmGuardPolicy.restartDecision(
                    enabled = AlarmGuardSettings.isEnabled(context),
                    sessionMatches = session != null &&
                        session.ruleId == ruleId &&
                        session.occurrenceId == occurrenceId,
                    missionRequired = session?.missionRequired == true,
                    terminal = session?.state?.isTerminal() != false,
                    occurrenceTerminal = occurrenceTerminal,
                    hasAlarmData = payload != null,
                    sessionCreatedAtMillis = session?.createdAtMillis ?: 0L,
                    serviceAlive = AlarmForegroundService.activeInstance != null,
                    nowMillis = System.currentTimeMillis()
                )
                when (decision) {
                    AlarmGuardPolicy.RestartDecision.STOP -> AlarmRestartWatch.cancelWatch(context)
                    AlarmGuardPolicy.RestartDecision.KEEP_WATCHING ->
                        AlarmRestartWatch.watch(context, ruleId, occurrenceId)
                    AlarmGuardPolicy.RestartDecision.RESTART -> {
                        Log.i(TAG, "Alarm [$ruleId/$occurrenceId] was killed mid-mission; starting it again")
                        if (payload != null) AlarmRestartWatch.startAlarmService(context, payload)
                        AlarmRestartWatch.watch(context, ruleId, occurrenceId)
                    }
                }
            }
        }
    }

    companion object {
        private const val TAG = "AlarmRestartReceiver"
    }
}
