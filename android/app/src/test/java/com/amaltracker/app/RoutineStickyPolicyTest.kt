package com.amaltracker.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class RoutineStickyPolicyTest {
    private val json = """
        [
          {"id":"2026-12-04|after_fajr","key":"after_fajr","title":"A","body":"x","start":1000,"end":2000},
          {"id":"2026-12-04|time:b","key":"time:b","title":"B","body":"y","start":1500,"end":3000},
          {"id":"2026-12-05|after_fajr","key":"after_fajr","title":"A","body":"x","start":9000,"end":9500},
          {"id":"bad","key":"","start":1,"end":2},
          {"id":"bad2","key":"k","start":5,"end":5}
        ]
    """.trimIndent()

    @Test
    fun `parse keeps only valid windows`() {
        val windows = RoutineStickyPolicy.parse(json)
        assertEquals(3, windows.size)
        assertTrue(RoutineStickyPolicy.parse("not json").isEmpty())
        assertTrue(RoutineStickyPolicy.parse(null).isEmpty())
    }

    @Test
    fun `active lists the running windows, one per time`() {
        val windows = RoutineStickyPolicy.parse(json)
        assertEquals(listOf("after_fajr"), RoutineStickyPolicy.active(windows, 1200).map { it.key })
        assertEquals(listOf("after_fajr", "time:b"), RoutineStickyPolicy.active(windows, 1600).map { it.key })
        assertEquals(listOf("time:b"), RoutineStickyPolicy.active(windows, 2000).map { it.key })
        assertTrue(RoutineStickyPolicy.active(windows, 5000).isEmpty())
    }

    @Test
    fun `next change is the next start or end`() {
        val windows = RoutineStickyPolicy.parse(json)
        assertEquals(1000L, RoutineStickyPolicy.nextChange(windows, 0))
        assertEquals(1500L, RoutineStickyPolicy.nextChange(windows, 1200))
        assertEquals(9000L, RoutineStickyPolicy.nextChange(windows, 3000))
        assertNull(RoutineStickyPolicy.nextChange(windows, 9500))
    }

    @Test
    fun `notification id is stable and in its own range`() {
        val id = RoutineStickyPolicy.notificationId("after_fajr")
        assertEquals(id, RoutineStickyPolicy.notificationId("after_fajr"))
        assertTrue(id in 75000..76023)
    }

    @Test
    fun `missed are today's ended windows`() {
        val windows = RoutineStickyPolicy.parse(json)
        assertEquals(listOf("after_fajr"), RoutineStickyPolicy.missed(windows, 2500, "2026-12-04").map { it.key })
        assertEquals(2, RoutineStickyPolicy.missed(windows, 9600, "2026-12-04").size)
        assertTrue(RoutineStickyPolicy.missed(windows, 9600, "2026-12-03").isEmpty())
    }

    @Test
    fun `the start alerts only within a few minutes`() {
        val window = RoutineStickyPolicy.parse(json).first()
        assertTrue(RoutineStickyPolicy.alertsAt(window, 1000))
        assertTrue(!RoutineStickyPolicy.alertsAt(window, 1000 + RoutineStickyPolicy.ALERT_GRACE_MILLIS))
        assertTrue(!RoutineStickyPolicy.alertsAt(window, 999))
    }

    @Test
    fun `summary adds what this phone marked and the app has not seen`() {
        val windows = RoutineStickyPolicy.parse(json)
        val config = RoutineSupportConfig(doneToday = 1, totalToday = 4)
        assertEquals(2 to 4, RoutineStickyPolicy.summaryCounts(windows, config, setOf("2026-12-04|time:b"), "2026-12-04"))
        assertEquals(1 to 4, RoutineStickyPolicy.summaryCounts(windows, config, emptySet(), "2026-12-04"))
    }

    @Test
    fun `labels fill numbers with the app's digits`() {
        val config = RoutineSupportConfig.parse(
            """{"doneToday":3,"totalToday":5,"summaryAt":null,"labels":{"digits":"০১২৩৪৫৬৭৮৯","summary":"{t}টার মধ্যে {d}টা"}}"""
        )
        assertNull(config.summaryAt)
        assertEquals("৫টার মধ্যে ৩টা", config.fill(config.label("summary", ""), "d" to 3, "t" to 5))
        assertEquals("12 left", RoutineSupportConfig().fill("{n} left", "n" to 12))
    }

    @Test
    fun `done events are kept with the window`() {
        val windows = RoutineStickyPolicy.parse(
            """[{"id":"d|k","key":"k","name":"Gym","start":1,"end":2,"done":[{"q":"amal","type":"mark_routine_time_done","id":"b"}]}]"""
        )
        assertEquals("Gym", windows.single().name)
        assertEquals(1, windows.single().done?.length())
        assertNull(RoutineStickyPolicy.parse(json).first().done)
    }
}
