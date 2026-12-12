package com.amaltracker.app

import android.content.Context
import android.database.ContentObserver
import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log

/**
 * Keeps the strong alarm loud while the alarm guard is active. The alarm
 * plays on the media stream; when anything lowers it (volume keys, the
 * volume panel, another app), it is raised straight back. The volume the
 * user had before is put back when the alarm ends.
 */
class AlarmVolumeGuard(private val context: Context) {
    private val audio = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
    private val handler = Handler(Looper.getMainLooper())
    private var started = false
    private var lockedVolume = -1

    private val observer = object : ContentObserver(handler) {
        override fun onChange(selfChange: Boolean) {
            enforce()
        }
    }

    fun start() {
        val am = audio ?: return
        if (started) {
            enforce()
            return
        }
        try {
            val current = am.getStreamVolume(AudioManager.STREAM_MUSIC)
            val max = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            AlarmGuardSettings.saveVolumeToRestore(context, current)
            lockedVolume = AlarmGuardPolicy.lockedVolume(current, max)
            if (current < lockedVolume) {
                am.setStreamVolume(AudioManager.STREAM_MUSIC, lockedVolume, 0)
            }
            context.contentResolver.registerContentObserver(
                Settings.System.CONTENT_URI,
                true,
                observer
            )
            started = true
        } catch (e: Exception) {
            Log.w(TAG, "Could not start the volume guard", e)
        }
    }

    private fun enforce() {
        val am = audio ?: return
        if (lockedVolume < 0) return
        if (!AlarmGuardSettings.isGuardActiveNow(context)) return
        try {
            if (am.getStreamVolume(AudioManager.STREAM_MUSIC) < lockedVolume) {
                am.setStreamVolume(AudioManager.STREAM_MUSIC, lockedVolume, 0)
            }
            if (am.isStreamMute(AudioManager.STREAM_MUSIC)) {
                am.adjustStreamVolume(AudioManager.STREAM_MUSIC, AudioManager.ADJUST_UNMUTE, 0)
            }
        } catch (e: Exception) {
            Log.w(TAG, "Could not raise the volume", e)
        }
    }

    /** Stops watching and puts the user's volume back. */
    fun stop() {
        if (started) {
            try {
                context.contentResolver.unregisterContentObserver(observer)
            } catch (_: Exception) {}
        }
        started = false
        lockedVolume = -1
        val restore = AlarmGuardSettings.takeVolumeToRestore(context) ?: return
        try {
            audio?.setStreamVolume(AudioManager.STREAM_MUSIC, restore, 0)
        } catch (e: Exception) {
            Log.w(TAG, "Could not restore the volume", e)
        }
    }

    companion object {
        private const val TAG = "AlarmVolumeGuard"
    }
}
