package com.amaltracker.app

import android.app.Activity
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.os.Build
import android.view.View
import android.view.WindowInsets
import android.view.WindowInsetsController

/**
 * The system bars of our own full-screen activities (Durood/Istighfar,
 * full-screen reminder, lock fallback).
 *
 * Android 15 (SDK 35) draws every app edge-to-edge and ignores
 * `window.statusBarColor` / `navigationBarColor`, which Play vitals listed as
 * deprecated calls (2026-12-04). From SDK 35 the window background shows
 * behind the bars and the content is padded by the bars' insets, so the
 * buttons never sit under the navigation bar. Older phones keep the colour
 * calls they need.
 */
internal object SystemBars {
    val BACKGROUND: Int = Color.rgb(8, 35, 38)

    fun apply(activity: Activity) {
        val window = activity.window
        window.setBackgroundDrawable(ColorDrawable(BACKGROUND))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
            // Light icons on the dark background.
            window.insetsController?.setSystemBarsAppearance(
                0,
                WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS or
                    WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS,
            )
            val content = activity.findViewById<View>(android.R.id.content) ?: return
            content.setOnApplyWindowInsetsListener { view, insets ->
                val bars = insets.getInsets(
                    WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout(),
                )
                view.setPadding(bars.left, bars.top, bars.right, bars.bottom)
                insets
            }
            content.requestApplyInsets()
        } else {
            @Suppress("DEPRECATION")
            window.statusBarColor = BACKGROUND
            @Suppress("DEPRECATION")
            window.navigationBarColor = BACKGROUND
        }
    }
}
