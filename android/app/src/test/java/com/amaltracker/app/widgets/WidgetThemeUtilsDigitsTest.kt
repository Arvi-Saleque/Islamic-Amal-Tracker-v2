package com.amaltracker.app.widgets

import org.junit.Assert.assertEquals
import org.junit.Test

class WidgetThemeUtilsDigitsTest {
    @Test
    fun banglaAppGetsBanglaDigits() {
        assertEquals("১২ / ৩৩", WidgetThemeUtils.localizeDigits("12 / 33", "bn"))
        assertEquals("০৯", WidgetThemeUtils.localizeDigits("09", "bn"))
    }

    @Test
    fun otherLanguagesKeepWesternDigits() {
        assertEquals("12 / 33", WidgetThemeUtils.localizeDigits("12 / 33", "en"))
        assertEquals("12", WidgetThemeUtils.localizeDigits("12", null))
    }
}
