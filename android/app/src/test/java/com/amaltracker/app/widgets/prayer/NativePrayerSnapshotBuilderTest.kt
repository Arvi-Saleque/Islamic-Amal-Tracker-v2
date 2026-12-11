package com.amaltracker.app.widgets.prayer

import com.amaltracker.app.widgets.PrayerWidgetDataStore
import com.amaltracker.app.widgets.PrayerWidgetDataStore.SnapshotResolution
import com.amaltracker.app.widgets.PrayerWidgetRefreshScheduler
import com.amaltracker.app.widgets.PrayerWidgetRenderer
import java.time.LocalDate
import java.time.ZoneId
import java.time.ZonedDateTime
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class NativePrayerSnapshotBuilderTest {

    private val dhaka: ZoneId = ZoneId.of("Asia/Dhaka")
    private val configJson: JSONObject = loadParityFixture().getJSONObject("sampleEngineConfig")
    private val config: PrayerEngineConfig = PrayerEngineConfig.parse(configJson.toString())!!

    // 2026-10-14 is a Wednesday, 2026-10-16 a Friday.
    private val wednesday = LocalDate.of(2026, 10, 14)
    private val friday = LocalDate.of(2026, 10, 16)

    // --- Config parsing ---------------------------------------------------

    @Test
    fun `missing, malformed or foreign-schema configs are ignored`() {
        assertNull(PrayerEngineConfig.parse(null))
        assertNull(PrayerEngineConfig.parse(""))
        assertNull(PrayerEngineConfig.parse("{not json"))
        assertNull(PrayerEngineConfig.parse(JSONObject(configJson.toString()).put("schemaVersion", 2).toString()))
        assertNull(PrayerEngineConfig.parse(JSONObject(configJson.toString()).apply { remove("calculation") }.toString()))
    }

    @Test
    fun `the location timezone is optional and validated`() {
        assertNull("no zone means the device zone", config.zoneId)
        val withZone = PrayerEngineConfig.parse(JSONObject(configJson.toString()).put("timezone", "Asia/Dhaka").toString())!!
        assertEquals(ZoneId.of("Asia/Dhaka"), withZone.zoneId)
        val badZone = PrayerEngineConfig.parse(JSONObject(configJson.toString()).put("timezone", "Not/AZone").toString())!!
        assertNull(badZone.zoneId)
    }

    // --- Snapshot shape ---------------------------------------------------

    @Test
    fun `builds the twelve windows of the day in order`() {
        val snapshot = build(wednesday)
        val prayers = snapshot.getJSONArray("prayers")
        assertEquals(
            listOf(
                "tahajjudNight", "fajr", "forbiddenSunrise", "ishraq", "chasht", "forbiddenZawal",
                "dhuhr", "asr", "forbiddenSunset", "maghrib", "isha", "tahajjudNight"
            ),
            prayers.objects().map { it.getString("prayerKey") }
        )
        assertEquals(NativePrayerSnapshotBuilder.SOURCE_NATIVE, snapshot.getString("source"))
        assertEquals("2026-10-14", snapshot.getString("snapshotDateIso"))

        val windows = prayers.objects()
        // The first night window starts at last night's Islamic midnight, before 00:00.
        val lastNight = PrayerTimeEngine.calculate(config.calculation, wednesday.minusDays(1), dhaka)
        val today = PrayerTimeEngine.calculate(config.calculation, wednesday, dhaka)
        val lastNightMidnight = PrayerWindowResolver.islamicMidnight(lastNight.maghrib, lastNight.isha, today.fajr)
        assertEquals(lastNightMidnight.millis(), windows.first().getLong("startMillis"))
        assertTrue(lastNightMidnight.millis() < wednesday.atStartOfDay(dhaka).millis())
        windows.zipWithNext().forEach { (a, b) ->
            assertEquals("windows are contiguous", a.getLong("endMillis"), b.getLong("startMillis"))
        }
        // Theme and static texts come from the app's template.
        assertEquals(
            configJson.getJSONObject("snapshotTemplate").getString("undoLabel"),
            snapshot.getString("undoLabel")
        )
    }

    @Test
    fun `window times match the engine and use the app's clock format`() {
        val fajr = build(wednesday).prayer("fajr")
        val times = PrayerTimeEngine.calculate(config.calculation, wednesday, dhaka)
        assertEquals(times.fajr.millis(), fajr.getLong("startMillis"))
        assertEquals(times.sunrise.millis(), fajr.getLong("endMillis"))
        assertEquals(config.clockFormat.format(times.fajr), fajr.getString("startText"))
        // Asr's window gives way at the makruh time, but it shows (and counts
        // down to) the waqt end at Maghrib.
        val asr = build(wednesday).prayer("asr")
        assertEquals(times.maghrib.minusMinutes(config.windowRules.sunsetForbiddenMinutes).millis(), asr.getLong("endMillis"))
        assertEquals(times.maghrib.millis(), asr.getLong("waqtEndMillis"))
        assertEquals(config.clockFormat.format(times.maghrib), asr.getString("endText"))
    }

    @Test
    fun `fard windows carry their parts, other windows none`() {
        val snapshot = build(wednesday)
        for (prayer in snapshot.getJSONArray("prayers").objects()) {
            val key = prayer.getString("prayerKey")
            val parts = prayer.getJSONArray("parts")
            when (key) {
                "fajr", "dhuhr", "asr", "maghrib", "isha" -> {
                    assertTrue("$key has parts", parts.length() > 0)
                    assertEquals("$key has one primary", 1, parts.objects().count { it.optBoolean("isPrimary") })
                    parts.objects().forEach {
                        assertEquals("not_marked", it.getString("status"))
                        assertTrue(it.getBoolean("isActionEnabled"))
                        assertFalse("today's parts carry no date", it.has("dateIso"))
                    }
                }
                "tahajjudNight" -> Unit
                else -> assertEquals("$key has no parts", 0, parts.length())
            }
        }
    }

    @Test
    fun `night windows offer Isha - yesterday's before Fajr, today's after midnight`() {
        val prayers = build(wednesday).getJSONArray("prayers").objects()
        val early = prayers.first()
        val late = prayers.last()

        assertEquals(config.labels.nightIsha, early.getString("prayerLabel"))
        early.getJSONArray("parts").objects().forEach {
            assertTrue(it.getString("id").startsWith(NativePrayerSnapshotBuilder.PREVIOUS_DAY_PART_PREFIX))
            assertEquals("2026-10-13", it.getString("dateIso"))
            assertEquals("isha", it.getString("prayerKey"))
        }

        assertEquals(config.labels.nightIsha, late.getString("prayerLabel"))
        val ishaIds = prayers.first { it.getString("prayerKey") == "isha" }
            .getJSONArray("parts").objects().map { it.getString("id") }
        assertEquals(ishaIds, late.getJSONArray("parts").objects().map { it.getString("id") })
        late.getJSONArray("parts").objects().forEach { assertFalse(it.has("dateIso")) }
    }

    @Test
    fun `Friday Dhuhr becomes Jumu'ah`() {
        val dhuhr = build(friday).prayer("dhuhr")
        assertTrue(dhuhr.getBoolean("isJumuah"))
        assertEquals(config.jumuah!!.label, dhuhr.getString("prayerLabel"))
        val fard = dhuhr.getJSONArray("parts").objects().first { it.optBoolean("isPrimary") }
        assertEquals(2, fard.getInt("rakat"))

        assertFalse(build(wednesday).prayer("dhuhr").getBoolean("isJumuah"))
    }

    @Test
    fun `Jumu'ah stays Dhuhr when tracking is off`() {
        val noJumuah = PrayerEngineConfig.parse(
            JSONObject(configJson.toString()).apply { remove("jumuah") }.put("jumuahTrackingEnabled", false).toString()
        )!!
        val dhuhr = NativePrayerSnapshotBuilder.build(noJumuah, friday, dhaka, noon(friday), null, null)
            .snapshot.prayer("dhuhr")
        assertFalse(dhuhr.getBoolean("isJumuah"))
    }

    // --- Statuses -----------------------------------------------------------

    @Test
    fun `widget marks the app has not applied yet show as done`() {
        val pending = JSONArray()
            .put(mark("2026-10-14", "fajr", "fard"))
            .put(mark("2026-10-14", "dhuhr", "fard_jamaah"))
            .put(mark("2026-10-13", "fajr", "fard")) // another day: ignored
        val snapshot = build(wednesday, pending = pending)

        val fajrFard = snapshot.prayer("fajr").primaryPart()
        assertEquals("prayed", fajrFard.getString("status"))
        assertFalse(fajrFard.getBoolean("isActionEnabled"))
        assertEquals("jamaah", snapshot.prayer("dhuhr").primaryPart().getString("status"))
        assertEquals("not_marked", snapshot.prayer("asr").primaryPart().getString("status"))

        val fard = snapshot.getJSONArray("todayFardStatuses").objects().associate {
            it.getString("prayerKey") to it.getString("status")
        }
        assertEquals(
            mapOf(
                "fajr" to "prayed", "dhuhr" to "jamaah", "asr" to "not_marked",
                "maghrib" to "not_marked", "isha" to "not_marked"
            ),
            fard
        )
    }

    @Test
    fun `undo cancels the latest widget mark`() {
        val pending = JSONArray()
            .put(mark("2026-10-14", "fajr", "fard"))
            .put(mark("2026-10-14", "dhuhr", "fard"))
            .put(JSONObject().put("type", "undo_last_prayer_widget_action"))
        val snapshot = build(wednesday, pending = pending)
        assertEquals("prayed", snapshot.prayer("fajr").primaryPart().getString("status"))
        assertEquals("not_marked", snapshot.prayer("dhuhr").primaryPart().getString("status"))
    }

    @Test
    fun `yesterday's Isha keeps its statuses from yesterday's snapshot`() {
        val yesterday = build(wednesday.minusDays(1), pending = JSONArray().put(mark("2026-10-13", "isha", "fard")))
        val today = build(wednesday, previous = yesterday)

        val early = today.getJSONArray("prayers").getJSONObject(0)
        val fard = early.primaryPart()
        assertEquals("prayed", fard.getString("status"))
        assertFalse(fard.getBoolean("isActionEnabled"))
        // Today's Isha is untouched.
        assertEquals("not_marked", today.prayer("isha").primaryPart().getString("status"))
    }

    @Test
    fun `a stale previous snapshot does not leak into yesterday's Isha`() {
        val twoDaysAgo = build(wednesday.minusDays(2), pending = JSONArray().put(mark("2026-10-12", "isha", "fard")))
        val today = build(wednesday, previous = twoDaysAgo)
        assertEquals("not_marked", today.getJSONArray("prayers").getJSONObject(0).primaryPart().getString("status"))
    }

    // --- Refresh moments and missed prayers -------------------------------

    @Test
    fun `transitions cover every window start up to the next midnight`() {
        val day = NativePrayerSnapshotBuilder.build(config, wednesday, dhaka, noon(wednesday), null, null)
        val nextMidnight = wednesday.plusDays(1).atStartOfDay(dhaka).millis()
        assertEquals(13, day.transitionMillis.size)
        assertEquals(day.transitionMillis.sorted(), day.transitionMillis)
        assertEquals(nextMidnight, day.transitionMillis.last())
        val starts = day.snapshot.getJSONArray("prayers").objects().map { it.getLong("startMillis") }.toSet()
        assertTrue(day.transitionMillis.containsAll(starts))
    }

    @Test
    fun `missed prayers are listed live from their deadlines`() {
        val day = NativePrayerSnapshotBuilder.build(
            config, wednesday, dhaka, noon(wednesday), null,
            JSONArray().put(mark("2026-10-14", "fajr", "fard"))
        )
        val snapshot = PrayerWidgetDataStore.parseSnapshotOrNull(day.snapshot)!!
        val times = PrayerTimeEngine.calculate(config.calculation, wednesday, dhaka)
        val labels = config.labels

        assertEquals(labels.none, PrayerWidgetRenderer.missedPrayersText(snapshot, times.dhuhr.millis()))
        assertEquals(
            config.templateFor("dhuhr", false)!!.label,
            PrayerWidgetRenderer.missedPrayersText(snapshot, times.asr.millis())
        )
        assertEquals(
            listOf("dhuhr", "asr", "maghrib").joinToString(", ") { config.templateFor(it, false)!!.label },
            PrayerWidgetRenderer.missedPrayersText(snapshot, times.isha.plusMinutes(1).millis())
        )
    }

    @Test
    fun `refreshes cover every remaining window boundary and midnight`() {
        val day = NativePrayerSnapshotBuilder.build(config, wednesday, dhaka, noon(wednesday), null, null)
        val snapshot = PrayerWidgetDataStore.parseSnapshotOrNull(day.snapshot)!!
        val now = noon(wednesday).millis()
        val midnight = wednesday.plusDays(1).atStartOfDay(dhaka).millis()

        val times = PrayerWidgetRefreshScheduler.upcomingRefreshTimes(snapshot, now, midnight)

        assertEquals(times.sorted(), times)
        assertTrue(times.all { it > now })
        assertTrue(midnight in times)
        val maghrib = snapshot.prayers.first { it.prayerKey == "maghrib" }
        assertTrue("Maghrib start is refreshed", maghrib.startMillis in times)
        val upcomingStarts = snapshot.prayers.map { it.startMillis }.filter { it > now }
        assertTrue(times.containsAll(upcomingStarts))
        assertTrue("fits the alarm budget", times.size <= 16)
    }

    @Test
    fun `a boundary only seconds away still gets its refresh alarm`() {
        val day = NativePrayerSnapshotBuilder.build(config, wednesday, dhaka, noon(wednesday), null, null)
        val snapshot = PrayerWidgetDataStore.parseSnapshotOrNull(day.snapshot)!!
        val maghrib = snapshot.prayers.first { it.prayerKey == "maghrib" }.startMillis
        val midnight = wednesday.plusDays(1).atStartOfDay(dhaka).millis()

        for (secondsBefore in listOf(1L, 10L, 29L, 30L, 31L)) {
            val now = maghrib - secondsBefore * 1_000L
            val upcoming = PrayerWidgetRefreshScheduler.upcomingRefreshTimes(snapshot, now, midnight)
            val alarms = PrayerWidgetRefreshScheduler.alarmTimes(upcoming, now)
            assertTrue("Maghrib refresh kept ${secondsBefore}s before", maghrib in alarms)
        }

        val atMaghrib = PrayerWidgetRefreshScheduler.alarmTimes(listOf(maghrib, midnight), maghrib)
        assertEquals("a boundary that has arrived is not re-armed", listOf(midnight), atMaghrib)
    }

    @Test
    fun `alarm times stay within the alarm budget`() {
        val now = noon(wednesday).millis()
        val many = (1..40).map { now + it * 60_000L }
        val alarms = PrayerWidgetRefreshScheduler.alarmTimes(listOf(now - 1L) + many, now)
        assertEquals(many.take(16), alarms)
    }

    // --- Snapshot resolution ----------------------------------------------

    @Test
    fun `today's stored snapshot is used as is`() {
        val stored = JSONObject().put("snapshotDateIso", "2026-10-14").put("prayers", JSONArray())
        val result = PrayerWidgetDataStore.resolveSnapshotJson(
            stored.toString(), configJson.toString(), null, noon(wednesday)
        )
        assertTrue(result is SnapshotResolution.Stored)
        assertEquals("2026-10-14", (result as SnapshotResolution.Stored).json!!.getString("snapshotDateIso"))
    }

    @Test
    fun `an old snapshot is replaced by a calculated one`() {
        val stored = build(wednesday.minusDays(3))
        val result = PrayerWidgetDataStore.resolveSnapshotJson(
            stored.toString(), configJson.toString(), null, noon(wednesday)
        )
        assertTrue(result is SnapshotResolution.Generated)
        val snapshot = (result as SnapshotResolution.Generated).day.snapshot
        assertEquals("2026-10-14", snapshot.getString("snapshotDateIso"))
        assertNotNull(PrayerWidgetDataStore.parseSnapshotOrNull(snapshot))
    }

    @Test
    fun `without a usable config the old snapshot is kept`() {
        val stored = JSONObject().put("snapshotDateIso", "2026-10-10")
        for (configRaw in listOf(null, "{}", "garbage")) {
            val result = PrayerWidgetDataStore.resolveSnapshotJson(stored.toString(), configRaw, null, noon(wednesday))
            assertTrue(result is SnapshotResolution.Stored)
            assertEquals("2026-10-10", (result as SnapshotResolution.Stored).json!!.getString("snapshotDateIso"))
        }
        val nothing = PrayerWidgetDataStore.resolveSnapshotJson(null, null, null, noon(wednesday))
        assertNull((nothing as SnapshotResolution.Stored).json)
    }

    @Test
    fun `the no-location snapshot keeps asking for a location on later days`() {
        // No location: the app saves needsLocation and no engine config.
        val stored = JSONObject().put("snapshotDateIso", "2026-10-10").put("needsLocation", true)
        val result = PrayerWidgetDataStore.resolveSnapshotJson(stored.toString(), null, null, noon(wednesday))
        val json = (result as SnapshotResolution.Stored).json!!
        assertTrue(PrayerWidgetDataStore.parseSnapshotOrNull(json)!!.needsLocation)
        // Old snapshots have no such field; calculated ones never need a location.
        assertFalse(PrayerWidgetDataStore.parseSnapshotOrNull(JSONObject().put("snapshotDateIso", "2026-10-10"))!!.needsLocation)
        val day = NativePrayerSnapshotBuilder.build(config, wednesday, dhaka, noon(wednesday), null, null)
        assertFalse(PrayerWidgetDataStore.parseSnapshotOrNull(day.snapshot)!!.needsLocation)
    }

    @Test
    fun `a corrupt pending list does not block the widget`() {
        val result = PrayerWidgetDataStore.resolveSnapshotJson(null, configJson.toString(), "[oops", noon(wednesday))
        assertTrue(result is SnapshotResolution.Generated)
    }

    @Test
    fun `the same inputs give the same snapshot`() {
        val a = build(wednesday)
        val b = build(wednesday)
        assertEquals(a.toString(), b.toString())
    }

    // --- Helpers ----------------------------------------------------------

    private fun noon(date: LocalDate): ZonedDateTime = date.atTime(12, 0).atZone(dhaka)

    private fun build(date: LocalDate, previous: JSONObject? = null, pending: JSONArray? = null): JSONObject =
        NativePrayerSnapshotBuilder.build(config, date, dhaka, noon(date), previous, pending).snapshot

    private fun mark(dateIso: String, prayerKey: String, partType: String) = JSONObject()
        .put("type", "mark_prayer_part")
        .put("dateIso", dateIso)
        .put("prayerKey", prayerKey)
        .put("partType", partType)

    private fun JSONObject.prayer(key: String): JSONObject =
        getJSONArray("prayers").objects().first { it.getString("prayerKey") == key }

    private fun JSONObject.primaryPart(): JSONObject =
        getJSONArray("parts").objects().first { it.optBoolean("isPrimary") }

    @Test
    fun `row labels and fard buttons come from the snapshot, English by default`() {
        val day = NativePrayerSnapshotBuilder.build(config, wednesday, dhaka, noon(wednesday), null, null)
        val json = JSONObject(day.snapshot.toString())
        for (key in listOf("rowFardLabel", "rowExtraLabel", "rowMissedLabel", "fardJamaahShort", "fardAwalShort", "fardLateShort")) {
            json.remove(key)
        }
        val old = PrayerWidgetDataStore.parseSnapshotOrNull(json)!!
        assertEquals("FARD:", old.rowFardLabel)
        assertEquals("MISSED:", old.rowMissedLabel)
        assertEquals("J", old.fardJamaahShort)

        json.put("rowFardLabel", "\u09ab\u09b0\u099c:").put("fardJamaahShort", "\u099c\u09be")
        val bangla = PrayerWidgetDataStore.parseSnapshotOrNull(json)!!
        assertEquals("\u09ab\u09b0\u099c:", bangla.rowFardLabel)
        assertEquals("\u099c\u09be", bangla.fardJamaahShort)
    }

    private fun JSONArray.objects(): List<JSONObject> = (0 until length()).map { getJSONObject(it) }
}
