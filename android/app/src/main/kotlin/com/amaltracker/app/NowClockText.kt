package com.amaltracker.app

import android.annotation.SuppressLint
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.widget.TextView

/**
 * The time now, in the app's style and digits, kept current while on screen
 * (full-screen reminders; a customer uses the phone as a clock and had to
 * close the reminder to see the time, 2.3.7). [onTick] runs on every update.
 */
@SuppressLint("ViewConstructor")
class NowClockText(
    context: Context,
    private val localeCode: String?,
    private val onTick: ((Long) -> Unit)? = null
) : TextView(context) {
    private val ticker = Handler(Looper.getMainLooper())
    private val tick = object : Runnable {
        override fun run() {
            val now = System.currentTimeMillis()
            text = ReminderClock.time(this@NowClockText.context, now, localeCode)
            onTick?.invoke(now)
            // Next update just after the minute turns.
            ticker.postDelayed(this, 60_000L - now % 60_000L + 50L)
        }
    }

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        ticker.removeCallbacks(tick)
        tick.run()
    }

    override fun onDetachedFromWindow() {
        ticker.removeCallbacks(tick)
        super.onDetachedFromWindow()
    }
}
