import 'package:uuid/uuid.dart';
import '../database/database_enums.dart';

class SyncInsertFields {
  const SyncInsertFields({
    required this.remoteId,
    this.userId,
    required this.syncStatus,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.version,
    this.lastSyncedAt,
    required this.sourceDeviceId,
  });

  final String remoteId;
  final String? userId;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final int version;
  final DateTime? lastSyncedAt;
  final String sourceDeviceId;
}

class SyncUpdateFields {
  const SyncUpdateFields({
    this.userId,
    required this.syncStatus,
    required this.updatedAt,
    required this.version,
    required this.sourceDeviceId,
  });

  final String? userId;
  final String syncStatus;
  final DateTime updatedAt;
  final int version;
  final String sourceDeviceId;
}

class SyncDeleteFields {
  const SyncDeleteFields({
    required this.deletedAt,
    required this.syncStatus,
    required this.updatedAt,
    required this.version,
    required this.sourceDeviceId,
  });

  final DateTime deletedAt;
  final String syncStatus;
  final DateTime updatedAt;
  final int version;
  final String sourceDeviceId;
}

class SyncFieldFactory {
  SyncFieldFactory({required this.sourceDeviceId}) {
    if (sourceDeviceId.trim().isEmpty) {
      throw ArgumentError('sourceDeviceId must be non-empty.');
    }
  }

  final String sourceDeviceId;

  static final _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-'
    r'[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
  );

  SyncInsertFields createInsertFields({String? userId}) {
    final remoteId = const Uuid().v4();
    if (remoteId.isEmpty || !_uuidPattern.hasMatch(remoteId)) {
      throw StateError('Generated remoteId is empty or not a valid UUID.');
    }
    final now = DateTime.now().toUtc();
    return SyncInsertFields(
      remoteId: remoteId,
      userId: userId,
      syncStatus: SyncRecordStatuses.pending,
      createdAt: now,
      updatedAt: now,
      deletedAt: null,
      version: 1,
      lastSyncedAt: null,
      sourceDeviceId: sourceDeviceId,
    );
  }

  SyncUpdateFields createUpdateFields({
    required int currentVersion,
    String? userId,
  }) {
    if (currentVersion < 0) {
      throw ArgumentError.value(
        currentVersion,
        'currentVersion',
        'Must be non-negative.',
      );
    }
    final now = DateTime.now().toUtc();
    return SyncUpdateFields(
      userId: userId,
      syncStatus: SyncRecordStatuses.pending,
      updatedAt: now,
      version: currentVersion + 1,
      sourceDeviceId: sourceDeviceId,
    );
  }

  SyncDeleteFields createDeleteFields({
    required int currentVersion,
    String? userId,
  }) {
    if (currentVersion < 0) {
      throw ArgumentError.value(
        currentVersion,
        'currentVersion',
        'Must be non-negative.',
      );
    }
    final now = DateTime.now().toUtc();
    return SyncDeleteFields(
      deletedAt: now,
      syncStatus: SyncRecordStatuses.pending,
      updatedAt: now,
      version: currentVersion + 1,
      sourceDeviceId: sourceDeviceId,
    );
  }
}
