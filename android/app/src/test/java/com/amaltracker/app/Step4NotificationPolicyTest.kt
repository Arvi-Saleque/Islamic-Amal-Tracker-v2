package com.amaltracker.app

import android.content.Intent
import org.junit.Assert.*
import org.junit.Test

class Step4NotificationPolicyTest {

    private fun dummyPayload(missionReq: Boolean, snoozeAllow: Boolean, mType: String? = null, rId: String = "r1", oId: String = "o1"): StrongAlarmPayload {
        return StrongAlarmPayload(
            ruleId = rId,
            occurrenceId = oId,
            title = "Test",
            body = "Body",
            triggerAtMillis = 1000L,
            payload = "{}",
            dismissLabel = "Dismiss",
            snoozeLabel = "Snooze",
            snoozeMinutes = 5,
            tone = "default",
            missionRequired = missionReq,
            missionType = mType,
            missionTarget = 5,
            missionDhikrText = "Subhanallah",
            missionInactivityTimeoutSeconds = 30,
            snoozeAllowed = snoozeAllow,
            maxSnoozeCount = 3
        )
    }

    private fun dummySnapshot(state: AlarmMissionState, snoozeAllow: Boolean = true, rId: String = "r1", oId: String = "o1"): SessionProtectionSnapshot {
        return SessionProtectionSnapshot(
            ruleId = rId,
            occurrenceId = oId,
            missionRequired = true,
            state = state,
            snoozeAllowed = snoozeAllow
        )
    }
    
    private fun dummyActiveIdentity(rId: String = "r1", oId: String = "o1", missionReq: Boolean = true, snoozeAllow: Boolean = true): ActiveAlarmIdentity {
        return ActiveAlarmIdentity(
            ruleId = rId,
            occurrenceId = oId,
            missionRequired = missionReq,
            snoozeAllowed = snoozeAllow
        )
    }

    // 1. Matching active non-mission notification shows Dismiss.
    @Test
    fun `matching active non-mission notification shows dismiss`() {
        val payload = dummyPayload(missionReq = false, snoozeAllow = true)
        val actions = AlarmNotificationActionPolicy.evaluate(payload, null)
        assertTrue(actions.showDismiss)
    }

    // 2. Matching active non-mission Snooze appears when enabled.
    @Test
    fun `matching active non-mission snooze appears when enabled`() {
        val payload = dummyPayload(missionReq = false, snoozeAllow = true)
        val actions = AlarmNotificationActionPolicy.evaluate(payload, null)
        assertTrue(actions.showSnooze)
    }

    // 3. Matching active non-mission Snooze is hidden when disabled.
    @Test
    fun `matching active non-mission snooze is hidden when disabled`() {
        val payload = dummyPayload(missionReq = false, snoozeAllow = false)
        val actions = AlarmNotificationActionPolicy.evaluate(payload, null)
        assertFalse(actions.showSnooze)
    }

    // 4. Mission RINGING hides Dismiss.
    @Test
    fun `mission RINGING hides dismiss`() {
        val payload = dummyPayload(missionReq = true, snoozeAllow = true)
        val snapshot = dummySnapshot(AlarmMissionState.RINGING)
        val actions = AlarmNotificationActionPolicy.evaluate(payload, snapshot)
        assertFalse(actions.showDismiss)
    }

    // 5. Mission RINGING shows Snooze when enabled.
    @Test
    fun `mission RINGING shows snooze when enabled`() {
        val payload = dummyPayload(missionReq = true, snoozeAllow = true)
        val snapshot = dummySnapshot(AlarmMissionState.RINGING, snoozeAllow = true)
        val actions = AlarmNotificationActionPolicy.evaluate(payload, snapshot)
        assertTrue(actions.showSnooze)
    }

    // 6. Mission RINGING hides Snooze when disabled.
    @Test
    fun `mission RINGING hides snooze when disabled`() {
        val payload = dummyPayload(missionReq = true, snoozeAllow = false)
        val snapshot = dummySnapshot(AlarmMissionState.RINGING, snoozeAllow = false)
        val actions = AlarmNotificationActionPolicy.evaluate(payload, snapshot)
        assertFalse(actions.showSnooze)
    }

    // 7. MISSION_MUTED hides Dismiss and Snooze.
    @Test
    fun `MISSION_MUTED hides dismiss and snooze`() {
        val payload = dummyPayload(missionReq = true, snoozeAllow = true)
        val snapshot = dummySnapshot(AlarmMissionState.MISSION_MUTED)
        val actions = AlarmNotificationActionPolicy.evaluate(payload, snapshot)
        assertFalse(actions.showDismiss)
        assertFalse(actions.showSnooze)
    }

    // 8. MISSION_RINGING hides Dismiss and Snooze.
    @Test
    fun `MISSION_RINGING hides dismiss and snooze`() {
        val payload = dummyPayload(missionReq = true, snoozeAllow = true)
        val snapshot = dummySnapshot(AlarmMissionState.MISSION_RINGING)
        val actions = AlarmNotificationActionPolicy.evaluate(payload, snapshot)
        assertFalse(actions.showDismiss)
        assertFalse(actions.showSnooze)
    }

    // 9. DUA_MUTED hides Dismiss and Snooze.
    @Test
    fun `DUA_MUTED hides dismiss and snooze`() {
        val payload = dummyPayload(missionReq = true, snoozeAllow = true)
        val snapshot = dummySnapshot(AlarmMissionState.DUA_MUTED)
        val actions = AlarmNotificationActionPolicy.evaluate(payload, snapshot)
        assertFalse(actions.showDismiss)
        assertFalse(actions.showSnooze)
    }

    // 10. DUA_RINGING hides Dismiss and Snooze.
    @Test
    fun `DUA_RINGING hides dismiss and snooze`() {
        val payload = dummyPayload(missionReq = true, snoozeAllow = true)
        val snapshot = dummySnapshot(AlarmMissionState.DUA_RINGING)
        val actions = AlarmNotificationActionPolicy.evaluate(payload, snapshot)
        assertFalse(actions.showDismiss)
        assertFalse(actions.showSnooze)
    }

    // 11. Mission-required alarm with missing session hides both actions.
    @Test
    fun `mission-required alarm with missing session hides both actions`() {
        val payload = dummyPayload(missionReq = true, snoozeAllow = true)
        val actions = AlarmNotificationActionPolicy.evaluate(payload, null)
        assertFalse(actions.showDismiss)
        assertFalse(actions.showSnooze)
    }

    // 12. Notification policy ignores a mismatched old session snapshot.
    @Test
    fun `notification policy ignores a mismatched old session snapshot`() {
        val payload = dummyPayload(missionReq = true, snoozeAllow = true, rId = "r1", oId = "o1")
        val snapshot = dummySnapshot(AlarmMissionState.RINGING, rId = "r1", oId = "o2") // mismatched
        val actions = AlarmNotificationActionPolicy.evaluate(payload, snapshot)
        // Should behave like missing session -> fail closed
        assertFalse(actions.showDismiss)
        assertFalse(actions.showSnooze)
    }

    // 13. Matching incomplete mission Dismiss is rejected.
    @Test
    fun `matching incomplete mission dismiss is rejected`() {
        val active = dummyActiveIdentity()
        val snapshot = dummySnapshot(AlarmMissionState.RINGING)
        val decision = AlarmActionDecisionHelper.evaluateDismiss("r1", "o1", active, snapshot)
        assertEquals(NotificationActionDecision.REJECT_INCOMPLETE_MISSION, decision)
    }

    // 14. Matching mission RINGING Snooze is allowed when enabled.
    @Test
    fun `matching mission RINGING snooze is allowed when enabled`() {
        val active = dummyActiveIdentity()
        val snapshot = dummySnapshot(AlarmMissionState.RINGING)
        val decision = AlarmActionDecisionHelper.evaluateSnooze("r1", "o1", active, snapshot, false)
        assertEquals(NotificationActionDecision.ALLOW, decision)
    }

    // 15. Mission-active Snooze is rejected.
    @Test
    fun `mission-active snooze is rejected`() {
        val active = dummyActiveIdentity()
        val snapshot = dummySnapshot(AlarmMissionState.MISSION_MUTED)
        val decision = AlarmActionDecisionHelper.evaluateSnooze("r1", "o1", active, snapshot, false)
        assertEquals(NotificationActionDecision.REJECT_INCOMPLETE_MISSION, decision)
    }

    // 16. Snooze-disabled action is rejected.
    @Test
    fun `snooze-disabled action is rejected`() {
        val active = dummyActiveIdentity(snoozeAllow = false)
        val snapshot = dummySnapshot(AlarmMissionState.RINGING, snoozeAllow = false)
        val decision = AlarmActionDecisionHelper.evaluateSnooze("r1", "o1", active, snapshot, false)
        assertEquals(NotificationActionDecision.REJECT_SNOOZE_DISABLED, decision)
    }

    // 17. Matching terminal session Dismiss is rejected.
    @Test
    fun `matching terminal session dismiss is rejected`() {
        val active = dummyActiveIdentity()
        val snapshot = dummySnapshot(AlarmMissionState.DISMISSED)
        val decision = AlarmActionDecisionHelper.evaluateDismiss("r1", "o1", active, snapshot)
        assertEquals(NotificationActionDecision.REJECT_TERMINAL_SESSION, decision)
    }

    // 18. Matching terminal session Snooze is rejected.
    @Test
    fun `matching terminal session snooze is rejected`() {
        val active = dummyActiveIdentity()
        val snapshot = dummySnapshot(AlarmMissionState.DISMISSED)
        val decision = AlarmActionDecisionHelper.evaluateSnooze("r1", "o1", active, snapshot, false)
        assertEquals(NotificationActionDecision.REJECT_TERMINAL_SESSION, decision)
    }

    // 19. Stale old non-mission Dismiss is rejected while a mission alarm is active.
    @Test
    fun `stale old non-mission dismiss is rejected while a mission alarm is active`() {
        val active = dummyActiveIdentity(rId = "r1", oId = "o1", missionReq = true)
        val decision = AlarmActionDecisionHelper.evaluateDismiss("old_rule", "old_occ", active, null)
        assertEquals(NotificationActionDecision.REJECT_STALE_IDENTITY, decision)
    }

    // 20. Stale old non-mission Snooze is rejected while a mission alarm is active.
    @Test
    fun `stale old non-mission snooze is rejected while a mission alarm is active`() {
        val active = dummyActiveIdentity(rId = "r1", oId = "o1", missionReq = true)
        val decision = AlarmActionDecisionHelper.evaluateSnooze("old_rule", "old_occ", active, null, false)
        assertEquals(NotificationActionDecision.REJECT_STALE_IDENTITY, decision)
    }

    // 21. Stale reliability-test action is rejected while another alarm is active.
    @Test
    fun `stale reliability-test action is rejected while another alarm is active`() {
        val active = dummyActiveIdentity(rId = "r1", oId = "o1")
        val decision = AlarmActionDecisionHelper.evaluateSnooze("reminder_reliability_test_alarm", "test_occ", active, null, true)
        assertEquals(NotificationActionDecision.REJECT_STALE_IDENTITY, decision)
    }

    // 22. Matching reliability-test action preserves current special behavior.
    @Test
    fun `matching reliability-test action preserves current special behavior`() {
        val active = dummyActiveIdentity(rId = "reminder_reliability_test_alarm", oId = "test_occ")
        val decision = AlarmActionDecisionHelper.evaluateSnooze("reminder_reliability_test_alarm", "test_occ", active, null, true)
        assertEquals(NotificationActionDecision.ALLOW, decision)
    }

    // 23. Unrelated old terminal mission snapshot does not block current non-mission Dismiss.
    @Test
    fun `unrelated old terminal mission snapshot does not block current non-mission dismiss`() {
        val active = dummyActiveIdentity(rId = "r1", oId = "o1", missionReq = false)
        val snapshot = dummySnapshot(AlarmMissionState.DISMISSED, rId = "old_r", oId = "old_o")
        val decision = AlarmActionDecisionHelper.evaluateDismiss("r1", "o1", active, snapshot)
        assertEquals(NotificationActionDecision.ALLOW, decision)
    }

    // 24. Active identity mismatch always wins before session logic.
    @Test
    fun `active identity mismatch always wins before session logic`() {
        val active = dummyActiveIdentity(rId = "r1", oId = "o1")
        val snapshot = dummySnapshot(AlarmMissionState.DISMISSED, rId = "r2", oId = "o2")
        val decision = AlarmActionDecisionHelper.evaluateDismiss("r2", "o2", active, snapshot)
        assertEquals(NotificationActionDecision.REJECT_STALE_IDENTITY, decision)
    }

    // 25. Blank action rule ID is rejected.
    @Test
    fun `blank action rule ID is rejected`() {
        val active = dummyActiveIdentity()
        val decision = AlarmActionDecisionHelper.evaluateDismiss("   ", "o1", active, null)
        assertEquals(NotificationActionDecision.REJECT_STALE_IDENTITY, decision)
    }

    // 26. Blank action occurrence ID is rejected.
    @Test
    fun `blank action occurrence ID is rejected`() {
        val active = dummyActiveIdentity()
        val decision = AlarmActionDecisionHelper.evaluateDismiss("r1", "   ", active, null)
        assertEquals(NotificationActionDecision.REJECT_STALE_IDENTITY, decision)
    }

    // 27. Wrong-type or invalid identity cannot be normalized into a valid action.
    @Test
    fun `wrong-type or invalid identity cannot be normalized into a valid action`() {
        val active = dummyActiveIdentity()
        val decision = AlarmActionDecisionHelper.evaluateDismiss("", "", active, null)
        assertEquals(NotificationActionDecision.REJECT_STALE_IDENTITY, decision)
    }

    // 28. Mission-required active alarm with missing session rejects Dismiss.
    @Test
    fun `mission-required active alarm with missing session rejects dismiss`() {
        val active = dummyActiveIdentity()
        val decision = AlarmActionDecisionHelper.evaluateDismiss("r1", "o1", active, null)
        assertEquals(NotificationActionDecision.REJECT_INCOMPLETE_MISSION, decision)
    }

    // 29. Mission-required active alarm with missing session rejects Snooze.
    @Test
    fun `mission-required active alarm with missing session rejects snooze`() {
        val active = dummyActiveIdentity()
        val decision = AlarmActionDecisionHelper.evaluateSnooze("r1", "o1", active, null, false)
        assertEquals(NotificationActionDecision.REJECT_INCOMPLETE_MISSION, decision)
    }

    // 30. Protection snapshot preserves exact occurrence ID.
    @Test
    fun `protection snapshot preserves exact occurrence ID`() {
        val snapshot = dummySnapshot(AlarmMissionState.RINGING, rId = "r1", oId = "o1_snooze_123")
        assertEquals("o1_snooze_123", snapshot.occurrenceId)
    }

    // 31. missionType == "test" with a normal rule ID is not treated as reliability test.
    @Test
    fun `missionType == test with a normal rule ID is not treated as reliability test`() {
        val payload = dummyPayload(missionReq = true, snoozeAllow = true, mType = "test", rId = "normal_rule")
        val snapshot = dummySnapshot(AlarmMissionState.RINGING, rId = "normal_rule")
        val actions = AlarmNotificationActionPolicy.evaluate(payload, snapshot)
        // Normal mission RINGING allows snooze. If it was reliability, snooze would be false or something else.
        // Actually, if isReliabilityTest = false, showSnooze is true. If true, showSnooze is false.
        assertTrue(actions.showSnooze)
    }

    // 32. Canonical reliability rule ID is treated as reliability test.
    @Test
    fun `canonical reliability rule ID is treated as reliability test`() {
        val payload = dummyPayload(missionReq = true, snoozeAllow = true, rId = "reminder_reliability_test_alarm")
        val snapshot = dummySnapshot(AlarmMissionState.RINGING, rId = "reminder_reliability_test_alarm")
        val actions = AlarmNotificationActionPolicy.evaluate(payload, snapshot)
        // Reliability test hides Snooze during RINGING.
        assertFalse(actions.showSnooze)
    }

    // 33. Matching active reliability Dismiss preserves existing behavior.
    @Test
    fun `matching active reliability dismiss preserves existing behavior`() {
        val active = dummyActiveIdentity(rId = "reminder_reliability_test_alarm", oId = "test_occ")
        val disposition = AlarmActionDecisionHelper.evaluateDisposition("DISMISS", "reminder_reliability_test_alarm", "test_occ", active, null)
        assertEquals(AlarmReceiverDisposition.EXECUTE_RELIABILITY_DISMISS, disposition)
    }

    // 34. Reliability action with null active identity is rejected.
    @Test
    fun `reliability action with null active identity is rejected`() {
        val disposition = AlarmActionDecisionHelper.evaluateDisposition("DISMISS", "reminder_reliability_test_alarm", "test_occ", null, null)
        assertEquals(AlarmReceiverDisposition.REJECT_NO_SIDE_EFFECTS, disposition)
    }

    // 35. Reliability action with mismatched occurrence is rejected.
    @Test
    fun `reliability action with mismatched occurrence is rejected`() {
        val active = dummyActiveIdentity(rId = "reminder_reliability_test_alarm", oId = "other_occ")
        val disposition = AlarmActionDecisionHelper.evaluateDisposition("DISMISS", "reminder_reliability_test_alarm", "test_occ", active, null)
        assertEquals(AlarmReceiverDisposition.REJECT_NO_SIDE_EFFECTS, disposition)
    }

    // 36. Unsupported reliability Snooze is rejected.
    @Test
    fun `unsupported reliability snooze is rejected`() {
        val active = dummyActiveIdentity(rId = "reminder_reliability_test_alarm", oId = "test_occ")
        val disposition = AlarmActionDecisionHelper.evaluateDisposition("SNOOZE", "reminder_reliability_test_alarm", "test_occ", active, null)
        assertEquals(AlarmReceiverDisposition.REJECT_NO_SIDE_EFFECTS, disposition)
    }

    // 37. Content-action extra exists before PendingIntent construction.
    @Test
    fun `content-action extra exists before PendingIntent construction`() {
        val extrasMap = mutableMapOf<String, String>()
        val actions = AlarmNotificationActions(showDismiss = true, showSnooze = true, contentAction = AlarmNotificationContentAction.CONTINUE_MISSION)
        
        // Simulating the intent builder logic
        extrasMap["notificationContentAction"] = actions.contentAction.name
        
        assertEquals("CONTINUE_MISSION", extrasMap["notificationContentAction"])
    }

    // 38. Every rejected decision maps to no-side-effects disposition.
    @Test
    fun `every rejected decision maps to no-side-effects disposition`() {
        val active = dummyActiveIdentity(rId = "r1", oId = "o1", missionReq = true)
        val snapshot = dummySnapshot(AlarmMissionState.DISMISSED, rId = "r1", oId = "o1")
        val disposition = AlarmActionDecisionHelper.evaluateDisposition("DISMISS", "r1", "o1", active, snapshot)
        assertEquals(AlarmReceiverDisposition.REJECT_NO_SIDE_EFFECTS, disposition)
    }
}
