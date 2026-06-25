package com.amaltracker.app

data class WatchdogExpiryTransitionResult(
    val result: WatchdogExpiryResult,
    val session: AlarmMissionSessionSnapshot?
)
