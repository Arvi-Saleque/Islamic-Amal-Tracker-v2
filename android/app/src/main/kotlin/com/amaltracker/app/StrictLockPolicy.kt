package com.amaltracker.app

import org.json.JSONArray
import org.json.JSONObject

/**
 * Salah lock (phase 5a): the plan Dart sends and the pure rules on it.
 * Dart works out the concrete windows (each prayer's range, from its start
 * or its jamaat time) for the coming days; native only enforces them.
 */
data class StrictLockWindow(
    val id: String,
    /** fajr, dhuhr, asr, maghrib, isha. */
    val prayer: String,
    /** The prayer day, yyyy-MM-dd (for marking it prayed). */
    val day: String,
    val startMs: Long,
    val endMs: Long,
)

data class StrictLockLabels(
    val title: String,
    val until: String,
    val prayed: String,
    val unlockAnyway: String,
    val goBack: String,
    val typeSentence: String,
    val wait: String,
    val unlocksLeft: String,
    val noUnlocksLeft: String,
    val notificationTitle: String,
    val notificationBody: String,
    val channelName: String,
    val prayerNames: Map<String, String>,
) {
    fun prayerName(prayer: String): String = prayerNames[prayer] ?: prayer

    companion object {
        fun fromJson(json: JSONObject?): StrictLockLabels {
            fun s(key: String, fallback: String) = json?.optString(key)?.takeIf { it.isNotEmpty() } ?: fallback
            val names = HashMap<String, String>()
            json?.optJSONObject("prayerNames")?.let { obj ->
                obj.keys().forEach { names[it] = obj.optString(it) }
            }
            return StrictLockLabels(
                title = s("title", "It is time for {prayer}"),
                until = s("until", "Until {time}"),
                prayed = s("prayed", "I have prayed"),
                unlockAnyway = s("unlockAnyway", "Open anyway"),
                goBack = s("goBack", "Go back"),
                typeSentence = s("typeSentence", "Type this exactly:"),
                wait = s("wait", "Wait {seconds} s"),
                unlocksLeft = s("unlocksLeft", "{count} left today"),
                noUnlocksLeft = s("noUnlocksLeft", "No more today"),
                notificationTitle = s("notificationTitle", "Salah lock"),
                notificationBody = s("notificationBody", "{prayer} until {time}"),
                channelName = s("channelName", "Salah lock"),
                prayerNames = names,
            )
        }
    }
}

data class StrictLockConfig(
    val windows: List<StrictLockWindow>,
    val blocked: Set<String>,
    val sentence: String,
    val waitSeconds: Int,
    val unlockMinutes: Int,
    val maxUnlocksPerDay: Int,
    val labels: StrictLockLabels,
) {
    companion object {
        val EMPTY = StrictLockConfig(
            windows = emptyList(),
            blocked = emptySet(),
            sentence = "",
            waitSeconds = 30,
            unlockMinutes = 10,
            maxUnlocksPerDay = 3,
            labels = StrictLockLabels.fromJson(null),
        )

        fun parse(raw: String?): StrictLockConfig {
            if (raw.isNullOrEmpty()) return EMPTY
            return try {
                val json = JSONObject(raw)
                val windows = ArrayList<StrictLockWindow>()
                val array = json.optJSONArray("windows") ?: JSONArray()
                for (i in 0 until array.length()) {
                    val w = array.optJSONObject(i) ?: continue
                    val start = w.optLong("startMs", 0L)
                    val end = w.optLong("endMs", 0L)
                    if (end <= start) continue
                    windows.add(
                        StrictLockWindow(
                            id = w.optString("id"),
                            prayer = w.optString("prayer"),
                            day = w.optString("day"),
                            startMs = start,
                            endMs = end,
                        )
                    )
                }
                val blocked = HashSet<String>()
                val list = json.optJSONArray("blocked") ?: JSONArray()
                for (i in 0 until list.length()) {
                    list.optString(i).takeIf { it.isNotEmpty() }?.let { blocked.add(it) }
                }
                StrictLockConfig(
                    windows = windows.sortedBy { it.startMs },
                    blocked = blocked,
                    sentence = json.optString("sentence"),
                    waitSeconds = json.optInt("waitSeconds", 30).coerceIn(0, 600),
                    unlockMinutes = json.optInt("unlockMinutes", 10).coerceIn(1, 120),
                    maxUnlocksPerDay = json.optInt("maxUnlocksPerDay", 3).coerceIn(0, 20),
                    labels = StrictLockLabels.fromJson(json.optJSONObject("labels")),
                )
            } catch (error: Exception) {
                EMPTY
            }
        }
    }
}

object StrictLockPolicy {
    /** Packages that are never locked, whatever the list says. */
    val ALWAYS_ALLOWED = setOf(
        "com.amaltracker.app",
        "com.android.systemui",
        "com.android.settings",
        "com.android.dialer",
        "com.google.android.dialer",
        "com.samsung.android.dialer",
        "com.android.phone",
        "com.android.server.telecom",
        "com.android.mms",
        "com.google.android.apps.messaging",
        "com.samsung.android.messaging",
        "com.android.emergency",
    )

    /** The window running at [now] that was not ended early, or null. */
    fun activeWindow(config: StrictLockConfig, now: Long, ended: Set<String>): StrictLockWindow? =
        config.windows.firstOrNull { now >= it.startMs && now < it.endMs && it.id !in ended }

    /** When the service should next start (the next window not ended), or null. */
    fun nextStart(config: StrictLockConfig, now: Long, ended: Set<String>): Long? =
        config.windows
            .filter { it.endMs > now && it.id !in ended }
            .minOfOrNull { maxOf(it.startMs, now) }

    /** Whether opening [pkg] at [now] is stopped by the lock. */
    fun shouldBlock(
        config: StrictLockConfig,
        pkg: String?,
        now: Long,
        ended: Set<String>,
        unlockedUntil: Map<String, Long>,
    ): Boolean {
        if (pkg.isNullOrEmpty() || pkg in ALWAYS_ALLOWED || pkg !in config.blocked) return false
        if (activeWindow(config, now, ended) == null) return false
        return (unlockedUntil[pkg] ?: 0L) <= now
    }

    /** "Open anyway" is left for today. */
    fun unlocksLeft(config: StrictLockConfig, usedToday: Int): Int =
        (config.maxUnlocksPerDay - usedToday).coerceAtLeast(0)

    /** The typed text matches (spaces at the ends and doubled spaces do not count). */
    fun sentenceMatches(expected: String, typed: String): Boolean {
        fun clean(s: String) = s.trim().replace(Regex("\\s+"), " ")
        return expected.isNotBlank() && clean(expected) == clean(typed)
    }

    /** Fills {name} placeholders. */
    fun fill(template: String, values: Map<String, String>): String {
        var out = template
        for ((key, value) in values) out = out.replace("{$key}", value)
        return out
    }
}
