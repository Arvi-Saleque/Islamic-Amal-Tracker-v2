package com.amaltracker.app

import android.content.Intent

data class StrongAlarmPayload(
    val ruleId: String,
    val occurrenceId: String,
    val title: String,
    val body: String,
    val triggerAtMillis: Long,
    val payload: String,
    val dismissLabel: String,
    val snoozeLabel: String,
    val snoozeMinutes: Int,
    val tone: String,
    val missionRequired: Boolean,
    val missionType: String?,
    val missionTarget: Int?,
    val missionDhikrText: String?,
    val missionInactivityTimeoutSeconds: Int,
    val snoozeAllowed: Boolean,
    val maxSnoozeCount: Int
) {
    companion object {
        fun fromIntent(intent: Intent, defaultTitle: String, defaultDismiss: String, defaultSnooze: String): StrongAlarmPayload {
            val ruleId = intent.getStringExtra("ruleId") ?: ""
            // Compatibility fallback: if occurrenceId is missing, assume it's the ruleId
            val occurrenceId = intent.getStringExtra("occurrenceId") ?: ruleId
            val title = intent.getStringExtra("title") ?: defaultTitle
            val body = intent.getStringExtra("body") ?: ""
            val triggerAtMillis = intent.getLongExtra("triggerAtMillis", 0L)
            val payload = intent.getStringExtra("payload") ?: ""
            val dismissLabel = intent.getStringExtra("dismissLabel") ?: defaultDismiss
            val snoozeLabel = intent.getStringExtra("snoozeLabel") ?: defaultSnooze
            val snoozeMinutes = intent.getIntExtra("snoozeMinutes", 5).takeIf { it > 0 } ?: 5
            val tone = intent.getStringExtra("tone") ?: "default"
            
            // Mission fields with safe defaults for legacy intents
            val missionRequired = intent.getBooleanExtra("missionRequired", false)
            val missionType = intent.getStringExtra("missionType")
            val missionTarget = if (intent.hasExtra("missionTarget")) intent.getIntExtra("missionTarget", 0) else null
            val missionDhikrText = intent.getStringExtra("missionDhikrText")
            val missionInactivityTimeoutSeconds = intent.getIntExtra("missionInactivityTimeoutSeconds", 30)
            val snoozeAllowed = intent.getBooleanExtra("snoozeAllowed", true)
            val maxSnoozeCount = intent.getIntExtra("maxSnoozeCount", 2)

            return StrongAlarmPayload(
                ruleId = ruleId,
                occurrenceId = occurrenceId,
                title = title,
                body = body,
                triggerAtMillis = triggerAtMillis,
                payload = payload,
                dismissLabel = dismissLabel,
                snoozeLabel = snoozeLabel,
                snoozeMinutes = snoozeMinutes,
                tone = tone,
                missionRequired = missionRequired,
                missionType = missionType,
                missionTarget = missionTarget,
                missionDhikrText = missionDhikrText,
                missionInactivityTimeoutSeconds = missionInactivityTimeoutSeconds,
                snoozeAllowed = snoozeAllowed,
                maxSnoozeCount = maxSnoozeCount
            )
        }
    }

    fun toIntentExtras(intent: Intent) {
        intent.putExtra("ruleId", ruleId)
        intent.putExtra("occurrenceId", occurrenceId)
        intent.putExtra("title", title)
        intent.putExtra("body", body)
        intent.putExtra("triggerAtMillis", triggerAtMillis)
        intent.putExtra("payload", payload)
        intent.putExtra("dismissLabel", dismissLabel)
        intent.putExtra("snoozeLabel", snoozeLabel)
        intent.putExtra("snoozeMinutes", snoozeMinutes)
        intent.putExtra("tone", tone)
        intent.putExtra("missionRequired", missionRequired)
        missionType?.let { intent.putExtra("missionType", it) }
        missionTarget?.let { intent.putExtra("missionTarget", it) }
        missionDhikrText?.let { intent.putExtra("missionDhikrText", it) }
        intent.putExtra("missionInactivityTimeoutSeconds", missionInactivityTimeoutSeconds)
        intent.putExtra("snoozeAllowed", snoozeAllowed)
        intent.putExtra("maxSnoozeCount", maxSnoozeCount)
    }
}
