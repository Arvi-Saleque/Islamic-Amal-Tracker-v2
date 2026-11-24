package com.amaltracker.app

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.os.Looper
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import java.lang.ref.WeakReference

/**
 * Full-screen Durood/Istighfar reminder over the lock screen (only when the
 * user chose full screen). Shows whatever reminder is currently posted and
 * closes when it is handled.
 */
class DhikrIntervalActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setupWindow()
        active = WeakReference(this)
        render()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        // Android turns the screen on only when "turn screen on" changes, so
        // a screen already open does not wake the phone again unless the
        // flag is set afresh.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) setTurnScreenOn(false)
        setupWindow()
        render()
    }

    override fun onDestroy() {
        if (active?.get() === this) active = null
        super.onDestroy()
    }

    private fun setupWindow() {
        val wakeScreen = FullScreenReminderSettings.wakeScreen(this)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(wakeScreen)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED)
            if (wakeScreen) {
                @Suppress("DEPRECATION")
                window.addFlags(WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON)
            }
        }
        window.statusBarColor = Color.rgb(8, 35, 38)
        window.navigationBarColor = Color.rgb(8, 35, 38)
    }

    private val isPreview: Boolean
        get() = intent?.getBooleanExtra(DhikrIntervalReceiver.EXTRA_PREVIEW, false) == true

    private fun render() {
        val config = DhikrIntervalScheduler.config(this)
        val preview = isPreview
        val kinds = if (preview) {
            DhikrIntervalScheduler.previewKinds(this)
        } else {
            DhikrIntervalScheduler.shownKinds(this)
        }
        val windowDate = if (preview) {
            java.time.LocalDate.now()
        } else {
            DhikrIntervalScheduler.shownWindowDate(this)
        }
        if (config == null || kinds.isEmpty() || windowDate == null) {
            finishAndRemoveTask()
            return
        }
        setContentView(buildContent(config, kinds, preview))
    }

    private fun buildContent(
        config: DhikrIntervalConfig,
        kinds: List<DhikrIntervalKind>,
        preview: Boolean
    ): View {
        val density = resources.displayMetrics.density
        fun dp(size: Int): Int = (size * density).toInt()
        val labels = config.labels

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(24), dp(56), dp(24), dp(32))
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(Color.rgb(8, 35, 38), Color.rgb(15, 67, 64), Color.rgb(8, 35, 38))
            )
        }
        root.addView(TextView(this).apply {
            text = ReminderClock.time(
                this@DhikrIntervalActivity,
                System.currentTimeMillis(),
                labels.localeCode
            )
            setTextColor(Color.WHITE)
            textSize = 34f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(16))
        })
        root.addView(TextView(this).apply {
            text = labels.title(kinds)
            setTextColor(Color.rgb(235, 198, 105))
            textSize = 26f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(12))
        })
        root.addView(TextView(this).apply {
            text = labels.body(kinds)
            setTextColor(Color.rgb(220, 232, 230))
            textSize = 18f
            gravity = Gravity.CENTER
            setLineSpacing(0f, 1.2f)
            setPadding(0, 0, 0, dp(32))
        })

        for (kind in kinds) {
            if (config.rule(kind)?.trackerItemId == null) continue
            root.addView(button(labels.done(kind), primary = true) {
                sendBroadcast(
                    Intent(this, DhikrIntervalReceiver::class.java).apply {
                        action = DhikrIntervalReceiver.ACTION_DONE
                        putExtra(DhikrIntervalReceiver.EXTRA_KIND, kind.id)
                        putExtra(DhikrIntervalReceiver.EXTRA_PREVIEW, preview)
                        DhikrIntervalScheduler.shownWindowDate(this@DhikrIntervalActivity)?.let {
                            putExtra(DhikrIntervalReceiver.EXTRA_WINDOW_DATE, it.toString())
                        }
                    }
                )
            })
        }
        root.addView(button(labels.notToday, primary = false) {
            sendBroadcast(
                Intent(this, DhikrIntervalReceiver::class.java).apply {
                    action = DhikrIntervalReceiver.ACTION_NOT_TODAY
                    putExtra(DhikrIntervalReceiver.EXTRA_PREVIEW, preview)
                    DhikrIntervalScheduler.shownWindowDate(this@DhikrIntervalActivity)?.let {
                        putExtra(DhikrIntervalReceiver.EXTRA_WINDOW_DATE, it.toString())
                    }
                }
            )
        })
        // Close only hides the screen; the notification stays.
        root.addView(button(labels.close, primary = false) { finishAndRemoveTask() })

        return ScrollView(this).apply {
            isFillViewport = true
            addView(
                root,
                android.widget.FrameLayout.LayoutParams(
                    android.widget.FrameLayout.LayoutParams.MATCH_PARENT,
                    android.widget.FrameLayout.LayoutParams.MATCH_PARENT
                )
            )
        }
    }

    private fun button(label: String, primary: Boolean, onClick: () -> Unit): Button {
        val density = resources.displayMetrics.density
        fun dp(size: Int): Int = (size * density).toInt()
        return Button(this).apply {
            text = label
            isAllCaps = false
            textSize = 16f
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(if (primary) Color.rgb(8, 35, 38) else Color.WHITE)
            background = GradientDrawable().apply {
                cornerRadius = dp(14).toFloat()
                if (primary) {
                    setColor(Color.rgb(235, 198, 105))
                } else {
                    setColor(Color.TRANSPARENT)
                    setStroke(dp(1), Color.rgb(125, 171, 165))
                }
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(54)
            ).apply { bottomMargin = dp(12) }
            setOnClickListener { onClick() }
        }
    }

    companion object {
        private var active: WeakReference<DhikrIntervalActivity>? = null

        /**
         * Closes a screen still open behind a dark screen before a new
         * reminder is posted, so its full-screen intent starts a fresh one
         * that wakes the phone. A screen left open (nothing tapped, phone
         * locked again) otherwise only got the new intent, and every later
         * reminder stayed off the lock screen.
         */
        fun closeForNewReminder() {
            val activity = active?.get() ?: return
            active = null
            if (Looper.myLooper() == Looper.getMainLooper()) {
                activity.finish()
            } else {
                activity.runOnUiThread { activity.finish() }
            }
        }

        /** Redraws the screen after a button was handled, or closes it. */
        fun refreshIfShowing() {
            val activity = active?.get() ?: return
            activity.runOnUiThread { activity.render() }
        }
    }
}
