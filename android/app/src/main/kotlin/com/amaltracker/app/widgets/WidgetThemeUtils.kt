package com.amaltracker.app.widgets

import android.content.res.ColorStateList
import android.graphics.Color
import android.os.Build
import android.widget.RemoteViews

object WidgetThemeUtils {
    fun parseColor(colorStr: String?, fallback: Int): Int {
        if (colorStr.isNullOrBlank()) return fallback
        return try {
            Color.parseColor(colorStr)
        } catch (_: Exception) {
            fallback
        }
    }

    fun isDarkColor(color: Int): Boolean {
        if (color == Color.TRANSPARENT) return true
        val red = Color.red(color) / 255.0
        val green = Color.green(color) / 255.0
        val blue = Color.blue(color) / 255.0
        val luminance = 0.2126 * red + 0.7152 * green + 0.0722 * blue
        return luminance < 0.45
    }

    /**
     * A chip's base: Android 12+ tints it ([applyViewBackgroundTint]), older
     * phones show the drawable as it is, so the dark theme needs a dark one.
     */
    fun chipBackground(isDark: Boolean): Int =
        if (isDark) com.amaltracker.app.R.drawable.widget_chip_solid_dark
        else com.amaltracker.app.R.drawable.widget_chip_solid

    fun applyViewBackgroundTint(views: RemoteViews, viewId: Int, colorInt: Int) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            views.setColorStateList(viewId, "setBackgroundTintList", ColorStateList.valueOf(colorInt))
        }
    }

    /** [color] with [alpha] (0-255), for soft row and button backgrounds. */
    fun withAlpha(color: Int, alpha: Int): Int =
        Color.argb(alpha, Color.red(color), Color.green(color), Color.blue(color))

    /** Western digits as Bangla ones when the app is in Bangla ([localeCode] "bn"). */
    fun localizeDigits(text: String, localeCode: String?): String {
        if (localeCode != "bn") return text
        val out = StringBuilder(text.length)
        for (ch in text) out.append(if (ch in '0'..'9') ('\u09E6' + (ch - '0')) else ch)
        return out.toString()
    }

    fun applyProgressTint(views: RemoteViews, progressId: Int, progressColor: Int, trackColor: Int) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            views.setColorStateList(progressId, "setProgressTintList", ColorStateList.valueOf(progressColor))
            views.setColorStateList(progressId, "setProgressBackgroundTintList", ColorStateList.valueOf(trackColor))
        }
    }
}
