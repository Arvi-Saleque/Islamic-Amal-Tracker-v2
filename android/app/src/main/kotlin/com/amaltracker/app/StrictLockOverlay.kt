package com.amaltracker.app

import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.graphics.PixelFormat
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Build
import android.util.Log
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout

/**
 * The lock screen as a window over the blocked app ("display over other
 * apps"). Used instead of starting [StrictLockActivity] from the service,
 * because phones like ColorOS refuse activity starts from the background
 * even with that permission (logcat: "Background activity launch blocked").
 * Only touched from the main thread (the service's handler and taps).
 */
object StrictLockOverlay {
    private const val TAG = "IamStrict"
    private var root: FrameLayout? = null
    private var screen: StrictLockScreen? = null
    private var focusRequest: AudioFocusRequest? = null

    /** The app the overlay covers, while it is shown. */
    var shownPackage: String? = null
        private set

    fun isShowing(): Boolean = root != null

    /** Covers [pkg]; false only when the window can't be added (then use the activity). */
    fun show(context: Context, pkg: String, limit: Boolean, limitTotal: Boolean): Boolean {
        val app = context.applicationContext
        val existing = root
        val container = existing ?: BackAwareFrame(app) { StrictLockOverlay.goHome(app) }
        screen?.dispose()
        val next = StrictLockScreen(
            context = app,
            blockedPackage = pkg,
            limit = limit,
            limitTotal = limitTotal,
            host = object : StrictLockScreen.Host {
                override fun show(view: View) {
                    container.removeAllViews()
                    container.addView(
                        view,
                        FrameLayout.LayoutParams(
                            FrameLayout.LayoutParams.MATCH_PARENT,
                            FrameLayout.LayoutParams.MATCH_PARENT,
                        ),
                    )
                }

                override fun close() = StrictLockOverlay.hide(app)
                override fun goHome() = StrictLockOverlay.goHome(app)

                // The app is right under the overlay.
                override fun openBlockedApp(pkg: String) = StrictLockOverlay.hide(app)
            },
        )
        screen = next
        // No lock covers it any more (render closed us): nothing to show.
        if (!next.render()) return true
        shownPackage = pkg
        if (existing != null) return true
        val manager = app.getSystemService(Context.WINDOW_SERVICE) as WindowManager
        return try {
            manager.addView(container, layoutParams())
            root = container
            pauseMedia(app)
            Log.i(TAG, "overlay shown over $pkg")
            true
        } catch (error: Exception) {
            Log.w(TAG, "overlay failed", error)
            next.dispose()
            screen = null
            shownPackage = null
            false
        }
    }

    fun hide(context: Context) {
        val view = root ?: return
        root = null
        shownPackage = null
        screen?.dispose()
        screen = null
        val app = context.applicationContext
        try {
            (app.getSystemService(Context.WINDOW_SERVICE) as WindowManager).removeView(view)
        } catch (error: Exception) {
            // Already gone.
        }
        releaseMedia(app)
        Log.i(TAG, "overlay hidden")
    }

    /** Home screen; the overlay goes once the service sees the blocked app left. */
    private fun goHome(context: Context) {
        try {
            context.startActivity(
                Intent(Intent.ACTION_MAIN)
                    .addCategory(Intent.CATEGORY_HOME)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
        } catch (error: Exception) {
            Log.w(TAG, "home failed", error)
        }
    }

    @Suppress("DEPRECATION")
    private fun layoutParams(): WindowManager.LayoutParams {
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            WindowManager.LayoutParams.TYPE_PHONE
        }
        return WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            type,
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.OPAQUE,
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            softInputMode = WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE
        }
    }

    /** The blocked app keeps running under the overlay: ask it to stop playing. */
    @Suppress("DEPRECATION")
    private fun pauseMedia(context: Context) {
        val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build(),
                    )
                    .build()
                focusRequest = request
                audio.requestAudioFocus(request)
            } else {
                audio.requestAudioFocus(null, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
            }
        } catch (error: Exception) {
            // Not important enough to fail the lock.
        }
    }

    @Suppress("DEPRECATION")
    private fun releaseMedia(context: Context) {
        val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                focusRequest?.let { audio.abandonAudioFocusRequest(it) }
            } else {
                audio.abandonAudioFocus(null)
            }
        } catch (error: Exception) {
            // Ignore.
        }
        focusRequest = null
    }

    /** Back on the overlay goes home, like the activity. */
    @SuppressLint("ViewConstructor")
    private class BackAwareFrame(context: Context, private val onBack: () -> Unit) : FrameLayout(context) {
        override fun dispatchKeyEvent(event: KeyEvent): Boolean {
            if (event.keyCode == KeyEvent.KEYCODE_BACK) {
                if (event.action == KeyEvent.ACTION_UP) onBack()
                return true
            }
            return super.dispatchKeyEvent(event)
        }
    }
}
