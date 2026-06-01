package com.amaltracker.app

import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.util.Log
import android.view.WindowManager

class AlarmFullScreenActivity : Activity() {
    companion object {
        private const val TAG = "AlarmFullScreenActivity"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Log.d(TAG, "onCreate triggered")
        setupScreenFlags()
        handleAlarmIntent(intent)
    }

    override fun onNewIntent(intent: Intent?) {
        super.onNewIntent(intent)
        Log.d(TAG, "onNewIntent triggered")
        setupScreenFlags()
        if (intent != null) {
            setIntent(intent)
            handleAlarmIntent(intent)
        }
    }

    private fun setupScreenFlags() {
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
            try {
                val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
                km?.requestDismissKeyguard(this, null)
            } catch (e: Exception) {
                Log.w(TAG, "Unable to request keyguard dismissal", e)
            }
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            )
        }
    }

    private fun handleAlarmIntent(intent: Intent) {
        val ruleId = intent.getStringExtra("ruleId")
            ?: intent.getStringExtra("alarmId")
            ?: ""
        val alarmId = intent.getStringExtra("alarmId") ?: ruleId
        val triggerAtMillis = intent.getLongExtra("triggerAtMillis", 0L)
        val title = intent.getStringExtra("title") ?: ""
        val body = intent.getStringExtra("body") ?: ""
        val payload = intent.getStringExtra("payload") ?: ""
        val dismissLabel = intent.getStringExtra("dismissLabel") ?: getString(R.string.alarm_action_dismiss)
        val snoozeLabel = intent.getStringExtra("snoozeLabel") ?: getString(R.string.alarm_action_snooze)
        val snoozeMinutes = intent.getIntExtra("snoozeMinutes", 5)

        Log.d(
            TAG,
            "Forwarding alarm data to MainActivity: ruleId=$ruleId, alarmId=$alarmId, " +
                "triggerAtMillis=$triggerAtMillis"
        )

        // Launch MainActivity and bring it to front
        val mainIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            )
            putExtra("alarmId", alarmId)
            putExtra("ruleId", ruleId)
            putExtra("triggerAtMillis", triggerAtMillis)
            putExtra("title", title)
            putExtra("body", body)
            putExtra("payload", payload)
            putExtra("dismissLabel", dismissLabel)
            putExtra("snoozeLabel", snoozeLabel)
            putExtra("snoozeMinutes", snoozeMinutes)
            putExtra("deliveryMode", "strong_alarm")
            putExtra("isStrongAlarm", true)
        }
        startActivity(mainIntent)
        finish()
    }
}
