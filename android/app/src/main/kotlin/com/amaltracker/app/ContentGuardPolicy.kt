package com.amaltracker.app

import java.text.Normalizer

/**
 * Short videos (YouTube Shorts, Instagram Reels, TikTok-like apps): which
 * screens count, and when to close them. Pure, so it can be unit tested.
 */
object ShortsPolicy {
    enum class Mode(val value: String) {
        OFF("off"), BLOCK("block"), LIMIT("limit");

        companion object {
            fun from(value: String?): Mode = values().firstOrNull { it.value == value } ?: OFF
        }
    }

    /** Apps that are only short videos: the whole app counts. */
    val shortVideoApps = setOf(
        "com.zhiliaoapp.musically", // TikTok
        "com.ss.android.ugc.trill", // TikTok (Asia)
        "com.zhiliaoapp.musically.go", // TikTok Lite
        "com.ss.android.ugc.tiktok.lite",
        "video.like", // Likee
        "video.like.lite",
        "com.kwai.bulldog", // Snack Video
        "com.kwai.video", // Kwai
        "com.snapchat.android.spotlight"
    )

    /**
     * Short-video screens inside bigger apps, by view id. Apps rename these
     * now and then, so the server can add more (table
     * content_filter_selectors) without an app update.
     */
    val builtInScreens: Map<String, List<String>> = mapOf(
        "com.google.android.youtube" to listOf(
            "com.google.android.youtube:id/reel_recycler",
            "com.google.android.youtube:id/reel_player_page_container",
            "com.google.android.youtube:id/reel_watch_player"
        ),
        "com.instagram.android" to listOf(
            "com.instagram.android:id/clips_viewer_view_pager",
            "com.instagram.android:id/clips_video_container"
        )
    )

    fun screensFor(packageName: String, extra: Map<String, List<String>>): List<String> =
        (builtInScreens[packageName].orEmpty() + extra[packageName].orEmpty()).distinct()

    /**
     * Facebook has no stable view ids (they show as "(name removed)"), so
     * its Reels are found by the bottom bar: the selected tab whose
     * description is "Reels, tab 2 of 6" (English) or the Bangla one.
     */
    val facebookApps = setOf("com.facebook.katana", "com.facebook.lite")

    /**
     * Words searched for (the accessibility search matches descriptions too,
     * as a substring, so "Reel" also finds "Reels"; "Reels" would miss the
     * player, whose description is just "Reel").
     */
    val facebookReelsWords = listOf("Reel", "রিল")

    fun isFacebookReelsTab(description: String?, selected: Boolean): Boolean {
        if (!selected || description == null) return false
        val d = description.trim().lowercase()
        val reels = d.startsWith("reels") || d.startsWith("রিলস") || d.startsWith("রিল")
        val tab = d.contains("tab") || d.contains("ট্যাব")
        return reels && tab
    }

    /**
     * The full-screen Reel player (opened from the feed or the Reels tab):
     * a node described as just "Reel" covering most of the screen. Feed
     * cards are smaller, so they are left alone.
     */
    fun isFacebookReelViewer(description: String?, width: Int, height: Int, screenWidth: Int, screenHeight: Int): Boolean {
        val d = description?.trim()?.lowercase() ?: return false
        if (d != "reel" && d != "রিল") return false
        if (screenWidth <= 0 || screenHeight <= 0) return false
        return width >= screenWidth * 0.9 && height >= screenHeight * 0.6
    }

    fun isWatched(packageName: String, extra: Map<String, List<String>>): Boolean =
        packageName in shortVideoApps || packageName in facebookApps ||
            builtInScreens.containsKey(packageName) || extra.containsKey(packageName)

    /** Seen at most this long ago = still watching (events come in bursts). */
    const val MAX_GAP_MS = 10_000L

    /** Watching time after one more sighting at [nowMs]. */
    fun accumulate(usedMs: Long, lastSeenAtMs: Long, nowMs: Long): Long {
        val gap = nowMs - lastSeenAtMs
        return if (lastSeenAtMs > 0 && gap in 1..MAX_GAP_MS) usedMs + gap else usedMs
    }

    fun shouldClose(mode: Mode, usedMs: Long, limitMinutes: Int): Boolean = when (mode) {
        Mode.OFF -> false
        Mode.BLOCK -> true
        Mode.LIMIT -> usedMs >= limitMinutes * 60_000L
    }
}

/**
 * Browser address bars: blocked words in a search or address close the page.
 * The DNS filter already blocks the sites; this catches searches. The list is
 * short and hand-picked (English, Banglish and Bangla) so ordinary words,
 * medical or school topics are not caught. Matching is by whole words.
 */
object BrowserKeywordPolicy {
    /** Browser package to its address bar's view ids. */
    val addressBars: Map<String, List<String>> = mapOf(
        "com.android.chrome" to listOf("com.android.chrome:id/url_bar", "com.android.chrome:id/search_box_text"),
        "com.chrome.beta" to listOf("com.chrome.beta:id/url_bar"),
        "com.brave.browser" to listOf("com.brave.browser:id/url_bar"),
        "com.microsoft.emmx" to listOf("com.microsoft.emmx:id/url_bar"),
        "com.kiwibrowser.browser" to listOf("com.kiwibrowser.browser:id/url_bar"),
        "com.sec.android.app.sbrowser" to listOf(
            "com.sec.android.app.sbrowser:id/location_bar_edit_text",
            "com.sec.android.app.sbrowser:id/sbrowser_url_bar"
        ),
        "com.opera.browser" to listOf("com.opera.browser:id/url_field"),
        "com.opera.mini.native" to listOf("com.opera.mini.native:id/url_field"),
        "org.mozilla.firefox" to listOf(
            "org.mozilla.firefox:id/mozac_browser_toolbar_url_view",
            "org.mozilla.firefox:id/mozac_browser_toolbar_edit_url_view"
        ),
        "com.UCMobile.intl" to listOf("com.UCMobile.intl:id/address_bar_text"),
        "com.mi.globalbrowser" to listOf("com.mi.globalbrowser:id/url"),
        "com.duckduckgo.mobile.android" to listOf("com.duckduckgo.mobile.android:id/omnibarTextInput"),
        "com.google.android.googlequicksearchbox" to listOf(
            "com.google.android.googlequicksearchbox:id/search_box",
            "com.google.android.googlequicksearchbox:id/googleapp_search_box"
        )
    )

    /** Single words (whole words only). */
    private val words = setOf(
        "porn", "porno", "pornography", "pornhub", "xvideos", "xvideo", "xnxx", "xhamster",
        "redtube", "youporn", "brazzers", "hentai", "nsfw", "onlyfans", "nude", "nudes",
        "xxx", "chudachudi", "chodachudi", "choda", "chuda", "panu",
        // Bangla
        "চটি", "চোদা", "চুদা", "চোদাচুদি", "চুদাচুদি", "পর্ন", "পর্নো", "ন্যাংটা", "নেংটা", "উলঙ্গ"
    )

    /** Phrases (whole words, in this order). */
    private val phrases = listOf(
        "sex video", "sex videos", "sexy video", "sexy videos", "blue film", "bf video",
        "choti golpo", "bangla choti", "desi sex", "hot sex", "18+ video", "nude video",
        "সেক্স ভিডিও", "যৌন ভিডিও", "বাংলা চটি", "চটি গল্প", "নগ্ন ছবি", "নগ্ন ভিডিও"
    )

    /** Lower case, NFC, no zero-width joiners, words joined by single spaces. */
    fun normalize(text: String): String {
        val nfc = Normalizer.normalize(text, Normalizer.Form.NFC).lowercase()
        val sb = StringBuilder(nfc.length)
        for (ch in nfc) {
            when {
                ch == '‌' || ch == '‍' -> Unit
                isWordChar(ch) -> sb.append(ch)
                else -> sb.append(' ')
            }
        }
        return sb.toString().trim().replace(Regex(" +"), " ")
    }

    private fun isWordChar(ch: Char): Boolean {
        if (ch.isLetterOrDigit() || ch == '+') return true
        val type = Character.getType(ch)
        // Bangla vowel signs and the hasanta are marks, not letters.
        return type == Character.NON_SPACING_MARK.toInt() || type == Character.COMBINING_SPACING_MARK.toInt()
    }

    fun isBlocked(text: String?): Boolean {
        if (text.isNullOrBlank()) return false
        val norm = normalize(text)
        if (norm.isEmpty()) return false
        if (norm.split(' ').any { it in words }) return true
        val padded = " $norm "
        return phrases.any { padded.contains(" $it ") }
    }
}

/**
 * Hard mode with a mentor (filter guard): the filter can't be switched off
 * behind the app's back. Leaves Android's VPN prompts (another VPN asking to
 * start, our own disconnect dialog) and the Settings pages that would stop
 * this app (App info, uninstall, its accessibility switch, VPN). Every other
 * page stays usable, and the app itself can always turn the filter off (with
 * the 5-minute wait of hard mode).
 */
object FilterGuardPolicy {
    /** Android's VPN consent and disconnect dialogs. */
    const val VPN_DIALOGS = "com.android.vpndialogs"

    /** Words of the pages that stop or remove an app. */
    private val dangerWords = listOf(
        "force stop", "uninstall", "disable", "vpn", "shortcut", "clear data", "clear storage",
        "জোর করে থামান", "জোরপূর্বক থামান", "আনইনস্টল", "বন্ধ করুন", "নিষ্ক্রিয়", "শর্টকাট", "ভিপিএন"
    )

    fun shouldLeave(
        packageName: String?,
        className: String?,
        texts: List<String>,
        ownPackage: String,
        appLabel: String,
        mentionsUsFound: Boolean,
        windowStateChange: Boolean
    ): Boolean {
        val pkg = packageName ?: return false
        if (pkg == ownPackage) return false
        if (pkg == VPN_DIALOGS) return true
        if (pkg == "android" || pkg == "com.android.systemui") return false
        val lowered = texts.map { it.lowercase() }
        val label = appLabel.lowercase()
        val mentionsUs = mentionsUsFound ||
            lowered.any { (label.isNotEmpty() && it.contains(label)) || it.contains(ownPackage) }
        if (!mentionsUs) return false
        if (AlarmGuardPolicy.isInstallerPackage(pkg)) return true
        val cls = className?.lowercase() ?: ""
        if (AlarmGuardPolicy.isLauncherPackage(pkg)) {
            if (!windowStateChange) return false
            return cls.contains("uninstall") ||
                lowered.any { t -> AlarmGuardPolicy.uninstallWords.any { t.contains(it) } }
        }
        if (!AlarmGuardPolicy.isWatchedPackage(pkg)) return false
        if (cls.contains("installedappdetails") || cls.contains("appinfo") || cls.contains("deviceadmin")) return true
        return lowered.any { t -> dangerWords.any { t.contains(it) } }
    }
}
