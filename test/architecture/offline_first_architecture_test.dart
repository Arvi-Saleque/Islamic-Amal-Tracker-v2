import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/phase6_sync_tables.dart';
import 'package:islamic_amal_tracker_v2/core/sync/domain/sync_table_names.dart';

void main() {
  test('SyncTableNames contains all required syncable tables', () {
    const requiredTables = {
      'prayer_logs',
      'tracker_categories',
      'tracker_items',
      'daily_amal_logs',
      'dhikr_items',
      'dhikr_logs',
      'reading_items',
      'reading_logs',
      'reflection_logs',
      'kaza_trackers',
      'kaza_logs',
      'reminder_categories',
      'reminder_rules',
      'dua_user_states',
      'app_settings',
    };

    expect(SyncTableNames.all, containsAll(requiredTables));
    for (final tableName in requiredTables) {
      expect(
        SyncTableNames.isAllowed(tableName),
        isTrue,
        reason: '$tableName must remain registered for sync.',
      );
    }
  });

  test('push whitelist contains currently enabled backend sync tables', () {
    const expectedPushTables = {
      SyncTableNames.appSettings,
      SyncTableNames.trackerCategories,
      SyncTableNames.trackerItems,
      SyncTableNames.dailyAmalLogs,
      SyncTableNames.dhikrItems,
      SyncTableNames.dhikrLogs,
      SyncTableNames.readingItems,
      SyncTableNames.readingLogs,
      SyncTableNames.prayerLogs,
      SyncTableNames.kazaTrackers,
      SyncTableNames.kazaLogs,
      SyncTableNames.reminderCategories,
      SyncTableNames.reminderRules,
      SyncTableNames.duaUserStates,
      SyncTableNames.reflectionLogs,
      SyncTableNames.lifeCategories,
      SyncTableNames.planBlocks,
      SyncTableNames.blockDayStatuses,
      SyncTableNames.goals,
      SyncTableNames.goalMilestones,
      SyncTableNames.planTasks,
      SyncTableNames.weeklyReviews,
      SyncTableNames.focusSessions,
    };

    expect(Phase6SyncTables.allowed, expectedPushTables);
    for (final tableName in expectedPushTables) {
      expect(
        Phase6SyncTables.isAllowed(tableName),
        isTrue,
        reason: '$tableName must remain allowed for backend push sync.',
      );
    }
  });

  test('push whitelist excludes tables that are not enabled yet', () {
    final notYetEnabledTables = SyncTableNames.all.difference(
      Phase6SyncTables.allowed,
    );

    expect(notYetEnabledTables, isEmpty);
    for (final tableName in notYetEnabledTables) {
      expect(
        Phase6SyncTables.isAllowed(tableName),
        isFalse,
        reason: '$tableName must not be pushed until its backend phase lands.',
      );
    }
  });

  test('app_settings mutations stay behind SettingsRepository', () {
    final violations = <_ArchitectureViolation>[];

    for (final file in _dartFilesUnderLib()) {
      final normalizedPath = _normalizePath(file.path);
      if (_isGeneratedFile(normalizedPath) ||
          _allowedAppSettingsMutationPaths.contains(normalizedPath)) {
        continue;
      }

      final content = file.readAsStringSync();
      for (final pattern in _appSettingsMutationPatterns) {
        final match = pattern.firstMatch(content);
        if (match == null) continue;

        final lineNumber =
            '\n'.allMatches(content.substring(0, match.start)).length + 1;
        violations.add(
          _ArchitectureViolation(
            path: normalizedPath,
            lineNumber: lineNumber,
            pattern: pattern.pattern,
            explanation:
                'Runtime app_settings writes must go through SettingsRepository so setting mutations and sync_outbox enqueues commit atomically. Device-local flags belong in sync_metadata, not app_settings.',
            sourceLine: file.readAsLinesSync()[lineNumber - 1].trim(),
          ),
        );
        break;
      }
    }

    expect(violations, isEmpty, reason: _failureMessage(violations));
  });

  test('app screens never read directly from backend', () {
    final violations = <_ArchitectureViolation>[];

    for (final file in _dartFilesUnderLib()) {
      final normalizedPath = _normalizePath(file.path);
      if (!_isUiOrPresentationPath(normalizedPath)) {
        continue;
      }
      if (_isGeneratedFile(normalizedPath) ||
          _isAuthPresentationPath(normalizedPath)) {
        continue;
      }

      final lines = file.readAsLinesSync();
      for (var index = 0; index < lines.length; index += 1) {
        final line = lines[index];
        for (final pattern in _forbiddenBackendPatterns) {
          if (!pattern.matches(line)) {
            continue;
          }

          violations.add(
            _ArchitectureViolation(
              path: normalizedPath,
              lineNumber: index + 1,
              pattern: pattern.description,
              explanation: pattern.explanation,
              sourceLine: line.trim(),
            ),
          );
        }
      }
    }

    expect(violations, isEmpty, reason: _failureMessage(violations));
  });

  test('app screens never access DAOs or Drift database directly', () {
    final violations = <_ArchitectureViolation>[];

    for (final file in _dartFilesUnderLib()) {
      final normalizedPath = _normalizePath(file.path);
      if (!_isUiOrPresentationPath(normalizedPath)) {
        continue;
      }
      if (_isGeneratedFile(normalizedPath) ||
          _isDebugToolPath(normalizedPath) ||
          _isTestPath(normalizedPath)) {
        continue;
      }

      final lines = file.readAsLinesSync();
      for (var index = 0; index < lines.length; index += 1) {
        final line = lines[index];
        for (final pattern in _forbiddenDirectDataPatterns) {
          if (!pattern.matches(line)) {
            continue;
          }

          violations.add(
            _ArchitectureViolation(
              path: normalizedPath,
              lineNumber: index + 1,
              pattern: pattern.description,
              explanation: pattern.explanation,
              sourceLine: line.trim(),
            ),
          );
        }
      }
    }

    expect(violations, isEmpty, reason: _failureMessage(violations));
  });

  test(
    'UI controllers and application layers cannot write syncable tables',
    () {
      final violations = <_ArchitectureViolation>[];

      for (final file in _dartFilesUnderLib()) {
        final normalizedPath = _normalizePath(file.path);
        if (_isGeneratedFile(normalizedPath) ||
            !_isSyncWriteRestrictedFeatureLayer(normalizedPath)) {
          continue;
        }

        final content = file.readAsStringSync();
        final lines = file.readAsLinesSync();
        for (final pattern in _forbiddenSyncableLayerWritePatterns) {
          final match = pattern.regex.firstMatch(content);
          if (match == null) continue;

          final lineNumber =
              '\n'.allMatches(content.substring(0, match.start)).length + 1;
          violations.add(
            _ArchitectureViolation(
              path: normalizedPath,
              lineNumber: lineNumber,
              pattern: pattern.description,
              explanation: pattern.explanation,
              sourceLine: lines[lineNumber - 1].trim(),
            ),
          );
          break;
        }
      }

      expect(violations, isEmpty, reason: _failureMessage(violations));
    },
  );

  test('prayer log mutations stay behind approved data boundaries', () {
    final violations = <_ArchitectureViolation>[];

    for (final file in _dartFilesUnderLib()) {
      final normalizedPath = _normalizePath(file.path);
      if (_isGeneratedFile(normalizedPath) ||
          _allowedPrayerLogMutationPaths.contains(normalizedPath)) {
        continue;
      }

      final content = file.readAsStringSync();
      for (final pattern in _prayerLogMutationPatterns) {
        final match = pattern.firstMatch(content);
        if (match == null) continue;

        final lineNumber =
            '\n'.allMatches(content.substring(0, match.start)).length + 1;
        violations.add(
          _ArchitectureViolation(
            path: normalizedPath,
            lineNumber: lineNumber,
            pattern: pattern.pattern,
            explanation:
                'Runtime prayer_logs writes must go through PrayerRepository so the local mutation and sync_outbox enqueue commit atomically.',
            sourceLine: file.readAsLinesSync()[lineNumber - 1].trim(),
          ),
        );
        break;
      }
    }

    expect(violations, isEmpty, reason: _failureMessage(violations));
  });

  test('daily amal log mutations stay behind approved data boundaries', () {
    final violations = <_ArchitectureViolation>[];

    for (final file in _dartFilesUnderLib()) {
      final normalizedPath = _normalizePath(file.path);
      if (_isGeneratedFile(normalizedPath) ||
          _allowedDailyAmalLogMutationPaths.contains(normalizedPath)) {
        continue;
      }

      final content = file.readAsStringSync();
      for (final pattern in _dailyAmalLogMutationPatterns) {
        final match = pattern.firstMatch(content);
        if (match == null) continue;

        final lineNumber =
            '\n'.allMatches(content.substring(0, match.start)).length + 1;
        violations.add(
          _ArchitectureViolation(
            path: normalizedPath,
            lineNumber: lineNumber,
            pattern: pattern.pattern,
            explanation:
                'Runtime daily_amal_logs writes must go through TrackerRepository so the local mutation and sync_outbox enqueue commit atomically.',
            sourceLine: file.readAsLinesSync()[lineNumber - 1].trim(),
          ),
        );
        break;
      }
    }

    expect(violations, isEmpty, reason: _failureMessage(violations));
  });

  test('reading log mutations stay behind approved data boundaries', () {
    final violations = <_ArchitectureViolation>[];

    for (final file in _dartFilesUnderLib()) {
      final normalizedPath = _normalizePath(file.path);
      if (_isGeneratedFile(normalizedPath) ||
          _allowedReadingLogMutationPaths.contains(normalizedPath)) {
        continue;
      }

      final content = file.readAsStringSync();
      for (final pattern in _readingLogMutationPatterns) {
        final match = pattern.firstMatch(content);
        if (match == null) continue;

        final lineNumber =
            '\n'.allMatches(content.substring(0, match.start)).length + 1;
        violations.add(
          _ArchitectureViolation(
            path: normalizedPath,
            lineNumber: lineNumber,
            pattern: pattern.pattern,
            explanation:
                'Runtime reading_logs writes must go through TrackerRepository so the local mutation and sync_outbox enqueue commit atomically.',
            sourceLine: file.readAsLinesSync()[lineNumber - 1].trim(),
          ),
        );
        break;
      }
    }

    expect(violations, isEmpty, reason: _failureMessage(violations));
  });

  test('reflection log mutations stay behind approved data boundaries', () {
    final violations = <_ArchitectureViolation>[];

    for (final file in _dartFilesUnderLib()) {
      final normalizedPath = _normalizePath(file.path);
      if (_isGeneratedFile(normalizedPath) ||
          _allowedReflectionLogMutationPaths.contains(normalizedPath)) {
        continue;
      }

      final content = file.readAsStringSync();
      for (final pattern in _reflectionLogMutationPatterns) {
        final match = pattern.firstMatch(content);
        if (match == null) continue;

        final lineNumber =
            '\n'.allMatches(content.substring(0, match.start)).length + 1;
        violations.add(
          _ArchitectureViolation(
            path: normalizedPath,
            lineNumber: lineNumber,
            pattern: pattern.pattern,
            explanation:
                'Runtime reflection_logs writes must go through TrackerRepository so the local mutation and sync_outbox enqueue commit atomically.',
            sourceLine: file.readAsLinesSync()[lineNumber - 1].trim(),
          ),
        );
        break;
      }
    }

    expect(violations, isEmpty, reason: _failureMessage(violations));
  });

  test('kaza mutations stay behind approved data boundaries', () {
    final violations = <_ArchitectureViolation>[];

    for (final file in _dartFilesUnderLib()) {
      final normalizedPath = _normalizePath(file.path);
      if (_isGeneratedFile(normalizedPath) ||
          _allowedKazaMutationPaths.contains(normalizedPath)) {
        continue;
      }

      final content = file.readAsStringSync();
      for (final pattern in _kazaMutationPatterns) {
        final match = pattern.firstMatch(content);
        if (match == null) continue;

        final lineNumber =
            '\n'.allMatches(content.substring(0, match.start)).length + 1;
        violations.add(
          _ArchitectureViolation(
            path: normalizedPath,
            lineNumber: lineNumber,
            pattern: pattern.pattern,
            explanation:
                'Runtime kaza_trackers and kaza_logs writes must go through KazaRepository so all local mutations and sync_outbox enqueues commit atomically.',
            sourceLine: file.readAsLinesSync()[lineNumber - 1].trim(),
          ),
        );
        break;
      }
    }

    expect(violations, isEmpty, reason: _failureMessage(violations));
  });

  test('reminder mutations stay behind approved data boundaries', () {
    final violations = <_ArchitectureViolation>[];

    for (final file in _dartFilesUnderLib()) {
      final normalizedPath = _normalizePath(file.path);
      if (_isGeneratedFile(normalizedPath) ||
          _allowedReminderMutationPaths.contains(normalizedPath)) {
        continue;
      }

      final content = file.readAsStringSync();
      for (final pattern in _reminderMutationPatterns) {
        final match = pattern.firstMatch(content);
        if (match == null) continue;

        final lineNumber =
            '\n'.allMatches(content.substring(0, match.start)).length + 1;
        violations.add(
          _ArchitectureViolation(
            path: normalizedPath,
            lineNumber: lineNumber,
            pattern: pattern.pattern,
            explanation:
                'Runtime reminder_categories and reminder_rules writes must go through reminder repositories so local mutations and sync_outbox enqueues commit atomically.',
            sourceLine: file.readAsLinesSync()[lineNumber - 1].trim(),
          ),
        );
        break;
      }
    }

    expect(violations, isEmpty, reason: _failureMessage(violations));
  });

  test('dua user state mutations stay behind approved data boundaries', () {
    final violations = <_ArchitectureViolation>[];

    for (final file in _dartFilesUnderLib()) {
      final normalizedPath = _normalizePath(file.path);
      if (_isGeneratedFile(normalizedPath) ||
          _allowedDuaUserStateMutationPaths.contains(normalizedPath)) {
        continue;
      }

      final content = file.readAsStringSync();
      for (final pattern in _duaUserStateMutationPatterns) {
        final match = pattern.firstMatch(content);
        if (match == null) continue;

        final lineNumber =
            '\n'.allMatches(content.substring(0, match.start)).length + 1;
        violations.add(
          _ArchitectureViolation(
            path: normalizedPath,
            lineNumber: lineNumber,
            pattern: pattern.pattern,
            explanation:
                'Runtime dua_user_states writes must go through DuaRepository so the local mutation and sync_outbox enqueue commit atomically.',
            sourceLine: file.readAsLinesSync()[lineNumber - 1].trim(),
          ),
        );
        break;
      }
    }

    expect(violations, isEmpty, reason: _failureMessage(violations));
  });

  test(
    'presentation layers never import or reference DeviceRegistrationService',
    () {
      final violations = <_ArchitectureViolation>[];

      for (final file in _dartFilesUnderLib()) {
        final normalizedPath = _normalizePath(file.path);
        if (!_isUiOrPresentationPath(normalizedPath)) {
          continue;
        }
        if (_isGeneratedFile(normalizedPath)) {
          continue;
        }

        final lines = file.readAsLinesSync();
        for (var index = 0; index < lines.length; index += 1) {
          final line = lines[index];
          if (line.contains('DeviceRegistrationService') ||
              line.contains('deviceRegistrationServiceProvider')) {
            violations.add(
              _ArchitectureViolation(
                path: normalizedPath,
                lineNumber: index + 1,
                pattern: 'DeviceRegistrationService',
                explanation:
                    'Presentation layers must not depend on DeviceRegistrationService directly. The AuthNotifier handles background registration.',
                sourceLine: line.trim(),
              ),
            );
          }
        }
      }

      expect(violations, isEmpty, reason: _failureMessage(violations));
    },
  );

  test(
    'presentation layers and feature controllers never use SyncPushClient directly',
    () {
      final violations = <_ArchitectureViolation>[];

      for (final file in _dartFilesUnderLib()) {
        final normalizedPath = _normalizePath(file.path);
        if (_isGeneratedFile(normalizedPath) ||
            !_isSyncPushClientRestrictedPath(normalizedPath)) {
          continue;
        }

        final lines = file.readAsLinesSync();
        for (var index = 0; index < lines.length; index += 1) {
          final line = lines[index];
          for (final pattern in _forbiddenSyncPushClientPatterns) {
            if (!line.contains(pattern)) continue;

            violations.add(
              _ArchitectureViolation(
                path: normalizedPath,
                lineNumber: index + 1,
                pattern: pattern,
                explanation:
                    'Screens and feature controllers must trigger sync through the manual sync controller/service boundary, not SyncPushClient or Supabase RPC clients directly.',
                sourceLine: line.trim(),
              ),
            );
          }
        }
      }

      expect(violations, isEmpty, reason: _failureMessage(violations));
    },
  );

  test('Flutter code does not contain Supabase service-role secrets', () {
    final violations = <_ArchitectureViolation>[];

    for (final file in _dartFilesUnderLib()) {
      final normalizedPath = _normalizePath(file.path);
      if (_isGeneratedFile(normalizedPath) ||
          normalizedPath.contains('/seeds/')) {
        continue;
      }

      final lines = file.readAsLinesSync();
      for (var index = 0; index < lines.length; index += 1) {
        final line = lines[index];
        for (final pattern in _forbiddenSupabaseSecretPatterns) {
          if (!pattern.regex.hasMatch(line)) continue;

          violations.add(
            _ArchitectureViolation(
              path: normalizedPath,
              lineNumber: index + 1,
              pattern: pattern.description,
              explanation:
                  'Flutter code must never contain Supabase service-role keys or backend secrets. Use environment-provided public anon keys only.',
              sourceLine: _redactPotentialSecret(line.trim()),
            ),
          );
        }
      }
    }

    expect(violations, isEmpty, reason: _failureMessage(violations));
  });

  test('Supabase secret detector blocks service-role key names', () {
    expect(
      _containsForbiddenSupabaseSecret('SUPABASE_SERVICE_ROLE_KEY'),
      isTrue,
    );
    expect(_containsForbiddenSupabaseSecret('service_role_key'), isTrue);
    expect(_containsForbiddenSupabaseSecret('serviceRole'), isTrue);
    expect(_containsForbiddenSupabaseSecret('SupabaseConfig.anonKey'), isFalse);
    expect(_containsForbiddenSupabaseSecret('SUPABASE_ANON_KEY'), isFalse);
  });
}

const _allowedPrayerLogMutationPaths = <String>{
  'lib/src/features/prayer/data/prayer_repository.dart',
  'lib/src/features/prayer/data/kaza_repository.dart',
  'lib/src/features/stats/data/april_2026_demo_seed.dart',
  'lib/src/features/stats/data/recent_30_days_demo_seed.dart',
  'lib/core/sync/data/local_data_adoption_service.dart',
  'lib/core/auth/data/local_account_data_cleanup_service.dart',
  'lib/core/sync/data/bootstrap_restore_applicator.dart',
  'lib/core/sync/data/phase6_sync_local_applier.dart',
  'lib/core/sync/data/phase7_sync_remote_applier.dart',
  'lib/core/sync/data/sync_conflict_resolver.dart',
};

final _prayerLogMutationPatterns = <RegExp>[
  RegExp(r'\.into\s*\(\s*[^)]*\.prayerLogs\s*\)'),
  RegExp(
    r'(?:batch\.)?(?:update|delete|replace|insert|insertOnConflictUpdate)'
    r'\s*\(\s*[^,)]*\.prayerLogs',
  ),
  RegExp(
    r'\.prayerLogs\s*\.\s*'
    r'(?:create|update|delete|replace|insert|insertOnConflictUpdate|write)'
    r'\s*\(',
  ),
];

const _allowedDailyAmalLogMutationPaths = <String>{
  'lib/src/core/database/app_database.dart',
  'lib/src/features/stats/data/april_2026_demo_seed.dart',
  'lib/src/features/stats/data/recent_30_days_demo_seed.dart',
  'lib/src/features/stats/data/stats_snapshot_backfill_service.dart',
  'lib/src/features/tracker/data/tracker_repository_daily_amal.dart',
  'lib/core/sync/data/local_data_adoption_service.dart',
  // Merges adopted guest defaults into the account's copies (Y3).
  'lib/core/sync/data/adopted_defaults_merger.dart',
  'lib/core/auth/data/local_account_data_cleanup_service.dart',
  'lib/core/sync/data/bootstrap_restore_applicator.dart',
  'lib/core/sync/data/phase6_sync_local_applier.dart',
  'lib/core/sync/data/phase7_sync_remote_applier.dart',
  'lib/core/sync/data/sync_conflict_resolver.dart',
};

final _dailyAmalLogMutationPatterns = <RegExp>[
  RegExp(r'\.into\s*\(\s*[^)]*\.dailyAmalLogs\s*\)'),
  RegExp(
    r'(?:batch\.)?(?:update|delete|replace|insert|insertOnConflictUpdate)'
    r'\s*\(\s*[^,)]*\.dailyAmalLogs',
  ),
  RegExp(
    r'\.dailyAmalLogs\s*\.\s*'
    r'(?:create|update|delete|replace|insert|insertOnConflictUpdate|write)'
    r'\s*\(',
  ),
  RegExp(
    r'\b(?:INSERT\s+INTO|UPDATE|DELETE\s+FROM|REPLACE\s+INTO)'
    r'\s+daily_amal_logs\b',
    caseSensitive: false,
  ),
];

const _allowedReadingLogMutationPaths = <String>{
  'lib/src/core/database/app_database.dart',
  'lib/src/features/stats/data/april_2026_demo_seed.dart',
  'lib/src/features/stats/data/recent_30_days_demo_seed.dart',
  'lib/src/features/stats/data/stats_snapshot_backfill_service.dart',
  'lib/src/features/tracker/data/tracker_repository_reading.dart',
  'lib/core/sync/data/local_data_adoption_service.dart',
  'lib/core/auth/data/local_account_data_cleanup_service.dart',
  'lib/core/sync/data/bootstrap_restore_applicator.dart',
  'lib/core/sync/data/phase6_sync_local_applier.dart',
  'lib/core/sync/data/phase7_sync_remote_applier.dart',
  'lib/core/sync/data/sync_conflict_resolver.dart',
};

final _readingLogMutationPatterns = <RegExp>[
  RegExp(r'\.into\s*\(\s*[^)]*\.readingLogs\s*\)'),
  RegExp(
    r'(?:batch\.)?(?:update|delete|replace|insert|insertOnConflictUpdate)'
    r'\s*\(\s*[^,)]*\.readingLogs',
  ),
  RegExp(
    r'\.readingLogs\s*\.\s*'
    r'(?:create|update|delete|replace|insert|insertOnConflictUpdate|write)'
    r'\s*\(',
  ),
  RegExp(
    r'\b(?:INSERT\s+INTO|UPDATE|DELETE\s+FROM|REPLACE\s+INTO)'
    r'\s+reading_logs\b',
    caseSensitive: false,
  ),
];

const _allowedReflectionLogMutationPaths = <String>{
  'lib/src/core/database/app_database.dart',
  'lib/src/features/stats/data/april_2026_demo_seed.dart',
  'lib/src/features/stats/data/recent_30_days_demo_seed.dart',
  'lib/src/features/stats/data/stats_snapshot_backfill_service.dart',
  'lib/src/features/tracker/data/tracker_repository_reflection.dart',
  'lib/core/sync/data/local_data_adoption_service.dart',
  'lib/core/auth/data/local_account_data_cleanup_service.dart',
  'lib/core/sync/data/bootstrap_restore_applicator.dart',
  'lib/core/sync/data/phase6_sync_local_applier.dart',
  'lib/core/sync/data/phase7_sync_remote_applier.dart',
  'lib/core/sync/data/sync_conflict_resolver.dart',
};

final _reflectionLogMutationPatterns = <RegExp>[
  RegExp(r'\.into\s*\(\s*[^)]*\.gunahLogs\s*\)'),
  RegExp(
    r'(?:batch\.)?(?:update|delete|replace|insert|insertOnConflictUpdate)'
    r'\s*\(\s*[^,)]*\.gunahLogs',
  ),
  RegExp(
    r'\.gunahLogs\s*\.\s*'
    r'(?:create|update|delete|replace|insert|insertOnConflictUpdate|write)'
    r'\s*\(',
  ),
  RegExp(
    r'\b(?:INSERT\s+INTO|UPDATE|DELETE\s+FROM|REPLACE\s+INTO)'
    r'\s+gunah_logs\b',
    caseSensitive: false,
  ),
];

const _allowedKazaMutationPaths = <String>{
  'lib/src/core/database/app_database.dart',
  'lib/src/features/prayer/data/kaza_repository.dart',
  'lib/src/features/stats/data/april_2026_demo_seed.dart',
  'lib/src/features/stats/data/recent_30_days_demo_seed.dart',
  'lib/core/sync/data/local_data_adoption_service.dart',
  'lib/core/auth/data/local_account_data_cleanup_service.dart',
  'lib/core/sync/data/bootstrap_restore_applicator.dart',
  'lib/core/sync/data/phase6_sync_local_applier.dart',
  'lib/core/sync/data/phase7_sync_remote_applier.dart',
  'lib/core/sync/data/sync_conflict_resolver.dart',
};

final _kazaMutationPatterns = <RegExp>[
  RegExp(r'\.into\s*\(\s*[^)]*\.(?:kazaTrackers|kazaLogs)\s*\)'),
  RegExp(
    r'(?:batch\.)?(?:update|delete|replace|insert|insertOnConflictUpdate)'
    r'\s*\(\s*[^,)]*\.(?:kazaTrackers|kazaLogs)',
  ),
  RegExp(
    r'\.(?:kazaTrackers|kazaLogs)\s*\.\s*'
    r'(?:create|update|delete|replace|insert|insertOnConflictUpdate|write)'
    r'\s*\(',
  ),
  RegExp(
    r'\b(?:INSERT\s+INTO|UPDATE|DELETE\s+FROM|REPLACE\s+INTO)'
    r'\s+kaza_(?:trackers|logs)\b',
    caseSensitive: false,
  ),
];

const _allowedReminderMutationPaths = <String>{
  'lib/src/core/database/app_database.dart',
  'lib/src/core/database/seeds/core_reminders_seed.dart',
  'lib/src/features/reminders/data/reminder_category_repository.dart',
  'lib/src/features/reminders/data/reminder_repository.dart',
  'lib/src/features/reminders/data/reminder_repository_core_repair.dart',
  'lib/src/features/reminders/data/reminder_repository_core_defaults.dart',
  'lib/src/features/reminders/data/reminder_repository_disable.dart',
  'lib/src/features/reminders/data/reminder_repository_save_fixed_time.dart',
  'lib/src/features/reminders/data/reminder_repository_save_prayer_relative.dart',
  'lib/src/features/reminders/data/reminder_repository_schedule.dart',
  // Tracker archive cascades reminder-rule tombstones inside the same sync transaction.
  'lib/src/features/tracker/data/tracker_repository.dart',
  'lib/core/sync/data/local_data_adoption_service.dart',
  // Merges adopted guest defaults into the account's copies (Y3).
  'lib/core/sync/data/adopted_defaults_merger.dart',
  'lib/core/auth/data/local_account_data_cleanup_service.dart',
  'lib/core/sync/data/bootstrap_restore_applicator.dart',
  'lib/core/sync/data/phase6_sync_local_applier.dart',
  'lib/core/sync/data/phase7_sync_remote_applier.dart',
  'lib/core/sync/data/sync_conflict_resolver.dart',
};

final _reminderMutationPatterns = <RegExp>[
  RegExp(r'\.into\s*\(\s*[^)]*\.(?:reminderRules|reminderCategories)\s*\)'),
  RegExp(
    r'(?:batch\.)?(?:update|delete|replace|insert|insertOnConflictUpdate)'
    r'\s*\(\s*[^,)]*\.(?:reminderRules|reminderCategories)',
  ),
  RegExp(
    r'\.(?:reminderRules|reminderCategories)\s*\.\s*'
    r'(?:create|update|delete|replace|insert|insertOnConflictUpdate|write)'
    r'\s*\(',
  ),
  RegExp(
    r'\b(?:INSERT\s+INTO|UPDATE|DELETE\s+FROM|REPLACE\s+INTO)'
    r'\s+reminder_(?:rules|categories)\b',
    caseSensitive: false,
  ),
];

const _allowedDuaUserStateMutationPaths = <String>{
  'lib/src/core/database/app_database.dart',
  'lib/src/features/dua/data/dua_repository.dart',
  'lib/core/sync/data/local_data_adoption_service.dart',
  'lib/core/auth/data/local_account_data_cleanup_service.dart',
  'lib/core/sync/data/bootstrap_restore_applicator.dart',
  'lib/core/sync/data/phase6_sync_local_applier.dart',
  'lib/core/sync/data/phase7_sync_remote_applier.dart',
  'lib/core/sync/data/sync_conflict_resolver.dart',
};

final _duaUserStateMutationPatterns = <RegExp>[
  RegExp(r'\.into\s*\(\s*[^)]*\.duaUserStates\s*\)'),
  RegExp(
    r'(?:batch\.)?(?:update|delete|replace|insert|insertOnConflictUpdate)'
    r'\s*\(\s*[^,)]*\.duaUserStates',
  ),
  RegExp(
    r'\.duaUserStates\s*\.\s*'
    r'(?:create|update|delete|replace|insert|insertOnConflictUpdate|write)'
    r'\s*\(',
  ),
  RegExp(
    r'\b(?:INSERT\s+INTO|UPDATE|DELETE\s+FROM|REPLACE\s+INTO)'
    r'\s+dua_user_states\b',
    caseSensitive: false,
  ),
];

const _allowedAppSettingsMutationPaths = <String>{
  'lib/src/core/database/app_database.dart',
  'lib/src/features/settings/data/settings_repository.dart',
  'lib/core/sync/data/local_data_adoption_service.dart',
  'lib/core/auth/data/local_account_data_cleanup_service.dart',
  'lib/core/sync/data/phase6_sync_local_applier.dart',
  'lib/core/sync/data/phase7_sync_remote_applier.dart',
  'lib/core/sync/data/sync_conflict_resolver.dart',
};

final _appSettingsMutationPatterns = <RegExp>[
  RegExp(r'\.into\s*\(\s*[^)]*\.appSettings\s*\)'),
  RegExp(
    r'(?:batch\.)?(?:update|delete|replace|insert|insertOnConflictUpdate)'
    r'\s*\(\s*[^,)]*\.appSettings',
  ),
  RegExp(
    r'\.appSettings\s*\.\s*'
    r'(?:create|update|delete|replace|insert|insertOnConflictUpdate|write)'
    r'\s*\(',
  ),
  RegExp(
    r'\b(?:INSERT\s+INTO|UPDATE|DELETE\s+FROM|REPLACE\s+INTO)'
    r'\s+app_settings\b',
    caseSensitive: false,
  ),
];

final _forbiddenSyncableLayerWritePatterns = <_ForbiddenSyncLayerPattern>[
  _ForbiddenSyncLayerPattern(
    description: 'syncable Drift companion/table class',
    regex: RegExp(
      r'\b(?:'
      r'PrayerLogs|TrackerCategories|TrackerItems|DailyAmalLogs|DhikrLogs|'
      r'ReadingLogs|GunahLogs|KazaTrackers|KazaLogs|ReminderCategories|'
      r'ReminderRules|DuaUserStates|AppSettings'
      r')(?:Companion|\b)',
    ),
    explanation:
        'UI, controller, notifier, and application layers must not depend on generated Drift write/table classes for syncable tables.',
  ),
  _ForbiddenSyncLayerPattern(
    description: 'direct Drift insert into a syncable table',
    regex: RegExp(
      r'\.into\s*\(\s*[^)]*\.(?:'
      r'prayerLogs|trackerCategories|trackerItems|dailyAmalLogs|dhikrLogs|'
      r'readingLogs|gunahLogs|kazaTrackers|kazaLogs|reminderCategories|'
      r'reminderRules|duaUserStates|appSettings|lifeCategories|planBlocks|'
      r'blockDayStatuses|goals|goalMilestones|planTasks|weeklyReviews|'
      r'focusSessions'
      r')\s*\)',
    ),
    explanation:
        'Syncable writes must route through repositories so the row mutation and sync_outbox enqueue are atomic.',
  ),
  _ForbiddenSyncLayerPattern(
    description: 'direct Drift update/delete/replace of a syncable table',
    regex: RegExp(
      r'\.(?:update|delete|replace)\s*\(\s*[^)]*\.(?:'
      r'prayerLogs|trackerCategories|trackerItems|dailyAmalLogs|dhikrLogs|'
      r'readingLogs|gunahLogs|kazaTrackers|kazaLogs|reminderCategories|'
      r'reminderRules|duaUserStates|appSettings|lifeCategories|planBlocks|'
      r'blockDayStatuses|goals|goalMilestones|planTasks|weeklyReviews|'
      r'focusSessions'
      r')\s*\)',
    ),
    explanation:
        'Syncable table mutations must stay in repository/data layers with matching outbox operations.',
  ),
  _ForbiddenSyncLayerPattern(
    description: 'raw SQL mutation of a syncable table',
    regex: RegExp(
      r'\b(?:INSERT\s+INTO|UPDATE|DELETE\s+FROM|REPLACE\s+INTO)\s+'
      r'(?:prayer_logs|tracker_categories|tracker_items|daily_amal_logs|'
      r'dhikr_logs|reading_logs|gunah_logs|kaza_trackers|kaza_logs|'
      r'reminder_categories|reminder_rules|dua_user_states|app_settings|'
      r'life_categories|plan_blocks|block_day_statuses|goals|goal_milestones|'
      r'plan_tasks|weekly_reviews|focus_sessions)\b',
      caseSensitive: false,
    ),
    explanation:
        'Raw SQL writes to syncable tables bypass repository transaction and outbox discipline.',
  ),
  _ForbiddenSyncLayerPattern(
    description: 'direct transaction or custom mutation API',
    regex: RegExp(r'\.(?:transaction|customStatement|customUpdate)\s*\('),
    explanation:
        'Feature UI, controller, notifier, and application layers must not own database mutation transactions.',
  ),
  _ForbiddenSyncLayerPattern(
    description: 'syncable DAO dependency',
    regex: RegExp(r'''\b[A-Z][A-Za-z0-9_]*Dao\b|/dao[^/]*\.dart["']'''),
    explanation:
        'Syncable DAOs belong behind repositories, not UI/controller/application layers.',
  ),
];

final _forbiddenBackendPatterns = <_ForbiddenBackendPattern>[
  _ForbiddenBackendPattern.literal('supabase_flutter'),
  _ForbiddenBackendPattern.literal('Supabase.instance'),
  _ForbiddenBackendPattern.literal('SupabaseClient'),
  _ForbiddenBackendPattern.fromCall(),
  _ForbiddenBackendPattern.literal('functions.invoke'),
  _ForbiddenBackendPattern.literal('auth.signIn'),
  _ForbiddenBackendPattern.literal('auth.signUp'),
  _ForbiddenBackendPattern.literal('auth.signOut'),
];

const _forbiddenSyncPushClientPatterns = <String>{
  'SyncPushClient',
  'syncPushClientProvider',
  'SupabaseSyncPushClient',
};

final _forbiddenSupabaseSecretPatterns = <_ForbiddenSecretPattern>[
  _ForbiddenSecretPattern(
    description: 'Supabase service-role reference',
    regex: RegExp(
      r'\b(?:SUPABASE_)?SERVICE[_-]?ROLE\b|serviceRole|service[_-]?role',
      caseSensitive: false,
    ),
  ),
  _ForbiddenSecretPattern(
    description: 'Supabase secret key reference',
    regex: RegExp(
      r'\b(?:SUPABASE_)?SECRET(?:[_-]?KEY)?\b|sb_secret|secret[_-]?key',
      caseSensitive: false,
    ),
  ),
  _ForbiddenSecretPattern(
    description: 'Hard-coded Supabase JWT-like key',
    regex: RegExp(r'''['"]eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}\.'''),
  ),
];

final _forbiddenDirectDataPatterns = <_ForbiddenDirectDataPattern>[
  _ForbiddenDirectDataPattern.importPathContainingDao(),
  _ForbiddenDirectDataPattern.daoClassName(),
  _ForbiddenDirectDataPattern.daoProviderUsage(),
  _ForbiddenDirectDataPattern.literal(
    'AppDatabase',
    explanation: 'UI must not depend on the Drift database type directly.',
  ),
  _ForbiddenDirectDataPattern.literal(
    'databaseProvider',
    explanation:
        'UI must use controllers/providers/repositories, not the raw database provider.',
  ),
  _ForbiddenDirectDataPattern.literal(
    'driftDatabaseProvider',
    explanation:
        'UI must use controllers/providers/repositories, not the raw Drift database provider.',
  ),
];

Iterable<File> _dartFilesUnderLib() {
  return Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'));
}

bool _isUiOrPresentationPath(String path) {
  return path.contains('/presentation/') ||
      path.contains('/screens/') ||
      path.contains('/pages/') ||
      path.contains('/widgets/');
}

bool _isSyncWriteRestrictedFeatureLayer(String path) {
  if (!path.startsWith('lib/src/features/')) return false;
  if (path.contains('/data/') || path.contains('/debug/')) return false;
  if (path.contains('/presentation/') ||
      path.contains('/application/') ||
      path.contains('/screens/')) {
    return true;
  }

  // Feature-level widget folders are UI layers. This intentionally does not
  // match the `features/widgets` package, which is a platform widget service
  // feature rather than a widget sublayer.
  if (RegExp(r'^lib/src/features/[^/]+/widgets/').hasMatch(path)) {
    return true;
  }

  final fileName = path.split('/').last;
  return (fileName.contains('controller') || fileName.contains('notifier')) &&
      !path.contains('/repository');
}

bool _isSyncPushClientRestrictedPath(String path) {
  if (!path.startsWith('lib/src/features/')) return false;
  if (path.contains('/data/') || path.contains('/debug/')) return false;

  return path.contains('/presentation/') ||
      path.contains('/application/') ||
      path.contains('/screens/') ||
      RegExp(r'^lib/src/features/[^/]+/widgets/').hasMatch(path) ||
      path.split('/').last.contains('controller') ||
      path.split('/').last.contains('notifier');
}

bool _isGeneratedFile(String path) {
  return path.endsWith('.g.dart') || path.endsWith('.freezed.dart');
}

bool _isDebugToolPath(String path) {
  return path.contains('/debug/');
}

bool _isTestPath(String path) {
  return path.contains('/test/');
}

bool _isAuthPresentationPath(String path) {
  return path.contains('/auth/');
}

String _normalizePath(String path) {
  return path.replaceAll(r'\', '/');
}

String _failureMessage(List<_ArchitectureViolation> violations) {
  if (violations.isEmpty) {
    return '';
  }

  final buffer = StringBuffer()
    ..writeln('Architecture boundary violations found.')
    ..writeln(
      'Architecture rule: App screens read through controllers/providers and repositories.',
    )
    ..writeln()
    ..writeln('Violations:');

  for (final violation in violations) {
    buffer.writeln(
      '- ${violation.path}:${violation.lineNumber} matched '
      '"${violation.pattern}": ${violation.sourceLine}\n'
      '  ${violation.explanation}',
    );
  }

  return buffer.toString();
}

final class _ForbiddenBackendPattern {
  _ForbiddenBackendPattern._({
    required this.description,
    required this.explanation,
    required bool Function(String line) matches,
  }) : _matches = matches;

  _ForbiddenBackendPattern.literal(String pattern)
    : this._(
        description: pattern,
        explanation:
            'Direct backend access belongs behind app auth/sync/repository boundaries.',
        matches: _containsLiteral(pattern),
      );

  _ForbiddenBackendPattern.fromCall()
    : this._(
        description: '.from(',
        explanation: 'Supabase table access must stay out of UI code.',
        matches: _containsBackendFromCall,
      );

  final String description;
  final String explanation;
  final bool Function(String line) _matches;

  bool matches(String line) => _matches(line);
}

final class _ForbiddenDirectDataPattern {
  _ForbiddenDirectDataPattern._({
    required this.description,
    required this.explanation,
    required bool Function(String line) matches,
  }) : _matches = matches;

  _ForbiddenDirectDataPattern.literal(
    String pattern, {
    required String explanation,
  }) : this._(
         description: pattern,
         explanation: explanation,
         matches: _containsLiteral(pattern),
       );

  _ForbiddenDirectDataPattern.importPathContainingDao()
    : this._(
        description: 'import path containing /dao',
        explanation:
            'UI must not import DAO files. Route through a controller/notifier and repository.',
        matches: _containsDaoImportPath,
      );

  _ForbiddenDirectDataPattern.daoClassName()
    : this._(
        description: 'class/type name ending with Dao',
        explanation:
            'UI must not reference DAO classes directly. Intended flow: UI -> Riverpod Notifier/Controller -> Repository -> DAO -> Drift.',
        matches: _containsDaoClassName,
      );

  _ForbiddenDirectDataPattern.daoProviderUsage()
    : this._(
        description: 'provider usage exposing Dao directly',
        explanation:
            'UI providers should expose controller/repository state, not DAO instances.',
        matches: _containsDaoProviderUsage,
      );

  final String description;
  final String explanation;
  final bool Function(String line) _matches;

  bool matches(String line) => _matches(line);
}

final class _ForbiddenSyncLayerPattern {
  const _ForbiddenSyncLayerPattern({
    required this.description,
    required this.regex,
    required this.explanation,
  });

  final String description;
  final RegExp regex;
  final String explanation;
}

final class _ForbiddenSecretPattern {
  const _ForbiddenSecretPattern({
    required this.description,
    required this.regex,
  });

  final String description;
  final RegExp regex;
}

final class _ArchitectureViolation {
  const _ArchitectureViolation({
    required this.path,
    required this.lineNumber,
    required this.pattern,
    required this.explanation,
    required this.sourceLine,
  });

  final String path;
  final int lineNumber;
  final String pattern;
  final String explanation;
  final String sourceLine;
}

bool _containsForbiddenSupabaseSecret(String line) {
  return _forbiddenSupabaseSecretPatterns.any(
    (pattern) => pattern.regex.hasMatch(line),
  );
}

bool Function(String line) _containsLiteral(String pattern) {
  return (line) => line.contains(pattern);
}

bool _containsBackendFromCall(String line) {
  if (!line.contains('.from(')) {
    return false;
  }

  return !_isDartCollectionFromConstructor(line);
}

bool _isDartCollectionFromConstructor(String line) {
  return RegExp(r'\b(?:List|Map|Set)(?:<[^;]*>)?\.from\(').hasMatch(line);
}

bool _containsDaoImportPath(String line) {
  return RegExp(r'''^\s*import\s+['"][^'"]*/dao[^'"]*['"]''').hasMatch(line);
}

bool _containsDaoClassName(String line) {
  return RegExp(r'\b[A-Z][A-Za-z0-9_]*Dao\b').hasMatch(line);
}

bool _containsDaoProviderUsage(String line) {
  return RegExp(r'\b[A-Za-z0-9_]*DaoProvider\b').hasMatch(line) ||
      RegExp(r'\bref\.(?:watch|read|listen)\([^)]*Dao[^)]*\)').hasMatch(line);
}

String _redactPotentialSecret(String line) {
  return line.replaceAll(
    RegExp(r'''(['"])(eyJ[A-Za-z0-9._-]{16,}|[A-Za-z0-9._-]{32,})\1'''),
    r'$1<redacted>$1',
  );
}
