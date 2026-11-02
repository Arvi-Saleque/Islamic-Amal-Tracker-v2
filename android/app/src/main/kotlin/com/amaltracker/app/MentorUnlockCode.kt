package com.amaltracker.app

import java.nio.ByteBuffer
import javax.crypto.Mac
import javax.crypto.spec.SecretKeySpec

/**
 * Mentor unlock codes (phase 6c-2): the same 6-digit code the mentor's app
 * shows (HMAC-SHA256 of the 5-minute clock step with the link's seed),
 * checked here offline for the hard lock mode. Dart: mentor_unlock_code.dart.
 */
object MentorUnlockCode {
    const val STEP_SECONDS = 300L

    fun step(nowMs: Long): Long = nowMs / 1000L / STEP_SECONDS

    fun code(seed: String, step: Long): String {
        val mac = Mac.getInstance("HmacSHA256")
        mac.init(SecretKeySpec(seed.toByteArray(Charsets.UTF_8), "HmacSHA256"))
        val hash = mac.doFinal(ByteBuffer.allocate(8).putLong(step).array())
        val o = hash[31].toInt() and 0x0f
        val value = ((hash[o].toInt() and 0x7f) shl 24) or
            ((hash[o + 1].toInt() and 0xff) shl 16) or
            ((hash[o + 2].toInt() and 0xff) shl 8) or
            (hash[o + 3].toInt() and 0xff)
        return (value % 1_000_000).toString().padStart(6, '0')
    }

    /** Whether [typed] fits any seed now, a step before or after. */
    fun matches(seeds: Collection<String>, typed: String, nowMs: Long): Boolean {
        val clean = typed.filter { it.isDigit() }
        if (clean.length != 6) return false
        val now = step(nowMs)
        return seeds.any { seed ->
            seed.isNotEmpty() && (now - 1..now + 1).any { code(seed, it) == clean }
        }
    }
}
