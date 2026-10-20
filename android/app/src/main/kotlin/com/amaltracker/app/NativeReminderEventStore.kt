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
            .putString(PENDING_EVENTS_KEY, joinEvents(pending, entry))
            .apply()
    }

    /**
     * Events are one JSON object per line. JSONObject escapes line breaks
     * inside strings, so a newline never appears within an event, unlike ';'
     * which a dhikr mission text may contain. Older builds joined with ';';
     * Dart still reads those.
     */
    const val EVENT_SEPARATOR = "\n"

    fun joinEvents(pending: String, entry: String): String =
        if (pending.isEmpty()) entry else "$pending$EVENT_SEPARATOR$entry"

    /**
     * What is left after Dart acknowledged [acknowledged], which was the whole
     * stored string when it was read. Events appended since then stay.
     */
    fun remainingAfterAcknowledged(current: String, acknowledged: String): String {
        if (acknowledged.isEmpty()) return current
        if (current == acknowledged) return ""
        if (current.length > acknowledged.length && current.startsWith(acknowledged)) {
            val separator = current[acknowledged.length]
            if (separator == '\n' || separator == ';') {
                return current.substring(acknowledged.length + 1)
            }
        }
        return current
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
