package com.amaltracker.app

import android.annotation.SuppressLint
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.widget.TextView

/**
 * The time now, in the app's style and digits, kept current while on screen
 * (full-screen reminders; a customer uses the phone as a clock and had to
 * close the reminder to see the time, 2.3.7). [onTick] runs on every update.
 *
 * A Handler delay does not run while the phone sleeps, so after the screen
 * was off the old minute stayed up until the next delayed tick (2.3.7
 * customer: one minute behind when the screen comes on). The system's
 * minute tick, screen-on, unlock and clock changes now redraw it at once.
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
            ticker.removeCallbacks(this)
            ticker.postDelayed(this, 60_000L - now % 60_000L + 50L)
        }
    }
    private val events = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            tick.run()
        }
    }
    private var listening = false

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        ticker.removeCallbacks(tick)
        tick.run()
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_TIME_TICK)
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_USER_PRESENT)
            addAction(Intent.ACTION_TIME_CHANGED)
            addAction(Intent.ACTION_TIMEZONE_CHANGED)
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                context.registerReceiver(events, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                @Suppress("UnspecifiedRegisterReceiverFlag")
                context.registerReceiver(events, filter)
            }
            listening = true
        } catch (_: Exception) {
            listening = false
        }
    }

    override fun onWindowFocusChanged(hasWindowFocus: Boolean) {
        super.onWindowFocusChanged(hasWindowFocus)
        if (hasWindowFocus) tick.run()
    }

    override fun onWindowVisibilityChanged(visibility: Int) {
        super.onWindowVisibilityChanged(visibility)
        if (visibility == VISIBLE && isAttachedToWindow) tick.run()
    }

    override fun onDetachedFromWindow() {
        ticker.removeCallbacks(tick)
        if (listening) {
            try {
                context.unregisterReceiver(events)
            } catch (_: Exception) {
            }
            listening = false
        }
        super.onDetachedFromWindow()
    }
}
