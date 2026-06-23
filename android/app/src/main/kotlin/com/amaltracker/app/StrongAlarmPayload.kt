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
            
            // Compatibility fallback: if occurrenceId is missing or blank, assume it's the ruleId (legacy alarms)
            val intentOccurrenceId = intent.getStringExtra("occurrenceId")
            val occurrenceId = if (intentOccurrenceId.isNullOrBlank()) {
                android.util.Log.w("StrongAlarmPayload", "Legacy fallback: Missing or blank occurrenceId for ruleId=$ruleId. Falling back to ruleId.")
                ruleId
            } else {
                intentOccurrenceId
            }
            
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

    fun toFlutterTriggerMap(): Map<String, Any> {
        val map = mutableMapOf<String, Any>(
            "ruleId" to ruleId,
            "occurrenceId" to occurrenceId,
            "alarmId" to occurrenceId,
            "title" to title,
            "body" to body,
            "triggerAtMillis" to triggerAtMillis,
            "payload" to payload,
            "tone" to tone,
            "snoozeMinutes" to snoozeMinutes,
            "missionRequired" to missionRequired,
            "missionInactivityTimeoutSeconds" to missionInactivityTimeoutSeconds,
            "snoozeAllowed" to snoozeAllowed,
            "maxSnoozeCount" to maxSnoozeCount,
            "deliveryMode" to "strong_alarm",
            "isStrongAlarm" to true
        )
        missionType?.let { map["missionType"] = it }
        missionTarget?.let { map["missionTarget"] = it }
        missionDhikrText?.let { map["missionDhikrText"] = it }
        return map
    }
}
