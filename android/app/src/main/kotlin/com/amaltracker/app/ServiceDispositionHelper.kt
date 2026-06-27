package com.amaltracker.app

enum class ServiceDisposition {
    CONTINUE_RINGING,
    ABORT_STALE_DELIVERY,
    IGNORE_STALE_DELIVERY,
    ABORT_CONFLICTING_DELIVERY,
    IGNORE_CONFLICTING_DELIVERY,
    QUEUE_AND_DEFER,
    QUEUE_AND_ABORT
}

object ServiceDispositionHelper {
    fun evaluate(result: SessionFiredResult, isCurrentlyRinging: Boolean): ServiceDisposition {
        return when (result) {
            is SessionFiredResult.CREATED_NEW,
            SessionFiredResult.RESTORED_SAME_OCCURRENCE,
            SessionFiredResult.NON_MISSION_IGNORED,
            SessionFiredResult.PERSISTENCE_FAILED -> {
                ServiceDisposition.CONTINUE_RINGING
            }
            SessionFiredResult.TERMINAL_SAME_OCCURRENCE_IGNORED -> {
                if (isCurrentlyRinging) ServiceDisposition.IGNORE_STALE_DELIVERY
                else ServiceDisposition.ABORT_STALE_DELIVERY
            }
            
            SessionFiredResult.QUEUED_AS_PENDING,
            SessionFiredResult.DUPLICATE_PENDING_IGNORED -> {
                if (isCurrentlyRinging) ServiceDisposition.QUEUE_AND_DEFER
                else ServiceDisposition.QUEUE_AND_ABORT
            }
        }
    }
}
