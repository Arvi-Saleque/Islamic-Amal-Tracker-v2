package com.amaltracker.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class MentorUnlockCodeTest {
    private val seed = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"

    @Test
    fun sameCodesAsDart() {
        // Also checked in test/features/mentor/mentor_unlock_code_test.dart.
        assertEquals("981562", MentorUnlockCode.code(seed, 0))
        assertEquals("164622", MentorUnlockCode.code(seed, 1))
        assertEquals("986126", MentorUnlockCode.code(seed, 5_900_000))
        assertEquals("400953", MentorUnlockCode.code(seed, 5_900_001))
    }

    @Test
    fun acceptsTheStepBeforeAndAfter() {
        val now = 5_900_000L * 300_000L + 1_000L
        assertTrue(MentorUnlockCode.matches(listOf("other", seed), "986126", now))
        assertTrue(MentorUnlockCode.matches(listOf(seed), "400 953", now))
        assertFalse(MentorUnlockCode.matches(listOf(seed), "986127", now))
        assertFalse(MentorUnlockCode.matches(listOf(seed), "98612", now))
        assertFalse(MentorUnlockCode.matches(emptyList(), "986126", now))
        // Two steps away no longer works.
        assertFalse(MentorUnlockCode.matches(listOf(seed), "981562", now))
    }

    @Test
    fun hardFlagAndLabels() {
        val config = StrictLockConfig.parse("""{"kind":"focus","hard":true,"labels":{"enterCode":"Code?"}}""")
        assertTrue(config.hard)
        assertEquals("Code?", config.labels.enterCode)
        assertFalse(StrictLockConfig.parse("""{"kind":"focus"}""").hard)
        assertTrue(DailyLimitConfig.parse("""{"apps":{"a":10},"hard":true}""").lock.hard)
    }
}
