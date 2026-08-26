package com.amaltracker.app.widgets

import java.time.Instant
import java.time.ZoneId

object WidgetSnapshotDate {
    fun todayIso(
        nowMillis: Long = System.currentTimeMillis(),
        zoneId: ZoneId = ZoneId.systemDefault()
    ): String {
        return Instant.ofEpochMilli(nowMillis).atZone(zoneId).toLocalDate().toString()
    }

    fun isCurrent(
        snapshotDateIso: String,
        nowMillis: Long = System.currentTimeMillis(),
        zoneId: ZoneId = ZoneId.systemDefault()
    ): Boolean {
        return snapshotDateIso == todayIso(nowMillis, zoneId)
    }

    fun nextMidnightMillis(
        nowMillis: Long = System.currentTimeMillis(),
        zoneId: ZoneId = ZoneId.systemDefault()
    ): Long {
        val nextDate = Instant.ofEpochMilli(nowMillis)
            .atZone(zoneId)
            .toLocalDate()
            .plusDays(1)
        return nextDate.atStartOfDay(zoneId).toInstant().toEpochMilli()
    }
}
