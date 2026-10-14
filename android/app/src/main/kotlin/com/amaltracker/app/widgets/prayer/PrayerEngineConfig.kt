package com.amaltracker.app.widgets.prayer

import java.time.ZoneId
import org.json.JSONArray
import org.json.JSONObject

/**
 * Inputs of the native prayer widget engine, written by the app as
 * `prayer_widget_engine_config_json` (see `prayer_widget_engine_config.dart`).
 *
 * Everything that needs app logic is already resolved on the Dart side:
 * calculation-method presets arrive as plain angles and minute adjustments,
 * and every label is pre-rendered in the user's language. The widget only
 * calculates times, resolves windows and fills in templates.
 */
data class PrayerEngineConfig(
    val calculation: CalculationInput,
    /** The location's zone; `null` means the device zone. */
    val zoneId: ZoneId?,
    val windowRules: WindowRules,
    val clockFormat: ClockFormat,
    val labels: EngineLabels,
    /** Part templates per fard prayer key (`fajr` … `isha`). */
    val prayers: Map<String, PrayerTemplate>,
    /** Friday Dhuhr replacement when Jumu'ah tracking is enabled. */
    val jumuah: PrayerTemplate?,
    /** Theme colours and static texts copied into every generated snapshot. */
    val snapshotTemplate: JSONObject
) {
    /** The template to use for [prayerKey] on a day that is (not) a Friday. */
    fun templateFor(prayerKey: String, isFriday: Boolean): PrayerTemplate? {
        if (prayerKey == DHUHR && isFriday && jumuah != null) return jumuah
        return prayers[prayerKey]
    }

    companion object {
        const val SCHEMA_VERSION = 1
        const val DHUHR = "dhuhr"

        /**
         * Parses a config, or returns `null` when it is missing, malformed or
         * written with a schema this build does not understand — the widget
         * then falls back to the app's own snapshot.
         */
        fun parse(raw: String?): PrayerEngineConfig? {
            if (raw.isNullOrBlank()) return null
            return try {
                val json = JSONObject(raw)
                if (json.optInt("schemaVersion", -1) != SCHEMA_VERSION) return null
                PrayerEngineConfig(
                    calculation = CalculationInput.fromJson(json.getJSONObject("calculation")),
                    zoneId = parseZone(json.optString("timezone", "")),
                    windowRules = WindowRules.fromJson(json.getJSONObject("windowRules")),
                    clockFormat = ClockFormat.fromJson(json.getJSONObject("timeFormat")),
                    labels = EngineLabels.fromJson(json.getJSONObject("labels")),
                    prayers = parseTemplates(json.getJSONObject("prayers")),
                    jumuah = json.optJSONObject("jumuah")?.let(PrayerTemplate::fromJson),
                    snapshotTemplate = json.getJSONObject("snapshotTemplate")
                )
            } catch (_: Exception) {
                null
            }
        }

        private fun parseZone(id: String): ZoneId? =
            if (id.isBlank()) null else runCatching { ZoneId.of(id) }.getOrNull()

        private fun parseTemplates(json: JSONObject): Map<String, PrayerTemplate> {
            val result = LinkedHashMap<String, PrayerTemplate>()
            for (key in json.keys()) {
                result[key] = PrayerTemplate.fromJson(json.getJSONObject(key))
            }
            return result
        }
    }
}

/** Resolved adhan parameters; adjustments already include the method's own. */
data class CalculationInput(
    val latitude: Double,
    val longitude: Double,
    val fajrAngle: Double,
    val ishaAngle: Double,
    val ishaInterval: Int,
    val madhab: String,
    val highLatitudeRule: String,
    val adjustments: PrayerOffsets
) {
    companion object {
        fun fromJson(json: JSONObject): CalculationInput {
            val adjustments = json.getJSONObject("adjustments")
            return CalculationInput(
                latitude = json.getDouble("latitude"),
                longitude = json.getDouble("longitude"),
                fajrAngle = json.getDouble("fajrAngle"),
                ishaAngle = json.optDouble("ishaAngle", 0.0),
                ishaInterval = json.optInt("ishaInterval", 0),
                madhab = json.getString("madhab"),
                highLatitudeRule = json.getString("highLatitudeRule"),
                adjustments = PrayerOffsets(
                    fajr = adjustments.optInt("fajr"),
                    sunrise = adjustments.optInt("sunrise"),
                    dhuhr = adjustments.optInt("dhuhr"),
                    asr = adjustments.optInt("asr"),
                    maghrib = adjustments.optInt("maghrib"),
                    isha = adjustments.optInt("isha")
                )
            )
        }
    }
}

data class PrayerOffsets(
    val fajr: Int = 0,
    val sunrise: Int = 0,
    val dhuhr: Int = 0,
    val asr: Int = 0,
    val maghrib: Int = 0,
    val isha: Int = 0
)

/** Fixed offsets that shape the non-fard windows (forbidden times, Ishraq…). */
data class WindowRules(
    val sunriseForbiddenMinutes: Long,
    val ishraqMinutesAfterSunrise: Long,
    val zawalMinutesBeforeDhuhr: Long,
    val sunsetForbiddenMinutes: Long
) {
    companion object {
        fun fromJson(json: JSONObject) = WindowRules(
            sunriseForbiddenMinutes = json.getLong("sunriseForbiddenMinutes"),
            ishraqMinutesAfterSunrise = json.getLong("ishraqMinutesAfterSunrise"),
            zawalMinutesBeforeDhuhr = json.getLong("zawalMinutesBeforeDhuhr"),
            sunsetForbiddenMinutes = json.getLong("sunsetForbiddenMinutes")
        )
    }
}

data class EngineLabels(
    /** Label per window key, e.g. `fajr`, `forbiddenSunrise`, `tahajjudNight`. */
    val windows: Map<String, String>,
    /** Night window that still carries Isha's actions ("Tahajjud · Isha"). */
    val nightIsha: String,
    val none: String,
    /** One-letter labels for the five fard prayers. */
    val shortLabels: Map<String, String>
) {
    fun window(key: String): String = windows[key] ?: key

    companion object {
        fun fromJson(json: JSONObject): EngineLabels {
            val windows = LinkedHashMap<String, String>()
            for (key in json.keys()) {
                val value = json.opt(key)
                if (value is String) windows[key] = value
            }
            val shortJson = json.optJSONObject("shortLabels") ?: JSONObject()
            val shortLabels = LinkedHashMap<String, String>()
            for (key in shortJson.keys()) shortLabels[key] = shortJson.getString(key)
            return EngineLabels(
                windows = windows,
                nightIsha = json.optString("nightIsha", windows["tahajjudNight"] ?: ""),
                none = json.optString("none", ""),
                shortLabels = shortLabels
            )
        }
    }
}

/** A prayer's label plus its actionable parts in snapshot JSON form. */
data class PrayerTemplate(
    val label: String,
    val isJumuah: Boolean,
    val parts: JSONArray
) {
    companion object {
        fun fromJson(json: JSONObject) = PrayerTemplate(
            label = json.getString("label"),
            isJumuah = json.optBoolean("isJumuah"),
            parts = json.optJSONArray("parts") ?: JSONArray()
        )
    }
}
