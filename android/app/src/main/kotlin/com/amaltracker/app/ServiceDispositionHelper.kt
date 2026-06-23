package com.amaltracker.app

enum class ServiceDisposition {
    CONTINUE_RINGING,
    ABORT_STALE_DELIVERY,
    IGNORE_STALE_DELIVERY,
    ABORT_CONFLICTING_DELIVERY,
    IGNORE_CONFLICTING_DELIVERY
}

object ServiceDispositionHelper {
    fun evaluate(result: SessionFiredResult, isCurrentlyRinging: Boolean): ServiceDisposition {
        return when (result) {
            SessionFiredResult.CREATED_NEW,
            SessionFiredResult.RESTORED_SAME_OCCURRENCE,
            SessionFiredResult.NON_MISSION_IGNORED,
            SessionFiredResult.PERSISTENCE_FAILED -> {
                ServiceDisposition.CONTINUE_RINGING
            }
            SessionFiredResult.TERMINAL_SAME_OCCURRENCE_IGNORED -> {
                if (isCurrentlyRinging) ServiceDisposition.IGNORE_STALE_DELIVERY
                else ServiceDisposition.ABORT_STALE_DELIVERY
            }
            SessionFiredResult.CONFLICT_DIFFERENT_INCOMPLETE_OCCURRENCE -> {
                if (isCurrentlyRinging) ServiceDisposition.IGNORE_CONFLICTING_DELIVERY
                else ServiceDisposition.ABORT_CONFLICTING_DELIVERY
            }
        }
    }
}
