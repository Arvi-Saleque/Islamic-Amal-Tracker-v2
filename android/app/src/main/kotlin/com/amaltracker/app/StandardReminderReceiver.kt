package com.amaltracker.app

import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.PowerManager
import android.util.Log

class StandardReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Log.d("StandardReminderReceiver", "StandardReminderReceiver triggered!")
        val ruleId = intent.getStringExtra("ruleId") ?: ""
        val payload = intent.getStringExtra("payload") ?: ""
        if (ruleId.isNotEmpty() && payload.isNotEmpty()) {
            NativeReminderEventStore.append(context, ruleId, "FIRED", payload)
        }
        
        val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
        val km = context.getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        
        val isInteractive = pm?.isInteractive ?: true
        val isLocked = km?.isKeyguardLocked ?: false
        
        Log.d("StandardReminderReceiver", "isInteractive=$isInteractive, isLocked=$isLocked")
        
        if (!isInteractive || isLocked) {
            // Screen is OFF or locked, so let's acquire a short wake lock and start the transparent activity
            val wakeLock = pm?.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP,
                "IAM:StandardReminderWakeLock"
            )
            wakeLock?.acquire(3000L) // 3 seconds is plenty to turn screen on
            
            val wakeIntent = Intent(context, LockScreenReminderWakeActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_EXCLUDE_FROM_RECENTS
                )
            }
            try {
                context.startActivity(wakeIntent)
            } catch (e: Exception) {
                Log.e("StandardReminderReceiver", "Failed to start LockScreenReminderWakeActivity", e)
            }
        }
    }
}
