package com.amaltracker.app

import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.CountDownTimer
import android.text.Editable
import android.text.TextWatcher
import android.text.format.DateFormat
import android.view.Gravity
import android.view.View
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import com.amaltracker.app.widgets.CurrentPrayerWidgetProvider
import com.amaltracker.app.widgets.PrayerWidgetDataStore
import com.amaltracker.app.widgets.WidgetActionEvent
import java.time.OffsetDateTime
import java.util.Date

/**
 * The lock screen's content (salah lock 5a, focus lock 5b, sleep lock,
 * daily limits), shared by [StrictLockOverlay] (a window over the blocked
 * app, the normal way) and [StrictLockActivity] (fallback): "I have prayed"
 * (salah only: marks the fard in the app and ends the lock), "Open anyway"
 * (medium: type a sentence, wait; soft: a question and a short wait; hard:
 * the mentor's code; then the app is free for a few minutes, a few times a
 * day) and "Go back" (home screen).
 */
class StrictLockScreen(
    private val context: Context,
    private val blockedPackage: String?,
    private val limit: Boolean,
    private val limitTotal: Boolean,
    private val host: Host,
) {
    interface Host {
        fun show(view: View)
        fun close()
        fun goHome()

        /** [pkg] was unlocked: let the user back into it. */
        fun openBlockedApp(pkg: String)
    }

    private var timer: CountDownTimer? = null

    fun dispose() {
        timer?.cancel()
    }

    /** Builds the content; false (and [Host.close]) when no lock covers the app any more. */
    fun render(unlocking: Boolean = false): Boolean {
        timer?.cancel()
        val configs = StrictLockScheduler.configs(context)
        val now = System.currentTimeMillis()
        val ended = StrictLockScheduler.effectiveEnded(context, configs)
        // The lock that covers this app (unlocks ignored: it was just shown).
        val lock = StrictLockPolicy.blockingLock(configs, blockedPackage, now, ended, emptyMap())
            ?: limitLock()
            ?: StrictLockPolicy.activeLocks(configs, now, ended).firstOrNull()
        if (lock == null) {
            host.close()
            return false
        }
        host.show(buildContent(lock.config, lock.window, unlocking))
        return true
    }

    /** Hard mode (phase 6c-2): the mentor's 6-digit code, checked offline. */
    private fun addMentorCodeEntry(root: LinearLayout, config: StrictLockConfig) {
        val labels = config.labels
        val seeds = StrictLockScheduler.mentorSeeds(context)
        if (seeds.isEmpty()) {
            root.addView(text(labels.noCode, size = 16f, color = Color.WHITE, bottom = 16))
            root.addView(button(labels.goBack, primary = true) { host.goHome() })
            return
        }
        root.addView(text(labels.enterCode, size = 16f, color = Color.WHITE, bottom = 12))
        val input = EditText(context).apply {
            setTextColor(Color.WHITE)
            textSize = 24f
            gravity = Gravity.CENTER
            letterSpacing = 0.3f
            inputType = android.text.InputType.TYPE_CLASS_NUMBER
            filters = arrayOf(android.text.InputFilter.LengthFilter(6))
            background = GradientDrawable().apply {
                cornerRadius = dp(12).toFloat()
                setStroke(dp(1), Color.rgb(125, 171, 165))
            }
            setPadding(dp(14), dp(12), dp(14), dp(12))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { bottomMargin = dp(12) }
        }
        root.addView(input)
        val error = text("", size = 14f, color = Color.rgb(240, 150, 120), bottom = 8)
        root.addView(error)
        val open = button(labels.unlockAnyway, primary = true) {
            val pkg = blockedPackage ?: return@button
            if (!MentorUnlockCode.matches(seeds, input.text.toString(), System.currentTimeMillis())) {
                error.text = labels.wrongCode
                return@button
            }
            StrictLockScheduler.unlock(context, pkg, config)
            host.openBlockedApp(pkg)
        }
        fun refresh() {
            open.isEnabled = input.text.length == 6
            open.alpha = if (open.isEnabled) 1f else 0.5f
        }
        input.addTextChangedListener(object : TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) {}
            override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) {}
            override fun afterTextChanged(s: Editable?) {
                error.text = ""
                refresh()
            }
        })
        root.addView(open)
        root.addView(button(labels.goBack, primary = false) { host.goHome() })
        refresh()
    }

    /** A used-up daily limit (phase 5c-2): locked until midnight. */
    private fun limitLock(): StrictLock? {
        if (!limit) return null
        val pkg = blockedPackage ?: return null
        val limits = StrictLockScheduler.limits(context)
        if (!limits.isActive) return null
        val zone = java.time.ZoneId.systemDefault()
        val today = java.time.LocalDate.now()
        val title = if (limitTotal) {
            limits.totalName
        } else {
            StrictLockService.appLabel(context, pkg)
        }
        return DailyLimitPolicy.lockFor(
            limits,
            title = title,
            day = today.toString(),
            dayStartMs = today.atStartOfDay(zone).toInstant().toEpochMilli(),
            dayEndMs = today.plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli(),
        )
    }

    private fun dp(size: Int): Int = (size * context.resources.displayMetrics.density).toInt()

    private fun buildContent(
        config: StrictLockConfig,
        lockWindow: StrictLockWindow,
        unlocking: Boolean,
    ): View {
        val labels = config.labels
        val names = mapOf(
            "prayer" to labels.prayerName(lockWindow.prayer),
            "title" to lockWindow.title,
        )
        val root = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(24), dp(64), dp(24), dp(32))
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(Color.rgb(8, 35, 38), Color.rgb(15, 67, 64), Color.rgb(8, 35, 38)),
            )
        }
        root.addView(text(
            StrictLockPolicy.fill(labels.title, names),
            size = 26f,
            color = Color.rgb(235, 198, 105),
            bold = true,
        ))
        root.addView(text(
            StrictLockPolicy.fill(
                labels.until,
                mapOf("time" to DateFormat.getTimeFormat(context).format(Date(lockWindow.endMs))),
            ),
            size = 18f,
            color = Color.rgb(220, 232, 230),
            bottom = 36,
        ))

        if (!unlocking) {
            if (config.canMarkPrayed) {
                root.addView(button(labels.prayed, primary = true) { markPrayed(lockWindow) })
            } else {
                root.addView(button(labels.goBack, primary = true) { host.goHome() })
            }
            val left = StrictLockPolicy.unlocksLeft(config, StrictLockScheduler.unlocksUsedToday(context, config.kind))
            val pkg = blockedPackage
            if (pkg != null && config.hard) {
                // Hard mode: no daily count, the mentor's code decides.
                root.addView(button(labels.unlockAnyway, primary = false) { render(unlocking = true) })
            } else if (pkg != null && left > 0) {
                root.addView(button(
                    "${labels.unlockAnyway} · ${StrictLockPolicy.fill(labels.unlocksLeft, mapOf("count" to left.toString()))}",
                    primary = false,
                ) { render(unlocking = true) })
            } else {
                root.addView(text(labels.noUnlocksLeft, size = 14f, color = Color.rgb(160, 190, 186), bottom = 12))
            }
            if (config.canMarkPrayed) {
                root.addView(button(labels.goBack, primary = false) { host.goHome() })
            }
        } else if (config.hard) {
            addMentorCodeEntry(root, config)
        } else {
            // Soft (no sentence): only the question and the wait.
            val soft = config.sentence.isBlank()
            root.addView(text(labels.typeSentence, size = 16f, color = Color.WHITE, bottom = if (soft) 16 else 8))
            if (!soft) {
                root.addView(text("“${config.sentence}”", size = 18f, color = Color.rgb(235, 198, 105), bold = true, bottom = 16))
            }
            val input = EditText(context).apply {
                setTextColor(Color.WHITE)
                setHintTextColor(Color.rgb(125, 171, 165))
                textSize = 16f
                background = GradientDrawable().apply {
                    cornerRadius = dp(12).toFloat()
                    setStroke(dp(1), Color.rgb(125, 171, 165))
                }
                setPadding(dp(14), dp(12), dp(14), dp(12))
                layoutParams = LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                ).apply { bottomMargin = dp(16) }
            }
            if (!soft) root.addView(input)
            val open = button(StrictLockPolicy.fill(labels.wait, mapOf("seconds" to config.waitSeconds.toString())), primary = true) {
                val pkg = blockedPackage ?: return@button
                StrictLockScheduler.unlock(context, pkg, config)
                host.openBlockedApp(pkg)
            }
            var waited = config.waitSeconds <= 0
            fun refresh() {
                open.isEnabled = waited &&
                    (soft || StrictLockPolicy.sentenceMatches(config.sentence, input.text.toString()))
                open.alpha = if (open.isEnabled) 1f else 0.5f
            }
            input.addTextChangedListener(object : TextWatcher {
                override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) {}
                override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) {}
                override fun afterTextChanged(s: Editable?) = refresh()
            })
            root.addView(open)
            root.addView(button(labels.goBack, primary = false) { host.goHome() })
            refresh()
            if (!waited) {
                timer = object : CountDownTimer(config.waitSeconds * 1000L, 1000L) {
                    override fun onTick(millisUntilFinished: Long) {
                        open.text = StrictLockPolicy.fill(
                            labels.wait,
                            mapOf("seconds" to ((millisUntilFinished + 999) / 1000).toString()),
                        )
                    }

                    override fun onFinish() {
                        waited = true
                        open.text = labels.unlockAnyway
                        refresh()
                    }
                }.start()
            } else {
                open.text = labels.unlockAnyway
            }
        }

        return ScrollView(context).apply {
            isFillViewport = true
            addView(
                root,
                android.widget.FrameLayout.LayoutParams(
                    android.widget.FrameLayout.LayoutParams.MATCH_PARENT,
                    android.widget.FrameLayout.LayoutParams.MATCH_PARENT,
                ),
            )
        }
    }

    /** Marks the fard prayed (the app applies it from the widget queue) and ends the lock. */
    private fun markPrayed(lockWindow: StrictLockWindow) {
        try {
            PrayerWidgetDataStore.appendPendingAction(
                context,
                WidgetActionEvent(
                    id = "salah_lock_${System.currentTimeMillis()}",
                    type = "mark_prayer_part",
                    prayerKey = lockWindow.prayer,
                    partId = "salah_lock_${lockWindow.prayer}_${lockWindow.day}",
                    partType = "fard",
                    dateIso = lockWindow.day,
                    createdAtIso = OffsetDateTime.now().toString(),
                    source = "salah_lock",
                ),
            )
            CurrentPrayerWidgetProvider.updateAll(context)
        } catch (error: Exception) {
            // The lock still ends; the user can mark it in the app.
        }
        StrictLockScheduler.endWindow(context, lockWindow.id)
        host.goHome()
    }

    private fun text(value: String, size: Float, color: Int, bold: Boolean = false, bottom: Int = 12) =
        TextView(context).apply {
            text = value
            textSize = size
            setTextColor(color)
            gravity = Gravity.CENTER
            if (bold) typeface = Typeface.DEFAULT_BOLD
            setLineSpacing(0f, 1.2f)
            setPadding(0, 0, 0, dp(bottom))
        }

    private fun button(label: String, primary: Boolean, onClick: () -> Unit): Button =
        Button(context).apply {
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
                dp(54),
            ).apply { bottomMargin = dp(12) }
            setOnClickListener { onClick() }
        }
}
