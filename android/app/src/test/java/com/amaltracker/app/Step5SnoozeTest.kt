package com.amaltracker.app

import com.amaltracker.app.PendingAlarmQueue
import com.amaltracker.app.TerminalOccurrenceLedger

import org.junit.Assert.assertEquals
import org.junit.Test

class Step5SnoozeTest {

    private val ruleId = "r1"
    private val occurrenceId = "o1"

    private fun createIdentity(
        ruleId: String = this.ruleId,
        occurrenceId: String = this.occurrenceId,
        missionRequired: Boolean = true,
        snoozeAllowed: Boolean = true
    ): ActiveAlarmIdentity {
        return ActiveAlarmIdentity(
            ruleId = ruleId,
            occurrenceId = occurrenceId,
            missionRequired = missionRequired,
            snoozeAllowed = snoozeAllowed
        )
    }

    private fun createSnapshot(
        state: AlarmMissionState = AlarmMissionState.RINGING,
        snoozeAllowed: Boolean = true
    ): AlarmMissionSessionSnapshot {
        return AlarmMissionSessionSnapshot(
            ruleId = ruleId,
            occurrenceId = occurrenceId,
            sessionToken = "token",
            state = state,
            missionPhase = MissionPhase.NONE,
            missionProgress = 0,
            missionSnapshot = null,
            timeoutSeconds = 60,
            muteDeadlineAtMillis = null
        )
    }

    @Test
    fun `Null active payload Snooze is rejected`() {
        val decision = AlarmActionDecisionHelper.evaluateSnooze(ruleId, occurrenceId, null, null)
        assertEquals(NotificationActionDecision.REJECT_STALE_IDENTITY, decision)
    }

    @Test
    fun `Stale rule Snooze is rejected`() {
        val active = createIdentity(ruleId = "r2")
        val decision = AlarmActionDecisionHelper.evaluateSnooze(ruleId, occurrenceId, active, createSnapshot())
        assertEquals(NotificationActionDecision.REJECT_STALE_IDENTITY, decision)
    }

    @Test
    fun `Stale occurrence Snooze is rejected`() {
        val active = createIdentity(occurrenceId = "o2")
        val decision = AlarmActionDecisionHelper.evaluateSnooze(ruleId, occurrenceId, active, createSnapshot())
        assertEquals(NotificationActionDecision.REJECT_STALE_IDENTITY, decision)
    }

    @Test
    fun `Snooze-disabled active payload is rejected`() {
        val active = createIdentity(snoozeAllowed = false)
        val decision = AlarmActionDecisionHelper.evaluateSnooze(ruleId, occurrenceId, active, createSnapshot())
        assertEquals(NotificationActionDecision.REJECT_SNOOZE_DISABLED, decision)
    }

    @Test
    fun `Mission RINGING Snooze is allowed when enabled`() {
        val active = createIdentity()
        val snapshot = createSnapshot(state = AlarmMissionState.RINGING)
        val decision = AlarmActionDecisionHelper.evaluateSnooze(ruleId, occurrenceId, active, snapshot)
        assertEquals(NotificationActionDecision.ALLOW, decision)
    }

    @Test
    fun `MISSION_MUTED Snooze is rejected`() {
        val active = createIdentity()
        val snapshot = createSnapshot(state = AlarmMissionState.MISSION_MUTED)
        val decision = AlarmActionDecisionHelper.evaluateSnooze(ruleId, occurrenceId, active, snapshot)
        assertEquals(NotificationActionDecision.REJECT_INCOMPLETE_MISSION, decision)
    }

    @Test
    fun `MISSION_RINGING Snooze is rejected`() {
        val active = createIdentity()
        val snapshot = createSnapshot(state = AlarmMissionState.MISSION_RINGING)
        val decision = AlarmActionDecisionHelper.evaluateSnooze(ruleId, occurrenceId, active, snapshot)
        assertEquals(NotificationActionDecision.REJECT_INCOMPLETE_MISSION, decision)
    }

    @Test
    fun `DUA_MUTED Snooze is rejected`() {
        val active = createIdentity()
        val snapshot = createSnapshot(state = AlarmMissionState.DUA_MUTED)
        val decision = AlarmActionDecisionHelper.evaluateSnooze(ruleId, occurrenceId, active, snapshot)
        assertEquals(NotificationActionDecision.REJECT_INCOMPLETE_MISSION, decision)
    }

    @Test
    fun `DUA_RINGING Snooze is rejected`() {
        val active = createIdentity()
        val snapshot = createSnapshot(state = AlarmMissionState.DUA_RINGING)
        val decision = AlarmActionDecisionHelper.evaluateSnooze(ruleId, occurrenceId, active, snapshot)
        assertEquals(NotificationActionDecision.REJECT_INCOMPLETE_MISSION, decision)
    }

    @Test
    fun `Terminal-session Snooze is rejected`() {
        val active = createIdentity()
        val snapshotDismissed = createSnapshot(state = AlarmMissionState.DISMISSED)
        assertEquals(
            NotificationActionDecision.REJECT_TERMINAL_SESSION,
            AlarmActionDecisionHelper.evaluateSnooze(ruleId, occurrenceId, active, snapshotDismissed)
        )
        val snapshotSnoozed = createSnapshot(state = AlarmMissionState.SNOOZED)
        assertEquals(
            NotificationActionDecision.REJECT_TERMINAL_SESSION,
            AlarmActionDecisionHelper.evaluateSnooze(ruleId, occurrenceId, active, snapshotSnoozed)
        )
    }

    @Test
    fun `Mission-required missing-session Snooze is rejected`() {
        val active = createIdentity()
        val decision = AlarmActionDecisionHelper.evaluateSnooze(ruleId, occurrenceId, active, null)
        assertEquals(NotificationActionDecision.REJECT_INCOMPLETE_MISSION, decision)
    }

    @Test
    fun `Matching non-mission Snooze is allowed`() {
        val active = createIdentity(missionRequired = false)
        val decision = AlarmActionDecisionHelper.evaluateSnooze(ruleId, occurrenceId, active, null)
        assertEquals(NotificationActionDecision.ALLOW, decision)
    }

    @Test
    fun `Scheduler true produces stop-service event disposition`() {
        val disposition = AlarmActionDecisionHelper.evaluateSnoozeExecution(true)
        assertEquals(SnoozeExecutionDisposition.STOP_SERVICE_AND_APPEND_EVENT, disposition)
    }

    @Test
    fun `Scheduler false produces no-side-effects disposition`() {
        val disposition = AlarmActionDecisionHelper.evaluateSnoozeExecution(false)
        assertEquals(SnoozeExecutionDisposition.KEEP_ALARM_ACTIVE_NO_SIDE_EFFECTS, disposition)
    }

    @Test
    fun `Identity mismatch produces no-side-effects disposition`() {
        val active = createIdentity(occurrenceId = "o2")
        val decision = AlarmActionDecisionHelper.evaluateSnooze(ruleId, occurrenceId, active, createSnapshot())
        assertEquals(NotificationActionDecision.REJECT_STALE_IDENTITY, decision)
    }

    @Test
    fun `Terminal-session rejection produces no-side-effects disposition`() {
        val active = createIdentity()
        val snapshotDismissed = createSnapshot(state = AlarmMissionState.DISMISSED)
        assertEquals(NotificationActionDecision.REJECT_TERMINAL_SESSION, AlarmActionDecisionHelper.evaluateSnooze(ruleId, occurrenceId, active, snapshotDismissed))
    }

    // --- Repeated Snooze Tests ---

    @Test
    fun `First Snooze creates a unique timestamp-based occurrence`() {
        val (snoozeId, _) = NativeAlarmScheduler.generateSnoozeIdentityAndPayload("occurrence_1", "{}", 1000)
        assertEquals("occurrence_1_snooze_1000", snoozeId)
    }

    @Test
    fun `Second Snooze creates another unique occurrence from the first Snooze occurrence`() {
        val (snoozeId, _) = NativeAlarmScheduler.generateSnoozeIdentityAndPayload("occurrence_1_snooze_1000", "{}", 2000)
        assertEquals("occurrence_1_snooze_1000_snooze_2000", snoozeId)
    }

    @Test
    fun `Exact second-Snooze identity passes policy`() {
        val secondOccurrence = "r1_snooze_1000_snooze_2000"
        val active = createIdentity(occurrenceId = secondOccurrence)
        val snapshot = createSnapshot(state = AlarmMissionState.RINGING)
        val decision = AlarmActionDecisionHelper.evaluateSnooze(ruleId, secondOccurrence, active, snapshot)
        assertEquals(NotificationActionDecision.ALLOW, decision)
    }

    @Test
    fun `Old first occurrence cannot Snooze the active second occurrence`() {
        val firstOccurrence = "r1_snooze_1000"
        val secondOccurrence = "r1_snooze_1000_snooze_2000"
        val active = createIdentity(occurrenceId = secondOccurrence)
        val snapshot = createSnapshot(state = AlarmMissionState.RINGING)
        val decision = AlarmActionDecisionHelper.evaluateSnooze(ruleId, firstOccurrence, active, snapshot)
        assertEquals(NotificationActionDecision.REJECT_STALE_IDENTITY, decision)
    }
}
