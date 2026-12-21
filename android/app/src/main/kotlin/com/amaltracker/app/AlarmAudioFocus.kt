package com.amaltracker.app

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Build
import android.util.Log

/**
 * While a strong alarm sounds, asks other audio (Quran recitation in this
 * app, or another app's music) to pause. The alarm's own sound is not
 * changed: same player, same stream, same volume. Any failure here is
 * ignored, so it can never stop an alarm from ringing. The Quran player
 * does not start again by itself when the alarm ends.
 */
class AlarmAudioFocus(context: Context) {
    private val audio = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
    private var request: AudioFocusRequest? = null
    private val listener = AudioManager.OnAudioFocusChangeListener { }
    private var held = false

    fun request() {
        if (held) return
        try {
            val am = audio ?: return
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val r = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ALARM)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    .setOnAudioFocusChangeListener(listener)
                    .build()
                request = r
                am.requestAudioFocus(r)
            } else {
                @Suppress("DEPRECATION")
                am.requestAudioFocus(
                    listener,
                    AudioManager.STREAM_MUSIC,
                    AudioManager.AUDIOFOCUS_GAIN_TRANSIENT
                )
            }
            held = true
        } catch (e: Exception) {
            Log.w("AlarmAudioFocus", "Could not ask other audio to pause", e)
        }
    }

    fun abandon() {
        if (!held) return
        held = false
        try {
            val am = audio ?: return
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                request?.let { am.abandonAudioFocusRequest(it) }
            } else {
                @Suppress("DEPRECATION")
                am.abandonAudioFocus(listener)
            }
        } catch (e: Exception) {
            Log.w("AlarmAudioFocus", "Could not release audio focus", e)
        } finally {
            request = null
        }
    }
}
