package com.amaltracker.app.widgets.prayer

import java.time.temporal.TemporalAccessor
import java.time.temporal.ChronoField
import org.json.JSONObject

/**
 * Formats times exactly like the app's `AppTimeFormatter.formatDateTime`
 * (intl `DateFormat.jm` + localized digits), using the pattern, AM/PM markers
 * and digit set the app exported — so no locale data has to agree between
 * Dart's intl and the JVM.
 *
 * Supports the ICU fields that occur in hour-minute patterns: `h`, `H`, `K`,
 * `k`, `m`, `a`, quoted literals and plain separators.
 */
class ClockFormat(
    private val pattern: String,
    private val amMarker: String,
    private val pmMarker: String,
    private val digits: String
) {
    private val tokens: List<Token> = tokenize(pattern)

    fun format(time: TemporalAccessor): String {
        val hour = time.get(ChronoField.HOUR_OF_DAY)
        val minute = time.get(ChronoField.MINUTE_OF_HOUR)
        val out = StringBuilder()
        for (token in tokens) {
            when (token) {
                is Token.Literal -> out.append(token.text)
                is Token.Field -> out.append(
                    when (token.symbol) {
                        'h' -> pad((hour % 12).let { if (it == 0) 12 else it }, token.width)
                        'K' -> pad(hour % 12, token.width)
                        'H' -> pad(hour, token.width)
                        'k' -> pad(if (hour == 0) 24 else hour, token.width)
                        'm' -> pad(minute, token.width)
                        'a' -> if (hour < 12) amMarker else pmMarker
                        else -> ""
                    }
                )
            }
        }
        return localizeDigits(out.toString())
    }

    private fun pad(value: Int, width: Int) = value.toString().padStart(width, '0')

    private fun localizeDigits(text: String): String {
        if (digits.length != 10 || digits == ASCII_DIGITS) return text
        val out = StringBuilder(text.length)
        for (ch in text) {
            out.append(if (ch in '0'..'9') digits[ch - '0'] else ch)
        }
        return out.toString()
    }

    private sealed class Token {
        data class Literal(val text: String) : Token()
        data class Field(val symbol: Char, val width: Int) : Token()
    }

    companion object {
        private const val ASCII_DIGITS = "0123456789"

        fun fromJson(json: JSONObject) = ClockFormat(
            pattern = json.optString("pattern", "h:mm a"),
            amMarker = json.optString("amMarker", "AM"),
            pmMarker = json.optString("pmMarker", "PM"),
            digits = json.optString("digits", ASCII_DIGITS)
        )

        private fun tokenize(pattern: String): List<Token> {
            val tokens = mutableListOf<Token>()
            var i = 0
            while (i < pattern.length) {
                val ch = pattern[i]
                when {
                    ch == '\'' -> {
                        // '' is a literal quote; 'text' is quoted literal text.
                        if (i + 1 < pattern.length && pattern[i + 1] == '\'') {
                            tokens.add(Token.Literal("'"))
                            i += 2
                        } else {
                            val end = pattern.indexOf('\'', i + 1).let { if (it < 0) pattern.length else it }
                            tokens.add(Token.Literal(pattern.substring(i + 1, end)))
                            i = end + 1
                        }
                    }
                    ch.isLetter() -> {
                        var j = i
                        while (j < pattern.length && pattern[j] == ch) j++
                        tokens.add(Token.Field(ch, j - i))
                        i = j
                    }
                    else -> {
                        tokens.add(Token.Literal(ch.toString()))
                        i++
                    }
                }
            }
            return tokens
        }
    }
}
