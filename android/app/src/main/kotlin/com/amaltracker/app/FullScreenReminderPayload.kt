package com.amaltracker.app

import android.content.Intent

data class FullScreenReminderPayload(
    val ruleId: String,
    val occurrenceId: String,
    val notificationId: Int,
    val title: String,
    val body: String,
    val triggerAtMillis: Long,
    val payload: String,
    val deliveryMode: String,
    val dismissLabel: String,
    val snoozeLabel: String,
    val openLabel: String,
    val snoozeMinutes: Int = 10,
    val isReliabilityTest: Boolean = false,
    /** In-app preview: same screen, buttons only close it, nothing recorded. */
    val isPreview: Boolean = false,
    /** End of the prayer window to count down to; 0 = no countdown. */
    val windowEndMillis: Long = 0L,
    /**
     * The app's language ("bn"/"en") for the screen's own texts, which can
     * differ from the phone's; blank = the phone's language.
     */
    val localeCode: String = ""
) {
    val hasCountdown: Boolean get() = windowEndMillis > triggerAtMillis

    val isSilent: Boolean get() = deliveryMode == SILENT_MODE

    fun isValid(): Boolean =
        ruleId.isNotBlank() &&
            occurrenceId.isNotBlank() &&
            notificationId > 0 &&
            triggerAtMillis > 0L &&
            deliveryMode in SUPPORTED_MODES

    fun toIntentExtras(intent: Intent) {
        intent.putExtra(EXTRA_RULE_ID, ruleId)
        intent.putExtra(EXTRA_OCCURRENCE_ID, occurrenceId)
        intent.putExtra(EXTRA_NOTIFICATION_ID, notificationId)
        intent.putExtra(EXTRA_TITLE, title)
        intent.putExtra(EXTRA_BODY, body)
        intent.putExtra(EXTRA_TRIGGER_AT_MILLIS, triggerAtMillis)
        intent.putExtra(EXTRA_PAYLOAD, payload)
        intent.putExtra(EXTRA_DELIVERY_MODE, deliveryMode)
        intent.putExtra(EXTRA_DISMISS_LABEL, dismissLabel)
        intent.putExtra(EXTRA_SNOOZE_LABEL, snoozeLabel)
        intent.putExtra(EXTRA_OPEN_LABEL, openLabel)
        intent.putExtra(EXTRA_SNOOZE_MINUTES, snoozeMinutes)
        intent.putExtra(EXTRA_IS_RELIABILITY_TEST, isReliabilityTest)
        intent.putExtra(EXTRA_IS_PREVIEW, isPreview)
        intent.putExtra(EXTRA_WINDOW_END_MILLIS, windowEndMillis)
        intent.putExtra(EXTRA_LOCALE_CODE, localeCode)
        intent.putExtra("isStrongAlarm", false)
    }

    companion object {
        const val SILENT_MODE = "silent_full_screen"
        const val GENTLE_MODE = "gentle_full_screen"
        val SUPPORTED_MODES = setOf(SILENT_MODE, GENTLE_MODE)

        const val EXTRA_RULE_ID = "ruleId"
        const val EXTRA_OCCURRENCE_ID = "occurrenceId"
        const val EXTRA_NOTIFICATION_ID = "notificationId"
        const val EXTRA_TITLE = "title"
        const val EXTRA_BODY = "body"
        const val EXTRA_TRIGGER_AT_MILLIS = "triggerAtMillis"
        const val EXTRA_PAYLOAD = "payload"
        const val EXTRA_DELIVERY_MODE = "deliveryMode"
        const val EXTRA_DISMISS_LABEL = "dismissLabel"
        const val EXTRA_SNOOZE_LABEL = "snoozeLabel"
        const val EXTRA_OPEN_LABEL = "openLabel"
        const val EXTRA_SNOOZE_MINUTES = "snoozeMinutes"
        const val EXTRA_IS_RELIABILITY_TEST = "isReliabilityTest"
        const val EXTRA_IS_PREVIEW = "isFullScreenPreview"
        const val EXTRA_WINDOW_END_MILLIS = "windowEndMillis"
        const val EXTRA_LOCALE_CODE = "localeCode"

        fun fromIntent(intent: Intent): FullScreenReminderPayload {
            return FullScreenReminderPayload(
                ruleId = intent.getStringExtra(EXTRA_RULE_ID) ?: "",
                occurrenceId = intent.getStringExtra(EXTRA_OCCURRENCE_ID) ?: "",
                notificationId = intent.getIntExtra(EXTRA_NOTIFICATION_ID, 0),
                title = intent.getStringExtra(EXTRA_TITLE) ?: "",
                body = intent.getStringExtra(EXTRA_BODY) ?: "",
                triggerAtMillis = intent.getLongExtra(EXTRA_TRIGGER_AT_MILLIS, 0L),
                payload = intent.getStringExtra(EXTRA_PAYLOAD) ?: "",
                deliveryMode = intent.getStringExtra(EXTRA_DELIVERY_MODE) ?: "",
                dismissLabel = intent.getStringExtra(EXTRA_DISMISS_LABEL) ?: "",
                snoozeLabel = intent.getStringExtra(EXTRA_SNOOZE_LABEL) ?: "",
                openLabel = intent.getStringExtra(EXTRA_OPEN_LABEL) ?: "",
                snoozeMinutes = intent.getIntExtra(EXTRA_SNOOZE_MINUTES, 10)
                    .coerceAtLeast(1),
                isReliabilityTest = intent.getBooleanExtra(
                    EXTRA_IS_RELIABILITY_TEST,
                    false
                ),
                isPreview = intent.getBooleanExtra(EXTRA_IS_PREVIEW, false),
                windowEndMillis = intent.getLongExtra(EXTRA_WINDOW_END_MILLIS, 0L),
                localeCode = intent.getStringExtra(EXTRA_LOCALE_CODE) ?: ""
            )
        }
    }
}
