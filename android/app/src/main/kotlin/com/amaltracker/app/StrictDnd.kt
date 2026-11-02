package com.amaltracker.app

import android.app.NotificationManager
import android.content.Context
import android.os.Build

/**
 * Do Not Disturb for the locks (phase 5c): while a lock that asks for it
 * runs, the phone goes to "priority only" (alarms still ring); when none
 * runs, the earlier mode comes back, unless the user changed it meanwhile.
 * Needs the separate "Do Not Disturb access" permission; without it nothing
 * happens.
 */
object StrictDnd {
    private const val PREFS = "iam_strict_dnd"
    private const val KEY_APPLIED = "applied"
    private const val KEY_PREVIOUS = "previous"

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun hasAccess(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        return manager?.isNotificationPolicyAccessGranted == true
    }

    /** Turns DND on or back off for the locks; only acts on a change. */
    fun update(context: Context, wanted: Boolean) {
        val p = prefs(context)
        val applied = p.getBoolean(KEY_APPLIED, false)
        if (wanted == applied) return
        // Turning off with nothing applied never touches system services.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        if (!manager.isNotificationPolicyAccessGranted) {
            if (!wanted) p.edit().putBoolean(KEY_APPLIED, false).apply()
            return
        }
        val current = manager.currentInterruptionFilter
        when (StrictDndPolicy.decide(wanted, applied, current, p.getInt(KEY_PREVIOUS, -1))) {
            is StrictDndPolicy.Action.TurnOn -> {
                runCatching { manager.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_PRIORITY) }
                p.edit().putBoolean(KEY_APPLIED, true).putInt(KEY_PREVIOUS, current).apply()
            }
            is StrictDndPolicy.Action.Restore -> {
                val previous = p.getInt(KEY_PREVIOUS, NotificationManager.INTERRUPTION_FILTER_ALL)
                runCatching { manager.setInterruptionFilter(previous) }
                p.edit().putBoolean(KEY_APPLIED, false).apply()
            }
            is StrictDndPolicy.Action.Forget -> p.edit().putBoolean(KEY_APPLIED, false).apply()
            is StrictDndPolicy.Action.None -> Unit
        }
    }

    /** Sign-out / no lock any more: give the earlier mode back if we set DND. */
    fun release(context: Context) {
        if (!prefs(context).getBoolean(KEY_APPLIED, false)) return
        update(context, wanted = false)
    }
}

/** The pure decision (filters as NotificationManager.INTERRUPTION_FILTER_*). */
object StrictDndPolicy {
    const val FILTER_ALL = 1
    const val FILTER_PRIORITY = 2

    sealed interface Action {
        data object TurnOn : Action
        data object Restore : Action
        data object Forget : Action
        data object None : Action
    }

    fun decide(wanted: Boolean, applied: Boolean, current: Int, previous: Int): Action = when {
        wanted && !applied ->
            // DND already on by the user: leave it, nothing to give back later.
            if (current != FILTER_ALL) Action.None else Action.TurnOn
        !wanted && applied ->
            // Changed by the user meanwhile: keep theirs.
            if (current == FILTER_PRIORITY && previous > 0) Action.Restore else Action.Forget
        else -> Action.None
    }
}
