package com.amaltracker.app

import android.content.Context
import org.json.JSONObject
import java.time.LocalDate

/**
 * The content filter's plan as Dart sends it (synced app setting
 * `content_filter` plus localized labels). Parsed once per change.
 */
data class ContentFilterConfig(
    /** The DNS filter (local VPN) is wanted. */
    val dnsOn: Boolean = false,
    val safeSearch: Boolean = true,
    val youtube: DnsFilterPolicy.YoutubeMode = DnsFilterPolicy.YoutubeMode.MODERATE,
    val shorts: ShortsPolicy.Mode = ShortsPolicy.Mode.OFF,
    val shortsMinutes: Int = 15,
    val keywords: Boolean = false,
    /** Hard mode with a mentor: this app's settings pages and other VPN prompts stay closed. */
    val guard: Boolean = false,
    /** Extra Shorts/Reels screens (package to view ids) from the server. */
    val selectors: Map<String, List<String>> = emptyMap(),
    val labels: Map<String, String> = emptyMap()
) {
    /** Something for the accessibility service to do. */
    val needsAccessibility: Boolean get() = shorts != ShortsPolicy.Mode.OFF || keywords || guard

    fun label(key: String, fallback: String): String = labels[key]?.takeIf { it.isNotBlank() } ?: fallback

    companion object {
        fun parse(raw: String?): ContentFilterConfig {
            if (raw.isNullOrBlank()) return ContentFilterConfig()
            return try {
                val o = JSONObject(raw)
                val selectors = LinkedHashMap<String, MutableList<String>>()
                val list = o.optJSONArray("selectors")
                if (list != null) {
                    for (i in 0 until list.length()) {
                        val s = list.optJSONObject(i) ?: continue
                        val pkg = s.optString("package")
                        val id = s.optString("viewId")
                        if (pkg.isNotBlank() && id.isNotBlank()) selectors.getOrPut(pkg) { ArrayList() }.add(id)
                    }
                }
                val labels = HashMap<String, String>()
                o.optJSONObject("labels")?.let { l ->
                    for (key in l.keys()) labels[key] = l.optString(key)
                }
                ContentFilterConfig(
                    dnsOn = o.optBoolean("on", false),
                    safeSearch = o.optBoolean("safeSearch", true),
                    youtube = DnsFilterPolicy.YoutubeMode.from(o.optString("youtube", "moderate")),
                    shorts = ShortsPolicy.Mode.from(o.optString("shorts", "off")),
                    shortsMinutes = o.optInt("shortsMinutes", 15).coerceIn(1, 600),
                    keywords = o.optBoolean("keywords", false),
                    guard = o.optBoolean("guard", false),
                    selectors = selectors,
                    labels = labels
                )
            } catch (_: Exception) {
                ContentFilterConfig()
            }
        }
    }
}

/** The plan and today's counts, kept on the phone (prefs `iam_content_filter`). */
object ContentFilterStore {
    private const val PREFS = "iam_content_filter"
    private const val KEY_CONFIG = "config"
    private const val KEY_DAY = "day"
    private const val KEY_BLOCKED = "blocked"
    private const val KEY_SHORTS_MS = "shorts_ms"
    private const val KEY_REVOKED_AT = "revoked_at"
    private const val KEY_SELF_TEST_FAILED_AT = "self_test_failed_at"
    private const val KEY_SELF_TEST_REASON = "self_test_reason"

    @Volatile private var cached: Pair<String?, ContentFilterConfig>? = null

    /** Everything off while [NativeFeatureFlags.CONTENT_FILTER] is off. */
    fun config(context: Context): ContentFilterConfig {
        if (!NativeFeatureFlags.CONTENT_FILTER) return ContentFilterConfig()
        val raw = prefs(context).getString(KEY_CONFIG, null)
        val c = cached
        if (c != null && c.first == raw) return c.second
        return ContentFilterConfig.parse(raw).also { cached = raw to it }
    }

    fun saveConfig(context: Context, raw: String) {
        val old = prefs(context).getString(KEY_CONFIG, null)
        val edit = prefs(context).edit().putString(KEY_CONFIG, raw)
        // A changed plan (the user turned something on or off) tries again.
        if (old != raw) edit.remove(KEY_SELF_TEST_FAILED_AT).remove(KEY_SELF_TEST_REASON)
        edit.apply()
        cached = null
    }

    fun clear(context: Context) {
        prefs(context).edit().clear().apply()
        cached = null
    }

    private fun today(): String = LocalDate.now().toString()

    /** Starts the counts of a new day. */
    private fun rolled(context: Context): android.content.SharedPreferences {
        val p = prefs(context)
        val day = today()
        if (p.getString(KEY_DAY, null) != day) {
            p.edit().putString(KEY_DAY, day).putInt(KEY_BLOCKED, 0).putLong(KEY_SHORTS_MS, 0L).apply()
        }
        return p
    }

    fun addBlocked(context: Context, count: Int) {
        if (count <= 0) return
        val p = rolled(context)
        p.edit().putInt(KEY_BLOCKED, p.getInt(KEY_BLOCKED, 0) + count).apply()
    }

    fun blockedToday(context: Context): Int = rolled(context).getInt(KEY_BLOCKED, 0)

    fun shortsMsToday(context: Context): Long = rolled(context).getLong(KEY_SHORTS_MS, 0L)

    fun setShortsMsToday(context: Context, ms: Long) {
        rolled(context).edit().putLong(KEY_SHORTS_MS, ms).apply()
    }

    /** Android stopped the filter (another VPN, or turned off in Settings). */
    fun markRevoked(context: Context, atMillis: Long) {
        prefs(context).edit().putLong(KEY_REVOKED_AT, atMillis).apply()
    }

    fun clearRevoked(context: Context) {
        prefs(context).edit().remove(KEY_REVOKED_AT).apply()
    }

    fun revokedAt(context: Context): Long = prefs(context).getLong(KEY_REVOKED_AT, 0L)

    /** The start check found no working DNS through the filter, so it stopped itself. */
    fun markSelfTestFailed(context: Context, reason: String) {
        prefs(context).edit()
            .putLong(KEY_SELF_TEST_FAILED_AT, System.currentTimeMillis())
            .putString(KEY_SELF_TEST_REASON, reason)
            .apply()
    }

    fun clearSelfTestFailed(context: Context) {
        prefs(context).edit().remove(KEY_SELF_TEST_FAILED_AT).remove(KEY_SELF_TEST_REASON).apply()
    }

    fun selfTestFailedAt(context: Context): Long = prefs(context).getLong(KEY_SELF_TEST_FAILED_AT, 0L)

    fun selfTestReason(context: Context): String? = prefs(context).getString(KEY_SELF_TEST_REASON, null)

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
}
