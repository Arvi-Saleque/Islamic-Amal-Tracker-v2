package com.amaltracker.app

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.os.SystemClock
import android.widget.Button
import android.widget.Chronometer
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import java.lang.ref.WeakReference

class FullScreenReminderActivity : Activity() {
    private var reminder: FullScreenReminderPayload? = null
    private var previewSound: MediaPlayer? = null

    // Reminders that fired while another one was on screen; shown one after
    // another instead of replacing the current one.
    private val waiting = ArrayDeque<FullScreenReminderPayload>()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setupWindow()
        activeActivity = WeakReference(this)
        present(FullScreenReminderPayload.fromIntent(intent))
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        setupWindow()
        receive(FullScreenReminderPayload.fromIntent(intent))
    }

    /**
     * A reminder that fired while this screen exists: queued behind the one
     * on screen (or shown first when louder at the same minute).
     */
    private fun receive(next: FullScreenReminderPayload) {
        val current = reminder
        if (
            current != null &&
            !current.isPreview &&
            !next.isPreview &&
            next.isValid() &&
            current.occurrenceId != next.occurrenceId
        ) {
            waiting.removeAll { it.occurrenceId == next.occurrenceId }
            if (FullScreenReminderOrder.shouldJumpAhead(current, next)) {
                // A louder reminder of the same minute arrived a moment
                // later: it goes first, the one on screen waits.
                waiting.addFirst(current)
                present(next)
                return
            }
            waiting.add(FullScreenReminderOrder.insertIndex(waiting, next), next)
            setContentView(buildContent(current))
            return
        }
        present(next)
    }

    /** Shows the next waiting reminder, or closes the screen. */
    private fun showNextOrFinish() {
        val next = waiting.removeFirstOrNull()
        if (next != null) {
            present(next)
        } else {
            finishAndRemoveTask()
        }
    }

    // Back only closes the screen. The notification stays, so the reminder
    // is still reachable and nothing is recorded as dismissed.
    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        showNextOrFinish()
    }

    override fun onDestroy() {
        releasePreviewSound()
        if (activeActivity?.get() === this) activeActivity = null
        super.onDestroy()
    }

    private fun setupWindow() {
        // No FLAG_KEEP_SCREEN_ON: the screen times out as usual and the
        // reminder is still there over the lock screen next time.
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

    private fun present(value: FullScreenReminderPayload) {
        if (!value.isValid()) {
            finish()
            return
        }
        reminder = value
        setContentView(buildContent(value))
        // The real Gentle reminder makes one short sound through its
        // notification channel; the preview plays the same file once.
        if (value.isPreview && !value.isSilent) playPreviewSound()
    }

    private fun playPreviewSound() {
        releasePreviewSound()
        previewSound = try {
            MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                val file = resources.openRawResourceFd(R.raw.gentle_beep_once)
                setDataSource(file.fileDescriptor, file.startOffset, file.length)
                file.close()
                setOnCompletionListener { releasePreviewSound() }
                prepare()
                start()
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun releasePreviewSound() {
        previewSound?.release()
        previewSound = null
    }

    private fun buildContent(value: FullScreenReminderPayload): View {
        // The screen's own texts in the app's language, not the phone's.
        val texts = FullScreenReminderOrder.localized(this, value.localeCode)
        fun str(id: Int): String = texts.getString(id)
        fun str(id: Int, count: Int): String = texts.getString(id, count)
        val density = resources.displayMetrics.density
        fun dp(size: Int): Int = (size * density).toInt()

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(24), dp(48), dp(24), dp(32))
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(
                    Color.rgb(8, 35, 38),
                    Color.rgb(15, 67, 64),
                    Color.rgb(8, 35, 38)
                )
            )
        }

        root.addView(TextView(this).apply {
            text = str(R.string.fullscreen_reminder_badge)
            setTextColor(Color.rgb(212, 174, 82))
            textSize = 13f
            typeface = Typeface.DEFAULT_BOLD
            letterSpacing = 0.12f
            gravity = Gravity.CENTER
        })
        // The big time is the time now (the phone stays a clock while the
        // screen is up); the reminder's own time shows under it once they
        // differ, e.g. after a snooze or with the screen left open.
        val setFor = TextView(this).apply {
            text = texts.getString(
                R.string.fullscreen_reminder_set_for,
                ReminderClock.time(
                    this@FullScreenReminderActivity,
                    value.triggerAtMillis,
                    value.localeCode
                )
            )
            setTextColor(Color.rgb(176, 205, 201))
            textSize = 13f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(12))
            visibility = View.GONE
        }
        root.addView(NowClockText(this, value.localeCode) { now ->
            val differs = value.triggerAtMillis > 0L &&
                kotlin.math.abs(now - value.triggerAtMillis) >= 60_000L
            setFor.visibility = if (differs) View.VISIBLE else View.GONE
        }.apply {
            setTextColor(Color.WHITE)
            textSize = 34f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, dp(18), 0, dp(6))
        })
        root.addView(setFor)
        root.addView(TextView(this).apply {
            text = value.title.ifBlank {
                str(R.string.fullscreen_reminder_fallback_title)
            }
            setTextColor(Color.WHITE)
            textSize = 26f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(12))
        })
        if (value.body.isNotBlank()) {
            root.addView(TextView(this).apply {
                text = value.body
                setTextColor(Color.rgb(220, 232, 230))
                textSize = 16f
                gravity = Gravity.CENTER
                setLineSpacing(0f, 1.15f)
                setPadding(0, 0, 0, dp(20))
            })
        }
        // Big live countdown to the end of the prayer window.
        val leftMillis = value.windowEndMillis - System.currentTimeMillis()
        if (value.windowEndMillis > 0L && leftMillis > 0L &&
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.N
        ) {
            root.addView(TextView(this).apply {
                text = str(R.string.fullscreen_reminder_time_left)
                setTextColor(Color.rgb(176, 205, 201))
                textSize = 13f
                gravity = Gravity.CENTER
            })
            root.addView(Chronometer(this).apply {
                isCountDown = true
                base = SystemClock.elapsedRealtime() + leftMillis
                setTextColor(Color.rgb(235, 198, 105))
                textSize = 40f
                typeface = Typeface.DEFAULT_BOLD
                gravity = Gravity.CENTER
                setPadding(0, 0, 0, dp(20))
                setOnChronometerTickListener { chronometer ->
                    if (chronometer.base <= SystemClock.elapsedRealtime()) chronometer.stop()
                    // Bangla digits when the app is in Bangla.
                    val shown = ReminderClock.digits(chronometer.text, value.localeCode)
                    if (shown != chronometer.text.toString()) chronometer.text = shown
                }
                start()
            })
        }
        root.addView(TextView(this).apply {
            text = str(
                if (value.isSilent) {
                    R.string.fullscreen_reminder_silent_badge
                } else {
                    R.string.fullscreen_reminder_gentle_badge
                }
            )
            setTextColor(Color.rgb(176, 205, 201))
            textSize = 13f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(if (waiting.isEmpty()) 28 else 8))
        })
        if (waiting.isNotEmpty()) {
            root.addView(TextView(this).apply {
                text = str(R.string.fullscreen_reminder_more_waiting, waiting.size)
                setTextColor(Color.rgb(235, 198, 105))
                textSize = 13f
                gravity = Gravity.CENTER
                setPadding(0, 0, 0, dp(20))
            })
        }

        root.addView(actionButton(
            value.dismissLabel.ifBlank { str(R.string.alarm_action_dismiss) },
            primary = true
        ) { sendAction(FullScreenReminderActionReceiver.ACTION_DISMISS) })
        root.addView(actionButton(
            value.snoozeLabel.ifBlank { str(R.string.fullscreen_reminder_snooze) },
            primary = false
        ) { sendAction(FullScreenReminderActionReceiver.ACTION_SNOOZE) })
        root.addView(actionButton(
            value.openLabel.ifBlank { str(R.string.fullscreen_reminder_open_app) },
            primary = false
        ) { sendAction(FullScreenReminderActionReceiver.ACTION_OPEN) })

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

    private fun actionButton(
        label: String,
        primary: Boolean,
        onClick: () -> Unit
    ): Button {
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
            ).apply {
                bottomMargin = dp(12)
            }
            setOnClickListener { onClick() }
        }
    }

    private fun sendAction(actionName: String) {
        val value = reminder ?: return
        if (value.isPreview) {
            finish()
            return
        }
        val actionIntent = Intent(this, FullScreenReminderActionReceiver::class.java).apply {
            action = actionName
            value.toIntentExtras(this)
        }
        sendBroadcast(actionIntent)
    }

    companion object {
        private var activeActivity: WeakReference<FullScreenReminderActivity>? = null

        /**
         * Hands [reminder] to a screen that is already open. On Android 14 a
         * second full-screen intent while one of ours covers the lock screen
         * only becomes a notification, so the queue never heard of it.
         * Returns false when no screen is open (the full-screen intent opens
         * one then).
         */
        fun offerIfShowing(reminder: FullScreenReminderPayload): Boolean {
            val activity = activeActivity?.get() ?: return false
            if (activity.isFinishing || reminder.isPreview || !reminder.isValid()) return false
            activity.runOnUiThread {
                if (!activity.isFinishing) activity.receive(reminder)
            }
            return true
        }

        fun finishIfShowing(ruleId: String, occurrenceId: String) {
            val activity = activeActivity?.get() ?: return
            activity.runOnUiThread {
                val current = activity.reminder
                if (current?.ruleId == ruleId && current.occurrenceId == occurrenceId) {
                    activity.showNextOrFinish()
                } else if (activity.waiting.removeAll {
                        it.ruleId == ruleId && it.occurrenceId == occurrenceId
                    } && current != null
                ) {
                    // Handled from its notification while waiting: drop it.
                    activity.setContentView(activity.buildContent(current))
                }
            }
        }
    }
}
