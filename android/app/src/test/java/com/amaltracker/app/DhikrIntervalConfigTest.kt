package com.amaltracker.app

import com.amaltracker.app.widgets.AmalWidgetActionEvent
import java.time.LocalDate
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class DhikrIntervalConfigTest {
    private val raw = """
        {"schemaVersion":1,
         "rules":[
           {"kind":"durood","enabled":true,"intervalMinutes":90,"endMinute":1320,
            "quietSlots":[{"start":840,"end":1020}],"audio":false,"countPerTap":11,
            "trackerItemId":"item-d","fullScreen":true},
           {"kind":"istighfar","enabled":false},
           {"kind":"unknown","enabled":true}
         ],
         "labels":{"duroodTitle":"দরুদ শরীফ","bothTitle":"দরুদ ও ইস্তেগফার","notToday":"আজ আর না"}}
    """.trimIndent()

    @Test
    fun parsesRulesAndLabels() {
        val config = DhikrIntervalConfig.parse(raw)!!
        assertEquals(2, config.kinds.size)
        val durood = config.rule(DhikrIntervalKind.DUROOD)!!
        assertTrue(durood.enabled)
        assertEquals(90, durood.intervalMinutes)
        assertEquals(listOf(DhikrQuietSlot(840, 1020)), durood.quietSlots)
        assertFalse(durood.audio)
        assertEquals("item-d", durood.trackerItemId)
        assertTrue(durood.fullScreen)
        val istighfar = config.rule(DhikrIntervalKind.ISTIGHFAR)!!
        assertFalse(istighfar.enabled)
        assertEquals(60, istighfar.intervalMinutes)
        assertEquals(11, istighfar.countPerTap)
        assertNull(istighfar.trackerItemId)
        assertFalse(istighfar.fullScreen)
        assertEquals("Close", config.labels.close)
        assertTrue(config.anyEnabled)

        assertEquals("দরুদ শরীফ", config.labels.title(listOf(DhikrIntervalKind.DUROOD)))
        assertEquals(
            "দরুদ ও ইস্তেগফার",
            config.labels.title(listOf(DhikrIntervalKind.DUROOD, DhikrIntervalKind.ISTIGHFAR))
        )
        // Missing labels fall back to English.
        assertEquals("Istighfar", config.labels.title(listOf(DhikrIntervalKind.ISTIGHFAR)))
    }

    @Test
    fun plannerRuleCarriesThePause() {
        val config = DhikrIntervalConfig.parse(raw)!!
        val paused = LocalDate.of(2026, 10, 20)
        val rule = config.rule(DhikrIntervalKind.DUROOD)!!.toPlannerRule(paused)
        assertEquals(paused, rule.pausedDate)
        assertEquals(1320, rule.endMinute)
    }

    @Test
    fun unknownSchemaOrJunkIsNull() {
        assertNull(DhikrIntervalConfig.parse(null))
        assertNull(DhikrIntervalConfig.parse("{"))
        assertNull(DhikrIntervalConfig.parse("{\"schemaVersion\":2,\"rules\":[]}"))
        assertFalse(DhikrIntervalConfig.parse("{\"schemaVersion\":1}")!!.anyEnabled)
    }

    @Test
    fun widgetEventCarriesAmountOnlyWhenNotOne() {
        val base = AmalWidgetActionEvent(
            id = "e",
            type = "increment_dhikir_count",
            trackerItemId = "item",
            dateIso = "2026-10-20",
            createdAtIso = "2026-10-20T10:00+06:00"
        )
        assertFalse(base.toJson().has("amount"))
        assertEquals(11, base.copy(amount = 11).toJson().getInt("amount"))
    }
}
