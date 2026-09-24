package com.amaltracker.app

import android.content.Context
import android.content.SharedPreferences
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject

enum class QueueState {
    PENDING,
    CLAIMED
}

enum class QueueEnqueueResult {
    ENQUEUED,
    DUPLICATE,
    TERMINAL_OCCURRENCE,
    QUEUE_FULL,
    PERSISTENCE_FAILED,
    INVALID_PAYLOAD
}

data class PendingAlarmEntry(
    val ruleId: String,
    val occurrenceId: String,
    val scheduledTriggerAtMillis: Long,
    val enqueuedAtMillis: Long,
    val queueState: QueueState = QueueState.PENDING,
    val claimToken: String? = null,
    val claimAtMillis: Long? = null,
    val deliveryAttemptCount: Int = 0,
    val payload: StrongAlarmPayload
)

/**
 * A persistent FIFO queue of alarm occurrences waiting to ring.
 */
open class PendingAlarmQueue(private val prefs: SharedPreferences) {
    companion object {
        private const val PREFS_NAME = "pending_alarm_queue" // Upgraded SharedPreferences name
        private const val OLD_PREFS_NAME = "iam_pending_alarms"
        private const val KEY_QUEUE = "queue"
        private const val TAG = "PendingAlarmQueue"
        private val QUEUE_LOCK = Any()

        fun create(context: Context): PendingAlarmQueue {
            val queue = PendingAlarmQueue(context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE))
            queue.migrateIfNecessary(context)
            return queue
        }
    }

    private fun migrateIfNecessary(context: Context) {
        synchronized(QUEUE_LOCK) {
            val oldPrefs = context.getSharedPreferences(OLD_PREFS_NAME, Context.MODE_PRIVATE)
            if (oldPrefs.contains(KEY_QUEUE)) {
                Log.i(TAG, "Migrating old pending alarm queue...")
                val oldJsonStr = oldPrefs.getString(KEY_QUEUE, null)
                if (oldJsonStr != null) {
                    try {
                        val array = JSONArray(oldJsonStr)
                        val migratedEntries = mutableListOf<PendingAlarmEntry>()
                        for (i in 0 until array.length()) {
                            try {
                                val entry = deserializeEntry(array.getJSONObject(i))
                                if (entry.payload.ruleId.isNotBlank() && entry.payload.occurrenceId.isNotBlank()) {
                                    migratedEntries.add(entry)
                                }
                            } catch (e: Exception) {
                                Log.w(TAG, "Skipping corrupt old entry during migration", e)
                            }
                        }
                        if (migratedEntries.isNotEmpty()) {
                            val currentEntries = readEntriesInternal(System.currentTimeMillis()).toMutableList()
                            currentEntries.addAll(migratedEntries)
                            // Remove duplicates by composite identity (ruleId + occurrenceId)
                            val distinct = currentEntries.distinctBy { it.ruleId + "_" + it.occurrenceId }
                            writeEntries(distinct)
                            Log.i(TAG, "Successfully migrated ${migratedEntries.size} entries.")
                        }
                    } catch (e: Exception) {
                        Log.e(TAG, "Failed to parse old queue array during migration", e)
                    }
                }
                oldPrefs.edit().clear().apply()
            }
        }
    }

    open fun enqueue(payload: StrongAlarmPayload, scheduledTriggerAtMillis: Long, nowMillis: Long, isTerminal: ((String, String) -> Boolean)? = null): QueueEnqueueResult {
        synchronized(QUEUE_LOCK) {
            if (isTerminal != null && isTerminal(payload.ruleId, payload.occurrenceId)) {
                Log.w(TAG, "enqueue: Occurrence ${payload.ruleId}_${payload.occurrenceId} is already terminal. Rejecting.")
                return QueueEnqueueResult.INVALID_PAYLOAD // or terminal ignored
            }
            if (payload.ruleId.isBlank() || payload.occurrenceId.isBlank()) {
                Log.e(TAG, "enqueue: Invalid payload. Rejecting.")
                return QueueEnqueueResult.INVALID_PAYLOAD
            }
            
            val entries = readEntriesInternal(nowMillis).toMutableList()
            if (entries.any { it.ruleId == payload.ruleId && it.occurrenceId == payload.occurrenceId }) {
                Log.w(TAG, "enqueue: Occurrence ${payload.occurrenceId} already in queue. Rejecting.")
                return QueueEnqueueResult.DUPLICATE
            }

            if (entries.size >= 50) {
                Log.e(TAG, "enqueue: Queue overflow (>= 50). Rejecting ${payload.occurrenceId}.")
                return QueueEnqueueResult.QUEUE_FULL
            }

            val newEntry = PendingAlarmEntry(
                ruleId = payload.ruleId,
                occurrenceId = payload.occurrenceId,
                scheduledTriggerAtMillis = scheduledTriggerAtMillis,
                enqueuedAtMillis = nowMillis,
                queueState = QueueState.PENDING,
                payload = payload
            )
            entries.add(newEntry)
            
            // Sort: oldest trigger -> oldest enqueue -> composite ID tie-breaker
            entries.sortWith(
                compareBy<PendingAlarmEntry> { it.scheduledTriggerAtMillis }
                    .thenBy { it.enqueuedAtMillis }
                    .thenBy { "${it.ruleId}_${it.occurrenceId}" }
            )
            
            val success = writeEntries(entries)
            if (success) {
                Log.i(TAG, "enqueue: Added ${payload.occurrenceId}. Queue size: ${entries.size}.")
                return QueueEnqueueResult.ENQUEUED
            } else {
                Log.e(TAG, "enqueue: Persistence failed for ${payload.occurrenceId}.")
                return QueueEnqueueResult.PERSISTENCE_FAILED
            }
        }
    }

    open fun peekOldestPending(nowMillis: Long): PendingAlarmEntry? {
        synchronized(QUEUE_LOCK) {
            val entries = readEntriesInternal(nowMillis)
            return entries.firstOrNull { it.queueState == QueueState.PENDING }
        }
    }

    open fun claimNextPending(claimToken: String, nowMillis: Long, isTerminal: ((String, String) -> Boolean)? = null): PendingAlarmEntry? {
        synchronized(QUEUE_LOCK) {
            val entries = readEntriesInternal(nowMillis).toMutableList()
            val pendingIndex = entries.indexOfFirst { entry ->
                entry.queueState == QueueState.PENDING && (isTerminal == null || !isTerminal(entry.ruleId, entry.occurrenceId))
            }
            
            if (pendingIndex == -1) return null
            
            val entry = entries[pendingIndex]
            val claimedEntry = entry.copy(
                queueState = QueueState.CLAIMED,
                claimToken = claimToken,
                claimAtMillis = nowMillis,
                deliveryAttemptCount = entry.deliveryAttemptCount + 1
            )
            
            entries[pendingIndex] = claimedEntry
            if (writeEntries(entries)) {
                Log.i(TAG, "claimNextPending: Claimed ${claimedEntry.occurrenceId} with token $claimToken.")
                return claimedEntry
            }
            Log.e(TAG, "claimNextPending: Persistence failed when claiming ${claimedEntry.occurrenceId}.")
            return null
        }
    }

    open fun acknowledgeAndRemoveClaim(ruleId: String, occurrenceId: String, claimToken: String, nowMillis: Long): Boolean {
        synchronized(QUEUE_LOCK) {
            val entries = readEntriesInternal(nowMillis).toMutableList()
            val index = entries.indexOfFirst { it.ruleId == ruleId && it.occurrenceId == occurrenceId }
            if (index == -1) return false
            
            val entry = entries[index]
            if (entry.queueState != QueueState.CLAIMED || entry.claimToken != claimToken) {
                Log.w(TAG, "acknowledgeAndRemoveClaim: Token mismatch or not claimed for $occurrenceId.")
                return false
            }
            
            entries.removeAt(index)
            val success = writeEntries(entries)
            if (success) {
                Log.i(TAG, "acknowledgeAndRemoveClaim: Claim acknowledged and removed for ${ruleId}_${occurrenceId}.")
            }
            return success
        }
    }

    open fun releaseClaim(ruleId: String, occurrenceId: String, claimToken: String, nowMillis: Long): Boolean {
        synchronized(QUEUE_LOCK) {
            val entries = readEntriesInternal(nowMillis).toMutableList()
            val index = entries.indexOfFirst { it.ruleId == ruleId && it.occurrenceId == occurrenceId }
            if (index == -1) return false
            
            val entry = entries[index]
            if (entry.queueState == QueueState.CLAIMED && entry.claimToken == claimToken) {
                entries[index] = entry.copy(
                    queueState = QueueState.PENDING,
                    claimToken = null,
                    claimAtMillis = null
                )
                val success = writeEntries(entries)
                if (success) {
                    Log.i(TAG, "releaseClaim: Claim released for ${ruleId}_${occurrenceId}.")
                }
                return success
            }
            return false
        }
    }

    open fun recoverExpiredClaims(nowMillis: Long, expirationWindowMillis: Long = 30_000L): Int {
        synchronized(QUEUE_LOCK) {
            val entries = readEntriesInternal(nowMillis).toMutableList()
            var recoveredCount = 0
            
            for (i in entries.indices) {
                val entry = entries[i]
                if (entry.queueState == QueueState.CLAIMED && entry.claimAtMillis != null) {
                    if (nowMillis - entry.claimAtMillis > expirationWindowMillis) {
                        entries[i] = entry.copy(
                            queueState = QueueState.PENDING,
                            claimToken = null,
                            claimAtMillis = null
                        )
                        recoveredCount++
                        Log.i(TAG, "recoverExpiredClaims: Recovered abandoned claim for ${entry.ruleId}_${entry.occurrenceId}.")
                    }
                }
            }
            
            if (recoveredCount > 0) {
                writeEntries(entries)
            }
            return recoveredCount
        }
    }

    open fun removeByOccurrenceId(ruleId: String, occurrenceId: String, nowMillis: Long): Boolean {
        synchronized(QUEUE_LOCK) {
            val entries = readEntriesInternal(nowMillis).toMutableList()
            val sizeBefore = entries.size
            entries.removeAll { it.ruleId == ruleId && it.occurrenceId == occurrenceId }
            if (entries.size < sizeBefore) {
                val success = writeEntries(entries)
                if (success) Log.i(TAG, "removeByOccurrenceId: Removed ${ruleId}_${occurrenceId}.")
                return success
            }
            return true // Already removed
        }
    }

    open fun cancelByRuleId(ruleId: String, nowMillis: Long): Int {
        synchronized(QUEUE_LOCK) {
            val entries = readEntriesInternal(nowMillis).toMutableList()
            val sizeBefore = entries.size
            entries.removeAll { it.ruleId == ruleId }
            val removedCount = sizeBefore - entries.size
            if (removedCount > 0) {
                writeEntries(entries)
                Log.i(TAG, "cancelByRuleId: Removed $removedCount occurrences for rule $ruleId.")
            }
            return removedCount
        }
    }

    open fun count(nowMillis: Long): Int {
        synchronized(QUEUE_LOCK) {
            return readEntriesInternal(nowMillis).size
        }
    }

    open fun clearForSignOut(): Boolean = synchronized(QUEUE_LOCK) {
        writeEntries(emptyList())
    }

    open fun readAll(nowMillis: Long): List<PendingAlarmEntry> {
        synchronized(QUEUE_LOCK) {
            return readEntriesInternal(nowMillis)
        }
    }

    // INTERNAL READ/WRITE
    private fun readEntriesInternal(nowMillis: Long): List<PendingAlarmEntry> {
        val jsonStr = prefs.getString(KEY_QUEUE, null) ?: return emptyList()
        val result = mutableListOf<PendingAlarmEntry>()
        var needsPruning = false
        try {
            val array = JSONArray(jsonStr)
            for (i in 0 until array.length()) {
                try {
                    val obj = array.getJSONObject(i)
                    val entry = deserializeEntry(obj)
                    // corrupt check: if payload lacks required fields, ignore.
                    if (entry.payload.ruleId.isNotBlank() && entry.payload.occurrenceId.isNotBlank() && entry.ruleId.isNotBlank() && entry.occurrenceId.isNotBlank()) {
                        result.add(entry)
                    } else {
                        needsPruning = true
                    }
                } catch (e: Exception) {
                    Log.e(TAG, "Failed to parse queue entry", e)
                    needsPruning = true
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to parse queue array", e)
            return emptyList()
        }
        if (needsPruning) {
            Log.w(TAG, "Queue contained corrupt entries. Pruning upon read.")
            writeEntries(result)
        }
        return result
    }

    private fun writeEntries(entries: List<PendingAlarmEntry>): Boolean {
        try {
            val array = JSONArray()
            for (entry in entries) {
                array.put(serializeEntry(entry))
            }
            return prefs.edit().putString(KEY_QUEUE, array.toString()).commit()
        } catch (e: Exception) {
            Log.e(TAG, "Failed to serialize queue", e)
            return false
        }
    }

    private fun serializeEntry(e: PendingAlarmEntry): JSONObject = JSONObject().apply {
        put("ruleId", e.ruleId)
        put("occurrenceId", e.occurrenceId)
        put("scheduledTriggerAtMillis", e.scheduledTriggerAtMillis)
        put("enqueuedAtMillis", e.enqueuedAtMillis)
        put("queueState", e.queueState.name)
        put("claimToken", e.claimToken)
        put("claimAtMillis", e.claimAtMillis)
        put("deliveryAttemptCount", e.deliveryAttemptCount)
        put("payload", e.payload.toJson())
    }

    private fun deserializeEntry(obj: JSONObject): PendingAlarmEntry {
        val queueStateName = obj.optString("queueState", QueueState.PENDING.name)
        val queueState = try { QueueState.valueOf(queueStateName) } catch (e: Exception) { QueueState.PENDING }
        
        return PendingAlarmEntry(
            ruleId = obj.getString("ruleId"),
            occurrenceId = obj.getString("occurrenceId"),
            scheduledTriggerAtMillis = obj.getLong("scheduledTriggerAtMillis"),
            enqueuedAtMillis = obj.optLong("enqueuedAtMillis", obj.getLong("scheduledTriggerAtMillis")),
            queueState = queueState,
            claimToken = if (obj.has("claimToken") && !obj.isNull("claimToken")) obj.getString("claimToken") else null,
            claimAtMillis = if (obj.has("claimAtMillis") && !obj.isNull("claimAtMillis")) obj.getLong("claimAtMillis") else null,
            deliveryAttemptCount = obj.optInt("deliveryAttemptCount", 0),
            payload = StrongAlarmPayload.fromJson(obj.getString("payload"))
        )
    }
}
