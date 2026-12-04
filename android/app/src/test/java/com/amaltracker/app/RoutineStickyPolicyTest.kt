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
}
