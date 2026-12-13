package com.amaltracker.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ContentGuardPolicyTest {
    private val own = "com.amaltracker.app"
    private val label = "Amal Tracker"

    @Test
    fun shortsWatchingTimeAddsOnlyShortGaps() {
        assertEquals(0L, ShortsPolicy.accumulate(0L, 0L, 1_000L)) // first sighting
        assertEquals(4_000L, ShortsPolicy.accumulate(1_000L, 10_000L, 13_000L))
        assertEquals(1_000L, ShortsPolicy.accumulate(1_000L, 10_000L, 60_000L)) // left and came back
    }

    @Test
    fun shortsCloseByMode() {
        assertFalse(ShortsPolicy.shouldClose(ShortsPolicy.Mode.OFF, 999_999L, 1))
        assertTrue(ShortsPolicy.shouldClose(ShortsPolicy.Mode.BLOCK, 0L, 15))
        assertFalse(ShortsPolicy.shouldClose(ShortsPolicy.Mode.LIMIT, 14 * 60_000L, 15))
        assertTrue(ShortsPolicy.shouldClose(ShortsPolicy.Mode.LIMIT, 15 * 60_000L, 15))
    }

    @Test
    fun shortsScreensMergeServerSelectors() {
        val extra = mapOf(
            "com.facebook.katana" to listOf("com.facebook.katana:id/reels_viewer"),
            "com.google.android.youtube" to listOf("com.google.android.youtube:id/new_shorts")
        )
        assertTrue(ShortsPolicy.isWatched("com.zhiliaoapp.musically", emptyMap()))
        assertFalse(ShortsPolicy.isWatched("com.facebook.katana", emptyMap()))
        assertTrue(ShortsPolicy.isWatched("com.facebook.katana", extra))
        val yt = ShortsPolicy.screensFor("com.google.android.youtube", extra)
        assertTrue(yt.contains("com.google.android.youtube:id/reel_recycler"))
        assertTrue(yt.contains("com.google.android.youtube:id/new_shorts"))
        assertFalse(ShortsPolicy.isWatched("com.android.chrome", extra))
    }

    @Test
    fun keywordsMatchWholeWordsInBothLanguages() {
        assertTrue(BrowserKeywordPolicy.isBlocked("pornhub.com"))
        assertTrue(BrowserKeywordPolicy.isBlocked("https://www.xvideos.com/abc"))
        assertTrue(BrowserKeywordPolicy.isBlocked("Bangla Choti golpo"))
        assertTrue(BrowserKeywordPolicy.isBlocked("free SEX videos"))
        assertTrue(BrowserKeywordPolicy.isBlocked("বাংলা চটি"))
        assertTrue(BrowserKeywordPolicy.isBlocked("চটি"))
        assertTrue(BrowserKeywordPolicy.isBlocked("সেক্স ভিডিও দেখুন"))
        assertTrue(BrowserKeywordPolicy.isBlocked("18+ video"))
        // Ordinary words and topics stay open.
        assertFalse(BrowserKeywordPolicy.isBlocked("sex education class 9"))
        assertFalse(BrowserKeywordPolicy.isBlocked("Essex weather"))
        assertFalse(BrowserKeywordPolicy.isBlocked("chotto golpo"))
        assertFalse(BrowserKeywordPolicy.isBlocked("চটপটি রেসিপি"))
        assertFalse(BrowserKeywordPolicy.isBlocked("google.com"))
        assertFalse(BrowserKeywordPolicy.isBlocked(""))
        assertFalse(BrowserKeywordPolicy.isBlocked(null))
    }

    @Test
    fun keywordsIgnoreZeroWidthJoiners() {
        assertTrue(BrowserKeywordPolicy.isBlocked("চ‌টি"))
    }

    private fun leave(
        pkg: String,
        texts: List<String>,
        cls: String? = null,
        stateChange: Boolean = true
    ) = FilterGuardPolicy.shouldLeave(pkg, cls, texts, own, label, false, stateChange)

    @Test
    fun guardLeavesVpnDialogsAndPagesThatStopUs() {
        assertTrue(leave(FilterGuardPolicy.VPN_DIALOGS, listOf("Connection request")))
        assertTrue(leave("com.android.settings", listOf("App info", "Amal Tracker", "Force stop", "Uninstall")))
        assertTrue(leave("com.android.settings", listOf("Amal Tracker", "Use Amal Tracker", "Amal Tracker shortcut")))
        assertTrue(leave("com.android.settings", listOf("VPN", "Amal Tracker filter")))
        assertTrue(leave("com.google.android.packageinstaller", listOf("Do you want to uninstall Amal Tracker?")))
        assertTrue(leave("com.miui.home", listOf("Amal Tracker", "Uninstall")))
    }

    @Test
    fun guardKeepsEverythingElseUsable() {
        // Lists that only show our name among others.
        assertFalse(leave("com.android.settings", listOf("Apps", "Amal Tracker", "Calculator", "Chrome")))
        // Pages about other apps.
        assertFalse(leave("com.android.settings", listOf("App info", "YouTube", "Force stop")))
        // Installing another app.
        assertFalse(leave("com.google.android.packageinstaller", listOf("Do you want to install this app?")))
        // The home screen itself, and its content changes.
        assertFalse(leave("com.miui.home", listOf("Amal Tracker", "Chrome")))
        assertFalse(leave("com.miui.home", listOf("Amal Tracker", "Uninstall"), stateChange = false))
        // Power menu and the app itself.
        assertFalse(leave("com.android.systemui", listOf("Power off", "Restart", "Amal Tracker")))
        assertFalse(leave(own, listOf("Amal Tracker", "Uninstall")))
        // Other apps entirely.
        assertFalse(leave("com.whatsapp", listOf("Amal Tracker", "vpn")))
    }

    @Test
    fun configParsesAndDefaults() {
        val c = ContentFilterConfig.parse(
            """
            {"on":true,"safeSearch":false,"youtube":"strict","shorts":"limit","shortsMinutes":20,
             "keywords":true,"guard":true,
             "selectors":[{"package":"com.facebook.katana","viewId":"x:id/reels"},{"package":"","viewId":"y"}],
             "labels":{"notificationTitle":"ফিল্টার চালু"}}
            """.trimIndent()
        )
        assertTrue(c.dnsOn)
        assertFalse(c.safeSearch)
        assertEquals(DnsFilterPolicy.YoutubeMode.STRICT, c.youtube)
        assertEquals(ShortsPolicy.Mode.LIMIT, c.shorts)
        assertEquals(20, c.shortsMinutes)
        assertTrue(c.keywords)
        assertTrue(c.guard)
        assertTrue(c.needsAccessibility)
        assertEquals(listOf("x:id/reels"), c.selectors["com.facebook.katana"])
        assertEquals(1, c.selectors.size)
        assertEquals("ফিল্টার চালু", c.label("notificationTitle", "x"))
        assertEquals("fallback", c.label("missing", "fallback"))

        val empty = ContentFilterConfig.parse("{}")
        assertFalse(empty.dnsOn)
        assertTrue(empty.safeSearch)
        assertEquals(DnsFilterPolicy.YoutubeMode.MODERATE, empty.youtube)
        assertEquals(ShortsPolicy.Mode.OFF, empty.shorts)
        assertFalse(empty.needsAccessibility)
        assertFalse(ContentFilterConfig.parse("not json").dnsOn)
    }
}
