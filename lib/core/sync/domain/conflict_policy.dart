enum ConflictResolutionKind {
  acceptLocal,
  acceptServer,
  merge,
  deleteWins,
  manualReview,
}

class VersionConflictInput {
  final String tableName;
  final String recordRemoteId;
  final int localBaseVersion;
  final int serverVersion;
  final Map<String, dynamic> localPayload;
  final Map<String, dynamic> serverPayload;
  final DateTime? localDeletedAt;
  final DateTime? serverDeletedAt;

  const VersionConflictInput({
    required this.tableName,
    required this.recordRemoteId,
    required this.localBaseVersion,
    required this.serverVersion,
    required this.localPayload,
    required this.serverPayload,
    this.localDeletedAt,
    this.serverDeletedAt,
  });
}

class ConflictResolutionDecision {
  final ConflictResolutionKind kind;
  final Map<String, dynamic>? mergedPayload;
  final String reason;

  const ConflictResolutionDecision({
    required this.kind,
    this.mergedPayload,
    required this.reason,
  });
}

abstract interface class ConflictPolicy {
  ConflictResolutionDecision resolveVersionConflict(VersionConflictInput input);
}

class DefaultConflictPolicy implements ConflictPolicy {
  @override
  ConflictResolutionDecision resolveVersionConflict(
    VersionConflictInput input,
  ) {
    final bool localIsDeleted = input.localDeletedAt != null;
    final bool serverIsDeleted = input.serverDeletedAt != null;
    final bool eitherDeleted = localIsDeleted || serverIsDeleted;

    switch (input.tableName) {
      case 'app_settings':
        return const ConflictResolutionDecision(
          kind: ConflictResolutionKind.acceptServer,
          reason:
              'acceptServer limitation placeholder; should accept newer timestamp',
        );

      case 'tracker_items':
      case 'tracker_folders':
      case 'custom_amal_items':
      case 'custom_dua_items':
        if (eitherDeleted) {
          return const ConflictResolutionDecision(
            kind: ConflictResolutionKind.deleteWins,
            reason: 'delete wins over update',
          );
        }
        return const ConflictResolutionDecision(
          kind: ConflictResolutionKind.manualReview,
          reason: 'update conflict requires manual review',
        );

      case 'prayer_logs':
        return const ConflictResolutionDecision(
          kind: ConflictResolutionKind.manualReview,
          reason:
              'merge/manualReview placeholder (field-level merge will be implemented later)',
        );

      case 'dhikr_logs':
      case 'dhikr_daily_targets':
        return const ConflictResolutionDecision(
          kind: ConflictResolutionKind.acceptServer,
          reason:
              'acceptServer or max-count placeholder (event-based increments are future improvement)',
        );

      case 'reflection_logs':
      case 'quran_reading_logs':
      case 'quran_bookmarks':
      case 'knowledge_tracker_logs':
      case 'fasting_logs':
        if (eitherDeleted) {
          return const ConflictResolutionDecision(
            kind: ConflictResolutionKind.deleteWins,
            reason: 'delete wins over update',
          );
        }
        return const ConflictResolutionDecision(
          kind: ConflictResolutionKind.manualReview,
          reason: 'accept server/manualReview to avoid unsafe overwrite',
        );

      case 'reminder_rules':
        return const ConflictResolutionDecision(
          kind: ConflictResolutionKind.acceptServer,
          reason:
              'latest/server placeholder; after real implementation must trigger reschedule',
        );

      default:
        return const ConflictResolutionDecision(
          kind: ConflictResolutionKind.manualReview,
          reason: 'unknown table uses manualReview',
        );
    }
  }
}
