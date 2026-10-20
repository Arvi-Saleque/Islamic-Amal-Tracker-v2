package com.amaltracker.app

import android.content.Context

/**
 * User choice for full-screen reminders, read natively when a reminder fires.
 *
 * - wakeScreen = true: the screen turns on and the reminder shows over the
 *   lock screen (like Samsung Reminder's "Medium").
 * - wakeScreen = false: the screen stays off; the reminder is waiting over the
 *   lock screen the next time the user turns the screen on.
 */
object FullScreenReminderSettings {
    private const val PREFS_NAME = "iam_fullscreen_reminder_settings"
    private const val KEY_WAKE_SCREEN = "wake_screen"
    const val DEFAULT_WAKE_SCREEN = true

    fun wakeScreen(context: Context): Boolean =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getBoolean(KEY_WAKE_SCREEN, DEFAULT_WAKE_SCREEN)

    fun setWakeScreen(context: Context, value: Boolean): Boolean =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(KEY_WAKE_SCREEN, value)
            .commit()
}
