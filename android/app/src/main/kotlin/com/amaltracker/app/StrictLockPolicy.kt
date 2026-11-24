package com.amaltracker.app

import org.json.JSONArray
import org.json.JSONObject

/**
 * Strict mode (phase 5a salah lock, 5b focus lock): the plans Dart sends
 * (one per kind) and the pure rules on them. Dart works out the concrete
 * windows for the coming days; native only enforces them.
 */
data class StrictLockWindow(
    val id: String,
    /** Salah: fajr, dhuhr, asr, maghrib, isha; empty for focus. */
    val prayer: String,
    /** The day, yyyy-MM-dd (for marking a prayer prayed). */
    val day: String,
    val startMs: Long,
    val endMs: Long,
    /** Focus: what the time is for ("Study"), shown on the lock screen. */
    val title: String = "",
    /** Focus: "timer:<session id>" while a focus timer runs, else empty. */
    val source: String = "",
)

/** A window that runs, with its plan. */
data class StrictLock(val config: StrictLockConfig, val window: StrictLockWindow)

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
    /** Hard mode (phase 6c-2): the mentor's code. */
    val enterCode: String = "Enter the 6-digit code from your mentor",
    val wrongCode: String = "That code does not match",
    val noCode: String = "No mentor code on this phone yet",
    val notificationTitle: String,
    val notificationBody: String,
    val channelName: String,
    val prayerNames: Map<String, String>,
    /** The app's language, for digits and times ("bn" or "en"). */
    val localeCode: String = "",
) {
    fun prayerName(prayer: String): String = prayerNames[prayer] ?: prayer

    /** [text] with digits in the app's language. */
    fun digits(text: String): String = ReminderClock.digits(text, localeCode)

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
                enterCode = s("enterCode", "Enter the 6-digit code from your mentor"),
                wrongCode = s("wrongCode", "That code does not match"),
                noCode = s("noCode", "No mentor code on this phone yet"),
                notificationTitle = s("notificationTitle", "Salah lock"),
                notificationBody = s("notificationBody", "{prayer} until {time}"),
                channelName = s("channelName", "Salah lock"),
                prayerNames = names,
                localeCode = s("localeCode", ""),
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
    /** "salah", "focus" or "sleep". */
    val kind: String = KIND_SALAH,
    /** Do Not Disturb while one of its windows runs (phase 5c). */
    val dnd: Boolean = false,
    /** Hard mode: only the mentor's code opens an app (phase 6c-2). */
    val hard: Boolean = false,
) {
    /** "I have prayed" is offered (salah only). */
    val canMarkPrayed: Boolean get() = kind == KIND_SALAH

    companion object {
        const val KIND_SALAH = "salah"
        const val KIND_FOCUS = "focus"
        const val KIND_SLEEP = "sleep"
        val KINDS = listOf(KIND_SALAH, KIND_FOCUS, KIND_SLEEP)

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
                            title = w.optString("title"),
                            source = w.optString("source"),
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
                    kind = json.optString("kind").ifEmpty { KIND_SALAH },
                    dnd = json.optBoolean("dnd", false),
                    hard = json.optBoolean("hard", false),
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

    /** Every running window of every plan, in plan order (salah first). */
    fun activeLocks(configs: List<StrictLockConfig>, now: Long, ended: Set<String>): List<StrictLock> =
        configs.flatMap { config ->
            config.windows
                .filter { now >= it.startMs && now < it.endMs && it.id !in ended }
                .map { StrictLock(config, it) }
        }

    /** Whether a running lock asks for Do Not Disturb. */
    fun wantsDnd(locks: List<StrictLock>): Boolean = locks.any { it.config.dnd }

    /** When the service should next start over all plans, or null. */
    fun nextStart(configs: List<StrictLockConfig>, now: Long, ended: Set<String>): Long? =
        configs.mapNotNull { nextStart(it, now, ended) }.minOrNull()

    /** The lock that stops [pkg] at [now] (salah before focus), or null. */
    fun blockingLock(
        configs: List<StrictLockConfig>,
        pkg: String?,
        now: Long,
        ended: Set<String>,
        unlockedUntil: Map<String, Long>,
    ): StrictLock? {
        if (pkg.isNullOrEmpty() || pkg in ALWAYS_ALLOWED) return null
        if ((unlockedUntil[pkg] ?: 0L) > now) return null
        return activeLocks(configs, now, ended).firstOrNull { pkg in it.config.blocked }
    }

    /** Whether the saved focus timer [stateJson] is session [id] and runs (not paused or stopped). */
    fun timerRunning(stateJson: String?, id: String): Boolean {
        if (stateJson.isNullOrEmpty() || id.isEmpty()) return false
        return try {
            val json = JSONObject(stateJson)
            if (json.optString("id") != id) return false
            if (!json.isNull("stoppedAt") && json.has("stoppedAt")) return false
            val segments = json.optJSONArray("segments") ?: return false
            if (segments.length() == 0) return false
            val last = segments.optJSONArray(segments.length() - 1) ?: return false
            last.length() >= 1 && (last.length() < 2 || last.isNull(1))
        } catch (error: Exception) {
            false
        }
    }

    /** Focus windows of a timer that was paused or stopped since (they count as ended). */
    fun stoppedTimerWindows(configs: List<StrictLockConfig>, stateJson: String?): Set<String> =
        configs.flatMap { it.windows }
            .filter { it.source.startsWith(TIMER_PREFIX) }
            .filter { !timerRunning(stateJson, it.source.removePrefix(TIMER_PREFIX)) }
            .map { it.id }
            .toSet()

    const val TIMER_PREFIX = "timer:"

    /** "Open anyway" is left for today. */
    fun unlocksLeft(config: StrictLockConfig, usedToday: Int): Int =
        (config.maxUnlocksPerDay - usedToday).coerceAtLeast(0)

    /** The typed text matches (spaces at the ends and doubled spaces do not count). */
    fun sentenceMatches(expected: String, typed: String): Boolean {
        // Keyboards differ in case, punctuation, hidden joiners and how they
        // compose letters, so only the words count.
        fun clean(s: String) = java.text.Normalizer.normalize(s, java.text.Normalizer.Form.NFC)
            .replace(Regex("[\\u200B-\\u200D\\uFEFF]"), "")
            .replace(Regex("[\\p{P}\\p{S}]"), " ")
            .lowercase()
            .trim()
            .replace(Regex("\\s+"), " ")
        return clean(expected).isNotEmpty() && clean(expected) == clean(typed)
    }

    /** Fills {name} placeholders. */
    fun fill(template: String, values: Map<String, String>): String {
        var out = template
        for ((key, value) in values) out = out.replace("{$key}", value)
        return out
    }
}
