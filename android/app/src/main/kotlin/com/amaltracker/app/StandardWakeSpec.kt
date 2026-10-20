package com.amaltracker.app

import org.json.JSONObject

/**
 * Everything [NativeAlarmScheduler.scheduleStandardWake] needs, stored per
 * notification id so the wake can be armed again after a reboot (AlarmManager
 * forgets all alarms then; the plugin restores only its own notifications).
 */
data class StandardWakeSpec(
    val ruleId: String,
    val notificationId: Int,
    val fallbackNotificationId: Int,
    val requestCode: Int,
    val triggerAtMillis: Long,
    val payload: String,
    val title: String,
    val body: String,
    val deliveryMode: String,
    val channelId: String,
    val targetType: String,
    val targetId: String,
    val scheduleType: String,
    val occurrenceId: String,
    val scheduledTriggerMillis: Long
) {
    fun toJson(): String = JSONObject().apply {
        put("ruleId", ruleId)
        put("notificationId", notificationId)
        put("fallbackNotificationId", fallbackNotificationId)
        put("requestCode", requestCode)
        put("triggerAtMillis", triggerAtMillis)
        put("payload", payload)
        put("title", title)
        put("body", body)
        put("deliveryMode", deliveryMode)
        put("channelId", channelId)
        put("targetType", targetType)
        put("targetId", targetId)
        put("scheduleType", scheduleType)
        put("occurrenceId", occurrenceId)
        put("scheduledTriggerMillis", scheduledTriggerMillis)
    }.toString()

    /** Only wakes still ahead are armed again; past ones are dropped. */
    fun shouldRestore(nowMillis: Long): Boolean = triggerAtMillis > nowMillis

    companion object {
        fun fromJson(raw: String?): StandardWakeSpec? {
            if (raw.isNullOrBlank()) return null
            return try {
                val json = JSONObject(raw)
                val ruleId = json.optString("ruleId")
                if (ruleId.isBlank() || !json.has("notificationId")) return null
                val notificationId = json.getInt("notificationId")
                StandardWakeSpec(
                    ruleId = ruleId,
                    notificationId = notificationId,
                    fallbackNotificationId = json.optInt("fallbackNotificationId", notificationId),
                    requestCode = json.optInt("requestCode", 0),
                    triggerAtMillis = json.getLong("triggerAtMillis"),
                    payload = json.optString("payload"),
                    title = json.optString("title"),
                    body = json.optString("body"),
                    deliveryMode = json.optString("deliveryMode"),
                    channelId = json.optString("channelId"),
                    targetType = json.optString("targetType"),
                    targetId = json.optString("targetId"),
                    scheduleType = json.optString("scheduleType"),
                    occurrenceId = json.optString("occurrenceId"),
                    scheduledTriggerMillis = json.optLong(
                        "scheduledTriggerMillis",
                        json.getLong("triggerAtMillis")
                    )
                )
            } catch (_: Exception) {
                null
            }
        }
    }
}
