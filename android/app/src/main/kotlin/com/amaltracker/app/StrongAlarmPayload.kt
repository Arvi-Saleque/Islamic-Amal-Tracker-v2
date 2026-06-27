package com.amaltracker.app

import android.content.Intent
import org.json.JSONObject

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
    data class StrongAlarmParseResult(
        val payload: StrongAlarmPayload,
        val usedLegacyOccurrenceFallback: Boolean
    )

    companion object {
        fun fromJson(jsonStr: String): StrongAlarmPayload {
            val obj = JSONObject(jsonStr)
            return StrongAlarmPayload(
                ruleId = obj.getString("ruleId"),
                occurrenceId = obj.getString("occurrenceId"),
                title = obj.getString("title"),
                body = obj.getString("body"),
                triggerAtMillis = obj.getLong("triggerAtMillis"),
                payload = obj.getString("payload"),
                dismissLabel = obj.getString("dismissLabel"),
                snoozeLabel = obj.getString("snoozeLabel"),
                snoozeMinutes = obj.getInt("snoozeMinutes"),
                tone = obj.getString("tone"),
                missionRequired = obj.getBoolean("missionRequired"),
                missionType = if (obj.has("missionType") && !obj.isNull("missionType")) obj.getString("missionType") else null,
                missionTarget = if (obj.has("missionTarget") && !obj.isNull("missionTarget")) obj.getInt("missionTarget") else null,
                missionDhikrText = if (obj.has("missionDhikrText") && !obj.isNull("missionDhikrText")) obj.getString("missionDhikrText") else null,
                missionInactivityTimeoutSeconds = obj.getInt("missionInactivityTimeoutSeconds"),
                snoozeAllowed = obj.getBoolean("snoozeAllowed"),
                maxSnoozeCount = obj.getInt("maxSnoozeCount")
            )
        }

        fun fromMap(map: Map<String, Any?>, defaultTitle: String, defaultDismiss: String, defaultSnooze: String): StrongAlarmParseResult {
            val ruleId = (map["ruleId"] as? String)?.trim().orEmpty()
            
            val suppliedOccurrenceId = (map["occurrenceId"] as? String)?.trim()?.takeIf { it.isNotEmpty() }
            val usedLegacyOccurrenceFallback = suppliedOccurrenceId == null
            val occurrenceId = suppliedOccurrenceId ?: ruleId
            
            val title = map["title"]?.toString() ?: defaultTitle
            val body = map["body"]?.toString() ?: ""
            val triggerAtMillis = (map["triggerAtMillis"] as? Number)?.toLong() ?: 0L
            val payload = map["payload"]?.toString() ?: ""
            val dismissLabel = map["dismissLabel"]?.toString() ?: defaultDismiss
            val snoozeLabel = map["snoozeLabel"]?.toString() ?: defaultSnooze
            val rawSnooze = (map["snoozeMinutes"] as? Number)?.toInt() ?: 5
            val snoozeMinutes = if (rawSnooze > 0) rawSnooze else 5
            val tone = map["tone"]?.toString() ?: "default"
            
            val missionRequired = map["missionRequired"] as? Boolean ?: false
            val missionType = map["missionType"]?.toString()
            val missionTarget = if (map.containsKey("missionTarget")) (map["missionTarget"] as? Number)?.toInt() else null
            val missionDhikrText = map["missionDhikrText"]?.toString()
            val missionInactivityTimeoutSeconds = (map["missionInactivityTimeoutSeconds"] as? Number)?.toInt() ?: 30
            val snoozeAllowed = map["snoozeAllowed"] as? Boolean ?: true
            val maxSnoozeCount = (map["maxSnoozeCount"] as? Number)?.toInt() ?: 2

            val payloadObj = StrongAlarmPayload(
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
            return StrongAlarmParseResult(payloadObj, usedLegacyOccurrenceFallback)
        }

        fun fromIntent(intent: Intent, defaultTitle: String, defaultDismiss: String, defaultSnooze: String): StrongAlarmPayload {
            val map = mutableMapOf<String, Any?>()
            val extras = intent.extras
            if (extras != null) {
                for (key in extras.keySet()) {
                    map[key] = extras.get(key)
                }
            }
            val result = fromMap(map, defaultTitle, defaultDismiss, defaultSnooze)
            if (result.usedLegacyOccurrenceFallback) {
                android.util.Log.w("StrongAlarmPayload", "Legacy fallback: Missing or blank occurrenceId for ruleId=${result.payload.ruleId}. Falling back to ruleId.")
            }
            return result.payload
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

    fun toJson(): String {
        val obj = JSONObject()
        obj.put("ruleId", ruleId)
        obj.put("occurrenceId", occurrenceId)
        obj.put("title", title)
        obj.put("body", body)
        obj.put("triggerAtMillis", triggerAtMillis)
        obj.put("payload", payload)
        obj.put("dismissLabel", dismissLabel)
        obj.put("snoozeLabel", snoozeLabel)
        obj.put("snoozeMinutes", snoozeMinutes)
        obj.put("tone", tone)
        obj.put("missionRequired", missionRequired)
        if (missionType != null) obj.put("missionType", missionType)
        if (missionTarget != null) obj.put("missionTarget", missionTarget)
        if (missionDhikrText != null) obj.put("missionDhikrText", missionDhikrText)
        obj.put("missionInactivityTimeoutSeconds", missionInactivityTimeoutSeconds)
        obj.put("snoozeAllowed", snoozeAllowed)
        obj.put("maxSnoozeCount", maxSnoozeCount)
        return obj.toString()
    }
}
