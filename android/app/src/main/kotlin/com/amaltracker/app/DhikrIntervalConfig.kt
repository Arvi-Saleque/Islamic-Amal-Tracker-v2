package com.amaltracker.app

import java.time.LocalDate
import org.json.JSONObject

/** One kind's settings as written by the app (see dhikr_interval_settings.dart). */
data class DhikrIntervalKindConfig(
    val kind: DhikrIntervalKind,
    val enabled: Boolean,
    val intervalMinutes: Int,
    val endMinute: Int,
    val quietSlots: List<DhikrQuietSlot>,
    val audio: Boolean,
    val countPerTap: Int,
    val trackerItemId: String?,
    /** Cover the lock screen; a banner while the phone is in use. */
    val fullScreen: Boolean = false
) {
    fun toPlannerRule(pausedDate: LocalDate?): DhikrIntervalRule = DhikrIntervalRule(
        kind = kind,
        enabled = enabled,
        intervalMinutes = intervalMinutes,
        endMinute = endMinute,
        quietSlots = quietSlots,
        pausedDate = pausedDate
    )
}

/** Texts rendered by the app in the user's language. */
data class DhikrIntervalLabels(
    val duroodTitle: String,
    val duroodBody: String,
    val istighfarTitle: String,
    val istighfarBody: String,
    val bothTitle: String,
    val bothBody: String,
    val duroodDone: String,
    val istighfarDone: String,
    val notToday: String,
    val duroodAdded: String,
    val istighfarAdded: String,
    val channelSilent: String,
    val channelDurood: String,
    val channelIstighfar: String,
    val channelDescription: String,
    val close: String,
    /** Shorter notification buttons; blank means the full label. */
    val duroodRecitedShort: String = "",
    val istighfarRecitedShort: String = "",
    val duroodShort: String = "",
    val istighfarShort: String = "",
    /** The app's language, for the clock and digits on the screen. */
    val localeCode: String = ""
) {
    fun title(kinds: List<DhikrIntervalKind>): String = when {
        kinds.size > 1 -> bothTitle
        kinds.firstOrNull() == DhikrIntervalKind.ISTIGHFAR -> istighfarTitle
        else -> duroodTitle
    }

    fun body(kinds: List<DhikrIntervalKind>): String = when {
        kinds.size > 1 -> bothBody
        kinds.firstOrNull() == DhikrIntervalKind.ISTIGHFAR -> istighfarBody
        else -> duroodBody
    }

    fun done(kind: DhikrIntervalKind): String =
        if (kind == DhikrIntervalKind.ISTIGHFAR) istighfarDone else duroodDone

    /**
     * The notification button for [kind]: "Recited (+11)" when only one kind
     * is due, "Durood ✓" when both are ([together]), so all buttons fit.
     */
    fun notificationDone(kind: DhikrIntervalKind, together: Boolean): String {
        val istighfar = kind == DhikrIntervalKind.ISTIGHFAR
        val short = when {
            together && istighfar -> istighfarShort
            together -> duroodShort
            istighfar -> istighfarRecitedShort
            else -> duroodRecitedShort
        }
        return short.ifBlank { done(kind) }
    }

    fun added(kind: DhikrIntervalKind): String =
        if (kind == DhikrIntervalKind.ISTIGHFAR) istighfarAdded else duroodAdded

    companion object {
        val FALLBACK = DhikrIntervalLabels(
            duroodTitle = "Durood",
            duroodBody = "Send durood upon the Prophet ﷺ",
            istighfarTitle = "Istighfar",
            istighfarBody = "Astaghfirullah",
            bothTitle = "Durood & Istighfar",
            bothBody = "Durood and istighfar",
            duroodDone = "Recited",
            istighfarDone = "Recited",
            notToday = "Not today",
            duroodAdded = "Added",
            istighfarAdded = "Added",
            channelSilent = "Durood & Istighfar (silent)",
            channelDurood = "Durood",
            channelIstighfar = "Istighfar",
            channelDescription = "Durood and istighfar reminders",
            close = "Close"
        )
    }
}

data class DhikrIntervalConfig(
    val kinds: List<DhikrIntervalKindConfig>,
    val labels: DhikrIntervalLabels
) {
    fun rule(kind: DhikrIntervalKind): DhikrIntervalKindConfig? =
        kinds.firstOrNull { it.kind == kind }

    val anyEnabled: Boolean get() = kinds.any { it.enabled }

    companion object {
        const val SCHEMA_VERSION = 1

        fun parse(raw: String?): DhikrIntervalConfig? {
            if (raw.isNullOrBlank()) return null
            return try {
                val json = JSONObject(raw)
                if (json.optInt("schemaVersion", -1) != SCHEMA_VERSION) return null
                val rules = json.optJSONArray("rules")
                val kinds = mutableListOf<DhikrIntervalKindConfig>()
                if (rules != null) {
                    for (i in 0 until rules.length()) {
                        val item = rules.optJSONObject(i) ?: continue
                        val kind = DhikrIntervalKind.fromId(item.optString("kind")) ?: continue
                        val slots = mutableListOf<DhikrQuietSlot>()
                        val rawSlots = item.optJSONArray("quietSlots")
                        if (rawSlots != null) {
                            for (j in 0 until rawSlots.length()) {
                                val slot = rawSlots.optJSONObject(j) ?: continue
                                slots.add(DhikrQuietSlot(slot.optInt("start"), slot.optInt("end")))
                            }
                        }
                        kinds.add(
                            DhikrIntervalKindConfig(
                                kind = kind,
                                enabled = item.optBoolean("enabled", false),
                                intervalMinutes = item.optInt("intervalMinutes", 60),
                                endMinute = item.optInt("endMinute", 22 * 60),
                                quietSlots = slots,
                                audio = item.optBoolean("audio", true),
                                countPerTap = item.optInt("countPerTap", 11).coerceAtLeast(1),
                                trackerItemId = item.optString("trackerItemId").takeIf { it.isNotBlank() },
                                fullScreen = item.optBoolean("fullScreen", false)
                            )
                        )
                    }
                }
                DhikrIntervalConfig(kinds = kinds, labels = parseLabels(json.optJSONObject("labels")))
            } catch (_: Exception) {
                null
            }
        }

        private fun parseLabels(json: JSONObject?): DhikrIntervalLabels {
            val f = DhikrIntervalLabels.FALLBACK
            if (json == null) return f
            fun s(key: String, fallback: String) =
                json.optString(key).takeIf { it.isNotBlank() } ?: fallback
            return DhikrIntervalLabels(
                duroodTitle = s("duroodTitle", f.duroodTitle),
                duroodBody = s("duroodBody", f.duroodBody),
                istighfarTitle = s("istighfarTitle", f.istighfarTitle),
                istighfarBody = s("istighfarBody", f.istighfarBody),
                bothTitle = s("bothTitle", f.bothTitle),
                bothBody = s("bothBody", f.bothBody),
                duroodDone = s("duroodDone", f.duroodDone),
                istighfarDone = s("istighfarDone", f.istighfarDone),
                notToday = s("notToday", f.notToday),
                duroodAdded = s("duroodAdded", f.duroodAdded),
                istighfarAdded = s("istighfarAdded", f.istighfarAdded),
                channelSilent = s("channelSilent", f.channelSilent),
                channelDurood = s("channelDurood", f.channelDurood),
                channelIstighfar = s("channelIstighfar", f.channelIstighfar),
                channelDescription = s("channelDescription", f.channelDescription),
                close = s("close", f.close),
                duroodRecitedShort = json.optString("duroodRecitedShort"),
                istighfarRecitedShort = json.optString("istighfarRecitedShort"),
                duroodShort = json.optString("duroodShort"),
                istighfarShort = json.optString("istighfarShort"),
                localeCode = json.optString("localeCode")
            )
        }
    }
}
