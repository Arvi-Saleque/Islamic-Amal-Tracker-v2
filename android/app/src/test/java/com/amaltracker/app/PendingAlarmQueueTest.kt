package com.amaltracker.app

import com.amaltracker.app.PendingAlarmQueue
import com.amaltracker.app.TerminalOccurrenceLedger

import android.content.Context
import android.content.SharedPreferences
import org.junit.Assert.*
import org.junit.Before
import org.junit.Test
import org.mockito.Mockito.*

class PendingAlarmQueueTest {
    private lateinit var context: Context
    private lateinit var prefs: SharedPreferences
    private lateinit var editor: SharedPreferences.Editor
    private var prefsData = mutableMapOf<String, String>()

    @Before
    fun setup() {
        AlarmForegroundService.activeInstance = null
        context = mock(Context::class.java)
        prefs = mock(SharedPreferences::class.java)
        editor = mock(SharedPreferences.Editor::class.java)

        `when`(context.getSharedPreferences(anyString(), anyInt())).thenReturn(prefs)
        `when`(prefs.edit()).thenReturn(editor)
        `when`(prefs.getString(anyString(), isNull())).thenAnswer { inv ->
            prefsData[inv.arguments[0] as String]
        }
        `when`(editor.putString(anyString(), anyString())).thenAnswer { inv ->
            prefsData[inv.arguments[0] as String] = inv.arguments[1] as String
            editor
        }
        `when`(editor.remove(anyString())).thenAnswer { inv ->
            prefsData.remove(inv.arguments[0] as String)
            editor
        }
        `when`(editor.commit()).thenReturn(true)
        
        prefsData.clear()
    }

    private fun createPayload(ruleId: String, occurrenceId: String): StrongAlarmPayload {
        return StrongAlarmPayload(
            ruleId = ruleId, occurrenceId = occurrenceId, title = "T", body = "B", triggerAtMillis = 1000L,
            payload = "", dismissLabel = "D", snoozeLabel = "S", snoozeMinutes = 5, tone = "beep",
            missionRequired = true, missionType = "math", missionTarget = 3, missionDhikrText = null,
            missionInactivityTimeoutSeconds = 30, snoozeAllowed = true, maxSnoozeCount = 3
        )
    }

    @Test
    fun testEnqueueAndPeek() {
        val queue = PendingAlarmQueue(prefs)
        val payload = createPayload("r1", "o1")
        assertEquals(QueueEnqueueResult.ENQUEUED, queue.enqueue(payload, 1000L, 1000L))
        
        val oldest = queue.peekOldestPending(1000L)
        assertNotNull(oldest)
        assertEquals("o1", oldest?.occurrenceId)
        assertEquals(QueueState.PENDING, oldest?.queueState)
    }

    @Test
    fun testClaimNextPending() {
        val queue = PendingAlarmQueue(prefs)
        queue.enqueue(createPayload("r1", "o1"), 1000L, 1000L)
        
        val claimed = queue.claimNextPending("token1", 2000L)
        assertNotNull(claimed)
        assertEquals("o1", claimed?.occurrenceId)
        assertEquals(QueueState.CLAIMED, claimed?.queueState)
        assertEquals(2000L, claimed?.claimAtMillis)
        
        // Peek should now return null because there are no PENDING entries
        assertNull(queue.peekOldestPending(2000L))
    }

    @Test
    fun testResetClaims() {
        val queue = PendingAlarmQueue(prefs)
        queue.enqueue(createPayload("r1", "o1"), 1000L, 1000L)
        queue.claimNextPending("token1", 2000L)
        
        queue.releaseClaim("r1", "o1", "token1", 3000L)
        
        val oldest = queue.peekOldestPending(3000L)
        assertNotNull(oldest)
        assertEquals(QueueState.PENDING, oldest?.queueState)
        assertNull(oldest?.claimAtMillis)
    }

    @Test
    fun testRemoveByOccurrenceId() {
        val queue = PendingAlarmQueue(prefs)
        queue.enqueue(createPayload("r1", "o1"), 1000L, 1000L)
        queue.enqueue(createPayload("r1", "o2"), 2000L, 2000L)
        
        assertTrue(queue.removeByOccurrenceId("r1", "o1", 3000L))
        assertEquals(1, queue.count(3000L))
        assertEquals("o2", queue.peekOldestPending(3000L)?.occurrenceId)
    }

    @Test
    fun testCancelByRuleId() {
        val queue = PendingAlarmQueue(prefs)
        queue.enqueue(createPayload("r1", "o1"), 1000L, 1000L)
        queue.enqueue(createPayload("r1", "o2"), 2000L, 2000L)
        queue.enqueue(createPayload("r2", "o3"), 3000L, 3000L)
        
        assertEquals(2, queue.cancelByRuleId("r1", 4000L))
        assertEquals(1, queue.count(4000L))
        assertEquals("o3", queue.peekOldestPending(4000L)?.occurrenceId)
    }
}
