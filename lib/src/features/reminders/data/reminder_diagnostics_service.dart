import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../prayer/data/prayer_notification_scheduler.dart';
import '../../prayer/data/prayer_settings_repository.dart';
import '../../prayer/data/prayer_time_models.dart';
import 'reminder_notification_service.dart';
import 'reminder_repository.dart';
import 'reminder_rule_id_utils.dart';

final reminderDiagnosticsServiceProvider = Provider<ReminderDiagnosticsService>(
  (ref) => ReminderDiagnosticsService(
    database: ref.watch(appDatabaseProvider),
    notificationService: ref.watch(reminderNotificationServiceProvider),
    repository: ref.watch(reminderRepositoryProvider),
    prayerScheduler: ref.watch(prayerNotificationSchedulerProvider),
    prayerSettings: ref.watch(prayerTimeSettingsProvider).asData?.value,
  ),
);

class ReminderDiagnosticsService {
  ReminderDiagnosticsService({
    required AppDatabase database,
    required ReminderNotificationService notificationService,
    required ReminderRepository repository,
    required PrayerNotificationScheduler prayerScheduler,
    required PrayerTimeSettings? prayerSettings,
  }) : _database = database,
       _notificationService = notificationService,
       _repository = repository,
       _prayerScheduler = prayerScheduler,
       _prayerSettings = prayerSettings;

  static const MethodChannel _nativeAlarmChannel = MethodChannel(
    'iam/native_alarm',
  );

  final AppDatabase _database;
  final ReminderNotificationService _notificationService;
  final ReminderRepository _repository;
  final PrayerNotificationScheduler _prayerScheduler;
  final PrayerTimeSettings? _prayerSettings;

  Future<ReminderDiagnosticsSnapshot> buildSnapshot() async {
    if (!kDebugMode) {
      throw StateError(
        'Reminder diagnostics are only available in debug mode.',
      );
    }

    final generatedAt = DateTime.now();
    final warnings = <String>[];
    final rules = await _loadRuleDiagnostics(warnings);
    final localNotifications = await _loadLocalNotifications(warnings);
    final nativeAlarms = await _loadNativeAlarms(warnings);
    final pendingNativeActions = await _loadPendingNativeActions(warnings);
    final standardWake = await _loadStandardWakeDiagnostics(warnings);

    warnings.addAll(
      _buildWarnings(
        rules: rules,
        nativeAlarms: nativeAlarms,
        localNotifications: localNotifications,
        pendingNativeActions: pendingNativeActions,
        now: generatedAt,
      ),
    );

    final exactAlarmAllowed = await _notificationService
        .canScheduleExactAlarms();

    final snapshot = ReminderDiagnosticsSnapshot(
      generatedAt: generatedAt,
      rules: rules,
      localNotifications: localNotifications,
      nativeAlarms: nativeAlarms,
      pendingNativeActions: pendingNativeActions,
      standardWake: standardWake,
      activeNativeAlarmId:
          ReminderNotificationService.activeNativeAlarmIdNotifier.value,
      activeBaseRuleId: ReminderNotificationService
          .activeStrongAlarmSessionNotifier
          .value
          ?.ruleId,
      warnings: warnings,
      exactAlarmAllowed: exactAlarmAllowed,
    );

    debugPrint(
      'Reminder diagnostics generated: '
      '${rules.length} rules, ${nativeAlarms.length} native alarms, '
      '${localNotifications.length} local notifications, '
      '${warnings.length} warnings.',
    );
    return snapshot;
  }

  Future<int> repairDuplicateReminderRules() async {
    if (!kDebugMode) {
      throw StateError(
        'Reminder diagnostics are only available in debug mode.',
      );
    }

    final duplicateGroups = await _repository.getActiveDuplicateRuleGroups();
    for (final group in duplicateGroups) {
      for (final duplicate in group.duplicates) {
        await _cancelScheduledInstances(duplicate);
      }
    }

    final fixedCount = await _repository.repairDuplicateReminderRules();
    debugPrint(
      'Reminder duplicate repair disabled $fixedCount duplicate rules.',
    );
    return fixedCount;
  }

  Future<void> _cancelScheduledInstances(ReminderRule rule) async {
    if (_isPrayerRelativeRule(rule)) {
      await _prayerScheduler.cancelPrayerRelativeRuleForDays(rule);
    } else {
      await _notificationService.cancelReminder(rule);
    }
  }

  Future<List<ReminderRuleDiagnostic>> _loadRuleDiagnostics(
    List<String> warnings,
  ) async {
    final rules = await _database.select(_database.reminderRules).get();
    final result = <ReminderRuleDiagnostic>[];

    for (final rule in rules) {
      final occurrences = <ReminderOccurrenceDiagnostic>[];
      final isEnabled = rule.isEnabled && rule.deletedAt == null;
      final isStrong = rule.deliveryMode == DeliveryMode.strongAlarm.value;

      if (isEnabled &&
          rule.scheduleType == ReminderScheduleType.fixedTime.value) {
        for (final occurrence
            in _notificationService.debugNextFixedReminderOccurrences(rule)) {
          final dateStr = _notificationService.debugReminderDateStr(occurrence);
          occurrences.add(
            ReminderOccurrenceDiagnostic(
              scheduledAt: occurrence,
              dateStr: dateStr,
              expectedNativeId: isStrong
                  ? _notificationService.debugFixedStrongAlarmNativeRuleId(
                      rule,
                      occurrence,
                    )
                  : null,
              expectedStandardWakeNotificationId: isStrong
                  ? null
                  : _notificationService.debugFixedStandardWakeNotificationId(
                      rule,
                      occurrence,
                    ),
              expectedLocalId: null,
            ),
          );
        }
      } else if (isEnabled && _isPrayerRelativeRule(rule)) {
        final settings = _prayerSettings;
        if (settings == null || !settings.hasLocation) {
          warnings.add(
            'Prayer-relative rule ${rule.id} cannot be previewed because prayer settings/location are unavailable.',
          );
        } else {
          final prayerOccurrences = await _prayerScheduler
              .debugNextPrayerRelativeOccurrences(rule, settings);
          for (final occurrence in prayerOccurrences) {
            occurrences.add(
              ReminderOccurrenceDiagnostic(
                scheduledAt: occurrence.scheduledAt,
                dateStr: occurrence.dateStr,
                expectedNativeId: isStrong ? occurrence.nativeRuleId : null,
                expectedStandardWakeNotificationId: null,
                expectedLocalId: isStrong
                    ? null
                    : occurrence.localNotificationId,
              ),
            );
          }
        }
      }

      result.add(ReminderRuleDiagnostic(rule: rule, occurrences: occurrences));
    }

    return result;
  }

  Future<List<PendingNotificationDiagnostic>> _loadLocalNotifications(
    List<String> warnings,
  ) async {
    try {
      final pending = await _notificationService.plugin
          .pendingNotificationRequests();
      return [
        for (final request in pending)
          PendingNotificationDiagnostic(
            id: request.id,
            title: request.title,
            body: request.body,
            payload: request.payload,
          ),
      ];
    } catch (e) {
      warnings.add('Unable to read local pending notifications: $e');
      return const <PendingNotificationDiagnostic>[];
    }
  }

  Future<List<NativeAlarmDiagnostic>> _loadNativeAlarms(
    List<String> warnings,
  ) async {
    try {
      final raw = await _nativeAlarmChannel.invokeMethod<List<dynamic>>(
        'getNativeAlarmDiagnostics',
      );
      return [
        for (final item in raw ?? const <dynamic>[])
          if (item is Map)
            NativeAlarmDiagnostic.fromMap(Map<String, Object?>.from(item)),
      ];
    } catch (e) {
      warnings.add('Unable to read native alarm diagnostics: $e');
      return const <NativeAlarmDiagnostic>[];
    }
  }

  Future<List<NativePendingActionDiagnostic>> _loadPendingNativeActions(
    List<String> warnings,
  ) async {
    try {
      final pending =
          await _nativeAlarmChannel.invokeMethod<String>(
            'peekPendingNativeActions',
          ) ??
          '';
      return NativePendingActionDiagnostic.parseMany(pending);
    } catch (e) {
      warnings.add('Unable to peek native pending actions: $e');
      return const <NativePendingActionDiagnostic>[];
    }
  }

  Future<StandardWakeDiagnostic> _loadStandardWakeDiagnostics(
    List<String> warnings,
  ) async {
    try {
      final raw = await _nativeAlarmChannel.invokeMethod<Map<dynamic, dynamic>>(
        'getStandardWakeDiagnostics',
      );
      return StandardWakeDiagnostic.fromMap(raw ?? const {});
    } catch (e) {
      warnings.add('Unable to read standard wake diagnostics: $e');
      return const StandardWakeDiagnostic();
    }
  }

  List<String> _buildWarnings({
    required List<ReminderRuleDiagnostic> rules,
    required List<NativeAlarmDiagnostic> nativeAlarms,
    required List<PendingNotificationDiagnostic> localNotifications,
    required List<NativePendingActionDiagnostic> pendingNativeActions,
    required DateTime now,
  }) {
    final warnings = <String>[];
    final activeRules = rules
        .where((diagnostic) => diagnostic.isActive)
        .toList(growable: false);
    final activeRuleIds = activeRules.map((d) => d.rule.id).toSet();
    final allRulesById = {for (final d in rules) d.rule.id: d};
    final expectedNativeIds = <String>{};

    for (final rule in activeRules) {
      for (final occurrence in rule.occurrences) {
        final nativeId = occurrence.expectedNativeId;
        if (nativeId != null) expectedNativeIds.add(nativeId);
      }
    }

    final targetGroups = <String, List<ReminderRuleDiagnostic>>{};
    for (final rule in activeRules) {
      final key = '${rule.rule.targetType}:${rule.rule.targetId}';
      targetGroups.putIfAbsent(key, () => <ReminderRuleDiagnostic>[]).add(rule);
    }
    for (final entry in targetGroups.entries) {
      if (entry.value.length > 1) {
        warnings.add(
          'Duplicate active reminder rules for target ${entry.key}. This can cause multiple alarms around the same target time. Rule IDs: ${entry.value.map((e) => e.rule.id).join(', ')}',
        );
      }
    }

    final occurrenceRows = <({ReminderRuleDiagnostic rule, DateTime at})>[];
    for (final rule in activeRules) {
      for (final occurrence in rule.occurrences) {
        occurrenceRows.add((rule: rule, at: occurrence.scheduledAt));
      }
    }
    occurrenceRows.sort((a, b) => a.at.compareTo(b.at));
    for (var i = 0; i < occurrenceRows.length; i++) {
      for (var j = i + 1; j < occurrenceRows.length; j++) {
        final diff = occurrenceRows[j].at.difference(occurrenceRows[i].at);
        if (diff > const Duration(minutes: 5)) break;
        if (occurrenceRows[i].rule.rule.id == occurrenceRows[j].rule.rule.id) {
          continue;
        }
        warnings.add(
          'Close reminder overlap: ${occurrenceRows[i].rule.rule.id} at ${occurrenceRows[i].at.toIso8601String()} and ${occurrenceRows[j].rule.rule.id} at ${occurrenceRows[j].at.toIso8601String()}.',
        );
      }
    }

    final nativeIds = nativeAlarms.map((alarm) => alarm.ruleId).toSet();
    for (final nativeId in nativeIds) {
      final baseId = baseReminderRuleId(nativeId);
      final rule = allRulesById[baseId];
      if (!activeRuleIds.contains(baseId)) {
        warnings.add(
          rule == null
              ? 'Native orphan alarm $nativeId has no matching reminder rule.'
              : 'Native alarm $nativeId exists for disabled/deleted rule $baseId.',
        );
      }
      if (!expectedNativeIds.contains(nativeId) &&
          activeRuleIds.contains(baseId)) {
        warnings.add(
          'Unexpected native alarm $nativeId for active rule $baseId.',
        );
      }
    }

    for (final expectedNativeId in expectedNativeIds) {
      if (!nativeIds.contains(expectedNativeId)) {
        warnings.add('Missing expected native alarm $expectedNativeId.');
      }
    }

    for (final action in pendingNativeActions) {
      final timestamp = action.timestamp;
      if (timestamp != null &&
          now.difference(timestamp) > const Duration(minutes: 30)) {
        warnings.add(
          'Pending native action ${action.action} for ${action.nativeRuleId} is older than 30 minutes.',
        );
      }
    }

    for (final rule in activeRules) {
      if (rule.rule.deliveryMode != DeliveryMode.strongAlarm.value) continue;
      final hasNative = rule.occurrences.any(
        (occurrence) =>
            occurrence.expectedNativeId != null &&
            nativeIds.contains(occurrence.expectedNativeId),
      );
      final hasLocal = localNotifications.any(
        (notification) =>
            notification.payload?.startsWith('reminder:${rule.rule.id}:') ??
            false,
      );
      if (hasNative && hasLocal) {
        warnings.add(
          'Strong rule ${rule.rule.id} has both native alarms and local pending notifications.',
        );
      }
    }

    return warnings;
  }
}

class ReminderDiagnosticsSnapshot {
  const ReminderDiagnosticsSnapshot({
    required this.generatedAt,
    required this.rules,
    required this.localNotifications,
    required this.nativeAlarms,
    required this.pendingNativeActions,
    required this.standardWake,
    required this.activeNativeAlarmId,
    required this.activeBaseRuleId,
    required this.warnings,
    required this.exactAlarmAllowed,
  });

  final DateTime generatedAt;
  final List<ReminderRuleDiagnostic> rules;
  final List<PendingNotificationDiagnostic> localNotifications;
  final List<NativeAlarmDiagnostic> nativeAlarms;
  final List<NativePendingActionDiagnostic> pendingNativeActions;
  final StandardWakeDiagnostic standardWake;
  final String? activeNativeAlarmId;
  final String? activeBaseRuleId;
  final List<String> warnings;
  final bool exactAlarmAllowed;

  Map<String, Object?> toJson() => {
    'generatedAt': generatedAt.toIso8601String(),
    'activeNativeAlarmId': activeNativeAlarmId,
    'activeBaseRuleId': activeBaseRuleId,
    'warnings': warnings,
    'exactAlarmAllowed': exactAlarmAllowed,
    'rules': rules.map((rule) => rule.toJson()).toList(),
    'localNotifications': localNotifications
        .map((notification) => notification.toJson())
        .toList(),
    'nativeAlarms': nativeAlarms.map((alarm) => alarm.toJson()).toList(),
    'pendingNativeActions': pendingNativeActions
        .map((action) => action.toJson())
        .toList(),
    'standardWake': standardWake.toJson(),
  };

  String toPrettyJson() => const JsonEncoder.withIndent('  ').convert(toJson());
}

class StandardWakeDiagnostic {
  const StandardWakeDiagnostic({
    this.lastStandardWakeScheduledAt,
    this.lastStandardWakeRuleId,
    this.lastStandardWakeNotificationId,
    this.lastStandardWakeTriggerAtMillis,
    this.lastStandardWakeScheduleError,
    this.lastStandardWakeRequestCode,
    this.lastStandardWakePendingIntentAction,
    this.lastStandardWakeFiredAt,
    this.lastStandardWakeFiredRuleId,
    this.lastStandardWakeFiredNotificationId,
    this.lastStandardWakeFiredRequestCode,
    this.lastStandardWakeFiredOccurrenceId,
    this.lastStandardWakeFiredScheduledTriggerMillis,
    this.lastStandardWakeWasInteractive,
    this.lastStandardWakeWasLocked,
    this.lastStandardFallbackPostedAt,
    this.lastStandardFallbackNotificationId,
    this.lastStandardFallbackError,
    this.lastStandardFallbackSkippedAlreadyActive,
    this.lastStandardFallbackSkippedNotificationId,
    this.scheduledOccurrences = const <StandardWakeOccurrenceDiagnostic>[],
  });

  final int? lastStandardWakeScheduledAt;
  final String? lastStandardWakeRuleId;
  final int? lastStandardWakeNotificationId;
  final int? lastStandardWakeTriggerAtMillis;
  final String? lastStandardWakeScheduleError;
  final int? lastStandardWakeRequestCode;
  final String? lastStandardWakePendingIntentAction;
  final int? lastStandardWakeFiredAt;
  final String? lastStandardWakeFiredRuleId;
  final int? lastStandardWakeFiredNotificationId;
  final int? lastStandardWakeFiredRequestCode;
  final String? lastStandardWakeFiredOccurrenceId;
  final int? lastStandardWakeFiredScheduledTriggerMillis;
  final bool? lastStandardWakeWasInteractive;
  final bool? lastStandardWakeWasLocked;
  final int? lastStandardFallbackPostedAt;
  final int? lastStandardFallbackNotificationId;
  final String? lastStandardFallbackError;
  final bool? lastStandardFallbackSkippedAlreadyActive;
  final int? lastStandardFallbackSkippedNotificationId;
  final List<StandardWakeOccurrenceDiagnostic> scheduledOccurrences;

  bool get hasData =>
      lastStandardWakeScheduledAt != null ||
      lastStandardWakeRuleId != null ||
      lastStandardWakeNotificationId != null ||
      lastStandardWakeTriggerAtMillis != null ||
      lastStandardWakeScheduleError != null ||
      lastStandardWakeRequestCode != null ||
      lastStandardWakePendingIntentAction != null ||
      lastStandardWakeFiredAt != null ||
      lastStandardWakeFiredRuleId != null ||
      lastStandardWakeFiredNotificationId != null ||
      lastStandardWakeFiredRequestCode != null ||
      lastStandardWakeFiredOccurrenceId != null ||
      lastStandardWakeFiredScheduledTriggerMillis != null ||
      lastStandardWakeWasInteractive != null ||
      lastStandardWakeWasLocked != null ||
      lastStandardFallbackPostedAt != null ||
      lastStandardFallbackNotificationId != null ||
      lastStandardFallbackError != null ||
      lastStandardFallbackSkippedAlreadyActive != null ||
      lastStandardFallbackSkippedNotificationId != null;

  DateTime? get scheduledAt => _dateTimeValue(lastStandardWakeScheduledAt);
  DateTime? get triggerAt => _dateTimeValue(lastStandardWakeTriggerAtMillis);
  DateTime? get firedAt => _dateTimeValue(lastStandardWakeFiredAt);
  DateTime? get firedScheduledTriggerAt =>
      _dateTimeValue(lastStandardWakeFiredScheduledTriggerMillis);
  DateTime? get fallbackPostedAt =>
      _dateTimeValue(lastStandardFallbackPostedAt);

  factory StandardWakeDiagnostic.fromMap(Map<dynamic, dynamic> map) {
    return StandardWakeDiagnostic(
      lastStandardWakeScheduledAt: _nullableIntValue(
        map['lastStandardWakeScheduledAt'],
      ),
      lastStandardWakeRuleId: _nullableStringValue(
        map['lastStandardWakeRuleId'],
      ),
      lastStandardWakeNotificationId: _nullableIntValue(
        map['lastStandardWakeNotificationId'],
      ),
      lastStandardWakeTriggerAtMillis: _nullableIntValue(
        map['lastStandardWakeTriggerAtMillis'],
      ),
      lastStandardWakeScheduleError: _nullableStringValue(
        map['lastStandardWakeScheduleError'],
      ),
      lastStandardWakeRequestCode: _nullableIntValue(
        map['lastStandardWakeRequestCode'],
      ),
      lastStandardWakePendingIntentAction: _nullableStringValue(
        map['lastStandardWakePendingIntentAction'],
      ),
      lastStandardWakeFiredAt: _nullableIntValue(
        map['lastStandardWakeFiredAt'],
      ),
      lastStandardWakeFiredRuleId: _nullableStringValue(
        map['lastStandardWakeFiredRuleId'],
      ),
      lastStandardWakeFiredNotificationId: _nullableIntValue(
        map['lastStandardWakeFiredNotificationId'],
      ),
      lastStandardWakeFiredRequestCode: _nullableIntValue(
        map['lastStandardWakeFiredRequestCode'],
      ),
      lastStandardWakeFiredOccurrenceId: _nullableStringValue(
        map['lastStandardWakeFiredOccurrenceId'],
      ),
      lastStandardWakeFiredScheduledTriggerMillis: _nullableIntValue(
        map['lastStandardWakeFiredScheduledTriggerMillis'],
      ),
      lastStandardWakeWasInteractive:
          map['lastStandardWakeWasInteractive'] as bool?,
      lastStandardWakeWasLocked: map['lastStandardWakeWasLocked'] as bool?,
      lastStandardFallbackPostedAt: _nullableIntValue(
        map['lastStandardFallbackPostedAt'],
      ),
      lastStandardFallbackNotificationId: _nullableIntValue(
        map['lastStandardFallbackNotificationId'],
      ),
      lastStandardFallbackError: _nullableStringValue(
        map['lastStandardFallbackError'],
      ),
      lastStandardFallbackSkippedAlreadyActive:
          map['lastStandardFallbackSkippedAlreadyActive'] as bool?,
      lastStandardFallbackSkippedNotificationId: _nullableIntValue(
        map['lastStandardFallbackSkippedNotificationId'],
      ),
      scheduledOccurrences:
          (map['scheduledStandardWakeOccurrences'] as List<dynamic>?)
              ?.whereType<Map<dynamic, dynamic>>()
              .map(StandardWakeOccurrenceDiagnostic.fromMap)
              .toList(growable: false) ??
          const <StandardWakeOccurrenceDiagnostic>[],
    );
  }

  Map<String, Object?> toJson() => {
    'lastStandardWakeScheduledAt': lastStandardWakeScheduledAt,
    'lastStandardWakeScheduledAtIso': scheduledAt?.toIso8601String(),
    'lastStandardWakeRuleId': lastStandardWakeRuleId,
    'lastStandardWakeNotificationId': lastStandardWakeNotificationId,
    'lastStandardWakeTriggerAtMillis': lastStandardWakeTriggerAtMillis,
    'lastStandardWakeTriggerAtIso': triggerAt?.toIso8601String(),
    'lastStandardWakeScheduleError': lastStandardWakeScheduleError,
    'lastStandardWakeRequestCode': lastStandardWakeRequestCode,
    'lastStandardWakePendingIntentAction': lastStandardWakePendingIntentAction,
    'lastStandardWakeFiredAt': lastStandardWakeFiredAt,
    'lastStandardWakeFiredAtIso': firedAt?.toIso8601String(),
    'lastStandardWakeFiredRuleId': lastStandardWakeFiredRuleId,
    'lastStandardWakeFiredNotificationId': lastStandardWakeFiredNotificationId,
    'lastStandardWakeFiredRequestCode': lastStandardWakeFiredRequestCode,
    'lastStandardWakeFiredOccurrenceId': lastStandardWakeFiredOccurrenceId,
    'lastStandardWakeFiredScheduledTriggerMillis':
        lastStandardWakeFiredScheduledTriggerMillis,
    'lastStandardWakeFiredScheduledTriggerAtIso': firedScheduledTriggerAt
        ?.toIso8601String(),
    'lastStandardWakeWasInteractive': lastStandardWakeWasInteractive,
    'lastStandardWakeWasLocked': lastStandardWakeWasLocked,
    'lastStandardFallbackPostedAt': lastStandardFallbackPostedAt,
    'lastStandardFallbackPostedAtIso': fallbackPostedAt?.toIso8601String(),
    'lastStandardFallbackNotificationId': lastStandardFallbackNotificationId,
    'lastStandardFallbackError': lastStandardFallbackError,
    'lastStandardFallbackSkippedAlreadyActive':
        lastStandardFallbackSkippedAlreadyActive,
    'lastStandardFallbackSkippedNotificationId':
        lastStandardFallbackSkippedNotificationId,
    'scheduledOccurrences': scheduledOccurrences
        .map((occurrence) => occurrence.toJson())
        .toList(),
  };
}

class StandardWakeOccurrenceDiagnostic {
  const StandardWakeOccurrenceDiagnostic({
    required this.ruleId,
    required this.notificationId,
    required this.requestCode,
    required this.triggerAtMillis,
    required this.occurrenceId,
    required this.scheduledTriggerMillis,
    required this.pendingIntentExists,
  });

  final String ruleId;
  final int notificationId;
  final int requestCode;
  final int triggerAtMillis;
  final String occurrenceId;
  final int scheduledTriggerMillis;
  final bool pendingIntentExists;

  DateTime? get triggerAt => _dateTimeValue(triggerAtMillis);
  DateTime? get scheduledTriggerAt => _dateTimeValue(scheduledTriggerMillis);

  factory StandardWakeOccurrenceDiagnostic.fromMap(Map<dynamic, dynamic> map) {
    return StandardWakeOccurrenceDiagnostic(
      ruleId: _nullableStringValue(map['ruleId']) ?? '',
      notificationId: _intValue(map['notificationId']),
      requestCode: _intValue(map['requestCode']),
      triggerAtMillis: _intValue(map['triggerAtMillis']),
      occurrenceId: _nullableStringValue(map['occurrenceId']) ?? '',
      scheduledTriggerMillis: _intValue(map['scheduledTriggerMillis']),
      pendingIntentExists: map['pendingIntentExists'] == true,
    );
  }

  Map<String, Object?> toJson() => {
    'ruleId': ruleId,
    'notificationId': notificationId,
    'requestCode': requestCode,
    'triggerAtMillis': triggerAtMillis,
    'triggerAtIso': triggerAt?.toIso8601String(),
    'occurrenceId': occurrenceId,
    'scheduledTriggerMillis': scheduledTriggerMillis,
    'scheduledTriggerAtIso': scheduledTriggerAt?.toIso8601String(),
    'pendingIntentExists': pendingIntentExists,
  };
}

class ReminderRuleDiagnostic {
  const ReminderRuleDiagnostic({required this.rule, required this.occurrences});

  final ReminderRule rule;
  final List<ReminderOccurrenceDiagnostic> occurrences;

  bool get isActive => rule.isEnabled && rule.deletedAt == null;

  Map<String, Object?> toJson() => {
    'id': rule.id,
    'title': rule.title,
    'targetType': rule.targetType,
    'targetId': rule.targetId,
    'isEnabled': rule.isEnabled,
    'deletedAt': rule.deletedAt?.toIso8601String(),
    'scheduleType': rule.scheduleType,
    'deliveryMode': rule.deliveryMode,
    'hour': rule.hour,
    'minute': rule.minute,
    'daysOfWeek': rule.daysOfWeek,
    'repeatDays': rule.repeatDays,
    'anchorPrayer': rule.anchorPrayer,
    'anchorOffset': rule.anchorOffset,
    'prayerName': rule.prayerName,
    'offsetMinutes': rule.offsetMinutes,
    'snoozePolicy': rule.snoozePolicy,
    'occurrences': occurrences
        .map((occurrence) => occurrence.toJson())
        .toList(),
  };
}

class ReminderOccurrenceDiagnostic {
  const ReminderOccurrenceDiagnostic({
    required this.scheduledAt,
    required this.dateStr,
    required this.expectedNativeId,
    required this.expectedStandardWakeNotificationId,
    required this.expectedLocalId,
  });

  final DateTime scheduledAt;
  final String dateStr;
  final String? expectedNativeId;
  final int? expectedStandardWakeNotificationId;
  final int? expectedLocalId;

  Map<String, Object?> toJson() => {
    'scheduledAt': scheduledAt.toIso8601String(),
    'dateStr': dateStr,
    'expectedNativeId': expectedNativeId,
    'expectedStandardWakeNotificationId': expectedStandardWakeNotificationId,
    'expectedLocalId': expectedLocalId,
  };
}

class PendingNotificationDiagnostic {
  const PendingNotificationDiagnostic({
    required this.id,
    required this.title,
    required this.body,
    required this.payload,
  });

  final int id;
  final String? title;
  final String? body;
  final String? payload;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'payload': payload,
  };
}

class NativeAlarmDiagnostic {
  const NativeAlarmDiagnostic({
    required this.ruleId,
    required this.occurrenceId,
    required this.title,
    required this.body,
    required this.triggerAtMillis,
    required this.payload,
    required this.dismissLabel,
    required this.snoozeLabel,
    required this.snoozeMinutes,
    required this.storedInActiveAlarmIds,
    required this.pendingIntentExists,
  });

  final String ruleId;
  final String occurrenceId;
  final String title;
  final String body;
  final int triggerAtMillis;
  final String payload;
  final String dismissLabel;
  final String snoozeLabel;
  final int snoozeMinutes;
  final bool storedInActiveAlarmIds;
  final bool pendingIntentExists;

  DateTime? get triggerAt => triggerAtMillis > 0
      ? DateTime.fromMillisecondsSinceEpoch(triggerAtMillis)
      : null;

  factory NativeAlarmDiagnostic.fromMap(Map<String, Object?> map) {
    return NativeAlarmDiagnostic(
      ruleId: '${map['ruleId'] ?? ''}',
      occurrenceId: '${map['occurrenceId'] ?? ''}',
      title: '${map['title'] ?? ''}',
      body: '${map['body'] ?? ''}',
      triggerAtMillis: _intValue(map['triggerAtMillis']),
      payload: '${map['payload'] ?? ''}',
      dismissLabel: '${map['dismissLabel'] ?? ''}',
      snoozeLabel: '${map['snoozeLabel'] ?? ''}',
      snoozeMinutes: _intValue(map['snoozeMinutes']),
      storedInActiveAlarmIds: map['storedInActiveAlarmIds'] == true,
      pendingIntentExists: map['pendingIntentExists'] == true,
    );
  }

  Map<String, Object?> toJson() => {
    'ruleId': ruleId,
    'occurrenceId': occurrenceId,
    'title': title,
    'body': body,
    'triggerAtMillis': triggerAtMillis,
    'triggerAt': triggerAt?.toIso8601String(),
    'payload': payload,
    'dismissLabel': dismissLabel,
    'snoozeLabel': snoozeLabel,
    'snoozeMinutes': snoozeMinutes,
    'storedInActiveAlarmIds': storedInActiveAlarmIds,
    'pendingIntentExists': pendingIntentExists,
  };
}

class NativePendingActionDiagnostic {
  const NativePendingActionDiagnostic({
    required this.nativeRuleId,
    required this.baseRuleId,
    required this.action,
    required this.executedByNative,
    required this.snoozeMinutes,
    required this.timestamp,
    required this.raw,
  });

  final String nativeRuleId;
  final String baseRuleId;
  final String action;
  final bool executedByNative;
  final int? snoozeMinutes;
  final DateTime? timestamp;
  final String raw;

  static List<NativePendingActionDiagnostic> parseMany(String pending) {
    return pending
        .split(';')
        .map((entry) => entry.trim())
        .where((entry) => entry.isNotEmpty)
        .map(NativePendingActionDiagnostic.parse)
        .toList(growable: false);
  }

  static NativePendingActionDiagnostic parse(String entry) {
    if (entry.startsWith('{')) {
      try {
        final decoded = jsonDecode(entry);
        if (decoded is Map<String, Object?>) {
          final nativeRuleId = '${decoded['ruleId'] ?? ''}';
          final timestampMillis = decoded['timestampMillis'];
          return NativePendingActionDiagnostic(
            nativeRuleId: nativeRuleId,
            baseRuleId:
                '${decoded['baseRuleId'] ?? baseReminderRuleId(nativeRuleId)}',
            action: '${decoded['action'] ?? ''}',
            executedByNative: decoded['executedByNative'] == true,
            snoozeMinutes: decoded['snoozeMinutes'] is num
                ? (decoded['snoozeMinutes'] as num).toInt()
                : null,
            timestamp: timestampMillis is num
                ? DateTime.fromMillisecondsSinceEpoch(timestampMillis.toInt())
                : null,
            raw: entry,
          );
        }
      } catch (_) {}
    }

    final parts = entry.split(':');
    final nativeRuleId = parts.isNotEmpty ? parts[0] : '';
    return NativePendingActionDiagnostic(
      nativeRuleId: nativeRuleId,
      baseRuleId: baseReminderRuleId(nativeRuleId),
      action: parts.length > 1 ? parts[1] : '',
      executedByNative: true,
      snoozeMinutes: null,
      timestamp: null,
      raw: entry,
    );
  }

  Map<String, Object?> toJson() => {
    'nativeRuleId': nativeRuleId,
    'baseRuleId': baseRuleId,
    'action': action,
    'executedByNative': executedByNative,
    'snoozeMinutes': snoozeMinutes,
    'timestamp': timestamp?.toIso8601String(),
    'raw': raw,
  };
}

bool _isPrayerRelativeRule(ReminderRule rule) {
  final st = rule.scheduleType;
  return st == ReminderScheduleType.beforePrayer.value ||
      st == ReminderScheduleType.afterPrayer.value ||
      st == ReminderScheduleType.beforePrayerStart.value ||
      st == ReminderScheduleType.afterPrayerStart.value ||
      st == ReminderScheduleType.beforePrayerEnd.value ||
      st == ReminderScheduleType.beforeJamaah.value ||
      st == ReminderScheduleType.afterJamaah.value;
}

int _intValue(Object? value) => value is num ? value.toInt() : 0;

int? _nullableIntValue(Object? value) => value is num ? value.toInt() : null;

String? _nullableStringValue(Object? value) {
  return value is String && value.isNotEmpty ? value : null;
}

DateTime? _dateTimeValue(int? value) {
  return value != null && value > 0
      ? DateTime.fromMillisecondsSinceEpoch(value)
      : null;
}
