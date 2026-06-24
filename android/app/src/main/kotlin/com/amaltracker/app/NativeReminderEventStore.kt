package com.amaltracker.app

import android.content.Context
import org.json.JSONObject

object NativeReminderEventStore {
    private const val PREFS_NAME = "iam_native_alarms_prefs"
    private const val PENDING_EVENTS_KEY = "pending_actions"

    fun append(
        context: Context,
        ruleId: String,
        occurrenceId: String,
        action: String,
        payload: String,
        snoozeMinutes: Int? = null,
        snoozedUntilMillis: Long? = null,
        isReliabilityTest: Boolean = false
    ) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val pending = prefs.getString(PENDING_EVENTS_KEY, "") ?: ""
        val entry = JSONObject().apply {
            put("ruleId", ruleId)
            put("occurrenceId", occurrenceId)
            put("baseRuleId", baseRuleId(ruleId))
            put("action", action)
            put("executedByNative", true)
            put("timestampMillis", System.currentTimeMillis())
            put("payload", payload)
            if (snoozeMinutes != null) put("snoozeMinutes", snoozeMinutes)
            if (snoozedUntilMillis != null) put("snoozedUntilMillis", snoozedUntilMillis)
            if (isReliabilityTest) put("isReliabilityTest", true)
        }.toString()
        prefs.edit()
            .putString(PENDING_EVENTS_KEY, if (pending.isEmpty()) entry else "$pending;$entry")
            .apply()
    }

    fun payloadForTrigger(payload: String, triggerAtMillis: Long, occurrenceId: String): String {
        return try {
            val json = JSONObject(payload)
            val ruleId = json.optString("ruleId")
            if (ruleId.isEmpty()) return payload
            json.put("scheduledTriggerMillis", triggerAtMillis)
            json.put("occurrenceId", occurrenceId)
            json.put("nativeAlarmId", occurrenceId)
            json.toString()
        } catch (_: Exception) {
            payload
        }
    }

    private fun baseRuleId(ruleId: String): String {
        val match = Regex("^(.*)_\\d{4}-\\d{2}-\\d{2}$").find(ruleId)
        return match?.groupValues?.getOrNull(1) ?: ruleId
    }
}
