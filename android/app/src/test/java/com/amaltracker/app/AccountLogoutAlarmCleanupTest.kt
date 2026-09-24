package com.amaltracker.app

import android.content.Context
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.mockito.Mockito.anyInt
import org.mockito.Mockito.anyString
import org.mockito.Mockito.mock
import org.mockito.Mockito.never
import org.mockito.Mockito.verify
import org.mockito.Mockito.`when`

class AccountLogoutAlarmCleanupTest {
    @Test
    fun `successful logout deletes native private metadata and blocks boot restore`() {
        val context = mock(Context::class.java)
        val native = FakeSharedPreferences().apply {
            data["strong_alarm_rule_occurrence_title"] = "User A private reminder"
            data["pending_actions"] = "User A private action"
        }
        val queue = FakeSharedPreferences()
        val mission = FakeSharedPreferences()
        val legacyQueue = FakeSharedPreferences()
        `when`(context.getSharedPreferences(anyString(), anyInt())).thenAnswer { invocation ->
            when (invocation.getArgument<String>(0)) {
                "iam_native_alarms_prefs" -> native
                "pending_alarm_queue" -> queue
                "iam_pending_alarms" -> legacyQueue
                "iam_alarm_mission_prefs" -> mission
                else -> FakeSharedPreferences()
            }
        }

        assertTrue(NativeAlarmScheduler.cancelAllAccountAlarmsForSignOut(context))
        assertEquals(setOf("account_logout_cleanup_pending"), native.data.keys)
        assertEquals(true, native.data["account_logout_cleanup_pending"])
        assertEquals("[]", queue.getString("queue", null))
        assertFalse(NativeAlarmScheduler.isStrongOccurrenceScheduled(context, "rule", "occurrence"))
        assertFalse(NativeAlarmScheduler.isStandardWakeScheduled(context, "rule", 42))

        NativeAlarmScheduler.rescheduleAllActiveAlarms(context)
        verify(context, never()).getSystemService(Context.ALARM_SERVICE)

        assertTrue(NativeAlarmScheduler.resumeAccountAlarmsForAuthenticatedUser(context))
        // A stale delivery from User A stays rejected even after User B logs in.
        assertFalse(NativeAlarmScheduler.isStrongOccurrenceScheduled(context, "rule", "occurrence"))
        assertFalse(NativeAlarmScheduler.isStandardWakeScheduled(context, "rule", 42))
    }

    @Test
    fun `failed durable marker prevents logout from continuing`() {
        val context = mock(Context::class.java)
        val native = FakeSharedPreferences().apply {
            data["strong_alarm_rule_occurrence_title"] = "User A private reminder"
            failCommit = true
        }
        `when`(context.getSharedPreferences(anyString(), anyInt())).thenReturn(native)

        assertFalse(NativeAlarmScheduler.cancelAllAccountAlarmsForSignOut(context))
        assertEquals("User A private reminder", native.data["strong_alarm_rule_occurrence_title"])
    }
}
