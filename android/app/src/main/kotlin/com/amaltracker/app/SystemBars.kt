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

    /**
     * Never throws: the bars are cosmetic, and a crash here closed the
     * Durood/Istighfar and reminder screens (4104, Play vitals 2026-12-08:
     * NullPointerException in SystemBars.apply on Android 15+, where
     * `window.insetsController` was read before the activity had a decor
     * view; it runs before setContentView). The decor view is made first.
     */
    fun apply(activity: Activity) {
        try {
            applyBars(activity)
        } catch (error: Throwable) {
            android.util.Log.w("SystemBars", "system bars not styled", error)
        }
    }

    private fun applyBars(activity: Activity) {
        val window = activity.window ?: return
        window.setBackgroundDrawable(ColorDrawable(BACKGROUND))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
            // getDecorView() makes the decor view, which the insets
            // controller and android.R.id.content need.
            val decor = window.decorView
            // Light icons on the dark background.
            decor.windowInsetsController?.setSystemBarsAppearance(
                0,
                WindowInsetsController.APPEARANCE_LIGHT_STATUS_BARS or
                    WindowInsetsController.APPEARANCE_LIGHT_NAVIGATION_BARS,
            )
            val content = decor.findViewById<View>(android.R.id.content) ?: return
            content.setOnApplyWindowInsetsListener { view, insets ->
                try {
                    val bars = insets.getInsets(
                        WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout(),
                    )
                    view.setPadding(bars.left, bars.top, bars.right, bars.bottom)
                } catch (error: Throwable) {
                    android.util.Log.w("SystemBars", "insets not applied", error)
                }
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
