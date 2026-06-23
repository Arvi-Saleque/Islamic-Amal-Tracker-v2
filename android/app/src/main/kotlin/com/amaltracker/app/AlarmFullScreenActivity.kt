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
        Log.i("IAM_ALARM", "AlarmFullScreenActivity onCreate")
        Log.d(TAG, "onCreate triggered")
        setupScreenFlags()
        handleAlarmIntent(intent)
    }

    override fun onResume() {
        super.onResume()
        Log.i("IAM_ALARM", "AlarmFullScreenActivity onResume")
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
        val payloadObj = StrongAlarmPayload.fromIntent(
            intent,
            getString(R.string.alarm_fallback_title),
            getString(R.string.alarm_action_dismiss),
            getString(R.string.alarm_action_snooze)
        )
        val ruleId = payloadObj.ruleId
        val occurrenceId = payloadObj.occurrenceId
        val alarmId = intent.getStringExtra("alarmId")
            ?.takeIf { it.isNotBlank() }
            ?: payloadObj.occurrenceId
        val triggerAtMillis = payloadObj.triggerAtMillis

        Log.d(
            TAG,
            "Forwarding alarm data to MainActivity: ruleId=$ruleId, alarmId=$alarmId, " +
                "triggerAtMillis=$triggerAtMillis"
        )

        val mainIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            )
            putExtra("alarmId", alarmId)
            payloadObj.toIntentExtras(this)
            putExtra("deliveryMode", "strong_alarm")
            putExtra("isStrongAlarm", true)
        }
        startActivity(mainIntent)
        finish()
    }
}
