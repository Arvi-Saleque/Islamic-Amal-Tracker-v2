package com.amaltracker.app

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Daily Quran Journey J0: the snapshot Dart writes and the reader's rules. */
class QuranLockPolicyTest {
    private fun snapshotJson(version: Int = 1, ayahs: Int = 3, start: Int = 0): String {
        val list = JSONArray()
        for (i in 1..ayahs) {
            list.put(JSONObject().put("s", 2).put("a", 254 + i).put("ar", "آية $i").put("tr", if (i == 1) "" else "অর্থ $i").put("l", "আল-বাকারা ২:${254 + i}"))
        }
        return JSONObject()
            .put("v", version)
            .put("owner", "user-1")
            .put("day", "2026-12-24")
            .put("ayahs", list)
            .put("start", start)
            .put("targetSeconds", 180)
            .put("doneSeconds", 40)
            .put("fontAsset", "assets/fonts/Arabic/hafs.18.ttf")
            .put("arabicSize", 32.0)
            .put("translationSize", 17.0)
            .put(
                "palette",
                JSONObject()
                    .put("bg", 0xFFFDFBF6L)
                    .put("surface", 0xFFFFFFFFL)
                    .put("text", 0xFF1E1E1EL)
                    .put("muted", 0xFF6B6B6BL)
                    .put("accent", 0xFFB58A2EL)
                    .put("onAccent", 0xFFFFFFFFL)
                    .put("border", 0xFFE5E0D6L)
                    .put("dark", false),
            )
            .put("labels", JSONObject().put("start", "শুরু").put("digits", "০১২৩৪৫৬৭৮৯"))
            .put("bn", true)
            .toString()
    }

    @Test
    fun readsTheSnapshotDartWrites() {
        val snap = QuranLockPolicy.parseSnapshot(snapshotJson())
        assertNotNull(snap)
        snap!!
        assertEquals(3, snap.ayahs.size)
        assertEquals(255, snap.ayahs[0].ayah)
        assertNull(snap.ayahs[0].translation)
        assertEquals("অর্থ 2", snap.ayahs[1].translation)
        assertEquals(0xFFB58A2EL.toInt(), snap.palette.accent)
        assertFalse(snap.palette.dark)
        assertEquals("শুরু", snap.label("start", "Start"))
        assertEquals("Pause", snap.label("pause", "Pause"))
        assertTrue(snap.bangla)
    }

    @Test
    fun refusesOtherVersionsAndBrokenJson() {
        assertNull(QuranLockPolicy.parseSnapshot(snapshotJson(version = 2)))
        assertNull(QuranLockPolicy.parseSnapshot(snapshotJson(ayahs = 0)))
        assertNull(QuranLockPolicy.parseSnapshot("{"))
        assertNull(QuranLockPolicy.parseSnapshot(null))
    }

    @Test
    fun startIndexStaysInside() {
        val snap = QuranLockPolicy.parseSnapshot(snapshotJson(start = 9))!!
        assertEquals(2, snap.startIndex)
        assertEquals(1, QuranLockPolicy.startIndex(snap, 1))
        assertEquals(2, QuranLockPolicy.startIndex(snap, -1))
        assertEquals(2, QuranLockPolicy.startIndex(snap, 7))
    }

    @Test
    fun minutesLeftRoundUpAndTargetReached() {
        assertEquals(3, QuranLockPolicy.minutesLeft(180, 40, 0))
        assertEquals(1, QuranLockPolicy.minutesLeft(180, 40, 139))
        assertEquals(0, QuranLockPolicy.minutesLeft(180, 40, 140))
        assertFalse(QuranLockPolicy.targetReached(180, 40, 139))
        assertTrue(QuranLockPolicy.targetReached(180, 40, 140))
        assertFalse(QuranLockPolicy.targetReached(0, 0, 999))
    }

    @Test
    fun digitsInTheAppLanguage() {
        assertEquals("২৫", QuranLockPolicy.localize(25, "০১২৩৪৫৬৭৮৯"))
        assertEquals("25", QuranLockPolicy.localize(25, "bad"))
    }

    @Test
    fun eventQueueKeepsTheNewest() {
        var raw = ""
        for (i in 1..5) raw = QuranLockPolicy.appendLine(raw, "{\"n\":$i}", max = 3)
        assertEquals(listOf("{\"n\":3}", "{\"n\":4}", "{\"n\":5}"), raw.split('\n'))
    }

    @Test
    fun listenRunsToTheSnapshotsLastAyah() {
        val snap = QuranLockPolicy.parseSnapshot(snapshotJson())
        val args = QuranLockPolicy.listenArgs(snap, 2, 256, "reader")
        assertEquals(2, args.getInt("s"))
        assertEquals(256, args.getInt("a"))
        assertEquals(257, args.getInt("ea"))
        assertTrue(args.getBoolean("bn"))
        val bare = QuranLockPolicy.listenArgs(null, 1, 1, "notification")
        assertFalse(bare.has("es"))
    }

    @Test
    fun clockShowsMinutesAndTwoDigitSeconds() {
        assertEquals("২:০৫", QuranLockPolicy.clock(125, "০১২৩৪৫৬৭৮৯"))
        assertEquals("0:09", QuranLockPolicy.clock(9, "0123456789"))
        assertEquals("0:00", QuranLockPolicy.clock(-3, "0123456789"))
    }
}
