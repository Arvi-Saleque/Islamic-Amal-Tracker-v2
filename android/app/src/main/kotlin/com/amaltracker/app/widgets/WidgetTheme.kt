package com.amaltracker.app.widgets

import android.content.Context
import android.content.res.Configuration
import android.graphics.Color
import androidx.annotation.ColorInt
import androidx.core.content.ContextCompat
import com.amaltracker.app.R

data class WidgetThemeColors(
    @ColorInt val backgroundColor: Int,
    @ColorInt val primaryTextColor: Int,
    @ColorInt val secondaryTextColor: Int,
    @ColorInt val accentColor: Int,
    @ColorInt val borderColor: Int,
    @ColorInt val buttonTextColor: Int,
    val isDark: Boolean,
    val cardBackgroundRes: Int,
    val selectedButtonBackgroundRes: Int,
    val unselectedButtonBackgroundRes: Int,
    val badgeBackgroundRes: Int,
    val badgeCircleBackgroundRes: Int,
    val valuePillBackgroundRes: Int,
    val rowSurfaceBackgroundRes: Int
)

object WidgetTheme {
    fun fromPrayerSnapshot(context: Context, snapshot: PrayerWidgetSnapshot): WidgetThemeColors {
        val fallbackDark = isDarkThemeMode(context, snapshot.themeMode)
        return fromSnapshotColors(
            context = context,
            bgColor = snapshot.bgColor,
            primaryTextColor = snapshot.primaryTextColor,
            secondaryTextColor = snapshot.secondaryTextColor,
            accentColor = snapshot.accentColor,
            borderColor = snapshot.borderColor,
            fallbackDark = fallbackDark
        )
    }

    fun fromSnapshotColors(
        context: Context,
        bgColor: String?,
        primaryTextColor: String?,
        secondaryTextColor: String?,
        accentColor: String?,
        borderColor: String?,
        fallbackDark: Boolean = false
    ): WidgetThemeColors {
        val fallback = fallback(context, fallbackDark)
        val background = parseColorOrNull(bgColor) ?: fallback.backgroundColor
        val isDark = isDarkColor(background)
        val family = fallback(context, isDark)
        val accent = parseColorOrNull(accentColor) ?: family.accentColor

        return family.copy(
            backgroundColor = background,
            primaryTextColor = parseColorOrNull(primaryTextColor) ?: family.primaryTextColor,
            secondaryTextColor = parseColorOrNull(secondaryTextColor) ?: family.secondaryTextColor,
            accentColor = accent,
            borderColor = parseColorOrNull(borderColor) ?: family.borderColor
        )
    }

    fun fallback(context: Context, isDark: Boolean): WidgetThemeColors {
        val cardBackgroundRes =
            if (isDark) R.drawable.widget_prayer_background_dark else R.drawable.widget_prayer_background_light
        val selectedButtonBackgroundRes =
            if (isDark) R.drawable.widget_action_button_primary_dark else R.drawable.widget_action_button_primary_light
        val unselectedButtonBackgroundRes =
            if (isDark) R.drawable.widget_action_button_secondary_dark else R.drawable.widget_action_button_secondary_light
        val badgeBackgroundRes =
            if (isDark) R.drawable.widget_badge_background_dark else R.drawable.widget_badge_background_light
        val badgeCircleBackgroundRes =
            if (isDark) R.drawable.widget_badge_circle_dark else R.drawable.widget_badge_circle_light
        val valuePillBackgroundRes =
            if (isDark) R.drawable.widget_value_pill_dark else R.drawable.widget_value_pill_light
        val rowSurfaceBackgroundRes =
            if (isDark) R.drawable.widget_row_surface_dark else R.drawable.widget_row_surface_light

        return WidgetThemeColors(
            backgroundColor = ContextCompat.getColor(
                context,
                if (isDark) R.color.iam_widget_bg_dark else R.color.iam_widget_bg_light
            ),
            primaryTextColor = ContextCompat.getColor(
                context,
                if (isDark) R.color.iam_widget_primary_text_dark else R.color.iam_widget_primary_text_light
            ),
            secondaryTextColor = ContextCompat.getColor(
                context,
                if (isDark) R.color.iam_widget_secondary_text_dark else R.color.iam_widget_secondary_text_light
            ),
            accentColor = ContextCompat.getColor(
                context,
                if (isDark) R.color.iam_widget_accent_dark else R.color.iam_widget_accent_light
            ),
            borderColor = ContextCompat.getColor(
                context,
                if (isDark) R.color.iam_widget_border_dark else R.color.iam_widget_border_light
            ),
            buttonTextColor = ContextCompat.getColor(
                context,
                if (isDark) R.color.iam_widget_button_text_dark else R.color.iam_widget_button_text_light
            ),
            isDark = isDark,
            cardBackgroundRes = cardBackgroundRes,
            selectedButtonBackgroundRes = selectedButtonBackgroundRes,
            unselectedButtonBackgroundRes = unselectedButtonBackgroundRes,
            badgeBackgroundRes = badgeBackgroundRes,
            badgeCircleBackgroundRes = badgeCircleBackgroundRes,
            valuePillBackgroundRes = valuePillBackgroundRes,
            rowSurfaceBackgroundRes = rowSurfaceBackgroundRes
        )
    }

    fun isDarkThemeMode(context: Context, themeMode: String): Boolean {
        val isSystemDark =
            (context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) ==
                Configuration.UI_MODE_NIGHT_YES
        return if (themeMode == "system") {
            isSystemDark
        } else {
            themeMode == "dark" ||
                themeMode == "iamDark" ||
                themeMode == "blackGold" ||
                themeMode == "ramadanEmber" ||
                themeMode == "emeraldEmber" ||
                themeMode == "deepTealNight" ||
                themeMode == "lanternGold"
        }
    }

    @ColorInt
    fun parseColorOrNull(value: String?): Int? {
        if (value.isNullOrBlank()) return null
        return try {
            Color.parseColor(value)
        } catch (_: Exception) {
            null
        }
    }

    fun isDarkColor(@ColorInt color: Int): Boolean {
        val red = Color.red(color) / 255.0
        val green = Color.green(color) / 255.0
        val blue = Color.blue(color) / 255.0
        val luminance = 0.2126 * red + 0.7152 * green + 0.0722 * blue
        return luminance < 0.45
    }
}
