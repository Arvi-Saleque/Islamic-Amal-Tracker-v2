package com.amaltracker.app

import org.json.JSONObject

/**
 * Daily limits (phase 5c-2): minutes per app and a total for the
 * time-wasting apps. A warning comes when a few minutes are left; when a
 * limit is used up the app is locked until midnight (same lock screen and
 * unlock rules as the other locks, kind "limit").
 */
data class DailyLimitConfig(
    /** Limit per package, ms. */
    val apps: Map<String, Long>,
    /** Total for [totalApps], ms; null when not set. */
    val totalMs: Long?,
    val totalApps: Set<String>,
    val warnMs: Long,
    /** Lock-screen texts and unlock rules (kind "limit", no windows). */
    val lock: StrictLockConfig,
    /** Name of the total on the lock screen ("Time-wasting apps"). */
    val totalName: String,
    /** "{title}: {minutes} min left". */
    val warnTitle: String,
    val warnBody: String,
) {
    val isActive: Boolean get() = apps.isNotEmpty() || totalMs != null

    companion object {
        const val KIND_LIMIT = "limit"

        val EMPTY = DailyLimitConfig(
            apps = emptyMap(),
            totalMs = null,
            totalApps = emptySet(),
            warnMs = 5 * 60_000L,
            lock = StrictLockConfig.EMPTY.copy(kind = KIND_LIMIT),
            totalName = "Time-wasting apps",
            warnTitle = "{title}: {minutes} min left",
            warnBody = "",
        )

        fun parse(raw: String?): DailyLimitConfig {
            if (raw.isNullOrEmpty()) return EMPTY
            return try {
                val json = JSONObject(raw)
                val apps = HashMap<String, Long>()
                json.optJSONObject("apps")?.let { obj ->
                    obj.keys().forEach { pkg ->
                        val minutes = obj.optInt(pkg, 0)
                        if (pkg.isNotEmpty() && minutes > 0) apps[pkg] = minutes.coerceAtMost(1440) * 60_000L
                    }
                }
                val total = json.optInt("total", 0)
                val totalApps = HashSet<String>()
                json.optJSONArray("totalApps")?.let { list ->
                    for (i in 0 until list.length()) list.optString(i).takeIf { it.isNotEmpty() }?.let { totalApps.add(it) }
                }
                DailyLimitConfig(
                    apps = apps,
                    totalMs = if (total > 0) total.coerceAtMost(1440) * 60_000L else null,
                    totalApps = totalApps,
                    warnMs = json.optInt("warnMinutes", 5).coerceIn(0, 60) * 60_000L,
                    lock = StrictLockConfig.parse(raw).copy(kind = KIND_LIMIT, windows = emptyList(), dnd = false),
                    totalName = json.optString("totalName").ifEmpty { EMPTY.totalName },
                    warnTitle = json.optString("warnTitle").ifEmpty { EMPTY.warnTitle },
                    warnBody = json.optString("warnBody"),
                )
            } catch (error: Exception) {
                EMPTY
            }
        }
    }
}

object DailyLimitPolicy {
    /** A used-up limit: [total] false is [pkg]'s own limit. */
    data class Hit(val total: Boolean, val limitMs: Long, val usedMs: Long)

    /** A limit close to its end: [key] says which (for warning once a day). */
    data class Warning(val key: String, val total: Boolean, val leftMs: Long)

    /** Whether [pkg] counts for any limit. */
    fun relevant(config: DailyLimitConfig, pkg: String?): Boolean =
        !pkg.isNullOrEmpty() && pkg !in StrictLockPolicy.ALWAYS_ALLOWED &&
            (pkg in config.apps || (config.totalMs != null && pkg in config.totalApps))

    private fun totalUsed(config: DailyLimitConfig, usage: Map<String, Long>): Long =
        config.totalApps.sumOf { usage[it] ?: 0L }

    /** The limit [pkg] has used up today ([usage]: ms per package since midnight), or null. */
    fun hit(config: DailyLimitConfig, usage: Map<String, Long>, pkg: String?): Hit? {
        if (!relevant(config, pkg)) return null
        val own = config.apps[pkg!!]
        if (own != null) {
            val used = usage[pkg] ?: 0L
            if (used >= own) return Hit(total = false, limitMs = own, usedMs = used)
        }
        val total = config.totalMs
        if (total != null && pkg in config.totalApps) {
            val used = totalUsed(config, usage)
            if (used >= total) return Hit(total = true, limitMs = total, usedMs = used)
        }
        return null
    }

    /** A limit of [pkg] with at most the warning time left (and some left), not yet in [warned]. */
    fun warning(config: DailyLimitConfig, usage: Map<String, Long>, pkg: String?, warned: Set<String>): Warning? {
        if (!relevant(config, pkg) || config.warnMs <= 0) return null
        val own = config.apps[pkg!!]
        if (own != null) {
            val left = own - (usage[pkg] ?: 0L)
            val key = "app:$pkg"
            if (left in 1..config.warnMs && key !in warned) return Warning(key, total = false, leftMs = left)
        }
        val total = config.totalMs
        if (total != null && pkg in config.totalApps) {
            val left = total - totalUsed(config, usage)
            if (left in 1..config.warnMs && "total" !in warned) return Warning("total", total = true, leftMs = left)
        }
        return null
    }

    /** The lock to show for a used-up limit: one window from [dayStartMs] to [dayEndMs]. */
    fun lockFor(config: DailyLimitConfig, title: String, day: String, dayStartMs: Long, dayEndMs: Long): StrictLock =
        StrictLock(
            config.lock,
            StrictLockWindow(
                id = "limit@$day",
                prayer = "",
                day = day,
                startMs = dayStartMs,
                endMs = dayEndMs,
                title = title,
            ),
        )

    /** [usage] plus the time [front] has been open since [computedAt] (between two reads). */
    fun withLive(usage: Map<String, Long>, front: String?, computedAt: Long, now: Long): Map<String, Long> {
        if (front.isNullOrEmpty() || now <= computedAt) return usage
        return usage + (front to ((usage[front] ?: 0L) + (now - computedAt)))
    }
}
